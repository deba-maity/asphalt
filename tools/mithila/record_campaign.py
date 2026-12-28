"""Build indexed offline speech packs using the existing Kokoro authoring environment."""
import argparse
import hashlib
import os
import json
from pathlib import Path
import re
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import author_ramayana_dialogue as takes
from author_ramayana_dialogue import np, ort, sf

OUT = takes.ROOT / "ramayana/voices"
WORK = takes.ROOT / "tools/cache/campaign-speech"
DUB = Path(__file__).with_name("hindi.json")
FIELD = Path(__file__).with_name("field_lines.json")
EVENTS = Path(__file__).with_name("event_lines.json")
WOMEN = set("Sita Malini Shurpanakha Trijata Anasuya Mandodari Shabari Tara Mother Kausalya Kaikeyi Dipika Mala Manthara Swayamprabha Surasa Narrator".split())
ROLES = {
    "Kumbhakarna": ("am_santa", "am_onyx", .53, .85),
    "Indrajit": ("bm_lewis", "am_onyx", .53, .98),
    "Vibhishana": ("bm_daniel", "am_michael", .47, .97),
    "Sugriva": ("bm_george", "hm_psi", .51, 1.),
    "Vali": ("am_onyx", "bm_george", .34, .96),
    "Jambavan": ("am_santa", "bm_george", .3, .9),
}
takes.NAMES.update({"Kumbhakarna": "kʊmbəˈkɑːɹnə", "Vibhishana": "vɪˈbiːʃənə",
                    "Hanuman": "hʌnʊˈmɑːn", "Sugriva": "sʊˈɡɹiːvə", "Indrajit": "ˈɪndɹədʒɪt",
                    "Jambavan": "ˈdʒɑːmbəvən", "Vali": "ˈvɑːliː", "Sampati": "sʌmˈpɑːtɪ"})
takes.NAME_CASE = {k.casefold(): v for k, v in takes.NAMES.items()}
takes.PATTERN = re.compile(r"\b(" + "|".join(sorted(takes.NAMES, key=len, reverse=True)) + r")\b", re.I)


def script():
    lines = {f"{scene}-{i}": (who, text) for scene, i, who, text in takes.parse()
             if scene in ("road", "thunder", "wedding", "janaka")}
    for name in ("procession", "kosala", "dandaka", "borrowed"):
        for rows in json.loads((OUT / (name + ".json")).read_text(encoding="utf8")).values():
            for who, text, key, *_ in rows:
                assert key not in lines
                lines[key] = (who, text)
    return lines


def role(who, language):
    if who == "Sumitra":
        who = "Kausalya"
    if who == "Ahalya":
        who = "Mother"
    index = sum(map(ord, who))
    female = who in WOMEN or who == "Guardian of Lanka"
    choices = ("bf_lily", "af_kore", "bf_emma", "bf_alice") if female else (
        "bm_fable", "am_michael", "bm_lewis", "bm_george", "bm_daniel")
    a, b, ratio, speed = {**takes.CAST, **ROLES}.get(who, (
        choices[index % len(choices)], ("hf_beta" if female else "hm_psi"), .28 + (index % 4) * .08, .94 + (index % 5) * .02))
    if language == "hi":
        h = ("hf_alpha", "hf_beta") if female else ("hm_psi", "hm_omega")
        return h[index % 2], a, .19 + .06 * (index % 4), speed
    return a, b, ratio, speed


def group(key):
    if key.startswith("home-"):
        return "borrowed-home"
    if key.startswith("forest-"):
        return "dandaka-field"
    if key.startswith("combat-"):
        return "borrowed-field"
    if key.startswith("field-"):
        return "road-field"
    if key.startswith("kosala-"):
        return "kosala"
    if key.startswith("dandaka-"):
        return "dandaka"
    if key.startswith(("road-", "wedding-", "janaka-", "thunder-", "promise")):
        return "road"
    return "borrowed"


def publish(lang, cache, lines):
    """Seekable Ogg banks. Streamed builds mount these with their own chapters."""
    for name in sorted(set(map(group, lines))):
        keys = [k for k in lines if group(k) == name]
        if not keys:
            continue
        stem = OUT / f"{name}-{lang}"
        temp = cache / (stem.name + ".voice")
        index = {}
        with temp.open("wb") as pack:
            for key in keys:
                take = cache / (key + ".ogg")
                item = json.loads((cache / (key + ".json")).read_text())
                item.pop("hash")
                if name.endswith(("-field", "-home")):
                    source = FIELD if name == "road-field" else EVENTS
                    item["caption"] = json.loads(source.read_text(encoding="utf8"))[key][1]
                index[key] = dict(item, key=lang+"-"+key, offset=pack.tell(),
                                  length=take.stat().st_size, bank=lang, volume=name)
                pack.write(take.read_bytes())
        temp.replace(stem.with_suffix(".voice"))
        stem.with_suffix(".json").write_text(json.dumps(index, separators=(",", ":")) + "\n", encoding="utf8")
        print(stem.name, len(index), "lines recorded", sum(row["seconds"] for row in index.values()), "seconds")


def record(lang, cache, field=False, events=False):
    if field or events:
        rows = json.loads((EVENTS if events else FIELD).read_text(encoding="utf8"))
        lines = {k: (who, hi if lang == "hi" else en) for k, (who, en, hi) in rows.items()}
    else:
        lines = script()
        if lang == "en":
            lines = {k: v for k, v in lines.items() if not (OUT / (k + ".ogg")).exists()}
        else:
            translations = json.loads(DUB.read_text(encoding="utf8"))
            lines = {k: (who, translations[k]) for k, (who, _) in lines.items()}
    opts = ort.SessionOptions()
    opts.intra_op_num_threads = 2
    opts.inter_op_num_threads = 1
    opts.add_session_config_entry("session.intra_op.allow_spinning", "0")
    model = os.environ.get("RAMAYANA_VOICE_MODEL", str(takes.CACHE / "kokoro-v1.0.int8.onnx"))
    session = ort.InferenceSession(model, sess_options=opts,
                                   providers=["CPUExecutionProvider"])
    engine = takes.Kokoro.from_session(session, str(takes.CACHE / "voices-v1.0.bin"))
    cache.mkdir(exist_ok=True, parents=True)
    for i, (key, (who, text)) in enumerate(lines.items()):
        voice = "Rama" if events and who in {"Maricha, in Rama’s voice", "A voice in the trees", "A voice beyond the grove", "From the trees"} else who
        a, b, ratio, speed = role(voice, lang)
        sig = hashlib.sha256(repr((a, b, ratio, speed, lang, text, 1)).encode()).hexdigest()
        info, take = cache / (key + ".json"), cache / (key + ".ogg")
        item = json.loads(info.read_text()) if info.exists() else {}
        if item.get("hash") != sig or not take.exists():
            style = engine.get_voice_style(a) * (1 - ratio) + engine.get_voice_style(b) * ratio
            sounds = takes.phonemes(engine, text) if lang == "en" else engine.tokenizer.phonemize(
                text.replace("।", "."), lang="hi")
            if not sounds.strip():
                raise ValueError((key, text))
            samples, sr, timing = engine.create_timed(sounds, style, speed=speed, is_phonemes=True, trim=True)
            x = takes.process_audio(samples, sr, False)
            assert len(x) > sr * .15 and np.isfinite(x).all() and timing, (key, text)
            sf.write(str(take), x, sr, format="OGG", subtype="VORBIS")
            frames = np.pad(x, (0, (-len(x)) % (sr // 24))).reshape(-1, sr // 24)
            levels = np.sqrt((frames * frames).mean(axis=1))
            item = dict(speaker=who, seconds=round(len(x) / sr, 3), hash=sig,
                        mouth=(np.clip((levels - .013) * 5.7, 0, 1) * 255).astype(int).tolist(),
                        shapes=takes.mouth_shapes(timing))
            partial = info.with_suffix(".tmp")
            partial.write_text(json.dumps(item))
            partial.replace(info)
        if i % 20 == 0:
            print(i, len(lines), key, item["seconds"], flush=True)
    publish(lang, cache, lines)


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("language", choices=["en", "hi"])
    source = parser.add_mutually_exclusive_group()
    source.add_argument("--field", action="store_true", help="Record the Chapter I action lines")
    source.add_argument("--events", action="store_true", help="Record conditional and homecoming scenes")
    args = parser.parse_args()
    prefix = "field-" if args.field else "events-" if args.events else ""
    record(args.language, WORK / (prefix + args.language), args.field, args.events)
