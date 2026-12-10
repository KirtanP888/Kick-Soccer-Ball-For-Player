-- "In this town..." season 1, episode 5: The Throne. 27 seconds, 6 shots.
-- Times in the comments are seconds in the video; the voice-over is in edits/Ep5Throne.py.
-- videos/PowerKick.luau explains the shot fields.
local V = Vector3.new

return {
	title = "The Throne",
	shots = {
		-- 1 (0:00.0-0:04.2) "In this town, kicking a giant meteor ball in the sky stadium is the ultimate test."
		{
			name = "the ultimate test",
			set = "sky",
			lighting = "sunrise",
			duration = 4.2,
			actors = {
				me = { as = "me", at = V(0, 0, -3.4), face = 0, anim = "charge", meter = { value = 250000, color = "white", size = 0.8 } },
				giant = { as = "giant", at = V(1.5, 0, 9), face = 184, meter = { value = 600000, color = "gold", size = 1.6, up = 0.9 } },
			},
			props = { ball = { look = "meteor", size = 4.4, at = V(0, 0, 0) } },
			actions = {
				{ at = 0, act = "crowd", height = 1.4 },
				{ at = 0, act = "boots", who = "me", color = "gold", glow = true },
			},
			camera = {
				move = "keys",
				keys = {
					{ t = 0, pos = V(-9, 1.4, -5), look = V(0, 2.4, -2.5), fov = 56 },
					{ t = 1.2, pos = V(-8, 2, -9), look = V(0, 3.4, -1) },
					{ t = 4.2, pos = V(0, 8, -25), look = V(0.4, 7, 2), fov = 60, ease = "out" },
				},
			},
		},
		-- 2 (0:04.2-0:06.4) "After training all night with my golden boots,"
		{
			name = "golden boots charge",
			set = "sky",
			lighting = "sunrise",
			duration = 2.2,
			actors = {
				me = { as = "me", at = V(0, 0, -12), face = 180, anim = "charge", meter = { value = 250000, color = "white", size = 0.8 } },
			},
			actions = {
				{ at = 0, act = "boots", who = "me", color = "gold", glow = true },
				{ at = 0.3, act = "aura", who = "me", kind = "whitegold" },
				{ at = 0.3, act = "strike", where = V(0.8, 0, -12), color = "gold" },
				{ at = 0.3, act = "cleats", who = "me", kind = "gold" },
				{ at = 0.3, act = "shake", amount = 0.4, time = 0.4 },
				{ at = 0.4, act = "meter", who = "me", to = 700000, time = 1.5, color = "gold", jolt = 0.1 },
			},
			camera = {
				move = "keys",
				keys = {
					{ t = 0, pos = V(1.4, 1.1, -17), look = V(0, 0.9, -12), fov = 52 },
					{ t = 0.6, pos = V(1.2, 1.1, -17.2) },
					{ t = 2.2, pos = V(0, 2.2, -22), look = V(0, 4.4, -12), fov = 58, ease = "out" },
				},
			},
		},
		-- 3 (0:06.4-0:10.6) "I swung with everything I had- and cracked the meteor right down the middle."
		{
			name = "the meteor cracks",
			set = "sky",
			lighting = "sunrise",
			duration = 4.2,
			actors = {
				me = { as = "me", at = V(0, 0, -15), face = 0, meter = { value = 700000, color = "gold", size = 0.8 } },
				giant = { as = "giant", at = V(0.5, 0, 13), face = 180, meter = { value = 600000, color = "gold", size = 1.6, up = 0.9 } },
			},
			props = { ball = { look = "meteor", size = 4.4, at = V(0, 0, 0) } },
			actions = {
				{ at = 0, act = "boots", who = "me", color = "gold", glow = true },
				{ at = 0, act = "trail", who = "me", kind = "gold", width = 2, life = 0.4 },
				{ at = 0.1, act = "run", who = "me", to = V(0, 0, -3.2), time = 1.55 },
				{ at = 1.75, act = "kick", who = "me", ball = false, power = 1.6, color = "gold", shake = 1.1, flash = "white" },
				{ at = 2, act = "split", time = 1.1, dist = 4.6, push = 3 },
				{ at = 2, act = "shockwave", where = V(0, 1, 0), color = "orange", size = 40, time = 0.8 },
				{ at = 2, act = "crowd", height = 2.6 },
				{ at = 2.5, act = "anim", who = "giant", name = "cheer" },
				{ at = 3, act = "anim", who = "me", name = "cheer" },
			},
			camera = {
				move = "cuts",
				cuts = {
					{ t = 0, pos = V(2.2, 2.4, -24), to = V(1.6, 2.4, -14), look = V(0, 4, 0), fov = 62 },
					{ t = 1.62, pos = V(-10, 1.6, -4.6), to = V(-9.4, 1.6, -4.2), look = V(0, 2.4, -2), fov = 56 },
					{ t = 2.28, pos = V(0, 4, -20), to = V(0, 5, -23), look = V(0, 4.8, 2), fov = 60, ease = "out" },
				},
			},
		},
		-- 4 (0:10.6-0:15.2) "The giant dropped to one knee and pointed toward the highest cloud platform, saying,"
		{
			name = "the giant kneels",
			set = "sky",
			lighting = "sunrise",
			duration = 4.6,
			actors = {
				me = { as = "me", at = V(-1.6, 0, -10), face = 0, meter = { value = 700000, color = "gold", size = 0.8 } },
				giant = { as = "giant", at = V(1, 0, 4), face = 180, meter = { value = 600000, color = "gold", size = 1.5, up = 0.9 } },
			},
			actions = {
				{ at = 0, act = "boots", who = "me", color = "gold", glow = true },
				{ at = 0.7, act = "anim", who = "giant", name = "kneel" },
				{ at = 1.15, act = "shake", amount = 0.5, time = 0.4 },
				{ at = 1.15, act = "shockwave", where = V(1, 0, 3), color = "white", size = 16, time = 0.5 },
				{ at = 1.7, act = "face", who = "giant", to = 25 },
				{ at = 1.7, act = "anim", who = "giant", name = "kneelPoint" },
			},
			camera = {
				move = "keys",
				keys = {
					{ t = 0, pos = V(0.6, 4, -21), look = V(0.6, 6.4, 2), fov = 60 },
					{ t = 2.3, pos = V(0.4, 4, -19), look = V(0.6, 6, 2) },
					{ t = 3.3, pos = V(-5, 7, -17), look = V(-1, 60, 130), fov = 56 },
					{ t = 4.6, pos = V(-9, 10, -12), look = V(0, 88, 190), fov = 36, ease = "out" },
				},
			},
		},
		-- 5 (0:15.2-0:19.6) "'Only one player in history has ever beaten the champion.'"
		{
			name = "the staircase",
			set = "summit",
			lighting = "sunrise",
			duration = 4.4,
			actors = {
				me = { as = "me", at = V(0, -30, -77), face = 0, meter = { value = 700000, color = "gold", size = 0.8 } },
			},
			actions = {
				{ at = 0, act = "boots", who = "me", color = "gold", glow = true },
				{ at = 0, act = "walk", who = "me", to = V(0, -10.2, -54.3), time = 4.4, climb = true },
			},
			camera = {
				move = "cuts",
				cuts = {
					{ t = 0, pos = { "me", V(1.4, 1, -12) }, to = { "me", V(0.4, 3, -12) }, look = { "me", V(0, 5, 8) }, fov = 60 },
					{ t = 2.3, pos = { "me", V(-5, 8, 11) }, to = { "me", V(-4, 6, 10) }, look = { "me", V(0, 0.5, 0) }, fov = 60 },
				},
			},
		},
		-- 6 (0:19.6-0:27.0) "Upstairs, waiting on the golden throne, was my own little sister."  then the end banner
		{
			name = "the throne",
			set = "summit",
			duration = 7.4,
			actors = {
				sis = { as = "champ", at = V(0, 3.1, 27.4), face = 180, anim = "sit", silhouette = true },
				me = { as = "me", at = V(-2.4, 0, 2), face = 0 },
			},
			actions = {
				{ at = 0, act = "boots", who = "me", color = "gold", glow = true },
				{ at = 2.95, act = "silhouette", who = "sis", on = false },
				{ at = 2.95, act = "aura", who = "sis", kind = "ice", bolts = true },
				{ at = 2.95, act = "pillar", where = V(0, 3, 27), color = "cyan", height = 90, radius = 5, time = 0.9 },
				{ at = 2.95, act = "flash", color = "white", time = 0.35 },
				{ at = 2.95, act = "shake", amount = 0.5, time = 0.5 },
				{ at = 5, act = "strike", where = V(-7, 0, 24), color = "cyan" },
				{ at = 5.4, act = "strike", where = V(7, 0, 24), color = "cyan" },
			},
			camera = {
				move = "cuts",
				cuts = {
					{ t = 0, pos = V(0.6, 3.4, -10), to = V(0.4, 4, -3), look = V(0, 8, 27), fov = 60 },
					{ t = 2.9, pos = V(0, 5.4, 15), to = V(0, 5.8, 17), look = V(0, 6.8, 27.4), fov = 56, ease = "out" },
				},
			},
		},
	},
}
