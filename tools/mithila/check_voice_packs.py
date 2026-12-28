"""Verify the generated and legacy dialogue, audio duration and facial animation data."""
from collections import Counter
from io import BytesIO
import hashlib
import json
from pathlib import Path
import re
import struct
import zipfile

from record_campaign import FIELD, EVENTS, DUB, OUT, script, group, sf


def read(file: Path):
    return json.loads(file.read_text(encoding="utf8"))


def validate(language, lines, captions):
    records = {}
    legacy = {}
    if language == "en":
        for stem in ("performances", "dandaka-acting"):
            legacy.update(read(OUT / f"{stem}.json"))
    for volume in sorted(set(map(group, lines))):
        stem = OUT / f"{volume}-{language}"
        keys = {key for key in lines if group(key) == volume}
        if language == "en":
            keys = {key for key in keys if not (OUT / (key + ".ogg")).exists()}
        if not keys:
            continue
        bank = stem.with_suffix(".voice").read_bytes()
        index = read(stem.with_suffix(".json"))
        assert keys == index.keys(), (stem, sorted(keys ^ index.keys())[:20])
        cursor = 0
        for key, row in index.items():
            assert row["offset"] == cursor and row["length"] > 0, (stem, key, cursor)
            assert row["key"] == language + "-" + key and row["bank"] == language, key
            assert row["volume"] == volume, key
            if key in captions:
                assert row["caption"] == captions[key], key
            payload = bank[cursor:cursor + row["length"]]
            assert len(payload) == row["length"] and payload.startswith(b"OggS"), key
            records[key] = row, BytesIO(payload)
            cursor += row["length"]
        assert cursor == len(bank), stem
    total = 0
    coverage = Counter()
    for key, (who, _) in lines.items():
        if key in records:
            row, audio = records[key]
        else:
            assert key in legacy, (language, key, "missing")
            row, audio = legacy[key], str(OUT / (key + ".ogg"))
        assert row["speaker"] == who, (key, row["speaker"], who)
        seconds = row["seconds"]
        with sf.SoundFile(audio) as stream:
            assert stream.format == "OGG" and stream.subtype == "VORBIS", key
            assert abs(len(stream) / stream.samplerate - seconds) < .01, (key, seconds)
            assert abs(stream.read(dtype="float32")).max() > .01, (key, "inaudible")
        mouth = row["mouth"]
        shapes = row["shapes"]
        assert abs(len(mouth) - seconds * 24) < 2 and max(mouth) > 0, (key, seconds, len(mouth))
        assert len(shapes) > 0 and len(shapes) % 3 == 0, key
        for start, end, shape in zip(shapes[::3], shapes[1::3], shapes[2::3]):
            assert 0 <= start <= end <= seconds * 1000 + 90 and shape >= 0, (key, seconds, start, end)
        coverage[group(key)] += 1
        total += seconds
    print("PASS", language, len(lines), "takes", round(total, 1), "seconds", dict(coverage))


def packaged_lines(stage: Path, lines):
    """Only the current Mithila route reaches the player. Prove that both languages agree."""
    voices = stage / "voices"
    walk = {row[2] for rows in read(voices / "procession.json").values() for row in rows}
    assert walk and walk <= lines.keys()
    expected = {key for key in lines if not key.startswith("promise")} | walk

    for language in ("en", "hi"):
        shipped = set()
        for path in voices.glob(f"*-{language}.voice"):
            index = read(path.with_suffix(".json"))
            authored = read(OUT / path.with_suffix(".json").name)
            raw = (OUT / path.name).read_bytes()
            packed = path.read_bytes()
            cursor = 0
            for key, row in index.items():
                assert key not in shipped and row["bank"] == language, key
                source = authored[key]
                assert row == dict(source, offset=cursor), key
                end = cursor + row["length"]
                start = source["offset"]
                assert packed[cursor:end] == raw[start:start + row["length"]], key
                cursor = end
                shipped.add(key)
            assert cursor == len(packed), path
        if language == "en":
            for file in voices.glob("*.ogg"):
                assert file.stem not in shipped and file.read_bytes() == (OUT / file.name).read_bytes(), file
                shipped.add(file.stem)
        assert shipped == expected, (language, sorted(shipped ^ expected)[:15])
        print("PASS", language, len(shipped), "campaign cues in staged project")


def verify_pck(file: Path, hashes):
    """Read selected entries from a stand-alone or embedded Godot 4.7 pack without loading the game."""
    with file.open("rb") as handle:
        def unpack(layout):
            return struct.unpack(layout, handle.read(struct.calcsize(layout)))

        start = 0
        if file.suffix == ".exe":
            handle.seek(-12, 2)
            size, marker = unpack("<Q4s")
            assert marker == b"GDPC", file
            start = handle.tell() - 12 - size
        handle.seek(start)
        assert handle.read(4) == b"GDPC", file
        version, major, minor, _, flags, base, directory = unpack("<IIIIIQQ")
        assert (version, major, minor, flags) == (4, 4, 7, 2), file
        handle.seek(start + directory)
        found = set()
        for _ in range(unpack("<I")[0]):
            name = handle.read(unpack("<I")[0]).decode("utf8").rstrip("\0")
            offset, size, _, flags = unpack("<QQ16sI")
            if name in hashes:
                assert flags == 0 and name not in found, name
                position = handle.tell()
                handle.seek(start + base + offset)
                assert hashlib.sha256(handle.read(size)).digest() == hashes[name], (file, name)
                found.add(name)
                handle.seek(position)
        assert found == hashes.keys(), (file, sorted(hashes.keys() - found)[:15])
    print("PASS", file.name, len(hashes), "speech resources")


def verify_release(stage: Path, release: Path):
    """Verify both indexed packs and the old individual English imports on all three platforms."""
    voices = stage / "voices"
    files = [*voices.glob("*.voice"), *voices.glob("*.json")]
    for file in voices.glob("*.ogg"):
        remap = file.with_suffix(".ogg.import").read_text(encoding="utf8")
        path = re.search(r'^path="res://(\.godot/imported/[^"/]+\.oggvorbisstr)"', remap, re.M)
        assert path, file
        files.append(stage / path[1])
    hashes = {f.relative_to(stage).as_posix(): hashlib.sha256(f.read_bytes()).digest() for f in files}
    assert len(files) == len(hashes)
    verify_pck(release / "Windows/Ramayana.exe", hashes)
    verify_pck(release / "Web/index.pck", hashes)
    with zipfile.ZipFile(release / "Android/Ramayana.apk") as apk:
        for name, digest in hashes.items():
            assert hashlib.sha256(apk.read("assets/" + name)).digest() == digest, name
    print("PASS Ramayana.apk", len(hashes), "speech resources")


if __name__ == "__main__":
    import argparse

    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--language", choices=["en", "hi"])
    parser.add_argument("--stage", type=Path, help="Staged Godot project containing voices/")
    parser.add_argument("--release", type=Path, help="Local Windows, Web and Android build folder")
    args = parser.parse_args()
    if args.release and not args.stage:
        parser.error("--release requires --stage for comparison")
    lines = script()
    dub = read(DUB)
    assert lines.keys() == dub.keys() and all(value.strip() for value in dub.values())
    cues = {**read(FIELD), **read(EVENTS)}
    captions = {key: en for key, (_, en, _) in cues.items()}
    assert len(set((who, en) for who, en, _ in cues.values())) == len(captions)
    lines.update({k: (who, en) for k, (who, en, _) in cues.items()})
    for code in ([args.language] if args.language else ["en", "hi"]):
        validate(code, lines, captions)
    if args.stage:
        packaged_lines(args.stage, lines)
        if args.release:
            verify_release(args.stage, args.release)
