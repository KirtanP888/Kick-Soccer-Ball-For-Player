-- Power Kick series, episode 2: the silhouette. 26.4 seconds, 10 shots.
-- Times in the comments are seconds in the video; the voice-over is in edits/series_ep2_silhouette.py.
-- videos/PowerKick.luau explains the shot fields, kit/Bits.luau the shots that come from there.
local Bits = require(game:GetService("ReplicatedStorage"):WaitForChild("AdKit"):WaitForChild("Bits"))
local V = Vector3.new
local tag = Bits.tag

return {
	title = "The silhouette",
	shots = {
		-- 1 (0:00.0-0:03.65) "In this town, nobody has ever seen a silhouette shake past three seconds."
		{
			name = "three seconds",
			set = "stadium",
			lighting = "evening",
			duration = 3.65,
			actors = {
				k1 = { as = "kid1", at = V(-3.6, 0, -2), face = 20 },
				k2 = { as = "kid2", at = V(3.6, 0, -2), face = -20 },
				s1 = { as = "proOrange", at = V(0, 0, 3), face = 180, hidden = true, silhouette = true, scale = 0.7 },
				s2 = { as = "proOrange", at = V(0, 0, 3), face = 180, hidden = true, silhouette = true, scale = 1.25 },
				pro = { as = "proOrange", at = V(0, 0, 3), face = 180, hidden = true, meter = tag("RARE", "blue", 0.75) },
			},
			actions = {
				{ at = 0, act = "count", from = 0, to = 3, time = 2.8, suffix = "s", decimals = 1, color = "white", y = 400, size = 170 },
				{ at = 0, act = "hatch", who = { "s1", "s2" }, steps = { 0, 1.1 }, time = 2.8, color = "blue", shake = 0.45 },
				{ at = 2.8, act = "hide", who = "s2" },
				{ at = 2.8, act = "appear", who = "pro", color = "blue", anim = "cheer" },
				{ at = 2.8, act = "flash", color = "white", time = 0.2 },
				{ at = 2.85, act = "anim", who = "k1", name = "cheer" },
				{ at = 2.85, act = "anim", who = "k2", name = "cheer" },
			},
			camera = { move = "push", from = V(0, 3, -17), to = V(0, 3, -13), look = V(0, 5, 2), fov = 62 },
		},
		-- 2 (0:03.65-0:05.45) "With my glitched golden ball equipped,"
		{
			name = "golden ball equipped",
			set = "stadium",
			duration = 1.8,
			actors = { me = { as = "me", at = V(0, 0, -0.6), face = 180, anim = "offer", meter = tag("Rebirth 1", "gold", 0.75) } },
			props = { ball = { look = "glitched", size = 2.2, at = V(0, 1.6, -2.6) } },
			actions = {
				{ at = 0, act = "hold", who = "me", ball = "ball", time = 0.05 },
				{ at = 0.1, act = "glitch", time = 0.3, count = 8 },
				{ at = 0.3, act = "aura", who = "me", kind = "gold" },
			},
			camera = { move = "push", from = V(1.2, 2.4, -12), to = V(0.4, 3, -9.5), look = V(0, 4.1, 0), fov = 56 },
		},
		-- 3 (0:05.45-0:08.25) "my VIP rival laughed at my single rebirth."
		{
			name = "one rebirth",
			set = "stadium",
			duration = 2.8,
			actors = {
				rival = { as = "rival", at = V(2, 0, 0), face = "me", anim = "laughPoint", meter = tag("Rebirth 50", "mythic", 0.65) },
				me = { as = "me", at = V(-2.2, 0, 0), face = "rival", meter = tag("Rebirth 1", "gold", 0.65) },
				ode = { as = "odegoat", at = V(4.4, 0, 4), face = "me", anim = "laughPoint" },
			},
			actions = {
				{ at = 0, act = "crowd", height = 0.8 },
				{ at = 1.6, act = "anim", who = "me", name = "charge" },
				{ at = 1.2, act = "meterShake", who = "me", amount = 0.3, time = 0.7 },
			},
			camera = { move = "push", from = V(0.6, 3.2, -14), to = V(-0.3, 3.6, -11), look = V(0, 4.5, 0), fov = 60 },
		},
		-- 4 (0:08.25-0:09.75) "I nailed the green shot bar"
		Bits.kick({ name = "nailed it", lighting = "evening", duration = 1.5, stop = 0.95, value = 0.96, result = "PERFECT!", ball = "glitched", aura = "gold", trail = "gold" }),
		-- 5 (0:09.75-0:12.35) "and blasted the ball straight into the GOAT Zone."
		Bits.flight({ duration = 2.6, last = 0.96, zones = { "park", "pro", "champions", "dream", "goat" }, ball = "glitched", color = "gold" }),
		-- 6 (0:12.35-0:14.15) "The catch silhouette grew huge,"
		Bits.hatch({ name = "it grows huge", duration = 1.8, steps = { 0, 0.65, 1.25 }, shake = 0.3, scales = { 0.7, 1.4, 2.4 },
			camera = { move = "push", from = V(1, 2, -13), to = V(0.4, 2, -18), look = V(0, 5.8, 0), fov = 64, ease = "out" } }),
		-- 7 (0:14.15-0:16.7) "shaking for ten full seconds"
		{
			name = "ten full seconds",
			set = "stadium",
			lighting = "goat",
			duration = 2.55,
			actors = {
				big = { as = "pessi", at = V(0, 0, 0), face = 180, silhouette = true, hidden = true, scale = 2.4 },
				k1 = { as = "kid1", at = V(-3.2, 0, -8), face = 10, anim = "idle" },
				rival = { as = "rival", at = V(3.2, 0, -8), face = -10, anim = "idle" },
			},
			actions = {
				{ at = 0, act = "hatch", who = { "big" }, steps = { 0 }, time = 2.55, color = "goat", shake = 1.1 },
				{ at = 0, act = "count", from = 3, to = 10, time = 2.3, suffix = "s", decimals = 1, color = "goat", y = 230, size = 190 },
				{ at = 0.3, act = "shake", amount = 0.5, time = 2.2 },
				{ at = 0, act = "smoke", where = V(0, 0, 2), color = "goat", time = 2, size = 6, rate = 20, start = 4 },
			},
			camera = { move = "push", from = V(0, 2.6, -19.5), to = V(0, 2.6, -17), look = V(0, 6.4, 0), fov = 64 },
		},
		-- 8 (0:16.7-0:18.3) "and cracking the stadium floor."
		{
			name = "the floor cracks",
			set = "stadium",
			lighting = "goat",
			duration = 1.6,
			actors = { big = { as = "pessi", at = V(0, 0, 0), face = 180, silhouette = true, hidden = true, scale = 2.4 } },
			actions = {
				{ at = 0, act = "hatch", who = { "big" }, steps = { 0 }, time = 1.6, color = "goat", shake = 1.2 },
				{ at = 0.1, act = "crack", where = V(0, 0, 0), color = "goat", size = 22, time = 0.8, arms = 13, width = 0.85 },
				{ at = 0.1, act = "shards", where = V(0, 0.3, 0), color = { "goat", "white" }, count = 34, size = 1, up = 20, speed = 16 },
				{ at = 0.1, act = "shake", amount = 1.1, time = 1 },
			},
			camera = { move = "push", from = V(6, 13, -25), to = V(5, 16, -26), look = V(0, 2.6, -2), fov = 62, ease = "out" },
		},
		-- 9 (0:18.3-0:21.8) "Cyan light exploded out of the cracks as the GOAT entrance began."
		{
			name = "the goat entrance",
			set = "stadium",
			lighting = "goat",
			duration = 3.5,
			actors = { big = { as = "pessi", at = V(0, 0, 4), face = 180, silhouette = true, hidden = true, scale = 2.4 } },
			actions = {
				{ at = 0, act = "hatch", who = { "big" }, steps = { 0 }, time = 1.6, color = "goat", shake = 0.8 },
				{ at = 0, act = "crack", where = V(0, 0, 4), color = "goat", size = 24, time = 0.02, arms = 13, width = 0.85 },
				{ at = 0.25, act = "rays", where = V(0, 1, 4), color = "goat", size = 46, time = 3.2, count = 26 },
				{ at = 0.25, act = "flash", color = "goat", time = 0.4 },
				{ at = 0.25, act = "shake", amount = 0.9, time = 0.8 },
				{ at = 0.3, act = "crowd", height = 1.8 },
				{ at = 1.7, act = "pillar", where = V(0, 0, 4), color = "goat", height = 120, radius = 6, time = 1.8 },
				{ at = 1.7, act = "shockwave", where = V(0, 0, 4), color = "goat", size = 60, time = 0.9 },
				{ at = 1.7, act = "flash", color = "white", time = 0.3 },
				{ at = 1.9, act = "storm", where = V(0, 0, 10), time = 1.5, every = 0.22, radius = 12, color = "goat" },
				{ at = 1.2, act = "smoke", where = V(0, 0, 3), color = "goat", time = 2.2, size = 8 },
			},
			camera = { move = "keys", keys = {
				{ t = 0, pos = V(0, 2.2, -16), look = V(0, 6, 4), fov = 64 },
				{ t = 1.7, pos = V(0, 2.4, -19), look = V(0, 8, 4) },
				{ t = 3.5, pos = V(0, 2.6, -24), look = V(0, 11, 4), ease = "out" },
			} },
		},
		-- 10 (0:21.8-0:26.4) "Follow for the finale to see who walked out."  Black, then the banner
		{
			name = "who walked out",
			set = "stadium",
			lighting = "goat",
			duration = 4.6,
			actors = { who = { as = "pessi", at = V(0, 0, 8), face = 180, silhouette = true, hidden = true, scale = 1.3 } },
			actions = {
				{ at = 0, act = "smoke", where = V(0, 0, 7), color = "goat", time = 3, size = 7, rate = 34 },
				{ at = 0, act = "rays", where = V(0, 3, 9), color = "goat", size = 40, time = 4.6, count = 18 },
				{ at = 0, act = "hatch", who = { "who" }, steps = { 0 }, time = 4.6, color = "goat", shake = 0 },
				{ at = 0.05, act = "walk", who = "who", to = V(0, 0, 0), time = 2.7 },
				{ at = 0, act = "crowd", height = 1.2 },
			},
			camera = { move = "push", from = V(0, 2, -15), to = V(0, 2.2, -13), look = V(0, 4.2, 0), fov = 60 },
		},
	},
}
