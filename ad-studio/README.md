# Ad studio

A separate Studio place for making vertical "In this town…" shorts that advertise Power Kick. It is not part of the game: nothing here ships, and nothing in `src/` is changed. It borrows the game's footballer rigs and stadium from `src/shared/`.

Press Play and the whole video plays by itself, hands-free, with no UI. You add the voice, captions and sounds in CapCut.

## Open it
From the repo folder:

```bash
rojo build ad-studio/ad.project.json -o ad-studio/AdStudio.rbxl
```

```bash
open ad-studio/AdStudio.rbxl
```

To edit shot lists while Studio is open, also run `rojo serve ad-studio/ad.project.json` (port 34875, so it can run next to the game's `rojo serve` on 34874) and connect the Rojo plugin in the ad place. Save the place with Cmd+S now and then; it's a local file, never published.

## Record a video
1. In Studio, open the **Test** tab, click **Device**, and pick a portrait phone (for example iPhone 14 Pro, portrait). The viewport becomes a 9:16 phone screen.
2. Press **Play** (F5). The screen stays black for about 2 seconds while everything loads, then the video plays.
3. Press **Cmd+Shift+5**, choose **Record Selected Portion**, drag the box over the phone screen, and click Record. Stop when the screen goes black at the end.
4. In CapCut: trim the black start and end, add the text-to-speech voice ("classic" TikTok voice), auto captions, and sounds (huss huss huss, whooshes, the crowd).

If the Device emulator is awkward, set `Letterbox = true` in `ad-studio/settings.luau`. You get black bars and a 9:16 strip in the middle of the normal window to record. The Roblox menu button may still show in a corner; crop it in CapCut.

## Make the finished MP4 (voice, sounds, captions)
Everything goes in `ad-studio/out/` (gitignored). From `ad-studio/`:

1. Build the tools once:
```bash
swiftc -O tools/tts.swift -o out/tts && swiftc -O tools/grab.swift -o out/grab && swiftc -O tools/mux.swift -o out/mux
```
2. Voice, sound effects and beat: `python3 tools/build_audio.py` writes `out/mix.wav` and `out/timeline.json`. The voice lines and their start times are at the top of that file; the shot times in `videos/PowerKick.luau` follow them.
3. Record with `Letterbox = true`. Studio's video capture (the MCP `video_capture` tool) stops at 30 s, so record twice: once from the start, once with `FromShot = 6`. Each recording is a 1264×720 file under `~/Library/Roblox/tmp-capture-storage/mcp/`; copy them to `out/partA.mp4` and `out/partB.mp4`.
4. Find where each part starts (when the black cover lifts): `python3 tools/find_start.py out/partA.mp4` (same for partB).
5. Captions, name labels, the end banner, and the plan: `python3 tools/captions.py 429.5 0 405 720 out/partA.mp4:<startA>:18.2 out/partB.mp4:<startB>:20.2` (crop x y w h of the 9:16 strip, then each part with its start and length: shots 1–5 last 18.2 s, shots 6–8 last 20.2 s).
6. `out/mux out/plan.json` writes `out/PowerKick.mp4` (1080×1920, 30 fps, AAC audio). Check frames with `out/grab out/PowerKick.mp4 out/frame 5 12 33`, or `python3 tools/sheet.py` for a contact sheet of a recording.

### With a recorded voice-over instead of the TTS voice
Reuses the same two recordings; nothing is re-recorded. From `ad-studio/`:

1. Put the voice-over and the huss sound in `out/in/` (`adam_vo.mp3`, `huss.mp3`), or pass their paths to the next step.
2. `python3 tools/build_vo.py` writes `out/v2/mix.wav` and `out/v2/timeline.json`:
   - It splits the voice into lines at its silences. Each line starts at its time in `LINES`, keeping the speaker's own pace. `RUNS` says which lines the speaker ran together without a pause; if the voice is re-recorded and the pauses change, update it.
   - Word times for the captions come from the voice itself (`tools/align.py`), not from the script.
   - It cuts the huss file down to its first huss. One full burst plays on each of the six night wall kicks, and the kicks are re-spaced `KICK_EVERY` seconds apart. The montage gets longer (`TIMEMAP`) and everything after it moves later. Bursts under a voice line are ducked.
3. `python3 tools/captions.py --dir out/v2 --out ../output/final_short_v2.mp4 429.5 0 405 720 out/partA2.mp4:1.02:18.2 out/partB2.mp4:0.952:20.2` makes the captions and the plan. It cuts the night footage between kicks and speeds up or slows down each piece to match `TIMEMAP`.
4. `out/mux out/v2/plan.json` writes `output/final_short_v2.mp4` at the repo root (gitignored).

## Work on one shot
In `ad-studio/settings.luau`, set `OnlyShot = 5` (or the shot's name). Play then loops just that shot. `Speed = 0.5` plays it at half speed. `FreezeAt = 2` stops the clock 2 seconds into the shot so you can look at one frame. Set `OnlyShot` and `FreezeAt` back to `nil` before recording.

## Make the next video
1. Copy `ad-studio/videos/PowerKick.luau` to a new file in the same folder, for example `videos/Goalkeeper.luau`.
2. Edit the shots. Each shot is a plain table:

```lua
{
	name = "rivals laugh",
	set = "stadium",           -- town, night, stadium or space
	lighting = "dusk",         -- optional: day, dusk, night, space
	duration = 3.5,            -- seconds
	actors = {
		me = { as = "me", at = V(0, 0, -13), face = 0 },
		penaldo = { as = "penaldo", at = V(-4, 0, 3), face = "me" },
	},
	props = { ball = { at = V(0, 0, 0) } },
	actions = {
		{ at = 0, act = "walk", who = "me", to = V(0, 0, -2), time = 3 },
		{ at = 0.2, act = "anim", who = "penaldo", name = "jumpSpin" },
		{ at = 1.4, act = "anim", who = "penaldo", name = "laughPoint" },
	},
	camera = { move = "track", target = "me", offset = V(1, 1.5, -8), look = { "me", V(0, 0, 9) } },
},
```

3. Set `Video = "Goalkeeper"` in `ad-studio/settings.luau` and press Play.

Where to look things up:
- `kit/Outfits.luau`: every character. Avatars (real R15 avatars: shirt, sleeves, pants colours, hair and face ids, height) and rigs (the game's footballers recoloured: Pessi, Penaldo, Mbayype, the grey Noob, three pros). Add a new outfit here.
- `kit/Actions.luau`: every action (kick, roll, wallKick, walk, run, anim, appear, glowUp, aura, silhouette, trail, shockwave, pillar, storm, flash, shake, crowd, lighting…) and its fields.
- `kit/Actors.luau`: the moves for `anim` (idle, walk, run, wave, point, laugh, laughPoint, cheer, dance, sad, charge, jumpSpin, siu).
- `kit/Cam.luau`: camera moves (static, push, crane, tilt, track, orbit, whip, keys).
- `kit/Sets.luau`: the four sets and where each one's origin is. All positions in a shot are relative to it.
- `kit/Fx.luau`: the effects themselves (auras, lightning, rings, trails).

Rules of thumb for portrait framing: the frame is narrow, so keep actors within about ±5 studs of the centre line at 15 studs from the camera. Field of view is vertical; 55 to 70 works well.

Faces: most avatar heads are the new dynamic heads, so the face is part of the head and a catalog face id in `Outfits.luau` may be ignored. Expressions (sad, laugh, cheer…) are made by moving the face, which works on every head. The footballer rigs use the game's faces; `RigFaces` swaps in a decal (the Noob's sad face).
