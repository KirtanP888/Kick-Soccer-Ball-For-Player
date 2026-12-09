-- "In this town..." season 1, episode 1: The Broken Zero. 27.5 seconds, 9 shots.
-- Times in the comments are seconds in the video; the voice-over is in edits/Ep1BrokenZero.py.
-- videos/PowerKick.luau explains the shot fields.
local V = Vector3.new

return {
	title = "The Broken Zero",
	shots = {
		------------------------------------------------------------------
		-- 1 (0:00-0:04.7) "In this town, a floating number over your head shows how far you can kick a soccer ball."
		------------------------------------------------------------------
		{
			name = "everyone has a number",
			set = "town",
			duration = 4.7,
			actors = {
				k1 = { as = "kid1", at = V(-2.5, 0, 1), face = 0, meter = 240 },
				k2 = { as = "kid2", at = V(0.6, 0, -2.5), face = 0, meter = 450, anim = "wave" },
				k3 = { as = "kid3", at = V(3.4, 0, -6), face = 0, meter = 280 },
				sis = { as = "sis", at = V(-4.6, 0, -13), face = 0, meter = 190 },
				far = { as = "kid2", at = V(0.5, 0, -24), face = 0, meter = 370 },
			},
			props = {
				ball = { at = V(-2.5, 0, 2.6), size = 1.5 },
			},
			actions = {
				{ at = 0, act = "walk", who = "sis", to = V(-4, 0, -7), time = 4.6 },
				{ at = 0, act = "walk", who = "far", to = V(0.5, 0, -15), time = 4.6 },
				{ at = 2.7, act = "kick", who = "k1", ball = "ball", to = V(-30, 0, 330), height = 70, time = 2.2, trail = "white" },
				{ at = 2.95, act = "meter", who = "k1", to = 310, time = 1, color = "green" },
				{ at = 4, act = "anim", who = "k1", name = "cheer" },
			},
			camera = {
				move = "keys",
				keys = {
					{ t = 0, pos = V(-1, 5.6, 9), look = V(-2, 5.4, 1), fov = 50 },
					{ t = 0.9 },
					{ t = 2.3, pos = V(2.6, 4.8, 14.5), look = V(0, 3.8, -2), fov = 62 },
					{ t = 4.7, pos = V(2, 4.6, 13.2), ease = "out" },
				},
			},
		},

		------------------------------------------------------------------
		-- 2 (0:04.7-0:08.1) "Most kids hit three hundred meters and unlock Mbayype."
		------------------------------------------------------------------
		{
			name = "kid unlocks Mbayype",
			set = "town",
			duration = 3.4,
			actors = {
				k3 = { as = "kid3", at = V(1.7, 0, 30), face = V(1.5, 0, 45), meter = { value = 260, size = 0.9 } },
				mbayype = { as = "mbayype", at = V(-1.7, 0, 29.4), face = V(0, 0, 45), hidden = true },
			},
			props = {
				ball = { at = V(1.8, 0, 31.6), size = 1.5 },
			},
			actions = {
				{ at = 0.1, act = "kick", who = "k3", ball = "ball", rocket = V(-0.8, 1, 0.1), speed = 60, accel = 300, trailWidth = 1, trail = "white" },
				{ at = 0.35, act = "meter", who = "k3", to = 300, time = 0.9, color = "green" },
				{ at = 1.3, act = "anim", who = "k3", name = "cheer" },
				{ at = 2, act = "appear", who = "mbayype", color = "blue", aura = "blue", anim = "celebrate" },
				{ at = 2.05, act = "strike", where = V(-4.6, 0, 26), color = "lightning" },
				{ at = 2, act = "shake", amount = 0.35, time = 0.35 },
			},
			camera = { move = "push", from = V(0.2, 3.2, 45), to = V(0, 3.4, 42.5), look = V(0, 3.8, 30), fov = { 62, 58 } },
		},

		------------------------------------------------------------------
		-- 3 (0:08.1-0:09.6) "My number has been stuck at zero..."
		------------------------------------------------------------------
		{
			name = "my number is zero",
			set = "town",
			duration = 1.5,
			actors = {
				me = { as = "me", at = V(-0.8, 0, -40), face = 35, meter = { value = 0, size = 1.15 } },
			},
			props = {
				ball = { at = V(0.2, 0, -38.6), size = 1.6 },
			},
			actions = {
				{ at = 0, act = "roll", who = "me", ball = "ball", dist = 2, time = 1 },
				{ at = 0.6, act = "meterShake", who = "me", amount = 0.35, time = 0.35 },
				{ at = 0.75, act = "anim", who = "me", name = "sad" },
			},
			camera = { move = "push", from = V(0, 4.6, -27.5), to = V(0, 4.6, -29.5), look = V(0, 4, -40), fov = 56 },
		},

		------------------------------------------------------------------
		-- 4 (0:09.6-0:11.2) "...since I was five."
		------------------------------------------------------------------
		{
			name = "five years old",
			set = "town",
			lighting = "dusk",
			duration = 1.6,
			actors = {
				tiny = { as = "me", at = V(-0.5, 0, -72), face = 35, scale = 0.58, meter = { value = 0, size = 0.8 } },
			},
			props = {
				ball = { at = V(0.2, 0, -71), size = 1.5 },
			},
			actions = {
				{ at = 0, act = "roll", who = "tiny", ball = "ball", dist = 0.9, time = 0.7 },
				{ at = 0.6, act = "meterShake", who = "tiny", amount = 0.25, time = 0.3 },
				{ at = 0.75, act = "anim", who = "tiny", name = "sad" },
			},
			camera = { move = "push", from = V(0, 2.8, -62.5), to = V(0, 2.7, -64), look = V(0, 2.3, -72), fov = 50 },
		},

		------------------------------------------------------------------
		-- 5 (0:11.2-0:13.2) "Everyone calls me Zero-Boy."
		------------------------------------------------------------------
		{
			name = "zero boy",
			set = "town",
			duration = 2,
			actors = {
				me = { as = "me", at = V(0, 0, 31), face = 0, anim = "sad", meter = 0 },
				k1 = { as = "kid1", at = V(-3, 0, 32), face = "me", anim = "laughPoint", meter = { value = 310, size = 0.8 } },
				k2 = { as = "kid2", at = V(3, 0, 31.6), face = "me", anim = "laughPoint", meter = { value = 450, size = 0.8 } },
				k3 = { as = "kid3", at = V(-2.3, 0, 26.5), face = "me", anim = "laugh", meter = { value = 300, size = 0.8 } },
				sis = { as = "sis", at = V(2.2, 0, 27), face = "me", anim = "laugh", meter = { value = 190, size = 0.8 } },
			},
			camera = { move = "push", from = V(0.6, 4.6, 45), to = V(0.2, 4.2, 41), look = V(0, 3.7, 31), fov = 60 },
		},

		------------------------------------------------------------------
		-- 6 (0:13.2-0:17.4) "Until tonight, when a blindfolded coach handed me a rusted ball and said,"
		------------------------------------------------------------------
		{
			name = "the blindfolded coach",
			set = "night",
			duration = 4.2,
			actors = {
				me = { as = "me", at = V(2.3, 0, 2), face = -100, meter = 0 },
				coach = { as = "coach", at = V(-8, 0, 3.4), face = 90 },
			},
			props = {
				ball = { at = V(-7, 2, 3), size = 1.6, look = "rusted" },
				lamp = { kind = "lamp", at = V(0, 7, -5) },
			},
			actions = {
				{ at = 0, act = "walk", who = "coach", to = V(-2, 0, 1.8), time = 1.7, after = "offer" },
				{ at = 0, act = "hold", who = "coach", ball = "ball" },
				{ at = 2.1, act = "anim", who = "me", name = "offer" },
				{ at = 2.3, act = "hold", who = "me", ball = "ball", time = 0.6 },
				{ at = 3, act = "anim", who = "coach", name = "idle" },
			},
			camera = {
				move = "keys",
				keys = {
					{ t = 0, pos = V(-1.5, 3.4, -11.5), look = V(-1, 3.8, 2), fov = 58 },
					{ t = 2, pos = V(0, 3.4, -10), look = V(0.1, 3.8, 2), fov = 56 },
					{ t = 4.2, pos = V(0.1, 3.5, -8.6), look = V(0.1, 3.6, 2), fov = 54 },
				},
			},
		},

		------------------------------------------------------------------
		-- 7 (0:17.4-0:18.5) "Kick."
		------------------------------------------------------------------
		{
			name = "kick, he said",
			set = "night",
			duration = 1.1,
			actors = {
				coach = { as = "coach", at = V(-3, 0, 2), face = V(-2.4, 0, -10) },
			},
			props = {
				lamp = { kind = "lamp", at = V(0, 7, -5) },
			},
			camera = { move = "push", from = V(-2.5, 4.3, -5), to = V(-2.7, 4.5, -2.6), look = V(-3, 4.5, 2), fov = 46, ease = "out" },
		},

		------------------------------------------------------------------
		-- 8 (0:18.5-0:20.9) huss, huss, huss. "I swung once-"
		------------------------------------------------------------------
		{
			name = "I swung once",
			set = "night",
			duration = 2.4,
			actors = {
				me = { as = "me", at = V(0, 0, -1.6), face = 0, meter = 0 },
				coach = { as = "coach", at = V(5, 0, 6), face = "me" },
			},
			props = {
				ball = { at = V(0, 0, 0), size = 1.7, look = "rusted" },
				lamp = { kind = "lamp", at = V(-5, 7, -5) },
			},
			actions = {
				{ at = 0.5, act = "kick", who = "me", ball = "ball", to = V(0, 1.6, 12), height = 0.8, time = 0.3, power = 1.4, color = "rust", trail = "rust", shake = 0.5 },
				{ at = 1.05, act = "burst", where = V(0, 2.6, 12.4), color = "rust", count = 60, speed = 22 },
				{ at = 1.05, act = "shake", amount = 0.6, time = 0.5 },
				{ at = 1.07, act = "fly", ball = "ball", to = V(0.8, 0, 9), height = 0.5, time = 0.5 },
			},
			camera = { move = "push", from = V(-9.5, 3.6, -11), to = V(-8, 3.2, -10), look = V(0.6, 3.4, 1.5), fov = { 62, 56 } },
		},

		------------------------------------------------------------------
		-- 9 (0:20.9-0:27.5) "and my number didn't go up. It dropped to negative one million."
		------------------------------------------------------------------
		{
			name = "negative one million",
			set = "night",
			duration = 6.6,
			actors = {
				me = { as = "me", at = V(0, 0, -1.6), face = 0, meter = 0 },
				coach = { as = "coach", at = V(2.7, 0, -5.5), face = V(1, 0, 8) },
			},
			props = {
				lamp = { kind = "lamp", at = V(2, 7.5, 6) },
			},
			actions = {
				{ at = 0.7, act = "meterShake", who = "me", amount = 0.3, time = 1.1 },
				{ at = 1.8, act = "meter", who = "me", to = -1000000, time = 2, color = "blood", jolt = 0.22, light = true, pop = 0.1 },
				{ at = 1.8, act = "flash", color = "blood", time = 0.4 },
				{ at = 1.8, act = "shake", amount = 0.5, time = 2 },
				{ at = 1.8, act = "shockwave", where = V(0, 0, -1.6), color = "blood", size = 18, time = 0.7 },
				{ at = 3.8, act = "shockwave", where = V(0, 0, -1.6), color = "blood", size = 30, time = 0.9 },
				{ at = 3.8, act = "flash", color = "blood", time = 0.35 },
				{ at = 3.8, act = "shake", amount = 0.8, time = 0.8 },
				{ at = 4.1, act = "face", who = "coach", to = "me" },
			},
			camera = {
				move = "keys",
				keys = {
					{ t = 0, pos = V(0.6, 3.4, 9), look = V(0, 4.3, -1.6), fov = 54 },
					{ t = 1.7, pos = V(0.3, 5.2, 6), look = V(0, 6.1, -1.6), fov = 50 },
					{ t = 3.7, pos = V(0, 3, 10.5), look = V(0, 4.6, -1.6), fov = 62 },
					{ t = 6.6, pos = V(0, 2.4, 10), look = V(0, 4.9, -1.6), fov = 60, ease = "out" },
				},
			},
		},
	},
}
