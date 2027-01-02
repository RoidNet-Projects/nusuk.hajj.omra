# Nusuk final 2.0.22+1074 (Muhammad 2027-01-02)

One final checked APK for Muhammad's test. No store upload before his test.

## Package (9 sections)
Hajj/Umrah choice from the start, beautiful image first, simple Fusha,
no "outputs" wording. Sections: personal plan, safety QR card, family
dua register (automatic inside the app via nusuk.roidnet.com, never
GitHub/WhatsApp), important photos full-screen, designed certificate
(photo/date/share), checklist/reminders/passport, huge personalized
file + PDF (25 Umrah / 29 Hajj chapters, 320+ steps), health/medicines,
appointments/numbers. Preview shows a ready example; real use is locked
before purchase. The nine cards scroll away with the page (not static,
no fixed header eating the screen), full words, nothing clipped.

## Products (separate, verified read-back 2027-01-02)
- remove_ads_lifetime 4.99 USD: ads off forever only. Existing buyers
  (incl. the Apple buyer) preserved; package NOT included.
- premium_package_lifetime 9.99 USD: full package forever + ads off
  30 days from purchase. Play ACTIVE, Apple READY_TO_SUBMIT (submits
  with the next version), RevenueCat premium entitlement matched;
  pro entitlement stays remove-ads only.

## Ads (maximum safe ceiling, all 5 formats actually shown)
Pre-restriction build: interstitial on every tab switch/article open,
45s, no cap + dense natives -> AdMob restriction. Revenue
2026-12-31 -> 2027-01-01 (TRY): app-open 106.63/419imp -> 49.13/238,
banner 88.23/1117 -> 49.44/927, interstitial 97.23/322 -> 42.34/177,
native 61.27/873 -> 33.73/747 (native 17.3% of revenue, eCPM
70.18 -> 45.15). Native cause also fixed: MediaView was 345x72
(Google demonetizes <120x120), now 140dp Android / 140pt iOS.
Current ceiling: interstitial 75s cooldown, 10/session, completion
breaks only, 45s gap after fullscreen; app-open 5min interval,
6/session, >=30s real absence; native every 5 cards / article every
1000 chars max 3, labelled, MediaView; adaptive banner above slim
bottom bar, collapses unfilled; rewarded entry visible on home.
No ads on Quran, package, purchase, or the rounds counter.

## Speed
Cold start: runApp first, nothing blocks the first frame; Firebase,
purchases, ads init after it. Cloudflare promo slider fetch deferred
3s (home renders first), Firestore update check deferred 8s,
precache after first frame. Cold-start time measured in proof CI.

## Competitor feature added
Tawaf/Sa'i rounds counter: huge tap area, 7-round dots, vibration,
undo/reset with clear text buttons, count persisted on device.
No religious content edited.

## Affiliates
Radical Storage luggage card added; only the inactive Hotellook
hotels card removed; all other affiliates unchanged. No Admitad
program/link inside the app.

## Admitad ownership (space 3048251)
Correct verification code e70d68abe8 (authorized API read-back).
Audit found neither the wrong e902 code nor the correct code in the
live Play full description or Apple promotional text/description.
Correct code appended to Play full description and Apple promotional
text, both read back 2027-01-02 (host run 53338364337). Apple
description is on the live 2.0.8 version (not editable); include the
code in the next version description. validation_passed was still
false right after; Admitad re-check may need the dashboard request.
