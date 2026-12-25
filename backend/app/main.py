from contextlib import asynccontextmanager
import io
import logging
import re
import time
import wave
from typing import Any, Dict, Literal, Optional

from fastapi import Depends, FastAPI, Request, WebSocket, WebSocketDisconnect, status
from fastapi.middleware.cors import CORSMiddleware
from groq import AsyncGroq
from pydantic import BaseModel, Field

from app.core.config import get_settings
from app.core.risk_engine import HybridRiskEngine
from app.core.security import (
    RateLimitExceeded,
    SlowAPIMiddleware,
    WebSocketRateLimiter,
    limiter,
    rate_limit_exceeded_handler,
    verify_api_key,
    verify_websocket_api_key,
)
from app.core.session_store import RedisSessionStore
from app.services.alert_service import EmergencyAlertService

logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s | %(levelname)s | %(name)s | %(message)s",
)
logger = logging.getLogger("vishing.backend")

settings = get_settings()

if not settings.GROQ_API_KEY:
    logger.warning("GROQ_API_KEY .env dosyasında tanımlı değil!")

groq_client = AsyncGroq(api_key=settings.GROQ_API_KEY) if settings.GROQ_API_KEY else None
risk_engine = HybridRiskEngine(
    api_key=settings.GROQ_API_KEY,
    primary_model=settings.GROQ_PRIMARY_MODEL,
    fallback_model=settings.GROQ_FALLBACK_MODEL,
)
session_store = RedisSessionStore(
    redis_url=settings.REDIS_URL,
    ttl_seconds=settings.SESSION_TTL_SECONDS,
)
ws_rate_limiter = WebSocketRateLimiter(
    max_chunks_per_minute=settings.WS_MAX_CHUNKS_PER_MINUTE
)
alert_service = EmergencyAlertService()


class EmergencyAlertRequest(BaseModel):
    """Acil durum SMS ve FCM Push bildirimi istek şeması."""

    session_id: str = Field(..., min_length=1)
    trusted_name: Optional[str] = ""
    trusted_phone: Optional[str] = None
    caregiver_fcm_token: Optional[str] = None
    risk_score: int = Field(default=100, ge=0, le=100)
    reason: str = Field(default="Yüksek riskli telefon dolandırıcılığı tespit edildi.")
    trigger_source: Literal["voice_ai", "cross_signal"] = "voice_ai"


@asynccontextmanager
async def lifespan(app: FastAPI):
    """Uygulama başlangıcında Redis havuzunu açar, kapanışta temizce sonlandırır."""
    logger.info(
        "%s v%s başlatılıyor (Stateless Multi-Worker + Redis TTL=%ss)...",
        settings.APP_NAME,
        settings.APP_VERSION,
        settings.SESSION_TTL_SECONDS,
    )
    await session_store.connect()
    yield
    await session_store.close()
    logger.info("Sunucu kapatıldı, Redis bağlantıları temizlendi.")


app = FastAPI(
    title=settings.APP_NAME,
    version=settings.APP_VERSION,
    lifespan=lifespan,
)

# Rate Limiter entegrasyonu
app.state.limiter = limiter
app.add_exception_handler(RateLimitExceeded, rate_limit_exceeded_handler)
app.add_middleware(SlowAPIMiddleware)

app.add_middleware(
    CORSMiddleware,
    allow_origins=settings.ALLOWED_ORIGINS,
    allow_methods=["*"],
    allow_headers=["*"],
)

SAMPLE_RATE = 16000
SAMPLE_WIDTH = 2
CHANNELS = 1
MIN_PCM_BYTES = 400

KNOWN_HALLUCINATIONS = {
    "altyazı",
    "altyazi",
    "altyazı mk",
    "altyazi mk",
    "müzik",
    "sessizlik",
    "müzik çalıyor",
    "mk",
    "altyazı m k",
    "altyazi m k",
    "lütfen abone olmayı unutmayın",
    "lütfen kanalıma abone olmayı unutmayın",
    "abone olmayı unutmayın",
}


def is_hallucination(text: str) -> bool:
    """Whisper sessizlik/gürültü halüsinasyonlarını filtreler."""
    cleaned = re.sub(r"[^\w\s]", "", text.lower().strip())
    if not cleaned:
        return True
    if cleaned in KNOWN_HALLUCINATIONS:
        return True
    if "altyazı m" in cleaned or "altyazi m" in cleaned:
        return True
    if "abone olmayı unutmayın" in cleaned:
        return True
    return False


def create_wav_in_memory(pcm_bytes: bytes) -> tuple[str, bytes]:
    """Ham PCM baytlarını RAM üzerinde WAV dosyasına dönüştürür."""
    memory_file = io.BytesIO()
    with wave.open(memory_file, "wb") as wav_file:
        wav_file.setnchannels(CHANNELS)
        wav_file.setsampwidth(SAMPLE_WIDTH)
        wav_file.setframerate(SAMPLE_RATE)
        wav_file.writeframes(pcm_bytes)
    memory_file.seek(0)
    return ("chunk.wav", memory_file.read())


async def transcribe_audio_bytes(pcm_bytes: bytes) -> str:
    """PCM verisini WAV'a çevirip Groq Whisper API ile metne dönüştürür."""
    if groq_client is None:
        logger.error("STT yapılamadı: GROQ_API_KEY tanımlı değil.")
        return ""

    try:
        file_tuple = create_wav_in_memory(pcm_bytes)
        transcription = await groq_client.audio.transcriptions.create(
            file=file_tuple,
            model=settings.GROQ_STT_MODEL,
            prompt="Ses kaydı Türkçe. Lütfen olabildiğince eksiksiz çevir.",
            response_format="json",
            language="tr",
            temperature=0.0,
        )
        return (transcription.text or "").strip()
    except Exception as exc:
        logger.error("Groq Whisper STT hatası: %s", exc)
        return ""


async def _build_empty_payload(session_id: str, start_time: float) -> Dict[str, Any]:
    current_full = await session_store.get_transcript(session_id)
    return {
        "session_id": session_id,
        "enough_audio": False,
        "segment_transcript": "",
        "full_transcript_so_far": current_full,
        "risk_score": 0,
        "risk_level": "LOW",
        "reason": "Yeterli ses verisi bekleniyor.",
        "matched_patterns": [],
        "engine": "idle",
        "latency_ms": int((time.time() - start_time) * 1000),
    }


@app.get("/health")
@limiter.limit(settings.RATE_LIMIT_DEFAULT)
async def health_check(request: Request) -> Dict[str, Any]:
    """Sunucu sağlık kontrolü endpoint'i."""
    return {
        "status": "online",
        "version": settings.APP_VERSION,
        "transport": "websocket",
        "stateless_redis": True,
    }


@app.websocket("/ws/analyze/{session_id}")
async def websocket_analyze(websocket: WebSocket, session_id: str) -> None:
    """API-Key doğrulamalı, Rate-Limited ve Redis tabanlı gerçek zamanlı WebSocket analiz akışı."""
    is_authorized = await verify_websocket_api_key(websocket)
    if not is_authorized:
        await websocket.close(
            code=status.WS_1008_POLICY_VIOLATION,
            reason="Unauthorized: Invalid or missing API key",
        )
        return

    await websocket.accept()
    client_ip = websocket.client.host if websocket.client else "unknown"
    rate_key = f"{client_ip}:{session_id}"
    logger.info(
        "WebSocket bağlantısı doğrulandı ve açıldı | session_id=%s | ip=%s",
        session_id,
        client_ip,
    )

    try:
        while True:
            pcm_bytes = await websocket.receive_bytes()
            start_time = time.time()

            # WebSocket Frame Rate Limit Kontrolü
            if not ws_rate_limiter.allow_frame(rate_key):
                logger.warning("WebSocket Rate Limit aşıldı | key=%s", rate_key)
                current_full = await session_store.get_transcript(session_id)
                await websocket.send_json(
                    {
                        "session_id": session_id,
                        "enough_audio": False,
                        "segment_transcript": "",
                        "full_transcript_so_far": current_full,
                        "risk_score": 0,
                        "risk_level": "LOW",
                        "reason": "Hız sınırı (Rate Limit) aşıldı, lütfen bekleyin.",
                        "matched_patterns": [],
                        "engine": "rate_limited",
                        "latency_ms": int((time.time() - start_time) * 1000),
                    }
                )
                continue

            if not pcm_bytes or len(pcm_bytes) < MIN_PCM_BYTES:
                await websocket.send_json(await _build_empty_payload(session_id, start_time))
                continue

            segment_text = await transcribe_audio_bytes(pcm_bytes)
            is_halluc = is_hallucination(segment_text)

            if segment_text and not is_halluc:
                full_text = await session_store.append_segment(session_id, segment_text)
            else:
                full_text = await session_store.get_transcript(session_id)

            risk_result = await risk_engine.analyze_transcript(full_text)

            payload: Dict[str, Any] = {
                "session_id": session_id,
                "enough_audio": True,
                "segment_transcript": "" if is_halluc else segment_text,
                "full_transcript_so_far": full_text,
                "risk_score": risk_result["risk_score"],
                "risk_level": risk_result["risk_level"],
                "reason": risk_result["reason"],
                "matched_patterns": risk_result.get("matched_patterns", []),
                "engine": risk_result.get("engine", "hybrid"),
                "latency_ms": int((time.time() - start_time) * 1000),
            }
            logger.info(
                "[WS Analiz] session=%s | risk=%s (%s) | süre=%sms | metin='%s'",
                session_id,
                payload["risk_level"],
                payload["risk_score"],
                payload["latency_ms"],
                payload["segment_transcript"],
            )
            await websocket.send_json(payload)

    except WebSocketDisconnect:
        logger.info("WebSocket bağlantısı istemci tarafından kapatıldı | session_id=%s", session_id)
    except RuntimeError as exc:
        logger.info("WebSocket akışı sonlandı (%s) | session_id=%s", exc, session_id)
    except Exception as exc:
        logger.exception(
            "WebSocket analiz akışında beklenmeyen hata | session_id=%s | hata=%s",
            session_id,
            exc,
        )
        try:
            await websocket.close(code=1011, reason="Internal server error")
        except Exception:
            pass
    finally:
        ws_rate_limiter.clear(rate_key)


@app.post("/api/v1/finalize_session")
@limiter.limit(settings.RATE_LIMIT_DEFAULT)
async def finalize_session(
    request: Request,
    session_id: str,
    _api_key: str = Depends(verify_api_key),
) -> Dict[str, Any]:
    """Oturumu sonlandırır, Redis'ten transkripti okuyup siler ve nihai analizi döner."""
    text = await session_store.pop_transcript(session_id)
    risk_result = await risk_engine.analyze_transcript(text)

    return {
        "session_id": session_id,
        "full_transcript": text,
        "risk_score": risk_result["risk_score"],
        "risk_level": risk_result["risk_level"],
        "reason": risk_result["reason"],
        "matched_patterns": risk_result.get("matched_patterns", []),
        "engine": risk_result.get("engine", "hybrid"),
    }


@app.post("/api/v1/alerts/emergency")
@limiter.limit(settings.RATE_LIMIT_DEFAULT)
async def send_emergency_alert(
    request: Request,
    payload: EmergencyAlertRequest,
    _api_key: str = Depends(verify_api_key),
) -> Dict[str, Any]:
    """HIGH risk veya Çapraz Sinyal durumunda güvenilir kişiye gerçek SMS (Netgsm/Twilio)
    ve/veya FCM Push Notification gönderir. Redis tabanlı 300sn deduplication içerir.
    """
    is_first_alert = await session_store.acquire_alert_lock(
        payload.session_id,
        ttl_seconds=settings.ALERT_DEDUP_TTL_SECONDS,
    )
    if not is_first_alert:
        logger.info(
            "Mükerrer acil durum bildirimi engellendi (Deduplication) | session_id=%s",
            payload.session_id,
        )
        return {
            "status": "deduplicated",
            "session_id": payload.session_id,
            "dispatched": False,
            "detail": "Bu oturum için acil durum bildirimi zaten gönderildi (300sn koruması).",
        }

    return await alert_service.dispatch_emergency_alert(
        session_id=payload.session_id,
        risk_score=payload.risk_score,
        reason=payload.reason,
        trigger_source=payload.trigger_source,
        trusted_phone=payload.trusted_phone,
        trusted_name=payload.trusted_name,
        caregiver_fcm_token=payload.caregiver_fcm_token,
    )

