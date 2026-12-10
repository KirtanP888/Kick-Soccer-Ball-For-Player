-- Power Kick series, episode 3: ranked revenge. 27.4 seconds, 10 shots.
-- Times in the comments are seconds in the video; the voice-over is in edits/series_ep3_ranked_revenge.py.
-- videos/PowerKick.luau explains the shot fields, kit/Bits.luau the shots that come from there.
local Bits = require(game:GetService("ReplicatedStorage"):WaitForChild("AdKit"):WaitForChild("Bits"))
local V = Vector3.new
local tag, name = Bits.tag, Bits.name

return {
	title = "Ranked revenge",
	shots = {
		-- 1 (0:00.0-0:03.4) "In this town, pulling a GOAT changes the rules overnight."
		{
			name = "the rules change",
			set = "town",
			lighting = "evening",
			duration = 3.4,
			actors = {
				me = { as = "me", at = V(0, 0, 1), face = 180, anim = "idle", aura = "ice", meter = tag("Rebirth 1", "gold", 0.7) },
				a = { as = "kid1", at = V(-3.2, 0, -2), face = "me" },
				b = { as = "kid2", at = V(3.2, 0, -2), face = "me" },
				c = { as = "clown", at = V(-3.8, 0, 4), face = "me" },
				d = { as = "kid3", at = V(3.8, 0, 4), face = "me" },
			},
			actions = {
				{ at = 0, act = "pillar", where = V(0, 0, 26), color = "goat", height = 160, radius = 6, time = 3.4 },
				{ at = 1.3, act = "anim", who = "a", name = "kneel" },
				{ at = 1.45, act = "anim", who = "b", name = "kneel" },
				{ at = 1.6, act = "anim", who = "c", name = "kneel" },
				{ at = 1.75, act = "anim", who = "d", name = "kneel" },
				{ at = 2.2, act = "anim", who = "me", name = "cheer" },
			},
			camera = { move = "push", from = V(0, 3.4, -17), to = V(0, 3.2, -13.5), look = V(0, 5, 2), fov = 62 },
		},
		-- 2 (0:03.4-0:06.9) "As the cyan smoke cleared, my new GOAT-parody legend"
		{
			name = "the smoke clears",
			set = "stadium",
			lighting = "goat",
			duration = 3.5,
			actors = {
				shape = { as = "pessi", at = V(0, 0, 2), face = 180, silhouette = true, scale = 1.3 },
				goat = { as = "pessi", at = V(0, 0, 2), face = 180, hidden = true, scale = 1.3, meter = name("Pessi", 0.9) },
			},
			actions = {
				{ at = 0, act = "smoke", where = V(0, 0, 0), color = "goat", time = 1, size = 8, start = 45 },
				{ at = 0, act = "rays", where = V(0, 3, 5), color = "goat", size = 36, time = 3.5, count = 18 },
				{ at = 1.75, act = "hide", who = "shape" },
				{ at = 1.75, act = "appear", who = "goat", color = "goat", aura = "ice", anim = "jumpSpin" },
				{ at = 1.75, act = "flash", color = "white", time = 0.35 },
				{ at = 1.75, act = "crowd", height = 1.8 },
				{ at = 2.55, act = "shockwave", where = V(0, 0, 2), color = "goat", size = 34, time = 0.7 },
				{ at = 2.55, act = "shake", amount = 0.7, time = 0.5 },
			},
			camera = { move = "push", from = V(0, 2, -15), to = V(0, 2.4, -11.5), look = V(0, 5.2, 1), fov = 62 },
		},
		-- 3 (0:06.9-0:08.45) "knee-slid onto my squad,"
		{
			name = "the knee slide",
			set = "park",
			duration = 1.55,
			actors = {
				goat = { as = "pessi", at = V(0, 0.4, -16), face = 180, aura = "ice", meter = name("Pessi", 0.7) },
				a = { as = "odegoat", at = V(-4.2, 0.5, -38), face = 180, anim = "cheer" },
				b = { as = "proGreen", at = V(4.2, 0.5, -38), face = 180, anim = "cheer" },
				me = { as = "me", at = V(-5.4, 0.3, -43), face = 160, anim = "cheer" },
			},
			props = { plot = { kind = "plot", at = V(0, 0, -40), color = "goat", width = 16, depth = 14, pads = { V(-4.2, 0, 2), V(4.2, 0, 2), V(0, 0, 0) } } },
			actions = {
				{ at = 0, act = "slide", who = "goat", to = V(0, 0.4, -40), time = 1.2 },
				{ at = 1.2, act = "shockwave", where = V(0, 0.6, -40), color = "goat", size = 22, time = 0.5 },
				{ at = 1.2, act = "shake", amount = 0.4, time = 0.3 },
			},
			camera = { move = "push", from = V(0, 2.2, -53), to = V(0, 2.6, -51), look = V(0, 3.8, -38), fov = 62 },
		},
		-- 4 (0:08.45-0:11.3) "and skyrocketed my cash past the whole server."
		{
			name = "skyrocketing cash",
			set = "park",
			duration = 2.85,
			actors = {
				goat = { as = "pessi", at = V(1.5, 0.5, -38), face = 180, anim = "siu", aura = "ice", scale = 1.3 },
				a = { as = "odegoat", at = V(-4.6, 0.5, -36), face = 180, anim = "cheer" },
				b = { as = "icon1", at = V(5.2, 0.5, -36), face = 180, anim = "cheer" },
				me = { as = "me", at = V(-2, 0.3, -42), face = 180, anim = "cheer" },
			},
			props = { plot = { kind = "plot", at = V(0, 0, -40), color = "goat", width = 16, depth = 14, pads = { V(-4.6, 0, 4), V(5.2, 0, 4), V(1.5, 0, 2) } } },
			actions = {
				{ at = 0, act = "count", from = 1, to = 1000000, time = 1.7, prefix = "+$", suffix = "/s", color = "cash", y = 380, size = 130 },
				{ at = 0, act = "cash", where = V(0, 2, -38), time = 2.85, every = 0.035, spread = 4.2, up = 11, size = 1.15 },
				{ at = 1.7, act = "flash", color = "cash", time = 0.25 },
				{ at = 1.7, act = "shake", amount = 0.5, time = 0.5 },
				{ at = 1.7, act = "burst", where = V(0, 6, -38), color = "gold", count = 80, speed = 30 },
			},
			camera = { move = "push", from = V(0, 2, -55), to = V(0, 2.4, -52), look = V(0, 5.4, -38), fov = 62 },
		},
		-- 5 (0:11.3-0:13.15) "I maxed every upgrade,"
		{
			name = "everything maxed",
			set = "training",
			duration = 1.85,
			actors = { me = { as = "me", at = V(0, 0, 0), face = 180, anim = "charge" } },
			actions = {
				{ at = 0, act = "upgrades", time = 1.85, y = 400, rows = { { "POWER", "LV 12", "MAX", 0.5 }, { "LUCK", "LV 8", "MAX", 0.8 }, { "BALL SPEED", "LV 9", "MAX", 1.1 } } },
				{ at = 0.5, act = "aura", who = "me", kind = "gold" },
				{ at = 0.5, act = "shockwave", where = V(0, 0, 0), color = "gold", size = 14, time = 0.4 },
				{ at = 0.8, act = "shockwave", where = V(0, 0, 0), color = "green", size = 18, time = 0.4 },
				{ at = 1.1, act = "shockwave", where = V(0, 0, 0), color = "goat", size = 24, time = 0.5 },
				{ at = 1.1, act = "shake", amount = 0.5, time = 0.4 },
			},
			camera = { move = "push", from = V(0, 2, -13), to = V(0, 2.2, -11.5), look = V(0, 6, 0), fov = 62 },
		},
		-- 6 (0:13.15-0:14.75) "earned The GOAT title over my head,"
		{
			name = "the goat title",
			set = "stadium",
			lighting = "evening",
			duration = 1.6,
			actors = { me = { as = "me", at = V(0, 0, 0), face = 180, meter = tag("Rebirth 1", "gold", 0.8) } },
			actions = {
				{ at = 0, act = "crowd", height = 1.4 },
				{ at = 0.3, act = "meter", who = "me", text = "The GOAT", color = "goat", size = 1.2, pop = 0.8 },
				{ at = 0.3, act = "aura", who = "me", kind = "ice" },
				{ at = 0.3, act = "pillar", where = V(0, 0, 1), color = "goat", height = 60, radius = 3.4, time = 1.2 },
				{ at = 0.35, act = "anim", who = "me", name = "cheer" },
				{ at = 0.3, act = "shake", amount = 0.4, time = 0.4 },
			},
			camera = { move = "push", from = V(0, 2, -12), to = V(0, 2.4, -10.4), look = V(0, 4.8, 0), fov = 60 },
		},
		-- 7 (0:14.75-0:17.65) "and accepted my VIP rival's ranked challenge."
		{
			name = "the ranked challenge",
			set = "stadium",
			lighting = "evening",
			duration = 2.9,
			actors = {
				me = { as = "me", at = V(-2, 0, 0), face = "rival", anim = "charge", meter = tag("The GOAT", "goat", 0.62) },
				goat = { as = "pessi", at = V(-3.4, 0, 4), face = 160, anim = "flex", scale = 1.2, aura = "ice" },
				rival = { as = "rival", at = V(2, 0, 0), face = "me", anim = "point", meter = tag("VIP", "gold", 0.62) },
				ode = { as = "odegoat", at = V(3.4, 0, 4), face = 200, anim = "flex", scale = 1.2 },
			},
			actions = {
				{ at = 0, act = "crowd", height = 1.3 },
				{ at = 0.4, act = "say", text = "RANKED", color = "gold", time = 2.5, y = 360, size = 180 },
				{ at = 1.3, act = "strike", where = V(0, 0, 9), color = "goat" },
				{ at = 1.3, act = "shake", amount = 0.5, time = 0.5 },
			},
			camera = { move = "push", from = V(0, 2.4, -15.5), to = V(0, 2.8, -11.5), look = V(0, 4.8, 1), fov = 60 },
		},
		-- 8 (0:17.65-0:19.7) "He scored with Odegoat,"
		{
			name = "odegoat scores",
			set = "stadium",
			lighting = "evening",
			duration = 2.05,
			actors = {
				ode = { as = "odegoat", at = V(0, 0, -2.3), face = 0, meter = name("Odegoat") },
				rival = { as = "rival", at = V(-3.6, 0, -2), face = 0, anim = "idle" },
			},
			props = { ball = { at = V(0, 0, 0) }, goal = { kind = "goal", at = V(0, 0, 18), width = 18, height = 8 } },
			actions = {
				{ at = 0.25, act = "kick", who = "ode", power = 1.3, to = V(5, 4, 20), height = 3, time = 0.55, trail = "red", trailWidth = 2, shake = 0.4 },
				{ at = 1.05, act = "say", text = "1 - 0", color = "white", time = 1, y = 230, size = 200 },
				{ at = 1.05, act = "crowd", height = 1.5 },
				{ at = 1.05, act = "anim", who = "rival", name = "cheer" },
				{ at = 1.05, act = "anim", who = "ode", name = "cheer" },
			},
			camera = { move = "push", from = V(2, 3.4, -13), to = V(1.4, 3.6, -11.6), look = V(0, 5, 6), fov = 64 },
		},
		-- 9 (0:19.7-0:22.5) "then my GOAT shattered the leaderboard at number one."
		{
			name = "number one",
			set = "stadium",
			lighting = "goat",
			duration = 2.8,
			actors = {
				goat = { as = "pessi", at = V(0, 0, -2.4), face = 0, scale = 1.3, aura = "ice", meter = name("Pessi", 0.8) },
				me = { as = "me", at = V(-3.4, 0, -13), face = 180, anim = "cheer", hidden = true },
			},
			props = { ball = { at = V(0, 0, 0), size = 2.4, color = "goat" } },
			actions = {
				{ at = 0.2, act = "kick", who = "goat", power = 1.7, rocket = V(0, 0.5, 1), speed = 80, accel = 320, trail = "lightning", trailWidth = 3.4, trailLife = 0.8, color = "goat", shockwave = true, shake = 1, flash = "goat" },
				{ at = 0.6, act = "crowd", height = 2 },
				{ at = 1, act = "board", time = 1.8, y = 440, moveAt = 0.35, rows = { { "VIP Rival", "9.2M" }, { "xX_Kicker", "7.8M" }, { "Goalden", "6.1M" }, { "YOU", "99.9M", 874 } } },
				{ at = 1.85, act = "shards", where = V(0, 7, 4), color = { "goat", "gold", "white" }, count = 44, size = 0.9, up = 14, speed = 22 },
				{ at = 1.85, act = "shake", amount = 0.9, time = 0.5 },
				{ at = 1.85, act = "flash", color = "white", time = 0.25 },
				{ at = 1.1, act = "anim", who = "goat", name = "siu" },
				{ at = 1.05, act = "face", who = "goat", to = V(0, 0, -20) },
			},
			camera = { move = "cuts", cuts = {
				{ t = 0, pos = V(3, 2.4, 8.5), to = V(2.6, 2.4, 9.5), look = V(0, 4.4, -2), fov = 60 },
				{ t = 0.42, pos = V(2.4, 3, -14), to = V(2, 3.2, -15), look = V(0, 8, 6), fov = 66 },
				{ t = 1, pos = V(0, 3, -21), to = V(0, 3, -19), look = V(0, 7.6, -2), fov = 62 },
			} },
		},
		-- 10 (0:22.5-0:27.4) "Jump into Power Kick right now, and test your shot bar."  + banner
		{
			name = "test your shot bar",
			set = "stadium",
			duration = 4.9,
			actors = {
				me = { as = "me", at = V(0, 0, -2), face = 180, anim = "cheer", meter = tag("The GOAT", "goat", 0.6) },
				goat = { as = "pessi", at = V(-3.1, 0, 1), face = 180, anim = "cheer" },
				mb = { as = "mbayype", at = V(3.1, 0, 1), face = 180, anim = "dance" },
				ode = { as = "odegoat", at = V(-5.2, 0, 5), face = 180, anim = "cheer" },
				pen = { as = "penaldo", at = V(5.2, 0, 5), face = 180, anim = "cheer" },
				ic = { as = "icon1", at = V(0, 0, 5.5), face = 180, anim = "cheer" },
			},
			actions = {
				{ at = 0, act = "crowd", height = 1.6 },
				{ at = 0, act = "cash", where = V(0, 1, 3), time = 4.9, every = 0.09, spread = 4.5, up = 9 },
				{ at = 1.9, act = "bar", time = 3, stop = 1.35, value = 0.95, result = "PERFECT!", speed = 1.5, y = 690 },
				{ at = 3.25, act = "burst", where = V(0, 5, -1), color = "green", count = 80, speed = 28 },
				{ at = 3.25, act = "flash", color = "green", time = 0.2 },
			},
			camera = { move = "push", from = V(0, 3, -19), to = V(0, 3, -15.5), look = V(0, 6, 0), fov = 62 },
		},
	},
}
