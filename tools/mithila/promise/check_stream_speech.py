"""Reassemble the real loopback stream and prepare a clean Godot mount test."""
from pathlib import Path
import gzip
import hashlib
import json
import re
import sys

from delivery import parse


def verify(source: Path, out: Path, partial=False):
    page = (source / "index.html").read_text(encoding="utf-8")
    graph = json.loads(re.search(r"const assets = (.*?);\n", page)[1])
    out.mkdir(exist_ok=True, parents=True)
    project = out / "empty"
    project.mkdir(exist_ok=True)
    (project / "project.godot").write_text('config_version=5\n[application]\nconfig/name="Stream QA"\n')
    assert not (project / "voices").exists()
    names, volumes = set(), {}
    procession, hindi = set(), set()
    for tag, info in graph.items():
        if tag == "engine":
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
        files = parse(body)
        assert not names.intersection(files), tag
        names.update(files)
        if "voices/procession.json" in files:
            for rows in json.loads(files["voices/procession.json"][0]).values():
                procession.update(line[2] for line in rows)
        for name in files:
            if not name.endswith(".voice"):
                continue
            volume = Path(name).stem
            assert tag == volume.split("-")[0], (tag, volume)
            entries = json.loads(files[f"voices/{volume}.json"][0])
            data_size = len(files[name][0])
            assert all(0 <= entry["offset"] < entry["offset"] + entry["length"] <= data_size and entry["volume"] + "-" + entry["bank"] == volume for entry in entries.values())
            volumes[volume] = len(entries)
            if volume.endswith("-hi"):
                assert not hindi.intersection(entries)
                hindi.update(entries)
        if tag in {"title", "road", "kosala", "dandaka", "borrowed"}:
            (out / (tag + ".pck")).write_bytes(body)
        del pieces, files, body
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


if __name__ == "__main__":
    verify(Path(sys.argv[1]), Path(sys.argv[2]), "--partial" in sys.argv)
