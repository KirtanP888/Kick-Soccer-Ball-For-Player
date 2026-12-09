"""Draws the subtitles and end banner as full-frame PNGs and writes the plan for tools/mux.swift.

Run from ad-studio/:
  python3 tools/captions.py --dir out/v4 --out ../output/final.mp4 out/v4/A.mp4 out/v4/B.mp4
The recordings are in order, made with Letterbox and ShotHold (black between shots). Each shot is
found by the black around it and used for the length it has in the video's shot list.
Reads <dir>/timeline.json (tools/build_vo.py); writes <dir>/overlays/*.png and <dir>/plan.json.

Subtitles: one word at a time, all white, lowercase, in the same place near the bottom.
Name tags: the players in tools/tags.json get their name in yellow, following their head.
"""
import argparse
import json
import os
import re

from PIL import Image, ImageDraw, ImageFont

import find_start

HERE = os.path.dirname(os.path.abspath(__file__))
VIDEO = os.path.join(HERE, "..", "videos", "PowerKick.luau")
W, H = 1080, 1920
FONT = "/System/Library/Fonts/Supplemental/Arial Rounded Bold.ttf"
WHITE = (255, 255, 255, 255)
YELLOW = (255, 221, 0, 255)
BLACK = (0, 0, 0, 255)
SIZE, STROKE, BASELINE = 104, 11, 1500  # above the buttons and description the apps draw over a short
LINGER = 0.3  # a word stays this long after it ends, unless the next one starts

# Words that keep their capitals
KEEP = {"i": "I", "i've": "I've", "goat": "GOAT"}
# Names nobody says out loud, shown as subtitles in gaps in the voice: (word, start, end as filmed)
NAMES = [
    ("Bronze", 7.45, 7.95),
    ("Noob", 7.95, 8.5),
]
# Yellow name tags over the players' heads: {name: [[time as filmed, x of the head, y of its top], ...]},
# one entry a frame, measured on these recordings (measure again if those shots are filmed again)
TAGS = os.path.join(HERE, "tags.json")
TAG_SIZE, TAG_STROKE, TAG_GAP, TAG_MARGIN = 76, 9, 30, 36
BANNER = (("Play Power Kick", "on Roblox"), 36.0, 39.0)


def fit(draw, text, size, width):
    while draw.textlength(text, font=ImageFont.truetype(FONT, size)) > width:
        size -= 4
    return ImageFont.truetype(FONT, size)


def word_png(path, text):
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    f = fit(d, text, SIZE, W - 160)
    d.text((W / 2, BASELINE), text, font=f, fill=WHITE, stroke_width=STROKE, stroke_fill=BLACK, anchor="ms")
    img.save(path)


def tag_png(path, text):
    """The name centred in the frame, standing on the middle line. Returns half its width."""
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    f = ImageFont.truetype(FONT, TAG_SIZE)
    d.text((W / 2, H / 2), text, font=f, fill=YELLOW, stroke_width=TAG_STROKE, stroke_fill=BLACK, anchor="ms")
    img.save(path)
    return d.textlength(text, font=f) / 2 + TAG_STROKE


def banner_png(path, lines):
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle((70, 240, W - 70, 520), radius=40, fill=YELLOW, outline=BLACK, width=10)
    f = fit(d, max(lines, key=len), 100, W - 260)
    for i, line in enumerate(lines):
        d.text((W / 2, 362 + i * 112), line, font=f, fill=BLACK, anchor="ms")
    img.save(path)


def spell(word):
    w = re.sub(r"[^a-z']", "", word.lower())
    return KEEP.get(w, w)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--dir", required=True)
    ap.add_argument("--out", required=True)
    ap.add_argument("recordings", nargs="+")
    args = ap.parse_args()
    ov = os.path.abspath(os.path.join(args.dir, "overlays"))
    os.makedirs(ov, exist_ok=True)
    tl = json.load(open(os.path.join(args.dir, "timeline.json")))

    lengths = [float(x) for x in re.findall(r"^\t\t\tduration = ([\d.]+),", open(VIDEO).read(), re.M)]
    found = [(rec, a, n) for rec in args.recordings for a, n in find_start.shots(rec)]
    if len(found) != len(lengths):
        raise SystemExit("the video has %d shots, the recordings have %d" % (len(lengths), len(found)))
    c0, c1 = tl["cut"]  # as filmed; must run to the end of its shot

    def cut_time(t):
        return t - max(0.0, min(t, c1) - c0)

    segments, at = [], 0.0
    for (rec, a, n), want in zip(found, lengths):
        if n < want - 0.07:
            raise SystemExit("%s: the shot at %.2f s lasts %.2f s, not %.2f" % (rec, a, n, want))
        at += want
        if at - want < c0 < at:
            if abs(at - c1) > 0.01:
                raise SystemExit("the cut ends at %.2f s, but its shot ends at %.2f" % (c1, at))
            want = round(want - (c1 - c0), 4)
        segments.append({"video": os.path.abspath(rec), "trim": round(a, 4), "duration": want})
    total = sum(s["duration"] for s in segments)
    if abs(total - tl["duration"]) > 0.01:
        raise SystemExit("shots add up to %.2f s, the audio is %.2f s" % (total, tl["duration"]))
    w, h = find_start.size(args.recordings[0])
    crop = [(w - h * 9 / 16) / 2, 0, h * 9 / 16, h]

    names = [(t, cut_time(a), cut_time(b)) for t, a, b in NAMES]
    words = [(spell(x["word"]), x["start"], x["end"]) for x in tl["words"]]
    words = sorted([(t, a, b + LINGER) for t, a, b in words] + names, key=lambda x: x[1])
    overlays = []
    for i, (text, a, b) in enumerate(words):
        if i + 1 < len(words):
            b = min(b, words[i + 1][1])
        if a < c0 < b:
            b = c0  # no subtitle runs over the cut
        png = os.path.join(ov, "word%03d.png" % i)
        word_png(png, text)
        overlays.append({"png": png, "start": round(a, 3), "end": round(b, 3)})
    for name, track in json.load(open(TAGS)).items():
        png = os.path.join(ov, "tag_%s.png" % name)
        half = tag_png(png, name) + TAG_MARGIN
        path = [[round(cut_time(t), 3), min(max(x, half), W - half), y - TAG_GAP] for t, x, y in track]
        overlays.append({"png": png, "start": path[0][0], "end": round(path[-1][0] + 1 / 30, 3), "path": path})
    png = os.path.join(ov, "banner.png")
    banner_png(png, BANNER[0])
    overlays.append({"png": png, "start": cut_time(BANNER[1]), "end": cut_time(BANNER[2])})
    plan = {
        "segments": segments,
        "audio": os.path.abspath(os.path.join(args.dir, "mix.wav")),
        "out": os.path.abspath(args.out),
        "duration": tl["duration"],
        "crop": crop,
        "size": [W, H],
        "overlays": overlays,
    }
    json.dump(plan, open(os.path.join(args.dir, "plan.json"), "w"), indent=1)
    print("%d words, %d shots, crop %s" % (len(words), len(segments), crop))


main()
