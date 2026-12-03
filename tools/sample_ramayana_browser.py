"""Read only test browser PIDs received from its own DevTools session."""
import json
import sys
import psutil
from ramayana_energy import Meter

meter=Meter()

for line in sys.stdin:
    entries=json.loads(line)
    buckets={}
    for entry in entries:
        pid,kind=(entry["id"],entry["type"]) if isinstance(entry,dict) else (entry,"browser group")
        try:
            proc=psutil.Process(pid)
            memory=proc.memory_info()
            times=proc.cpu_times()
            bucket=buckets.setdefault(kind,[0,0,0.0,0])
            bucket[0]+=memory.rss
            bucket[1]+=getattr(memory,"private",getattr(memory,"private_usage",0))
            bucket[2]+=times.user+times.system
            bucket[3]+=1
        except (psutil.NoSuchProcess,psutil.AccessDenied):
            continue
    print(json.dumps({"processes":sum(x[3] for x in buckets.values()),
      "working_set_bytes":sum(x[0] for x in buckets.values()),
      "private_bytes":sum(x[1] for x in buckets.values()),"cpu_seconds":sum(x[2] for x in buckets.values()),
      "by_type":buckets,"platform":meter.read()}),flush=True)
meter.close()
