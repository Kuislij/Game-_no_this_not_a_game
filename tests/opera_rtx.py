"""Sample WDDM process counters and RTX board telemetry concurrently with tests/opera_pass.gd."""
import ctypes as C
from ctypes import byref
import csv
import json
from pathlib import Path
import statistics
import subprocess
import sys
import time

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / 'build' / 'runs'
OUT.mkdir(exist_ok=True, parents=True)
GODOT = Path(sys.argv[1]) if len(sys.argv)>1 else None
MB = 1024**2
u32, i64, handle = C.c_uint32, C.c_int64, C.c_void_p
pdh = C.WinDLL("pdh")
nv = C.WinDLL("nvml")

class Memory(C.Structure):
    _fields_ = [('total',i64),('free',i64),('used',i64)]

class Util(C.Structure):
    _fields_ = [('gpu',u32),('memory',u32)]

class Value(C.Structure):
    _fields_ = [('code',u32),('value',i64)]

class Entry(C.Structure):
    _fields_ = [('path',C.c_wchar_p),('data',Value)]

def check(code):
    if code:
        raise RuntimeError(hex(code & 0xFFFFFFFF))

class GPU:
    def __init__(self):
        self.dev = handle()
        self.query = handle()
        self.dedicated = handle()
        self.shared = handle()
        check(nv.nvmlInit_v2())
        check(nv.nvmlDeviceGetHandleByIndex_v2(0,byref(self.dev)))
        check(pdh.PdhOpenQueryW(None,0,byref(self.query)))
        for key,dst in [('Dedicated Usage',self.dedicated),('Shared Usage',self.shared)]:
            check(pdh.PdhAddEnglishCounterW(self.query, r"\GPU Process Memory(*)" + "\\" + key,0,byref(dst)))
        self.mem = Memory()
        self.util = Util()

    def counter(self,counter,pid):
        length,count=u32(),u32()
        pdh.PdhGetFormattedCounterArrayW(counter,0x400,byref(length),byref(count),None)
        if length.value==0:
            return None
        buf=C.create_string_buffer(length.value)
        if pdh.PdhGetFormattedCounterArrayW(counter,0x400,byref(length),byref(count),buf):
            return None
        vals=C.cast(buf,C.POINTER(Entry))
        numbers = [vals[i].data.value for i in range(count.value) if vals[i].data.code in (0,1) and vals[i].path.startswith(f"pid_{pid}_")]
        return round(sum(numbers)/MB,2) if numbers else None

    def sample(self,pid):
        check(pdh.PdhCollectQueryData(self.query))
        check(nv.nvmlDeviceGetMemoryInfo(self.dev,byref(self.mem)))
        nv.nvmlDeviceGetUtilizationRates(self.dev,byref(self.util))
        temp,clock=u32(),u32()
        reasons = C.c_uint64()
        power = u32()
        nv.nvmlDeviceGetPowerUsage(self.dev,byref(power))
        nv.nvmlDeviceGetCurrentClocksThrottleReasons(self.dev,byref(reasons))
        nv.nvmlDeviceGetTemperature(self.dev,0,byref(temp))
        nv.nvmlDeviceGetClockInfo(self.dev,0,byref(clock))
        return dict(epoch=time.time(),pid=pid,device_mib=self.mem.used//MB,
                    dedicated_mib=self.counter(self.dedicated,pid),shared_mib=self.counter(self.shared,pid),
                    load=self.util.gpu,temp=temp.value,clock=clock.value,
                    power_w=round(power.value/1000,1),throttle_flags=hex(reasons.value))

gpu=GPU()
for key in sys.argv[2:]:
    out=OUT/key
    out.mkdir(exist_ok=True,parents=True)
    for _ in range(10):
        if gpu.sample(0)['temp']<=65:break
        time.sleep(2)
    args = [str(GODOT), '--path','.', '--windowed','--borderless','--position','1670,875','--resolution','1920x1080',
        '--audio-driver','Dummy','--disable-vsync','--rendering-method','gl_compatibility',
        '--rendering-driver','opengl3','--script','res://tests/opera_pass.gd','--','--frames=runs/'+key,'--skip-frames']
    trace=[]
    begin=time.monotonic()
    with (out/'run.log').open('wb') as log:
        proc=subprocess.Popen(args,cwd=ROOT,stdout=log,stderr=subprocess.STDOUT,creationflags=subprocess.CREATE_NO_WINDOW)
        while proc.poll() is None:
            trace.append(gpu.sample(proc.pid))
            if time.monotonic()-begin > 140:
                proc.terminate()
                proc.wait()
                raise RuntimeError('timeout '+key)
            time.sleep(.20)
    if proc.returncode:
        raise RuntimeError(f'{key}: {proc.returncode}')
    result=json.loads((out/'report.json').read_text(encoding="utf-8"))
    assert result['pid']==proc.pid and result['size']==[1920,1080] and result['audio']=='Dummy'
    assert result['vsync']==0 and '3050' in result['gpu'] and result['method']=='gl_compatibility' and result['at_window']
    times=[t for t in trace if result['start']<=t['epoch']<=result['end']]
    assert times
    with (out/'gpu.csv').open('w',newline='') as csvfile:
        writer=csv.DictWriter(csvfile,fieldnames=times[0].keys())
        writer.writeheader()
        writer.writerows(times)
    summary={}
    for col in ('device_mib','dedicated_mib','shared_mib','load','temp','clock'):
        values=[row[col] for row in times if row[col] is not None]
        if values: summary[col]=[min(values),statistics.median(values),max(values)]
    print(key,len(times),summary,flush=True)
    for section in ('all','front','crowd','jumps','sill'):
        rows=[r for r in result['samples'] if section=='all' or section==('front' if r[0]=='wide' else 'crowd' if r[1]==0 else 'jumps' if r[1]<5 else 'sill')]
        samples=sorted(r[3]/1000. for r in rows)
        print(section,len(samples),round(1000/statistics.mean(samples),1),'FPS',round(statistics.mean(samples),2),'ms',round(samples[int(len(samples)*.95)],2),'p95',statistics.median(r[4] for r in rows),'draws',statistics.median(r[5] for r in rows),'prims',flush=True)
