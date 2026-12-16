"""Build the Chapter 1 sets in isolation and check any unrelated differences."""
from surface import ART,CACHE
from pathlib import Path
import json
import argparse
import shutil,sys
import author_courtyard as art


def build(label, exterior, rooms):
    out=CACHE/label
    out.mkdir(exist_ok=True)
    shutil.copyfile(ART/'mango.webp',out/'mango.webp')
    art.ART=out
    if rooms:
        art.palais()
        art.riverroad()
        art.wedding_pavilion()
    if exterior:
        sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'promise'))
        import modules
        art.rng.seed(4612)
        modules.pieces()
        from districts import Quarter
        source=json.loads((ART.parents[2]/"voices/quarters.json").read_text(encoding='utf8'))
        for area in ('ford','city','court'):
            placed=Quarter(area).package()
            for field in ('items','solids','crowd','lamps','steps','water'):
                observed=json.loads(json.dumps(placed[field]))
                assert observed==source['maps'][area][field],f"unexpected placement change in {area} {field}"
            print(area,'set and navigation match',len(placed["items"]),'instances',flush=True)
    for path in sorted(out.glob('*')):
        current=(ART/path.name).read_bytes()
        print(path.name,len(current),path.stat().st_size,'same' if current==path.read_bytes() else 'changed',flush=True)


if __name__=='__main__':
    cli=argparse.ArgumentParser()
    cli.add_argument('label')
    cli.add_argument('--rooms',action='store_true')
    cli.add_argument('--exterior',action='store_true')
    a=cli.parse_args()
    build(a.label,a.exterior,a.rooms)
