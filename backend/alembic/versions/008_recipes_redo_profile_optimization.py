"""recipes redo profile optimization

Revision ID: 008
Revises: 007
Create Date: 2026-07-09 00:00:00.000000
"""

from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects import postgresql

revision = "008"
down_revision = "007"
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.alter_column(
        "recipes",
        "name",
        new_column_name="label",
        existing_type=sa.String(length=255),
        existing_nullable=False,
    )
    op.add_column("recipes", sa.Column("pinned", sa.Boolean(), nullable=False, server_default=sa.text("false")))
    op.add_column("recipes", sa.Column("source", sa.String(length=10), nullable=False, server_default="url"))
    op.add_column("recipes", sa.Column("cook_time_minutes", sa.Integer(), nullable=True))
    op.add_column("recipes", sa.Column("kcal", sa.Float(), nullable=True))
    op.add_column("recipes", sa.Column("recipe_text", sa.Text(), nullable=True))
    op.add_column("recipes", sa.Column("note", sa.Text(), nullable=True))

    op.execute(
        """
        UPDATE recipes
        SET
            kcal = COALESCE(calories_per_serving, 0),
            cook_time_minutes = NULL
        """
    )
    op.execute(
        """
        WITH ingredient_rows AS (
            SELECT
                recipe_id,
                string_agg('- ' || ingredient_text, E'\n' ORDER BY sort_order) AS ingredients_text
            FROM recipe_ingredients
            GROUP BY recipe_id
        )
        UPDATE recipes
        SET recipe_text = btrim(
            concat_ws(
                E'\n\n',
                CASE
                    WHEN ingredient_rows.ingredients_text IS NOT NULL
                    THEN 'Nguyên liệu:' || E'\n' || ingredient_rows.ingredients_text
                    ELSE NULL
                END,
                CASE
                    WHEN recipes.instructions IS NOT NULL AND btrim(recipes.instructions) <> ''
                    THEN 'Cách làm:' || E'\n' || recipes.instructions
                    ELSE NULL
                END
            )
        )
        FROM ingredient_rows
        WHERE recipes.id = ingredient_rows.recipe_id
        """
    )
    op.execute(
        """
        UPDATE recipes
        SET recipe_text = COALESCE(NULLIF(btrim(instructions), ''), NULLIF(btrim(description), ''), label)
        WHERE recipe_text IS NULL OR btrim(recipe_text) = ''
        """
    )
    op.alter_column("recipes", "kcal", nullable=False)
    op.alter_column("recipes", "recipe_text", nullable=False)
    op.create_check_constraint("ck_recipes_source", "recipes", "source IN ('url', 'image')")
    op.create_index("ix_recipes_user_pinned_updated", "recipes", ["user_id", "pinned", "updated_at"])

    op.drop_index("ix_recipe_ingredients_recipe_id", table_name="recipe_ingredients")
    op.drop_table("recipe_ingredients")
    op.drop_column("recipes", "description")
    op.drop_column("recipes", "instructions")
    op.drop_column("recipes", "fat_per_serving_g")
    op.drop_column("recipes", "carbs_per_serving_g")
    op.drop_column("recipes", "protein_per_serving_g")
    op.drop_column("recipes", "calories_per_serving")


def downgrade() -> None:
    op.add_column("recipes", sa.Column("description", sa.Text(), nullable=True))
    op.add_column("recipes", sa.Column("instructions", sa.Text(), nullable=True))
    op.add_column("recipes", sa.Column("calories_per_serving", sa.Float(), nullable=True))
    op.add_column("recipes", sa.Column("protein_per_serving_g", sa.Float(), nullable=True))
    op.add_column("recipes", sa.Column("carbs_per_serving_g", sa.Float(), nullable=True))
    op.add_column("recipes", sa.Column("fat_per_serving_g", sa.Float(), nullable=True))
    op.execute(
        """
        UPDATE recipes
        SET
            instructions = recipe_text,
            calories_per_serving = kcal,
            protein_per_serving_g = 0,
            carbs_per_serving_g = 0,
            fat_per_serving_g = 0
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

    op.drop_index("ix_recipes_user_pinned_updated", table_name="recipes")
    op.drop_constraint("ck_recipes_source", "recipes", type_="check")
    op.drop_column("recipes", "note")
    op.drop_column("recipes", "recipe_text")
    op.drop_column("recipes", "kcal")
    op.drop_column("recipes", "cook_time_minutes")
    op.drop_column("recipes", "source")
    op.drop_column("recipes", "pinned")
    op.alter_column(
        "recipes",
        "label",
        new_column_name="name",
        existing_type=sa.String(length=255),
        existing_nullable=False,
    )
