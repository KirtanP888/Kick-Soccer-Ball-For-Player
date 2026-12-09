"""One picture of many frames: python3 tools/look.py video.mp4 out.png [--grid] t1 t2 ...
Works on finished videos and on landscape recordings (it shows the 9:16 strip in the middle).
--grid draws a line every 100 px of the finished 1080x1920 frame, to read off where a head is."""
import os
import subprocess
import sys
import tempfile

from PIL import Image, ImageDraw

import video

W, H = 1080, 1920


def look(path, out, times, grid=False):
    w = 460 if grid else 230
    h = w * 16 // 9
    cols = 4 if grid else 8
    with tempfile.TemporaryDirectory() as tmp:
        names = ["%.3f" % t for t in times]
        subprocess.run([os.path.join(video.OUT, "grab"), path, os.path.join(tmp, "f")] + names, capture_output=True)
        frames = [(n, os.path.join(tmp, "f_%s.png" % n)) for n in names]
        frames = [(n, Image.open(p).convert("RGB")) for n, p in frames if os.path.exists(p)]
    if not frames:
        raise SystemExit("no frames at those times in " + path)
    sheet = Image.new("RGB", (cols * (w + 4), -(-len(frames) // cols) * (h + 4)))
    for i, (name, im) in enumerate(frames):
        strip = im.height * 9 / 16
        im = im.resize((w, h), Image.LANCZOS, box=((im.width - strip) / 2, 0, (im.width + strip) / 2, im.height))
        d = ImageDraw.Draw(im)
        if grid:
            for x in range(0, W, 100):
                d.line((x * w / W, 0, x * w / W, h), fill=(255, 0, 255) if x % 500 == 0 else (150, 150, 150))
            for y in range(0, H, 100):
                d.line((0, y * h / H, w, y * h / H), fill=(255, 0, 255) if y % 500 == 0 else (150, 150, 150))
                d.text((2, y * h / H), str(y), fill=(255, 255, 0))
        d.rectangle((w - 44, 0, w, 12), fill=(0, 0, 0))
        d.text((w - 42, 1), name, fill=(255, 255, 255))
        sheet.paste(im, (i % cols * (w + 4), i // cols * (h + 4)))
    sheet.save(out)
    print("wrote", out)


if __name__ == "__main__":
    args = [a for a in sys.argv[1:] if a != "--grid"]
    look(args[0], args[1], [float(t) for t in args[2:]], "--grid" in sys.argv)
