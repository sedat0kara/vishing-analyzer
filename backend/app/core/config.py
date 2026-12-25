from functools import lru_cache
import os
from pathlib import Path
from typing import List

from dotenv import load_dotenv
from pydantic import BaseModel

BASE_DIR = Path(__file__).resolve().parent.parent.parent
ENV_FILE_PATH = BASE_DIR / ".env"
load_dotenv(dotenv_path=ENV_FILE_PATH)


def _env_int(key: str, default: int) -> int:
    raw = os.getenv(key)
    if raw is None or not raw.strip():
        return default
    try:
        return int(raw.strip())
    except ValueError:
        return default


class Settings(BaseModel):
    """Uygulama yapılandırması ve gizli anahtar yönetimi (.env + Pydantic)."""

    APP_NAME: str = os.getenv("APP_NAME", "Vishing Detection Backend V2")
    APP_VERSION: str = os.getenv("APP_VERSION", "2.0.0")
    HOST: str = os.getenv("HOST", "0.0.0.0")
    PORT: int = _env_int("PORT", 8000)

    # AI / Groq Ayarları
    GROQ_API_KEY: str = os.getenv("GROQ_API_KEY", "")
    GROQ_PRIMARY_MODEL: str = os.getenv("GROQ_PRIMARY_MODEL", "llama-3.3-70b-versatile")
    GROQ_FALLBACK_MODEL: str = os.getenv("GROQ_FALLBACK_MODEL", "llama-3.1-8b-instant")
    GROQ_STT_MODEL: str = os.getenv("GROQ_STT_MODEL", "whisper-large-v3-turbo")

    # Redis & Oturum (TTL) Ayarları
    REDIS_URL: str = os.getenv("REDIS_URL", "redis://localhost:6379/0")
    SESSION_TTL_SECONDS: int = _env_int("SESSION_TTL_SECONDS", 3600)

    # Güvenlik & Rate Limiting
    API_SECRET_KEY: str = os.getenv("API_SECRET_KEY", "change_me_in_env")
    RATE_LIMIT_DEFAULT: str = os.getenv("RATE_LIMIT_DEFAULT", "60/minute")
    WS_MAX_CHUNKS_PER_MINUTE: int = _env_int("WS_MAX_CHUNKS_PER_MINUTE", 120)
    ALLOWED_ORIGINS: List[str] = ["*"]

    # [FAZ 4] Acil Durum Bildirim (Netgsm / Twilio / FCM) Ayarları
    ALERT_SMS_PROVIDER: str = os.getenv("ALERT_SMS_PROVIDER", "netgsm")
    ALERT_DEDUP_TTL_SECONDS: int = _env_int("ALERT_DEDUP_TTL_SECONDS", 300)

    # Netgsm (TR)
    NETGSM_USERCODE: str = os.getenv("NETGSM_USERCODE", "")
    NETGSM_PASSWORD: str = os.getenv("NETGSM_PASSWORD", "")
    NETGSM_HEADER: str = os.getenv("NETGSM_HEADER", "")

    # Twilio (Global)
    TWILIO_ACCOUNT_SID: str = os.getenv("TWILIO_ACCOUNT_SID", "")
    TWILIO_AUTH_TOKEN: str = os.getenv("TWILIO_AUTH_TOKEN", "")
    TWILIO_FROM_NUMBER: str = os.getenv("TWILIO_FROM_NUMBER", "")

    # Firebase Cloud Messaging (FCM)
    FCM_CREDENTIALS_PATH: str = os.getenv("FCM_CREDENTIALS_PATH", "")
    FCM_SERVER_KEY: str = os.getenv("FCM_SERVER_KEY", "")


@lru_cache()
def get_settings() -> Settings:
    load_dotenv(dotenv_path=ENV_FILE_PATH)
    return Settings()
