from fastapi import APIRouter, Depends, HTTPException, status

from app.core.dependencies import get_current_user
from app.models.user import User
from app.schemas.activity import ActivityCalculationRequest, ActivityCalculationResponse, BMRRequest, BMRResponse
from app.services.activity_calculator import calculate_activity_tdee, resolve_activity_met
from app.services.calorie_calculator import calculate_bmr

router = APIRouter()


@router.post("/bmr", response_model=BMRResponse)
async def calculate_bmr_preview(
    body: BMRRequest,
    current_user: User = Depends(get_current_user),
) -> BMRResponse:
    del current_user
    return BMRResponse(bmr=round(calculate_bmr(body.gender, body.weight_kg, body.height_cm, body.age), 1))


@router.post("/calculate", response_model=ActivityCalculationResponse)
async def calculate_activity(
    body: ActivityCalculationRequest,
    current_user: User = Depends(get_current_user),
) -> ActivityCalculationResponse:
    del current_user
    is_sedentary = body.activity_name.casefold().strip() in {"sedentary", "no exercise", "chưa tập luyện thường xuyên"}
    if is_sedentary:
        resolution = type("Resolution", (), {"name": body.activity_name, "met_base": 0.0, "source": "sedentary"})()
    else:
        try:
            resolution = await resolve_activity_met(body.activity_name)
        except ValueError as exc:
            raise HTTPException(status_code=status.HTTP_502_BAD_GATEWAY, detail="activity_estimation_unavailable") from exc
    result = calculate_activity_tdee(
        bmr=body.bmr,
        weight_kg=body.weight_kg,
        met_base=resolution.met_base,
        intensity=body.intensity,
        sessions_per_week=body.sessions_per_week,
        minutes_per_session=body.minutes_per_session,
        source=resolution.source,
    )
    return ActivityCalculationResponse(activity_name=resolution.name, source=resolution.source, **result)
