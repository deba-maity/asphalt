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

for chapter in ("grid-start", "grid-lineup"):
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
