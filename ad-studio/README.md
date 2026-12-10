# "In this town..." video kit

Everything needed to make vertical "In this town..." shorts in Roblox Studio: the sets, characters, moves and effects, and one command that adds the voice, husses, sounds, music and subtitles.

**Using Claude?** Open this repo in Claude Code and say:

> Read ad-studio/README.md and ad-studio/CLAUDE.md, then make me a new "In this town" video about ______.

It is a separate Studio place. Nothing here ships in the game, but it borrows the game's footballers and stadium from `src/shared/`, so copy the **whole repo**, not just this folder.

## The look
| What | Setting |
|---|---|
| Size | 1080x1920 (9:16), 30 fps, 35 to 40 seconds |
| Font | **Arial Rounded Bold** (comes with every Mac: `/System/Library/Fonts/Supplemental/Arial Rounded Bold.ttf`) |
| Subtitles | **104 px**, white, 11 px black outline, lowercase, **one word at a time**, centred, bottom of the letters at 1500 px from the top |
| Player names | 76 px, yellow (255, 221, 0), 9 px black outline, 30 px above the head, moving with it |
| End banner | Yellow rounded box with black text, up to 100 px, 240 px from the top, last 3 seconds |
| Huss | "huss huss huss", 0.22 s apart, on a kick. Two bursts of three with a short pause, right after "Working..." |
| Music | Quiet under the voice, dips when it speaks, stops for 0.6 s before the big moment |

In CapCut, use the font "Arial Rounded" and copy the sizes by eye. The numbers live at the top of `tools/captions.py` and `tools/build_vo.py`.

**The story that works:** "In this town, your life is decided by how far you can kick a soccer ball" (the weird rule) → everyone else gets something great → I get the worst one → someone embarrassing beats me → the big day, they laugh → secret night training, *huss huss huss* → the huge moment → cut before the answer, "follow along to see who I unlocked".

## What you need
- A Mac on macOS 26 or newer (the tools use its speech and video features)
- [Roblox Studio](https://create.roblox.com) and the [Rojo](https://rojo.space) command. With [Rokit](https://github.com/rojo-rbx/rokit) installed, `rokit install` in this repo gets the right Rojo.
- Python 3 with two packages, and Apple's command line tools:

```bash
pip3 install numpy pillow
```
```bash
xcode-select --install
```

**Audio isn't in this repo**, because the music and huss are other people's recordings. Put your own in `ad-studio/out/in/`:

| File | What it is |
|---|---|
| `rant_vo.mp3` | The voice-over. This one is the "Roblox rant" voice from [fish.audio](https://fish.audio). The script is `LINES` in `edits/PowerKick.py`. |
| `huss.mp3` | One word, then six breaths of "huss" in a row, about 2.4 s |
| `town_music.mp3` | Search for "In this town roblox background music" |

Anything missing is replaced so you can still try it: the Mac's own voice reads the script, a made-up beat plays, and the huss is left out. Only post music you're allowed to use; the safest choice is adding a sound inside TikTok or YouTube.

## Make the video
### 1. Open it in Roblox Studio
From the repo folder:

```bash
rojo build ad-studio/ad.project.json -o ad-studio/AdStudio.rbxl
```
```bash
open ad-studio/AdStudio.rbxl
```

Press **Play** (F5). After 10 seconds of black, the whole video plays by itself.

To change shots while Studio is open, also run `rojo serve ad-studio/ad.project.json` and connect the Rojo plugin. Press Stop and Play to see a change.

### 2. Record it
1. In `settings.luau` set `Letterbox = true` and `ShotHold = 1`. The second one puts black between shots, so characters are loaded when each shot starts. The black is cut out later.
2. Build and open the place again (or let `rojo serve` update it).
3. Press **Cmd+Shift+5**, choose **Record Selected Portion**, and drag the box tightly around the tall picture between the black bars, full height. (Recording the whole viewport works too, if the picture is exactly in the middle.) Press Play, start recording in the second half of the 10 black seconds, and stop after the last shot.
4. Put the file in `ad-studio/out/PowerKick/`.

Keep Studio in front the whole time: it stops drawing when it's hidden. If you record in several parts (`FromShot = 6` starts at shot 6), name them in order: `A.mp4`, `B.mp4`.

### 3. One command
From `ad-studio/`:

```bash
python3 tools/make.py PowerKick
```

It writes `output/PowerKick.mp4` and `ad-studio/out/PowerKick/check.png`, one picture with a frame from every second. The first run takes about 3 minutes, later ones about 30 seconds.

## Make a new video
1. **Shots:** copy `videos/PowerKick.luau` to `videos/YourVideo.luau` and change the shots.
2. **Edit:** copy `edits/PowerKick.py` to `edits/YourVideo.py` and change the script, sound effects, names and banner.
3. Set `Video = "YourVideo"` in `settings.luau`, record it, put the recording in `out/YourVideo/`, and run `python3 tools/make.py YourVideo`.

### A shot
```lua
{
	name = "rivals laugh",
	set = "stadium",           -- town, night, stadium, space, beach, sky, summit, park, flight or training (kit/Sets.luau)
	lighting = "dusk",         -- optional: day, dusk, night, skyday, skynight, sunrise, skyhorror, party...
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

Where to look things up:
- `kit/Outfits.luau`: every character. Avatars (real R15 avatars: shirt, sleeves, pants colours, hair and face ids, height) and rigs (the game's footballers recoloured: Pessi, Penaldo, Mbayype, the grey Noob, three pros). Add a new outfit here.
- `kit/Actions.luau`: every action (kick, roll, wallKick, walk, run, anim, appear, glowUp, aura, silhouette, trail, shockwave, pillar, storm, flash, shake, crowd, lighting...) and its fields.
- `kit/Actors.luau`: the moves for `anim` (idle, walk, run, wave, point, laugh, laughPoint, cheer, dance, sad, charge, jumpSpin, siu).
- `kit/Meter.luau`: the floating number over a head. Give an actor `meter = 310`, then use the `meter` action to make it count to a new number and change colour.
- `kit/Props.luau`: balls (also `look = "rusted"`), the crossed-out number sign, a school goal, school bleachers, a soft lamp for night shots.
- `kit/Void.luau`: the swirling hole in the pitch (actions `void`, `sink` and `swallow`).
- `kit/Cam.luau`: camera moves (static, push, crane, tilt, track, orbit, whip, keys).
- `kit/Sets.luau`: the four sets and where each one's origin is. All positions in a shot are relative to it.
- `kit/Cam.luau`: camera moves. `cuts` is several quick cuts inside one shot (a shot of its own must last over half a second to be found in the recording).
- `kit/Props.luau`: balls (also `look = "rock"` or `"meteor"`), signs, broom, planets, clouds, party lights, sky barrier. Any prop can carry a `meter`.
- `kit/Hud.luau`: things from the Power Kick game drawn on screen, used as actions: `bar` (the shot bar with the needle and green spot), `zone` (the zone's name), `trade`, `upgrades`, `board` (leaderboard), `count` and `say` (big words).
- `kit/Bits.luau`: ready-made shots for Power Kick videos: `huss` (three training kicks on three husses), `grind`, `kick` (with the shot bar), `flight` (the ball through the zones), `hatch` (the shaking silhouette that cracks open), and `tag`/`name` for words over a head.
- `kit/Fx.luau`: the effects (auras, lightning, rings, trails). `tools/sfx.py`: the sound effects.

Framing: the picture is narrow, so keep actors within about 5 studs of the centre line at 15 studs from the camera. Field of view is vertical; 55 to 70 works well.

Faces: most avatar heads have the face built in, so a face id in `Outfits.luau` may be ignored. Expressions (sad, laugh, cheer...) move the face, which works on every head.

### Work on one shot
In `settings.luau`, `OnlyShot = 5` (or the shot's name) loops just that shot. `Speed = 0.5` plays at half speed. `FreezeAt = 2` stops 2 seconds into the shot. Set them back before recording.

### Cut to black
In the edit, `BLACK = (25.2, 28.0)` turns the picture black between those times. Subtitles and the banner still show.

### Names over heads
Make the video once, then draw a grid over the frames where the player is on screen:

```bash
python3 tools/look.py ../output/YourVideo.mp4 out/grid.png --grid 11 11.5 12
```

Read off the middle of the head (x) and its top (y), and put them in the edit: `TAGS = {"Pessi": [[11, 325, 370], [11.5, 300, 270], [12, 290, 250]]}`. The name glides between the points. Times in the edit are before any `CUT`.

Key words can be yellow in the subtitles: `YELLOW = ["one million meters", "infinity"]`. `CYAN = ["goat zone"]` does the same in cyan.

## Voice-overs
Write the script in short lines, paste it into a voice site (fish.audio and ElevenLabs both work), and save the MP3 in `out/in/`. Then:

```bash
python3 tools/make.py --listen out/in/your_voice.mp3
```

It prints every stretch of speech, its length and its words. Use that to fill in `LINES`, `RUNS` and the shot lengths. Only copy a real person's voice if they said yes.
