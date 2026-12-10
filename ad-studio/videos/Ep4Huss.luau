-- "In this town..." season 1, episode 4: Huss, Huss, Huss. 23.4 seconds, 7 shots.
-- Times in the comments are seconds in the video; the voice-over is in edits/Ep4Huss.py.
-- videos/PowerKick.luau explains the shot fields.
local V = Vector3.new

-- The boulder kicks of shot 5 land exactly on the six husses (edits/Ep4Huss.py: HUSS).
-- Each kick is { time of the kick, who, boulder }; the foot lands 0.25 s later.
local HUSS = { 0.05, 0.27, 0.49, 1, 1.22, 1.44 }
local SPOTS = { V(-30, 0, -4), V(0, 0, -4), V(30, 0, -4) }

local workActors, workProps, workActions, workCuts = {}, {}, {}, {}
for i, spot in SPOTS do
	workActors["me" .. i] = { as = "me", at = spot, face = 0 }
end
local ANGLES = {
	{ V(-6, 2.2, 7), V(0, 2.4, 1) },
	{ V(5.5, 1.4, 6), V(0, 2.2, 1) },
	{ V(-3, 4.6, 9), V(0, 2, 1) },
	{ V(5.5, 3.4, 7), V(0, 2.4, 1) },
	{ V(-5, 1.2, 5.5), V(0, 2.2, 1) },
	{ V(1.5, 2.4, 10), V(0, 2.6, 1) },
}
for i, at in HUSS do
	local k = (i - 1) % 3 + 1
	local spot = SPOTS[k]
	local ball = "b" .. i
	local there = spot + V(0, 0, 2.8)
	workProps[ball] = { look = "rock", size = 3.2, at = if i <= 3 then there else there + V(0, 200, 0) }
	if i > 3 then
		table.insert(workActions, { at = 0.86, act = "fly", ball = ball, to = there, from = there + V(0, 12, 0), time = 0.12 })
	end
	table.insert(workActions, { at = at, act = "kick", who = "me" .. k, ball = false, power = 1.3, color = "orange", shake = 0.5 })
	table.insert(workActions, { at = at + 0.25, act = "explode", ball = ball, count = 16, push = V(0, 0, 14) })
	local a = ANGLES[i]
	table.insert(workCuts, { t = if i == 1 then 0 else at + 0.14, pos = spot + a[1], look = spot + a[2], fov = 58 })
end

return {
	title = "Huss, Huss, Huss",
	shots = {
		-- 1 (0:00.0-0:03.8) "In this town, you only get one shot to prove you belong in the sky stadium."
		{
			name = "one shot",
			set = "sky",
			duration = 3.8,
			actors = {
				me = { as = "me", at = V(0, 0, -20), face = 0, meter = { value = 0, size = 0.8 } },
				giant = { as = "giant", at = V(0, 0, 4), face = 180, meter = { value = 600000, color = "gold", size = 1.7, up = 0.9 } },
				big1 = { as = "proPurple", at = V(-6.4, 0, 5), face = 175, scale = 1.7 },
				big2 = { as = "proOrange", at = V(6.4, 0, 5), face = 185, scale = 1.7 },
			},
			actions = {
				{ at = 0, act = "crowd", height = 1.4 },
				{ at = 0, act = "cleats", who = "me", kind = "black" },
			},
			camera = {
				move = "keys",
				keys = {
					{ t = 0, pos = V(0, 1.6, -27), look = V(0, 6, 0), fov = 60 },
					{ t = 3.8, pos = V(0, 7.5, -34), look = V(0, 7.5, 4), ease = "out" },
				},
			},
		},
		-- 2 (0:03.8-0:07.8) "After the giant laughed at my zero-meter badge, I refused to go back down."
		{
			name = "the giant laughs",
			set = "sky",
			duration = 4,
			actors = {
				giant = { as = "giant", at = V(0, 0, 2), face = 180, anim = "laughPoint", meter = { value = 600000, color = "gold", size = 1.5, up = 0.9 } },
				me = { as = "me", at = V(0, 0, -9), face = 0, anim = "sad", meter = { value = 0, size = 1 } },
			},
			actions = {
				{ at = 0, act = "crowd", height = 1 },
				{ at = 0, act = "cleats", who = "me", kind = "black" },
				{ at = 0.9, act = "meterShake", who = "me", amount = 0.35, time = 1 },
				{ at = 2.2, act = "anim", who = "me", name = "charge" },
				{ at = 2.9, act = "shake", amount = 0.2, time = 0.4 },
			},
			camera = {
				move = "cuts",
				cuts = {
					{ t = 0, pos = V(1.6, 4, -20), to = V(1.2, 4, -17.5), look = V(0, 6.8, 0), fov = 60 },
					{ t = 2.15, pos = V(0.8, 2.8, 1.5), to = V(0.3, 3.2, -1), look = V(0, 4, -9), fov = 60, ease = "out" },
				},
			},
		},
		-- 3 (0:07.8-0:09.5) "While everyone in town was out partying,"
		{
			name = "the party",
			set = "town",
			lighting = "party",
			duration = 1.7,
			actors = {
				k1 = { as = "kid1", at = V(-2.8, 0, -2), face = 180, anim = "dance" },
				k2 = { as = "kid2", at = V(0.2, 0, -3.6), face = 170, anim = "dance2" },
				k3 = { as = "kid3", at = V(3, 0, -2), face = 190, anim = "dance3" },
				r = { as = "rival", at = V(-1.4, 0, 2), face = 180, anim = "cheer" },
				k4 = { as = "kid1", at = V(1.8, 0, 2.4), face = 180, anim = "cheer" },
			},
			props = { party = { kind = "party", at = V(0, 0, 0) } },
			camera = { move = "push", from = V(-0.8, 3, -18.5), to = V(0.4, 3.4, -16), look = V(0, 5, 0), fov = 60, roll = 3 },
		},
		-- 4 (0:09.5-0:12.7) "I stayed up in the clouds kicking boulders all night."
		{
			name = "boulders all night",
			set = "sky",
			lighting = "skynight",
			duration = 3.2,
			actors = {
				me = { as = "me", at = V(0, 0, -44), face = 180, meter = { value = 0, size = 0.8 } },
			},
			props = {
				b1 = { look = "rock", size = 3.4, at = V(0, 0, -47) },
				b2 = { look = "rock", size = 3.4, at = V(0, 200, -47) },
			},
			actions = {
				{ at = 0, act = "cleats", who = "me", kind = "black" },
				{ at = 0.55, act = "kick", who = "me", ball = "b1", power = 1.3, to = V(-14, -60, -170), height = 24, time = 2, trail = "white", trailWidth = 1.6, shake = 0.4 },
				{ at = 1.3, act = "fly", ball = "b2", from = V(0, 16, -47), to = V(0, 0, -47), time = 0.35 },
				{ at = 1.65, act = "shake", amount = 0.3, time = 0.25 },
				{ at = 2, act = "kick", who = "me", ball = "b2", power = 1.3, to = V(18, -60, -170), height = 26, time = 2, trail = "white", trailWidth = 1.6, shake = 0.4 },
				{ at = 2.3, act = "meter", who = "me", to = 1200, time = 0.6, color = "white" },
			},
			camera = { move = "push", from = V(10.5, 3.2, -42), to = V(9.5, 3.6, -42), look = V(0, 3.2, -46), fov = 60, ease = "linear" },
		},
		-- 5 (0:12.7-0:14.7) "Working..."  huss huss huss, huss huss huss
		{
			name = "huss huss huss",
			set = "sky",
			lighting = "skynight",
			duration = 2,
			actors = workActors,
			props = workProps,
			actions = workActions,
			camera = { move = "cuts", cuts = workCuts },
		},
		-- 6 (0:14.7-0:17.6) "By sunrise, my boots were glowing pure gold-"
		{
			name = "golden boots",
			set = "sky",
			lighting = "sunrise",
			duration = 2.9,
			actors = {
				me = { as = "me", at = V(0, 0, -40), face = 180, meter = { value = 250000, color = "white", size = 0.75 } },
			},
			actions = {
				{ at = 0, act = "boots", who = "me", color = "gold", glow = true },
				{ at = 1.4, act = "aura", who = "me", kind = "whitegold" },
				{ at = 0.9, act = "burst", where = V(0, 1, -40.6), color = "gold", count = 40, speed = 12 },
				{ at = 1.5, act = "anim", who = "me", name = "charge" },
			},
			camera = {
				move = "keys",
				keys = {
					{ t = 0, pos = V(1.7, 1.2, -44.6), look = V(0, 0.8, -40), fov = 50 },
					{ t = 1.2, pos = V(1.1, 1.1, -45) },
					{ t = 2.9, pos = V(0, 3, -50), look = V(0, 4.2, -40), fov = 58, ease = "out" },
				},
			},
		},
		-- 7 (0:17.6-0:23.4) "and I stepped up to the giant's ball."  The boot swings back: black, then the banner
		{
			name = "the giant's ball",
			set = "sky",
			lighting = "sunrise",
			duration = 5.8,
			actors = {
				me = { as = "me", at = V(0, 0, -13), face = 0, meter = { value = 250000, color = "white", size = 0.8 } },
				giant = { as = "giant", at = V(1.5, 0, 9), face = 184, meter = { value = 600000, color = "gold", size = 1.6, up = 0.9 } },
			},
			props = { ball = { look = "meteor", size = 4.4, at = V(0, 0, 0) } },
			actions = {
				{ at = 0, act = "boots", who = "me", color = "gold", glow = true },
				{ at = 0.1, act = "walk", who = "me", to = V(0, 0, -3.4), time = 2, after = "charge" },
				{ at = 2.95, act = "kick", who = "me", ball = false, power = 1.5 },
			},
			camera = {
				move = "cuts",
				cuts = {
					{ t = 0, pos = V(-2.6, 3, -23), to = V(-1.8, 3, -18), look = V(0.6, 5.6, 0), fov = 60 },
					{ t = 1.9, pos = V(-10, 1.5, -5), to = V(-9, 1.4, -5), look = V(0, 2.4, -2.5), fov = 56 },
				},
			},
		},
	},
}
