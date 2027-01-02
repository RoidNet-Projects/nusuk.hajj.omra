#!/usr/bin/env python3
"""Release emulator proof for the Nusuk premium package preview."""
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
                print("TAP", needle, x, y)
                sh("adb", "shell", "input", "tap", str(x), str(y))
                return True
    print("TEXT_NOT_FOUND", needle)
    return False


def tap_card(name):
    # Cards are not static: scroll back to the top until the card shows.
    for _ in range(10):
        xml = dump()
        if name in xml:
            return tap_text(xml, name)
        sh("adb", "shell", "input", "swipe", "540", "500", "540", "1500", "350")
        time.sleep(1)
    print("CARD_NOT_FOUND", name)
    return False

sh("adb", "install", "-r", "app-release.apk", check=True)
sh("adb", "shell", "pm", "clear", PKG)
time.sleep(3)
for attempt in range(3):
    r = sh("adb", "shell", "am", "start", "-W", "-n", f"{PKG}/.MainActivity")
    print("COLD_START", [l for l in r.stdout.splitlines() if "Time" in l])
    time.sleep(12)
    focus = subprocess.run(["adb", "shell", "dumpsys", "window", "windows"],
                           capture_output=True, text=True).stdout
    print("FOREGROUND_NUSUK", PKG in focus)
    if PKG in focus:
        break
shot("01_home_or_privacy")
xml = dump()
for w in ("موافق ومتابعة", "موافق", "قبول", "أوافق"):
    if tap_text(xml, w):
        time.sleep(6); break
shot("02_home")
xml = dump()
print("PREMIUM_ENTRY_VISIBLE", "باقة نسك" in xml)
if "باقة نسك" not in xml:
    sh("adb", "shell", "input", "swipe", "540", "1400", "540", "700", "400")
    time.sleep(3); shot("03_home_scrolled"); xml = dump()
    print("PREMIUM_ENTRY_AFTER_SCROLL", "باقة نسك" in xml)
ok = tap_text(xml, "باقة نسك لحجك وعمرتك")
time.sleep(6); shot("04_premium_preview")
xml = dump()
print("PREVIEW_VALUE_VISIBLE", "عمرتك منظمة" in xml or "خطة أيامك" in xml)
# Scroll preview to prove sample photos and certificate are reachable.
for i in range(4):
    sh("adb", "shell", "input", "swipe", "540", "1500", "540", "500", "350"); time.sleep(2)
shot("04b_preview_photos_certificate"); xml = dump()
print("PREVIEW_PHOTOS_OR_CERT_VISIBLE", "صورك المهمة" in xml or "شهادة حج" in xml)
demo_ok = False
for i in range(12):
    xml = dump()
    if "شاهد مثالا جاهزا" in xml:
        demo_ok = tap_text(xml, "شاهد مثالا جاهزا")
        break
    sh("adb", "shell", "input", "swipe", "540", "500", "540", "1500", "350"); time.sleep(1)
time.sleep(5); shot("05_demo_plan"); xml = dump()
print("DEMO_PLAN_VISIBLE", demo_ok and "خطتي الشخصية المفصلة" in xml)
for i in range(3):
    sh("adb", "shell", "input", "swipe", "540", "1500", "540", "500", "350"); time.sleep(2)
shot("05b_demo_plan_detail"); xml = dump()
print("DEMO_PLAN_DETAIL_VISIBLE", "عدّاد الطواف" in xml or "أيامي مرتبة" in xml or "عبارات تنفعني" in xml)
shot("05c_cards_scrolled_away"); xml = dump()
print("CARDS_SCROLLED_AWAY", "مواعيدي وأرقامي" not in xml and "قائمة التجهيز" not in xml)
tap_card("سجل الدعاء"); time.sleep(4); shot("06_demo_dua_link"); xml = dump()
print("DEMO_DUA_LINK_VISIBLE", "أرسل رابط طلب الدعاء" in xml)
tap_card("صوري المهمة"); time.sleep(4); shot("07_demo_photos"); xml = dump()
print("DEMO_PHOTOS_VISIBLE", "مثال: اضغط الصورة" in xml or "أضف صورة مهمة" in xml)
tap_card("شهادتي"); time.sleep(4); shot("08_demo_certificate"); xml = dump()
print("DEMO_CERT_VISIBLE", "شهادة عمرتي" in xml or "تصميم مكة" in xml)
tap_text(xml, "تصميم المدينة"); time.sleep(3); shot("09_demo_certificate_madinah")
tap_card("ملفي الكامل"); time.sleep(5); shot("09b_demo_personal_file"); xml = dump()
print("DEMO_PERSONAL_FILE_VISIBLE", "ملف عمرتك الكامل" in xml or "فصول ملفك" in xml)
for i in range(3):
    sh("adb", "shell", "input", "swipe", "540", "1500", "540", "500", "350"); time.sleep(2)
shot("09c_demo_personal_file_chapters"); xml = dump()
print("DEMO_PERSONAL_FILE_CHAPTERS", "قبل السفر بشهر" in xml or "حقيبتك قطعة قطعة" in xml or "الإحرام" in xml)
tap_card("أدويتي وصحتي"); time.sleep(4); shot("09d_demo_health"); xml = dump()
print("DEMO_HEALTH_VISIBLE", "أخذت اليوم" in xml or "فصيلة الدم" in xml)
tap_card("مواعيدي وأرقامي"); time.sleep(4); shot("09e_demo_schedule"); xml = dump()
print("DEMO_SCHEDULE_VISIBLE", "طيران الذهاب" in xml or "أرقامي المهمة" in xml)
tap_card("بطاقة الأمان"); time.sleep(4); shot("10_demo_qr")
xml = dump(); print("DEMO_OUTPUTS_VISIBLE", "بطاقة الأمان" in xml)
# Rounds counter (competitor feature): back home, open, tap rounds.
sh("adb", "shell", "am", "force-stop", PKG); time.sleep(2)
sh("adb", "shell", "am", "start", "-W", "-n", f"{PKG}/.MainActivity"); time.sleep(8)
xml = dump()
for _ in range(8):
    if "عداد الطواف والسعي" in xml: break
    sh("adb", "shell", "input", "swipe", "540", "1500", "540", "600", "350"); time.sleep(2); xml = dump()
print("COUNTER_ENTRY_VISIBLE", "عداد الطواف والسعي" in xml)
if tap_text(xml, "عداد الطواف والسعي"):
    time.sleep(4); shot("11_counter"); xml = dump()
    print("COUNTER_VISIBLE", "اضغط هنا بعد كل شوط" in xml)
    for _ in range(3):
        tap_text(xml, "اضغط هنا بعد كل شوط"); time.sleep(1)
    shot("11b_counter_3"); xml = dump()
    print("COUNTER_COUNT_3", "الشوط 3 من 7" in xml)
log = subprocess.run(["adb", "logcat", "-d"], capture_output=True, text=True).stdout
for tag in ("AdService", "banner", "native", "interstitial", "appOpen", "rewarded"):
    print("ADLOG", tag, log.lower().count(tag.lower()))
print("FATAL_COUNT", log.count("FATAL EXCEPTION"))
open("proof/logcat.txt", "w").write(log[-200000:])
if not ok:
    print("PREMIUM_ENTRY_TAP_FAILED")
    sys.exit(1)
