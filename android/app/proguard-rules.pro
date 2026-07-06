-keep class com.deepseekmonitor.deepseek_monitor.** { *; }
-keepattributes *Annotation*
-keep class io.flutter.** { *; }
-dontwarn io.flutter.**

# Keep widget provider
-keep class com.deepseekmonitor.deepseek_monitor.DeepSeekWidgetProvider { *; }

# Dio / okhttp
-keep class okhttp3.** { *; }
-dontwarn okhttp3.**

# Flutter plugins
-keep class androidx.lifecycle.** { *; }
