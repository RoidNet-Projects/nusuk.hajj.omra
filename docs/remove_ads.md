# Remove-ads lifetime purchase (2026-12-21)

Muhammad decision: one simple lifetime remove-ads purchase for
nusuk.hajj.omra (100K+ installs, 4.7). No content locked, no
subscriptions, no paywall. All Hajj/Umrah content stays fully free.

## Price check (2026-12-21)
- Hajj & Umrah Guide (Apple): Premium Lifetime $39.99 (also unlocks
  extra audio/maps), yearly $9.99, monthly $1.99.
- Al Quran / Quran English / Islamic App (Apple): Remove Ads
  (Lifetime) $49.99 bundled with premium features.
- Ours removes ads only, Arabic audience, religious content free:
  $4.99 one-time is best value by a wide margin.

## Product (identical everywhere)
- ID: com.roidnet.nusuk.hajj.omra.remove_ads_lifetime
- Google Play: one-time product, buy option, US $4.99
  (needs BILLING permission in an uploaded artifact first;
  Play returned 400 "request billing permission" on 2026-12-21
  before this build existed).
- Apple: NON_CONSUMABLE, USA $4.99, 175 territories,
  id 6850363337, review note filled; review screenshot to upload
  from the tested build before submission.
- RevenueCat: project projeb1034ed (nusuk.hajj.omra), entitlement
  pro, offering default (current), package $rc_lifetime with both
  store products attached, store credentials configured.
- Code: IAPConfig.removeAdsProductId, PurchaseService,
  RemoveAdsPage (Settings + home entry), restore included.
  Purchase stops banner, native, interstitial, app-open and HMS
  formats; cached entitlement keeps ads off offline.
