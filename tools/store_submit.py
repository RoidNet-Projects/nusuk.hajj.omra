#!/usr/bin/env python3
"""Store audit / Play send / Apple submit / verify for nusuk.hajj.omra.
API only. Modes via MODE env: audit, play, apple, verify.
Guard: package/bundle must be com.roidnet.nusuk.hajj.omra (ours)."""
import os, sys, time, json, base64
import requests, jwt

PKG = "com.roidnet.nusuk.hajj.omra"
VERSION = os.environ.get("VERSION_NAME", "2.0.6")
CODE = int(os.environ.get("VERSION_CODE", "1058"))
PRODUCT = "com.roidnet.nusuk.hajj.omra.remove_ads_lifetime"
RC_PROJECT = "projeb1034ed"
MODE = os.environ.get("MODE", "audit")
NOTES_AR = "إصلاح شاشة البداية وتحسين تحميل الإعلانات دون تغيير المحتوى."
NOTES_EN = "Splash screen fix and ad loading improvements. Content unchanged."
REVIEW_NOTES = """Nusuk Hajj and Umrah (نسك الحج والعمرة) is a free Arabic app for Hajj and Umrah guidance: step-by-step rites, articles, adhkar/tasbih, live broadcast links, currency helper, favorites, and the full Quran (Hafs) with audio and tafsir.

Access: no account or login. All content is free and open to everyone, including reviewers. On first launch a privacy notice appears; tap agree to continue.

Ads: banner, native, interstitial, app-open and an optional rewarded ad (watch to open a bonus dua; nothing is locked behind it). Ads are non-personalized; no App Tracking Transparency prompt and no tracking. Quran section shows no ads.

Purchase: one optional lifetime in-app purchase, Remove Ads ($4.99), which removes all ads forever. It unlocks no content because all content is already free. Restore is on the remove-ads page (home card) and in settings. Purchases are handled with RevenueCat.

External services: Google AdMob (ads), RevenueCat (purchase state), Firebase Crashlytics (crash reports). No user content is uploaded.

Regional: Arabic UI for all regions; content is the same worldwide."""

def asc_token():
    key = os.environ["ASC_KEY_P8"].strip()
    if "BEGIN PRIVATE KEY" not in key:
        try: key = base64.b64decode(key).decode()
        except Exception: key = key.replace("\\n", "\n")
    now = int(time.time())
    return jwt.encode({"iss": os.environ["ASC_ISSUER_ID"], "iat": now,
                       "exp": now + 1200, "aud": "appstoreconnect-v1"}, key,
                      algorithm="ES256",
                      headers={"kid": os.environ["ASC_KEY_ID"], "typ": "JWT"})

class ASC:
    def __init__(self):
        self.h = {"Authorization": "Bearer " + asc_token(),
                  "Content-Type": "application/json"}
        self.base = "https://api.appstoreconnect.apple.com"
    def call(self, method, path, body=None, params=None):
        r = requests.request(method, self.base + path, headers=self.h,
                             json=body, params=params, timeout=90)
        print("ASC", method, path, r.status_code)
        if r.status_code >= 400:
            print(r.text[:800])
        return r
    def app(self):
        r = self.call("GET", "/v1/apps", params={"filter[bundleId]": PKG, "limit": 5})
        data = r.json().get("data", [])
        assert data, "ASC app not found for bundle"
        a = data[0]
        print("ASC_APP", a["id"], a["attributes"].get("name"),
              a["attributes"].get("bundleId"))
        assert a["attributes"].get("bundleId") == PKG
        return a["id"]
    def versions(self, app_id):
        r = self.call("GET", f"/v1/apps/{app_id}/appStoreVersions",
                      params={"limit": 20})
        out = []
        for v in r.json().get("data", []):
            at = v["attributes"]
            print("ASC_VERSION", v["id"], at.get("versionString"),
                  at.get("appStoreState"), at.get("releaseType"))
            out.append(v)
        return out
    def builds(self, app_id):
        r = self.call("GET", "/v1/builds",
                      params={"filter[app]": app_id, "limit": 20,
                              "sort": "-uploadedDate"})
        out = []
        for b in r.json().get("data", []):
            at = b["attributes"]
            print("ASC_BUILD", b["id"], at.get("version"),
                  at.get("processingState"), at.get("uploadedDate"))
            out.append(b)
        return out
    def products(self, app_id):
        r = self.call("GET", f"/v1/apps/{app_id}/inAppPurchasesV2",
                      params={"limit": 50})
        for p in r.json().get("data", []):
            print("ASC_IAP", p["id"], p["attributes"].get("productId"),
                  p["attributes"].get("state"))
        return r.json().get("data", [])

def play_token():
    from google.oauth2 import service_account
    import google.auth.transport.requests as gtr
    info = json.loads(os.environ["GOOGLE_PLAY_SERVICE_ACCOUNT_JSON"])
    creds = service_account.Credentials.from_service_account_info(
        info, scopes=["https://www.googleapis.com/auth/androidpublisher"])
    creds.refresh(gtr.Request())
    return creds.token

class Play:
    def __init__(self):
        self.h = {"Authorization": "Bearer " + play_token(),
                  "Content-Type": "application/json"}
        self.base = "https://androidpublisher.googleapis.com/androidpublisher/v3"
        self.up = "https://androidpublisher.googleapis.com/upload/androidpublisher/v3"
    def call(self, method, path, body=None, upload=None):
        url = (self.up if upload else self.base) + path
        if upload:
            r = requests.request(method, url, headers={
                "Authorization": self.h["Authorization"],
                "Content-Type": "application/octet-stream"},
                data=upload, timeout=600)
        else:
            r = requests.request(method, url, headers=self.h, json=body, timeout=120)
        print("PLAY", method, path.split("?")[0], r.status_code)
        if r.status_code >= 400:
            print(r.text[:800])
        return r
    def audit(self):
        r = self.call("POST", f"/applications/{PKG}/edits", {})
        assert r.status_code == 200, "play edit create failed (app ours?)"
        eid = r.json()["id"]
        try:
            r = self.call("GET", f"/applications/{PKG}/edits/{eid}/tracks/production")
            print("PLAY_PROD_TRACK", json.dumps(r.json())[:1200])
            r = self.call("GET", f"/applications/{PKG}/edits/{eid}/listings")
            for l in r.json().get("listings", []):
                print("PLAY_LISTING", l.get("language"), l.get("title"))
            r = self.call("GET", f"/applications/{PKG}/inappproducts")
            for p in r.json().get("inappproduct", []):
                print("PLAY_IAP", p.get("sku"), p.get("status"),
                      json.dumps(p.get("defaultPrice"))[:200])
            r = self.call("GET", f"/applications/{PKG}/subscriptions")
            print("PLAY_SUBS", len(r.json().get("subscriptions", [])))
        finally:
            self.call("DELETE", f"/applications/{PKG}/edits/{eid}")
    def send(self, aab_path):
        r = self.call("POST", f"/applications/{PKG}/edits", {})
        assert r.status_code == 200
        eid = r.json()["id"]
        with open(aab_path, "rb") as f:
            data = f.read()
        print("AAB_BYTES", len(data))
        r = self.call("POST",
                      f"/applications/{PKG}/edits/{eid}/bundles?uploadType=media",
                      upload=data)
        assert r.status_code == 200, "bundle upload failed"
        vc = r.json().get("versionCode")
        print("PLAY_BUNDLE_UPLOADED", vc)
        assert int(vc) == CODE, f"bundle code {vc} != {CODE}"
        notes = [{"language": "ar", "text": NOTES_AR},
                 {"language": "en-US", "text": NOTES_EN}]
        body = {"track": "production", "releases": [{
            "name": VERSION, "versionCodes": [str(CODE)],
            "status": "completed", "releaseNotes": notes}]}
        r = self.call("PUT", f"/applications/{PKG}/edits/{eid}/tracks/production", body)
        assert r.status_code == 200, "track update failed"
        # Explicit send for review: commit without changesNotSentForReview.
        r = self.call("POST",
                      f"/applications/{PKG}/edits/{eid}:commit?changesNotSentForReview=false",
                      {})
        assert r.status_code == 200, "explicit send commit failed"
        print("PLAY_SENT_FOR_REVIEW", VERSION, CODE)
        # Independent read-back in a fresh edit.
        r = self.call("POST", f"/applications/{PKG}/edits", {})
        eid2 = r.json()["id"]
        try:
            r = self.call("GET", f"/applications/{PKG}/edits/{eid2}/tracks/production")
            print("PLAY_READBACK", json.dumps(r.json())[:1500])
            assert str(CODE) in json.dumps(r.json()), "code not in read-back track"
        finally:
            self.call("DELETE", f"/applications/{PKG}/edits/{eid2}")

def rc_audit():
    key = os.environ.get("REVENUECAT_DEV_KEY", "")
    if not key:
        print("RC_KEY_ABSENT"); return
    h = {"Authorization": "Bearer " + key}
    base = f"https://api.revenuecat.com/v2/projects/{RC_PROJECT}"
    for path in ["/apps?limit=50", "/products?limit=100",
                 "/entitlements?limit=50", "/offerings?limit=50"]:
        r = requests.get(base + path, headers=h, timeout=60)
        print("RC", path, r.status_code)
        if r.status_code == 200:
            for item in r.json().get("items", []):
                print("RC_ITEM", path.split("?")[0], json.dumps(item)[:400])
        else:
            print(r.text[:300])

def apple_submit(asc):
    app_id = asc.app()
    versions = asc.versions(app_id)
    builds = asc.builds(app_id)
    asc.products(app_id)
    build = next((b for b in builds
                  if str(b["attributes"].get("version")) == str(CODE)
                  and b["attributes"].get("processingState") == "VALID"), None)
    assert build, f"build {CODE} not VALID yet"
    ver = next((v for v in versions
                if v["attributes"].get("versionString") == VERSION), None)
    if ver is None:
        body = {"data": {"type": "appStoreVersions",
                         "attributes": {"platform": "IOS",
                                        "versionString": VERSION,
                                        "releaseType": "AFTER_APPROVAL",
                                        "copyright": "2026 RoidNet"},
                         "relationships": {"app": {"data": {
                             "type": "apps", "id": app_id}}}}}
        r = asc.call("POST", "/v1/appStoreVersions", body)
        assert r.status_code in (200, 201), "version create failed"
        ver = r.json()["data"]
        print("ASC_VERSION_CREATED", ver["id"], VERSION)
    vid = ver["id"]
    state = ver["attributes"].get("appStoreState")
    print("ASC_TARGET_VERSION", vid, VERSION, state,
          ver["attributes"].get("releaseType"))
    if state in ("WAITING_FOR_REVIEW", "IN_REVIEW", "READY_FOR_SALE",
                 "PENDING_DEVELOPER_RELEASE"):
        print("ASC_ALREADY_SUBMITTED_OR_LIVE", state); return
    # Attach build + AFTER_APPROVAL.
    r = asc.call("PATCH", f"/v1/appStoreVersions/{vid}", {"data": {
        "type": "appStoreVersions", "id": vid,
        "attributes": {"releaseType": "AFTER_APPROVAL"},
        "relationships": {"build": {"data": {"type": "builds",
                                              "id": build["id"]}}}}})
    assert r.status_code == 200, "attach build failed"
    # whatsNew per localization.
    r = asc.call("GET", f"/v1/appStoreVersions/{vid}/appStoreVersionLocalizations",
                 params={"limit": 50})
    for loc in r.json().get("data", []):
        lang = loc["attributes"].get("locale", "")
        text = NOTES_AR if lang.startswith("ar") else NOTES_EN
        rr = asc.call("PATCH",
                      f"/v1/appStoreVersionLocalizations/{loc['id']}",
                      {"data": {"type": "appStoreVersionLocalizations",
                                "id": loc["id"],
                                "attributes": {"whatsNew": text}}})
        print("ASC_WHATSNEW", lang, rr.status_code)
    # Review notes (preserve contact fields).
    r = asc.call("GET", f"/v1/appStoreVersions/{vid}/appStoreReviewDetail")
    detail = r.json().get("data")
    if detail:
        did = detail["id"]
        print("ASC_REVIEW_DETAIL", did,
              "notes_len", len(detail["attributes"].get("notes") or ""))
        r = asc.call("PATCH", f"/v1/appStoreReviewDetails/{did}", {"data": {
            "type": "appStoreReviewDetails", "id": did,
            "attributes": {"notes": REVIEW_NOTES}}})
        assert r.status_code == 200, "review notes patch failed"
        r = asc.call("GET", f"/v1/appStoreVersions/{vid}/appStoreReviewDetail")
        notes = r.json()["data"]["attributes"].get("notes") or ""
        print("ASC_REVIEW_NOTES_READBACK_LEN", len(notes))
        assert "Remove Ads" in notes
    # Submit via reviewSubmissions.
    r = asc.call("POST", "/v1/reviewSubmissions", {"data": {
        "type": "reviewSubmissions", "attributes": {"platform": "IOS"},
        "relationships": {"app": {"data": {"type": "apps", "id": app_id}}}}})
    assert r.status_code in (200, 201), "reviewSubmission create failed"
    sub_id = r.json()["data"]["id"]
    r = asc.call("POST", "/v1/reviewSubmissionItems", {"data": {
        "type": "reviewSubmissionItems",
        "relationships": {
            "reviewSubmission": {"data": {"type": "reviewSubmissions",
                                          "id": sub_id}},
            "appStoreVersion": {"data": {"type": "appStoreVersions",
                                         "id": vid}}}}})
    assert r.status_code in (200, 201), "reviewSubmission item failed"
    r = asc.call("PATCH", f"/v1/reviewSubmissions/{sub_id}", {"data": {
        "type": "reviewSubmissions", "id": sub_id,
        "attributes": {"submitted": True}}})
    assert r.status_code == 200, "submit patch failed"
    print("ASC_SUBMITTED", sub_id, VERSION, CODE)
    # Independent read-back.
    versions = asc.versions(app_id)
    ver = next(v for v in versions if v["id"] == vid)
    print("ASC_READBACK", VERSION, ver["attributes"].get("appStoreState"),
          ver["attributes"].get("releaseType"))

def main():
    print("MODE", MODE, "PKG", PKG, "VERSION", VERSION, CODE)
    for name in ["GOOGLE_PLAY_SERVICE_ACCOUNT_JSON", "ASC_KEY_P8",
                 "REVENUECAT_DEV_KEY"]:
        print("SECRET_PRESENT", name, bool(os.environ.get(name)))
    if MODE == "audit":
        Play().audit()
        asc = ASC(); app_id = asc.app(); asc.versions(app_id)
        asc.builds(app_id); asc.products(app_id)
        rc_audit()
    elif MODE == "play":
        Play().send(os.environ.get("AAB_PATH", "aab/app-release.aab"))
    elif MODE == "apple":
        apple_submit(ASC())
    elif MODE == "verify":
        Play().audit()
        asc = ASC(); app_id = asc.app(); asc.versions(app_id)
        asc.builds(app_id); asc.products(app_id)
        rc_audit()
    else:
        sys.exit(f"unknown MODE {MODE}")
    print("STORE_SUBMIT_DONE", MODE)

if __name__ == "__main__":
    main()
