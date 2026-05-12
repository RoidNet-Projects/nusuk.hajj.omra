-ignorewarnings
# Flutter rules
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }

# Huawei (HMS) Rules
-keep class com.huawei.hianalytics.** { *; }
-keep class com.huawei.hms.** { *; }
-keep class com.huawei.agconnect.** { *; }
-dontwarn com.huawei.**
-keep class com.huawei.hianalytics.process.** { *; }
-keep class com.huawei.hms.hquic.** { *; }
-keep class com.huawei.hms.network.** { *; }

# Cronet / Network Rules
-keep class org.chromium.** { *; }
-keep class org.conscrypt.** { *; }
-dontwarn org.chromium.**
-dontwarn org.conscrypt.**
-dontwarn org.apache.http.**
-dontwarn com.huawei.hms.hquic.**
-dontwarn com.huawei.hms.network.**
-dontwarn org.conscrypt.**

# AdMob Rules
-keep class com.google.android.gms.ads.** { *; }
-keep class com.google.ads.** { *; }
-dontwarn com.google.android.gms.ads.**
-dontwarn com.google.ads.**

# Play Core (Split Install) - Fixes R8 errors for deferred components
-dontwarn com.google.android.play.core.**
