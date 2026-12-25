package com.vishinganalyzer.app

import android.accessibilityservice.AccessibilityService
import android.content.Context
import android.content.Intent
import android.media.AudioFormat
import android.media.AudioManager
import android.media.AudioRecord
import android.media.MediaRecorder
import android.os.Handler
import android.os.Looper
import android.telephony.TelephonyManager
import android.util.Log
import android.view.accessibility.AccessibilityEvent
import androidx.annotation.Keep
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import org.json.JSONObject
import java.util.Locale
import java.util.concurrent.CopyOnWriteArraySet

@Keep
class CallRecordAccessibilityService : AccessibilityService() {

    companion object {
        private const val TAG = "CallRecordService"

        @Volatile
        var isServiceEnabled: Boolean = false

        @Volatile
        var instance: CallRecordAccessibilityService? = null

        /**
         * Single Source of Truth: Tekil değişken (activeEventSink) yerine
         * thread-safe CopyOnWriteArraySet kullanarak hem ön plan hem arka plan
         * dinleyicilerinin birbirini ezmesini (overwrite) tamamen engelliyoruz.
         */
        val audioEventSinks = CopyOnWriteArraySet<EventChannel.EventSink>()
        val voipEventSinks = CopyOnWriteArraySet<EventChannel.EventSink>()
        val crossSignalEventSinks = CopyOnWriteArraySet<EventChannel.EventSink>()

        val packageCooldowns = mutableMapOf<String, Long>()
        private val crossSignalAppCooldowns = mutableMapOf<String, Long>()

        @Volatile
        var isCallSessionActive: Boolean = false

        @Volatile
        var activeVoipPackage: String? = null

        private val mainHandler = Handler(Looper.getMainLooper())

        // Bilinen Türk ve Global Mobil Bankacılık, Finans ve e-Devlet paket adları
        val FINANCIAL_AND_GOV_PACKAGES = setOf(
            "com.ziraat.ziraatmobil",                 // Ziraat Bankası
            "com.pozitron.iscep",                     // İşCep (Türkiye İş Bankası)
            "com.garanti.cepsubesi",                  // Garanti BBVA
            "com.akbank.android.apps.akbank_direkt",  // Akbank
            "com.ykb.android",                        // Yapı Kredi
            "com.vakifbank.mobile",                   // VakıfBank
            "com.tmobtech.halkbank",                  // Halkbank
            "com.finansbank.mobile.cepsube",          // QNB
            "com.finansbank.enpara.android",          // Enpara
            "com.mobillium.papara",                   // Papara
            "tr.gov.turkiye.edevlet.kapisi",          // e-Devlet Kapısı
            "com.denizbank.mobildeniz",               // DenizBank
            "com.teb",                                // CEPTETEB
            "com.ingbanktr.ingmobil",                 // ING Mobil
            "com.kuveytturk.mobil",                   // Kuveyt Türk
            "com.albaraka.albarakamobil",             // Albaraka
            "com.fibabanka.mobile",                   // Fibabanka
            "com.odeabank.mobile"                     // Odeabank
        )

        private val FINANCIAL_PACKAGE_KEYWORDS = listOf(
            "ziraat", "iscep", "garanti", "akbank", "ykb", "yapikredi",
            "vakifbank", "halkbank", "finansbank", "enpara", "papara",
            "edevlet", "denizbank", "kuveytturk", "fibabanka", "odeabank"
        )

        fun isFinancialOrGovPackage(packageName: String): Boolean {
            if (FINANCIAL_AND_GOV_PACKAGES.contains(packageName)) return true
            val lower = packageName.lowercase(Locale.ROOT)
            return FINANCIAL_PACKAGE_KEYWORDS.any { lower.contains(it) }
        }

        /**
         * Cihazda şu an aktif bir GSM veya VoIP araması olup olmadığını
         * hem uygulama oturumu hem de Android AudioManager / TelephonyManager üzerinden kontrol eder.
         */
        fun isCallCurrentlyActive(context: Context): Boolean {
            if (isCallSessionActive || activeVoipPackage != null) return true
            return try {
                val audioManager = context.getSystemService(Context.AUDIO_SERVICE) as? AudioManager
                val mode = audioManager?.mode ?: AudioManager.MODE_NORMAL
                if (mode == AudioManager.MODE_IN_CALL || mode == AudioManager.MODE_IN_COMMUNICATION) {
                    return true
                }
                val tm = context.getSystemService(Context.TELEPHONY_SERVICE) as? TelephonyManager
                @Suppress("DEPRECATION")
                val callState = tm?.callState ?: TelephonyManager.CALL_STATE_IDLE
                callState == TelephonyManager.CALL_STATE_OFFHOOK || callState == TelephonyManager.CALL_STATE_RINGING
            } catch (e: Exception) {
                isCallSessionActive
            }
        }

        /**
         * Ses chunk'larını aktif tüm dinleyicilere güvenli şekilde yayınlar.
         */
        fun broadcastAudioChunk(chunk: ByteArray) {
            mainHandler.post {
                for (sink in audioEventSinks) {
                    try {
                        sink.success(chunk)
                    } catch (e: Exception) {
                        Log.w(TAG, "Audio sink gönderim hatası: ${e.message}")
                    }
                }
            }
        }

        /**
         * VoIP başlangıç/bitiş olaylarını tüm dinleyicilere yayınlar.
         */
        fun broadcastVoipEvent(eventPayload: String) {
            mainHandler.post {
                for (sink in voipEventSinks) {
                    try {
                        sink.success(eventPayload)
                    } catch (e: Exception) {
                        Log.w(TAG, "VoIP sink gönderim hatası: ${e.message}")
                    }
                }
            }
        }

        /**
         * MIC_OCCUPIED durumunu çökmeden JSON event olarak Flutter tarafına bildirir.
         */
        fun broadcastMicOccupiedEvent(
            message: String = "Mikrofon sistem tarafından meşgul, Çapraz Sinyal koruması devrede"
        ) {
            val payloadJson = JSONObject().apply {
                put("type", "mic_occupied")
                put("message", message)
            }.toString()

            mainHandler.post {
                for (sink in crossSignalEventSinks) {
                    try {
                        sink.success(payloadJson)
                    } catch (_: Exception) {}
                }
                for (sink in audioEventSinks) {
                    try {
                        sink.success(payloadJson)
                    } catch (_: Exception) {}
                }
            }
        }

        /**
         * Çapraz Sinyal (Cross-Signal) %100 HIGH risk alarmını Flutter tarafına anında fırlatır.
         */
        fun broadcastCrossSignalAlert(
            reason: String = "Aktif arama esnasında banka/onay kodu aktivitesi tespit edildi!",
            source: String = "cross_signal",
            matchedKeyword: String = ""
        ) {
            val payloadJson = JSONObject().apply {
                put("type", "cross_signal_alert")
                put("risk_score", 100)
                put("risk_level", "HIGH")
                put("reason", reason)
                put("source", source)
                if (matchedKeyword.isNotEmpty()) {
                    put("matched_keyword", matchedKeyword)
                }
            }.toString()

            mainHandler.post {
                for (sink in crossSignalEventSinks) {
                    try {
                        sink.success(payloadJson)
                    } catch (_: Exception) {}
                }
                for (sink in audioEventSinks) {
                    try {
                        sink.success(payloadJson)
                    } catch (_: Exception) {}
                }
            }
        }

        /**
         * ProGuard-safe merkezi kanal kayıt fonksiyonu (Reflection gerektirmez).
         */
        fun registerChannels(context: Context, messenger: BinaryMessenger) {
            MethodChannel(messenger, "accessibility_methods").setMethodCallHandler { call, result ->
                when (call.method) {
                    "checkAccessibilityPermission" -> {
                        var isEnabled = false
                        val accessibilityEnabled = android.provider.Settings.Secure.getInt(
                            context.contentResolver,
                            android.provider.Settings.Secure.ACCESSIBILITY_ENABLED,
                            0
                        )
                        if (accessibilityEnabled == 1) {
                            val services = android.provider.Settings.Secure.getString(
                                context.contentResolver,
                                android.provider.Settings.Secure.ENABLED_ACCESSIBILITY_SERVICES
                            )
                            if (services != null && services.contains(
                                    context.packageName + "/" + CallRecordAccessibilityService::class.java.name
                                )
                            ) {
                                isEnabled = true
                            }
                        }
                        result.success(isEnabled)
                    }

                    "openAccessibilitySettings" -> {
                        val intent = Intent(android.provider.Settings.ACTION_ACCESSIBILITY_SETTINGS).apply {
                            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        }
                        context.startActivity(intent)
                        result.success(true)
                    }

                    "checkNotificationListenerPermission" -> {
                        val enabledListeners = android.provider.Settings.Secure.getString(
                            context.contentResolver,
                            "enabled_notification_listeners"
                        ) ?: ""
                        val isGranted = enabledListeners.contains(context.packageName)
                        result.success(isGranted)
                    }

                    "openNotificationListenerSettings" -> {
                        val intent = Intent("android.settings.ACTION_NOTIFICATION_LISTENER_SETTINGS").apply {
                            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        }
                        context.startActivity(intent)
                        result.success(true)
                    }

                    "forceSpeakerMode" -> {
                        try {
                            val audioManager =
                                context.getSystemService(Context.AUDIO_SERVICE) as AudioManager
                            if (!audioManager.isSpeakerphoneOn) {
                                if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.O) {
                                    val audioFocusRequest =
                                        android.media.AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN_TRANSIENT)
                                            .setAudioAttributes(
                                                android.media.AudioAttributes.Builder()
                                                    .setUsage(android.media.AudioAttributes.USAGE_VOICE_COMMUNICATION)
                                                    .setContentType(android.media.AudioAttributes.CONTENT_TYPE_SPEECH)
                                                    .build()
                                            )
                                            .build()
                                    audioManager.requestAudioFocus(audioFocusRequest)
                                } else {
                                    @Suppress("DEPRECATION")
                                    audioManager.requestAudioFocus(
                                        null,
                                        AudioManager.STREAM_VOICE_CALL,
                                        AudioManager.AUDIOFOCUS_GAIN_TRANSIENT
                                    )
                                }
                                @Suppress("DEPRECATION")
                                audioManager.isSpeakerphoneOn = true
                            }
                            result.success(true)
                        } catch (e: Exception) {
                            Log.w(TAG, "forceSpeakerMode hatası: ${e.message}")
                            result.success(false)
                        }
                    }

                    "restoreAudioState" -> {
                        try {
                            val audioManager =
                                context.getSystemService(Context.AUDIO_SERVICE) as AudioManager
                            @Suppress("DEPRECATION")
                            if (audioManager.isSpeakerphoneOn) {
                                audioManager.isSpeakerphoneOn = false
                            }
                            result.success(true)
                        } catch (e: Exception) {
                            result.success(false)
                        }
                    }

                    "setCallSessionActive" -> {
                        val active = call.argument<Boolean>("active") ?: false
                        isCallSessionActive = active
                        result.success(true)
                    }

                    else -> result.notImplemented()
                }
            }

            EventChannel(messenger, "call_audio_stream").setStreamHandler(
                object : EventChannel.StreamHandler {
                    private var localSink: EventChannel.EventSink? = null

                    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                        if (events != null) {
                            localSink = events
                            audioEventSinks.add(events)
                        }
                        isCallSessionActive = true
                        val source = arguments as? Int ?: 0

                        val svc = instance
                        if (svc != null) {
                            svc.startRecording(source)
                        } else {
                            Log.w(TAG, "Erişilebilirlik Servisi aktif değil; Çapraz Sinyal modu devrede.")
                            broadcastMicOccupiedEvent(
                                "Mikrofon sistem tarafından meşgul, Çapraz Sinyal koruması devrede"
                            )
                        }
                    }

                    override fun onCancel(arguments: Any?) {
                        localSink?.let { audioEventSinks.remove(it) }
                        localSink = null
                        if (audioEventSinks.isEmpty()) {
                            isCallSessionActive = false
                            instance?.stopRecording()
                        }
                    }
                }
            )

            EventChannel(messenger, "voip_call_events").setStreamHandler(
                object : EventChannel.StreamHandler {
                    private var localSink: EventChannel.EventSink? = null

                    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                        if (events != null) {
                            localSink = events
                            voipEventSinks.add(events)
                        }
                    }

                    override fun onCancel(arguments: Any?) {
                        localSink?.let { voipEventSinks.remove(it) }
                        localSink = null
                    }
                }
            )

            EventChannel(messenger, "cross_signal_events").setStreamHandler(
                object : EventChannel.StreamHandler {
                    private var localSink: EventChannel.EventSink? = null

                    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                        if (events != null) {
                            localSink = events
                            crossSignalEventSinks.add(events)
                        }
                    }

                    override fun onCancel(arguments: Any?) {
                        localSink?.let { crossSignalEventSinks.remove(it) }
                        localSink = null
                    }
                }
            )
        }
    }

    private var audioRecord: AudioRecord? = null
    @Volatile
    private var isRecording = false
    private var recordingThread: Thread? = null

    private var audioManager: AudioManager? = null
    private val handler = Handler(Looper.getMainLooper())
    private var voipCheckRunnable: Runnable? = null

    override fun onServiceConnected() {
        super.onServiceConnected()
        Log.d(TAG, "Accessibility Service Connected")
        isServiceEnabled = true
        instance = this
        MainActivity.accessibilityServiceInstance = this
        audioManager = getSystemService(Context.AUDIO_SERVICE) as AudioManager
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        if (event == null) return
        val packageName = event.packageName?.toString() ?: return

        val validEventTypes = listOf(
            AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED,
            AccessibilityEvent.TYPE_WINDOWS_CHANGED,
            AccessibilityEvent.TYPE_WINDOW_CONTENT_CHANGED
        )
        if (!validEventTypes.contains(event.eventType)) return

        // 1) ÇAPRAZ SİNYAL (Cross-Signal): Aktif arama varken Banka / Finans / e-Devlet uygulaması açıldı mı?
        if (isFinancialOrGovPackage(packageName) && isCallCurrentlyActive(applicationContext)) {
            val now = System.currentTimeMillis()
            val lastAlert = crossSignalAppCooldowns[packageName] ?: 0L
            if (now - lastAlert > 8000L) {
                crossSignalAppCooldowns[packageName] = now
                Log.w(TAG, "🚨 ÇAPRAZ SİNYAL TESPİTİ (Banka/Finans Uygulaması Açıldı): $packageName")
                broadcastCrossSignalAlert(
                    reason = "Aktif arama esnasında banka/onay kodu aktivitesi tespit edildi!",
                    source = "app_open:$packageName"
                )
            }
        }

        // 2) VoIP Arama Tespiti (WhatsApp, Discord, Telegram)
        val isTargetVoipApp = packageName == "com.whatsapp" ||
                packageName == "com.discord" ||
                packageName == "org.telegram.messenger"

        if (isTargetVoipApp) {
            val className = event.className?.toString() ?: ""
            val textContent = event.text.joinToString(" ").lowercase(Locale.forLanguageTag("tr"))

            val isCallActivity = className.contains("CallActivity", ignoreCase = true) ||
                    className.contains("VoipActivity", ignoreCase = true) ||
                    className.contains("VoiceConnected", ignoreCase = true) ||
                    className.contains("VoIPFragment", ignoreCase = true)

            val hasCallContent = textContent.contains("voice call") ||
                    textContent.contains("sesli arama") ||
                    textContent.contains("arama devam ediyor") ||
                    textContent.contains("end call") ||
                    textContent.contains("aramayı sonlandır")

            if (isCallActivity || hasCallContent) {
                val now = System.currentTimeMillis()
                val lastDet = packageCooldowns[packageName] ?: 0L
                if (now - lastDet > 10000L) {
                    packageCooldowns[packageName] = now
                    Log.d(TAG, "VoIP call detected in $packageName")
                    if (activeVoipPackage == null) {
                        activeVoipPackage = packageName
                        isCallSessionActive = true
                        broadcastVoipEvent("START:$packageName")
                        startVoipMonitor(packageName)
                    }
                }
            }
        }
    }

    private fun startVoipMonitor(packageName: String) {
        voipCheckRunnable?.let { handler.removeCallbacks(it) }

        var hasConnected = false
        var checkCount = 0

        voipCheckRunnable = object : Runnable {
            override fun run() {
                val mode = audioManager?.mode ?: AudioManager.MODE_NORMAL
                checkCount++

                if (mode == AudioManager.MODE_IN_COMMUNICATION) {
                    hasConnected = true
                }

                if ((hasConnected && mode != AudioManager.MODE_IN_COMMUNICATION) ||
                    (!hasConnected && checkCount > 5)
                ) {
                    Log.d(TAG, "VoIP call ended in $packageName (hasConnected: $hasConnected, mode: $mode)")
                    activeVoipPackage = null
                    isCallSessionActive = false
                    voipCheckRunnable = null
                    broadcastVoipEvent("END:$packageName")
                } else {
                    handler.postDelayed(this, 3000)
                }
            }
        }

        handler.postDelayed(voipCheckRunnable!!, 3000)
    }

    override fun onInterrupt() {
        Log.d(TAG, "Accessibility Service Interrupted")
        voipCheckRunnable?.let { handler.removeCallbacks(it) }
        activeVoipPackage = null
        stopRecording()
    }

    override fun onUnbind(intent: Intent?): Boolean {
        Log.d(TAG, "Accessibility Service Unbound")
        isServiceEnabled = false
        instance = null
        MainActivity.accessibilityServiceInstance = null
        voipCheckRunnable?.let { handler.removeCallbacks(it) }
        activeVoipPackage = null
        stopRecording()
        audioEventSinks.clear()
        voipEventSinks.clear()
        crossSignalEventSinks.clear()
        return super.onUnbind(intent)
    }

    override fun onDestroy() {
        super.onDestroy()
        instance = null
        MainActivity.accessibilityServiceInstance = null
        voipCheckRunnable?.let { handler.removeCallbacks(it) }
        activeVoipPackage = null
        audioEventSinks.clear()
        voipEventSinks.clear()
        crossSignalEventSinks.clear()
        stopRecording()
    }

    /**
     * Android 12+ cihazlarda oluşan MIC_OCCUPIED / IllegalStateException hatalarını
     * try-catch ile zarifçe (graceful degradation) yakalar ve Çapraz Sinyal moduna geçer.
     */
    fun startRecording(sourceFromFlutter: Int) {
        isCallSessionActive = true
        if (isRecording) return

        val sampleRate = 16000
        val channelConfig = AudioFormat.CHANNEL_IN_MONO
        val audioFormat = AudioFormat.ENCODING_PCM_16BIT
        val bufferSize = AudioRecord.getMinBufferSize(sampleRate, channelConfig, audioFormat)

        if (bufferSize <= 0) {
            Log.w(TAG, "Geçersiz AudioRecord buffer boyutu ($bufferSize). Çapraz Sinyal moduna geçiliyor.")
            broadcastMicOccupiedEvent()
            return
        }

        val candidateSources = if (sourceFromFlutter == 0) {
            listOf(
                MediaRecorder.AudioSource.VOICE_RECOGNITION,
                MediaRecorder.AudioSource.VOICE_COMMUNICATION,
                MediaRecorder.AudioSource.MIC
            )
        } else {
            listOf(sourceFromFlutter, MediaRecorder.AudioSource.MIC)
        }

        var initializedRecord: AudioRecord? = null

        for (src in candidateSources) {
            try {
                val candidate = AudioRecord(src, sampleRate, channelConfig, audioFormat, bufferSize)
                if (candidate.state == AudioRecord.STATE_INITIALIZED) {
                    candidate.startRecording()
                    if (candidate.recordingState == AudioRecord.RECORDSTATE_RECORDING) {
                        initializedRecord = candidate
                        Log.d(TAG, "AudioRecord başarıyla başlatıldı (source=$src)")
                        break
                    } else {
                        candidate.release()
                    }
                } else {
                    candidate.release()
                }
            } catch (e: IllegalStateException) {
                Log.w(TAG, "AudioRecord IllegalStateException (source=$src, MIC_OCCUPIED): ${e.message}")
            } catch (e: SecurityException) {
                Log.w(TAG, "AudioRecord SecurityException (source=$src): ${e.message}")
            } catch (e: Exception) {
                Log.w(TAG, "AudioRecord başlatma hatası (source=$src): ${e.message}")
            }
        }

        if (initializedRecord == null) {
            Log.w(TAG, "MIC_OCCUPIED: Mikrofon başka bir uygulama tarafından kilitli. Çapraz Sinyal koruması devrede.")
            audioRecord = null
            isRecording = false
            broadcastMicOccupiedEvent(
                "Mikrofon sistem tarafından meşgul, Çapraz Sinyal koruması devrede"
            )
            return
        }

        audioRecord = initializedRecord
        isRecording = true

        recordingThread = Thread {
            val buffer = ByteArray(bufferSize)
            var consecutiveReadFailures = 0

            while (isRecording) {
                try {
                    val readResult = audioRecord?.read(buffer, 0, buffer.size) ?: -1
                    if (readResult > 0) {
                        consecutiveReadFailures = 0
                        val audioChunk = buffer.copyOfRange(0, readResult)
                        broadcastAudioChunk(audioChunk)
                    } else {
                        consecutiveReadFailures++
                        if (consecutiveReadFailures > 15) {
                            Log.w(TAG, "Mikrofon akışı sistem tarafından kesildi (MIC_OCCUPIED). Çapraz Sinyal korumasına geçiliyor.")
                            isRecording = false
                            broadcastMicOccupiedEvent(
                                "Mikrofon sistem tarafından meşgul, Çapraz Sinyal koruması devrede"
                            )
                            break
                        }
                        Thread.sleep(50)
                    }
                } catch (e: IllegalStateException) {
                    Log.w(TAG, "Okuma sırasında IllegalStateException (MIC_OCCUPIED): ${e.message}")
                    isRecording = false
                    broadcastMicOccupiedEvent(
                        "Mikrofon sistem tarafından meşgul, Çapraz Sinyal koruması devrede"
                    )
                    break
                } catch (e: Exception) {
                    Log.w(TAG, "Okuma döngüsü hatası: ${e.message}")
                    break
                }
            }
        }.apply {
            name = "VishingAudioRecordThread"
            start()
        }
    }

    fun stopRecording() {
        isRecording = false
        try {
            audioRecord?.let { record ->
                if (record.recordingState == AudioRecord.RECORDSTATE_RECORDING) {
                    record.stop()
                }
                record.release()
            }
        } catch (e: Exception) {
            Log.w(TAG, "AudioRecord durdurulurken hata (Graceful): ${e.message}")
        } finally {
            audioRecord = null
            recordingThread = null
        }
    }
}
