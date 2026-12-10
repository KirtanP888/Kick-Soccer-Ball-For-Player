-- Camera moves. A shot's `camera` is one table; every point in it is set-relative and can be
--   a Vector3, an actor/prop name ("me", "ball"), or { "name", Vector3 offset }.
--
--   { move = "static", pos = P, look = P }
--   { move = "push",  from = P, to = P, look = P }        dolly in or out (also "crane")
--   { move = "tilt",  pos = P, from = P, to = P }         camera stays, aim moves (also "pan")
--   { move = "track", target = P, offset = V, look = P? } follows a moving thing
--   { move = "orbit", look = P, radius = n, height = n, from = deg, to = deg }
--   { move = "whip",  pos = P, from = P, to = P, at = s, speed = s }  fast pan at time `at`
--   { move = "keys",  keys = { { t = 0, pos = P, look = P, fov = n, ease = "out" }, ... } }
--   { move = "cuts",  cuts = { { t = 0, pos = P, look = P, to = P?, lookTo = P?, fov = n }, ... } }
--             hard cuts inside one shot; each angle drifts from pos to `to` until the next one
-- Shared fields: fov (number or { from, to }), ease ("inOut", "in", "out", "linear", "snap",
-- "back"), delay (s), time (s, default: the whole shot), lookTo (aim drifts from look to
-- lookTo), smooth (0..1, lag behind a moving target), roll (degrees, dutch angle).
-- Fast turns blur automatically, so whip pans smear like a phone video.
local Util = require(script.Parent.Util)

local Cam = {}

local function lerpFov(fov, a)
	if type(fov) == "table" then
		return Util.lerp(fov[1], fov[2], a)
	end
	return fov or 70
end

-- Keys may leave out pos, look or fov: they carry over from the key before
local function normKeys(spec)
	if spec._keys then
		return spec._keys
	end
	local out, prev = {}, nil
	for _, k in spec.keys do
		local n = table.clone(k)
		n.t = n.t or 0
		if prev then
			n.pos = n.pos or prev.pos
			n.look = n.look or prev.look
			n.fov = n.fov or prev.fov
		end
		n.fov = n.fov or spec.fov or 70
		table.insert(out, n)
		prev = n
	end
	spec._keys = out
	return out
end

-- Returns camera position, aim point, field of view and roll (radians) at time t
function Cam.frame(spec, ctx, t: number, dur: number)
	if spec.move == "cuts" then
		local now, ends = spec.cuts[1], dur
		for i, c in spec.cuts do
			if c.t <= t + 1e-4 then
				now = c
				ends = if spec.cuts[i + 1] then spec.cuts[i + 1].t else dur
			end
		end
		local k = Util.ease(now.ease or "linear", (t - now.t) / math.max(ends - now.t, 0.01))
		local pos, look = ctx:point(now.pos), ctx:point(now.look)
		if now.to then
			pos = pos:Lerp(ctx:point(now.to), k)
		end
		if now.lookTo then
			look = look:Lerp(ctx:point(now.lookTo), k)
		end
		return pos, look, now.fov or 60, math.rad(now.roll or 0)
	end
	local P = function(p)
		return ctx:point(p)
	end
	local move = spec.move or "static"
	local time = spec.time or dur
	local a = Util.ease(spec.ease, (t - (spec.delay or 0)) / time)
	local pos, look, fov
	if move == "keys" then
		local keys = normKeys(spec)
		local i = 1
		while keys[i + 1] and keys[i + 1].t <= t do
			i += 1
		end
		local k0 = keys[i]
		local k1 = keys[i + 1] or k0
		local ka = if k1 == k0 then 1 else Util.ease(k1.ease or spec.ease, (t - k0.t) / (k1.t - k0.t))
		pos = P(k0.pos):Lerp(P(k1.pos), ka)
		look = P(k0.look):Lerp(P(k1.look), ka)
		fov = Util.lerp(k0.fov, k1.fov, ka)
		a = ka
	elseif move == "push" or move == "crane" or move == "dolly" then
		pos = P(spec.from):Lerp(P(spec.to), a)
		look = P(spec.look)
	elseif move == "tilt" or move == "pan" then
		pos = P(spec.pos)
		look = P(spec.from):Lerp(P(spec.to), a)
	elseif move == "track" then
		local target = P(spec.target)
		pos = target + (spec.offset or Vector3.new(0, 3, -10))
		look = if spec.look then P(spec.look) else target
	elseif move == "orbit" then
		local center = P(spec.look)
		local deg = Util.lerp(spec.from or 0, spec.to or 30, a)
		local r = math.rad(deg)
		local radius = if type(spec.radius) == "table" then Util.lerp(spec.radius[1], spec.radius[2], a) else (spec.radius or 12)
		local height = if type(spec.height) == "table" then Util.lerp(spec.height[1], spec.height[2], a) else (spec.height or 2)
		pos = center + Vector3.new(math.sin(r) * radius, height, math.cos(r) * radius)
		look = center
	elseif move == "whip" then
		local at = spec.at or dur / 2
		local speed = spec.speed or 0.22
		local w = Util.ease("inOut", (t - at) / speed)
		pos = P(spec.pos)
		if spec.pos2 then
			pos = pos:Lerp(P(spec.pos2), w)
		end
		look = P(spec.from):Lerp(P(spec.to), w)
	else
		pos = P(spec.pos)
		look = P(spec.look)
	end
	if spec.lookTo and move ~= "keys" then
		look = look:Lerp(P(spec.lookTo), a)
	end
	if not fov then
		fov = lerpFov(spec.fov, a)
	end
	return pos, look, fov, math.rad(spec.roll or 0)
end

return Cam
