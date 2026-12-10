-- Shots that come back in every Power Kick short. Each function returns a whole shot (a table for
-- a shot list); fields in `o`. A video gets them with
--   local Bits = require(game:GetService("ReplicatedStorage").AdKit.Bits)
local V = Vector3.new

local Bits = {}

-- Words floating over a head, for an actor's `meter`
function Bits.tag(text: string, color, size: number?, up: number?)
	return { text = text, color = color or "white", size = size or 0.8, up = up }
end

-- A player's name over the head, in yellow
function Bits.name(text: string, size: number?)
	return Bits.tag(text, Color3.fromRGB(255, 221, 0), size)
end

-- "Working... huss huss huss, huss huss huss": six penalties in the training ground, a new angle for
-- each. The foot touches the ball at 0.3, 0.52, 0.74 and 1.2, 1.42, 1.64 s, so the edit's
-- HUSS is { start + 0.3, start + 1.2 }.
-- o: duration, mirror (other side), dummies (free kicks over a wall), ball (look of the ball)
function Bits.huss(o)
	local HITS = { 0.05, 0.27, 0.49, 0.95, 1.17, 1.39 }
	local SPOTS = if o.dummies then { V(-11, 0, -11), V(0, 0, -13), V(11, 0, -11) } else { V(-9, 0, -2), V(0, 0, -2.2), V(9, 0, -2) }
	local GOAL = { V(-5, 4.5, 19), V(5, 5.5, 19), V(-4, 1.2, 19), V(5, 1, 19), V(-5.4, 5.6, 19), V(0, 5.8, 19) }
	local ANGLES = {
		{ V(-5, 1.6, 7.5), V(0, 2.4, 0) },
		{ V(4.6, 3.2, -8.5), V(-0.5, 3, 4) },
		{ V(5.2, 1.2, 6), V(0, 2.4, 0.4) },
		{ V(-4.4, 3.4, -8), V(0.8, 2.8, 4) },
		{ V(4.4, 1.4, 7), V(0, 2.4, 0) },
		{ V(0.6, 3.6, -10), V(0, 3.4, 6) },
	}
	local m = if o.mirror then -1 else 1
	local actors, props, actions, cuts = {}, { goal = { kind = "goal", at = V(0, 0, 18) } }, {}, {}
	for i, spot in SPOTS do
		actors["me" .. i] = { as = "me", at = spot, face = 0, hidden = i ~= 1 }
		if o.dummies then
			props["wall" .. i] = { kind = "dummies", at = spot * V(0.6, 1, 0) + V(0, 0, 3) }
		end
	end
	for i, at in HITS do
		local k = (i - 1) % 3 + 1
		local spot, ball = SPOTS[k], "b" .. i
		local there = spot + V(0, 0, 2.2)
		props[ball] = { look = o.ball, at = if i <= 3 then there else there + V(0, 300, 0) }
		local cut = if i == 1 then 0 else at - 0.08
		if i > 3 then
			table.insert(actions, { at = cut, act = "fly", ball = ball, from = there + V(0, 1, 0), to = there, time = 0.02 })
		end
		if i > 1 then
			table.insert(actions, { at = cut, act = "hide", who = "me" .. (k + 1) % 3 + 1 })
			table.insert(actions, { at = cut + 0.001, act = "show", who = "me" .. k })
		end
		table.insert(actions, { at = at, act = "kick", who = "me" .. k, ball = ball, power = 1.28, to = GOAL[i], height = if o.dummies then 9 else 2, time = if o.dummies then 0.5 else 0.3, trail = "white", trailWidth = 1.4, shake = 0.45 })
		table.insert(actions, { at = at + 0.25, act = "burst", where = there + V(0, 0.6, 0), color = "white", count = 14, speed = 14 })
		local a = ANGLES[i]
		local pos, look = a[1] * V(m, 1, 1), a[2] * V(m, 1, 1)
		table.insert(cuts, { t = cut, pos = spot + pos, to = spot + pos * V(0.94, 1, 0.94), look = spot + look, fov = 60 })
	end
	return {
		name = "huss huss huss",
		set = "training",
		duration = o.duration or 2,
		actors = actors,
		props = props,
		actions = actions,
		camera = { move = "cuts", cuts = cuts },
	}
end

-- Grinding alone at night, before the husses: kicks at 0.5 and 1.8 s
function Bits.grind(o)
	local z = if o.dummies then -12 else -2.2
	local there = V(0, 0, z + 2.2)
	local props = {
		goal = { kind = "goal", at = V(0, 0, 18) },
		b1 = { at = there },
		b2 = { at = there + V(0, 300, 0) },
		o1 = { at = V(-3.4, 0, z - 2) },
		o2 = { at = V(-5, 0, z - 0.4) },
		o3 = { at = V(3.8, 0, z - 1.6) },
	}
	if o.dummies then
		props.wall = { kind = "dummies", at = V(0, 0, 2) }
	end
	local up = if o.dummies then 10 else 3
	return {
		name = "all night",
		set = "training",
		duration = o.duration,
		actors = { me = { as = "me", at = V(0, 0, z), face = 0, meter = o.meter } },
		props = props,
		actions = {
			{ at = 0.3, act = "kick", who = "me", ball = "b1", power = 1.28, to = V(-5, 4.6, 19), height = up, time = 0.7, trail = "white", trailWidth = 1.2, shake = 0.3 },
			{ at = 1.25, act = "fly", ball = "b2", from = there + V(0, 9, 0), to = there, time = 0.25 },
			{ at = 1.6, act = "kick", who = "me", ball = "b2", power = 1.28, to = V(5, 5, 19), height = up, time = 0.7, trail = "white", trailWidth = 1.2, shake = 0.3 },
		},
		camera = {
			move = "cuts",
			cuts = {
				{ t = 0, pos = V(3.4, 3.4, z - 13), to = V(2.6, 3.6, z - 10.5), look = V(-0.6, 5.2, 14), fov = 62 },
				{ t = 1.3, pos = V(-4.4, 1.6, z + 9), to = V(-3.6, 1.7, z + 7.6), look = V(0, 2.8, z), fov = 56 },
			},
		},
	}
end

-- Someone takes a kick with the shot bar on screen. The needle stops at o.stop; the foot lands then.
--   o: set, at (where), lighting, as, duration, stop, value, result, meter, ball, broken, speed, aura,
--      weak (a feeble tap), name, actions (more), actors (more)
function Bits.kick(o)
	local at = o.at or V(0, 0, 0)
	local actors = o.actors or {}
	actors.me = { as = o.as or "me", at = at + V(0, 0, -2.3), face = 0, meter = o.meter, scale = o.scale }
	local actions = o.actions or {}
	table.insert(actions, { at = 0, act = "bar", time = o.duration, stop = o.stop, value = o.value, result = o.result, broken = o.broken, speed = o.speed })
	if o.weak then
		table.insert(actions, { at = o.stop - 0.25, act = "roll", who = "me", ball = "ball", dist = 4, time = 1.2 })
	else
		table.insert(actions, { at = o.stop - 0.25, act = "kick", who = "me", ball = "ball", power = 1.5, rocket = V(0, 0.42, 1), speed = 70, accel = 260, trail = o.trail or "green", trailWidth = 2.6, trailLife = 0.7, shake = 0.8, shockwave = true, color = o.trail or "green" })
		table.insert(actions, { at = o.stop, act = "flash", color = "green", time = 0.18 })
	end
	if o.aura then
		table.insert(actions, { at = 0, act = "aura", who = "me", kind = o.aura })
	end
	return {
		name = o.name or "the shot bar",
		set = o.set or "stadium",
		lighting = o.lighting,
		duration = o.duration,
		actors = actors,
		props = { ball = { at = at, look = o.ball } },
		actions = actions,
		camera = {
			move = "cuts",
			cuts = {
				{ t = 0, pos = at + V(2.6, 2.6, 8), to = at + V(2.2, 2.8, 6.8), look = at + V(0, 4.4, -2), fov = 58 },
				{ t = math.max(0.02, o.stop - 0.12), pos = at + V(2.6, 3.4, -12), to = at + V(2.2, 3.6, -13), look = at + V(0, 6, 6), fov = 64 },
			},
		},
	}
end

-- The ball flies through the game's zones. o: duration, zones (names, in order), last (seconds for
-- the last one, the GOAT Zone), color, ball
local ZONES = {
	park = { 150, "Sunday Park", Color3.fromRGB(200, 200, 200), "day" },
	pro = { 1600, "Pro Leagues", Color3.fromRGB(60, 150, 255), "day" },
	champions = { 9000, "Champions", Color3.fromRGB(255, 195, 40), "evening" },
	dream = { 112000, "Dream Team", Color3.fromRGB(255, 90, 220), "evening" },
	goat = { 162000, "GOAT Zone", Color3.fromRGB(0, 255, 230), "goat" },
}
function Bits.flight(o)
	local n = #o.zones
	local last = o.last or 0.7
	local step = (o.duration - last) / (n - 1)
	local props, actions, cuts = {}, {}, {}
	for i, key in o.zones do
		local z, name, color, light = table.unpack(ZONES[key])
		local t, ball = (i - 1) * step, "f" .. i
		local long = if i == n then last else step
		local from, to = V(76, 10 + i * 2, z - 4), V(78, 22 + i * 2, z + 150)
		if i == n then
			to = V(80, 2, z + 130)
		end
		props[ball] = { size = 4.6, look = o.ball, at = from - V(0, 2.3, 0) }
		table.insert(actions, { at = t, act = "lighting", preset = light })
		table.insert(actions, { at = t, act = "zone", text = name, color = color })
		table.insert(actions, { at = t, act = "fly", ball = ball, from = from, to = to, time = long + 0.02, ease = "linear", trail = o.color or "cyan", trailWidth = 3.4, trailLife = 0.4 })
		table.insert(actions, { at = t, act = "shake", amount = 0.35, time = long })
		table.insert(cuts, { t = t, pos = V(62, 12, z - 26), to = V(64, 15, z + 104), look = from + V(6, 4, 30), lookTo = to + V(6, if i == n then 6 else 2, 20), fov = 72, ease = "linear", roll = if i % 2 == 0 then 4 else -4 })
	end
	return {
		name = "through the zones",
		set = "flight",
		duration = o.duration,
		props = props,
		actions = actions,
		camera = { move = "cuts", cuts = cuts },
	}
end

-- The catch: a dark glowing silhouette appears on the pitch, grows, shakes, cracks the ground.
-- o: duration, steps (when it grows), crack, burst (seconds; light explodes), as, shakeTo, far,
--    actions (more), color, scales
function Bits.hatch(o)
	local color = o.color or "goat"
	local actions = o.actions or {}
	local sizes = o.scales or { 0.6, 1, 1.45 }
	local actors = o.actors or {}
	local names = {}
	for i, s in sizes do
		names[i] = "shape" .. i
		actors[names[i]] = { as = o.as or "pessi", at = V(0, 0, 0), face = 180, scale = s, hidden = true, silhouette = true }
	end
	table.insert(actions, { at = 0, act = "hatch", who = names, steps = o.steps, time = o.burst or o.duration, color = color, shake = o.shake or 0.55 })
	table.insert(actions, { at = 0, act = "crowd", height = 0.8 })
	if o.crack then
		table.insert(actions, { at = o.crack, act = "crack", where = V(0, 0, 0), color = color, size = 17, time = 0.5 })
		table.insert(actions, { at = o.crack, act = "shake", amount = 0.7, time = 0.5 })
		table.insert(actions, { at = o.crack, act = "shards", where = V(0, 0.3, 0), color = { "goat", "white" }, count = 22, size = 0.7, up = 14, speed = 12 })
	end
	if o.burst then
		table.insert(actions, { at = o.burst - 0.5, act = "rays", where = V(0, 4, 0), color = color, size = 34, time = 1.6, count = 20 })
		table.insert(actions, { at = o.burst, act = "flash", color = "white", time = 0.4 })
	end
	local d = o.duration
	return {
		name = o.name or "the silhouette",
		set = "stadium",
		lighting = "goat",
		duration = d,
		actors = actors,
		actions = actions,
		camera = o.camera or { move = "push", from = V(1.6, 2.2, -17), to = V(0, 2.4, -13), look = V(0, 4.8, 0), fov = 64, ease = "inOut" },
	}
end

return Bits
