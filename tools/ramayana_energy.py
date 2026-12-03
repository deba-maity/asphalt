"""Read optional Windows platform telemetry through the standard PDH API, without a driver."""
import ctypes as ct
import json
import math
import os
import time
from ctypes import wintypes as wt

class Value(ct.Structure):
    _fields_=[("status",wt.DWORD),("value",ct.c_double)]

class Meter:
    def __init__(self):
        self.query=wt.HANDLE()
        self.counters={}
        if os.name!="nt":return
        self.pdh=ct.WinDLL("pdh.dll")
        pdh=self.pdh
        pdh.PdhOpenQueryW.argtypes=[wt.LPCWSTR,ct.c_size_t,ct.POINTER(wt.HANDLE)]
        pdh.PdhAddEnglishCounterW.argtypes=[wt.HANDLE,wt.LPCWSTR,ct.c_size_t,ct.POINTER(wt.HANDLE)]
        pdh.PdhCollectQueryData.argtypes=[wt.HANDLE]
        pdh.PdhCloseQuery.argtypes=[wt.HANDLE]
        pdh.PdhExpandWildCardPathW.argtypes=[wt.LPCWSTR,wt.LPCWSTR,wt.LPWSTR,ct.POINTER(wt.DWORD),wt.DWORD]
        pdh.PdhGetFormattedCounterValue.argtypes=[wt.HANDLE,wt.DWORD,ct.POINTER(wt.DWORD),ct.POINTER(Value)]
        if pdh.PdhOpenQueryW(None,0,ct.byref(self.query)):return
        counters={"system_cpu_percent":r"\Processor(_Total)\% Processor Time",
                  "system_cpu_mhz":r"\Processor Information(_Total)\Processor Frequency",
                  "package_watts":r"\Energy Meter(RAPL_Package0_PKG)\Power",
                  "graphics_watts":r"\Energy Meter(RAPL_Package0_PP1)\Power",
                  "cores_watts":r"\Energy Meter(RAPL_Package0_PP0)\Power",
                  "dram_watts":r"\Energy Meter(RAPL_Package0_DRAM)\Power"}
        pattern=r"\Thermal Zone Information(*)\High Precision Temperature"
        n=wt.DWORD()
        pdh.PdhExpandWildCardPathW(None,pattern,None,ct.byref(n),0)
        if n.value:
            buf=ct.create_unicode_buffer(n.value)
            if not pdh.PdhExpandWildCardPathW(None,pattern,buf,ct.byref(n),0):
                paths=[s for s in buf[:].split("\0") if s and "(_total)" not in s.lower()]
                if paths:
                    self.zone=paths[0]
                    counters["zone_celsius"]=self.zone
                    counters["passive_limit_percent"]=self.zone.rsplit("\\",1)[0]+r"\% Passive Limit"
        for name,path in counters.items():
            handle=wt.HANDLE()
            if pdh.PdhAddEnglishCounterW(self.query,path,0,ct.byref(handle))==0:self.counters[name]=handle
        pdh.PdhCollectQueryData(self.query)

    def read(self):
        if not self.query or self.pdh.PdhCollectQueryData(self.query):return {}
        result={}
        for name,handle in self.counters.items():
            value=Value()
            status=self.pdh.PdhGetFormattedCounterValue(handle,0x8200,None,ct.byref(value))
            if status or value.status not in (0,1) or not math.isfinite(value.value):continue
            number=value.value
            if name.endswith("_watts"):number/=1000.
            elif name=="zone_celsius":number=number/10.-273.15
            result[name]=round(number,3)
        return result

    def close(self):
        if self.query:
            self.pdh.PdhCloseQuery(self.query)
            self.query=wt.HANDLE()

if __name__=="__main__":
    meter=Meter()
    for _ in range(3):
        time.sleep(1)
        print(json.dumps(meter.read()),flush=True)
    meter.close()