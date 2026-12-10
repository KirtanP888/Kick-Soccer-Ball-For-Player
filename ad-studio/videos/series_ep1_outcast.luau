-- Power Kick series, episode 1: the outcast. 28.2 seconds, 10 shots.
-- Times in the comments are seconds in the video; the voice-over is in edits/series_ep1_outcast.py.
-- videos/PowerKick.luau explains the shot fields, kit/Bits.luau the shots that come from there.
local Bits = require(game:GetService("ReplicatedStorage"):WaitForChild("AdKit"):WaitForChild("Bits"))
local V = Vector3.new
local tag, name = Bits.tag, Bits.name

return {
	title = "The outcast",
	shots = {
		-- 1 (0:00.0-0:03.8) "In this town, the rebirth title over your head decides who you can talk to."
		{
			name = "nobody talks to me",
			set = "town",
			duration = 3.8,
			actors = {
				a = { as = "kid1", at = V(-2.6, 0, 3), face = "b", meter = tag("Legend", "gold", 0.7) },
				b = { as = "kid2", at = V(2.6, 0, 3), face = "a", meter = tag("Legend", "gold", 0.7) },
				me = { as = "me", at = V(0, 0, -9), face = 0, anim = "wave", meter = tag("Rookie", "steel", 0.65) },
			},
			actions = {
				{ at = 0, act = "walk", who = "me", to = V(0, 0, -3), time = 1.7, after = "wave" },
				{ at = 2.1, act = "walk", who = "a", to = V(-8, 0, 11), time = 2.6 },
				{ at = 2.2, act = "walk", who = "b", to = V(8, 0, 11), time = 2.6 },
				{ at = 2.6, act = "anim", who = "me", name = "sad" },
			},
			camera = { move = "push", from = V(1.6, 4.4, -20), to = V(0.6, 4, -13.5), look = V(0, 5, 1), fov = 60, ease = "out" },
		},
		-- 2 (0:03.8-0:05.95) "Everyone has Legend or The GOAT,"
		{
			name = "legend or the goat",
			set = "town",
			duration = 2.15,
			actors = {
				a = { as = "kid1", at = V(-2.6, 0, 0), face = 180, anim = "cheer", meter = tag("Legend", "gold", 0.8) },
				b = { as = "kid3", at = V(2.6, 0, 0), face = 180, anim = "cheer", meter = tag("The GOAT", "goat", 0.8), aura = "ice" },
				i1 = { as = "icon1", at = V(-4.6, 0, 5), face = 180, anim = "flex" },
				i2 = { as = "icon2", at = V(4.6, 0, 5), face = 180, anim = "flex" },
			},
			actions = {
				{ at = 0.35, act = "burst", where = V(-2.6, 6, 0), color = "gold", count = 16, speed = 16 },
				{ at = 1.2, act = "burst", where = V(2.6, 6, 0), color = "goat", count = 24, speed = 18 },
			},
			camera = { move = "cuts", cuts = {
				{ t = 0, pos = V(-1.4, 2.2, -11), to = V(-1.8, 2.4, -9.6), look = V(-2, 4.6, 0), fov = 58 },
				{ t = 1.15, pos = V(1.4, 2.2, -11), to = V(1.8, 2.4, -9.6), look = V(2, 4.6, 0), fov = 58 },
			} },
		},
		-- 3 (0:05.95-0:07.75) "while mine still says Rookie."
		{
			name = "rookie",
			set = "town",
			duration = 1.8,
			actors = { me = { as = "me", at = V(0, 0, 0), face = 180, anim = "sad", meter = tag("Rookie", "steel", 1.05) } },
			actions = { { at = 0.9, act = "meterShake", who = "me", amount = 0.35, time = 0.5 } },
			camera = { move = "push", from = V(0, 3.4, -12), to = V(0, 4, -8.6), look = V(0, 4.5, 0), fov = 56 },
		},
		-- 4 (0:07.75-0:10.4) "My VIP rival pulled Odegoat in the Mythic zone"
		{
			name = "the rival pulls odegoat",
			set = "stadium",
			lighting = "evening",
			duration = 2.65,
			actors = {
				rival = { as = "rival", at = V(-3, 0, 1), face = 180, anim = "point", meter = tag("VIP", "gold", 0.75) },
				s1 = { as = "odegoat", at = V(1.2, 0, 4), face = 180, hidden = true, silhouette = true, scale = 0.7 },
				s2 = { as = "odegoat", at = V(1.2, 0, 4), face = 180, hidden = true, silhouette = true, scale = 1.3 },
				ode = { as = "odegoat", at = V(1.2, 0, 4), face = 180, hidden = true, meter = name("Odegoat") },
			},
			actions = {
				{ at = 0, act = "crowd", height = 1.2 },
				{ at = 0, act = "hatch", who = { "s1", "s2" }, steps = { 0, 0.5 }, time = 1.1, color = "mythic", shake = 0.5 },
				{ at = 0.5, act = "crack", where = V(1.2, 0, 4), color = "mythic", size = 11, time = 0.4 },
				{ at = 1.15, act = "hide", who = "s2" },
				{ at = 1.15, act = "flash", color = "white", time = 0.25 },
				{ at = 1.15, act = "appear", who = "ode", color = "mythic", aura = "mythic" },
				{ at = 1.2, act = "slide", who = "ode", to = V(1.4, 0, -4), time = 0.75 },
				{ at = 1.25, act = "anim", who = "rival", name = "cheer" },
				{ at = 1.6, act = "cash", who = "ode", time = 1, every = 0.12 },
			},
			camera = { move = "push", from = V(0, 2.6, -17), to = V(0, 2.6, -15), look = V(0, 4.4, 0), fov = 62 },
		},
		-- 5 (0:10.4-0:12.5) "and laughed right in my face."
		{
			name = "right in my face",
			set = "stadium",
			lighting = "evening",
			duration = 2.1,
			actors = {
				rival = { as = "rival", at = V(1.7, 0, 0), face = "me", anim = "laughPoint", meter = tag("VIP", "gold", 0.6) },
				me = { as = "me", at = V(-1.9, 0, 0), face = "rival", anim = "sad", meter = tag("Rookie", "steel", 0.6) },
				ode = { as = "odegoat", at = V(4.6, 0, 3.4), face = "me", anim = "laughPoint" },
			},
			actions = { { at = 0, act = "crowd", height = 0.8 } },
			camera = { move = "push", from = V(0.4, 3.4, -12.5), to = V(0, 3.6, -9.8), look = V(0, 4.2, 0), fov = 58 },
		},
		-- 6 (0:12.5-0:13.95) "While he flexed in the lobby,"
		{
			name = "flexing in the lobby",
			set = "town",
			lighting = "party",
			duration = 1.45,
			actors = {
				rival = { as = "rival", at = V(0, 0, 0), face = 180, anim = "dance", meter = tag("VIP", "gold", 0.8) },
				ode = { as = "odegoat", at = V(-3.2, 0, 2.4), face = 180, anim = "flex" },
				m = { as = "mythic", at = V(3.2, 0, 2.4), face = 180, anim = "cheer" },
			},
			props = { party = { kind = "party", at = V(0, 0, 0) } },
			actions = { { at = 0, act = "cash", where = V(0, 8, 0), time = 1.4, every = 0.04, spread = 3.4, up = -7 } },
			camera = { move = "push", from = V(-0.8, 2.2, -14.5), to = V(0.5, 2.4, -12.5), look = V(0, 4.4, 0), fov = 60, roll = 4 },
		},
		-- 7 (0:13.95-0:17.1) "I spent all night grinding penalties on the Training Ground, working"
		Bits.grind({ duration = 3.15, meter = tag("Rookie", "steel", 0.7) }),
		-- 8 (0:17.1-0:19.1) huss huss huss, huss huss huss
		Bits.huss({ duration = 2 }),
		-- 9 (0:19.1-0:21.45) "By morning, I bought my first rebirth"
		{
			name = "the first rebirth",
			set = "park",
			lighting = "sunrise",
			duration = 2.35,
			actors = { me = { as = "me", at = V(0, 0, -20), face = 180, meter = tag("Rookie", "steel", 0.85) } },
			actions = {
				{ at = 0.95, act = "pillar", where = V(0, 0, -20), color = "gold", height = 60, radius = 4, time = 1.3 },
				{ at = 0.95, act = "flash", color = "white", time = 0.35 },
				{ at = 0.95, act = "shake", amount = 0.6, time = 0.6 },
				{ at = 0.95, act = "shockwave", where = V(0, 0, -20), color = "gold", size = 24, time = 0.6 },
				{ at = 1, act = "meter", who = "me", text = "Rebirth 1", color = "gold", size = 1.05, pop = 0.7 },
				{ at = 1, act = "aura", who = "me", kind = "whitegold" },
				{ at = 1, act = "anim", who = "me", name = "cheer" },
			},
			camera = { move = "push", from = V(0, 2.4, -33), to = V(0, 2.8, -30.5), look = V(0, 4.8, -20), fov = 60 },
		},
		-- 10 (0:21.45-0:28.2) "and unlocked a glitched golden ball. Follow for part two to see what it does."  Black, banner
		{
			name = "the glitched golden ball",
			set = "stadium",
			lighting = "evening",
			duration = 6.75,
			actors = { me = { as = "me", at = V(-1.6, 0, -7.5), face = "ball", meter = tag("Rebirth 1", "gold", 0.55) } },
			props = { ball = { look = "glitched", size = 2.6, at = V(0, 9, 0) } },
			actions = {
				{ at = 0, act = "rays", where = V(0, 7, 0.5), color = "gold", size = 18, time = 2, count = 14 },
				{ at = 0.1, act = "fly", to = V(0, 0, 0), time = 1.1, ease = "in" },
				{ at = 1.2, act = "shockwave", where = V(0, 0, 0), color = "gold", size = 20, time = 0.6 },
				{ at = 1.2, act = "shake", amount = 0.5, time = 0.4 },
				{ at = 1.2, act = "crack", where = V(0, 0, 0), color = "gold", size = 8, time = 0.4 },
				{ at = 1.25, act = "glitch", time = 0.35 },
				{ at = 2.3, act = "walk", who = "me", to = V(0, 0, -3), time = 1.4, after = "charge" },
				{ at = 2.8, act = "glitch", time = 0.3, count = 8 },
				{ at = 4.05, act = "glitch", time = 0.65 },
				{ at = 4.35, act = "kick", who = "me", ball = false, power = 1.5 },
			},
			camera = { move = "cuts", cuts = {
				{ t = 0, pos = V(1.6, 3.4, -20), to = V(1.4, 3.4, -18), look = V(0, 5, 0), fov = 60 },
				{ t = 2.3, pos = V(-2.2, 1.4, 6.6), to = V(-1.4, 1.8, 5.4), look = V(0, 2.7, -3), fov = 60 },
			} },
		},
	},
}
