"""Record the forest script in isolation. Only copy completed chapter takes."""
import json
import re
import shutil
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parents[1]))
import author_ramayana_dialogue as audio


def record(book, roles, names):
    scenes = {}
    for line in (HERE / (book + ".txt")).read_text(encoding="utf8").splitlines():
        if not line or line.startswith("#"):
            continue
        if line.startswith("["):
            scene = line[1:-1]
            assert scene not in scenes, scene
            scenes[scene] = []
        else:
            who, words, beat = line.split("|")
            assert len(words) <= 147 and who in {**audio.CAST, **roles}, line
            scenes[scene].append([who, words, f"{book}-{scene}-{len(scenes[scene])}", 0, beat])
    audio.CAST.update(roles)
    audio.NAMES.update(names)
    audio.NAME_CASE = {k.casefold(): v for k, v in audio.NAMES.items()}
    audio.PATTERN = re.compile(r"\b("+"|".join(sorted(audio.NAMES, key=len, reverse=True))+r")\b", re.I)
    audio.parse = lambda: ((book + "-" + scene, i, line[0], line[1])
                           for scene, rows in scenes.items() for i, line in enumerate(rows))
    out = audio.ROOT / "ramayana/voices"
    audio.OUT = audio.ROOT / "tools/cache/dandaka/recordings" / book
    # Cache new scenes while the previous route remains playable. Once
    # its objectives are ready, publish the complete book in a second run.
    isolated = "--cache-only" in sys.argv
    if isolated:
        sys.argv.remove("--cache-only")
    audio.main()
    if isolated:
        return
    takes = json.loads((audio.OUT / "performances.json").read_text())
    cues = {}
    for rows in scenes.values():
        for row in rows:
            key = row[2]
            cues[key] = takes[key]
            row[3] = takes[key]["seconds"]
            src = audio.OUT / (key + ".ogg")
            dst = out / (key + ".ogg")
            if not dst.is_file() or src.read_bytes() != dst.read_bytes():
                shutil.copyfile(src, dst)
    (out / (book + ".json")).write_text(json.dumps(scenes, indent=1)+"\n", encoding="utf8")
    (out / (book + "-acting.json")).write_text(json.dumps(cues, separators=(",", ":"))+"\n", encoding="utf8")
    print(len(scenes), "scenes,", len(cues), "lines,", sum(x["seconds"] for x in cues.values()), "seconds")


if __name__ == "__main__":
    record("dandaka", {
        "Atri": ("bm_george", "hm_omega", .55, .88),
        "Anasuya": ("bf_lily", "hf_alpha", .58, .94),
        "Viradha": ("am_onyx", "am_santa", .44, .9),
        "Tumburu": ("bm_fable", "hm_psi", .22, .93),
        "Sharabhanga": ("bm_george", "am_onyx", .63, .97),
        "Sutikshna": ("am_santa", "hm_omega", .48, .96),
        "Mala": ("bf_alice", "hf_beta", .27, 1.02),
        "Venu": ("bm_lewis", "hm_psi", .51, 1.),
        "Agastya": ("bm_george", "hm_psi", .33, .93),
        "Dushana": ("am_michael", "am_onyx", .7, 1.04),
        "Trishira": ("am_onyx", "bm_george", .27, 1.03),
        "Khara": ("am_onyx", "hm_psi", .32, .93),
    }, {
        "Atri": "ˈʌtriː", "Anasuya": "ənəˈsuːjə", "Viradha": "vɪˈrɑːdə",
        "Tumburu": "ˈtʊmbʊruː", "Sharabhanga": "ʃʌrəˈbʌŋɡə",
        "Sutikshna": "sʊˈtiːkʃnə", "Dandaka": "ˈdʌndəkə",
        "Agastya": "əˈɡʌstjə", "Shurpanakha": "ʃuːrpəˈnʌkə",
        "Janasthana": "dʒənəˈstɑːnə", "Dushana": "ˈduːʃənə",
        "Trishira": "trɪˈʃɪrə", "Chitrakuta": "tʃɪtrəˈkuːtə",
        "Mala": "ˈmɑːlə", "Venu": "ˈveːnuː", "Sampati": "sʌmˈpɑːtiː",
        "Vishnu": "ˈvɪʃnuː", "Gandharva": "ɡʌnˈdʌrvə", "Indra": "ˈɪndrə",
    })
