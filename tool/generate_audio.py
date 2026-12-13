"""Ahto Ocean için özgün müzik ve ses efektlerini üretir.

Tüm sesler bu betikte sentezlenir (örnek/kayıt kullanılmaz), bu yüzden
lisans sorunu yoktur. Çalıştırma: python tool/generate_audio.py
Gereken: numpy, scipy, soundfile (OGG/Vorbis yazımı için).
"""

from __future__ import annotations

import pathlib

import numpy as np
import soundfile as sf
from scipy.signal import butter, lfilter

SR = 32000
ROOT = pathlib.Path(__file__).resolve().parents[1] / "assets" / "audio"
rng = np.random.default_rng(7)


def t_axis(dur: float) -> np.ndarray:
    return np.arange(int(dur * SR)) / SR


def midi(n: float) -> float:
    return 440.0 * 2 ** ((n - 69) / 12)


def env_adsr(n: int, a: float, d: float, s: float, r: float) -> np.ndarray:
    e = np.ones(n) * s
    ai, di, ri = int(a * SR), int(d * SR), int(r * SR)
    ai = max(ai, 1)
    e[:ai] = np.linspace(0, 1, ai)
    if di:
        e[ai : ai + di] = np.linspace(1, s, len(e[ai : ai + di]))
    if ri:
        e[-ri:] *= np.linspace(1, 0, ri)
    return e


def lowpass(x: np.ndarray, hz: float, order: int = 2) -> np.ndarray:
    b, a = butter(order, hz / (SR / 2), "low")
    return lfilter(b, a, x)


def bandpass(x: np.ndarray, lo: float, hi: float) -> np.ndarray:
    b, a = butter(2, [lo / (SR / 2), hi / (SR / 2)], "band")
    return lfilter(b, a, x)


# ---------------------------------------------------------------- enstrümanlar
def marimba(f: float, dur: float) -> np.ndarray:
    t = t_axis(dur)
    x = np.sin(2 * np.pi * f * t) * np.exp(-t * 6)
    x += 0.35 * np.sin(2 * np.pi * f * 4 * t) * np.exp(-t * 22)
    x += 0.15 * np.sin(2 * np.pi * f * 10 * t) * np.exp(-t * 60)
    return x * env_adsr(len(t), 0.003, 0, 1, 0.02)


def bell(f: float, dur: float) -> np.ndarray:
    t = t_axis(dur)
    x = np.sin(2 * np.pi * f * t) * np.exp(-t * 2.2)
    x += 0.4 * np.sin(2 * np.pi * f * 2.76 * t) * np.exp(-t * 4)
    x += 0.2 * np.sin(2 * np.pi * f * 5.4 * t) * np.exp(-t * 8)
    return x * env_adsr(len(t), 0.002, 0, 1, 0.05)


def musicbox(f: float, dur: float) -> np.ndarray:
    t = t_axis(dur)
    x = np.sin(2 * np.pi * f * t) * np.exp(-t * 3.5)
    x += 0.25 * np.sin(2 * np.pi * f * 3 * t) * np.exp(-t * 9)
    return x * env_adsr(len(t), 0.002, 0, 1, 0.05)


def pluck(f: float, dur: float) -> np.ndarray:
    t = t_axis(dur)
    x = sum(np.sin(2 * np.pi * f * k * t) / k**1.6 for k in range(1, 6))
    return x * np.exp(-t * 9) * env_adsr(len(t), 0.002, 0, 1, 0.02)


def bass(f: float, dur: float) -> np.ndarray:
    t = t_axis(dur)
    x = np.sin(2 * np.pi * f * t) + 0.25 * np.sin(2 * np.pi * f * 2 * t)
    return x * env_adsr(len(t), 0.01, 0.15, 0.6, 0.08)


def pad(freqs: list[float], dur: float) -> np.ndarray:
    t = t_axis(dur)
    x = np.zeros_like(t)
    for f in freqs:
        for det in (-0.25, 0.25):
            ff = f * 2 ** (det / 12 / 4)
            x += np.sin(2 * np.pi * ff * t) + 0.3 * np.sin(2 * np.pi * 2 * ff * t)
    x /= max(1, len(freqs) * 2)
    return lowpass(x, 1800) * env_adsr(len(t), dur * 0.3, 0, 1, dur * 0.3)


def kick(dur: float = 0.25) -> np.ndarray:
    t = t_axis(dur)
    f = 50 + 90 * np.exp(-t * 30)
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 14)


def shaker(dur: float = 0.08) -> np.ndarray:
    n = rng.standard_normal(int(dur * SR))
    n = bandpass(n, 5000, 11000)
    t = t_axis(dur)
    return n * np.exp(-t * 60) * 0.5


def snap(dur: float = 0.12) -> np.ndarray:
    n = bandpass(rng.standard_normal(int(dur * SR)), 1500, 6000)
    t = t_axis(dur)
    return n * np.exp(-t * 35) * 0.7


def bubble_blip(f0: float, dur: float = 0.12) -> np.ndarray:
    t = t_axis(dur)
    f = f0 * (1 + 2.2 * t / dur)
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.sin(np.pi * t / dur) ** 2


# --------------------------------------------------------------------- müzik
SCALES = {
    "major": [0, 2, 4, 5, 7, 9, 11],
    "minor": [0, 2, 3, 5, 7, 8, 10],
    "dorian": [0, 2, 3, 5, 7, 9, 10],
    "mixolydian": [0, 2, 4, 5, 7, 9, 10],
    "lydian": [0, 2, 4, 6, 7, 9, 11],
}


def chord_notes(root: int, scale: list[int], degree: int) -> list[int]:
    return [
        root + scale[(degree + k) % 7] + 12 * ((degree + k) // 7) for k in (0, 2, 4)
    ]


def make_track(
    name: str,
    *,
    key: int,
    scale: str,
    bpm: float,
    progression: list[int],
    lead,
    beats_per_bar: int = 4,
    repeats: int = 4,
    drums: bool = False,
    bubbles: bool = True,
    seed: int = 1,
    lead_gain: float = 0.32,
    density: float = 0.6,
    pad_gain: float = 0.12,
) -> None:
    r = np.random.default_rng(seed)
    sc = SCALES[scale]
    beat = 60 / bpm
    bar = beat * beats_per_bar
    bars = len(progression) * repeats
    total = bars * bar
    tail = 2.5
    out = np.zeros(int((total + tail) * SR))

    def add(sig: np.ndarray, at: float, gain: float) -> None:
        i = int(at * SR)
        j = min(len(out), i + len(sig))
        out[i:j] += sig[: j - i] * gain

    # Motifler: 2 bar'lık A ve B cümleleri, akorlara oturtulur.
    steps = beats_per_bar * 2  # sekizlik notalar

    def motif() -> list[int | None]:
        m: list[int | None] = []
        last = 2
        for s in range(steps):
            if s % 2 == 1 and r.random() > density:
                m.append(None)
                continue
            step = int(r.choice([-3, -2, -1, -1, 1, 1, 2, 3]))
            nxt = last + step
            if nxt < 0 or nxt > 7:
                nxt = last - step
            last = nxt
            m.append(last)
        return m

    motifs = [motif(), motif()]
    form = [0, 0, 1, 0]  # A A B A
    for b in range(bars):
        deg = progression[b % len(progression)]
        start = b * bar
        notes = chord_notes(key, sc, deg)
        # Pad + bas
        add(pad([midi(n) for n in notes], bar + 0.4), start, pad_gain)
        for k in range(beats_per_bar):
            if k % 2 == 0 or beats_per_bar == 3:
                n = notes[0] - 24 if k == 0 else notes[2 if k else 0] - 24
                add(bass(midi(n), beat * 0.95), start + k * beat, 0.30)
        # Melodi
        phrase = (b // len(progression)) % len(form)
        m = motifs[form[phrase]]
        half = (b % 2) * beats_per_bar
        for s in range(beats_per_bar * 2):
            idx = (half * 2 + s) % len(m)
            v = m[idx]
            if v is None:
                continue
            # akor tonuna çek: kuvvetli zamanlarda
            pitch_deg = deg + v
            if s % 4 == 0:
                pitch_deg = deg + min((0, 2, 4, 7), key=lambda c: abs(c - v))
            note = key + 12 + sc[pitch_deg % 7] + 12 * (pitch_deg // 7)
            if b == bars - 1 and s == beats_per_bar * 2 - 2:
                note = key + 12
            add(lead(midi(note), beat * 1.6), start + s * beat / 2, lead_gain)
        # Ritim
        if drums:
            for k in range(beats_per_bar):
                if k % 2 == 0:
                    add(kick(), start + k * beat, 0.45)
                else:
                    add(snap(), start + k * beat, 0.18)
                add(shaker(), start + k * beat + beat / 2, 0.12)
        else:
            for k in range(beats_per_bar):
                add(shaker(0.05), start + k * beat + beat / 2, 0.04)
        if bubbles and r.random() < 0.5:
            add(bubble_blip(500 + r.random() * 500), start + r.random() * bar, 0.08)

    # Kuyruğu başa sar: kesintisiz döngü
    loop = out[: int(total * SR)].copy()
    tail_part = out[int(total * SR) :]
    loop[: len(tail_part)] += tail_part
    write(f"music/{name}.ogg", loop, peak=0.6)


def write(rel: str, x: np.ndarray, peak: float = 0.8) -> None:
    x = x - np.mean(x)
    m = np.max(np.abs(x)) or 1
    x = np.tanh(x / m * 1.2) / np.tanh(1.2) * peak
    path = ROOT / rel
    path.parent.mkdir(parents=True, exist_ok=True)
    # libsndfile Vorbis kodlayıcısı uzun diziyi tek seferde yazarken Windows'ta
    # yığın taşması verebiliyor; parça parça yazılır.
    data = x.astype(np.float32)
    with sf.SoundFile(path, "w", SR, 1, format="OGG", subtype="VORBIS") as f:
        for i in range(0, len(data), SR // 4):
            f.write(data[i : i + SR // 4])
    print(f"{rel}: {len(x) / SR:.1f} sn, {path.stat().st_size // 1024} KB")


# ------------------------------------------------------------- ses efektleri
def seq(parts: list[tuple[np.ndarray, float, float]], dur: float) -> np.ndarray:
    out = np.zeros(int(dur * SR))
    for sig, at, gain in parts:
        i = int(at * SR)
        j = min(len(out), i + len(sig))
        out[i:j] += sig[: j - i] * gain
    return out


def sfx() -> None:
    write("sfx/tap.ogg", seq([(bubble_blip(700, 0.07), 0, 1)], 0.1), 0.5)
    write(
        "sfx/pop.ogg",
        seq([(bubble_blip(420, 0.1), 0, 1), (snap(0.04), 0.07, 0.5)], 0.16),
        0.7,
    )
    write(
        "sfx/coin.ogg",
        seq([(bell(midi(88), 0.5), 0, 0.8), (bell(midi(95), 0.6), 0.07, 0.8)], 0.7),
        0.6,
    )
    write(
        "sfx/purchase.ogg",
        seq(
            [(marimba(midi(n), 0.5), i * 0.08, 1) for i, n in enumerate([72, 76, 79, 84])]
            + [(bell(midi(96), 0.8), 0.32, 0.5)],
            1.2,
        ),
        0.65,
    )
    write(
        "sfx/unlock.ogg",
        seq(
            [(bell(midi(n), 1.2), i * 0.09, 0.8) for i, n in enumerate([67, 71, 74, 79, 83, 86])]
            + [(bubble_blip(900 + 120 * k, 0.1), 0.5 + 0.05 * k, 0.2) for k in range(6)],
            1.8,
        ),
        0.65,
    )
    write(
        "sfx/celebrate.ogg",
        seq(
            [(marimba(midi(n), 0.6), i * 0.12, 1) for i, n in enumerate([72, 76, 79])]
            + [(bell(midi(84), 1.5), 0.36, 0.9), (bell(midi(88), 1.5), 0.36, 0.6)]
            + [(shaker(), 0.36 + 0.12 * k, 0.5) for k in range(6)],
            2.0,
        ),
        0.7,
    )
    t = t_axis(0.5)
    splash = bandpass(rng.standard_normal(len(t)), 400, 4000) * np.exp(-t * 7)
    write("sfx/splash.ogg", seq([(splash, 0, 1)] + [(bubble_blip(300 + 200 * k, 0.1), 0.1 + 0.06 * k, 0.4) for k in range(4)], 0.6), 0.55)
    t = t_axis(0.35)
    brush = bandpass(rng.standard_normal(len(t)), 2500, 8000) * (0.6 + 0.4 * np.sin(2 * np.pi * 14 * t)) * np.sin(np.pi * t / 0.35)
    write("sfx/brush.ogg", brush, 0.35)
    write(
        "sfx/foam.ogg",
        seq([(bubble_blip(600 + rng.random() * 900, 0.06), rng.random() * 0.4, 0.6) for _ in range(9)], 0.5),
        0.45,
    )
    t = t_axis(0.45)
    sw = rng.standard_normal(len(t))
    sw = lowpass(sw * np.sin(np.pi * t / 0.45) ** 2, 2500)
    write("sfx/swoosh.ogg", sw, 0.4)
    write(
        "sfx/sparkle.ogg",
        seq([(bell(midi(n), 0.6), i * 0.05, 0.6) for i, n in enumerate([91, 96, 100, 103])], 0.9),
        0.45,
    )
    write("sfx/drop.ogg", seq([(kick(0.2), 0, 0.8), (marimba(midi(60), 0.3), 0.01, 0.4)], 0.3), 0.55)
    write("sfx/pickup.ogg", seq([(bubble_blip(500, 0.12), 0, 1), (marimba(midi(79), 0.2), 0.03, 0.4)], 0.25), 0.45)
    # Nazik "hımm": cezalandırmayan, yumuşak iki not.
    write("sfx/hmm.ogg", seq([(marimba(midi(67), 0.4), 0, 1), (marimba(midi(64), 0.5), 0.16, 1)], 0.7), 0.45)
    write("sfx/munch.ogg", seq([(snap(0.06), k * 0.14, 0.8) for k in range(3)] + [(bubble_blip(260, 0.08), 0.42, 0.5)], 0.6), 0.5)
    write("sfx/zzz.ogg", seq([(musicbox(midi(n), 0.9), i * 0.3, 1) for i, n in enumerate([79, 76, 72])], 1.4), 0.4)
    t = t_axis(0.6)
    honk = sum(np.sin(2 * np.pi * 330 * k * t) / k for k in range(1, 5)) * env_adsr(len(t), 0.02, 0.1, 0.7, 0.2) * (1 + 0.05 * np.sin(2 * np.pi * 6 * t))
    write("sfx/whale.ogg", lowpass(seq([(honk * np.sin(2 * np.pi * (1 + t) * 0) + honk, 0, 1)], 0.6), 1200), 0.45)
    write("sfx/go.ogg", seq([(bell(midi(n), 0.4), i * 0.35, 0.9) for i, n in enumerate([72, 72, 84])], 1.3), 0.6)


def glide(f0: float, f1: float, dur: float, vib: float = 0.0) -> np.ndarray:
    """Perdesi kayan yumuşak ıslık/cıvıltı (konuşma değil)."""
    t = t_axis(dur)
    f = f0 * (f1 / f0) ** (t / dur)
    f = f * (1 + vib * np.sin(2 * np.pi * 9 * t))
    ph = 2 * np.pi * np.cumsum(f) / SR
    tone = np.sin(ph) + 0.25 * np.sin(2 * ph) + 0.08 * np.sin(3 * ph)
    return tone * env_adsr(len(t), 0.01, 0.05, 0.8, dur * 0.4)


def joy_sfx() -> None:
    """Karakterlerin konuşmasız neşe sesleri ve ödül fanfarı."""
    # Kıkırdama: hızlı, inen küçük "hi-hi-hi" cıvıltıları
    write(
        "sfx/giggle.ogg",
        seq([(glide(1300 - k * 110, 1650 - k * 120, 0.09, 0.02), k * 0.11, 1) for k in range(5)], 0.7),
        0.45,
    )
    # Neşe: yükselen ıslık + arpej + çıngırak
    write(
        "sfx/cheer.ogg",
        seq(
            [(glide(700, 1500, 0.35, 0.03), 0, 0.7)]
            + [(marimba(midi(n), 0.5), 0.1 + i * 0.09, 0.9) for i, n in enumerate([72, 76, 79, 84])]
            + [(shaker(), 0.2 + 0.1 * k, 0.4) for k in range(5)],
            1.1,
        ),
        0.6,
    )
    # Yay: zıplayan "boing"
    t = t_axis(0.5)
    f = 220 + 160 * np.exp(-t * 6) * np.sin(2 * np.pi * 7 * t) + 90 * t
    ph = 2 * np.pi * np.cumsum(f) / SR
    boing = (np.sin(ph) + 0.3 * np.sin(2 * ph)) * np.exp(-t * 5)
    write("sfx/boing.ogg", boing, 0.5)
    # Cıvıltı: iki hızlı yukarı kayış
    write(
        "sfx/chirp.ogg",
        seq([(glide(1500, 2400, 0.07), 0, 1), (glide(1700, 2800, 0.08), 0.1, 1)], 0.25),
        0.4,
    )
    # Ta-da: ödül fanfarı
    write(
        "sfx/tada.ogg",
        seq(
            [(pluck(midi(67), 0.2), 0, 0.8), (pluck(midi(72), 0.2), 0.1, 0.8)]
            + [(bell(midi(n), 1.6), 0.22, 0.6) for n in (72, 76, 79, 84)]
            + [(shaker(), 0.22 + 0.11 * k, 0.4) for k in range(6)],
            1.9,
        ),
        0.65,
    )


def game_ids() -> list[str]:
    import re

    src = (ROOT.parent.parent / "lib" / "models" / "game_catalog.dart").read_text(encoding="utf-8")
    ids = re.findall(r"'((?:coral|care|treasure|park|town|special)_[a-z_]+)'", src)
    return list(dict.fromkeys(ids))


def game_music() -> None:
    """Her oyuna kendine özgü kısa döngü müzik: ton, dizi, tempo, enstrüman ve
    akor yürüyüşü oyun kimliğinden belirlenir."""
    import zlib

    leads = [marimba, bell, musicbox, pluck]
    scales = ["major", "major", "mixolydian", "lydian", "dorian"]
    progs = [[0, 4, 5, 3], [0, 3, 4, 0], [0, 5, 3, 4], [0, 3, 0, 4], [0, 1, 4, 0], [0, 4, 3, 4], [0, 5, 1, 4], [0, 2, 3, 4]]
    world_bpm = {"coral": (96, 112), "care": (78, 92), "treasure": (88, 104), "park": (112, 132), "town": (96, 116), "special": (124, 130)}
    for gid in game_ids():
        h = zlib.crc32(gid.encode())
        lo, hi = world_bpm[gid.split("_")[0]]
        bpm = lo + h % (hi - lo + 1)
        make_track(
            f"game_{gid}",
            key=55 + (h >> 3) % 12,
            scale=scales[(h >> 7) % len(scales)],
            bpm=bpm,
            progression=progs[(h >> 11) % len(progs)],
            lead=leads[(h >> 14) % len(leads)],
            seed=h % 997,
            drums=bpm >= 104,
            beats_per_bar=3 if (h >> 17) % 5 == 0 else 4,
            repeats=3,
            density=0.45 + ((h >> 19) % 4) * 0.07,
        )


def race_music() -> None:
    """Büyük Okyanus Yarışı 2.0: her dünyaya kendi enerjik parçası."""
    make_track("race_coral", key=60, scale="major", bpm=126, progression=[0, 4, 5, 4], lead=pluck, seed=9, drums=True, repeats=6)
    make_track("race_ice", key=64, scale="lydian", bpm=118, progression=[0, 5, 3, 4], lead=bell, seed=31, drums=True, repeats=6, lead_gain=0.26)
    make_track("race_wreck", key=57, scale="dorian", bpm=122, progression=[0, 3, 6, 4], lead=marimba, seed=44, drums=True, repeats=6)
    make_track("race_glow", key=62, scale="mixolydian", bpm=116, progression=[0, 6, 3, 4], lead=musicbox, seed=52, drums=True, repeats=6)
    make_track("race_rainbow", key=67, scale="major", bpm=132, progression=[0, 3, 4, 5], lead=pluck, seed=67, drums=True, repeats=6)


def music() -> None:
    make_track("menu", key=60, scale="major", bpm=100, progression=[0, 4, 5, 3], lead=marimba, seed=3)
    make_track("home", key=65, scale="major", bpm=76, progression=[0, 3, 4, 0], lead=musicbox, seed=11, density=0.4, beats_per_bar=3, repeats=4)
    make_track("market", key=67, scale="major", bpm=112, progression=[0, 5, 1, 4], lead=pluck, seed=5, drums=True)
    make_track("play", key=62, scale="major", bpm=104, progression=[0, 3, 0, 4], lead=marimba, seed=21)
    make_track("care", key=69, scale="major", bpm=88, progression=[0, 3, 4, 3], lead=bell, seed=8, beats_per_bar=3, density=0.35, lead_gain=0.25)
    make_track("treasure", key=57, scale="dorian", bpm=96, progression=[0, 3, 0, 6], lead=bell, seed=14, lead_gain=0.26)
    make_track("race", key=60, scale="major", bpm=126, progression=[0, 4, 5, 4], lead=pluck, seed=9, drums=True, repeats=5)


if __name__ == "__main__":
    import sys

    args = sys.argv[1:]
    if not args:
        sfx()
        joy_sfx()
        music()
        game_music()
        race_music()
    if "--joy" in args:
        joy_sfx()
    if "--games" in args:
        game_music()
    if "--race" in args:
        race_music()
