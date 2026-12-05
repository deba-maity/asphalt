"""Summarize completed windowless Chapter I runs from a single exported build."""
import argparse
import json
from pathlib import Path
import statistics

ROOT = Path(__file__).resolve().parents[2]
SCENES = ("story/road", "story/janaka", "stage/lift", "story/thunder", "story/wedding")


def read(path):
    return json.loads(path.read_text(encoding="utf-8-sig"))


def road_replays(samples):
    """Read engine counts eight seconds into the road on each completed visit."""
    readings = []
    first = None
    recorded = False
    for seconds, state, nodes, resources, *_ in samples:
        if state != "story/road":
            first = None
            recorded = False
            continue
        if first is None:
            first = seconds
        if not recorded and seconds - first >= 8:
            readings.append({"visit": len(readings) + 1, "nodes": nodes, "resources": resources})
            recorded = True
    return readings


def thermal_windows(samples):
    """Five-minute thermal intervals from launching the headless shell."""
    intervals = {}
    for row in samples:
        sensor = row.get("platform", {})
        temperature = sensor.get("zone_celsius")
        if temperature is None:
            continue
        key = int(row["seconds"] // 300)
        intervals.setdefault(key, []).append(temperature)
    return [{"from_minute": index * 5, "samples": len(values),
             "median_acpi_zone_c": round(statistics.median(values), 1),
             "peak_acpi_zone_c": round(max(values), 1)}
            for index, values in sorted(intervals.items())]


def verify_completion(folder, game, browser, include_exit_errors):
    result = browser["result"]
    prefix = "RAMAYANA_RESULT "
    if not game["passed"] or not game["completed_runs"] or not result.startswith(prefix):
        raise ValueError(f"Incomplete measurement in {folder.name}")
    reported = json.loads(result[len(prefix):])
    if not reported.get("ok") or reported.get("issues") or reported.get("cycles") != game["completed_runs"]:
        raise ValueError(f"Inconsistent game completion in {folder.name}")
    errors = browser["errors"]
    if not errors:
        return []
    allocator = "ERROR: Pages in use exist at exit in PagedAllocator: N16WorkerThreadPool5GroupE"
    if include_exit_errors and errors == [allocator]:
        lines = (folder / "browser.log").read_text(encoding="utf-8-sig").splitlines()
        if lines.count(result) == 1 and lines.count(allocator) == 1 and lines.index(allocator) > lines.index(result):
            return errors
    raise ValueError(f"Errors in {folder.name}: {errors}")


def summarize(folder, include_exit_errors=False):
    game, browser, samples = (read(folder / name) for name in ("game.json", "browser.json", "processes.json"))
    exit_errors = verify_completion(folder, game, browser, include_exit_errors)
    scenes = {}
    frames = milliseconds = 0
    for name in SCENES:
        state = game["states"][name]
        count = state["frames"]
        frames += count
        milliseconds += state["mean_ms"] * count
        scenes[name] = {"frames": count, "avg_fps": round(1000 / state["mean_ms"], 2),
                        "p95_ms": round(state["p95_ms"], 2), "p99_ms": round(state["p99_ms"], 2),
                        "longest_ms": round(state["max_ms"], 2), "over_100_ms": state["over_100_ms"]}
    temperatures = [r["platform"]["zone_celsius"] for r in samples if "zone_celsius" in r.get("platform", {})]
    after_start = [r["platform"]["zone_celsius"] for r in samples if r["seconds"] >= 30 and "zone_celsius" in r.get("platform", {})]
    power = [r["platform"]["package_watts"] for r in samples if "package_watts" in r.get("platform", {})]
    scene_pixels = game.get("painted_surface_samples", [])
    road_prepare = game["states"]["preparing/road"]
    return {"label": folder.name, "pack_sha256": browser["pack_sha256"], "adapter": browser["adapter"],
            "preset": game["quality"], "cap": game["fps_cap"], "seconds": round(game["seconds"], 2),
            "complete_chapters": game["completed_runs"], "active_frames": frames,
            "whole_run_passed": not exit_errors, "post_completion_errors": exit_errors,
            "avg_fps": round(1000 * frames / milliseconds, 2), "scenes": scenes,
            "highest_scene_p95_ms": max(s["p95_ms"] for s in scenes.values()),
            "active_frames_over_100ms": sum(s["over_100_ms"] for s in scenes.values()),
            "longest_active_ms": max(s["longest_ms"] for s in scenes.values()),
            "largest_road_preparation_interval_ms": round(road_prepare["max_ms"], 1),
            "last_opening_preparation_ms": round(game["opening_cast_preparation_ms"], 1),
            "opening_title_seconds": round(browser["launch_to_title_seconds"], 2),
            "render_pixels_seen": sorted({(r[2], r[3]) for r in scene_pixels}),
            "peak_browser_working_set_mib": round(browser["peak_browser_working_set_mib"], 1),
            "median_acpi_zone_c": round(statistics.median(temperatures), 1) if temperatures else None,
            "peak_acpi_zone_c": round(max(temperatures), 1) if temperatures else None,
            "peak_acpi_zone_after_30s_c": round(max(after_start), 1) if after_start else None,
            "thermal_windows": thermal_windows(samples) if game["seconds"] >= 300 else [],
            "median_package_w": round(statistics.median(power), 1) if power else None,
            "road_replay_counts": road_replays(game["samples"]), "contact": game["bow_contact"]}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("labels", nargs="+", help="Run folders under exports/ramayana-evidence")
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--include-completed-with-exit-errors", action="store_true",
                        help="Include finished gameplay followed by the recorded Godot exit error and flag the failed exit.")
    args = parser.parse_args()
    folders = [ROOT / "exports/ramayana-evidence" / label for label in args.labels]
    profiles = [summarize(folder, args.include_completed_with_exit_errors) for folder in folders]
    for profile in profiles:
        if profile["post_completion_errors"]:
            print(f"{profile['label']}: gameplay completed, whole-run validation failed at exit.")
    if len({p["pack_sha256"] for p in profiles}) != 1:
        raise ValueError("The measurements use different exported builds")
    report = {"renderer": "Godot Compatibility, dedicated windowless Chromium shell",
              "output_pixels": [1920, 1080], "profiles": profiles,
              "cold_compilation": read(folders[0] / "browser.json").get("wasm_compiler_threads", "browser default"),
              "method": "Mean active FPS divides total frames by elapsed active time across the five playable or spoken scenes. Preparation, menus and title time are separate.",
              "telemetry": "The Windows ACPI thermal zone and package power include the whole machine. GPU die temperature is unavailable."}
    args.output.write_text(json.dumps(report, indent=2) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
