-- Which video plays when you press Play, and a few knobs for working on it.
return {
	-- Name of a module in ad-studio/videos/
	Video = "PowerKick",
	-- Set to a shot number (or a shot's name) to play only that shot, on a loop. nil = the whole video.
	OnlyShot = nil,
	-- Start the video at this shot (number or name) and play to the end. nil = from shot 1.
	-- Studio's video capture stops at 30 s, so a long video is recorded in two parts.
	FromShot = nil,
	-- Stop after this shot number. nil = play to the end.
	ToShot = nil,
	-- Stop the clock this many seconds into each shot (use with OnlyShot to line up a frame).
	FreezeAt = nil,
	-- Play the whole video again when it ends.
	Loop = false,
	-- Seconds of black before shot 1. The first shot is already set up behind it, so its lights
	-- are on when it starts. Start the screen recording in the second half of it: Studio resizes
	-- its view just after Play, and that ends a recording.
	PreRoll = 10,
	-- Seconds of black before every later shot, so new characters are fully loaded when it starts.
	-- tools/find_start.py finds each shot in the recording and the black is cut out. nil = no gaps.
	ShotHold = nil,
	-- 1 = normal speed. 0.5 = half speed, handy for checking a fast moment.
	Speed = 1,
	-- Black bars that leave a 9:16 strip in the middle of a landscape window. Only for
	-- recording without the Device emulator; leave false when using a portrait device.
	Letterbox = false,
}
