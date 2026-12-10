-- Power Kick short 2: the trade mistake. 30.6 seconds, 12 shots.
-- Times in the comments are seconds in the video; the voice-over is in edits/short2_trade_mistake.py.
-- videos/PowerKick.luau explains the shot fields, kit/Bits.luau the shots that come from there.
local Bits = require(game:GetService("ReplicatedStorage"):WaitForChild("AdKit"):WaitForChild("Bits"))
local V = Vector3.new
local tag = Bits.tag

return {
	title = "The trade mistake",
	shots = {
		-- 1 (0:00.0-0:03.0) "In this town, one bad trade ruins your whole life."
		{
			name = "one bad trade",
			set = "town",
			duration = 3,
			actors = {
				me = { as = "me", at = V(-2.2, 0, 0), face = 180 },
				clown = { as = "clown", at = V(2.2, 0, 0), face = 180 },
			},
			actions = {
				{ at = 0, act = "trade", time = 3, accept = 1.2, give = { name = "EPIC", rate = "+$9,000/s", color = "purple" }, get = { name = "COMMON", rate = "+$1/s", color = "steel" } },
				{ at = 1.25, act = "flash", color = "red", time = 0.4 },
				{ at = 1.25, act = "shake", amount = 0.6, time = 0.5 },
				{ at = 1.3, act = "anim", who = "me", name = "sad" },
				{ at = 1.3, act = "anim", who = "clown", name = "laughPoint" },
				{ at = 1.3, act = "face", who = "clown", to = "me" },
				{ at = 1.8, act = "lighting", preset = "doom" },
			},
			camera = { move = "push", from = V(0, 4.6, -16), to = V(-0.6, 4.6, -12.5), look = V(0, 5.6, 0), fov = 60 },
		},
		-- 2 (0:03.0-0:06.1) "Everyone is trading Icons for huge cash multipliers,"
		{
			name = "icons and multipliers",
			set = "town",
			duration = 3.1,
			actors = {
				k1 = { as = "kid1", at = V(-3.9, 0, -2), face = 180, anim = "cheer" },
				k2 = { as = "kid2", at = V(3.9, 0, -2), face = 180, anim = "cheer" },
				i1 = { as = "icon1", at = V(-1.7, 0, 2), face = 180, anim = "flex", aura = "gold", meter = tag("ICON", "gold", 0.7) },
				i2 = { as = "icon2", at = V(1.7, 0, 2), face = 180, anim = "cheer", aura = "gold", meter = tag("ICON", "gold", 0.7) },
			},
			actions = {
				{ at = 0, act = "cash", where = V(-3, 2, 0), time = 3, every = 0.1, spread = 2 },
				{ at = 0, act = "cash", where = V(3, 2, 0), time = 3, every = 0.1, spread = 2 },
				{ at = 1.2, act = "meter", who = "i1", text = "x100", color = "cash", size = 0.95 },
				{ at = 1.6, act = "meter", who = "i2", text = "x500", color = "cash", size = 0.95 },
				{ at = 1.2, act = "burst", where = V(-1.7, 5, 2), color = "gold", count = 40, speed = 18 },
				{ at = 1.6, act = "burst", where = V(1.7, 5, 2), color = "gold", count = 40, speed = 18 },
			},
			camera = { move = "push", from = V(0.8, 2.6, -17), to = V(-0.4, 3.2, -14), look = V(0, 4.8, 0), fov = 60 },
		},
		-- 3 (0:06.1-0:09.0) "while I misclicked and traded my best epic for a common"
		{
			name = "the misclick",
			set = "town",
			duration = 2.9,
			actors = {
				me = { as = "me", at = V(-2.4, 0, 0), face = 180, anim = "idle" },
				epic = { as = "proPurple", at = V(1.6, 0, 1.5), face = 180, anim = "cheer", meter = tag("EPIC", "purple", 0.8) },
				noob = { as = "noob", at = V(1.6, 0, 1.5), face = 180, anim = "sad", hidden = true, meter = tag("COMMON", "steel", 0.8) },
			},
			actions = {
				{ at = 0, act = "aura", who = "epic", kind = "purple" },
				{ at = 0.45, act = "say", text = "OOPS!", color = "red", time = 1, y = 420, size = 170 },
				{ at = 0.45, act = "flash", color = "red", time = 0.25 },
				{ at = 0.5, act = "anim", who = "me", name = "charge" },
				{ at = 1.1, act = "walk", who = "epic", to = V(9, 0, 2), time = 1.1 },
				{ at = 1.2, act = "face", who = "me", to = "epic" },
				{ at = 2.05, act = "appear", who = "noob", fx = "poof", color = "grey", anim = "sad" },
				{ at = 2.2, act = "anim", who = "me", name = "sad" },
			},
			camera = { move = "push", from = V(0, 3, -13.5), to = V(0, 3.2, -11), look = V(0, 4.2, 0.5), fov = 60 },
		},
		-- 4 (0:09.0-0:10.9) "who earns two coins an hour."
		{
			name = "two coins an hour",
			set = "town",
			duration = 1.9,
			actors = {
				noob = { as = "noob", at = V(0.9, 0, 0), face = 180, anim = "sad", meter = tag("+2 / hour", "steel", 0.8) },
				me = { as = "me", at = V(-1.9, 0, 1), face = "noob", anim = "sad" },
			},
			actions = {
				{ at = 0.4, act = "cash", who = "noob", time = 0.05, every = 1, size = 0.6, up = 2.5, spread = 0.2 },
				{ at = 1.1, act = "cash", who = "noob", time = 0.05, every = 1, size = 0.6, up = 2.5, spread = 0.2 },
			},
			camera = { move = "push", from = V(0.4, 3.6, -10), to = V(0.3, 3.8, -8.6), look = V(0.1, 4.2, 0), fov = 58 },
		},
		-- 5 (0:10.9-0:13.1) "My little brother, with The GOAT title over his head,"
		{
			name = "the little brother",
			set = "town",
			duration = 2.2,
			actors = {
				bro = { as = "bro", at = V(0, 0, 0), face = 180, anim = "cheer", meter = tag("The GOAT", "goat", 1.05) },
				b1 = { as = "icon1", at = V(-3.3, 0, 3), face = 180, anim = "flex" },
				b2 = { as = "icon2", at = V(3.3, 0, 3), face = 180, anim = "flex" },
			},
			actions = {
				{ at = 0, act = "aura", who = "bro", kind = "ice" },
				{ at = 0, act = "cash", where = V(0, 1, 3), time = 2.2, every = 0.1, spread = 3 },
				{ at = 0.9, act = "meter", who = "bro", text = "The GOAT", color = "goat", size = 1.2 },
			},
			camera = { move = "push", from = V(0, 1.4, -12), to = V(0, 1.6, -9), look = V(0, 3.8, 0), fov = 62 },
		},
		-- 6 (0:13.1-0:15.7) "charges me rent just to stand near him."
		{
			name = "rent",
			set = "town",
			duration = 2.6,
			actors = {
				bro = { as = "bro", at = V(1.9, 0, 0), face = "me", anim = "point", aura = "ice", meter = tag("The GOAT", "goat", 0.75) },
				me = { as = "me", at = V(-2, 0, 0), face = "bro", anim = "sad" },
				noob = { as = "noob", at = V(-4, 0, 2.5), face = "bro", anim = "sad" },
			},
			actions = {
				{ at = 0.25, act = "count", from = 100, to = 0, time = 1.5, prefix = "$", color = "red", y = 400, size = 150 },
				{ at = 0.25, act = "cash", who = "me", time = 1.5, every = 0.12 },
				{ at = 1.3, act = "anim", who = "bro", name = "laughPoint" },
			},
			camera = { move = "push", from = V(0, 3.2, -13.5), to = V(0, 3.2, -11.5), look = V(0, 4.2, 0), fov = 60 },
		},
		-- 7 (0:15.7-0:17.75) "Tomorrow is the cash tournament."
		{
			name = "the cash tournament",
			set = "stadium",
			lighting = "dusk",
			duration = 2.05,
			actors = {
				a = { as = "kid1", at = V(-4.2, 0, 2), face = 180, anim = "cheer" },
				b = { as = "rival", at = V(4.2, 0, 2), face = 180, anim = "cheer" },
				c = { as = "icon1", at = V(0, 0, 4), face = 180, anim = "cheer", scale = 1.4, aura = "gold" },
			},
			actions = {
				{ at = 0, act = "crowd", height = 1.4 },
				{ at = 0, act = "say", text = "$ TOURNAMENT $", color = "cash", time = 2.05, y = 380, size = 110 },
				{ at = 0, act = "cash", where = V(0, 9, 2), time = 2, every = 0.04, spread = 5, up = -8, size = 1.2 },
				{ at = 0.6, act = "storm", where = V(0, 0, 14), time = 1, every = 0.3, radius = 8, color = "gold" },
			},
			camera = { move = "push", from = V(0, 2, -19), to = V(0, 2.6, -15), look = V(0, 6, 4), fov = 62 },
		},
		-- 8 (0:17.75-0:19.7) "So I ground free kicks all night, working."
		Bits.grind({ duration = 1.95, dummies = true }),
		-- 9 (0:19.7-0:21.7) huss huss huss, huss huss huss
		Bits.huss({ duration = 2, dummies = true, mirror = true }),
		-- 10 (0:21.7-0:23.8) "I popped a Luck Potion,"
		{
			name = "the Luck Potion",
			set = "training",
			duration = 2.1,
			actors = { me = { as = "me", at = V(0, 0, 0), face = 180, anim = "offer" } },
			props = { potion = { kind = "potion", at = V(0, 3.2, -2.2), size = 0.62 } },
			actions = {
				{ at = 0.9, act = "burst", where = V(0, 3.4, -2.2), color = "green", count = 90, speed = 26, size = 1.3 },
				{ at = 0.9, act = "explode", ball = "potion", color = "green" },
				{ at = 0.9, act = "flash", color = "green", time = 0.3 },
				{ at = 0.95, act = "aura", who = "me", kind = "green" },
				{ at = 0.95, act = "anim", who = "me", name = "charge" },
				{ at = 0.95, act = "say", text = "LUCK x2", color = "green", time = 1.15, y = 420, size = 170 },
				{ at = 0.95, act = "shake", amount = 0.4, time = 0.5 },
			},
			camera = { move = "push", from = V(0, 3, -11.5), to = V(0, 3.2, -9), look = V(0, 3.8, 0), fov = 58 },
		},
		-- 11 (0:23.8-0:24.9) "hit the green bar,"
		Bits.kick({ name = "green", set = "park", at = V(0, 0, 4), duration = 1.1, stop = 0.65, value = 0.95, result = "PERFECT!", aura = "green", trail = "green" }),
		-- 12 (0:24.9-0:30.6) "and cracked a cyan silhouette. Follow to see who I pulled."  Black, then the banner
		Bits.hatch({ duration = 5.7, steps = { 0, 0.45, 0.95 }, crack = 0.95, burst = 3.6, as = "icon1" }),
	},
}
