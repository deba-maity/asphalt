"""Build the environment GLBs in a prepared Godot project, before import.

Run under the project preparation lock. The sources, baked lighting and placement
scripts are versioned. No modelling tools are required to play.
"""
from hashlib import sha256
from pathlib import Path
import argparse
import json

import bazaar
import audience
import ashram
import assembly
import cavern
import chamber
import citadel
import coast
import distance
import fortress
import passes
import headland
import watercourt
import artisans
import pampa
import roofline
import hoists
import videha
import warrun
import palace_garden
import streambed
import suvela
import nikumbhila
import lasttide
import torrent
import pottery
import armyline
import regent
import faultline
import tornsal
import forestpass
import ashfield
import malaya
import maelstrom
import lanternroad
import sanctum
import stormfell
import setu
import trestles
import airpass
import skerries
import herbpeak
import iceway
import highmeadow
import balconies
import home_coast
import kishkindha
import riparian
import remembrance
import home_delta
import lower_court
import vindhya
import water_gate
import dawnwater
import godavari
import vanaragate
import hillcourt
import warplain
import dusttrail
import matangaline
import harbour
import mayavi
import janasthana
import warcourt
import libation
import hollow
import madhuvana
import saltwatch
import frontline
import homeledge
import kadali
import sally
import southrange
import mandakini
import witness
import flotilla
import launchcourt
import shabari
import sarayu
import homegrove
import tamasa
import pampaedge
import oldport
import confluence
import southsage
import watchers
import anasuya
import leafhome
import figbank
import timbercamp
import forestwatch
import strait
import thornway
import landrise
import rainroad
import garden
import himalayan
import illumination
import orchard
import palace
import pushpaka
import quarry
import refuge
import regalia
import rivers
import shoals
import tempest
import village
import woodland
from mesh import write_glb

MODELS = {"chamber": chamber.parts, "cavern": cavern.parts, "sanctuary": refuge.sanctuary,
          "vista": distance.parts, "himalayan": himalayan.parts,
          "bazaar": bazaar.parts,
          "vaideha": lambda: regalia.parts(False), "raghu": lambda: regalia.parts(True),
          "audience": audience.parts,
          "ashram": ashram.parts,
          "assembly": assembly.parts,
          "rampart": fortress.parts,
          "ascent": passes.parts,
          "headland": headland.parts,
          "bivouac": fortress.camp,
          "watercourt": watercourt.parts,
          "ward": artisans.houses,
          "artisans": artisans.shops,
          "pampa": pampa.parts,
          "roofline": roofline.parts,
          "hoists": hoists.parts,
          "procession": videha.procession,
          "janak": videha.janak,
          "mandapa": videha.mandapa,
          "warrun": warrun.parts,
          "canopy": palace_garden.shade,
          "drainage": streambed.spring,
          "watchford": streambed.watch,
          "huntbank": streambed.pursuit,
          "flowerbank": streambed.garden,
          "suvela": suvela.parts,
          "nikumbhila": nikumbhila.parts,
          "lasttide": lasttide.parts,
          "torrent": torrent.parts,
          "cavehouse": torrent.cavehouse,
          "kilns": pottery.parts,
          "workrooms": pottery.stalls,
          "armyline": armyline.parts,
          "regency": regent.parts,
          "faultline": faultline.parts,
          "tornsal": tornsal.parts,
          "forestpass": forestpass.parts,
          "ashfield": ashfield.parts,
          "malaya": malaya.parts,
          "causewayview": malaya.bridge,
          "maelstrom": maelstrom.parts,
          "fieldcare": lanternroad.parts,
          "sanctum": sanctum.sanctuary,
          "retreat": sanctum.hermitage,
          "stormfell": stormfell.parts,
          "setu": setu.parts,
          "trestles": trestles.parts,
          "airpass": airpass.parts,
          "gatefoot": setu.gatefoot,
          "skerries": skerries.parts,
          "herbpeak": herbpeak.parts,
          "iceway": iceway.parts,
          "highmeadow": highmeadow.parts,
          "balconies": balconies.parts,
          "homecoast": home_coast.parts,
          "kishkindha": kishkindha.parts,
          "riparian": riparian.parts,
          "remembrance": remembrance.parts,
          "homedelta": home_delta.parts,
          "square": lower_court.parts,
          "vindhya": vindhya.parts,
          "aisle": lower_court.aisle,
          "watergate": water_gate.parts,
          "dawnwater": dawnwater.parts,
          "godavari": godavari.parts,
          "ridgetown": kishkindha.ridgetown,
          "vanaragate": vanaragate.parts,
          "hillcourt": hillcourt.parts,
          "warplain": warplain.parts,
          "dusttrail": dusttrail.parts,
          "matangaline": matangaline.parts,
          "harbour": harbour.parts,
          "mayavi": mayavi.parts,
          "janasthana": janasthana.parts,
          "warcourt": warcourt.parts,
          "libation": libation.parts,
          "fallengate": warcourt.gate,
          "hollow": hollow.parts,
          "nectar": madhuvana.nectar,
          "honeygrove": madhuvana.parts,
          "saltwatch": saltwatch.parts,
          "battlegear": warcourt.battlegear,
          "frontline": frontline.parts,
          "homeledge": homeledge.parts,
          "kadali": kadali.parts,
          "sally": sally.parts,
          "southrange": southrange.parts,
          "breakers": sally.stones,
          "mandakini": mandakini.parts,
          "witness": witness.parts,
          "flotilla": flotilla.parts,
          "launchcourt": launchcourt.parts,
          "shabari": shabari.parts,
          "sarayu": sarayu.parts,
          "gurukula": homegrove.gurukula,
          "homegrove": homegrove.parts,
          "tamasa": tamasa.parts,
          "pampaedge": pampaedge.parts,
          "oldport": oldport.parts,
          "sangam": confluence.parts,
          "southsage": southsage.parts,
          "watchers": watchers.parts,
          "anasuya": anasuya.parts,
          "leafhome": leafhome.parts,
          "figbank": figbank.parts,
          "timbercamp": timbercamp.parts,
          "forestwatch": forestwatch.parts,
          "strait": strait.windward_parts,
          "lookout": strait.watch_parts,
          "thornway": thornway.parts,
          "landrise": landrise.parts,
          "rainroad": rainroad.parts,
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
    inputs = sorted(Path(__file__).parent.glob("*.py")) + sorted(illumination.FOLDER.glob("*.ao"))
    signature = digest(b"".join(p.name.encode()+p.read_bytes() for p in inputs))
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
