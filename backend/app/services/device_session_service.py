import hashlib
import uuid
from datetime import datetime, timedelta, timezone

from fastapi import HTTPException, status
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.models.device_session import DeviceTransferChallenge, UserDeviceSession
from app.models.user import User


TRANSFER_TTL = timedelta(minutes=15)
DEVICE_ERROR = "device_transfer_required"


def hash_device_id(device_id: str) -> str:
    return hashlib.sha256(device_id.strip().encode("utf-8")).hexdigest()


def device_transfer_detail(challenge_id: str | None = None) -> dict:
    detail = {"error": DEVICE_ERROR, "message": "Verify the account email to move this account to the current device."}
    if challenge_id:
        detail["challenge_id"] = challenge_id
    return detail


async def get_active_device_session(db: AsyncSession, user_id: str, *, lock: bool = False) -> UserDeviceSession | None:
    query = select(UserDeviceSession).where(
        UserDeviceSession.user_id == user_id,
        UserDeviceSession.revoked_at.is_(None),
    )
    if lock:
        query = query.with_for_update()
    result = await db.execute(query)
    return result.scalar_one_or_none()


async def assert_active_device(db: AsyncSession, user_id: str, device_id: str | None) -> None:
    active = await get_active_device_session(db, user_id)
    if not active:
        return
    if not device_id or hash_device_id(device_id) != active.device_hash:
        raise HTTPException(status_code=status.HTTP_409_CONFLICT, detail=device_transfer_detail())
    now = datetime.now(timezone.utc)
    if not active.last_seen_at or now - active.last_seen_at > timedelta(minutes=5):
        active.last_seen_at = now


def assert_loaded_active_device(active: UserDeviceSession | None, device_id: str | None) -> None:
    if not active:
        return
    if not device_id or hash_device_id(device_id) != active.device_hash:
        raise HTTPException(status_code=status.HTTP_409_CONFLICT, detail=device_transfer_detail())
    now = datetime.now(timezone.utc)
    if not active.last_seen_at or now - active.last_seen_at > timedelta(minutes=5):
        active.last_seen_at = now


async def register_or_transfer_device(
    db: AsyncSession,
    *,
    user_id: str,
    device_id: str,
    device_label: str | None,
    token_payload: dict,
) -> None:
    now = datetime.now(timezone.utc)
    device_hash = hash_device_id(device_id)
    await db.execute(select(User.id).where(User.id == user_id).with_for_update())
    active = await get_active_device_session(db, user_id, lock=True)
    if not active:
        db.add(UserDeviceSession(
            id=str(uuid.uuid4()), user_id=user_id, device_hash=device_hash,
            device_label=(device_label or "Unknown device")[:120], verified_at=now,
            last_seen_at=now, created_at=now,
        ))
        await db.flush()
        return
    if active.device_hash == device_hash:
        active.last_seen_at = now
        if device_label:
            active.device_label = device_label[:120]
        return

    challenge = await _latest_open_challenge(db, user_id, device_hash, now)
    if challenge and _is_email_otp_after_challenge(token_payload, challenge):
        active.revoked_at = now
        challenge.completed_at = now
        db.add(UserDeviceSession(
            id=str(uuid.uuid4()), user_id=user_id, device_hash=device_hash,
            device_label=(device_label or "Unknown device")[:120], verified_at=now,
            last_seen_at=now, created_at=now,
        ))
        await db.flush()
        return

    if not challenge:
        challenge = DeviceTransferChallenge(
            id=str(uuid.uuid4()), user_id=user_id, requested_device_hash=device_hash,
            created_at=now, expires_at=now + TRANSFER_TTL,
        )
        db.add(challenge)
        await db.commit()
    raise HTTPException(status_code=status.HTTP_409_CONFLICT, detail=device_transfer_detail(challenge.id))


async def _latest_open_challenge(db: AsyncSession, user_id: str, device_hash: str, now: datetime) -> DeviceTransferChallenge | None:
    result = await db.execute(
        select(DeviceTransferChallenge)
        .where(
            DeviceTransferChallenge.user_id == user_id,
            DeviceTransferChallenge.requested_device_hash == device_hash,
            DeviceTransferChallenge.completed_at.is_(None),
            DeviceTransferChallenge.expires_at > now,
        )
        .order_by(DeviceTransferChallenge.created_at.desc()).limit(1)
    )
    return result.scalar_one_or_none()


def _is_email_otp_after_challenge(payload: dict, challenge: DeviceTransferChallenge) -> bool:
    methods = payload.get("amr")
    has_email_otp = isinstance(methods, list) and any(
        isinstance(item, dict) and item.get("method") in {"otp", "email"} for item in methods
    )
    issued_at = payload.get("iat")
    return bool(has_email_otp and isinstance(issued_at, (int, float)) and issued_at >= challenge.created_at.timestamp())
