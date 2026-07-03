from __future__ import annotations

import csv
import os
from pathlib import Path
from typing import Any

import psycopg2


EXPECTED_ROWS = 54
ROOT_DIR = Path(__file__).resolve().parents[1]
CSV_PATH = ROOT_DIR / "data" / "vn_food_nutrition.csv"
ENV_PATH = ROOT_DIR / ".env"

REQUIRED_COLUMNS = {
    "pth_class_index",
    "pth_class_name",
    "name_vi",
    "name_en",
    "calories_per_100g",
    "protein_g",
    "carbs_g",
    "fat_g",
    "fiber_g",
    "serving_size_g",
}

UPSERT_SQL = """
INSERT INTO food_database_vn (
    pth_class_index,
    pth_class_name,
    name_vi,
    name_en,
    calories_per_100g,
    protein_g,
    carbs_g,
    fat_g,
    fiber_g,
    serving_size_g,
    is_active,
    updated_at
) VALUES (
    %(pth_class_index)s,
    %(pth_class_name)s,
    %(name_vi)s,
    %(name_en)s,
    %(calories_per_100g)s,
    %(protein_g)s,
    %(carbs_g)s,
    %(fat_g)s,
    %(fiber_g)s,
    %(serving_size_g)s,
    TRUE,
    NOW()
)
ON CONFLICT (pth_class_index) DO UPDATE SET
    pth_class_name = EXCLUDED.pth_class_name,
    name_vi = EXCLUDED.name_vi,
    name_en = EXCLUDED.name_en,
    calories_per_100g = EXCLUDED.calories_per_100g,
    protein_g = EXCLUDED.protein_g,
    carbs_g = EXCLUDED.carbs_g,
    fat_g = EXCLUDED.fat_g,
    fiber_g = EXCLUDED.fiber_g,
    serving_size_g = EXCLUDED.serving_size_g,
    is_active = TRUE,
    updated_at = NOW()
"""


def load_env_database_url() -> str:
    database_url = os.getenv("DATABASE_URL")
    if database_url:
        return normalize_database_url(database_url)

    if ENV_PATH.exists():
        with ENV_PATH.open("r", encoding="utf-8") as env_file:
            for line in env_file:
                stripped = line.strip()
                if not stripped or stripped.startswith("#") or "=" not in stripped:
                    continue
                key, value = stripped.split("=", 1)
                if key.strip() == "DATABASE_URL":
                    return normalize_database_url(value.strip().strip('"').strip("'"))

    raise RuntimeError("DATABASE_URL is not configured")


def normalize_database_url(database_url: str) -> str:
    replacements = {
        "postgresql+asyncpg://": "postgresql://",
        "postgresql+psycopg2://": "postgresql://",
    }
    for prefix, replacement in replacements.items():
        if database_url.startswith(prefix):
            return database_url.replace(prefix, replacement, 1)
    return database_url


def parse_float(row: dict[str, str], column: str) -> float:
    value = row[column].strip()
    if not value:
        return 0.0
    return float(value)


def parse_row(row: dict[str, str]) -> dict[str, Any]:
    return {
        "pth_class_index": int(row["pth_class_index"]),
        "pth_class_name": row["pth_class_name"].strip(),
        "name_vi": row["name_vi"].strip(),
        "name_en": row["name_en"].strip() or None,
        "calories_per_100g": parse_float(row, "calories_per_100g"),
        "protein_g": parse_float(row, "protein_g"),
        "carbs_g": parse_float(row, "carbs_g"),
        "fat_g": parse_float(row, "fat_g"),
        "fiber_g": parse_float(row, "fiber_g"),
        "serving_size_g": parse_float(row, "serving_size_g"),
    }


def load_food_rows() -> list[dict[str, Any]]:
    if not CSV_PATH.exists():
        raise FileNotFoundError(f"CSV file not found: {CSV_PATH}")

    with CSV_PATH.open("r", encoding="utf-8-sig", newline="") as csv_file:
        reader = csv.DictReader(csv_file)
        if reader.fieldnames is None:
            raise RuntimeError("CSV header is missing")

        missing_columns = REQUIRED_COLUMNS.difference(reader.fieldnames)
        if missing_columns:
            missing = ", ".join(sorted(missing_columns))
            raise RuntimeError(f"CSV missing required columns: {missing}")

        return [parse_row(row) for row in reader]


def seed_foods() -> int:
    rows = load_food_rows()
    database_url = load_env_database_url()

    with psycopg2.connect(database_url) as connection:
        with connection.cursor() as cursor:
            for row in rows:
                cursor.execute(UPSERT_SQL, row)

    return len(rows)


def main() -> None:
    seeded_count = seed_foods()
    print(f"✅ Seeded {seeded_count}/{EXPECTED_ROWS} món")
    print("✅ Hoàn tất seed food_database_vn")


if __name__ == "__main__":
    main()
