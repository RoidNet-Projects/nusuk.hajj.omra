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

# ---------- Unity Ads & Mediation ----------
-keep class com.unity3d.ads.** { *; }
-keep class com.unity3d.services.** { *; }
-keep class com.google.ads.mediation.unity.** { *; }
-keep interface com.google.ads.mediation.unity.** { *; }

-dontwarn com.unity3d.ads.**
-dontwarn com.unity3d.services.**
-dontwarn com.google.ads.mediation.unity.**

# WorkManager / Room (launch crash: WorkDatabase creation under R8)
-keep class androidx.work.** { *; }
-keep class androidx.room.** { *; }
-keep class androidx.startup.** { *; }
-keep class * extends androidx.room.RoomDatabase { *; }
-dontwarn androidx.work.**
-dontwarn androidx.room.**

# Firebase + RevenueCat
-keep class com.google.firebase.** { *; }
-keep class com.revenuecat.** { *; }
-dontwarn com.google.firebase.**
-dontwarn com.revenuecat.**
