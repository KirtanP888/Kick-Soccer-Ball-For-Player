"""Renders the captions, name labels and end banner as full-frame PNGs and writes the plan
for tools/mux.swift.

Run from ad-studio/:  python3 tools/captions.py [--dir out/v2] [--out file.mp4] <crop x y w h> <recording:trim:duration> ...
(one recording:trim:duration per part, in order; trim is where the part starts in that recording)
Reads <dir>/timeline.json (from tools/build_audio.py, or tools/build_vo.py for a recorded voice)
and writes <dir>/overlays/*.png and <dir>/plan.json; --dir defaults to out/.
If the timeline has a "timemap" (recorded time -> finished time, from build_vo.py), the parts are
cut into pieces at its points and each piece is played at the length the map gives it; the
labels and banner, which are in recorded time, move with it.
"""
import argparse
import json
import os
import re

from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "out")
OV = os.path.join(OUT, "overlays")
W, H = 1080, 1920
FONT = "/System/Library/Fonts/Supplemental/Arial Black.ttf"
YELLOW = (255, 221, 0, 255)
WHITE = (255, 255, 255, 255)
BLACK = (0, 0, 0, 255)
# Words drawn in yellow
KEYWORDS = {"legendary", "goat", "aura", "pessi", "penaldo", "mbayype", "noob", "power", "kick"}

# On-screen labels (text, start, end), in the recorded video's time: names when the stars appear, GOAT when it erupts.
LABELS = [
    ("BRONZE NOOB", 7.45, 8.5),
    ("PESSI", 10.8, 12.1),
    ("PENALDO", 15.0, 16.6),
    ("MBAYYPE", 16.6, 18.2),
    ("GOAT AURA", 33.0, 35.4),
]
BANNER = ("Play Power Kick on Roblox", 35.4, 38.4)


def font(size):
    return ImageFont.truetype(FONT, size)


def draw_words(draw, words, y, size, colors, stroke):
    f = font(size)
    space = draw.textlength(" ", font=f)
    widths = [draw.textlength(w, font=f) for w in words]
    total = sum(widths) + space * (len(words) - 1)
    x = (W - total) / 2
    for w, wd, c in zip(words, widths, colors):
        draw.text((x, y), w, font=f, fill=c, stroke_width=stroke, stroke_fill=BLACK, anchor="ls")
        x += wd + space


def clean(w):
    return re.sub(r"[^a-z]", "", w.lower())


def caption_png(name, words):
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    words = [w.upper() for w in words]
    size = 92
    while size > 50 and sum(d.textlength(w + " ", font=font(size)) for w in words) > W - 120:
        size -= 4
    colors = [YELLOW if clean(w) in KEYWORDS else WHITE for w in words]
    draw_words(d, words, 1380, size, colors, 9)
    path = os.path.join(OV, name + ".png")
    img.save(path)
    return path


def label_png(name, text):
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    size = 120
    while d.textlength(text, font=font(size)) > W - 100:
        size -= 6
    draw_words(d, [text], 430, size, [YELLOW], 12)
    path = os.path.join(OV, name + ".png")
    img.save(path)
    return path


def banner_png(name, text):
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    lines = ["PLAY POWER KICK", "ON ROBLOX"]
    f = font(88)
    box = (70, 240, W - 70, 520)
    d.rounded_rectangle(box, radius=40, fill=YELLOW, outline=BLACK, width=10)
    for i, line in enumerate(lines):
        d.text((W / 2, 360 + i * 115), line, font=f, fill=BLACK, anchor="ms")
    path = os.path.join(OV, name + ".png")
    img.save(path)
    return path


def chunks(words):
    """Groups a line's words into captions of up to 3 words, breaking after punctuation."""
    out, cur = [], []
    for w in words:
        cur.append(w)
        if len(cur) == 3 or w["word"][-1] in ",.!?":
            out.append(cur)
            cur = []
    if cur:
        out.append(cur)
    return out


def remapper(tl):
    knots = tl.get("timemap")
    if not knots:
        return lambda t: t
    shift = knots[-1][1] - knots[-1][0]

    def remap(t):
        if t >= knots[-1][0]:
            return t + shift
        for (a0, b0), (a1, b1) in zip(knots, knots[1:]):
            if a0 <= t <= a1:
                return b0 + (t - a0) * (b1 - b0) / (a1 - a0)
        return t

    return remap


def cut_pieces(segments, tl, remap):
    """Splits the parts at the timemap's points; each piece gets "play", its finished length."""
    cuts = sorted({k[0] for k in tl.get("timemap", [])})
    out, at = [], 0.0
    for seg in segments:
        a, b = at, at + seg["duration"]
        pts = [a] + [c for c in cuts if a < c < b] + [b]
        for p0, p1 in zip(pts, pts[1:]):
            piece = {"video": seg["video"], "trim": round(seg["trim"] + p0 - a, 4), "duration": round(p1 - p0, 4)}
            play = remap(p1) - remap(p0)
            if abs(play - (p1 - p0)) > 1e-3:
                piece["play"] = round(play, 4)
            out.append(piece)
        at = b
    return out


def main():
    global OUT, OV
    ap = argparse.ArgumentParser()
    ap.add_argument("--dir", default=OUT)
    ap.add_argument("--out")
    ap.add_argument("crop", nargs=4, type=float)
    ap.add_argument("parts", nargs="+")
    args = ap.parse_args()
    OUT = args.dir
    OV = os.path.join(OUT, "overlays")
    os.makedirs(OV, exist_ok=True)
    crop = args.crop
    segments = []
    for arg in args.parts:
        video, trim, dur = arg.rsplit(":", 2)
        segments.append({"video": os.path.abspath(video), "trim": float(trim), "duration": float(dur)})
    tl = json.load(open(os.path.join(OUT, "timeline.json")))
    remap = remapper(tl)
    segments = cut_pieces(segments, tl, remap)
    overlays = []
    phrases = tl["phrases"]
    if isinstance(phrases, list):
        phrases = {str(i): p for i, p in enumerate(phrases)}
    by_line = {}
    for w in tl["words"]:
        by_line.setdefault(w["line"], []).append(w)
    caps = []
    for li, ws in sorted(by_line.items()):
        for c in chunks(ws):
            caps.append({"words": [w["word"] for w in c], "start": c[0]["start"], "line_end": phrases[str(li)]["end"]})
    caps.sort(key=lambda c: c["start"])
    for i, c in enumerate(caps):
        end = c["line_end"] + 0.3
        if i + 1 < len(caps):
            end = min(end, caps[i + 1]["start"])
        overlays.append({"png": caption_png("cap%02d" % i, c["words"]), "start": c["start"], "end": end})
    for i, (text, s, e) in enumerate(LABELS):
        overlays.append({"png": label_png("label%02d" % i, text), "start": round(remap(s), 3), "end": round(remap(e), 3)})
    overlays.append({"png": banner_png("banner", BANNER[0]), "start": round(remap(BANNER[1]), 3), "end": round(remap(BANNER[2]), 3)})
    plan = {
        "segments": segments,
        "audio": os.path.abspath(os.path.join(OUT, "mix.wav")),
        "out": os.path.abspath(args.out or os.path.join(OUT, "PowerKick.mp4")),
        "duration": tl["duration"],
        "crop": crop,
        "size": [W, H],
        "overlays": [dict(o, png=os.path.abspath(o["png"])) for o in overlays],
    }
    json.dump(plan, open(os.path.join(OUT, "plan.json"), "w"), indent=1)
    print("%d overlays, %d video pieces, plan in %s" % (len(overlays), len(segments), os.path.join(OUT, "plan.json")))


main()
