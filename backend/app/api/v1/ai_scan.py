from fastapi import APIRouter, Depends, HTTPException, UploadFile, File, status
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select, func, and_
from datetime import datetime, date
from time import perf_counter
from app.core.database import get_db
from app.core.dependencies import get_current_user
from app.core.config import settings
from app.models.user import User
from app.models.food import Food, FoodSource
from app.models.food_log import FoodLog, MealType
from app.models.ai_scan import AIScan, ScanModel
from app.models.subscription import Subscription, SubscriptionPlan, SubscriptionStatus
from app.schemas.ai_scan import AIScanResponse, ConfirmScanRequest
from app.services.ai_service import analyze_food_image, encode_image_to_base64
import uuid

router = APIRouter()

ALLOWED_CONTENT_TYPES = {"image/jpeg", "image/png", "image/webp", "image/heic"}
MAX_FILE_SIZE = 10 * 1024 * 1024  # 10MB


async def _get_daily_scan_count(db: AsyncSession, user_id: str) -> int:
    today_start = datetime.combine(date.today(), datetime.min.time())
    result = await db.execute(
        select(func.count(AIScan.id)).where(
            and_(AIScan.user_id == user_id, AIScan.scanned_at >= today_start)
        )
    )
    return result.scalar() or 0


async def _is_premium(db: AsyncSession, user_id: str) -> bool:
    result = await db.execute(
        select(Subscription).where(
            Subscription.user_id == user_id,
            Subscription.status == SubscriptionStatus.ACTIVE,
            Subscription.plan.in_([SubscriptionPlan.PREMIUM, SubscriptionPlan.FAMILY]),
        )
    )
    return result.scalar_one_or_none() is not None


@router.post("/", response_model=AIScanResponse, status_code=status.HTTP_201_CREATED)
async def scan_food(
    file: UploadFile = File(...),
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    if file.content_type not in ALLOWED_CONTENT_TYPES:
        raise HTTPException(status_code=status.HTTP_415_UNSUPPORTED_MEDIA_TYPE, detail="Unsupported image format")

    image_bytes = await file.read()
    if len(image_bytes) > MAX_FILE_SIZE:
        raise HTTPException(status_code=status.HTTP_413_REQUEST_ENTITY_TOO_LARGE, detail="Image too large (max 10MB)")

    is_premium = await _is_premium(db, current_user.id)
    daily_count = await _get_daily_scan_count(db, current_user.id)

    if not is_premium and daily_count >= settings.AI_SCAN_DAILY_FREE_LIMIT:
        raise HTTPException(
            status_code=status.HTTP_429_TOO_MANY_REQUESTS,
            detail=f"Free plan limit: {settings.AI_SCAN_DAILY_FREE_LIMIT} scans/day. Upgrade to Premium for unlimited scans.",
        )

    image_data_url = await encode_image_to_base64(image_bytes, file.content_type)

    started_at = perf_counter()
    try:
        result = await analyze_food_image(image_data_url)
    except Exception as e:
        raise HTTPException(status_code=status.HTTP_502_BAD_GATEWAY, detail=f"AI analysis failed: {str(e)}")
    inference_time_ms = int((perf_counter() - started_at) * 1000)

    scan = AIScan(
        id=str(uuid.uuid4()),
        user_id=current_user.id,
        image_url=image_data_url[:100],
        model_used=ScanModel.GPT4O,
        confidence=result.confidence,
        inference_time_ms=inference_time_ms,
        ai_result=result.model_dump(),
        scanned_at=datetime.utcnow(),
    )
    db.add(scan)
    await db.flush()

    return AIScanResponse(
        scan_id=scan.id,
        image_url=scan.image_url,
        result=result,
        scanned_at=scan.scanned_at,
        daily_scans_used=daily_count + 1,
        daily_scans_limit=settings.AI_SCAN_DAILY_FREE_LIMIT if not is_premium else 999,
    )


@router.post("/confirm", status_code=status.HTTP_201_CREATED)
async def confirm_scan(
    body: ConfirmScanRequest,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    scan_result = await db.execute(
        select(AIScan).where(AIScan.id == body.scan_id, AIScan.user_id == current_user.id)
    )
    scan = scan_result.scalar_one_or_none()
    if not scan:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Scan not found")

    food_id = body.food_id
    food = None
    if not food_id and scan.ai_result:
        ai = scan.ai_result
        food = Food(
            id=str(uuid.uuid4()),
            name=ai.get("food_name", "Unknown"),
            name_vi=ai.get("food_name_vi"),
            calories_per_100g=ai.get("calories_per_100g", 0),
            protein_g=ai.get("protein_g", 0),
            carbs_g=ai.get("carbs_g", 0),
            fat_g=ai.get("fat_g", 0),
            source=FoodSource.AI_GENERATED,
        )
        db.add(food)
        await db.flush()
        food_id = food.id
    elif food_id:
        food_result = await db.execute(select(Food).where(Food.id == food_id))
        food = food_result.scalar_one_or_none()
        if not food:
            raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Food not found")

    scan.confirmed_food_id = food_id
    scan.is_confirmed = True

    if body.create_log and food_id and food:
        multiplier = body.quantity_g / 100
        log = FoodLog(
            id=str(uuid.uuid4()),
            user_id=current_user.id,
            food_id=food_id,
            quantity_g=body.quantity_g,
            meal_type=MealType(body.meal_type),
            calories_total=food.calories_per_100g * multiplier,
            protein_total_g=food.protein_g * multiplier,
            carbs_total_g=food.carbs_g * multiplier,
            fat_total_g=food.fat_g * multiplier,
            logged_at=datetime.utcnow(),
        )
        db.add(log)

    await db.flush()
    return {"message": "Scan confirmed", "food_id": food_id}
