"""Measure both playable encounters under all six independent display profiles, one run at a time."""
import argparse
from pathlib import Path
import subprocess
import sys
from compile_performance_assets import ROOT

def main():
    parser=argparse.ArgumentParser()
    parser.add_argument("--prefix",default="release-matrix");parser.add_argument("--seconds",type=int,default=95)
    parser.add_argument("--start",type=int,default=0);parser.add_argument("--through",type=int,default=12)
    parser.add_argument("--cool-minimum",type=int,default=28)
    parser.add_argument("--cool-maximum",type=int,default=100)
    args=parser.parse_args()
    cases=[(quality,cap,scene) for cap in (30,60) for quality in (0,1,2) for scene in ("hunt","roof")]
    for i,(quality,cap,scene) in enumerate(cases):
        if not args.start<=i<args.through:continue
        name=f"{args.prefix}-{scene}-{['normal','high','extreme'][quality]}-{cap}"
        output=ROOT/"exports/ramayana-evidence"/name
        if (output/"browser.json").exists():raise RuntimeError("Choose a fresh prefix or continue with --start: "+name)
        print(f"{i+1}/{len(cases)}  {name}",flush=True)
        subprocess.run([sys.executable,"tools/cool_ramayana_bench.py",str(output/"precondition.json"),"--minimum",str(args.cool_minimum),"--maximum",str(args.cool_maximum),"--celsius","52"],
                       cwd=ROOT,creationflags=getattr(subprocess,"CREATE_NO_WINDOW",0),check=True)
        cmd=["node","tools/review_ramayana.cjs","--timed",f"--seconds={args.seconds}",f"--quality={quality}",f"--cap={cap}",
             "--roof" if scene=="roof" else "--fragment",f"--label={name}"]
        subprocess.run(cmd,cwd=ROOT,creationflags=getattr(subprocess,"CREATE_NO_WINDOW",0),check=True)

if __name__=="__main__":main()