"""Build the environment GLBs in a prepared Godot project, before import.

Run under the project preparation lock. Only the Python sources and the
placement scripts are versioned. No modelling tools are required to play.
"""
from hashlib import sha256
from pathlib import Path
import argparse
import json

import cavern
import chamber
import citadel
import coast
import garden
import orchard
import palace
import pushpaka
import quarry
import refuge
import rivers
import shoals
import tempest
import village
import woodland
from mesh import write_glb

MODELS = {"chamber": chamber.parts, "cavern": cavern.parts, "sanctuary": refuge.sanctuary,
          "royal": palace.parts, "riverbank": rivers.parts,
          "strand": coast.strand, "goldpeak": coast.mainaka,
          "village": village.parts, "woodland": woodland.parts, "banyan": woodland.banyan,
          "ashoka": garden.enclosure, "pond": garden.pond, "citadel": citadel.parts,
          "vapour": shoals.cloud, "crossing": shoals.crossing, "tempest": tempest.parts,
          "beaches": shoals.beaches, "beacons": shoals.signs, "quarry": quarry.parts,
          "orchard": orchard.orchard, "estuary": orchard.island, "vessel": pushpaka.parts}

# Keep the pigment channel intact and let the importer generate mesh LODs.
# These scenes use the district's own lighting and have no animation tracks.
IMPORT = """[remap]
importer="scene"
type="PackedScene"

[params]
meshes/ensure_tangents=false
meshes/generate_lods=true
meshes/create_shadow_meshes=false
meshes/light_baking=0
animation/import=false
"""


def digest(data):
    return sha256(data).hexdigest()


def generate(project):
    folder = project/"mithila/space/scenery"
    folder.mkdir(parents=True, exist_ok=True)
    stamp = project.parent/"scenery.json"
    signature = digest(b"".join(p.read_bytes() for p in sorted(Path(__file__).parent.glob("*.py"))))
    old = json.loads(stamp.read_text(encoding="utf8")) if stamp.exists() else {}
    previous = old.get("models", {})
    models = {}
    for key, make in MODELS.items():
        path = folder/(key+".glb")
        settings = path.with_suffix(".glb.import")
        if (old.get("source") == signature and path.exists() and settings.exists()
                and digest(path.read_bytes()) == previous.get(key)):
            models[key] = previous[key]
            continue
        data = write_glb(make())
        models[key] = digest(data)
        if not path.exists() or path.read_bytes() != data:
            tmp = path.with_suffix(".glb.tmp")
            tmp.write_bytes(data)
            tmp.replace(path)
        if not settings.exists() or old.get("import") != digest(IMPORT.encode()):
            settings.write_text(IMPORT, encoding="utf8")
    result = {"source": signature, "models": models, "import": digest(IMPORT.encode())}
    if result != old:
        tmp = stamp.with_suffix(".tmp")
        tmp.write_text(json.dumps(result, indent=2), encoding="utf8")
        tmp.replace(stamp)
    return models


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("project", type=Path)
    args = parser.parse_args()
    generate(args.project.resolve(strict=True))
