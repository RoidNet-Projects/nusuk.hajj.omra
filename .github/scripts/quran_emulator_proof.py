#!/usr/bin/env python3
"""Release-build emulator proof for the Quran reader.

Fresh install, launch, Quran page 1 (Al-Fatihah), surah opening with
basmalah (Al-Baqarah, page 2), page bookmark persistence after relaunch,
launcher icon, screenshots + UI dumps, and a 0-FATAL logcat check.
"""
import json
import os
import re
import subprocess
import sys
import time
import xml.etree.ElementTree as ET

PKG = "com.roidnet.nusuk.hajj.omra"
APK = sys.argv[1] if len(sys.argv) > 1 else "build/app/outputs/flutter-apk/app-release.apk"
OUT = "proof"
os.makedirs(OUT, exist_ok=True)
summary = {"steps": []}


def run(*args, check=True, timeout=180):
    r = subprocess.run(args, capture_output=True, text=True, timeout=timeout)
    if check and r.returncode != 0:
        raise RuntimeError(f"{args} -> {r.returncode}\n{r.stdout[-2000:]}\n{r.stderr[-2000:]}")
    return r


def adb(*args, **kw):
    return run("adb", *args, **kw)


def shot(name):
    with open(f"{OUT}/{name}.png", "wb") as f:
        subprocess.run(["adb", "exec-out", "screencap", "-p"], stdout=f, check=True)
    summary["steps"].append(f"screenshot {name}")
    print(f"screenshot {name}", flush=True)


def dump(name):
    adb("shell", "uiautomator", "dump", "/sdcard/window_dump.xml", check=False)
    xml = adb("exec-out", "cat", "/sdcard/window_dump.xml", check=False).stdout
    with open(f"{OUT}/{name}.xml", "w", encoding="utf-8") as f:
        f.write(xml)
    nodes = []
    try:
        root = ET.fromstring(xml)
        for n in root.iter("node"):
            text = n.get("text") or ""
            desc = n.get("content-desc") or ""
            bounds = n.get("bounds") or ""
            m = re.match(r"\[(\d+),(\d+)\]\[(\d+),(\d+)\]", bounds)
            if m and (text or desc):
                x1, y1, x2, y2 = map(int, m.groups())
                nodes.append({"text": text, "desc": desc,
                              "cx": (x1 + x2) // 2, "cy": (y1 + y2) // 2,
                              "bounds": bounds})
    except ET.ParseError:
        pass
    return nodes


def dismiss_anr(nodes):
    """Pixel Launcher ANR dialog on fresh emulator blocks the UI dump."""
    texts = [n["text"] for n in nodes]
    if any("isn't responding" in t or "isn’t responding" in t for t in texts):
        for label in ("Close app", "Wait"):
            hit = next((n for n in nodes if n["text"] == label), None)
            if hit:
                print(f"dismiss ANR via {label}", flush=True)
                adb("shell", "input", "tap", str(hit["cx"]), str(hit["cy"]))
                time.sleep(3)
                return True
    return False


def dismiss_ad(nodes):
    """Interstitial/app-open ads can cover the reader; close them."""
    texts = [n["text"] + n["desc"] for n in nodes]
    if any("Unity Ads" in t or "Test game" in t or t.strip() == "Ad" for t in texts):
        hit = next((n for n in nodes if n["text"] == "Close" or n["desc"] == "Close"), None)
        if hit:
            print("dismiss ad via Close", flush=True)
            adb("shell", "input", "tap", str(hit["cx"]), str(hit["cy"]))
            time.sleep(3)
            return True
        time.sleep(3)  # close button may appear after a delay
        return True
    return False


def tap_text(needle, name, exact=False, lowest=False, timeout_s=150, required=True):
    deadline = time.time() + timeout_s
    while time.time() < deadline:
        nodes = dump(name)
        if dismiss_anr(nodes) or dismiss_ad(nodes):
            continue
        hits = [n for n in nodes
                if (n["text"] == needle or n["desc"] == needle) if exact] or \
               [n for n in nodes if needle in n["text"] or needle in n["desc"]]
        if hits:
            hit = max(hits, key=lambda n: n["cy"]) if lowest else hits[0]
            print(f"tap {needle!r} at {hit['cx']},{hit['cy']} text={hit['text']!r} desc={hit['desc']!r}", flush=True)
            adb("shell", "input", "tap", str(hit["cx"]), str(hit["cy"]))
            summary["steps"].append(f"tap {needle}")
            time.sleep(2.5)
            return True
        time.sleep(2)
    if required:
        raise RuntimeError(f"text not found: {needle!r} (see {OUT}/{name}.xml)")
    print(f"optional text not found: {needle!r}", flush=True)
    return False


def launch():
    adb("shell", "am", "start", "-n", f"{PKG}/.MainActivity")
    time.sleep(6)


def main():
    adb("wait-for-device")
    time.sleep(15)  # let Pixel Launcher settle; fresh boot ANRs otherwise
    dismiss_anr(dump("00_boot"))
    adb("shell", "input", "keyevent", "82", check=False)  # unlock
    # Fresh install
    adb("uninstall", PKG, check=False)
    out = adb("install", APK).stdout
    print(out.strip())
    assert "Success" in out
    summary["installed"] = True
    adb("logcat", "-c", check=False)
    launch()
    shot("01_first_launch")
    tap_text("متابعة", "01_first_launch", required=False, timeout_s=15)
    time.sleep(3)
    shot("02_home")
    # Quran tab (bottom navigation, lowest match)
    tap_text("القرآن", "02_home", lowest=True)
    time.sleep(3)
    shot("03_surah_list")
    # Page 1: Al-Fatihah card
    tap_text("الفَاتِحة", "03_surah_list")
    time.sleep(3)
    shot("04_page1_fatihah")
    nodes = dump("04_page1_fatihah")
    summary["page1_texts"] = [n["text"] or n["desc"] for n in nodes][:40]
    adb("shell", "input", "keyevent", "4")  # back
    time.sleep(2)
    # Surah opening with basmalah: Al-Baqarah, page 2
    tap_text("البَقَرَة", "03_surah_list")
    time.sleep(3)
    shot("05_page2_baqarah_basmalah")
    nodes = dump("05_page2_baqarah_basmalah")
    summary["page2_texts"] = [n["text"] or n["desc"] for n in nodes][:40]
    # Bookmark this page
    tap_text("حفظ الصفحة كعلامة مرجعية", "05_page2_baqarah_basmalah")
    time.sleep(1.5)
    shot("06_bookmarked")
    # Relaunch and prove the bookmark persisted
    adb("shell", "am", "force-stop", PKG)
    time.sleep(1)
    launch()
    tap_text("القرآن", "02_home", lowest=True)
    time.sleep(3)
    tap_text("الإشارات المرجعية", "03_surah_list")
    time.sleep(2)
    shot("07_bookmark_after_relaunch")
    nodes = dump("07_bookmark_after_relaunch")
    texts = [n["text"] or n["desc"] for n in nodes]
    summary["bookmark_texts"] = texts[:40]
    assert any("صفحة 2" in t for t in texts), f"bookmark for page 2 missing: {texts}"
    summary["bookmark_persisted"] = True
    # Launcher icon
    adb("shell", "input", "keyevent", "3")  # HOME
    time.sleep(2)
    shot("08_launcher_home")
    adb("shell", "input", "swipe", "540", "1800", "540", "600", "300")
    time.sleep(2)
    shot("09_launcher_drawer")
    nodes = dump("09_launcher_drawer")
    summary["launcher_texts"] = [n["text"] or n["desc"] for n in nodes][:60]
    # Logcat: 0 FATAL, no overflow
    log = adb("logcat", "-d", check=False).stdout
    with open(f"{OUT}/logcat.txt", "w", encoding="utf-8") as f:
        f.write(log)
    fatal = [ln for ln in log.splitlines() if "FATAL EXCEPTION" in ln]
    overflow = [ln for ln in log.splitlines() if "overflowed" in ln.lower()]
    summary["fatal_count"] = len(fatal)
    summary["overflow_count"] = len(overflow)
    print(json.dumps(summary, ensure_ascii=False, indent=2))
    with open(f"{OUT}/summary.json", "w", encoding="utf-8") as f:
        json.dump(summary, f, ensure_ascii=False, indent=2)
    assert not fatal, fatal[:5]
    assert not overflow, overflow[:5]
    print("EMULATOR PROOF OK")


if __name__ == "__main__":
    main()
