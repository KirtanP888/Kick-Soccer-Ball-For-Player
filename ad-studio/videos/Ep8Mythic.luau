-- "In this town..." season 1, episode 8: The Mythic Legend (season finale). 23 seconds, 8 shots.
-- Times in the comments are seconds in the video; the voice-over is in edits/Ep8Mythic.py.
-- videos/PowerKick.luau explains the shot fields.
local V = Vector3.new

local INF = { value = 0, color = "gold", size = 1.1 }

return {
	title = "The Mythic Legend",
	shots = {
		-- 1 (0:00.0-0:03.4) "In this town, nobody had ever reached infinity meters until today."
		{
			name = "infinity meters",
			set = "summit",
			duration = 3.4,
			actors = {
				me = { as = "me", at = V(0, 0, -30), face = 180, anim = "charge", meter = INF },
			},
			actions = {
				{ at = 0, act = "boots", who = "me", color = "gold", glow = true },
				{ at = 0, act = "cleats", who = "me", kind = "black" },
				{ at = 0, act = "crowd", height = 2 },
				{ at = 0, act = "infinity", who = "me", size = 1.5 },
			},
			camera = {
				move = "keys",
				keys = {
					{ t = 0, pos = V(0, 3, -41), look = V(0, 5, -30), fov = 58 },
					{ t = 3.4, pos = V(0, 1, -46), look = V(0, 7, -24), fov = 60, ease = "out" },
				},
			},
		},
		-- 2 (0:03.4-0:05.5) "As the infinity symbol locked over my head,"
		{
			name = "it locks",
			set = "summit",
			duration = 2.1,
			actors = {
				me = { as = "me", at = V(0, 0, 0), face = 180, meter = INF },
			},
			actions = {
				{ at = 0, act = "boots", who = "me", color = "gold", glow = true },
				{ at = 0, act = "cleats", who = "me", kind = "black" },
				{ at = 0, act = "infinity", who = "me", size = 1.1 },
				{ at = 0.9, act = "infinity", who = "me", size = 1.35 },
				{ at = 0.9, act = "burst", where = V(0, 7.6, 0), color = "rainbow", count = 60, speed = 18 },
				{ at = 0.9, act = "shake", amount = 0.5, time = 0.4 },
				{ at = 0.9, act = "flash", color = "white", time = 0.2 },
			},
			camera = { move = "push", from = V(0.8, 4.4, -9.5), to = V(0.2, 5, -7.6), look = V(0, 6.2, 0), fov = 56 },
		},
		-- 3 (0:05.5-0:07.8) "a blinding rainbow aura erupted"
		{
			name = "the aura erupts",
			set = "summit",
			lighting = "skynight",
			duration = 2.3,
			actors = {
				me = { as = "me", at = V(0, 0, 0), face = 180, anim = "charge", meter = INF },
			},
			actions = {
				{ at = 0, act = "boots", who = "me", color = "gold", glow = true },
				{ at = 0, act = "infinity", who = "me", size = 1.6 },
				{ at = 0.1, act = "aura", who = "me", kind = "goat", size = 1.2 },
				{ at = 0.1, act = "pillar", where = V(0, 0, 0), color = "cyan", height = 160, radius = 5, time = 1.2 },
				{ at = 0.1, act = "shockwave", where = V(0, 0, 0), color = "rainbow", size = 44, time = 0.9 },
				{ at = 0.1, act = "flash", color = "white", time = 0.3 },
				{ at = 0.1, act = "shake", amount = 0.8, time = 2 },
				{ at = 0.2, act = "storm", who = "me", time = 2.1, every = 0.14, radius = 9, color = "rainbow" },
				{ at = 0.6, act = "lift", who = "me", height = 3, time = 1.6 },
				{ at = 1.2, act = "shockwave", where = V(0, 0, 0), color = "rainbow", size = 44, time = 0.9 },
			},
			camera = { move = "push", from = V(0, 2, -15), to = V(0, 1.4, -17.5), look = V(0, 6, 0), fov = 62, ease = "out" },
		},
		-- 4 (0:07.8-0:11.3) "and transformed my avatar into the rarest Mythic legend in the game."
		{
			name = "the Mythic legend",
			set = "summit",
			lighting = "skynight",
			duration = 3.5,
			actors = {
				me = { as = "me", at = V(0, 0, 0), face = 180, anim = "charge", aura = "goat" },
				legend = { as = "pessi", at = V(0, 0, 0), face = 180, scale = 1.5, hidden = true, silhouette = "light", meter = INF },
			},
			actions = {
				{ at = 0, act = "infinity", who = "legend", size = 2 },
				{ at = 0.45, act = "glowUp", who = "me", into = "legend", color = "white", aura = "goat", anim = "jumpSpin" },
				{ at = 0.45, act = "flash", color = "white", time = 0.5 },
				{ at = 0.45, act = "shake", amount = 1, time = 0.7 },
				{ at = 1.25, act = "shockwave", where = V(0, 0, 0), color = "rainbow", size = 60, time = 1 },
				{ at = 1.25, act = "shake", amount = 1, time = 0.6 },
				{ at = 1.4, act = "storm", who = "legend", time = 2.1, every = 0.16, radius = 11, color = "rainbow" },
			},
			camera = {
				move = "keys",
				keys = {
					{ t = 0, pos = V(0, 3, -11), look = V(0, 4, 0), fov = 60 },
					{ t = 1.1, pos = V(0, 2.4, -17), look = V(0, 6, 0) },
					{ t = 3.5, pos = V(0, 1.6, -15), look = V(0, 6.2, 0), ease = "out" },
				},
			},
		},
		-- 5 (0:11.3-0:13.9) "Even my little sister dropped to her knees in shock."
		{
			name = "to her knees",
			set = "summit",
			duration = 2.6,
			actors = {
				sis = { as = "champ", at = V(0, 0, 16), face = 180, meter = { value = 1000000, color = "gold", size = 0.8 } },
			},
			actions = {
				{ at = 0.85, act = "anim", who = "sis", name = "kneel" },
				{ at = 1.15, act = "shake", amount = 0.4, time = 0.35 },
				{ at = 1.15, act = "burst", where = V(0, 0.4, 16), color = "white", count = 24, speed = 12, size = 0.8 },
			},
			camera = { move = "push", from = V(1, 3, 5.5), to = V(0.4, 2.6, 7.6), look = V(0, 3.4, 16), fov = 56 },
		},
		-- 6 (0:13.9-0:16.3) "Now everyone wants to know how to unlock it."
		{
			name = "everyone wants to know",
			set = "sky",
			duration = 2.4,
			actors = {
				legend = { as = "pessi", at = V(0, 0, 0), face = 180, scale = 1.5, silhouette = "light", aura = "goat", anim = "siu", meter = INF },
				giant = { as = "giant", at = V(1, 0, 13), face = 180, anim = "cheer" },
				a = { as = "proPurple", at = V(-4.6, 0, 2), face = "legend", anim = "offer" },
				b = { as = "proOrange", at = V(4.8, 0, 2), face = "legend", anim = "offer" },
				c = { as = "proGreen", at = V(-3.4, 0, -5), face = "legend", anim = "offer" },
				d = { as = "penaldo", at = V(3.6, 0, -5), face = "legend", anim = "offer" },
			},
			actions = {
				{ at = 0, act = "crowd", height = 2.4 },
				{ at = 0, act = "infinity", who = "legend", size = 1.8 },
			},
			camera = { move = "push", from = V(0, 5, -21), to = V(0, 4.6, -18), look = V(0, 6, 0), fov = 62, ease = "out" },
		},
		-- 7 (0:16.3-0:18.6) "Follow along for Season 2, or jump in right now"
		{
			name = "jump in",
			set = "stadium",
			duration = 2.3,
			actors = {
				me = { as = "me", at = V(0, 0, -2), face = 0, anim = "wave", meter = { value = 0, size = 0.9 } },
			},
			props = { ball = { at = V(0, 0, -4.2) } },
			actions = {
				{ at = 0, act = "crowd", height = 1.6 },
				{ at = 0, act = "boots", who = "me", color = "gold", glow = true },
				{ at = 0, act = "face", who = "me", to = V(0, 0, -60) },
				{ at = 1.45, act = "anim", who = "me", name = "idle" },
				{ at = 1.6, act = "kick", who = "me", power = 1.5, rocket = V(-0.1, 0.4, -1), speed = 90, accel = 260, trail = "rainbow", trailWidth = 2.4, shake = 0.8, flash = "white" },
			},
			camera = { move = "push", from = V(1.6, 2.6, -13.5), to = V(1.4, 2.4, -12.5), look = V(0, 4, -2), fov = 60 },
		},
		-- 8 (0:18.6-0:23.0) "and see how far you can kick."  the distance shoots up, then the end banner
		{
			name = "how far can you kick",
			set = "stadium",
			duration = 4.4,
			props = {
				ball = { at = V(0, 14, 0), size = 2.6, meter = { value = 0, color = "white", size = 1.45, up = 0.6 } },
			},
			actions = {
				{ at = 0, act = "crowd", height = 1.6 },
				{ at = 0, act = "fly", from = V(0, 14, -10), to = V(0, 14, -330), height = 34, time = 4.8, ease = "linear", trail = "gold", trailWidth = 2.6, trailLife = 0.8 },
				{ at = 0, act = "meter", who = "ball", to = 9999999, time = 4, color = "gold", jolt = 0.12 },
			},
			camera = { move = "track", target = "ball", offset = V(0.6, 2.6, 17), look = { "ball", V(0, 1.4, 0) }, fov = 60 },
		},
	},
}
