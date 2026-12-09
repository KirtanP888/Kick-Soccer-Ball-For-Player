-- "In this town..." season 1, episode 2: The Shadow Ban. 28 seconds, 7 shots.
-- Times in the comments are seconds in the video; the voice-over is in edits/Ep2ShadowBan.py.
-- videos/PowerKick.luau explains the shot fields.
local V = Vector3.new

local GOAL = { kind = "goal", at = V(0, 0, 15) } -- the school goal, in every pitch shot that looks its way
local STAND = { kind = "bleachers", at = V(0, 0, 20) } -- and the school's bleachers behind it
local HIDE = { "Spot" } -- no penalty spot: the void opens near it

return {
	title = "The Shadow Ban",
	shots = {
		------------------------------------------------------------------
		-- 1 (0:00-0:03.4) "In this town, negative kick distance is strictly illegal."
		------------------------------------------------------------------
		{
			name = "negative is illegal",
			set = "town",
			duration = 3.4,
			actors = {
				me = { as = "me", at = V(1.5, 0, 29.5), face = 0, meter = { value = -1000000, size = 0.68 } },
				k2 = { as = "kid2", at = V(-3.6, 0, 24), face = "me", anim = "point", meter = { value = 450, size = 0.8 } },
				k3 = { as = "kid3", at = V(3.8, 0, 22), face = "me", anim = "point", meter = { value = 300, size = 0.8 } },
			},
			props = {
				sign = { kind = "sign", at = V(-2.2, 0, 31), face = 6, size = 0.8 },
			},
			actions = {
				{ at = 2.3, act = "anim", who = "me", name = "sad" },
			},
			camera = {
				move = "keys",
				keys = {
					{ t = 0, pos = V(-1.9, 5.5, 39.5), look = V(-2, 5.2, 31), fov = 46 },
					{ t = 1, pos = V(-1.9, 5.5, 38.8) },
					{ t = 1.9, pos = V(0.2, 4, 44), look = V(0, 4, 30), fov = 58 },
					{ t = 3.4, pos = V(0.2, 4, 42.8), ease = "out" },
				},
			},
		},

		------------------------------------------------------------------
		-- 2 (0:03.4-0:07.9) "When my meter hit negative one million, black lightning wrapped around my cleats."
		------------------------------------------------------------------
		{
			name = "black lightning",
			set = "night",
			duration = 4.5,
			actors = {
				me = { as = "me", at = V(0, 0, 1), face = 180, meter = { value = 0, size = 0.9, light = true } },
			},
			props = {
				lamp = { kind = "lamp", at = V(-3, 6.5, -6) },
			},
			actions = {
				{ at = 0.1, act = "meter", who = "me", to = -1000000, time = 1.4, color = "blood", jolt = 0.18, pop = 0.1 },
				{ at = 1.5, act = "shake", amount = 0.5, time = 0.5 },
				{ at = 2.1, act = "strike", where = V(0.4, 0, 0.6), color = "black" },
				{ at = 2.1, act = "strike", where = V(-0.6, 0, 0.8), color = "black" },
				{ at = 2.1, act = "cleats", who = "me", kind = "black" },
				{ at = 2.1, act = "shake", amount = 0.4, time = 0.4 },
			},
			camera = {
				move = "keys",
				keys = {
					{ t = 0, pos = V(0, 4.6, -9.5), look = V(0, 5.6, 1), fov = 60 },
					{ t = 1.6, pos = V(0, 4.8, -9) },
					{ t = 2.3, pos = V(1.8, 1.7, -5.4), look = V(0, 0.9, 0.8), fov = 50 },
					{ t = 4.5, pos = V(1.2, 1.2, -4.4), ease = "out" },
				},
			},
		},

		------------------------------------------------------------------
		-- 3 (0:07.9-0:11.6) "Today at school, the richest kid - who just unlocked Penaldo -"
		------------------------------------------------------------------
		{
			name = "the richest kid",
			set = "stadium",
			hide = HIDE,
			duration = 3.7,
			actors = {
				rival = { as = "rival", at = V(2, 0, 0), face = 180, meter = { value = 540, color = "gold" } },
				penaldo = { as = "penaldo", at = V(-1.8, 0, 0.6), face = 180, hidden = true },
			},
			props = { goal = GOAL, stand = STAND },
			actions = {
				{ at = 0, act = "crowd", height = 1.2 },
				{ at = 1.1, act = "anim", who = "rival", name = "wave" },
				{ at = 2.1, act = "appear", who = "penaldo", color = "gold", aura = "whitegold", anim = "jumpSpin" },
				{ at = 2.1, act = "aura", who = "rival", kind = "whitegold" },
				{ at = 2.1, act = "anim", who = "rival", name = "charge" },
				{ at = 2.9, act = "shockwave", where = V(-1.8, 0, 0.6), color = "gold", size = 14, time = 0.5 },
				{ at = 2.9, act = "shake", amount = 0.35, time = 0.35 },
			},
			camera = {
				move = "keys",
				keys = {
					{ t = 0, pos = V(0, 3.4, -8), look = V(0, 9, 24), fov = 60 },
					{ t = 1.2, pos = V(0, 2.6, -14), look = V(0, 4.4, 0), fov = 58 },
					{ t = 3.7, pos = V(0, 2.4, -13), ease = "out" },
				},
			},
		},

		------------------------------------------------------------------
		-- 4 (0:11.6-0:13.8) "challenged me in front of the whole bleachers."
		------------------------------------------------------------------
		{
			name = "the challenge",
			set = "stadium",
			hide = HIDE,
			duration = 2.2,
			actors = {
				me = { as = "me", at = V(-2.5, 0, 0), face = 90, meter = { value = -1000000, size = 0.62 } },
				rival = { as = "rival", at = V(2.6, 0, 0), face = -90, anim = "point", aura = "whitegold", meter = { value = 540, color = "gold", size = 0.85 } },
			},
			props = { goal = GOAL, stand = STAND },
			actions = {
				{ at = 0, act = "crowd", height = 1.6 },
				{ at = 0, act = "cleats", who = "me" },
			},
			camera = { move = "push", from = V(0.8, 2.4, -15), to = V(0.3, 2.6, -12.8), look = V(0, 4.3, 0), fov = 58 },
		},

		------------------------------------------------------------------
		-- 5 (0:13.8-0:16.4) "He blasted his ball six hundred meters."
		------------------------------------------------------------------
		{
			name = "six hundred meters",
			set = "stadium",
			hide = HIDE,
			duration = 2.6,
			actors = {
				rival = { as = "rival", at = V(0.6, 0, 0), face = 180, aura = "whitegold", meter = { value = 540, color = "gold" } },
				penaldo = { as = "penaldo", at = V(5.4, 0, -9), face = 200, aura = "whitegold" },
			},
			props = {
				ball = { at = V(0.6, 0, -1.7), size = 1.8 },
			},
			actions = {
				{ at = 0, act = "crowd", height = 2 },
				{
					at = 0.15,
					act = "kick",
					who = "rival",
					ball = "ball",
					power = 1.4,
					rocket = V(0.12, 0.3, -1),
					speed = 45,
					accel = 60,
					trail = "gold",
					trailWidth = 2.2,
					trailLife = 0.9,
					color = "gold",
					shake = 0.6,
				},
				{ at = 0.4, act = "meter", who = "rival", to = 600, time = 1.3, color = "gold", size = 1.25, pop = 0.3 },
				{ at = 0.9, act = "anim", who = "penaldo", name = "cheer" },
				{ at = 1.4, act = "anim", who = "rival", name = "cheer" },
			},
			camera = { move = "push", from = V(4.2, 2.6, 8), to = V(4.6, 3.6, 10), look = V(-0.4, 4.8, -6), fov = { 60, 64 } },
		},

		------------------------------------------------------------------
		-- 6 (0:16.4-0:18.9) "Then I barely tapped mine with my toe..."
		------------------------------------------------------------------
		{
			name = "the tiny tap",
			set = "stadium",
			hide = HIDE,
			duration = 2.5,
			actors = {
				me = { as = "me", at = V(0, 0, -1.8), face = 0 },
			},
			props = {
				ball = { at = V(0, 0, 0), size = 1.8 },
			},
			actions = {
				{ at = 0, act = "cleats", who = "me" },
				{ at = 1.1, act = "roll", who = "me", ball = "ball", dist = 1.5, time = 0.9, power = 0.22 },
				{ at = 1.35, act = "burst", where = V(0.3, 0.9, -0.9), color = "violet", count = 14, speed = 7, size = 0.5 },
			},
			camera = { move = "push", from = V(5.4, 1.5, 1.6), to = V(4.9, 1.3, 1.2), look = V(0, 1.1, 0), fov = 56 },
		},

		------------------------------------------------------------------
		-- 7 (0:18.9-0:28.0) "and my ball didn't fly forward. It ripped a hole straight through the grass."
		-- The edit cuts the picture to black at 0:25.2, as the goal goes in.
		------------------------------------------------------------------
		{
			name = "the void",
			set = "stadium",
			hide = HIDE,
			duration = 9.1,
			actors = {
				me = { as = "me", at = V(0, 0, -1.8), face = 0, meter = { value = -1000000, size = 0.6 } },
			},
			props = {
				ball = { at = V(0, 0, 2), size = 1.8 },
				goal = GOAL,
				stand = STAND,
			},
			actions = {
				{ at = 0, act = "cleats", who = "me" },
				{ at = 0.5, act = "sink", ball = "ball", time = 1.7, depth = 3 },
				{ at = 1.9, act = "void", where = V(0, 0, 2), size = 7.2, time = 2.6, ease = "inOut", grow = V(0, 0, 1) },
				{ at = 2.1, act = "lighting", preset = "doom" },
				{ at = 2.1, act = "flash", color = "violet", time = 0.35 },
				{ at = 2.1, act = "shake", amount = 0.7, time = 1.5 },
				{ at = 4.6, act = "swallow", what = "goal", time = 1.5 },
				{ at = 3.8, act = "shake", amount = 0.5, time = 3 },
			},
			camera = {
				move = "keys",
				keys = {
					{ t = 0, pos = V(9, 3.4, -3.4), look = V(0, 3, -0.2), fov = 60 },
					{ t = 1.9, pos = V(7.6, 3.2, -3) },
					{ t = 3.3, pos = V(4.8, 13, -12), look = V(0.4, 1.8, 7), fov = 62 },
					{ t = 6.3, pos = V(2, 13.5, -7.5), look = V(0, 0.8, 8.5), fov = 64 },
				},
			},
		},
	},
}
