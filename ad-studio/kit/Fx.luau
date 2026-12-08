-- Visual effects: auras, lightning, shockwave rings, light pillars, bursts, trails and
-- screen flashes. Everything is client-side and registered with the shot's context, so it
-- is cleaned up when the shot ends.
local Players = game:GetService("Players")

local Util = require(script.Parent.Util)

local Fx = {}

local SPARKLE = "rbxasset://textures/particles/sparkles_main.dds"
local FIRE = "rbxasset://textures/particles/fire_main.dds"
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"

local function seq(a, b)
	return NumberSequence.new({ NumberSequenceKeypoint.new(0, a), NumberSequenceKeypoint.new(1, b) })
end

local function emitter(parent, props)
	local pe = Instance.new("ParticleEmitter")
	pe.LightEmission = 1
	pe.LightInfluence = 0
	for k, v in props do
		pe[k] = v
	end
	pe.Parent = parent
	return pe
end

------------------------------------------------------------------------
-- Lightning
------------------------------------------------------------------------

-- A jagged neon bolt from `from` to `to` that flickers out after `life` seconds
function Fx.bolt(ctx, from: Vector3, to: Vector3, color, width: number?, life: number?)
	width = width or 0.25
	life = life or 0.14
	local c = Util.color(color or "lightning")
	local n = 7
	local dir = to - from
	local len = dir.Magnitude
	if len < 0.01 then
		return
	end
	local side = dir:Cross(Vector3.yAxis)
	if side.Magnitude < 0.01 then
		side = Vector3.xAxis
	end
	side = side.Unit
	local up = side:Cross(dir.Unit)
	local pts = { from }
	for i = 1, n - 1 do
		local jitter = (side * (math.random() - 0.5) + up * (math.random() - 0.5)) * len * 0.22
		table.insert(pts, from + dir * (i / n) + jitter)
	end
	table.insert(pts, to)
	local parts = {}
	for i = 1, n do
		local a, b = pts[i], pts[i + 1]
		local seg = (b - a).Magnitude
		local p = Util.part({
			Name = "Bolt",
			Size = Vector3.new(width, width, seg + width),
			CFrame = CFrame.lookAt((a + b) / 2, b),
			Color = c,
			Material = Enum.Material.Neon,
			CastShadow = false,
			Parent = ctx.folder,
		})
		table.insert(parts, p)
	end
	local t0 = ctx.t
	ctx:every(function()
		local a = (ctx.t - t0) / life
		if a >= 1 then
			for _, p in parts do
				p:Destroy()
			end
			return true
		end
		for _, p in parts do
			p.Transparency = if math.random() < 0.25 then 0.7 else a * 0.6
		end
		return false
	end)
end

-- A bolt from the sky down to a point, with a flash of light where it lands
function Fx.strike(ctx, at: Vector3, color, height: number?)
	local top = at + Vector3.new((math.random() - 0.5) * 12, height or 60, (math.random() - 0.5) * 12)
	Fx.bolt(ctx, top, at, color, 0.6, 0.18)
	Fx.bolt(ctx, top, at, "white", 0.25, 0.12)
	Fx.burst(ctx, at, { color = color or "lightning", count = 25, speed = 18 })
end

------------------------------------------------------------------------
-- Auras
------------------------------------------------------------------------

-- kind: any colour name ("gold", "purple"...), "rainbow", "lightning", "goat" (rainbow and
-- lightning together) or "grey" (dull dust, no glow).
-- opts.size scales the flames, opts.bolts adds lightning to any kind.
function Fx.aura(ctx, actor, kind: string, opts)
	opts = opts or {}
	local size = (opts.size or 1) * actor.scale
	local rainbow = kind == "rainbow" or kind == "goat"
	local bolts = kind == "lightning" or kind == "goat" or opts.bolts
	local dull = kind == "grey"
	local color = if rainbow then Util.COLORS.white elseif kind == "lightning" then Util.COLORS.lightning else Util.color(kind)
	local cs = if rainbow then Util.RAINBOW else ColorSequence.new(color)

	local holder = Util.part({
		Name = "Aura",
		Size = Vector3.new(2.4, 4.6, 1.4) * actor.scale,
		Transparency = 1,
		CastShadow = false,
		CFrame = actor:centerCF(),
		Parent = ctx.folder,
	})
	local h = { holder = holder, alive = true }

	if dull then
		emitter(holder, {
			Texture = SMOKE,
			Color = ColorSequence.new(Color3.fromRGB(150, 150, 150)),
			LightEmission = 0,
			Rate = 6,
			Lifetime = NumberRange.new(1, 1.6),
			Speed = NumberRange.new(0.5, 1),
			Size = seq(1.2 * size, 2.5 * size),
			Transparency = seq(0.6, 1),
		})
	else
		emitter(holder, {
			Texture = SPARKLE,
			Color = cs,
			Rate = 40 * (opts.size or 1),
			Lifetime = NumberRange.new(0.6, 1.2),
			Speed = NumberRange.new(1, 3),
			SpreadAngle = Vector2.new(180, 180),
			Acceleration = Vector3.new(0, 5, 0),
			Size = seq(0.6 * size, 0),
		})
		emitter(holder, {
			Texture = FIRE,
			Color = cs,
			Rate = 55,
			Lifetime = NumberRange.new(0.35, 0.7),
			Speed = NumberRange.new(3, 6),
			EmissionDirection = Enum.NormalId.Top,
			SpreadAngle = Vector2.new(12, 12),
			Size = seq(2.2 * size, 0.6 * size),
			Transparency = seq(0.35, 1),
			LockedToPart = false,
		})
		local light = Instance.new("PointLight")
		light.Color = color
		light.Range = 16 * (opts.size or 1)
		light.Brightness = 3
		light.Parent = holder
		h.light = light
	end

	actor:setGlow(if dull then nil elseif rainbow then "rainbow" else color)

	local nextBolt = 0
	ctx:every(function()
		if not h.alive then
			return true
		end
		local cf = actor:centerCF()
		holder.CFrame = cf
		if rainbow and h.light then
			h.light.Color = Util.rainbowAt(ctx.t, 1.5)
		end
		if bolts and ctx.t >= nextBolt then
			nextBolt = ctx.t + 0.06 + math.random() * 0.12
			local s = actor.scale
			local a = cf.Position + Vector3.new((math.random() - 0.5) * 4, 2.6 + math.random() * 1.5, (math.random() - 0.5) * 4) * s
			local b = cf.Position + Vector3.new((math.random() - 0.5) * 5, -2.5, (math.random() - 0.5) * 5) * s
			Fx.bolt(ctx, a, b, if rainbow then Util.rainbowAt(ctx.t * 3) else "lightning", 0.18 * s, 0.1)
		end
		return false
	end)

	function h.stop()
		if h.alive then
			h.alive = false
			holder:Destroy()
			actor:setGlow(nil)
		end
	end
	ctx:keep(h.stop)
	return h
end

------------------------------------------------------------------------
-- Rings, pillars, bursts
------------------------------------------------------------------------

-- Expanding ring on the ground (or facing `opts.cf` if given).
-- opts: color ("rainbow" works), size (end radius), time, thickness
function Fx.shockwave(ctx, pos: Vector3, opts)
	opts = opts or {}
	local size = opts.size or 25
	local time = opts.time or 0.6
	local thick = opts.thickness or 0.7
	local rainbow = opts.color == "rainbow"
	local color = if rainbow then Util.COLORS.white else Util.color(opts.color or "white")
	local base = opts.cf or CFrame.new(pos + Vector3.new(0, 0.3, 0))
	local n = 36
	local segs = {}
	for i = 1, n do
		segs[i] = Util.part({
			Name = "Ring",
			Size = Vector3.new(1, thick, thick),
			Color = if rainbow then Color3.fromHSV(i / n, 0.8, 1) else color,
			Material = Enum.Material.Neon,
			CastShadow = false,
			CFrame = base,
			Parent = ctx.folder,
		})
	end
	local disc = Util.part({
		Name = "RingDisc",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.15, 1, 1),
		Color = color,
		Material = Enum.Material.Neon,
		Transparency = 0.7,
		CastShadow = false,
		CFrame = base * CFrame.Angles(0, 0, math.pi / 2),
		Parent = ctx.folder,
	})
	local t0 = ctx.t
	ctx:every(function()
		local a = (ctx.t - t0) / time
		if a >= 1 then
			for _, p in segs do
				p:Destroy()
			end
			disc:Destroy()
			return true
		end
		local r = math.max(0.5, size * Util.ease("out", a))
		local segLen = 2 * math.pi * r / n * 1.15
		local tr = a ^ 1.6
		for i, p in segs do
			local th = (i / n) * 2 * math.pi
			p.Size = Vector3.new(segLen, thick * (1 - a * 0.5), thick)
			p.CFrame = base * CFrame.Angles(0, th, 0) * CFrame.new(0, 0, r)
			p.Transparency = tr
		end
		disc.Size = Vector3.new(0.15, r * 2, r * 2)
		disc.Transparency = 0.75 + 0.25 * a
		return false
	end)
end

-- Tall beam of light that flares and fades
function Fx.pillar(ctx, pos: Vector3, opts)
	opts = opts or {}
	local height = opts.height or 70
	local radius = opts.radius or 3
	local time = opts.time or 0.9
	local rainbow = opts.color == "rainbow"
	local p = Util.part({
		Name = "Pillar",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(height, radius * 2, radius * 2),
		CFrame = CFrame.new(pos + Vector3.new(0, height / 2, 0)) * CFrame.Angles(0, 0, math.pi / 2),
		Color = if rainbow then Util.COLORS.white else Util.color(opts.color),
		Material = Enum.Material.Neon,
		CastShadow = false,
		Parent = ctx.folder,
	})
	local t0 = ctx.t
	ctx:every(function()
		local a = (ctx.t - t0) / time
		if a >= 1 then
			p:Destroy()
			return true
		end
		local w = radius * 2 * (if a < 0.15 then a / 0.15 else 1 - (a - 0.15) / 0.85 * 0.8)
		p.Size = Vector3.new(height, w, w)
		p.Transparency = a ^ 2
		if rainbow then
			p.Color = Util.rainbowAt(ctx.t * 2)
		end
		return false
	end)
end

-- One-off spray of particles. opts: color ("rainbow" ok), count, speed, size, texture, life
function Fx.burst(ctx, pos: Vector3, opts)
	opts = opts or {}
	local holder = Util.part({
		Name = "Burst",
		Size = Vector3.new(1, 1, 1),
		Transparency = 1,
		CFrame = CFrame.new(pos),
		Parent = ctx.folder,
	})
	local pe = emitter(holder, {
		Texture = opts.texture or SPARKLE,
		Color = if opts.color == "rainbow" then Util.RAINBOW else ColorSequence.new(Util.color(opts.color)),
		Rate = 0,
		Lifetime = NumberRange.new((opts.life or 0.9) * 0.6, opts.life or 0.9),
		Speed = NumberRange.new((opts.speed or 20) * 0.4, opts.speed or 20),
		SpreadAngle = Vector2.new(180, 180),
		Drag = 3,
		Size = seq(opts.size or 1.2, 0),
		Transparency = seq(0, 0.6),
		LightEmission = if opts.dull then 0 else 1,
	})
	pe:Emit(opts.count or 40)
	task.delay((opts.life or 0.9) + 0.2, function()
		holder:Destroy()
	end)
end

-- Grey puff of smoke (something appears, unimpressively)
function Fx.poof(ctx, pos: Vector3, color)
	Fx.burst(ctx, pos + Vector3.new(0, 2, 0), {
		texture = SMOKE,
		color = color or "grey",
		count = 18,
		speed = 8,
		size = 4,
		life = 1.1,
		dull = true,
	})
end

------------------------------------------------------------------------
-- Trails and screen flashes
------------------------------------------------------------------------

-- kind: colour name, "rainbow", "fire" or "lightning". width in studs.
function Fx.trail(ctx, part: BasePart, kind: string?, width: number?, life: number?)
	width = width or part.Size.Y
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, width / 2, 0)
	a0.Parent = part
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, -width / 2, 0)
	a1.Parent = part
	local tr = Instance.new("Trail")
	tr.Attachment0 = a0
	tr.Attachment1 = a1
	tr.Lifetime = life or 0.45
	tr.LightEmission = 1
	tr.LightInfluence = 0
	tr.FaceCamera = true
	tr.WidthScale = seq(1, 0.1)
	tr.Transparency = seq(0.1, 1)
	if kind == "rainbow" then
		tr.Color = Util.RAINBOW
	elseif kind == "fire" then
		tr.Color = ColorSequence.new(Color3.fromRGB(255, 240, 120), Color3.fromRGB(255, 80, 20))
		emitter(part, {
			Texture = FIRE,
			Color = tr.Color,
			Rate = 80,
			Lifetime = NumberRange.new(0.25, 0.5),
			Speed = NumberRange.new(0, 1),
			Size = seq(width * 1.4, 0.2),
			Transparency = seq(0.2, 1),
		})
	else
		tr.Color = ColorSequence.new(Util.color(kind or "white"))
	end
	tr.Parent = part
	if kind == "lightning" or kind == "rainbow" then
		local nextBolt = 0
		ctx:every(function()
			if not part.Parent then
				return true
			end
			if ctx.t >= nextBolt then
				nextBolt = ctx.t + 0.05
				local p = part.Position
				local off = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * width * 4
				Fx.bolt(ctx, p, p + off, if kind == "rainbow" then Util.rainbowAt(ctx.t * 4) else "lightning", width * 0.15, 0.1)
			end
			return false
		end)
	end
	return tr
end

local flashGui
function Fx.flash(color, time: number?)
	local pg = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	if not pg then
		return
	end
	if not flashGui or not flashGui.Parent then
		flashGui = Instance.new("ScreenGui")
		flashGui.Name = "AdFlash"
		flashGui.IgnoreGuiInset = true
		flashGui.ScreenInsets = Enum.ScreenInsets.None
		flashGui.DisplayOrder = 5
		flashGui.Parent = pg
	end
	local f = Instance.new("Frame")
	f.Size = UDim2.fromScale(1, 1)
	f.BorderSizePixel = 0
	f.BackgroundColor3 = Util.color(color or "white")
	f.Parent = flashGui
	local t0 = os.clock()
	time = time or 0.35
	task.spawn(function()
		while true do
			local a = (os.clock() - t0) / time
			if a >= 1 then
				break
			end
			f.BackgroundTransparency = a ^ 0.6
			task.wait()
		end
		f:Destroy()
	end)
end

return Fx
