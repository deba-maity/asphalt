"""Wait between comparative GPU runs and record the starting thermal conditions for each run."""
import argparse
import json
from pathlib import Path
import statistics
import time
from ramayana_energy import Meter

def main():
    parser=argparse.ArgumentParser()
    parser.add_argument("record",type=Path);parser.add_argument("--minimum",type=float,default=75.)
    parser.add_argument("--maximum",type=float,default=480.);parser.add_argument("--celsius",type=float,default=56.)
    args=parser.parse_args()
    meter=Meter();rows=[];start=time.perf_counter()
    while True:
        time.sleep(3)
        elapsed=time.perf_counter()-start
        row=meter.read()
        rows.append({"seconds":round(elapsed,2),**row})
        recent=[r["zone_celsius"] for r in rows[-5:] if "zone_celsius" in r]
        if elapsed>=args.minimum and (not recent or (len(recent)>=5 and statistics.mean(recent)<=args.celsius)):break
        if elapsed>=args.maximum:break
    meter.close()
    args.record.parent.mkdir(exist_ok=True,parents=True)
    args.record.write_text(json.dumps(rows,separators=(",",":")),encoding="utf-8")
    print("Starting conditions",rows[-1],flush=True)
if __name__=="__main__":main()