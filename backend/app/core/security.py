from collections import defaultdict, deque
import logging
import secrets
import time
from typing import Any, Callable, Deque, Dict, Optional, Tuple

from fastapi import Header, HTTPException, Query, Request, WebSocket, status
from fastapi.responses import JSONResponse
from starlette.middleware.base import BaseHTTPMiddleware

from app.core.config import get_settings

logger = logging.getLogger("vishing.security")


def get_remote_address(request: Request) -> str:
    """İstemcinin gerçek IP adresini döndürür."""
    forwarded = request.headers.get("x-forwarded-for")
    if forwarded:
        return forwarded.split(",")[0].strip()
    if request.client and request.client.host:
        return request.client.host
    return "127.0.0.1"


def _parse_rate_limit(rate_str: str) -> Tuple[int, float]:
    """'60/minute', '10/second', '1000/hour' formatındaki hız sınırını ayrıştırır."""
    raw = (rate_str or "60/minute").strip().lower()
    if "/" not in raw:
        return (60, 60.0)
    count_part, period_part = raw.split("/", 1)
    try:
        max_requests = max(1, int(count_part.strip()))
    except ValueError:
        max_requests = 60

    if period_part.startswith("sec"):
        window = 1.0
    elif period_part.startswith("hour"):
        window = 3600.0
    elif period_part.startswith("day"):
        window = 86400.0
    else:
        window = 60.0
    return (max_requests, window)


class RateLimitExceeded(Exception):
    """Hız sınırı (HTTP 429) aşıldığında fırlatılan istisna."""

    def __init__(self, detail: str = "Rate limit exceeded") -> None:
        super().__init__(detail)
        self.detail = detail


async def rate_limit_exceeded_handler(
    request: Request,
    exc: Exception,
) -> JSONResponse:
    """HTTP 429 Too Many Requests JSON yanıt işleyicisi."""
    detail = getattr(exc, "detail", str(exc))
    return JSONResponse(
        status_code=status.HTTP_429_TOO_MANY_REQUESTS,
        content={"error": "Too Many Requests", "detail": detail},
    )


class Limiter:
    """FastAPI/Starlette uyumlu, harici bağımlılık gerektirmeyen Sliding-Window Rate Limiter."""

    def __init__(
        self,
        key_func: Callable[[Request], str] = get_remote_address,
        default_limit: Optional[str] = None,
    ) -> None:
        settings = get_settings()
        self.key_func = key_func
        self.default_limit_str = default_limit or settings.RATE_LIMIT_DEFAULT
        self._route_limits: Dict[str, str] = {}
        self._buckets: Dict[str, Deque[float]] = defaultdict(deque)

    def limit(self, limit_value: str) -> Callable[[Callable[..., Any]], Callable[..., Any]]:
        """Endpoint dekoratörü (@limiter.limit('60/minute'))."""
        def decorator(func: Callable[..., Any]) -> Callable[..., Any]:
            setattr(func, "__rate_limit__", limit_value)
            return func
        return decorator

    def check_request(self, request: Request) -> Tuple[bool, str]:
        endpoint = request.scope.get("endpoint")
        limit_str = getattr(endpoint, "__rate_limit__", None) or self.default_limit_str
        max_reqs, window_sec = _parse_rate_limit(limit_str)

        client_key = f"{self.key_func(request)}:{request.url.path}"
        now = time.time()
        cutoff = now - window_sec
        bucket = self._buckets[client_key]

        while bucket and bucket[0] < cutoff:
            bucket.popleft()

        if len(bucket) >= max_reqs:
            return (False, limit_str)

        bucket.append(now)
        return (True, limit_str)


class SlowAPIMiddleware(BaseHTTPMiddleware):
    """Gelen tüm HTTP isteklerini Limiter üzerinden denetleyen Starlette Middleware."""

    async def dispatch(self, request: Request, call_next: Callable[..., Any]) -> Any:
        app_limiter: Optional[Limiter] = getattr(request.app.state, "limiter", None)
        if app_limiter is not None:
            allowed, limit_str = app_limiter.check_request(request)
            if not allowed:
                logger.warning(
                    "HTTP Rate Limit aşıldı (%s) | ip=%s | path=%s",
                    limit_str,
                    get_remote_address(request),
                    request.url.path,
                )
                return await rate_limit_exceeded_handler(
                    request,
                    RateLimitExceeded(f"Rate limit exceeded: {limit_str}"),
                )
        return await call_next(request)


limiter = Limiter(key_func=get_remote_address)


def _is_valid_api_key(provided_key: Optional[str]) -> bool:
    """Timing-attack korumalı sabit zamanlı API-Key doğrulaması."""
    settings = get_settings()
    expected = (settings.API_SECRET_KEY or "").strip()
    if not expected:
        return True
    if not provided_key:
        return False
    return secrets.compare_digest(provided_key.strip(), expected)


async def verify_api_key(
    x_api_key: Optional[str] = Header(default=None, alias="x-api-key"),
    api_key_query: Optional[str] = Query(default=None, alias="api_key"),
) -> str:
    """HTTP REST endpoint'leri için Header ('x-api-key') veya Query ('api_key') doğrulaması."""
    candidate = x_api_key or api_key_query
    if not _is_valid_api_key(candidate):
        logger.warning("Yetkisiz HTTP erişim girişimi engellendi (Geçersiz API Key).")
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Geçersiz veya eksik API anahtarı (x-api-key).",
        )
    return candidate or ""


async def verify_websocket_api_key(websocket: WebSocket) -> bool:
    """WebSocket bağlantıları için Header ('x-api-key') veya Query ('api_key') doğrulaması."""
    header_key = websocket.headers.get("x-api-key")
    query_key = websocket.query_params.get("api_key") or websocket.query_params.get("x-api-key")
    candidate = header_key or query_key

    if not _is_valid_api_key(candidate):
        client_host = websocket.client.host if websocket.client else "unknown"
        logger.warning(
            "Yetkisiz WebSocket bağlantı girişimi reddedildi | ip=%s",
            client_host,
        )
        return False
    return True


class WebSocketRateLimiter:
    """WebSocket binary ses frame'leri için IP/Oturum bazlı Sliding Window hız sınırlayıcı."""

    def __init__(self, max_chunks_per_minute: Optional[int] = None) -> None:
        settings = get_settings()
        self.max_chunks = max_chunks_per_minute or settings.WS_MAX_CHUNKS_PER_MINUTE
        self.window_seconds = 60.0
        self._buckets: Dict[str, Deque[float]] = defaultdict(deque)

    def allow_frame(self, key: str) -> bool:
        now = time.time()
        bucket = self._buckets[key]
        cutoff = now - self.window_seconds

        while bucket and bucket[0] < cutoff:
            bucket.popleft()

        if len(bucket) >= self.max_chunks:
            return False

        bucket.append(now)
        return True

    def clear(self, key: str) -> None:
        self._buckets.pop(key, None)
