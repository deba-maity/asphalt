"""Install the exact signed APK into an isolated Android 14 virtual device without a display."""
from pathlib import Path
import argparse
import ctypes
import hashlib
import json
import os
import subprocess
import time
from fetch_ramayana_android import CACHE

ROOT=Path(__file__).resolve().parents[1]
SDK=CACHE/"sdk"
ADB=SDK/"platform-tools/adb.exe"
EMU=SDK/"emulator/emulator.exe"
AVD="bow_bough_34"
PORT=5614
SERIAL=f"emulator-{PORT}"
PKG="org.bowandbough.ramayana"
NO_WINDOW=getattr(subprocess,"CREATE_NO_WINDOW",0)
LOCAL=CACHE/"android-test-home"
ENV={**os.environ,"ANDROID_HOME":str(SDK),"ANDROID_SDK_ROOT":str(SDK),"ANDROID_USER_HOME":str(LOCAL),
     "ANDROID_AVD_HOME":str(LOCAL/"avd"),"ANDROID_EMULATOR_HOME":str(LOCAL),"QT_QPA_PLATFORM":"offscreen",
     "ANDROID_EMULATOR_DISABLE_CRASH_REPORTING":"1"}

def run(command,timeout=60,check=True):
    result=subprocess.run([str(i) for i in command],capture_output=True,timeout=timeout,env=ENV,creationflags=NO_WINDOW)
    if check and result.returncode:
        raise RuntimeError((result.stdout+result.stderr).decode(errors="replace")[-2400:])
    return result.stdout

def adb(*cmd,**kwargs):
    return run([ADB,"-s",SERIAL,*cmd],**kwargs)

def shell(*cmd,**kwargs):
    return adb("shell",*cmd,**kwargs).decode(errors="replace").strip()

def wait_for(call,match,seconds=120,delay=1.5):
    until=time.monotonic()+seconds
    latest=""
    while time.monotonic()<until:
        try:latest=call()
        except (RuntimeError,subprocess.TimeoutExpired):latest=""
        if match(latest):return latest
        time.sleep(delay)
    raise TimeoutError(str(latest)[-500:])

def configure(gpu):
    avds=LOCAL/"avd"
    folder=avds/(AVD+".avd")
    folder.mkdir(exist_ok=True,parents=True)
    (avds/(AVD+".ini")).write_text(f"avd.ini.encoding=UTF-8\npath={folder}\ntarget=android-34\n")
    props={"AvdId":AVD,"avd.ini.displayname":"Ramayana offscreen Android 14","image.sysdir.1":"system-images/android-34/google_apis/x86_64/",
           "abi.type":"x86_64","hw.cpu.arch":"x86_64","hw.cpu.ncore":"2","hw.ramSize":"2560","vm.heapSize":"256",
           "hw.lcd.width":"720","hw.lcd.height":"1600","hw.lcd.density":"300","hw.mainKeys":"no","hw.gpu.enabled":"yes",
           "hw.gpu.mode":gpu,"hw.keyboard":"no","hw.audioInput":"no","hw.audioOutput":"no","hw.camera.back":"none",
           "hw.camera.front":"none","disk.dataPartition.size":"4G","skin.dynamic":"yes","tag.id":"google_apis","tag.display":"Google APIs",
           "PlayStore.enabled":"false","showDeviceFrame":"no","fastboot.forceColdBoot":"yes"}
    (folder/"config.ini").write_text("".join(f"{k}={v}\n" for k,v in props.items()))

def capture(folder,name):
    (folder/(name+".png")).write_bytes(adb("exec-out","screencap","-p",timeout=25))

def main():
    global LOCAL
    parser=argparse.ArgumentParser()
    parser.add_argument("--label",default="android-api34")
    parser.add_argument("--compact",action="store_true",help="Review the smaller campaign APK")
    parser.add_argument("--campaign",action="store_true",help="Open the staged ten-chapter test APK, isolated from the original app")
    parser.add_argument("--interactive-seconds",type=int,default=0)
    parser.add_argument("--gpu",choices=["swangle","host","swiftshader"],default="host")
    parser.add_argument("--play",action="store_true")
    parser.add_argument("--shortcuts-only",action="store_true")
    parser.add_argument("--local-stage",type=Path,help="Use the isolated project and Android output under this staging directory")
    args=parser.parse_args()
    if args.local_stage:
        if not args.campaign or args.compact:
            parser.error("--local-stage requires --campaign without --compact")
        args.local_stage=args.local_stage.resolve()
    if not args.label.replace("-","").isalnum():raise ValueError("Invalid evidence label")
    if args.compact and not args.campaign:parser.error("--compact requires --campaign")
    if args.campaign and (args.play or args.shortcuts_only):
        parser.error("The original demo's scripted shortcuts do not exist in the campaign.")
    if args.campaign:
        folder=ROOT/"tools/cache/dec24"/args.label
        apk=ROOT/"exports/Dec24/Campaign/Android/Ramayana.apk"
        if args.compact:apk=apk.parents[1]/"AndroidCompact"/apk.name
        package=PKG+".preview"
    else:
        folder=ROOT/"exports/ramayana-evidence"/args.label
        apk=ROOT/"exports/Ramayana-Android/Ramayana.apk"
        package=PKG
    if args.local_stage:
        apk=args.local_stage/"android/Ramayana.apk"
        folder=args.local_stage/args.label
        LOCAL=args.local_stage/"android-home"
        ENV.update(ANDROID_USER_HOME=str(LOCAL),ANDROID_AVD_HOME=str(LOCAL/"avd"),ANDROID_EMULATOR_HOME=str(LOCAL))
    folder.mkdir(exist_ok=True,parents=True)
    if not apk.is_file():raise FileNotFoundError(apk)
    if not (EMU.exists() and (SDK/"system-images/android-34/google_apis/x86_64/system.img").exists()):raise RuntimeError("Missing isolated SDK emulator or Android 14 image")
    configure(args.gpu)
    ctypes.windll.kernel32.SetErrorMode(0x0001|0x0002)
    run([ADB,"start-server"])
    if SERIAL in run([ADB,"devices"]).decode():raise RuntimeError("This test's emulator port is already occupied")
    start=time.monotonic()
    command=[EMU,"-avd",AVD,"-port",str(PORT),"-no-window","-no-audio","-no-boot-anim","-no-snapshot","-no-metrics",
             "-gpu",args.gpu,"-no-skin","-memory","2560","-cores","2","-netdelay","none","-netspeed","full"]
    data={"apk_sha256":hashlib.file_digest(apk.open("rb"),"sha256").hexdigest(),"requested_emulator_graphics":args.gpu,"physical_phone":False}
    with (folder/"emulator.log").open("wb") as log:
        process=subprocess.Popen([str(v) for v in command],env=ENV,creationflags=NO_WINDOW,stdout=log,stderr=subprocess.STDOUT)
        try:
            def boot():
                if process.poll() is not None:raise SystemExit("The headless AVD exited; consult "+str(folder/"emulator.log"))
                return shell("getprop","sys.boot_completed",timeout=8,check=False)
            wait_for(boot,lambda text:text=="1",210)
            data["boot_seconds"]=round(time.monotonic()-start,2)
            for k in ["ro.build.version.sdk","ro.build.version.release","ro.product.cpu.abilist","ro.dalvik.vm.native.bridge","ro.kernel.qemu"]:
                data[k]=shell("getprop",k)
            # Keep the isolated guest display awake while the OCR driver waits for animated scenes.
            shell("settings","put","system","screen_off_timeout","1800000")
            shell("svc","power","stayon","true",check=False)
            shell("input","keyevent","KEYCODE_WAKEUP");shell("wm","dismiss-keyguard",check=False)
            data["install"]=adb("install","-r","-t",apk,timeout=150).decode().strip()
            activity=shell("cmd","package","resolve-activity","--brief",package).splitlines()[-1]
            if not activity.startswith(package+"/"):raise RuntimeError("The requested app did not register its launcher")
            data["activity"]=activity
            adb("logcat","-c")
            begin=time.monotonic();data["launch"]=shell("am","start","-W","-n",activity,timeout=75)
            startup=wait_for(lambda:adb("logcat","-d","-s","godot:I","Godot:I","AndroidRuntime:E").decode(errors="replace"),
                             lambda line:"RAMAYANA_TITLE_READY" in line,85)
            data["launcher_to_title_seconds"]=round(time.monotonic()-begin,2)
            if args.campaign:
                data["display"]=shell("wm","size")
                data["app"]=package
            else:
                time.sleep(1.6)
                capture(folder,"android-title")
                from PIL import Image
                with Image.open(folder/"android-title.png") as frame:data["guest_frame_px"]=list(frame.size)
            if args.play:
                from input_ramayana_android import play
                data["guest_checks"]=play(folder,shortcuts_only=args.shortcuts_only)
            if args.interactive_seconds:
                print("AVD_READY "+SERIAL,flush=True)
                until=time.monotonic()+args.interactive_seconds
                while process.poll() is None and time.monotonic()<until:time.sleep(1)
            data["memory"]=shell("dumpsys","meminfo",package)
        finally:
            checkpoints=folder/"touch-checks.json"
            if "guest_checks" not in data and checkpoints.is_file():
                data["guest_checks"]=json.loads(checkpoints.read_text())
            if process.poll() is None:
                retained=adb("logcat","-d","-s","godot:I","Godot:I","AndroidRuntime:E",timeout=12,check=False).decode(errors="replace")
                (folder/"logcat.txt").write_text(retained,encoding="utf-8")
            (folder/"android.json").write_text(json.dumps(data,indent=2),encoding="utf-8")
            if process.poll() is None:
                adb("emu","kill",check=False,timeout=15)
                try:process.wait(timeout=25)
                except subprocess.TimeoutExpired:process.terminate()
    print(json.dumps({k:v for k,v in data.items() if k!="memory"}))

if __name__=="__main__":main()