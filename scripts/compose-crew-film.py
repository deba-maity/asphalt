"""Build the street-meet prelude from the shipped artwork. Pass an ffmpeg executable."""
import math
from pathlib import Path
import subprocess
import sys
import tempfile
import wave

import numpy as np
from PIL import Image, ImageDraw

folder = Path(__file__).resolve().parents[1] / "src" / "cinematic"
ffmpeg = sys.argv[1] if len(sys.argv) > 1 else "ffmpeg"
vertical = "--portrait" in sys.argv[2:]
width, height = (432,768) if vertical else (960,540)
fps, frames = 25, 104
duration = frames / fps
portraits = [Image.open(folder / (name + ".webp")).convert("RGB") for name in ("mira", "vega", "hana")]
grid = Image.open(folder / ("starting-grid-portrait.webp" if vertical else "starting-grid.webp")).convert("RGB")
panel = width // 3

def smooth(t):
    t = min(1, max(0, t))
    return t * t * (3 - 2 * t)

def crop(image, w, h, zoom, x, y):
    scale = max(w / image.width, h / image.height) * zoom
    sw, sh = w / scale, h / scale
    left, top = (image.width - sw) * x, (image.height - sh) * y
    return image.resize((w, h), Image.Resampling.BICUBIC, box=(left, top, left + sw, top + sh))

def frame(t):
    out = crop(grid, width, height, 1.04 + .03 * t, .46, .52)
    if vertical:
        for i, start in reversed(list(enumerate((.56,1.75,2.91)))):
            if t >= start:
                return crop(portraits[i],width,height,1.02+.035*(t-start),.50,.10)
        return out
    for i, image in enumerate(portraits):
        age = t - [.64, 1.22, 1.84][i]
        if age < 0:
            continue
        reveal = round(panel * smooth(age / .18))
        if reveal == 0:
            continue
        take = crop(image, panel, height, 1.02 + max(0, age) * .016, .51, .10 + .015 * age)
        out.paste(take.crop((0, 0, reveal, height)), (i * panel, 0))
        if i:
            ImageDraw.Draw(out).line((i*panel,0,i*panel,height),fill=(17,21,20),width=3)
    return out

with tempfile.TemporaryDirectory() as tmp:
    tmp = Path(tmp)
    # Two original idling engines with a throttle blip underneath each cut.
    rate = 44100
    t = np.arange(round(rate * duration)) / rate
    rev = 37 + 12*t/duration + sum(26*np.exp(-((t-c)/.16)**2) for c in [.65,1.25,1.86,3.22])
    phase = 2*np.pi*np.cumsum(rev)/rate
    rng = np.random.default_rng(268)
    wash = np.convolve(rng.standard_normal(len(t)),np.ones(37)/37,mode="same")*.027
    growl = .09*np.sin(phase) + .042*np.sin(phase*2) + .025*np.sin(phase*3.01)
    fade = np.minimum(1,np.minimum(t/.14,(duration-t)/.22))
    stereo = np.stack(((growl+wash)*fade,(growl*.91+.031*np.sin(phase*.82)+wash)*fade),axis=1)
    wav = tmp / "engines.wav"
    with wave.open(str(wav),"wb") as output:
        output.setparams((2,2,rate,0,"NONE","not compressed"))
        output.writeframes((stereo*32767).astype("<i2").tobytes())
    mp4 = tmp / "lineup.mp4"
    command = [ffmpeg,"-hide_banner","-loglevel","error","-threads","1","-f","rawvideo","-pixel_format","rgb24",
               "-video_size",f"{width}x{height}","-framerate",str(fps),"-i","pipe:0","-i",str(wav),
               "-filter_threads","1","-c:v","libx264","-preset","medium","-crf","22","-threads","1","-pix_fmt","yuv420p",
               "-c:a","aac","-b:a","80k","-movflags","+faststart","-shortest","-y",str(mp4)]
    with subprocess.Popen(command,stdin=subprocess.PIPE) as encoder:
        for number in range(frames):
            encoder.stdin.write(frame(number/fps).tobytes())
        encoder.stdin.close()
        if encoder.wait():
            raise RuntimeError("Street-meet MP4 encoder failed")
    webm = tmp / "lineup.webm"
    subprocess.run([ffmpeg,"-hide_banner","-loglevel","error","-threads","1","-i",str(mp4),"-filter_threads","1",
                    "-c:v","libvpx-vp9","-cpu-used","5","-crf","34","-b:v","0","-threads","1","-c:a","libopus","-b:a","64k","-y",str(webm)],check=True)
    stem = "grid-lineup-portrait" if vertical else "grid-lineup"
    if not vertical:
        frame(2.6).resize((720,405),Image.Resampling.LANCZOS).save(folder/"lineup-poster.webp", quality=78)
    (folder/(stem+".mp4")).write_bytes(mp4.read_bytes())
    (folder/(stem+".webm")).write_bytes(webm.read_bytes())
