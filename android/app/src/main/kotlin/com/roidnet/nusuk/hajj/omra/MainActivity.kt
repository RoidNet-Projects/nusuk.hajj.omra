package com.roidnet.nusuk.hajj.omra

import android.content.Context
import android.content.pm.PackageManager
import android.util.Log
import android.view.LayoutInflater
import android.widget.Button
import android.widget.ImageView
import android.widget.LinearLayout
import android.widget.RatingBar
import android.widget.TextView
import com.google.android.gms.ads.nativead.MediaView
import com.google.android.gms.ads.nativead.NativeAd
import com.google.android.gms.ads.nativead.NativeAdView
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugins.googlemobileads.GoogleMobileAdsPlugin
import io.flutter.plugins.googlemobileads.GoogleMobileAdsPlugin.NativeAdFactory

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        // MethodChannel for platform detection
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.roidnet/platform_detect")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "hasGms" -> result.success(hasGms(this))
                    "hasHms" -> result.success(hasHms(this))
                    else -> result.notImplemented()
                }
            }

        // Register Native Ad Factory for AdMob native ads
        GoogleMobileAdsPlugin.registerNativeAdFactory(
            flutterEngine,
            "listTile",
            NativeAdFactoryImpl(this)
        )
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

class NativeAdFactoryImpl(private val context: Context) : NativeAdFactory {
    override fun createNativeAd(nativeAd: NativeAd, customOptions: Map<String, Any>?): NativeAdView {
        val inflater = context.getSystemService(Context.LAYOUT_INFLATER_SERVICE) as LayoutInflater
        val adView = inflater.inflate(R.layout.native_ad_layout, null) as NativeAdView

        try {
            // Headline
            adView.findViewById<TextView>(R.id.ad_headline)?.let {
                it.text = nativeAd.headline
                it.visibility = android.view.View.VISIBLE
                adView.headlineView = it
            }

            // Body
            adView.findViewById<TextView>(R.id.ad_body)?.let {
                it.text = nativeAd.body
                it.visibility = android.view.View.VISIBLE
                adView.bodyView = it
            }

            // Call to Action
            adView.findViewById<Button>(R.id.ad_call_to_action)?.let {
                it.text = nativeAd.callToAction
                it.visibility = android.view.View.VISIBLE
                adView.callToActionView = it
            }

            // Icon
            adView.findViewById<ImageView>(R.id.ad_icon)?.let { iconView ->
                nativeAd.icon?.let {
                    iconView.setImageDrawable(it.drawable)
                    iconView.visibility = android.view.View.VISIBLE
                } ?: run {
                    iconView.visibility = android.view.View.GONE
                }
                adView.iconView = iconView
            }

            // Advertiser
            adView.findViewById<TextView>(R.id.ad_advertiser)?.let {
                it.text = nativeAd.advertiser
                it.visibility = android.view.View.VISIBLE
                adView.advertiserView = it
            }

            // Star Rating
            adView.findViewById<LinearLayout>(R.id.ad_stars)?.let { starsContainer ->
                nativeAd.starRating?.let {
                    if (it.toDouble() > 0) {
                        val ratingBar = RatingBar(context, null, android.R.attr.ratingBarStyleSmall)
                        ratingBar.numStars = 5
                        ratingBar.rating = it.toFloat()
                        starsContainer.removeAllViews()
                        starsContainer.addView(ratingBar)
                        starsContainer.visibility = android.view.View.VISIBLE
                    } else {
                        starsContainer.visibility = android.view.View.GONE
                    }
                } ?: run {
                    starsContainer.visibility = android.view.View.GONE
                }
            }

            // Media View
            adView.findViewById<MediaView>(R.id.ad_media)?.let {
                it.mediaContent = nativeAd.mediaContent
                it.visibility = android.view.View.VISIBLE
                adView.mediaView = it
            }

            // Set the native ad
            adView.setNativeAd(nativeAd)

        } catch (e: Exception) {
            Log.e("NativeAdFactory", "Error setting up native ad views", e)
        }

        return adView
    }
}
