"""Use the district tracer at 3.125 cm spacing in the two Ashoka gardens."""
from pathlib import Path
import argparse
import sys

sys.path.insert(0, str(Path(__file__).resolve().parent))
import ground


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("geometry", type=Path)
    parser.add_argument("output", type=Path)
    parser.add_argument("locations", nargs="+", choices=("orchard","broken"))
    parser.add_argument("--samples", type=int, default=1024)
    args = parser.parse_args(sys.argv[sys.argv.index("--")+1:])
    if args.samples < 1:
        parser.error("Samples must be positive")
    ground.SPAN = 32.
    ground.SIZE = 1024
    ground.STEP = ground.SPAN/ground.SIZE
    ground.SOFT.update(("SalCrown","SimsapaCrown","BrokenCrown","FloweringSprig","GardenVine","FernBed"))
    for place in args.locations:
        ground.trace(place, args.geometry, args.output, args.samples, 0, ground.SIZE//ground.STRIP)


if __name__ == "__main__":
    main()
