-- Client visuals for cosmetics: kicked-ball skins and trails, celebration effects when a
-- caught player is revealed, and the colour cycle on rainbow balls.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Players = game:GetService("Players")

local Cosmetics = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Cosmetics"))
local BallLook = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("BallLook"))

local CosmeticFx = {}

local rainbowBalls = {} -- [BasePart] = true

-- Skin a ball and keep rainbow ones cycling.
function CosmeticFx.StyleBall(ball: BasePart, skinId: string?)
	Cosmetics.StyleBall(ball, skinId)
	if ball:GetAttribute("Rainbow") then
		rainbowBalls[ball] = true
	else
		rainbowBalls[ball] = nil
	end
end

-- Ball skin of whoever owns a mini pitch / kicked a ball.
function CosmeticFx.SkinOf(userId: number): string?
	local p = Players:GetPlayerByUserId(userId)
	return p and p:GetAttribute("BallSkin")
end

-- Kick trail. perfect shots keep their golden glow on top of the cosmetic.
function CosmeticFx.Trail(ball: BasePart, trailId: string?, perfect: boolean)
	local item = Cosmetics.ById[trailId or ""]
	if not item or item.cat ~= "trail" then
		item = Cosmetics.ById[Cosmetics.Defaults.trail]
	end
	local width = item.width or 1
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, 0.6 * width, 0)
	a0.Parent = ball
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, -0.6 * width, 0)
	a1.Parent = ball
	local trail = Instance.new("Trail")
	trail.Attachment0 = a0
	trail.Attachment1 = a1
	trail.Lifetime = if item.default then 0.5 else 0.8
	trail.Color = if item.default and perfect then ColorSequence.new(Color3.fromRGB(255, 210, 60)) else item.colors
	trail.Transparency = NumberSequence.new(0.15, 1)
	trail.LightEmission = if perfect then 1 else (item.glow or 0.3)
	trail.FaceCamera = true
	trail.WidthScale = NumberSequence.new(1, 0)
	trail.Parent = ball
	if item.sparkle then
		local pe = Instance.new("ParticleEmitter")
		pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		pe.Color = ColorSequence.new(item.sparkle)
		pe.LightEmission = 1
		pe.Rate = 40
		pe.Lifetime = NumberRange.new(0.5, 1)
		pe.Speed = NumberRange.new(0, 1)
		pe.Size = NumberSequence.new(0.6, 0)
		pe.Parent = ball
	end
	if perfect then
		local fire = Instance.new("Fire")
		fire.Size = 3
		fire.Heat = 0
		fire.Color = Color3.fromRGB(255, 170, 40)
		fire.SecondaryColor = Color3.fromRGB(255, 240, 120)
		fire.Parent = ball
	end
end

local function holderAt(pos: Vector3, parent: Instance)
	local p = Instance.new("Part")
	p.Size = Vector3.new(1, 1, 1)
	p.Position = pos
	p.Transparency = 1
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Parent = parent
	return p
end

local function emitter(parent, props)
	local pe = Instance.new("ParticleEmitter")
	pe.Rate = 0
	for k, v in props do
		pe[k] = v
	end
	pe.Parent = parent
	return pe
end

-- Celebration effect around a newly revealed player (everyone nearby sees it).
function CosmeticFx.Celebrate(model: Model, fxId: string?, folder: Instance)
	local item = Cosmetics.ById[fxId or ""]
	if not item or item.cat ~= "celebration" or item.default then
		return
	end
	local root = model.PrimaryPart
	if not root then
		return
	end
	local ext = model:GetExtentsSize()
	local top = root.Position + Vector3.new(0, ext.Y * 0.6, 0)
	local ground = root.Position - Vector3.new(0, ext.Y * 0.5, 0)
	local holder = holderAt(top, folder)
	local id = item.id
	if id == "celeb_confetti" then
		emitter(holder, {
			Texture = "rbxasset://textures/particles/sparkles_main.dds",
			Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 80, 120)),
				ColorSequenceKeypoint.new(0.5, Color3.fromRGB(80, 200, 255)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 230, 60)),
			}),
			Size = NumberSequence.new(0.9, 0.4),
			Lifetime = NumberRange.new(1.5, 2.5),
			Speed = NumberRange.new(18, 30),
			SpreadAngle = Vector2.new(50, 50),
			Acceleration = Vector3.new(0, -25, 0),
			Drag = 1.5,
			RotSpeed = NumberRange.new(-200, 200),
			EmissionDirection = Enum.NormalId.Top,
		}):Emit(90)
	elseif id == "celeb_hearts" then
		local pe = emitter(holder, {
			Texture = "rbxasset://textures/particles/sparkles_main.dds",
			Color = ColorSequence.new(Color3.fromRGB(255, 90, 140)),
			LightEmission = 0.6,
			Size = NumberSequence.new(1.4, 0),
			Lifetime = NumberRange.new(1.2, 2),
			Speed = NumberRange.new(4, 9),
			SpreadAngle = Vector2.new(180, 180),
			Acceleration = Vector3.new(0, 6, 0),
		})
		pe:Emit(50)
	elseif id == "celeb_fireworks" then
		for i = 1, 4 do
			task.delay((i - 1) * 0.35, function()
				local burstAt = top + Vector3.new(math.random(-8, 8), 8 + math.random() * 8, math.random(-8, 8))
				local h = holderAt(burstAt, folder)
				local color = Color3.fromHSV(math.random(), 0.8, 1)
				emitter(h, {
					Texture = "rbxasset://textures/particles/sparkles_main.dds",
					Color = ColorSequence.new(color),
					LightEmission = 1,
					Size = NumberSequence.new(1.2, 0),
					Lifetime = NumberRange.new(0.8, 1.3),
					Speed = NumberRange.new(20, 32),
					SpreadAngle = Vector2.new(180, 180),
					Drag = 3,
					Acceleration = Vector3.new(0, -12, 0),
				}):Emit(70)
				local light = Instance.new("PointLight")
				light.Color = color
				light.Range = 30
				light.Brightness = 4
				light.Parent = h
				TweenService:Create(light, TweenInfo.new(0.8), { Brightness = 0 }):Play()
				task.delay(2, function()
					h:Destroy()
				end)
			end)
		end
	elseif id == "celeb_lightning" then
		-- A bolt straight down onto them, then sparks
		local bolt = Instance.new("Part")
		bolt.Anchored = true
		bolt.CanCollide = false
		bolt.CanQuery = false
		bolt.Material = Enum.Material.Neon
		bolt.Color = Color3.fromRGB(190, 160, 255)
		bolt.Size = Vector3.new(0.8, 120, 0.8)
		bolt.CFrame = CFrame.new(ground + Vector3.new(0, 60, 0))
		bolt.Parent = folder
		TweenService:Create(bolt, TweenInfo.new(0.35), { Transparency = 1, Size = Vector3.new(3, 120, 3) }):Play()
		task.delay(0.5, function()
			bolt:Destroy()
		end)
		emitter(holderAt(ground + Vector3.new(0, 1, 0), folder), {
			Texture = "rbxasset://textures/particles/sparkles_main.dds",
			Color = ColorSequence.new(Color3.fromRGB(220, 200, 255)),
			LightEmission = 1,
			Size = NumberSequence.new(1, 0),
			Lifetime = NumberRange.new(0.4, 0.8),
			Speed = NumberRange.new(20, 40),
			SpreadAngle = Vector2.new(70, 70),
			EmissionDirection = Enum.NormalId.Top,
		}):Emit(60)
	elseif id == "celeb_goldrain" then
		local rain = holderAt(top + Vector3.new(0, 14, 0), folder)
		rain.Size = Vector3.new(16, 1, 16)
		local pe = emitter(rain, {
			Texture = "rbxasset://textures/particles/sparkles_main.dds",
			Color = ColorSequence.new(Color3.fromRGB(255, 215, 60)),
			LightEmission = 1,
			Size = NumberSequence.new(0.8, 0.3),
			Lifetime = NumberRange.new(1.2, 1.6),
			Speed = NumberRange.new(14, 18),
			EmissionDirection = Enum.NormalId.Bottom,
			RotSpeed = NumberRange.new(-180, 180),
		})
		pe.Rate = 90
		task.delay(2.2, function()
			pe.Enabled = false
		end)
		task.delay(5, function()
			rain:Destroy()
		end)
	end
	task.delay(4, function()
		holder:Destroy()
	end)
end

-- Squad and runner balls come from the server as plain spheres tagged with their skin:
-- draw the pentagons here (no extra parts to replicate) and paint them, again whenever
-- the owner equips a different ball
local function dressFootballer(m: Instance)
	task.spawn(function()
		local ball = m:WaitForChild("Ball", 10)
		if not ball or not ball:IsA("BasePart") or ball:GetAttribute("Dressed") then
			return
		end
		-- Your own squad gets the full pentagons (the celebration camera films them up
		-- close); everyone else's, across the map, the cheap discs
		local mine = m:GetAttribute("Owner") == Players.LocalPlayer.UserId
		BallLook.Dress(ball, if mine then "full" else "light")
		local function paint()
			CosmeticFx.StyleBall(ball, ball:GetAttribute("Skin"))
		end
		paint()
		ball:GetAttributeChangedSignal("Skin"):Connect(paint)
	end)
end

function CosmeticFx.Start()
	task.spawn(function()
		local folder = workspace:WaitForChild("Footballers")
		folder.ChildAdded:Connect(dressFootballer)
		for _, m in folder:GetChildren() do
			dressFootballer(m)
		end
	end)
	RunService.RenderStepped:Connect(function()
		local hue = (os.clock() * 0.25) % 1
		for ball in rainbowBalls do
			if not ball.Parent then
				rainbowBalls[ball] = nil
			else
				ball.Color = Color3.fromHSV(hue, 0.75, 1)
			end
		end
	end)
end

return CosmeticFx
