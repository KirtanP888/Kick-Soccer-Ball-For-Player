# Power Kick marketing analytics

Separate from the game (`src/`). Read-only: it never posts, edits or deletes anything.

```bash
python3 marketing/analytics.py run        # pull stats + write marketing/reports/latest.md
python3 marketing/analytics.py yt-login   # one-time, read-only YouTube sign-in
```

`data/` (snapshots over time) and `reports/` are gitignored. Run `pull` daily and snapshots build a growth history.

## Setup status

| Source | Status | To fix |
|---|---|---|
| Instagram likes/comments | works | – |
| Instagram reach, sends, saves, watch time | **blocked (error #10)** | The token lacks `instagram_manage_insights`. Regenerate it with that permission (Graph API Explorer / app's Instagram use case), put it in the `.env` that `IG_ENV` points to. Account must be Business/Creator. |
| YouTube views/likes/comments | needs `yt-login` | Uses the existing Cloud project, `youtube.readonly` scope. Private Shorts show 0 views until made public. |
| YouTube retention (viewed vs swiped away) | not in the API | Read it in YouTube Studio → Content → Shorts → Reach, and note winners by hand. |

Paths default to the quizzical-lewin worktree (where `.env`, `posts.json`, `posted.json` live). Override with `IG_ENV`, `IG_DIR`.

## What the report does

- Ranks reels by a quality score: (3×sends + 2×saves + 1.5×comments + likes) ÷ reach. The weights are our heuristic; the ordering follows Instagram's own statements that sends per reach and watch time matter most.
- Groups reels by content type (story series / mini-series / standalone / first-kick), hook, CTA, question ending, caption length and **editing app**, and flags a group as "make more" only with n≥3 and ≥1.3x the median.
- Shows series drop-off (does Ep N keep Ep 1's audience?) and posting-time split.

## Is the Edits app really better? (research, Dec 2026)

Unproven. I found no Meta statement or controlled test showing Edits-made Reels get extra reach; claims of a "native boost" come from blogs with no data. The one test found (Hootsuite) saw CapCut-edited Reels do *better*, not worse, than in-app edits. Likely real effects are indirect: Edits shows per-reel retention and has no watermark. Instagram's own advice is to avoid watermarks from other apps.

To settle it for this account: tag each new reel in `content_tags.json` (`"edit_tool": "edits"` or `"capcut"`), post ≥3 of each on similar content, then read the "Edits app experiment" section.

## Best practices found (all third-party unless noted; verify against our own numbers)

- **Instagram ranking:** watch time, sends per reach (strongest for non-followers), likes per reach; saves likely matter too. Design for "send this to a friend".
- **YouTube Shorts:** main signal is viewed-vs-swiped-away; a seed audience decides whether it spreads; the first 2–3 seconds decide it; loop endings help.
- **Roblox games:** real gameplay clips, hook in 3s, one clear CTA, test on TikTok then reuse on Reels/Shorts, track with unique codes or by matching post days to Roblox analytics spikes. Note most of this advice comes from creator-marketing vendors.
- TikTok is not set up yet and is the suggested fast-feedback channel.

Sources: [Hootsuite Edits/CapCut test](https://blog.hootsuite.com/experiment-reels-editing-app/), [Instagram creators: Edits insights](https://creators.instagram.com/blog/video-insights/), [Search Engine Journal on sends](https://www.searchenginejournal.com/instagram-algorithm-shift-why-sends-matter-more-than-ever/521389/), [Buffer Reels guide](https://buffer.com/resources/instagram-reels-instructions-and-ideas-for-small-businesses/), [vidIQ Shorts algorithm](https://vidiq.com/blog/post/youtube-shorts-algorithm/), [Shortimize Shorts retention](https://www.shortimize.com/blog/youtube-shorts-retention-rate), [Roblox TikTok marketing guide](https://gamespace.com/all-articles/news/roblox-tiktok-marketing-working-guide/), [Content Rewards](https://contentrewards.com/articles/how-to-promote-a-roblox-game), [Digiday](https://digiday.com/media/robloxs-growth-comes-with-growing-pains-between-creators-and-ad-sales).
