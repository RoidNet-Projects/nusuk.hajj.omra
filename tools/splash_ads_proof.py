#!/usr/bin/env python3
"""Release emulator proof: cold-start splash frames + timing, home ads,
policy fix: tab switch and brief resume must NOT show full-screen ads;
home is content-first with labelled promo/native. Counts ad log lines."""
import re, subprocess, sys, time, os
PKG="com.roidnet.nusuk.hajj.omra"
os.makedirs("proof",exist_ok=True)
def sh(*a,check=False):
    r=subprocess.run(a,capture_output=True,text=True)
    print("$"," ".join(a),"->",r.returncode)
    if r.stdout.strip(): print(r.stdout.strip()[-400:])
    if check and r.returncode: sys.exit(r.returncode)
    return r
def shot(n):
    with open(f"proof/{n}.png","wb") as f: subprocess.run(["adb","exec-out","screencap","-p"],stdout=f)
    print("SHOT",n,os.path.getsize(f"proof/{n}.png"))
def dump():
    sh("adb","shell","uiautomator","dump","/sdcard/window_dump.xml")
    return subprocess.run(["adb","exec-out","cat","/sdcard/window_dump.xml"],capture_output=True,text=True).stdout
def tap_text(xml,needle):
    import xml.etree.ElementTree as ET
    try: root=ET.fromstring(xml)
    except Exception: return False
    for node in root.iter("node"):
        if needle in (node.get("text") or "") or needle in (node.get("content-desc") or ""):
            m=re.match(r"\[(\d+),(\d+)\]\[(\d+),(\d+)\]",node.get("bounds") or "")
            if m:
                x=(int(m.group(1))+int(m.group(3)))//2; y=(int(m.group(2))+int(m.group(4)))//2
                print("TAP",needle,x,y); sh("adb","shell","input","tap",str(x),str(y)); return True
    print("TEXT_NOT_FOUND",needle); return False

sh("adb","install","-r","app-release.apk",check=True)
sh("adb","shell","pm","clear",PKG)
# Cold start 1: splash frames
t0=time.time()
sh("adb","shell","am","start","-n",f"{PKG}/.MainActivity")
for i,d in enumerate([0.3,0.5,0.8,1.2,2.0,3.5]):
    while time.time()-t0<d: time.sleep(0.05)
    shot(f"splash_{i}_{int(d*1000)}ms")
time.sleep(8); shot("01_first_home_or_privacy")
xml=dump()
for w in ("موافق ومتابعة","موافق","قبول","أوافق"):
    if tap_text(xml,w): time.sleep(5); break
shot("02_home_after_privacy")
time.sleep(15); shot("03_home_ads_waited")
xml=dump(); print("HOME_CONTENT", "الحج" in xml or "العمرة" in xml)
for i in range(3):
    sh("adb","shell","input","swipe","540","1500","540","600","400"); time.sleep(3)
shot("04_home_scrolled_native")
xml=dump(); print("NATIVE_LABEL_VISIBLE", "إعلان" in xml)
sh("adb","shell","input","swipe","540","600","540","1500","400"); time.sleep(3)
# Rewarded entry if present (adds shows; tap only if visible)
xml=dump()
if "شاهد" in xml and tap_text(xml,"شاهد"):
    time.sleep(8); shot("05_rewarded_tapped")
    sh("adb","shell","input","keyevent","4"); time.sleep(3)
# Tab switch -> NO interstitial (policy fix); empty favourites + banner only
xml=dump()
if tap_text(xml,"المفضلة"):
    time.sleep(6); shot("06_tab_switch_no_interstitial")
    sh("adb","shell","input","keyevent","4"); time.sleep(3)
xml=dump(); tap_text(xml,"الرئيسية"); time.sleep(4); shot("07_back_home")
# Brief background + resume -> NO app-open (needs >=60s absence)
sh("adb","shell","input","keyevent","3"); time.sleep(4)
sh("adb","shell","monkey","-p",PKG,"-c","android.intent.category.LAUNCHER","1")
time.sleep(6); shot("08_brief_resume_no_appopen")
sh("adb","shell","input","keyevent","4"); time.sleep(3); shot("09_after_resume_back")
# Cold start 2 timing (privacy accepted, ads init path)
sh("adb","shell","am","force-stop",PKG); time.sleep(2)
r=sh("adb","shell","am","start","-W","-n",f"{PKG}/.MainActivity")
print("COLD_START_W", [l for l in r.stdout.splitlines() if "Time" in l])
for i,d in enumerate([0.4,1.0,2.0]):
    time.sleep(d if i==0 else d-[0.4,1.0,2.0][i-1]); shot(f"cold2_{i}")
time.sleep(10); shot("10_cold2_home")
log=subprocess.run(["adb","logcat","-d"],capture_output=True,text=True).stdout
open("proof/logcat.txt","w").write(log)
for pat in ["BannerAdBlock: AdMob Banner loaded","BannerAdBlock: AdMob Banner failed",
 "NativeAdBlock: AdMob Native loaded","NativeAdBlock: AdMob Native failed",
 "AdService: Interstitial loaded","AdService: Interstitial shown","Interstitial impression",
 "AdService: AppOpenAd loaded","AdService: AppOpenAd dismissed","AppOpenAd failed",
 "Rewarded","rewarded","FATAL EXCEPTION","Displayed "+PKG]:
    print("LOGCOUNT",pat,log.count(pat))
print("PIDOF",subprocess.run(["adb","shell","pidof",PKG],capture_output=True,text=True).stdout)
print("PROOF_DONE")
