from datetime import datetime, timezone
from types import SimpleNamespace

import pytest
from fastapi import HTTPException

from app.models.food import FoodSource
from app.services.device_session_service import _is_email_otp_after_challenge, assert_loaded_active_device, hash_device_id
from app.services.nutrition_service import aggregate_micronutrients, build_food_nutrient_snapshot, sum_macros


def test_verified_food_snapshot_preserves_units_and_scales_from_100g():
    food = SimpleNamespace(
        source=FoodSource.VN_DATABASE,
        is_verified=True,
        sodium_mg=240,
        nutrients_per_100={
            "iron": {"amount": 2.5, "unit": "mg", "basis_amount": 100, "basis_unit": "g", "source": "vn_database"},
        },
    )

    snapshot = build_food_nutrient_snapshot(food, 50)

    assert snapshot["iron"] == {"amount": 1.25, "unit": "mg", "source": "vn_database"}
    assert snapshot["sodium"]["amount"] == 120


def test_unverified_ai_food_does_not_create_micronutrient_snapshot():
    food = SimpleNamespace(
        source=FoodSource.AI_GENERATED,
        is_verified=False,
        sodium_mg=500,
        nutrients_per_100={"iron": {"amount": 9, "unit": "mg", "source": "ai"}},
    )

    assert build_food_nutrient_snapshot(food, 100) == {}


def test_daily_aggregation_reports_coverage_without_inferring_missing_values():
    logs = [
        SimpleNamespace(
            nutrients_snapshot={"iron": {"amount": 1.2, "unit": "mg", "source": "vn_database"}},
            food=None,
            recipe=None,
            calories_total=200,
            protein_total_g=10,
            carbs_total_g=20,
            fat_total_g=5,
            fiber_total_g=3,
        ),
        SimpleNamespace(
            nutrients_snapshot=None,
            food=None,
            recipe=None,
            calories_total=100,
            protein_total_g=5,
            carbs_total_g=10,
            fat_total_g=2,
            fiber_total_g=None,
        ),
    ]

    nutrients, coverage, covered = aggregate_micronutrients(logs)

    assert nutrients[0]["key"] == "iron"
    assert coverage == 0.5
    assert covered == 1
    assert sum_macros(logs)["fiber"] == 3


def test_device_transfer_requires_email_otp_issued_after_challenge():
    challenge = SimpleNamespace(created_at=datetime(2026, 8, 20, 1, 0, tzinfo=timezone.utc))
    after = int(datetime(2026, 8, 20, 1, 1, tzinfo=timezone.utc).timestamp())
    before = int(datetime(2026, 8, 20, 0, 59, tzinfo=timezone.utc).timestamp())

    assert _is_email_otp_after_challenge({"amr": [{"method": "otp"}], "iat": after}, challenge)
    assert not _is_email_otp_after_challenge({"amr": [{"method": "password"}], "iat": after}, challenge)
    assert not _is_email_otp_after_challenge({"amr": [{"method": "otp"}], "iat": before}, challenge)
    assert hash_device_id("device-a") != hash_device_id("device-b")


def test_active_device_rejects_a_different_device_with_stable_error_code():
    active = SimpleNamespace(
        device_hash=hash_device_id("device-a"),
        last_seen_at=datetime.now(timezone.utc),
    )

    assert_loaded_active_device(active, "device-a")
    with pytest.raises(HTTPException) as raised:
        assert_loaded_active_device(active, "device-b")

    assert raised.value.status_code == 409
    assert raised.value.detail["error"] == "device_transfer_required"
