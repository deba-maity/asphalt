"""Verify Dandaka's dialogue, lip cues and actual Ogg streams with soundfile.

Use the voice author's Python environment. The default checks the deliverable.
--pending checks the resumable recording cache and reports unfinished takes.
"""
import argparse
import json
import math
from pathlib import Path

import numpy as np
import soundfile as sf

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
VOICE = ROOT / "ramayana" / "voices"
CACHE = ROOT / "tools/cache/dandaka/recordings/dandaka"


def script():
    scenes = {}
    for text in (HERE / "dandaka.txt").read_text(encoding="utf8").splitlines():
        if not text or text.startswith("#"):
            continue
        if text.startswith("["):
            section = text[1:-1]
            if section in scenes:
                raise ValueError("duplicate scene " + section)
            scenes[section] = []
            continue
        who, caption, beat = text.split("|")
        key = f"dandaka-{section}-{len(scenes[section])}"
        scenes[section].append((who, caption, key, beat))
    return scenes


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--pending", action="store_true")
    args = parser.parse_args()
    out = CACHE if args.pending else VOICE
    cue_file = out / ("performances.json" if args.pending else "dandaka-acting.json")
    cues = json.loads(cue_file.read_text(encoding="utf8"))
    dialogue = json.loads((VOICE / "dandaka.json").read_text(encoding="utf8"))
    scenes = script()
    if dialogue.keys() != scenes.keys():
        raise ValueError("script and dialogue contain different scenes")
    durations, peaks, missing, errors = [], [], [], []
    seen = set()
    for name, lines in scenes.items():
        if len(lines) != len(dialogue[name]):
            errors.append(name+" has different scripted and recorded line counts")
            continue
        for i, (who, text, key, beat) in enumerate(lines):
            speaker, caption, clip, seconds, gesture = dialogue[name][i]
            if (speaker, caption, gesture) != (who, text, beat):
                errors.append(key + " script mismatch")
            if key in seen:
                errors.append(key + " duplicate ID")
            seen.add(key)
            path = out / (key + ".ogg")
            if key not in cues or not path.exists():
                missing.append(key)
                continue
            data = cues[key]
            if data["speaker"] != who:
                errors.append(key + " actor mismatch")
            if not args.pending and (clip != key or data["seconds"] != seconds):
                errors.append(key + " cue mismatch")
            samples, rate = sf.read(path, dtype="float32")
            duration = len(samples)/rate
            if samples.ndim != 1 or not np.isfinite(samples).all():
                errors.append(key + " malformed audio")
                continue
            peak = float(np.max(np.abs(samples)))
            rms = float(np.sqrt(np.mean(np.square(samples))))
            if peak < .015 or rms < .001 or duration < .3:
                errors.append(f"{key} quiet or truncated {duration:.2f}s RMS {rms:.4f}")
            if abs(duration-data["seconds"]) > .002:
                errors.append(f"{key} Ogg and caption times differ")
            if abs(len(data["mouth"])-math.ceil(duration*24)) > 1 or not max(data["mouth"], default=0):
                errors.append(key + " missing or mistimed lip envelope")
            if not data.get("shapes"):
                errors.append(key + " missing phoneme shapes")
            durations.append(duration)
            peaks.append(peak)
    if not args.pending and set(cues) != seen:
        errors.append("acting cue IDs differ from script")
    print(f"{len(scenes)} scenes, {len(durations)}/{len(seen)} takes decoded, {sum(durations):.2f}s dialogue")
    print(f"{len(missing)} unfinished, {len(errors)} errors, peak {max(peaks, default=0.):.3f}")
    if missing:
        print("First missing", missing[0])
    for message in errors[:20]:
        print(message)
    if errors or (missing and not args.pending):
        raise SystemExit(1)


if __name__ == "__main__":
    main()
