"""Export the GLES ARM64 game and sign a sideloadable local testing APK."""
from pathlib import Path
import argparse
import json
import os
import subprocess

ROOT=Path(__file__).resolve().parents[1]
CACHE=ROOT/"tools/cache/ramayana-android"
SDK=CACHE/"sdk"
BUILD=SDK/"build-tools/35.0.0"
OUT=ROOT/"exports/Ramayana-Android"

def run(args,env=None,quiet=False):
    result=subprocess.run([str(a) for a in args],cwd=ROOT,env=env,capture_output=True,text=True,errors="replace",
                          creationflags=getattr(subprocess,"CREATE_NO_WINDOW",0))
    if not quiet or result.returncode:print((result.stdout+result.stderr).strip(),flush=True)
    result.check_returncode()
    return result.stdout+result.stderr

def main():
    parser=argparse.ArgumentParser();parser.add_argument("--engine",type=Path);parser.add_argument("--sign-only",action="store_true")
    args=parser.parse_args()
    jdk=Path(os.environ["JAVA_HOME"]);java=jdk/"bin/java.exe"
    if not (BUILD/"zipalign.exe").exists():raise SystemExit("Run python tools/fetch_ramayana_android.py first")
    OUT.mkdir(parents=True,exist_ok=True)
    profile=CACHE/"editorprofile"
    unsigned=CACHE/"ramayana-unsigned.apk";aligned=CACHE/"aligned.apk";key=CACHE/"ramayana-test.p12"
    if not args.sign_only:
        cfg=profile/"Godot/editor_settings-4.7.tres"
        cfg.parent.mkdir(parents=True,exist_ok=True)
        cfg.write_text('[gd_resource type="EditorSettings" format=3]\n\n[resource]\nexport/android/java_sdk_path = '
                       +json.dumps(jdk.as_posix())+'\nexport/android/android_sdk_path = '+json.dumps(SDK.as_posix())+'\n',encoding="utf-8")
        env=dict(os.environ,APPDATA=str(profile),ANDROID_HOME=str(SDK),ANDROID_SDK_ROOT=str(SDK))
        engine=args.engine or ROOT/"tools/engine/Godot_v4.7.2-stable_win64_console.exe"
        log=run([engine,"--headless","--audio-driver","Dummy","--path",ROOT/"ramayana","--export-release","Android",unsigned],env,True)
        (CACHE/"export.log").write_text(log,encoding="utf-8")
        if "ERROR:" in log:raise RuntimeError("Android export reported an error; see "+str(CACHE/"export.log"))
    # The key only signs local test builds and lets later builds update the same installation.
    if not key.exists():
        run([jdk/"bin/keytool.exe","-genkeypair","-keyalg","RSA","-keysize","3072","-validity","10000","-storetype","PKCS12",
             "-keystore",key,"-storepass","android","-keypass","android","-alias","androiddebugkey","-dname","CN=Ramayana Local Test Build"])
    run([BUILD/"zipalign.exe","-P","16","-f","4",unsigned,aligned],quiet=True)
    signer=[java,"-jar",BUILD/"lib/apksigner.jar"]
    apk=OUT/"Ramayana.apk"
    run(signer+["sign","--ks",key,"--ks-key-alias","androiddebugkey","--ks-pass","pass:android","--out",apk,aligned],quiet=True)
    run([BUILD/"zipalign.exe","-c","-P","16","4",apk],quiet=True)
    proof=run(signer+["verify","--verbose","--print-certs",apk],quiet=True)
    manifest=run([BUILD/"aapt.exe","dump","badging",apk],quiet=True)
    (OUT/"verification.txt").write_text(proof+"\n"+manifest,encoding="utf-8")
    print(apk,apk.stat().st_size)
    print("\n".join(s for s in (proof+manifest).splitlines() if s.startswith(("Verified using","package:","native-code:","sdkVersion:","targetSdkVersion:","launchable-activity:"))))
if __name__=="__main__":main()