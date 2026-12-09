"""Finds every shot in a recording made with ShotHold (black between shots):
python3 tools/find_start.py rec.mp4
Prints "start length" in seconds for each stretch that isn't black, at 30 frames a second."""
import json
import os
import subprocess
import sys

from PIL import Image, ImageStat

BLACK = 1.5  # mean brightness of the 9:16 strip, 0-255
FPS = 30
LONGEST = 180  # s of a recording that are searched


def shots(rec):
    """[(start, length)], remembered next to the recording, since looking at every frame is slow."""
    done = os.path.join(os.path.dirname(os.path.abspath(rec)), "start_" + os.path.basename(rec), "shots.json")
    if not os.path.exists(done) or os.path.getmtime(done) < os.path.getmtime(rec):
        found = search(rec)
        with open(done, "w") as f:
            json.dump(found, f)
    return [tuple(x) for x in json.load(open(done))]


def search(rec):
    d = os.path.join(os.path.dirname(os.path.abspath(rec)), "start_" + os.path.basename(rec))
    os.makedirs(d, exist_ok=True)
    grab = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "out", "grab")
    ts = ["%.3f" % (i / FPS) for i in range(0, LONGEST * FPS)]
    # (grab stops at the end of the recording)
    subprocess.run([grab, rec, os.path.join(d, "t")] + ts, capture_output=True)
    lit = []
    for t in ts:
        p = os.path.join(d, "t_%s.png" % t)
        if not os.path.exists(p):
            break
        im = Image.open(p).convert("L").reduce(4)
        w, h = im.size
        cw = h * 9 / 16
        x0 = (w - cw) / 2
        lit.append(ImageStat.Stat(im.crop((int(x0), 0, int(x0 + cw), h))).mean[0] > BLACK)
    out, start = [], None
    for i, on in enumerate(lit + [False]):
        if on and start is None:
            start = i
        elif not on and start is not None:
            if i - start > FPS / 2:
                out.append((start / FPS, (i - start) / FPS))
            start = None
    return out


def size(rec):
    """(width, height) of a recording already searched by shots()."""
    d = os.path.join(os.path.dirname(os.path.abspath(rec)), "start_" + os.path.basename(rec))
    return Image.open(os.path.join(d, "t_0.000.png")).size


if __name__ == "__main__":
    for a, n in shots(sys.argv[1]):
        print("%.3f %.3f" % (a, n))
