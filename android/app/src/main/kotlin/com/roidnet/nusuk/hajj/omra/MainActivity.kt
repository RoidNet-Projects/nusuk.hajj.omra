package com.roidnet.nusuk.hajj.omra

import android.content.Context
import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import android.widget.Button
import android.widget.ImageView
import android.widget.LinearLayout
import android.widget.RatingBar
import android.widget.TextView
import com.google.android.gms.ads.nativead.NativeAd
import com.google.android.gms.ads.nativead.NativeAdView
import io.flutter.embedding.android.FlutterActivity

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

        // Register Native Ad Factory for AdMob
        com.google.android.gms.ads.MobileAds.initialize(this)
        flutterEngine.plugins.get(com.google.android.gms.ads.flutteradmob.FlutterAdMobPlugin::class.java)
            ?.nativeAdFactoryRegistry?.registerAdFactory("listTile") { ad, context ->
                buildNativeAdView(ad, context)
            }
    }

    private fun buildNativeAdView(nativeAd: NativeAd, context: Context): NativeAdView {
        val inflater = context.getSystemService(Context.LAYOUT_INFLATER_SERVICE) as LayoutInflater
        val adView = inflater.inflate(R.layout.native_ad_layout, null) as NativeAdView

        // Headline
        val headlineView = adView.findViewById<TextView>(R.id.ad_headline)
        headlineView.text = nativeAd.headline
        adView.headlineView = headlineView

        // Body
        val bodyView = adView.findViewById<TextView>(R.id.ad_body)
        bodyView.text = nativeAd.body
        adView.bodyView = bodyView

        // Call to Action
        val ctaView = adView.findViewById<Button>(R.id.ad_call_to_action)
        ctaView.text = nativeAd.callToAction
        adView.callToActionView = ctaView

        // Icon
        val iconView = adView.findViewById<ImageView>(R.id.ad_icon)
        nativeAd.icon?.let {
            iconView.setImageDrawable(it.drawable)
            iconView.visibility = View.VISIBLE
        } ?: run {
            iconView.visibility = View.GONE
        }
        adView.iconView = iconView

        // Advertiser
        val advertiserView = adView.findViewById<TextView>(R.id.ad_advertiser)
        advertiserView.text = nativeAd.advertiser
        adView.advertiserView = advertiserView

        // Star Rating
        val starsContainer = adView.findViewById<LinearLayout>(R.id.ad_stars)
        nativeAd.starRating?.let {
            if (it.toDouble() > 0) {
                val ratingBar = RatingBar(context, null, android.R.attr.ratingBarStyleSmall)
                ratingBar.numStars = 5
                ratingBar.rating = it.toFloat()
                starsContainer.addView(ratingBar)
                starsContainer.visibility = View.VISIBLE
            } else {
                starsContainer.visibility = View.GONE
            }
        } ?: run {
            starsContainer.visibility = View.GONE
        }

        // Attribution (Ad badge)
        val attributionView = adView.findViewById<TextView>(R.id.ad_attribution)
        attributionView.text = "Ad"

        // Media View placeholder (using image if available)
        val mediaView = com.google.android.gms.ads.nativead.MediaView(context)
        mediaView.mediaContent = nativeAd.mediaContent
        adView.mediaView = mediaView

        // Set the native ad
        adView.setNativeAd(nativeAd)

        return adView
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
