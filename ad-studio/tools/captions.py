"""Draws the subtitles, name tags and end banner, and writes the plan for tools/mux.swift.
tools/make.py runs it; on its own, from ad-studio/:
  python3 tools/captions.py PowerKick --out ../output/PowerKick.mp4 out/PowerKick/A.mp4 out/PowerKick/B.mp4
The recordings are in order, made with Letterbox and ShotHold (black between shots). Each shot is
found by the black around it and used for the length it has in the video's shot list.
Reads edits/<name>.py and out/<name>/timeline.json; writes overlays/ and plan.json next to it.

Subtitles: one word at a time, all white, lowercase, in the same place near the bottom.
Name tags: yellow, following a head (TAGS in the edit).
"""
import argparse
import json
import os
import re

from PIL import Image, ImageDraw, ImageFont

import find_start
import video

W, H = 1080, 1920
FONT = "/System/Library/Fonts/Supplemental/Arial Rounded Bold.ttf"
WHITE = (255, 255, 255, 255)
YELLOW = (255, 221, 0, 255)
CYAN = (0, 255, 230, 255)
BLACK = (0, 0, 0, 255)
SIZE, STROKE, BASELINE = 104, 11, 1500  # above the buttons and description the apps draw over a short
LINGER = 0.3  # a word stays this long after it ends, unless the next one starts

TAG_SIZE, TAG_STROKE, TAG_GAP, TAG_MARGIN = 76, 9, 30, 36


def fit(draw, text, size, width):
    while draw.textlength(text, font=ImageFont.truetype(FONT, size)) > width:
        size -= 4
    return ImageFont.truetype(FONT, size)


def word_png(path, text, color=WHITE):
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    f = fit(d, text, SIZE, W - 160)
    d.text((W / 2, BASELINE), text, font=f, fill=color, stroke_width=STROKE, stroke_fill=BLACK, anchor="ms")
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


def spell(word, capitals):
    w = re.sub(r"[^a-z0-9'-]", "", word.lower()).strip("-")  # "zero-boy" keeps its dash
    return {c.lower(): c for c in capitals}.get(w, "I" + w[1:] if w == "i" or w.startswith("i'") else w)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("name")
    ap.add_argument("--out", required=True)
    ap.add_argument("recordings", nargs="+")
    args = ap.parse_args()
    V = video.load(args.name)
    folder = os.path.join(video.OUT, args.name)
    ov = os.path.join(folder, "overlays")
    os.makedirs(ov, exist_ok=True)
    tl = json.load(open(os.path.join(folder, "timeline.json")))

    lengths = video.lengths(args.name)
    found = [(rec, a, n) for rec in args.recordings for a, n in find_start.shots(rec)]
    if len(found) != len(lengths):
        raise SystemExit("the video has %d shots, the recordings have %d" % (len(lengths), len(found)))
    c0, c1 = V.CUT or (1e9, 1e9)

    def cut_time(t):
        return video.cut_time(t, V.CUT)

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
    cw, ch = min(w, h * 9 / 16), min(h, w * 16 / 9)  # the 9:16 picture in the middle
    crop = [(w - cw) / 2, (h - ch) / 2, cw, ch]

    tags = json.load(open(os.path.join(video.ROOT, "edits", V.TAGS))) if isinstance(V.TAGS, str) else V.TAGS
    tagged = {name.lower() for name in tags or {}}  # a spoken name stands in yellow over the head, not here
    names = [(t, cut_time(a), cut_time(b)) for t, a, b in V.EXTRA_WORDS]
    words = [(spell(x["word"], V.CAPITALS), x["start"], x["end"]) for x in tl["words"]]
    words = [x for x in words if x[0].lower() not in tagged]
    words = sorted([(t, a, b + LINGER) for t, a, b in words] + names, key=lambda x: x[1])
    overlays = []
    black = getattr(V, "BLACK", None)  # (start, end): the picture is black, words and banner still show
    if black:
        png = os.path.join(ov, "black.png")
        Image.new("RGBA", (W, H), BLACK).save(png)
        overlays.append({"png": png, "start": cut_time(black[0]), "end": cut_time(black[1])})
    said = [re.sub(r"[^a-z0-9']", "", w[0].lower()) for w in words]
    key = {}  # colour of each word that is part of a YELLOW or CYAN phrase, by its number
    for phrases, color in ((getattr(V, "YELLOW", []), YELLOW), (getattr(V, "CYAN", []), CYAN)):
        for phrase in phrases:
            p = [re.sub(r"[^a-z0-9']", "", w) for w in phrase.lower().split()]
            for i in range(len(said)):
                if said[i : i + len(p)] == p:
                    key.update({j: color for j in range(i, i + len(p))})
    for i, (text, a, b) in enumerate(words):
        if i + 1 < len(words):
            b = min(b, words[i + 1][1])
        if a < c0 < b:
            b = c0  # no subtitle runs over the cut
        png = os.path.join(ov, "word%03d.png" % i)
        word_png(png, text, key.get(i, WHITE))
        overlays.append({"png": png, "start": round(a, 3), "end": round(b, 3)})
    for name, track in (tags or {}).items():
        png = os.path.join(ov, "tag_%s.png" % name)
        half = tag_png(png, name) + TAG_MARGIN
        path = [[round(cut_time(t), 3), min(max(x, half), W - half), y - TAG_GAP] for t, x, y in track]
        overlays.append({"png": png, "start": path[0][0], "end": round(path[-1][0] + 1 / 30, 3), "path": path})
    if V.BANNER:
        png = os.path.join(ov, "banner.png")
        banner_png(png, V.BANNER[0])
        overlays.append({"png": png, "start": cut_time(V.BANNER[1]), "end": cut_time(V.BANNER[2])})
    plan = {
        "segments": segments,
        "audio": os.path.abspath(os.path.join(folder, "mix.wav")),
        "out": os.path.abspath(args.out),
        "duration": tl["duration"],
        "crop": crop,
        "size": [W, H],
        "overlays": overlays,
    }
    json.dump(plan, open(os.path.join(folder, "plan.json"), "w"), indent=1)
    print("%d words, %d shots, crop %s" % (len(words), len(segments), crop))


main()
