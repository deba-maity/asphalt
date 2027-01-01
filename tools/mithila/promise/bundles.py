"""Resolve each streamed scene to the same shared resources as a local game."""
import json
import re
from collections import defaultdict
from pathlib import Path

PROJECT = Path(__file__).resolve().parents[3] / 'ramayana'
VOICES = PROJECT / 'voices'
SPACE = PROJECT / 'mithila/space'
# The opening film needs neither a festival crowd nor the wedding costume.
# The travelling heroes and their animation libraries are shared everywhere.
FOUNDATIONS = {
    'title': [], 'road': [],
    'gateway': ['road'], 'sage': ['road'],
    'grove': ['road'], 'festival': ['grove'], 'river': ['festival', 'sage'],
    'households': ['festival'], 'guests': ['households'],
    'ceremony': ['festival'],
    'ford': ['river', 'guests'],
    'guard': ['river', 'malini'], 'streets': ['guests'],
    'silk': ['festival'], 'malini': ['silk'], 'court-skin': [], 'janaki': ['silk', 'court-skin'],
    'videha': ['janaki'], 'bride': ['janaki'],
    'ketu': ['households'], 'king-skin': ['households'], 'dasharatha': ['king-skin'], 'janaka': ['festival'],
    'assembly': ['guests', 'janaka', 'sage', 'ceremony'],
    'wedding': ['assembly', 'dasharatha', 'bride'],
    'ranks': ['road'],
    'kosala': ['ceremony'], 'dandaka': ['kosala', 'ranks'], 'borrowed': ['dandaka'],
}
ROLES = {'rama': 'road', 'lakshmana': 'road', 'vishvamitra': 'sage', 'sita': 'videha'}
SCENES = {
    'road': ['gateway', 'sage'],
    'tataka': ['guard'],
    'siddhashrama': ['river','ranks'],
    'ahalya': ['river', 'malini'],
    'homeward': ['river', 'dasharatha', 'bride'],
    'ford': ['ford'],
    'city': ['streets', 'malini'],
    'court': ['streets', 'assembly', 'videha'],
    'janaka': ['assembly', 'videha', 'ketu'], 'lift': ['assembly', 'videha'],
    'thunder': ['assembly', 'videha'],
    'vigil': ['streets', 'assembly', 'videha', 'dasharatha'],
    'wedding': ['wedding'],
    'end': ['kosala'],
}
NEXT = {
    'potters': 'ayodhya',
    'road': 'ford', 'tataka': 'siddhashrama', 'siddhashrama': 'ahalya',
    'ahalya': 'road', 'ford': 'city', 'city': 'court', 'court': 'janaka',
    'janaka': 'lift', 'lift': 'thunder', 'thunder': 'vigil', 'vigil': 'wedding', 'wedding': 'homeward',
}
# Each pack contains exactly one copy of a resource. Dialogue invoked outside
# a route (including incidental sounds) stays in its book's common pack.
DIALOGUE = {}
HISTORY = {}
BOOK = {}
MAPS = {}
FOUNDATIONS['ascetics'] = ['kosala']


def read(name):
    return json.loads((VOICES/name).read_text(encoding='utf8'))


def strings(item):
    if isinstance(item, str):
        yield item
    elif isinstance(item, list):
        for child in item:
            yield from strings(child)
    elif isinstance(item, dict):
        for child in item.values():
            yield from strings(child)


def add_book(chapter):
    ways = read(chapter+'-ways.json')
    areas = ways['areas']
    speech = read(chapter+'.json')
    # Follow the production substitution table. For example Kaikeyi uses
    # Malini's base body even if Malini never appears in a location's cast.
    script = (SPACE/'kosala/company.gd').read_text(encoding='utf8')
    aliases = json.loads(re.search(r'const BODIES\s*:=\s*({[^}]+})', script)[1])
    spoken_at = defaultdict(list)
    for key, area in areas.items():
        BOOK[key] = chapter
        roles = [aliases.get(role, role) for role in area['cast']]
        SCENES[key] = list(dict.fromkeys([chapter, *(ROLES.get(r, r) for r in roles)]))
        if chapter == 'kosala' and any(role in area['cast'] for role in ('valmiki','vasishtha','bharadvaja')):
            SCENES[key].append('ascetics')
        tag = 'map-'+area['map']
        MAPS['promise-kosala-'+area['map']+'.webp'] = tag
        FOUNDATIONS[tag] = ['kosala']
        SCENES[key].append(tag)
        # The homecoming adds its spectators dynamically in borrowed/forest.gd.
        # Direct resumes cannot rely on having mounted the Chapter II streets.
        if key == 'homestreet' or (chapter == 'kosala' and (key == 'tamasa' or ways['maps'][area['map']]['crowd'])):
            SCENES[key].append('guests')
        for scene in set(strings(area['legs'])).intersection(speech):
            spoken_at[scene].append(key)
    keys = list(areas)
    NEXT.update(zip(keys, keys[1:]))
    HISTORY[chapter] = {}
    for scene, lines in speech.items():
        places = spoken_at[scene]
        if chapter == 'borrowed' or len(places) != 1:
            continue
        place = places[0]
        tag = chapter + '-' + place
        if tag not in FOUNDATIONS:
            FOUNDATIONS[tag] = [chapter]
            SCENES[place].append(tag)
        HISTORY[chapter][scene] = tag
        for line in lines:
            DIALOGUE[line[2]+'.ogg'] = tag


for book in ('kosala', 'dandaka', 'borrowed'):
    add_book(book)

# Follow the same selection as Setting.files_for, including direct resumes.
settings = (SPACE/'scenery/setting.gd').read_text(encoding='utf8')
LANDSCAPES = json.loads(re.search(r'^const KITS := (\{.*?^\})', settings, re.M | re.S)[1])
for model, locations in LANDSCAPES.items():
    group = 'scenery-' + model
    FOUNDATIONS[group] = []
    for place in locations:
        if place != 'potters':
            SCENES[place].append(group)

LIGHT_MAPS = json.loads(re.search(r'^const LIGHT_MAPS := (\{.*?^\})', settings, re.M | re.S)[1])
for name, locations in LIGHT_MAPS.items():
    group = 'light-' + name
    FOUNDATIONS[group] = []
    for place in locations:
        SCENES[place].append(group)

# Generated only for a compact Web release. The unsplit export and native
# build keep the original single mesh library. The same membership list
# writes the runtime resource index and the page's area manifest.
CRAFT = Path(__file__).with_name('craft.json')
GROUPS = json.loads(CRAFT.read_text(encoding='utf8'))
PARTS = {'kosala-craft-'+group+'.res': 'craft-'+group for group in GROUPS}
for key, part in GROUPS.items():
    tag = 'craft-'+key
    FOUNDATIONS[tag] = ['kosala']
    for area in part['areas']:
        assert area in BOOK
        SCENES[area].append(tag)

LOCKS = Path(__file__).with_name('locks.json')
STYLE_GROUPS = json.loads(LOCKS.read_text(encoding='utf8'))
STYLE_PARTS = {}
for key, part in STYLE_GROUPS.items():
    tag = 'style-'+key
    FOUNDATIONS[tag] = ['kosala']
    for name in part['items']:
        filename = 'kosala-lock-'+name.lower()+'.res'
        assert filename not in STYLE_PARTS
        STYLE_PARTS[filename] = tag
    for area in part['areas']:
        assert area in BOOK
        SCENES[area].append(tag)

# Props may change during an encounter, but the actors in a later area
# are fixed by its cast. Match the head pieces in atelier and wardrobe.
LATER_STYLES = {
    'ascetics': {'valmiki', 'vasishtha', 'bharadvaja'},
    'style-market': {'dipika', 'potter'},
    'style-queens': {'kaikeyi', 'kausalya', 'manthara'},
    'style-brothers': {'bharata', 'shatrughna'},
    'style-boat': {'ferryman'},
    'style-hunter': {'ascetic', 'father'},
    'style-herd': {'trijata'},
}
for location, record in read('borrowed-ways.json')['areas'].items():
    clothes = [tag for tag, roles in LATER_STYLES.items() if roles.intersection(record['cast'])]
    for part in (*PARTS.values(), *clothes):
        if part not in SCENES[location]:
            SCENES[location].append(part)
NEXT['homefire'] = 'glint'

# Bone attachments and costumes used by the original driving rigs also
# travel with their role. They include late-game regalia and cannot be
# classified as generic .res files in the first forest download.
WARDROBE = {}
for folder in ('parts', 'deer', 'wild'):
    for file in (SPACE/'ensemble'/folder).glob('*.res'):
        owner = file.stem.split('-')[0]
        if folder == 'deer' and owner == 'atlas':
            continue
        WARDROBE[file.relative_to(PROJECT).as_posix()] = 'wear-' + owner
WARDROBE['mithila/space/ensemble/king.res'] = 'wear-ravana'
for part in sorted(set(WARDROBE.values())):
    FOUNDATIONS[part] = []

def company():
    # A '+' records an existing crowd instance. Never substitute a crowd
    # model for a principal who speaks or appears in a close-up.
    rows = json.loads(Path(__file__).with_name('company.json').read_text(encoding='utf8'))
    assert set(rows) == set(SCENES) | {'potters','figtree'}
    result = {}
    clothes = set(WARDROBE.values())
    for area, names in rows.items():
        roles = ['wear-' + n.lstrip('+').lower() for n in names]
        parts = [('group-' + n[1:] if n.startswith('+') else 'models-' + n) for n in names]
        result[area] = list(dict.fromkeys([p for p in roles if p in clothes] + parts))
    return result

TAG = tuple(FOUNDATIONS)


def resolve(entry):
    required = []
    def add(name):
        if name not in required:
            for parent in FOUNDATIONS[name]:
                add(parent)
            required.append(name)
    for part in SCENES[entry]:
        add(part)
    return required


def itinerary(with_parts=True,with_styles=True,with_cast=False):
    # Use the assembled chapter list so a partial build never advertises
    # a location that has not been included in this export.
    catalogue = (SPACE / 'borrowed/contents.gd').read_text(encoding='utf8')
    books = json.loads(re.search(r'^const BOOKS:=(.+)$', catalogue, re.M)[1])
    scenes = {scene: resolve(scene) for scene in SCENES}
    omit = set() if with_parts else set(PARTS.values())
    if not with_styles:
        omit.update(STYLE_PARTS.values())
    if omit:
        scenes = {key:[tag for tag in groups if tag not in omit] for key, groups in scenes.items()}
    # The earlier defence uses Rama, Lakshmana, Dipika, her mother and
    # the warden. Only after the checkpoint do we see the royal family,
    # guest crowd, terrace dialogue and ceremony. Keep the same saved area.
    later = {'guests','janaki','videha','dasharatha','king-skin','kosala-ayodhya','style-queens'}
    people = company()
    roster = json.loads((SPACE/'company/roster.json').read_text(encoding='utf8'))
    def dresses(area):
        parts = [p for p in people[area] if with_cast or p.startswith('wear-')]
        # Lead.fit shares these maps with Dasharatha even in a fresh
        # browser session that resumes at Kumbhakarna's introduction.
        if 'models-Ravana' in parts:
            parts = ['households','king-skin'] + parts
        # Finish.fit uses these two light maps even when Sita is absent.
        # The potters in the first street are an example.
        for part in parts:
            if part.startswith(('models-', 'group-')):
                role = roster[part.split('-', 1)[1]]
                if role.get('kind') == 'person' and role.get('sex') == 'F':
                    return ['court-skin'] + parts
        return parts
    opening = [name for name in scenes['ayodhya'] if name not in later]
    opening = [name for name in opening if not name.startswith(('scenery-', 'light-'))]
    opening.extend('scenery-'+name for name, places in LANDSCAPES.items() if 'potters' in places)
    trail = ['road', 'grove', 'river']
    trail.extend(name for name in scenes['tataka'] if name.startswith(('scenery-', 'light-')))
    for area in scenes:
        scenes[area] = list(dict.fromkeys(scenes[area] + dresses(area)))
    return {
        'scenes': scenes,
        # This stretch ends at the fig tree, before the sage and the ridge.
        'trail': list(dict.fromkeys(trail + dresses('figtree'))),
        'opening': list(dict.fromkeys(opening + dresses('potters'))),
        'next': NEXT, 'history': HISTORY, 'book': BOOK,
        'chapters': {area: book['numeral'] for book in books for area in book['areas']},
    }


# Keep each role's phrase and movement library beside its body. Shared
# animation, including combat and travel, remains available to every role.
GATE = set("""
river-gate.glb road-light.webp road-videha.res
road.webp road-smooth.webp road-hd.webp
""".split())
FABRICS = set("""
sita-complexion.webp sita-relief.webp sita-choli.webp sita-sari.webp
sita-sari-weave.webp sita-choli-weave.webp straight-fibre.webp
""".split())
ACTOR_FILES = {
    # Keep these dependencies of the brothers' first walk separate
    # from the rest of the town, even on a direct trip to Chapter I.
    'promise-kit.glb': 'grove', 'promise-foreshade.webp': 'grove',
    'mandala.webp': 'grove', 'saffron-silk.webp': 'grove',
    'paving.webp': 'grove', 'jade-brocade.webp': 'grove', 'promise-timbers.ogg': 'grove',
    'promise-current.ogg': 'grove', 'promise-outflow.ogg': 'grove',
    'promise-chirp0.ogg': 'grove', 'promise-chirp1.ogg': 'grove',
    'promise-chirp2.ogg': 'grove', 'promise-chirp3.ogg': 'grove',
    # Some face maps are shared with the crowd. Keep them independent of
    # the principal actor's body, hair and expression library.
    'bharata-face.webp': 'households', 'dasharatha-face.webp': 'households',
    'lakshmana-face.webp': 'guests', 'sita-face.webp': 'guests',
    'kaikeyi-normal.webp': 'malini',
    'bharata-normal.webp': 'ketu', 'dasharatha-normal.webp': 'dasharatha',
    'sita-normal.webp': 'janaki', 'kumkum.webp': 'bride',
    'sita-lines.res': 'janaki', 'sita-procession.res': 'janaki',
    'promise-drum.res': 'ketu', 'promise-pipe.res': 'streets',
    'courtyard-light.webp': 'assembly',
    'mandapa-light.webp': 'wedding',
    # Janaka and the river crossings can be opened from a saved game
    # without ever playing the film at the gate.
    'river-road.ogg': 'ceremony', 'promise-lights.ogg': 'ceremony',
    'promise-garden.ogg': 'ceremony', 'promise-fire.ogg': 'ceremony',
}
for role, bundle in [('vishvamitra','sage'), ('ketu','ketu'), ('dasharatha','dasharatha'),
                     ('malini','malini'), ('janaka','janaka')]:
    for filename in [role+'-lines.res', role+'-performance.res',
                     'promise-'+role+'.glb', 'shadow-promise-'+role+'.res',
                     role+'-expressions.scn', role+'-groom.res', role+'-scatter.webp',
                     role+'-contact.webp', role+'-normal.webp']:
        ACTOR_FILES[filename] = bundle


def specific(name):
    """Classify imported payloads by source name, plus unimported native scenes."""
    # Shared by every outdoor location. Keep the optical data off the
    # title screen and load it with the first playable area only once.
    if name == 'cloud-depth.webp':
        return 'road'
    if name.endswith('.webp') and name[:-5] in LIGHT_MAPS:
        return 'light-' + name[:-5]
    if name.endswith('.glb') and name[:-4] in LANDSCAPES:
        return 'scenery-' + name[:-4]
    if name.startswith(('panchavati-chariot.glb', 'vanara-', 'vanara_motion.', 'hanuman.glb', 'madder-border.webp', 'carved-bronze.webp',
                        'oil-fire.webp', 'smoke.webp', 'lanka-street.', 'lanka-distant.', 'rooftops.json')):
        return 'borrowed'
    if name in STYLE_PARTS:
        return STYLE_PARTS[name]
    if name in MAPS:
        return MAPS[name]
    if name == 'kosala-sages.glb':
        return 'ascetics'
    if name in PARTS:
        return PARTS[name]
    if name in DIALOGUE:
        return DIALOGUE[name]
    if name in ('dasharatha-scatter.webp','dasharatha-contact.webp'):
        return 'king-skin'
    if name in ACTOR_FILES:
        return ACTOR_FILES[name]
    if name in GATE or re.fullmatch(r'road-\d+\.ogg',name):
        return 'gateway'
    if name == 'river-cane.glb':
        return 'sage'
    if name in FABRICS:
        return 'silk'
    if name in ('sita-scatter.webp','sita-contact.webp'):
        return 'court-skin'
    if name.startswith('sita-v2-') or name == 'sita-veil-weave.webp':
        return 'janaki'
    if name.startswith(('promise-bride-v2.', 'shadow-promise-bride-v2.')) or name.startswith('wedding') and name.endswith('.webp'):
        return 'bride'
    if name.startswith(('promise-videha-v2.', 'shadow-promise-videha-v2.')):
        return 'videha'
    if name in ['promise-tataka-guard.glb']:
        return 'guard'
    if name.startswith('promise-guest-'):
        return 'guests'
    if name == 'promise-ford.webp':
        return 'river'
    if name.startswith(('promisegates-', 'promisethreshold-')):
        return 'ford'
    if name == 'janaka-face.webp':
        return 'janaka'
    if name.startswith(('wedding-', 'wedding.', 'promisevow-')):
        return 'wedding'
    if name == 'promise-city.webp' or re.match(r'promise[a-z]+-\d+\.ogg$',name):
        return 'streets'
    return None
