-- Power Kick short 3: the broken shot bar. 27.6 seconds, 13 shots.
-- Times in the comments are seconds in the video; the voice-over is in edits/short3_broken_shotbar.py.
-- videos/PowerKick.luau explains the shot fields, kit/Bits.luau the shots that come from there.
local Bits = require(game:GetService("ReplicatedStorage"):WaitForChild("AdKit"):WaitForChild("Bits"))
local V = Vector3.new
local tag = Bits.tag

return {
	title = "The broken shot bar",
	shots = {
		-- 1 (0:00.0-0:03.1) "In this town, missing the green shot bar makes you an outcast."
		{
			name = "the outcast",
			set = "stadium",
			duration = 3.1,
			actors = {
				me = { as = "me", at = V(0, 0, -2.3), face = 0, meter = tag("Outcast", "steel", 0.8) },
				k1 = { as = "kid1", at = V(-3.4, 0, 4), face = 180, anim = "cheer" },
				k2 = { as = "kid2", at = V(3.4, 0, 4), face = 180, anim = "cheer" },
				k3 = { as = "kid3", at = V(0, 0, 7), face = 180, anim = "cheer" },
			},
			props = { ball = { at = V(0, 0, 0) } },
			actions = {
				{ at = 0, act = "bar", time = 3.1, stop = 1.35, value = 0.6, result = "MISS!" },
				{ at = 1.1, act = "roll", who = "me", ball = "ball", dist = 2.6, time = 0.8 },
				{ at = 1.9, act = "anim", who = "me", name = "sad" },
				{ at = 1.6, act = "anim", who = "k1", name = "laughPoint" },
				{ at = 1.7, act = "anim", who = "k3", name = "laughPoint" },
				{ at = 2, act = "walk", who = "k1", to = V(-8, 0, 12), time = 2.4 },
				{ at = 2.1, act = "walk", who = "k2", to = V(8, 0, 12), time = 2.4 },
			},
			camera = { move = "push", from = V(2.4, 3.4, -15.5), to = V(1.4, 3.6, -13.5), look = V(0, 5.4, 2), fov = 62 },
		},
		-- 2 (0:03.1-0:04.1) "My best friend"
		Bits.kick({ name = "best friend", as = "kid1", duration = 1.1, stop = 0.7, value = 0.94, result = "PERFECT!", trail = "gold" }),
		-- 3 (0:04.2-0:05.3) "pulls Icons every kick"
		{
			name = "icons every kick",
			set = "stadium",
			duration = 1.1,
			actors = {
				k1 = { as = "kid1", at = V(0, 0, -2), face = 180, anim = "cheer" },
				i1 = { as = "icon1", at = V(-2.6, 0, 2), face = 180, anim = "flex", aura = "gold", meter = tag("ICON", "gold", 0.75) },
				i2 = { as = "icon2", at = V(2.6, 0, 2), face = 180, anim = "cheer", hidden = true, meter = tag("ICON", "gold", 0.75) },
			},
			actions = {
				{ at = 0, act = "crowd", height = 1.3 },
				{ at = 0.35, act = "appear", who = "i2", color = "gold", aura = "gold", anim = "siu" },
			},
			camera = { move = "push", from = V(0, 2.6, -14.5), to = V(0, 2.8, -12.5), look = V(0, 4.8, 0), fov = 62 },
		},
		-- 4 (0:05.3-0:07.3) "while my broken needle moves triple speed"
		Bits.kick({ name = "triple speed", set = "park", at = V(0, 0, 4), duration = 2, stop = 1.6, value = 0.3, result = "MISS!", broken = true, speed = 5, weak = true }),
		-- 5 (0:07.3-0:08.4) "and pulls commons."
		{
			name = "commons",
			set = "park",
			duration = 1.1,
			actors = {
				me = { as = "me", at = V(0, 0, -1), face = 180, anim = "sad" },
				n1 = { as = "noob", at = V(-2.7, 0, 3), face = 180, anim = "sad", meter = tag("COMMON", "steel", 0.7) },
				n2 = { as = "noob", at = V(2.7, 0, 3), face = 180, anim = "sad", hidden = true, meter = tag("COMMON", "steel", 0.7) },
			},
			actions = { { at = 0.3, act = "appear", who = "n2", fx = "poof", color = "grey", anim = "sad" } },
			camera = { move = "push", from = V(0, 3, -12.5), to = V(0, 3.2, -11), look = V(0, 4.2, 1), fov = 60 },
		},
		-- 6 (0:08.4-0:10.85) "Even a zero-rebirth kid beat me in ranked."
		{
			name = "beaten by a beginner",
			set = "stadium",
			duration = 2.45,
			actors = {
				bro = { as = "kid3", at = V(1.9, 0, 0), face = 180, anim = "dance", scale = 0.62, meter = tag("0 Rebirths", "green", 0.75) },
				me = { as = "me", at = V(-2, 0, 0.5), face = 180, anim = "sad", meter = tag("Outcast", "steel", 0.65) },
			},
			actions = {
				{ at = 0, act = "crowd", height = 1 },
				{ at = 0.1, act = "say", text = "0 - 5", color = "red", time = 2.35, y = 420, size = 220 },
				{ at = 1.2, act = "anim", who = "bro", name = "laughPoint" },
				{ at = 1.2, act = "face", who = "bro", to = "me" },
			},
			camera = { move = "push", from = V(0, 2.6, -13.5), to = V(0, 2.8, -11), look = V(0, 4.4, 0), fov = 60 },
		},
		-- 7 (0:10.85-0:13.8) "On championship day, everyone watched me choke again"
		{
			name = "choking",
			set = "stadium",
			lighting = "dusk",
			duration = 2.95,
			actors = {
				me = { as = "me", at = V(0, 0, -9), face = 0 },
				k1 = { as = "kid1", at = V(-4.6, 0, 7), face = 180, anim = "cheer" },
				k2 = { as = "kid3", at = V(4.6, 0, 7), face = 180, anim = "cheer" },
			},
			props = { ball = { at = V(0, 0, 0) } },
			actions = {
				{ at = 0, act = "crowd", height = 1.6 },
				{ at = 0, act = "say", text = "CHAMPIONSHIP", color = "gold", time = 1.4, y = 380, size = 120 },
				{ at = 0, act = "run", who = "me", to = V(0, 0, -2.6), time = 1.75 },
				{ at = 1.8, act = "fall", who = "me", time = 0.4 },
				{ at = 2.15, act = "shake", amount = 0.6, time = 0.35 },
				{ at = 2.2, act = "anim", who = "k1", name = "laughPoint" },
				{ at = 2.2, act = "anim", who = "k2", name = "laughPoint" },
			},
			camera = {
				move = "cuts",
				cuts = {
					{ t = 0, pos = V(1.6, 3.6, -20), to = V(1.4, 3.4, -13), look = V(0, 5.2, 4), fov = 62 },
					{ t = 1.65, pos = V(-6.5, 2.2, 2.5), to = V(-5.6, 2.2, 1.8), look = V(0, 1.9, -2), fov = 60 },
				},
			},
		},
		-- 8 (0:13.8-0:16.6) "after practicing all night on the Training Ground, working."
		Bits.grind({ duration = 2.8 }),
		-- 9 (0:16.6-0:18.65) huss huss huss, huss huss huss
		Bits.huss({ duration = 2.05, mirror = true }),
		-- 10 (0:18.65-0:20.0) "I missed the green bar,"
		Bits.kick({ name = "missed again", lighting = "dusk", duration = 1.35, stop = 0.8, value = 0.7, result = "MISS!", broken = true, speed = 4.2, trail = "orange" }),
		-- 11 (0:20.0-0:21.2) "clipped the crossbar,"
		{
			name = "the crossbar",
			set = "stadium",
			lighting = "dusk",
			duration = 1.2,
			props = {
				goal = { kind = "goal", at = V(0, 0, 18), width = 18, height = 8 },
				ball = { at = V(0, 3, 2), size = 2 },
			},
			actions = {
				{ at = 0, act = "crowd", height = 1 },
				{ at = 0, act = "fly", from = V(-1, 4, -2), to = V(0, 7.6, 17), time = 0.4, ease = "linear", trail = "orange", trailWidth = 2, trailLife = 0.4 },
				{ at = 0.4, act = "shockwave", where = V(0, 8.4, 17), color = "white", size = 14, time = 0.4 },
				{ at = 0.4, act = "burst", where = V(0, 8.4, 17), color = "gold", count = 60, speed = 26 },
				{ at = 0.4, act = "shake", amount = 0.9, time = 0.4 },
				{ at = 0.4, act = "flash", color = "white", time = 0.18 },
				{ at = 0.41, act = "fly", from = V(0, 9, 17), to = V(-4, 70, 40), time = 0.9, ease = "in", trail = "cyan", trailWidth = 2.4, trailLife = 0.5 },
			},
			camera = { move = "keys", keys = {
				{ t = 0, pos = V(5, 3, 5), look = V(0, 7.5, 18), fov = 64 },
				{ t = 0.45, pos = V(5, 3, 5.5), look = V(0, 8.5, 18) },
				{ t = 1.2, pos = V(5, 3, 6), look = V(-2, 24, 26), ease = "in" },
			} },
		},
		-- 12 (0:21.2-0:23.4) "and bounced straight into the GOAT Zone."
		Bits.flight({ duration = 2.2, last = 0.95, zones = { "pro", "champions", "dream", "goat" } }),
		-- 13 (0:23.4-0:27.6) "Follow to see if the bounce counted."  Black, then the banner
		{
			name = "did it count",
			set = "stadium",
			lighting = "goat",
			duration = 4.2,
			actors = {
				s1 = { as = "pessi", at = V(0, 0, 5), face = 180, hidden = true, silhouette = true, scale = 0.6 },
				s2 = { as = "pessi", at = V(0, 0, 5), face = 180, hidden = true, silhouette = true, scale = 1.3 },
			},
			props = { ball = { at = V(0, 14, 0), size = 2.4, glow = true, color = "goat" } },
			actions = {
				{ at = 0, act = "crowd", height = 0.6 },
				{ at = 0, act = "fly", from = V(0, 12, -2), to = V(0, 0, 0), time = 0.3, ease = "in" },
				{ at = 0.3, act = "shockwave", where = V(0, 0, 0), color = "goat", size = 18, time = 0.5 },
				{ at = 0.3, act = "fly", to = V(0, 0, 0), height = 4.5, time = 0.6, ease = "linear" },
				{ at = 0.9, act = "shockwave", where = V(0, 0, 0), color = "goat", size = 14, time = 0.5 },
				{ at = 0.9, act = "fly", to = V(0, 0, 0), height = 1.8, time = 0.4, ease = "linear" },
				{ at = 0.35, act = "say", text = "COUNTED?", color = "goat", time = 3.85, y = 400, size = 150 },
				{ at = 1.0, act = "hatch", who = { "s1", "s2" }, steps = { 0, 0.6 }, time = 1.15, color = "goat", shake = 0.5 },
				{ at = 1.6, act = "crack", where = V(0, 0, 5), color = "goat", size = 15, time = 0.4 },
			},
			camera = { move = "push", from = V(1.4, 2.4, -13), to = V(0.4, 2.6, -8.5), look = V(0, 4.2, 4), fov = 62 },
		},
	},
}
