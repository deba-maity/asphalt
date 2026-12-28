"""Export the GLES ARM64 game and sign a sideloadable local testing APK."""
from pathlib import Path
import argparse
import json
import os
import subprocess
import shutil
from copy import copy
import zipfile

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

def make_voices_seekable(apk):
    """Allow the Android asset reader to seek straight to an Ogg cue."""
    # Each .voice contains independently compressed recordings. Deflating
    # the whole bank forces a decoder to traverse earlier cues on a seek.
    with zipfile.ZipFile(apk) as source:
        if not any(i.filename.endswith(".voice") and i.compress_type!=zipfile.ZIP_STORED
                   for i in source.infolist()):
            return apk
        result=apk.with_name("campaign-seekable.apk")
        with zipfile.ZipFile(result,"w") as dest:
            for entry in source.infolist():
                item=copy(entry)
                if item.filename.endswith(".voice"):
                    item.compress_type=zipfile.ZIP_STORED
                with source.open(entry) as inp,dest.open(item,"w") as out:
                    shutil.copyfileobj(inp,out,1024*1024)
    return result

def check_campaign(apk,project,compact=False):
    # A successful Android export can still contain the original demo.
    # Compare all campaign route and dialogue data with this staging tree.
    with zipfile.ZipFile(apk) as package:
        packed=b"packed_expressions" in package.read("assets/project.binary")
        if packed!=compact:
            raise RuntimeError("Expression feature does not match the Android staging tree")
        for role in ("road-rama-v2","lakshmana","sita-v2","malini","vishvamitra","janaka","dasharatha","ketu"):
            base="assets/mithila/space/art/"+role
            native=base+("-head" if role=="road-rama-v2" else "-portrait")+".glb.import"
            if compact:
                package.getinfo(base+"-expressions.scn")
                if native in package.namelist():
                    raise RuntimeError("Duplicate native portrait in the compact package for "+role)
            else:
                package.getinfo(native)
        for name in ("quarters","procession","kosala","kosala-ways","dandaka","dandaka-ways","borrowed","borrowed-ways"):
            file=f"voices/{name}.json"
            if package.read("assets/"+file)!=(project/file).read_bytes():
                raise RuntimeError("Android campaign has outdated "+file)
        for bank in (project/"voices").glob("*.voice"):
            if package.getinfo("assets/voices/"+bank.name).compress_type!=zipfile.ZIP_STORED:
                raise RuntimeError("Compressed voice volume "+bank.name)
            for local in (bank,bank.with_suffix(".json")):
                if package.read("assets/voices/"+local.name)!=local.read_bytes():
                    raise RuntimeError("Outdated Android speech bank "+local.name)
        for chapter in ("kosala","dandaka","borrowed"):
            package.getinfo(f"assets/mithila/space/{chapter}/journey.gdc")

def main():
    parser=argparse.ArgumentParser();parser.add_argument("--engine",type=Path);parser.add_argument("--sign-only",action="store_true")
    parser.add_argument("--campaign",action="store_true",help="Use the complete staged Mithila campaign and separate app ID")
    parser.add_argument("--compact",action="store_true",help="Use the smaller campaign art staging tree")
    parser.add_argument("--local-stage",type=Path,help="Use the isolated project and Android output under this staging directory")
    args=parser.parse_args()
    if args.local_stage:
        if not args.campaign or args.compact:
            parser.error("--local-stage requires --campaign without --compact")
        args.local_stage=args.local_stage.resolve()
    if args.compact and not args.campaign:parser.error("--compact requires --campaign")
    project=ROOT/"tools/cache/dec24/campaign/project" if args.campaign else ROOT/"ramayana"
    preset="Mithila Android" if args.campaign else "Android"
    output=ROOT/"exports/Dec24/Campaign/Android" if args.campaign else OUT
    work=CACHE/"campaign" if args.campaign else CACHE
    if args.compact:
        project=ROOT/"tools/cache/dec24/mobile/project"
        output=output.parent/"AndroidCompact"
        work=CACHE/"campaign-compact"
    if args.local_stage:
        project=args.local_stage/"project"
        work=args.local_stage/"android-work"
        output=args.local_stage/"android"
        if not (project/"project.godot").is_file():raise FileNotFoundError(project)
    work.mkdir(parents=True,exist_ok=True)
    jdk=Path(os.environ["JAVA_HOME"]);java=jdk/"bin/java.exe"
    if not (BUILD/"zipalign.exe").exists():raise SystemExit("Run python tools/fetch_ramayana_android.py first")
    output.mkdir(parents=True,exist_ok=True)
    profile=work/"editorprofile"
    unsigned=work/"ramayana-unsigned.apk";aligned=work/"aligned.apk";key=CACHE/"ramayana-test.p12"
    if not args.sign_only:
        cfg=profile/"Godot/editor_settings-4.7.tres"
        cfg.parent.mkdir(parents=True,exist_ok=True)
        cfg.write_text('[gd_resource type="EditorSettings" format=3]\n\n[resource]\nexport/android/java_sdk_path = '
                       +json.dumps(jdk.as_posix())+'\nexport/android/android_sdk_path = '+json.dumps(SDK.as_posix())+'\n',encoding="utf-8")
        env=dict(os.environ,APPDATA=str(profile),ANDROID_HOME=str(SDK),ANDROID_SDK_ROOT=str(SDK))
        engine=args.engine or ROOT/"tools/engine/Godot_v4.7.2-stable_win64_console.exe"
        log=run([engine,"--headless","--audio-driver","Dummy","--path",project,"--export-release",preset,unsigned],env,True)
        (work/"export.log").write_text(log,encoding="utf-8")
        if "ERROR:" in log:raise RuntimeError("Android export reported an error; see "+str(work/"export.log"))
    # The key only signs local test builds and lets later builds update the same installation.
    if not key.exists():
        run([jdk/"bin/keytool.exe","-genkeypair","-keyalg","RSA","-keysize","3072","-validity","10000","-storetype","PKCS12",
             "-keystore",key,"-storepass","android","-keypass","android","-alias","androiddebugkey","-dname","CN=Ramayana Local Test Build"])
    if args.campaign:unsigned=make_voices_seekable(unsigned)
    run([BUILD/"zipalign.exe","-P","16","-f","4",unsigned,aligned],quiet=True)
    signer=[java,"-jar",BUILD/"lib/apksigner.jar"]
    apk=output/"Ramayana.apk"
    run(signer+["sign","--ks",key,"--ks-key-alias","androiddebugkey","--ks-pass","pass:android","--out",apk,aligned],quiet=True)
    run([BUILD/"zipalign.exe","-c","-P","16","4",apk],quiet=True)
    proof=run(signer+["verify","--verbose","--print-certs",apk],quiet=True)
    manifest=run([BUILD/"aapt.exe","dump","badging",apk],quiet=True)
    app_id="org.bowandbough.ramayana"+(".preview" if args.campaign else "")
    if f"package: name='{app_id}'" not in manifest or "native-code: 'arm64-v8a'" not in manifest:
        raise RuntimeError("Unexpected application ID or ABI in "+str(apk))
    if args.campaign:check_campaign(apk,project,args.compact)
    (output/"verification.txt").write_text(proof+"\n"+manifest,encoding="utf-8")
    print(apk,apk.stat().st_size)
    print("\n".join(s for s in (proof+manifest).splitlines() if s.startswith(("Verified using","package:","native-code:","sdkVersion:","targetSdkVersion:","launchable-activity:"))))
if __name__=="__main__":main()
