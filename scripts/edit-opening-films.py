"""Conform the licensed live-action rushes, local sound mixes and playback variants.

Run from any directory with Python, Pillow, NumPy, imageio-ffmpeg and an internet
connection on the first run. Supply --cache to reuse the downloaded rushes.
The application itself plays only the rendered local assets.
"""
import argparse
import subprocess
import sys
import tempfile
import urllib.request
from pathlib import Path

import imageio_ffmpeg

ROOT = Path(__file__).resolve().parents[1]
CINEMA = ROOT / "src/cinematic"
FPS = 24
FF = imageio_ffmpeg.get_ffmpeg_exe()

# The IDs correspond to the source pages credited in docs/grid-art.md. Some
# Pexels masters use a separate rendition ID in the public download URL.
SOURCES = {
    4610093: "4610093-hd_1920_1080_24fps.mp4",
    13077714: "13077714-hd_1920_1080_30fps.mp4",
    4765796: "4765796-hd_1920_1080_24fps.mp4",
    7147683: "7147683-hd_1920_1080_30fps.mp4",
    4423835: "4423835-hd_1920_1080_24fps.mp4",
    12719510: "12719510-hd_1920_1080_60fps.mp4",
    34676239: "14698738_3840_2160_30fps.mp4",
    34676241: "14698726_3840_2160_30fps.mp4",
    6266913: "6266913-hd_1920_1080_25fps.mp4",
    8101852: "8101852-hd_1920_1080_25fps.mp4",
    8102799: "8102799-hd_1920_1080_25fps.mp4",
    8102795: "8102795-hd_1920_1080_25fps.mp4",
    10029631: "10029631-hd_1280_720_24fps.mp4",
    8155613: "uhd_25fps.mp4",
    4922589: "4922589-hd_1920_1080_30fps.mp4",
    4922591: "4922591-hd_1920_1080_30fps.mp4",
    4118546: "4118546-hd_1920_1080_25fps.mp4",
}
# Source seconds, exact edit length in frames, framing and exposure. The close
# car shots cut on a moving arm or bodywork crossing the frame.
warm = "colorbalance=rs=.012:bs=-.016:rm=.018:bm=-.014"
night = "colorbalance=rs=-.017:bs=.021:bm=.020"
EDITS = {
    "party": [
        (4610093, 7.2, 43, "crop=iw*.84:ih*.84,eq=gamma=1.13:saturation=.90"),
        (13077714, 2.9, 34, "eq=gamma=1.18," + warm),
        (4765796, 6.55, 43, "eq=gamma=1.03:saturation=.94"),
        (7147683, 1.57, 60, "crop=iw*.66:ih*.66:iw*.16:ih*.17,eq=gamma=.83:saturation=.86," + warm),
        (4423835, 7.72, 35, "eq=gamma=1.09," + warm),
        (34676239, 1.35, 43, "eq=gamma=.89:saturation=.86," + night),
        ("phone", 0, 64, ""),
    ],
    "flag": [
        (4118546, .08, 24, "crop=iw*.87:ih*.87,eq=gamma=.78:saturation=.75," + night),
        (8155613, 9.38, 62, "eq=gamma=.88:saturation=.85," + warm),
        (34676241, .05, 29, "eq=gamma=.91:saturation=.84," + night),
    ],
    "bank": [
        ("facade", 0, 21, ""),
        (6266913, .05, 62, "eq=contrast=1.025:saturation=.79," + night),
        (8101852, 3.55, 40, "crop=iw*.77:ih*.77:iw*.105:ih*.10,eq=gamma=1.09:saturation=.82,colorbalance=bs=.040:bm=.036"),
        (8102795, 3.22, 78, "crop=iw*.76:ih*.76:iw*.13:ih*.16,eq=gamma=.59:contrast=1.05:saturation=.74," + night),
        (10029631, 6.05, 51, "crop=iw*.84:ih*.84,eq=gamma=1.09:saturation=.82"),
    ],
}
# Inside the car, the same two actors pull the holdall in through the open
# passenger door. Cut tightly enough to keep the practical cabin anonymous.
EDITS["cabin"] = [
    (8102799, 1.86, 35, "crop=iw*.73:ih*.73:iw*.22:ih*.21,eq=gamma=.83:contrast=1.02:saturation=.77," + night),
]
EDITS["bike"] = [
    (4922589, 4.95, 24, "crop=iw*.89:ih*.89,eq=gamma=.76:saturation=.77," + night),
    EDITS["flag"][1],
    (4922591, 2.65, 29, "crop=iw*.78:ih*.78,eq=gamma=.74:saturation=.82," + night),
]



def ff(*args):
    subprocess.run([FF, "-nostdin", "-hide_banner", "-loglevel", "error", "-y", *map(str, args)], check=True)


def source(cache, number):
    path = cache / f"{number}.mp4"
    if not path.is_file():
        url = f"https://videos.pexels.com/video-files/{number}/{SOURCES[number]}"
        req = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0"})
        with urllib.request.urlopen(req, timeout=60) as response:
            data = response.read()
        if data[4:8] != b"ftyp":
            raise ValueError(f"No MP4 returned for {number}")
        path.write_bytes(data)
    return path


def bag_texture(file):
    import cv2
    import numpy as np
    # Flatten the panel of the practical holdall as it swings past the camera.
    # Its two turquoise bands and brass badge stay in the same places on the prop.
    cap=cv2.VideoCapture(str(file))
    cap.set(cv2.CAP_PROP_POS_MSEC,5700)
    ok,frame=cap.read();cap.release()
    if not ok:raise ValueError("Holdall close-up unavailable")
    points=np.float32([[179,178],[521,310],[435,480],[117,328]])/1.5+[404,430]
    plane=cv2.getPerspectiveTransform(points.astype(np.float32),np.float32([[0,0],[511,0],[511,255],[0,255]]))
    fabric=cv2.warpPerspective(frame,plane,(512,256),flags=cv2.INTER_CUBIC).astype(np.float32)/255
    # Compensate for the blue glass between the bag and the original camera.
    fabric=np.clip(fabric*np.array([.79,1.04,1.37],np.float32),0,1)
    shade=np.maximum(.15,cv2.GaussianBlur(cv2.cvtColor(fabric,cv2.COLOR_BGR2GRAY),(0,0),29))
    fabric*=np.clip(.39/shade,.92,1.38)[:,:,None]
    angle=np.linspace(0,2*np.pi,512,dtype=np.float32)[None,:]
    x=np.broadcast_to(np.linspace(0,511,512,dtype=np.float32)[:,None],(512,512))
    y=np.broadcast_to((.5+.49*np.cos(angle))*255,(512,512))
    texture=cv2.remap(np.uint8(np.clip(fabric*255,0,255)),x,y,cv2.INTER_CUBIC)
    if not cv2.imwrite(str(CINEMA/"getaway-holdall.webp"),texture,[cv2.IMWRITE_WEBP_QUALITY,90]):
        raise ValueError("Could not write holdall texture")


def practical_lighting(picture, target, cabin):
    import cv2
    import numpy as np
    # The moving arms pass in front of the windows. A soft luminance key
    # preserves their shadows, while the practical dashboard lights the bag.
    x=np.linspace(0,1,1280,dtype=np.float32)[None,:]
    y=np.linspace(0,1,720,dtype=np.float32)[:,None]
    window=np.clip((.77-x)/.20,0,1)*np.clip((.57-y)/.22,0,1)
    dash=np.exp(-((x-.59)/.42)**2-((y-.63)/.35)**2)
    cap=cv2.VideoCapture(str(picture))
    pipe=subprocess.Popen([FF,"-loglevel","error","-y","-f","rawvideo","-pix_fmt","bgr24","-s","1280x720",
        "-r","24","-i","pipe:0","-an","-c:v","libx264","-pix_fmt","yuv420p","-preset","fast","-crf","15",
        "-bf","0","-threads","3","-colorspace","bt709","-color_primaries","bt709","-color_trc","bt709",str(target)],stdin=subprocess.PIPE)
    try:
        while True:
            ok,bgr=cap.read()
            if not ok:break
            rgb=bgr.astype(np.float32)/255
            luma=.072*rgb[:,:,0]+.715*rgb[:,:,1]+.213*rgb[:,:,2]
            if cabin:
                exposure=1-window*(.55+.25*np.clip((luma-.10)/.38,0,1))
                rgb*=exposure[:,:,None]
                rgb+=dash[:,:,None]*np.array([.016,.023,.029],dtype=np.float32)
            else:
                # A graduated exposure brings the twilight sky down to the
                # adjoining headlight shots while retaining the warm faces.
                grad=np.clip((.50-y)/.40,0,1)
                grad*=grad*(3-2*grad)
                rgb*=1-grad[:,:,None]*np.array([.69,.76,.78],dtype=np.float32)
            pipe.stdin.write(np.uint8(np.clip(rgb*255,0,255)).tobytes())
    finally:
        cap.release();pipe.stdin.close()
    if pipe.wait():raise RuntimeError("Could not grade the shot")


def conform(name, cache, work):
    parts = []
    for i, (number, start, frames, grade) in enumerate(EDITS[name]):
        part = work / f"{name}-{i}.mp4"
        if number == "phone":
            for rush in (12719510, 34676239, 34676241):
                source(cache, rush)
            subprocess.run([sys.executable, str(ROOT / "scripts/compose-grid-phone.py"), str(cache), str(part), FF], check=True)
            parts.append(part)
            continue
        if number == "facade":
            # Isolate the brass letters and revolving alarm on the bank from the original location plate.
            inputs = ["-loop", "1", "-framerate", str(FPS), "-i", str(CINEMA / "bank-alarm.webp")]
            grade = "crop=760:428:115:0,scale=1920:1080,zoompan=z='1.42+on*.0024':x='iw*.35-iw/zoom*.35':y=0:d=1:s=1280x720:fps=24"
        else:
            inputs = ["-ss", str(start), "-i", str(source(cache, number))]
        filters = grade + ",scale=1280:720:force_original_aspect_ratio=increase:flags=lanczos,crop=1280:720,setsar=1,fps=24,format=yuv420p"
        ff(*inputs, "-an", "-filter_threads", 2, "-vf", filters, "-frames:v", frames,
           "-c:v", "libx264", "-threads", 3, "-preset", "fast", "-crf", "15", "-bf", 0,
           "-color_primaries", "bt709", "-color_trc", "bt709", "-colorspace", "bt709", part)
        if name=="cabin" or number==7147683:
            lit=work/f"{name}-{i}-lit.mp4"
            practical_lighting(part,lit,cabin=name=="cabin")
            part=lit
        parts.append(part)
    manifest = work / f"{name}.txt"
    manifest.write_text("".join("file '" + p.name + "'\n" for p in parts), encoding="utf-8")
    master = work / f"{name}-picture.mp4"
    ff("-f", "concat", "-safe", 1, "-i", manifest, "-map", "0:v", "-c", "copy", master)
    # Some rushes include black frames after the performer has left. Catch an
    # accidental cut into that tail before it reaches the playback encodings.
    pictures = subprocess.check_output([FF,"-loglevel","error","-threads","1","-i",str(master),
        "-vf","scale=64:36:flags=area,format=gray","-f","rawvideo","pipe:1"])
    stride=64*36
    expected=sum(shot[2] for shot in EDITS[name])
    if len(pictures)!=expected*stride:raise ValueError(f"{name} has an unexpected frame count")
    dark=0
    for offset in range(0,len(pictures),stride):
        dark=dark+1 if max(pictures[offset:offset+stride])<16 else 0
        if dark>4:raise ValueError(f"Black tail in {name} at frame {offset//stride}")
    return master


def encode(master, track, stem, frames, mobile=False):
    for ext in ["mp4", "webm"]:
        codecs = (["-c:v", "libx264", "-preset", "fast", "-crf", "21" if not mobile else "23",
                   "-c:a", "aac", "-movflags", "+faststart"] if ext == "mp4" else
                  ["-c:v", "libvpx-vp9", "-row-mt", "1", "-cpu-used", "5", "-crf", "34", "-b:v", "0", "-c:a", "libopus"])
        ff("-i", master, "-i", track, "-map", "0:v:0", "-map", "1:a:0", "-filter_threads", "2",
           "-vf", "scale=640:360" if mobile else "null", *codecs, "-threads", "3", "-b:a", "96k",
           "-pix_fmt", "yuv420p", "-af", "apad", "-t", frames/FPS, CINEMA / (stem + "." + ext))


def still(master, seconds, target):
    ff("-ss", seconds, "-i", master, "-frames:v", 1, "-vf", "scale=960:540", "-quality", 84, CINEMA / target)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("scene", choices=["party", "flag", "bike", "bank", "cabin", "all"], nargs="?", default="all")
    parser.add_argument("--cache", type=Path, default=ROOT / "artifacts/opening-rushes")
    args = parser.parse_args()
    args.cache.mkdir(exist_ok=True, parents=True)
    # Sound generators are shared with the game's other cinematics.
    with tempfile.TemporaryDirectory() as temp:
        work = Path(temp)
        for name in EDITS if args.scene == "all" else [args.scene]:
            picture = conform(name, args.cache, work)
            track = work / f"{name}-mix.wav"
            if name == "party":
                ff("-i", CINEMA / "street-party-mix.mp3", "-i", CINEMA / "voices/party-call.mp3",
                   "-filter_complex", "[0:a]volume=.78[m];[1:a]adelay=7440:all=1[v];[m][v]amix=inputs=2:duration=first:normalize=0[a]",
                   "-map", "[a]", "-ar", 44100, track)
                for i, at in enumerate([.82, 4.0, 6.98, 9.86]):
                    still(picture, at, "street-party-poster.webp" if i == 0 else f"street-still-party-{i}.webp")
                # The landing page loops a compact, silent edit on first visit.
                for ext in ["mp4", "webm"]:
                    codec = (["-c:v", "libx264", "-crf", "25", "-movflags", "+faststart"] if ext == "mp4" else
                             ["-c:v", "libvpx-vp9", "-b:v", "0", "-crf", "35", "-cpu-used", "5"])
                    ff("-i", picture, "-t", 8.96, "-vf", "scale=800:450,fps=24", "-an", "-threads", 3,
                       *codec, CINEMA / ("street-attract." + ext))
                stem = "street-party"
            elif name in ("flag", "bike"):
                subprocess.run([sys.executable, str(ROOT / "scripts/grid-sound.py"), str(track), name], check=True)
                stem = "grid-start" if name == "flag" else "grid-start-bike"
                if name == "flag":
                    still(picture, 3.08, "grid-start-poster.webp")
            elif name == "cabin":
                # The game's timed latches and engine bridge both sides of this cut.
                ff("-f", "lavfi", "-i", "anullsrc=r=44100:cl=stereo", "-t", 35/24, track)
                stem = "getaway-cabin"
                still(picture, .58, "getaway-cabin-still-0.webp")
            else:
                bag_texture(source(args.cache,8102795))
                subprocess.run([sys.executable, str(ROOT / "scripts/score-getaway.py"), FF, "bank", "--wav", str(track)], check=True)
                for i, at in [(0, .42), (2, 2.18), (4, 6.68)]:
                    still(picture, at, f"getaway-bank-still-{i}.webp")
                stem = "getaway-bank"
            frames=sum(shot[2] for shot in EDITS[name])
            encode(picture, track, stem, frames)
            encode(picture, track, stem + "-mobile", frames, mobile=True)
            print(f"{name}: {sum(c[2] for c in EDITS[name])} frames at {FPS} fps", flush=True)


if __name__ == "__main__":
    main()
