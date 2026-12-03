"""Summarise external whole-package telemetry and gameplay intervals for like-for-like comparisons."""
import argparse
import csv
import json
from pathlib import Path
import numpy as np
from compile_performance_assets import ROOT

EVIDENCE=ROOT/"exports/ramayana-evidence"

def rounded(value,n=2): return round(float(value),n) if value is not None else None
def metric(rows,field,fn=np.mean):
    v=[r["platform"][field] for r in rows if field in r.get("platform",{})]
    return rounded(fn(v)) if v else None

def cpu_equivalents(rows, process_type=None):
    if len(rows)<2:return None
    # CPU seconds divided by elapsed wall time expresses the average number of busy cores.
    def seconds(row):
        if process_type is None:return row.get("cpu_seconds")
        bucket=row.get("by_type",{}).get(process_type)
        return bucket[2] if bucket else None
    busy=0.; wall=0.
    for a,b in zip(rows,rows[1:]):
        t0,t1=seconds(a),seconds(b)
        if t0 is not None and t1 is not None and t1>=t0:
            busy+=t1-t0;wall+=b["seconds"]-a["seconds"]
    return rounded(busy/wall,3) if wall else None

def summarize(label):
    folder=EVIDENCE/label
    b=json.loads((folder/"browser.json").read_text())
    gamefile=folder/"game.json"
    g=json.loads(gamefile.read_text()) if gamefile.is_file() else {}
    processes=json.loads((folder/"processes.json").read_text())
    setup=folder/"precondition.json"
    pre=json.loads(setup.read_text()) if setup.is_file() else []
    end=processes[-1]["seconds"]
    minute=[r for r in processes if r["seconds"]<=60.]
    last=[r for r in processes if r["seconds"]>=max(60.,end-300.)]
    stage="stage/roof" if "stage/roof" in g.get("states",{}) else "stage/hunt"
    stats=g.get("states",{}).get(stage,{}) or g.get("frame_intervals",{})
    allframes=g.get("frame_intervals",{})
    first=g.get("first_minute",{})
    samples=g.get("samples",[])
    old="settings" in g and "frame_intervals" in g
    if old and g.get("wall_seconds",0)<71:first=allframes
    spikes=g.get("spikes_over_50ms",[])
    values=[r for r in samples if isinstance(r,list) and r[1]==stage]
    legacy_play=[r for r in samples if isinstance(r,dict) and r.get("ui")=="play"]
    draws=[r["draw_calls"] for r in legacy_play if "draw_calls" in r] if old else [r[5] for r in values if len(r)>5]
    primitives=[r["visible_primitives"] for r in legacy_play if "visible_primitives" in r] if old else [r[6] for r in values if len(r)>6]
    first_spikes=first.get("over_50_ms")
    if old and (len(spikes)<1000 or spikes[-1].get("wall_seconds",0)>60):
        first_spikes=sum(r.get("wall_seconds",0)<=60 for r in spikes)
    if old and not first.get("max_ms") and first_spikes:
        first=dict(first,max_ms=max(r["frame_ms"] for r in spikes if r.get("wall_seconds",0)<=60))
    segments=list(g.get("states",{}).values())
    total_frames=sum(s.get("frames",0) for s in segments) if segments else allframes.get("samples")
    total_slow=sum(s.get("over_50_ms",0) for s in segments) if segments else (len(spikes) if old else None)
    worst=max((s.get("max_ms",0.) for s in segments),default=allframes.get("max_ms"))
    mi=lambda when:min(processes,key=lambda r:abs(r["seconds"]-when))
    return {"run":label,"gpu_pack":b.get("pack_sha256","unrecorded")[:12],"requested_quality":g.get("quality","legacy" if old else "title"),
            "target_fps":g.get("fps_cap",g.get("settings",{}).get("fps_cap")),"observed_seconds":rounded(end,1),
            "engine_title_s":rounded(b.get("launch_to_title_seconds")),"first_presented_s":rounded(b.get("launch_to_first_presented_seconds")),
            "first60_p50_ms":rounded(first.get("p50_ms")),"first60_p95_ms":rounded(first.get("p95_ms")),"first60_worst_ms":rounded(first.get("max_ms")),
            "first60_over50":first_spikes,"stage":stage if not old and stats else ("legacy route" if old else "idle title"),
            "all_scene_frames":total_frames,"all_scene_over50":total_slow,"all_scene_worst_ms":rounded(worst),
            "stage_frames":stats.get("frames",stats.get("samples")),"stage_p50_ms":rounded(stats.get("p50_ms")),"stage_p95_ms":rounded(stats.get("p95_ms")),
            "stage_p99_ms":rounded(stats.get("p99_ms")),"stage_max_ms":rounded(stats.get("max_ms")),
            "stage_over50":stats.get("over_50_ms",len(spikes) if old else None),
            "legacy_stutter_list_capped":old and len(spikes)>=1000,
            "draw_calls_median":rounded(np.median(draws),0) if draws else None,
            "visible_primitives_median":rounded(np.median(primitives),0) if primitives else None,
            "cycles":g.get("completed_runs"),"browser_cpu_cores":cpu_equivalents(processes),
            "renderer_cpu_cores":cpu_equivalents(processes,"renderer"),"gpu_process_cpu_cores":cpu_equivalents(processes,"GPU"),
            "first60_browser_cpu_cores":cpu_equivalents(minute),"system_cpu_percent":metric(processes,"system_cpu_percent"),
            "3d_scale_min":rounded(min(r[4] for r in values)) if values else None,
            "start_zone_c":rounded(pre[-1].get("zone_celsius")) if pre else None,
            "zone_at30_c":metric([mi(30)],"zone_celsius"),"zone_at60_c":metric([mi(60)],"zone_celsius"),
            "first60_mean_zone_c":metric(minute,"zone_celsius"),"first60_peak_mib":rounded(max(r["working_set_bytes"] for r in minute)/1048576.,1) if minute else None,
            "zone_mean_c":metric(processes,"zone_celsius"),"zone_peak_c":metric(processes,"zone_celsius",max),"last5_mean_zone_c":metric(last,"zone_celsius"),
            "first60_package_w":metric(minute,"package_watts"),"package_w":metric(processes,"package_watts"),"last5_package_w":metric(last,"package_watts"),
            "graphics_w":metric(processes,"graphics_watts"),"cpu_cores_w":metric(processes,"cores_watts"),
            "peak_browser_mib":rounded(b.get("peak_browser_working_set_mib"),1),"end_browser_mib":rounded(processes[-1]["working_set_bytes"]/1048576,1),
            "route_passed":g.get("passed",'"ok":true' in b.get("result","")),"browser_errors":len(b.get("errors",[]))}

def main():
    parser=argparse.ArgumentParser()
    parser.add_argument("runs",nargs="+");parser.add_argument("--csv",type=Path)
    args=parser.parse_args()
    rows=[summarize(v) for v in args.runs]
    if args.csv:
        args.csv.parent.mkdir(parents=True,exist_ok=True)
        with args.csv.open("w",newline="",encoding="utf-8") as stream:
            table=csv.DictWriter(stream,fieldnames=rows[0]);table.writeheader();table.writerows(rows)
    print(json.dumps(rows,indent=2))

if __name__=="__main__":main()