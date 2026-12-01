import datetime

UTC = datetime.timezone.utc


def utc_now() -> datetime.datetime:
    return datetime.datetime.now(UTC)


def as_utc(value: datetime.datetime) -> datetime.datetime:
    """把可能没有时区信息的时间按 UTC 解释。

    数据库列统一保存 UTC 时间且不带时区，历史上部分调用方会传入裸 datetime，
    这里保持原有“按 UTC 落库”的语义，避免引入时区漂移。
    """
    if value.tzinfo is None:
        return value.replace(tzinfo=UTC)
    return value.astimezone(UTC)
