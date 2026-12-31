"""Reassemble the real loopback stream and prepare a clean Godot mount test."""
from pathlib import Path
import gzip
import hashlib
import json
import re
import sys

from delivery import parse
import speech


def verify(source: Path, out: Path, partial=False):
    page = (source / "index.html").read_text(encoding="utf-8")
    graph = json.loads(re.search(r"const assets = (.*?);\n", page)[1])
    out.mkdir(exist_ok=True, parents=True)
    project = out / "empty"
    project.mkdir(exist_ok=True)
    (project / "project.godot").write_text('config_version=5\n[application]\nconfig/name="Stream QA"\n')
    assert not (project / "voices").exists()
    names, volumes = set(), {}
    fragments, expected_clips, sections = {}, {}, []
    procession, hindi = set(), set()
    for tag, info in graph.items():
        if tag == "engine" or info.get("programs") or info.get("sceneSize"):
            continue
        pieces = []
        for chunk in info["chunks"]:
            path = (source / chunk["file"]).resolve()
            assert source.resolve() in path.parents
            payload = path.read_bytes()
            assert len(payload) == chunk["length"] and hashlib.sha256(payload).hexdigest() == chunk["hash"]
            part = gzip.decompress(payload) if chunk["type"] == "gzip" else payload
            assert len(part) == chunk["out"]
            pieces.append(part)
        body = b"".join(pieces)
        assert len(body) == info["length"]
        if info.get("voice"):
            assert re.fullmatch(r'speech-[-a-z0-9]+', tag)
            sections.append(tag)
            for key, clip in speech.unpack(body):
                assert key not in fragments and clip.startswith(b"OggS")
                fragments[key] = len(clip)
            (out / ("mithila-"+tag+".voice")).write_bytes(body)
            continue
        files = parse(body)
        assert not names.intersection(files), tag
        names.update(files)
        if "voices/procession.json" in files:
            for rows in json.loads(files["voices/procession.json"][0]).values():
                procession.update(line[2] for line in rows)
        for name in files:
            if not re.fullmatch(r"voices/[-a-z]+-(en|hi)\.json",name):
                continue
            volume = Path(name).stem
            assert tag == volume.split("-")[0], (tag, volume)
            entries = json.loads(files[name][0])
            bank = f"voices/{volume}.voice"
            for entry in entries.values():
                assert entry["volume"] + "-" + entry["bank"] == volume
                assert entry["length"]>0
                if bank in files:
                    assert 0 <= entry["offset"] <= len(files[bank][0]) - entry["length"]
                else:
                    assert entry["key"] not in expected_clips
                    expected_clips[entry["key"]] = entry["length"]
            volumes[volume] = len(entries)
            if volume.endswith("-hi"):
                assert not hindi.intersection(entries)
                hindi.update(entries)
        if tag in {"title", "road", "kosala", "dandaka", "borrowed"}:
            (out / (tag + ".pck")).write_bytes(body)
        del pieces, files, body
    assert expected_clips == fragments
    (out / 'sections.json').write_text(json.dumps(sections), encoding='utf8')
    if not partial:
        assert len(volumes) == 13, volumes
        assert len(procession) >= 37
        expected = set(procession)
        for name in ("hindi.json", "field_lines.json", "event_lines.json"):
            book = json.loads((Path(__file__).resolve().parents[1] / name).read_text(encoding="utf8"))
            expected.update(key for key in book if not key.startswith("promise"))
        assert expected == hindi, sorted(expected ^ hindi)[:10]
    print("PASS", len(names), "unique files across", len(graph)-1, "packs")
    print("Volumes", dict(sorted(volumes.items())))
    print(len(fragments), "complete streamed clips across", len(sections), "sections")


if __name__ == "__main__":
    verify(Path(sys.argv[1]), Path(sys.argv[2]), "--partial" in sys.argv)
