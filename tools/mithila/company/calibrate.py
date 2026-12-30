"""Check the finger poses against newly generated archers. Use --write to refresh them."""
import argparse
import os
from pathlib import Path
import subprocess
import sys
import tempfile

import prepare

ARCHERS = {'Rama': 'STANDARD', 'Lakshmana': 'LAKSHMANA', 'Ravana': 'RAVANA'}
POSES = ('bow', 'lift_l', 'lift_r', 'low', 'middle', 'high', 'full')
TABLE = prepare.LIBRARY / 'bow_grips.gd'


def generate(work):
    # Read the fitted bind joints. The source characters have different
    # wrist and finger transforms from the dressed, proportioned actors.
    os.environ.update(RAMAYANA_CAST_OUTPUT=str(work), CAST_ROOT=str(prepare.GAME),
                      OPENBLAS_NUM_THREADS='1', PYTHONDONTWRITEBYTECODE='1')
    sys.path.insert(0, str(prepare.STUDIO / 'Principals'))
    from atelier import Model
    from field_grip import DIGITS, calibrate

    lines = [
        'extends RefCounted', '',
        '# Local rotations from bind. Rows are index, middle, ring, little finger,',
        '# thumb, three joints each from the palm towards the tip. The first three',
        '# poses grip the field bow and the two sides of the ceremonial bow.',
        '# The four draw poses correspond to the distances in draw.gd.', '',
    ]
    for name, label in ARCHERS.items():
        subprocess.run([sys.executable, '-B', prepare.__file__, '--generate', name],
                       cwd=prepare.ROOT, creationflags=prepare.NO_WINDOW, check=True)
        grips = calibrate(Model(work / (name + '.glb')))
        lines.append('const ' + label + ' = [')
        for pose in POSES:
            side = 'l' if pose in ('bow', 'lift_l') else 'r'
            lines.append('\t[ # ' + pose)
            for digit in DIGITS:
                row = []
                for joint in ('01', '02', '03'):
                    q = grips[pose][f'{digit}_{joint}_{side}']
                    row.append('Quaternion(' + ', '.join(str(round(v, 7)) for v in q) + ')')
                lines.append('\t\t' + ', '.join(row) + ',')
            lines.append('\t],')
        lines.extend([']', ''])
    return '\n'.join(lines)


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--write', action='store_true')
    args = parser.parse_args()
    with tempfile.TemporaryDirectory(prefix='ramayana-grips-') as directory:
        data = generate(Path(directory))
    if args.write:
        TABLE.write_text(data, encoding='utf-8', newline='\n')
    elif TABLE.read_text(encoding='utf-8') != data:
        sys.exit('Finger calibration differs from the current rigs. Review the models and run with --write to regenerate.')
    print(f'Checked {len(ARCHERS)} rigs and {len(POSES)} grip poses per rig.')
