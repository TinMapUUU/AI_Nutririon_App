from sqlalchemy import delete, func, select
from sqlalchemy.dialects.postgresql import insert
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.security import delete_supabase_user
from app.models.account_deletion_request import AccountDeletionRequest
from app.models.payment import RevenueCatEvent
from app.models.user import User
from app.services.coach_state_service import CoachStateStore


async def create_deletion_request(db: AsyncSession, email: str) -> None:
    normalized_email = email.strip().casefold()
    statement = insert(AccountDeletionRequest).values(email=normalized_email, status="pending")
    statement = statement.on_conflict_do_update(
        index_elements=[AccountDeletionRequest.email],
        set_={"status": "pending", "requested_at": func.now(), "updated_at": func.now()},
    )
    await db.execute(statement)


async def delete_authenticated_account(
    db: AsyncSession,
    coach_state: CoachStateStore,
    *,
    user_id: str,
) -> None:
    await coach_state.purge_user(user_id)

    result = await db.execute(select(User.email).where(User.id == user_id))
    email = result.scalar_one_or_none()
    if email:
        await db.execute(
            delete(AccountDeletionRequest).where(AccountDeletionRequest.email == email.casefold())
        )
    await db.execute(delete(RevenueCatEvent).where(RevenueCatEvent.app_user_id == user_id))
    await db.execute(delete(User).where(User.id == user_id))

    try:
        await delete_supabase_user(user_id)
        await db.commit()
    except Exception:
        await db.rollback()
        raise
