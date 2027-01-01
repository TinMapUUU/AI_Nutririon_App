import json
import sys
from contextlib import asynccontextmanager
from io import BytesIO
from types import SimpleNamespace

import pytest
from fastapi import HTTPException, UploadFile
from pydantic import ValidationError

from app.api.v1 import ai_scan
from app.models.ai_scan import ScanModel
from app.models.food import FoodSource
from app.models.food_log import FoodLog
from app.models.payment import UsagePoolType
from app.schemas.ai_scan import AIScanResponse, AIScanResult, ConfirmScanItemInput, ConfirmScanRequest
from app.services import ai_service, usage_service


@pytest.mark.asyncio
async def test_gpt_scan_prompt_and_result_include_micronutrients(monkeypatch):
    captured_request = {}
    response_payload = {
        "food_name": "Cashews",
        "food_name_vi": "Hạt điều",
        "confidence": 0.98,
        "estimated_quantity_g": 40,
        "calories_per_100g": 553,
        "protein_g": 18.2,
        "carbs_g": 30.2,
        "fat_g": 43.9,
        "vitamins": {
            "vitamin_a_mcg": None,
            "vitamin_c_mg": 0.5,
            "vitamin_d_mcg": None,
            "vitamin_e_mg": 0.9,
            "vitamin_b12_mcg": None,
        },
        "minerals": {
            "calcium_mg": 37,
            "iron_mg": 6.7,
            "magnesium_mg": 292,
            "potassium_mg": 660,
            "zinc_mg": 5.8,
            "phosphorus_mg": 593,
        },
        "alternatives": [],
    }

    class FakeCompletions:
        async def create(self, **kwargs):
            captured_request.update(kwargs)
            message = SimpleNamespace(content=json.dumps(response_payload))
            return SimpleNamespace(choices=[SimpleNamespace(message=message)])

    fake_client = SimpleNamespace(chat=SimpleNamespace(completions=FakeCompletions()))
    monkeypatch.setattr(ai_service, "AsyncOpenAI", lambda **_kwargs: fake_client)
    monkeypatch.setattr(ai_service.settings, "AI_SCAN_OPENAI_FALLBACK_ENABLED", True)
    monkeypatch.setattr(ai_service.settings, "OPENAI_API_KEY", "sk-test")

    result = await ai_service.analyze_food_image("data:image/jpeg;base64,test", locale="vi")

    prompt = captured_request["messages"][1]["content"][1]["text"]
    assert "vitamin_a_mcg" in prompt
    assert "phosphorus_mg" in prompt
    assert "USDA, FoodData Central" in prompt
    assert "Do not fabricate values" in prompt
    assert result.vitamins == response_payload["vitamins"]
    assert result.minerals == response_payload["minerals"]
    assert result.vitamins["vitamin_a_mcg"] is None


@pytest.mark.asyncio
async def test_disabled_ai_scan_fails_closed_instead_of_returning_mock_food(monkeypatch):
    monkeypatch.setattr(ai_service.settings, "AI_SCAN_OPENAI_FALLBACK_ENABLED", False)

    with pytest.raises(RuntimeError, match="disabled"):
        await ai_service.analyze_food_image("data:image/jpeg;base64,test")


def test_ai_scan_result_rejects_negative_or_non_finite_nutrition():
    with pytest.raises(ValidationError):
        AIScanResult(
            food_name="Invalid",
            confidence=0.8,
            estimated_quantity_g=100,
            calories_per_100g=-1,
            protein_g=10,
            carbs_g=10,
            fat_g=5,
        )

    with pytest.raises(ValidationError):
        AIScanResult(
            food_name="Invalid",
            confidence=float("nan"),
            estimated_quantity_g=100,
            calories_per_100g=100,
            protein_g=10,
            carbs_g=10,
            fat_g=5,
        )


@pytest.mark.asyncio
@pytest.mark.parametrize("missing_field", ["calories_per_100g", "protein_g", "carbs_g", "fat_g"])
async def test_gpt_scan_rejects_incomplete_nutrition_instead_of_defaulting_to_zero(monkeypatch, missing_field):
    payload = {
        "food_name": "Chè Thái",
        "food_name_vi": "Chè Thái",
        "confidence": 0.9,
        "estimated_quantity_g": 200,
        "calories_per_100g": 175,
        "protein_g": 2,
        "carbs_g": 35,
        "fat_g": 3,
        "alternatives": [],
    }
    payload.pop(missing_field)

    class FakeCompletions:
        async def create(self, **_kwargs):
            return SimpleNamespace(choices=[SimpleNamespace(message=SimpleNamespace(content=json.dumps(payload)))])

    monkeypatch.setattr(ai_service, "AsyncOpenAI", lambda **_kwargs: SimpleNamespace(chat=SimpleNamespace(completions=FakeCompletions())))
    monkeypatch.setattr(ai_service.settings, "AI_SCAN_OPENAI_FALLBACK_ENABLED", True)
    monkeypatch.setattr(ai_service.settings, "OPENAI_API_KEY", "sk-test")

    with pytest.raises(ai_service.AINutritionIncompleteError, match=missing_field):
        await ai_service.analyze_food_image("data:image/jpeg;base64,test")


def test_ai_scan_result_rejects_zero_calories_as_incomplete():
    with pytest.raises(ValidationError):
        AIScanResult(
            food_name="Incomplete",
            confidence=0.8,
            estimated_quantity_g=100,
            calories_per_100g=0,
            protein_g=1,
            carbs_g=1,
            fat_g=1,
        )


@pytest.mark.asyncio
async def test_batch_scan_preserves_partial_success_and_response_mapping(monkeypatch):
    captured = {}

    @asynccontextmanager
    async def fake_quota_reservation(_db, **kwargs):
        captured["request_count"] = kwargs["request_count"]
        yield SimpleNamespace(
            reservation_id="reservation-1",
            usage=SimpleNamespace(used=2, limit=5),
        )

    async def fake_analyze(*, image_bytes, **_kwargs):
        if image_bytes == b"not-food":
            raise ai_service.AINotRecognizedError()
        result = AIScanResult(
            food_name="Rice",
            food_name_vi="Cơm",
            confidence=0.95,
            estimated_quantity_g=150,
            serving_size_g=150,
            calories_per_100g=130,
            protein_g=2.7,
            carbs_g=28,
            fat_g=0.3,
        )
        return (
            AIScanResponse(
                scan_id="scan-1",
                image_url="data:image/jpeg;base64,food",
                model_used=ScanModel.GPT4O.value,
                result=result,
                scanned_at=ai_scan.datetime.now(ai_scan.timezone.utc),
                daily_scans_used=2,
                daily_scans_limit=5,
            ),
            10.0,
            False,
        )

    async def fake_complete(_db, **kwargs):
        captured["usage_entries"] = kwargs["usage_entries"]

    monkeypatch.setattr(ai_scan, "quota_reservation", fake_quota_reservation)
    monkeypatch.setattr(ai_scan, "_analyze_and_store_scan", fake_analyze)
    monkeypatch.setattr(ai_scan, "complete_quota_reservation", fake_complete)

    response = await ai_scan.scan_food_batch(
        request=SimpleNamespace(headers={}),
        files=[
            UploadFile(filename="rice.jpg", file=BytesIO(b"food"), headers={"content-type": "image/jpeg"}),
            UploadFile(filename="other.jpg", file=BytesIO(b"not-food"), headers={"content-type": "image/jpeg"}),
        ],
        locale="vi",
        current_user=SimpleNamespace(id="user-1"),
        db=object(),
    )

    assert captured["request_count"] == 2
    assert len(captured["usage_entries"]) == 2
    assert [item.image_index for item in response.items] == [0, 1]
    assert response.items[0].status == "success"
    assert response.items[0].scan_id == "scan-1"
    assert response.items[0].model_used == "gpt4o"
    assert response.items[0].result.food_name_vi == "Cơm"
    assert response.items[1].status == "not_recognized"
    assert response.items[1].scan_id is None


@pytest.mark.asyncio
async def test_batch_scan_rejects_six_images_before_quota_or_ai():
    files = [UploadFile(filename=f"{index}.jpg", file=BytesIO(b"food"), headers={"content-type": "image/jpeg"}) for index in range(6)]
    with pytest.raises(HTTPException) as raised:
        await ai_scan.scan_food_batch(
            request=SimpleNamespace(headers={}),
            files=files,
            locale="vi",
            current_user=SimpleNamespace(id="user-1"),
            db=object(),
        )
    assert raised.value.status_code == 422
    assert raised.value.detail["code"] == "invalid_batch_size"


@pytest.mark.asyncio
async def test_batch_scan_with_insufficient_quota_never_calls_ai(monkeypatch):
    called = False

    @asynccontextmanager
    async def denied_quota(_db, **_kwargs):
        raise usage_service.UsageLimitExceeded(
            pool_type=UsagePoolType.NUTRITION_SCAN,
            plan_key="free",
            limit=5,
            used=4,
            reset_at=ai_scan.datetime(2026, 9, 12, tzinfo=ai_scan.timezone.utc),
        )
        yield

    async def should_not_analyze(**_kwargs):
        nonlocal called
        called = True

    monkeypatch.setattr(ai_scan, "quota_reservation", denied_quota)
    monkeypatch.setattr(ai_scan, "_analyze_and_store_scan", should_not_analyze)

    with pytest.raises(usage_service.UsageLimitExceeded) as raised:
        await ai_scan.scan_food_batch(
            request=SimpleNamespace(headers={}),
            files=[
                UploadFile(filename="one.jpg", file=BytesIO(b"food"), headers={"content-type": "image/jpeg"}),
                UploadFile(filename="two.jpg", file=BytesIO(b"food"), headers={"content-type": "image/jpeg"}),
            ],
            locale="vi",
            current_user=SimpleNamespace(id="user-1"),
            db=object(),
        )

    assert raised.value.status_code == 429
    assert raised.value.detail["remaining"] == 1
    assert called is False


@pytest.mark.asyncio
async def test_confirm_scan_creates_a_real_food_log_object_before_reporting_success():
    scan = SimpleNamespace(
        id="scan-1",
        is_confirmed=False,
        confirmed_food_id=None,
        image_url="data:image/jpeg;base64,food",
        vn_food_id=None,
        ai_result=None,
    )
    food = SimpleNamespace(
        id="food-1",
        calories_per_100g=130,
        protein_g=2.7,
        carbs_g=28,
        fat_g=0.3,
    )

    class Result:
        def __init__(self, value):
            self.value = value

        def scalar_one_or_none(self):
            return self.value

    class FakeDb:
        def __init__(self):
            self.results = iter([scan, food])
            self.added = []

        async def execute(self, _query):
            return Result(next(self.results))

        def add(self, value):
            self.added.append(value)

        async def flush(self):
            return None

    db = FakeDb()
    response = await ai_scan.confirm_scan(
        body=ConfirmScanRequest(
            scan_id="scan-1",
            food_id="food-1",
            quantity_g=150,
            meal_type="lunch",
            logged_at=ai_scan.datetime(2026, 9, 11, tzinfo=ai_scan.timezone.utc),
        ),
        current_user=SimpleNamespace(id="user-1"),
        db=db,
    )

    logs = [value for value in db.added if isinstance(value, FoodLog)]
    assert len(logs) == 1
    assert logs[0].calories_total == pytest.approx(195)
    assert response["food_log_id"] == logs[0].id
    assert scan.is_confirmed is True


@pytest.mark.asyncio
async def test_confirm_scan_rejects_legacy_incomplete_nutrition_before_diary_insert():
    scan = SimpleNamespace(
        id="scan-legacy",
        is_confirmed=False,
        confirmed_food_id=None,
        image_url="data:image/jpeg;base64,legacy",
        vn_food_id=None,
        ai_result={
            "food_name": "Chè Thái",
            "confidence": 0.9,
            "estimated_quantity_g": 200,
            "calories_per_100g": 0,
            "protein_g": 0,
            "carbs_g": 0,
            "fat_g": 0,
        },
    )

    class Result:
        def scalar_one_or_none(self):
            return scan

    class FakeDb:
        async def execute(self, _query):
            return Result()

    with pytest.raises(HTTPException) as raised:
        await ai_scan.confirm_scan(
            body=ConfirmScanRequest(scan_id="scan-legacy", quantity_g=200, meal_type="lunch"),
            current_user=SimpleNamespace(id="user-1"),
            db=FakeDb(),
        )

    assert raised.value.status_code == 422
    assert raised.value.detail == "nutrition_incomplete"


@pytest.mark.asyncio
async def test_confirm_scan_is_idempotent_after_first_diary_write():
    existing_scan = SimpleNamespace(
        id="scan-1",
        is_confirmed=True,
        confirmed_food_id="food-1",
        image_url="data:image/jpeg;base64,food",
    )
    existing_log = SimpleNamespace(
        id="log-1",
        logged_at=ai_scan.datetime(2026, 9, 11, tzinfo=ai_scan.timezone.utc),
    )

    class Result:
        def __init__(self, value):
            self.value = value

        def scalar_one_or_none(self):
            return self.value

    class FakeDb:
        def __init__(self):
            self.results = iter([existing_scan, existing_log])

        async def execute(self, _query):
            return Result(next(self.results))

    response = await ai_scan.confirm_scan(
        body=ConfirmScanRequest(scan_id="scan-1", quantity_g=100, meal_type="lunch"),
        current_user=SimpleNamespace(id="user-1"),
        db=FakeDb(),
    )

    assert response["food_log_id"] == "log-1"
    assert response["food_id"] == "food-1"
    assert "đã được lưu" in response["message"]


@pytest.mark.asyncio
async def test_analyze_and_store_scan_uses_openai_vision_directly(monkeypatch):
    called = {"vision": False}

    async def fake_analyze(image_url: str, locale: str = "vi") -> AIScanResult:
        called["vision"] = True
        assert image_url.startswith("data:image/jpeg;base64,")
        assert locale == "vi"
        return AIScanResult(
            food_name="Phở bò",
            food_name_vi="Phở bò",
            confidence=0.91,
            estimated_quantity_g=450,
            calories_per_100g=105,
            protein_g=7.2,
            carbs_g=11.5,
            fat_g=3.0,
        )

    class FakeDb:
        def __init__(self):
            self.added = []

        def add(self, value):
            self.added.append(value)

        async def flush(self):
            return None

    monkeypatch.setattr(ai_scan, "analyze_food_image", fake_analyze)

    response, credit_cost, matched_local_model = await ai_scan._analyze_and_store_scan(
        request=SimpleNamespace(headers={}, app=SimpleNamespace(state=SimpleNamespace())),
        db=FakeDb(),
        image_bytes=b"fake-image-bytes",
        content_type="image/jpeg",
        locale="vi",
        current_user=SimpleNamespace(id="user-1"),
        daily_scans_used=1,
        daily_scans_limit=5,
    )

    assert called["vision"] is True
    assert response.model_used == "gpt4o"
    assert response.vn_food_id is None
    assert response.result.serving_size_g == 450
    assert credit_cost == 10.0
    assert matched_local_model is False
    assert "torch" not in sys.modules


@pytest.mark.asyncio
async def test_resolve_confirmed_food_ignores_legacy_vn_food_id_and_has_no_vn_lookup():
    assert not hasattr(ai_scan, "_get_or_create_food_from_vn_database")
    assert not hasattr(ai_scan, "FoodDatabaseVN")

    scan = SimpleNamespace(
        id="scan-legacy-vn",
        vn_food_id=12,
        ai_result={
            "food_name": "Phở bò",
            "food_name_vi": "Phở bò",
            "confidence": 0.92,
            "estimated_quantity_g": 400,
            "calories_per_100g": 110,
            "protein_g": 7.0,
            "carbs_g": 12.0,
            "fat_g": 3.5,
        },
    )

    class Result:
        def scalar_one_or_none(self):
            return None

    class FakeDb:
        def __init__(self):
            self.queries = 0
            self.added = []

        async def execute(self, query):
            self.queries += 1
            assert "food_database_vn" not in str(query).lower()
            return Result()

        def add(self, value):
            self.added.append(value)

        async def flush(self):
            return None

    db = FakeDb()
    food = await ai_scan._resolve_confirmed_food(
        db,
        scan,
        None,
        ai_scan.datetime(2026, 12, 31, tzinfo=ai_scan.timezone.utc),
    )

    assert db.queries == 1
    assert food.source == FoodSource.AI_GENERATED
    assert food.vn_food_id is None
    assert food.calories_per_100g == 110


@pytest.mark.asyncio
async def test_multi_item_vision_parse_counts_units_clamps_anchors_and_sums_plate(monkeypatch):
    payload = {
        "items": [
            {
                "item_id": "item_1",
                "food_name": "Mac and cheese",
                "food_name_vi": "Nui phô mai (Mac & Cheese)",
                "count": 1,
                "unit_label": "serving",
                "unit_label_vi": "phần",
                "confidence": 0.92,
                "estimated_quantity_g": 150,
                "calories_per_100g": 180,
                "protein_g": 7.0,
                "carbs_g": 20.0,
                "fat_g": 8.0,
                "fiber_g": 1.2,
                "anchor_x": 0.01,
                "anchor_y": 0.25,
                "vitamins": {"vitamin_a_mcg": 120, "vitamin_c_mg": None},
                "minerals": {"calcium_mg": 180, "iron_mg": 1.1},
            },
            {
                "item_id": "item_2",
                "food_name": "Korean fried chicken",
                "food_name_vi": "Gà rán sốt Hàn Quốc",
                "count": 2,
                "unit_label": "piece",
                "unit_label_vi": "miếng",
                "confidence": 0.95,
                "estimated_quantity_g": 200,
                "calories_per_100g": 260,
                "protein_g": 18.0,
                "carbs_g": 12.0,
                "fat_g": 15.0,
                "fiber_g": 0.5,
                "anchor_x": 0.62,
                "anchor_y": 0.35,
                "vitamins": {"vitamin_a_mcg": None, "vitamin_c_mg": 2.0},
                "minerals": {"calcium_mg": 25, "iron_mg": 1.3},
            },
            {
                "item_id": "item_3",
                "food_name": "Cheese sweet potato fries",
                "food_name_vi": "Khoai lang lắc phô mai",
                "count": 1,
                "unit_label": "serving",
                "unit_label_vi": "phần",
                "confidence": 0.88,
                "estimated_quantity_g": 100,
                "calories_per_100g": 220,
                "protein_g": 3.0,
                "carbs_g": 32.0,
                "fat_g": 9.0,
                "fiber_g": 3.0,
                "anchor_x": 0.30,
                "anchor_y": 0.72,
                "vitamins": {"vitamin_a_mcg": 400, "vitamin_c_mg": 10.0},
                "minerals": {"calcium_mg": 60, "iron_mg": 0.8},
            },
            {
                "item_id": "item_4",
                "food_name": "Egg tart",
                "food_name_vi": "Tart trứng",
                "count": 1,
                "unit_label": "tart",
                "unit_label_vi": "cái",
                "confidence": 0.94,
                "estimated_quantity_g": 50,
                "calories_per_100g": 290,
                "protein_g": 6.0,
                "carbs_g": 28.0,
                "fat_g": 17.0,
                "fiber_g": 0.4,
                "anchor_x": 0.99,
                "anchor_y": 0.99,
                "vitamins": {"vitamin_a_mcg": 90, "vitamin_c_mg": None},
                "minerals": {"calcium_mg": 55, "iron_mg": 0.9},
            },
        ],
        "alternatives": [],
    }

    class FakeCompletions:
        async def create(self, **_kwargs):
            return SimpleNamespace(
                choices=[SimpleNamespace(message=SimpleNamespace(content=json.dumps(payload)))]
            )

    monkeypatch.setattr(
        ai_service,
        "AsyncOpenAI",
        lambda **_kwargs: SimpleNamespace(chat=SimpleNamespace(completions=FakeCompletions())),
    )
    monkeypatch.setattr(ai_service.settings, "AI_SCAN_OPENAI_FALLBACK_ENABLED", True)
    monkeypatch.setattr(ai_service.settings, "OPENAI_API_KEY", "sk-test")

    result = await ai_service.analyze_food_image("data:image/jpeg;base64,plate", locale="vi")

    assert len(result.items) == 4
    assert result.items[1].count == 2
    assert result.items[1].unit_label_vi == "miếng"
    assert result.items[0].anchor_x == pytest.approx(0.06)
    assert result.items[3].anchor_x == pytest.approx(0.94)
    assert result.items[3].anchor_y == pytest.approx(0.94)
    assert result.estimated_quantity_g == pytest.approx(500.0)
    expected_total_kcal = 150 * 1.8 + 200 * 2.6 + 100 * 2.2 + 50 * 2.9
    actual_total_kcal = result.calories_per_100g * (result.estimated_quantity_g / 100.0)
    assert actual_total_kcal == pytest.approx(expected_total_kcal, abs=0.2)
    assert result.vitamins["vitamin_d_mcg"] is None
    assert "+2 món" in result.food_name_vi


@pytest.mark.asyncio
async def test_confirm_scan_selected_items_requires_premium_for_free_user(monkeypatch):
    scan = SimpleNamespace(
        id="scan-multi",
        is_confirmed=False,
        confirmed_food_id=None,
        image_url="data:image/jpeg;base64,plate",
        ai_result={
            "items": [
                {
                    "item_id": "item_1",
                    "food_name": "Korean chicken",
                    "food_name_vi": "Gà sốt Hàn Quốc",
                    "count": 2,
                    "unit_label_vi": "miếng",
                    "estimated_quantity_g": 180,
                    "calories_per_100g": 260,
                    "protein_g": 18,
                    "carbs_g": 12,
                    "fat_g": 15,
                    "fiber_g": 0.5,
                }
            ]
        },
    )

    class Result:
        def scalar_one_or_none(self):
            return scan

    class FakeDb:
        async def execute(self, _query):
            return Result()

    async def fake_plan(_db, _uid):
        return SimpleNamespace(is_premium=False)

    monkeypatch.setattr(ai_scan, "resolve_effective_plan", fake_plan)

    with pytest.raises(HTTPException) as raised:
        await ai_scan.confirm_scan(
            body=ConfirmScanRequest(
                scan_id="scan-multi",
                quantity_g=180,
                meal_type="dinner",
                selected_items=[ConfirmScanItemInput(item_id="item_1", quantity_g=180, count=2)],
            ),
            current_user=SimpleNamespace(id="user-free"),
            db=FakeDb(),
        )

    assert raised.value.status_code == 403
    assert raised.value.detail["error"] == "premium_required"


@pytest.mark.asyncio
async def test_confirm_scan_selected_items_logs_each_item_for_premium(monkeypatch):
    scan = SimpleNamespace(
        id="scan-multi-pro",
        is_confirmed=False,
        confirmed_food_id=None,
        image_url="data:image/jpeg;base64,plate",
        ai_result={
            "items": [
                {
                    "item_id": "item_1",
                    "food_name": "Korean chicken",
                    "food_name_vi": "Gà sốt Hàn Quốc",
                    "count": 2,
                    "unit_label_vi": "miếng",
                    "estimated_quantity_g": 180,
                    "calories_per_100g": 250,
                    "protein_g": 18,
                    "carbs_g": 10,
                    "fat_g": 14,
                    "fiber_g": 0.5,
                    "vitamins": {"vitamin_c_mg": 2.0},
                    "minerals": {"iron_mg": 1.2},
                },
                {
                    "item_id": "item_2",
                    "food_name": "Egg tart",
                    "food_name_vi": "Tart trứng",
                    "count": 1,
                    "unit_label_vi": "cái",
                    "estimated_quantity_g": 55,
                    "calories_per_100g": 290,
                    "protein_g": 6,
                    "carbs_g": 28,
                    "fat_g": 17,
                    "fiber_g": 0.4,
                    "minerals": {"calcium_mg": 50},
                },
            ]
        },
    )

    class Result:
        def __init__(self, value):
            self.value = value

        def scalar_one_or_none(self):
            return self.value

    class FakeDb:
        def __init__(self):
            self.results = iter([scan, None, None])
            self.added = []

        async def execute(self, _query):
            return Result(next(self.results))

        def add(self, value):
            self.added.append(value)

        async def flush(self):
            return None

    async def fake_plan(_db, _uid):
        return SimpleNamespace(is_premium=True)

    monkeypatch.setattr(ai_scan, "resolve_effective_plan", fake_plan)
    db = FakeDb()
    response = await ai_scan.confirm_scan(
        body=ConfirmScanRequest(
            scan_id="scan-multi-pro",
            quantity_g=235,
            meal_type="dinner",
            selected_items=[
                ConfirmScanItemInput(item_id="item_1", quantity_g=180, count=2),
                ConfirmScanItemInput(item_id="item_2", quantity_g=55, count=1),
            ],
        ),
        current_user=SimpleNamespace(id="user-pro"),
        db=db,
    )

    logs = [obj for obj in db.added if isinstance(obj, FoodLog)]
    assert len(logs) == 2
    assert response["items_logged"] == 2
    assert logs[0].note == "2 miếng"
    assert logs[0].calories_total == pytest.approx(450.0)
    assert logs[0].fiber_total_g == pytest.approx(0.9)
    assert logs[0].nutrients_snapshot["vitamin_c_mg"]["unit"] == "mg"
    assert logs[1].note == "1 cái"
    assert logs[1].calories_total == pytest.approx(159.5)
    assert scan.is_confirmed is True
