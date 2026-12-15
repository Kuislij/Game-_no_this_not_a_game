"""Build the cat's foley and outdoor loop. Credits and CC0 pages in docs/CAT.md."""
from pathlib import Path
import hashlib
import subprocess
import urllib.request

import numpy as np
from scipy import signal
from scipy.interpolate import CubicSpline
import soundfile as sf

ROOT = Path(__file__).resolve().parents[2]
CACHE = ROOT / 'build' / 'cat_foley'
DEST = ROOT / 'audio'
SR = 44100
RNG = np.random.default_rng(591)
OGA = "https://opengameart.org/sites/default/files/"
SOURCES = {
    'tuberatanka.wav': ('https://slapalert.com/assets/sounds/cat-meow.ea8154f6.wav',
                        'ea8154f6dbdbbeabf6a5ea0f457a6c9925760a50d5388327efdc78beb4a13ab4'),
    'qubodup-snow_steps_dry_0.7z': (OGA + 'qubodup-snow_steps_dry_0.7z',
                                    '44b2ead054a341bfa80842fdee85d2fc8a2da1ee202daf4ef114ca7a944fd329'),
    'rustling.ogg': (OGA + 'rustling.ogg',
                     '897c0937041afdf3581427b80a7546f99d219d0008e12ff5500c2afdfa4b7a1e'),
}


def sources():
    CACHE.mkdir(exist_ok=True, parents=True)
    DEST.mkdir(exist_ok=True)
    for name, (url, digest) in SOURCES.items():
        path = CACHE / name
        if not path.exists():
            urllib.request.urlretrieve(url, path)
        if hashlib.sha256(path.read_bytes()).hexdigest() != digest:
            raise ValueError(f'Check original and license of {name} before using a new version')
    subprocess.run(['tar', '-xf', 'qubodup-snow_steps_dry_0.7z',
                    *(snow_path(i) for i in range(1, 5))], cwd=CACHE, check=True)


def snow_path(take):
    return f'qubodup-snow_steps_dry/snow_step_dry-{take:02d}.flac'


def read(path, start, end, rate=1.0):
    data, hz = sf.read(CACHE / path, always_2d=True)
    mono = data[round(start*hz):round(end*hz)].mean(axis=1)
    return signal.resample_poly(mono, SR, round(rate*hz))


def filter_band(x, lo, hi):
    return signal.sosfilt(signal.butter(3, [lo, hi], btype='bandpass', fs=SR, output='sos'), x)


def fade(x, attack, release):
    a, r = round(attack*SR), round(release*SR)
    x[:a] *= np.sin(np.linspace(0, np.pi / 2, a))**2
    x[-r:] *= np.cos(np.linspace(0, np.pi / 2, r))**2
    return x


def rms(x):
    return np.sqrt(np.mean(x*x))


def save(name, x, peak):
    x = x*(peak/np.max(np.abs(x)))
    path = DEST / (name+'.ogg')
    # libvorbis uses stack space proportional to each submitted buffer on Windows.
    channels = x.shape[1] if x.ndim > 1 else 1
    with sf.SoundFile(path, 'w', samplerate=SR, channels=channels, subtype='VORBIS') as f:
        for i in range(0, len(x), 4096):
            f.write(x[i:i+4096])
    y, hz = sf.read(path)
    print(f'{name:10s} {len(y)/hz:.3f}s  peak {20*np.log10(abs(y).max()):.1f} dBFS  rms {20*np.log10(rms(y)):.1f} dBFS')


def foley():
    # Keep the natural pitch curve but give the adult cat a slightly lower register.
    mew = fade(filter_band(read('tuberatanka.wav', 0, 1.07, .956), 165, 9200), .009, .155)
    save('meow', mew, .376)
    footsteps()
    # A quiet first flick, then a wider stroke sweeping over the lens.
    swish = fade(filter_band(read('rustling.ogg', 2.26, 3.60, .89), 197, 11600), .091, .285)
    stroke = fade(filter_band(read('rustling.ogg', 5.13, 6.09, 1.19), 310, 8680), .09, .187)
    swish[:len(stroke)] += .24*stroke
    swish = np.tanh(.37*swish/np.quantile(np.abs(swish),.99))
    pan = .71+.21*np.sin(np.linspace(-np.pi/2, np.pi/2, len(swish)))
    save('fabric', np.c_[swish*pan, swish*(1.42-pan)], .248)


def shaped(source, lo, hi):
    wave = filter_band(source, lo, hi)
    return wave / max(1e-8, rms(wave))


def timeline(seconds):
    return np.arange(round(seconds*SR))/SR


def footsteps():
    # Each step comes from a distinct take. Thin out the boot thump, retain
    # the tiny dry crackles and let the paw finish with a soft sweep.
    for name, take, start, end, rate, peak in [
        ('step', 3, .003, .286, 1.35, .065),
        ('step2', 1, .0, .296, 1.27, .061),
        ('step3', 2, .039, .387, 1.48, .069),
        ('step4', 4, .005, .333, 1.38, .062),
    ]:
        src = read(snow_path(take), start, end, rate)
        t = np.arange(len(src))/SR
        pad = .63*shaped(src, 184, 707)
        crust = .38*shaped(src, 720, 2060)
        powder = .39*shaped(src, 2110, 7100)
        step = (pad+crust)*np.exp(-t*2.9)+powder*np.exp(-t*1.6)
        grains = np.random.default_rng(591+take).normal(size=len(t))
        scatter = .23*shaped(grains, 810, 3470)+.21*shaped(grains, 3630, 7520)
        step += scatter*np.exp(-((t-.075-.006*take)/.053)**2)
        save(name, fade(np.tanh(.37*step), .024, .077), peak)

    # The forepaws take weight a moment before the hind paws. Keep it
    # material-neutral so a landing also works on the ledge and in the theatre.
    landing = np.zeros_like(timeline(.362))
    for take, delay, rate, gain in [(1, 0., 1.17, 1.), (4, .085, 1.29, .57)]:
        src = read(snow_path(take), .01, .345, rate)
        t = np.arange(len(src))/SR
        weight = shaped(src, 109, 283)+.50*shaped(src, 304, 756)
        weight += .28*shaped(src, 825, 2480)
        start = round(delay*SR)
        landing[start:start+len(t)] += gain*fade(weight*np.exp(-6.*t), .009, .083)
    save('landing', np.tanh(landing*.24), .132)

    # A quiet, padded contact, with the fabric sliding after compression.
    fabric = read('rustling.ogg', 2.393, 2.665, 1.19)
    t = np.arange(len(fabric))/SR
    contact = shaped(fabric, 161, 467)*np.exp(-10*t)
    contact += .50*shaped(fabric, 482, 1260)*np.exp(-9*t)
    contact += .38*shaped(fabric, 1370, 4440)*np.exp(-6*t)
    save('seat', fade(np.tanh(contact*.39), .015, .096), .062)

    # Inharmonic brass modes, followed by two faint clicks from the strap eyelet.
    rng = np.random.default_rng(591)
    t = timeline(.331)
    strike = np.zeros_like(t)
    for delay, gain, detune in [(0., .63, .942), (.043, 1., 1.), (.119, .34, 1.082)]:
        u = np.maximum(0., t-delay)
        body = shaped(rng.normal(size=len(t)), 520, 3780)*np.exp(-u*131.)
        for hz, strength, decay in [(1227, .30, 42), (2125, .25, 30), (3049, .30, 37),
                                    (3527, .22, 38), (4369, .14, 53), (5770, .11, 61)]:
            body += strength*np.sin(2*np.pi*hz*detune*u)*np.exp(-u*decay)
        strike += gain*body*(1.-np.exp(-u*2900.))
    save('jingle', fade(np.tanh(strike*.63), .002, .092), .052)


def wind(seconds=32):
    # Periodic noise in frequency space and periodic cubic envelopes avoid hard
    # loop edits. Low frequencies are correlated, higher eddies spread in stereo.
    n = seconds * SR
    hz = np.fft.rfftfreq(n, 1/SR)
    t = np.arange(n)/SR

    def shape(count):
        v = RNG.uniform(0, 1, count)
        return CubicSpline(np.linspace(0, seconds, count+1), np.r_[v, v[0]],
                           bc_type='periodic')(t)

    def air(mid, width):
        spectrum = RNG.normal(size=len(hz))+1j*RNG.normal(size=len(hz))
        spectrum *= np.exp(-.5*((hz-mid)/width)**2) * (1.-np.exp(-(hz/61)**4))
        x = np.fft.irfft(spectrum)
        return x/rms(x)

    gust = shape(8)
    body = (.56+.34*gust)*air(145, 92) + (.16+.29*shape(12))*air(339, 131)
    whistle = .079*air(547, 21)*gust + .093*air(423, 16)*shape(6)
    channels = []
    for side in (-1, 1):
        eddies = (.20+.29*shape(13))*air(261, 177)
        leaves = (.063+.068*shape(26))*air(1250, 661) + .049*air(3610, 1230)
        x = body+whistle+eddies+leaves*(.66+.54*gust)
        channels.append(x*(.94+.16*side*(gust-.5)))
    save('wind', np.stack(channels, axis=1), .168)


if __name__ == '__main__':
    sources()
    foley()
    wind()


