import asyncio
import hashlib
import json
from dataclasses import dataclass
from datetime import datetime, timezone

from redis.asyncio import Redis

from app.core.locale import normalize_auth_locale
from app.schemas.coach import ConversationState
from app.schemas.recommendation import CoachChatResponse


class CoachStateUnavailable(RuntimeError):
    pass


class DuplicateRequestInProgress(RuntimeError):
    pass


@dataclass(frozen=True)
class IdempotencyClaim:
    key: str
    replay: CoachChatResponse | None = None

    @property
    def acquired(self) -> bool:
        return self.replay is None


def new_conversation_state() -> ConversationState:
    return ConversationState(updated_at=datetime.now(timezone.utc))


class CoachStateStore:
    def __init__(
        self,
        redis: Redis | None,
        *,
        conversation_ttl_seconds: int,
        idempotency_ttl_seconds: int,
        wait_timeout_ms: int,
    ) -> None:
        self.redis = redis
        self.conversation_ttl_seconds = max(60, conversation_ttl_seconds)
        self.idempotency_ttl_seconds = max(300, idempotency_ttl_seconds)
        self.wait_timeout_ms = max(250, wait_timeout_ms)

    @staticmethod
    def _identity_hash(user_id: str) -> str:
        return hashlib.sha256(user_id.encode("utf-8")).hexdigest()[:32]

    def _conversation_key(self, user_id: str) -> str:
        return f"coach:v2:conversation:{self._identity_hash(user_id)}"

    def _idempotency_key(self, user_id: str, request_id: str, locale: str = "vi") -> str:
        norm_locale = normalize_auth_locale(locale)
        digest = hashlib.sha256(request_id.encode("utf-8")).hexdigest()[:32]
        return f"coach:v2:idempotency:{self._identity_hash(user_id)}:{norm_locale}:{digest}"

    def _require_redis(self) -> Redis:
        if self.redis is None:
            raise CoachStateUnavailable("Coach state storage is unavailable")
        return self.redis

    async def load_conversation(self, user_id: str) -> ConversationState:
        redis = self._require_redis()
        try:
            raw = await redis.get(self._conversation_key(user_id))
        except Exception as exc:
            raise CoachStateUnavailable("Coach state storage is unavailable") from exc
        if not raw:
            return new_conversation_state()
        try:
            return ConversationState.model_validate_json(raw)
        except Exception:
            try:
                await redis.delete(self._conversation_key(user_id))
            except Exception as exc:
                raise CoachStateUnavailable("Coach state storage is unavailable") from exc
            return new_conversation_state()

    async def save_conversation(self, user_id: str, state: ConversationState) -> None:
        redis = self._require_redis()
        try:
            await redis.set(
                self._conversation_key(user_id),
                state.model_dump_json(),
                ex=self.conversation_ttl_seconds,
            )
        except Exception as exc:
            raise CoachStateUnavailable("Coach state storage is unavailable") from exc

    async def claim_request(self, user_id: str, request_id: str, locale: str = "vi") -> IdempotencyClaim:
        redis = self._require_redis()
        key = self._idempotency_key(user_id, request_id, locale)
        marker = json.dumps({"status": "processing"})
        try:
            acquired = await redis.set(key, marker, nx=True, ex=self.idempotency_ttl_seconds)
        except Exception as exc:
            raise CoachStateUnavailable("Coach idempotency storage is unavailable") from exc
        if acquired:
            return IdempotencyClaim(key=key)

        deadline = asyncio.get_running_loop().time() + self.wait_timeout_ms / 1000
        while asyncio.get_running_loop().time() < deadline:
            try:
                raw = await redis.get(key)
            except Exception as exc:
                raise CoachStateUnavailable("Coach idempotency storage is unavailable") from exc
            if raw:
                try:
                    payload = json.loads(raw)
                except json.JSONDecodeError:
                    payload = {}
                if payload.get("status") == "complete" and isinstance(payload.get("response"), dict):
                    return IdempotencyClaim(key=key, replay=CoachChatResponse.model_validate(payload["response"]))
            await asyncio.sleep(0.05)
        raise DuplicateRequestInProgress("The same Coach request is still processing")

    async def complete_request(self, claim: IdempotencyClaim, response: CoachChatResponse) -> None:
        redis = self._require_redis()
        payload = json.dumps(
            {"status": "complete", "response": response.model_dump(mode="json")},
            ensure_ascii=False,
            separators=(",", ":"),
        )
        try:
            await redis.set(claim.key, payload, ex=self.idempotency_ttl_seconds)
        except Exception as exc:
            raise CoachStateUnavailable("Coach idempotency storage is unavailable") from exc

    async def complete_turn(
        self,
        user_id: str,
        state: ConversationState,
        claim: IdempotencyClaim | None,
        response: CoachChatResponse,
    ) -> None:
        redis = self._require_redis()
        conversation_key = self._conversation_key(user_id)
        try:
            if claim is None:
                await redis.set(conversation_key, state.model_dump_json(), ex=self.conversation_ttl_seconds)
                return
            payload = json.dumps(
                {"status": "complete", "response": response.model_dump(mode="json")},
                ensure_ascii=False,
                separators=(",", ":"),
            )
            async with redis.pipeline(transaction=True) as pipeline:
                pipeline.set(conversation_key, state.model_dump_json(), ex=self.conversation_ttl_seconds)
                pipeline.set(claim.key, payload, ex=self.idempotency_ttl_seconds)
                result = await pipeline.execute()
            if len(result) != 2 or not all(result):
                raise RuntimeError("Coach turn state was not committed")
        except Exception as exc:
            raise CoachStateUnavailable("Coach turn state is unavailable") from exc

    async def abandon_request(self, claim: IdempotencyClaim | None) -> None:
        if claim is None or self.redis is None:
            return
        try:
            await self.redis.delete(claim.key)
        except Exception:
            return

    async def purge_user(self, user_id: str) -> None:
        redis = self._require_redis()
        identity_hash = self._identity_hash(user_id)
        patterns = (
            f"coach:v2:conversation:{identity_hash}",
            f"coach:v2:idempotency:{identity_hash}:*",
            f"rl:{identity_hash}:*",
            f"rl:{user_id}:*",
        )
        try:
            keys: set[str] = set()
            for pattern in patterns:
                async for key in redis.scan_iter(match=pattern, count=100):
                    keys.add(key)
            if keys:
                await redis.unlink(*keys)
        except Exception as exc:
            raise CoachStateUnavailable("Account cache cleanup is unavailable") from exc
