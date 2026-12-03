"""Sample process memory, CPU time and window readiness alongside Godot frame telemetry."""
import argparse
import ctypes
from ctypes import wintypes
import json
import os
from pathlib import Path
import subprocess
import time

import psutil

def window_for(pid):
    windows = []
    api = ctypes.windll.user32
    callback_type = ctypes.WINFUNCTYPE(wintypes.BOOL, wintypes.HWND, wintypes.LPARAM)
    def visit(hwnd, _):
        owner = wintypes.DWORD()
        api.GetWindowThreadProcessId(hwnd, ctypes.byref(owner))
        if owner.value == pid and api.IsWindowVisible(hwnd):
            windows.append(hwnd)
        return True
    api.EnumWindows(callback_type(visit), 0)
    return bool(windows)

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("executable", type=Path)
    parser.add_argument("output", type=Path)
    parser.add_argument("arguments", nargs=argparse.REMAINDER)
    args = parser.parse_args()
    args.output.mkdir(exist_ok=False, parents=True)
    log_path = (args.output / "engine.log").resolve()
    cmd = [str(args.executable.resolve()), "--headless", "--audio-driver", "Dummy", "--log-file", str(log_path), "--", *args.arguments]
    battery = psutil.sensors_battery()
    start = time.perf_counter()
    child = subprocess.Popen(cmd, creationflags=subprocess.CREATE_NO_WINDOW)
    proc = psutil.Process(child.pid)
    rows, window = [], None
    while child.poll() is None:
        elapsed = time.perf_counter() - start
        if window is None and window_for(child.pid):
            window = elapsed
        try:
            memory = proc.memory_info()
            cpu = proc.cpu_times()
            rows.append([round(elapsed, 3), memory.rss, memory.peak_wset, round(cpu.user + cpu.system, 3)])
        except (psutil.NoSuchProcess, psutil.AccessDenied):
            break
        time.sleep(.025 if window is None and elapsed < 5 else 1)
    child.wait()
    report = {"command":cmd, "exit":child.returncode, "wall_seconds":time.perf_counter()-start,
              "visible_window_observed_at_seconds":window, "plugged_in":battery.power_plugged if battery else None,
              "peak_working_set_mib":round(max((row[2] for row in rows),default=0)/1048576, 2),
              "fields":["wall_seconds","working_set_bytes","peak_working_set_bytes","process_cpu_seconds"],
              "samples":rows}
    (args.output/"process.json").write_text(json.dumps(report, indent=1))
    print(json.dumps({k:v for k,v in report.items() if k not in ("command","samples","fields")}))
    raise SystemExit(child.returncode)

if __name__ == "__main__":
    main()
