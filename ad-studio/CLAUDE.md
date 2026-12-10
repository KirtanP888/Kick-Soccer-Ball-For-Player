# Making an "In this town" video

README.md has the look, the setup and how every file is used. Read it first. This is the order that works, and what went wrong before.

## Order
1. **Script first.** Write 12 to 15 short lines (about 100 words, 35 to 40 s) following "The story that works" in README.md. Show the user the script and get a yes before building anything.
2. **Voice.** Ask for a voice-over MP3 of that script. Don't wait for it: without the file, `make.py` uses the Mac's voice, so shots can be built meanwhile. When it arrives, run `python3 tools/make.py --listen <file>`, then set `LINES`, `RUNS` and each shot's `duration` to fit the real voice. Never slow the voice down; move lines and shots instead.
3. **Shots.** Copy `videos/PowerKick.luau`. Reuse its shots and change actors, sets and camera. Put the voice-over line and its time in a comment above each shot.
4. **Edit.** Copy `edits/PowerKick.py`. Sound effects go at the moments things happen in the shot list (a `kick` touches the ball 0.25 s after its `at`).
5. **Check the sound alone:** `python3 tools/make.py <Name> --sound`. It prints each line's loudness against the music, and warns when a line runs into the next.
6. **Look at shots** in Studio one at a time with `OnlyShot` and `FreezeAt`, before recording.
7. **Record, then** `python3 tools/make.py <Name>`. Look at `out/<Name>/check.png` every time. You can't hear the result, so tell the user to listen once before posting.

## What the user likes
- One white word at a time near the bottom, never a whole sentence. Player names in yellow over the head, not in the subtitles.
- Husses quick and few: two bursts of three on two kicks, never overlapping. No empty kick after the last one; `CUT` it.
- The music must not skip at a cut. `build_vo.py` plays it through and catches up inside `SILENCE`, so keep a `SILENCE` after the `CUT`.
- The players are parodies (Pessi, Penaldo, Mbayype), never real names.

## Recording with the Studio MCP
- Use a separate Studio window with `AdStudio.rbxl`. Never touch the window with the real game.
- `video_capture` stops at 30 s, so record in two parts: `ToShot = 5`, then `FromShot = 6`. Extra seconds and half-recorded shots break the match with the shot list, so every shot must be recorded whole and exactly once.
- Start the capture about 7 s after pressing Play. Studio resizes its view just after Play, which ends a capture. `PreRoll = 10` leaves room for it.
- Keep the Studio window in front and visible, also for checking shots. Behind another window it drops to about 15 frames a second and turns the lamps off, so night shots look far too dark. With the Mac's screen locked it draws nothing and `video_capture` says "Request timeout".
- Recordings land in `~/Library/Roblox/tmp-capture-storage/mcp/`. Copy them to `out/<Name>/A.mp4` and `B.mp4`.
- Studio must be signed in to Roblox. Signed out, avatars have no heads and some moves don't load.
- The first Play after opening the place stutters while characters download. Throw that take away and film again. `pts.json` next to the recording holds every frame's time (90,000 per second): a good take has about 30 frames a second and no gap over 0.3 s.
- The black between two shots is really 1 to 2 s. A part fits when its shots' seconds + 2 x (shots - 1) + 2 is under 29.
- Check each recording with `tools/find_start.py` right away (a few seconds): the last shot is the one that gets cut off.
- To redo one shot, film only that shot and put it between copies of the old recording: `A.mp4`, `B.mp4`, `C.mp4`... in order, and cut each copy's `out/<Name>/start_<part>.mp4/shots.json` down to the shots it is used for.
- Set `settings.luau` back (`Letterbox = false`, `ShotHold = nil`, `FromShot = nil`) when done.

## When make.py stops
- "the voice doesn't match LINES": the words in `LINES` must be exactly what is said. The message shows what was heard. If the voice is right and only the transcriber misheard (it never gets the players' names), add `HEARD = [("what it heard", "what is said")]` to the edit.
- "RUNS has N stretches": use `--listen` and change `RUNS` or `MIN_GAP` until they agree.
- "the video has N shots, the recordings have M": a shot is missing, recorded twice, or starts or ends in black. `python3 tools/find_start.py <recording>` prints what it found.
- "expected 6 breaths": `huss.mp3` needs one word, then six separate loud breaths.

## Keep it safe
`out/` and `output/` are not in git, on purpose: no music, voice-overs or recordings go in this public repo. Commit the shot list, the edit and the kit.
