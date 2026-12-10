"""Builds a video's sound: voice, huss bursts, sound effects, music, and the word times for the
subtitles. tools/make.py runs it; on its own, from ad-studio/:
  python3 tools/build_vo.py PowerKick
Reads edits/<name>.py. Writes mix.wav and timeline.json in out/<name>/. Needs out/tts and out/words.

- The voice is split into lines at its silences, and each line starts at its time in LINES. The
  pacing inside a line is the speaker's own; nothing is slowed down. Without a voice file, the
  Mac's own voice stands in, so a video can be drafted before the real voice-over exists.
- Each HUSS time gets a quick "huss huss huss", cut from out/in/huss.mp3 into single breaths
  HUSS_EVERY apart, so they never overlap.
- Word times come from the voice itself (tools/align.py), so subtitles follow the speech.
- Everything is laid out as filmed; CUT is taken out at the end. The music plays straight through
  the cut and catches up inside SILENCE, so no skip is heard.
"""
import argparse
import json
import os
import subprocess
import sys
import wave

import numpy as np

import align
import video
from sfx import SR, lp_fast, music, place

ap = argparse.ArgumentParser()
ap.add_argument("name")
args = ap.parse_args()
V = video.load(args.name)
LINES, RUNS, CUT = V.LINES, V.RUNS, V.CUT
DIR = os.path.join(video.OUT, args.name)
TTS = os.path.join(video.OUT, "tts")
os.makedirs(DIR, exist_ok=True)
DURATION = sum(video.lengths(args.name))

HUSS_EVERY = 0.22  # between breaths in a burst
HUSS_LEN = 0.2  # longest a breath may last, so the next one never overlaps it
MUSIC_RMS = 0.07  # about 10 dB under the voice before it ducks
DRAFT_VOICE = "Reed"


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


def corrected(heard):
    """HEARD in the edit is [(what the transcriber heard, what is said)]: puts the right words in,
    spread evenly over the time of the wrong ones."""
    for wrong, right in getattr(V, "HEARD", []):
        wrong, right = [align.plain(w) for w in wrong.split()], right.split()
        for i in range(len(heard) - len(wrong) + 1):
            if [align.plain(w) for _, w in heard[i : i + len(wrong)]] == wrong:
                a = heard[i][0]
                b = heard[i + len(wrong)][0] if i + len(wrong) < len(heard) else heard[i + len(wrong) - 1][0] + 0.4
                heard[i : i + len(wrong)] = [(a + (b - a) * k / len(right), w) for k, w in enumerate(right)]
                break
    return heard


def draft():
    """The script in the Mac's own voice: (sound, stretches, [(time, word)])."""
    x, stretches, said = np.zeros(SR // 2), [], []
    for k, group in enumerate(RUNS):
        wav, js = os.path.join(DIR, "draft%02d.wav" % k), os.path.join(DIR, "draft%02d.json" % k)
        subprocess.run([TTS, DRAFT_VOICE, "0.55", " ".join(LINES[i][1] for i in group), wav, js],
                       check=True, capture_output=True)
        seg, at = align.load_wav(wav), len(x) / SR
        loud = np.flatnonzero(np.abs(seg) > 0.015) / SR
        stretches.append((at + loud[0], at + loud[-1]))
        said += [(at + w["t"], w["word"]) for w in json.load(open(js))["words"]]
        x = np.concatenate([x, seg, np.zeros(SR // 2)])
    return x, stretches, said


voice = os.path.join(video.IN, V.VOICE)
script = " ".join(text for _, text in LINES).split()
if os.path.exists(voice):
    src = align.decode(voice, os.path.join(DIR, "voice.wav"))
    runs = align.speech_runs(src / (np.abs(src).max() + 1e-9) * 0.9, min_gap=V.MIN_GAP)
    if len(runs) != len(RUNS):
        sys.exit("RUNS has %d stretches of speech, %s has %d: %s\nSee python3 tools/make.py --listen %s" % (
            len(RUNS), V.VOICE, len(runs), [(round(a, 2), round(b, 2)) for a, b in runs], voice))
    # What the transcriber hears must be the script, word for word
    heard = align.transcribe(os.path.join(DIR, "voice.wav"), os.path.join(video.OUT, "words"), os.path.join(DIR, "heard.json"))
    heard = corrected(heard)
    if [align.plain(w) for _, w in heard] != [align.plain(w) for w in script]:
        sys.exit("the voice doesn't match LINES; heard: " + " ".join(w for _, w in heard))
else:
    print("NOTE: no out/in/%s, so this is a draft in the Mac's own voice" % V.VOICE)
    src, runs, heard = draft()
src = src / (np.abs(src).max() + 1e-9) * 0.9

N = int(DURATION * SR)
vo = np.zeros(N + 2 * SR)
words, phrases = [], []
for (r0, r1), group in zip(runs, RUNS):
    a, b = int(max(0, r0 - 0.03) * SR), int(min(len(src) / SR, r1 + 0.08) * SR)
    seg = src[a:b]
    text = " ".join(LINES[i][1] for i in group)
    ws = align.word_times(seg, text, video.CACHE, TTS, [t - a / SR for t, _ in heard[: len(text.split())]])
    heard = heard[len(text.split()) :]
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
        piece = piece * V.LOUDER.get(i, 1)
        on = (np.where(np.abs(piece) > 0.02)[0][:1] / SR)[0] if np.any(np.abs(piece) > 0.02) else 0.0
        start = LINES[i][0]
        at = start - max(0.0, on - 0.01)  # onset lands on the line's time
        place(vo, fade(piece), at)
        for w in lws:
            words.append({"word": w["word"], "start": round(at + w["start"] - s0, 3),
                          "end": round(at + w["end"] - s0, 3), "line": i})
        end = at + len(piece) / SR
        phrases.append({"line": i, "text": " ".join(w["word"] for w in lws), "start": round(start, 3), "end": round(end, 3)})
        last = max(x for x in group if x < (bounds[j + 1][0] if j + 1 < len(bounds) else 99))
        nxt = [t for t, _ in LINES[last + 1 :]][:1]
        if nxt and end > nxt[0] + 0.02:
            print("WARNING: line %d runs %.2fs into the next one" % (i, end - nxt[0]))
vo = vo[:N]

# ---------------------------------------------------------------------------- huss bursts
HUSS = os.path.join(video.IN, "huss.mp3")
LEAD = 0.015  # kept before each loud start


def huss_breaths():
    """The file is the word "me." and a breath, then six breaths of "huss". Cuts each one out."""
    huss = align.decode(HUSS, os.path.join(DIR, "huss.wav"))
    env = align.rms_env(huss, 0.002)
    onsets = []
    for i in range(int(0.3 / 0.002), len(env)):
        if env[i] > 0.2 and env[max(0, i - 20) : i].max() <= 0.2 and (not onsets or i - onsets[-1] > 60):
            onsets.append(i)
    if len(onsets) != 6:
        sys.exit("expected 6 breaths in %s, found %d" % (HUSS, len(onsets)))
    out = []
    for k, i in enumerate(onsets):
        start = int((i * 0.002 - LEAD) * SR)
        end = min(start + int(HUSS_LEN * SR), int((onsets[k + 1] * 0.002 - 0.012) * SR) if k + 1 < 6 else len(huss))
        one = fade(huss[start:end], 0.004, 0.03)
        out.append(one / (np.abs(one).max() + 1e-9) * 0.8)
    return out


# Voice level, smoothed, for ducking
vo_env = np.clip(lp_fast(np.abs(vo), 8) * 14, 0, 1)
hs = np.zeros(N)
huss_words = []
if V.HUSS and not os.path.exists(HUSS):
    print("NOTE: no out/in/huss.mp3, so there is no huss")
elif V.HUSS:
    breaths = huss_breaths()
    for k, c in enumerate(V.HUSS):
        for i in range(3):
            t = c + i * HUSS_EVERY
            x = breaths[(k * 3 + i) % 6]
            place(hs, x, t - LEAD)  # the first one lands on the kick
            huss_words.append({"word": "huss", "start": round(t, 3), "end": round(t + len(x) / SR, 3), "line": 100 + k})

# ---------------------------------------------------------------------------- SFX + music
sfx = np.zeros(N + 3 * SR)
for x, at, gain in V.sounds():
    place(sfx, x, at, gain)
sfx = sfx[:N] * (1 - 0.6 * vo_env)  # effects give way to the voice


def music_file(path):
    """N samples of a stereo track at SR, looped if it is shorter, at a steady level."""
    wav = os.path.join(DIR, "music.wav")
    align.decode(path, wav)
    with wave.open(wav) as w:
        ch = w.getnchannels()
        x = np.frombuffer(w.readframes(w.getnframes()), dtype=np.int16).astype(np.float32).reshape(-1, ch) / 32768
    x = np.resize(x[:, [0, -1]], (N, 2))
    return x / (np.sqrt(np.mean(x**2)) + 1e-9) * MUSIC_RMS


silent = np.ones(N)
if V.SILENCE:
    now = np.arange(N) / SR
    silent[(now >= V.SILENCE[0]) & (now < V.SILENCE[1])] = 0.0
track = os.path.join(video.IN, V.MUSIC) if V.MUSIC else ""
if os.path.exists(track):
    mus = music_file(track)
    mgain = 1 - 0.45 * vo_env
else:
    print("NOTE: no music file, so this has the made-up beat")
    mus = np.stack([music(N)] * 2, axis=1) * 0.5
    mgain = 1 - 0.6 * vo_env
gap = np.convolve(silent, np.ones(882) / 882, "same")  # 20 ms edges, no clicks
gap[-882:] = 1
raw, mus = mus, mus * (mgain * gap)[:, None]

c0, c1 = (int(x * SR) for x in CUT) if CUT else (N, N)
# the music jumps over the cut in the middle of the silence, or else at the cut itself
catch_up = int((V.SILENCE[0] + V.SILENCE[1]) / 2 * SR) if V.SILENCE and int(V.SILENCE[0] * SR) >= c1 else c1


def cut(x):
    return np.concatenate([x[:c0], x[c1:]])


sounds = vo + hs * 0.9 + sfx * 0.55
n = int(0.01 * SR)
if CUT:
    sounds[c0 - n : c0] *= np.linspace(1, 0, n)  # no click where an effect is cut off
played = np.concatenate([raw[: catch_up - (c1 - c0)], raw[catch_up:]])
mus_cut = played * cut(mgain * gap)[:, None]
mix = cut(sounds)[:, None] + mus_cut
mix = np.tanh(mix * 1.05) * 0.95
fl = int(0.4 * SR)
mix[-fl:] *= np.linspace(1, 0, fl)[:, None]

with wave.open(os.path.join(DIR, "mix.wav"), "wb") as w:
    w.setnchannels(2)
    w.setsampwidth(2)
    w.setframerate(SR)
    w.writeframes((np.clip(mix, -1, 1) * 32767).astype(np.int16).tobytes())


def db(x, a, b):
    return 20 * np.log10(np.sqrt(np.mean(x[int(a * SR) : int(b * SR)] ** 2)) + 1e-9)


for p in phrases:
    a, b = p["start"], p["end"]
    print("%6.2f-%5.2f voice %5.1f dB, music %5.1f, effects %5.1f  %s" % (
        a, b, db(vo, a, b), db(mus, a, b), db(sfx * 0.55, a, b), p["text"]))
all_words = [dict(w, **{k: round(video.cut_time(w[k], CUT), 3) for k in ("start", "end")}) for w in words + huss_words]
length = (len(mix)) / SR
tl = {"words": all_words, "duration": round(length, 3)}
with open(os.path.join(DIR, "timeline.json"), "w") as f:
    json.dump(tl, f, indent=1)
print("wrote mix.wav (%.2fs) and timeline.json in %s" % (length, DIR))
