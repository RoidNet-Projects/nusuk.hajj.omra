#!/usr/bin/env python3
"""Emulator proof for remove-ads build: install, launch, walk to the
remove-ads page, screenshots, no FATAL. Run inside emulator job."""
import re, subprocess, sys, time, xml.etree.ElementTree as ET

PKG = "com.roidnet.nusuk.hajj.omra"
def sh(*args, check=False):
    r = subprocess.run(args, capture_output=True, text=True)
    print("$", " ".join(args), "->", r.returncode)
    if r.stdout.strip(): print(r.stdout.strip()[-500:])
    if check and r.returncode: sys.exit(r.returncode)
    return r
def shot(name):
    with open(f"proof/{name}.png", "wb") as f:
        subprocess.run(["adb", "exec-out", "screencap", "-p"], stdout=f)
    print("SHOT", name)
def dump():
    sh("adb", "shell", "uiautomator", "dump", "/sdcard/window_dump.xml")
    r = subprocess.run(["adb", "exec-out", "cat", "/sdcard/window_dump.xml"],
                       capture_output=True, text=True)
    return r.stdout
def tap_text(xml, needle):
    try:
        root = ET.fromstring(xml)
    except Exception as e:
        print("DUMP_PARSE_FAIL", e); return False
    for node in root.iter("node"):
        text = node.get("text") or ""
        desc = node.get("content-desc") or ""
        if needle in text or needle in desc:
            m = re.match(r"\[(\d+),(\d+)\]\[(\d+),(\d+)\]", node.get("bounds") or "")
            if m:
                x = (int(m.group(1)) + int(m.group(3))) // 2
                y = (int(m.group(2)) + int(m.group(4))) // 2
                print("TAP", needle, x, y)
                sh("adb", "shell", "input", "tap", str(x), str(y))
                return True
    print("TEXT_NOT_FOUND", needle)
    return False

subprocess.run(["mkdir", "-p", "proof"])
sh("adb", "install", "-r", "app-release.apk", check=True)
sh("adb", "shell", "pm", "clear", PKG)
sh("adb", "shell", "monkey", "-p", PKG, "-c",
   "android.intent.category.LAUNCHER", "1")
time.sleep(12)
shot("01_launch")
xml = dump()
print("DUMP_HAS_PRIVACY", "الخصوصية" in xml or "موافق" in xml or "قبول" in xml)
for word in ("موافق ومتابعة", "موافق", "قبول", "أوافق"):
    if tap_text(xml, word):
        time.sleep(4); break
shot("02_home")
xml = dump()
print("HOME_HAS_REMOVE_ADS", "إزالة الإعلانات" in xml)
print("HOME_HAS_CONTENT", "الحج" in xml or "العمرة" in xml)
# scroll a little to reveal native/banner area, then back
sh("adb", "shell", "input", "swipe", "540", "1600", "540", "700", "400")
time.sleep(5)
shot("03_home_scrolled")
xml = dump()
for _ in range(4):
    if "إزالة الإعلانات" in xml: break
    sh("adb", "shell", "input", "swipe", "540", "1600", "540", "700", "400")
    time.sleep(3); xml = dump()
shot("03b_home_scrolled2")
print("HOME2_HAS_REMOVE_ADS", "إزالة الإعلانات" in xml)
if tap_text(xml, "إزالة الإعلانات"):
    time.sleep(6)
    shot("04_remove_ads_page")
    xml = dump()
    print("PAGE_HAS_RESTORE", "استعادة" in xml)
    print("PAGE_HAS_PRICE_OR_ERROR",
          bool(re.search(r"\$|USD|SAR|غير متاح|حاول", xml)))
    print("PAGE_TEXT_SAMPLE", re.sub(r"\s+", " ", re.sub(r"<[^>]+>", " ", xml))[:600])
else:
    print("REMOVE_ADS_ENTRY_NOT_TAPPED")
r = subprocess.run(["adb", "logcat", "-d"], capture_output=True, text=True)
fatal = [l for l in r.stdout.splitlines()
         if "FATAL EXCEPTION" in l and PKG in r.stdout]
lines=r.stdout.splitlines()
print("LOG_FATAL_LINES", len([l for l in lines if "FATAL EXCEPTION" in l]))
for i,l in enumerate(lines):
    if "FATAL EXCEPTION" in l or "Fatal signal" in l:
        for x in lines[i:i+30]: print("FATALCTX",x[-300:])
print("PIDOF", subprocess.run(["adb","shell","pidof",PKG],capture_output=True,text=True).stdout)
print("PROOF_DONE")
