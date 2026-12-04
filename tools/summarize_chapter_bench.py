"""Summarize the actual hunt frame intervals and Windows platform samples in the chapter benchmark runs."""
import argparse
import json
from pathlib import Path
import re
from statistics import fmean

from compile_performance_assets import ROOT

def read(path):
    return json.loads(path.read_text(encoding="utf-8"))

def platform_value(rows,key):
    return [v for row in rows if (v:=row.get("platform",{}).get(key)) is not None]

def complete_campaign():
    script=(ROOT/"ramayana/scripts/story.gd").read_text(encoding="utf-8")
    order=json.loads(re.search(r"(?m)^const ORDER\s*:=\s*(\[.*\])$",script).group(1))
    return order[:order.index("witness")+1]

def measure(directory):
    browser=read(directory/"browser.json")
    if browser.get("errors"):raise ValueError(f"{directory.name} recorded browser errors: {browser['errors']}")
    game=read(directory/"game.json")
    if not game.get("passed"):raise ValueError(f"{directory.name} did not complete its route")
    rows=read(directory/"processes.json")
    if len(rows)<3:raise ValueError(f"Insufficient platform samples in {directory}")
    end=rows[-1]["seconds"]
    tail=[item for item in rows if item["seconds"]>=end-300]
    recent_watts=platform_value(tail,"package_watts")
    recent_zone=platform_value(tail,"zone_celsius")
    cpu_load=platform_value(tail,"system_cpu_percent")
    stage=game["states"]["stage/hunt"]
    intervals=(game["samples"][i] for i in range(len(game["samples"])) if game["samples"][i][1]=="stage/hunt")
    scales=[float(item[4]) for item in intervals]
    start_file=directory/"precondition.json"
    start=read(start_file)[-1] if start_file.is_file() else {}
    sequence=complete_campaign()
    full_count=sum(run["scenes"]==sequence for run in game.get("completed_paths",[]))
    results={"label":directory.name,"pack_sha256":browser["pack_sha256"],"adapter":browser["adapter"],
             "quality":game["quality"],"cap":game["fps_cap"],"wall_seconds":round(game["seconds"],2),
             "completed_runs":game["completed_runs"],"verified_full_paths":full_count,
             "hunt_frames":stage["frames"],"hunt_fps":round(1000/stage["mean_ms"],2),
             "hunt_p50_ms":round(stage["p50_ms"],2),"hunt_p95_ms":round(stage["p95_ms"],2),
             "hunt_p99_ms":round(stage["p99_ms"],2),"hunt_max_ms":round(stage["max_ms"],2),
             "hunt_over_100_ms":stage["over_100_ms"],"hunt_over_250_ms":stage["over_250_ms"],
             "slowest_observed_state":max(game["states"],key=lambda state:game["states"][state]["max_ms"]),
             "worst_game_frame_ms":round(max(state["max_ms"] for state in game["states"].values()),2),
             "render_scale_range":[min(scales),max(scales)] if scales else [],
             "start_zone_c":start.get("zone_celsius"),"last_five_minute_sample_count":len(tail),
             "mean_system_cpu_percent":round(fmean(cpu_load),2) if cpu_load else None,
             "sampled_tail_seconds":round(tail[-1]["seconds"]-tail[0]["seconds"],2),
             "last_five_minute_package_w":round(fmean(recent_watts),2) if recent_watts else None,
             "last_five_minute_zone_c":round(fmean(recent_zone),2) if recent_zone else None,
             "peak_zone_c":max(platform_value(rows,"zone_celsius"),default=None),
             "last_five_minute_browser_cpu_cores":round((tail[-1]["cpu_seconds"]-tail[0]["cpu_seconds"])/(tail[-1]["seconds"]-tail[0]["seconds"]),3),
             "peak_browser_working_set_mib":round(browser["peak_browser_working_set_mib"],1)}
    if "median_shadow_ground_area_m2" in game:
        results["median_shadow_ground_area_m2"]=round(game["median_shadow_ground_area_m2"],3)
    if game.get("opening_cast_preparation_ms",0)>0:
        results["opening_cast_preparation_ms"]=round(game["opening_cast_preparation_ms"],2)
    rates={}
    for scene,sample in game.get("acted_scene_frames",{}).items():
        if sample["milliseconds"]>=750:
            rates[scene]=round(1000*sample["presentations"]/sample["milliseconds"],2)
    results["acted_scene_fps"]=rates
    return results

def main():
    parser=argparse.ArgumentParser()
    parser.add_argument("runs",nargs="+",type=Path)
    parser.add_argument("--out",type=Path)
    args=parser.parse_args()
    result=[measure(p if p.is_dir() else ROOT/"exports/ramayana-evidence"/p) for p in args.runs]
    report=json.dumps(result,indent=2)
    if args.out:
        args.out.parent.mkdir(parents=True,exist_ok=True)
        args.out.write_text(report+"\n",encoding="utf-8")
    else:print(report)

if __name__=="__main__":main()
