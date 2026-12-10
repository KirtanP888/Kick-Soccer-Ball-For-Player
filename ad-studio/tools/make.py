"""Makes the finished short with one command. Run from ad-studio/:

  python3 tools/make.py PowerKick                    the whole video -> ../output/PowerKick.mp4
  python3 tools/make.py PowerKick a.mov b.mov        the same, from these recordings
  python3 tools/make.py PowerKick --sound            only the sound -> out/PowerKick/mix.wav
  python3 tools/make.py --listen out/in/voice.mp3    what a new voice-over says, and when

Without recordings on the command line it uses every .mp4 and .mov in out/<name>/, in name order
(A.mp4, B.mp4...). Also saves out/<name>/check.png: a look at the finished video, every second.
"""
import argparse
import os
import subprocess
import sys

import align
import look
import video

TOOLS = os.path.join(video.ROOT, "tools")


def build_tools():
    """Compiles the small Mac programs, if they're missing or older than their source."""
    for name in ("tts", "words", "grab", "bright", "mux"):
        src, exe = os.path.join(TOOLS, name + ".swift"), os.path.join(video.OUT, name)
        if not os.path.exists(exe) or os.path.getmtime(exe) < os.path.getmtime(src):
            print("building", name)
            extra = ["-parse-as-library"] if name == "words" else []
            subprocess.run(["swiftc", "-suppress-warnings", "-O", *extra, src, "-o", exe], check=True)


def listen(path, gap):
    """Prints each stretch of speech with its words, to write LINES and RUNS from."""
    wav = os.path.join(video.CACHE, "listen.wav")
    if os.path.exists(wav):
        os.remove(wav)
    x = align.decode(path, wav)
    runs = align.speech_runs(x / (abs(x).max() + 1e-9) * 0.9, min_gap=gap)
    heard = align.transcribe(wav, os.path.join(video.OUT, "words"), os.path.join(video.CACHE, "listen.json"))
    print("stretch  start    end  length  words")
    for k, (a, b) in enumerate(runs):
        # the transcriber runs early: a word it starts at the very end of a stretch is in the next one
        lo = runs[k - 1][1] - 0.15 if k else 0
        said = [w for t, w in heard if lo <= t and (t < b - 0.15 or k + 1 == len(runs))]
        print("%7d %6.2f %6.2f %7.2f  %s" % (k, a, b, b - a, " ".join(said)))


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("name", nargs="?")
    ap.add_argument("recordings", nargs="*")
    ap.add_argument("--sound", action="store_true")
    ap.add_argument("--listen", metavar="FILE")
    ap.add_argument("--gap", type=float, default=0.25, help="silence (s) that splits two stretches, for --listen")
    ap.add_argument("--out")
    args = ap.parse_args()
    for d in (video.IN, video.CACHE):
        os.makedirs(d, exist_ok=True)
    build_tools()
    if args.listen:
        return listen(args.listen, args.gap)
    if not args.name:
        ap.error("which video? For example: python3 tools/make.py PowerKick")

    folder = os.path.join(video.OUT, args.name)
    os.makedirs(folder, exist_ok=True)
    subprocess.run([sys.executable, os.path.join(TOOLS, "build_vo.py"), args.name], check=True)
    if args.sound:
        return
    recs = args.recordings or [os.path.join(folder, f) for f in sorted(os.listdir(folder)) if f.lower().endswith((".mp4", ".mov")) and os.path.isfile(os.path.join(folder, f))]
    if not recs:
        sys.exit("The sound is done. Now put the recording(s) in out/%s/ and run this again (README.md says how to record)." % args.name)
    out = os.path.abspath(args.out or os.path.join(video.ROOT, "..", "output", args.name + ".mp4"))
    os.makedirs(os.path.dirname(out), exist_ok=True)
    subprocess.run([sys.executable, os.path.join(TOOLS, "captions.py"), args.name, "--out", out, *recs], check=True)
    subprocess.run([os.path.join(video.OUT, "mux"), os.path.join(folder, "plan.json")], check=True)
    length = sum(video.lengths(args.name))
    look.look(out, os.path.join(folder, "check.png"), [t + 0.5 for t in range(int(length))])


# each step is its own program and says what went wrong, so no Python trace on top
try:
    main()
except subprocess.CalledProcessError as e:
    sys.exit(e.returncode or 1)
