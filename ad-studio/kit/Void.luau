-- A hole ripped in the pitch: a black swirl with violet arms, torn turf round the rim, and bits
-- of grass spiralling in. Anything can be swallowed by it.
--   Void.open(ctx, pos, { size = final radius, time = seconds to open, grow = direction })  -> handle
--     grow: the edge nearest `pos` stays put and the hole tears open that way
--   Void.swallow(ctx, handle, parts, time)   parts break off, spiral round and shrink into it
-- Scenery that is swallowed comes back when the shot ends.
local Fx = require(script.Parent.Fx)
local Util = require(script.Parent.Util)

local Void = {}

local ARMS, STEPS = 5, 13
local VIOLET = Color3.fromRGB(150, 60, 255)
local PALE = Color3.fromRGB(225, 190, 255)
local DARK = Color3.fromRGB(45, 5, 90)
local GRASS = { Color3.fromRGB(62, 150, 58), Color3.fromRGB(80, 170, 70), Color3.fromRGB(96, 64, 40), Color3.fromRGB(70, 45, 30) }

function Void.open(ctx, pos: Vector3, opts)
	opts = opts or {}
	local full = opts.size or 8
	local time = opts.time or 1
	local t0 = ctx.t
	local rng = Random.new(4)
	local h = { pos = pos, radius = 0 }
	local first = pos

	local function neon(name, color)
		return Util.part({ Name = name, Color = color, Material = Enum.Material.Neon, CastShadow = false, Parent = ctx.folder })
	end
	local disc = neon("Void", Color3.new(0, 0, 0))
	disc.Shape = Enum.PartType.Cylinder
	local arms = {}
	for arm = 1, ARMS do
		for j = 1, STEPS do
			local far = j / STEPS
			local color = if far < 0.55 then DARK:Lerp(VIOLET, far / 0.55) else VIOLET:Lerp(PALE, (far - 0.55) / 0.45 * 0.45)
			table.insert(arms, { part = neon("VoidArm", color), arm = arm, far = far })
		end
	end
	-- Slabs of turf standing up round the edge, and crumbs being pulled in
	local slabs, crumbs = {}, {}
	for i = 1, 34 do
		local s = rng:NextNumber(0.6, 1.25)
		local top = Util.part({ Name = "Turf", Color = GRASS[rng:NextInteger(1, 2)], Material = Enum.Material.Grass, Parent = ctx.folder })
		local soil = Util.part({ Name = "Soil", Color = GRASS[rng:NextInteger(3, 4)], Material = Enum.Material.Slate, Parent = ctx.folder })
		table.insert(slabs, { top = top, soil = soil, th = (i + rng:NextNumber(-0.3, 0.3)) / 34 * 2 * math.pi, s = s, tilt = rng:NextNumber(0.35, 1), yaw = rng:NextNumber(-0.4, 0.4), phase = rng:NextNumber(0, 6) })
	end
	for _ = 1, 30 do
		local s = rng:NextNumber(0.2, 0.6)
		table.insert(crumbs, {
			part = Util.part({ Name = "Crumb", Size = Vector3.new(s, s, s), Color = GRASS[rng:NextInteger(1, 4)], Material = Enum.Material.Grass, CastShadow = false, Parent = ctx.folder }),
			s = s, off = rng:NextNumber(), th = rng:NextNumber(0, 6.28), every = rng:NextNumber(0.9, 1.6), high = rng:NextNumber(1, 4),
		})
	end
	local glow = Util.part({ Name = "VoidGlow", Size = Vector3.new(1, 1, 1), Transparency = 1, CFrame = CFrame.new(pos + Vector3.new(0, 2.5, 0)), Parent = ctx.folder })
	local light = Instance.new("PointLight")
	light.Color = VIOLET
	light.Brightness = 5
	light.Parent = glow

	local nextBolt = 0
	ctx:every(function()
		local t = ctx.t - t0
		local r = full * math.max(0.04, Util.ease(opts.ease or "out", t / time)) * (1 + 0.025 * math.sin(t * 9))
		h.radius = r
		if opts.grow then
			pos = first + opts.grow.Unit * math.max(0, r - 2)
			h.pos = pos
		end
		light.Range = math.min(60, r * 3)
		glow.CFrame = CFrame.new(pos + Vector3.new(0, 2.5, 0))
		disc.Size = Vector3.new(0.16, r * 2, r * 2)
		disc.CFrame = CFrame.new(pos + Vector3.new(0, 0.12, 0)) * CFrame.Angles(0, 0, math.pi / 2)
		local function spot(arm, far)
			local th = arm / ARMS * 2 * math.pi + t * 3.6 + 3.4 * (1 - far)
			return pos + Vector3.new(math.cos(th) * r * far * 0.98, 0.24, math.sin(th) * r * far * 0.98)
		end
		for _, a in arms do
			local p, q = spot(a.arm, a.far), spot(a.arm, math.max(0.02, a.far - 1.15 / STEPS))
			a.part.Size = Vector3.new(r * 0.13 * a.far ^ 1.3 + 0.03, 0.06, (p - q).Magnitude)
			a.part.CFrame = CFrame.lookAt((p + q) / 2, q)
		end
		for _, k in slabs do
			local s = k.s * r * 0.17
			local lean = k.tilt + 0.08 * math.sin(t * 13 + k.phase)
			local cf = CFrame.new(pos) * CFrame.Angles(0, k.th, 0) * CFrame.new(0, s * 0.35, r * 1.04) * CFrame.Angles(-lean, k.yaw, 0)
			k.top.Size = Vector3.new(s * 1.25, s * 0.22, s * 1.3)
			k.top.CFrame = cf * CFrame.new(0, s * 0.3, 0)
			k.soil.Size = Vector3.new(s * 1.2, s * 0.5, s * 1.25)
			k.soil.CFrame = cf
		end
		for _, c in crumbs do
			local a = (t / c.every + c.off) % 1
			local far = r * 1.7 * (1 - a)
			local th = c.th + t * 1.5 + 5 * a * a
			c.part.Size = Vector3.one * c.s * (1 - a * 0.8)
			c.part.CFrame = CFrame.new(pos + Vector3.new(math.cos(th) * far, 0.3 + c.high * math.sin(a * math.pi), math.sin(th) * far)) * CFrame.Angles(t * 7, t * 5, 0)
		end
		if ctx.t >= nextBolt then
			nextBolt = ctx.t + 0.07
			local th = math.random() * 6.28
			local a = pos + Vector3.new(math.cos(th) * r, 0.4, math.sin(th) * r)
			Fx.bolt(ctx, a, a + Vector3.new(math.cos(th) * 2, 2 + math.random() * 3, math.sin(th) * 2) * (r / 6), "black", 0.16, 0.12)
		end
		return false
	end)
	return h
end

-- Pulls parts into the void. Long ones snap into pieces first. `time` is how long one piece takes;
-- the nearest go first.
function Void.swallow(ctx, h, parts: { BasePart }, time: number?)
	time = time or 1.2
	for _, part in parts do
		local size, cf = part.Size, part.CFrame
		local parent = part.Parent
		local axis = if size.X >= size.Y and size.X >= size.Z then "X" elseif size.Y >= size.Z then "Y" else "Z"
		local n = math.clamp(math.floor(size[axis] / 4), 1, 12)
		local dir = Vector3.new(if axis == "X" then 1 else 0, if axis == "Y" then 1 else 0, if axis == "Z" then 1 else 0)
		for i = 1, n do
			local piece = part:Clone()
			piece.Anchored = true
			piece.Size = size - dir * size * (1 - 1 / n)
			piece.CFrame = cf * CFrame.new(dir * size[axis] * ((i - 0.5) / n - 0.5))
			piece.Parent = ctx.folder
			local start, full = piece.CFrame, piece.Size
			local flat = Vector3.new(start.X - h.pos.X, 0, start.Z - h.pos.Z)
			local far, th0 = flat.Magnitude, math.atan2(flat.Z, flat.X)
			local wait = (far / 40 + start.Y / 60) * 0.7 + math.random() * 0.15
			local spin = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 14
			local t0 = ctx.t
			ctx:every(function()
				local t = ctx.t - t0 - wait
				if t < 0 then
					piece.CFrame = start + Vector3.new(math.random() - 0.5, 0, math.random() - 0.5) * 0.12
					return false
				end
				local a = math.clamp(t / time, 0, 1)
				local e = a * a
				-- (the hole may still be moving)
				flat = Vector3.new(start.X - h.pos.X, 0, start.Z - h.pos.Z)
				far, th0 = flat.Magnitude, math.atan2(flat.Z, flat.X)
				local th = th0 + 4.2 * e
				local y = start.Y * (1 - e) + 3 * math.sin(a * math.pi) - 1.2 * e
				piece.CFrame = CFrame.new(h.pos + Vector3.new(math.cos(th) * far * (1 - e), y, math.sin(th) * far * (1 - e)))
					* start.Rotation * CFrame.Angles(spin.X * e, spin.Y * e, spin.Z * e)
				piece.Size = full * (1 - 0.85 * math.max(0, a - 0.5) * 2)
				if a >= 1 then
					piece:Destroy()
					return true
				end
				return false
			end)
		end
		part.Parent = nil
		ctx:keep(function()
			part.Parent = parent
		end)
	end
end

return Void
