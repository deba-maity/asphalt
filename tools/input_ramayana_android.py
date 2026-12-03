"""Drive and inspect only the dedicated Android guest's app, using rendered button labels."""
import argparse
import json
import re
import shlex
import time
from pathlib import Path
from review_ramayana_android import ROOT, PKG, adb, shell, run, capture

def normalized(text):
    return re.sub(r"[^a-z0-9]+"," ",text.lower()).strip()

def locate(rows, label):
    # OCR sometimes joins two adjacent buttons onto one line. Tap the requested words.
    target=normalized(label)
    tokens=target.split()
    for row in rows:
        if normalized(row["text"])==target:
            return row
    for row in rows:
        words=[word for word in row.get("words",[]) if normalized(word["text"])]
        terms=[normalized(word["text"]) for word in words]
        for i in range(len(words)-len(tokens)+1):
            if terms[i:i+len(tokens)]!=tokens:
                continue
            first,last=words[i],words[i+len(tokens)-1]
            return {"text":label,"x":round((first["left"]+last["right"])/2),
                    "y":round((first["top"]+last["bottom"])/2)}
        if target in normalized(row["text"]):
            return row
    return None

def measure_guest_surface(folder, name):
    # AOSP FrameTracker's second timestamp is actual presentation. Select only the game's SurfaceView.
    layers=shell("dumpsys","SurfaceFlinger","--list").splitlines()
    candidates=[l.strip() for l in layers if PKG in l and "SurfaceView" in l]
    candidates.sort(key=lambda l:("BLAST" not in l,"Background" in l,-len(l)))
    def times(layer):
        raw=shell("dumpsys","SurfaceFlinger","--latency",shlex.quote(layer))
        rows=[ln.split() for ln in raw.splitlines()]
        return sorted({int(row[1]) for row in rows if len(row)==3 and row[1].isdigit() and 0<int(row[1])<2**63-1})
    result={"scene":name,"source":"SurfaceFlinger actual present times","seconds":0.,"intervals_ms":[]}
    for layer in candidates:
        before=times(layer)
        if len(before)<2:continue
        start=time.monotonic()
        newest=before[-1]
        collected=[]
        for _ in range(3):
            time.sleep(1.5)
            collected.extend(t for t in times(layer) if t>newest)
            if collected:newest=collected[-1]
        result.update(layer=layer,seconds=round(time.monotonic()-start,2),
                      intervals_ms=[round((b-a)/1e6,3) for a,b in zip(collected,collected[1:])])
        break
    (folder/("frames-"+name+".json")).write_text(json.dumps(result,separators=(",",":")))

def play(folder,shortcuts_only=False):
    from PIL import Image
    folder.mkdir(exist_ok=True,parents=True)
    latest=folder/"android-current.png"
    checks=[]
    (folder/"touch-checks.json").write_text("[]")
    def screen():
        capture(folder,"android-current")
        raw=run(["powershell.exe","-NoProfile","-ExecutionPolicy","Bypass","-File",ROOT/"tools/read_ramayana_frame.ps1","-Frame",latest],timeout=18)
        return json.loads(raw.decode("utf-8-sig",errors="replace"),strict=False)
    def find(words,seconds=55):
        target=normalized(words)
        start=time.monotonic()
        rows=[]
        while time.monotonic()-start<seconds:
            rows=screen()
            found=locate(rows,target)
            if found:
                return found
            time.sleep(.38)
        raise RuntimeError(f"Guest label {words!r} missing. Saw {[row['text'] for row in rows]}")
    def tap(words,seconds=55):
        row=find(words,seconds)
        shell("input","tap",str(row["x"]),str(row["y"]))
        time.sleep(.38)
    title_attempts=[]
    def relaunch():
        shell("am","force-stop",PKG)
        shell("input","keyevent","KEYCODE_WAKEUP")
        shell("wm","dismiss-keyguard",check=False)
        activity=shell("cmd","package","resolve-activity","--brief",PKG).splitlines()[-1]
        shell("am","start","-W","-n",activity)
    def title_from_game():
        for attempt in range(8):
            rows=screen()
            title_attempts.append([attempt,[r["text"] for r in rows]])
            (folder/"navigation.json").write_text(json.dumps(title_attempts,indent=2))
            if locate(rows,"Play the golden deer"):return
            if not rows:
                shell("input","keyevent","KEYCODE_WAKEUP")
                shell("wm","dismiss-keyguard",check=False)
            return_button=locate(rows,"Return to title")
            command=return_button or locate(rows,"Pause")
            if return_button:
                shell("input","tap",str(command["x"]),str(command["y"]))
            elif command:
                if attempt in (2,5):
                    shell("input","keyevent","KEYCODE_ESCAPE")
                else:
                    shell("input","tap",str(command["x"]),str(command["y"]))
            if attempt==4:
                shell("input","keyevent","KEYCODE_HOME")
                time.sleep(.7)
                activity=shell("cmd","package","resolve-activity","--brief",PKG).splitlines()[-1]
                shell("am","start","-W","-n",activity)
            time.sleep(.9)
        # Record an unpainted or unrecognised return separately, then exercise the shortcut on a cold title.
        (folder/"navigation-recovery.txt").write_text(shell("dumpsys","power")+shell("dumpsys","activity","activities"),encoding="utf8")
        relaunch()
        find("Play the golden deer",55)
    def save(name):
        capture(folder,"android-"+name)
        checks.append(name)
        (folder/"touch-checks.json").write_text(json.dumps(checks,indent=2))
        print("Android guest:",name,flush=True)
    # A new isolated AVD can show the OS immersive-mode tutorial on its first launch.
    rows=screen()
    for row in rows:
        if normalized(row["text"])=="got it":shell("input","tap",str(row["x"]),str(row["y"]))
    find("Mithila",45)
    save("title")
    def hold(words,duration):
        find(words,90)
        with Image.open(latest) as frame:
            width,height=frame.size
        # Stage control is the large lower-right touch target, distinct from the upper prompt.
        x=int(width-.10*height);y=int(height*.872)
        shell("input","swipe",str(x),str(y),str(x),str(y),str(duration))
        time.sleep(.85)
    if not shortcuts_only:
        tap("Display and sound")
        find("Gameplay frame rate")
        save("settings")
        # If OCR joins both frame buttons, use the known separation relative to the first one.
        find("Adaptive resolution")
        tap("Back")
        tap("Begin in Mithila")
        find("Skip scene")
        save("road")
        shell("input","keyevent","KEYCODE_HOME")
        time.sleep(1.1)
        activity=shell("cmd","package","resolve-activity","--brief",PKG).splitlines()[-1]
        shell("am","start","-W","-n",activity)
        find("Resume",25)
        save("background-pause")
        tap("Resume")
        tap("Skip scene")
        tap("Skip scene")
        hold("weight",4500);hold("draw",4400)
        find("Skip scene")
        save("bow-report")
        relaunch()
        tap("Continue journey")
        find("Skip scene")
        save("restored-campaign")
        title_from_game()
    tap("Play the golden deer")
    find("Skip scene");save("gold")
    tap("Skip scene")
    find("Listen",90)
    save("grove-controls")
    measure_guest_surface(folder,"grove-standing")
    tap("Listen")
    title_from_game()
    tap("Lanka rooftop trial")
    find("Cross to the far edge",90)
    save("roof-controls")
    with Image.open(latest) as frame:
        width,height=frame.size
    for attempt in range(3):
        shell("input","swipe",str(int(width*.17)),str(int(height*.79)),
              str(int(width*.17)),str(int(height*.49)),"1700")
        if any("release to leap" in normalized(row["text"]) for row in screen()):
            break
    hold("Release to leap",850)
    find("Tamarind house",40)
    save("first-roof-landing")
    measure_guest_surface(folder,"second-roof")
    # Tap pause, back to title and leave the app in the guest.
    title_from_game();find("Mithila")
    return checks

if __name__=="__main__":
    parser=argparse.ArgumentParser()
    parser.add_argument("folder",type=Path)
    play(parser.parse_args().folder)
