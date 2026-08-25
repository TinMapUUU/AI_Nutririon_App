import pytest

from app.core.config import Settings


@pytest.mark.parametrize(
    ("database_url", "expected"),
    [
        (
            "postgresql://user:pass@host/db",
            "postgresql+asyncpg://user:pass@host/db",
        ),
        (
            "postgres://user:pass@host/db",
            "postgresql+asyncpg://user:pass@host/db",
        ),
        (
            "postgresql+asyncpg://user:pass@host/db",
            "postgresql+asyncpg://user:pass@host/db",
        ),
    ],
)
def test_database_url_normalization(database_url: str, expected: str) -> None:
    settings = Settings(DATABASE_URL=database_url, _env_file=None)

    assert settings.DATABASE_URL == expected
