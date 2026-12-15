"""Build the four outdoor effects. Credits and CC0 source pages in docs/CAT.md."""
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
                    'qubodup-snow_steps_dry/snow_step_dry-03.flac'], cwd=CACHE, check=True)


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
    # The first soft shush carries the paw, without the heavy heel of a boot.
    paw = read('qubodup-snow_steps_dry/snow_step_dry-03.flac', .012, .289, 1.44)
    paw = filter_band(paw, 535, 10500)
    t = np.arange(len(paw))/SR
    paw = np.tanh(.51*paw/np.quantile(np.abs(paw), .97))
    powder = np.random.default_rng(591).normal(size=len(t))
    powder = filter_band(powder, 2150, 9660)
    paw *= np.exp(-t*5.3)
    paw += .087*powder*(np.exp(-((t-.05)/.024)**2)+.55*np.exp(-((t-.11)/.029)**2))
    save('step', fade(paw, .012, .088), .102)
    # A quiet first flick, then a wider stroke sweeping over the lens.
    swish = fade(filter_band(read('rustling.ogg', 2.26, 3.60, .89), 197, 11600), .091, .285)
    stroke = fade(filter_band(read('rustling.ogg', 5.13, 6.09, 1.19), 310, 8680), .09, .187)
    swish[:len(stroke)] += .24*stroke
    swish = np.tanh(.37*swish/np.quantile(np.abs(swish),.99))
    pan = .71+.21*np.sin(np.linspace(-np.pi/2, np.pi/2, len(swish)))
    save('fabric', np.c_[swish*pan, swish*(1.42-pan)], .248)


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


