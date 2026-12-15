"""Сборка звука зала и стадиона. Python 3.13, numpy, scipy, soundfile, requests.

Файлы из кеша в build/arena проверяются так же, как при новой загрузке.
Источники и описания условий использования перечислены в docs/ARENA.md.
"""
import hashlib
from pathlib import Path

import numpy as np
import requests
import soundfile as sf
from scipy import signal

ROOT = Path(__file__).resolve().parents[2]
CACHE = ROOT / "build" / "arena"
RATE = 48000
ASSETS = {
    # Файл Freesound, id автора, SHA-256 публичной HQ-копии, CC0 1.0.
    452840: (1730795, "6b16ce598c98db9f567702cc17445ec92ca9af1448e23eb030f409294c312fb1"),
    113698: (190760, "0abbf6108b66c93ec29c594e9a98c11d992e4d3e1cd4519de6a4ab70a0655a36"),
    494352: (1402315, "b5b88913f70fa84ae1235d0c944d3ceee4894a18bf04dc20dbc1c774a1a6dc95"),
    538422: (11966684, "1bc56409d3439a16fd54bc8fa83affb7e2bc69519b15ac49979d924e895910bf"),
}


def read(index):
    owner, digest = ASSETS[index]
    path = CACHE / f"{index}.mp3"
    if not path.exists():
        url = f"https://cdn.freesound.org/previews/{index // 1000}/{index}_{owner}-hq.mp3"
        reply = requests.get(url, timeout=60)
        reply.raise_for_status()
        path.write_bytes(reply.content)
    if hashlib.sha256(path.read_bytes()).hexdigest() != digest:
        raise ValueError(f"{path} differs from the verified CC0 recording")
    audio, rate = sf.read(path, always_2d=True)
    if rate != RATE:
        audio = signal.resample_poly(audio, RATE, rate, axis=0)
    return audio


def level(x, db):
    return x * 10 ** (db / 20) / np.sqrt(np.mean(x ** 2))


def band(x, low, high):
    sos = signal.butter(3, [low, high], btype="bandpass", fs=RATE, output="sos")
    return signal.sosfilt(sos, x, axis=0)


def loop(x, overlap):
    # Сшивка некоррелированных источников с постоянной мощностью.
    n = round(RATE * overlap)
    phase = np.linspace(0, np.pi / 2, n)[:, None]
    mid = x[n:].copy()
    mid[-n:] = mid[-n:] * np.cos(phase) + x[:n] * np.sin(phase)
    return mid


def render(name, x, target):
    output = ROOT / "audio" / (name + ".ogg")
    output.parent.mkdir(exist_ok=True)
    x = .72 * np.tanh(level(x, target) / .77)
    # libsndfile 1.2.2 на Windows выделяет фрагмент на стеке при записи OGG.
    with sf.SoundFile(output, "w", RATE, 2, format="OGG", subtype="VORBIS") as result:
        for start in range(0, len(x), 8192):
            result.write(x[start:start+8192])
    result, rate = sf.read(output, always_2d=True)
    peak = np.max(np.abs(result))
    rms = np.sqrt(np.mean(result ** 2))
    print(name, f"{len(result) / rate:.2f} s, peak {20*np.log10(peak):.2f}, RMS {20*np.log10(rms):.2f} dBFS")
    if len(result) != len(x) or peak > .98:
        raise ValueError("Check clipping or length after Vorbis export")
    if name != "whistle":
        # Скачок на стыке не должен быть больше обычных атак внутри петли.
        jump = np.max(np.abs(result[0] - result[-1]))
        if jump > np.quantile(np.abs(np.diff(result, axis=0)), .999):
            raise ValueError("Check the loop point")


def build():
    CACHE.mkdir(parents=True, exist_ok=True)
    theatre = band(read(452840), 96, 15500)
    render("applause", loop(theatre[RATE:RATE*18], 1.), -18.5)

    # Встречные отклики секторов в разном темпе и редкие всплески крика.
    # Из стадионной записи №494352 взят только рёв после гола.
    reaction = band(read(494352)[round(5.18*RATE):round(8.42*RATE)], 137, 5600)
    roar = band(read(113698), 67, 12000)
    base = loop(roar, .55)
    layer = loop(theatre[RATE:RATE*20], 1.)
    n = len(layer)
    bed = level(layer, -23.8)
    for count, db, delay in [(4, -19.2, 1.25), (3, -21.2, 3.2), (5, -24.0, 9.5)]:
        pitched = signal.resample(base, n // count, axis=0)
        if count % 2:
            pitched = pitched[:, ::-1]
        bed += level(np.roll(np.tile(pitched, (count, 1)), round(delay*RATE), axis=0), db)
    for sec, speed, db in [(1.2, .92, -20.5), (8.5, 1.0, -22.2), (13.7, .83, -21.6)]:
        clip = signal.resample(reaction, round(len(reaction)/speed), axis=0)
        clip *= signal.windows.tukey(len(clip), .36)[:,None]
        start = round(sec*RATE)
        bed[start:start+len(clip)] += level(clip, db)
    render("arena", bed, -16.55)

    # Короткий свисток с разнесёнными отражениями под кровлей.
    whistle = signal.resample_poly(read(538422)[:, 0], 109, 100)
    tail = np.zeros((round(1.13*RATE), 2))
    for ch in range(2):
        for delay, gain in [(0., .91), (.064 + .009*ch, .18), (.147 - .021*ch, .135), (.293+.03*ch, .057), (.44-.014*ch, .031)]:
            j = round(delay * RATE)
            tail[j:j+len(whistle),ch] += gain*whistle
    render("whistle", band(tail, 700, 8400), -22.8)


if __name__ == "__main__":
    build()
