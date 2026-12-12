"""Time mouth shapes to the recorded English lines using Rhubarb 1.14 and FFmpeg.
Usage: python scripts/bake-scene-visemes.py PATH_TO_RHUBARB [PATH_TO_FFMPEG [LINE ...]]
"""
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
import json
import subprocess
import sys
import tempfile

root = Path(__file__).resolve().parents[1]
rhubarb = str(Path(sys.argv[1]).resolve())
if len(sys.argv)>2:
    ffmpeg=sys.argv[2]
else:
    import imageio_ffmpeg
    ffmpeg=imageio_ffmpeg.get_ffmpeg_exe()
scene = root/"src/cinematic"
people = json.loads((scene/"yard-dialogue.json").read_text("utf8"))
lines = {
    "driver-question":"What's your call for this run?", "driver-invite":"You riding with me?",
    "party-call":"Hey! Move 'em up!", "hotel-driver":"Yeah. Let's go.",
    "crowd-winner":"That's our winner!", "crowd-arrival":"There they are!",
    "lookout-exit":"Door's open. Come on!", "partner-bag":"I've got the bag. Let's move.",
    "patrol-busted":"Busted.", "marlow-key":"Three-oh-seven. Welcome back.",
}
lines.update(json.loads((scene/"pub-lines.json").read_text("utf8")))
lines.update(json.loads((scene/"road-lines.json").read_text("utf8")))
for person, script in people.items():
    for cue in ("intro","brief","ride"):
        lines[f"{person}-yard-{cue}"]=script[cue]
    lines[person+"-hotel"]="The Marlow is still open. Walk with me?"

def timing(key):
    with tempfile.TemporaryDirectory() as tmp:
        wav=Path(tmp)/"line.wav"
        words=Path(tmp)/"words.txt"
        words.write_text(lines[key],encoding="utf8")
        subprocess.run([ffmpeg,"-loglevel","error","-i",str(scene/"voices"/(key+".mp3")),"-ar","16000","-ac","1",str(wav)],check=True)
        report=Path(tmp)/"shapes.json"
        subprocess.run([rhubarb,"--threads","1","-f","json","-d",str(words),"-o",str(report),str(wav)],check=True,capture_output=True)
        cues=json.loads(report.read_text("utf8"))["mouthCues"]
        # Centisecond starts and single-letter shapes. Append rest after the recording.
        return key,[[round(c["start"]*100),c["value"]] for c in cues]+[[round(cues[-1]["end"]*100),"X"]]

destination=scene/"scene-visemes.json"
selected=sys.argv[3:] or sorted(lines)
tracks=json.loads(destination.read_text("utf8")) if sys.argv[3:] else {}
with ThreadPoolExecutor(max_workers=3) as workers:
    tracks.update(workers.map(timing,selected))
destination.write_text("{\n"+",\n".join(
    "  "+json.dumps(k)+":"+json.dumps(tracks[k],separators=(",",":")) for k in sorted(tracks))+"\n}\n",encoding="utf8")
print(f"Baked {len(selected)} spoken lines.")
