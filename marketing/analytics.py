#!/usr/bin/env python3
"""Power Kick marketing analytics: Instagram Reels + YouTube Shorts (stdlib only, read-only).

  analytics.py pull          snapshot current stats from Instagram and YouTube into data/snapshots.jsonl
  analytics.py report        write reports/latest.md (and print it): leaderboards, what to make more of
  analytics.py yt-login      one-time Google sign-in with read-only scopes (YouTube stats)
  analytics.py run           pull + report

Nothing here posts, edits or deletes anything. Credentials stay outside the repo.

Paths (override with env vars):
  IG_ENV      file with IG_USER_ID / IG_ACCESS_TOKEN        (default: quizzical-lewin worktree's .env)
  IG_DIR      folder with posts.json, posted.json, youtube_posted.json, client_secret.json
  YT_READ_TOKEN  where the read-only YouTube token is kept   (default ~/.config/power-kick/youtube_read_token.json)
  EDITS_TAGS  hand-tagged metadata (default marketing/content_tags.json)
"""
import base64, hashlib, http.server, json, os, re, secrets, statistics, sys, time, urllib.parse, urllib.request
from collections import defaultdict
from datetime import datetime

HERE = os.path.dirname(os.path.abspath(__file__))
DATA = os.path.join(HERE, "data")
REPORTS = os.path.join(HERE, "reports")
SNAP = os.path.join(DATA, "snapshots.jsonl")
WT = "/Users/kirtanpalapattu/Kick-Soccer-Ball-For-Player/.claude/worktrees/quizzical-lewin-9e63e0"
IG_ENV = os.path.expanduser(os.environ.get("IG_ENV", WT + "/.env"))
IG_DIR = os.path.expanduser(os.environ.get("IG_DIR", WT + "/instagram"))
YT_TOKEN = os.path.expanduser(os.environ.get("YT_READ_TOKEN", "~/.config/power-kick/youtube_read_token.json"))
TAGS = os.path.expanduser(os.environ.get("EDITS_TAGS", os.path.join(HERE, "content_tags.json")))
G = "https://graph.facebook.com/v21.0"
YT_SCOPES = "https://www.googleapis.com/auth/youtube.readonly"
RAW = [False]  # set by cmd_report when reach data is unavailable
MIN_N = 3  # smallest group we are willing to draw a conclusion from


def jload(path, default):
    return json.load(open(path)) if os.path.exists(path) else default


def http_json(url, data=None, headers=None):
    req = urllib.request.Request(url, urllib.parse.urlencode(data).encode() if data else None, headers or {})
    try:
        return json.load(urllib.request.urlopen(req, timeout=60))
    except urllib.error.HTTPError as e:
        return {"_error": e.read().decode()[:400], "_code": e.code}


# ───────────────────────── Instagram ─────────────────────────
IG_METRICS = ["reach", "views", "saved", "shares", "likes", "comments", "total_interactions",
              "ig_reels_avg_watch_time", "ig_reels_video_view_total_time"]


def ig_pull(posted):
    env = dict(l.strip().split("=", 1) for l in open(IG_ENV) if "=" in l)
    uid, tok = env["IG_USER_ID"], env["IG_ACCESS_TOKEN"]
    acct = http_json(f"{G}/{uid}?fields=followers_count,media_count&access_token={tok}")
    out = []
    for e in posted:
        row = {"platform": "instagram", "order": e["order"], "id": e["media_id"], "url": e["permalink"],
               "posted_at": e["posted_at"]}
        got = http_json(f"{G}/{e['media_id']}/insights?metric={','.join(IG_METRICS)}&access_token={tok}")
        if "_error" in got:  # some metrics are not valid on every media/version: fetch one by one
            got = {"data": []}
            for m in IG_METRICS:
                r = http_json(f"{G}/{e['media_id']}/insights?metric={m}&access_token={tok}")
                got["data"] += r.get("data", [])
        for m in got["data"]:
            row[m["name"]] = m["values"][0]["value"]
        row["insights_ok"] = "reach" in row
        base = http_json(f"{G}/{e['media_id']}?fields=like_count,comments_count&access_token={tok}")
        row.setdefault("likes", base.get("like_count"))
        row.setdefault("comments", base.get("comments_count"))
        out.append(row)
    return out, {"followers": acct.get("followers_count"), "media_count": acct.get("media_count")}


# ───────────────────────── YouTube ─────────────────────────
def yt_login():
    cfg = json.load(open(os.path.join(IG_DIR, "client_secret.json")))["installed"]
    ver = secrets.token_urlsafe(64)
    chal = base64.urlsafe_b64encode(hashlib.sha256(ver.encode()).digest()).rstrip(b"=").decode()
    got = {}

    class H(http.server.BaseHTTPRequestHandler):
        def do_GET(self):
            got.update({k: v[0] for k, v in urllib.parse.parse_qs(urllib.parse.urlparse(self.path).query).items()})
            self.send_response(200); self.send_header("Content-Type", "text/html"); self.end_headers()
            self.wfile.write(b"<h3>Signed in. Close this tab.</h3>")
        def log_message(self, *a): pass

    srv = http.server.HTTPServer(("127.0.0.1", 0), H)
    redirect = f"http://127.0.0.1:{srv.server_port}"
    url = cfg["auth_uri"] + "?" + urllib.parse.urlencode({
        "client_id": cfg["client_id"], "redirect_uri": redirect, "response_type": "code", "scope": YT_SCOPES,
        "access_type": "offline", "prompt": "consent", "code_challenge": chal, "code_challenge_method": "S256"})
    print("Open this URL, sign in as the channel's Google account (rainbowchicken818):\n" + url)
    srv.handle_request()
    tok = http_json(cfg["token_uri"], {"code": got["code"], "client_id": cfg["client_id"], "redirect_uri": redirect,
                                       "client_secret": cfg.get("client_secret", ""), "code_verifier": ver,
                                       "grant_type": "authorization_code"})
    if "_error" in tok:
        sys.exit(tok["_error"])
    os.makedirs(os.path.dirname(YT_TOKEN), exist_ok=True)
    fd = os.open(YT_TOKEN, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600)
    with os.fdopen(fd, "w") as f:
        json.dump(tok, f)
    print("Saved read-only YouTube token.")


def yt_access():
    if not os.path.exists(YT_TOKEN):
        return None
    cfg = json.load(open(os.path.join(IG_DIR, "client_secret.json")))["installed"]
    t = json.load(open(YT_TOKEN))
    r = http_json(cfg["token_uri"], {"client_id": cfg["client_id"], "client_secret": cfg.get("client_secret", ""),
                                     "refresh_token": t["refresh_token"], "grant_type": "refresh_token"})
    return r.get("access_token")


def yt_pull(uploaded):
    acc = yt_access()
    if not acc or not uploaded:
        return [], False
    ids = ",".join(u["video_id"] for u in uploaded)
    r = http_json(f"https://www.googleapis.com/youtube/v3/videos?part=statistics,status&id={ids}",
                  headers={"Authorization": "Bearer " + acc})
    if "_error" in r:
        print("YouTube pull failed:", r["_error"]); return [], False
    by = {i["id"]: i for i in r.get("items", [])}
    out = []
    for u in uploaded:
        i = by.get(u["video_id"])
        if not i:
            continue
        s = i["statistics"]
        out.append({"platform": "youtube", "order": u["order"], "id": u["video_id"], "url": u["url"],
                    "posted_at": u["uploaded_at"], "views": int(s.get("viewCount", 0)),
                    "likes": int(s.get("likeCount", 0)), "comments": int(s.get("commentCount", 0)),
                    "privacy": i["status"]["privacyStatus"]})
    return out, True


# ───────────────────────── Features ─────────────────────────
def features(order, post, tags):
    cap = post.get("caption", "")
    t = post.get("title", "")
    if re.search(r"first kick", t, re.I): kind = "first-kick clip"
    elif re.search(r"Rebirth", t): kind = "mini-series (rebirth)"
    elif re.fullmatch(r"Ep \d+.*", t): kind = "story series (Ep N)"
    else: kind = "standalone story"
    hook = "In this town…" if cap.lower().startswith("in this town") else "other hook"
    cta = "follow CTA" if re.search(r"follow", cap, re.I) else ("play CTA" if re.search(r"play|jump into|try kicking", cap, re.I) else "no CTA")
    q = "ends on question" if cap.strip().split("\n")[-1].rstrip().endswith("?") or "?" in cap.split("\n")[-1] else "no question"
    f = {"content": kind, "hook": hook, "cta": cta, "question": q,
         "caption_len": "short (<80 chars)" if len(cap) < 80 else ("medium" if len(cap) < 220 else "long (220+)")}
    f.update(tags.get(str(order), {}))
    f.setdefault("edit_tool", "unknown")
    return f


# ───────────────────────── Pull ─────────────────────────
def cmd_pull():
    posted = jload(os.path.join(IG_DIR, "posted.json"), [])
    ytl = jload(os.path.join(IG_DIR, "youtube_posted.json"), [])
    os.makedirs(DATA, exist_ok=True)
    rows, acct = ig_pull(posted)
    yrows, yt_ok = yt_pull(ytl)
    snap = {"at": datetime.now().isoformat(timespec="seconds"), "account": acct, "yt_ok": yt_ok, "rows": rows + yrows}
    with open(SNAP, "a") as f:
        f.write(json.dumps(snap) + "\n")
    print(f"snapshot: {len(rows)} IG, {len(yrows)} YT rows" + ("" if yt_ok else "  (YouTube skipped: run `analytics.py yt-login`)"))


# ───────────────────────── Report ─────────────────────────
def div(a, b):
    return (a or 0) / b if b else None


def ig_scores(r):
    """Reach-normalised quality signals. Weights are OUR heuristic, not Meta's: sends > saves > comments > likes,
    because Instagram says sends/reach is its strongest signal for reaching non-followers."""
    reach = r.get("reach") or r.get("views") or 0  # Instagram reports reach with a delay; views arrive first
    if not reach:  # insights permission missing: rank by raw counts so the report still says something
        raw = (r.get("likes") or 0) + 3 * (r.get("comments") or 0)
        return {"reach": None, "views": None, "send_rate": None, "save_rate": None, "like_rate": None,
                "avg_watch_s": None, "score": raw, "raw": True, "likes": r.get("likes"), "comments": r.get("comments")}
    eng = div((r.get("shares") or 0) * 3 + (r.get("saved") or 0) * 2 + (r.get("comments") or 0) * 1.5 + (r.get("likes") or 0), reach)
    return {"reach": reach, "views": r.get("views"), "reach_is_views": not r.get("reach"), "send_rate": div(r.get("shares"), reach), "save_rate": div(r.get("saved"), reach),
            "like_rate": div(r.get("likes"), reach), "avg_watch_s": (r.get("ig_reels_avg_watch_time") or 0) / 1000 or None,
            "score": eng, "raw": False}


def pct(x): return "–" if x is None else f"{x*100:.1f}%"
def num(x): return "–" if x is None else f"{x:,.0f}"


def latest_rows():
    if not os.path.exists(SNAP):
        sys.exit("No snapshots yet: run `analytics.py pull` first.")
    snaps = [json.loads(l) for l in open(SNAP) if l.strip()]
    return snaps


def group_table(items, key, metric, title):
    g = defaultdict(list)
    for it in items:
        if it["s"].get(metric) is not None:
            g[it["f"].get(key, "?")].append(it["s"][metric])
    if len(g) < 2:
        return []
    allv = [v for vs in g.values() for v in vs]
    med = statistics.median(allv)
    lines = [f"**{title}**", "", "| Group | n | median | vs overall |", "|---|---|---|---|"]
    best = None
    for k, vs in sorted(g.items(), key=lambda kv: -statistics.median(kv[1])):
        m = statistics.median(vs)
        ratio = m / med if med else None
        flag = "" if len(vs) >= MIN_N else " ⚠ small n"
        fmt = pct if (metric.endswith("rate") or metric == "score") and not RAW[0] else num
        lines.append(f"| {k} | {len(vs)} | {fmt(m)} | {'–' if ratio is None else f'{ratio:.2f}x'}{flag} |")
        if len(vs) >= MIN_N and ratio and ratio >= 1.3 and not best:
            best = (k, ratio)
    return lines + [""], best


def cmd_report():
    snaps = latest_rows()
    last = snaps[-1]
    posts = {p["order"]: p for p in jload(os.path.join(IG_DIR, "posts.json"), {"posts": []})["posts"]}
    tags = jload(TAGS, {})
    ig = [r for r in last["rows"] if r["platform"] == "instagram"]
    yt = [r for r in last["rows"] if r["platform"] == "youtube"]
    items = []
    for r in ig:
        items.append({"r": r, "s": ig_scores(r), "f": features(r["order"], posts.get(r["order"], {}), tags),
                      "title": posts.get(r["order"], {}).get("title", f"#{r['order']}")})
    L = [f"# Power Kick marketing report", f"_Snapshot {last['at']} · Instagram followers: {num(last['account'].get('followers'))}_", ""]
    if len(items) < 8:
        L += [f"> ⚠ Only {len(items)} Instagram reels have data. Treat everything below as a hint, not a verdict. Groups need n≥{MIN_N} before they are flagged.", ""]

    raw = bool(items) and all(it["s"]["raw"] for it in items)
    RAW[0] = raw
    if raw:
        L += ["> ⛔ **Instagram insights are blocked** (Graph API error #10: the access token lacks the `instagram_manage_insights` permission). "
              "Reach, sends, saves and watch time are unavailable, so this report ranks by likes + 3×comments only. "
              "Regenerate the token with that permission (see marketing/README.md) and re-run.", ""]
    # leaderboard
    if raw:
        L += ["## Instagram leaderboard (likes + 3×comments, no reach data)", "", "| # | Reel | Likes | Comments | Score |", "|---|---|---|---|---|"]
        for i, it in enumerate(sorted(items, key=lambda x: -x["s"]["score"]), 1):
            L.append(f"| {i} | [{it['title']}]({it['r']['url']}) | {it['s']['likes']} | {it['s']['comments']} | {it['s']['score']} |")
        L.append("")
    else:
      L += ["## Instagram leaderboard (by quality score)", "",
          "Score = (3×sends + 2×saves + 1.5×comments + likes) ÷ reach. Sends/reach is the signal Instagram says matters most for reaching new people. "
          "Where Instagram hasn't reported reach yet (it lags), views are used as the denominator.", "",
          "| # | Reel | Reach | Sends/reach | Saves/reach | Likes/reach | Avg watch | Score |", "|---|---|---|---|---|---|---|---|"]
      for i, it in enumerate(sorted(items, key=lambda x: -(x["s"]["score"] or 0)), 1):
        s = it["s"]
        L.append(f"| {i} | [{it['title']}]({it['r']['url']}) | {num(s['reach'])} | {pct(s['send_rate'])} | {pct(s['save_rate'])} | {pct(s['like_rate'])} | "
                 f"{'–' if not s['avg_watch_s'] else f'{s['avg_watch_s']:.1f}s'} | {pct(s['score'])} |")
      L.append("")

    # what to make more of
    insights = []
    L += ["## What type of reel works best?", ""]
    for key, label in [("content", "Content type"), ("hook", "Hook"), ("cta", "Call to action"), ("question", "Ends on a question"),
                       ("caption_len", "Caption length"), ("edit_tool", "Editing app")]:
        for metric, mlabel in ([("score", "engagement (likes + 3×comments)")] if raw else [("score", "quality score"), ("reach", "reach")]):
            res = group_table(items, key, metric, f"{label}: median {mlabel}")
            if res:
                L += res[0]
                if res[1]:
                    insights.append(f"{label} “{res[1][0]}” beats the median {mlabel} by {res[1][1]:.1f}x: make more.")
    if not insights:
        insights.append("No group has enough reels (n≥%d) with a clear lead yet. Keep posting a mix and re-run." % MIN_N)

    # series retention
    series = sorted([it for it in items if it["f"]["content"] == "story series (Ep N)"], key=lambda x: x["r"]["order"])
    if len(series) >= 3 and series[0]["s"]["reach"] and not raw:
        L += ["## Series drop-off (is the audience following the story?)", "", "| Ep | Reach | vs Ep 1 |", "|---|---|---|"]
        for it in series:
            L.append(f"| {it['title']} | {num(it['s']['reach'])} | {it['s']['reach']/series[0]['s']['reach']:.2f}x |")
        L.append("")

    # posting time
    byh = defaultdict(list)
    for it in items:
        if it["s"]["reach"] or raw:
            byh["morning/afternoon (before 17:00)" if int(it["r"]["posted_at"][11:13]) < 17 else "evening (17:00+)"].append(it["s"]["score"] if raw else it["s"]["reach"])
    if len(byh) == 2:
        L += ["## Posting time", ""] + [f"- {k}: median {'engagement' if raw else 'reach'} {num(statistics.median(v))} (n={len(v)})" for k, v in byh.items()]
        L.append("")

    # cross-platform
    if yt:
        L += ["## YouTube Shorts", "", "| Short | Views | Likes | Comments | Visibility |", "|---|---|---|---|---|"]
        for r in sorted(yt, key=lambda r: -r["views"]):
            L.append(f"| [{posts.get(r['order'], {}).get('title', r['order'])}]({r['url']}) | {num(r['views'])} | {num(r['likes'])} | {num(r['comments'])} | {r['privacy']} |")
        L.append("")
        priv = [r for r in yt if r["privacy"] != "public"]
        if priv:
            insights.append(f"{len(priv)} Shorts are still private (API project unaudited): their views are 0 until switched to public in Studio.")
        both = {r["order"] for r in yt if r["privacy"] == "public"} & {it["r"]["order"] for it in items}
        if both:
            L += ["Reels that work on both platforms (public on YT): " + ", ".join(sorted(str(posts[o]["title"]) for o in both if o in posts)), ""]
    elif not last.get("yt_ok"):
        insights.append("YouTube stats not connected: run `python3 marketing/analytics.py yt-login` once.")

    # A/B on Edits app
    tools = defaultdict(list)
    for it in items:
        tools[it["f"]["edit_tool"]].append(it["s"]["score"] if raw else it["s"]["reach"])
    known = {k: v for k, v in tools.items() if k != "unknown"}
    L += ["## Instagram Edits app experiment", ""]
    if len(known) >= 2 and all(len(v) >= MIN_N for v in known.values()):
        L += [f"- {k}: median {'engagement' if raw else 'reach'} {num(statistics.median(v))} (n={len(v)})" for k, v in known.items()]
    else:
        L += ["Not enough tagged reels. Tag each reel's editor in `marketing/content_tags.json` (`\"edit_tool\": \"edits\" | \"capcut\" | \"native\"`) "
              f"and post at least {MIN_N} of each on similar content before concluding anything. Public research found no evidence that Edits gives a reach boost."]
    L.append("")

    L += ["## Do this next", ""] + [f"- {x}" for x in insights]
    text = "\n".join(L)
    os.makedirs(REPORTS, exist_ok=True)
    open(os.path.join(REPORTS, "latest.md"), "w").write(text + "\n")
    print(text)


if __name__ == "__main__":
    c = sys.argv[1] if len(sys.argv) > 1 else ""
    {"pull": cmd_pull, "report": cmd_report, "yt-login": yt_login,
     "run": lambda: (cmd_pull(), cmd_report())}.get(c, lambda: sys.exit(__doc__))()
