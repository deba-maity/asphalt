"""Encode smaller landscape films for Nightshift's Battery graphics profile."""
from pathlib import Path
import subprocess
import sys

cinema = Path(__file__).resolve().parents[1] / "src" / "cinematic"
ffmpeg = sys.argv[1] if len(sys.argv) > 1 else "ffmpeg"
codecs = {
    "mp4": ["-c:v", "libx264", "-preset", "medium", "-crf", "24", "-movflags", "+faststart"],
    "webm": ["-c:v", "libvpx-vp9", "-cpu-used", "4", "-crf", "34", "-b:v", "0"],
}

for chapter in (sys.argv[2:] or ("grid-start", "grid-lineup")):
    if chapter not in ("grid-start","grid-lineup"): raise ValueError("Unknown film "+chapter)
    for extension, codec in codecs.items():
        source = cinema / f"{chapter}.{extension}"
        target = cinema / f"{chapter}-mobile.{extension}"
        subprocess.run([
            ffmpeg, "-nostdin", "-hide_banner", "-loglevel", "error", "-y",
            "-threads", "1", "-i", str(source), "-map", "0:v:0", "-map", "0:a:0?",
            "-filter_threads", "1", "-vf", "scale=640:360:flags=lanczos",
            *codec, "-threads", "1", "-pix_fmt", "yuv420p", "-c:a", "copy", str(target),
        ], check=True)
        print(f"{target.name}: {target.stat().st_size:,} bytes", flush=True)

    # On a device without a working video decoder the same arrival still plays
    # as four cuts. Fetch this small set only if both encoded films fail.
    if chapter == "grid-lineup":
        for view, suffix, size in (("wide", "", "640:360"), ("tall", "-portrait", "360:640")):
            for index, seconds in enumerate((1.4, 4.65, 6.8, 13.6), start=1):
                subprocess.run([
                    ffmpeg, "-nostdin", "-hide_banner", "-loglevel", "error", "-y",
                    "-threads", "1", "-ss", str(seconds), "-i", str(cinema / f"{chapter}{suffix}.mp4"),
                    "-filter_threads", "1", "-vf", f"scale={size}:flags=lanczos", "-frames:v", "1",
                    "-c:v", "libwebp", "-quality", "73", "-threads", "1",
                    str(cinema / f"meet-still-{view}-{index}.webp"),
                ], check=True)
