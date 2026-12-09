-- The entrance a GOAT gets, between the odds countdown and the result card. The whole world
-- goes dark and each of them walks in their own way:
--   Pendaldo  "The Storm": lightning takes the silhouette, seven strikes burn a giant 7 into
--             the pitch, he walks out of the smoke with thunder under every step, leaps in
--             front of a blood moon and crashes down into his signature landing
--   Pessi     "The Stars": the silhouette dissolves into the night, the stars join up into a
--             goat, one floats down onto his boot, he slaloms past shadow defenders who
--             shatter, nutmegs the giant and points to the sky with eight golden balls
--   GoatEntrance.Length(id) -> seconds (0 for anyone without one)
--   GoatEntrance.Play(result, api)  yields until it's over
--     api.cam(cf, fov)  api.shake(power, dur, dir?)  api.flash(color, strength, dur)
--     api.active() -> bool
-- The scene is a timeline: `frame(t)` places the players and the camera from the time alone,
-- and cues fire once. Everything is local to this client. While building a shot, set
-- workspace attribute KfpEntranceAt to a time to hold the scene there (Studio only).
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Rig = require(Shared:WaitForChild("Rig"))
local Roster = require(Shared:WaitForChild("Roster"))
local GoalBlast = require(script.Parent:WaitForChild("GoalBlast"))
local Mystery = require(script.Parent:WaitForChild("Mystery"))
local Ui = require(script.Parent:WaitForChild("Ui"))

local GoatEntrance = {}

local S = Ui.Sounds
local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local WHITE = Color3.new(1, 1, 1)
local BLACK = Color3.new(0, 0, 0)
local GOLD = Color3.fromRGB(255, 205, 70)
local TEX = "rbxasset://textures/particles/"
local V = Vector3.new

local folder = Instance.new("Folder")
folder.Name = "GoatEntrance"
folder.Parent = workspace

function GoatEntrance.Length(id: number): number
	return Config.EntranceLength(Roster.ById[id])
end

------------------------------------------------------------------------
-- Small helpers
------------------------------------------------------------------------

local function tween(obj, time, props, style, dir)
	local tw = TweenService:Create(
		obj,
		TweenInfo.new(time, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out),
		props
	)
	tw:Play()
	return tw
end

local function part(props)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in props do
		p[k] = v
	end
	p.Parent = folder
	return p
end

local function seq(a, b)
	return NumberSequence.new({ NumberSequenceKeypoint.new(0, a), NumberSequenceKeypoint.new(1, b) })
end

local function emitter(parent, props)
	local e = Instance.new("ParticleEmitter")
	e.Rate = 0
	e.LightEmission = 1
	e.SpreadAngle = Vector2.new(180, 180)
	for k, v in props do
		e[k] = v
	end
	e.Parent = parent
	return e
end

-- A one-off burst of particles at a point
local function burst(pos: Vector3, count: number, props)
	local holder = part({ Transparency = 1, Size = V(1, 1, 1), Position = pos })
	emitter(holder, props):Emit(count)
	task.delay(4, function()
		holder:Destroy()
	end)
end

local function sparks(pos: Vector3, color: Color3, count: number, speed: number, size: number?)
	burst(pos, count, {
		Texture = TEX .. "sparkles_main.dds",
		Color = ColorSequence.new(WHITE, color),
		Size = seq(size or 1.4, 0),
		Lifetime = NumberRange.new(0.5, 1.2),
		Speed = NumberRange.new(speed * 0.4, speed),
		Drag = 2,
		Acceleration = V(0, -20, 0),
	})
end

local function smoke(pos: Vector3, color: Color3, count: number, size: number, speed: number)
	burst(pos, count, {
		Texture = TEX .. "smoke_main.dds",
		Color = ColorSequence.new(color),
		LightEmission = 0.1,
		Size = seq(size * 0.4, size),
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.15, 0.45),
			NumberSequenceKeypoint.new(1, 1),
		}),
		Lifetime = NumberRange.new(1, 2.2),
		Speed = NumberRange.new(speed * 0.4, speed),
		SpreadAngle = Vector2.new(80, 80),
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-40, 40),
		Drag = 1.5,
	})
end

-- A shockwave lying flat on the grass: a hollow ring racing outwards
local function ring(pos: Vector3, color: Color3, size: number, time: number)
	local holder = part({ Transparency = 1, Size = V(0.2, 0.2, 0.2), Position = pos + V(0, 0.25, 0) })
	emitter(holder, {
		Texture = TEX .. "explosion01_shockwave_main.dds",
		Color = ColorSequence.new(WHITE:Lerp(color, 0.6), color),
		Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
		EmissionDirection = Enum.NormalId.Top,
		SpreadAngle = Vector2.zero,
		Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, size * 0.08),
			NumberSequenceKeypoint.new(0.4, size * 0.7),
			NumberSequenceKeypoint.new(1, size),
		}),
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(0.6, 0.35),
			NumberSequenceKeypoint.new(1, 1),
		}),
		Rotation = NumberRange.new(0, 360),
		Lifetime = NumberRange.new(time * 1.3),
		Speed = NumberRange.new(0.05),
	}):Emit(3)
	task.delay(time * 1.3 + 0.2, function()
		holder:Destroy()
	end)
end

-- A jagged lightning bolt with a couple of forks, gone in a blink
local function bolt(from: Vector3, to: Vector3, color: Color3, width: number, life: number, forks: number?)
	local prev = from
	local n = 9
	local span = (to - from).Magnitude
	local segs = {}
	for i = 1, n do
		local p = from:Lerp(to, i / n)
		if i < n then
			local j = span * 0.07
			p += V((math.random() - 0.5) * j, (math.random() - 0.5) * j * 0.5, (math.random() - 0.5) * j)
		end
		for k, c in { color, WHITE } do
			local w = if k == 1 then width else width * 0.45
			table.insert(
				segs,
				part({
					Color = c,
					Transparency = if k == 1 then 0.35 else 0,
					Size = V(w, w, (p - prev).Magnitude + w * 0.5),
					CFrame = CFrame.lookAt((p + prev) / 2, p),
				})
			)
		end
		if forks and forks > 0 and i % 3 == 0 and i < n then
			local out = V(math.random() - 0.5, -0.5 - math.random() * 0.5, math.random() - 0.5).Unit
			bolt(p, p + out * span * 0.22, color, width * 0.45, life * 0.8)
		end
		prev = p
	end
	task.delay(life * 0.35, function()
		for _, s in segs do
			tween(s, life * 0.65, { Transparency = 1, Size = s.Size * V(0.15, 0.15, 1) }).Completed:Connect(function()
				s:Destroy()
			end)
		end
	end)
end

local function smooth(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

local function out3(x: number): number
	return 1 - (1 - math.clamp(x, 0, 1)) ^ 3
end

local function in3(x: number): number
	return math.clamp(x, 0, 1) ^ 3
end

local function lerp(a: number, b: number, x: number): number
	return a + (b - a) * x
end

-- 0..1 of the way from a to b
local function span(t: number, a: number, b: number): number
	return math.clamp((t - a) / (b - a), 0, 1)
end

------------------------------------------------------------------------
-- Performers: local rigs, posed by the timeline
------------------------------------------------------------------------

local function performer(id: number, scale: number?, shadowColor: Color3?)
	local rig = Rig.Build(id, false, folder, scale)
	for _, d in rig.model:GetDescendants() do
		local marks = d:IsA("Decal") or d:IsA("SurfaceGui") or d:IsA("ParticleEmitter") or d:IsA("PointLight")
		if d:IsA("BillboardGui") or d:IsA("PointLight") or (shadowColor and marks) then
			d:Destroy()
		end
	end
	rig.ball:Destroy()
	for _, info in rig.parts do
		local p = info.part
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		if shadowColor then
			p.Color = Color3.fromRGB(8, 8, 14)
			p.Material = Enum.Material.SmoothPlastic
			if p.Name == "Halo" or p.Name == "Beard" then
				p.Transparency = 1
			end
		end
	end
	-- Shadows get burning eyes
	if shadowColor then
		local s = rig.S
		for _, x in { -0.28, 0.28 } do
			local eye = part({
				Shape = Enum.PartType.Ball,
				Color = shadowColor,
				Size = V(0.24, 0.24, 0.24) * s,
			})
			eye.Name = "Eye"
			eye.Parent = rig.model
			table.insert(rig.parts, { part = eye, frame = "head", offset = CFrame.new(x * s, 0.1 * s, -0.62 * s) })
		end
	end
	local self = { rig = rig, S = rig.S, h = Rig.RootHeight(rig), shown = true, root = CFrame.new() }
	if shadowColor then
		local h = Instance.new("Highlight")
		h.FillColor = Color3.fromRGB(6, 6, 12)
		h.FillTransparency = 0.75
		h.OutlineColor = shadowColor
		h.DepthMode = Enum.HighlightDepthMode.Occluded
		h.Parent = rig.model
		self.highlight = h
	end

	-- root: where the hips are. splay: legs out to the sides (radians), on top of Rig's pose
	function self.pose(root: CFrame, pose)
		self.root = root
		local frames = Rig.Frames(root, rig.S, pose)
		local splay = pose and pose.splay
		if splay then
			local s = rig.S
			for name, sign in { legL = -1, legR = 1 } do
				frames[name] = frames.root
					* CFrame.new(0.5 * sign * s, -1 * s, 0)
					* CFrame.Angles(pose[name] or 0, 0, sign * splay)
					* CFrame.new(0, -1 * s, 0)
			end
		end
		local parts, cfs = {}, {}
		for _, info in rig.parts do
			table.insert(parts, info.part)
			table.insert(cfs, frames[info.frame] * info.offset)
		end
		workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	end

	function self.show(on: boolean)
		if self.shown == on then
			return
		end
		self.shown = on
		for _, d in rig.model:GetDescendants() do
			if d:IsA("BasePart") or d:IsA("Decal") then
				d.LocalTransparencyModifier = if on then 0 else 1
			elseif d:IsA("SurfaceGui") or d:IsA("ParticleEmitter") or d:IsA("PointLight") then
				d.Enabled = on
			end
		end
	end

	-- Into pieces: every body part flies off and fades
	function self.shatter(from: Vector3, color: Color3, power: number)
		if self.broken then
			return
		end
		self.broken = true
		if self.highlight then
			self.highlight:Destroy()
		end
		for _, info in rig.parts do
			local p = info.part
			if p.Transparency >= 1 then
				continue
			end
			p.Color = color
			p.Material = Enum.Material.Neon
			local away = (p.Position - from) * V(1, 0, 1)
			away = if away.Magnitude > 0.1 then away.Unit else V(0, 0, 1)
			local fly = away * (power * (0.5 + math.random()))
				+ V((math.random() - 0.5) * power, power * (0.3 + math.random() * 0.7), (math.random() - 0.5) * power)
			tween(p, 0.8, {
				CFrame = p.CFrame * CFrame.Angles(math.random() * 6, math.random() * 6, math.random() * 6) + fly,
				Size = p.Size * 0.15,
				Transparency = 1,
			})
		end
		sparks(self.root.Position, color, 40, 45)
	end

	-- A light that rides with them, so they read against the night
	function self.light(color: Color3, range: number, brightness: number)
		local list = {}
		-- One in front of the chest and one behind the shoulders
		for _, at in { V(1.5, 2.5, -8), V(-2, 4, 8) } do
			local a = Instance.new("Attachment")
			a.Position = at
			a.Parent = rig.torso
			local l = Instance.new("PointLight")
			l.Color = color
			l.Range = range
			l.Brightness = brightness
			l.Shadows = false
			l.Parent = a
			table.insert(list, l)
		end
		return list
	end

	return self
end

local function runPose(phase: number, k: number)
	local s = math.sin(phase)
	return { leg = s * k, arm = s * k * 0.9, bob = math.abs(math.cos(phase)) * 0.28 * k, lean = 0.16 + 0.16 * k }
end

-- A glowing ball with a ribbon behind it
local function lightBall(size: number, color: Color3, trailLife: number, trailWidth: number)
	local b = part({ Shape = Enum.PartType.Ball, Size = V(size, size, size), Color = WHITE })
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	a0.Position, a1.Position = V(0, trailWidth / 2, 0), V(0, -trailWidth / 2, 0)
	a0.Parent, a1.Parent = b, b
	local tr = Instance.new("Trail")
	tr.Attachment0, tr.Attachment1 = a0, a1
	tr.Color = ColorSequence.new(WHITE, color)
	tr.Transparency = seq(0.05, 1)
	tr.LightEmission = 1
	tr.FaceCamera = true
	tr.Lifetime = trailLife
	tr.Parent = b
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = 22
	l.Brightness = 0.6
	l.Parent = b
	emitter(b, {
		Texture = TEX .. "sparkles_main.dds",
		Color = ColorSequence.new(WHITE, color),
		Size = seq(0.9, 0),
		Lifetime = NumberRange.new(0.5, 1),
		Speed = NumberRange.new(1, 5),
		Rate = 40,
	})
	return b, tr, l
end

------------------------------------------------------------------------
-- The night: local lighting for the scene, put back afterwards
------------------------------------------------------------------------

local LIGHT_KEYS = { "ClockTime", "Brightness", "OutdoorAmbient", "Ambient", "ExposureCompensation" }
local AIR_KEYS = { "Density", "Haze", "Glare", "Color", "Decay" }

local function makeNight()
	local saved, savedAir = {}, {}
	for _, k in LIGHT_KEYS do
		saved[k] = (Lighting :: any)[k]
	end
	local air = Lighting:FindFirstChildOfClass("Atmosphere")
	if air then
		for _, k in AIR_KEYS do
			savedAir[k] = (air :: any)[k]
		end
	end
	local grade = Instance.new("ColorCorrectionEffect")
	grade.Name = "GoatGrade"
	grade.Parent = Lighting
	local bloom = Instance.new("BloomEffect")
	bloom.Name = "GoatBloom"
	bloom.Intensity = 0
	bloom.Size = 30
	bloom.Threshold = 2
	bloom.Parent = Lighting
	-- The sky's own moon would fight with the one in the storm
	local sky = Lighting:FindFirstChildOfClass("Sky")
	local ownSky = sky == nil
	local moonSize = if sky then sky.MoonAngularSize else 11
	-- The map's own bloom is set for daylight; in the dark it swallows bright kits
	local dayBloom = {}
	for _, b in Lighting:GetChildren() do
		if b:IsA("BloomEffect") and b ~= bloom and b.Name ~= "RevealBloom" then
			dayBloom[b] = b.Intensity
		end
	end
	local night = { grade = grade, bloom = bloom }

	-- clock: where the sky ends up. Going forward past sunset reads as the sun dropping.
	function night.fall(time: number, clock: number, ambient: Color3, air_: Color3)
		if not sky then
			local made = Instance.new("Sky")
			made.Name = "GoatSky"
			made.Parent = Lighting
			sky = made
		end
		if sky then
			sky.MoonAngularSize = 0
		end
		tween(Lighting, time, {
			ClockTime = clock,
			Brightness = 2,
			OutdoorAmbient = ambient,
			Ambient = ambient,
			ExposureCompensation = 0.35,
		}, Enum.EasingStyle.Sine)
		if air then
			tween(air, time, { Density = 0.18, Haze = 0.4, Glare = 0, Color = air_, Decay = air_ })
		end
		tween(bloom, time, { Intensity = 0.3 })
		for b, was in dayBloom do
			tween(b, time, { Intensity = was * 0.2 })
		end
		tween(grade, time, { Contrast = 0.08, Saturation = 0.08 })
	end

	-- A flicker of daylight in the dark (lightning)
	function night.strike(power: number, color: Color3)
		grade.Brightness = 0.14 * power
		grade.TintColor = WHITE:Lerp(color, 0.2)
		tween(grade, 0.35, { Brightness = 0, TintColor = WHITE })
	end

	function night.restore(time: number)
		tween(Lighting, time, saved)
		if air then
			tween(air, time, savedAir)
		end
		tween(grade, time, { Brightness = 0, Contrast = 0, Saturation = 0, TintColor = WHITE })
		tween(bloom, time, { Intensity = 0 })
		for b, was in dayBloom do
			tween(b, time, { Intensity = was })
		end
		task.delay(time + 0.1, function()
			grade:Destroy()
			bloom:Destroy()
			if sky and ownSky then
				sky:Destroy()
			elseif sky then
				sky.MoonAngularSize = moonSize
			end
			for k, v in saved do
				(Lighting :: any)[k] = v
			end
		end)
	end
	return night
end

------------------------------------------------------------------------
-- Titles: the name slamming in one letter at a time
------------------------------------------------------------------------

local gui = Instance.new("ScreenGui")
gui.Name = "GoatEntrance"
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.DisplayOrder = 40
gui.Parent = player:WaitForChild("PlayerGui")

local function nameCard(name: string, line: string, color: Color3, y: number)
	local vp = camera.ViewportSize
	local size = math.min(vp.X * 0.92 / (math.max(7, #name) * 0.62), vp.Y * 0.17)
	-- (text stops growing at 100 px, so it's laid out at 90 and the whole card scaled)
	local grow = size / 90
	size = 90
	local holder = Ui.new("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(#name * 70, size * 1.5),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, y),
		Parent = gui,
	})
	Ui.new("UIScale", { Scale = grow, Parent = holder })
	local step = size * 0.58
	for i = 1, #name do
		local l = Ui.text({
			Text = string.sub(name, i, i),
			Size = UDim2.fromOffset(size, size),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, (i - (#name + 1) / 2) * step, 0, size / 2),
			TextTransparency = 1,
			Parent = holder,
		})
		local st = l:FindFirstChildOfClass("UIStroke")
		if st then
			st.Thickness = math.max(3, size * 0.05)
			st.Transparency = 1
		end
		Ui.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(WHITE, color), Parent = l })
		local sc = Ui.new("UIScale", { Scale = 3.2, Parent = l })
		task.delay((i - 1) * 0.055, function()
			l.TextTransparency = 0
			if st then
				st.Transparency = 0
			end
			tween(sc, 0.2, { Scale = 1 }, Enum.EasingStyle.Back)
			Ui.sound(S.Bounce, 0.5, 0.6 + i * 0.05)
		end)
	end
	local sub = Ui.text({
		Text = line,
		Size = UDim2.new(1, 0, 0, size * 0.34),
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, size * 1.02),
		TextColor3 = color,
		TextTransparency = 1,
		Parent = holder,
	})
	local subStroke = sub:FindFirstChildOfClass("UIStroke")
	if subStroke then
		subStroke.Transparency = 1
	end
	task.delay(#name * 0.055 + 0.15, function()
		tween(sub, 0.25, { TextTransparency = 0 })
		if subStroke then
			tween(subStroke, 0.25, { Transparency = 0 })
		end
	end)
	return holder
end

-- Big words standing on the pitch
local function worldText(cf: CFrame, w: number, h: number, words: string, color: Color3)
	local p = part({ Transparency = 1, Size = V(w, h, 0.2), CFrame = cf, Material = Enum.Material.SmoothPlastic })
	local sg = Ui.new("SurfaceGui", {
		Face = Enum.NormalId.Front,
		LightInfluence = 0,
		Brightness = 2.2,
		CanvasSize = Vector2.new(90 * w / h, 90), -- (text stops growing at 100 px)
		Parent = p,
	})
	local l = Ui.text({ Text = words, Size = UDim2.fromScale(1, 1), TextColor3 = WHITE, Parent = sg })
	Ui.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(WHITE, color), Parent = l })
	local st = l:FindFirstChildOfClass("UIStroke")
	if st then
		st.Thickness = 4
	end
	return p, l
end

------------------------------------------------------------------------
-- The scenes. Each gets ctx and returns cues = { { time, fn } } and frame(t, dt) -> cf, fov.
--   ctx.at(x, y, z)  stage space: the stage is (0, 0, 0), +z toward home, +x to its right
--   ctx.goalZ        where the goal line is (negative)
------------------------------------------------------------------------

local Scenes = {}

-- The caught player's fan, seen from behind as the sky goes
local function reactionCam(ctx, a: number): (CFrame, number)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local here = if root then root.Position else ctx.at(0, 3, ctx.home)
	local toStage = (ctx.at(0, 0, 0) - here) * V(1, 0, 1)
	toStage = if toStage.Magnitude > 1 then toStage.Unit else -ctx.face
	local side = toStage:Cross(Vector3.yAxis)
	local eye = here - toStage * lerp(9, 7, a) + side * 2.6 + V(0, 0.6, 0)
	return CFrame.lookAt(eye, here + toStage * 40 + V(0, 15, 0)), lerp(74, 66, a)
end

function Scenes.storm(ctx)
	local at, api = ctx.at, ctx.api
	local RED, HOT = Color3.fromRGB(255, 45, 45), Color3.fromRGB(255, 170, 60)
	local hero = performer(ctx.id)
	hero.show(false)
	local H = hero.h
	local tall = H * 1.75
	local glow = hero.light(Color3.fromRGB(255, 226, 214), 24, 1.6)

	-- The moon waits out of sight until the leap
	local apex = at(0, 50, 0)
	local moonAt = at(0, 190, 150)
	local moon = part({ Size = V(150, 150, 0.2), CFrame = CFrame.lookAt(moonAt, apex), Transparency = 1 })
	local face = Ui.new("SurfaceGui", {
		Face = Enum.NormalId.Front,
		CanvasSize = Vector2.new(800, 800),
		LightInfluence = 0,
		Brightness = 1.5,
		Enabled = false,
		Parent = moon,
	})
	Ui.new("ImageLabel", {
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Image = "rbxasset://sky/moon.jpg",
		ImageColor3 = Color3.fromRGB(255, 112, 70),
		Parent = face,
	}, { Ui.new("UICorner", { CornerRadius = UDim.new(0.5, 0) }) })
	local halo = part({
		Shape = Enum.PartType.Ball,
		Size = V(1, 1, 1),
		Color = Color3.fromRGB(120, 14, 10),
		Position = moonAt + (moonAt - apex).Unit * 100,
		Transparency = 1,
	})

	-- The 7: a bar across the top and the long stroke, burned in one strike at a time.
	-- Screen-up in the overhead shot is toward the goal.
	local SEG = {}
	local corners = { V(-17, 0, -21), V(-6, 0, -21), V(5, 0, -21), V(16, 0, -21) }
	for i = 1, 3 do
		table.insert(SEG, { corners[i], corners[i + 1] })
	end
	local topR, foot = V(16, 0, -21), V(-5, 0, 25)
	for i = 1, 4 do
		table.insert(SEG, { topR:Lerp(foot, (i - 1) / 4), topR:Lerp(foot, i / 4) })
	end
	local function burn(i: number)
		local a, b = SEG[i][1], SEG[i][2]
		local A, B = at(a.X, 0.12, a.Z), at(b.X, 0.12, b.Z)
		local mid = (A + B) / 2
		local len = (B - A).Magnitude + 4
		local cf = CFrame.lookAt(mid, B)
		part({
			Material = Enum.Material.Slate,
			Color = Color3.fromRGB(16, 10, 10),
			Size = V(9, 0.1, len + 3),
			CFrame = cf,
		})
		local fire = part({ Color = WHITE, Size = V(5.2, 0.16, len), CFrame = cf + V(0, 0.06, 0) })
		tween(fire, 0.4, { Color = RED })
		emitter(fire, {
			Texture = TEX .. "fire_main.dds",
			Color = ColorSequence.new(HOT, RED),
			Size = seq(3.4, 0.4),
			Transparency = seq(0.35, 1),
			Lifetime = NumberRange.new(0.5, 1),
			Speed = NumberRange.new(4, 9),
			SpreadAngle = Vector2.new(12, 12),
			EmissionDirection = Enum.NormalId.Top,
			Rate = 26,
		})
		local l = Instance.new("PointLight")
		l.Color = RED
		l.Range = 22
		l.Brightness = 1.3
		l.Parent = fire
		-- In from the side, so the overhead shot sees all of it
		local in_ = ctx.right * (if i % 2 == 0 then -1 else 1) * 62 - ctx.face * math.random(-30, 40)
		bolt(mid + in_ + V(0, 26, 0), mid, RED, 1.5, 0.45, 2)
		sparks(mid, HOT, 45, 60, 1.8)
		smoke(mid, Color3.fromRGB(60, 40, 40), 5, 12, 12)
		ring(mid + V(0, 0.3, 0), RED, 44, 0.4)
		ctx.night.strike(0.7 + i * 0.07, RED)
		api.shake(1 + i * 0.22, 0.3)
		Ui.sound(S.Boom, 0.55 + i * 0.06, 0.75 + i * 0.07)
	end

	-- Times
	local T_VANISH, T_FAN, T_SEVEN, T_WALK = 1.15, 1.45, 2.5, 4.75
	local T_LEAP, T_APEX, T_DROP, T_LAND = 7.35, 8.15, 9.35, 9.85
	local goalZ = ctx.goalZ + 5
	local LEAP_Z = -15

	local cues = {
		{
			0,
			function()
				ctx.night.fall(0.9, 24, Color3.fromRGB(112, 98, 124), Color3.fromRGB(70, 30, 40))
				Ui.sound(S.Boom, 0.8, 0.32)
				Ui.sound(S.Ambience, 0.35, 0.4, 5)
			end,
		},
		{
			0.55,
			function()
				ctx.night.strike(0.8, WHITE)
				bolt(at(60, 150, -90), at(40, 30, -110), WHITE, 2, 0.4, 2)
				Ui.sound(S.Boom, 0.5, 0.8)
			end,
		},
		{
			T_VANISH,
			function()
				-- One strike, straight through the silhouette, and he's gone
				for _ = 1, 3 do
					bolt(ctx.rest + V(math.random(-20, 20), 130, math.random(-20, 20)), ctx.rest, RED, 1.3, 0.5, 2)
				end
				Mystery.Take(ctx.model)
				api.flash(WHITE, 0.75, 0.3)
				api.shake(3, 0.5)
				sparks(ctx.rest + V(0, 5, 0), RED, 110, 70, 2)
				smoke(ctx.rest + V(0, 3, 0), Color3.fromRGB(40, 30, 34), 16, 16, 16)
				Ui.sound(S.Boom, 1, 0.7)
				Ui.sound(S.Boom, 1, 0.4)
			end,
		},
		{
			T_FAN + 0.1,
			function()
				for i = 0, 3 do
					task.delay(i * 0.2, function()
						local x = (i % 2 * 2 - 1) * (26 + 8 * i)
						bolt(at(x, 130, -20 + i * 14), at(x * 0.8, 0, -20 + i * 14), RED, 3, 0.4, 2)
						ctx.night.strike(0.8, RED)
						api.shake(1.1, 0.25)
						Ui.sound(S.Boom, 0.6, 0.9 + i * 0.1)
					end)
				end
			end,
		},
		{
			T_WALK - 0.02,
			function()
				hero.show(true)
				api.flash(BLACK, 1, 0.35)
				for x = -14, 14, 7 do
					smoke(at(x, 2, goalZ - 4), Color3.fromRGB(96, 40, 44), 7, 20, 7)
				end
				Ui.sound(S.DrumRoll, 0.5, 0.8, T_LEAP - T_WALK - 0.6)
			end,
		},
		{
			T_LEAP,
			function()
				local p = at(0, 0.3, LEAP_Z)
				ring(p, WHITE, 90, 0.5)
				ring(p, RED, 60, 0.4)
				smoke(p, Color3.fromRGB(90, 70, 70), 16, 18, 26)
				api.shake(2.2, 0.35, Vector3.yAxis)
				Ui.sound(S.Boom, 0.9, 0.6)
				Ui.sound(S.Whoosh, 0.9, 0.55)
				face.Enabled, halo.Transparency = true, 0.7
				halo.Size = V(196, 196, 196)
			end,
		},
		{
			T_APEX,
			function()
				-- Everything stops up here
				Ui.sound(S.Shimmer, 0.9, 0.55)
				Ui.sound(S.Bounce, 1, 0.3)
				for i = 1, 5 do
					task.delay((i - 1) * 0.2, function()
						local a = i * 2.4
						local p = apex + V(math.cos(a) * 60, math.random(-10, 30), math.sin(a) * 60)
						bolt(p + V(0, 70, 0), p - V(0, 60, 0), RED, 1.6, 0.5, 2)
						ctx.night.strike(0.45, RED)
					end)
				end
			end,
		},
		{
			T_DROP,
			function()
				Ui.sound(S.Whoosh, 1, 0.4)
				Ui.sound(S.DrumRoll, 0.7, 1.6, 0.4)
				-- On fire on the way down
				local e = emitter(hero.rig.torso, {
					Texture = TEX .. "fire_main.dds",
					Color = ColorSequence.new(HOT, RED),
					Size = seq(8, 2),
					Transparency = seq(0.2, 1),
					Lifetime = NumberRange.new(0.35, 0.6),
					Speed = NumberRange.new(2, 8),
					Rate = 160,
				})
				task.delay(T_LAND - T_DROP, function()
					e.Enabled = false
				end)
			end,
		},
		{
			T_LAND,
			function()
				local o = at(0, 0, 0)
				face.Enabled, halo.Transparency = false, 1
				api.flash(WHITE, 0.85, 0.35)
				api.shake(6, 0.9)
				for i = 1, 4 do
					task.delay((i - 1) * 0.09, function()
						local c = if i % 2 == 0 then WHITE else RED
						ring(o + V(0, 0.2 + i * 0.05, 0), c, 70 + i * 55, 0.5 + i * 0.1)
					end)
				end
				GoalBlast.Blast(o + V(0, 2, 0), 0, RED, 1)
				-- The ground gives way: slabs thrown up in a ring round him
				for i = 1, 22 do
					local a = i / 22 * math.pi * 2 + math.random() * 0.2
					local r = 10 + math.random() * 4
					local s = 2 + math.random() * 2.2
					local slab = part({
						Material = Enum.Material.Slate,
						Color = Color3.fromRGB(46, 38, 40),
						Size = V(s, 1 + math.random() * 1.2, s * 1.5),
						CFrame = CFrame.lookAt(o + V(math.cos(a) * 4, -3, math.sin(a) * 4), o + V(0, -3, 0)),
					})
					tween(slab, 0.22, {
						CFrame = CFrame.lookAt(o + V(math.cos(a) * r, 0.2, math.sin(a) * r), o + V(0, -9, 0))
							* CFrame.new(0, -0.9, 0)
							* CFrame.Angles(0, 0, (math.random() - 0.5) * 0.5),
					}, Enum.EasingStyle.Back)
				end
				-- The 7 goes off: every stroke throws a wall of light at the sky
				for i = 1, 6 do
					local x = (if i % 2 == 0 then 1 else -1) * (12 + i * 5)
					GoalBlast.Laser(at(x, 0, -14 - i * 3), Vector3.yAxis, RED, 260, 2, 0.1 + i * 0.05)
				end
				for i = 1, 7 do
					task.delay(0.12 + i * 0.3, function()
						local a = i * 2.3
						local p = o + V(math.cos(a) * 46, 0, math.sin(a) * 46)
						bolt(p + V(0, 140, 0), p, RED, 2.4, 0.5, 2)
						api.shake(1.2, 0.25)
						ctx.night.strike(0.5, RED)
						Ui.sound(S.Boom, 0.4, 0.8 + math.random() * 0.4)
					end)
				end
				Ui.sound(S.Boom, 1, 0.3)
				Ui.sound(S.Boom, 1, 0.55)
				Ui.sound(S.Bounce, 1, 0.3)
				Ui.sound(S.Cheer, 1, 1, 6)
				Ui.sound(S.Cheer, 0.8, 1.15, 6)
				-- (narrower on an upright phone, or it runs off both sides)
				local vp = camera.ViewportSize
				local upright = vp.X < vp.Y
				local wide = if upright then 21 else 30
				local words3d = if upright then at(0, 24, -7) else at(0, 21, -14)
				local words, label = worldText(
					CFrame.lookAt(words3d, words3d + ctx.face * 30 - V(0, 3, 0)),
					wide,
					wide * 0.3,
					"SIUUUU!",
					RED
				)
				local sc = Ui.new("UIScale", { Scale = 2.4, Parent = label })
				tween(sc, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
				ctx.words = words
			end,
		},
		{
			T_LAND + 1.15,
			function()
				nameCard("PENDALDO", "GOAT  •  99 OVR", HOT, 0.77)
				Ui.sound(S.Fanfare, 0.8, 1, 6)
			end,
		},
	}
	local strikeAt = { 0, 0.34, 0.64, 0.9, 1.12, 1.3, 1.44 }
	for i = 1, 7 do
		table.insert(cues, {
			T_SEVEN + 0.12 + strikeAt[i],
			function()
				burn(i)
			end,
		})
	end

	-- Four slow steps, then he runs. Positions along z.
	local steps = { 4.95, 5.4, 5.82, 6.2 }
	local function walkZ(t: number): number
		local z = goalZ - 6
		for _, s in steps do
			z += 3.4 * smooth(span(t, s, s + 0.36))
		end
		local start = goalZ - 6 + 3.4 * #steps
		if t > 6.5 then
			z = lerp(start, LEAP_Z, in3(span(t, 6.3, T_LEAP)) * 0.35 + span(t, 6.5, T_LEAP) ^ 1.6 * 0.65)
		end
		return z
	end
	for i, s in steps do
		table.insert(cues, {
			s + 0.3,
			function()
				local p = at((i % 2 * 2 - 1) * 1, 0.2, walkZ(s + 0.3) + 1.5)
				ring(p, RED, 26 + i * 8, 0.45)
				sparks(p, HOT, 18, 26)
				api.shake(0.9 + i * 0.3, 0.25)
				ctx.night.strike(0.3 + i * 0.1, RED)
				Ui.sound(S.Boom, 0.6 + i * 0.1, 0.5 + i * 0.04)
				local x = (i % 2 * 2 - 1) * 22
				bolt(at(x, 110, goalZ - 6), at(x, 0, goalZ - 6), RED, 1.8, 0.4, 1)
			end,
		})
	end

	local function heroAt(t: number)
		if t < T_LEAP then
			local z = walkZ(t)
			local pose
			if t < 6.5 then
				local i = 0
				for k, s in steps do
					if t >= s then
						i = k
					end
				end
				local a = if i > 0 then span(t, steps[i], steps[i] + 0.36) else 1
				local s = math.sin(a * math.pi) * (i % 2 * 2 - 1)
				pose = { leg = s * 0.7, arm = s * 0.35, side = 0.16, nod = -0.18, bob = math.sin(a * math.pi) * 0.12 }
			else
				pose = runPose(t * 21, 1.15)
				pose.side = 0.1
			end
			local p = at(0, H, z)
			hero.pose(CFrame.lookAt(p, p + ctx.face), pose)
		elseif t < T_LAND then
			-- Up fast, hang in front of the moon, then straight down
			local upA = out3(span(t, T_LEAP, T_APEX))
			local hang = span(t, T_APEX, T_DROP)
			local down = in3(span(t, T_DROP, T_LAND))
			local y = lerp(0, 50, upA) + hang * 2.5
			y = lerp(y, 0, down)
			local z = lerp(LEAP_Z, 0, out3(span(t, T_LEAP, T_DROP)))
			-- The half turn in the air that everyone knows, and he lands back to front first
			local yaw = smooth(span(t, T_APEX - 0.2, T_DROP + 0.2)) * math.pi * 3
			local p = at(0, H + y, z)
			local tuck = math.sin(math.clamp(hang, 0, 1) * math.pi)
			hero.pose(CFrame.lookAt(p, p + ctx.face) * CFrame.Angles(0, yaw, 0), {
				raise = lerp(0.75, 0.25, hang),
				side = 0.25 + 0.5 * tuck,
				legL = -0.9 * tuck - 0.2,
				legR = 0.45 - 0.2 * tuck,
				lean = -0.2 * tuck,
				splay = 0.12,
			})
		else
			-- Landed: legs wide, arms thrown down and back. Back to the camera, then round.
			local a = t - T_LAND
			local dip = math.exp(-a * 7) * 0.9
			local splay = 0.42
			local turn = math.pi * (1 - smooth(span(a, 0.75, 0.95)))
			local breathe = math.sin(a * 5) * 0.03
			local drop = (1 - math.cos(splay)) * 2 * hero.S + dip * hero.S * 0.8
			local p = at(0, H - drop, 0)
			hero.pose(CFrame.lookAt(p, p + ctx.face) * CFrame.Angles(0, turn, 0), {
				splay = splay,
				side = 0.5 + breathe,
				armL = -0.55,
				armR = -0.55,
				lean = -0.12 + dip * 0.5,
				nod = -0.2,
			})
		end
	end

	local function frame(t: number)
		heroAt(t)
		for _, l in glow do
			l.Brightness = if t < 5.85 then 0.3 else 0.42
		end
		local chest = hero.root.Position
		if t < T_FAN then
			-- Low in front of the silhouette as the light goes
			local a = smooth(t / T_FAN)
			local rest = ctx.rest
			local eye = rest + ctx.face * lerp(24, 18, a) + ctx.right * 5 + V(0, 1.6, 0)
			return CFrame.lookAt(eye, rest + V(0, lerp(5, 8, a), 0)), 62
		elseif t < T_SEVEN then
			return reactionCam(ctx, span(t, T_FAN, T_SEVEN))
		elseif t < T_WALK then
			-- Straight down on the pitch, rising and turning slowly as the 7 burns in
			local a = span(t, T_SEVEN, T_WALK)
			local eye = at(0, lerp(50, 72, smooth(a)), 4)
			local roll = CFrame.Angles(0, 0, math.rad(lerp(-14, 4, smooth(a))))
			return CFrame.lookAt(eye, at(0, 0, 3), -ctx.face) * roll, 62
		elseif t < 5.85 then
			-- On the grass at his boots
			local z = walkZ(t)
			local a = span(t, T_WALK, 5.85)
			return CFrame.lookAt(at(4, 0.9, z + 21), at(0, lerp(2.2, 5, a), z)),
				if camera.ViewportSize.X < camera.ViewportSize.Y then 46 else 60
		elseif t < 6.5 then
			-- The face, coming out of the dark
			local a = span(t, 5.85, 6.5)
			local head = chest + V(0, H * 0.55, 0)
			return CFrame.lookAt(head + ctx.face * lerp(13, 9, a) + ctx.right * 1.4 - V(0, 2, 0), head) * CFrame.Angles(
				0,
				0,
				math.rad(-7)
			),
				42
		elseif t < T_LEAP then
			-- Backing away in front of him, flat to the ground, as he sprints at us
			local z = walkZ(t)
			local a = span(t, 6.5, T_LEAP)
			return CFrame.lookAt(at(lerp(3.5, -2, a), 1.4, z + lerp(22, 12, a)), at(0, H * 0.95, z)), lerp(66, 84, a)
		elseif t < T_APEX then
			-- Under him as he goes up past the lens
			local a = span(t, T_LEAP, T_APEX)
			return CFrame.lookAt(at(7, 2 + (chest.Y - H) * 0.5, lerp(12, 9, a)), chest), lerp(74, 52, a)
		elseif t < T_DROP then
			-- The still one: dead in front of the moon, the camera gliding round him
			local a = span(t, T_APEX, T_DROP)
			local dir = (chest - moonAt).Unit
			local side = dir:Cross(Vector3.yAxis).Unit
			local eye = chest + dir * lerp(36, 27, smooth(a)) + side * lerp(-7, 7, smooth(a)) - V(0, 1, 0)
			return CFrame.lookAt(eye, chest + V(0, lerp(3, 0.5, a), 0)), 50
		elseif t < T_LAND then
			-- From the grass, straight up at him coming down
			return CFrame.lookAt(at(0, 1.2, 15), chest), lerp(26, 70, span(t, T_DROP, T_LAND))
		elseif t < T_LAND + 0.8 then
			-- Back to camera: the number
			local a = span(t, T_LAND, T_LAND + 0.8)
			local e = out3(a)
			return CFrame.lookAt(at(lerp(7, 4, e), lerp(7, 9, e), lerp(20, 27, e)), at(0, tall * 0.72, 0)), 62
		else
			-- Then the front, low, and a slow sweep round him
			local a = span(t, T_LAND + 0.8, ctx.length)
			local ang = lerp(-0.55, 0.5, smooth(a))
			local r = lerp(23, 28, smooth(a))
			local eye = at(math.sin(ang) * r, lerp(4.5, 5.5, a), math.cos(ang) * r)
			return CFrame.lookAt(eye, at(0, lerp(tall * 0.72, tall * 0.82, a), 0)), 66
		end
	end
	return cues, frame
end

-- A goat's head, in stars: lists of points joined up in order
local GOAT = {
	{ { -1.35, 1.35 }, { -1.5, 1.95 }, { -1.15, 2.2 }, { -0.75, 1.75 }, { -0.5, 1.15 }, { -0.32, 0.78 } },
	{ { -0.32, 0.78 }, { 0, 0.9 }, { 0.32, 0.78 } },
	{ { 0.32, 0.78 }, { 0.5, 1.15 }, { 0.75, 1.75 }, { 1.15, 2.2 }, { 1.5, 1.95 }, { 1.35, 1.35 } },
	{ { -0.32, 0.78 }, { -0.5, 0.5 }, { -1.25, 0.42 }, { -0.52, 0.18 } },
	{ { 0.32, 0.78 }, { 0.5, 0.5 }, { 1.25, 0.42 }, { 0.52, 0.18 } },
	{
		{ -0.52, 0.18 },
		{ -0.36, -0.5 },
		{ -0.24, -0.95 },
		{ 0, -1.08 },
		{ 0.24, -0.95 },
		{ 0.36, -0.5 },
		{ 0.52, 0.18 },
	},
	{ { -0.24, -0.95 }, { 0, -1.75 }, { 0.24, -0.95 } },
}

function Scenes.stars(ctx)
	local at, api = ctx.at, ctx.api
	local SKY, PINK = Color3.fromRGB(120, 205, 255), Color3.fromRGB(255, 150, 200)
	local hero = performer(ctx.id)
	hero.show(false)
	local H = hero.h
	local tall = H * 1.75
	hero.light(Color3.fromRGB(235, 240, 255), 24, 0.3)
	-- Two fingers, for the sky
	for _, f in { "armL", "armR" } do
		local s = hero.S
		local p = part({
			Material = Enum.Material.SmoothPlastic,
			Color = hero.rig.entry.skin,
			Size = V(0.3, 0.7, 0.3) * s,
			Transparency = 1,
		})
		p.Name = "Finger"
		p.Parent = hero.rig.model
		table.insert(hero.rig.parts, { part = p, frame = f, offset = CFrame.new(0, -1.3 * s, 0) })
	end

	-- The goat hangs in the sky over the goal
	local skyAt = at(0, 128, ctx.goalZ - 190)
	local skyCf = CFrame.lookAt(skyAt, at(0, 8, 14))
	-- For the last shot it climbs and comes closer, so it crowns the pose
	local highCf =
		CFrame.lookAt(at(0, if camera.ViewportSize.X < camera.ViewportSize.Y then 150 else 108, -125), at(0, 8, 30))
	local scale = 27
	local function star(p): Vector3
		return skyCf * V(-p[1] * scale, p[2] * scale, 0)
	end
	local lines, stars, starAt = {}, {}, {}
	local total = 0
	for _, path in GOAT do
		total += #path - 1
	end
	local n = 0
	for _, path in GOAT do
		for i = 1, #path - 1 do
			n += 1
			table.insert(lines, {
				p = path[i],
				q = path[i + 1],
				from = (n - 1) / total,
				to = n / total,
				part = part({ Color = SKY, Size = V(0.9, 0.9, 0.1), Transparency = 1 }),
			})
		end
		for _, p in path do
			table.insert(
				stars,
				part({
					Shape = Enum.PartType.Ball,
					Color = WHITE,
					Size = V(3, 3, 3),
					Transparency = 1,
				})
			)
			table.insert(starAt, p)
		end
	end
	local eyes = {}
	for _, x in { -0.24, 0.24 } do
		table.insert(
			eyes,
			part({
				Shape = Enum.PartType.Ball,
				Color = GOLD,
				Size = V(6, 6, 6),
				Position = star({ x, 0.28 }),
				Transparency = 1,
			})
		)
	end
	-- a: how much of it is drawn. k: how bright
	local function drawGoat(a: number, k: number, color: Color3)
		for _, l in lines do
			local x = span(a, l.from, l.to)
			if x <= 0 or k <= 0 then
				l.part.Transparency = 1
			else
				local from, to = star(l.p), star(l.q)
				local e = from:Lerp(to, x)
				l.part.Transparency = 1 - k
				l.part.Color = color
				l.part.Size = V(0.9, 0.9, math.max(0.1, (e - from).Magnitude))
				l.part.CFrame = CFrame.lookAt((from + e) / 2, e + V(0, 0.001, 0))
			end
		end
		for i, s in stars do
			s.Transparency = if a * #stars >= i - 1 and k > 0 then 1 - math.min(1, k * 1.2) else 1
			s.Color = WHITE:Lerp(color, 0.2)
			s.Position = star(starAt[i])
		end
		for i, e in eyes do
			e.Transparency = if a >= 1 then 1 - k else 1
			e.Position = star({ i * 0.48 - 0.72, 0.28 })
		end
	end

	-- Times
	local T_DUST, T_SKY, T_DROP, T_TRAP, T_RUN = 0.75, 1.5, 3.65, 4.85, 5.35
	local T_MEG, T_STRIKE, T_SIGN = 8.1, 9.15, 10.3
	local far = ctx.run
	local ball, ballTrail = lightBall(1.9, SKY, 0.7, 1.5)
	ball.Transparency = 1
	ballTrail.Enabled = false

	-- The shadows he has to beat, and the big one at the end
	local GATES = {}
	for i = 1, 4 do
		local z = lerp(far - 15, 22, (i - 1) / 3)
		GATES[i] = { z = z, side = i % 2 * 2 - 1, d = performer(ctx.id, 1, Color3.fromRGB(255, 40, 70)) }
	end
	local giant = performer(ctx.id, 1.75, Color3.fromRGB(255, 40, 70))
	local GIANT_Z = 9
	-- A red patch of light under each of them
	local function patch(z: number, x: number, size: number)
		return part({
			Shape = Enum.PartType.Cylinder,
			Color = Color3.fromRGB(150, 10, 30),
			Size = V(0.12, size, size),
			CFrame = CFrame.new(at(x, 0.1, z)) * CFrame.Angles(0, 0, math.pi / 2),
			Transparency = 1,
		})
	end
	for _, g in GATES do
		g.patch = patch(g.z, g.side * 1.2, 11)
	end
	local giantPatch = patch(GIANT_Z, 0, 20)
	local function setShadows(on: boolean)
		for _, g in GATES do
			if not g.d.broken then
				g.d.show(on)
				g.d.highlight.Enabled = on
				g.patch.Transparency = if on then 0.35 else 1
			end
		end
		if not giant.broken then
			giant.show(on)
			giant.highlight.Enabled = on
			giantPatch.Transparency = if on then 0.35 else 1
		end
	end
	setShadows(false)

	-- Run time -> distance: quick feet, then slow motion through the giant's legs
	local T_SLOW, T_OUT = 7.55, 8.5
	local function runZ(t: number): number
		local slowZ, outZ = GIANT_Z + 7, GIANT_Z - 6
		if t < T_SLOW then
			return lerp(far, slowZ, span(t, T_RUN, T_SLOW) ^ 1.15)
		elseif t < T_OUT then
			return lerp(slowZ, outZ, span(t, T_SLOW, T_OUT))
		end
		return lerp(outZ, 0, out3(span(t, T_OUT, T_STRIKE)))
	end
	-- He weaves to the far side of each shadow
	local function runX(z: number): number
		local x = 0
		for _, g in GATES do
			local d = (z - g.z) / 8
			x -= g.side * 6.2 * math.exp(-d * d)
		end
		local d = (z - GIANT_Z) / 5
		return x + 5.5 * math.exp(-d * d)
	end
	local gateAt = {}
	for i, g in GATES do
		for k = 0, 400 do
			local t = T_RUN + (T_SLOW - T_RUN) * k / 400
			if runZ(t) <= g.z - 1 then
				gateAt[i] = t
				break
			end
		end
		gateAt[i] = gateAt[i] or T_SLOW
	end

	-- Eight golden balls for the end
	local gold = {}
	for i = 1, 8 do
		local b = part({
			Shape = Enum.PartType.Ball,
			Material = Enum.Material.SmoothPlastic,
			Reflectance = 0.12,
			Color = Color3.fromRGB(255, 178, 40),
			Size = V(2, 2, 2),
			Transparency = 1,
		})
		local l = Instance.new("PointLight")
		l.Color = GOLD
		l.Range = 16
		l.Brightness = 0
		l.Parent = b
		local e = emitter(b, {
			Texture = TEX .. "sparkles_main.dds",
			Color = ColorSequence.new(WHITE, GOLD),
			Size = seq(1.1, 0),
			Lifetime = NumberRange.new(0.4, 0.8),
			Speed = NumberRange.new(0.5, 2),
		})
		gold[i] = { part = b, light = l, dust = e }
	end

	local cues = {
		{
			0,
			function()
				-- The sun drops out of the sky
				ctx.night.fall(1.4, 24, Color3.fromRGB(96, 108, 150), Color3.fromRGB(40, 56, 110))

				Ui.sound(S.Shimmer, 0.7, 0.6)
				Ui.sound(S.Ambience, 0.2, 0.5, 4)
			end,
		},
		{
			T_DUST,
			function()
				-- The silhouette lets go: it breaks into light and floats up
				Mystery.Take(ctx.model)
				api.flash(SKY, 0.35, 0.5)
				Ui.sound(S.Sparkle, 0.9, 0.8, 5)
				for i = 1, 70 do
					local s = 0.35 + math.random() * 0.8
					local p0 = ctx.rest + V((math.random() - 0.5) * 8, math.random() * 11, (math.random() - 0.5) * 4)
					local p = part({
						Size = V(s, s, s),
						Color = if i % 3 == 0 then WHITE else SKY,
						CFrame = CFrame.new(p0) * CFrame.Angles(math.random() * 6, math.random() * 6, 0),
					})
					local up = V((math.random() - 0.5) * 26, 45 + math.random() * 60, (math.random() - 0.5) * 26)
					task.delay(math.random() * 0.35, function()
						tween(p, 1.8, {
							CFrame = CFrame.new(p0 + up) * CFrame.Angles(math.random() * 9, math.random() * 9, 0),
							Size = V(0.1, 0.1, 0.1),
						}, Enum.EasingStyle.Quad, Enum.EasingDirection.In).Completed:Connect(function()
							p:Destroy()
						end)
					end)
				end
			end,
		},
		{
			T_SKY + 1.72,
			function()
				-- Joined up: the eyes open
				api.flash(GOLD, 0.3, 0.5)
				api.shake(1.6, 0.5)
				Ui.sound(S.Boom, 0.9, 0.42)
				Ui.sound(S.Fanfare, 0.35, 0.7, 2)
			end,
		},
		{
			T_DROP,
			function()
				ball.Transparency = 0
				ballTrail.Enabled = true
				hero.show(true)
				for _, info in hero.rig.parts do
					if info.part.Name == "Finger" then
						info.part.Transparency = 1
					end
				end
				Ui.sound(S.Sparkle, 0.6, 1.2, 2)
			end,
		},
		{
			T_TRAP,
			function()
				-- Killed dead. The touch rolls out across the pitch as light
				local p = at(0, 0.3, far - 2.5)
				ring(p, SKY, 190, 1.1)
				ring(p, WHITE, 90, 0.7)
				sparks(p, SKY, 40, 26)
				api.shake(0.9, 0.3)
				Ui.sound(S.Bounce, 1, 0.9)
				Ui.sound(S.Chime, 0.7, 0.8)
			end,
		},
		{
			T_TRAP + 0.25,
			function()
				setShadows(true)
				Ui.sound(S.Boom, 0.6, 0.5)
				Ui.sound(S.DrumRoll, 0.5, 1.15, T_SLOW - T_TRAP - 0.2)
				ctx.night.strike(0.5, Color3.fromRGB(255, 60, 90))
			end,
		},
		{
			T_SLOW,
			function()
				Ui.sound(S.Whoosh, 0.9, 0.35)
				Ui.sound(S.Shimmer, 0.6, 0.6)
			end,
		},
		{
			T_MEG + 0.28,
			function()
				giant.shatter(at(0, 0, GIANT_Z + 6), SKY, 34)
				giantPatch.Transparency = 1
				api.flash(WHITE, 0.45, 0.3)
				api.shake(2.6, 0.5)
				ring(at(0, 0.3, GIANT_Z), SKY, 110, 0.6)
				Ui.sound(S.Boom, 1, 0.5)
				Ui.sound(S.Sparkle, 0.9, 1.1, 2)
				Ui.sound(S.Cheer, 0.7, 1.1, 3)
			end,
		},
		{
			T_STRIKE,
			function()
				-- Straight up, into the goat
				local p = at(0, 1, -2)
				ring(p, WHITE, 80, 0.5)
				sparks(p, SKY, 60, 50)
				api.shake(2, 0.35, Vector3.yAxis)
				Ui.sound(S.Kick, 1, 0.8)
				Ui.sound(S.Whoosh, 0.9, 0.8)
			end,
		},
		{
			T_STRIKE + 0.85,
			function()
				-- The whole sky goes off
				api.flash(WHITE, 0.7, 0.45)
				api.shake(3, 0.7)
				ball.Transparency = 1
				ballTrail.Enabled = false
				for _, d in ball:GetChildren() do
					if d:IsA("ParticleEmitter") or d:IsA("PointLight") then
						d.Enabled = false
					end
				end
				Ui.sound(S.Boom, 1, 0.35)
				Ui.sound(S.Boom, 0.8, 0.8)
				Ui.sound(S.Cheer, 1, 1, 6)
				local points = {}
				for i = 1, 8 do
					table.insert(points, at((i - 4.5) * 16, 0, ctx.goalZ - 40 - (i % 3) * 10))
				end
				GoalBlast.Fireworks(points, GOLD, 1)
			end,
		},
		{
			T_SIGN,
			function()
				local o = at(0, 0, 0)
				-- A shaft of light, and the fingers go up
				local shaft = part({
					Shape = Enum.PartType.Cylinder,
					Color = Color3.fromRGB(255, 240, 200),
					Transparency = 0.93,
					Size = V(300, 1, 1),
					CFrame = CFrame.new(o + V(0, 150, 0)) * CFrame.Angles(0, 0, math.pi / 2),
				})
				tween(shaft, 0.5, { Size = V(300, 15, 15) }, Enum.EasingStyle.Back)
				ring(o + V(0, 0.2, 0), GOLD, 150, 0.9)
				ring(o + V(0, 0.3, 0), SKY, 220, 1.2)
				for _, info in hero.rig.parts do
					if info.part.Name == "Finger" then
						info.part.Transparency = 0
					end
				end
				for i, g in gold do
					task.delay(i * 0.07, function()
						g.part.Transparency = 0
						g.light.Brightness = 0.12
						g.dust.Rate = 22
						Ui.sound(S.Chime, 0.45, 0.7 + i * 0.1)
					end)
				end
				api.shake(1.4, 0.4)
				Ui.sound(S.Boom, 0.8, 0.5)
			end,
		},
		{
			T_SIGN + 0.95,
			function()
				nameCard("PESSI", "GOAT  •  99 OVR", SKY, 0.77)
				Ui.sound(S.Fanfare, 0.8, 1, 6)
			end,
		},
	}
	for i, g in GATES do
		table.insert(cues, {
			gateAt[i],
			function()
				g.patch.Transparency = 1
				g.d.shatter(at(runX(runZ(gateAt[i])), 0, g.z + 3), if i % 2 == 0 then PINK else SKY, 22)
				api.shake(1.3, 0.22)
				api.flash(SKY, 0.16, 0.15)
				Ui.sound(S.Whoosh, 0.8, 0.9 + i * 0.12)
				Ui.sound(S.Boom, 0.6, 0.9 + i * 0.1)
				Ui.sound(S.Chime, 0.5, 0.8 + i * 0.14)
			end,
		})
	end

	local goalward = -ctx.face
	local trapSpot = at(0.9, 0.95, far - 3)
	local function heroAt(t: number)
		-- The shadows sway, and lunge as he arrives
		for _, g in GATES do
			if not g.d.broken then
				local near = math.clamp(1 - math.abs(runZ(t) - g.z) / 14, 0, 1)
				local p = at(g.side * 1.2 - g.side * 2 * near, g.d.h * (1 - 0.12 * near), g.z)
				g.d.pose(CFrame.lookAt(p, p + ctx.face) * CFrame.Angles(0, 0, g.side * 0.35 * near), {
					side = 0.35 + 0.5 * near,
					lean = 0.2 + 0.4 * near,
					splay = 0.22,
					legR = 0.9 * near,
					bob = math.sin(t * 6 + g.z) * 0.06,
				})
			end
		end
		if not giant.broken then
			local p = at(0, giant.h * 0.94, GIANT_Z)
			giant.pose(CFrame.lookAt(p, p + ctx.face), {
				side = 0.55 + math.sin(t * 5) * 0.05,
				splay = 0.36,
				lean = 0.12,
			})
		end

		if t < T_RUN then
			-- Waiting for the star with his foot out
			local p = at(0, H, far)
			local cushion = if t > T_TRAP - 0.28 then math.sin(span(t, T_TRAP - 0.28, T_TRAP + 0.24) * math.pi) else 0
			hero.pose(CFrame.lookAt(p, p + goalward), {
				legR = 0.85 * cushion + 0.1,
				side = 0.22 + 0.2 * cushion,
				nod = if t < T_TRAP - 0.3 then 0.5 else lerp(0.5, -0.35, span(t, T_TRAP - 0.3, T_TRAP)),
				lean = 0.04,
			})
			local a = span(t, T_DROP, T_TRAP)
			-- Falls like a feather: side to side, slower as it lands
			local sway = math.sin(a * 9) * (1 - a) * 5
			local top = trapSpot + V(0, 46, 0) + ctx.right * 4
			ball.CFrame = CFrame.new(top:Lerp(trapSpot, out3(a * 0.96 + 0.04)) + ctx.right * sway)
		elseif t < T_STRIKE then
			local z = runZ(t)
			local x = runX(z)
			local ahead = runX(z - 1.5)
			local dir = (goalward * 1.5 + ctx.right * (ahead - x)).Unit
			local slow = t >= T_SLOW and t < T_OUT
			local phase = if slow then T_SLOW * 24 + (t - T_SLOW) * 7 else t * 24
			local p = at(x, H, z)
			local bank = math.clamp((ahead - x) * 0.35, -0.5, 0.5)
			local pose = runPose(phase, if slow then 1.2 else 1)
			pose.side = 0.3
			hero.pose(CFrame.lookAt(p, p + dir) * CFrame.Angles(0, 0, -bank), pose)
			-- The ball stays on a string, except past the giant: through the legs
			local tap = math.abs(math.sin(phase * 0.5))
			local bz = z - 3.4 - tap * 1.6
			local bx = runX(bz + 1.5) * 0.86
			local meg = math.exp(-(((bz - GIANT_Z) / 8) ^ 2))
			ball.CFrame = CFrame.new(at(lerp(bx, 0, meg), 0.95, bz)) * CFrame.Angles(t * 12, 0, 0)
		elseif t < T_SIGN then
			-- Laces through it, then watches it go
			local a = t - T_STRIKE
			local p = at(0, H, 0)
			local kick = math.sin(span(a, 0, 0.4) * math.pi)
			local turn = smooth(span(a, 0.55, 1.05)) * math.pi
			hero.pose(CFrame.lookAt(p, p + goalward) * CFrame.Angles(0, turn, 0), {
				legR = 1.9 * kick,
				lean = -0.3 * kick,
				side = 0.35 + 0.4 * kick,
				nod = 0.45 * span(a, 0.2, 0.5),
			})
			ball.CFrame =
				CFrame.new(at(0, 1, -2.4):Lerp(star({ 0, 0.3 }), in3(span(a, 0, 0.85)) * 0.6 + span(a, 0, 0.85) * 0.4))
		else
			local a = t - T_SIGN
			local up = out3(span(a, 0, 0.35))
			local hop = math.sin(span(a, 0, 0.4) * math.pi) * 1.6
			local p = at(0, H + hop, 0)
			hero.pose(CFrame.lookAt(p, p + ctx.face), {
				raise = up,
				nod = 0.5 * up,
				lean = -0.1 * up,
				bob = math.sin(a * 2.4) * 0.03,
			})
			for i, g in gold do
				local ang = i / 8 * math.pi * 2 + a * 1.1
				local rise = out3(span(a, i * 0.07, i * 0.07 + 0.5))
				local r = lerp(2, 8, rise)
				local y = lerp(1, tall * 1.42 + math.sin(a * 2 + i) * 0.6, rise)
				g.part.CFrame = CFrame.new(at(math.cos(ang) * r, y, math.sin(ang) * r))
			end
		end
	end

	local function frame(t: number)
		heroAt(t)
		-- The constellation: drawn, folded into one star, and back in gold at the end
		if t < T_SKY then
			drawGoat(0, 0, SKY)
		elseif t < T_DROP then
			local a = span(t, T_SKY, T_SKY + 1.7)
			drawGoat(a, 1, SKY:Lerp(GOLD, smooth(span(t, T_SKY + 1.7, T_SKY + 1.9))))
		elseif t < T_STRIKE + 0.85 then
			drawGoat(1, 0.25, SKY)
		else
			if t >= T_SIGN then
				skyCf = highCf
				scale = 19
			end
			drawGoat(1, 1, GOLD)
		end

		local body = hero.root.Position
		if t < T_SKY then
			-- Low on the silhouette, then up with the dust
			local a = smooth(span(t, 0.5, T_SKY))
			local rest = ctx.rest
			local eye = rest + ctx.face * 24 + ctx.right * -4 + V(0, 2.2, 0)
			return CFrame.lookAt(eye, rest + V(0, lerp(6, 34, a), 0)), lerp(60, 70, a)
		elseif t < T_DROP then
			-- The sky, pushing in as the goat draws itself
			local a = span(t, T_SKY, T_DROP)
			local eye = at(0, 8, 14) + (skyAt - at(0, 8, 14)).Unit * lerp(0, 34, smooth(a))
			return CFrame.lookAt(eye, skyAt + V(0, 5, 0)) * CFrame.Angles(0, 0, math.rad(lerp(-5, 2, a))),
				lerp(48, 42, a)
		elseif t < T_DROP + 0.55 then
			-- Him, looking up at it
			local a = span(t, T_DROP, T_DROP + 0.55)
			local head = body + V(0, H * 0.4, 0)
			return CFrame.lookAt(head - ctx.face * lerp(15, 13, a) + ctx.right * 5 + V(0, -5, 0), head + V(0, 3, 0)), 58
		elseif t < T_RUN then
			-- The touch, at grass height
			local a = span(t, T_DROP + 0.55, T_RUN)
			return CFrame.lookAt(
				trapSpot + ctx.right * lerp(19, 15, a) - ctx.face * lerp(12, 9, a) + V(0, 0.6, 0),
				trapSpot + ctx.face * 2 + V(0, lerp(9, 4.5, smooth(a * 1.6)), 0)
			),
				50
		elseif t < T_SLOW then
			-- Right behind him, low, swinging through the gaps
			local z = runZ(t)
			local lag = runX(z + 7)
			local a = span(t, T_RUN, T_SLOW)
			return CFrame.lookAt(at(lag * 0.45 + 2, lerp(15, 11, a), z + lerp(27, 22, a)), at(runX(z) * 0.4, 4, z - 12))
				* CFrame.Angles(0, 0, math.rad(-(runX(z - 2) - runX(z)) * 4)),
				lerp(62, 74, a)
		elseif t < T_OUT then
			-- On the grass on the other side, looking back through the giant's legs
			local a = span(t, T_SLOW, T_OUT)
			return CFrame.lookAt(at(lerp(-2, 1.5, a), 1.1, GIANT_Z - 19), at(0, lerp(6, 4.5, a), GIANT_Z)),
				lerp(62, 56, a)
		elseif t < T_STRIKE + 0.25 then
			-- Round the front for the strike
			local a = span(t, T_OUT, T_STRIKE + 0.25)
			return CFrame.lookAt(at(lerp(15, 11, a), 1.8, lerp(-13, -11, a)), body + V(0, 1, 0)), 60
		elseif t < T_SIGN then
			-- Up with the ball into the stars
			local a = span(t, T_STRIKE + 0.25, T_SIGN)
			return CFrame.lookAt(at(6, 2, 24), ball.Position:Lerp(star({ 0, 0.4 }), smooth(a * 1.5))), lerp(66, 50, a)
		else
			-- The pose: from his boots up, and round, with the golden goat over him
			local a = span(t, T_SIGN, ctx.length)
			local e = smooth(a)
			local ang = lerp(0.6, -0.28, e)
			local r = lerp(22, 35, e)
			local eye = at(math.sin(ang) * r, lerp(1.2, 3, e), math.cos(ang) * r)
			return CFrame.lookAt(eye, at(0, lerp(tall * 0.8, tall * 1.3, e), 0)), lerp(60, 72, e)
		end
	end
	return cues, frame
end

-- Zone gates span the whole pitch, right across the overhead and moon shots. They step out
-- for the scene. Returns the undo.
local function hideGates(near: Vector3)
	local hidden = {}
	for _, d in workspace:GetDescendants() do
		if d:IsA("BasePart") and (string.find(d.Name, "^Gate") or string.find(d.Name, "^ZoneSign")) then
			if math.abs(d.Position.Z - near.Z) < 400 then
				table.insert(hidden, d)
			end
		end
	end
	local function set(on: boolean)
		for _, p in hidden do
			p.LocalTransparencyModifier = if on then 0 else 1
			for _, g in p:GetChildren() do
				if g:IsA("SurfaceGui") or g:IsA("BillboardGui") then
					g.Enabled = on
				end
			end
		end
	end
	set(false)
	return function()
		set(true)
	end
end

local SCENE_OF = { Pessi = "stars", Pendaldo = "storm" }

function GoatEntrance.Play(result, api)
	local model = result.model
	local length = GoatEntrance.Length(result.id)
	local torso = model and model.PrimaryPart
	if length <= 0 or not torso then
		return
	end
	local entry = Roster.ById[result.id]
	-- Where the silhouette stands, and the stage in front of the goal where they end up
	local rest = Mystery.Where(model) or (torso.Position * V(1, 0, 1))
	local stage = result.stage or rest
	local face = torso.CFrame.LookVector * V(1, 0, 1)
	face = if face.Magnitude > 0.01 then face.Unit else V(0, 0, -1)
	local base = CFrame.lookAt(stage, stage + face)
	local ctx = {
		id = result.id,
		model = model,
		api = api,
		length = length,
		rest = rest,
		face = face,
		right = base.RightVector,
		goalZ = -(stage - rest).Magnitude,
		home = math.max(20, math.abs(stage.Z)),
		run = math.clamp(math.abs(stage.Z) - 6, 34, 78),
		night = makeNight(),
		at = function(x: number, y: number, z: number): Vector3
			return base * V(x, y, -z)
		end,
	}
	local cues, frame = Scenes[SCENE_OF[entry.name] or "storm"](ctx)
	table.sort(cues, function(a, b)
		return a[1] < b[1]
	end)

	local showGates = hideGates(stage)
	local t, next_ = 0, 1
	local done = false
	local studio = RunService:IsStudio()
	RunService:BindToRenderStep("GoatEntrance", Enum.RenderPriority.Camera.Value - 1, function(dt)
		if done then
			return
		end
		t += dt
		local hold = if studio then workspace:GetAttribute("KfpEntranceAt") else nil
		if hold then
			t = math.min(t, hold)
		end
		while cues[next_] and cues[next_][1] <= t do
			task.spawn(cues[next_][2])
			next_ += 1
		end
		local cf, fov = frame(math.min(t, length - 0.001))
		-- Upright phones see a narrow slice: open the lens up so the shot still fits
		local vp = camera.ViewportSize
		if vp.X < vp.Y then
			fov = math.min(100, fov * 1.22)
		end
		api.cam(cf, fov)
		if t >= length or not api.active() then
			done = true
		end
	end)
	while not done do
		task.wait()
	end
	RunService:UnbindFromRenderStep("GoatEntrance")
	-- Back to the real pitch behind a white flash
	api.flash(WHITE, 1, 0.6)
	ctx.night.restore(0.8)
	-- The camera still circles them for a while: the gates come back when the kick ends
	task.spawn(function()
		while api.active() do
			task.wait(0.2)
		end
		showGates()
	end)
	folder:ClearAllChildren()
	for _, c in gui:GetChildren() do
		c:Destroy()
	end
end

return GoatEntrance
