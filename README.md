# Vishing Analyzer

Real-time AI-powered **phone scam (vishing) detection and protection system** featuring a **FastAPI + WebSocket backend** and a **Flutter + Android Kotlin mobile client**.

Built by **Sedat Karatas**.

> **Privacy & Responsible Use:** This project is intended strictly for user-consented call protection and defensive security research. Real API keys, `.env` files, APK builds, and Android signing keystores are intentionally excluded from this repository.

## Data Flow Architecture

```mermaid
flowchart LR
    A["Android Call Audio / Flutter UI"] -->|"WebSocket /ws/analyze/{session_id}"| B["FastAPI Backend"]
    B --> C["Groq Whisper STT (whisper-large-v3-turbo)"]
    C --> D["Hybrid Risk Engine (Regex Pre-Trigger + Llama 3.3 70B / 3.1 8B)"]
    D --> E["Redis Session Store (TTL)"]
    D -->|"Live Risk Score & Reason"| A
    D -->|"HIGH Risk Alert"| F["Emergency Alerts (Netgsm / Twilio / FCM)"]
```

## Key Features

### Backend (`backend/`)
- **Real-Time Streaming Analysis**: WebSocket endpoint (`/ws/analyze/{session_id}`) processes incoming 16 kHz mono audio chunks with Voice Activity Detection (VAD).
- **Hybrid Risk Engine** (`app/core/risk_engine.py`): Combines Turkish social-engineering regex pre-triggers (authority impersonation, urgency, legal threats, OTP/card/IBAN requests) with context-aware LLM evaluation (`llama-3.3-70b-versatile` primary, `llama-3.1-8b-instant` fallback) to reduce false positives on casual speech.
- **Security Controls** (`app/core/security.py`): `X-API-Key` authentication for REST and WebSocket endpoints, sliding-window HTTP rate limiting (`429`), and per-session WebSocket chunk throttling.
- **Session Store** (`app/core/session_store.py`): Redis-backed session state with configurable TTL.
- **Emergency Alerting** (`app/services/alert_service.py`): Graceful-fallback SMS providers (**Netgsm**, **Twilio**) and **Firebase Cloud Messaging (FCM)** push notifications with alert deduplication.

### Mobile Client (`vishing_ui/`)
- **Flutter UI**: Live call monitoring dashboard, animated risk gauges (`syncfusion_flutter_gauges`), threat trend charts (`fl_chart`), transcript viewer, audio replay sheet, and call history.
- **Android Native Services (Kotlin)**: Background service (`MyBackgroundService.kt`), notification listener (`VishingNotificationListener.kt`), and accessibility integration (`CallRecordAccessibilityService.kt`).
- **Security & UX**: PIN / biometric app lock (`local_auth`, `flutter_secure_storage`), haptic/sound alarms, TTS warnings, and full **Turkish / English** localization (`l10n/`).

## Repository Structure

```text
vishing-analyzer/
├── README.md
├── LICENSE
├── .gitignore
├── backend/
│   ├── .env.example
│   ├── main.py
│   ├── requirements.txt
│   └── app/
│       ├── main.py
│       ├── core/          # config, risk_engine, security, session_store
│       └── services/      # alert_service
└── vishing_ui/
    ├── .env.example
    ├── pubspec.yaml
    ├── lib/               # screens, services, widgets, core, l10n
    ├── android/           # Kotlin native services & Gradle config
    ├── ios/
    └── assets/
```

## Quick Start

### 1. Backend

```bash
cd backend
cp .env.example .env
# Set GROQ_API_KEY, API_SECRET_KEY, REDIS_URL, and optional SMS/FCM credentials

python -m venv .venv
source .venv/bin/activate   # Windows: .venv\Scripts\activate
pip install -r requirements.txt
uvicorn main:app --host 0.0.0.0 --port 8000
```

REST & WebSocket routes:
- `GET /health`
- `WS /ws/analyze/{session_id}`
- `POST /api/v1/finalize_session`
- `POST /api/v1/alerts/emergency`

### 2. Mobile Client (Flutter)

```bash
cd vishing_ui
cp .env.example .env
# Set WS_BASE_URL, API_BASE_URL, and APP_API_KEY to match the backend

flutter pub get
flutter run
```

> **Note:** For Android release builds, create your own `android/key.properties` and signing keystore locally (both are ignored by `.gitignore`).

## License

MIT License - see [LICENSE](LICENSE).
