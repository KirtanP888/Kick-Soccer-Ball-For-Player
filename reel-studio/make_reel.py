#!/usr/bin/env python3
"""Turn Studio playtest recordings into a vertical "In this town" style reel.

  python3 make_reel.py story.json            # build the reel
  python3 make_reel.py story.json --durations  # only print the scene-length table D for director.lua

What it does
  1. Speaks each story line with the macOS `say` command (swap in your own TTS mp3s with "audio_dir" in story.json).
  2. Prints/uses the scene lengths: line audio length + gap.
  3. Finds where each Studio take really starts (first non-black frame), cuts the scenes out and joins the takes.
  4. Lays the 4:5 gameplay crop over a blurred 9:16 copy of itself, burns in word-by-word captions
     (white, black outline, lower third), mixes voice over background music, writes a 1080x1920 mp4.

Needs ffmpeg (Mac: `python3 -m venv ff && ff/bin/pip install imageio-ffmpeg`, or `brew install ffmpeg`).
"""
import json, os, re, shutil, subprocess, sys

def find_ffmpeg():
    p = shutil.which("ffmpeg")
    if p:
        return p
    try:
        import imageio_ffmpeg
        return imageio_ffmpeg.get_ffmpeg_exe()
    except ImportError:
        sys.exit("ffmpeg not found: brew install ffmpeg, or pip install imageio-ffmpeg")

FF = find_ffmpeg()

def run(*args):
    return subprocess.run([FF, "-hide_banner", *args], capture_output=True, text=True)

def duration(path):
    out = run("-i", path).stderr
    m = re.search(r"Duration: (\d+):(\d+):([\d.]+)", out)
    return int(m[1]) * 3600 + int(m[2]) * 60 + float(m[3])

def first_non_black(path):
    out = run("-i", path, "-vf", "blackdetect=d=0.15:pix_th=0.04", "-an", "-f", "null", "-").stderr
    m = re.search(r"black_start:0 black_end:([\d.]+)", out)
    return float(m[1]) if m else 0.0

def ass_time(t):
    h, rem = divmod(t, 3600); m, s = divmod(rem, 60)
    return f"{int(h)}:{int(m):02d}:{s:05.2f}"

def main():
    cfg_path = sys.argv[1]
    cfg = json.load(open(cfg_path))
    base = os.path.dirname(os.path.abspath(cfg_path))
    work = os.path.join(base, "_work"); os.makedirs(work, exist_ok=True)
    P = lambda p: p if os.path.isabs(p) else os.path.join(base, os.path.expanduser(p))
    lines, gap = cfg["lines"], cfg.get("gap", 0.15)

    # 1. voice
    wavs, durs = [], []
    for i, line in enumerate(lines, 1):
        out = os.path.join(work, f"line{i}.aiff")
        if "audio_dir" in cfg:
            out = P(os.path.join(cfg["audio_dir"], f"line{i}.mp3"))
        else:
            subprocess.run(["say", "-v", cfg.get("voice", "Reed (English (US))"), "-r", str(cfg.get("rate", 185)), "-o", out, line], check=True)
        wavs.append(out); durs.append(duration(out))
    D = [round(d + gap, 2) for d in durs]
    print("D = {" + ", ".join(str(d) for d in D) + "}   -- paste into director.lua CONFIG.D")
    if "--durations" in sys.argv:
        return
    starts = [sum(D[:i]) for i in range(len(D))]
    hold = cfg.get("end_hold", 0.0)   # extra seconds of the last scene (end card), also set in director.lua D
    total = sum(D) + hold

    # 3. cut takes
    segs = []
    for n, take in enumerate(cfg["takes"]):
        f = P(take["file"]); a, b = take["scenes"]
        t0 = first_non_black(f)
        length = sum(D[a - 1:b]) + (hold if b == len(D) else 0)
        seg = os.path.join(work, f"seg{n}.mp4")
        r = run("-y", "-loglevel", "error", "-ss", f"{t0:.3f}", "-i", f, "-t", f"{length:.3f}", "-an", "-r", "30",
                "-vf", "scale=2272:1200", "-c:v", "libx264", "-crf", "16", "-preset", "fast", seg)
        segs.append(seg)
    lst = os.path.join(work, "segs.txt")
    open(lst, "w").write("".join(f"file '{s}'\n" for s in segs))
    joined = os.path.join(work, "joined.mp4")
    run("-y", "-loglevel", "error", "-f", "concat", "-safe", "0", "-i", lst, "-c", "copy", joined)

    # 4a. captions, one word at a time, split by letter count inside each line's audio
    ass = os.path.join(work, "caps.ass")
    head = ("[Script Info]\nScriptType: v4.00+\nPlayResX: 1080\nPlayResY: 1920\n\n[V4+ Styles]\n"
            "Format: Name,Fontname,Fontsize,PrimaryColour,OutlineColour,BackColour,Bold,Italic,Underline,StrikeOut,ScaleX,ScaleY,Spacing,Angle,BorderStyle,Outline,Shadow,Alignment,MarginL,MarginR,MarginV,Encoding\n"
            f"Style: W,{cfg.get('font', 'Arial Rounded MT Bold')},{cfg.get('font_size', 96)},&H00FFFFFF,&H00000000,&H00000000,1,0,0,0,100,100,0,0,1,7,2,2,40,40,{cfg.get('caption_margin', 430)},1\n\n"
            "[Events]\nFormat: Layer,Start,End,Style,Name,MarginL,MarginR,MarginV,Effect,Text\n")
    ev = []
    for i, line in enumerate(lines):
        words = line.split()
        weights = [max(len(re.sub(r"\W", "", w)), 2) for w in words]
        t = starts[i]; span = durs[i]
        for w, wt in zip(words, weights):
            dt = span * wt / sum(weights)
            ev.append(f"Dialogue: 0,{ass_time(t)},{ass_time(t + dt)},W,,0,0,0,,{re.sub(r'[,.!?]$', '', w)}")
            t += dt
    open(ass, "w").write(head + "\n".join(ev) + "\n")

    # 4b. audio: voice lines at their scene starts + music
    inputs, filt, labels = ["-i", joined], [], []
    for i, w in enumerate(wavs):
        inputs += ["-i", w]
        ms = int(starts[i] * 1000)
        filt.append(f"[{i + 1}:a]adelay={ms}|{ms},volume=1.6[v{i}]")
        labels.append(f"[v{i}]")
    n = len(wavs) + 1
    music = cfg.get("music")
    if music:
        inputs += ["-i", P(music)]
        filt.append(f"[{n}:a]volume={cfg.get('music_volume', 0.22)},atrim=0:{total},afade=t=out:st={total - 2}:d=2[m]")
        labels.append("[m]")
    filt.append("".join(labels) + f"amix=inputs={len(labels)}:normalize=0:duration=longest[a]")

    # 4c. picture: blurred 9:16 backdrop + sharp 4:5 crop, captions on top
    crop_w = "ih*0.8"
    vf = (f"[0:v]split[a][b];[a]scale=1080:1920:force_original_aspect_ratio=increase,crop=1080:1920,boxblur=30:5[bg];"
          f"[b]crop={crop_w}:ih:(iw-{crop_w})/2:0,scale=1080:1350[fg];[bg][fg]overlay=0:(H-h)/2,"
          f"subtitles={ass.replace(':', chr(92) + ':')}:fontsdir=/System/Library/Fonts,format=yuv420p[v]")
    out = P(cfg["out"])
    r = run("-y", "-loglevel", "error", *inputs, "-filter_complex", ";".join([vf] + filt), "-map", "[v]", "-map", "[a]",
            "-t", f"{total:.2f}", "-r", "30", "-c:v", "libx264", "-crf", "19", "-c:a", "aac", "-b:a", "192k", out)
    if r.returncode:
        sys.exit(r.stderr)
    print("wrote", out)

if __name__ == "__main__":
    main()
