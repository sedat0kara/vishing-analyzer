import logging
import os
from typing import Any, Dict, Optional

import httpx

from app.core.config import get_settings

logger = logging.getLogger("vishing.alert_service")


class NetgsmSmsProvider:
    """Netgsm (Türkiye) REST/HTTP SMS Sağlayıcısı."""

    API_URL = "https://api.netgsm.com.tr/sms/send/get"

    def __init__(
        self,
        usercode: Optional[str] = None,
        password: Optional[str] = None,
        msgheader: Optional[str] = None,
    ) -> None:
        settings = get_settings()
        self.usercode = (usercode or settings.NETGSM_USERCODE).strip()
        self.password = (password or settings.NETGSM_PASSWORD).strip()
        self.msgheader = (msgheader or settings.NETGSM_HEADER).strip()

    @property
    def is_configured(self) -> bool:
        return bool(self.usercode and self.password and self.msgheader)

    async def send_sms(self, phone: str, message: str) -> Dict[str, Any]:
        clean_phone = (phone or "").strip()
        if not clean_phone:
            return {
                "sent": False,
                "provider": "netgsm",
                "status": "skipped_empty_phone",
            }

        if not self.is_configured:
            logger.warning(
                "Netgsm SMS bilgileri (.env: NETGSM_USERCODE/PASSWORD/HEADER) eksik. Graceful fallback uygulandı."
            )
            return {
                "sent": False,
                "provider": "netgsm",
                "status": "not_configured",
                "detail": "Netgsm kimlik bilgileri (.env) tanımlı değil.",
            }

        params = {
            "usercode": self.usercode,
            "password": self.password,
            "gsmno": clean_phone,
            "message": message,
            "msgheader": self.msgheader,
            "dil": "TR",
        }

        try:
            async with httpx.AsyncClient(timeout=10.0) as client:
                resp = await client.post(self.API_URL, data=params)
                body = resp.text.strip()
                # Netgsm başarılı dönüş kodları genellikle "00" veya "01" / "02" ile başlar
                is_ok = resp.status_code == 200 and body[:2] in {"00", "01", "02"}
                if is_ok:
                    logger.info("Netgsm acil durum SMS gönderildi | alıcı=%s | yanıt=%s", clean_phone, body)
                else:
                    logger.warning("Netgsm SMS gönderilemedi | alıcı=%s | yanıt=%s", clean_phone, body)
                return {
                    "sent": is_ok,
                    "provider": "netgsm",
                    "status": "sent" if is_ok else "provider_rejected",
                    "provider_response": body,
                }
        except Exception as exc:
            logger.error("Netgsm SMS bağlantı hatası: %s", exc)
            return {
                "sent": False,
                "provider": "netgsm",
                "status": "error",
                "detail": str(exc),
            }


class TwilioSmsProvider:
    """Twilio (Global) REST API SMS Sağlayıcısı."""

    def __init__(
        self,
        account_sid: Optional[str] = None,
        auth_token: Optional[str] = None,
        from_number: Optional[str] = None,
    ) -> None:
        settings = get_settings()
        self.account_sid = (account_sid or settings.TWILIO_ACCOUNT_SID).strip()
        self.auth_token = (auth_token or settings.TWILIO_AUTH_TOKEN).strip()
        self.from_number = (from_number or settings.TWILIO_FROM_NUMBER).strip()

    @property
    def is_configured(self) -> bool:
        return bool(self.account_sid and self.auth_token and self.from_number)

    async def send_sms(self, phone: str, message: str) -> Dict[str, Any]:
        clean_phone = (phone or "").strip()
        if not clean_phone:
            return {
                "sent": False,
                "provider": "twilio",
                "status": "skipped_empty_phone",
            }

        if not self.is_configured:
            logger.warning(
                "Twilio kimlik bilgileri (.env: TWILIO_ACCOUNT_SID/AUTH_TOKEN/FROM_NUMBER) eksik. Graceful fallback uygulandı."
            )
            return {
                "sent": False,
                "provider": "twilio",
                "status": "not_configured",
                "detail": "Twilio kimlik bilgileri (.env) tanımlı değil.",
            }

        url = f"https://api.twilio.com/2010-04-01/Accounts/{self.account_sid}/Messages.json"
        payload = {
            "To": clean_phone,
            "From": self.from_number,
            "Body": message,
        }

        try:
            async with httpx.AsyncClient(timeout=10.0) as client:
                resp = await client.post(
                    url,
                    data=payload,
                    auth=(self.account_sid, self.auth_token),
                )
                is_ok = resp.status_code in {200, 201}
                if is_ok:
                    logger.info("Twilio acil durum SMS gönderildi | alıcı=%s", clean_phone)
                else:
                    logger.warning("Twilio SMS hatası (%s): %s", resp.status_code, resp.text)
                return {
                    "sent": is_ok,
                    "provider": "twilio",
                    "status": "sent" if is_ok else f"http_{resp.status_code}",
                }
        except Exception as exc:
            logger.error("Twilio SMS bağlantı hatası: %s", exc)
            return {
                "sent": False,
                "provider": "twilio",
                "status": "error",
                "detail": str(exc),
            }


class FcmPushProvider:
    """Firebase Cloud Messaging (FCM) Yüksek Öncelikli Bakıcı/Aile Push Bildirim Sağlayıcısı."""

    LEGACY_URL = "https://fcm.googleapis.com/fcm/send"

    def __init__(
        self,
        credentials_path: Optional[str] = None,
        server_key: Optional[str] = None,
    ) -> None:
        settings = get_settings()
        self.credentials_path = (credentials_path or settings.FCM_CREDENTIALS_PATH).strip()
        self.server_key = (server_key or settings.FCM_SERVER_KEY).strip()

    async def send_high_priority_push(
        self,
        fcm_token: str,
        title: str,
        body: str,
        data_payload: Dict[str, Any],
    ) -> Dict[str, Any]:
        token = (fcm_token or "").strip()
        if not token:
            return {
                "sent": False,
                "provider": "fcm",
                "status": "skipped_no_token",
            }

        # 1) firebase_admin + Service Account JSON (FCM_CREDENTIALS_PATH) varsa kullan
        if self.credentials_path and os.path.exists(self.credentials_path):
            try:
                import firebase_admin  # type: ignore
                from firebase_admin import credentials, messaging  # type: ignore

                if not firebase_admin._apps:
                    cred = credentials.Certificate(self.credentials_path)
                    firebase_admin.initialize_app(cred)

                msg = messaging.Message(
                    token=token,
                    notification=messaging.Notification(title=title, body=body),
                    data={k: str(v) for k, v in data_payload.items()},
                    android=messaging.AndroidConfig(
                        priority="high",
                        notification=messaging.AndroidNotification(
                            channel_id="vishing_alert_channel",
                            priority="max",
                        ),
                    ),
                )
                msg_id = messaging.send(msg)
                logger.info("FCM Push Notification gönderildi (Admin SDK) | id=%s", msg_id)
                return {
                    "sent": True,
                    "provider": "fcm_admin",
                    "status": "sent",
                    "message_id": msg_id,
                }
            except Exception as exc:
                logger.warning("FCM Admin SDK gönderim hatası: %s", exc)

        # 2) HTTP REST / Server Key fallback
        if self.server_key:
            headers = {
                "Authorization": f"key={self.server_key}",
                "Content-Type": "application/json",
            }
            payload = {
                "to": token,
                "priority": "high",
                "notification": {
                    "title": title,
                    "body": body,
                    "sound": "default",
                },
                "data": {k: str(v) for k, v in data_payload.items()},
            }
            try:
                async with httpx.AsyncClient(timeout=10.0) as client:
                    resp = await client.post(self.LEGACY_URL, json=payload, headers=headers)
                    is_ok = resp.status_code == 200
                    return {
                        "sent": is_ok,
                        "provider": "fcm_http",
                        "status": "sent" if is_ok else f"http_{resp.status_code}",
                    }
            except Exception as exc:
                logger.error("FCM HTTP gönderim hatası: %s", exc)
                return {
                    "sent": False,
                    "provider": "fcm_http",
                    "status": "error",
                    "detail": str(exc),
                }

        logger.warning(
            "FCM kimlik bilgileri (.env: FCM_CREDENTIALS_PATH / FCM_SERVER_KEY) tanımlı değil. Graceful fallback uygulandı."
        )
        return {
            "sent": False,
            "provider": "fcm",
            "status": "not_configured",
            "detail": "FCM kimlik bilgileri (.env) tanımlı değil.",
        }


class EmergencyAlertService:
    """HIGH risk ve Çapraz Sinyal durumlarında güvenilir kişiye SMS ve FCM Push gönderen orkestratör."""

    def __init__(self) -> None:
        self.netgsm = NetgsmSmsProvider()
        self.twilio = TwilioSmsProvider()
        self.fcm = FcmPushProvider()

    async def dispatch_emergency_alert(
        self,
        session_id: str,
        risk_score: int,
        reason: str,
        trigger_source: str,
        trusted_phone: Optional[str] = None,
        trusted_name: Optional[str] = None,
        caregiver_fcm_token: Optional[str] = None,
    ) -> Dict[str, Any]:
        settings = get_settings()
        provider_name = (settings.ALERT_SMS_PROVIDER or "netgsm").strip().lower()

        source_label = (
            "Çapraz Sinyal: Banka/OTP Aktivitesi"
            if trigger_source == "cross_signal"
            else "Yapay Zekâ Ses Analizi"
        )
        contact_prefix = f"Sayın {trusted_name.strip()}, " if trusted_name and trusted_name.strip() else ""
        sms_text = (
            f"🚨 [VISHING ANALYZER ACİL UYARI] {contact_prefix}"
            f"Yakınınızın telefonunda yüksek riskli (%{risk_score}) bir dolandırıcılık girişimi tespit edildi! "
            f"Kaynak: {source_label}. Sebep: {reason} "
            f"Lütfen derhal yakınınızı arayarak işlem yapmasını engelleyin."
        )

        # 1) SMS Gönderimi
        if not trusted_phone or not trusted_phone.strip():
            sms_result: Dict[str, Any] = {
                "sent": False,
                "provider": provider_name,
                "status": "skipped_no_phone",
            }
        elif provider_name == "disabled":
            sms_result = {
                "sent": False,
                "provider": "disabled",
                "status": "disabled_by_config",
            }
        elif provider_name == "twilio":
            sms_result = await self.twilio.send_sms(trusted_phone, sms_text)
        else:
            sms_result = await self.netgsm.send_sms(trusted_phone, sms_text)

        # 2) FCM Push Gönderimi
        push_result = await self.fcm.send_high_priority_push(
            fcm_token=caregiver_fcm_token or "",
            title="🚨 ACİL: Telefon Dolandırıcılığı Riski!",
            body=f"Risk: %{risk_score} ({source_label}) - {reason}",
            data_payload={
                "session_id": session_id,
                "risk_score": risk_score,
                "risk_level": "HIGH",
                "reason": reason,
                "trigger_source": trigger_source,
            },
        )

        dispatched_any = bool(sms_result.get("sent") or push_result.get("sent"))
        logger.info(
            "[Acil Bildirim Özeti] session=%s | kaynak=%s | sms=%s | fcm=%s",
            session_id,
            trigger_source,
            sms_result.get("status"),
            push_result.get("status"),
        )

        return {
            "status": "processed",
            "session_id": session_id,
            "dispatched": dispatched_any,
            "trigger_source": trigger_source,
            "risk_score": risk_score,
            "sms": sms_result,
            "fcm": push_result,
        }
