"""Contact sheet of the 9:16 strip of a recording: python3 tools/sheet.py rec.mp4 trim out.png t1 t2 ...
(t are video times; trim is where the video starts in the recording)."""
import os
import subprocess
import sys

from PIL import Image

rec, trim, out = sys.argv[1], float(sys.argv[2]), sys.argv[3]
ts = [float(t) for t in sys.argv[4:]]
pre = os.path.join(os.path.dirname(out), "sheet")
subprocess.run([os.path.join(os.path.dirname(__file__), "..", "out", "grab"), rec, pre] + ["%.3f" % (trim + t) for t in ts], check=True, capture_output=True)
thumbs = []
for t in ts:
    im = Image.open("%s_%.3f.png" % (pre, trim + t))
    W, H = im.size
    cw = H * 9 / 16
    x0 = (W - cw) / 2
    thumbs.append(im.crop((int(x0), 0, int(x0 + cw), H)).resize((216, 384)))
sheet = Image.new("RGB", (216 * len(thumbs), 384))
for i, th in enumerate(thumbs):
    sheet.paste(th, (216 * i, 0))
sheet.save(out)
print(out)
