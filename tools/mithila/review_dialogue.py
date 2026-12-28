"""Build a single offline listening sheet from the exact Ogg data shipped with the campaign."""
import argparse
import base64
import hashlib
import json
from pathlib import Path

from record_campaign import DUB, EVENTS, OUT, group, script


# Three consecutive lines or a short selection from the same exchange.
SCENES = (
    ("I", "Beside the fire", "wedding-1 wedding-2 wedding-3"),
    ("II", "Fourteen years", "kosala-word-2 kosala-word-3 kosala-word-4"),
    ("III", "The shadow", "dandaka-wing-0 dandaka-wing-1 dandaka-wing-2"),
    ("IV", "Ravana’s name", "iv-tenfaces-0 iv-tenfaces-1 iv-tenfaces-2"),
    ("V", "The anklet", "v-bundle-1 v-anklet-0 v-anklet-1"),
    ("VI", "A brother’s name", "vi-vi_brother-2 vi-vi_brother-3 vi-vi_brother-4"),
    ("VII", "The jewel", "vii-vii_jewel-0 vii-vii_jewel-1 vii-vii_jewel-2"),
    ("VIII", "A promise of shelter", "viii-viii_shelter-1 viii-viii_shelter-2 viii-viii_shelter-3"),
    ("IX", "A king asks for help", "giant-brother-0 giant-brother-1 giant-truth-0"),
    ("X", "News of Rama", "home-9ffb3c4021bb home-1b1acf3a294d home-a881dae1e064"),
)


def load(path):
    return json.loads(path.read_text(encoding="utf8"))


def make_sheet():
    dialogue = script()
    hindi = load(DUB)
    for key, (who, en, hi) in load(EVENTS).items():
        dialogue[key] = who, en
        hindi[key] = hi
    legacy = {**load(OUT / "performances.json"), **load(OUT / "dandaka-acting.json")}
    indexes = {}

    def recording(key, who, lang):
        if lang == "en" and (OUT / (key + ".ogg")).is_file():
            meta = legacy[key]
            raw = (OUT / (key + ".ogg")).read_bytes()
        else:
            path = OUT / (group(key) + "-" + lang)
            if path not in indexes:
                indexes[path] = load(path.with_suffix(".json"))
            meta = indexes[path][key]
            with path.with_suffix(".voice").open("rb") as bank:
                bank.seek(meta["offset"])
                raw = bank.read(meta["length"])
            if len(raw) != meta["length"] or meta["bank"] != lang:
                raise ValueError(f"Incomplete {lang} take {key}")
        if meta["speaker"] != who or not raw.startswith(b"OggS"):
            raise ValueError(f"Invalid {lang} take {key}")
        return {
            "seconds": meta["seconds"],
            "hash": hashlib.sha256(raw).hexdigest(),
            "data": base64.b64encode(raw).decode("ascii"),
        }

    scenes = []
    for num, title, keys in SCENES:
        lines = []
        for key in keys.split():
            who, en = dialogue[key]
            takes = {lang: recording(key, who, lang) for lang in ("en", "hi")}
            lines.append(dict(key=key, who=who, en=en, hi=hindi[key], takes=takes))
        scenes.append(dict(num=num, title=title, lines=lines))
    return scenes


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path, help="Local .html file")
    dest = parser.parse_args().output
    if dest.suffix.lower() != ".html" or dest.resolve() == Path(__file__).with_suffix(".html").resolve():
        parser.error("Use a separate .html file for the listening sheet.")
    scenes = make_sheet()
    html = Path(__file__).with_suffix(".html").read_text(encoding="utf8")
    packed = json.dumps(scenes, ensure_ascii=False, separators=(",", ":")).replace("<", "\\u003c")
    dest.parent.mkdir(parents=True, exist_ok=True)
    dest.write_text(html.replace("__SCENES__", packed), encoding="utf8", newline="\n")
    print(dest, len(scenes), "chapters", sum(2 * len(s["lines"]) for s in scenes), "recordings")
