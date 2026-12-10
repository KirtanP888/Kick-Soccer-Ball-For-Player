"""Where everything is, and loading a video's edit (edits/<name>.py)."""
import importlib.util
import os
import re

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
OUT = os.path.join(ROOT, "out")  # working files, not in git
IN = os.path.join(OUT, "in")  # voice-overs, music, huss.mp3
CACHE = os.path.join(OUT, "cache")


def load(name):
    spec = importlib.util.spec_from_file_location(name, os.path.join(ROOT, "edits", name + ".py"))
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


def lengths(name):
    """How long each shot is, from the shot list."""
    text = open(os.path.join(ROOT, "videos", name + ".luau")).read()
    return [float(x) for x in re.findall(r"\bduration = ([\d.]+)", re.sub(r"--.*", "", text))]


def cut_time(t, cut):
    """A time as filmed, in the finished video."""
    return t - max(0.0, min(t, cut[1]) - cut[0]) if cut else t
