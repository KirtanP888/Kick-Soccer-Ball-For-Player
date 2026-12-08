-- Client: HUD, shot bar, kick animation, ball flight, camera, reveals, upgrades, index.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local CollectionService = game:GetService("CollectionService")
local SoundService = game:GetService("SoundService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Roster = require(Shared:WaitForChild("Roster"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

local data = nil -- snapshot from server
local refreshUpgrades, refreshIndex, refreshHud -- forward declarations

------------------------------------------------------------------------
-- UI helpers
------------------------------------------------------------------------

local function new(class, props, children)
	local inst = Instance.new(class)
	for k, v in props or {} do
		if k ~= "Parent" then
			inst[k] = v
		end
	end
	for _, c in children or {} do
		c.Parent = inst
	end
	if props and props.Parent then
		inst.Parent = props.Parent
	end
	return inst
end

local function corner(r)
	return new("UICorner", { CornerRadius = UDim.new(0, r or 12) })
end

local function stroke(t, c)
	return new(
		"UIStroke",
		{ Thickness = t or 3, Color = c or Color3.new(0, 0, 0), ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual }
	)
end

local function text(props)
	local t = new("TextLabel", {
		BackgroundTransparency = 1,
		Font = Enum.Font.FredokaOne,
		TextScaled = true,
		TextColor3 = Color3.new(1, 1, 1),
	})
	for k, v in props do
		if k ~= "Parent" then
			t[k] = v
		end
	end
	stroke(2).Parent = t
	t.Parent = props.Parent
	return t
end

local function button(props, label, color)
	local b = new("TextButton", {
		AutoButtonColor = true,
		BackgroundColor3 = color,
		Text = "",
	})
	for k, v in props do
		if k ~= "Parent" then
			b[k] = v
		end
	end
	corner(14).Parent = b
	new("UIStroke", { Thickness = 3, Color = Color3.new(0, 0, 0), ApplyStrokeMode = Enum.ApplyStrokeMode.Border }).Parent =
		b
	new("UIGradient", {
		Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(190, 190, 190)),
		Rotation = 90,
	}).Parent =
		b
	local t =
		text({ Text = label, Size = UDim2.fromScale(0.9, 0.75), Position = UDim2.fromScale(0.05, 0.12), Parent = b })
	t.Name = "Label"
	b.Parent = props.Parent
	-- Squish on press
	local scale = new("UIScale", { Parent = b })
	b.MouseButton1Down:Connect(function()
		TweenService:Create(scale, TweenInfo.new(0.06), { Scale = 0.92 }):Play()
	end)
	b.MouseButton1Up:Connect(function()
		TweenService:Create(scale, TweenInfo.new(0.15, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	end)
	b.MouseLeave:Connect(function()
		TweenService:Create(scale, TweenInfo.new(0.15), { Scale = 1 }):Play()
	end)
	return b
end

local function sound(id, volume, pitch)
	local s = new("Sound", { SoundId = id, Volume = volume or 0.5, PlaybackSpeed = pitch or 1, Parent = SoundService })
	s:Play()
	s.Ended:Connect(function()
		s:Destroy()
	end)
	task.delay(5, function()
		if s.Parent then
			s:Destroy()
		end
	end)
end

local SND_KICK = "rbxasset://sounds/action_jump_land.mp3"
local SND_CLICK = "rbxasset://sounds/volume_slider.ogg"
local SND_BIG = "rbxasset://sounds/impact_explosion_03.mp3"
local SND_OOF = "rbxasset://sounds/oof.ogg"
local SND_THUD = "rbxasset://sounds/action_get_up.mp3"

------------------------------------------------------------------------
-- Screen
------------------------------------------------------------------------

local gui = new("ScreenGui", {
	Name = "KickGui",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	Parent = player:WaitForChild("PlayerGui"),
})

-- Money panel
local moneyPanel = new("Frame", {
	Size = UDim2.fromOffset(320, 96),
	Position = UDim2.new(0.5, -160, 0, 52),
	BackgroundColor3 = Color3.fromRGB(25, 30, 45),
	BackgroundTransparency = 0.25,
	Parent = gui,
}, { corner(18), stroke(3) })
local moneyLabel = text({
	Text = "$0",
	Size = UDim2.new(1, -20, 0, 52),
	Position = UDim2.fromOffset(10, 6),
	TextColor3 = Color3.fromRGB(110, 255, 110),
	Parent = moneyPanel,
})
local incomeLabel = text({
	Text = "+$0/s",
	Size = UDim2.new(1, -20, 0, 26),
	Position = UDim2.fromOffset(10, 60),
	TextColor3 = Color3.fromRGB(220, 255, 220),
	Parent = moneyPanel,
})
local moneyScale = new("UIScale", { Parent = moneyPanel })

local infoLabel = text({
	Text = "",
	Size = UDim2.fromOffset(420, 24),
	Position = UDim2.new(0.5, -210, 0, 152),
	TextColor3 = Color3.fromRGB(230, 230, 255),
	Parent = gui,
})

-- Kick button
local kickButton = button({
	Size = UDim2.fromOffset(240, 90),
	Position = UDim2.new(0.5, -120, 1, -130),
	Parent = gui,
}, "KICK! (E)", Color3.fromRGB(60, 200, 80))
local kickScale = kickButton:FindFirstChildOfClass("UIScale")

-- Side buttons
local upgradesButton = button(
	{ Size = UDim2.fromOffset(150, 60), Position = UDim2.new(0, 18, 0.5, 10), Parent = gui },
	"Upgrades",
	Color3.fromRGB(255, 170, 40)
)
local indexButton = button(
	{ Size = UDim2.fromOffset(150, 60), Position = UDim2.new(0, 18, 0.5, 84), Parent = gui },
	"Index",
	Color3.fromRGB(80, 150, 255)
)

------------------------------------------------------------------------
-- Toasts
------------------------------------------------------------------------

local toastHolder = new("Frame", {
	Size = UDim2.fromOffset(500, 200),
	Position = UDim2.new(0.5, -250, 0, 182),
	BackgroundTransparency = 1,
	Parent = gui,
}, { new("UIListLayout", { HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 6) }) })

local function toast(msg, color)
	local t = text({
		Text = msg,
		Size = UDim2.fromOffset(500, 30),
		TextColor3 = color or Color3.new(1, 1, 1),
		Parent = toastHolder,
	})
	t.TextTransparency = 1
	TweenService:Create(t, TweenInfo.new(0.2), { TextTransparency = 0 }):Play()
	task.delay(2.6, function()
		local tw = TweenService:Create(t, TweenInfo.new(0.4), { TextTransparency = 1 })
		tw:Play()
		t:FindFirstChildOfClass("UIStroke").Transparency = 1
		tw.Completed:Wait()
		t:Destroy()
	end)
end

Remotes.Notify.OnClientEvent:Connect(toast)

------------------------------------------------------------------------
-- Money display
------------------------------------------------------------------------

local shownMoney = 0
local lastMoney = 0

local function updateMoney()
	local m = player:GetAttribute("Money") or 0
	local gained = m - lastMoney
	lastMoney = m
	local start = shownMoney
	local t0 = os.clock()
	task.spawn(function()
		while os.clock() - t0 < 0.35 do
			local a = (os.clock() - t0) / 0.35
			shownMoney = start + (m - start) * a
			moneyLabel.Text = Config.FormatMoney(shownMoney)
			RunService.RenderStepped:Wait()
		end
		shownMoney = m
		moneyLabel.Text = Config.FormatMoney(m)
	end)
	if gained > 0 then
		moneyScale.Scale = 1.06
		TweenService:Create(moneyScale, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	end
	if refreshUpgrades then
		refreshUpgrades()
	end
end

player:GetAttributeChangedSignal("Money"):Connect(updateMoney)
player:GetAttributeChangedSignal("Income"):Connect(function()
	incomeLabel.Text = "+" .. Config.FormatRate(player:GetAttribute("Income") or 0)
end)
updateMoney()
incomeLabel.Text = "+" .. Config.FormatRate(player:GetAttribute("Income") or 0)

function refreshHud()
	if not data then
		return
	end
	local maxD = Config.MaxDistance(data.power)
	local zone = Config.ZoneForDistance(maxD - 4)
	infoLabel.Text = string.format(
		"Squad %d/%d   |   Max reach: Zone %d (%s)",
		data.squadCount,
		data.slotCount,
		zone,
		Config.Zones[zone].name
	)
end

------------------------------------------------------------------------
-- Shot bar
------------------------------------------------------------------------

local BAR_H = 400
local barFrame = new("Frame", {
	Size = UDim2.fromOffset(70, BAR_H),
	Position = UDim2.new(1, -160, 0.5, -BAR_H / 2),
	BackgroundColor3 = Color3.fromRGB(20, 20, 30),
	Visible = false,
	Parent = gui,
}, { corner(16), stroke(4) })
local barFill = new("Frame", {
	Size = UDim2.new(1, -12, 1, -12),
	Position = UDim2.fromOffset(6, 6),
	BackgroundColor3 = Color3.new(1, 1, 1),
	Parent = barFrame,
}, {
	corner(12),
	new("UIGradient", {
		Rotation = -90,
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(230, 50, 50)),
			ColorSequenceKeypoint.new(0.55, Color3.fromRGB(255, 220, 40)),
			ColorSequenceKeypoint.new(0.9, Color3.fromRGB(60, 220, 70)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(60, 220, 70)),
		}),
	}),
})
local perfectZone = new("Frame", {
	Size = UDim2.new(1, 0, 0.08, 0),
	Position = UDim2.fromScale(0, 0),
	BackgroundColor3 = Color3.fromRGB(120, 255, 140),
	BackgroundTransparency = 0.2,
	Parent = barFill,
}, { corner(10), new("UIStroke", { Thickness = 2, Color = Color3.new(1, 1, 1) }) })
text({
	Text = "PERFECT",
	Size = UDim2.fromOffset(110, 26),
	Position = UDim2.new(0, -120, 0, 6),
	TextColor3 = Color3.fromRGB(140, 255, 150),
	Parent = barFrame,
})
local indicator = new("Frame", {
	Size = UDim2.new(1, 34, 0, 8),
	Position = UDim2.new(0, -17, 1, -4),
	BackgroundColor3 = Color3.new(1, 1, 1),
	ZIndex = 3,
	Parent = barFrame,
}, { corner(4), stroke(2) })
text({ Text = "SHOT POWER", Size = UDim2.fromOffset(160, 28), Position = UDim2.new(0.5, -80, 1, 8), Parent = barFrame })
local tickHolder = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = barFrame })

local function rebuildTicks()
	tickHolder:ClearAllChildren()
	if not data then
		return
	end
	local maxD = Config.MaxDistance(data.power)
	for zi = 2, #Config.Zones do
		local needed = (zi - 1) * Config.ZoneLength + 4
		local frac = needed / maxD
		if frac <= 1 then
			local color = Config.Rarities[math.min(zi, #Config.Rarities)].color
			local y = 6 + (BAR_H - 12) * (1 - frac)
			new(
				"Frame",
				{
					Size = UDim2.new(1, 0, 0, 3),
					Position = UDim2.fromOffset(0, y - 1),
					BackgroundColor3 = color,
					BorderSizePixel = 0,
					Parent = tickHolder,
				}
			)
			text({
				Text = "Z" .. zi,
				Size = UDim2.fromOffset(40, 22),
				Position = UDim2.fromOffset(76, y - 11),
				TextColor3 = color,
				Parent = tickHolder,
			})
		end
	end
end

------------------------------------------------------------------------
-- Ball visuals
------------------------------------------------------------------------

local effects = new("Folder", { Name = "ClientEffects", Parent = workspace })

local function makeBall()
	local ball = new("Part", {
		Name = "Ball",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(2, 2, 2),
		Color = Color3.new(1, 1, 1),
		Material = Enum.Material.SmoothPlastic,
		Anchored = true,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		CFrame = CFrame.new(),
	})
	-- Black "panels" so the spin is visible
	for _, offset in
		{
			Vector3.new(0, 0.8, 0),
			Vector3.new(0, -0.8, 0),
			Vector3.new(0.8, 0, 0),
			Vector3.new(-0.8, 0, 0),
			Vector3.new(0, 0, 0.8),
			Vector3.new(0, 0, -0.8),
		}
	do
		local panel = new("Part", {
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(0.7, 0.7, 0.7),
			Color = Color3.new(0.05, 0.05, 0.05),
			Anchored = false,
			CanCollide = false,
			CanQuery = false,
			CanTouch = false,
			Massless = true,
			CFrame = CFrame.new(offset),
			Parent = ball,
		})
		new("WeldConstraint", { Part0 = ball, Part1 = panel, Parent = panel })
	end
	ball.Parent = effects
	return ball
end

local function moveBall(ball, cf)
	-- Panels are welded to the anchored ball, so moving the ball moves them too.
	ball.CFrame = cf
end

local function burst(pos: Vector3, color: Color3, big: boolean?)
	local holder = new("Part", {
		Size = Vector3.new(1, 1, 1),
		Position = pos,
		Transparency = 1,
		Anchored = true,
		CanCollide = false,
		CanQuery = false,
		Parent = effects,
	})
	local pe = new("ParticleEmitter", {
		Texture = "rbxasset://textures/particles/smoke_main.dds",
		Color = ColorSequence.new(Color3.fromRGB(180, 160, 120)),
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 2), NumberSequenceKeypoint.new(1, 5) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1) }),
		Lifetime = NumberRange.new(0.6, 1),
		Speed = NumberRange.new(8, 16),
		SpreadAngle = Vector2.new(80, 80),
		EmissionDirection = Enum.NormalId.Top,
		Rate = 0,
		Parent = holder,
	})
	pe:Emit(if big then 30 else 14)
	local sp = new("ParticleEmitter", {
		Texture = "rbxasset://textures/particles/sparkles_main.dds",
		Color = ColorSequence.new(color),
		LightEmission = 1,
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.2), NumberSequenceKeypoint.new(1, 0) }),
		Lifetime = NumberRange.new(0.6, 1.2),
		Speed = NumberRange.new(15, 35),
		SpreadAngle = Vector2.new(180, 180),
		Rate = 0,
		Parent = holder,
	})
	sp:Emit(if big then 60 else 20)
	-- Shockwave ring
	local ring = new("Part", {
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.3, 2, 2),
		CFrame = CFrame.new(pos + Vector3.new(0, 0.2, 0)) * CFrame.Angles(0, 0, math.pi / 2),
		Color = color,
		Material = Enum.Material.Neon,
		Transparency = 0.2,
		Anchored = true,
		CanCollide = false,
		CanQuery = false,
		Parent = effects,
	})
	local size = if big then 40 else 18
	TweenService:Create(
		ring,
		TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Size = Vector3.new(0.3, size, size), Transparency = 1 }
	):Play()
	task.delay(2, function()
		holder:Destroy()
		ring:Destroy()
	end)
end

------------------------------------------------------------------------
-- Camera
------------------------------------------------------------------------

local camMode = "default" -- default | aim | follow | hold
local camTarget: CFrame? = nil
local shakeUntil = 0
local shakePower = 0

local function shake(power, duration)
	shakePower = power
	shakeUntil = os.clock() + duration
end

RunService:BindToRenderStep("KickCamera", Enum.RenderPriority.Camera.Value + 1, function(dt)
	local offset = Vector3.zero
	if os.clock() < shakeUntil then
		offset = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * shakePower
	end
	if camMode ~= "default" and camTarget then
		camera.CameraType = Enum.CameraType.Scriptable
		local alpha = 1 - math.exp(-dt * (if camMode == "follow" then 6 else 8))
		local base = camera.CFrame:Lerp(camTarget, alpha)
		camera.CFrame = base + offset
	else
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if hum then
			hum.CameraOffset = offset
		end
	end
end)

local function restoreCamera()
	camMode = "default"
	camTarget = nil
	camera.CameraType = Enum.CameraType.Custom
end

------------------------------------------------------------------------
-- Kick animation on the player's own character
------------------------------------------------------------------------

local function playKickAnim(char)
	local motor, axis
	local leg = char:FindFirstChild("RightUpperLeg")
	if leg then
		motor = leg:FindFirstChild("RightHip")
		axis = function(a)
			return CFrame.Angles(a, 0, 0)
		end
	else
		local torso = char:FindFirstChild("Torso")
		motor = torso and torso:FindFirstChild("Right Hip")
		axis = function(a)
			return CFrame.Angles(0, 0, a)
		end
	end
	-- Little lunge into the ball so every avatar type shows a kick
	local hrp = char:FindFirstChild("HumanoidRootPart")
	if hrp then
		local base = hrp.CFrame
		task.delay(0.14, function()
			if hrp.Parent then
				hrp.CFrame = base * CFrame.new(0, 0, -1.2)
				task.wait(0.25)
				if hrp.Parent then
					hrp.CFrame = base
				end
			end
		end)
	end
	if not motor or not motor:IsA("Motor6D") then
		return
	end
	local c0 = motor.C0
	local back = TweenService:Create(motor, TweenInfo.new(0.14, Enum.EasingStyle.Quad), { C0 = c0 * axis(-0.9) })
	back:Play()
	back.Completed:Wait()
	local fwd = TweenService:Create(motor, TweenInfo.new(0.08, Enum.EasingStyle.Quad), { C0 = c0 * axis(1.4) })
	fwd:Play()
	fwd.Completed:Wait()
	task.wait(0.15)
	TweenService:Create(motor, TweenInfo.new(0.25), { C0 = c0 }):Play()
end

------------------------------------------------------------------------
-- Kick flow
------------------------------------------------------------------------

local kicking = false
local barActive = false
local barStart = 0
local barRate = 1.25
local currentPower = 0
local restBall = nil
local savedMove = nil
local followBall = nil
local distanceLabel = text({
	Text = "",
	Size = UDim2.fromOffset(400, 70),
	Position = UDim2.new(0.5, -200, 0.3, 0),
	Visible = false,
	Parent = gui,
})

local function freeze(char, on)
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum then
		return
	end
	if on then
		savedMove = { ws = hum.WalkSpeed, jp = hum.JumpPower, jh = hum.JumpHeight }
		hum.WalkSpeed = 0
		hum.JumpPower = 0
		hum.JumpHeight = 0
	elseif savedMove then
		hum.WalkSpeed = savedMove.ws
		hum.JumpPower = savedMove.jp
		hum.JumpHeight = savedMove.jh
		savedMove = nil
	end
end

local function endKick()
	barActive = false
	barFrame.Visible = false
	if restBall then
		restBall:Destroy()
		restBall = nil
	end
	freeze(player.Character, false)
	restoreCamera()
	distanceLabel.Visible = false
	kickButton.Label.Text = "KICK! (E)"
	kicking = false
end

local function getKickSpot()
	local idx = player:GetAttribute("Plot")
	local plots = workspace:FindFirstChild("Plots")
	local plot = idx and plots and plots:FindFirstChild("Plot" .. idx)
	return plot and plot:FindFirstChild("KickSpot")
end

local function startKick()
	if kicking then
		return
	end
	local spot = getKickSpot()
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not spot or not hum or not hrp or hum.Health <= 0 then
		toast("No plot yet - hang on!", Color3.fromRGB(255, 120, 120))
		return
	end
	kicking = true
	sound(SND_CLICK, 0.6)
	local p = spot.Position
	local h = (if hum.RigType == Enum.HumanoidRigType.R15 then hum.HipHeight + hrp.Size.Y / 2 else 3) + 0.1
	local standAt = Vector3.new(p.X + 0.9, h, p.Z - 2.8)
	hrp.AssemblyLinearVelocity = Vector3.zero
	char:PivotTo(CFrame.lookAt(standAt, standAt + Vector3.new(0, 0, 10)))
	freeze(char, true)

	restBall = makeBall()
	moveBall(restBall, CFrame.new(p + Vector3.new(0, 1, 0)))

	camMode = "aim"
	camTarget = CFrame.lookAt(Vector3.new(p.X - 4, 10, p.Z - 22), Vector3.new(p.X, 4, p.Z + 60))

	rebuildTicks()
	barFrame.Visible = true
	barActive = true
	barStart = os.clock()
	kickButton.Label.Text = "SHOOT!"
end

local function lockShot()
	if not barActive or os.clock() - barStart < 0.15 then
		return
	end
	barActive = false
	local power = currentPower
	if power >= 0.92 then
		toast("PERFECT KICK!", Color3.fromRGB(120, 255, 140))
	end
	task.delay(0.4, function()
		barFrame.Visible = false
	end)
	local char = player.Character
	task.spawn(playKickAnim, char)
	task.delay(0.2, function()
		sound(SND_KICK, 1, 0.9 + power * 0.3)
		Remotes.KickRequest:FireServer(power)
	end)
	-- Safety net if the server ignores the kick
	task.delay(4, function()
		if kicking and not followBall and restBall then
			endKick()
		end
	end)
end

kickButton.Activated:Connect(function()
	if barActive then
		lockShot()
	else
		startKick()
	end
end)

UserInputService.InputBegan:Connect(function(input, processed)
	if input.KeyCode == Enum.KeyCode.E and not processed then
		if barActive then
			lockShot()
		else
			startKick()
		end
	elseif
		barActive
		and (
			input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
			or input.KeyCode == Enum.KeyCode.Space
		)
	then
		lockShot()
	end
end)

player.CharacterAdded:Connect(function()
	if kicking then
		endKick()
	end
end)

RunService.RenderStepped:Connect(function()
	local t = os.clock()
	if barActive then
		local x = ((t - barStart) * barRate) % 2
		currentPower = 1 - math.abs(x - 1)
		indicator.Position = UDim2.new(0, -17, 0, 6 + (BAR_H - 12) * (1 - currentPower) - 4)
	end
	-- Idle bounce on the kick button
	if not kicking then
		kickScale.Scale = 1 + math.sin(t * 4) * 0.03
	end
	-- Rainbow GOAT labels
	for _, g in CollectionService:GetTagged("RainbowGradient") do
		g.Offset = Vector2.new(((t * 0.6) % 2) - 1, 0)
	end
end)

Remotes.BallKicked.OnClientEvent:Connect(
	function(userId, start: Vector3, land: Vector3, flight: number, height: number, perfect: boolean, zone: number)
		local mine = userId == player.UserId
		if mine and restBall then
			restBall:Destroy()
			restBall = nil
		end
		local ball = makeBall()
		local a0 = new("Attachment", { Position = Vector3.new(0, 0.6, 0), Parent = ball })
		local a1 = new("Attachment", { Position = Vector3.new(0, -0.6, 0), Parent = ball })
		local trailColor = if perfect then Color3.fromRGB(255, 210, 60) else Color3.new(1, 1, 1)
		new("Trail", {
			Attachment0 = a0,
			Attachment1 = a1,
			Lifetime = 0.45,
			Color = ColorSequence.new(trailColor),
			Transparency = NumberSequence.new(0.2, 1),
			LightEmission = if perfect then 1 else 0.3,
			FaceCamera = true,
			WidthScale = NumberSequence.new(1, 0),
			Parent = ball,
		})
		if perfect then
			new(
				"Fire",
				{
					Size = 3,
					Heat = 0,
					Color = Color3.fromRGB(255, 170, 40),
					SecondaryColor = Color3.fromRGB(255, 240, 120),
					Parent = ball,
				}
			)
		end

		local landTop = land + Vector3.new(0, 1, 0)
		local dir = Vector3.new(land.X - start.X, 0, land.Z - start.Z).Unit
		local spinAxis = dir:Cross(Vector3.yAxis)
		local t0 = os.clock()
		local landed = false
		if mine then
			followBall = ball
			camMode = "follow"
			distanceLabel.Visible = true
		end

		local conn
		conn = RunService.RenderStepped:Connect(function()
			local t = os.clock() - t0
			local pos
			if t < flight then
				local a = t / flight
				pos = start:Lerp(landTop, a) + Vector3.new(0, 4 * height * a * (1 - a), 0)
			else
				if not landed then
					landed = true
					local color = Config.Rarities[math.min(zone, #Config.Rarities)].color
					burst(land, color, zone >= 5)
					if mine then
						shake(if zone >= 5 then 1.6 else 0.8, 0.35)
						sound(SND_THUD, 0.8)
					end
				end
				-- Two little bounces after landing
				local bt = t - flight
				local hop = 0
				if bt < 0.35 then
					hop = 4 * 3 * (bt / 0.35) * (1 - bt / 0.35)
				elseif bt < 0.6 then
					local b = (bt - 0.35) / 0.25
					hop = 4 * 1 * b * (1 - b)
				end
				local roll = math.min(bt, 0.8) * 10
				pos = landTop + dir * roll + Vector3.new(0, hop, 0)
				if bt > 1.2 then
					conn:Disconnect()
					ball:Destroy()
					if mine then
						followBall = nil
					end
					return
				end
			end
			local spin = CFrame.fromAxisAngle(spinAxis, t * 14)
			moveBall(ball, CFrame.new(pos) * spin)

			if mine then
				local travelled = math.max(0, pos.Z - start.Z)
				local z = Config.ZoneForDistance(math.max(0, pos.Z))
				distanceLabel.Text = string.format("%d studs", travelled)
				distanceLabel.TextColor3 = Config.Rarities[math.min(z, #Config.Rarities)].color
				if t < flight + 0.2 then
					camTarget = CFrame.lookAt(pos + Vector3.new(0, 9 + height * 0.12, -30), pos)
				end
			end
		end)

		if mine then
			task.delay(flight + 2.6, function()
				if kicking then
					endKick()
				end
			end)
		end
	end
)

------------------------------------------------------------------------
-- Reveal popup
------------------------------------------------------------------------

local flash = new("Frame", {
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = Color3.new(1, 1, 1),
	BackgroundTransparency = 1,
	ZIndex = 50,
	Parent = gui,
})

local function confetti(colors)
	for i = 1, 50 do
		local c = new("Frame", {
			Size = UDim2.fromOffset(math.random(8, 16), math.random(12, 22)),
			Position = UDim2.new(math.random(), 0, -0.05, 0),
			BackgroundColor3 = colors[math.random(1, #colors)],
			BorderSizePixel = 0,
			Rotation = math.random(0, 360),
			ZIndex = 40,
			Parent = gui,
		})
		local dur = 1.6 + math.random() * 1.4
		TweenService:Create(c, TweenInfo.new(dur, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			Position = UDim2.new(c.Position.X.Scale + (math.random() - 0.5) * 0.2, 0, 1.05, 0),
			Rotation = c.Rotation + math.random(-540, 540),
		}):Play()
		task.delay(dur, function()
			c:Destroy()
		end)
	end
end

local revealQueue = {}
local revealing = false

local function showReveal(result)
	local e = Roster.ById[result.id]
	local rarity = Config.Rarities[e.rarity]
	local income = Roster.Income(result.id, result.golden)

	local card = new("Frame", {
		Size = UDim2.fromOffset(460, 210),
		Position = UDim2.new(0.5, -230, 0.22, 0),
		BackgroundColor3 = Color3.fromRGB(20, 22, 35),
		BackgroundTransparency = 0.1,
		ZIndex = 30,
		Parent = gui,
	}, { corner(20), new("UIStroke", { Thickness = 5, Color = rarity.color }) })
	local scale = new("UIScale", { Scale = 0, Parent = card })
	local rarityText = text({
		Text = (if result.golden then "GOLDEN " else "") .. string.upper(rarity.name) .. "!",
		Size = UDim2.new(1, -20, 0, 66),
		Position = UDim2.fromOffset(10, 8),
		TextColor3 = if result.golden then Color3.fromRGB(255, 210, 60) else rarity.color,
		ZIndex = 31,
		Parent = card,
	})
	if rarity.name == "GOAT" then
		rarityText.TextColor3 = Color3.new(1, 1, 1)
		local g = new("UIGradient", {
			Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 80, 80)),
				ColorSequenceKeypoint.new(0.25, Color3.fromRGB(255, 220, 60)),
				ColorSequenceKeypoint.new(0.5, Color3.fromRGB(80, 255, 120)),
				ColorSequenceKeypoint.new(0.75, Color3.fromRGB(80, 160, 255)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(220, 80, 255)),
			}),
			Parent = rarityText,
		})
		CollectionService:AddTag(g, "RainbowGradient")
	end
	text({
		Text = e.name,
		Size = UDim2.new(1, -20, 0, 50),
		Position = UDim2.fromOffset(10, 76),
		ZIndex = 31,
		Parent = card,
	})
	text({
		Text = Config.FormatRate(income) .. "   |   Zone " .. result.zone .. "  (" .. result.distance .. " studs)",
		Size = UDim2.new(1, -20, 0, 30),
		Position = UDim2.fromOffset(10, 130),
		TextColor3 = Color3.fromRGB(140, 255, 140),
		ZIndex = 31,
		Parent = card,
	})
	local foot = ""
	if result.autoSold then
		foot = "Squad full! Auto-sold for " .. Config.FormatMoney(result.autoSold)
	elseif result.replaced then
		foot = "Replaced " .. result.replaced
	end
	if foot ~= "" then
		text({
			Text = foot,
			Size = UDim2.new(1, -20, 0, 24),
			Position = UDim2.fromOffset(10, 170),
			TextColor3 = Color3.fromRGB(255, 200, 120),
			ZIndex = 31,
			Parent = card,
		})
	end
	if result.isNew then
		local badge = new("Frame", {
			Size = UDim2.fromOffset(90, 40),
			Position = UDim2.new(1, -60, 0, -20),
			Rotation = 12,
			BackgroundColor3 = Color3.fromRGB(255, 60, 60),
			ZIndex = 32,
			Parent = card,
		}, { corner(10), stroke(3) })
		text({
			Text = "NEW!",
			Size = UDim2.fromScale(0.9, 0.8),
			Position = UDim2.fromScale(0.05, 0.1),
			ZIndex = 33,
			Parent = badge,
		})
	end

	TweenService:Create(scale, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
		:Play()

	if e.rarity >= 4 or result.golden then
		local colors = { rarity.color, Color3.new(1, 1, 1), Color3.fromRGB(255, 220, 60) }
		confetti(colors)
	end
	if e.rarity >= 5 then
		flash.BackgroundColor3 = rarity.color
		flash.BackgroundTransparency = 0.2
		TweenService:Create(flash, TweenInfo.new(0.8), { BackgroundTransparency = 1 }):Play()
		sound(SND_BIG, 0.5)
		shake(if e.rarity >= 6 then 2 else 1, 0.6)
	elseif e.rarity == 1 then
		sound(SND_OOF, 0.4)
	else
		sound(SND_CLICK, 0.8, 1.3)
	end

	local hold = if e.rarity >= 6 then 3.2 elseif e.rarity >= 4 then 2.6 else 1.8
	task.wait(hold)
	local out =
		TweenService:Create(scale, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.In), { Scale = 0 })
	out:Play()
	out.Completed:Wait()
	card:Destroy()
end

Remotes.Caught.OnClientEvent:Connect(function(result)
	table.insert(revealQueue, result)
	if revealing then
		return
	end
	revealing = true
	while #revealQueue > 0 do
		showReveal(table.remove(revealQueue, 1))
	end
	revealing = false
end)

------------------------------------------------------------------------
-- "+$" pops over your own footballers
------------------------------------------------------------------------

task.spawn(function()
	while true do
		task.wait(2)
		local folder = workspace:FindFirstChild("Footballers")
		if folder then
			for _, m in folder:GetChildren() do
				if m:GetAttribute("Owner") == player.UserId and m:GetAttribute("OnPad") and m.PrimaryPart then
					local income = Roster.Income(m:GetAttribute("FootballerId"), m:GetAttribute("Golden")) * 2
					local bb = new("BillboardGui", {
						Size = UDim2.fromOffset(120, 34),
						StudsOffsetWorldSpace = Vector3.new(0, 2, 0),
						MaxDistance = 90,
						LightInfluence = 0,
						Adornee = m.PrimaryPart,
						Parent = effects,
					})
					local t = text({
						Text = "+" .. Config.FormatMoney(income),
						Size = UDim2.fromScale(1, 1),
						TextColor3 = Color3.fromRGB(120, 255, 120),
						Parent = bb,
					})
					TweenService:Create(bb, TweenInfo.new(1.2), { StudsOffsetWorldSpace = Vector3.new(0, 7, 0) }):Play()
					TweenService:Create(
						t,
						TweenInfo.new(1.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
						{ TextTransparency = 1 }
					):Play()
					task.delay(1.2, function()
						bb:Destroy()
					end)
				end
			end
		end
	end
end)

------------------------------------------------------------------------
-- Panels (upgrades, index)
------------------------------------------------------------------------

local function panel(title, color)
	local f = new("Frame", {
		Size = UDim2.fromOffset(620, 470),
		Position = UDim2.new(0.5, -310, 0.5, -225),
		BackgroundColor3 = Color3.fromRGB(28, 32, 50),
		Visible = false,
		ZIndex = 20,
		Parent = gui,
	}, { corner(20), stroke(4) })
	local header = new(
		"Frame",
		{ Size = UDim2.new(1, 0, 0, 64), BackgroundColor3 = color, ZIndex = 21, Parent = f },
		{ corner(20) }
	)
	text({
		Text = title,
		Size = UDim2.new(1, -120, 0, 48),
		Position = UDim2.fromOffset(20, 8),
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 22,
		Parent = header,
	})
	local close = button(
		{ Size = UDim2.fromOffset(50, 50), Position = UDim2.new(1, -60, 0, 7), ZIndex = 22, Parent = header },
		"X",
		Color3.fromRGB(230, 60, 60)
	)
	close.Label.ZIndex = 23
	close.Activated:Connect(function()
		f.Visible = false
	end)
	local scale = new("UIScale", { Parent = f })
	return f, scale
end

local function openPanel(f, scale, others)
	for _, o in others do
		o.Visible = false
	end
	f.Visible = not f.Visible
	if f.Visible then
		sound(SND_CLICK, 0.6)
		scale.Scale = 0.6
		TweenService:Create(scale, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	end
end

-- Upgrades
local upPanel, upScale = panel("Upgrades", Color3.fromRGB(255, 160, 30))
local upRows = {}
local upOrder = { "Power", "Luck", "Slots" }
for i, name in upOrder do
	local u = Config.Upgrades[name]
	local row = new("Frame", {
		Size = UDim2.new(1, -40, 0, 118),
		Position = UDim2.fromOffset(20, 76 + (i - 1) * 128),
		BackgroundColor3 = Color3.fromRGB(45, 50, 75),
		ZIndex = 21,
		Parent = upPanel,
	}, { corner(14), stroke(2) })
	text({
		Text = u.display,
		Size = UDim2.fromOffset(330, 38),
		Position = UDim2.fromOffset(16, 8),
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 22,
		Parent = row,
	})
	local level = text({
		Text = "",
		Size = UDim2.fromOffset(330, 26),
		Position = UDim2.fromOffset(16, 48),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = Color3.fromRGB(255, 220, 120),
		ZIndex = 22,
		Parent = row,
	})
	local effect = text({
		Text = "",
		Size = UDim2.fromOffset(360, 24),
		Position = UDim2.fromOffset(16, 80),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = Color3.fromRGB(190, 220, 255),
		ZIndex = 22,
		Parent = row,
	})
	local buy = button(
		{ Size = UDim2.fromOffset(180, 74), Position = UDim2.new(1, -196, 0.5, -37), ZIndex = 22, Parent = row },
		"",
		Color3.fromRGB(60, 200, 80)
	)
	buy.Label.ZIndex = 23
	buy.Activated:Connect(function()
		local ok, res = Remotes.BuyUpgrade:InvokeServer(name)
		if ok then
			data = res
			sound(SND_CLICK, 0.8, 1.5)
			toast(u.display .. " upgraded!", Color3.fromRGB(120, 255, 140))
			refreshUpgrades()
			refreshHud()
		else
			sound(SND_OOF, 0.3)
			toast(res or "Can't buy", Color3.fromRGB(255, 120, 120))
		end
	end)
	upRows[name] = { level = level, effect = effect, buy = buy }
end

local upgradeKey = { Power = "power", Luck = "luck", Slots = "slots" }

function refreshUpgrades()
	if not data then
		return
	end
	local money = player:GetAttribute("Money") or 0
	for name, row in upRows do
		local u = Config.Upgrades[name]
		local lv = data[upgradeKey[name]]
		row.level.Text = string.format("Level %d / %d   -   %s", lv, u.max, u.desc)
		if name == "Power" then
			row.effect.Text = string.format(
				"Reach: %d -> %d studs",
				Config.MaxDistance(lv),
				Config.MaxDistance(math.min(lv + 1, u.max))
			)
		elseif name == "Luck" then
			row.effect.Text = string.format("Rare boost: +%d%% -> +%d%%", lv * 18, math.min(lv + 1, u.max) * 18)
		else
			row.effect.Text =
				string.format("Pads: %d -> %d", Config.SlotCount(lv), Config.SlotCount(math.min(lv + 1, u.max)))
		end
		if lv >= u.max then
			row.buy.Label.Text = "MAXED"
			row.buy.BackgroundColor3 = Color3.fromRGB(120, 120, 120)
		else
			local cost = Config.UpgradeCost(name, lv)
			row.buy.Label.Text = Config.FormatMoney(cost)
			row.buy.BackgroundColor3 = if money >= cost
				then Color3.fromRGB(60, 200, 80)
				else Color3.fromRGB(150, 70, 70)
		end
	end
end

-- Index
local idxPanel, idxScale = panel("Player Index", Color3.fromRGB(70, 130, 255))
local idxCount = text({
	Text = "",
	Size = UDim2.fromOffset(220, 30),
	Position = UDim2.new(1, -290, 0, 17),
	ZIndex = 22,
	Parent = idxPanel,
})
local scroll = new("ScrollingFrame", {
	Size = UDim2.new(1, -30, 1, -84),
	Position = UDim2.fromOffset(15, 74),
	BackgroundTransparency = 1,
	ScrollBarThickness = 8,
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	CanvasSize = UDim2.new(),
	ZIndex = 21,
	Parent = idxPanel,
}, {
	new(
		"UIGridLayout",
		{
			CellSize = UDim2.fromOffset(136, 150),
			CellPadding = UDim2.fromOffset(10, 10),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}
	),
	new("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4) }),
})
local idxCells = {}
for _, e in Roster.List do
	local rarity = Config.Rarities[e.rarity]
	local cell = new("Frame", {
		BackgroundColor3 = Color3.fromRGB(40, 44, 65),
		LayoutOrder = (10 - e.rarity) * 1000 + e.id,
		ZIndex = 22,
		Parent = scroll,
	}, { corner(12), new("UIStroke", { Thickness = 3, Color = rarity.color }) })
	local shirt = new("Frame", {
		Size = UDim2.fromOffset(70, 66),
		Position = UDim2.new(0.5, -35, 0, 10),
		BackgroundColor3 = e.kitPrimary,
		ZIndex = 23,
		Parent = cell,
	}, { corner(10), stroke(2) })
	local num = text({
		Text = tostring(e.number),
		Size = UDim2.fromScale(0.8, 0.7),
		Position = UDim2.fromScale(0.1, 0.15),
		ZIndex = 24,
		Parent = shirt,
	})
	local name = text({
		Text = e.name,
		Size = UDim2.new(1, -10, 0, 26),
		Position = UDim2.fromOffset(5, 82),
		ZIndex = 23,
		Parent = cell,
	})
	text({
		Text = rarity.name,
		Size = UDim2.new(1, -10, 0, 20),
		Position = UDim2.fromOffset(5, 108),
		TextColor3 = rarity.color,
		ZIndex = 23,
		Parent = cell,
	})
	local inc = text({
		Text = Config.FormatRate(e.income),
		Size = UDim2.new(1, -10, 0, 16),
		Position = UDim2.fromOffset(5, 128),
		TextColor3 = Color3.fromRGB(140, 255, 140),
		ZIndex = 23,
		Parent = cell,
	})
	idxCells[e.id] = { shirt = shirt, num = num, name = name, inc = inc, entry = e }
end

function refreshIndex()
	if not data then
		return
	end
	local found = {}
	for _, id in data.discovered do
		found[id] = true
	end
	local count = 0
	for id, c in idxCells do
		if found[id] then
			count += 1
			c.shirt.BackgroundColor3 = c.entry.kitPrimary
			c.num.Text = tostring(c.entry.number)
			c.name.Text = c.entry.name
			c.inc.Visible = true
		else
			c.shirt.BackgroundColor3 = Color3.fromRGB(20, 20, 25)
			c.num.Text = "?"
			c.name.Text = "???"
			c.inc.Visible = false
		end
	end
	idxCount.Text = string.format("Found %d / %d", count, #Roster.List)
end

upgradesButton.Activated:Connect(function()
	refreshUpgrades()
	openPanel(upPanel, upScale, { idxPanel })
end)
indexButton.Activated:Connect(function()
	refreshIndex()
	openPanel(idxPanel, idxScale, { upPanel })
end)

------------------------------------------------------------------------
-- Data sync
------------------------------------------------------------------------

local function applyData(d)
	if not d then
		return
	end
	data = d
	refreshHud()
	refreshUpgrades()
	refreshIndex()
end

Remotes.DataChanged.OnClientEvent:Connect(applyData)
task.spawn(function()
	applyData(Remotes.GetData:InvokeServer())
end)
