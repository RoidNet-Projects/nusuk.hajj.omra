package com.roidnet.nusuk.hajj.omra

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import android.content.Context
import android.content.pm.PackageManager

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.roidnet/platform_detect")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "hasGms" -> result.success(hasGms(this))
                    "hasHms" -> result.success(hasHms(this))
                    else -> result.notImplemented()
                }
            }
    }

    private fun hasGms(context: Context): Boolean {
        return try {
            context.packageManager.getPackageInfo("com.google.android.gms", 0)
            true
        } catch (e: PackageManager.NameNotFoundException) {
            false
        }
    }

    private fun hasHms(context: Context): Boolean {
        return try {
            context.packageManager.getPackageInfo("com.huawei.hwid", 0)
            true
        } catch (e: PackageManager.NameNotFoundException) {
            false
        }
    }
}
