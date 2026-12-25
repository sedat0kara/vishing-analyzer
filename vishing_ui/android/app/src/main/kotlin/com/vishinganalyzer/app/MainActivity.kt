package com.vishinganalyzer.app

import androidx.annotation.Keep
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.FlutterEngineCache

@Keep
class MainActivity : FlutterFragmentActivity() {

    companion object {
        const val MAIN_ENGINE_ID = "vishing_main_engine"

        @Volatile
        var accessibilityServiceInstance: CallRecordAccessibilityService? = null
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        // Engine'i FlutterEngineCache içine kaydet (ProGuard-safe erişim için)
        FlutterEngineCache.getInstance().put(MAIN_ENGINE_ID, flutterEngine)

        // Tüm MethodChannel ve EventChannel'ları tek merkezden (Single Source of Truth) kaydet
        CallRecordAccessibilityService.registerChannels(
            applicationContext,
            flutterEngine.dartExecutor.binaryMessenger
        )
    }

    override fun onDestroy() {
        FlutterEngineCache.getInstance().remove(MAIN_ENGINE_ID)
        super.onDestroy()
    }
}
