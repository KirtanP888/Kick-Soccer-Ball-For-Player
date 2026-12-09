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

from sfx import *  # noqa: E402,F403  (tone, whoosh, kick_thud, music, place, ...)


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
