"""Create a windowless-test Web export from the unmodified Ashen Vow gameplay.
The only source instrumentation forwards the existing benchmark JSON to the local harness.
"""
from pathlib import Path
import os
import shutil
import subprocess
import tempfile

ROOT=Path(__file__).resolve().parents[1]
ENGINE=ROOT/"tools/engine/Godot_v4.7.2-stable_win64_console.exe"

def main():
    output=ROOT/"exports/ramayana-evidence/original-web"
    output.mkdir(parents=True,exist_ok=True)
    with tempfile.TemporaryDirectory(prefix="ramayana-source-",dir=ROOT/"tools/cache") as tmp:
        project=Path(tmp)/"game"
        shutil.copytree(ROOT/"game",project,ignore=shutil.ignore_patterns(".godot","android"))
        (project/".godot").mkdir()
        shutil.copytree(ROOT/"game/.godot/imported",project/".godot/imported")
        cfg=project/"export_presets.cfg"
        cfg.write_text(cfg.read_text(encoding="utf-8").replace('exclude_filter="tests/*,','exclude_filter="'),encoding="utf-8")
        p=project/"scripts/benchmark_recorder.gd"
        s=p.read_text(encoding="utf-8")
        anchor='print("BENCHMARK_REPORT "'
        s=s.replace(anchor,'if OS.has_feature("web"):\n\t\tJavaScriptBridge.eval("window.ramayanaReport && window.ramayanaReport("+JSON.stringify(report)+")",true)\n\t'+anchor)
        p.write_text(s,encoding="utf-8")
        args=[str(ENGINE),"--headless","--audio-driver","Dummy","--path",str(project)]
        for name,flags in [("import",["--editor","--import","--quit"]),("export",["--export-release","Web",str(output/"index.html")])]:
            with (output/(name+".log")).open("w",encoding="utf-8") as log:
                run=subprocess.run(args+flags,stdout=log,stderr=subprocess.STDOUT,creationflags=subprocess.CREATE_NO_WINDOW)
            if run.returncode: raise SystemExit("Windowless Godot "+name+" failed")
            if "SCRIPT ERROR:" in (output/(name+".log")).read_text(encoding="utf-8",errors="replace"): raise SystemExit("Godot script import failed")
    print("Original route and recorder exported for offscreen comparison.")

if __name__=="__main__": main()
