-- Props. `kind` in the spec picks one (default "ball").
--   ball  looks like the game's ball: white with 12 dark pentagons (BallLook).
--         at (set-relative ground point under the ball), size (default 2), glow (bright neon
--         ball with a light, for space shots), color, look = "rusted" (old, brown, flaking),
--         "glitched" (golden, flickering: the rebirth ball), "rock" (a boulder) or "meteor" (black rock on fire)
--   broom   at, by = "pessi" (swept by them)
--   planet  at, size, color, look = "earth", ring = colour
--   food    a plate held by someone: by, look = "steak" or "dirt"
--   plot    a player's plot: at, color, width, depth, pads = { spots for the squad }
--   dummies the free-kick wall: at          potion  the Luck Potion: at, size
--   barrier the sky's glass ceiling, for a ball to smash through ("explode"): at
--   clouds  puffy clouds around an upright line: at (its foot), height, count, radius
--   party   coloured lights, confetti and speakers across the town street: at
local BallLook = require(script.Parent.BallLook)
local Util = require(script.Parent.Util)

local Props = {}

local Prop = {}
Prop.__index = Prop

function Prop:aimPoint(): Vector3
	return self.part.Position
end

function Prop:position(): Vector3
	return self.part.Position
end

function Prop:destroy()
	if not self.gone then
		(self.model or self.part):Destroy()
	end
end

-- Lumps on a boulder; on a meteor they glow, and it burns
local function rocky(ball: BasePart, size: number, burning: boolean)
	local rng = Random.new(math.floor(size * 10))
	for i = 1, if burning then 30 else 14 do
		local dir = Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(-1, 1), rng:NextNumber(-1, 1)).Unit
		local hot = burning and i % 2 == 0
		local s = size * (if hot then rng:NextNumber(0.12, 0.22) else rng:NextNumber(0.3, 0.46))
		local p = Util.part({
			Name = "Lump",
			Size = Vector3.new(s, s * 0.8, s * 0.5),
			CFrame = CFrame.lookAt(ball.Position + dir * size * (if hot then 0.47 else 0.36), ball.Position) * CFrame.Angles(0, 0, i),
			Color = Util.color(if hot then "orange" elseif burning then "coal" else "rockDark"),
			Material = if hot then Enum.Material.Neon else Enum.Material.Slate,
			Parent = ball,
		})
		p.Anchored = false
		p.Massless = true
		local w = Instance.new("WeldConstraint")
		w.Part0 = ball
		w.Part1 = p
		w.Parent = p
	end
	if burning then
		for _, f in { { Color3.fromRGB(255, 120, 20), 0.9, 40 }, { Color3.fromRGB(255, 220, 90), 0.5, 30 } } do
			local pe = Instance.new("ParticleEmitter")
			pe.Texture = "rbxasset://textures/particles/fire_main.dds"
			pe.Color = ColorSequence.new(f[1])
			pe.LightEmission = 0.9
			pe.Rate = f[3]
			pe.Lifetime = NumberRange.new(0.35, 0.7)
			pe.Speed = NumberRange.new(2, 5)
			pe.EmissionDirection = Enum.NormalId.Top
			pe.SpreadAngle = Vector2.new(60, 60)
			pe.Acceleration = Vector3.new(0, 12, 0)
			pe.Size = NumberSequence.new(size * f[2], 0)
			pe.Transparency = NumberSequence.new(0.2, 1)
			pe.Parent = ball
		end
		local light = Instance.new("PointLight")
		light.Color = Color3.fromRGB(255, 140, 50)
		light.Range = size * 5
		light.Brightness = 2
		light.Parent = ball
	end
end

function Props.ball(ctx, name: string, spec)
	local size = spec.size or 2
	local rusted = spec.look == "rusted"
	local rock = spec.look == "rock" or spec.look == "meteor"
	local at = ctx:at(spec.at or Vector3.zero) + Vector3.new(0, size / 2, 0)
	local ball = Util.part({
		Name = name,
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(size, size, size),
		Color = if rusted then Color3.fromRGB(176, 98, 56) elseif rock then Util.color(if spec.look == "rock" then "rock" else "coal") else Util.color(spec.color or "white"),
		Material = if spec.glow then Enum.Material.Neon elseif rusted then Enum.Material.CorrodedMetal elseif rock then Enum.Material.Slate else Enum.Material.SmoothPlastic,
		CFrame = CFrame.new(at),
		Parent = ctx.folder,
	})
	if spec.glow then
		local light = Instance.new("PointLight")
		light.Range = size * 6
		light.Brightness = 4
		light.Parent = ball
	end
	if rock then
		rocky(ball, size, spec.look == "meteor")
	else
		BallLook.Dress(ball, "full")
	end
	if rusted then
		for _, p in ball:GetChildren() do
			if p:IsA("BasePart") then
				p.Color = Color3.fromRGB(70, 36, 24)
				p.Material = Enum.Material.CorrodedMetal
			end
		end
		-- Flakes falling off
		local pe = Instance.new("ParticleEmitter")
		pe.Texture = "rbxasset://textures/particles/smoke_main.dds"
		pe.Color = ColorSequence.new(Util.COLORS.rust)
		pe.LightEmission = 0.2
		pe.Rate = 10
		pe.Lifetime = NumberRange.new(0.5, 0.9)
		pe.Speed = NumberRange.new(0.3, 0.8)
		pe.SpreadAngle = Vector2.new(180, 180)
		pe.Acceleration = Vector3.new(0, -5, 0)
		pe.Size = NumberSequence.new(0.14 * size)
		pe.Parent = ball
	end
	if spec.look == "glitched" then
		local gold = Util.COLORS.gold
		ball.Color, ball.Reflectance = gold, 0.12
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness = gold, size * 6, 2.5
		light.Parent = ball
		local ghosts = {}
		for i, c in { Color3.fromRGB(0, 255, 230), Color3.fromRGB(255, 40, 140) } do
			ghosts[i] = Util.part({ Name = "Ghost", Shape = Enum.PartType.Ball, Size = Vector3.one * size * 1.06, Color = c, Material = Enum.Material.Neon, Transparency = 1, CastShadow = false, Parent = ctx.folder })
		end
		local nextT = 0
		ctx:every(function()
			if not ball.Parent then
				return true
			end
			if ctx.t >= nextT then
				nextT = ctx.t + 0.05 + math.random() * 0.09
				local on = math.random() < 0.55
				ball.Color = if on and math.random() < 0.4 then Color3.fromRGB(255, 245, 190) else gold
				for i, g in ghosts do
					g.Transparency = if on then 0.45 else 1
					g.CFrame = ball.CFrame + Vector3.new((i * 2 - 3) * (0.1 + math.random() * 0.3), math.random() * 0.3 - 0.15, 0.1) * size
				end
			end
			return false
		end)
	end
	return setmetatable({ kind = "prop", name = name, part = ball, size = size, look = spec.look }, Prop)
end

function Props.sign(ctx, name: string, spec)
	local s = spec.size or 1
	local model = Instance.new("Model")
	model.Name = name
	local cf = CFrame.new(ctx:at(spec.at or Vector3.zero)) * CFrame.Angles(0, math.rad(spec.face or 0), 0)
	local function add(props)
		props.Parent = model
		props.CFrame = cf * props.CFrame
		return Util.part(props)
	end
	add({ Name = "Pole", Size = Vector3.new(0.4, 6, 0.4) * s, CFrame = CFrame.new(0, 3 * s, 0), Color = Color3.fromRGB(120, 125, 135), Material = Enum.Material.Metal })
	local face = CFrame.new(0, 7 * s, 0)
	local round = CFrame.Angles(0, math.pi / 2, 0)
	add({ Name = "Ring", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, 4.6, 4.6) * s, CFrame = face * round, Color = Color3.fromRGB(225, 30, 40) })
	add({ Name = "Plate", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.36, 3.7, 3.7) * s, CFrame = face * round, Color = Color3.fromRGB(250, 250, 250) })
	local plate = add({ Name = "Text", Size = Vector3.new(3.6, 2, 0.1) * s, CFrame = face * CFrame.new(0, 0, 0.4 * s), Transparency = 1 })
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Back
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 60 / s
	gui.LightInfluence = 0.6
	gui.Parent = plate
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = spec.text or "-1m"
	label.TextSize = 100
	label.TextColor3 = Color3.fromRGB(20, 20, 25)
	label.FontFace = Font.new("rbxasset://fonts/families/FredokaOne.json")
	label.Parent = gui
	local bar = add({ Name = "Slash", Transparency = if spec.slash == false then 1 else 0, Size = Vector3.new(3.9, 0.36, 0.14) * s, CFrame = face * CFrame.new(0, 0, 0.26 * s) * CFrame.Angles(0, 0, math.rad(-45)), Color = Color3.fromRGB(225, 30, 40) })
	model.Parent = ctx.folder
	return setmetatable({ kind = "prop", name = name, part = bar, model = model, size = 4 * s }, Prop)
end

function Props.goal(ctx, name: string, spec)
	local w, h = spec.width or 14, spec.height or 7.5
	local model = Instance.new("Model")
	model.Name = name
	local cf = CFrame.new(ctx:at(spec.at or Vector3.zero))
	local function add(partName, size, pos, net)
		return Util.part({
			Name = partName,
			Size = size,
			CFrame = cf * CFrame.new(pos),
			Color = if net then Color3.fromRGB(225, 230, 240) else Color3.new(1, 1, 1),
			Transparency = if net then 0.35 else 0,
			CastShadow = not net,
			Parent = model,
		})
	end
	for _, side in { -1, 1 } do
		add("GoalPost", Vector3.new(0.7, h, 0.7), Vector3.new(side * w / 2, h / 2, 0))
		for k = 0, 4 do
			add("Net", Vector3.new(0.07, h, 0.07), Vector3.new(side * w / 2, h / 2, 0.8 + k * 0.8), true)
		end
	end
	add("Crossbar", Vector3.new(w + 0.7, 0.7, 0.7), Vector3.new(0, h, 0))
	for x = -w / 2 + 1, w / 2 - 1, 1 do
		add("Net", Vector3.new(0.07, h, 0.07), Vector3.new(x, h / 2, 4), true)
	end
	for y = 0.8, h, 1 do
		add("Net", Vector3.new(w, 0.07, 0.07), Vector3.new(0, y, 4), true)
	end
	for _, d in ctx.set.folder:GetChildren() do
		if d.Name == "Crossbar" or string.find(d.Name, "^Goal") then
			d.Parent = nil
			ctx:keep(function()
				d.Parent = ctx.set.folder
			end)
		end
	end
	model.Parent = ctx.folder
	return setmetatable({ kind = "prop", name = name, part = model.Crossbar, model = model, size = h }, Prop)
end

function Props.lamp(ctx, name: string, spec)
	local part = Util.part({ Name = name, Size = Vector3.one, Transparency = 1, CastShadow = false, CFrame = CFrame.new(ctx:at(spec.at)), Parent = ctx.folder })
	local light = Instance.new("PointLight")
	light.Color = if spec.color then Util.color(spec.color) else Color3.fromRGB(255, 215, 165)
	light.Range = spec.range or 24
	light.Brightness = spec.bright or 0.7
	light.Parent = part
	return setmetatable({ kind = "prop", name = name, part = part, size = 1 }, Prop)
end

function Props.bleachers(ctx, name: string, spec)
	local w, rows = spec.width or 34, spec.rows or 6
	local model = Instance.new("Model")
	model.Name = name
	local origin = ctx:at(spec.at or Vector3.zero)
	local rng = Random.new(9)
	local fans = {}
	for row = 1, rows do
		local y, z = row * 2.1 - 1, (row - 1) * 1.7
		Util.part({ Name = "Bench", Size = Vector3.new(w, 0.35, 1.5), CFrame = CFrame.new(origin + Vector3.new(0, y, z)), Color = Color3.fromRGB(175, 180, 190), Parent = model })
		Util.part({ Name = "Riser", Size = Vector3.new(w, 2.1, 0.2), CFrame = CFrame.new(origin + Vector3.new(0, y - 1.1, z + 0.7)), Color = Color3.fromRGB(70, 78, 100), Parent = model })
		for x = -w / 2 + 1, w / 2 - 1, 1.9 do
			if rng:NextNumber() < 0.93 then
				local cf = CFrame.new(origin + Vector3.new(x + rng:NextNumber(-0.25, 0.25), y + 1.25, z))
				local shirt = Color3.fromHSV(rng:NextNumber(), 0.5 + rng:NextNumber() * 0.3, 0.85)
				local skin = Color3.fromHSV(0.07, 0.3 + rng:NextNumber() * 0.35, 0.4 + rng:NextNumber() * 0.5)
				local hair = Color3.fromHSV(0.08, 0.5, 0.1 + rng:NextNumber() * 0.5)
				local phase, speed = rng:NextNumber() * 6.28, rng:NextNumber(6, 10)
				local function add(size, color, up)
					local p = Util.part({ Name = "Fan", Size = size, CFrame = cf * CFrame.new(0, up, 0), Color = color, CastShadow = false, Parent = model })
					table.insert(fans, { p, p.CFrame, phase, speed })
				end
				add(Vector3.new(1.3, 1.6, 0.9), shirt, 0)
				add(Vector3.new(0.9, 0.9, 0.9), skin, 1.25)
				add(Vector3.new(1, 0.35, 1), hair, 1.75)
			end
		end
	end
	model.Parent = ctx.folder
	local bounce = spec.bounce or 0.7
	local parts, cfs = {}, {}
	ctx:every(function()
		for i, f in fans do
			parts[i] = f[1]
			cfs[i] = f[2] + Vector3.new(0, math.max(0, math.sin(ctx.t * f[4] + f[3])) * bounce, 0)
		end
		workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
		return false
	end)
	return setmetatable({ kind = "prop", name = name, part = fans[1][1], model = model, size = rows * 2 }, Prop)
end

------------------------------------------------------------------------
-- Season 1, episodes 3 to 8: broom, planets, clouds, the party
------------------------------------------------------------------------


-- Parts in a model, placed relative to the prop's spot. Returns add(props) and the finished prop.
local function builder(ctx, name: string, spec)
	local model = Instance.new("Model")
	model.Name = name
	local cf = CFrame.new(ctx:at(spec.at or Vector3.zero)) * CFrame.Angles(0, math.rad(spec.face or 0), 0)
	local function add(props)
		props.CFrame = cf * (props.CFrame or CFrame.new(props.at))
		props.at = nil
		props.Parent = model
		return Util.part(props)
	end
	local function done(part, size, extra)
		model.Parent = ctx.folder
		local prop = extra or {}
		prop.kind, prop.name, prop.part, prop.model, prop.size = "prop", name, part, model, size
		return setmetatable(prop, Prop)
	end
	return add, done, cf, model
end

-- Keeps a prop's parts together while it moves: fn() gives its CFrame every frame
local function follow(ctx, model: Model, cf: CFrame, fn)
	local list = {}
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") then
			table.insert(list, { p, cf:ToObjectSpace(p.CFrame) })
		end
	end
	ctx:every(function()
		local now = fn()
		for _, x in list do
			x[1].CFrame = now * x[2]
		end
		return false
	end)
end

function Props.broom(ctx, name: string, spec)
	local add, done, cf, model = builder(ctx, name, spec)
	local stick = add({ Size = Vector3.new(0.22, 5, 0.22), at = Vector3.new(0, 3, 0), Color = Color3.fromRGB(190, 140, 80), Material = Enum.Material.Wood })
	add({ Size = Vector3.new(1.7, 0.9, 0.6), at = Vector3.new(0, 0.45, 0), Color = Color3.fromRGB(235, 200, 100), Material = Enum.Material.Fabric })
	follow(ctx, model, cf, function()
		local actor = ctx:thing(spec.by)
		return actor.base * CFrame.new(0.5, 0, -1.5) * CFrame.Angles(0.12, 0, math.sin(ctx.t * 5) * 0.35)
	end)
	return done(stick, 5)
end

-- The glass ceiling of the sky: hexagon-ish panes with glowing edges
function Props.barrier(ctx, name: string, spec)
	local add, done = builder(ctx, name, spec)
	local first
	for x = -5, 5 do
		for z = -5, 5 do
			local at = Vector3.new((x + (z % 2) / 2) * 17, 0, z * 15)
			first = add({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.5, 16, 16), CFrame = CFrame.new(at) * CFrame.Angles(0, 0, math.pi / 2), Color = Color3.fromRGB(120, 215, 255), Material = Enum.Material.Neon, Transparency = 0.55, CastShadow = false })
			add({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.7, 13.6, 13.6), CFrame = CFrame.new(at) * CFrame.Angles(0, 0, math.pi / 2), Color = Color3.fromRGB(70, 150, 235), Transparency = 0.35, CastShadow = false })
		end
	end
	return done(first, 9, { look = "glass" })
end

function Props.planet(ctx, name: string, spec)
	local add, done = builder(ctx, name, spec)
	local d = spec.size or 20
	local earth = spec.look == "earth"
	local ball = add({ Shape = Enum.PartType.Ball, Size = Vector3.one * d, at = Vector3.zero, Color = if earth then Color3.fromRGB(40, 120, 235) else Util.color(spec.color), CastShadow = false })
	add({ Shape = Enum.PartType.Ball, Size = Vector3.one * d * 1.07, at = Vector3.zero, Color = if earth then Color3.fromRGB(130, 210, 255) else Util.color(spec.color), Material = Enum.Material.Neon, Transparency = 0.86, CastShadow = false })
	local rng = Random.new(spec.seed or 3)
	for i = 1, if earth then 16 else 9 do
		local dir = Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(-1, 1), rng:NextNumber(-1, 1)).Unit
		local s = d * rng:NextNumber(0.22, 0.48)
		local white = earth and i > 10
		add({ Shape = Enum.PartType.Ball, Size = Vector3.one * s, at = dir * (d / 2 - s * (if white then 0.4 else 0.43)), Color = if white then Color3.new(1, 1, 1) elseif earth then Color3.fromRGB(85, 200, 95) else Util.color(spec.color):Lerp(Color3.new(0, 0, 0), 0.25), CastShadow = false })
	end
	if spec.ring then
		for a = 0, 350, 10 do
			add({ Size = Vector3.new(d * 0.16, d * 0.015, d * 0.2), CFrame = CFrame.Angles(0.35, 0, 0.25) * CFrame.Angles(0, math.rad(a), 0) * CFrame.new(0, 0, d * 0.82), Color = Util.color(spec.ring), CastShadow = false })
		end
	end
	return done(ball, d)
end

function Props.clouds(ctx, name: string, spec)
	local add, done = builder(ctx, name, spec)
	local rng = Random.new(6)
	local first
	local count, high, wide = spec.count or 30, spec.height or 300, spec.radius or 16
	for i = 1, count do
		local a = rng:NextNumber() * 6.28
		local at = Vector3.new(math.cos(a) * wide, i / count * high, math.sin(a) * wide) * Vector3.new(rng:NextNumber(0.5, 1.6), 1, rng:NextNumber(0.5, 1.6))
		for j = -1, 1 do
			first = add({ Shape = Enum.PartType.Ball, Size = Vector3.one * rng:NextNumber(8, 15), at = at + Vector3.new(j * 6, rng:NextNumber(-1, 1), rng:NextNumber(-2, 2)), Color = Color3.new(1, 1, 1), Transparency = 0.08, CastShadow = false })
		end
	end
	return done(first, 10)
end

function Props.party(ctx, name: string, spec)
	local add, done = builder(ctx, name, spec)
	local bulbs = {}
	for z = 0, 48, 12 do
		for k = 0, 16 do
			local x = -14 + k * 1.75
			local y = 11 + ((x / 14) ^ 2) * 4
			table.insert(bulbs, add({ Shape = Enum.PartType.Ball, Size = Vector3.one * 0.75, at = Vector3.new(x, y, z), Material = Enum.Material.Neon, CastShadow = false }))
		end
	end
	local first
	for _, x in { -7.5, 7.5 } do
		first = add({ Size = Vector3.new(3.4, 6.5, 2.6), at = Vector3.new(x, 3.25, 6), Color = Color3.fromRGB(28, 26, 38) })
		for _, y in { 1.9, 4.7 } do
			add({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, 2.3, 2.3), CFrame = CFrame.new(x, y, 4.65) * CFrame.Angles(0, math.pi / 2, 0), Color = Color3.fromRGB(90, 80, 120) })
		end
	end
	local top = add({ Size = Vector3.new(16, 0.2, 20), at = Vector3.new(0, 15, 4), Transparency = 1 })
	for i = 0, 4 do
		local pe = Instance.new("ParticleEmitter")
		pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		pe.Color = ColorSequence.new(Color3.fromHSV(i / 5, 0.8, 1))
		pe.LightEmission = 0.6
		pe.Rate = 16
		pe.EmissionDirection = Enum.NormalId.Bottom
		pe.Lifetime = NumberRange.new(2, 3)
		pe.Speed = NumberRange.new(4, 7)
		pe.SpreadAngle = Vector2.new(30, 30)
		pe.Size = NumberSequence.new(0.45)
		pe.Parent = top
		pe:Emit(20)
	end
	ctx:every(function()
		for i, b in bulbs do
			b.Color = Color3.fromHSV((i * 0.13 + math.floor(ctx.t * 5) * 0.21) % 1, 0.75, 1)
		end
		return false
	end)
	return done(first, 6)
end

-- A plate of dinner in front of someone: look = "steak" or "dirt", by = who holds it
function Props.food(ctx, name: string, spec)
	local add, done, cf, model = builder(ctx, name, spec)
	local flat = CFrame.Angles(0, 0, math.pi / 2)
	local plate = add({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.18, 3, 3), CFrame = flat, Color = Color3.fromRGB(245, 245, 250) })
	add({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.2, 2.2, 2.2), CFrame = CFrame.new(0, 0.02, 0) * flat, Color = Color3.fromRGB(215, 220, 232) })
	if spec.look == "steak" then
		add({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.5, 1.9, 1.4), CFrame = CFrame.new(0, 0.36, 0) * flat, Color = Color3.fromRGB(140, 66, 38) })
		add({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.46, 2.06, 1.56), CFrame = CFrame.new(0, 0.32, 0) * flat, Color = Color3.fromRGB(240, 205, 160) })
		for x = -0.5, 0.5, 0.5 do
			add({ Size = Vector3.new(0.12, 0.06, 1), CFrame = CFrame.new(x, 0.62, 0) * CFrame.Angles(0, 0.4, 0), Color = Color3.fromRGB(80, 34, 20) })
		end
		for i = 0, 2 do
			add({ Shape = Enum.PartType.Ball, Size = Vector3.one * 0.5, at = Vector3.new(-0.7 + i * 0.3, 0.35, -0.95 + i * 0.08), Color = Color3.fromRGB(90, 200, 80) })
		end
		local pe = Instance.new("ParticleEmitter")
		pe.Texture = "rbxasset://textures/particles/smoke_main.dds"
		pe.Rate = 7
		pe.Lifetime = NumberRange.new(0.7, 1.1)
		pe.Speed = NumberRange.new(1.5, 2)
		pe.Size = NumberSequence.new(0.3, 0.9)
		pe.Transparency = NumberSequence.new(0.6, 1)
		pe.Parent = plate
	else
		local rng = Random.new(5)
		for i = 1, 16 do
			local s = rng:NextNumber(0.5, 0.95)
			add({ Shape = Enum.PartType.Ball, Size = Vector3.one * s, at = Vector3.new(rng:NextNumber(-0.65, 0.65), 0.15 + i * 0.035, rng:NextNumber(-0.65, 0.65)), Color = Color3.fromRGB(104 + i, 72 + i, 44), Material = Enum.Material.Mud })
		end
		for i = 0, 4 do -- a worm
			add({ Shape = Enum.PartType.Ball, Size = Vector3.one * 0.26, at = Vector3.new(0.2 + i * 0.13, 0.85 + 0.2 * math.sin(i * 1.5), -0.35), Color = Color3.fromRGB(240, 140, 150) })
		end
	end
	if spec.by then
		follow(ctx, model, cf, function()
			local actor = ctx:thing(spec.by)
			return actor.base * CFrame.new(0, spec.up or 2.6, -1.9)
		end)
	end
	return done(plate, 1.5)
end

-- A player's plot: a coloured base with glowing pads for the squad
function Props.plot(ctx, name: string, spec)
	local add, done = builder(ctx, name, spec)
	local color = Util.color(spec.color or "blue")
	local w, d = spec.width or 22, spec.depth or 14
	local base = add({ Size = Vector3.new(w, 0.5, d), at = Vector3.new(0, 0.05, 0), Color = Color3.fromRGB(62, 66, 84) })
	for _, s in { -1, 1 } do
		add({ Size = Vector3.new(0.5, 0.9, d), at = Vector3.new(s * w / 2, 0.3, 0), Color = color, Material = Enum.Material.Neon })
		add({ Size = Vector3.new(w, 0.9, 0.5), at = Vector3.new(0, 0.3, s * d / 2), Color = color, Material = Enum.Material.Neon })
	end
	for _, at in spec.pads or {} do
		add({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, 3.2, 3.2), CFrame = CFrame.new(at + Vector3.new(0, 0.35, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color = color:Lerp(Color3.new(1, 1, 1), 0.2), Material = Enum.Material.Neon })
		add({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.34, 2.7, 2.7), CFrame = CFrame.new(at + Vector3.new(0, 0.35, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color = Color3.fromRGB(44, 48, 64) })
	end
	return done(base, 1)
end

-- The free-kick wall: four training dummies
function Props.dummies(ctx, name: string, spec)
	local add, done = builder(ctx, name, spec)
	local first
	for i = -1.5, 1.5 do
		local x = i * 2
		first = add({ Size = Vector3.new(1.5, 3, 0.5), at = Vector3.new(x, 2.2, 0), Color = Color3.fromRGB(255, 205, 40) })
		add({ Shape = Enum.PartType.Ball, Size = Vector3.one * 1.1, at = Vector3.new(x, 4.3, 0), Color = Color3.fromRGB(255, 205, 40) })
		add({ Size = Vector3.new(0.3, 0.9, 0.3), at = Vector3.new(x, 0.45, 0), Color = Color3.fromRGB(60, 62, 76) })
	end
	return done(first, 4)
end

-- The Luck Potion: a glass flask of glowing green. It floats, turns and bubbles
function Props.potion(ctx, name: string, spec)
	local add, done, cf, model = builder(ctx, name, spec)
	local s = spec.size or 1
	local up = CFrame.Angles(0, 0, math.pi / 2)
	local green = Color3.fromRGB(80, 255, 120)
	local liquid = add({ Shape = Enum.PartType.Ball, Size = Vector3.one * 2 * s, at = Vector3.zero, Color = green, Material = Enum.Material.Neon })
	add({ Shape = Enum.PartType.Ball, Size = Vector3.one * 2.4 * s, at = Vector3.zero, Color = Color3.fromRGB(205, 255, 220), Transparency = 0.6, Material = Enum.Material.Glass })
	add({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.2, 0.9, 0.9) * s, CFrame = CFrame.new(0, 1.5 * s, 0) * up, Color = Color3.fromRGB(205, 255, 220), Transparency = 0.4, Material = Enum.Material.Glass })
	add({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.25, 1.25, 1.25) * s, CFrame = CFrame.new(0, 2 * s, 0) * up, Color = Color3.fromRGB(235, 255, 240) })
	add({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.6, 0.8, 0.8) * s, CFrame = CFrame.new(0, 2.35 * s, 0) * up, Color = Color3.fromRGB(150, 100, 60), Material = Enum.Material.Wood })
	for k = 0, 3 do -- a four-leaf clover on the front
		local a = math.pi / 4 + k * math.pi / 2
		add({ Shape = Enum.PartType.Ball, Size = Vector3.one * 0.62 * s, at = Vector3.new(math.cos(a) * 0.36, math.sin(a) * 0.36, -1.05) * s, Color = Color3.fromRGB(20, 130, 50) })
	end
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness = green, 14, 2.5
	light.Parent = liquid
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	pe.Color = ColorSequence.new(green)
	pe.LightEmission, pe.Rate = 1, 24
	pe.Lifetime, pe.Speed = NumberRange.new(0.5, 1), NumberRange.new(1, 3)
	pe.SpreadAngle = Vector2.new(180, 180)
	pe.Size = NumberSequence.new(0.35 * s, 0)
	pe.Parent = liquid
	follow(ctx, model, cf, function()
		return cf * CFrame.new(0, 0.25 * math.sin(ctx.t * 3), 0) * CFrame.Angles(0, 0.25 * math.sin(ctx.t * 2), 0.08 * math.sin(ctx.t * 5))
	end)
	return done(liquid, 2.4 * s)
end

-- Everything a shot's `props` can ask for
function Props.new(ctx, name: string, spec)
	local make = Props[spec.kind or "ball"]
	return (if make and make ~= Props.new then make else error("no prop called " .. tostring(spec.kind)))(ctx, name, spec)
end

return Props
