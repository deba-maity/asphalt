"""Check repeat visits to the evening exchange in a windowless browser."""
from argparse import ArgumentParser
import json
from pathlib import Path
from measure_cut import timing

BASE = Path(__file__).resolve().parents[3] / "exports" / "ramayana-evidence"
PHASE = "vigil|scene|8|off|"


def analyse(label, original=False):
    folder = BASE / label
    assert json.loads((folder / "errors.json").read_text()) == []
    data = json.loads((folder / ("chapter-trace.json" if original else "trace.json")).read_text())
    events = [m for m in data["marks"] if m[1].startswith(PHASE)]
    assert len(events) >= 3 and len(events) % 3 == 0
    cycles = len(events)//3
    assert [int(m[1][-1]) for m in events] == [0, 1, 2]*cycles
    if not original:
        calls = [json.loads(line) for line in (folder/"readbacks.jsonl").read_text().splitlines()]
        assert len(calls) == cycles
        assert all(call["end"] - call["start"] < 100 for call in calls)
        assert all(14000 < call["start"] - m[0] < 21000 for call, m in zip(calls,events[::3]))
        assert not list(folder.glob("vigil-8*.jpg")), "Screenshots would affect frame times"
    samples = [data["samples"][PHASE+str(i)] for i in range(3)]
    assert all(len(d) > 35 * cycles for d in samples)
    late = [at for at, state, tags in data['links'] if state.startswith(PHASE)]
    stats = dict(cycles=cycles, programs_linked=len(late),
                 all_lines=timing(sum(samples, [])), third_line=timing(samples[2]),
                 render_sizes=sorted({tuple(m[3]) for m in events if m[3]}))
    print(label, stats)
    return stats


if __name__ == "__main__":
    cli = ArgumentParser()
    cli.add_argument("runs", nargs="*", default=["cast-dusk-repeat","cast-dusk-spring","cast-dusk-waterstone"])
    args = cli.parse_args()
    report = {"cast-east": analyse("cast-east", original=True)}
    for run in args.runs:
        report[run] = analyse(run)
    (BASE / "cast-dusk-summary.json").write_text(json.dumps(report, indent=2)+"\n")
