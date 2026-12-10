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

-- A jagged neon bolt from `from` to `to` that flickers out after `life` seconds. "black" is
-- black with a violet edge on both sides, so it shows at night too.
function Fx.bolt(ctx, from: Vector3, to: Vector3, color, width: number?, life: number?, kinks: number?)
	width = width or 0.25
	life = life or 0.14
	local c = Util.color(color or "lightning")
	local n = kinks or 7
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
	local function draw(shift: Vector3, w: number, col: Color3)
		for i = 1, n do
			local a, b = pts[i] + shift, pts[i + 1] + shift
			local seg = (b - a).Magnitude
			local p = Util.part({
				Name = "Bolt",
				Size = Vector3.new(w, w, seg + w),
				CFrame = CFrame.lookAt((a + b) / 2, b),
				Color = col,
				Material = Enum.Material.Neon,
				CastShadow = false,
				Parent = ctx.folder,
			})
			table.insert(parts, p)
		end
	end
	draw(Vector3.zero, width, c)
	if color == "black" then
		-- The edge sits beside the bolt as the camera sees it
		local edge = dir:Cross(workspace.CurrentCamera.CFrame.LookVector)
		edge = if edge.Magnitude > 0.01 then edge.Unit * width * 0.62 else side * width * 0.62
		draw(edge, width * 0.4, Util.COLORS.violet)
		draw(-edge, width * 0.4, Util.COLORS.violet)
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
	if color ~= "black" then
		Fx.bolt(ctx, top, at, "white", 0.25, 0.12)
	end
	Fx.burst(ctx, at, { color = if color == "black" then "violet" else color or "lightning", count = 25, speed = 18 })
end

-- Lightning crawling round someone's boots until the shot ends (or h.stop()). kind: "black"
-- or any colour. Works on avatars and footballers.
function Fx.cleats(ctx, actor, kind: string?, size: number?)
	kind = kind or "black"
	size = (size or 1) * actor.scale
	local feet = {}
	for _, name in { "LeftFoot", "RightFoot", "LeftBoot", "RightBoot" } do
		local f = actor.model:FindFirstChild(name)
		if f then
			table.insert(feet, f)
		end
	end
	local h = { alive = true }
	local holder = Util.part({ Name = "Cleats", Size = Vector3.new(2.2, 0.4, 1.6) * size, Transparency = 1, CastShadow = false, Parent = ctx.folder })
	emitter(holder, {
		Texture = SMOKE,
		Color = ColorSequence.new(if kind == "black" then Color3.fromRGB(20, 8, 32) else Util.color(kind)),
		LightEmission = 0,
		Rate = 22,
		Lifetime = NumberRange.new(0.5, 1),
		Speed = NumberRange.new(0.5, 1.5),
		Size = seq(0.9 * size, 2 * size),
		Transparency = seq(0.55, 1),
	})
	local light = Instance.new("PointLight")
	light.Color = if kind == "black" then Util.COLORS.violet else Util.color(kind)
	light.Range = 9 * size
	light.Brightness = 4
	light.Parent = holder
	local nextBolt = 0
	ctx:every(function()
		if not h.alive then
			return true
		end
		local mid = Vector3.zero
		for _, f in feet do
			mid += f.Position / #feet
		end
		holder.CFrame = CFrame.new(mid)
		light.Brightness = 2 + 4 * math.random()
		if ctx.t >= nextBolt then
			nextBolt = ctx.t + 0.07
			for _, f in feet do
				-- A jagged coil winding up round the boot, and now and then a spark along the ground
				local th = math.random() * 6.28
				local p
				for i = 0, 7 do
					local angle = th + i * 1.25
					local out = 0.78 + math.random() * 0.22
					local q = f.Position + Vector3.new(math.cos(angle) * out, -0.1 + i * 0.16 + math.random() * 0.15, math.sin(angle) * (out + 0.15)) * size
					if p then
						Fx.bolt(ctx, p, q, kind, 0.085 * size, 0.12, 2)
					end
					p = q
				end
				if math.random() < 0.6 then
					local a = f.Position + Vector3.new(math.cos(th), -0.05, math.sin(th)) * 0.9 * size
					Fx.bolt(ctx, a, a + Vector3.new(math.cos(th), 0.1, math.sin(th)) * (1 + math.random()) * size, kind, 0.09 * size, 0.12, 4)
				end
			end
		end
		return false
	end)
	function h.stop()
		h.alive = false
		holder:Destroy()
	end
	ctx:keep(h.stop)
	return h
end

------------------------------------------------------------------------
-- Auras
------------------------------------------------------------------------

-- kind: any colour name ("gold", "purple"...), "rainbow", "lightning", "goat" (rainbow and
-- lightning together), "whitegold" (white flames with gold edges: Penaldo), "ice" (the same in sky blue: the sister) or "grey" (dull
-- dust, no glow).
-- opts.size scales the flames, opts.bolts adds lightning to any kind.
function Fx.aura(ctx, actor, kind: string, opts)
	opts = opts or {}
	local size = (opts.size or 1) * actor.scale
	local rainbow = kind == "rainbow" or kind == "goat"
	local bolts = kind == "lightning" or kind == "goat" or opts.bolts
	local dull = kind == "grey"
	local whitegold = kind == "whitegold" or kind == "ice"
	local color = if kind == "ice" then Util.COLORS.cyan elseif whitegold then Util.COLORS.gold elseif rainbow then Util.COLORS.white elseif kind == "lightning" then Util.COLORS.lightning else Util.color(kind)
	local cs = if rainbow then Util.RAINBOW elseif whitegold then ColorSequence.new(Util.COLORS.white, color) else ColorSequence.new(color)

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
			Rate = if whitegold then 30 else 55,
			Lifetime = NumberRange.new(0.35, 0.7),
			Speed = NumberRange.new(3, 6),
			EmissionDirection = Enum.NormalId.Top,
			SpreadAngle = Vector2.new(12, 12),
			Size = seq(2.2 * size, 0.6 * size),
			Transparency = seq(if whitegold then 0.7 else 0.35, 1),
			LockedToPart = false,
		})
		local light = Instance.new("PointLight")
		light.Color = color
		light.Range = 16 * (opts.size or 1)
		light.Brightness = if whitegold then 0.6 else 3
		light.Parent = holder
		h.light = light
	end

	actor:setGlow(if dull then nil elseif rainbow then "rainbow" else color)
	if whitegold and actor.hl then
		actor.hl.FillTransparency = 0.88 -- white clothes wash out under more
	end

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

-- Broken pieces flying out and falling to the ground. opts: color, count, speed, size, material,
-- clear (transparency), up (extra upward speed)
function Fx.shards(ctx, pos: Vector3, opts)
	local floor = ctx.origin.Y
	local list = {}
	for i = 1, opts.count or 24 do
		local s = (opts.size or 0.7) * (0.5 + math.random())
		local p = Util.part({
			Name = "Shard",
			ClassName = if opts.sharp then "WedgePart" else "Part",
			Size = if opts.sharp then Vector3.new(0.08, s, s * 0.8) else Vector3.new(s, s * 0.8, s * 0.9),
			CFrame = CFrame.new(pos),
			Color = Util.color(if type(opts.color) == "table" then opts.color[i % #opts.color + 1] else opts.color),
			Material = opts.material or Enum.Material.SmoothPlastic,
			Transparency = opts.clear or 0,
			CastShadow = false,
			Parent = ctx.folder,
		})
		local dir = Vector3.new(math.random() - 0.5, math.random() * 0.8 - 0.1, math.random() - 0.5).Unit
		list[i] = {
			part = p,
			at = pos + dir * (opts.spread or 0.5),
			v = dir * (opts.speed or 22) * (0.5 + math.random() * 0.7) + Vector3.new(0, opts.up or 8, 0) + (opts.push or Vector3.zero),
			spin = Vector3.new(math.random(), math.random(), math.random()) * 12,
		}
	end
	local t0 = ctx.t
	ctx:every(function()
		local t = ctx.t - t0
		for _, x in list do
			local y = x.at.Y + x.v.Y * t - 30 * t * t
			local k = t
			if y < floor + 0.15 then
				-- (stops where it lands)
				k = x.k or t
				x.k = k
				y = floor + 0.15
			end
			x.part.CFrame = CFrame.new(x.at.X + x.v.X * k, y, x.at.Z + x.v.Z * k) * CFrame.Angles(x.spin.X * k, x.spin.Y * k, x.spin.Z * k)
		end
		return false
	end)
end

-- The picture breaks up: coloured bars jump about for `time` seconds
function Fx.glitch(ctx, time: number, count: number?)
	local pg = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local gui = Instance.new("ScreenGui")
	gui.IgnoreGuiInset = true
	gui.ScreenInsets = Enum.ScreenInsets.None
	gui.DisplayOrder = 4
	gui.Parent = pg
	ctx:keep(gui)
	local bars = {}
	local colors = { Color3.fromRGB(0, 255, 255), Color3.fromRGB(255, 0, 90), Color3.new(1, 1, 1), Color3.fromRGB(80, 255, 120) }
	for i = 1, count or 14 do
		local b = Instance.new("Frame")
		b.BorderSizePixel = 0
		b.BackgroundColor3 = colors[i % #colors + 1]
		b.Parent = gui
		bars[i] = b
	end
	local t0, nextT = ctx.t, 0
	ctx:every(function()
		if ctx.t - t0 >= time then
			gui:Destroy()
			return true
		end
		if ctx.t >= nextT then
			nextT = ctx.t + 0.05
			for _, b in bars do
				b.Visible = math.random() < 0.6
				b.Size = UDim2.fromScale(0.04 + math.random() * 0.25, 0.004 + math.random() ^ 3 * 0.05)
				b.Position = UDim2.fromScale(0.3 + math.random() * 0.35, math.random())
				b.BackgroundTransparency = 0.15 + math.random() * 0.5
			end
		end
		return false
	end)
end

-- Both feet of an avatar or a footballer
function Fx.feet(actor): (BasePart, BasePart)
	local m = actor.model
	return m:FindFirstChild("LeftFoot") or m:FindFirstChild("LeftBoot"), m:FindFirstChild("RightFoot") or m:FindFirstChild("RightBoot")
end

-- Golden (or any colour) boots over the ones they wear
function Fx.boots(ctx, actor, color, glow: boolean?)
	local l, r = Fx.feet(actor)
	for _, foot in { l, r } do
		local shell = Util.part({ Name = "Boot", Size = Vector3.new(foot.Size.X * 1.14, math.max(foot.Size.Y * 1.5, 0.5), foot.Size.Z * 1.14), Color = if glow then Color3.fromRGB(255, 176, 20) else Util.color(color or "gold"), Reflectance = 0.08, Parent = ctx.folder })
		local cuff = Util.part({ Name = "Boot", Size = Vector3.new(foot.Size.X * 1.2, 0.16, foot.Size.Z * 1.2), Color = Color3.fromRGB(255, 244, 200), Material = Enum.Material.Neon, Parent = ctx.folder })
		local light = Instance.new("PointLight")
		light.Color = Util.color(color or "gold")
		light.Range = 6
		light.Brightness = 0.7
		light.Parent = shell
		ctx:every(function()
			local cf = foot.CFrame * CFrame.new(0, (shell.Size.Y - foot.Size.Y) / 2, 0)
			shell.CFrame = cf
			cuff.CFrame = cf * CFrame.new(0, shell.Size.Y / 2, 0)
			return false
		end)
	end
	emitter(l, { Texture = SPARKLE, Color = ColorSequence.new(Util.color(color or "gold")), Rate = 14, Lifetime = NumberRange.new(0.5, 0.9), Speed = NumberRange.new(1, 3), SpreadAngle = Vector2.new(180, 180), Size = seq(0.45, 0), LightEmission = 1 })
end

-- The face turns angry: glowing eyes, slanted brows, a hard mouth
function Fx.eyes(ctx, actor, color)
	local head = actor.model:FindFirstChild("Head")
	local s = head.Size
	for _, d in head:GetChildren() do
		if d:IsA("Decal") then
			d.Transparency = 1
		end
	end
	local function bit(x, y, w, h, tilt, c, neon)
		local p = Util.part({ Name = "Eye", Size = Vector3.new(s.X * w, s.Y * h, 0.12), Color = c, Material = if neon then Enum.Material.Neon else Enum.Material.SmoothPlastic, CastShadow = false, Parent = ctx.folder })
		ctx:every(function()
			p.CFrame = head.CFrame * CFrame.new(x * s.X, y * s.Y, -s.Z / 2 - 0.04) * CFrame.Angles(0, 0, tilt)
			return false
		end)
		return p
	end
	local DARK = Color3.fromRGB(25, 14, 18)
	for _, side in { -1, 1 } do
		local eye = bit(side * 0.2, 0.1, 0.2, 0.13, side * 0.2, Util.color(color or "red"), true)
		local light = Instance.new("PointLight")
		light.Color = Util.color(color or "red")
		light.Range = 2 * actor.scale
		light.Brightness = 0.35
		light.Parent = eye
		bit(side * 0.2, 0.23, 0.3, 0.08, side * 0.38, DARK)
	end
	bit(0, -0.24, 0.42, 0.07, 0, DARK)
end

-- Dollar bills float up from where() and spin away
function Fx.cash(ctx, where, o)
	local t0, nextT = ctx.t, 0
	local size, up = o.size or 1, o.up or 6
	ctx:every(function()
		if ctx.t - t0 > o.time then
			return true
		end
		if ctx.t < nextT then
			return false
		end
		nextT = ctx.t + (o.every or 0.2)
		local bill = Util.part({ Name = "Bill", Size = Vector3.new(1.5, 0.8, 0.06) * size, Color = Color3.fromRGB(70, 205, 95), CastShadow = false, Parent = ctx.folder })
		for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
			local gui = Instance.new("SurfaceGui")
			gui.Face = face
			gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
			gui.PixelsPerStud = 70 / size
			gui.LightInfluence = 0
			gui.Parent = bill
			local l = Instance.new("TextLabel")
			l.Size = UDim2.fromScale(1, 1)
			l.BackgroundColor3 = Color3.fromRGB(70, 205, 95)
			l.BorderSizePixel = 6
			l.BorderColor3 = Color3.fromRGB(210, 255, 215)
			l.Text = "$"
			l.TextSize = 54
			l.FontFace = Font.new("rbxasset://fonts/families/FredokaOne.json")
			l.TextColor3 = Color3.new(1, 1, 1)
			l.Parent = gui
		end
		local from = where() + Vector3.new(math.random() * 3 - 1.5, 0, math.random() * 3 - 1.5) * (o.spread or 1)
		local born, turn, drift = ctx.t, math.random() * 6, Vector3.new(math.random() - 0.5, 0, math.random() - 0.5) * 3
		ctx:every(function()
			local a = (ctx.t - born) / 1.3
			bill.CFrame = CFrame.new(from + drift * a + Vector3.new(0, up * Util.ease("out", a), 0)) * CFrame.Angles(0.35 * math.sin(a * 9), turn + a * 5, 0.3 * math.sin(a * 7 + 1))
			if a >= 1 then
				bill:Destroy()
			end
			return a >= 1
		end)
		return false
	end)
end

-- Jagged glowing cracks running out over the ground
function Fx.crack(ctx, pos: Vector3, o)
	local color, size, time = Util.color(o.color or "cyan"), o.size or 16, o.time or 0.6
	local rng = Random.new(o.seed or 5)
	local t0, pieces = ctx.t, {}
	local arms = o.arms or 9
	for k = 1, arms do
		local dir = k / arms * 6.283 + rng:NextNumber(-0.25, 0.25)
		local at = pos + Vector3.new(0, 0.12, 0)
		local steps = 6
		for j = 1, steps do
			local bend = dir + rng:NextNumber(-0.65, 0.65)
			local len = size / steps * rng:NextNumber(0.75, 1.25)
			local to = at + Vector3.new(math.cos(bend), 0, math.sin(bend)) * len
			table.insert(pieces, { at, to, j / steps, (1.1 - j / steps) * (o.width or 0.9) + 0.12 })
			at = to
		end
	end
	ctx:every(function()
		local a = (ctx.t - t0) / time
		for i = #pieces, 1, -1 do
			local p = pieces[i]
			if a >= p[3] - 0.15 then
				for j, look in { { 1, color }, { 1.9, Color3.fromRGB(6, 10, 18) } } do
					Util.part({ Name = "Crack", Size = Vector3.new(p[4] * look[1], 0.1, (p[2] - p[1]).Magnitude + p[4] * 0.6), CFrame = CFrame.lookAt((p[1] + p[2]) / 2 - Vector3.new(0, (j - 1) * 0.06, 0), p[2]), Color = look[2], Material = if j == 1 then Enum.Material.Neon else Enum.Material.SmoothPlastic, CastShadow = false, Parent = ctx.folder })
				end
				table.remove(pieces, i)
			end
		end
		return #pieces == 0
	end)
end

-- Beams of light bursting out of a point
function Fx.rays(ctx, pos: Vector3, o)
	local color, size, time = Util.color(o.color or "cyan"), o.size or 26, o.time or 1
	local rng = Random.new(8)
	local t0, rays = ctx.t, {}
	for i = 1, o.count or 16 do
		local dir = Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(0.15, 1.1), rng:NextNumber(-0.6, 0.6)).Unit
		rays[i] = { Util.part({ Name = "Ray", Size = Vector3.one * 0.1, Color = color:Lerp(Color3.new(1, 1, 1), 0.35), Material = Enum.Material.Neon, Transparency = 0.45, CastShadow = false, Parent = ctx.folder }), dir, rng:NextNumber(0.25, 0.9), rng:NextNumber(0, 0.35) }
	end
	ctx:every(function()
		local a = (ctx.t - t0) / time
		for _, r in rays do
			local g = Util.ease("out", math.clamp((a - r[4]) * 2, 0, 1))
			local w = r[3] * (0.8 + 0.4 * math.sin(ctx.t * 20 + r[3] * 30))
			r[1].Size = Vector3.new(w, w, math.max(size * g, 0.05))
			r[1].CFrame = CFrame.lookAt(pos + r[2] * size * g / 2, pos + r[2] * size * 2)
			r[1].Transparency = if a < 0.8 then 0.45 else 0.45 + 0.55 * math.clamp((a - 0.8) * 5, 0, 1)
		end
		if a >= 1 then
			for _, r in rays do
				r[1]:Destroy()
			end
		end
		return a >= 1
	end)
end

-- Thick smoke around a spot for `time` seconds, then it clears
function Fx.smoke(ctx, pos: Vector3, o)
	local color, size = Util.color(o.color or "cyan"), o.size or 8
	local holder = Util.part({ Name = "Smoke", Size = Vector3.new(size * 1.6, 1, size), Position = pos + Vector3.new(0, 1, 0), Transparency = 1, CastShadow = false, Parent = ctx.folder })
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = "rbxasset://textures/particles/smoke_main.dds"
	pe.Color = ColorSequence.new(color:Lerp(Color3.new(1, 1, 1), 0.2))
	pe.LightEmission = 0.35
	pe.LightInfluence = 0.3
	pe.Rate = o.rate or 70
	pe.Lifetime = NumberRange.new(0.8, 1.4)
	pe.Speed = NumberRange.new(2, 6)
	pe.SpreadAngle = Vector2.new(70, 70)
	pe.RotSpeed = NumberRange.new(-40, 40)
	pe.Rotation = NumberRange.new(0, 360)
	pe.Size = NumberSequence.new(size * 0.5, size * 1.1)
	pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.15, 0.25), NumberSequenceKeypoint.new(0.7, 0.45), NumberSequenceKeypoint.new(1, 1) })
	pe.Parent = holder
	pe:Emit(o.start or 25)
	ctx:after(o.time or 1.5, function()
		pe.Enabled = false
	end)
end

return Fx
