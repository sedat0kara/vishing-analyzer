import importlib
import logging
import time
from typing import Any, Dict, Optional, Tuple

from app.core.config import get_settings

logger = logging.getLogger("vishing.session_store")


class RedisSessionStore:
    """Stateless Multi-Worker uyumlu Redis oturum ve transkript yöneticisi.
    Her oturum verisi Redis üzerinde 3600 saniye (1 saat) TTL ile saklanır.
    """

    def __init__(
        self,
        redis_url: Optional[str] = None,
        ttl_seconds: Optional[int] = None,
    ) -> None:
        settings = get_settings()
        self.redis_url = redis_url or settings.REDIS_URL
        self.ttl_seconds = ttl_seconds or settings.SESSION_TTL_SECONDS
        self._redis: Any = None
        # Redis sunucusuna geçici olarak ulaşılamazsa TTL destekli güvenli yedek
        self._fallback_cache: Dict[str, Tuple[str, float]] = {}

    @staticmethod
    def _key(session_id: str) -> str:
        return f"vishing:session:{session_id}"

    @staticmethod
    def _alert_lock_key(session_id: str) -> str:
        return f"vishing:alert_sent:{session_id}"

    async def connect(self) -> None:
        """Redis bağlantı havuzunu başlatır ve doğrular."""
        try:
            aioredis = importlib.import_module("redis.asyncio")
            self._redis = aioredis.from_url(
                self.redis_url,
                encoding="utf-8",
                decode_responses=True,
                socket_connect_timeout=2.0,
                socket_timeout=2.0,
            )
            await self._redis.ping()
            logger.info(
                "Redis bağlantısı başarılı (%s) | TTL=%ss",
                self.redis_url,
                self.ttl_seconds,
            )
        except Exception as exc:
            logger.warning(
                "Redis sunucusuna bağlanılamadı (%s). Geçici TTL fallback aktif.",
                exc,
            )
            self._redis = None

    async def close(self) -> None:
        """Uygulama kapanırken Redis bağlantısını temiz şekilde kapatır."""
        if self._redis is not None:
            try:
                await self._redis.aclose()
            except Exception:
                pass
            self._redis = None

    def _cleanup_expired_fallback(self) -> None:
        now = time.time()
        expired = [
            k for k, (_, exp) in self._fallback_cache.items() if exp <= now
        ]
        for k in expired:
            self._fallback_cache.pop(k, None)

    async def get_transcript(self, session_id: str) -> str:
        """Belirtilen session_id için mevcut transkripti Redis'ten okur."""
        key = self._key(session_id)
        if self._redis is not None:
            try:
                val = await self._redis.get(key)
                return (val or "").strip()
            except Exception as exc:
                logger.warning("Redis GET hatası (%s): %s", session_id, exc)

        self._cleanup_expired_fallback()
        entry = self._fallback_cache.get(key)
        return entry[0].strip() if entry else ""

    async def append_segment(self, session_id: str, segment: str) -> str:
        """Yeni deşifre edilen cümleyi Redis'teki oturumun üzerine ekler ve TTL'i 3600s olarak yeniler."""
        clean_segment = (segment or "").strip()
        current = await self.get_transcript(session_id)

        if not clean_segment:
            return current

        if not current.endswith(clean_segment):
            updated = f"{current} {clean_segment}".strip()
        else:
            updated = current

        key = self._key(session_id)
        if self._redis is not None:
            try:
                await self._redis.set(key, updated, ex=self.ttl_seconds)
                return updated
            except Exception as exc:
                logger.warning("Redis SETEX hatası (%s): %s", session_id, exc)

        self._cleanup_expired_fallback()
        self._fallback_cache[key] = (updated, time.time() + self.ttl_seconds)
        return updated

    async def pop_transcript(self, session_id: str) -> str:
        """Oturum sonlandırıldığında transkripti okur ve Redis'ten siler."""
        key = self._key(session_id)
        text = await self.get_transcript(session_id)

        if self._redis is not None:
            try:
                await self._redis.delete(key)
            except Exception as exc:
                logger.warning("Redis DEL hatası (%s): %s", session_id, exc)

        self._fallback_cache.pop(key, None)
        return text

    async def acquire_alert_lock(
        self,
        session_id: str,
        ttl_seconds: int = 300,
    ) -> bool:
        """Aynı session_id için mükerrer SMS/Push gönderimini engeller (SET NX EX).
        İlk gönderimde True, kilit süresi (300 sn) içinde tekrar çağrılırsa False döner.
        """
        lock_key = self._alert_lock_key(session_id)
        if self._redis is not None:
            try:
                acquired = await self._redis.set(
                    lock_key,
                    "1",
                    ex=ttl_seconds,
                    nx=True,
                )
                return bool(acquired)
            except Exception as exc:
                logger.warning("Redis alert lock hatası (%s): %s", session_id, exc)

        self._cleanup_expired_fallback()
        if lock_key in self._fallback_cache:
            return False

        self._fallback_cache[lock_key] = ("1", time.time() + ttl_seconds)
        return True
