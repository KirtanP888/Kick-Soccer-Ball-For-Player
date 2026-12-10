-- First-time tutorial: a speech bubble with an arrow that walks a new player through kicking,
-- income, upgrades, stadiums and quests. data.tutorial = steps done (Config.TutorialSteps = all).
--   Tutorial.Init(api)    api = { targets, busy(step), shooting(), getData(), confetti }, see Main.client
--   Tutorial.SetData(d)   every new snapshot from the server: picks up the saved step
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Ui = require(script.Parent:WaitForChild("Ui"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local new, text, button = Ui.new, Ui.text, Ui.button
local player = Players.LocalPlayer

local Tutorial = {}

local api = nil

local tutStep = nil -- local copy, moves ahead of the server so taps feel instant
local tutBubble = new("Frame", {
	Size = UDim2.fromOffset(330, 104),
	BackgroundColor3 = Color3.fromRGB(28, 32, 50),
	BackgroundTransparency = 0.05,
	Visible = false,
	ZIndex = 45,
	Parent = Ui.gui,
}, { Ui.corner(16), new("UIStroke", { Thickness = 3, Color = Color3.fromRGB(255, 220, 90) }) })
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
	Parent = Ui.gui,
})
tutArrow.Visible = false
-- Glowing outline around whatever the step is about
local tutRing = new("Frame", {
	BackgroundTransparency = 1,
	Visible = false,
	ZIndex = 44,
	Parent = Ui.gui,
}, { Ui.corner(18) })
local ringStroke = new("UIStroke", { Thickness = 4, Color = Color3.fromRGB(255, 220, 90), Parent = tutRing })

local function hideTips()
	tutBubble.Visible = false
	tutArrow.Visible = false
	tutRing.Visible = false
end

-- Centre card for the welcome step
local tutWelcome = new("Frame", {
	Size = UDim2.fromOffset(500, 250),
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.45),
	BackgroundColor3 = Color3.fromRGB(28, 32, 50),
	Visible = false,
	ZIndex = 47,
	Parent = Ui.gui,
}, { Ui.corner(20), new("UIStroke", { Thickness = 4, Color = Color3.fromRGB(255, 220, 90) }) })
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

local function canBuyPower(): boolean
	local data = api.getData()
	return (player:GetAttribute("Money") or 0) >= Config.UpgradeCost("Power", data.power or 0)
end

local function setTutorial(step)
	if tutStep and step <= tutStep then
		return
	end
	tutStep = step
	task.spawn(function()
		Remotes.ShopAction:InvokeServer("tutorial", step)
	end)
	if step >= Config.TutorialSteps then
		hideTips()
		tutWelcome.Visible = false
		Ui.toast("Tutorial complete! Now go find a GOAT.", Color3.fromRGB(255, 220, 90))
		api.confetti({ Color3.fromRGB(255, 220, 90), Color3.fromRGB(120, 255, 140), Color3.new(1, 1, 1) })
		Ui.sound(Ui.Sounds.Sting, 0.6)
	else
		Ui.sound(Ui.Sounds.Chime, 0.4)
	end
end
welcomeGo.Activated:Connect(function()
	setTutorial(1)
end)
skipButton.Activated:Connect(function()
	tutStep = Config.TutorialSteps - 1
	setTutorial(Config.TutorialSteps)
end)

-- Step -> (target GuiObject, message, side, has a button). side = where the arrow and bubble
-- sit, seen from the target. "beside" is for the stacked bars at the top: an arrow from below
-- would land on the next bar down, so it comes in from the left, with the bubble underneath.
local function tutorialTarget(step)
	local at = api.targets
	if step == 1 then
		if api.shooting() then
			return at.kick, "Press SHOOT when the white line is in the GREEN!", "above", false
		end
		return at.kick, "Press KICK, aim your shot, then stop the bar in the GREEN!", "above", false
	elseif step == 2 then
		return at.money, "Your new player earns you cash every second, even while you kick!", "beside", true
	elseif step == 3 then
		if not canBuyPower() then
			return at.kick, "Keep kicking to earn cash. Next up: your first upgrade!", "above", false
		end
		if at.upgradePanel.Visible then
			-- (nothing to point at while the row is scrolled out of sight)
			if at.buyPower.AbsolutePosition.Y < at.upgradeList.AbsolutePosition.Y then
				return nil
			end
			return at.buyPower, "Buy Kick Power here to kick farther!", "below", false
		end
		return at.upgrades, "Open Upgrades and buy Kick Power to kick farther!", "right", false
	elseif step == 4 then
		return at.zone, "Kick farther to unlock new stadiums with rarer players!", "beside", true
	elseif step == 5 then
		return at.quests, "Finish daily and weekly quests for Coins and big cash!", "left", true
	end
	return nil
end
tutOk.Activated:Connect(function()
	if tutStep then
		setTutorial(tutStep + 1)
	end
end)

local function update()
	local step = tutStep
	local data = api.getData()
	if not data or not step or step >= Config.TutorialSteps then
		hideTips()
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
	-- (the upgrade step carries on inside the Upgrades panel)
	local upgrading = step == 3 and api.targets.upgradePanel.Visible and canBuyPower()
	local busy = (Ui.anyOpen() and not upgrading) or api.busy(step)
	tutWelcome.Visible = step == 0 and not busy
	if step == 0 then
		welcomeScale.Scale = Ui.fitScale(Vector2.new(500, 250))
	end
	local target, msg, side, hasButton
	if step > 0 and not busy then
		target, msg, side, hasButton = tutorialTarget(step)
	end
	if not target or not target.Visible then
		hideTips()
		return
	end
	tutBubble.Visible = true
	tutArrow.Visible = true
	tutRing.Visible = true
	tutCount.Text = string.format("TUTORIAL  %d / %d", step, Config.TutorialSteps - 1)
	tutText.Text = msg
	tutOk.Visible = hasButton
	local sc = math.clamp(workspace.CurrentCamera.ViewportSize.Y / 760, 0.65, 1)
	tutScale.Scale = sc
	local w, hgt = 330 * sc, 104 * sc
	local bob = math.abs(math.sin(os.clock() * 4)) * 10
	-- AbsolutePosition counts from under Roblox's top bar, this gui from the top of the screen
	local pos, size = target.AbsolutePosition - Ui.gui.AbsolutePosition, target.AbsoluteSize
	local cx, cy = pos.X + size.X / 2, pos.Y + size.Y / 2
	tutRing.Position = UDim2.fromOffset(pos.X - 5, pos.Y - 5)
	tutRing.Size = UDim2.fromOffset(size.X + 10, size.Y + 10)
	ringStroke.Transparency = 0.1 + 0.5 * math.abs(math.sin(os.clock() * 3))
	local bx, by
	if side == "above" then
		tutArrow.Text = "⬇"
		tutArrow.Position = UDim2.fromOffset(cx - 28, pos.Y - 54 - bob)
		bx, by = cx - w / 2, pos.Y - 58 - hgt - bob
	elseif side == "below" then
		tutArrow.Text = "⬆"
		tutArrow.Position = UDim2.fromOffset(cx - 28, pos.Y + size.Y + 4 + bob)
		bx, by = cx - w / 2, pos.Y + size.Y + 56 + bob
	elseif side == "beside" then
		tutArrow.Text = "➡"
		tutArrow.Position = UDim2.fromOffset(pos.X - 66 - bob, cy - 25)
		-- Clear of the zone bar and the squad line under it
		local zone = api.targets.zone
		bx, by = cx - w / 2, zone.AbsolutePosition.Y - Ui.gui.AbsolutePosition.Y + zone.AbsoluteSize.Y * 2 + 14
	elseif side == "right" then
		tutArrow.Text = "⬅"
		tutArrow.Position = UDim2.fromOffset(pos.X + size.X + 4 + bob, cy - 25)
		bx, by = pos.X + size.X + 62 + bob, cy - hgt / 2
	else
		tutArrow.Text = "➡"
		tutArrow.Position = UDim2.fromOffset(pos.X - 60 - bob, cy - 25)
		bx, by = pos.X - 62 - w - bob, cy - hgt / 2
	end
	local vp = workspace.CurrentCamera.ViewportSize
	bx = math.clamp(bx, 8, vp.X - w - 8)
	by = math.clamp(by, 8, vp.Y - hgt - 8)
	tutBubble.Position = UDim2.fromOffset(bx, by)
end

function Tutorial.SetData(d)
	if tutStep == nil or (d.tutorial or 0) > tutStep then
		tutStep = math.max(tutStep or 0, d.tutorial or Config.TutorialSteps)
	end
end

function Tutorial.Init(a)
	api = a
	RunService.RenderStepped:Connect(update)
end

return Tutorial
