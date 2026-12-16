"""Record the river, market, garden and procession scenes with the local voice library."""
from pathlib import Path
import sys
import json
HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parents[1]))
import author_ramayana_dialogue as takes

def script():
    scenes = {}
    for line in (HERE/"lines.txt").read_text(encoding="utf8").splitlines():
        if not line or line.startswith("#"):
            continue
        if line.startswith("["):
            place = line[1:-1]
            assert place not in scenes
            scenes[place] = []
        else:
            name, text = line.split("|")
            scenes[place].append([name, text])
    return scenes

def record():
    scenes = script()
    takes.CAST.update({"Malini":("bf_alice","hf_beta",.28,1.02), "Ketu":("bm_fable","hm_psi",.24,1.06)})
    takes.parse = lambda: (("promise"+scene,i,who,words) for scene,lines in scenes.items() for i,(who,words) in enumerate(lines))
    takes.main()
    records=json.loads((takes.OUT/"performances.json").read_text())
    for scene, lines in scenes.items():
        for i,row in enumerate(lines):
            key = f"promise{scene}-{i}"
            row.extend([key,records[key]["seconds"]])
    (takes.OUT/"procession.json").write_text(json.dumps(scenes,indent=2)+"\n",encoding="utf-8")
    print("All takes", sum(len(v) for v in scenes.values()),sum(row[3] for lines in scenes.values() for row in lines))

if __name__=="__main__":
    record()
