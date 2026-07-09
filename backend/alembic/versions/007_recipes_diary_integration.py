"""recipes diary integration

Revision ID: 007
Revises: 006
Create Date: 2026-07-07 00:00:00.000000
"""

from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects import postgresql

revision = "007"
down_revision = "006"
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.drop_index("ix_recipes_is_public", table_name="recipes")
    op.alter_column(
        "recipes",
        "title",
        new_column_name="name",
        existing_type=sa.String(length=255),
        existing_nullable=False,
    )
    op.add_column("recipes", sa.Column("calories_per_serving", sa.Float(), nullable=True))
    op.add_column("recipes", sa.Column("protein_per_serving_g", sa.Float(), nullable=True))
    op.add_column("recipes", sa.Column("carbs_per_serving_g", sa.Float(), nullable=True))
    op.add_column("recipes", sa.Column("fat_per_serving_g", sa.Float(), nullable=True))
    op.execute(
        """
        UPDATE recipes
        SET
            calories_per_serving = COALESCE(
                NULLIF(nutrition_per_serving->>'calories_per_serving', '')::float,
                NULLIF(nutrition_per_serving->>'calories', '')::float,
                1.0
            ),
            protein_per_serving_g = COALESCE(
                NULLIF(nutrition_per_serving->>'protein_per_serving_g', '')::float,
                NULLIF(nutrition_per_serving->>'protein_g', '')::float,
                0.0
            ),
            carbs_per_serving_g = COALESCE(
                NULLIF(nutrition_per_serving->>'carbs_per_serving_g', '')::float,
                NULLIF(nutrition_per_serving->>'carbs_g', '')::float,
                0.0
            ),
            fat_per_serving_g = COALESCE(
                NULLIF(nutrition_per_serving->>'fat_per_serving_g', '')::float,
                NULLIF(nutrition_per_serving->>'fat_g', '')::float,
                0.0
            )
        """
    )
    op.alter_column("recipes", "calories_per_serving", nullable=False)
    op.alter_column("recipes", "protein_per_serving_g", nullable=False)
    op.alter_column("recipes", "carbs_per_serving_g", nullable=False)
    op.alter_column("recipes", "fat_per_serving_g", nullable=False)

    op.create_table(
        "recipe_ingredients",
        sa.Column("id", postgresql.UUID(as_uuid=False), primary_key=True),
        sa.Column(
            "recipe_id",
            postgresql.UUID(as_uuid=False),
            sa.ForeignKey("recipes.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column("ingredient_text", sa.String(length=500), nullable=False),
        sa.Column("sort_order", sa.Integer(), nullable=False, server_default="0"),
    )
    op.create_index("ix_recipe_ingredients_recipe_id", "recipe_ingredients", ["recipe_id"])
    op.execute(
        """
        INSERT INTO recipe_ingredients (id, recipe_id, ingredient_text, sort_order)
        SELECT
            md5(random()::text || clock_timestamp()::text)::uuid,
            recipes.id,
            CASE
                WHEN jsonb_typeof(item.value) = 'string' THEN trim(both '"' from item.value::text)
                ELSE COALESCE(
                    item.value->>'ingredient_text',
                    item.value->>'text',
                    item.value->>'name',
                    item.value::text
                )
            END,
            item.ordinality::int - 1
        FROM recipes
        CROSS JOIN LATERAL jsonb_array_elements(
            CASE
                WHEN jsonb_typeof(recipes.ingredients) = 'array' THEN recipes.ingredients
                ELSE '[]'::jsonb
            END
        ) WITH ORDINALITY AS item(value, ordinality)
        WHERE recipes.ingredients IS NOT NULL
        """
    )
    op.drop_column("recipes", "ingredients")
    op.drop_column("recipes", "nutrition_per_serving")
    op.drop_column("recipes", "is_public")
    op.drop_column("recipes", "prep_time_min")
    op.drop_column("recipes", "cook_time_min")
    op.drop_column("recipes", "tags")
    op.drop_column("recipes", "cuisine_type")

    op.add_column("food_logs", sa.Column("recipe_id", postgresql.UUID(as_uuid=False), nullable=True))
    op.add_column("food_logs", sa.Column("servings_logged", sa.Float(), nullable=True))
    op.alter_column(
        "food_logs",
        "food_id",
        existing_type=postgresql.UUID(as_uuid=False),
        nullable=True,
    )
    op.create_index("ix_food_logs_recipe_id", "food_logs", ["recipe_id"])
    op.create_foreign_key(
        "fk_food_logs_recipe_id_recipes",
        "food_logs",
        "recipes",
        ["recipe_id"],
        ["id"],
        ondelete="SET NULL",
    )
    op.create_check_constraint(
        "ck_food_logs_source_xor",
        "food_logs",
        "(food_id IS NOT NULL AND recipe_id IS NULL) "
        "OR (food_id IS NULL AND recipe_id IS NOT NULL) "
        "OR (food_id IS NULL AND recipe_id IS NULL AND servings_logged IS NOT NULL)",
    )


def downgrade() -> None:
    op.drop_constraint("ck_food_logs_source_xor", "food_logs", type_="check")
    op.drop_constraint("fk_food_logs_recipe_id_recipes", "food_logs", type_="foreignkey")
    op.drop_index("ix_food_logs_recipe_id", table_name="food_logs")
    op.drop_column("food_logs", "servings_logged")
    op.drop_column("food_logs", "recipe_id")
    # Destructive downgrade: recipe-backed logs have no food_id, so they must be removed
    # before restoring the legacy NOT NULL food_id constraint.
    op.execute("DELETE FROM food_logs WHERE food_id IS NULL")
    op.alter_column(
        "food_logs",
        "food_id",
        existing_type=postgresql.UUID(as_uuid=False),
        nullable=False,
    )

    op.add_column("recipes", sa.Column("title", sa.String(length=255), nullable=True))
    op.execute("UPDATE recipes SET title = name")
    op.alter_column("recipes", "title", nullable=False)
    op.add_column("recipes", sa.Column("ingredients", postgresql.JSONB(), nullable=True))
    op.execute(
        """
        UPDATE recipes
        SET ingredients = ingredient_rows.ingredients
        FROM (
            SELECT
                recipe_id,
                jsonb_agg(
                    jsonb_build_object('ingredient_text', ingredient_text, 'sort_order', sort_order)
                    ORDER BY sort_order
                ) AS ingredients
            FROM recipe_ingredients
            GROUP BY recipe_id
        ) AS ingredient_rows
        WHERE recipes.id = ingredient_rows.recipe_id
        """
    )
    op.add_column("recipes", sa.Column("nutrition_per_serving", postgresql.JSONB(), nullable=True))
    op.execute(
        """
        UPDATE recipes
        SET nutrition_per_serving = jsonb_build_object(
            'calories_per_serving', calories_per_serving,
            'protein_per_serving_g', protein_per_serving_g,
            'carbs_per_serving_g', carbs_per_serving_g,
            'fat_per_serving_g', fat_per_serving_g
        )
        """
    )
    op.add_column("recipes", sa.Column("is_public", sa.Boolean(), nullable=False, server_default="false"))
    op.add_column("recipes", sa.Column("prep_time_min", sa.Integer(), nullable=True))
    op.add_column("recipes", sa.Column("cook_time_min", sa.Integer(), nullable=True))
    op.add_column("recipes", sa.Column("tags", postgresql.JSONB(), nullable=True))
    op.add_column(
        "recipes",
        sa.Column(
            "cuisine_type",
            postgresql.ENUM("vietnamese", "asian", "international", name="cuisine_type", create_type=False),
            nullable=True,
        ),
    )
    op.create_index("ix_recipes_is_public", "recipes", ["is_public"])

    op.drop_index("ix_recipe_ingredients_recipe_id", table_name="recipe_ingredients")
    op.drop_table("recipe_ingredients")
    op.drop_column("recipes", "fat_per_serving_g")
    op.drop_column("recipes", "carbs_per_serving_g")
    op.drop_column("recipes", "protein_per_serving_g")
    op.drop_column("recipes", "calories_per_serving")
    op.drop_column("recipes", "name")
