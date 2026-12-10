#!/usr/bin/env python3
"""Copy the Instagram token from your clipboard into the .env that analytics.py and post_reel.py read.
Usage: copy the token, then run: python3 marketing/set_ig_token.py
The token is never printed."""
import os, re, subprocess

WT = "/Users/kirtanpalapattu/Kick-Soccer-Ball-For-Player/.claude/worktrees/quizzical-lewin-9e63e0"
p = os.path.expanduser(os.environ.get("IG_ENV", WT + "/.env"))
tok = subprocess.check_output(["pbpaste"], text=True).strip()
if len(tok) < 50 or re.search(r"\s", tok):
    raise SystemExit("Clipboard doesn't look like a token. Copy it from the Explorer's Access Token box and retry.")
s = open(p).read()
if not re.search(r"(?m)^IG_ACCESS_TOKEN=", s):
    raise SystemExit("No IG_ACCESS_TOKEN line in " + p)
open(p, "w").write(re.sub(r"(?m)^IG_ACCESS_TOKEN=.*$", lambda m: "IG_ACCESS_TOKEN=" + tok, s))
print("Updated IG_ACCESS_TOKEN (length %d) in %s" % (len(tok), p))
