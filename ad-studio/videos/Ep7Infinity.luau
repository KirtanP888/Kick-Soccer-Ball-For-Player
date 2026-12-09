-- "In this town..." season 1, episode 7: The Infinity Kick. 23.6 seconds, 7 shots.
-- Times in the comments are seconds in the video; the voice-over is in edits/Ep7Infinity.py.
-- videos/PowerKick.luau explains the shot fields.
local V = Vector3.new

return {
	title = "The Infinity Kick",
	shots = {
		-- 1 (0:00.0-0:03.9) "In this town, a glitching distance meter means your kick is about to break the game."
		{
			name = "about to break the game",
			set = "summit",
			duration = 3.9,
			actors = {
				me = { as = "me", at = V(0, 0, -2.6), face = 0, anim = "charge", meter = { value = 700000, color = "gold", size = 1 } },
			},
			props = { ball = { at = V(0, 0, 0), size = 2.4 } },
			actions = {
				{ at = 0, act = "boots", who = "me", color = "gold", glow = true },
				{ at = 0, act = "cleats", who = "me", kind = "black" },
				{ at = 0, act = "meterGlitch", who = "me", time = 4 },
				{ at = 0.1, act = "glitch", time = 0.35 },
				{ at = 2.7, act = "glitch", time = 0.5, count = 20 },
				{ at = 2.7, act = "shake", amount = 0.5, time = 0.6 },
			},
			camera = {
				move = "keys",
				keys = {
					{ t = 0, pos = V(0.2, 5, 6), look = V(0, 5.6, -2.6), fov = 56 },
					{ t = 2.4, pos = V(5, 3.4, 8), look = V(0, 4.4, -1.6), fov = 58, ease = "linear" },
					{ t = 3.9, pos = V(5.6, 2.2, 7.4), look = V(0, 4, -1.6), ease = "out" },
				},
			},
		},
		-- 2 (0:03.9-0:05.9) "As my sister laughed from the sky throne,"
		{
			name = "she laughs",
			set = "summit",
			duration = 2,
			actors = {
				sis = { as = "champ", at = V(0, 3, 24.6), face = 180, anim = "laugh", aura = "ice", meter = { value = 1000000, color = "gold", size = 0.9 } },
			},
			camera = { move = "push", from = V(1.4, 5.4, 12), to = V(0.8, 5.6, 14), look = V(0, 7.2, 25), fov = 58 },
		},
		-- 3 (0:05.9-0:09.0) "I combined my negative shadow aura with my golden boots."
		{
			name = "shadow and gold",
			set = "summit",
			lighting = "skyhorror",
			duration = 3.1,
			actors = {
				me = { as = "me", at = V(0, 0, -2.6), face = 180, anim = "charge", meter = { value = -1000000, size = 0.9 } },
			},
			actions = {
				{ at = 0, act = "cleats", who = "me", kind = "black" },
				{ at = 0.5, act = "storm", who = "me", time = 1.5, every = 0.22, radius = 6, color = "black" },
				{ at = 0.5, act = "aura", who = "me", kind = "purple" },
				{ at = 1.95, act = "boots", who = "me", color = "gold", glow = true },
				{ at = 1.95, act = "aura", who = "me", kind = "whitegold", bolts = true },
				{ at = 1.95, act = "pillar", where = V(0, 0, -2.6), color = "gold", height = 90, radius = 4, time = 0.9 },
				{ at = 1.95, act = "shockwave", where = V(0, 0, -2.6), color = "gold", size = 26, time = 0.6 },
				{ at = 1.95, act = "flash", color = "gold", time = 0.3 },
				{ at = 1.95, act = "shake", amount = 0.8, time = 0.7 },
				{ at = 2, act = "meter", who = "me", to = 9999999, time = 1, color = "gold", jolt = 0.3 },
			},
			camera = {
				move = "cuts",
				cuts = {
					{ t = 0, pos = V(2, 1, -8.5), to = V(1.2, 1.4, -10.5), look = V(0, 2.6, -2.6), fov = 56 },
					{ t = 1.9, pos = V(0, 2.2, -13), to = V(0, 2.2, -11.5), look = V(0, 4.4, -2.6), fov = 58, ease = "out" },
				},
			},
		},
		-- 4 (0:09.0-0:11.7) "When I kicked, the ball didn't just fly past hers."
		{
			name = "the infinity kick",
			set = "summit",
			duration = 2.7,
			actors = {
				me = { as = "me", at = V(0, 0, -2.1), face = 0, meter = { value = 9999999, color = "gold", size = 0.8 } },
				sis = { as = "champ", at = V(2.6, 0, 16), face = 188, meter = { value = 1000000, color = "gold", size = 0.8 } },
			},
			props = { ball = { at = V(0, 0, 0), size = 2.4 } },
			actions = {
				{ at = 0, act = "boots", who = "me", color = "gold", glow = true },
				{ at = 0, act = "cleats", who = "me", kind = "black" },
				{ at = 0.15, act = "kick", who = "me", power = 1.7, rocket = V(0.03, 0.62, 1), speed = 50, accel = 120, trail = "rainbow", trailWidth = 3.4, trailLife = 1.2, color = "gold", shake = 1.2, flash = "white" },
				{ at = 0.4, act = "shockwave", where = V(0, 0, 0), color = "violet", size = 40, time = 0.8 },
				{ at = 0.4, act = "strike", where = V(-4, 0, 3), color = "black" },
				{ at = 0.4, act = "strike", where = V(4, 0, 3), color = "black" },
				{ at = 1.3, act = "face", who = "sis", to = V(0, 0, 60) },
			},
			camera = {
				move = "keys",
				keys = {
					{ t = 0, pos = V(-2.4, 1.8, -10.5), look = V(0.4, 3.4, 2), fov = 62 },
					{ t = 0.45, pos = V(-2.4, 1.8, -10.5) },
					{ t = 1.3, pos = V(-1.4, 2, -13), look = V(0.6, 14, 16) },
					{ t = 2.7, pos = V(-1, 2, -14), look = V(1, 40, 50), ease = "out" },
				},
			},
		},
		-- 5 (0:11.7-0:13.7) "It tore straight through the sky barrier"
		{
			name = "through the sky",
			set = "sky",
			duration = 2,
			props = {
				sky = { kind = "barrier", at = V(0, 420, -600) },
				ball = { at = V(0, 290, -600), size = 6 },
			},
			actions = {
				{ at = 0, act = "fly", from = V(0, 300, -600), to = V(0, 417, -600), time = 1.2, ease = "linear", trail = "rainbow", trailWidth = 7, trailLife = 0.7 },
				{ at = 1.2, act = "explode", ball = "sky" },
				{ at = 1.2, act = "fly", from = V(0, 420, -600), to = V(0, 700, -600), time = 1, ease = "linear" },
				{ at = 1.2, act = "shockwave", where = V(0, 418, -600), color = "rainbow", size = 120, time = 0.9 },
				{ at = 1.2, act = "flash", color = "white", time = 0.35 },
				{ at = 1.2, act = "shake", amount = 1.4, time = 0.7 },
				{ at = 1.25, act = "lighting", preset = "space" },
			},
			camera = {
				move = "keys",
				keys = {
					{ t = 0, pos = V(10, 285, -634), look = V(0, 330, -600), fov = 64 },
					{ t = 1.2, pos = V(8, 372, -634), look = V(0, 418, -600), ease = "linear" },
					{ t = 2, pos = V(7, 376, -636), look = V(0, 450, -600), ease = "out" },
				},
			},
		},
		-- 6 (0:13.7-0:15.1) "into deep space."
		{
			name = "deep space",
			set = "space",
			duration = 1.4,
			props = {
				ball = { at = V(0, 60, 0), size = 5, glow = true },
				p1 = { kind = "planet", at = V(-34, 70, -150), size = 44, color = "orange", ring = "gold", seed = 5 },
				p2 = { kind = "planet", at = V(40, 108, -290), size = 62, color = "purple", seed = 8 },
				p3 = { kind = "planet", at = V(-40, 130, -480), size = 80, color = "cyan", ring = "white", seed = 11 },
			},
			actions = {
				{ at = 0, act = "fly", from = V(4, 58, -10), to = V(0, 112, -560), time = 1.5, ease = "linear", trail = "rainbow", trailWidth = 6, trailLife = 0.6 },
				{ at = 0, act = "shake", amount = 0.3, time = 3 },
			},
			camera = { move = "track", target = "ball", offset = V(5, 7, 32), look = { "ball", V(0, 2, -20) }, fov = 66 },
		},
		-- 7 (0:15.1-0:23.6) "The floating numbers over my head spun so fast, they broke and turned into a glowing infinity symbol."
		{
			name = "infinity",
			set = "summit",
			duration = 8.5,
			actors = {
				me = { as = "me", at = V(0, 0, -2.1), face = 180, meter = { value = 1000, color = "gold", size = 0.9 } },
				sis = { as = "champ", at = V(3.2, 0, 9), face = 180, meter = { value = 1000000, color = "gold", size = 0.7 } },
			},
			actions = {
				{ at = 0, act = "boots", who = "me", color = "gold", glow = true },
				{ at = 0, act = "cleats", who = "me", kind = "black" },
				{ at = 0.1, act = "meter", who = "me", to = 999999999999, time = 2.6, color = "gold", jolt = 0.2, size = 0.95 },
				{ at = 2.7, act = "meterGlitch", who = "me", time = 1.4 },
				{ at = 2.7, act = "glitch", time = 1.2, count = 22 },
				{ at = 2.7, act = "shake", amount = 0.5, time = 1.4 },
				{ at = 4.15, act = "infinity", who = "me", size = 1.7 },
				{ at = 4.15, act = "flash", color = "white", time = 0.4 },
				{ at = 4.15, act = "burst", where = V(0, 7, -2.1), color = "rainbow", count = 90, speed = 26, size = 1.4 },
				{ at = 4.15, act = "shockwave", where = V(0, 0, -2.1), color = "rainbow", size = 40, time = 0.9 },
				{ at = 4.15, act = "shake", amount = 0.9, time = 0.6 },
				{ at = 4.9, act = "anim", who = "me", name = "charge" },
			},
			camera = {
				move = "keys",
				keys = {
					{ t = 0, pos = V(0.6, 3.4, -12.5), look = V(0, 4.8, -2), fov = 56 },
					{ t = 2.7, pos = V(0.2, 4.6, -9.5), look = V(0, 5.8, -2), ease = "linear" },
					{ t = 4.15, pos = V(0, 5, -8.8), look = V(0, 6.2, -2), ease = "linear" },
					{ t = 5.4, pos = V(0, 2.6, -14.5), look = V(0, 5.4, -2), fov = 60, ease = "out" },
					{ t = 8.5, pos = V(0, 2.4, -13.5) },
				},
			},
		},
	},
}
