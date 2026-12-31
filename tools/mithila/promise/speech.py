"""Split the streamed spoken performances on original Ogg boundaries.

Retain the original indices and every phoneme, cue, sample and language.
Short clips used in multiple books share one bank. Dialogue in II and III
travels with the English clip group, including every saved journal entry.
"""
from collections import defaultdict
import json
import struct

from bundles import SPACE, DIALOGUE

# The interaction writers use complete phrases and also compose some of
# them at runtime. Keep every unclassified or shared phrase in the common
# action bank. Do not guess the location from a speaker or a line number.
ACTIONS = {
    'iv': 'hunt fallen hear line threshold wing home_search',
    'v': 'alliance dundubhi monkey pairwalk rains rockpath thornroad westpath',
    'vi': 'ocean search sampati',
    'vii': 'court madhuvana returnsky roofs tokens',
    'viii': 'bridge embassy refuge',
    'ix': 'banyan giant proof scatter',
    'x': 'assembly lastfield ridgeflight spear home_sky',
}
CHAPTERS = {**{k:k for k in ACTIONS}, 'giant':'ix', 'spear':'x', 'after':'x'}
VOLUMES = {'kosala', 'dandaka', 'borrowed', 'borrowed-field', 'borrowed-home'}


def field_groups(index):
    # Look at all references. Phrases used in another chapter or in a
    # reusable script must also work on direct entry to that chapter.
    uses = defaultdict(set)
    folders = {stem:chapter for chapter,stems in ACTIONS.items() for stem in stems.split()}
    for path in (SPACE/'borrowed').glob('*.gd'):
        source = path.read_text('utf8')
        chapter = folders.get(path.stem, folders.get(path.stem.split('_')[0], 'shared'))
        for key, event in index.items():
            if event['caption'] in source:
                uses[key].add(chapter)
    return {k:next(iter(books)) for k, books in uses.items()
            if len(books) == 1 and 'shared' not in books}


def label(volume, cue, events):
    if volume in ('kosala','dandaka'):
        return DIALOGUE.get(cue+'.ogg', volume)
    if volume == 'borrowed-home':
        return 'x'
    if volume == 'borrowed-field':
        return events.get(cue, 'borrowed')
    return CHAPTERS.get(cue.split('-')[0], 'borrowed')


def separate(records):
    """Remove just the large banks from the staging map. Emit each clip once."""
    events = field_groups(json.loads(records['voices/borrowed-field-en.json'][0]))
    groups = defaultdict(list)
    seen = set()
    for name in sorted(records):
        if not name.startswith('voices/') or not name.endswith('.voice'):
            continue
        volume, lang = name[7:-6].rsplit('-', 1)
        if volume not in VOLUMES:
            continue
        data = records.pop(name)[0]
        index = json.loads(records[name[:-6]+'.json'][0])
        offset = 0
        for cue, row in sorted(index.items(), key=lambda kv: kv[1]['offset']):
            size, key = row['length'], row['key']
            if (row['offset'] != offset or size <= 0 or key in seen or
                    row['volume'] != volume or row['bank'] != lang or
                    data[offset:offset+4] != b'OggS'):
                raise ValueError(f'Invalid or overlapping performance {key}')
            seen.add(key)
            tag = 'speech-'+label(volume,cue,events)
            groups[tag].append((key, data[offset:offset+size]))
            offset += size
        if offset != len(data):
            raise ValueError('Unindexed speech in '+name)
    result = {}
    for tag, clips in groups.items():
        index = json.dumps([[k, len(data)] for k,data in clips], separators=(',', ':')).encode()
        result[tag] = struct.pack('<I',len(index)) + index + b''.join(data for _,data in clips)
    return result


def unpack(data):
    """Read the same length-prefixed directory as soundtrack.gd."""
    end = 4 + struct.unpack_from('<I',data)[0]
    for key, length in json.loads(data[4:end]):
        if length <= 0 or end+length > len(data):
            raise ValueError('Truncated performance '+key)
        yield key, data[end:end+length]
        end += length
    if end != len(data):
        raise ValueError('Unused speech bytes')
