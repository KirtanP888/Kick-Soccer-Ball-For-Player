"""Synthesized sound effects and the background beat for the ad mix (tools/build_vo.py). Everything is mono float at SR; place() adds a sound into a track."""
import math
import os
import subprocess
import wave

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
CACHE = os.path.join(HERE, "..", "out", "cache")
os.makedirs(CACHE, exist_ok=True)
SR = 44100
rng = np.random.default_rng(7)


def tone(freq0, freq1, dur, kind="sine"):
    n = int(dur * SR)
    f = np.linspace(freq0, freq1, n)
    ph = 2 * np.pi * np.cumsum(f) / SR
    if kind == "sine":
        return np.sin(ph)
    if kind == "square":
        return np.sign(np.sin(ph))
    if kind == "saw":
        return 2 * ((ph / (2 * np.pi)) % 1) - 1


def adsr(n, a=0.005, d=0.1, s=0.0, r=0.0, curve=4.0):
    t = np.arange(n) / SR
    env = np.ones(n)
    na = max(1, int(a * SR))
    env[:na] = np.linspace(0, 1, na)
    rest = t[na:] - a
    env[na:] = s + (1 - s) * np.exp(-curve * rest / max(d, 1e-3))
    return env


def lowpass(x, cutoff):
    # One-pole low-pass, run forward and back for zero phase
    a = math.exp(-2 * math.pi * cutoff / SR)
    y = np.zeros_like(x)
    acc = 0.0
    for pas in range(2):
        src = x if pas == 0 else y[::-1].copy()
        out = np.empty_like(src)
        acc = 0.0
        for i in range(len(src)):
            acc = (1 - a) * src[i] + a * acc
            out[i] = acc
        y = out if pas == 0 else out[::-1]
    return y


def lp_fast(x, cutoff):
    # FFT brick-ish low-pass with a soft edge (fast for long noise)
    X = np.fft.rfft(x)
    f = np.fft.rfftfreq(len(x), 1 / SR)
    X *= 1 / (1 + (f / cutoff) ** 4)
    return np.fft.irfft(X, len(x))


def hp_fast(x, cutoff):
    X = np.fft.rfft(x)
    f = np.fft.rfftfreq(len(x), 1 / SR)
    X *= 1 - 1 / (1 + (f / max(cutoff, 1)) ** 4)
    return np.fft.irfft(X, len(x))


def noise(dur):
    return rng.standard_normal(int(dur * SR))


def reverb(x, decay=1.2, mix=0.3):
    n = int(decay * SR)
    ir = rng.standard_normal(n) * np.exp(-6 * np.arange(n) / n)
    ir = lp_fast(ir, 5000)
    ir /= np.sqrt(np.sum(ir**2))
    wet = np.fft.irfft(np.fft.rfft(x, len(x) + n) * np.fft.rfft(ir, len(x) + n), len(x) + n)
    out = np.zeros(len(x) + n)
    out[: len(x)] += x * (1 - mix)
    return out + wet * mix


def kick_thud(big=1.0):
    d = 0.35 + 0.25 * big
    body = tone(160 * big + 60, 45, d) * adsr(int(d * SR), 0.002, 0.12 + 0.1 * big)
    click = hp_fast(noise(0.03), 2000) * adsr(int(0.03 * SR), 0.0005, 0.01) * 0.5
    out = body
    out[: len(click)] += click
    return out


def whistle():
    d = 0.9
    n = int(d * SR)
    t = np.arange(n) / SR
    f = 2900 + 120 * np.sin(2 * np.pi * 28 * t)  # pea-whistle trill
    ph = 2 * np.pi * np.cumsum(f) / SR
    x = np.sin(ph) * 0.6 + 0.25 * np.sin(2 * ph)
    x += hp_fast(noise(d), 3000) * 0.08
    env = np.minimum(1, t / 0.02) * np.where(t < 0.25, 1, np.where(t < 0.32, 0.25, 1)) * np.exp(-1.5 * np.maximum(0, t - 0.6))
    return x * env * 0.5


def bonk():
    d = 0.35
    x = tone(900, 260, d) * 0.7 + tone(1800, 520, d) * 0.25
    return x * adsr(int(d * SR), 0.002, 0.09)


def boing():
    d = 0.6
    n = int(d * SR)
    t = np.arange(n) / SR
    f = 220 + 140 * np.sin(2 * np.pi * 9 * t) * np.exp(-4 * t)
    ph = 2 * np.pi * np.cumsum(f) / SR
    return np.sin(ph) * np.exp(-5 * t) * 0.8


def whoosh(d=0.6, f0=400, f1=4000, rise=True):
    n = int(d * SR)
    x = noise(d)
    out = np.zeros(n)
    steps = 24
    for i in range(steps):
        a, b = i * n // steps, (i + 1) * n // steps
        fr = f0 + (f1 - f0) * (i / steps if rise else 1 - i / steps)
        seg = lp_fast(hp_fast(x[max(0, a - 2000) : b], fr * 0.4), fr)
        out[a:b] = seg[-(b - a) :]
    t = np.arange(n) / SR
    env = np.sin(np.pi * t / d) ** 1.5
    return out * env * 0.5


def power_up(d=1.6):
    # Anime charge: rising saw chord + rising noise
    n = int(d * SR)
    t = np.arange(n) / SR
    x = 0
    for mul in (1, 1.5, 2.01):
        x = x + tone(110 * mul, 440 * mul, d, "saw") * 0.18
    x = lp_fast(x, 3500)
    x = x + whoosh(d, 300, 6000) * 0.8
    env = (t / d) ** 1.6
    return x * env


def sonic_boom():
    d = 1.6
    x = lp_fast(noise(d), 900) * 3
    t = np.arange(int(d * SR)) / SR
    x *= np.exp(-3.2 * t) * np.minimum(1, t / 0.004)
    x += tone(90, 28, d) * np.exp(-2.2 * t) * 1.1
    crack = hp_fast(noise(0.05), 1500) * np.exp(-60 * np.arange(int(0.05 * SR)) / SR) * 1.2
    x[: len(crack)] += crack
    return x * 0.8


def gym_thud():
    d = 0.5
    x = tone(95, 38, d) * adsr(int(d * SR), 0.002, 0.14) * 1.2
    x += lp_fast(noise(d), 500) * adsr(int(d * SR), 0.001, 0.05) * 0.9
    return x


def riser(d=2.0):
    n = int(d * SR)
    t = np.arange(n) / SR
    x = whoosh(d, 200, 9000) * 0.7
    x += tone(200, 1600, d) * 0.12 * (t / d) ** 2
    return x * (t / d) ** 1.2


def bass_drop():
    d = 1.4
    t = np.arange(int(d * SR)) / SR
    x = tone(70, 32, d) * np.exp(-1.6 * t) * 1.3
    x += lp_fast(noise(d), 300) * np.exp(-8 * t) * 0.8
    return np.tanh(x * 1.5)


def ding():
    d = 1.2
    t = np.arange(int(d * SR)) / SR
    x = sum(np.sin(2 * np.pi * f * t) * a for f, a in ((1320, 0.5), (1980, 0.25), (2640, 0.12)))
    return x * np.exp(-3 * t) * 0.5


def spin(d=1.6, down=False):
    """A number racing: ticks that get faster and change pitch (down for a number that falls)."""
    n = int(d * SR)
    out = np.zeros(n + SR // 10)
    tick_n = int(0.025 * SR)
    t = 0.0
    while t < d:
        a = t / d
        f = (1500 - 1000 * a) if down else (700 + 900 * a)
        x = np.sign(tone(f, f * 0.8, 0.025)) * adsr(tick_n, 0.0005, 0.008) * 0.4
        i = int(t * SR)
        out[i : i + tick_n] += x[:tick_n]
        t += 0.09 - 0.06 * a
    return lp_fast(out, 5000)


def sad():
    """Two sinking notes: wah, waaah."""
    out = np.zeros(int(1.2 * SR))
    for at, d, f in ((0.0, 0.28, 330), (0.3, 0.8, 277)):
        x = lp_fast(tone(f, f * 0.9, d, "saw"), 1100) * adsr(int(d * SR), 0.03, d * 1.3)
        out[int(at * SR) : int(at * SR) + len(x)] += x * 0.5
    return out


def zap(d=0.7):
    """Crackling electricity with a low hum."""
    n = int(d * SR)
    gate = np.repeat(rng.random(n // 300 + 1) > 0.45, 300)[:n]
    x = hp_fast(noise(d), 1200) * gate * 0.35 + lp_fast(tone(62, 55, d, "saw"), 500) * 0.35
    t = np.arange(n) / SR
    return x * np.minimum(1, t / 0.01) * np.minimum(1, (d - t) / 0.2)


def rip(d=0.9):
    """Grass and soil tearing open."""
    n = int(d * SR)
    grains = np.repeat(rng.random(n // 180 + 1) ** 3, 180)[:n]
    x = lp_fast(hp_fast(noise(d), 250), 3500) * grains * 1.6 + lp_fast(noise(d), 160) * 1.2
    t = np.arange(n) / SR
    return x * np.minimum(1, t / 0.02) * np.exp(-1.6 * t)


def void_suck(d=3.0):
    """A deep wind that swells and is pulled down, for things falling into a hole."""
    n = int(d * SR)
    t = np.arange(n) / SR
    x = whoosh(d, 150, 1600) * 1.2 + tone(75, 38, d) * 0.5 + tone(113, 52, d) * 0.25
    return x * (0.25 + 0.75 * t / d) * np.minimum(1, t / 0.1) * np.minimum(1, (d - t) / 0.03)


def sting(d=2.2):
    """Horror: a screeching cluster of strings over a deep hit."""
    n = int(d * SR)
    t = np.arange(n) / SR
    x = sum(tone(f, f * 1.03, d, "saw") for f in (466, 494, 523, 698, 740)) * 0.13
    x = lp_fast(x, 5000) * (1 + 0.4 * np.sin(2 * np.pi * 11 * t)) * np.exp(-1.7 * t)
    hit = tone(90, 32, d) * np.exp(-2.5 * t)
    return reverb(x * np.minimum(1, t / 0.01) + hit, 1.4, 0.35)


def heaven(d=2.4):
    """A bright major chord swelling up: a secret place revealed."""
    n = int(d * SR)
    t = np.arange(n) / SR
    x = sum(tone(f * k, f * k, d, "saw") for f in (262, 330, 392, 523, 659) for k in (1, 1.004)) * 0.06
    return reverb(lp_fast(x, 3800) * np.minimum(1, t / 0.35) * np.minimum(1, (d - t) / 0.7), 1.6, 0.4)


def glitch(d=0.7):
    """A frozen computer: a stuck buzz chopped into pieces."""
    n = int(d * SR)
    step = int(0.045 * SR)
    f = np.repeat(rng.choice([110, 220, 440, 1760, 3520, 55], n // step + 1), step)[:n]
    on = np.repeat(rng.random(n // step + 1) > 0.25, step)[:n]
    x = np.sign(np.sin(2 * np.pi * np.cumsum(f) / SR)) * on * 0.3 + noise(d) * on * 0.1
    return x * np.minimum(1, (d - np.arange(n) / SR) / 0.03)


def fire(d=1.5):
    """Something burning flies past."""
    n = int(d * SR)
    t = np.arange(n) / SR
    crackle = np.repeat(rng.random(n // 220 + 1) ** 4, 220)[:n]
    return lp_fast(noise(d), 900) * 1.4 * np.exp(-((t - d * 0.35) ** 2) / (0.06 * d)) + hp_fast(noise(d), 1500) * crackle * 0.4 * np.minimum(1, (d - t) / 0.2)


def beat(d=2.0):
    """Muffled party music from down the street."""
    out = np.zeros(int(d * SR) + SR)
    for k in range(int(d / 0.24)):
        i = int(k * 0.24 * SR)
        if k % 2 == 0:
            x = tone(120, 45, 0.25) * adsr(SR // 4, 0.002, 0.1)
        else:
            x = hp_fast(noise(0.08), 5000) * adsr(int(0.08 * SR), 0.001, 0.02) * 0.3
        out[i : i + len(x)] += x
        x = tone([392, 466, 523, 466][k % 4], 392, 0.2, "saw") * adsr(int(0.2 * SR), 0.005, 0.08) * 0.14
        out[i : i + len(x)] += lp_fast(x, 2500)
    return out[: int(d * SR)] * np.minimum(1, (d - np.arange(int(d * SR)) / SR) / 0.1)


def crowd_laugh(dur=2.4):
    """A crowd laughing: many voices saying ha-ha at different pitches and offsets."""
    voices = ["Fred", "Ralph", "Junior", "Kathy", "Grandpa (English (US))", "Rocko (English (US))",
              "Eddy (English (US))", "Reed (English (US))", "Sandy (English (US))", "Shelley (English (US))"]
    n = int(dur * SR)
    out = np.zeros(n + SR)
    for i, v in enumerate(voices):
        p = os.path.join(CACHE, f"laugh_{i}.aiff")
        if not os.path.exists(p):
            subprocess.run(["say", "-v", v, "-r", "260", "-o", p, "ha ha ha ha ha haa"], check=True)
        r = subprocess.run(["afconvert", "-f", "WAVE", "-d", "LEI16@44100", "-c", "1", p, p + ".wav"],
                           check=True, capture_output=True)
        with wave.open(p + ".wav") as w:
            x = np.frombuffer(w.readframes(w.getnframes()), dtype=np.int16).astype(np.float32) / 32768
        for k in range(2):
            sp = rng.uniform(0.92, 1.25)
            idx = np.arange(0, len(x) - 1, sp)
            y = np.interp(idx, np.arange(len(x)), x)
            a = int(rng.uniform(0, 0.5) * SR)
            m = min(len(y), len(out) - a)
            out[a : a + m] += y[:m] * rng.uniform(0.35, 0.6)
    out = out[:n]
    out += lp_fast(noise(dur), 1200) * 0.06  # room
    t = np.arange(n) / SR
    env = np.minimum(1, t / 0.15) * np.minimum(1, (dur - t) / 0.6)
    return reverb(out * env, 0.9, 0.35)[:n] * 0.55


def crowd_roar(dur):
    x = lp_fast(noise(dur), 1400) + lp_fast(hp_fast(noise(dur), 300), 2500) * 0.6
    t = np.arange(len(x)) / SR
    swell = 0.6 + 0.4 * np.sin(2 * np.pi * t / dur * 1.3) ** 2
    return x * swell * 0.12


# ---------------------------------------------------------------------------- music
def cash():
    """Cha-ching: the drawer, then two bright bells."""
    n = int(0.75 * SR)
    x = np.zeros(n)
    t = np.arange(n) / SR
    for at, f, g in ((0.0, 2093, 0.5), (0.09, 2637, 0.7), (0.17, 3136, 0.9)):
        k = int(at * SR)
        tt = t[: n - k]
        x[k:] += g * np.exp(-tt * 9) * (np.sin(2 * np.pi * f * tt) + 0.5 * np.sin(2 * np.pi * f * 2.76 * tt) * np.exp(-tt * 14))
    c = hp_fast(noise(0.07), 2500) * np.linspace(1, 0, int(0.07 * SR))[: int(0.07 * SR)]
    x[: len(c)] += c * 0.7
    return x / np.abs(x).max() * 0.6


def crack():
    """Glass and stone breaking: a snap, then pieces falling."""
    n = int(0.9 * SR)
    t = np.arange(n) / SR
    rng = np.random.default_rng(7)
    x = hp_fast(noise(0.9), 1800)[:n] * np.exp(-t * 26) * 1.4 + lp_fast(noise(0.9), 300)[:n] * np.exp(-t * 12) * 2
    for _ in range(26):
        k = int(rng.uniform(0.02, 0.6) * SR)
        f, tt = rng.uniform(2200, 6500), t[: n - k]
        x[k:] += rng.uniform(0.1, 0.35) * np.exp(-tt * rng.uniform(25, 60)) * np.sin(2 * np.pi * f * tt)
    return x / np.abs(x).max() * 0.8


def rumble(d=2.0):
    """A deep shaking that grows, with a flutter that speeds up."""
    n = int(d * SR)
    t = np.arange(n) / SR
    x = lp_fast(noise(d), 130)[:n]
    x = x / (np.abs(x).max() + 1e-9) + 0.5 * np.sin(2 * np.pi * 46 * t)
    x *= (0.25 + 0.75 * (t / d) ** 1.5) * (0.7 + 0.3 * np.sin(2 * np.pi * (6 + 5 * t / d) * t))
    k = int(0.04 * SR)
    x[-k:] *= np.linspace(1, 0, k)
    return x * 0.6


def ticks(d=1.3, rate=7):
    """The needle of the shot bar ticking along, `rate` a second."""
    n = int(d * SR)
    x = np.zeros(n + SR)
    m = int(0.03 * SR)
    t = np.arange(m) / SR
    for i in range(int(d * rate)):
        k = int(i / rate * SR)
        x[k : k + m] += np.sin(2 * np.pi * (1500 + 60 * i) * t) * np.exp(-t * 150)
    return x[:n] * 0.5


def music(n, bpm=140):
    """A light phonk-ish loop: 808, clap, hats. Quiet under the voice."""
    out = np.zeros(n)
    beat = 60 / bpm
    kick = tone(120, 42, 0.45) * adsr(int(0.45 * SR), 0.002, 0.22)
    clap = hp_fast(noise(0.18), 900) * adsr(int(0.18 * SR), 0.001, 0.05)
    hat = hp_fast(noise(0.05), 7000) * adsr(int(0.05 * SR), 0.0005, 0.015)
    cowbell_t = np.arange(int(0.25 * SR)) / SR
    cowbell = (np.sign(np.sin(2 * np.pi * 540 * cowbell_t)) + np.sign(np.sin(2 * np.pi * 800 * cowbell_t))) * np.exp(-14 * cowbell_t) * 0.15
    cowbell = lp_fast(cowbell, 3000)
    melody = [0, 0, 3, 0, 5, 3, 0, -2]
    steps = int(n / SR / (beat / 2))
    for s in range(steps):
        a = int(s * beat / 2 * SR)
        if s % 8 in (0, 5):
            seg = kick[: n - a]
            out[a : a + len(seg)] += seg * 0.9
        if s % 8 == 4:
            seg = clap[: n - a]
            out[a : a + len(seg)] += seg * 0.5
        seg = hat[: n - a]
        out[a : a + len(seg)] += seg * (0.25 if s % 2 else 0.12)
        if s % 2 == 0:
            semi = melody[(s // 2) % len(melody)]
            cb = np.interp(np.arange(0, len(cowbell) - 1, 2 ** (semi / 12)), np.arange(len(cowbell)), cowbell)
            seg = cb[: n - a]
            out[a : a + len(seg)] += seg
    return out * 0.55


def place(track, x, t, gain=1.0):
    a = int(t * SR)
    if a >= len(track):
        return
    m = min(len(x), len(track) - a)
    track[a : a + m] += x[:m] * gain
