"""Builds the Power Kick mix from a recorded voice-over (not TTS): voice, huss bursts, sound
effects, music, plus the timeline for captions and the night-montage retime for the muxer.

Run from ad-studio/:  python3 tools/build_vo.py [--voice rant] [--music file.mp3] [--dir out/v3]
--voice is a name from VOICES, --music a background track (without it, the synthesized beat).
Writes <dir>/mix.wav and <dir>/timeline.json. The huss sound is out/in/huss.mp3.
Needs out/tts (swiftc -O tools/tts.swift -o out/tts), used only as an alignment reference.

How it fits the recorded footage (videos/PowerKick.luau, 38.4 s as recorded):
- The voice is split into lines at its silences, and each line starts at its line's time in
  LINES. The pacing inside a line is the speaker's own; nothing is slowed down.
- The night montage is re-timed (TIMEMAP) so its six wall kicks are KICK_EVERY seconds apart,
  one full huss burst long. The bursts play only on the kicks after "Working...". Everything after the montage moves later by the extra time.
  The muxer speeds up or slows down each piece of the night footage between kicks.
- Word timings come from the voice itself (tools/align.py), so captions follow the speech.
"""
import argparse
import json
import os
import sys
import wave

import numpy as np

import align
from sfx import (SR, bass_drop, bonk, boing, crowd_laugh, crowd_roar, ding, gym_thud, kick_thud, lp_fast,
                 music, place, power_up, riser, sonic_boom, whistle, whoosh)

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "out")

# Recordings: file, the silence (s) that separates two stretches of speech, and which LINES the
# speaker ran together in each stretch, in order.
VOICES = {
    "adam": ("adam_vo.mp3", 0.12, [[0, 1], [2], [3], [4], [5], [6], [7], [8], [9], [10, 11], [12, 13, 14]]),
    "rant": ("rant_vo.mp3", 0.25, [[0, 1], [2], [3], [4], [5], [6], [7, 8], [9], [10, 11], [12], [13], [14]]),
}
ap = argparse.ArgumentParser()
ap.add_argument("--voice", default="rant", choices=sorted(VOICES))
ap.add_argument("--music")
ap.add_argument("--dir", default=os.path.join(OUT, "v3"))
args = ap.parse_args()
VOICE, MIN_GAP, RUNS = VOICES[args.voice]
VOICE = os.path.join(OUT, "in", VOICE)
HUSS = os.path.join(OUT, "in", "huss.mp3")
DIR = args.dir
CACHE = os.path.join(OUT, "cache")
os.makedirs(DIR, exist_ok=True)

# Where each line starts, in the recorded video's time (the 38.4 s cut). Lines after the night
# montage move with TIMEMAP.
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
    (29.0, "As the ball kept flying,"),
    (30.4, "the rarest aura in the game finally appeared..."),
    (33.0, "GOAT."),
    (33.9, "Follow along to see who I unlocked,"),
    (35.85, "or try kicking it yourself."),
]
RECORDED = 38.4

# ---------------------------------------------------------------------------- night retime
NIGHT, NIGHT_END = 18.2, 27.4  # the montage in the recording
KICKS = [1.05, 2.55, 4.05, 6.05, 7.2, 8.35]  # ball contact, s into the montage (wallKick at + 0.25)
KICK_EVERY = 1.7  # one full huss burst per kick
TAIL = 1.45  # the 0.85 s after the last kick, slowed to this
new_kicks = [KICKS[0] + i * KICK_EVERY for i in range(len(KICKS))]
TIMEMAP = [[0.0, 0.0], [NIGHT, NIGHT]]
TIMEMAP += [[NIGHT + o, NIGHT + n] for o, n in zip(KICKS, new_kicks)]
TIMEMAP += [[NIGHT_END, NIGHT + new_kicks[-1] + TAIL]]
SHIFT = TIMEMAP[-1][1] - NIGHT_END
DURATION = round(RECORDED + SHIFT, 3)


def remap(t):
    """Recorded-video time -> finished-video time."""
    olds = [k[0] for k in TIMEMAP]
    news = [k[1] for k in TIMEMAP]
    return float(np.interp(t, olds, news)) if t <= olds[-1] else t + SHIFT


def line_time(t):
    # Lines over the night montage keep their times (they are not tied to a kick)
    return t if t < NIGHT_END else t + SHIFT


# ---------------------------------------------------------------------------- voice
def fade(x, a=0.005, b=0.02):
    x = x.copy()
    na, nb = int(a * SR), int(b * SR)
    x[:na] *= np.linspace(0, 1, na)
    x[-nb:] *= np.linspace(1, 0, nb)
    return x


def pause_near(seg, t, reach=0.35):
    """The end of the longest quiet stretch within reach of t, or None if there is no pause."""
    quiet = align.rms_env(seg) < 0.02
    lo, hi = max(0, int((t - reach) * 100)), min(len(quiet), int((t + reach) * 100))
    best, run = (0, t), 0
    for f in range(lo, hi):
        run = run + 1 if quiet[f] else 0
        if run > best[0]:
            best = (run, (f + 1) / 100 - 0.02)
    return best[1] if best[0] >= 4 else None


src = align.decode(VOICE, os.path.join(DIR, "voice.wav"))
src = src / (np.abs(src).max() + 1e-9) * 0.9
runs = align.speech_runs(src, min_gap=MIN_GAP)
if len(runs) != len(RUNS):
    sys.exit("expected %d stretches of speech in %s, found %d: %s" % (len(RUNS), VOICE, len(runs), runs))

N = int(DURATION * SR)
vo = np.zeros(N + 2 * SR)
words, phrases = [], []
for (r0, r1), group in zip(runs, RUNS):
    a, b = int(max(0, r0 - 0.03) * SR), int(min(len(src) / SR, r1 + 0.08) * SR)
    seg = src[a:b]
    text = " ".join(LINES[i][1] for i in group)
    ws = align.word_times(seg, text, CACHE, os.path.join(OUT, "tts"))
    tokens = text.split()
    if len(tokens) == len(ws):  # keep the script's spelling and punctuation
        for w, tok in zip(ws, tokens):
            w["word"] = tok
    # split the stretch into its lines at the first word of each line
    k = 0
    bounds = []
    for i in group:
        n = len(LINES[i][1].split())
        bounds.append((i, ws[k : k + n]))
        k += n
    joined = bounds[:1]
    for i, lws in bounds[1:]:
        pause = pause_near(seg, lws[0]["start"])
        if pause is None:  # run together: keep it attached to the line before
            joined[-1] = (joined[-1][0], joined[-1][1] + lws)
        else:  # split inside the pause
            lws[0]["start"] = joined[-1][1][-1]["end"] = pause
            joined.append((i, lws))
    bounds = joined
    for j, (i, lws) in enumerate(bounds):
        s0 = lws[0]["start"] if j > 0 else 0.0
        s1 = bounds[j + 1][1][0]["start"] if j + 1 < len(bounds) else len(seg) / SR
        piece = seg[int(s0 * SR) : int(s1 * SR)]
        if LINES[i][1] == "GOAT.":
            piece = piece * 1.35  # it lands on the bass drop
        on = (np.where(np.abs(piece) > 0.02)[0][:1] / SR)[0] if np.any(np.abs(piece) > 0.02) else 0.0
        start = line_time(LINES[i][0])
        at = start - max(0.0, on - 0.01)  # onset lands on the line's time
        place(vo, fade(piece), at)
        for w in lws:
            words.append({"word": w["word"], "start": round(at + w["start"] - s0, 3),
                          "end": round(at + w["end"] - s0, 3), "line": i})
        end = at + len(piece) / SR
        phrases.append({"line": i, "text": " ".join(w["word"] for w in lws), "start": round(start, 3), "end": round(end, 3)})
        last = max(x for x in group if x < (bounds[j + 1][0] if j + 1 < len(bounds) else 99))
        nxt = [line_time(t) for t, _ in LINES[last + 1 :]][:1]
        if nxt and end > nxt[0] + 0.02:
            print("WARNING: line %d runs %.2fs into the next one" % (i, end - nxt[0]))
vo = vo[:N]

# ---------------------------------------------------------------------------- huss bursts
huss = align.decode(HUSS, os.path.join(DIR, "huss.wav"))
env = align.rms_env(huss, 0.002)
# The file opens with the word "me." and a breath; the burst starts at the first huss
first = next(i for i in range(int(0.25 / 0.002), len(env)) if env[i] > 0.04)
cut = int(max(0, first * 0.002 - 0.01) * SR)
burst = huss[cut:]
burst_env = align.rms_env(burst, 0.002)
attack = next(i for i in range(len(burst_env)) if burst_env[i] > 0.25) * 0.002  # first loud frame
burst = burst[: int((KICK_EVERY - 0.02) * SR)]
burst = fade(burst, 0.004, 0.06)
burst = burst / (np.abs(burst).max() + 1e-9) * 0.8
print("huss: cut %.3fs off the front, first huss attack %.3fs into the burst" % (cut / SR, attack))

# Voice level, smoothed, for ducking
vo_env = np.clip(lp_fast(np.abs(vo), 8) * 14, 0, 1)
working_end = max(p["end"] for p in phrases if p["text"].startswith("Working"))
hs = np.zeros(N)
huss_words = []
for k, c in enumerate(new_kicks):
    t = NIGHT + c - attack
    if t >= working_end:
        place(hs, burst, t)
        # caption the bursts after "Working": one HUSS per breath, three per caption
        onsets = [i * 0.002 for i in range(1, len(burst_env)) if burst_env[i] > 0.12 and burst_env[i - 1] <= 0.12]
        beats = []
        for o in onsets:
            if o < len(burst) / SR - 0.1 and (not beats or o - beats[-1] > 0.12):
                beats.append(o)
        for b_i, o in enumerate(beats):
            tok = "huss" if b_i % 3 < 2 else "huss!"
            huss_words.append({"word": tok, "start": round(t + o, 3), "end": round(t + o + 0.18, 3), "line": 100 + k * 2 + b_i // 3})

# ---------------------------------------------------------------------------- SFX + music
EV_REC = {  # in the recording's time, from the shot list in videos/PowerKick.luau
    "kids_kicks": [2.5 + 0.25, 2.85 + 0.25, 3.2 + 0.25],
    "glowups": [4.3, 4.7, 5.1],
    "my_roll": 6.2 + 0.25 + 0.25,
    "noob": 6.2 + 1.2,
    "sis_kick": 8.5 + 1.25 + 0.25,
    "pessi": 8.5 + 2.25,
    "stadium": 12.1,
    "rivals": 14.7,
    "laugh": 14.7 + 1.45,
    "night": NIGHT,
    "wall_kicks": [NIGHT + k for k in KICKS],
    "wall_hits": [NIGHT + k + 0.3 for k in KICKS],
    "charge": 27.4,
    "power_kick": 27.4 + 0.9 + 0.25,
    "space": 29.9,
    "goat_shot": 31.4,
    "goat": 31.4 + 1.6,
    "banner": 35.4,
    "end": RECORDED,
}
ev = {k: ([round(remap(x), 3) for x in v] if isinstance(v, list) else round(remap(v), 3)) for k, v in EV_REC.items()}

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
for t, h in zip(ev["wall_kicks"], ev["wall_hits"]):
    place(sfx, kick_thud(0.6), t, 0.55)
    place(sfx, gym_thud(), h, 0.5)
place(sfx, crowd_roar(ev["space"] - ev["charge"]), ev["charge"], 0.8)
place(sfx, power_up(0.9), ev["charge"] + 0.05, 0.8)
place(sfx, kick_thud(1.4), ev["power_kick"], 1.0)
place(sfx, sonic_boom(), ev["power_kick"] + 0.02, 1.0)
place(sfx, whoosh(1.2, 300, 8000), ev["power_kick"] + 0.1, 0.7)
place(sfx, whoosh(1.4, 200, 6000), ev["space"], 0.5)
place(sfx, riser(ev["goat"] - ev["goat_shot"] + 0.1), ev["goat_shot"] - 0.1, 0.6)
place(sfx, bass_drop(), ev["goat"], 1.1)
place(sfx, sonic_boom(), ev["goat"] + 0.01, 0.5)
place(sfx, ding(), ev["banner"] + 0.2, 0.3)
sfx = sfx[:N] * (1 - 0.6 * vo_env)  # effects give way to the voice

t = np.arange(N) / SR


def music_file(path):
    """N samples of a stereo track at SR, looped if it is shorter, at a steady level."""
    wav = os.path.join(DIR, "music.wav")
    align.decode(path, wav)
    with wave.open(wav) as w:
        ch = w.getnchannels()
        x = np.frombuffer(w.readframes(w.getnframes()), dtype=np.int16).astype(np.float32).reshape(-1, ch) / 32768
    x = np.resize(x[:, [0, -1]], (N, 2))
    return x / (np.sqrt(np.mean(x**2)) + 1e-9) * MUSIC_RMS


MUSIC_RMS = 0.07  # about 10 dB under the voice before ducking
goat = (t >= ev["goat"] - 0.6) & (t < ev["goat"])  # silence before GOAT
if args.music:
    mus = music_file(args.music)
    mgain = 1 - 0.45 * vo_env
else:
    mus = np.stack([music(N)] * 2, axis=1) * 0.5
    mgain = (1 - 0.6 * vo_env) * np.where((t >= ev["night"]) & (t < ev["charge"]), 0.45, 1)
gap = np.convolve(np.where(goat, 0.0, 1.0), np.ones(882) / 882, "same")  # 20 ms edges, no clicks
gap[-882:] = 1
mus = mus * (mgain * gap)[:, None]

mix = (vo + hs * 0.9 + sfx * 0.55)[:, None] + mus
mix = np.tanh(mix * 1.05) * 0.95
fl = int(0.4 * SR)
mix[-fl:] *= np.linspace(1, 0, fl)[:, None]

with wave.open(os.path.join(DIR, "mix.wav"), "wb") as w:
    w.setnchannels(2)
    w.setsampwidth(2)
    w.setframerate(SR)
    w.writeframes((np.clip(mix, -1, 1) * 32767).astype(np.int16).tobytes())


np.savez_compressed(os.path.join(DIR, "stems.npz"), vo=vo.astype(np.float32), hs=hs.astype(np.float32),
                    sfx=(sfx * 0.55).astype(np.float32), mus=mus.mean(1).astype(np.float32))


def db(x, a, b):
    return 20 * np.log10(np.sqrt(np.mean(x[int(a * SR) : int(b * SR)] ** 2)) + 1e-9)


for p in phrases:
    a, b = p["start"], p["end"]
    print("%6.2f-%5.2f voice %5.1f dB, music %5.1f, effects %5.1f  %s" % (
        a, b, db(vo, a, b), db(mus, a, b), db(sfx * 0.55, a, b), p["text"]))
huss_phrases = {}
for w in huss_words:
    p = huss_phrases.setdefault(w["line"], {"text": "huss", "start": w["start"], "end": w["end"]})
    p["end"] = w["end"] + 0.15
tl = {
    "words": words + huss_words,
    "phrases": {str(p["line"]): p for p in phrases} | {str(k): v for k, v in huss_phrases.items()},
    "events": ev,
    "duration": DURATION,
    "timemap": [[round(a, 3), round(b, 3)] for a, b in TIMEMAP],
    "shift": round(SHIFT, 3),
}
with open(os.path.join(DIR, "timeline.json"), "w") as f:
    json.dump(tl, f, indent=1)
print("wrote mix.wav (%.2fs) and timeline.json in %s" % (DURATION, DIR))
