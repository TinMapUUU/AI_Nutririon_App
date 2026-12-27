from datetime import date, datetime, timezone
from zoneinfo import ZoneInfo, available_timezones

from fastapi import Header


DEFAULT_TIMEZONE_NAME = "Asia/Ho_Chi_Minh"
DEFAULT_TIMEZONE = ZoneInfo(DEFAULT_TIMEZONE_NAME)
AVAILABLE_TIMEZONES = frozenset(available_timezones())


def resolve_request_timezone(x_timezone: str | None) -> tuple[str, ZoneInfo]:
    """Validate an incoming IANA timezone identifier safely.

    Always falls back to Asia/Ho_Chi_Minh when missing or invalid so untrusted
    header values are never interpolated into PostgreSQL timezone().
    """
    if isinstance(x_timezone, str):
        candidate = x_timezone.strip()
        if candidate and candidate in AVAILABLE_TIMEZONES:
            return candidate, ZoneInfo(candidate)
    return DEFAULT_TIMEZONE_NAME, DEFAULT_TIMEZONE


def local_today(tz: ZoneInfo | timezone = DEFAULT_TIMEZONE) -> date:
    return datetime.now(tz).date()


def get_request_timezone(
    x_timezone: str | None = Header(default=None, alias="X-Timezone"),
) -> tuple[str, ZoneInfo]:
    return resolve_request_timezone(x_timezone)
