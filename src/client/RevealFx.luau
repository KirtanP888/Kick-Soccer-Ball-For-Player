-- Cinematic effects for catching a footballer:
--   Mystery(model)  -> letterbox, dark grade, depth of field, orbs circling the silhouette,
--                      a slow sunburst behind them. Returns a handle with :Tier() and :Stop().
--   Explode(model, rarityIndex, golden) -> orbs implode, then shockwaves, bright sunburst,
--                      a 3D rarity title, sparks, and fireworks for the rarest pulls.
--   Finish()        -> bars out, lighting back to normal.
-- Everything is local to this client.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Ui = require(script.Parent:WaitForChild("Ui"))

local RevealFx = {}

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

local RAINBOW = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 80, 80)),
	ColorSequenceKeypoint.new(0.25, Color3.fromRGB(255, 220, 60)),
	ColorSequenceKeypoint.new(0.5, Color3.fromRGB(80, 255, 120)),
	ColorSequenceKeypoint.new(0.75, Color3.fromRGB(80, 160, 255)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(220, 80, 255)),
})
local GOLD = Color3.fromRGB(255, 205, 60)

local function tween(obj, time, props, style, dir)
	local tw = TweenService:Create(
		obj,
		TweenInfo.new(time, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out),
		props
	)
	tw:Play()
	return tw
end

local fxFolder = Instance.new("Folder")
fxFolder.Name = "RevealFx"
fxFolder.Parent = workspace

local function neon(props)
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
	p.Parent = fxFolder
	return p
end

local lightning -- forward declaration, defined with the reveal effects

------------------------------------------------------------------------
-- Screen: letterbox bars
------------------------------------------------------------------------

local screen = Instance.new("ScreenGui")
screen.Name = "RevealFx"
screen.IgnoreGuiInset = true
screen.ResetOnSpawn = false
-- Under KickGui: the bars are background, so the odds panel, the result card and the HUD
-- that comes back for the card are never covered by them
screen.DisplayOrder = -1
screen.Parent = player:WaitForChild("PlayerGui")

local bars = {}
for i, anchorY in { 0, 1 } do
	local bar = Instance.new("Frame")
	bar.BackgroundColor3 = Color3.new(0, 0, 0)
	bar.BorderSizePixel = 0
	bar.AnchorPoint = Vector2.new(0, anchorY)
	bar.Position = UDim2.fromScale(0, anchorY)
	bar.Size = UDim2.fromScale(1, 0)
	bar.ZIndex = 1
	bar.Parent = screen
	bars[i] = bar
end

local function barsIn()
	for _, b in bars do
		tween(b, 0.45, { Size = UDim2.fromScale(1, 0.11) })
	end
end

local function barsOut()
	for _, b in bars do
		tween(b, 0.5, { Size = UDim2.fromScale(1, 0) })
	end
end

------------------------------------------------------------------------
-- Lighting: local post-processing that only exists while revealing
------------------------------------------------------------------------

local grade = Instance.new("ColorCorrectionEffect")
grade.Name = "RevealGrade"
grade.Enabled = false
grade.Parent = Lighting

local bloom = Instance.new("BloomEffect")
bloom.Name = "RevealBloom"
bloom.Intensity = 0
bloom.Size = 40
bloom.Threshold = 0.85
bloom.Parent = Lighting

local dof = Instance.new("DepthOfFieldEffect")
dof.Name = "RevealDof"
dof.Enabled = false
dof.FarIntensity = 0
dof.NearIntensity = 0
dof.InFocusRadius = 14
dof.Parent = Lighting

------------------------------------------------------------------------
-- Sunburst: spinning light rays drawn behind a model
------------------------------------------------------------------------

local function makeSunburst(adornee: BasePart, color: Color3, studs: number, rays: number)
	local bb = Instance.new("BillboardGui")
	bb.Name = "Sunburst"
	bb.Adornee = adornee
	bb.Size = UDim2.fromScale(studs, studs)
	bb.StudsOffset = Vector3.new(0, 0, -5) -- pushed back so the player stands in front
	bb.LightInfluence = 0
	bb.ResetOnSpawn = false
	bb.Parent = screen.Parent
	local list = {}
	for i = 1, rays do
		local r = Instance.new("Frame")
		r.AnchorPoint = Vector2.new(0.5, 0.5)
		r.Position = UDim2.fromScale(0.5, 0.5)
		r.Size = UDim2.fromScale(if i % 2 == 0 then 0.05 else 0.09, 1)
		r.BackgroundColor3 = color
		r.BorderSizePixel = 0
		r.BackgroundTransparency = 1
		local g = Instance.new("UIGradient")
		g.Rotation = 90
		g.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.35, 0.55),
			NumberSequenceKeypoint.new(0.5, 0.15),
			NumberSequenceKeypoint.new(0.65, 0.55),
			NumberSequenceKeypoint.new(1, 1),
		})
		g.Parent = r
		r.Parent = bb
		list[i] = { frame = r, base = (i - 1) * 180 / rays, gradient = g }
	end
	local glow = Instance.new("Frame")
	glow.AnchorPoint = Vector2.new(0.5, 0.5)
	glow.Position = UDim2.fromScale(0.5, 0.5)
	glow.Size = UDim2.fromScale(0.45, 0.45)
	glow.BackgroundColor3 = color
	glow.BackgroundTransparency = 1
	glow.BorderSizePixel = 0
	local gc = Instance.new("UICorner")
	gc.CornerRadius = UDim.new(1, 0)
	gc.Parent = glow
	local gg = Instance.new("UIGradient")
	gg.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.5, 0.2),
		NumberSequenceKeypoint.new(1, 1),
	})
	gg.Parent = glow
	glow.Parent = bb

	local sb = { gui = bb, rays = list, glow = glow, spin = 0, speed = 20, alpha = 1 }
	function sb.setColor(c: Color3)
		for _, r in list do
			r.frame.BackgroundColor3 = c
		end
		glow.BackgroundColor3 = c
	end
	function sb.setAlpha(a: number)
		-- a: 0 = invisible, 1 = full
		sb.alpha = a
		for _, r in list do
			r.frame.BackgroundTransparency = 1 - a
		end
		glow.BackgroundTransparency = 1 - a * 0.8
	end
	function sb.rainbow()
		for i, r in list do
			r.frame.BackgroundColor3 = RAINBOW.Keypoints[(i % #RAINBOW.Keypoints) + 1].Value
		end
	end
	function sb.step(dt)
		sb.spin += dt * sb.speed
		for _, r in list do
			r.frame.Rotation = r.base + sb.spin
		end
	end
	function sb.destroy()
		bb:Destroy()
	end
	return sb
end

------------------------------------------------------------------------
-- Mystery phase
------------------------------------------------------------------------

local active = nil -- current mystery handle

function RevealFx.Mystery(model: Model)
	local root = model and model.PrimaryPart
	if not root then
		return nil
	end
	local ext = model:GetExtentsSize()
	local center = root.Position
	local radius = math.max(ext.X, ext.Y * 0.55) + 2.5

	barsIn()
	grade.Enabled = true
	grade.Brightness = 0
	grade.Saturation = 0
	grade.Contrast = 0
	grade.TintColor = Color3.new(1, 1, 1)
	tween(grade, 0.6, { Brightness = -0.12, Saturation = -0.55, Contrast = 0.2 })
	dof.Enabled = true
	dof.FocusDistance = (camera.CFrame.Position - center).Magnitude
	tween(dof, 0.8, { FarIntensity = 0.65 })

	local sb = makeSunburst(root, Color3.new(1, 1, 1), ext.Y * 3.2, 14)
	sb.setAlpha(0)
	sb.speed = 12

	-- Orbs circling the silhouette with streaky trails
	local orbs = {}
	for i = 1, 6 do
		local orb = neon({
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(0.5, 0.5, 0.5),
			Color = Color3.new(1, 1, 1),
			Position = center,
		})
		local a0 = Instance.new("Attachment")
		a0.Position = Vector3.new(0, 0.3, 0)
		a0.Parent = orb
		local a1 = Instance.new("Attachment")
		a1.Position = Vector3.new(0, -0.3, 0)
		a1.Parent = orb
		local trail = Instance.new("Trail")
		trail.Attachment0 = a0
		trail.Attachment1 = a1
		trail.Lifetime = 0.35
		trail.LightEmission = 1
		trail.FaceCamera = true
		trail.Transparency = NumberSequence.new(0.1, 1)
		trail.WidthScale = NumberSequence.new(1, 0)
		trail.Color = ColorSequence.new(Color3.new(1, 1, 1))
		trail.Parent = orb
		orbs[i] = { part = orb, trail = trail, offset = (i - 1) / 6 * math.pi * 2, tilt = (i % 3 - 1) * 0.5 }
	end

	local h = {
		model = model,
		root = root,
		center = center,
		radius = radius,
		ext = ext,
		sunburst = sb,
		orbs = orbs,
		angle = 0,
		speed = 2.2,
		level = 0,
		t0 = os.clock(),
	}
	h.conn = RunService.RenderStepped:Connect(function(dt)
		local t = os.clock() - h.t0
		h.angle += dt * h.speed
		local c = h.center
		for i, o in h.orbs do
			local a = h.angle + o.offset
			local y = math.sin(a * 1.3 + i) * h.ext.Y * 0.35 + o.tilt * math.cos(a) * 3
			o.part.Position = c + Vector3.new(math.cos(a) * h.radius, y, math.sin(a) * h.radius)
		end
		sb.step(dt)
		-- Breathing glow behind the silhouette
		sb.setAlpha(math.clamp(t / 0.8, 0, 1) * (0.25 + 0.08 * math.sin(t * 6) + h.level * 0.06))
		dof.FocusDistance = (camera.CFrame.Position - c).Magnitude
	end)

	-- Each step up a tier: faster orbs, new color, bigger rays
	function h.Tier(_, tierIndex: number, color: Color3)
		h.level = tierIndex
		h.speed = 2.2 + tierIndex * 0.9
		sb.speed = 12 + tierIndex * 10
		sb.setColor(color)
		for _, o in h.orbs do
			o.part.Color = color
			o.trail.Color = ColorSequence.new(color)
		end
		tween(grade, 0.25, { TintColor = Color3.new(1, 1, 1):Lerp(color, 0.25) })
		h.radius *= 0.96
		-- Rare pulls start crackling with lightning before anyone knows who it is
		if tierIndex >= 4 then
			local ground = h.center - Vector3.new(0, h.ext.Y / 2, 0)
			for i = 1, tierIndex - 3 do
				local a = math.random() * math.pi * 2
				lightning(ground + Vector3.new(math.cos(a) * 9, 0, math.sin(a) * 9), color, i * 0.08)
			end
		end
		if tierIndex >= 6 then
			tween(grade, 0.3, { Brightness = -0.25, Contrast = 0.35 })
		end
	end

	function h.Stop(_)
		if h.conn then
			h.conn:Disconnect()
			h.conn = nil
		end
	end

	active = h
	return h
end

------------------------------------------------------------------------
-- Reveal explosion
------------------------------------------------------------------------

local function shockwave(pos: Vector3, color: Color3, size: number, delay: number, time: number)
	task.delay(delay, function()
		local ring = neon({
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(0.25, 2, 2),
			CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.pi / 2),
			Color = color,
			Transparency = 0.1,
		})
		tween(ring, time, { Size = Vector3.new(0.25, size, size), Transparency = 1 })
		task.delay(time, function()
			ring:Destroy()
		end)
	end)
end

local function sphereBlast(pos: Vector3, color: Color3, size: number)
	local s = neon({
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(1, 1, 1),
		Position = pos,
		Color = color,
		Transparency = 0.15,
		Material = Enum.Material.ForceField,
	})
	tween(s, 0.5, { Size = Vector3.new(size, size, size), Transparency = 1 })
	task.delay(0.55, function()
		s:Destroy()
	end)
end

local function sparks(pos: Vector3, color: Color3, count: number, speed: number)
	local holder = neon({ Size = Vector3.new(1, 1, 1), Position = pos, Transparency = 1 })
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	pe.Color = ColorSequence.new(color)
	pe.LightEmission = 1
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.4), NumberSequenceKeypoint.new(1, 0) })
	pe.Lifetime = NumberRange.new(0.6, 1.4)
	pe.Speed = NumberRange.new(speed * 0.5, speed)
	pe.SpreadAngle = Vector2.new(180, 180)
	pe.Drag = 2
	pe.Acceleration = Vector3.new(0, -12, 0)
	pe.Rate = 0
	pe.Parent = holder
	pe:Emit(count)
	task.delay(2, function()
		holder:Destroy()
	end)
end

local function firework(origin: Vector3, color: Color3, delay: number)
	task.delay(delay, function()
		local rocket = neon({
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(0.7, 0.7, 0.7),
			Position = origin,
			Color = color,
		})
		local a0 = Instance.new("Attachment")
		a0.Parent = rocket
		local a1 = Instance.new("Attachment")
		a1.Position = Vector3.new(0, -0.5, 0)
		a1.Parent = rocket
		local trail = Instance.new("Trail")
		trail.Attachment0 = a0
		trail.Attachment1 = a1
		trail.Lifetime = 0.4
		trail.LightEmission = 1
		trail.Color = ColorSequence.new(color)
		trail.FaceCamera = true
		trail.Parent = rocket
		local top = origin + Vector3.new(math.random(-8, 8), 26 + math.random() * 14, math.random(-8, 8))
		local tw = tween(rocket, 0.7, { Position = top }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		tw.Completed:Wait()
		rocket.Transparency = 1
		sparks(top, color, 45, 28)
		sphereBlast(top, color, 10)
		Ui.sound(Ui.Sounds.Boom, 0.18, 1.4 + math.random() * 0.4, 1.2)
		task.delay(0.5, function()
			rocket:Destroy()
		end)
	end)
end

-- Jagged lightning bolt from the sky to a point on the ground
function lightning(target: Vector3, color: Color3, delay: number)
	task.delay(delay, function()
		local top = target + Vector3.new(math.random(-6, 6), 70, math.random(-6, 6))
		local segs = {}
		local prev = top
		for i = 1, 8 do
			local a = i / 8
			local p = top:Lerp(target, a)
			if i < 8 then
				p += Vector3.new(math.random() * 5 - 2.5, 0, math.random() * 5 - 2.5)
			end
			local len = (p - prev).Magnitude
			table.insert(
				segs,
				neon({
					Size = Vector3.new(0.6, 0.6, len),
					CFrame = CFrame.lookAt((prev + p) / 2, p),
					Color = color:Lerp(Color3.new(1, 1, 1), 0.5),
				})
			)
			prev = p
		end
		sparks(target, color, 18, 18)
		Ui.sound(Ui.Sounds.Boom, 0.22, 1.6 + math.random() * 0.3, 1)
		for _, seg in segs do
			tween(seg, 0.35, { Transparency = 1, Size = seg.Size * Vector3.new(0.2, 0.2, 1) })
		end
		task.delay(0.4, function()
			for _, seg in segs do
				seg:Destroy()
			end
		end)
	end)
end

-- Glowing rings that rise up around the player (Icons and GOATs)
local function haloRings(ground: Vector3, color: Color3, count: number)
	for i = 1, count do
		task.delay(i * 0.22, function()
			local ring = neon({
				Shape = Enum.PartType.Cylinder,
				Size = Vector3.new(0.3, 9, 9),
				CFrame = CFrame.new(ground) * CFrame.Angles(0, 0, math.pi / 2),
				Color = color,
				Transparency = 0.2,
				Material = Enum.Material.ForceField,
			})
			tween(ring, 1.6, {
				CFrame = CFrame.new(ground + Vector3.new(0, 24, 0)) * CFrame.Angles(0, 0, math.pi / 2),
				Size = Vector3.new(0.3, 3, 3),
				Transparency = 1,
			}, Enum.EasingStyle.Sine)
			task.delay(1.7, function()
				ring:Destroy()
			end)
		end)
	end
end

-- Fiery meteors circling overhead then slamming down (Mythic+)
local function meteorShower(ground: Vector3, color: Color3, count: number)
	for i = 1, count do
		local start = ground + Vector3.new(math.random(-40, 40), 90, math.random(-40, 40))
		local land = ground + Vector3.new(math.random(-18, 18), 0, math.random(-18, 18))
		task.delay(0.1 + i * 0.15, function()
			local m = neon({
				Shape = Enum.PartType.Ball,
				Size = Vector3.new(1.6, 1.6, 1.6),
				Position = start,
				Color = color,
			})
			local fire = Instance.new("Fire")
			fire.Size = 4
			fire.Heat = 0
			fire.Color = color
			fire.SecondaryColor = Color3.new(1, 1, 1)
			fire.Parent = m
			local tw = tween(m, 0.55, { Position = land }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			tw.Completed:Wait()
			shockwave(land + Vector3.new(0, 0.2, 0), color, 12, 0, 0.4)
			sparks(land, color, 14, 16)
			m:Destroy()
		end)
	end
end

-- Big 3D rarity title that slams in over the player's head
local function rarityTitle(root: BasePart, height: number, rarity, golden: boolean)
	local bb = Instance.new("BillboardGui")
	bb.Adornee = root
	bb.Size = UDim2.fromScale(1, 0.3)
	bb.StudsOffsetWorldSpace = Vector3.new(0, height, 0)
	bb.LightInfluence = 0
	bb.AlwaysOnTop = true
	bb.ResetOnSpawn = false
	bb.Parent = screen.Parent
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.Text = (if golden then "GOLDEN " else "") .. string.upper(rarity.name) .. "!"
	label.TextColor3 = if golden then GOLD else rarity.color
	local st = Instance.new("UIStroke")
	st.Thickness = 4
	st.Parent = label
	label.Parent = bb
	if rarity.name == "GOAT" or rarity.name == "Icon" then
		label.TextColor3 = Color3.new(1, 1, 1)
		local g = Instance.new("UIGradient")
		g.Color = if rarity.name == "GOAT"
			then RAINBOW
			else ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(255, 200, 60))
		g.Parent = label
		task.spawn(function()
			while g.Parent do
				g.Offset = Vector2.new(((os.clock() * 0.8) % 2) - 1, 0)
				RunService.RenderStepped:Wait()
			end
		end)
	end
	local w = 10 + #label.Text * 1.2
	tween(bb, 0.35, { Size = UDim2.fromScale(w, w * 0.22) }, Enum.EasingStyle.Back)
	task.delay(2.6, function()
		tween(label, 0.4, { TextTransparency = 1 })
		tween(st, 0.4, { Transparency = 1 })
		task.wait(0.45)
		bb:Destroy()
	end)
end

-- encore: they've just had a whole entrance, so leave the meteors out
function RevealFx.Explode(model: Model, rarityIndex: number, golden: boolean, encore: boolean?)
	local rarity = Config.Rarities[rarityIndex]
	local color = if golden then GOLD else rarity.color
	local h = active
	local root = model and model.PrimaryPart
	if not root or not model.Parent then
		RevealFx.Cancel()
		return
	end
	local center = root.Position
	local ext = model:GetExtentsSize()
	local ground = Vector3.new(center.X, center.Y - ext.Y / 2 + 0.3, center.Z)
	local power = rarityIndex + (if golden then 1 else 0)

	-- 1. Implosion: orbs rush into the player
	if h then
		h:Stop()
		for _, o in h.orbs do
			tween(
				o.part,
				0.18,
				{ Position = center, Size = Vector3.new(0.2, 0.2, 0.2) },
				Enum.EasingStyle.Quad,
				Enum.EasingDirection.In
			)
			task.delay(0.25, function()
				o.part:Destroy()
			end)
		end
	end

	-- 2. Explosion
	task.delay(0.16, function()
		sphereBlast(center, color, 8 + power * 3)
		sparks(center, color, 20 + power * 12, 20 + power * 5)
		sparks(center, Color3.new(1, 1, 1), 10 + power * 4, 30)
		shockwave(ground, color, 16 + power * 6, 0, 0.55)
		if power >= 3 then
			shockwave(ground, Color3.new(1, 1, 1), 22 + power * 7, 0.12, 0.7)
		end
		if power >= 5 then
			shockwave(ground, color, 30 + power * 8, 0.26, 0.9)
		end

		-- Lighting: punch of brightness and bloom, then settle
		grade.Enabled = true
		grade.Brightness = if encore then 0.2 else 0.25 + power * 0.04
		grade.Saturation = 0.35
		grade.Contrast = 0.1
		grade.TintColor = Color3.new(1, 1, 1):Lerp(color, 0.15)
		tween(grade, 1.4, {
			Brightness = 0,
			Saturation = 0.12,
			Contrast = 0,
			TintColor = Color3.new(1, 1, 1),
		})
		bloom.Intensity = 0.6 + power * 0.2
		tween(bloom, 1.6, { Intensity = 0 })
		tween(dof, 0.8, { FarIntensity = 0.3 })

		-- Sunburst turns into the rarity's colors and spins fast
		local sb = h and h.sunburst
		if sb then
			if rarityIndex >= #Config.Rarities then
				sb.rainbow()
			else
				sb.setColor(color)
			end
			sb.speed = 30 + power * 6
			sb.setAlpha(math.min(1, 0.45 + power * 0.08))
			local t0 = os.clock()
			local life = 1.6 + power * 0.35
			local conn
			conn = RunService.RenderStepped:Connect(function(dt)
				local t = os.clock() - t0
				sb.step(dt)
				if t > life then
					local a = math.clamp(1 - (t - life) / 0.6, 0, 1)
					sb.setAlpha(a * math.min(1, 0.45 + power * 0.08))
					if a <= 0 then
						conn:Disconnect()
						sb.destroy()
					end
				end
			end)
		end

		if rarityIndex >= 2 or golden then
			rarityTitle(root, ext.Y * 0.75 + 2, rarity, golden)
		end
		-- Escalating set pieces: the rarer the player, the bigger the show
		if rarityIndex >= 3 then
			for i = 1, (rarityIndex - 2) * 2 do
				local a = i / ((rarityIndex - 2) * 2) * math.pi * 2
				lightning(ground + Vector3.new(math.cos(a) * 12, 0, math.sin(a) * 12), color, 0.05 + i * 0.09)
			end
		end
		if rarityIndex >= 5 and not encore then
			meteorShower(ground, color, if rarityIndex >= 8 then 18 elseif rarityIndex >= 6 then 10 else 5)
		end
		if rarityIndex >= 6 or golden then
			haloRings(ground, if golden then GOLD else Color3.fromRGB(255, 235, 170), if rarityIndex >= 8 then 8 else 5)
		end
		if rarityIndex >= #Config.Rarities then
			-- GOAT: rainbow shockwaves rolling out across the whole pitch
			for i, kp in RAINBOW.Keypoints do
				shockwave(ground, kp.Value, 120 + i * 30, 0.1 + i * 0.15, 1.4)
			end
		end
		if rarityIndex >= 3 or golden then
			local n = math.min(20, 2 + power * (if rarityIndex >= 6 then 2 else 1))
			for i = 1, n do
				local ang = i / n * math.pi * 2
				local c = if rarityIndex >= #Config.Rarities
					then RAINBOW.Keypoints[(i % #RAINBOW.Keypoints) + 1].Value
					else (if i % 2 == 0 then color else Color3.new(1, 1, 1))
				firework(ground + Vector3.new(math.cos(ang) * 10, 0, math.sin(ang) * 10), c, 0.2 + i * 0.12)
			end
		end
	end)
	active = nil
end

function RevealFx.Finish()
	barsOut()
	tween(dof, 0.6, { FarIntensity = 0 })
	task.delay(0.7, function()
		if not active then
			dof.Enabled = false
			grade.Enabled = false
		end
	end)
end

-- Safety: if a mystery was never exploded (player left, model gone), clean up
function RevealFx.Cancel()
	local h = active
	if h then
		h:Stop()
		for _, o in h.orbs do
			o.part:Destroy()
		end
		h.sunburst.destroy()
		active = nil
	end
	RevealFx.Finish()
end

return RevealFx
