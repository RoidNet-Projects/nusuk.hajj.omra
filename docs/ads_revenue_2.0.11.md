# Nusuk ads revenue recovery 2.0.11+1063

## Why revenue fell

Version 2.0.8 fixed the AdMob restriction but over-corrected fullscreen
delivery. On 2027-01-01, Android 2.0.8 produced only 4 interstitial
impressions from 352 requests and 7 app-open impressions from 316 requests.
The only interstitial trigger was leaving an article after 20 seconds,
with content of at least 600 characters, no interstitial in the first
45 seconds, a 180-second cooldown, and a cap of 4 per session.

The pre-policy 2.0.6 pattern must not return: interstitial on every tab
switch and article open, 45-second cooldown, and no session cap. That was
the modified-behaviour/density pattern behind the restriction.

## 2.0.11 policy-safe increase

- Interstitial cooldown: 180 -> 120 seconds (the owner skills allow one
  every 2-3 minutes).
- Session cap: 4 -> 6; first eligibility: 45 -> 30 seconds.
- Article completion: 20 seconds/600 chars -> 15 seconds/400 chars.
- New natural completion breaks only:
  - currency conversion dialog closed after actual use;
  - exploration left after at least 45 seconds;
  - live stream left after at least 60 seconds;
  - tasbih reset only after completing at least 100 counts.
- No interstitial on tab switches, launch, app exit, Quran, premium,
  purchase, or settings flows.
- App-open: 30 -> 15 minute interval, real absence 60 -> 30 seconds,
  and a stricter 30-second gap after any fullscreen dismissal.
- Fullscreen overlap guard across interstitial, app-open, and rewarded.
- Interstitial preload is delayed until shortly before eligibility and
  reloads near the end of cooldown, reducing wasted requests.

Content, native/banner density, rewarded entry, and remove-ads ownership
are unchanged. Paid owners still receive no ads.

## Measurement and rollback

Compare equal full days by app version and format after rollout:
requests, impressions, match/show rate, eCPM, earnings, fullscreen CTR,
Saudi Arabia share/eCPM, and account-excluding-Nusuk control. Success is
more fullscreen impressions without CTR rising. If Policy Center warns
again or fullscreen CTR worsens materially, revert only the new triggers
and restore the 180-second/4-per-session gates; do not touch content.
