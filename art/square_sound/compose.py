"""Render the theatre exterior. Run with Python 3, NumPy, soundfile and SciPy.
Sources, author links and processing notes are in docs/SQUARE_SOUND.md.
Only the final Ogg files belong in the project. All source WAVs stay in a cache.
"""
import argparse
import hashlib
from pathlib import Path
import tempfile
from urllib.parse import quote
from urllib.request import urlopen

import numpy as np
from scipy import signal
import soundfile as sf

RATE = 32000
BANK = "https://bigsoundbank.com/UPLOAD/bwf-en/"
VSCO = "https://raw.githubusercontent.com/sgossner/VSCO-2-CE/master/Strings/"
RECORDINGS = {
    "2969.wav": "6c171f711cfef9102686cfe39a2bc86f94ebeeeb9f9a1237161820c1e82a25af",
    "2890.wav": "f15f009448bcc79f0a72a080e5cd1a6dd791004bb81fd4ced34a1a562d7f02dd",
    "3363.wav": "4e1ac25a697a1ea7ef913ab21fba280683ca36a82156c62576551819b7896275",
    "1104.wav": "83083dc075bac4a17955604f096dd07db40a048cd3ea1ab0aebdd84e93d17ef6",
    "0146.wav": "9b62b250ca33821b2f26b1f16f48cef813a9646f476f2c4854766fa25928b808",
    "0155.wav": "1de928c282f3c306b93b167c184ab7d2df32ebf88aae3387c60bb2d9c6e3f0f8",
    "Solo Violin/Arco Vib/LLVln_ArcoVib_A4_p.wav": "0d05607b46b78690893006d5aa7923ac304c7fb497df1e96536dc88ac5ac487f",
    "Solo Violin/Arco Vib/LLVln_ArcoVib_E5_p.wav": "c60c3bcfc64ea00ebf8d97b16f2876c892393839a017a945c5e557359b6369a4",
    "Solo Violin/Pizz/LLVln_Pizz_A4_p_RR1.wav": "43bc6f4e22da0bbb56de421f97f2c609df9193036b126c581df8e37303e795e0",
    "Cello Section/susvib/susvib_A2_v1_1.wav": "c97a003184fdcb153d6b6c0bae8d82a90592a1b04b06bd7caaeda8b9776d5284",
    "Harp/KSHarp_D4_mf.wav": "ebfde8aab4411019e37e3426f4dd88d6a52a38c2d0261d7f10ec63d8ff584dc7",
}


def source(cache, name):
    local = cache / Path(name).name
    if "/" in name and not local.exists():
        # Reuse the verified files downloaded for the game's score when available.
        saved = Path(tempfile.gettempdir()) / "murshrut-vsco2" / local.name
        if saved.exists():
            local = saved
    if not local.exists():
        url = (VSCO if "/" in name else BANK) + quote(name)
        with urlopen(url, timeout=60) as response:
            data = response.read()
        if hashlib.sha256(data).hexdigest() != RECORDINGS[name]:
            raise ValueError(f"Unexpected download for {name}")
        local.write_bytes(data)
    if hashlib.sha256(local.read_bytes()).hexdigest() != RECORDINGS[name]:
        raise ValueError(f"Unexpected contents of {local}")
    y, rate = sf.read(local, always_2d=True)
    return signal.resample_poly(y.mean(axis=1), RATE, rate)


def db(gain):
    return 20 * np.log10(np.maximum(1e-10, gain))


def rms(y):
    return np.sqrt(np.mean(y * y))


def band(y, lo, hi):
    return signal.sosfilt(signal.butter(3, (lo, hi), btype="bandpass", fs=RATE, output="sos"), y)


def cut(y, start, duration, ratio=1.):
    at = RATE * start + np.arange(round(duration * RATE)) * ratio
    if at[-1] >= len(y):
        raise ValueError((start, duration, len(y) / RATE))
    return np.interp(at, np.arange(len(y)), y)


def level(y, gain=1.):
    return gain * y / rms(y)


def blend(y, seconds):
    # Equal power splice. Leave the last and first samples consecutive.
    n = round(seconds * RATE)
    a = np.linspace(0, np.pi / 2, n)
    return np.concatenate([y[n:-n], y[-n:] * np.cos(a) + y[:n] * np.sin(a)])


def envelope(duration, attack, release):
    t = np.arange(round(RATE * duration)) / RATE
    return np.sin(np.minimum(1, t / attack) * np.pi / 2) ** 2 * np.sin(
        np.minimum(1, (t[-1] - t) / release) * np.pi / 2) ** 2


def echo(y, seconds, falloff, first):
    # Reflected sound continues through the loop point.
    rng = np.random.default_rng(1168)
    t = np.arange(round(seconds * RATE)) / RATE
    ir = rng.normal(size=len(t)) * np.exp(-falloff * t)
    ir[t < first] = 0
    ir /= np.linalg.norm(ir)
    z = signal.fftconvolve(y, ir)
    z[:len(ir) - 1] += z[len(y):]
    return z[:len(y)]


def render(folder, name, y, target, loop=True):
    # Leave headroom for several nearby walkers in addition to the score.
    y = level(y - y.mean(), 10 ** (target / 20))
    y = .72 * np.tanh(y / .72)
    path = folder / (name + ".ogg")
    with sf.SoundFile(path, "w", samplerate=RATE, channels=1 if y.ndim == 1 else y.shape[1],
                      format="OGG", subtype="VORBIS") as stream:
        for start in range(0, len(y), 4096):
            stream.write(y[start:start + 4096])
    x, rate = sf.read(path, always_2d=True)
    join = np.max(abs(x[0] - x[-1]))
    peak = db(abs(x).max())
    loudness = db(rms(x))
    print(f"{name:12s} {len(x)/RATE:6.2f} s   RMS {loudness:5.1f} dBFS   "
          f"peak {peak:5.1f} dBFS   boundary {db(join):5.1f} dBFS")
    if len(x) != len(y) or rate != RATE or peak > -2 or abs(loudness - target) > 1.4:
        raise ValueError(path)
    if loop and join > max(.016, 4.5 * rms(np.diff(x, axis=0))):
        raise ValueError(f"Check loop boundary of {name}")


def entrance(cache, folder):
    # Layer disjoint groups so that the crowd has phrases but no clear dialogue.
    talk = source(cache, "2969.wav")
    layers = []
    for start, ratio, level_db in ((25.31, .974, 0), (59.02, 1.027, -1.6), (93.64, .918, -2.3)):
        raw = cut(talk, start, 32, ratio)
        layers.append(level(band(raw, 152, 1740), 10 ** (level_db / 20)))
    t = np.arange(len(layers[0])) / RATE
    group = sum(y * (.73 + .24 * np.cos(t * (.94 + i * .12) + 2.45 * i))
                for i, y in enumerate(layers))
    group = blend(group, 2.5)
    washed = echo(group, 1.1, 5.2, .043)
    voices = group + level(washed, .52 * rms(group)) + .24 * np.roll(group, 3487)
    render(folder, "foyer", voices, -23.)


def boots(cache, folder):
    heel = source(cache, "3363.wav")
    powder = source(cache, "2890.wav")
    coat = source(cache, "1104.wav")
    heel_peaks = [10.6, 11.44, 13.32, 14.22, 15.22, 16.04]
    powder_peaks = [5.32, 8.96, 11.32, 14.96, 17.32, 19.66]
    cloth_peaks = [1.54, 2.68, 3.60, 4.64, 5.96, 7.32]
    for i, (h, p, c) in enumerate(zip(heel_peaks, powder_peaks, cloth_peaks)):
        rush = 1.05 + .066 * (i % 3)
        mass = band(cut(heel, h - .058, .23, .79), 81, 1350)
        mass = level(mass) * envelope(.23, .014, .09)
        mass = np.tanh(.32 * mass)
        t = np.arange(len(mass)) / RATE
        mass += .081 * np.sin(t * (812 - i * 27)) * np.exp(-33 * abs(t - .058))
        snow = band(cut(powder, p - .126, .42, rush), 260, 4880)
        snow = level(snow) * envelope(.42, .037, .23)
        cloth = band(cut(coat, c - .19, .45, .8 + .044 * i), 420, 5020)
        cloth = level(cloth) * envelope(.45, .10, .16)
        body = np.zeros(round(RATE * .55))
        body[:len(mass)] += level(mass)
        body[:len(snow)] += snow * (.87 + .11 * (i % 2))
        body[-len(cloth):] += cloth * (.12 + .04 * (i % 3))
        body *= envelope(.55, .013, .086)
        render(folder, f"boot{i + 1}", body, -25., False)


def wind(cache, folder):
    gust = source(cache, "0146.wav")
    whistle = source(cache, "0155.wav")
    fabric = source(cache, "1104.wav")
    a = level(band(cut(gust, 13., 23.8), 170, 5900))
    b = level(band(cut(gust, 54.45, 23.8), 240, 4600))
    v = level(band(cut(whistle, 9.85, 23.8), 220, 720))
    left = .88 * a + .52 * b + .156 * v
    right = .50 * a + .89 * b + .143 * np.roll(v, 21)
    # A scarf flicks at the edge of the frame in a few of the gusts.
    for i, start in enumerate([2.6, 6.42, 13.27, 21.82]):
        f = cut(fabric, [.27, 3.33, 5.68, 1.25][i], .86, .51)
        f = level(band(f, 210, 4750)) * envelope(.86, .18, .34)
        w = slice(round(start * RATE), round(start * RATE) + len(f))
        left[w] += f * [.56, .12, .70, .29][i]
        right[w] += f * [.23, .53, .42, .71][i]
    render(folder, "draft", np.column_stack([blend(y, 1.8) for y in (left, right)]), -22.)


def tune(cache, folder):
    keys = [69, 76, 69, 57, 62]
    samples = [source(cache, name) for name in RECORDINGS if "/" in name]
    samples = [x[max(0, np.argmax(abs(x) > abs(x).max() * .025) - 48):] for x in samples]
    voice = np.zeros(round(RATE * 27.5))
    # Tuning A and fragmentary D-major figures answer the park violin.
    phrases = [
        (3, .25, 50, 3.36, .29), (0, .84, 69, 2.46, .57),
        (4, 3.15, 62, 1.94, .30), (4, 3.56, 69, 1.75, .21),
        (2, 5.62, 69, .65, .41), (2, 6.05, 74, .55, .32),
        (1, 6.77, 76, 1.06, .48), (1, 7.89, 74, 1.86, .56),
        (3, 10.74, 57, 2.33, .35), (0, 11.68, 69, 1.98, .51),
        (0, 13.91, 69, 1.33, .32), (3, 14.88, 52, 1.84, .32),
        (4, 17.52, 62, 2.56, .31), (4, 18.06, 69, 2.34, .27),
        (1, 19.68, 74, 1.07, .49), (1, 20.71, 76, 1.17, .50),
        (0, 21.93, 69, 3.21, .62), (3, 22.09, 50, 3.36, .32),
        (2, 26.34, 69, .73, .37)]
    for inst, start, midi, duration, gain in phrases:
        fragment = cut(samples[inst], 0., duration, 2 ** ((midi - keys[inst]) / 12))
        legato = inst not in (2, 4)
        line = level(fragment) * gain * envelope(duration, .28 if legato else .004, .36)
        j = round(start * RATE)
        voice[j:j + len(line)] += line
    hall = echo(voice, 2.87, 2.32, .015)
    through_wall = band(voice + level(hall, rms(voice) * 1.24), 95, 1060)
    render(folder, "tuning", through_wall, -24.)


if __name__ == "__main__":
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--cache", type=Path, default=Path(tempfile.gettempdir()) / "murshrut-square")
    p.add_argument("--out", type=Path, default=Path(__file__).resolve().parents[2] / "memory/opera/square_sound")
    args = p.parse_args()
    args.cache.mkdir(parents=True, exist_ok=True)
    args.out.mkdir(parents=True, exist_ok=True)
    for task in (entrance, boots, wind, tune):
        task(args.cache, args.out)
