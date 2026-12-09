-- "In this town..." season 1, episode 3: The Sky Lobby. 23.4 seconds, 8 shots.
-- Times in the comments are seconds in the video; the voice-over is in edits/Ep3SkyLobby.py.
-- videos/PowerKick.luau explains the shot fields.
local V = Vector3.new

return {
	title = "The Sky Lobby",
	shots = {
		-- 1 (0:00.0-0:02.8) "In this town, everyone thinks the map ends at the ocean."
		{
			name = "the end of the map",
			set = "beach",
			duration = 2.8,
			actors = {
				me = { as = "me", at = V(0, 0, 1), face = 0, meter = { value = -1000000, size = 0.66 } },
				k1 = { as = "kid1", at = V(-3, 0, 2.4), face = 12, anim = "point", meter = { value = 310, size = 0.7 } },
				k2 = { as = "kid2", at = V(3, 0, 2.6), face = -10, meter = { value = 450, size = 0.7 } },
			},
			props = {
				sign = { kind = "sign", at = V(-3.6, 0, 9), face = 174, text = "END", size = 1.3, slash = false },
			},
			camera = { move = "push", from = V(0.4, 4.6, -15), to = V(0.2, 4.2, -11), look = V(0, 4.8, 12), fov = 60, ease = "out" },
		},
		-- 2 (0:02.8-0:04.2) "Last night, my black-hole kick"
		{
			name = "the black hole opens",
			set = "stadium",
			lighting = "doom",
			hide = { "Spot" },
			duration = 1.4,
			actors = {
				me = { as = "me", at = V(0, 0, 0), face = 180, anim = "charge", meter = { value = -1000000, size = 0.7 } },
			},
			actions = {
				{ at = 0, act = "cleats", who = "me", kind = "black" },
				{ at = 0, act = "void", where = V(0, 0, 0.5), size = 10, time = 0.5 },
				{ at = 0, act = "shake", amount = 0.4, time = 0.9 },
				{ at = 0.75, act = "flash", color = "violet", time = 0.3 },
				{ at = 0.75, act = "lift", who = "me", height = 130, time = 0.9 },
				{ at = 0.75, act = "trail", who = "me", kind = "purple", width = 3, life = 0.6 },
				{ at = 0.75, act = "shockwave", where = V(0, 0, 0), color = "violet", size = 22, time = 0.5 },
				{ at = 0.75, act = "shake", amount = 0.8, time = 0.5 },
			},
			camera = {
				move = "keys",
				keys = {
					{ t = 0, pos = V(0, 3.4, -13), look = V(0, 3.4, 0), fov = 60 },
					{ t = 0.78, pos = V(0, 2.4, -12) },
					{ t = 1.4, pos = V(0, 1.6, -13), look = V(0, 42, 0), ease = "out" },
				},
			},
		},
		-- 3 (0:04.2-0:05.7) "launched me straight through the clouds"
		{
			name = "through the clouds",
			set = "sky",
			duration = 1.5,
			actors = {
				me = { as = "me", at = V(0, 60, -600), face = 200, anim = "cheer", meter = { value = -1000000, size = 0.66 } },
			},
			props = {
				clouds = { kind = "clouds", at = V(0, 70, -596), height = 420, count = 34, radius = 19 },
			},
			actions = {
				{ at = 0, act = "trail", who = "me", kind = "purple", width = 2.4, life = 0.5 },
				{ at = 0, act = "lift", who = "me", height = 400, time = 1.5 },
				{ at = 0, act = "shake", amount = 0.25, time = 3 },
			},
			camera = { move = "track", target = "me", offset = V(1.5, -5.5, -11), look = { "me", V(0, 2, 0) }, fov = 66 },
		},
		-- 4 (0:05.7-0:07.6) "into a secret stadium in the sky."
		{
			name = "the stadium in the sky",
			set = "sky",
			duration = 1.9,
			actors = {
				me = { as = "me", at = V(0, 0, -44), face = 0, hidden = true },
			},
			actions = {
				{ at = 0, act = "crowd", height = 1.5 },
				{ at = 0.9, act = "appear", who = "me", fx = "poof" },
			},
			camera = {
				move = "keys",
				keys = {
					{ t = 0, pos = V(-30, -34, -190), look = V(0, 4, 0), fov = 62 },
					{ t = 0.75, pos = V(-8, 44, -150), look = V(0, 14, 10) },
					{ t = 1.9, pos = V(0, 13, -62), look = V(0, 11, 20), ease = "out" },
				},
			},
		},
		-- 5 (0:07.6-0:10.7) "Up here, legends like Pessi are treated like starter trash."
		{
			name = "starter trash",
			set = "sky",
			duration = 3.1,
			actors = {
				pessi = { as = "pessi", at = V(-0.4, 0, -10), face = 180, anim = "sad", meter = { value = 900, size = 0.8 } },
				big1 = { as = "proPurple", at = V(-4.6, 0, -2), face = "pessi", scale = 1.7, anim = "laughPoint", meter = { value = 90000, color = "gold", size = 1 } },
				big2 = { as = "proOrange", at = V(4.4, 0, -3), face = "pessi", scale = 1.7, anim = "laugh", meter = { value = 85000, color = "gold", size = 1 } },
			},
			props = { broom = { kind = "broom", by = "pessi", at = V(0, 0, -11) } },
			actions = {
				{ at = 0, act = "crowd", height = 1 },
				{ at = 1.7, act = "anim", who = "big2", name = "laughPoint" },
			},
			camera = { move = "push", from = V(0.6, 3.6, -25), to = V(0.2, 4.2, -21.5), look = V(0, 6, -4), fov = 58, ease = "out" },
		},
		-- 6 (0:10.7-0:13.8) "A ten-foot giant kicked a flaming meteor ball across the clouds-"
		{
			name = "the giant's meteor",
			set = "sky",
			duration = 3.1,
			actors = {
				giant = { as = "giant", at = V(0.6, 0, 0), face = 186, meter = { value = 600000, color = "gold", size = 1.7, up = 0.9 } },
				me = { as = "me", at = V(-2.1, 0, -11), face = "giant", meter = { value = 0, size = 0.7 } },
			},
			props = { ball = { look = "meteor", size = 4.4, at = V(0.4, 0, -4.4) } },
			actions = {
				{ at = 1, act = "kick", who = "giant", power = 1.4, to = V(-26, -40, -260), height = 46, time = 2.2, trail = "fire", trailWidth = 4.4, shake = 0.8, color = "orange", flash = "orange" },
			},
			camera = {
				move = "keys",
				keys = {
					{ t = 0, pos = V(1.8, 2.6, -24), look = V(0, 7, 0), fov = 62 },
					{ t = 1.28, pos = V(1.4, 2.6, -23), look = V(0, 7, 0) },
					{ t = 1.75, pos = V(1.4, 6, -23), look = V(-5, 42, -90) },
					{ t = 3.1, pos = V(1.4, 6, -23), look = V(-24, 10, -240), ease = "linear" },
				},
			},
		},
		-- 7 (0:13.8-0:17.7) "then froze, pointed at my black cleats, and whispered,"
		{
			name = "the black cleats",
			set = "sky",
			duration = 3.9,
			actors = {
				giant = { as = "giant", at = V(0, 0, 3), face = 90, meter = { value = 600000, color = "gold", size = 1.5, up = 0.9 } },
				me = { as = "me", at = V(0, 0, -9), face = 0, meter = { value = 0, size = 0.7 } },
			},
			actions = {
				{ at = 0, act = "cleats", who = "me", kind = "black" },
				{ at = 0.35, act = "lighting", preset = "skyhorror" },
				{ at = 0.35, act = "face", who = "giant", to = "me" },
				{ at = 0.35, act = "eyes", who = "giant", color = "red" },
				{ at = 0.35, act = "shake", amount = 0.4, time = 0.4 },
				{ at = 1, act = "anim", who = "giant", name = "point" },
				{ at = 3, act = "anim", who = "giant", name = "idle" },
			},
			camera = {
				move = "cuts",
				cuts = {
					{ t = 0, pos = V(2.6, 4.2, -17.5), to = V(2.2, 4, -16), look = V(0, 7.6, 2), fov = 62 },
					{ t = 2, pos = V(1.7, 1.2, -4.9), to = V(1.2, 0.9, -5.6), look = V(0, 0.7, -9), fov = 50 },
					{ t = 3, pos = V(1.6, 8.4, -10), to = V(0.8, 9.6, -8.5), look = V(0, 11.6, 3), fov = 48 },
				},
			},
		},
		-- 8 (0:17.7-0:23.4) "'How did a zero-meter get up here?'"  then the end banner
		{
			name = "how did you get up here",
			set = "sky",
			lighting = "skyhorror",
			duration = 5.7,
			actors = {
				giant = { as = "giant", at = V(0, 0, 3), face = 180, meter = { value = 600000, color = "gold", size = 1.5, up = 0.9 } },
				me = { as = "me", at = V(0, 0, -9), face = 0, meter = { value = 0, size = 0.9 } },
			},
			actions = {
				{ at = 0, act = "cleats", who = "me", kind = "black" },
				{ at = 0, act = "eyes", who = "giant", color = "red" },
				{ at = 0.35, act = "shake", amount = 0.25, time = 0.5 },
				{ at = 2.5, act = "meterShake", who = "me", amount = 0.3, time = 2.4 },
				{ at = 2.5, act = "anim", who = "giant", name = "point" },
				{ at = 2.5, act = "face", who = "me", to = V(0, 0, -40) },
				{ at = 2.5, act = "shake", amount = 0.6, time = 0.5 },
			},
			camera = {
				move = "cuts",
				cuts = {
					{ t = 0, pos = V(0.4, 10.6, -8.5), to = V(0, 11.4, -5), look = V(0, 11.9, 3), fov = 46 },
					{ t = 2.5, pos = V(0, 1.8, -21), to = V(0, 2.2, -18.5), look = V(0, 6.6, 0), fov = 62, ease = "out" },
				},
			},
		},
	},
}
