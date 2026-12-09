-- Props. `kind` in the spec picks one (default "ball").
--   ball  looks like the game's ball: white with 12 dark pentagons (BallLook).
--         at (set-relative ground point under the ball), size (default 2), glow (bright neon
--         ball with a light, for space shots), color, look = "rusted" (old, brown, flaking)
--   sign  a round red warning sign on a pole with a crossed-out number: at, face (yaw in
--         degrees, 0 = +Z), text (default "-1m"), size
--   lamp  an invisible soft light for dark shots: at, color, range (24), bright (0.7)
--   bleachers  school bleachers packed with kids who bounce: at (middle of the front row), width
--         (34), rows (6), bounce (0.7). They face -Z.
--   goal  a school-size goal facing -Z, so it fits a tall picture: at, width (14), height (7.5).
--         The stadium's own huge goal is hidden while it is there.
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
	(self.model or self.part):Destroy()
end

function Props.ball(ctx, name: string, spec)
	local size = spec.size or 2
	local rusted = spec.look == "rusted"
	local at = ctx:at(spec.at or Vector3.zero) + Vector3.new(0, size / 2, 0)
	local ball = Util.part({
		Name = name,
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(size, size, size),
		Color = if rusted then Color3.fromRGB(176, 98, 56) else Util.color(spec.color or "white"),
		Material = if spec.glow then Enum.Material.Neon elseif rusted then Enum.Material.CorrodedMetal else Enum.Material.SmoothPlastic,
		CFrame = CFrame.new(at),
		Parent = ctx.folder,
	})
	if spec.glow then
		local light = Instance.new("PointLight")
		light.Range = size * 6
		light.Brightness = 4
		light.Parent = ball
	end
	BallLook.Dress(ball, "full")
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
	return setmetatable({ kind = "prop", name = name, part = ball, size = size }, Prop)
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
	local bar = add({ Name = "Slash", Size = Vector3.new(3.9, 0.36, 0.14) * s, CFrame = face * CFrame.new(0, 0, 0.26 * s) * CFrame.Angles(0, 0, math.rad(-45)), Color = Color3.fromRGB(225, 30, 40) })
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

-- Everything a shot's `props` can ask for
function Props.new(ctx, name: string, spec)
	local make = { ball = Props.ball, sign = Props.sign, goal = Props.goal, bleachers = Props.bleachers, lamp = Props.lamp }
	return (make[spec.kind or "ball"] or error("no prop called " .. tostring(spec.kind)))(ctx, name, spec)
end

return Props
