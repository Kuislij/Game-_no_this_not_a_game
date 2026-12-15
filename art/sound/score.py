"""Original music for Murshrut. Run at project root with Python, numpy, scipy, soundfile.
The individual WAV samples are from Versilian Studios VSCO 2 CE (CC0)."""
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
import tempfile, urllib.request, urllib.parse
import numpy as np
import soundfile as sf
from scipy import signal

HZ = 44100
BASE = 'https://raw.githubusercontent.com/sgossner/VSCO-2-CE/master/Strings/'
CACHE = Path(tempfile.gettempdir()) / 'murshrut-vsco2'
CACHE.mkdir(exist_ok=True)
samples = {}
assets = {
    'v': ('Solo Violin/Arco Vib/LLVln_ArcoVib_{}_p.wav', {'A3':57,'E4':64,'A4':69,'C5':72,'E5':76,'A5':81}),
    's': ('Violin Section/susVib/VlnEns_susVib_{}_v1.wav', {'A2':57,'D3':62,'A3':69,'C4':72}),
    'c': ('Cello Section/susvib/susvib_{}_v1_1.wav', {'C1':36,'B1':47,'D2':50,'A2':57}),
    'h': ('Harp/KSHarp_{}_mf.wav', {'A2':45,'C3':48,'D4':62,'A4':69,'C5':72,'B5':83}),
    'p': ('Solo Violin/Pizz/LLVln_Pizz_{}_p_RR1.wav', {'A4':69,'E5':76}),
}

def fetch(arg):
    name, file, key, midi = arg
    local = CACHE / file.split('/')[-1]
    if not local.exists():
        urllib.request.urlretrieve(BASE + urllib.parse.quote(file), local)
    y, rate = sf.read(local, always_2d=True)
    if rate != HZ:
        y = signal.resample(y, int(len(y)*HZ/rate))
    y /= abs(y).max()
    y = y[max(0,np.argmax(abs(y[:,0])>.035)-1200):]
    if y.shape[1] == 1: y = np.tile(y,(1,2))
    samples[name,midi] = y[:HZ*6]
    print(name,key,len(y)/HZ,rate)

def render(name,seconds,notes,volume=.58,loop=False):
    data = np.zeros((int(HZ*seconds),2))
    for ins,start,key,length,gain in notes:
        root = min(assets[ins][1].values(), key=lambda k:abs(k-key))
        raw = samples[ins,root]
        x = np.arange(int(length*HZ))*2**((key-root)/12)
        x = x[x<len(raw)-1]
        y = np.column_stack([np.interp(x,np.arange(len(raw)),v) for v in raw.T])
        t = np.arange(len(y))/HZ
        attack = .006 if ins in 'ph' else .115
        env = np.clip(t/attack,0,1)*np.clip((t[-1]-t)/min(.26,length*.37),0,1)
        w = (np.arange(len(y))+round(start*HZ))%len(data)
        data[w] += y*env[:,None]*gain
    # Diffuse room reflections and first bounces.
    rng = np.random.default_rng(108)
    t = np.arange(HZ*2)/HZ
    for channel in range(2):
        impulse = rng.normal(size=len(t))*np.exp(-3.2*t)*.004
        impulse[:1300]=0
        impulse[2579+172*channel]=.15
        impulse[3852-112*channel]=.11
        tail = signal.fftconvolve(data[:,channel],impulse)
        data[:,channel]+=tail[:len(data)]
        if loop:
            data[:len(tail)-len(data),channel]+=tail[len(data):]
    if not loop:
        data[-HZ:] *= np.linspace(1.,0.,HZ)[:,None]
    data *= volume/abs(data).max()
    with sf.SoundFile('audio/'+name+'.ogg', 'w', samplerate=HZ, channels=2, format='OGG',subtype='VORBIS') as f:
        for j in range(0,len(data),4096):
            f.write(data[j:j+4096])

if __name__ == '__main__':
    with ThreadPoolExecutor(5) as pool:
        list(pool.map(fetch,[(ins,fmt.format(k),k,m) for ins,(fmt,keys) in assets.items() for k,m in keys.items()]))
    render('string',4.2,[('p',.04,69,2,.8),('p',.64,76,2,.4)],.33)
    render('violin',8,[('v',.22,69,2.1,.69),('v',2,74,1.1,.72),('v',2.92,76,.73,.6),('v',3.44,78,2.9,.76),('h',3.48,62,3,.44),('s',3.43,69,3,.36)],.49)
    render('solo',6.25,[('c',0,43,2.1,.64),('s',0,59,1.94,.45),('v',0,74,.91,.85),('v',.65,79,.62,.86),('v',1.11,78,.63,.88),('v',1.56,76,.61,.8),('c',1.82,45,2.13,.65),('s',1.82,61,2.13,.61),('s',1.85,69,2.10,.51),('v',1.94,73,.78,.9),('v',2.47,76,.63,.94),('v',2.86,81,1.09,1)]+[('h',1.81+i*.16,k,2.1-i*.16,.69) for i,k in enumerate([45,52,59,61,64,69,73,76,81])],.68)
    notes=[]
    for bar,(bass,third,melody) in enumerate([(38,54,[69,74,76,78]),(35,50,[74,69]),(31,47,[71,74,78]),(33,49,[76]),(38,54,[78,81,76,74]),(30,45,[73,69]),(31,47,[71,78,76]),(33,49,[73,69])]):
        at=bar*5.25
        notes.extend([('c',at,bass,4.7,.19),('s',at+.3,third+12,3.8,.086)])
        for i,k in enumerate([bass+12,bass+19,third+12,bass+19]):
            notes.append(('h',at+i*.87,k,3.8,.23))
        for i,k in enumerate(melody):
            notes.append(('h',at+.875+i*.877,k,3.5,.55 if i==0 else .38))
    render('winter',42,notes,.365,True)
    render('hall',13,[('s',i,k,4,.1) for i,k in [(0,57),(2,64),(5,69),(8,73),(10,64)]],.065,True)
    render('finish',15,[('h',i*.66,k,4,.52) for i,k in enumerate([50,57,62,66,69,74,76,78,81,78,76,74])]+[('c',3,38,4,.42),('s',4,66,5,.31),('v',5.51,69,2,.3),('v',7.29,74,4,.53),('p',12.22,86,1.6,.39)],.47)

