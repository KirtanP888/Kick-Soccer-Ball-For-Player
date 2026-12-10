"""Finds every shot in a recording made with ShotHold (black between shots):
python3 tools/find_start.py rec.mp4
Prints "start length" in seconds for each stretch that isn't black, at 30 frames a second."""
import json
import os
import subprocess
import sys

BLACK = 1.5  # mean brightness of the 9:16 strip, 0-255
FPS = 30


def folder(rec):
    d = os.path.join(os.path.dirname(os.path.abspath(rec)), "start_" + os.path.basename(rec))
    os.makedirs(d, exist_ok=True)
    return d


def shots(rec):
    """[(start, length)], remembered next to the recording."""
    done = os.path.join(folder(rec), "shots.json")
    if not os.path.exists(done) or os.path.getmtime(done) < os.path.getmtime(rec):
        found = search(rec)
        with open(done, "w") as f:
            json.dump(found, f)
    return [tuple(x) for x in json.load(open(done))]


def search(rec):
    bright = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "out", "bright")
    lines = subprocess.run([bright, rec], capture_output=True, text=True, check=True).stdout.split("\n")
    with open(os.path.join(folder(rec), "size.json"), "w") as f:
        json.dump([int(x) for x in lines[0].split()[1:]], f)
    frames = [tuple(map(float, x.split())) for x in lines[1:] if x]
    # the frame on screen at each 30th of a second
    lit, k = [], 0
    for i in range(int(frames[-1][0] * FPS) + 1):
        while k + 1 < len(frames) and frames[k + 1][0] <= i / FPS + 1e-4:
            k += 1
        lit.append(frames[k][1] > BLACK)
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
    """(width, height) of a recording."""
    p = os.path.join(folder(rec), "size.json")
    if not os.path.exists(p):
        search(rec)
    return tuple(json.load(open(p)))


if __name__ == "__main__":
    for a, n in shots(sys.argv[1]):
        print("%.3f %.3f" % (a, n))
