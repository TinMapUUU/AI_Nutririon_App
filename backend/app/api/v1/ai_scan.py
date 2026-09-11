import asyncio
import logging
import uuid
from datetime import datetime, date, timezone
from time import perf_counter

from fastapi import APIRouter, Depends, HTTPException, Request, UploadFile, File, Form, status
from fastapi.responses import JSONResponse
from PIL import UnidentifiedImageError
from pydantic import ValidationError
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select, func, and_, or_
from app.core.database import get_db
from app.core.dependencies import get_current_user
from app.core.config import settings
from app.core.rate_limit import get_rate_limiter
from app.models.user import User
from app.models.food import CuisineType, Food, FoodDatabaseVN, FoodSource
from app.models.food_log import FoodLog, MealType
from app.models.ai_scan import AIScan, ScanModel
from app.models.subscription import Subscription, SubscriptionPlan, SubscriptionStatus
from app.models.payment import UsageActionType, UsagePoolType
from app.schemas.ai_scan import (
    AIScanResponse,
    AIScanResult,
    BatchScanError,
    BatchScanItem,
    BatchScanResponse,
    ConfirmScanRequest,
)
from app.services.ai_service import (
    AIProcessingError,
    AINotRecognizedError,
    AINutritionIncompleteError,
    AITimeoutError,
    analyze_food_image,
    encode_image_to_base64,
)
from app.services.usage_service import (
    complete_quota_reservation,
    get_usage_status,
    quota_reservation,
    resolve_effective_plan,
)

router = APIRouter()
logger = logging.getLogger(__name__)

ALLOWED_CONTENT_TYPES = {"image/jpeg", "image/png", "image/webp", "image/heic"}
MAX_FILE_SIZE = 10 * 1024 * 1024  # 10MB
MAX_BATCH_SIZE = 5
INTERNAL_ERROR_DETAIL = "internal_error"
PREDICTION_UNAVAILABLE_DETAIL = "prediction_unavailable"


SUPPORTED_AI_LOCALES = {"vi", "en", "ja", "ko", "zh", "th"}


def _normalize_locale(value: str | None) -> str:
    normalized = (value or "vi").lower().strip().split(",")[0].split(";")[0].split("-")[0]
    return normalized if normalized in SUPPORTED_AI_LOCALES else "vi"


def _get_request_locale(request: Request, fallback: str | None = None) -> str:
    return _normalize_locale(request.headers.get("accept-language") or fallback)


def _validation_error_message(exc: ValidationError) -> str:
    errors = exc.errors()
    if errors:
        message = errors[0].get("msg")
        if message:
            return str(message)
    return str(exc)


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


async def _build_local_scan_result(
    db: AsyncSession,
    prediction: dict,
    locale: str = "vi",
) -> tuple[AIScanResult, int] | None:
    class_index = int(prediction["class_index"])
    result = await db.execute(
        select(FoodDatabaseVN).where(
            FoodDatabaseVN.pth_class_index == class_index,
            FoodDatabaseVN.is_active.is_(True),
        )
    )
    food_vn = result.scalar_one_or_none()
    if not food_vn:
        logger.warning("local_prediction_mapping_missing", extra={"class_index": class_index})
        return None

    display_name = food_vn.name_en if _normalize_locale(locale) == "en" and food_vn.name_en else food_vn.name_vi
    return (
        AIScanResult(
            food_name=display_name,
            food_name_vi=food_vn.name_vi,
            confidence=float(prediction["confidence"]),
            estimated_quantity_g=float(food_vn.serving_size_g or 100.0),
            serving_size_g=float(food_vn.serving_size_g or 100.0),
            calories_per_100g=float(food_vn.calories_per_100g),
            protein_g=float(food_vn.protein_g),
            carbs_g=float(food_vn.carbs_g),
            fat_g=float(food_vn.fat_g),
            alternatives=(prediction.get("top3") or [])[1:],
        ),
        food_vn.id,
    )


async def _try_local_model_scan(
    request: Request,
    db: AsyncSession,
    image_bytes: bytes,
    locale: str = "vi",
) -> tuple[AIScanResult, ScanModel, int, int | None] | None:
    local_model = getattr(request.app.state, "local_model", None)
    if local_model is None or not await local_model.ensure_loaded():
        return None

    try:
        prediction = await asyncio.to_thread(local_model.predict, image_bytes)
    except Exception as exc:
        logger.warning("local_prediction_failed", extra={"error_type": type(exc).__name__})
        return None

    confidence = float(prediction.get("confidence", 0.0))
    if confidence < settings.LOCAL_MODEL_CONFIDENCE_THRESHOLD:
        logger.info(
            "local_prediction_below_threshold",
            extra={
                "confidence": confidence,
                "threshold": settings.LOCAL_MODEL_CONFIDENCE_THRESHOLD,
            },
        )
        return None

    local_result = await _build_local_scan_result(db, prediction, locale)
    if local_result is None:
        return None

    result, vn_food_id = local_result
    return result, ScanModel.LOCAL_PTH, int(prediction.get("inference_time_ms", 0)), vn_food_id


def _escape_like(value: str) -> str:
    return value.replace("\\", "\\\\").replace("%", "\\%").replace("_", "\\_")


def _touch_food_scan(food: Food, scanned_at: datetime) -> None:
    food.scan_count = (food.scan_count or 0) + 1
    food.last_scanned = scanned_at


async def _get_food_by_id(db: AsyncSession, food_id: str) -> Food:
    result = await db.execute(select(Food).where(Food.id == food_id))
    food = result.scalar_one_or_none()
    if not food:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Food not found")
    return food


async def _get_or_create_food_from_vn_database(
    db: AsyncSession,
    vn_food_id: int,
    scanned_at: datetime,
) -> Food:
    existing_result = await db.execute(select(Food).where(Food.vn_food_id == vn_food_id).limit(1))
    food = existing_result.scalar_one_or_none()
    if food:
        _touch_food_scan(food, scanned_at)
        return food

    vn_result = await db.execute(select(FoodDatabaseVN).where(FoodDatabaseVN.id == vn_food_id))
    vn_food = vn_result.scalar_one_or_none()
    if not vn_food:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Vietnamese food mapping not found")

    food = Food(
        id=str(uuid.uuid4()),
        name=vn_food.name_en or vn_food.name_vi,
        name_vi=vn_food.name_vi,
        cuisine_type=CuisineType.VIETNAMESE,
        calories_per_100g=vn_food.calories_per_100g,
        protein_g=vn_food.protein_g,
        carbs_g=vn_food.carbs_g,
        fat_g=vn_food.fat_g,
        fiber_g=vn_food.fiber_g,
        serving_size_g=vn_food.serving_size_g,
        source=FoodSource.VN_DATABASE,
        vn_food_id=vn_food.id,
        is_verified=True,
        scan_count=1,
        last_scanned=scanned_at,
    )
    db.add(food)
    await db.flush()
    return food


async def _get_or_create_food_from_ai_result(
    db: AsyncSession,
    ai_result: dict,
    scanned_at: datetime,
) -> Food:
    food_name = str(ai_result.get("food_name") or "Unknown food").strip() or "Unknown food"
    food_name_vi = ai_result.get("food_name_vi")
    food_name_vi = str(food_name_vi).strip() if food_name_vi else None

    conditions = [Food.name.ilike(_escape_like(food_name), escape="\\")]
    if food_name_vi:
        conditions.append(Food.name_vi.ilike(_escape_like(food_name_vi), escape="\\"))

    existing_result = await db.execute(select(Food).where(or_(*conditions)).limit(1))
    food = existing_result.scalar_one_or_none()
    if food:
        if food.source == FoodSource.AI_GENERATED and not food.is_verified:
            food.calories_per_100g = float(ai_result["calories_per_100g"])
            food.protein_g = float(ai_result["protein_g"])
            food.carbs_g = float(ai_result["carbs_g"])
            food.fat_g = float(ai_result["fat_g"])
            food.serving_size_g = float(ai_result["estimated_quantity_g"])
        _touch_food_scan(food, scanned_at)
        return food

    food = Food(
        id=str(uuid.uuid4()),
        name=food_name,
        name_vi=food_name_vi,
        calories_per_100g=float(ai_result["calories_per_100g"]),
        protein_g=float(ai_result["protein_g"]),
        carbs_g=float(ai_result["carbs_g"]),
        fat_g=float(ai_result["fat_g"]),
        serving_size_g=float(ai_result["estimated_quantity_g"]),
        source=FoodSource.AI_GENERATED,
        is_verified=False,
        scan_count=1,
        last_scanned=scanned_at,
    )
    db.add(food)
    await db.flush()
    return food


async def _resolve_confirmed_food(
    db: AsyncSession,
    scan: AIScan,
    food_id: str | None,
    scanned_at: datetime,
) -> Food:
    if food_id:
        return await _get_food_by_id(db, food_id)

    if scan.vn_food_id:
        return await _get_or_create_food_from_vn_database(db, scan.vn_food_id, scanned_at)

    if not scan.ai_result:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="Scan result is empty")

    try:
        validated_result = AIScanResult.model_validate(scan.ai_result)
    except ValidationError as exc:
        raise HTTPException(
            status_code=status.HTTP_422_UNPROCESSABLE_ENTITY,
            detail="nutrition_incomplete",
        ) from exc
    return await _get_or_create_food_from_ai_result(db, validated_result.model_dump(), scanned_at)


@router.post("/test-local")
async def test_local_scan(request: Request, file: UploadFile = File(...)):
    if settings.ENVIRONMENT != "development":
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Not found")

    if file.content_type not in ALLOWED_CONTENT_TYPES:
        raise HTTPException(status_code=status.HTTP_415_UNSUPPORTED_MEDIA_TYPE, detail="Unsupported image format")

    image_bytes = await file.read()
    if not image_bytes:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="Image is required")
    if len(image_bytes) > MAX_FILE_SIZE:
        raise HTTPException(status_code=status.HTTP_413_REQUEST_ENTITY_TOO_LARGE, detail="Image too large (max 10MB)")

    local_model = getattr(request.app.state, "local_model", None)
    if local_model is None or not await local_model.ensure_loaded():
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail=PREDICTION_UNAVAILABLE_DETAIL,
        )

    try:
        return await asyncio.to_thread(local_model.predict, image_bytes)
    except UnidentifiedImageError:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="Invalid image file")
    except RuntimeError as exc:
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail=PREDICTION_UNAVAILABLE_DETAIL,
        ) from exc
    except Exception as exc:
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail=INTERNAL_ERROR_DETAIL,
        ) from exc


@router.post(
    "/",
    response_model=AIScanResponse,
    status_code=status.HTTP_201_CREATED,
    dependencies=[Depends(get_rate_limiter("ai_scan", 10, 60))],
)
async def scan_food(
    request: Request,
    file: UploadFile = File(...),
    locale: str = Form("vi"),
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    try:
        return await _scan_food_impl(
            request=request,
            file=file,
            locale=locale,
            current_user=current_user,
            db=db,
        )
    except HTTPException:
        raise
    except ValidationError as exc:
        raise HTTPException(
            status_code=status.HTTP_422_UNPROCESSABLE_ENTITY,
            detail=f"Dữ liệu không hợp lệ: {_validation_error_message(exc)}",
        ) from exc
    except Exception as exc:
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail=INTERNAL_ERROR_DETAIL,
        ) from exc


async def _scan_food_impl(
    request: Request,
    file: UploadFile,
    locale: str,
    current_user: User,
    db: AsyncSession,
) -> AIScanResponse | JSONResponse:
    image_bytes = await file.read()
    _validate_image_upload(image_bytes, file.content_type)

    async with quota_reservation(
        db,
        user_id=current_user.id,
        pool_type=UsagePoolType.NUTRITION_SCAN,
        action_type=UsageActionType.SCAN_CALORIE,
        estimated_credit_cost=1.0,
    ) as reservation:
        daily_count = int(reservation.usage.used) - 1
        daily_scan_limit = int(reservation.usage.limit)
        try:
            response, credit_cost, matched_local_model = await _analyze_and_store_scan(
                request=request,
                db=db,
                image_bytes=image_bytes,
                content_type=file.content_type or "image/jpeg",
                locale=locale,
                current_user=current_user,
                daily_scans_used=daily_count + 1,
                daily_scans_limit=daily_scan_limit,
            )
        except AINotRecognizedError as exc:
            raise HTTPException(status_code=status.HTTP_422_UNPROCESSABLE_ENTITY, detail="not_recognized") from exc
        except AINutritionIncompleteError as exc:
            raise HTTPException(status_code=status.HTTP_422_UNPROCESSABLE_ENTITY, detail="nutrition_incomplete") from exc
        except AITimeoutError as exc:
            raise HTTPException(status_code=status.HTTP_504_GATEWAY_TIMEOUT, detail="analysis_timeout") from exc
        except AIProcessingError as exc:
            raise HTTPException(status_code=status.HTTP_502_BAD_GATEWAY, detail="analysis_unavailable") from exc
        await complete_quota_reservation(
            db,
            reservation_id=reservation.reservation_id,
            credit_cost=credit_cost,
            matched_local_model=matched_local_model,
        )

        return response


def _validate_image_upload(image_bytes: bytes, content_type: str | None) -> None:
    if content_type not in ALLOWED_CONTENT_TYPES:
        raise HTTPException(status_code=status.HTTP_415_UNSUPPORTED_MEDIA_TYPE, detail="invalid_image_format")
    if not image_bytes:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="invalid_image")
    if len(image_bytes) > MAX_FILE_SIZE:
        raise HTTPException(status_code=status.HTTP_413_REQUEST_ENTITY_TOO_LARGE, detail="image_too_large")


async def _analyze_and_store_scan(
    *,
    request: Request,
    db: AsyncSession,
    image_bytes: bytes,
    content_type: str,
    locale: str,
    current_user: User,
    daily_scans_used: int,
    daily_scans_limit: int,
) -> tuple[AIScanResponse, float, bool]:
    image_data_url = await encode_image_to_base64(image_bytes, content_type)
    response_locale = _get_request_locale(request, locale)
    local_scan = await _try_local_model_scan(request, db, image_bytes, response_locale)
    if local_scan:
        result, model_used, inference_time_ms, vn_food_id = local_scan
        matched_local_model = True
        credit_cost = 0.0
    else:
        started_at = perf_counter()
        result = await analyze_food_image(image_data_url, locale=response_locale)
        result.serving_size_g = result.estimated_quantity_g
        inference_time_ms = int((perf_counter() - started_at) * 1000)
        model_used = ScanModel.GPT4O
        vn_food_id = None
        matched_local_model = False
        credit_cost = 10.0

    scan = AIScan(
        id=str(uuid.uuid4()),
        user_id=current_user.id,
        image_url=image_data_url,
        model_used=model_used,
        confidence=result.confidence,
        inference_time_ms=inference_time_ms,
        vn_food_id=vn_food_id,
        ai_result=result.model_dump(),
        scanned_at=datetime.now(timezone.utc),
    )
    db.add(scan)
    await db.flush()
    response = AIScanResponse(
        scan_id=scan.id,
        image_url=scan.image_url,
        model_used=scan.model_used.value,
        vn_food_id=scan.vn_food_id,
        result=result,
        scanned_at=scan.scanned_at,
        daily_scans_used=daily_scans_used,
        daily_scans_limit=daily_scans_limit,
    )
    return response, credit_cost, matched_local_model


@router.post(
    "/batch",
    response_model=BatchScanResponse,
    status_code=status.HTTP_201_CREATED,
    dependencies=[Depends(get_rate_limiter("ai_scan", 10, 60))],
)
async def scan_food_batch(
    request: Request,
    files: list[UploadFile] = File(...),
    locale: str = Form("vi"),
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    if not files or len(files) > MAX_BATCH_SIZE:
        raise HTTPException(
            status_code=status.HTTP_422_UNPROCESSABLE_ENTITY,
            detail={"code": "invalid_batch_size", "maximum": MAX_BATCH_SIZE},
        )

    prepared: list[tuple[int, bytes, str]] = []
    items_by_index: dict[int, BatchScanItem] = {}
    for image_index, file in enumerate(files):
        image_bytes = await file.read()
        try:
            _validate_image_upload(image_bytes, file.content_type)
        except HTTPException as exc:
            items_by_index[image_index] = BatchScanItem(
                image_index=image_index,
                status="upload_error",
                error=BatchScanError(code=str(exc.detail), message="Ảnh không hợp lệ hoặc không được hỗ trợ."),
            )
            continue
        prepared.append((image_index, image_bytes, file.content_type or "image/jpeg"))

    if not prepared:
        effective_plan = await resolve_effective_plan(db, current_user.id)
        usage_rows = await get_usage_status(
            db,
            user_id=current_user.id,
            subscription=effective_plan.subscription,
        )
        scan_usage = next(row for pool, row in usage_rows if pool == UsagePoolType.NUTRITION_SCAN)
        return BatchScanResponse(
            items=[items_by_index[index] for index in range(len(files))],
            daily_scans_used=scan_usage.used,
            daily_scans_limit=scan_usage.limit,
        )

    request_count = len(prepared)
    async with quota_reservation(
        db,
        user_id=current_user.id,
        pool_type=UsagePoolType.NUTRITION_SCAN,
        action_type=UsageActionType.SCAN_CALORIE,
        estimated_credit_cost=float(request_count),
        request_count=request_count,
    ) as reservation:
        daily_scan_limit = int(reservation.usage.limit)
        daily_scans_used = int(reservation.usage.used)
        usage_entries: list[tuple[float, bool]] = []
        for image_index, image_bytes, content_type in prepared:
            try:
                response, credit_cost, matched_local = await _analyze_and_store_scan(
                    request=request,
                    db=db,
                    image_bytes=image_bytes,
                    content_type=content_type,
                    locale=locale,
                    current_user=current_user,
                    daily_scans_used=daily_scans_used,
                    daily_scans_limit=daily_scan_limit,
                )
                usage_entries.append((credit_cost, matched_local))
                items_by_index[image_index] = BatchScanItem(
                    image_index=image_index,
                    status="success",
                    scan_id=response.scan_id,
                    model_used=response.model_used,
                    result=response.result,
                )
            except AINotRecognizedError:
                usage_entries.append((10.0, False))
                items_by_index[image_index] = BatchScanItem(
                    image_index=image_index,
                    status="not_recognized",
                    error=BatchScanError(code="not_recognized", message="Không nhận diện được món ăn trong ảnh."),
                )
            except (AINutritionIncompleteError, ValidationError):
                usage_entries.append((10.0, False))
                items_by_index[image_index] = BatchScanItem(
                    image_index=image_index,
                    status="ai_error",
                    error=BatchScanError(code="nutrition_incomplete", message="Dữ liệu dinh dưỡng chưa đầy đủ. Vui lòng thử ảnh khác."),
                )
            except AITimeoutError:
                usage_entries.append((10.0, False))
                items_by_index[image_index] = BatchScanItem(
                    image_index=image_index,
                    status="timeout",
                    error=BatchScanError(code="analysis_timeout", message="Phân tích ảnh quá thời gian. Vui lòng thử lại."),
                )
            except AIProcessingError:
                usage_entries.append((10.0, False))
                items_by_index[image_index] = BatchScanItem(
                    image_index=image_index,
                    status="ai_error",
                    error=BatchScanError(code="analysis_unavailable", message="AI không thể xử lý ảnh này. Vui lòng thử lại."),
                )

        await complete_quota_reservation(
            db,
            reservation_id=reservation.reservation_id,
            credit_cost=sum(entry[0] for entry in usage_entries),
            usage_entries=usage_entries,
        )
        return BatchScanResponse(
            items=[items_by_index[index] for index in range(len(files))],
            daily_scans_used=daily_scans_used,
            daily_scans_limit=daily_scan_limit,
        )


@router.post(
    "/confirm",
    status_code=status.HTTP_201_CREATED,
    dependencies=[Depends(get_rate_limiter("ai_scan_confirm", 20, 60))],
)
async def confirm_scan(
    body: ConfirmScanRequest,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    scan_result = await db.execute(
        select(AIScan)
        .where(AIScan.id == body.scan_id, AIScan.user_id == current_user.id)
        .with_for_update()
    )
    scan = scan_result.scalar_one_or_none()
    if not scan:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Scan not found")

    if scan.is_confirmed:
        existing_log_result = await db.execute(
            select(FoodLog)
            .where(
                FoodLog.user_id == current_user.id,
                FoodLog.food_id == scan.confirmed_food_id,
                FoodLog.image_url == scan.image_url,
            )
            .order_by(FoodLog.created_at.desc())
            .limit(1)
        )
        existing_log = existing_log_result.scalar_one_or_none()
        if existing_log or not body.create_log:
            return {
                "food_id": scan.confirmed_food_id,
                "food_log_id": existing_log.id if existing_log else None,
                "logged_at": existing_log.logged_at.isoformat() if existing_log else None,
                "message": "Kết quả quét đã được lưu trước đó",
            }

    try:
        meal_type = MealType(body.meal_type)
    except ValueError:
        raise HTTPException(status_code=status.HTTP_422_UNPROCESSABLE_ENTITY, detail="Invalid meal_type")

    if body.quantity_g <= 0:
        raise HTTPException(status_code=status.HTTP_422_UNPROCESSABLE_ENTITY, detail="quantity_g must be greater than 0")

    confirmed_at = datetime.now(timezone.utc)
    logged_at = body.logged_at or confirmed_at
    if logged_at.tzinfo is None:
        logged_at = logged_at.replace(tzinfo=timezone.utc)
    food = await _resolve_confirmed_food(db, scan, body.food_id or scan.confirmed_food_id, confirmed_at)

    scan.confirmed_food_id = food.id
    scan.is_confirmed = True

    food_log_id = None
    if body.create_log:
        multiplier = body.quantity_g / 100
        log = FoodLog(
            id=str(uuid.uuid4()),
            user_id=current_user.id,
            food_id=food.id,
            quantity_g=body.quantity_g,
            meal_type=meal_type,
            calories_total=food.calories_per_100g * multiplier,
            protein_total_g=food.protein_g * multiplier,
            carbs_total_g=food.carbs_g * multiplier,
            fat_total_g=food.fat_g * multiplier,
            image_url=scan.image_url,
            logged_at=logged_at,
        )
        db.add(log)
        await db.flush()
        food_log_id = log.id

    await db.flush()
    return {
        "food_id": food.id,
        "food_log_id": food_log_id,
        "logged_at": logged_at.isoformat() if food_log_id else None,
        "message": "Đã xác nhận và lưu vào nhật ký",
    }
