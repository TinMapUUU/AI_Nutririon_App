from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.database import get_db
from app.core.dependencies import get_current_user
from app.models.user import User
from app.models.weight_goal import WeightGoal
from app.schemas.user import WeightGoalRequest, WeightGoalResponse
from app.services.weight_goal_service import create_weight_goal_snapshot, get_or_create_profile

router = APIRouter()


@router.put("/weight-goal", response_model=WeightGoalResponse)
async def update_weight_goal(
    body: WeightGoalRequest,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    profile = await get_or_create_profile(db, current_user)
    try:
        weight_goal = await create_weight_goal_snapshot(db, current_user, profile, body)
    except ValueError as exc:
        raise HTTPException(status_code=status.HTTP_422_UNPROCESSABLE_ENTITY, detail=str(exc)) from exc
    return weight_goal


@router.get("/weight-goal/active", response_model=WeightGoalResponse)
async def get_active_weight_goal(
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    result = await db.execute(
        select(WeightGoal).where(WeightGoal.user_id == current_user.id, WeightGoal.is_active.is_(True))
    )
    weight_goal = result.scalar_one_or_none()
    if not weight_goal:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Active weight goal not found")
    return weight_goal


@router.get("/weight-goal/history", response_model=list[WeightGoalResponse])
async def get_weight_goal_history(
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    result = await db.execute(
        select(WeightGoal)
        .where(WeightGoal.user_id == current_user.id)
        .order_by(WeightGoal.calculated_at.desc())
    )
    return result.scalars().all()
