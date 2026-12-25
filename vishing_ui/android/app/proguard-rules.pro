# Vishing Analyzer V2 - ProGuard / R8 Rules
-keep class com.vishinganalyzer.app.** { *; }
-keep class id.flutter.flutter_background_service.** { *; }
-keepclassmembers class * extends android.accessibilityservice.AccessibilityService { *; }
-keepclassmembers class * extends android.service.notification.NotificationListenerService { *; }
