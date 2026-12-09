"""Word timings for a recorded voice line, from the speech itself.

Splits a recording into lines at its silences, then times each line's words by aligning it
(MFCC + dynamic time warping) to the same line spoken by a macOS voice, whose word start
times AVSpeechSynthesizer reports. Each word start is then nudged to the nearest dip in the
recording's loudness, so captions pop on where the word really begins.

Used by tools/build_vo.py. Needs out/tts (swiftc -O tools/tts.swift -o out/tts).
"""
import json
import os
import subprocess
import wave

import numpy as np

SR = 44100
HOP = 0.01  # feature step (s)


def load_wav(path, sr=SR):
    with wave.open(path) as w:
        ch, fr = w.getnchannels(), w.getframerate()
        x = np.frombuffer(w.readframes(w.getnframes()), dtype=np.int16).astype(np.float32) / 32768
    x = x.reshape(-1, ch).mean(1)
    if fr != sr:
        x = np.interp(np.arange(0, len(x), fr / sr), np.arange(len(x)), x)
    return x


def decode(src, dst):
    """Any audio file macOS can read (mp3, m4a, wav) -> 16-bit WAV at SR."""
    if not os.path.exists(dst) or os.path.getmtime(dst) < os.path.getmtime(src):
        subprocess.run(["afconvert", "-f", "WAVE", "-d", "LEI16@%d" % SR, src, dst], check=True)
    return load_wav(dst)


def rms_env(x, hop=HOP):
    h = int(hop * SR)
    n = len(x) // h
    return np.sqrt(np.mean(x[: n * h].reshape(n, h) ** 2, axis=1))


def speech_runs(x, thr=0.015, min_gap=0.12, min_len=0.08):
    """(start, end) seconds of the stretches louder than thr, joining gaps shorter than min_gap."""
    e = rms_env(x)
    act = e > thr
    runs, s = [], None
    for i, a in enumerate(np.append(act, False)):
        if a and s is None:
            s = i
        elif not a and s is not None:
            runs.append([s, i])
            s = None
    merged = []
    for a, b in runs:
        if merged and (a - merged[-1][1]) * HOP < min_gap:
            merged[-1][1] = b
        else:
            merged.append([a, b])
    return [(a * HOP, b * HOP) for a, b in merged if (b - a) * HOP >= min_len]


# ---------------------------------------------------------------------------- features
def _mel_bank(n_fft, n_mels=40, fmin=60, fmax=8000):
    def hz2mel(f):
        return 2595 * np.log10(1 + f / 700)

    def mel2hz(m):
        return 700 * (10 ** (m / 2595) - 1)

    pts = mel2hz(np.linspace(hz2mel(fmin), hz2mel(fmax), n_mels + 2))
    bins = np.floor((n_fft + 1) * pts / SR).astype(int)
    fb = np.zeros((n_mels, n_fft // 2 + 1))
    for m in range(1, n_mels + 1):
        a, c, b = bins[m - 1], bins[m], bins[m + 1]
        fb[m - 1, a:c] = (np.arange(a, c) - a) / max(1, c - a)
        fb[m - 1, c:b] = (b - np.arange(c, b)) / max(1, b - c)
    return fb


def mfcc(x, n=13):
    win = int(0.025 * SR)
    h = int(HOP * SR)
    n_fft = 2048
    x = np.append(x, np.zeros(win))
    frames = np.lib.stride_tricks.sliding_window_view(x, win)[::h][: len(x) // h]
    spec = np.abs(np.fft.rfft(frames * np.hamming(win), n_fft)) ** 2
    mel = np.log(spec @ _mel_bank(n_fft).T + 1e-8)
    k = np.arange(mel.shape[1])
    dct = np.cos(np.pi / mel.shape[1] * (k[None, :] + 0.5) * np.arange(n)[:, None])
    c = mel @ dct.T
    c = c[:, 1:]  # drop loudness
    c -= c.mean(0)
    c /= c.std(0) + 1e-6
    d = np.gradient(c, axis=0)
    return np.hstack([c, d * 0.5])


def dtw_path(a, b):
    """Index pairs (i, j) of the cheapest monotonic alignment of feature rows a and b."""
    cost = np.sqrt(((a[:, None, :] - b[None, :, :]) ** 2).sum(-1))
    n, m = cost.shape
    acc = np.full((n + 1, m + 1), np.inf)
    acc[0, 0] = 0
    for i in range(1, n + 1):
        row = cost[i - 1]
        prev = acc[i - 1]
        cur = acc[i]
        for j in range(1, m + 1):
            cur[j] = row[j - 1] + min(prev[j - 1], prev[j] + 0.3, cur[j - 1] + 0.3)
    i, j, path = n, m, []
    while i > 0 and j > 0:
        path.append((i - 1, j - 1))
        k = np.argmin([acc[i - 1, j - 1], acc[i - 1, j] + 0.3, acc[i, j - 1] + 0.3])
        if k == 0:
            i, j = i - 1, j - 1
        elif k == 1:
            i -= 1
        else:
            j -= 1
    return path[::-1]


# ---------------------------------------------------------------------------- alignment
def reference(text, cache, tts_bin, voice="Reed", rate="0.5"):
    import zlib

    key = "ref_%s_%d" % (voice.split()[0], zlib.crc32(text.encode()) % 1000000)
    wav, js = os.path.join(cache, key + ".wav"), os.path.join(cache, key + ".json")
    if not os.path.exists(wav):
        subprocess.run([tts_bin, voice, rate, text, wav, js], check=True, capture_output=True)
    x = load_wav(wav)
    words = json.load(open(js))["words"]
    return x, words


def trim_silence(x, thr=0.01):
    idx = np.where(np.abs(x) > thr)[0]
    if not len(idx):
        return x, 0.0
    a, b = max(0, idx[0] - 220), min(len(x), idx[-1] + 220)
    return x[a:b], a / SR


def word_times(seg, text, cache, tts_bin):
    """[{word, start, end}] in seconds from the start of seg, for the words of text."""
    ref, rwords = reference(text, cache, tts_bin)
    ref, shift = trim_silence(ref)
    fa, fb = mfcc(ref), mfcc(seg)
    path = dtw_path(fa, fb)
    # map a reference time to the recording time through the path (mean j for that i)
    by_i = {}
    for i, j in path:
        by_i.setdefault(i, []).append(j)

    def to_seg(t):
        i = int(round(t / HOP))
        i = min(max(i, 0), len(fa) - 1)
        return min(by_i[i]) * HOP

    env = rms_env(seg)
    starts = []
    for k, w in enumerate(rwords):
        t = to_seg(max(0.0, w["t"] - shift)) if k > 0 else 0.0
        if k > 0:
            # nudge to the quietest frame within 60 ms, the gap or dip before the word
            c = int(round(t / HOP))
            lo, hi = max(1, c - 6), min(len(env) - 1, c + 7)
            if hi > lo:
                c = lo + int(np.argmin(env[lo:hi]))
            t = c * HOP
        starts.append(t)
    for k in range(1, len(starts)):  # keep order with at least 60 ms per word
        starts[k] = max(starts[k], starts[k - 1] + 0.06)
    dur = len(seg) / SR
    out = []
    for k, w in enumerate(rwords):
        end = starts[k + 1] if k + 1 < len(starts) else dur
        out.append({"word": w["word"], "start": round(starts[k], 3), "end": round(end, 3)})
    return out
