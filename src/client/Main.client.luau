-- Client: HUD, shot bar, run-up and kick, ball flight, camera, reveals, upgrades, squad, index.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local CollectionService = game:GetService("CollectionService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Roster = require(Shared:WaitForChild("Roster"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local Ui = require(script.Parent:WaitForChild("Ui"))
local KickAnim = require(script.Parent:WaitForChild("KickAnim"))
local Idle = require(script.Parent:WaitForChild("Idle"))
local Pitch = require(script.Parent:WaitForChild("Pitch"))
local MatchUi = require(script.Parent:WaitForChild("MatchUi"))
local Mystery = require(script.Parent:WaitForChild("Mystery"))
local RevealFx = require(script.Parent:WaitForChild("RevealFx"))
local Badge = require(Shared:WaitForChild("Badge"))
local Cosmetics = require(Shared:WaitForChild("Cosmetics"))
local Shop = require(script.Parent:WaitForChild("Shop"))
local CosmeticFx = require(script.Parent:WaitForChild("CosmeticFx"))
local FieldStream = require(script.Parent:WaitForChild("FieldStream"))
local Aim = require(script.Parent:WaitForChild("Aim"))
local TrainingUi = require(script.Parent:WaitForChild("TrainingUi"))
local QuestsUi = require(script.Parent:WaitForChild("QuestsUi"))
local LeaveScreen = require(script.Parent:WaitForChild("LeaveScreen"))
local new, text, button, corner, stroke, sound, toast =
	Ui.new, Ui.text, Ui.button, Ui.corner, Ui.stroke, Ui.sound, Ui.toast
local S = Ui.Sounds
local gui = Ui.gui

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
-- The long pitch past the plots is drawn here, near the camera only
FieldStream.Start(function()
	return workspace.CurrentCamera
end)

local data = nil -- snapshot from server
local refreshUpgrades, refreshIndex, refreshHud, refreshSquad -- forward declarations

Remotes.Notify.OnClientEvent:Connect(toast)

------------------------------------------------------------------------
-- HUD
------------------------------------------------------------------------

-- Top centre, top to bottom: cash, the next-stadium bar, one short stats line.
-- Coins and potion sit to the right of the cash; quests at the top right.
local moneyPanel = new("Frame", {
	Size = UDim2.fromOffset(240, 66),
	Position = UDim2.new(0.5, -120, 0, 8),
	BackgroundColor3 = Color3.fromRGB(25, 30, 45),
	BackgroundTransparency = 0.25,
	Parent = gui,
}, { corner(18), stroke(3) })
local moneyLabel = text({
	Text = "$0",
	Size = UDim2.new(1, -16, 0, 38),
	Position = UDim2.fromOffset(8, 4),
	TextColor3 = Color3.fromRGB(110, 255, 110),
	Parent = moneyPanel,
})
local incomeLabel = text({
	Text = "+$0/s",
	Size = UDim2.new(1, -16, 0, 20),
	Position = UDim2.fromOffset(8, 42),
	TextColor3 = Color3.fromRGB(220, 255, 220),
	Parent = moneyPanel,
})
local moneyScale = new("UIScale", { Parent = moneyPanel })
-- Next stadium: how close your best kick is to the next zone (always something to chase)
local zoneBar = new("Frame", {
	Size = UDim2.fromOffset(360, 22),
	Position = UDim2.new(0.5, -180, 0, 80),
	BackgroundColor3 = Color3.fromRGB(25, 30, 45),
	BackgroundTransparency = 0.25,
	Parent = gui,
}, { corner(11), stroke(2) })
local zoneFill = new("Frame", {
	Size = UDim2.fromScale(0, 1),
	BackgroundColor3 = Color3.fromRGB(90, 160, 255),
	Parent = zoneBar,
}, { corner(11) })
local zoneText = text({
	Text = "",
	Size = UDim2.new(1, -12, 1, -4),
	Position = UDim2.fromOffset(6, 2),
	ZIndex = 3,
	Parent = zoneBar,
})
local infoLabel = text({
	Text = "",
	Size = UDim2.fromOffset(420, 18),
	Position = UDim2.new(0.5, -210, 0, 106),
	TextColor3 = Color3.fromRGB(215, 220, 240),
	Parent = gui,
})

-- Coins and Luck Potion pills to the right of the cash panel
local coinsPill = new("Frame", {
	Size = UDim2.fromOffset(130, 34),
	Position = UDim2.new(0.5, 126, 0, 8),
	BackgroundColor3 = Color3.fromRGB(45, 38, 20),
	BackgroundTransparency = 0.2,
	Parent = gui,
}, { corner(14), stroke(3) })
local coinsLabel = Ui.coinAmount({
	Text = "0",
	Size = UDim2.new(1, -16, 1, -8),
	Position = UDim2.fromOffset(8, 4),
	TextColor3 = Color3.fromRGB(255, 220, 90),
	Parent = coinsPill,
})
local potionPill = new("Frame", {
	Size = UDim2.fromOffset(130, 34),
	Position = UDim2.new(0.5, 126, 0, 46),
	BackgroundColor3 = Color3.fromRGB(25, 60, 40),
	BackgroundTransparency = 0.2,
	Visible = false,
	Parent = gui,
}, { corner(14), stroke(3) })
local potionLabel = text({
	Text = "",
	Size = UDim2.new(1, -16, 1, -8),
	Position = UDim2.fromOffset(8, 4),
	TextColor3 = Color3.fromRGB(140, 255, 170),
	Parent = potionPill,
})

local kickButton = button(
	{ Size = UDim2.fromOffset(240, 90), Position = UDim2.new(0.5, -120, 1, -130), Parent = gui },
	"KICK! (E)",
	Color3.fromRGB(60, 200, 80)
)
local kickScale = kickButton:FindFirstChildOfClass("UIScale")

-- Side menu, scaled down to fit small screens
local sideButtons = {
	{ "Upgrades", Color3.fromRGB(255, 170, 40) },
	{ "Squad", Color3.fromRGB(230, 80, 120) },
	{ "Index", Color3.fromRGB(80, 150, 255) },
	{ "Quests", Color3.fromRGB(255, 200, 40) },
	{ "Matches", Color3.fromRGB(40, 190, 100) },
	{ "Trade", Color3.fromRGB(60, 170, 230) },
	{ "Training", Color3.fromRGB(150, 90, 230) },
	{ "Shop", Color3.fromRGB(255, 120, 200) },
	{ "Settings", Color3.fromRGB(120, 130, 150) },
}
local sideHolder = new("Frame", {
	Size = UDim2.fromOffset(150, #sideButtons * 64),
	AnchorPoint = Vector2.new(0, 0.5),
	Position = UDim2.new(0, 18, 0.5, 0),
	BackgroundTransparency = 1,
	Parent = gui,
}, { new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }) })
local sideScale = new("UIScale", { Parent = sideHolder })
local sideButtonRefs = {}
for i, b in sideButtons do
	sideButtonRefs[b[1]] =
		button({ Size = UDim2.fromOffset(150, 56), LayoutOrder = i, Parent = sideHolder }, b[1], b[2])
end

-- Phones and small windows: shrink the side menu and the kick button
local function fitHud()
	local vp = camera.ViewportSize
	local s = math.clamp(math.min(vp.Y / 760, vp.X / 1100), 0.6, 1)
	sideScale.Scale = s
	kickButton.Size = UDim2.fromOffset(240 * s, 90 * s)
	kickButton.Position = UDim2.new(0.5, -120 * s, 1, -40 - 90 * s)
	-- Coins / potion pills hug the cash panel and shrink with it
	coinsPill.Size = UDim2.fromOffset(130 * s, 34 * s)
	coinsPill.Position = UDim2.new(0.5, 126, 0, 8)
	potionPill.Size = UDim2.fromOffset(130 * s, 34 * s)
	potionPill.Position = UDim2.new(0.5, 126, 0, 12 + 34 * s)
	local barW = math.min(360, vp.X - 20)
	zoneBar.Size = UDim2.fromOffset(barW, 22)
	zoneBar.Position = UDim2.new(0.5, -barW / 2, 0, 80)
	local infoW = math.min(420, vp.X - 20)
	infoLabel.Size = UDim2.fromOffset(infoW, 18)
	infoLabel.Position = UDim2.new(0.5, -infoW / 2, 0, 106)
end
camera:GetPropertyChangedSignal("ViewportSize"):Connect(fitHud)
fitHud()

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
local function updateCoins()
	-- Count up and bump the pill when Coins go up (state lives on the pill: Main is at the local limit)
	local c = player:GetAttribute("Coins") or 0
	local before = coinsPill:GetAttribute("Shown")
	coinsPill:SetAttribute("Shown", c)
	if not before or c <= before then
		coinsLabel.Text = Config.FormatCoinAmount(c)
		return
	end
	local pop = coinsPill:FindFirstChildOfClass("UIScale") or new("UIScale", { Parent = coinsPill })
	pop.Scale = 1.15
	TweenService:Create(pop, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	task.spawn(function()
		local t0 = os.clock()
		while os.clock() - t0 < 0.4 and coinsPill:GetAttribute("Shown") == c do
			coinsLabel.Text = Config.FormatCoinAmount(before + (c - before) * (os.clock() - t0) / 0.4)
			RunService.RenderStepped:Wait()
		end
		if coinsPill:GetAttribute("Shown") == c then
			coinsLabel.Text = Config.FormatCoinAmount(c)
		end
	end)
end
player:GetAttributeChangedSignal("Coins"):Connect(updateCoins)
updateCoins()
local hudHidden = false
local function updatePotion()
	local left = player:GetAttribute("Potion") or 0
	potionPill.Visible = left > 0 and not hudHidden
	potionLabel.Text = string.format("🧪 Luck %d:%02d", left // 60, left % 60)
end
player:GetAttributeChangedSignal("Potion"):Connect(updatePotion)
updatePotion()
player:GetAttributeChangedSignal("Income"):Connect(function()
	incomeLabel.Text = "+" .. Config.FormatRate(player:GetAttribute("Income") or 0)
end)
updateMoney()
incomeLabel.Text = "+" .. Config.FormatRate(player:GetAttribute("Income") or 0)

function refreshHud()
	if not data then
		return
	end
	local reach = Config.MaxDistance(data.power) * (1 + Config.RollFraction(data.bounce))
	local zone = Config.ZoneForDistance(reach - 4)
	local league = Config.TrophyLeagues[data.league or 1]
	infoLabel.Text = string.format(
		"Squad %d/%d   ·   OVR %d   ·   %s %d trophies",
		data.squadCount,
		data.slotCount,
		data.teamOvr,
		league.icon,
		data.trophies
	)
	-- Next stadium bar: fills as Kick Power and Bounce push your full kick toward the next zone
	local nextZone = zone + 1
	local color = Config.ZoneColor(zone)
	if nextZone > #Config.Zones then
		local a = math.clamp(reach / Config.PitchLength, 0, 1)
		zoneFill.Size = UDim2.fromScale(a, 1)
		zoneText.Text =
			string.format("%s  -  %d%% of the way to the goal", Config.Zones[zone].name, math.floor(a * 100))
	else
		local from, to = Config.ZoneStart(zone), Config.ZoneStart(nextZone)
		local a = math.clamp((reach - from) / (to - from), 0, 1)
		TweenService:Create(zoneFill, TweenInfo.new(0.4), { Size = UDim2.fromScale(a, 1) }):Play()
		zoneText.Text = string.format("Next stadium: %s  -  %d%%", Config.Zones[nextZone].name, math.floor(a * 100))
		color = Config.Rarities[math.min(nextZone, #Config.Rarities)].color
	end
	zoneFill.BackgroundColor3 = color:Lerp(Color3.fromRGB(60, 60, 70), 0.25)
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
local barScale = new("UIScale", { Parent = barFrame })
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
local perfectBand = new("Frame", {
	Size = UDim2.fromScale(1, 1 - Config.PerfectThreshold),
	BackgroundColor3 = Color3.fromRGB(120, 255, 140),
	BackgroundTransparency = 0.2,
	Parent = barFill,
}, { corner(10), new("UIStroke", { Thickness = 2, Color = Color3.new(1, 1, 1) }) })
text({
	Text = "PERFECT",
	Size = UDim2.fromOffset(110, 26),
	Position = UDim2.fromOffset(-120, 6),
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
	-- The PERFECT band grows with Sweet Spot
	perfectBand.Size = UDim2.fromScale(1, 1 - Config.PerfectAt())
	-- Ticks mark the shot power that should stop in each zone after an average roll
	local rollAvg = 1 + Config.RollFraction(data.bounce)
	for zi = 2, #Config.Zones do
		local frac = (Config.ZoneStart(zi) / rollAvg + 4) / maxD
		if frac <= 1 then
			local color = Config.ZoneColor(zi)
			local y = 6 + (BAR_H - 12) * (1 - frac)
			new("Frame", {
				Size = UDim2.new(1, 0, 0, 3),
				Position = UDim2.fromOffset(0, y - 1),
				BackgroundColor3 = color,
				BorderSizePixel = 0,
				Parent = tickHolder,
			})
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
-- Effects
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
	-- A real football's 12 pentagons (the camera rides right behind this one)
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("BallLook")).Dress(ball, "full")
	ball.Parent = effects
	return ball
end

-- The "new stadium" moment for reaching a zone you've never reached before. It needs the
-- screen effects further down, so it is filled in there. Returns whether it celebrated.
local celebrateStadium: (zone: number) -> boolean = function()
	return false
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
	local ring = new("Part", {
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.3, 2, 2),
		CFrame = CFrame.new(pos + Vector3.new(0, 0.2, 0)) * CFrame.Angles(0, 0, math.pi / 2),
		Color = color,
		Material = Enum.Material.SmoothPlastic,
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

-- Shaft of colour where a rare player lands
local function lightBeam(pos: Vector3, color: Color3)
	local beam = new("Part", {
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(160, 1, 1),
		CFrame = CFrame.new(pos + Vector3.new(0, 80, 0)) * CFrame.Angles(0, 0, math.pi / 2),
		Color = color,
		Material = Enum.Material.SmoothPlastic,
		Transparency = 0.45,
		Anchored = true,
		CanCollide = false,
		CanQuery = false,
		CastShadow = false,
		Parent = effects,
	})
	TweenService:Create(beam, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Size = Vector3.new(160, 9, 9) }):Play()
	task.delay(1.6, function()
		local tw =
			TweenService:Create(beam, TweenInfo.new(0.8), { Size = Vector3.new(160, 0.2, 0.2), Transparency = 1 })
		tw:Play()
		tw.Completed:Wait()
		beam:Destroy()
	end)
end

local flash = new("Frame", {
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = Color3.new(1, 1, 1),
	BackgroundTransparency = 1,
	ZIndex = 50,
	Parent = gui,
})
local function flashScreen(color, strength, duration)
	flash.BackgroundColor3 = color
	flash.BackgroundTransparency = 1 - strength
	TweenService:Create(flash, TweenInfo.new(duration), { BackgroundTransparency = 1 }):Play()
end

-- Speed lines streaking past the screen edges while the ball flies
local speedHolder = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 5, Parent = gui })
local speedUntil = 0
task.spawn(function()
	while true do
		task.wait(0.04)
		if os.clock() < speedUntil then
			local leftSide = math.random() < 0.5
			local y = math.random()
			local line = new("Frame", {
				Size = UDim2.fromOffset(math.random(120, 260), 3),
				Position = UDim2.fromScale(if leftSide then 0.02 else 0.98, y),
				AnchorPoint = Vector2.new(if leftSide then 0 else 1, 0.5),
				BackgroundColor3 = Color3.new(1, 1, 1),
				BackgroundTransparency = 0.4,
				BorderSizePixel = 0,
				ZIndex = 5,
				Parent = speedHolder,
			})
			TweenService:Create(line, TweenInfo.new(0.25), {
				Position = UDim2.fromScale(if leftSide then 0.25 else 0.75, y),
				BackgroundTransparency = 1,
			}):Play()
			task.delay(0.25, function()
				line:Destroy()
			end)
		end
	end
end)

------------------------------------------------------------------------
-- Camera
------------------------------------------------------------------------

local camMode = "default" -- default | scripted
local camTarget: CFrame? = nil
local camSpeed = 8
-- Shake state lives in CamShake (this script is at Luau's 200-locals limit)
local CamShake = require(script.Parent:WaitForChild("CamShake"))
local baseFov = 70
local fovTarget = 70

-- dir: optional, punches the camera along it (a shot slamming into the net)
local function shake(power, duration, dir: Vector3?)
	CamShake.Shake(power, duration, dir)
end

RunService:BindToRenderStep("KickCamera", Enum.RenderPriority.Camera.Value + 1, function(dt)
	local offset = CamShake.Offset()
	camera.FieldOfView += (fovTarget - camera.FieldOfView) * math.min(1, dt * 10)
	if camMode ~= "default" and camTarget then
		camera.CameraType = Enum.CameraType.Scriptable
		local alpha = 1 - math.exp(-dt * camSpeed)
		local cf = camera.CFrame:Lerp(camTarget, alpha)
		-- A big shake on a low shot must not push the view down through the pitch (at y = 0)
		camera.CFrame = cf + Vector3.new(offset.X, math.max(offset.Y, math.min(0, 1 - cf.Y)), offset.Z)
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
	fovTarget = baseFov
	camera.CameraType = Enum.CameraType.Custom
end

-- A hard cut: jump straight there instead of gliding
local function camSnap(cf: CFrame, fov: number?)
	camMode = "scripted"
	camera.CameraType = Enum.CameraType.Scriptable
	camera.CFrame = cf
	camTarget = cf
	if fov then
		camera.FieldOfView = fov
		fovTarget = fov
	end
end

------------------------------------------------------------------------
-- Cinema: black bars, a caption, and darker stadium lights for the big moment
------------------------------------------------------------------------

local function cinemaBar(atBottom: boolean)
	return new("Frame", {
		AnchorPoint = Vector2.new(0, if atBottom then 1 else 0),
		Position = UDim2.fromScale(0, if atBottom then 1 else 0),
		Size = UDim2.fromScale(1, 0),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BorderSizePixel = 0,
		ZIndex = 0, -- under every button and card
		Parent = gui,
	})
end
local topBar, bottomBar = cinemaBar(false), cinemaBar(true)
local caption = text({
	Text = "",
	AnchorPoint = Vector2.new(0.5, 0),
	Size = UDim2.new(0.9, 0, 0, 40),
	Position = UDim2.new(0.5, 0, 0.1, 6),
	Font = Enum.Font.GothamBlack,
	Visible = false,
	Parent = gui,
})
local function say(msg: string?, color: Color3?)
	caption.Visible = msg ~= nil
	caption.Text = msg or ""
	caption.TextColor3 = color or Color3.new(1, 1, 1)
end

local dim = new("ColorCorrectionEffect", { Name = "KfpCutscene", Parent = game:GetService("Lighting") })
local function setDim(on: boolean)
	TweenService:Create(dim, TweenInfo.new(if on then 0.7 else 0.15), {
		Brightness = if on then -0.14 else 0,
		Contrast = if on then 0.2 else 0,
		Saturation = if on then -0.35 else 0,
	}):Play()
end

local function setBars(on: boolean)
	-- (a phone held upright has no room to give away)
	local vp = camera.ViewportSize
	local size = UDim2.fromScale(1, if not on then 0 elseif vp.X < vp.Y then 0.03 else 0.09)
	for _, bar in { topBar, bottomBar } do
		TweenService:Create(bar, TweenInfo.new(0.35, Enum.EasingStyle.Quad), { Size = size }):Play()
	end
end

local questPanelRef = nil -- the quest tracker is built further down
local function setHud(show: boolean)
	hudHidden = not show
	for _, f in { moneyPanel, coinsPill, zoneBar, infoLabel, sideHolder } do
		f.Visible = show
	end
	if questPanelRef then
		questPanelRef.Visible = show
	end
	updatePotion()
end

local function setCinematic(on: boolean)
	setBars(on)
	setHud(not on)
	if not on then
		setDim(false)
		say(nil)
	end
end

------------------------------------------------------------------------
-- Kick flow: aim -> lock power -> run-up -> full-body kick -> ball flight
------------------------------------------------------------------------

local kicking = false
local barActive = false
local barStart = 0
local barRate = 1.25
local currentPower = 0
local restBall = nil
local savedMove = nil
local followBall = nil
local holdModel = nil
local kickSpotPos = nil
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
		savedMove = savedMove or { ws = hum.WalkSpeed, jp = hum.JumpPower, jh = hum.JumpHeight }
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

local aiming = false
local aimValue = 0 -- -1 (left) .. 1 (right)
local aimStart = 0
local aimMarks = {}

local function clearAimMarks()
	for _, m in aimMarks do
		m:Destroy()
	end
	table.clear(aimMarks)
end

local function endKick()
	aiming = false
	clearAimMarks()
	setCinematic(false)
	kickButton.Visible = true
	barActive = false
	barFrame.Visible = false
	if restBall then
		restBall:Destroy()
		restBall = nil
	end
	freeze(player.Character, false)
	-- Cutscene lighting, slow motion and any cuts still scheduled go back to normal
	require(script.Parent:WaitForChild("Celebrate")).Stop()
	restoreCamera()
	distanceLabel.Visible = false
	kickButton.Label.Text = "KICK! (E)"
	holdModel = nil
	speedUntil = 0
	kicking = false
end

local endToken = 0
local function scheduleEnd(delay)
	endToken += 1
	local token = endToken
	task.delay(delay, function()
		if token == endToken and kicking then
			endKick()
		end
	end)
end

local function getKickSpot()
	local idx = player:GetAttribute("Plot")
	local plots = workspace:FindFirstChild("Plots")
	local plot = idx and plots and plots:FindFirstChild("Plot" .. idx)
	return plot and plot:FindFirstChild("KickSpot")
end

local function standHeight(hum, hrp)
	return (if hum.RigType == Enum.HumanoidRigType.R15 then hum.HipHeight + hrp.Size.Y / 2 else 3) + 0.1
end

-- Dotted line on the grass showing where the shot is heading, ending in a target ring
local function drawAim()
	local p = kickSpotPos
	if not aimMarks[1] then
		for i = 1, 9 do
			local last = i == 9
			aimMarks[i] = new("Part", {
				Name = "AimMark",
				Shape = Enum.PartType.Cylinder,
				Size = if last then Vector3.new(0.2, 9, 9) else Vector3.new(0.2, 1.4, 1.4),
				Color = if last then Color3.fromRGB(255, 70, 70) else Color3.fromRGB(255, 230, 90),
				Material = Enum.Material.Neon,
				Transparency = if last then 0.45 else 0.15,
				Anchored = true,
				CanCollide = false,
				CanQuery = false,
				CastShadow = false,
				Parent = effects,
			})
		end
	end
	local pulse = (os.clock() * 2) % 1
	for i, m in aimMarks do
		local z = 8 * i + (if i < 9 then pulse * 8 else 6)
		m.CFrame = CFrame.new(p.X - aimValue * Config.AimSpread * z, 0.4, p.Z + z) * CFrame.Angles(0, 0, math.pi / 2)
	end
end

-- Aiming is done: bring up the power bar
local function lockAim()
	if not aiming or os.clock() - aimStart < 0.25 then
		return
	end
	aiming = false
	sound(S.Chime, 0.5, 1.4)
	say("NOW HIT IT IN THE GREEN!", Color3.fromRGB(140, 255, 150))
	local p = kickSpotPos
	camSpeed = 5
	camTarget = CFrame.lookAt(
		Vector3.new(p.X + 5, 6, p.Z - 13),
		Vector3.new(p.X - aimValue * Config.AimSpread * 40, 2.5, p.Z + 40)
	)
	fovTarget = 58

	rebuildTicks()
	barFrame.Visible = true
	barScale.Scale = 0.3
	TweenService:Create(barScale, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	barActive = true
	barStart = os.clock()
	kickButton.Label.Text = "SHOOT!"
end

-- auto: Auto-Kick skips the aiming and picks a line itself
local function startKick(auto: boolean?)
	if kicking or TrainingUi.IsActive() then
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
	Ui.closeAll()
	kicking = true
	sound(S.Click, 0.6)
	local p = spot.Position
	kickSpotPos = p
	-- Step back for a run-up, angled like a real free kick
	local h = standHeight(hum, hrp)
	local backAt = Vector3.new(p.X + 3.2, h, p.Z - 7)
	hrp.AssemblyLinearVelocity = Vector3.zero
	char:PivotTo(CFrame.lookAt(backAt, Vector3.new(p.X, h, p.Z + 4)))
	freeze(char, true)

	restBall = makeBall()
	CosmeticFx.StyleBall(restBall, data and data.equipped and data.equipped.ball)
	restBall.CFrame = CFrame.new(p + Vector3.new(0, 1, 0))

	-- Cutscene: open high and wide, then swoop in behind the player's shoulder
	setCinematic(true)
	aimValue = 0
	camSnap(CFrame.lookAt(Vector3.new(p.X + 26, 24, p.Z - 40), Vector3.new(p.X, 2, p.Z + 20)), 70)
	camSpeed = 3.2
	camTarget = CFrame.lookAt(Vector3.new(p.X + 1.5, 11, p.Z - 22), Vector3.new(p.X, 2, p.Z + 40))
	fovTarget = 60
	sound(S.Whoosh, 0.35, 0.8)

	aiming = true
	aimStart = os.clock()
	Aim.Reset()
	if auto then
		aimValue = math.random() * 1.2 - 0.6
		aimStart -= 1
		lockAim()
	else
		say("AIM YOUR SHOT!", Color3.fromRGB(255, 220, 90))
		kickButton.Label.Text = "LOCK AIM"
	end
end

local function lockShot()
	if not barActive or os.clock() - barStart < 0.15 then
		return
	end
	barActive = false
	local power = currentPower
	local aim = aimValue
	clearAimMarks()
	say(nil)
	if power >= 0.92 then
		toast("PERFECT KICK!", Color3.fromRGB(120, 255, 140))
	end
	task.delay(0.35, function()
		barFrame.Visible = false
	end)

	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hum or not hrp or not kickSpotPos then
		endKick()
		return
	end
	-- Run-up
	local p = kickSpotPos
	local h = standHeight(hum, hrp)
	local plant = Vector3.new(p.X + 0.9, h, p.Z - 2.4)
	hum.WalkSpeed = 28
	hum:MoveTo(plant)
	camSpeed = 5
	camTarget = CFrame.lookAt(Vector3.new(p.X + 9, 5, p.Z - 9), Vector3.new(p.X, 2, p.Z))
	fovTarget = 62
	local t0 = os.clock()
	while (hrp.Position - plant).Magnitude > 1.2 and os.clock() - t0 < 0.5 do
		task.wait()
	end
	hum.WalkSpeed = 0
	hrp.AssemblyLinearVelocity = Vector3.zero
	char:PivotTo(CFrame.lookAt(plant, plant + Vector3.new(0, 0, 10)))

	KickAnim.Play(char, function()
		sound(S.Kick, 1, 0.9 + power * 0.3)
		flashScreen(Color3.new(1, 1, 1), 0.35 + power * 0.3, 0.15)
		shake(0.4 + power * 0.8, 0.15)
		fovTarget = 85
		-- The camera looks down +Z, so "right" on screen is -X in the world
		Remotes.KickRequest:FireServer(power, -aim)
	end)
	task.delay(4, function()
		if kicking and not followBall and restBall then
			endKick()
		end
	end)
end

local function press()
	if barActive then
		task.spawn(lockShot)
	elseif aiming then
		lockAim()
	else
		startKick()
	end
end
kickButton.Activated:Connect(press)

UserInputService.InputBegan:Connect(function(input, processed)
	if input.KeyCode == Enum.KeyCode.E and not processed then
		press()
	elseif
		aiming
		and (
			input.KeyCode == Enum.KeyCode.Space
			or (input.UserInputType == Enum.UserInputType.MouseButton1 and not processed)
		)
	then
		lockAim()
	elseif
		barActive
		and (
			input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
			or input.KeyCode == Enum.KeyCode.Space
		)
	then
		task.spawn(lockShot)
	end
end)

player.CharacterAdded:Connect(function()
	if kicking then
		endKick()
	end
end)

RunService.RenderStepped:Connect(function(dt)
	local t = os.clock()
	if aiming then
		local keys = Aim.Keys()
		local pointer = Aim.Pointer()
		if pointer then
			aimValue = math.clamp((pointer.X / camera.ViewportSize.X - 0.5) * 3, -1, 1)
		else
			aimValue = math.clamp(aimValue + keys * (dt or 0) * 1.5, -1, 1)
		end
		drawAim()
		-- Never leave someone stuck on the aim screen
		if t - aimStart > 12 then
			lockAim()
		end
	end
	if barActive then
		local x = ((t - barStart) * barRate) % 2
		currentPower = 1 - math.abs(x - 1)
		indicator.Position = UDim2.fromOffset(-17, 6 + (BAR_H - 12) * (1 - currentPower) - 4)
	end
	if not kicking then
		kickScale.Scale = 1 + math.sin(t * 4) * 0.03
	end
	for _, g in CollectionService:GetTagged("RainbowGradient") do
		g.Offset = Vector2.new(((t * 0.6) % 2) - 1, 0)
	end
	-- Orbit the freshly caught footballer while they celebrate. Once they sprint off home
	-- (hundreds of studs a second on a far catch) the camera can't follow, so the kick ends
	-- there instead of showing empty pitch.
	if holdModel and holdModel.PrimaryPart then
		local pos = holdModel.PrimaryPart.Position
		local from = holdModel:GetAttribute("KfpOrbitFrom")
		if typeof(from) == "Vector3" and (pos - from).Magnitude > 40 then
			holdModel = nil
			if kicking then
				scheduleEnd(0)
			end
		else
			local ang = (t % 100) * 0.6 + (holdModel:GetAttribute("KfpOrbitTurn") or 0)
			-- The rarest are bigger, so the camera stands further back
			local far = 16 * math.max(1, (holdModel:GetAttribute("S") or 1.5) / 1.6)
			-- Upright phones: further out, and looking over them so the result card isn't on their face
			local vp = camera.ViewportSize
			local over = if vp.X < vp.Y then far * 0.42 else 0
			far += over
			camTarget = CFrame.lookAt(
				pos + Vector3.new(math.cos(ang) * far, 6 + over * 0.5, math.sin(ang) * far - 4),
				pos + Vector3.new(0, over * 0.8, 0)
			)
			-- A GOAT fills the screen, so on a wide one they stand to the right of the card
			if over == 0 and holdModel:GetAttribute("KfpOrbitTurn") then
				camTarget *= CFrame.Angles(0, math.rad(33), 0)
			end
		end
	end
end)

-- After landing the ball keeps going: three big forward bounces (a dust puff on each),
-- then a roll that slows to a stop `roll` studs past the landing spot, where the server
-- puts the caught player's silhouette. Bouncy Ball upgrades make that run longer, and it
-- counts: rolling over a zone line gets you the better zone.
local BOUNCES = 3
local BOUNCE_WINDOW = 0.62 -- share of the roll time spent bouncing; the rest is rolling

local function dust(pos: Vector3, strength: number)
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
		Color = ColorSequence.new(Color3.fromRGB(205, 190, 150)),
		Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.8 + strength),
			NumberSequenceKeypoint.new(1, 2.5 + strength * 2),
		}),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) }),
		Lifetime = NumberRange.new(0.5, 0.9),
		Speed = NumberRange.new(3, 6 + strength * 4),
		SpreadAngle = Vector2.new(85, 85),
		EmissionDirection = Enum.NormalId.Top,
		Drag = 4,
		Rate = 0,
		Parent = holder,
	})
	pe:Emit(math.floor(6 + strength * 10))
	local ring = new("Part", {
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.15, 1, 1),
		CFrame = CFrame.new(pos + Vector3.new(0, 0.1, 0)) * CFrame.Angles(0, 0, math.pi / 2),
		Color = Color3.fromRGB(225, 215, 180),
		Material = Enum.Material.SmoothPlastic,
		Transparency = 0.4,
		Anchored = true,
		CanCollide = false,
		CanQuery = false,
		Parent = effects,
	})
	local size = 4 + strength * 6
	TweenService:Create(ring, TweenInfo.new(0.4, Enum.EasingStyle.Quad), {
		Size = Vector3.new(0.15, size, size),
		Transparency = 1,
	}):Play()
	task.delay(1.2, function()
		holder:Destroy()
		ring:Destroy()
	end)
end

-- Bounce plan: each hop's share of the bouncing time and its height.
local function bouncePlan(height: number, rollTime: number)
	local plan = {}
	local h = math.clamp(height * 0.1, 4, 45)
	local shares, total = {}, 0
	for b = 1, BOUNCES do
		shares[b] = math.sqrt(h)
		total += shares[b]
		plan[b] = { h = h }
		h *= 0.42
	end
	local at = 0
	for b = 1, BOUNCES do
		local dur = rollTime * BOUNCE_WINDOW * shares[b] / total
		plan[b].from = at
		plan[b].dur = dur
		at += dur
	end
	return plan
end

Remotes.BallKicked.OnClientEvent:Connect(
	function(
		userId,
		start: Vector3,
		land: Vector3,
		flight: number,
		height: number,
		perfect: boolean,
		_zone: number,
		style,
		roll: number?
	)
		local mine = userId == player.UserId
		if mine and restBall then
			restBall:Destroy()
			restBall = nil
		end
		local ball = makeBall()
		style = if type(style) == "table" then style else {}
		CosmeticFx.StyleBall(ball, style.ball)
		CosmeticFx.Trail(ball, style.trail, perfect)

		local landTop = land + Vector3.new(0, 1, 0)
		local dir = Vector3.new(land.X - start.X, 0, land.Z - start.Z).Unit
		local spinAxis = dir:Cross(Vector3.yAxis)
		roll = if type(roll) == "number" then roll else 8
		local carry = (land - start).Magnitude
		local rollTime = Config.RollTime(carry, roll)
		local plan = bouncePlan(height, rollTime)
		local bounceEnd = rollTime * BOUNCE_WINDOW
		local restPos = landTop + dir * roll
		local t0 = os.clock()
		local landed = false
		local bounceFx = 0
		local spin = 0
		local lastT = 0
		local chasePrev: Vector3? = nil
		local cutToLanding = false
		local shownZone = Config.ZoneForDistance(math.max(0, land.Z))
		FieldStream.Prefetch(restPos.Z)
		-- The server already knows where this kick stops, so a goal is built there now and
		-- the ball ends up in the back of the net. It stays hidden until the ball lands, so
		-- the shot from behind it is just the ball dropping out of the sky. (Required here,
		-- not at the top: this script is at Luau's 200-locals limit.)
		local GoalFx = require(script.Parent:WaitForChild("GoalFx"))
		local restZone = Config.ZoneForDistance(math.max(0, restPos.Z))
		local goalColor = Config.ZoneColor(restZone)
		-- The server rolls which goal this kick gets, so everyone watching sees the same one
		local goalStyle = Config.GoalStyles[style.goal or 0]
		local goal = GoalFx.Spawn(restPos, dir, goalColor, roll, true, goalStyle and goalStyle.name)
		-- Goal time, so the ball slows down with the net when your shot smashes into it
		t0 = GoalFx.Clock()
		local scored = false
		-- The roll keeps its pace into the goal and smashes into the back netting (at
		-- smashR, a share of the roll time), then drops back to where it rests
		local backAlong = roll + GoalFx.Depth - goal.inside - 1.2
		local v0 = math.max(2 * roll, 1.9 * backAlong)
		local v1 = v0 * 0.45
		local smashR = 2 * backAlong / (v0 + v1)
		local smashed = false
		if mine then
			followBall = ball
			-- The shot is away: no SHOOT! button over the flight and the cutscene
			kickButton.Visible = false
			camSpeed = 7
			distanceLabel.Visible = true
			speedUntil = os.clock() + flight
			-- The faster the ball, the wider the view opens up
			fovTarget = 85 + 12 * math.clamp(carry / flight / 15000, 0, 1)
			sound(S.Whoosh, 0.4, 1.4)
		end

		local conn
		conn = RunService.RenderStepped:Connect(function()
			local t = GoalFx.Clock() - t0
			local dt = t - lastT
			lastT = t
			local pos
			local spinRate = 14
			if t < flight then
				local a = t / flight
				pos = start:Lerp(landTop, a) + Vector3.new(0, 4 * height * a * (1 - a), 0)
			else
				if not landed then
					landed = true
					goal:Rise()
					local landZone = Config.ZoneForDistance(math.max(0, land.Z))
					local color = Config.Rarities[math.min(landZone, #Config.Rarities)].color
					burst(land, color, landZone >= 5)
					dust(land, 1)
					bounceFx = 1
					if mine then
						shake(if landZone >= 5 then 1.6 else 0.8, 0.35)
						sound(S.Bounce, 1)
						fovTarget = baseFov
						camSpeed = 7
						say(nil)
						celebrateStadium(landZone)
					end
				end
				local bt = t - flight
				-- Slows down evenly from landing speed to a stop at restPos
				local r = math.clamp(bt / rollTime, 0, 1)
				local along
				if r < smashR then
					along = v0 * r - (v0 - v1) / (2 * smashR) * r * r
				else
					local u = (r - smashR) / (1 - smashR)
					along = backAlong + (roll - backAlong) * (1 - (1 - u) ^ 2)
				end
				local lift = 0
				if bt < bounceEnd then
					for i, b in plan do
						local into = bt - b.from
						if into < b.dur or i == #plan then
							local a = math.clamp(into / b.dur, 0, 1)
							lift = 4 * b.h * a * (1 - a)
							break
						end
						if i + 1 > bounceFx then
							-- Touchdown between hops
							bounceFx = i + 1
							dust(landTop + dir * along - Vector3.new(0, 1, 0), 0.6 ^ i)
							if mine then
								sound(S.Bounce, 0.7 * (0.6 ^ i), 1 + i * 0.05)
							end
						end
					end
					spinRate = 12
				else
					spinRate = 14 * (1 - r)
				end
				if r >= smashR and r < 1 then
					-- Off the back netting: a little drop-hop as it comes back out
					local u = (r - smashR) / (1 - smashR)
					lift = math.sin(math.min(u * 2.5, 1) * math.pi) * 0.9
					if not smashed then
						smashed = true
						goal:Smash(mine, restZone)
						dust(landTop + dir * backAlong - Vector3.new(0, 1, 0), 1)
						if mine then
							sound(S.Bounce, 1, 0.75)
							-- Shoved along the shot as the net is launched back
							shake(1.4 + 0.35 * restZone, 0.45 + 0.1 * restZone, dir)
							flashScreen(goalColor, 0.25 + 0.06 * restZone, 0.4)
							-- Punch in on the impact, then let the shot breathe back out
							camera.FieldOfView = 34 - restZone
							fovTarget = 54
						end
					end
					-- Carried back with the netting as it flies out, then back in
					along += goal:Pocket()
				end
				pos = landTop + dir * along + Vector3.new(0, lift, 0)
				-- Over the line: GOAL!
				if not scored and along >= goal.lineAlong then
					scored = true
					goal:Score(mine, restZone)
					if mine then
						GoalFx.Banner(goalColor, restZone)
						distanceLabel.Visible = false
						sound(S.Cheer, 0.9 + 0.03 * restZone)
						sound(S.Boom, 0.6)
						if restZone >= 4 then
							sound(S.Fanfare, 0.5)
						end
						shake(1.3 + 0.2 * restZone, 0.45)
						flashScreen(Color3.new(1, 1, 1), 0.45, 0.3)
						say(nil)
						-- Cut to a shot from the pitch side, inside the near post (any wider and the post
						-- fills the screen), looking in through the mouth at an angle to where the
						-- ball slams into the back netting, so the netting flying back reads
						local side = if math.abs((goal.linePos + goal.across * 10).X) < math.abs(goal.linePos.X)
							then 1
							else -1
						local hit = goal:MouthPoint(2.5) + goal.dir * (GoalFx.Depth * 0.6)
						local eye = goal.linePos
							+ goal.across * side * (GoalFx.Width * 0.4)
							- goal.dir * 11
							+ Vector3.new(0, 4.5, 0)
						-- Aimed above the hit, so it happens below the GOAL! banner
						local over = hit + Vector3.new(0, 3, 0)
						camSnap(CFrame.lookAt(eye, over), 50)
						camSpeed = 1.2
						camTarget = CFrame.lookAt(eye - goal.dir * 2 + Vector3.new(0, 1.5, 0), over)
					end
				end
				-- Rolled over a zone line: that's a better zone, so celebrate it
				local nowZone = Config.ZoneForDistance(math.max(0, pos.Z))
				if nowZone > shownZone then
					shownZone = nowZone
					local color = Config.Rarities[math.min(nowZone, #Config.Rarities)].color
					burst(pos - Vector3.new(0, 1, 0), color, nowZone >= 5)
					if mine then
						sound(S.Bounce, 0.9, 1.4)
						-- No "Rolled into Zone" text: it landed on the GOAL mark at the top of the
						-- screen, and the burst, the sound and the reveal card already say it
						celebrateStadium(nowZone)
					end
				end
				if r >= 1 then
					pos = restPos + dir * goal:Pocket()
					-- Wait for the silhouette to arrive and be revealed, then the server ball takes over
					local waited = bt - rollTime
					if (waited > 1.5 and not Mystery.HiddenNear(restPos, 6)) or waited > 14 + Config.GoatEntrance then
						conn:Disconnect()
						ball:Destroy()
						-- Long enough for the knee slide and celebration, then it sinks away
						goal:Remove(Config.RevealSlide + 5)
						if mine and followBall == ball then
							followBall = nil
						end
						return
					end
				end
			end
			spin += dt * spinRate
			ball.CFrame = CFrame.new(pos) * CFrame.fromAxisAngle(spinAxis, spin)

			if mine then
				distanceLabel.Text = string.format("%d studs", math.max(0, pos.Z - start.Z))
				distanceLabel.TextColor3 = Config.ZoneColor(Config.ZoneForDistance(math.max(0, pos.Z)))
				-- Behind the net, watching it fall out of the sky toward the goal. The chase
				-- camera stays on the ball for most of the flight and only cuts over for the
				-- last stretch of the drop, once the ball is low and near enough to read clearly
				-- in the new shot (which aims between the ball and the goal, so both are in it).
				local eye = goal.linePos + goal.dir * (GoalFx.Depth + 7) + Vector3.new(0, GoalFx.Height * 0.55, 0)
				local left = flight - t
				local near = (pos - eye).Magnitude < 70 + height * 0.6
				if t < flight and not cutToLanding and (left > math.max(0.5, flight * 0.16) or not near) then
					-- Tight chase just behind and above the ball so it reads clearly (a big, spinning
					-- ball with its trail, not a dot). A far kick moves thousands of studs a second,
					-- so an eased follow alone trails far behind: the camera is carried along with the
					-- ball each frame, and the easing only smooths the framing (and the cut from the
					-- kicker at the start).
					local a = t / flight
					local ease = a * a * (3 - 2 * a)
					local back = 13 + 5 * ease
					local up = 3 + math.min(5, height * 0.02)
					local lead = start:Lerp(landTop, math.min(1, a + 0.04)) - start:Lerp(landTop, a)
					if chasePrev and camMode ~= "default" then
						camera.CFrame += pos - chasePrev
					end
					chasePrev = pos
					-- Settles in behind the ball in the first fifth of the flight, however short
					camSpeed = 3 + 5 * math.min(1, t / (flight * 0.2))
					-- Looks a short way along the flight path, so the ball sits just below the middle
					local ahead = if lead.Magnitude > 0.01 then lead.Unit * 22 else dir * 22
					camTarget = CFrame.lookAt(pos + Vector3.new(2.5, up, -back), pos + ahead)
				elseif t < flight then
					local aim = pos:Lerp(goal.linePos + Vector3.new(0, 2, 0), 0.3)
					if not cutToLanding then
						cutToLanding = true
						speedUntil = 0
						camSnap(CFrame.lookAt(eye, aim), 60)
						camSpeed = 14
					end
					camTarget = CFrame.lookAt(eye, aim)
				elseif t < flight + rollTime and not scored then
					-- Chase the bounce and roll, easing down behind the ball. After a far kick the
					-- ball rolls thousands of studs in a couple of seconds, so (as in the flight) the
					-- camera is carried along with it and the easing only moves it into place.
					if not cutToLanding and chasePrev and camMode ~= "default" then
						camera.CFrame += pos - chasePrev
					end
					chasePrev = pos
					camTarget = CFrame.lookAt(pos + Vector3.new(4, 12, -34), pos)
				end
			end
		end)

		if mine then
			scheduleEnd(flight + rollTime + 3.6)
		end
	end
)

------------------------------------------------------------------------
-- Reveal popup
------------------------------------------------------------------------

local function confetti(colors)
	for _ = 1, 50 do
		local c = new("Frame", {
			Size = UDim2.fromOffset(math.random(8, 16), math.random(12, 22)),
			Position = UDim2.fromScale(math.random(), -0.05),
			BackgroundColor3 = colors[math.random(1, #colors)],
			BorderSizePixel = 0,
			Rotation = math.random(0, 360),
			ZIndex = 40,
			Parent = gui,
		})
		local dur = 1.6 + math.random() * 1.4
		TweenService:Create(c, TweenInfo.new(dur, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			Position = UDim2.fromScale(c.Position.X.Scale + (math.random() - 0.5) * 0.2, 1.05),
			Rotation = c.Rotation + math.random(-540, 540),
		}):Play()
		task.delay(dur, function()
			c:Destroy()
		end)
	end
end

local CELEB_NAMES = {
	siuu = "SIUUU!",
	kneeslide = "Knee slide!",
	backflip = "Backflip!",
	airplane = "Airplane!",
	juggle = "Keepy-uppies!",
	skypoint = "Points to the sky!",
	rainbow = "Rainbow flick!",
	bicycle = "Bicycle kick!",
	skyhigh = "Sky-high volley!",
	dive = "Superman dive!",
	robot = "The Robot!",
	cartwheel = "Cartwheels!",
}
local RAINBOW = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 80, 80)),
	ColorSequenceKeypoint.new(0.25, Color3.fromRGB(255, 220, 60)),
	ColorSequenceKeypoint.new(0.5, Color3.fromRGB(80, 255, 120)),
	ColorSequenceKeypoint.new(0.75, Color3.fromRGB(80, 160, 255)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(220, 80, 255)),
})

local revealQueue = {}
local revealing = false

-- First time reaching a zone: a big banner for the new stadium
local bestZoneSeen = 1
celebrateStadium = function(zone: number): boolean
	if not data then
		return false
	end
	bestZoneSeen = math.max(bestZoneSeen, data.bestZone or 1)
	if zone <= bestZoneSeen then
		return false
	end
	bestZoneSeen = zone
	local color = Config.ZoneColor(zone)
	flashScreen(color, 0.55, 0.9)
	confetti({ color, Color3.new(1, 1, 1), Color3.fromRGB(255, 220, 80) })
	shake(1.4, 0.5)
	sound(S.Fanfare, 0.7)
	sound(S.Cheer, 0.7, 1, 4)
	-- A fast kick can reach two new stadiums in a row: the newest banner replaces the last
	local old = gui:FindFirstChild("StadiumBanner")
	if old then
		old:Destroy()
	end
	local banner = new("Frame", {
		Name = "StadiumBanner",
		Size = UDim2.fromOffset(620, 150),
		-- (at the bottom: GOAL! and then the odds are up top)
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 0.93),
		BackgroundColor3 = Color3.fromRGB(20, 22, 30),
		BackgroundTransparency = 0.15,
		ZIndex = 45,
		Parent = gui,
	}, { corner(20), new("UIStroke", { Thickness = 5, Color = color }) })
	local bscale = new("UIScale", { Scale = 0, Parent = banner })
	text({
		Text = "NEW STADIUM UNLOCKED!",
		Size = UDim2.new(1, -30, 0, 46),
		Position = UDim2.fromOffset(15, 12),
		TextColor3 = Color3.fromRGB(255, 220, 80),
		ZIndex = 46,
		Parent = banner,
	})
	text({
		Text = string.format("Zone %d  -  %s", zone, Config.Zones[zone].name),
		Size = UDim2.new(1, -30, 0, 60),
		Position = UDim2.fromOffset(15, 60),
		TextColor3 = color,
		ZIndex = 46,
		Parent = banner,
	})
	TweenService:Create(bscale, TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
		:Play()
	task.delay(3, function()
		local tw = TweenService:Create(bscale, TweenInfo.new(0.3), { Scale = 0 })
		tw:Play()
		tw.Completed:Wait()
		banner:Destroy()
	end)
	return true
end

-- Coins fly from the reveal card into your cash counter, ticking up in pitch
local function coinFountain(fromCenter: Vector2, count: number, color: Color3)
	local target = moneyLabel.AbsolutePosition + moneyLabel.AbsoluteSize / 2
	for i = 1, count do
		task.delay(0.05 * i, function()
			local coin = new("Frame", {
				Size = UDim2.fromOffset(26, 26),
				Position = UDim2.fromOffset(fromCenter.X - 13, fromCenter.Y - 13),
				BackgroundColor3 = Color3.fromRGB(255, 205, 50),
				ZIndex = 44,
				Parent = gui,
			}, { corner(13), new("UIStroke", { Thickness = 2, Color = color }) })
			text({
				Text = "$",
				Size = UDim2.fromScale(1, 1),
				TextColor3 = Color3.fromRGB(120, 80, 0),
				ZIndex = 45,
				Parent = coin,
			})
			-- Pop outward first, then swoop into the counter
			local out = fromCenter + Vector2.new(math.random(-160, 160), math.random(-120, 60))
			local up = TweenService:Create(
				coin,
				TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
				{ Position = UDim2.fromOffset(out.X - 13, out.Y - 13) }
			)
			up:Play()
			up.Completed:Wait()
			local fly = TweenService:Create(
				coin,
				TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
				{ Position = UDim2.fromOffset(target.X - 13, target.Y - 13), Size = UDim2.fromOffset(16, 16) }
			)
			fly:Play()
			fly.Completed:Wait()
			coin:Destroy()
			sound(S.Chime, 0.18, 1 + i * 0.04)
			moneyScale.Scale = 1.1
			TweenService:Create(moneyScale, TweenInfo.new(0.18), { Scale = 1 }):Play()
		end)
	end
	task.delay(0.05 * count + 0.75, function()
		sound(S.Cash, 0.5)
	end)
end

local function showReveal(result)
	local e = Roster.ById[result.id]
	local rarity = Config.Rarities[e.rarity]
	local league = Roster.LeagueById[e.league]
	local income = Roster.Income(result.id, result.golden)

	-- Below the HUD strip (cash, zone bar and info line end at y 124, plus room for the
	-- NEW! tag) and above the bottom letterbox bar, shrunk to fit small screens (540 wide
	-- counts the NEW! tag sticking out of the right edge)
	local vp = camera.ViewportSize
	local top = math.max(vp.Y * 0.2, 150)
	local fit = math.max(0.4, math.min(Ui.fitScale(Vector2.new(540, 230)), (vp.Y * 0.89 - 8 - top) / 230))
	local card = new("Frame", {
		Size = UDim2.fromOffset(480, 230),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0, top + 115 * fit),
		BackgroundColor3 = Color3.fromRGB(20, 22, 35),
		BackgroundTransparency = 0.1,
		ZIndex = 30,
		Parent = gui,
	}, { corner(20), new("UIStroke", { Thickness = 5, Color = rarity.color }) })
	local scale = new("UIScale", { Scale = 0, Parent = card })
	card.Rotation = -14
	-- Shine that sweeps across the card
	local clip = new("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		ZIndex = 33,
		Parent = card,
	}, { corner(20) })
	local shine = new("Frame", {
		Size = UDim2.new(0, 90, 1.6, 0),
		Position = UDim2.new(0, -160, -0.3, 0),
		Rotation = 20,
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.55,
		BorderSizePixel = 0,
		ZIndex = 33,
		Parent = clip,
	}, {
		new("UIGradient", {
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(0.5, 0),
				NumberSequenceKeypoint.new(1, 1),
			}),
		}),
	})
	local cardStroke = card:FindFirstChildOfClass("UIStroke")

	local ovrCard = Ui.ovrCard(Roster.Ovr(result.id, result.golden), rarity, UDim2.fromOffset(78, 64), card)
	ovrCard.Position = UDim2.fromOffset(14, 14)
	local badge = Ui.leagueBadge(league, UDim2.fromOffset(40, 38), card)
	badge.Position = UDim2.fromOffset(10, 88)
	local crest = Badge.Club(Roster.Clubs[e.club], UDim2.fromOffset(40, 46), card, 31)
	crest.Position = UDim2.fromOffset(56, 84)
	text({
		Text = Roster.Clubs[e.club].name,
		Size = UDim2.fromOffset(104, 18),
		Position = UDim2.fromOffset(2, 136),
		TextColor3 = Color3.fromRGB(200, 200, 220),
		Parent = card,
	})

	local rarityText = text({
		Text = (if result.golden then "GOLDEN " else "") .. string.upper(rarity.name) .. "!",
		Size = UDim2.new(1, -124, 0, 62),
		Position = UDim2.fromOffset(110, 8),
		TextColor3 = if result.golden then Color3.fromRGB(255, 210, 60) else rarity.color,
		Parent = card,
	})
	local slam = new("UIScale", { Scale = 2.6, Parent = rarityText })
	rarityText.TextTransparency = 1
	if rarity.name == "GOAT" or rarity.name == "Icon" then
		rarityText.TextColor3 = Color3.new(1, 1, 1)
		local g = new("UIGradient", {
			Color = if rarity.name == "GOAT"
				then RAINBOW
				else ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(255, 200, 60)),
			Parent = rarityText,
		})
		CollectionService:AddTag(g, "RainbowGradient")
	end
	text({ Text = e.name, Size = UDim2.new(1, -124, 0, 48), Position = UDim2.fromOffset(110, 72), Parent = card })
	text({
		Text = Config.FormatRate(income) .. "  |  Zone " .. result.zone .. " (" .. result.distance .. " studs)",
		Size = UDim2.new(1, -124, 0, 26),
		Position = UDim2.fromOffset(110, 124),
		TextColor3 = Color3.fromRGB(140, 255, 140),
		Parent = card,
	})
	text({
		Text = CELEB_NAMES[result.celebration] or "",
		Size = UDim2.new(1, -124, 0, 22),
		Position = UDim2.fromOffset(110, 154),
		TextColor3 = Color3.fromRGB(255, 230, 150),
		Parent = card,
	})
	text({
		Text = Config.FormatOdds(result.odds or Roster.Odds(result.id, result.golden)),
		Size = UDim2.fromOffset(110, 26),
		Position = UDim2.fromOffset(0, 160),
		TextColor3 = rarity.color,
		Parent = card,
	})
	local foot = ""
	if result.autoSold then
		foot = "Squad full! Auto-sold for " .. Config.FormatMoney(result.autoSold)
	elseif result.replaced then
		foot = "Replaced "
			.. result.replaced
			.. (if result.replacedFor then " (sold for " .. Config.FormatMoney(result.replacedFor) .. ")" else "")
	end
	if foot ~= "" then
		text({
			Text = foot,
			Size = UDim2.new(1, -20, 0, 24),
			Position = UDim2.fromOffset(10, 196),
			TextColor3 = Color3.fromRGB(255, 200, 120),
			Parent = card,
		})
	end
	if result.isNew then
		local nb = new("Frame", {
			Size = UDim2.fromOffset(90, 40),
			Position = UDim2.new(1, -60, 0, -20),
			Rotation = 12,
			BackgroundColor3 = Color3.fromRGB(255, 60, 60),
			Parent = card,
		}, { corner(10), stroke(3) })
		text({ Text = "NEW!", Size = UDim2.fromScale(0.9, 0.8), Position = UDim2.fromScale(0.05, 0.1), Parent = nb })
	end

	-- The side menu and quest tracker hide while the card covers them (narrow screens)
	local covered = {}
	for _, f in { sideHolder, questPanelRef } do
		local p, sz = f and f.AbsolutePosition, f and f.AbsoluteSize
		if
			p
			and f.Visible
			and p.X < vp.X / 2 + 240 * fit + 30
			and p.X + sz.X > vp.X / 2 - 240 * fit
			and p.Y < top + 230 * fit
			and p.Y + sz.Y > top - 20 * fit
		then
			f.Visible = false
			table.insert(covered, f)
		end
	end

	TweenService:Create(scale, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = fit })
		:Play()
	TweenService:Create(card, TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Rotation = 0 })
		:Play()
	-- Rarity word slams down onto the card
	task.delay(0.3, function()
		TweenService:Create(slam, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 1 })
			:Play()
		TweenService:Create(rarityText, TweenInfo.new(0.15), { TextTransparency = 0 }):Play()
		task.wait(0.22)
		shake(0.25 + e.rarity * 0.1, 0.15)
		sound(S.Bounce, 0.5, 0.7)
	end)
	-- OVR counts up from 0
	local ovrLabel = ovrCard:FindFirstChild("Ovr")
	if ovrLabel then
		local target = Roster.Ovr(result.id, result.golden)
		task.spawn(function()
			local t0 = os.clock()
			while card.Parent do
				local a = math.clamp((os.clock() - t0) / 0.7, 0, 1)
				ovrLabel.Text = tostring(math.floor(target * (1 - (1 - a) ^ 3) + 0.5))
				if a >= 1 then
					break
				end
				RunService.RenderStepped:Wait()
			end
		end)
	end
	-- Shine sweep (twice for the rare stuff)
	task.spawn(function()
		for _ = 1, (if e.rarity >= 4 or result.golden then 2 else 1) do
			task.wait(0.45)
			shine.Position = UDim2.new(0, -160, -0.3, 0)
			TweenService:Create(shine, TweenInfo.new(0.55, Enum.EasingStyle.Quad), {
				Position = UDim2.new(1, 60, -0.3, 0),
			}):Play()
		end
	end)
	-- Pulsing border glow for Epic and up
	if cardStroke and e.rarity >= 4 then
		task.spawn(function()
			while card.Parent do
				cardStroke.Thickness = 5 + math.abs(math.sin(os.clock() * 5)) * 4
				RunService.RenderStepped:Wait()
			end
		end)
	end

	if e.rarity >= 3 or result.golden or result.isNew then
		confetti({ rarity.color, Color3.new(1, 1, 1), Color3.fromRGB(255, 220, 60) })
	end
	task.delay(0.55, function()
		if card.Parent then
			coinFountain(
				card.AbsolutePosition + card.AbsoluteSize / 2,
				math.min(24, 3 + e.rarity * 2 + (if result.golden then 4 else 0)),
				rarity.color
			)
		end
	end)

	local hold = if e.rarity >= 6 then 3.2 elseif e.rarity >= 4 then 2.6 else 1.8
	task.wait(hold)
	local out =
		TweenService:Create(scale, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.In), { Scale = 0 })
	out:Play()
	out.Completed:Wait()
	card:Destroy()
	for _, f in covered do
		f.Visible = not hudHidden
	end
end

------------------------------------------------------------------------
-- Mystery reveal: zoom in on a black silhouette while the odds climb
------------------------------------------------------------------------

local TIER_NAMES = {}
for i, r in Config.Rarities do
	TIER_NAMES[i] = string.upper(r.name)
end

local mysteryFrame = new("Frame", {
	Size = UDim2.fromOffset(460, 150),
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.fromScale(0.5, 0.12),
	BackgroundColor3 = Color3.fromRGB(10, 10, 16),
	BackgroundTransparency = 0.25,
	Visible = false,
	ZIndex = 35,
	Parent = gui,
}, { corner(18) })
local mysteryStroke = new("UIStroke", { Thickness = 4, Color = Color3.new(1, 1, 1), Parent = mysteryFrame })
local mysteryScale = new("UIScale", { Parent = mysteryFrame })
local mysteryTitle = text({
	Text = "WHO IS IT?",
	Size = UDim2.new(1, -20, 0, 34),
	Position = UDim2.fromOffset(10, 8),
	TextColor3 = Color3.fromRGB(220, 220, 235),
	ZIndex = 36,
	Parent = mysteryFrame,
})
local mysteryOdds = text({
	Text = "1 in 2",
	Size = UDim2.new(1, -20, 0, 64),
	Position = UDim2.fromOffset(10, 42),
	ZIndex = 36,
	Parent = mysteryFrame,
})
mysteryOdds.Font = Enum.Font.GothamBlack
local mysteryTier = text({
	Text = "",
	Size = UDim2.new(1, -20, 0, 32),
	Position = UDim2.fromOffset(10, 108),
	ZIndex = 36,
	Parent = mysteryFrame,
})

local function revealSounds(rarityIndex, golden)
	if rarityIndex <= 1 and not golden then
		sound(S.Click, 0.7, 0.8)
		return
	end
	sound(S.Boom, 0.45 + rarityIndex * 0.05)
	if rarityIndex == 2 then
		sound(S.Chime, 0.5, 1.2)
	elseif rarityIndex == 3 then
		sound(S.Sparkle, 0.6, 1, 2.5)
		sound(S.Sting, 0.4, 1.1)
		sound(S.Cheer, 0.25, 1, 2.5)
	elseif rarityIndex == 4 then
		sound(S.Sparkle, 0.7, 1, 2.5)
		sound(S.Cheer, 0.35, 1, 3)
	elseif rarityIndex <= 6 then
		sound(S.Shimmer, 0.7)
		sound(S.Sting, 0.6)
		sound(S.Cheer, 0.5, 1, 4.5)
	else
		sound(S.Shimmer, 0.8)
		sound(S.Fanfare, 0.7, 1, 6)
		sound(S.Cheer, 0.7, 1, 7)
	end
end

-- Runs while the silhouette is up. Returns when it's time to reveal.
local function playMystery(result)
	local e = Roster.ById[result.id]
	local model = result.model
	local hold = result.hold or 1.5
	local final = math.max(2, result.odds or Roster.Odds(result.id, result.golden))
	local GoalFx = require(script.Parent:WaitForChild("GoalFx"))
	-- The rig can arrive a moment after the Caught event (it streams in), so give it a
	-- moment, and let the net finish flying back before cutting away. The time spent here
	-- comes off the hold, so the reveal still lands on time.
	local called = os.clock()
	if kicking and model then
		while not model.PrimaryPart and os.clock() - called < 1 do
			task.wait()
		end
	end
	local netGoal = if kicking and model and model.PrimaryPart then GoalFx.Near(model.PrimaryPart.Position, 40) else nil
	local lead = if netGoal then netGoal:Linger() else 0
	if lead > 0 then
		task.wait(lead)
	end
	hold = math.max(1, hold - (os.clock() - called))
	local t0 = os.clock()

	-- Cutscene while the odds climb, all from the pitch side looking in through the goal
	-- mouth, so the black silhouette stands out against the lit netting behind it: a wide
	-- crane down onto them, a low hero angle, then a tilted push in on the head. They are
	-- framed between the odds panel at the top and the bottom bar.
	if kicking and model and model.PrimaryPart then
		local root = model.PrimaryPart
		local ext = model:GetExtentsSize()
		local mid = root.Position
		local goal = GoalFx.Near(mid, 40)
		-- Out of the goal (or the way they face if there's none)
		local look = if goal then -goal.dir else root.CFrame.LookVector * Vector3.new(1, 0, 1)
		look = if look.Magnitude > 0.01 then look.Unit else Vector3.new(0, 0, -1)
		local side = look:Cross(Vector3.yAxis)
		local feet = mid - Vector3.new(0, ext.Y * 0.4, 0)
		local head = mid + Vector3.new(0, ext.Y * 0.28, 0)
		local far = ext.Y * 1.5 + 5
		setCinematic(true)
		setDim(true)
		say(nil)
		distanceLabel.Visible = false
		GoalFx.ClearBanners()
		local function shot(from: CFrame, to: CFrame, fov: number, speed: number)
			if kicking then
				camSnap(from, fov)
				camTarget = to
				camSpeed = speed
				flashScreen(Color3.new(0, 0, 0), 0.8, 0.25)
			end
		end
		local up = Vector3.new(0, ext.Y, 0)
		-- Their middle: the bottom bar and buttons cover more of the screen than the odds
		-- panel does, so centred they sit clear of both
		local aim = feet + up * 0.45
		shot(
			CFrame.lookAt(mid + look * far * 1.9 + side * far * 0.7 + up * 0.9, aim),
			CFrame.lookAt(mid + look * far * 1.4 + side * far * 0.2 + up * 0.45, aim),
			50,
			0.9
		)
		task.delay(hold * 0.34, function()
			-- Low and in front, looking up at them with the goal towering behind
			local eye = feet + look * far * 1.35 - side * far * 0.45 + up * 0.15
			local into = feet + look * far * 1.15 - side * far * 0.25 + up * 0.2
			shot(CFrame.lookAt(eye, aim), CFrame.lookAt(into, aim), 48, 1.2)
		end)
		task.delay(hold * 0.66, function()
			-- Tilted push in on the head (kept below the odds panel)
			local tilt = CFrame.Angles(0, 0, math.rad(6))
			local eye = head + look * far * 1.15 + side * far * 0.15 - up * 0.05
			local into = head + look * far * 0.9 + side * far * 0.06
			shot(CFrame.lookAt(eye, head - up * 0.08) * tilt, CFrame.lookAt(into, head - up * 0.08) * tilt, 40, 1.4)
			if kicking then
				fovTarget = 28
			end
		end)
		-- A heartbeat that speeds up toward the reveal
		task.spawn(function()
			while kicking and os.clock() - t0 < hold - 0.3 do
				local x = (os.clock() - t0) / hold
				sound(S.Bounce, 0.35 + x * 0.5, 0.45, 0.5)
				task.wait(0.75 - x * 0.5)
			end
		end)
	end

	local fx = if model then RevealFx.Mystery(model) else nil
	local fit = Ui.fitScale(Vector2.new(460, 150))
	mysteryFrame.Visible = true
	mysteryScale.Scale = 0.4 * fit
	TweenService:Create(mysteryScale, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Scale = fit }):Play()
	mysteryTitle.Text = "WHO IS IT?"
	local drum = if hold >= 1.8 then sound(S.DrumRoll, 0.5, 1, hold + 0.2) else nil

	local lastTier = 0
	local logMin, logMax = math.log(2), math.log(final)
	local rollTime = math.max(0.6, hold - 0.25)
	while true do
		local t = os.clock() - t0
		local x = math.clamp(t / rollTime, 0, 1)
		-- Slow start, faster finish: "it keeps getting rarer..."
		local eased = x * x * (3 - 2 * x)
		local v = math.exp(logMin + (logMax - logMin) * eased)
		mysteryOdds.Text = Config.FormatOdds(v)
		local tier = math.clamp(1 + math.floor(x * e.rarity), 1, e.rarity)
		if tier ~= lastTier then
			lastTier = tier
			local c = Config.Rarities[tier].color
			mysteryTier.Text = TIER_NAMES[tier] .. "?"
			mysteryTier.TextColor3 = c
			mysteryOdds.TextColor3 = c
			mysteryStroke.Color = c
			if model then
				Mystery.SetOutline(model, c)
			end
			if fx then
				fx:Tier(tier, c)
			end
			if tier > 1 then
				sound(S.Chime, 0.4, 0.8 + tier * 0.12)
				shake(0.15 + tier * 0.08, 0.15)
				mysteryScale.Scale = 1.12 * fit
				TweenService:Create(mysteryScale, TweenInfo.new(0.2, Enum.EasingStyle.Back), { Scale = fit }):Play()
			end
		end
		if t >= hold then
			break
		end
		RunService.RenderStepped:Wait()
	end
	if drum then
		drum:Stop()
	end
	mysteryOdds.Text = Config.FormatOdds(final)
	-- (a GOAT's entrance is what says who it is)
	mysteryTitle.Text = if result.entrance then "..." else (if result.golden then "GOLDEN " else "") .. e.name
	-- The name holds for a beat as the hatch cracks, then the panel shrinks away; the
	-- Caught handler waits for it to be gone before the result card comes in
	task.delay(0.5, function()
		local tw = TweenService:Create(mysteryScale, TweenInfo.new(0.2), { Scale = 0 })
		tw:Play()
		tw.Completed:Wait()
		mysteryFrame.Visible = false
	end)
end

local function revealMoment(result)
	local e = Roster.ById[result.id]
	local rarity = Config.Rarities[e.rarity]
	local model = result.model
	local Celebrate = require(script.Parent:WaitForChild("Celebrate"))
	-- Legendary and up get a cutscene: the HUD stays away until its camera cuts are done
	local entrance = kicking and model ~= nil and result.entrance ~= nil
	local cut = if kicking and model and not entrance then Celebrate.CutsceneLength(e.rarity) else 0
	if entrance then
		RevealFx.Cancel()
		setDim(false)
		say(nil)
		-- The ball you kicked: they bring their own
		if followBall then
			followBall.LocalTransparencyModifier = 1
			for _, d in followBall:GetDescendants() do
				if d:IsA("ParticleEmitter") or d:IsA("Trail") or d:IsA("Light") or d:IsA("Beam") then
					d.Enabled = false
				elseif d:IsA("Decal") then
					d.Transparency = 1
				end
			end
		end
		require(script.Parent:WaitForChild("GoatEntrance")).Play(result, {
			cam = function(cf: CFrame, fov: number)
				camMode = "scripted"
				camera.CameraType = Enum.CameraType.Scriptable
				camera.CFrame = cf
				camTarget = cf
				camera.FieldOfView = fov
				fovTarget = fov
			end,
			shake = shake,
			flash = flashScreen,
			active = function()
				return kicking
			end,
		})
	end
	if model then
		if entrance then
			Mystery.Show(model)
		else
			Mystery.Reveal(model)
		end
		RevealFx.Explode(model, e.rarity, result.golden == true, entrance)
	end
	revealSounds(e.rarity, result.golden)
	-- Lights back up, HUD back for the card and the coins; the bars stay until the kick ends.
	-- The odds panel sits where the stats bar is, so the HUD waits for it to go first (and
	-- for a Legendary cutscene, until its camera cuts are over).
	setDim(false)
	say(nil)
	if kicking then
		task.spawn(function()
			local waited = os.clock()
			while mysteryFrame.Visible and os.clock() - waited < 2 do
				task.wait()
			end
			task.wait(math.max(0, cut - (os.clock() - waited)))
			if kicking then
				setHud(true)
				-- The big 3D rarity title lands where the quest tracker is; it comes back
				-- when the kick ends
				if questPanelRef then
					questPanelRef.Visible = false
				end
			end
		end)
	end
	-- Zoom punch: snap in, then breathe back out
	fovTarget = 30
	task.delay(0.14, function()
		fovTarget = 62
	end)
	-- (capped for Legendary and up: their cutscene flashes on every cut as well)
	flashScreen(
		if e.rarity >= 4 then rarity.color else Color3.new(1, 1, 1),
		math.min(0.35 + e.rarity * 0.07, 0.6),
		math.min(0.5 + e.rarity * 0.08, 0.7)
	)
	shake(0.4 + e.rarity * 0.32, 0.3 + e.rarity * 0.07)
	if model and model.PrimaryPart then
		local pos = model.PrimaryPart.Position * Vector3.new(1, 0, 1)
		burst(pos, rarity.color, e.rarity >= 4)
		if e.rarity >= 4 and not entrance then
			lightBeam(pos, rarity.color)
		end
	end
	-- The celebration scales with rarity (Celebrate.luau): Commons go straight into the
	-- orbit, Rare/Epic get hit-stop and camera cuts, Legendary and up a full cutscene
	if entrance then
		if kicking and model.PrimaryPart then
			-- Straight into the orbit, from the front
			local at = model.PrimaryPart.Position
			local look = model.PrimaryPart.CFrame.LookVector
			camSnap(CFrame.lookAt(at + look * 24 + Vector3.new(0, 3, 0), at + Vector3.new(0, 3, 0)), 62)
			-- (the orbit runs off the clock: turn it so it starts at their face)
			model:SetAttribute("KfpOrbitTurn", math.atan2(look.Z, look.X) - (os.clock() % 100) * 0.6 - 0.3)
			model:SetAttribute("KfpOrbitFrom", at)
			holdModel = model
			camSpeed = 3
			scheduleEnd(5.5)
		end
	elseif kicking and model then
		local extra = Celebrate.Play(model, e.rarity, result.golden == true, {
			snap = camSnap,
			glide = function(cf: CFrame, speed: number, fov: number?)
				camMode = "scripted"
				camTarget = cf
				camSpeed = speed
				if fov then
					fovTarget = fov
				end
			end,
			orbit = function()
				if model.PrimaryPart then
					model:SetAttribute("KfpOrbitFrom", model.PrimaryPart.Position)
				end
				holdModel = model
				camSpeed = 3
			end,
			active = function()
				return kicking
			end,
			shake = shake,
			flash = flashScreen,
		})
		if extra > 0 then
			-- Keep the kick open for the whole cutscene (the card and coins show over it)
			scheduleEnd(extra)
		end
	end
end

Remotes.Caught.OnClientEvent:Connect(function(result)
	if kicking then
		scheduleEnd((result.hold or 1.5) + (result.entrance or 0) + Config.RevealSlide + 3.2)
	end
	table.insert(revealQueue, result)
	if revealing then
		return
	end
	revealing = true
	while #revealQueue > 0 do
		local r = table.remove(revealQueue, 1)
		playMystery(r)
		local cut = if kicking
				and r.model
				and not r.entrance
			then require(script.Parent:WaitForChild("Celebrate")).CutsceneLength(Roster.ById[r.id].rarity)
			else 0
		revealMoment(r)
		local waited = os.clock()
		while mysteryFrame.Visible and os.clock() - waited < 2 do
			task.wait()
		end
		-- A Legendary cutscene gets the screen to itself; the card comes in after it
		task.wait(math.max(0, cut - (os.clock() - waited)))
		showReveal(r)
		RevealFx.Finish()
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
		local mult = player:GetAttribute("IncomeMult") or Config.IncomeMultiplier(data and data.rebirths)
		if folder then
			for _, m in folder:GetChildren() do
				if
					m:GetAttribute("Owner") == player.UserId
					and (m:GetAttribute("OnPad") or m:GetAttribute("OnPitch"))
					and m.PrimaryPart
				then
					local income = Roster.Income(m:GetAttribute("FootballerId"), m:GetAttribute("Golden")) * 2 * mult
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
-- Upgrades panel (with rebirth)
------------------------------------------------------------------------

local upPanel = Ui.panel("Upgrades", Color3.fromRGB(255, 160, 30), Vector2.new(660, 620))
local upRows = {}
-- Club Level readout in the panel header (kept on the panel table: no spare top-level locals)
upPanel.club = text({
	Text = "",
	Size = UDim2.fromOffset(260, 30),
	Position = UDim2.new(1, -330, 0, 17),
	TextXAlignment = Enum.TextXAlignment.Right,
	TextColor3 = Color3.fromRGB(255, 220, 120),
	Parent = upPanel.header,
})
local upOrder = table.clone(Config.UpgradeOrder)
table.insert(upOrder, "Rebirth")
local upScroll = new("ScrollingFrame", {
	Size = UDim2.new(1, -20, 1, -86),
	Position = UDim2.fromOffset(10, 76),
	BackgroundTransparency = 1,
	ScrollBarThickness = 8,
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	CanvasSize = UDim2.new(),
	ZIndex = 21,
	Parent = upPanel.frame,
}, {
	new("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }),
	new("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 14), PaddingTop = UDim.new(0, 2) }),
})
for i, name in upOrder do
	local u = Config.Upgrades[name]
	local row = new("Frame", {
		Size = UDim2.new(1, 0, 0, 118),
		LayoutOrder = i,
		BackgroundColor3 = if name == "Rebirth" then Color3.fromRGB(75, 55, 30) else Color3.fromRGB(45, 50, 75),
		ZIndex = 21,
		Parent = upScroll,
	}, { corner(14), stroke(2) })
	text({
		Text = if u then u.display else "REBIRTH",
		Size = UDim2.fromOffset(330, 38),
		Position = UDim2.fromOffset(16, 8),
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = row,
	})
	local level = text({
		Text = "",
		Size = UDim2.fromOffset(380, 26),
		Position = UDim2.fromOffset(16, 48),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = Color3.fromRGB(255, 220, 120),
		Parent = row,
	})
	local effect = text({
		Text = "",
		Size = UDim2.fromOffset(380, 24),
		Position = UDim2.fromOffset(16, 80),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = Color3.fromRGB(190, 220, 255),
		Parent = row,
	})
	local buy = button(
		{ Size = UDim2.fromOffset(180, 74), Position = UDim2.new(1, -196, 0.5, -37), Parent = row },
		"",
		Color3.fromRGB(60, 200, 80)
	)
	buy.Activated:Connect(function()
		local ok, res
		if name == "Rebirth" then
			ok, res = Remotes.Rebirth:InvokeServer()
		else
			ok, res = Remotes.BuyUpgrade:InvokeServer(name)
		end
		if ok then
			data = res
			sound(S.Click, 0.8, 1.5)
			if name == "Rebirth" then
				flashScreen(Color3.fromRGB(255, 220, 80), 0.9, 1.2)
				confetti({ Color3.fromRGB(255, 220, 80), Color3.new(1, 1, 1) })
				local title, titleColor = Config.RebirthTitle(data.rebirths)
				toast(
					string.format(
						"REBIRTH! You're now a %s  -  income x%.1f",
						title,
						Config.IncomeMultiplier(data.rebirths)
					),
					titleColor
				)
			else
				toast(
					string.format(
						"%s upgraded!  Club Lv %d: income x%.2f",
						u.display,
						Config.ClubLevel(data),
						Config.ClubIncomeMultiplier(data)
					),
					Color3.fromRGB(120, 255, 140)
				)
			end
			refreshUpgrades()
			refreshHud()
		else
			sound(S.Oof, 0.3)
			toast(res or "Can't buy", Color3.fromRGB(255, 120, 120))
		end
	end)
	upRows[name] = { level = level, effect = effect, buy = buy }
end

-- What one level of each upgrade does, as text: effectText(level)
local pct = function(x)
	return string.format("%d%%", math.floor(x * 100 + 0.5))
end
local upgradeEffects = {
	Power = function(lv)
		return string.format("%d studs", math.floor(Config.MaxDistance(lv)))
	end,
	Luck = function(lv)
		return string.format("x%.2f", Config.LuckMultiplier(lv))
	end,
	Bounce = function(lv)
		return "+" .. pct(Config.RollFraction(lv))
	end,
	Slots = function(lv)
		return tostring(Config.SlotCount(lv, data and data.passes.VIP))
	end,
}
local upgradeLabels = {
	Power = "Reach",
	Luck = "Luck",
	Bounce = "Bounce & roll",
	Slots = "Squad",
}

function refreshUpgrades()
	if not data then
		return
	end
	local money = player:GetAttribute("Money") or 0
	upPanel.club.Text =
		string.format("Club Lv %d  -  income x%.2f", Config.ClubLevel(data), Config.ClubIncomeMultiplier(data))
	for name, row in upRows do
		if name == "Rebirth" then
			local cost = Config.RebirthCost(data.rebirths)
			local title = Config.RebirthTitle(data.rebirths)
			local nextTitle = Config.RebirthTitle(data.rebirths + 1)
			row.level.Text = string.format("%s -> %s  -  Resets cash, upgrades & squad", title, nextTitle)
			row.effect.Text = string.format(
				"Income x%.1f -> x%.1f forever",
				Config.IncomeMultiplier(data.rebirths),
				Config.IncomeMultiplier(data.rebirths + 1)
			)
			row.buy.Label.Text = Config.FormatMoney(cost)
			row.buy.BackgroundColor3 = if money >= cost
				then Color3.fromRGB(255, 190, 40)
				else Color3.fromRGB(150, 70, 70)
			continue
		end
		local u = Config.Upgrades[name]
		local lv = data[u.key] or 0
		local maxed = Config.UpgradeMaxed(name, lv)
		row.level.Text = if u.max
			then string.format("Level %d / %d   -   %s", lv, u.max, u.desc)
			else string.format("Level %d   -   %s", lv, u.desc)
		local fx = upgradeEffects[name]
		row.effect.Text = if maxed
			then string.format("%s: %s (max)", upgradeLabels[name], fx(lv))
			else string.format("%s: %s -> %s", upgradeLabels[name], fx(lv), fx(lv + 1))
		if name == "Slots" and data.passes.VIP then
			row.effect.Text ..= " (VIP +2)"
		end
		if maxed then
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

------------------------------------------------------------------------
-- Squad panel
------------------------------------------------------------------------

local squadPanel = Ui.panel("Your Squad", Color3.fromRGB(230, 80, 120), Vector2.new(680, 540))
local squadInfo = text({
	Text = "",
	Size = UDim2.fromOffset(240, 30),
	Position = UDim2.new(1, -310, 0, 17),
	Parent = squadPanel.header,
})
local sellCommons = button(
	{ Size = UDim2.fromOffset(200, 44), Position = UDim2.fromOffset(20, 76), Parent = squadPanel.frame },
	"Sell all Common",
	Color3.fromRGB(150, 150, 160)
)
local sellCommon = button(
	{ Size = UDim2.fromOffset(200, 44), Position = UDim2.fromOffset(230, 76), Parent = squadPanel.frame },
	"Sell below Rare",
	Color3.fromRGB(220, 120, 60)
)
local sellRare = button(
	{ Size = UDim2.fromOffset(200, 44), Position = UDim2.fromOffset(440, 76), Parent = squadPanel.frame },
	"Sell below Epic",
	Color3.fromRGB(220, 90, 60)
)
local squadScroll = new("ScrollingFrame", {
	Size = UDim2.new(1, -30, 1, -146),
	Position = UDim2.fromOffset(15, 132),
	BackgroundTransparency = 1,
	ScrollBarThickness = 8,
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	CanvasSize = UDim2.new(),
	Parent = squadPanel.frame,
}, { new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }) })

local function sellRequest(which)
	local ok, msg = Remotes.SellPad:InvokeServer(which)
	if ok then
		sound(S.Click, 0.8, 1.4)
		if msg then
			toast(msg, Color3.fromRGB(120, 255, 140))
		end
	else
		toast(msg or "Can't sell", Color3.fromRGB(255, 120, 120))
	end
end
sellCommons.Activated:Connect(function()
	sellRequest("commons")
end)
sellCommon.Activated:Connect(function()
	sellRequest("belowRare")
end)
sellRare.Activated:Connect(function()
	sellRequest("belowEpic")
end)

function refreshSquad()
	if not data or not squadPanel.frame.Visible then
		return
	end
	for _, c in squadScroll:GetChildren() do
		if not c:IsA("UIListLayout") then
			c:Destroy()
		end
	end
	squadInfo.Text = string.format("%d/%d  |  OVR %d", data.squadCount, data.slotCount, data.teamOvr)
	local list = table.clone(data.squad)
	table.sort(list, function(a, b)
		return Roster.Ovr(a.id, a.golden) > Roster.Ovr(b.id, b.golden)
	end)
	for i, s in list do
		local e = Roster.ById[s.id]
		local rarity = Config.Rarities[e.rarity]
		local row = new("Frame", {
			Size = UDim2.new(1, -12, 0, 56),
			BackgroundColor3 = Color3.fromRGB(45, 50, 75),
			LayoutOrder = i,
			Parent = squadScroll,
		}, { corner(12), new("UIStroke", { Thickness = 2, Color = rarity.color }) })
		local oc = Ui.ovrCard(Roster.Ovr(s.id, s.golden), rarity, UDim2.fromOffset(52, 42), row)
		oc.Position = UDim2.fromOffset(8, 7)
		local lb = Ui.leagueBadge(Roster.LeagueById[e.league], UDim2.fromOffset(36, 34), row)
		lb.Position = UDim2.fromOffset(66, 11)
		local crest = Badge.Club(Roster.Clubs[e.club], UDim2.fromOffset(32, 38), row)
		crest.Position = UDim2.fromOffset(106, 9)
		text({
			Text = (if s.golden then "Golden " else "") .. e.name,
			Size = UDim2.fromOffset(250, 28),
			Position = UDim2.fromOffset(146, 4),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = if s.golden then Color3.fromRGB(255, 210, 60) else Color3.new(1, 1, 1),
			Parent = row,
		})
		text({
			Text = rarity.name
				.. "  |  "
				.. Config.FormatRate(Roster.Income(s.id, s.golden))
				.. "  |  "
				.. Config.FormatOdds(Roster.Odds(s.id, s.golden)),
			Size = UDim2.fromOffset(250, 20),
			Position = UDim2.fromOffset(146, 32),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = rarity.color,
			Parent = row,
		})
		local sell = button(
			{ Size = UDim2.fromOffset(150, 42), Position = UDim2.new(1, -160, 0, 7), Parent = row },
			"Sell " .. Config.FormatMoney(Roster.Income(s.id, s.golden) * Config.SellMultiplier),
			Color3.fromRGB(220, 120, 60)
		)
		sell.Activated:Connect(function()
			sellRequest(s.pad)
		end)
	end
	if #list == 0 then
		text({
			Text = "No players yet. Go kick some balls!",
			Size = UDim2.new(1, -10, 0, 30),
			TextColor3 = Color3.fromRGB(180, 180, 200),
			Parent = squadScroll,
		})
	end
end

------------------------------------------------------------------------
-- Index panel with league tabs
------------------------------------------------------------------------

local idxPanel = Ui.panel("Player Index", Color3.fromRGB(70, 130, 255), Vector2.new(820, 600))
local idxCount = text({
	Text = "",
	Size = UDim2.fromOffset(260, 30),
	Position = UDim2.new(1, -330, 0, 17),
	Parent = idxPanel.header,
})
local tabBar = new("ScrollingFrame", {
	Size = UDim2.new(1, -30, 0, 54),
	Position = UDim2.fromOffset(15, 72),
	BackgroundTransparency = 1,
	ScrollBarThickness = 4,
	ScrollingDirection = Enum.ScrollingDirection.X,
	AutomaticCanvasSize = Enum.AutomaticSize.X,
	CanvasSize = UDim2.new(),
	Parent = idxPanel.frame,
}, {
	new("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		Padding = UDim.new(0, 6),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}),
})
-- Second row: filter by rarity
local rarityBar = new("ScrollingFrame", {
	Size = UDim2.new(1, -250, 0, 40),
	Position = UDim2.fromOffset(15, 128),
	BackgroundTransparency = 1,
	ScrollBarThickness = 3,
	ScrollingDirection = Enum.ScrollingDirection.X,
	AutomaticCanvasSize = Enum.AutomaticSize.X,
	CanvasSize = UDim2.new(),
	Parent = idxPanel.frame,
}, {
	new("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		Padding = UDim.new(0, 5),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}),
})
local scroll = new("ScrollingFrame", {
	Size = UDim2.new(1, -30, 1, -226),
	Position = UDim2.fromOffset(15, 170),
	BackgroundTransparency = 1,
	ScrollBarThickness = 8,
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	CanvasSize = UDim2.new(),
	Parent = idxPanel.frame,
}, {
	new("UIGridLayout", {
		CellSize = UDim2.fromOffset(120, 162),
		CellPadding = UDim2.fromOffset(8, 8),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}),
	new("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4) }),
})

-- Name search (matches every player, so you can look anyone up) and paging:
-- 10k players is far too many cells to show at once.
local searchBox = new("TextBox", {
	Size = UDim2.fromOffset(212, 34),
	Position = UDim2.new(1, -227, 0, 131),
	BackgroundColor3 = Color3.fromRGB(30, 33, 50),
	Font = Enum.Font.FredokaOne,
	TextScaled = true,
	TextColor3 = Color3.new(1, 1, 1),
	PlaceholderText = "🔍 Search players",
	PlaceholderColor3 = Color3.fromRGB(150, 150, 175),
	Text = "",
	ClearTextOnFocus = false,
	Parent = idxPanel.frame,
}, { corner(10), stroke(2), new("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }) })
local PAGE = 60
local pager = new("Frame", {
	Size = UDim2.fromOffset(260, 36),
	Position = UDim2.new(0.5, -130, 1, -48),
	BackgroundTransparency = 1,
	Parent = idxPanel.frame,
})
local prevBtn = button({ Size = UDim2.fromOffset(56, 36), Parent = pager }, "◀", Color3.fromRGB(90, 90, 110))
local nextBtn = button(
	{ Size = UDim2.fromOffset(56, 36), Position = UDim2.new(1, -56, 0, 0), Parent = pager },
	"▶",
	Color3.fromRGB(90, 90, 110)
)
local pageLabel =
	text({ Text = "", Size = UDim2.new(1, -130, 1, -6), Position = UDim2.fromOffset(65, 3), Parent = pager })

local idxFilter = "ALL"
local idxRarity = 0 -- 0 = every rarity
local idxPage = 1
local idxSearch = ""
local idxShown = {} -- cells currently visible
local idxCells = {}
-- Best first, then roster order
local idxSorted = table.clone(Roster.List)
table.sort(idxSorted, function(a, b)
	if a.ovr ~= b.ovr then
		return a.ovr > b.ovr
	end
	return a.id < b.id
end)
local function normName(s)
	return string.lower((string.gsub(s, "[^%w ]", "")))
end
local searchKey = {}
for _, e in Roster.List do
	searchKey[e.id] = normName(e.name)
end
-- Cells are built the first time they need to show (1000+ players is a lot of UI)
local function getCell(e)
	if idxCells[e.id] then
		return idxCells[e.id]
	end
	local rarity = Config.Rarities[e.rarity]
	local cell = new(
		"Frame",
		{ BackgroundColor3 = Color3.fromRGB(40, 44, 65), Visible = false, Parent = scroll },
		{ corner(12), new("UIStroke", { Thickness = 3, Color = rarity.color }) }
	)
	local shirt = new("Frame", {
		Size = UDim2.fromOffset(60, 56),
		Position = UDim2.new(0.5, -30, 0, 8),
		BackgroundColor3 = e.kitPrimary,
		Parent = cell,
	}, { corner(10), stroke(2) })
	local num = text({
		Text = tostring(e.number),
		Size = UDim2.fromScale(0.8, 0.7),
		Position = UDim2.fromScale(0.1, 0.15),
		Parent = shirt,
	})
	local oc = Ui.ovrCard(e.ovr, rarity, UDim2.fromOffset(34, 24), cell)
	oc.Position = UDim2.fromOffset(4, 4)
	local lb = Ui.leagueBadge(Roster.LeagueById[e.league], UDim2.fromOffset(26, 24), cell)
	lb.Position = UDim2.new(1, -30, 0, 4)
	local crest = Badge.Club(Roster.Clubs[e.club], UDim2.fromOffset(26, 30), cell)
	crest.Position = UDim2.new(1, -30, 0, 32)
	local name =
		text({ Text = e.name, Size = UDim2.new(1, -8, 0, 24), Position = UDim2.fromOffset(4, 70), Parent = cell })
	text({
		Text = rarity.name,
		Size = UDim2.new(1, -8, 0, 18),
		Position = UDim2.fromOffset(4, 96),
		TextColor3 = rarity.color,
		Parent = cell,
	})
	local inc = text({
		Text = Config.FormatRate(e.income),
		Size = UDim2.new(1, -8, 0, 16),
		Position = UDim2.fromOffset(4, 118),
		TextColor3 = Color3.fromRGB(140, 255, 140),
		Parent = cell,
	})
	text({
		Text = Config.FormatOdds(Roster.Odds(e.id)),
		Size = UDim2.new(1, -8, 0, 18),
		Position = UDim2.fromOffset(4, 138),
		TextColor3 = Color3.fromRGB(255, 230, 150),
		Parent = cell,
	})
	local c = { cell = cell, shirt = shirt, num = num, name = name, inc = inc, entry = e }
	idxCells[e.id] = c
	return c
end

local tabButtons = {}
local function addTab(id, label, color, order)
	local b = button(
		{ Size = UDim2.fromOffset(if id == "ALL" then 70 else 60, 44), LayoutOrder = order, Parent = tabBar },
		label,
		color
	)
	b.Activated:Connect(function()
		idxFilter = id
		idxPage = 1
		sound(S.Click, 0.5)
		refreshIndex()
	end)
	tabButtons[id] = b
end
addTab("ALL", "MINE", Color3.fromRGB(90, 90, 110), 0)
for i, l in Roster.Leagues do
	addTab(l.id, l.icon, l.color, i)
end

local rarityButtons = {}
local function addRarityButton(index, label, color)
	local b = button(
		{ Size = UDim2.fromOffset(if index == 0 then 56 else 84, 32), LayoutOrder = index, Parent = rarityBar },
		label,
		color
	)
	b.Activated:Connect(function()
		idxRarity = if idxRarity == index then 0 else index
		idxPage = 1
		sound(S.Click, 0.5)
		refreshIndex()
	end)
	rarityButtons[index] = b
end
addRarityButton(0, "ANY", Color3.fromRGB(90, 90, 110))
for i, r in Config.Rarities do
	addRarityButton(i, r.name, r.color)
end

prevBtn.Activated:Connect(function()
	idxPage -= 1
	sound(S.Click, 0.5)
	refreshIndex()
end)
nextBtn.Activated:Connect(function()
	idxPage += 1
	sound(S.Click, 0.5)
	refreshIndex()
end)
local searchToken = 0
searchBox:GetPropertyChangedSignal("Text"):Connect(function()
	searchToken += 1
	local my = searchToken
	-- Wait for a pause in typing before scanning 10k names
	task.delay(0.25, function()
		if my ~= searchToken then
			return
		end
		idxSearch = searchBox.Text
		idxPage = 1
		refreshIndex()
	end)
end)

function refreshIndex()
	if not data or not idxPanel.frame.Visible then
		return
	end
	local found = {}
	for _, id in data.discovered do
		found[id] = true
	end
	local count = #data.discovered
	local query = normName(idxSearch)
	local searching = query ~= ""
	local matches, shownFound = {}, 0
	for _, e in idxSorted do
		local isFound = found[e.id] == true
		-- MINE = your collection; league tabs show everyone. Every player is known from the
		-- start (any of them can drop at any time); ones you haven't caught are dimmed.
		-- A search looks through every player regardless of tab.
		local visible
		if searching then
			visible = string.find(searchKey[e.id], query, 1, true) ~= nil
		elseif idxFilter == "ALL" then
			visible = isFound
		else
			visible = e.league == idxFilter
		end
		if visible and idxRarity ~= 0 and e.rarity ~= idxRarity then
			visible = false
		end
		if visible then
			table.insert(matches, e)
			if isFound then
				shownFound += 1
			end
		end
	end
	local shown = #matches
	local pages = math.max(1, math.ceil(shown / PAGE))
	idxPage = math.clamp(idxPage, 1, pages)
	for _, c in idxShown do
		c.cell.Visible = false
	end
	table.clear(idxShown)
	local first = (idxPage - 1) * PAGE
	for i = first + 1, math.min(shown, first + PAGE) do
		local e = matches[i]
		local c = getCell(e)
		c.cell.LayoutOrder = i
		c.cell.Visible = true
		table.insert(idxShown, c)
		if found[e.id] then
			c.shirt.BackgroundColor3 = e.kitPrimary
			c.num.Text = tostring(e.number)
			c.name.Text = e.name
			c.name.TextColor3 = Color3.new(1, 1, 1)
			c.inc.Visible = true
		else
			c.shirt.BackgroundColor3 = e.kitPrimary:Lerp(Color3.fromRGB(20, 20, 25), 0.6)
			c.num.Text = tostring(e.number)
			c.name.Text = e.name
			c.name.TextColor3 = Color3.fromRGB(130, 130, 150)
			c.inc.Visible = false
		end
	end
	scroll.CanvasPosition = Vector2.zero
	pager.Visible = pages > 1
	pageLabel.Text = string.format("%d / %d", idxPage, pages)
	for id, b in tabButtons do
		local st = b:FindFirstChildOfClass("UIStroke")
		st.Color = if id == idxFilter then Color3.new(1, 1, 1) else Color3.new(0, 0, 0)
		st.Thickness = if id == idxFilter then 4 else 3
	end
	for index, b in rarityButtons do
		local st = b:FindFirstChildOfClass("UIStroke")
		st.Color = if index == idxRarity then Color3.new(1, 1, 1) else Color3.new(0, 0, 0)
		st.Thickness = if index == idxRarity then 4 else 3
	end
	local league = Roster.LeagueById[idxFilter]
	local rarityName = if idxRarity ~= 0 then Config.Rarities[idxRarity].name .. " " else ""
	idxCount.Text = if searching
		then string.format("%d match%s (%d caught)", shown, if shown == 1 then "" else "es", shownFound)
		elseif league then string.format("%s%s %d/%d", rarityName, league.name, shownFound, shown)
		elseif idxRarity ~= 0 then string.format("%scaught: %d", rarityName, shown)
		else string.format("Caught %d / %d", count, #Roster.List)
end

------------------------------------------------------------------------
-- Settings
------------------------------------------------------------------------

local setPanel = Ui.panel("Settings", Color3.fromRGB(110, 120, 145), Vector2.new(480, 330))
local setRows = {}
local function settingRow(i, key, label)
	local row = new("Frame", {
		Size = UDim2.new(1, -40, 0, 68),
		Position = UDim2.fromOffset(20, 76 + (i - 1) * 78),
		BackgroundColor3 = Color3.fromRGB(45, 50, 75),
		ZIndex = 21,
		Parent = setPanel.frame,
	}, { corner(14), stroke(2) })
	text({
		Text = label,
		Size = UDim2.new(1, -190, 0, 40),
		Position = UDim2.fromOffset(16, 14),
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 22,
		Parent = row,
	})
	local b = button(
		{ Size = UDim2.fromOffset(150, 52), Position = UDim2.new(1, -162, 0, 8), ZIndex = 22, Parent = row },
		"",
		Color3.fromRGB(60, 200, 80)
	)
	setRows[key] = b
	return b
end

local autoKickOn = false
local function applySettings()
	if not data then
		return
	end
	Ui.SetMusic(data.settings.music)
	Ui.SetSfx(data.settings.sfx)
	autoKickOn = data.settings.autoKick and data.passes.AutoKick == true
end

local function refreshSettings()
	if not data then
		return
	end
	for key, b in setRows do
		local on = data.settings[key]
		local label = if on then "ON" else "OFF"
		if key == "autoKick" and not data.passes.AutoKick then
			label = "GET PASS"
			on = false
		end
		b.Label.Text = label
		b.BackgroundColor3 = if on then Color3.fromRGB(60, 200, 80) else Color3.fromRGB(130, 130, 145)
	end
end

local function changeSetting(key, value)
	data.settings[key] = value
	applySettings()
	refreshSettings()
	Remotes.ShopAction:InvokeServer("setting", key, value)
end

for i, sdef in { { "music", "Music & Crowd" }, { "sfx", "Sound Effects" }, { "autoKick", "Auto-Kick" } } do
	local b = settingRow(i, sdef[1], sdef[2])
	b.Activated:Connect(function()
		if not data then
			return
		end
		if sdef[1] == "autoKick" and not data.passes.AutoKick then
			Shop.Toggle("Passes")
			return
		end
		sound(S.Click, 0.6)
		changeSetting(sdef[1], not data.settings[sdef[1]])
	end)
end

Shop.OnAutoKick = function(on)
	if data then
		data.settings.autoKick = on
		applySettings()
	end
end

------------------------------------------------------------------------
-- Auto-Kick (game pass): runs the kick flow and locks the shot near 85% power
------------------------------------------------------------------------

task.spawn(function()
	while true do
		task.wait(0.6)
		if
			autoKickOn
			and data
			and not kicking
			and not Ui.anyOpen()
			and not MatchUi.IsWatching()
			and not TrainingUi.IsActive()
			and player:GetAttribute("Plot")
		then
			local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
			if hum and hum.Health > 0 then
				startKick(true)
				local target = 0.83 + math.random() * 0.05
				local t0 = os.clock()
				local last = 0
				while barActive and os.clock() - t0 < 6 do
					-- Lock on the way up, as the bar passes the target
					if os.clock() - barStart > 0.15 and currentPower >= target and currentPower > last then
						task.spawn(lockShot)
						break
					end
					last = currentPower
					RunService.RenderStepped:Wait()
				end
			end
		end
	end
end)

------------------------------------------------------------------------
-- Rewards: daily login streak, collection milestones, promotions
------------------------------------------------------------------------

local function rewardBanner(title, sub, color)
	local f = new("Frame", {
		Size = UDim2.fromOffset(520, 110),
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, -130),
		BackgroundColor3 = Color3.fromRGB(30, 30, 50),
		ZIndex = 45,
		Parent = gui,
	}, { corner(18), new("UIStroke", { Thickness = 4, Color = color }) })
	text({
		Text = title,
		Size = UDim2.new(1, -24, 0, 52),
		Position = UDim2.fromOffset(12, 8),
		TextColor3 = color,
		ZIndex = 46,
		Parent = f,
	})
	text({
		Text = sub,
		Size = UDim2.new(1, -24, 0, 34),
		Position = UDim2.fromOffset(12, 64),
		TextColor3 = Color3.fromRGB(255, 225, 100),
		ZIndex = 46,
		Parent = f,
	})
	sound(S.Cash, 0.6)
	sound(S.Chime, 0.5, 1.3)
	TweenService:Create(f, TweenInfo.new(0.45, Enum.EasingStyle.Back), { Position = UDim2.new(0.5, 0, 0, 200) }):Play()
	task.delay(3.6, function()
		local tw = TweenService:Create(f, TweenInfo.new(0.3), { Position = UDim2.new(0.5, 0, 0, -130) })
		tw:Play()
		tw.Completed:Wait()
		f:Destroy()
	end)
end

Remotes.Reward.OnClientEvent:Connect(function(info)
	if type(info) ~= "table" then
		return
	end
	local coins = if (info.coins or 0) > 0 then "+" .. Config.FormatCoins(info.coins) else ""
	if info.kind == "milestone" then
		rewardBanner(info.count .. " PLAYERS FOUND!", coins, Color3.fromRGB(140, 200, 255))
	elseif info.kind == "club" then
		local club = Roster.Clubs[info.club]
		rewardBanner("CLUB COMPLETE: " .. (if club then club.name else info.club), coins, Color3.fromRGB(140, 255, 160))
	elseif info.kind == "league" then
		local l = Roster.LeagueById[info.league]
		rewardBanner(
			"LEAGUE COMPLETE: " .. (if l then l.name else info.league) .. "!",
			coins,
			Color3.fromRGB(255, 210, 60)
		)
		confetti({ Color3.fromRGB(255, 210, 60), Color3.new(1, 1, 1) })
	elseif info.kind == "promotion" then
		local l = Config.TrophyLeagues[info.league]
		local item = info.cosmetic and Cosmetics.ById[info.cosmetic]
		rewardBanner(
			l.icon .. " " .. string.upper(l.name) .. "!",
			coins .. (if item then "  +  " .. item.name .. " unlocked!" else ""),
			Config.TrophyLeagueColors[info.league]
		)
		confetti({ Config.TrophyLeagueColors[info.league], Color3.new(1, 1, 1) })
	end
end)

-- Daily reward popup (7-day streak)
local dailyShown = false
local dailyPop = nil
local function showDaily()
	if dailyShown or not data or not data.daily.claimable then
		return
	end
	dailyShown = true
	local pop = new("Frame", {
		Size = UDim2.fromOffset(620, 260),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.45),
		BackgroundColor3 = Color3.fromRGB(28, 32, 50),
		ZIndex = 47,
		Parent = gui,
	}, { corner(20), new("UIStroke", { Thickness = 4, Color = Color3.fromRGB(255, 210, 60) }) })
	dailyPop = pop
	local popScale = new("UIScale", { Scale = 0.3, Parent = pop })
	TweenService
		:Create(popScale, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = Ui.fitScale(Vector2.new(620, 260)) })
		:Play()
	text({
		Text = "DAILY REWARD",
		Size = UDim2.new(1, -20, 0, 44),
		Position = UDim2.fromOffset(10, 10),
		TextColor3 = Color3.fromRGB(255, 220, 90),
		ZIndex = 48,
		Parent = pop,
	})
	local streak = data.daily.streak
	for d, amount in Config.DailyRewards do
		local box = new("Frame", {
			Size = UDim2.fromOffset(78, 96),
			Position = UDim2.fromOffset(16 + (d - 1) * 85, 62),
			BackgroundColor3 = if d < streak
				then Color3.fromRGB(60, 120, 70)
				elseif d == streak then Color3.fromRGB(255, 190, 40)
				else Color3.fromRGB(50, 55, 80),
			ZIndex = 48,
			Parent = pop,
		}, { corner(12), stroke(2) })
		text({
			Text = "Day " .. d,
			Size = UDim2.new(1, -8, 0, 26),
			Position = UDim2.fromOffset(4, 6),
			ZIndex = 49,
			Parent = box,
		})
		Ui.coinAmount({
			Text = Config.FormatCoinAmount(amount),
			Size = UDim2.new(1, -12, 0, 30),
			Position = UDim2.fromOffset(6, 46),
			TextColor3 = Color3.fromRGB(255, 235, 140),
			ZIndex = 49,
			Parent = box,
		})
	end
	local claim = button({
		Size = UDim2.fromOffset(240, 64),
		Position = UDim2.new(0.5, -120, 1, -84),
		ZIndex = 48,
		Parent = pop,
	}, "CLAIM DAY " .. streak, Color3.fromRGB(60, 200, 80))
	claim.Activated:Connect(function()
		local ok, got, day = Remotes.ShopAction:InvokeServer("claimDaily")
		if ok then
			rewardBanner("DAY " .. day .. " REWARD", "+" .. Config.FormatCoins(got), Color3.fromRGB(255, 210, 60))
		else
			toast(got or "Already claimed", Color3.fromRGB(255, 150, 120))
		end
		pop:Destroy()
	end)
end

------------------------------------------------------------------------
-- Buttons
------------------------------------------------------------------------

sideButtonRefs.Upgrades.Activated:Connect(function()
	Ui.toggle(upPanel, refreshUpgrades)
end)
sideButtonRefs.Squad.Activated:Connect(function()
	Ui.toggle(squadPanel, refreshSquad)
end)
sideButtonRefs.Index.Activated:Connect(function()
	Ui.toggle(idxPanel, refreshIndex)
end)
sideButtonRefs.Matches.Activated:Connect(function()
	MatchUi.Toggle()
end)
sideButtonRefs.Training.Activated:Connect(function()
	TrainingUi.Enter()
end)
sideButtonRefs.Shop.Activated:Connect(function()
	Shop.Toggle()
end)
sideButtonRefs.Settings.Activated:Connect(function()
	Ui.toggle(setPanel, refreshSettings)
end)

------------------------------------------------------------------------
-- Data sync
------------------------------------------------------------------------

------------------------------------------------------------------------
-- Daily quests tracker (top right) and the welcome-back popup
------------------------------------------------------------------------

local questPanel = new("Frame", {
	Size = UDim2.fromOffset(280, 166),
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -14, 0, 60),
	BackgroundColor3 = Color3.fromRGB(25, 30, 45),
	BackgroundTransparency = 0.25,
	Parent = gui,
}, { corner(14), stroke(2) })
local questScale = new("UIScale", { Parent = questPanel })
local questTitle = text({
	Text = "DAILY QUESTS",
	Size = UDim2.new(1, -16, 0, 22),
	Position = UDim2.fromOffset(8, 6),
	TextColor3 = Color3.fromRGB(255, 220, 80),
	TextXAlignment = Enum.TextXAlignment.Left,
	Parent = questPanel,
})
local questRows = {}
for i = 1, Config.QuestsPerDay do
	local row = new("Frame", {
		Size = UDim2.new(1, -16, 0, 40),
		Position = UDim2.fromOffset(8, 30 + (i - 1) * 44),
		BackgroundTransparency = 1,
		Parent = questPanel,
	})
	local label = text({
		Text = "",
		Size = UDim2.new(1, 0, 0, 20),
		TextColor3 = Color3.new(1, 1, 1),
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = row,
	})
	local bar = new("Frame", {
		Size = UDim2.new(1, 0, 0, 14),
		Position = UDim2.fromOffset(0, 23),
		BackgroundColor3 = Color3.fromRGB(45, 50, 70),
		Parent = row,
	}, { corner(7) })
	local fill = new("Frame", {
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = Color3.fromRGB(90, 200, 110),
		Parent = bar,
	}, { corner(7) })
	local count = text({
		Text = "",
		Size = UDim2.fromScale(1, 1),
		TextColor3 = Color3.new(1, 1, 1),
		ZIndex = 3,
		Parent = bar,
	})
	questRows[i] = { label = label, fill = fill, count = count }
end
questPanelRef = questPanel
local function fitQuests()
	local vp = camera.ViewportSize
	questScale.Scale = math.clamp(math.min(vp.Y / 760, vp.X / 1100), 0.6, 1)
end
camera:GetPropertyChangedSignal("ViewportSize"):Connect(fitQuests)
fitQuests()

local questsDone = nil
local function refreshQuests()
	local q = data and data.quests
	if not q then
		return
	end
	local done = 0
	for i, row in questRows do
		local quest = q.list[i]
		row.label.Parent.Visible = quest ~= nil
		if quest then
			row.label.Text = (if quest.claimed then "✅ " elseif quest.done then "🎁 " else "") .. quest.text
			row.label.TextColor3 = if quest.done then Color3.fromRGB(140, 255, 160) else Color3.new(1, 1, 1)
			local a = math.clamp(quest.progress / math.max(1, quest.goal), 0, 1)
			TweenService:Create(row.fill, TweenInfo.new(0.3), { Size = UDim2.fromScale(a, 1) }):Play()
			row.fill.BackgroundColor3 = if quest.done
				then Color3.fromRGB(255, 200, 60)
				else Color3.fromRGB(90, 200, 110)
			row.count.Text = if quest.claimed
				then "CLAIMED"
				elseif quest.done then "CLAIM IN QUESTS!"
				else string.format(
					"%s / %s",
					string.sub(Config.FormatMoney(quest.progress), 2),
					string.sub(Config.FormatMoney(quest.goal), 2)
				)
			if quest.done then
				done += 1
			end
		end
	end
	if questsDone and done > questsDone then
		confetti({ Color3.fromRGB(120, 255, 140), Color3.fromRGB(255, 220, 80), Color3.new(1, 1, 1) })
		sound(S.Sting, 0.6)
		local normal = questScale.Scale
		questScale.Scale = normal * 1.12
		TweenService:Create(questScale, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = normal }):Play()
	end
	questsDone = done
end
-- Countdown to the daily reset
task.spawn(function()
	while true do
		local q = data and data.quests
		if q and q.resetAt then
			local left = math.max(0, q.resetAt - os.time())
			questTitle.Text = string.format("DAILY QUESTS  -  new in %dh %02dm", left // 3600, (left % 3600) // 60)
		end
		task.wait(20)
	end
end)

------------------------------------------------------------------------
-- Quests page: claim daily quest rewards and lifetime milestones
------------------------------------------------------------------------

-- Trading (required here, not at the top: this script is at Luau's 200-locals limit)
require(script.Parent:WaitForChild("TradeUi")).Init({
	button = sideButtonRefs.Trade,
	confetti = confetti,
	getData = function()
		return data
	end,
})

QuestsUi.Init({
	button = sideButtonRefs.Quests,
	tracker = questPanel,
	confetti = confetti,
	getData = function()
		return data
	end,
})

local function showWelcomeBack(info)
	local h = info.away // 3600
	local m = (info.away % 3600) // 60
	local awayText = if h > 0 then string.format("%dh %dm", h, m) else string.format("%dm", m)
	local box = new("Frame", {
		Size = UDim2.fromOffset(460, 230),
		Position = UDim2.new(0.5, -230, 0.5, -115),
		BackgroundColor3 = Color3.fromRGB(25, 30, 45),
		ZIndex = 50,
		Parent = gui,
	}, { corner(20), new("UIStroke", { Thickness = 4, Color = Color3.fromRGB(110, 255, 110) }) })
	local bscale = new("UIScale", { Scale = 0, Parent = box })
	text({
		Text = "WELCOME BACK!",
		Size = UDim2.new(1, -30, 0, 44),
		Position = UDim2.fromOffset(15, 14),
		TextColor3 = Color3.fromRGB(255, 220, 80),
		ZIndex = 51,
		Parent = box,
	})
	text({
		Text = "Your squad kept training for " .. awayText .. " and earned",
		Size = UDim2.new(1, -30, 0, 24),
		Position = UDim2.fromOffset(15, 62),
		TextColor3 = Color3.new(1, 1, 1),
		ZIndex = 51,
		Parent = box,
	})
	local amount = text({
		Text = "$0",
		Size = UDim2.new(1, -30, 0, 56),
		Position = UDim2.fromOffset(15, 92),
		TextColor3 = Color3.fromRGB(110, 255, 110),
		ZIndex = 51,
		Parent = box,
	})
	local ok = button({
		Size = UDim2.fromOffset(180, 50),
		Position = UDim2.new(0.5, -90, 1, -66),
		ZIndex = 51,
		Parent = box,
	}, "COLLECT", Color3.fromRGB(60, 200, 80))
	TweenService:Create(bscale, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
		:Play()
	-- Count the amount up
	task.spawn(function()
		local t0 = os.clock()
		while box.Parent do
			local a = math.clamp((os.clock() - t0) / 1.2, 0, 1)
			amount.Text = Config.FormatMoney(info.amount * (1 - (1 - a) ^ 3))
			if a >= 1 then
				break
			end
			RunService.RenderStepped:Wait()
		end
	end)
	local closed = false
	ok.MouseButton1Click:Connect(function()
		if closed then
			return
		end
		closed = true
		coinFountain(box.AbsolutePosition + box.AbsoluteSize / 2, 16, Color3.fromRGB(110, 255, 110))
		local tw = TweenService:Create(bscale, TweenInfo.new(0.2), { Scale = 0 })
		tw:Play()
		tw.Completed:Wait()
		box:Destroy()
	end)
end

------------------------------------------------------------------------
-- Tutorial (first time only): a speech bubble with an arrow that walks a new player
-- through kicking, income, upgrades, stadiums and quests. data.tutorial = steps done.
------------------------------------------------------------------------

local tutStep = nil -- local copy, moves ahead of the server so taps feel instant
local tutBubble = new("Frame", {
	Size = UDim2.fromOffset(330, 104),
	BackgroundColor3 = Color3.fromRGB(28, 32, 50),
	BackgroundTransparency = 0.05,
	Visible = false,
	ZIndex = 45,
	Parent = gui,
}, { corner(16), new("UIStroke", { Thickness = 3, Color = Color3.fromRGB(255, 220, 90) }) })
local tutScale = new("UIScale", { Parent = tutBubble })
local tutCount = text({
	Text = "",
	Size = UDim2.new(1, -20, 0, 18),
	Position = UDim2.fromOffset(10, 6),
	TextColor3 = Color3.fromRGB(255, 220, 90),
	TextXAlignment = Enum.TextXAlignment.Left,
	ZIndex = 46,
	Parent = tutBubble,
})
local tutText = text({
	Text = "",
	Size = UDim2.new(1, -20, 0, 44),
	Position = UDim2.fromOffset(10, 24),
	TextWrapped = true,
	TextScaled = true,
	ZIndex = 46,
	Parent = tutBubble,
})
local tutOk = button({
	Size = UDim2.fromOffset(110, 30),
	Position = UDim2.new(1, -120, 1, -36),
	ZIndex = 46,
	Parent = tutBubble,
}, "Got it!", Color3.fromRGB(60, 190, 80))
local tutArrow = text({
	Text = "",
	Size = UDim2.fromOffset(56, 50),
	TextColor3 = Color3.fromRGB(255, 220, 90),
	ZIndex = 46,
	Parent = gui,
})
tutArrow.Visible = false

-- Centre card for the welcome step
local tutWelcome = new("Frame", {
	Size = UDim2.fromOffset(500, 250),
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.45),
	BackgroundColor3 = Color3.fromRGB(28, 32, 50),
	Visible = false,
	ZIndex = 47,
	Parent = gui,
}, { corner(20), new("UIStroke", { Thickness = 4, Color = Color3.fromRGB(255, 220, 90) }) })
local welcomeScale = new("UIScale", { Parent = tutWelcome })
text({
	Text = "WELCOME TO POWER KICK!",
	Size = UDim2.new(1, -30, 0, 40),
	Position = UDim2.fromOffset(15, 16),
	TextColor3 = Color3.fromRGB(255, 220, 90),
	ZIndex = 48,
	Parent = tutWelcome,
})
text({
	Text = "Kick the ball down the pitch. Whoever's waiting where it stops joins your squad and earns you cash. Kick farther for rarer players!",
	Size = UDim2.new(1, -40, 0, 90),
	Position = UDim2.fromOffset(20, 62),
	TextWrapped = true,
	TextScaled = true,
	ZIndex = 48,
	Parent = tutWelcome,
})
local welcomeGo = button({
	Size = UDim2.fromOffset(200, 56),
	Position = UDim2.new(0.5, -100, 1, -78),
	ZIndex = 48,
	Parent = tutWelcome,
}, "LET'S GO!", Color3.fromRGB(60, 200, 80))
local welcomeSkip = text({
	Text = "Skip tutorial",
	Size = UDim2.fromOffset(120, 20),
	Position = UDim2.new(1, -130, 1, -26),
	TextColor3 = Color3.fromRGB(170, 175, 200),
	ZIndex = 48,
	Parent = tutWelcome,
})
local skipButton = new("TextButton", {
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1,
	Text = "",
	ZIndex = 49,
	Parent = welcomeSkip,
})

local function setTutorial(step)
	if tutStep and step <= tutStep then
		return
	end
	tutStep = step
	task.spawn(function()
		Remotes.ShopAction:InvokeServer("tutorial", step)
	end)
	if step >= Config.TutorialSteps then
		tutBubble.Visible = false
		tutArrow.Visible = false
		tutWelcome.Visible = false
		toast("Tutorial complete! Now go find a GOAT.", Color3.fromRGB(255, 220, 90))
		confetti({ Color3.fromRGB(255, 220, 90), Color3.fromRGB(120, 255, 140), Color3.new(1, 1, 1) })
		sound(S.Sting, 0.6)
	else
		sound(S.Chime, 0.4)
	end
end
welcomeGo.Activated:Connect(function()
	setTutorial(1)
end)
skipButton.Activated:Connect(function()
	tutStep = Config.TutorialSteps - 1
	setTutorial(Config.TutorialSteps)
end)

-- Step -> (target GuiObject, message, which side of the target the bubble sits, has a button)
local function tutorialTarget(step)
	if step == 1 then
		return kickButton, "Press KICK, aim your shot, then stop the bar in the GREEN!", "above", false
	elseif step == 2 then
		return moneyPanel, "Your new player earns you cash every second, even while you kick!", "below", true
	elseif step == 3 then
		local money = player:GetAttribute("Money") or 0
		if money < Config.UpgradeCost("Power", data.power or 0) then
			return kickButton, "Keep kicking to earn cash. Next up: your first upgrade!", "above", false
		end
		return sideButtonRefs.Upgrades, "Open Upgrades and buy Kick Power to kick farther!", "right", false
	elseif step == 4 then
		return zoneBar, "Kick farther to unlock new stadiums with rarer players!", "below", true
	elseif step == 5 then
		return questPanel, "Finish daily quests for Coins and big cash!", "left", true
	end
	return nil
end
tutOk.Activated:Connect(function()
	if tutStep then
		setTutorial(tutStep + 1)
	end
end)

RunService.RenderStepped:Connect(function()
	local step = tutStep
	if not data or not step or step >= Config.TutorialSteps then
		tutBubble.Visible = false
		tutArrow.Visible = false
		tutWelcome.Visible = false
		return
	end
	-- Steps that finish themselves when the player does the thing
	if step == 1 and data.kicks >= 1 then
		setTutorial(2)
		step = 2
	elseif step == 3 and (data.power or 0) >= 1 then
		setTutorial(4)
		step = 4
	end
	local busy = Ui.anyOpen()
		or MatchUi.IsWatching()
		or (dailyPop and dailyPop.Parent)
		or (step ~= 1 and kicking)
		or (step == 1 and kicking and barFrame.Visible == false)
	tutWelcome.Visible = step == 0 and not busy
	if step == 0 then
		welcomeScale.Scale = Ui.fitScale(Vector2.new(500, 250))
	end
	local target, msg, side, hasButton
	if step > 0 and not busy then
		target, msg, side, hasButton = tutorialTarget(step)
	end
	if not target or not target.Visible then
		tutBubble.Visible = false
		tutArrow.Visible = false
		return
	end
	tutBubble.Visible = true
	tutArrow.Visible = true
	tutCount.Text = string.format("TUTORIAL  %d / %d", step, Config.TutorialSteps - 1)
	tutText.Text = msg
	tutOk.Visible = hasButton
	local sc = math.clamp(camera.ViewportSize.Y / 760, 0.65, 1)
	tutScale.Scale = sc
	local w, hgt = 330 * sc, 104 * sc
	local bob = math.abs(math.sin(os.clock() * 4)) * 10
	local pos, size = target.AbsolutePosition, target.AbsoluteSize
	local cx, cy = pos.X + size.X / 2, pos.Y + size.Y / 2
	local bx, by
	if side == "above" then
		tutArrow.Text = "⬇"
		tutArrow.Position = UDim2.fromOffset(cx - 28, pos.Y - 54 - bob)
		bx, by = cx - w / 2, pos.Y - 58 - hgt - bob
	elseif side == "below" then
		tutArrow.Text = "⬆"
		tutArrow.Position = UDim2.fromOffset(cx - 28, pos.Y + size.Y + 4 + bob)
		bx, by = cx - w / 2, pos.Y + size.Y + 56 + bob
	elseif side == "right" then
		tutArrow.Text = "⬅"
		tutArrow.Position = UDim2.fromOffset(pos.X + size.X + 4 + bob, cy - 25)
		bx, by = pos.X + size.X + 62 + bob, cy - hgt / 2
	else
		tutArrow.Text = "➡"
		tutArrow.Position = UDim2.fromOffset(pos.X - 60 - bob, cy - 25)
		bx, by = pos.X - 62 - w - bob, cy - hgt / 2
	end
	local vp = camera.ViewportSize
	bx = math.clamp(bx, 8, vp.X - w - 8)
	by = math.clamp(by, 8, vp.Y - hgt - 8)
	tutBubble.Position = UDim2.fromOffset(bx, by)
end)

local function applyData(d)
	if not d then
		return
	end
	data = d
	refreshHud()
	refreshUpgrades()
	refreshIndex()
	refreshSquad()
	applySettings()
	refreshSettings()
	MatchUi.SetData(d)
	Shop.SetData(d)
	showDaily()
	refreshQuests()
	QuestsUi.Refresh()
	require(script.Parent:WaitForChild("TradeUi")).Refresh()
	require(script.Parent:WaitForChild("FeatureTips")).SetData(d)
	if tutStep == nil or (d.tutorial or 0) > tutStep then
		tutStep = math.max(tutStep or 0, d.tutorial or Config.TutorialSteps)
	end
	if d.offline then
		showWelcomeBack(d.offline)
	end
end

Remotes.DataChanged.OnClientEvent:Connect(applyData)
Shop.SetHandler(applyData)

-- Cosmetics on other people's balls and reveals
Mystery.OnReveal = function(model)
	local fx = model:GetAttribute("CelebFx")
	if fx then
		CosmeticFx.Celebrate(model, fx, effects)
	end
end
Pitch.SkinOf = CosmeticFx.SkinOf
Pitch.StyleBall = CosmeticFx.StyleBall

-- [VIP] chat tag for VIP pass owners (TextChatService)
local TextChatService = game:GetService("TextChatService")
TextChatService.OnIncomingMessage = function(message)
	local props = Instance.new("TextChatMessageProperties")
	local source = message.TextSource
	local who = source and Players:GetPlayerByUserId(source.UserId)
	if who and who:GetAttribute("Pass_VIP") then
		props.PrefixText = '<font color="#FFD23C">[VIP]</font> ' .. message.PrefixText
	end
	return props
end
CosmeticFx.Start()
task.spawn(function()
	applyData(Remotes.GetData:InvokeServer())
end)

TrainingUi.Init({
	busy = function()
		return kicking or MatchUi.IsWatching()
	end,
	setCamera = function(cf: CFrame, speed: number, fov: number)
		camMode = "scripted"
		camTarget = cf
		camSpeed = speed
		fovTarget = fov
	end,
	releaseCamera = restoreCamera,
	setHud = function(show: boolean)
		setHud(show)
		moneyPanel.Visible = true -- watch the winnings land
		kickButton.Visible = show
	end,
	freeze = freeze,
	standHeight = standHeight,
	makeBall = makeBall,
	burst = burst,
	shake = shake,
	confetti = confetti,
})
LeaveScreen.Start()
require(script.Parent:WaitForChild("Sprint")).Start()
Idle.Start()
Pitch.Start()
Mystery.Start()
