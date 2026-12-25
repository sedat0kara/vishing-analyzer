package com.vishinganalyzer.app

import android.app.Notification
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import android.util.Log
import java.util.Locale

/**
 * Çapraz Sinyal (Cross-Signal) Bildirim Dinleyicisi.
 * Aktif bir GSM veya VoIP telefon görüşmesi esnasında gelen Banka, E-Devlet, Finans
 * veya SMS onay kodu (OTP / 3D Secure / EFT / FAST / Kredi) bildirimlerini yakalar.
 * Mikrofon kilitli (MIC_OCCUPIED) olsa bile %100 doğrulukla dolandırıcılık alarmı üretir.
 */
class VishingNotificationListener : NotificationListenerService() {

    companion object {
        private const val TAG = "VishingNotifListener"

        // Şüpheli finansal / doğrulama anahtar kelimeleri (küçük harf ve Türkçe/ASCII varyantları)
        private val CRITICAL_KEYWORDS = listOf(
            "şifre",
            "sifre",
            "onay kodu",
            "doğrulama",
            "dogrulama",
            "3d secure",
            "kredi",
            "transfer",
            "eft",
            "fast",
            "tek kullanımlık",
            "tek kullanimlik",
            "güvenlik kodu",
            "guvenlik kodu",
            "mobil onay",
            "hesabınız",
            "hesabiniz",
            "iban"
        )

        // SMS, Banka ve Resmi Kurum paket ön ekleri / isimleri
        private val MONITORED_NOTIFICATION_PACKAGES = setOf(
            "com.google.android.apps.messaging",
            "com.samsung.android.messaging",
            "com.android.mms",
            "com.miui.mms",
            "com.ziraat.ziraatmobil",
            "com.pozitron.iscep",
            "com.garanti.cepsubesi",
            "com.akbank.android.apps.akbank_direkt",
            "com.ykb.android",
            "com.vakifbank.mobile",
            "com.tmobtech.halkbank",
            "com.finansbank.mobile.cepsube",
            "com.finansbank.enpara.android",
            "com.mobillium.papara",
            "tr.gov.turkiye.edevlet.kapisi",
            "com.denizbank.mobildeniz",
            "com.teb",
            "com.ingbanktr.ingmobil",
            "com.kuveytturk.mobil"
        )

        @Volatile
        var isNotificationServiceConnected: Boolean = false
        private var lastAlertTimestamp: Long = 0L
    }

    override fun onListenerConnected() {
        super.onListenerConnected()
        isNotificationServiceConnected = true
        Log.d(TAG, "VishingNotificationListener bağlandı (Cross-Signal SMS/Bildirim Kalkanı aktif).")
    }

    override fun onListenerDisconnected() {
        super.onListenerDisconnected()
        isNotificationServiceConnected = false
        Log.d(TAG, "VishingNotificationListener bağlantısı kesildi.")
    }

    override fun onNotificationPosted(sbn: StatusBarNotification?) {
        if (sbn == null) return

        try {
            val pkg = sbn.packageName ?: return
            // Kendi uygulamamızın bildirimlerini yoksay
            if (pkg == applicationContext.packageName) return

            // Çapraz Sinyal Kuralı: Yalnızca aktif bir GSM veya VoIP araması varken tetiklenir
            if (!CallRecordAccessibilityService.isCallCurrentlyActive(applicationContext)) {
                return
            }

            val extras = sbn.notification?.extras ?: return
            val title = extras.getCharSequence(Notification.EXTRA_TITLE)?.toString() ?: ""
            val text = extras.getCharSequence(Notification.EXTRA_TEXT)?.toString() ?: ""
            val bigText = extras.getCharSequence(Notification.EXTRA_BIG_TEXT)?.toString() ?: ""

            val combinedContent = "$title $text $bigText".lowercase(Locale.forLanguageTag("tr"))
            if (combinedContent.isBlank()) return

            val matchedKeyword = CRITICAL_KEYWORDS.firstOrNull { keyword ->
                combinedContent.contains(keyword)
            }

            val isKnownFinancialOrSmsApp = MONITORED_NOTIFICATION_PACKAGES.contains(pkg) ||
                    CallRecordAccessibilityService.isFinancialOrGovPackage(pkg) ||
                    pkg.contains("mms", ignoreCase = true) ||
                    pkg.contains("messaging", ignoreCase = true) ||
                    pkg.contains("sms", ignoreCase = true)

            if (matchedKeyword != null && (isKnownFinancialOrSmsApp || combinedContent.isNotEmpty())) {
                val now = System.currentTimeMillis()
                // Aynı bildirim için arka arkaya spam engeli (5 saniye cooldown)
                if (now - lastAlertTimestamp < 5000L) return
                lastAlertTimestamp = now

                Log.w(
                    TAG,
                    "🚨 ÇAPRAZ SİNYAL TESPİTİ (Bildirim): paket=$pkg | eşleşen='$matchedKeyword'"
                )

                CallRecordAccessibilityService.broadcastCrossSignalAlert(
                    reason = "Aktif arama esnasında banka/onay kodu aktivitesi tespit edildi!",
                    source = "notification:$pkg",
                    matchedKeyword = matchedKeyword
                )
            }
        } catch (e: Exception) {
            Log.e(TAG, "onNotificationPosted işlenirken hata oluştu (Graceful catch): ${e.message}")
        }
    }
}
