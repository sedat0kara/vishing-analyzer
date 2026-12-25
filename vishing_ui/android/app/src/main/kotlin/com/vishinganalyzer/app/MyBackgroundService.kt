package com.vishinganalyzer.app

import android.util.Log
import androidx.annotation.Keep
import id.flutter.flutter_background_service.BackgroundService
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.FlutterEngineCache

/**
 * ProGuard / R8 Uyumlu Arka Plan Servisi.
 * Kırılgan Java Reflection (declaredFields / isAccessible) kodları tamamen kaldırıldı.
 * Kanal kayıtları FlutterEngineCache ve merkezi CallRecordAccessibilityService.registerChannels
 * üzerinden standart ve tip güvenli şekilde yönetilir.
 */
@Keep
class MyBackgroundService : BackgroundService() {

    companion object {
        private const val TAG = "MyBackgroundService"
        const val BG_ENGINE_ID = "vishing_background_engine"
    }

    override fun onCreate() {
        super.onCreate()
        attachChannelsIfEngineCached()
    }

    /**
     * Standart FlutterEngineCache üzerinden kayıtlı motor varsa kanalları bağlar.
     * Reflection kullanmaz; R8/ProGuard küçültmesinde (obfuscation) kırılmaz.
     */
    @Keep
    fun registerWithEngine(engine: FlutterEngine) {
        try {
            FlutterEngineCache.getInstance().put(BG_ENGINE_ID, engine)
            CallRecordAccessibilityService.registerChannels(
                applicationContext,
                engine.dartExecutor.binaryMessenger
            )
            Log.d(TAG, "Arka plan FlutterEngine kanalları Reflection olmadan kaydedildi.")
        } catch (e: Exception) {
            Log.e(TAG, "Arka plan kanal kaydı hatası: ${e.message}")
        }
    }

    private fun attachChannelsIfEngineCached() {
        try {
            val cachedEngine = FlutterEngineCache.getInstance().get(BG_ENGINE_ID)
                ?: FlutterEngineCache.getInstance().get(MainActivity.MAIN_ENGINE_ID)

            if (cachedEngine != null) {
                CallRecordAccessibilityService.registerChannels(
                    applicationContext,
                    cachedEngine.dartExecutor.binaryMessenger
                )
                Log.d(TAG, "FlutterEngineCache üzerinden kanallar başarıyla bağlandı.")
            }
        } catch (e: Exception) {
            Log.w(TAG, "Engine cache kontrolü sırasında uyarı: ${e.message}")
        }
    }
}
