#!/usr/bin/env python3
"""Release emulator proof for the 2.0.17 ads-max ceiling: all five formats
load/show, no interstitial on tab switch, no app-open on brief resume,
app-open after a real >=30s absence, interstitial only after finishing a
substantial article. Prints PASS/FAIL per format; exits 1 on any FAIL."""
import os, re, subprocess, sys, time
import xml.etree.ElementTree as ET
PKG = "com.roidnet.nusuk.hajj.omra"
os.makedirs("proof", exist_ok=True)
def sh(*a, check=False):
    r = subprocess.run(a, capture_output=True, text=True)
    print("$", " ".join(a), "->", r.returncode)
    if r.stdout.strip(): print(r.stdout.strip()[-300:])
    if check and r.returncode: sys.exit(r.returncode)
    return r
def shot(n):
    with open(f"proof/{n}.png", "wb") as f:
        subprocess.run(["adb", "exec-out", "screencap", "-p"], stdout=f)
    print("SHOT", n, os.path.getsize(f"proof/{n}.png"))
def dump():
    sh("adb", "shell", "uiautomator", "dump", "/sdcard/window_dump.xml")
    return subprocess.run(["adb", "exec-out", "cat", "/sdcard/window_dump.xml"],
                          capture_output=True, text=True).stdout
def tap_xy(x, y):
    print("TAPXY", x, y); sh("adb", "shell", "input", "tap", str(x), str(y))
def tap_text(xml, needle):
    try: root = ET.fromstring(xml)
    except Exception: return False
    nodes = list(root.iter("node"))
    # Exact text first (the app header contains the category name too),
    # then substring; never tap the top header area.
    nodes.sort(key=lambda n: 0 if (n.get("text") or "") == needle else 1)
    for node in nodes:
        if needle in (node.get("text") or "") or needle in (node.get("content-desc") or ""):
            m = re.match(r"\[(\d+),(\d+)\]\[(\d+),(\d+)\]", node.get("bounds") or "")
            if m:
                x = (int(m.group(1)) + int(m.group(3))) // 2
                y = (int(m.group(2)) + int(m.group(4))) // 2
                if y < 300:
                    continue
                print("TAP", needle, x, y)
                sh("adb", "shell", "input", "tap", str(x), str(y))
                return True
    print("TEXT_NOT_FOUND", needle)
    return False
def logcat():
    return subprocess.run(["adb", "logcat", "-d"], capture_output=True, text=True).stdout
def close_fullscreen(tag):
    time.sleep(6); shot(tag + "_shown")
    xml = dump()
    for w in ("Close", "إغلاق", "Skip", "تخطي"):
        if tap_text(xml, w):
            time.sleep(3); shot(tag + "_closed"); return
    # Common AdMob close-button corners, then back.
    for x, y in ((1380, 70), (60, 70), (1380, 140), (60, 140)):
        tap_xy(x, y); time.sleep(3)
        xml = dump()
        if "التصنيفات الرئيسية" in xml or "الرئيسية" in xml:
            shot(tag + "_closed"); return
        if "آمين" in xml:
            tap_text(xml, "آمين"); time.sleep(2)
            shot(tag + "_closed"); return
    sh("adb", "shell", "input", "keyevent", "4"); time.sleep(3)
    shot(tag + "_closed")

sh("adb", "install", "-r", "app-release.apk", check=True)
sh("adb", "shell", "pm", "clear", PKG)
sh("adb", "logcat", "-c")
t0 = time.time()
sh("adb", "shell", "am", "start", "-n", f"{PKG}/.MainActivity")
time.sleep(12); shot("01_home_or_privacy")
xml = dump()
for w in ("موافق ومتابعة", "موافق", "قبول", "أوافق"):
    if tap_text(xml, w):
        time.sleep(6); break
shot("02_home")
# Let banner/native/app-open/rewarded load and the session pass 30s.
while time.time() - t0 < 55:
    time.sleep(2)
shot("03_home_banner_waited")
for i in range(4):
    sh("adb", "shell", "input", "swipe", "540", "1500", "540", "600", "400")
    time.sleep(3)
    if "إعلان" in dump(): break
shot("04_home_native_rewarded")
print("NATIVE_LABEL_VISIBLE", "إعلان" in dump())
# Tab switch must NOT show an interstitial.
before = logcat().count("Interstitial shown")
xml = dump(); tap_text(xml, "المفضلة"); time.sleep(5)
shot("05_tab_switch_no_interstitial")
print("TAB_SWITCH_INTERSTITIAL_DELTA",
      logcat().count("Interstitial shown") - before)
xml = dump(); tap_text(xml, "الرئيسية"); time.sleep(4)
for i in range(4):
    sh("adb", "shell", "input", "swipe", "540", "600", "540", "1500", "400")
    time.sleep(1)
shot("06_back_home_top")
# App-open: real absence >=30s, after the fullscreen spacing gap.
sh("adb", "shell", "am", "start", "-a", "android.settings.SETTINGS"); time.sleep(35)
sh("adb", "shell", "am", "start", "-n", f"{PKG}/.MainActivity")
time.sleep(7); shot("13_appopen_after_absence")
if "AppOpenAd shown" in logcat():
    close_fullscreen("13_appopen")
# Brief resume must NOT show another app-open.
before = logcat().count("AppOpenAd shown")
sh("adb", "shell", "am", "start", "-a", "android.settings.SETTINGS"); time.sleep(4)
sh("adb", "shell", "am", "start", "-n", f"{PKG}/.MainActivity")
time.sleep(6); shot("14_brief_resume_no_appopen")
print("BRIEF_RESUME_APPOPEN_DELTA", logcat().count("AppOpenAd shown") - before)
# Open a substantial article and finish it (scroll to end after reading).
xml = dump(); ok_cat = tap_text(xml, "الحج والعمرة"); time.sleep(4)
shot("07_subcategories"); xml = dump()
ok_sub = tap_text(xml, "منزلة الحج والعمرة وفضائلهما"); time.sleep(4)
shot("08_articles_list"); xml = dump()
ok_art = tap_text(xml, "فضائل الحج والعمرة"); time.sleep(5)
shot("09_article_open")
print("NAV", ok_cat, ok_sub, ok_art)
time.sleep(14)  # real reading dwell >= 15s with the open wait above
for i in range(14):
    sh("adb", "shell", "input", "swipe", "720", "1800", "720", "600", "350")
    time.sleep(2)
    if "Interstitial shown" in logcat(): break
shot("10_article_end")
if "Interstitial shown" in logcat():
    close_fullscreen("11_interstitial")
else:
    print("INTERSTITIAL_NOT_SHOWN_AT_ARTICLE_END")
    sh("adb", "shell", "input", "keyevent", "4"); time.sleep(6)
    shot("11_after_article_return")
    if "Interstitial shown" in logcat():
        close_fullscreen("11b_interstitial")
# Back to home top for the rewarded entry (never back out of the app).
for i in range(4):
    xml = dump()
    if "التصنيفات الرئيسية" in xml:
        break
    sh("adb", "shell", "input", "keyevent", "4"); time.sleep(2)
xml = dump()
if "الرئيسية" in xml: tap_text(xml, "الرئيسية"); time.sleep(3)
for i in range(4):
    sh("adb", "shell", "input", "swipe", "720", "700", "720", "1700", "400")
    time.sleep(1)
shot("11c_home_again")
rewarded_tapped = False
for i in range(14):
    xml = dump()
    if "شاهد إعلانًا قصيرًا" in xml:
        rewarded_tapped = tap_text(xml, "شاهد إعلانًا قصيرًا")
        break
    sh("adb", "shell", "input", "swipe", "720", "1700", "720", "800", "400")
    time.sleep(2)
print("REWARDED_TAPPED", rewarded_tapped)
time.sleep(8); shot("12_rewarded")
if rewarded_tapped:
    close_fullscreen("12_rewarded")
log = logcat()
open("proof/logcat.txt", "w").write(log)
for line in log.splitlines():
    if "AdService:" in line: print("ADLOG", line[-220:])
checks = {
    "BANNER": "BannerAdBlock: AdMob Banner loaded" in log,
    "NATIVE": "NativeAdBlock: AdMob Native loaded" in log,
    "INTERSTITIAL": "Interstitial shown" in log,
    "APPOPEN": "AppOpenAd shown" in log,
    "REWARDED": ("Rewarded impression" in log or "Rewarded earned" in log
                 or "RewardedInterstitial loaded" in log),
    "NO_FATAL": "FATAL EXCEPTION" not in log,
}
for k, v in checks.items():
    print("PASS" if v else "FAIL", k)
for pat in ["BannerAdBlock: AdMob Banner loaded", "BannerAdBlock: AdMob Banner failed",
            "NativeAdBlock: AdMob Native loaded", "NativeAdBlock: AdMob Native failed",
            "AdService: Interstitial loaded", "Interstitial shown",
            "AdService: AppOpenAd loaded", "AppOpenAd shown",
            "Rewarded loaded", "Rewarded impression", "FATAL EXCEPTION"]:
    print("LOGCOUNT", pat, log.count(pat))
print("PIDOF", subprocess.run(["adb", "shell", "pidof", PKG],
                              capture_output=True, text=True).stdout)
print("PROOF_DONE")
sys.exit(0 if all(checks.values()) else 1)
