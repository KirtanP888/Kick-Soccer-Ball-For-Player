"""Builds the Power Kick voice-over, sound effects and music, plus timeline.json for captions.

Run from ad-studio/:  python3 tools/build_audio.py
Needs out/tts (swiftc -O tools/tts.swift -o out/tts). Writes out/mix.wav and out/timeline.json.

Voice: macOS Samantha via AVSpeechSynthesizer, sped up 1.1x by resampling (which also lifts
the pitch a little, like the sped-up TikTok voice). Every line starts at a fixed time that
matches the shots in videos/PowerKick.luau; the sound effects sit on the video's events.
"""
import json
import math
import os
import subprocess
import wave
import zlib

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "out")
CACHE = os.path.join(OUT, "cache")
os.makedirs(CACHE, exist_ok=True)
SR = 44100
SPEED = 1.1
VOICE = "Samantha"
RATE = "0.5"
rng = np.random.default_rng(7)

# Video time (s, after the black pre-roll) each line starts at, and its text.
LINES = [
    (0.15, "In this town,"),
    (1.0, "your life is decided by how far you can kick a soccer ball."),
    (4.1, "Everyone unlocks legendary players..."),
    (6.3, "except me."),
    (8.6, "Even my little sister kicks farther than I do."),
    (12.2, "Today is the town championship,"),
    (14.8, "and everyone is already laughing at me."),
    (18.3, "What they don't know is that while they've been out partying,"),
    (20.7, "I've been spending every night secretly training my power."),
    (23.5, "Working..."),
    (24.25, "huss,"),
    (25.4, "huss,"),
    (26.55, "huss."),
    (29.0, "As the ball kept flying,"),
    (30.4, "the rarest aura in the game finally appeared..."),
    (33.0, "GOAT."),
    (33.9, "Follow along to see who I unlocked,"),
    (35.85, "or try kicking it yourself."),
]
DURATION = 38.4

# Video events (s), from the shot list
EV = {
    "kids_kicks": [2.5 + 0.25, 2.85 + 0.25, 3.2 + 0.25],
    "glowups": [4.3, 4.7, 5.1],
    "my_roll": 6.2 + 0.25 + 0.25,
    "noob": 6.2 + 1.2,
    "sis_kick": 8.5 + 1.25 + 0.25,
    "pessi": 8.5 + 2.25,
    "stadium": 12.1,
    "rivals": 14.7,
    "laugh": 14.7 + 1.45,
    "night": 18.2,
    "wall_kicks": [18.2 + t + 0.25 for t in (0.8, 2.3, 3.8, 5.8, 6.95, 8.1)],
    "charge": 27.4,
    "power_kick": 27.4 + 0.9 + 0.25,
    "space": 29.9,
    "goat_shot": 31.4,
    "goat": 31.4 + 1.6,
    "end": DURATION,
}


def tts(text, path):
    if not os.path.exists(path):
        subprocess.run([os.path.join(OUT, "tts"), VOICE, RATE, text, path, path + ".json"], check=True, capture_output=True)
    with wave.open(path) as w:
        sr = w.getframerate()
        x = np.frombuffer(w.readframes(w.getnframes()), dtype=np.int16).astype(np.float32) / 32768
    with open(path + ".json") as f:
        info = json.load(f)
    n_out = int(len(x) * SR / sr / SPEED)
    t = np.linspace(0, len(x) - 1, n_out)
    return np.interp(t, np.arange(len(x)), x), info


def lead_in(x, thr=0.006):
    idx = np.where(np.abs(x) > thr)[0]
    return (max(0, idx[0] - 200), idx[-1] + 400) if len(idx) else (0, 0)


# ---------------------------------------------------------------------------- voice
N = int(DURATION * SR)
vo = np.zeros(N + 2 * SR)
words, phrases = [], []
for i, (start, text) in enumerate(LINES):
    x, info = tts(text, os.path.join(CACHE, "v%02d_%s.wav" % (i, zlib.crc32(text.encode()) % 100000)))
    a, b = lead_in(x)
    seg = x[a:b]
    if text.startswith("huss"):
        seg = seg * 1.2
    s = int(start * SR)
    vo[s : s + len(seg)] += seg
    shift = a / SR
    ws = info["words"]
    for k, w in enumerate(ws):
        t0 = start + max(0.0, w["t"] / SPEED - shift)
        t1 = start + (ws[k + 1]["t"] / SPEED - shift if k + 1 < len(ws) else len(seg) / SR)
        words.append({"word": w["word"], "start": round(t0, 3), "end": round(t1, 3), "line": i})
    phrases.append({"text": text, "start": start, "end": round(start + len(seg) / SR, 3)})
    if i + 1 < len(LINES) and start + len(seg) / SR > LINES[i + 1][0] + 0.02:
        print("WARNING: line %d runs %.2fs into the next one" % (i, start + len(seg) / SR - LINES[i + 1][0]))
vo = vo[:N]

# ---------------------------------------------------------------------------- SFX + music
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
    wet = np.fft.irfft(np.fft.rfft(x, len(x) + n) * np.fft.rfft(ir, len(x) + n))[: len(x) + n]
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



ev = EV
sfx = np.zeros(N + 3 * SR)
place(sfx, whistle(), 0.05, 0.4)
for t in ev["kids_kicks"]:
    place(sfx, kick_thud(0.8), t, 0.8)
    place(sfx, whoosh(0.7, 600, 5000), t + 0.03, 0.45)
for t in ev["glowups"]:
    place(sfx, whoosh(0.45, 800, 6000), t - 0.1, 0.35)
    place(sfx, ding(), t, 0.3)
place(sfx, kick_thud(0.35), ev["my_roll"], 0.6)
place(sfx, bonk(), ev["noob"], 0.8)
place(sfx, boing(), ev["noob"] + 0.15, 0.4)
place(sfx, kick_thud(0.9), ev["sis_kick"], 0.8)
place(sfx, whoosh(0.9, 500, 7000), ev["sis_kick"] + 0.05, 0.6)
place(sfx, ding(), ev["pessi"], 0.45)
place(sfx, crowd_roar(ev["night"] - ev["stadium"]), ev["stadium"], 0.9)
place(sfx, whistle(), ev["stadium"] + 0.2, 0.3)
place(sfx, crowd_laugh(2.6), ev["laugh"] - 0.2, 1.1)
for t in ev["wall_kicks"]:
    place(sfx, kick_thud(0.6), t, 0.55)
    place(sfx, gym_thud(), t + 0.3, 0.5)
place(sfx, crowd_roar(ev["space"] - ev["charge"]), ev["charge"], 0.8)
place(sfx, power_up(0.9), ev["charge"] + 0.05, 0.8)
place(sfx, kick_thud(1.4), ev["power_kick"], 1.0)
place(sfx, sonic_boom(), ev["power_kick"] + 0.02, 1.0)
place(sfx, whoosh(1.2, 300, 8000), ev["power_kick"] + 0.1, 0.7)
place(sfx, whoosh(1.4, 200, 6000), ev["space"], 0.5)
place(sfx, riser(ev["goat"] - ev["goat_shot"] + 0.1), ev["goat_shot"] - 0.1, 0.6)
place(sfx, bass_drop(), ev["goat"], 1.1)
place(sfx, sonic_boom(), ev["goat"] + 0.01, 0.5)
place(sfx, ding(), 35.6, 0.3)
sfx = sfx[:N]

mus = music(N)
t = np.arange(N) / SR
# Music ducks under the voice, drops out just before GOAT, then comes back for the end.
duck = 1 - 0.55 * np.clip(lp_fast(np.abs(vo), 6) * 18, 0, 1)
mgain = np.ones(N)
mgain[(t >= ev["night"]) & (t < ev["charge"])] = 0.45
mgain[(t >= ev["goat"] - 0.6) & (t < ev["goat"])] = 0
mus *= duck * mgain * 0.5

mix = vo * 1.0 + sfx * 0.55 + mus
mix = np.tanh(mix * 1.1) * 0.92
fade = int(0.4 * SR)
mix[-fade:] *= np.linspace(1, 0, fade)


def write(path, x):
    y = (np.clip(x, -1, 1) * 32767).astype(np.int16)
    with wave.open(path, "wb") as w:
        w.setnchannels(2)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(np.stack([y, y], axis=1).tobytes())


write(os.path.join(OUT, "mix.wav"), mix)
with open(os.path.join(OUT, "timeline.json"), "w") as f:
    json.dump({"words": words, "phrases": phrases, "events": ev, "duration": DURATION}, f, indent=1)
print("wrote out/mix.wav (%.1fs) and out/timeline.json" % DURATION)
