"""Prints when the black cover lifts in a recording (the video's time 0):
python3 tools/find_start.py rec.mp4"""
import glob
import os
import subprocess
import sys

from PIL import Image, ImageStat

rec = sys.argv[1]
d = os.path.join(os.path.dirname(os.path.abspath(rec)), "start_" + os.path.basename(rec))
os.makedirs(d, exist_ok=True)
grab = os.path.join(os.path.dirname(__file__), "..", "out", "grab")
ts = ["%.3f" % (i / 30) for i in range(0, 240)]
subprocess.run([grab, rec, os.path.join(d, "t")] + ts, check=True, capture_output=True)
for t in ts:
    im = Image.open(os.path.join(d, "t_%s.png" % t)).convert("L")
    W, H = im.size
    cw = H * 9 / 16
    x0 = (W - cw) / 2
    if ImageStat.Stat(im.crop((int(x0), 0, int(x0 + cw), H))).mean[0] > 1.5:
        print(t)
        break
