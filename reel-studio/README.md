# Reel Studio

Make vertical "In this town ..." story reels for any Roblox game from Roblox Studio on a Mac, without changing the game.
Built for Snap an Animal! (example story: Finn, the ranger who scored 0/100). Any game works if you can playtest it in Studio.

## Safety rules (read first)
- Everything runs in a Studio **playtest, Client datamodel**. Cast, camera, UI and lighting are client-side only; stopping the playtest discards them.
- **Never save the place** while a reel is running, and check the game's data code first. Snap an Animal! only uses DataStores when `not RunService:IsStudio()`, so Studio playtests cannot touch live data. Verify that for each game.
- Ask the game's owner before recording their game.

## Pieces
- `director.lua`: builds blocky characters (colored R15 rigs with Roblox's own idle/walk/laugh/cheer animations), name bubbles ("100/100"), a rating-bar panel, an end card, and runs a scene list with scripted camera moves. Edit `CONFIG`, the cast, and the `scenes[...]` functions for your story.
- `make_reel.py`: speaks the lines (macOS `say`, or your own mp3s via `audio_dir`), cuts the takes, builds the 9:16 layout (blurred backdrop + sharp 4:5 crop), word-by-word captions, mixes voice + music.
- `example/story.json`: the config for the Finn reel.

## Workflow
1. `python3 make_reel.py story.json --durations` prints `D`; paste it into `CONFIG.D` in `director.lua`.
2. Open the game in Studio, start a playtest (`start_stop_play`), run `director.lua` with the Client datamodel. Find your stage first: raycast ground height and pick an open plaza; check the streaming range (stay near the player's character, which the script hides but keeps in place).
3. `video_capture` start (Client), then set workspace attributes `ReelFrom`, `ReelTo`, then `ReelGo = true`. Wait for the scenes, `video_capture` stop. **Studio stops a recording at ~30 s**, so film long stories as two takes (scenes 1-5, then 6-10).
4. Put the two mp4 paths in `story.json` `takes`, then `python3 make_reel.py story.json`.
5. ffmpeg on a Mac: `python3 -m venv ff && ff/bin/pip install imageio-ffmpeg`; put `ff/bin` on PATH (the script finds it).

## Known limits / next steps (handoff)
- Recording is landscape (2272x1200), so the vertical reel uses a 4:5 crop over a blurred backdrop. True full-bleed 9:16 needs the Studio Device Simulator (changes a Studio setting, so not used on a friend's game).
- The macOS `say` voice is a placeholder. The original "In this town" reels use a nicer web TTS; swap in mp3s (`audio_dir`: `line1.mp3`...).
- BillboardGuis did not render in the playtest client, so bubbles are ScreenGui labels moved each frame to the head position.
- Scene 7 keeps the camera high because the game's glowing trail arrows float near the gate and block the shot.
- Not yet done: a shutter click sound at the end of scene 7, more stories (five "In this town" scripts for this game), a v2 pass on pacing and camera.
- Posting: nothing was posted. For Power Kick reels, posting is handled by a separate launchd job, do not post by hand.
