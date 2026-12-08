-- Match menu (AI clubs + challenge players), challenge popups and the 2D match viewer.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Roster = require(ReplicatedStorage.Shared.Roster)
local Ui = require(script.Parent.Ui)
local new, text, button = Ui.new, Ui.text, Ui.button

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local player = Players.LocalPlayer

local MatchUi = {}

local data = nil

------------------------------------------------------------------------
-- Menu
------------------------------------------------------------------------

local panel = Ui.panel("Matches", Color3.fromRGB(40, 170, 90), Vector2.new(760, 540))
local f = panel.frame

local teamCard = new("Frame", {
	Size = UDim2.fromOffset(250, 452),
	Position = UDim2.fromOffset(16, 76),
	BackgroundColor3 = Color3.fromRGB(45, 50, 75),
	ZIndex = 21,
	Parent = f,
}, { Ui.corner(14), Ui.stroke(2) })
text({
	Text = "YOUR BEST XI",
	Size = UDim2.new(1, -20, 0, 28),
	Position = UDim2.fromOffset(10, 8),
	ZIndex = 22,
	Parent = teamCard,
})
local teamOvrText = text({
	Text = "OVR 40",
	Size = UDim2.new(1, -20, 0, 40),
	Position = UDim2.fromOffset(10, 38),
	TextColor3 = Color3.fromRGB(255, 220, 90),
	ZIndex = 22,
	Parent = teamCard,
})
local xiList = new("Frame", {
	Size = UDim2.new(1, -20, 1, -92),
	Position = UDim2.fromOffset(10, 84),
	BackgroundTransparency = 1,
	ZIndex = 22,
	Parent = teamCard,
}, {
	new("UIListLayout", { Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder }),
})

local right = new("ScrollingFrame", {
	Size = UDim2.new(1, -298, 1, -92),
	Position = UDim2.fromOffset(282, 76),
	BackgroundTransparency = 1,
	ScrollBarThickness = 8,
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	CanvasSize = UDim2.new(),
	ZIndex = 21,
	Parent = f,
}, { new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }) })

local function request(kind, arg)
	local ok, msg = Remotes.MatchRequest:InvokeServer(kind, arg)
	if ok then
		if msg then
			Ui.toast(msg, Color3.fromRGB(140, 255, 160))
		end
		if kind == "ai" then
			Ui.closeAll()
		end
	else
		Ui.toast(msg or "Can't play right now", Color3.fromRGB(255, 120, 120))
	end
end

local function sectionTitle(str, order)
	text({
		Text = str,
		Size = UDim2.new(1, -10, 0, 28),
		TextXAlignment = Enum.TextXAlignment.Left,
		LayoutOrder = order,
		ZIndex = 22,
		Parent = right,
	})
end

local function oppRow(order, name, ovr, color, rewardText, btnLabel, onClick)
	local row = new("Frame", {
		Size = UDim2.new(1, -12, 0, 64),
		BackgroundColor3 = Color3.fromRGB(45, 50, 75),
		LayoutOrder = order,
		ZIndex = 22,
		Parent = right,
	}, { Ui.corner(12), Ui.stroke(2) })
	new("Frame", {
		Size = UDim2.fromOffset(10, 48),
		Position = UDim2.fromOffset(8, 8),
		BackgroundColor3 = color,
		ZIndex = 23,
		Parent = row,
	}, { Ui.corner(4) })
	text({
		Text = name,
		Size = UDim2.fromOffset(230, 30),
		Position = UDim2.fromOffset(26, 4),
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 23,
		Parent = row,
	})
	text({
		Text = rewardText,
		Size = UDim2.fromOffset(230, 22),
		Position = UDim2.fromOffset(26, 36),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = Color3.fromRGB(140, 255, 140),
		ZIndex = 23,
		Parent = row,
	})
	text({
		Text = "OVR " .. ovr,
		Size = UDim2.fromOffset(90, 30),
		Position = UDim2.new(1, -230, 0, 17),
		TextColor3 = Color3.fromRGB(255, 220, 90),
		ZIndex = 23,
		Parent = row,
	})
	local b = button(
		{ Size = UDim2.fromOffset(120, 48), Position = UDim2.new(1, -130, 0, 8), ZIndex = 23, Parent = row },
		btnLabel,
		Color3.fromRGB(60, 200, 80)
	)
	b.Activated:Connect(onClick)
	return row
end

local function rebuild()
	for _, c in right:GetChildren() do
		if not c:IsA("UIListLayout") then
			c:Destroy()
		end
	end
	for _, c in xiList:GetChildren() do
		if not c:IsA("UIListLayout") then
			c:Destroy()
		end
	end
	local myOvr = (data and data.teamOvr) or Config.YouthOvr
	teamOvrText.Text = "Team OVR " .. myOvr

	-- Best XI list
	local list = {}
	for _, s in (data and data.squad) or {} do
		table.insert(list, s)
	end
	table.sort(list, function(a, b)
		return Roster.Ovr(a.id, a.golden) > Roster.Ovr(b.id, b.golden)
	end)
	for i = 1, 11 do
		local s = list[i]
		local row = new(
			"Frame",
			{ Size = UDim2.new(1, 0, 0, 29), BackgroundTransparency = 1, LayoutOrder = i, ZIndex = 22, Parent = xiList }
		)
		if s then
			local e = Roster.ById[s.id]
			Ui.ovrCard(Roster.Ovr(s.id, s.golden), Config.Rarities[e.rarity], UDim2.fromOffset(38, 26), row).ZIndex = 23
			text({
				Text = e.name,
				Size = UDim2.new(1, -46, 0, 24),
				Position = UDim2.fromOffset(46, 2),
				TextXAlignment = Enum.TextXAlignment.Left,
				TextColor3 = if s.golden then Color3.fromRGB(255, 210, 60) else Color3.new(1, 1, 1),
				ZIndex = 23,
				Parent = row,
			})
		else
			text({
				Text = "Youth Kid (" .. Config.YouthOvr .. ")",
				Size = UDim2.new(1, 0, 0, 22),
				TextXAlignment = Enum.TextXAlignment.Left,
				TextColor3 = Color3.fromRGB(150, 150, 150),
				ZIndex = 23,
				Parent = row,
			})
		end
	end

	sectionTitle("VS AI CLUBS", 0)
	for i, opp in Config.MatchOpponents do
		local odds = if myOvr >= opp.ovr + 4 then "Easy" elseif myOvr >= opp.ovr - 3 then "Fair" else "Hard"
		oppRow(
			i,
			opp.name,
			opp.ovr,
			opp.color,
			"Win: " .. Config.FormatMoney(opp.reward) .. "  |  " .. odds,
			"PLAY",
			function()
				request("ai", i)
			end
		)
	end
	sectionTitle("CHALLENGE PLAYERS", 100)
	local any = false
	for _, p in Players:GetPlayers() do
		if p ~= player then
			any = true
			oppRow(
				100 + p.UserId % 1000,
				p.DisplayName .. " FC",
				p:GetAttribute("TeamOvr") or "?",
				Color3.fromRGB(255, 120, 60),
				"Winner takes the pot + 2 trophies",
				"CHALLENGE",
				function()
					request("challenge", p.UserId)
				end
			)
		end
	end
	if not any then
		text({
			Text = "No other players here yet. Invite a friend!",
			Size = UDim2.new(1, -10, 0, 24),
			TextColor3 = Color3.fromRGB(180, 180, 200),
			LayoutOrder = 101,
			ZIndex = 22,
			Parent = right,
		})
	end
end

function MatchUi.SetData(d)
	data = d
	if f.Visible then
		rebuild()
	end
end

function MatchUi.Toggle()
	Ui.toggle(panel, rebuild)
end

------------------------------------------------------------------------
-- Incoming challenge popup
------------------------------------------------------------------------

Remotes.ChallengeIncoming.OnClientEvent:Connect(function(fromName, fromUserId, ovr)
	local pop = new("Frame", {
		Size = UDim2.fromOffset(420, 150),
		Position = UDim2.new(0.5, -210, 0, -160),
		BackgroundColor3 = Color3.fromRGB(30, 34, 55),
		ZIndex = 45,
		Parent = Ui.gui,
	}, { Ui.corner(16), new("UIStroke", { Thickness = 4, Color = Color3.fromRGB(255, 140, 60) }) })
	text({
		Text = fromName .. " challenges you!",
		Size = UDim2.new(1, -20, 0, 36),
		Position = UDim2.fromOffset(10, 10),
		ZIndex = 46,
		Parent = pop,
	})
	text({
		Text = "Their team OVR: " .. tostring(ovr),
		Size = UDim2.new(1, -20, 0, 26),
		Position = UDim2.fromOffset(10, 48),
		TextColor3 = Color3.fromRGB(255, 220, 90),
		ZIndex = 46,
		Parent = pop,
	})
	local yes = button(
		{ Size = UDim2.fromOffset(180, 50), Position = UDim2.fromOffset(20, 88), ZIndex = 46, Parent = pop },
		"ACCEPT",
		Color3.fromRGB(60, 200, 80)
	)
	local no = button(
		{ Size = UDim2.fromOffset(180, 50), Position = UDim2.new(1, -200, 0, 88), ZIndex = 46, Parent = pop },
		"DECLINE",
		Color3.fromRGB(220, 70, 70)
	)
	TweenService:Create(pop, TweenInfo.new(0.4, Enum.EasingStyle.Back), { Position = UDim2.new(0.5, -210, 0, 70) })
		:Play()
	Ui.sound(Ui.Sounds.Click, 0.8)
	local answered = false
	local function answer(v)
		if answered then
			return
		end
		answered = true
		Remotes.ChallengeRespond:FireServer(fromUserId, v)
		pop:Destroy()
	end
	yes.Activated:Connect(function()
		answer(true)
	end)
	no.Activated:Connect(function()
		answer(false)
	end)
	task.delay(15, function()
		answer(false)
	end)
end)

------------------------------------------------------------------------
-- Match viewer
------------------------------------------------------------------------

-- Home attacks to the right. Order matches the server's slot order.
local FORMATION = {
	Vector2.new(0.68, 0.5), -- ST
	Vector2.new(0.62, 0.2), -- LW
	Vector2.new(0.62, 0.8), -- RW
	Vector2.new(0.52, 0.5), -- CAM
	Vector2.new(0.4, 0.32), -- CM
	Vector2.new(0.4, 0.68), -- CM
	Vector2.new(0.22, 0.38), -- CB
	Vector2.new(0.22, 0.62), -- CB
	Vector2.new(0.26, 0.14), -- LB
	Vector2.new(0.26, 0.86), -- RB
	Vector2.new(0.05, 0.5), -- GK
}

local overlay = new("Frame", {
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = Color3.fromRGB(10, 12, 22),
	BackgroundTransparency = 0.15,
	Visible = false,
	ZIndex = 60,
	Parent = Ui.gui,
})
local board = new("Frame", {
	Size = UDim2.fromOffset(720, 70),
	Position = UDim2.new(0.5, -360, 0, 50),
	BackgroundColor3 = Color3.fromRGB(25, 28, 45),
	ZIndex = 61,
	Parent = overlay,
}, { Ui.corner(16), Ui.stroke(3) })
local homeName = text({
	Text = "",
	Size = UDim2.fromOffset(250, 40),
	Position = UDim2.fromOffset(14, 15),
	TextXAlignment = Enum.TextXAlignment.Right,
	ZIndex = 62,
	Parent = board,
})
local scoreText = text({
	Text = "0 - 0",
	Size = UDim2.fromOffset(140, 50),
	Position = UDim2.new(0.5, -70, 0, 4),
	ZIndex = 62,
	Parent = board,
})
local awayName = text({
	Text = "",
	Size = UDim2.fromOffset(250, 40),
	Position = UDim2.new(1, -264, 0, 15),
	TextXAlignment = Enum.TextXAlignment.Left,
	ZIndex = 62,
	Parent = board,
})
local clock = text({
	Text = "0'",
	Size = UDim2.fromOffset(80, 18),
	Position = UDim2.new(0.5, -40, 1, -20),
	TextColor3 = Color3.fromRGB(255, 220, 90),
	ZIndex = 62,
	Parent = board,
})

local pitch = new("Frame", {
	Size = UDim2.new(0.9, 0, 1, -296),
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 132),
	BackgroundColor3 = Color3.fromRGB(60, 150, 60),
	ZIndex = 61,
	ClipsDescendants = true,
	Parent = overlay,
}, {
	Ui.corner(12),
	new("UIStroke", { Thickness = 4, Color = Color3.new(1, 1, 1) }),
	new("UIAspectRatioConstraint", { AspectRatio = 1.6 }),
})
for i = 0, 9 do
	if i % 2 == 0 then
		new("Frame", {
			Size = UDim2.fromScale(0.1, 1),
			Position = UDim2.fromScale(i / 10, 0),
			BackgroundColor3 = Color3.fromRGB(70, 165, 70),
			BorderSizePixel = 0,
			ZIndex = 61,
			Parent = pitch,
		})
	end
end
local LINE = Color3.fromRGB(235, 255, 235)
new("Frame", {
	Size = UDim2.new(0, 3, 1, 0),
	Position = UDim2.new(0.5, -1, 0, 0),
	BackgroundColor3 = LINE,
	BorderSizePixel = 0,
	ZIndex = 62,
	Parent = pitch,
})
new("Frame", {
	Size = UDim2.fromScale(0.16, 0.26),
	Position = UDim2.fromScale(0.42, 0.37),
	BackgroundTransparency = 1,
	ZIndex = 62,
	Parent = pitch,
}, {
	new("UICorner", { CornerRadius = UDim.new(1, 0) }),
	new("UIStroke", { Thickness = 3, Color = LINE }),
	new("UIAspectRatioConstraint", { AspectRatio = 1 }),
})
for _, x in { 0, 0.86 } do
	new("Frame", {
		Size = UDim2.fromScale(0.14, 0.5),
		Position = UDim2.fromScale(x, 0.25),
		BackgroundTransparency = 1,
		ZIndex = 62,
		Parent = pitch,
	}, { new("UIStroke", { Thickness = 3, Color = LINE }) })
	new("Frame", {
		Size = UDim2.fromScale(0.02, 0.24),
		Position = UDim2.fromScale(if x == 0 then 0 else 0.98, 0.38),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.3,
		ZIndex = 62,
		Parent = pitch,
	})
end

local feed = new("Frame", {
	Size = UDim2.new(0.62, 0, 0, 132),
	Position = UDim2.new(0.19, 0, 1, -150),
	BackgroundColor3 = Color3.fromRGB(25, 28, 45),
	ZIndex = 61,
	Parent = overlay,
}, {
	Ui.corner(12),
	Ui.stroke(2),
	new("UIListLayout", {
		Padding = UDim.new(0, 2),
		VerticalAlignment = Enum.VerticalAlignment.Bottom,
		SortOrder = Enum.SortOrder.LayoutOrder,
	}),
	new("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingBottom = UDim.new(0, 6) }),
})

local banner = text({
	Text = "",
	Size = UDim2.fromOffset(700, 110),
	Position = UDim2.new(0.5, -350, 0.4, -55),
	TextColor3 = Color3.fromRGB(255, 230, 80),
	ZIndex = 70,
	Visible = false,
	Parent = overlay,
})
local bannerScale = new("UIScale", { Parent = banner })
local resultText = text({
	Text = "",
	Size = UDim2.fromOffset(700, 40),
	Position = UDim2.new(0.5, -350, 0.4, 60),
	TextColor3 = Color3.fromRGB(140, 255, 140),
	ZIndex = 70,
	Visible = false,
	Parent = overlay,
})
local closeBtn = button({
	Size = UDim2.fromOffset(220, 60),
	Position = UDim2.new(0.5, -110, 0.4, 110),
	ZIndex = 70,
	Visible = false,
	Parent = overlay,
}, "CONTINUE", Color3.fromRGB(60, 200, 80))
closeBtn.Activated:Connect(function()
	overlay.Visible = false
end)

local feedOrder = 0
local function addFeed(str, color)
	feedOrder += 1
	text({
		Text = str,
		Size = UDim2.new(1, -16, 0, 22),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = color or Color3.new(1, 1, 1),
		LayoutOrder = feedOrder,
		ZIndex = 62,
		Parent = feed,
	})
	local lines = {}
	for _, c in feed:GetChildren() do
		if c:IsA("TextLabel") then
			table.insert(lines, c)
		end
	end
	table.sort(lines, function(a, b)
		return a.LayoutOrder < b.LayoutOrder
	end)
	for i = 1, #lines - 5 do
		lines[i]:Destroy()
	end
end

local function popBanner(str, color, hold)
	banner.Text = str
	banner.TextColor3 = color
	banner.Visible = true
	bannerScale.Scale = 0.2
	TweenService:Create(bannerScale, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	if hold then
		task.delay(hold, function()
			banner.Visible = false
		end)
	end
end

local function makeDot(color, number, size)
	local d = new("Frame", {
		Size = UDim2.fromOffset(size, size),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = color,
		ZIndex = 64,
		Parent = pitch,
	}, { new("UICorner", { CornerRadius = UDim.new(1, 0) }), new("UIStroke", { Thickness = 2 }) })
	if number then
		text({
			Text = tostring(number),
			Size = UDim2.fromScale(0.8, 0.8),
			Position = UDim2.fromScale(0.1, 0.1),
			ZIndex = 65,
			Parent = d,
		})
	end
	return d
end

local running = nil

local function play(packet)
	if running then
		running:Disconnect()
	end
	Ui.closeAll()
	for _, c in pitch:GetChildren() do
		if c.Name == "Dot" then
			c:Destroy()
		end
	end
	for _, c in feed:GetChildren() do
		if c:IsA("TextLabel") then
			c:Destroy()
		end
	end
	banner.Visible = false
	resultText.Visible = false
	closeBtn.Visible = false
	overlay.Visible = true

	local home, away = packet.home, packet.away
	local mine = packet.youAre
	local awayColor = away.color
	if
		(home.color.R - awayColor.R) ^ 2 + (home.color.G - awayColor.G) ^ 2 + (home.color.B - awayColor.B) ^ 2 < 0.05
	then
		awayColor = Color3.new(1, 1, 1)
	end
	homeName.Text = home.name .. " (" .. home.rating .. ")"
	awayName.Text = "(" .. away.rating .. ") " .. away.name
	homeName.TextColor3 = if mine == "home" then Color3.fromRGB(140, 255, 160) else Color3.new(1, 1, 1)
	awayName.TextColor3 = if mine == "away" then Color3.fromRGB(140, 255, 160) else Color3.new(1, 1, 1)
	scoreText.Text = "0 - 0"

	local dots = { home = {}, away = {} }
	for i, p in home.players do
		local d = makeDot(home.color, p.number, 26)
		d.Name = "Dot"
		dots.home[i] = d
	end
	for i, p in away.players do
		local d = makeDot(awayColor, p.number, 26)
		d.Name = "Dot"
		dots.away[i] = d
	end
	local ball = makeDot(Color3.new(1, 1, 1), nil, 14)
	ball.Name = "Dot"
	ball.ZIndex = 66

	local function basePos(side, i)
		local p = FORMATION[i]
		return if side == "home" then p else Vector2.new(1 - p.X, 1 - p.Y)
	end
	local function playerIndex(side, name)
		for i, p in packet[side].players do
			if p.name == name then
				return i
			end
		end
		return 1
	end

	local ballPos = Vector2.new(0.5, 0.5)
	local ballTarget = Vector2.new(0.5, 0.5)
	local push = { home = 0, away = 0 }
	local path = nil -- { points = {Vector2}, t0, dur }
	local nextPass = 0
	local nextEvent = 1
	local hg, ag = 0, 0
	local t0 = os.clock()
	local duration = packet.duration

	addFeed("Kick off! " .. home.name .. " vs " .. away.name, Color3.fromRGB(255, 220, 90))
	popBanner("KICK OFF!", Color3.new(1, 1, 1), 1.2)
	Ui.sound(Ui.Sounds.Whistle, 0.6)

	running = RunService.RenderStepped:Connect(function(dt)
		local el = os.clock() - t0
		local minute = math.min(90, el / duration * 90)
		clock.Text = math.floor(minute) .. "'"

		-- Fire events whose minute has come
		while packet.events[nextEvent] and packet.events[nextEvent].minute <= minute do
			local ev = packet.events[nextEvent]
			nextEvent += 1
			if ev.kind == "ht" then
				addFeed(ev.text, Color3.fromRGB(255, 220, 90))
				popBanner("HALF TIME", Color3.new(1, 1, 1), 1)
				Ui.sound(Ui.Sounds.Whistle, 0.6)
				task.delay(0.4, function()
					Ui.sound(Ui.Sounds.Whistle, 0.6)
				end)
			elseif ev.kind == "ft" then
				addFeed(ev.text, Color3.fromRGB(255, 220, 90))
			else
				local side = ev.side
				local other = if side == "home" then "away" else "home"
				local shooter = playerIndex(side, ev.shooter)
				local assist = playerIndex(side, ev.assist)
				local goalX = if side == "home" then 1.0 else 0.0
				local mid = basePos(side, 5)
				local target = Vector2.new(goalX, 0.5 + (math.random() - 0.5) * 0.2)
				if ev.kind == "miss" then
					target = Vector2.new(goalX, if math.random() < 0.5 then 0.25 else 0.75)
				elseif ev.kind == "save" then
					target = basePos(other, 11)
				end
				path = {
					points = { ballPos, mid, basePos(side, assist), basePos(side, shooter), target },
					t0 = os.clock(),
					dur = 1.4,
				}
				push[side] = 0.12
				push[other] = -0.05
				local yours = side == mine
				task.delay(1.4, function()
					if not overlay.Visible then
						return
					end
					if ev.kind == "goal" then
						hg, ag = ev.score[1], ev.score[2]
						scoreText.Text = hg .. " - " .. ag
						popBanner(
							"GOAL! " .. ev.shooter,
							if yours then Color3.fromRGB(120, 255, 140) else Color3.fromRGB(255, 110, 110),
							1.3
						)
						Ui.sound(Ui.Sounds.Kick, 0.7)
						if yours then
							Ui.sound(Ui.Sounds.Cheer, 0.6, 1, 3)
						else
							Ui.sound(Ui.Sounds.Groan, 0.5, 1, 2.5)
						end
						addFeed(
							ev.minute .. "' " .. ev.text,
							if yours then Color3.fromRGB(140, 255, 160) else Color3.fromRGB(255, 150, 150)
						)
					else
						addFeed(ev.minute .. "' " .. ev.text, Color3.fromRGB(220, 220, 240))
					end
					push.home, push.away = 0, 0
					path = nil
					ballTarget = Vector2.new(0.5, 0.5)
				end)
			end
		end

		-- Ball movement
		if path then
			local a = math.clamp((os.clock() - path.t0) / path.dur, 0, 1)
			local seg = a * (#path.points - 1)
			local i = math.min(math.floor(seg) + 1, #path.points - 1)
			local k = seg - (i - 1)
			ballPos = path.points[i]:Lerp(path.points[i + 1], k)
		else
			if os.clock() > nextPass then
				nextPass = os.clock() + 0.6 + math.random() * 0.6
				local side = if math.random() < 0.5 then "home" else "away"
				ballTarget = basePos(side, math.random(2, 10))
			end
			ballPos = ballPos:Lerp(ballTarget, math.min(1, dt * 4))
		end
		ball.Position = UDim2.fromScale(ballPos.X, ballPos.Y)

		-- Players drift around their spots and lean toward the ball
		local tt = os.clock()
		for _, side in { "home", "away" } do
			local dir = if side == "home" then 1 else -1
			for i, d in dots[side] do
				local b = basePos(side, i)
				local jitter = Vector2.new(math.sin(tt * 1.3 + i * 1.7), math.cos(tt * 1.1 + i * 2.3)) * 0.015
				local toBall = (ballPos - b) * (if i == 11 then 0.05 else 0.18)
				local p = b + jitter + toBall + Vector2.new(push[side] * dir * (if i == 11 then 0 else 1), 0)
				d.Position = UDim2.fromScale(math.clamp(p.X, 0.02, 0.98), math.clamp(p.Y, 0.04, 0.96))
			end
		end

		if el >= duration then
			running:Disconnect()
			running = nil
			local myGoals = if mine == "home" then hg else ag
			local theirGoals = if mine == "home" then ag else hg
			local verdict = if myGoals > theirGoals
				then "YOU WIN!"
				elseif myGoals == theirGoals then "DRAW"
				else "YOU LOSE"
			popBanner(
				"FULL TIME - " .. verdict,
				if myGoals > theirGoals
					then Color3.fromRGB(120, 255, 140)
					elseif myGoals == theirGoals then Color3.new(1, 1, 1)
					else Color3.fromRGB(255, 110, 110)
			)
			closeBtn.Visible = true
			for i = 0, 2 do
				task.delay(i * 0.35, function()
					Ui.sound(Ui.Sounds.Whistle, 0.6, if i == 2 then 0.9 else 1)
				end)
			end
			if myGoals > theirGoals then
				Ui.sound(Ui.Sounds.Fanfare, 0.5, 1, 5)
				Ui.sound(Ui.Sounds.Cheer, 0.5, 1, 4)
			end
		end
	end)
end

Remotes.MatchStart.OnClientEvent:Connect(play)

Remotes.MatchResult.OnClientEvent:Connect(function(str, amount, trophies)
	local msg = str
		.. "  +"
		.. Config.FormatMoney(amount)
		.. (if trophies > 0 then "  +" .. trophies .. " 🏆" else "")
	if overlay.Visible then
		resultText.Text = msg
		resultText.Visible = true
	end
	Ui.toast(msg, Color3.fromRGB(140, 255, 160))
end)

return MatchUi
