#!/usr/bin/env python3
"""Release emulator proof: Radical Storage card present, Hotellook hotel card gone."""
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
def tap_text(xml, needle):
    try: root = ET.fromstring(xml)
    except Exception: return False
    for node in root.iter("node"):
        if needle in (node.get("text") or "") or needle in (node.get("content-desc") or ""):
            m = re.match(r"\[(\d+),(\d+)\]\[(\d+),(\d+)\]", node.get("bounds") or "")
            if m:
                x = (int(m.group(1)) + int(m.group(3))) // 2
                y = (int(m.group(2)) + int(m.group(4))) // 2
                if y < 250 or y > 2050:
                    continue
                print("TAP", needle, x, y)
                sh("adb", "shell", "input", "tap", str(x), str(y))
                return True
    print("TEXT_NOT_FOUND", needle)
    return False

sh("adb", "install", "-r", "app-release.apk", check=True)
sh("adb", "shell", "pm", "clear", PKG)
sh("adb", "logcat", "-c")
sh("adb", "shell", "am", "start", "-n", f"{PKG}/.MainActivity")
time.sleep(12); shot("01_home_or_privacy")
xml = dump()
for w in ("موافق ومتابعة", "موافق", "قبول", "أوافق"):
    if tap_text(xml, w):
        time.sleep(6); break
shot("02_home")
# Scroll home until the services block header is visible, then open it.
opened = False
for i in range(45):
    xml = dump()
    if "خدمات تهم الحاج والمعتمر" in xml:
        opened = tap_text(xml, "خدمات تهم الحاج والمعتمر")
        break
    sh("adb", "shell", "input", "swipe", "540", "1750", "540", "450", "350")
    time.sleep(2)
time.sleep(4); shot("03_services_top")
print("SERVICES_OPENED", opened)
seen = ""
radical_visible = False
for i in range(10):
    xml = dump(); seen += xml
    if "تخزين الشنط" in xml:
        radical_visible = True
        shot("04_radical_card")
        break
    sh("adb", "shell", "input", "swipe", "540", "1700", "540", "800", "400")
    time.sleep(2)
print("RADICAL_VISIBLE", radical_visible)
# Continue to the end so the hotel card absence covers the whole list.
for i in range(6):
    sh("adb", "shell", "input", "swipe", "540", "1700", "540", "800", "400")
    time.sleep(1)
    seen += dump()
shot("05_services_end")
hotel_gone = "حجوزات الفنادق" not in seen
flights_kept = "حجوزات الطيران" in seen
print("HOTEL_CARD_GONE", hotel_gone)
print("FLIGHTS_CARD_KEPT", flights_kept)
# Scroll back up and tap the Radical card: it must leave the app to the link.
tapped = False
for i in range(12):
    xml = dump()
    if "تخزين الشنط" in xml:
        tapped = tap_text(xml, "تخزين الشنط")
        break
    sh("adb", "shell", "input", "swipe", "540", "800", "540", "1700", "400")
    time.sleep(1)
time.sleep(8); shot("06_radical_link_opened")
top = subprocess.run(["adb", "shell", "dumpsys", "activity", "activities"],
                     capture_output=True, text=True).stdout
left_app = PKG not in top.split("topResumedActivity")[-1][:300] if "topResumedActivity" in top else False
print("RADICAL_TAPPED", tapped, "LEFT_APP_TO_LINK", left_app)
log = subprocess.run(["adb", "logcat", "-d"], capture_output=True, text=True).stdout
open("proof/logcat.txt", "w").write(log[-200000:])
checks = {
    "SERVICES_OPENED": opened,
    "RADICAL_VISIBLE": radical_visible,
    "HOTEL_CARD_GONE": hotel_gone,
    "FLIGHTS_CARD_KEPT": flights_kept,
    "NO_FATAL": "FATAL EXCEPTION" not in log,
}
for k, v in checks.items():
    print("PASS" if v else "FAIL", k)
print("PROOF_DONE")
sys.exit(0 if all(checks.values()) else 1)
