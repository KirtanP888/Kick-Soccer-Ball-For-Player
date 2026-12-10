-- Power Kick short 1: steak or dirt. 29.6 seconds, 13 shots.
-- Times in the comments are seconds in the video; the voice-over is in edits/short1_sunday_park.py.
-- videos/PowerKick.luau explains the shot fields, kit/Bits.luau the shots that come from there.
local Bits = require(game:GetService("ReplicatedStorage"):WaitForChild("AdKit"):WaitForChild("Bits"))
local V = Vector3.new
local tag, name = Bits.tag, Bits.name

return {
	title = "Steak or dirt",
	shots = {
		-- 1 (0:00.0-0:03.7) "In this town, your kick zone decides if you eat steak or dirt."
		{
			name = "steak or dirt",
			set = "town",
			duration = 3.7,
			actors = {
				kid = { as = "kid1", at = V(-2.3, 0, 0), face = 180, anim = "offer", meter = tag("GOAT Zone", "goat", 0.56) },
				me = { as = "me", at = V(2.3, 0, 0), face = 180, anim = "offer", meter = tag("Sunday Park", "steel", 0.56) },
			},
			props = {
				steak = { kind = "food", look = "steak", by = "kid" },
				dirt = { kind = "food", look = "dirt", by = "me" },
			},
			actions = {
				{ at = 0, act = "aura", who = "kid", kind = "ice" },
				{ at = 2.5, act = "anim", who = "me", name = "offer" },
			},
			camera = {
				move = "cuts",
				cuts = {
					{ t = 0, pos = V(0, 4, -18), to = V(0, 4, -15.5), look = V(0, 4, 0), fov = 58 },
					{ t = 1.95, pos = V(-2.2, 5.4, -8), to = V(-2.4, 5, -7), look = V(-2.3, 3.5, 0), fov = 56 },
					{ t = 2.65, pos = V(2.2, 5.4, -8), to = V(2.4, 5, -7), look = V(2.3, 3.5, 0), fov = 56 },
				},
			},
		},
		-- 2 (0:03.7-0:05.0) "Everyone nails the green bar"
		Bits.kick({ name = "everyone nails it", as = "kid2", lighting = "day", duration = 1.3, stop = 0.85, value = 0.93, result = "PERFECT!" }),
		-- 3 (0:05.0-0:06.0) "and pulls mythics,"
		{
			name = "mythics",
			set = "town",
			duration = 1,
			actors = {
				k1 = { as = "kid1", at = V(-3.6, 0, -1), face = 180, anim = "cheer" },
				k2 = { as = "kid2", at = V(0, 0, -2), face = 180, anim = "cheer" },
				k3 = { as = "kid3", at = V(3.6, 0, -1), face = 180, anim = "cheer" },
				m1 = { as = "mythic", at = V(-2, 0, 3), face = 180, anim = "flex", aura = "mythic", meter = tag("MYTHIC", "mythic", 0.7) },
				m2 = { as = "mythic", at = V(2, 0, 3), face = 180, anim = "cheer", aura = "mythic", meter = tag("MYTHIC", "mythic", 0.7) },
			},
			actions = {
				{ at = 0, act = "pillar", where = V(0, 0, 4), color = "mythic", height = 40, radius = 4, time = 0.9 },
				{ at = 0.02, act = "burst", where = V(0, 4, 2), color = "mythic", count = 60, speed = 24 },
			},
			camera = { move = "push", from = V(0, 3, -16), to = V(0, 3.4, -14), look = V(0, 4.6, 1), fov = 62 },
		},
		-- 4 (0:06.0-0:07.2) "while I miss every time"
		Bits.kick({ name = "I miss", set = "park", at = V(0, 0, 4), duration = 1.2, stop = 0.65, value = 0.42, result = "MISS!", weak = true }),
		-- 5 (0:07.2-0:08.9) "and pull commons in Sunday Park."
		{
			name = "commons",
			set = "park",
			duration = 1.7,
			actors = {
				me = { as = "me", at = V(-2, 0, 2), face = 180, anim = "sad" },
				noob = { as = "noob", at = V(2, 0, 3), face = 180, anim = "sad", hidden = true, meter = tag("COMMON", "steel", 0.75) },
			},
			actions = {
				{ at = 0.15, act = "appear", who = "noob", fx = "poof", color = "grey", anim = "sad" },
				{ at = 0.6, act = "zone", text = "Sunday Park", color = "steel" },
			},
			camera = { move = "push", from = V(0, 3, -12), to = V(0, 3.2, -10), look = V(0, 4, 2.5), fov = 60 },
		},
		-- 6 (0:08.9-0:12.6) "Even the class clown flexes Odegoat while I earn $5 a minute."
		{
			name = "the class clown",
			set = "town",
			duration = 3.7,
			actors = {
				clown = { as = "clown", at = V(-2, 0, -1), face = 180, anim = "dance" },
				ode = { as = "odegoat", at = V(1.9, 0, 0), face = 180, anim = "flex", aura = "red", meter = name("Odegoat") },
				me = { as = "me", at = V(-1.8, 0, 60), face = 180, anim = "sad", meter = tag("$5 / min", "steel", 0.8) },
				noob = { as = "noob", at = V(1.8, 0, 61), face = 180, anim = "sad" },
			},
			actions = {
				{ at = 0, act = "cash", who = "ode", time = 2, every = 0.09, spread = 1.6 },
				{ at = 0.9, act = "anim", who = "ode", name = "siu" },
				{ at = 2.7, act = "cash", who = "noob", time = 0.1, every = 1, size = 0.7, up = 3 },
			},
			camera = {
				move = "cuts",
				cuts = {
					{ t = 0, pos = V(0.4, 2.6, -13.5), to = V(0, 3, -11), look = V(0, 4.4, 0), fov = 60 },
					{ t = 2.05, pos = V(0, 3.4, 48.5), to = V(0, 3.4, 50), look = V(0, 3.9, 60), fov = 60 },
				},
			},
		},
		-- 7 (0:12.6-0:15.7) "Today is the ranked draft, and everyone is laughing."
		{
			name = "the ranked draft",
			set = "stadium",
			lighting = "evening",
			duration = 3.1,
			actors = {
				me = { as = "me", at = V(0, 0, -3), face = 180, anim = "sad", meter = tag("$5 / min", "steel", 0.7) },
				k1 = { as = "kid1", at = V(-3.9, 0, 1), face = "me", anim = "cheer" },
				k2 = { as = "kid3", at = V(3.9, 0, 1), face = "me", anim = "cheer" },
				clown = { as = "clown", at = V(-2.1, 0, 4.5), face = "me", anim = "cheer" },
				ode = { as = "odegoat", at = V(2.1, 0, 5.5), face = 180, anim = "flex", scale = 1.25 },
				r = { as = "rival", at = V(-5.6, 0, 6), face = "me", anim = "cheer" },
			},
			actions = {
				{ at = 0, act = "crowd", height = 1 },
				{ at = 0, act = "say", text = "RANKED DRAFT", color = "gold", time = 1.5, y = 380, size = 120 },
				{ at = 1.5, act = "anim", who = "k1", name = "laughPoint" },
				{ at = 1.6, act = "anim", who = "k2", name = "laughPoint" },
				{ at = 1.5, act = "anim", who = "clown", name = "laughPoint" },
				{ at = 1.7, act = "anim", who = "r", name = "laughPoint" },
				{ at = 1.6, act = "anim", who = "ode", name = "laughPoint" },
			},
			camera = {
				move = "keys",
				keys = {
					{ t = 0, pos = V(0, 4.5, -20), look = V(0, 5, 2), fov = 62 },
					{ t = 1.5, pos = V(0, 3.8, -16.5) },
					{ t = 3.1, pos = V(0, 3, -12), look = V(0, 4, 0), ease = "out" },
				},
			},
		},
		-- 8 (0:15.7-0:18.85) "So I spent all night grinding penalties, working."
		Bits.grind({ duration = 3.15 }),
		-- 9 (0:18.85-0:20.9) huss huss huss, huss huss huss
		Bits.huss({ duration = 2.05 }),
		-- 10 (0:20.9-0:22.2) "I upgraded power,"
		{
			name = "power upgraded",
			set = "training",
			duration = 1.3,
			actors = { me = { as = "me", at = V(0, 0, 0), face = 180, anim = "charge" } },
			actions = {
				{ at = 0, act = "upgrades", time = 1.3, y = 360, rows = { { "POWER", "LV 3", "LV 99", 0.5 } } },
				{ at = 0.5, act = "aura", who = "me", kind = "whitegold" },
				{ at = 0.5, act = "shockwave", where = V(0, 0, 0), color = "gold", size = 18, time = 0.5 },
				{ at = 0.5, act = "shake", amount = 0.4, time = 0.4 },
			},
			camera = { move = "push", from = V(0, 2, -11), to = V(0, 2.2, -9), look = V(0, 4.6, 0), fov = 62 },
		},
		-- 11 (0:22.2-0:23.4) "hit the green bar,"
		Bits.kick({ name = "green", set = "park", at = V(0, 0, 4), duration = 1.2, stop = 0.7, value = 0.95, result = "PERFECT!", aura = "gold", trail = "cyan" }),
		-- 12 (0:23.4-0:25.1) "and landed in the GOAT Zone."
		Bits.flight({ duration = 1.7, last = 0.66, zones = { "park", "pro", "champions", "goat" } }),
		-- 13 (0:25.1-0:29.6) "Follow to see which GOAT walked out."  It bursts: black, then the banner
		Bits.hatch({ duration = 4.5, steps = { 0, 0.6, 1.25 }, crack = 1.7, burst = 2.4 }),
	},
}
