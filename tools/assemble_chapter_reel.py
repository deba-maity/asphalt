"""Join real-time canvas captures from the first three chapters with their own game audio."""
import argparse
import json
from pathlib import Path
import re
import shutil
import subprocess
import tempfile

from compile_performance_assets import ROOT

TAKES = [
    ("road-to-mithila", "The road to Mithila", 5.1),
    ("ceremonial-lift", "Shiva's bow", 6.4),
    ("wedding-vow", "Beside the sacred fire", 5.0),
    ("two-wishes", "Kaikeyi's wishes", 5.6),
    ("bharata-promise", "Rama and Bharata", 5.2),
    ("bharata-installs-sandals", "The empty seat", 6.0),
    ("the-forest-years", "The forest years", 4.8),
    ("gold-in-the-leaves", "The golden deer", 4.9),
    ("read-the-water", "Reading the stream", 3.0),
    ("rama-draw", "The grove", 5.0),
    ("jatayu-interposes", "Jatayu's flight", 4.1),
    ("last-witness", "At the riverbank", 6.0),
]
NO_WINDOW = getattr(subprocess, "CREATE_NO_WINDOW", 0)

def duration(engine, path):
    # Live WebM chunks can omit their duration header. Read the video packet timestamps.
    command = [str(engine), "-hide_banner", "-loglevel", "error", "-nostats", "-progress", "pipe:1",
               "-i", str(path), "-map", "0:v:0", "-c", "copy", "-f", "null", "-"]
    result = subprocess.run(command, capture_output=True, text=True, check=True, creationflags=NO_WINDOW)
    stamps = re.findall(r"^out_time_us=(\d+)$", result.stdout, flags=re.MULTILINE)
    if not stamps:
        raise ValueError(f"Missing video timestamps in {path}")
    return int(stamps[-1]) / 1_000_000

def spoken_line_start(engine, capture, line):
    """Locate an adjacent shot using its recorded voice in the game's complete audio mix."""
    import numpy as np

    sample_rate = 8000
    def mono(path):
        command = [str(engine), "-nostdin", "-v", "error", "-threads", "1", "-i", str(path),
                   "-vn", "-ac", "1", "-ar", str(sample_rate), "-f", "f32le", "-"]
        return np.frombuffer(subprocess.check_output(command, creationflags=NO_WINDOW), np.float32)

    recorded = mono(capture)
    reference = mono(ROOT / "ramayana" / "voices" / (line + ".ogg"))
    lead = sample_rate // 4
    phrase = reference[lead:lead + 12800]
    if len(recorded) < len(phrase) or len(phrase) < sample_rate:
        raise ValueError(f"Insufficient audio for {line} in {capture}")
    size = 1 << (len(recorded) + len(phrase) - 1).bit_length()
    spectrum = np.fft.rfft(recorded, size) * np.fft.rfft(phrase[::-1], size)
    correlation = np.fft.irfft(spectrum, size)[len(phrase)-1:len(recorded)]
    peak = int(np.argmax(correlation))
    energy = np.linalg.norm(phrase) * np.linalg.norm(recorded[peak:peak + len(phrase)])
    if energy <= 0 or correlation[peak] / energy < .80:
        raise ValueError(f"Could not match the dialogue for {line} in {capture}")
    return max(0., (peak - lead) / sample_rate - .025)

def main():
    parser=argparse.ArgumentParser()
    parser.add_argument("capture",type=Path)
    parser.add_argument("output",type=Path)
    args=parser.parse_args()
    cache=ROOT/"tools/cache/video-review-libs/imageio_ffmpeg/binaries"
    ff=next(cache.glob("*.exe"),None) or shutil.which("ffmpeg")
    if ff is None:
        raise RuntimeError("Install FFmpeg or make the project's review binary available before assembling the movie.")
    command=[str(ff),"-y","-nostdin","-hide_banner","-loglevel","error","-filter_complex_threads","1"]
    filters=[];chapters=[];total=0.;meta=[";FFMETADATA1","title=The Bow and the Bough","comment=Real-time game canvas and original game mix"]
    # The game can keep recording across adjacent dialogue shots with the same line number.
    adjacent = {"two-wishes": ("wedding-vow", "boons-0"),
                "bharata-installs-sandals": ("bharata-promise", "regent-0")}
    for index,(key,name,limit) in enumerate(TAKES):
        clip=args.capture/(key+".webm")
        offset=0.
        if not clip.is_file() and key in adjacent:
            preceding,line=adjacent[key]
            clip=args.capture/(preceding+".webm")
            offset=spoken_line_start(ff,clip,line)
        if not clip.is_file():raise FileNotFoundError(clip)
        length=min(limit,duration(ff,clip)-offset)
        # Keep the cut on an actual captured frame and give the audio exactly the same duration.
        ticks=int(length*30)
        if ticks<8:raise ValueError(f"Only {ticks} picture frames in {clip}")
        length=ticks/30.
        if offset:
            command.extend(["-ss",f"{offset:.6f}"])
        command.extend(["-threads","1","-i",str(clip)])
        filters.append(f"[{index}:v]setpts=PTS-STARTPTS,fps=30,trim=end_frame={ticks},scale=1280:720:flags=bicubic,setsar=1,format=yuv420p[v{index}]")
        filters.append(f"[{index}:a]aresample=48000:async=1:first_pts=0,apad,atrim=duration={length:.6f},"
                       f"asetpts=PTS-STARTPTS,afade=t=in:d=0.025,afade=t=out:st={length-.055:.6f}:d=0.055[a{index}]")
        start=round(total*1000);total+=length
        meta+=["[CHAPTER]","TIMEBASE=1/1000",f"START={start}",f"END={round(total*1000)}","title="+name]
        chapters.append({"take":key,"start_seconds":start/1000,"duration_seconds":round(length,3),
                         "source_capture":clip.name,"capture_offset_seconds":round(offset,3)})
    args.output.parent.mkdir(parents=True,exist_ok=True)
    filters.append("".join(f"[v{i}][a{i}]" for i in range(len(TAKES)))+f"concat=n={len(TAKES)}:v=1:a=1[outv][outa]")
    with tempfile.TemporaryDirectory(prefix="chapter-reel-",dir=args.output.parent) as work:
        labels=Path(work)/"chapters.txt"
        labels.write_text("\n".join(meta)+"\n",encoding="utf-8")
        command.extend(["-f","ffmetadata","-i",str(labels),"-filter_complex",";".join(filters),
                        "-map","[outv]","-map","[outa]","-map_metadata",str(len(TAKES)),"-map_chapters",str(len(TAKES)),
                        "-c:v","libx264","-threads","2","-preset","fast","-crf","18","-c:a","aac","-b:a","160k","-movflags","+faststart"])
        movie=Path(work)/"chapter-reel.mp4"
        subprocess.run(command+[str(movie)],check=True,creationflags=NO_WINDOW)
        if abs(duration(ff,movie)-total)>.25:raise RuntimeError("Encoded running time differs from the chapter cuts")
        movie.replace(args.output)
    (args.capture/"reel-cuts.json").write_text(json.dumps(chapters,indent=2),encoding="utf-8")
    print(f"{args.output}  {total:.2f} seconds, {len(chapters)} chapters")
if __name__=="__main__":main()
