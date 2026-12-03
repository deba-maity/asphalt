"""Assemble real game-canvas footage and its original mix at normal speed and in slow motion."""
import argparse
import json
import subprocess
import tempfile
import wave
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont

from compile_performance_assets import ROOT

NO_WINDOW = getattr(subprocess, "CREATE_NO_WINDOW", 0)
VIDEO_RATE = 30
AUDIO_RATE = 48000
GAME_SIZE = (960, 540)


def sound(ffmpeg, path, speed, ticks):
    samples = round(ticks * AUDIO_RATE / VIDEO_RATE)
    filters = "aresample=48000:async=1:first_pts=0"
    if speed < 1:
        filters += ",atempo=0.5,atempo=0.8"
    command = [str(ffmpeg), "-v", "error", "-i", str(path), "-map", "0:a:0", "-vn", "-af", filters,
               "-ar", str(AUDIO_RATE), "-ac", "2", "-f", "s16le", "-"]
    decoded = subprocess.run(command, capture_output=True, creationflags=NO_WINDOW)
    if decoded.returncode:
        raise RuntimeError(f"Game audio is missing in {path.name}: {decoded.stderr.decode(errors='replace')}")
    pcm = np.frombuffer(decoded.stdout, np.int16).reshape(-1, 2)
    if not len(pcm) or np.abs(pcm.astype(float)).max() < 10:
        raise RuntimeError(f"The game mix is silent in {path.name}")
    padded = np.zeros((samples, 2), dtype=np.int16)
    keep = min(len(pcm), samples)
    padded[:keep] = pcm[:keep]
    return padded.tobytes()


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("hunt", type=Path)
    parser.add_argument("roof", type=Path)
    parser.add_argument("out", type=Path)
    args = parser.parse_args()
    ff = next((ROOT / "tools/cache/video-review-libs/imageio_ffmpeg/binaries").glob("*.exe"))
    fontroot = Path("C:/Windows/Fonts")
    name = ImageFont.truetype(str(fontroot / "segoeuib.ttf"), 19)
    small = ImageFont.truetype(str(fontroot / "segoeui.ttf"), 16)
    args.out.parent.mkdir(parents=True, exist_ok=True)
    clips = [("rama-draw", "Rama  ·  The golden deer", args.hunt),
             ("hanuman-land", "Hanuman  ·  The landing", args.roof),
             ("hanuman-vault", "Hanuman  ·  The high terrace", args.roof)]
    with tempfile.TemporaryDirectory(prefix="ramayana-motion-", dir=args.out.parent) as temp:
        folder = Path(temp)
        silent, track = folder / "picture.mp4", folder / "game.wav"
        command = [str(ff), "-v", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", "960x598",
                   "-r", str(VIDEO_RATE), "-i", "-", "-an", "-c:v", "libx264", "-threads", "2", "-preset", "fast",
                   "-crf", "19", "-pix_fmt", "yuv420p", str(silent)]
        with subprocess.Popen(command, stdin=subprocess.PIPE, creationflags=NO_WINDOW) as encoder, wave.open(str(track), "wb") as mix:
            mix.setparams((2, 2, AUDIO_RATE, 0, "NONE", "not compressed"))
            try:
                for tag, title, source in clips:
                    path = source / (tag + ".webm")
                    frames = subprocess.check_output(
                        [str(ff), "-v", "error", "-i", str(path), "-an", "-vf", "fps=30:start_time=0,scale=960:540",
                         "-pix_fmt", "rgb24", "-threads", "1", "-f", "rawvideo", "-"], creationflags=NO_WINDOW)
                    film = np.frombuffer(frames, np.uint8).reshape(-1, GAME_SIZE[1], GAME_SIZE[0], 3)
                    report = json.loads((source / "game.json").read_text())
                    events = [(event.split("/", 1)[1], at) for event, at in report["motion_markers"] if event.startswith(tag + "/")]
                    for speed in (1., .4):
                        ticks = round(len(film) / speed)
                        mix.writeframes(sound(ff, path, speed, ticks))
                        for tick in range(ticks):
                            index = min(len(film) - 1, int(tick * speed))
                            canvas = Image.new("RGB", (960, 598), "#142422")
                            canvas.paste(Image.fromarray(film[index]), (0, 0))
                            draw = ImageDraw.Draw(canvas)
                            draw.line((0, 541, 959, 541), fill="#ba965e", width=2)
                            draw.text((19, 548), title, font=name, fill="#f4ead6")
                            draw.text((20, 573), "Normal speed" if speed == 1 else "Slow motion  ·  0.4×", font=small, fill="#dcc59a")
                            if speed < 1:
                                event = next((e for e, at in reversed(events) if at <= index / VIDEO_RATE), "")
                                if event:
                                    draw.text((939, 560), event.capitalize(), font=name, fill="#f4ead6", anchor="ra")
                            encoder.stdin.write(canvas.tobytes())
            finally:
                encoder.stdin.close()
            if encoder.wait():
                raise RuntimeError("Video encoding failed")
        output = folder / "preview.mp4"
        subprocess.run([str(ff), "-v", "error", "-y", "-i", str(silent), "-i", str(track),
                        "-c:v", "copy", "-c:a", "aac", "-b:a", "160k", "-movflags", "+faststart", str(output)],
                       check=True, creationflags=NO_WINDOW)
        output.replace(args.out)
    print(args.out, args.out.stat().st_size)


if __name__ == "__main__":
    main()
