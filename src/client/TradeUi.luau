-- Trading: pick a player in the server, send a request, then a trade window where both
-- sides put squad players on the table, press Ready and a countdown seals it. The server
-- (server/Trading.luau) decides everything; this only draws Remotes.TradeUpdate and sends
-- Remotes.Trade.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Roster = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Roster"))
local Ui = require(script.Parent:WaitForChild("Ui"))

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local new, text, button, corner, stroke, sound, toast =
	Ui.new, Ui.text, Ui.button, Ui.corner, Ui.stroke, Ui.sound, Ui.toast
local S = Ui.Sounds
local player = Players.LocalPlayer

local TradeUi = {}

local api = {
	getData = function()
		return nil
	end,
	confetti = function(_) end,
}

local GREEN = Color3.fromRGB(90, 210, 100)
local RED = Color3.fromRGB(230, 70, 70)
local GREY = Color3.fromRGB(120, 125, 145)
local GOLD = Color3.fromRGB(255, 200, 50)
local BLUE = Color3.fromRGB(60, 170, 230)

local function call(action, arg)
	local ok, res = Remotes.Trade:InvokeServer(action, arg)
	if type(res) == "string" then
		toast(res, if ok then Color3.fromRGB(120, 255, 140) else Color3.fromRGB(255, 120, 120))
	end
	return ok
end

local function money(n: number): string
	return Config.FormatMoney(n) .. "/s"
end

------------------------------------------------------------------------
-- Player list: who you can trade with
------------------------------------------------------------------------

local listPanel = Ui.panel("Trade", Color3.fromRGB(60, 170, 230), Vector2.new(520, 520))
text({
	Text = "Pick a player to send a trade request",
	Size = UDim2.new(1, -40, 0, 26),
	Position = UDim2.fromOffset(20, 76),
	TextColor3 = Color3.fromRGB(200, 205, 225),
	ZIndex = 21,
	Parent = listPanel.frame,
})
local listScroll = new("ScrollingFrame", {
	Size = UDim2.new(1, -20, 1, -124),
	Position = UDim2.fromOffset(10, 114),
	BackgroundTransparency = 1,
	ScrollBarThickness = 8,
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	CanvasSize = UDim2.new(),
	ZIndex = 21,
	Parent = listPanel.frame,
}, {
	new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
	new("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 14) }),
})

local function drawList()
	for _, c in listScroll:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
	local others = {}
	for _, p in Players:GetPlayers() do
		if p ~= player then
			table.insert(others, p)
		end
	end
	-- Trade Priority owners first, then by name
	local function star(p): boolean
		return p:GetAttribute("Pass_TradePriority") == true
	end
	table.sort(others, function(a, b)
		if star(a) ~= star(b) then
			return star(a)
		end
		return string.lower(a.DisplayName) < string.lower(b.DisplayName)
	end)
	if #others == 0 then
		text({
			Text = "Nobody else is in this server yet",
			Size = UDim2.new(1, 0, 0, 40),
			TextColor3 = GREY,
			ZIndex = 22,
			Parent = listScroll,
		})
		return
	end
	for i, p in others do
		local row = new("Frame", {
			Size = UDim2.new(1, 0, 0, 64),
			BackgroundColor3 = Color3.fromRGB(45, 50, 75),
			LayoutOrder = i,
			ZIndex = 21,
			Parent = listScroll,
		}, { corner(12) })
		if star(p) then
			row.BackgroundColor3 = Color3.fromRGB(92, 74, 28)
			stroke(2, GOLD).Parent = row
		end
		text({
			Text = (if star(p) then "⭐ " else "") .. p.DisplayName,
			TextColor3 = if star(p) then Color3.fromRGB(255, 225, 120) else Color3.new(1, 1, 1),
			Size = UDim2.new(1, -170, 0, 30),
			Position = UDim2.fromOffset(14, 6),
			TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = 22,
			Parent = row,
		})
		local income = p:GetAttribute("Income")
		text({
			Text = string.format("OVR %d  ·  %s", p:GetAttribute("TeamOvr") or 0, money(income or 0)),
			Size = UDim2.new(1, -170, 0, 20),
			Position = UDim2.fromOffset(14, 38),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = Color3.fromRGB(190, 200, 220),
			ZIndex = 22,
			Parent = row,
		})
		local send = button(
			{ Size = UDim2.fromOffset(140, 46), Position = UDim2.new(1, -150, 0, 9), ZIndex = 22, Parent = row },
			"REQUEST",
			GREEN
		)
		send.Activated:Connect(function()
			sound(S.Click, 0.6)
			call("request", p.UserId)
		end)
	end
end

------------------------------------------------------------------------
-- Incoming request popup
------------------------------------------------------------------------

local popup = new("Frame", {
	Size = UDim2.fromOffset(380, 150),
	AnchorPoint = Vector2.new(1, 1),
	Position = UDim2.new(1, -20, 1, -150),
	BackgroundColor3 = Color3.fromRGB(28, 32, 50),
	Visible = false,
	ZIndex = 46,
	Parent = Ui.gui,
}, { corner(18), stroke(4, Color3.fromRGB(60, 170, 230)) })
local popupText = text({
	Text = "",
	Size = UDim2.new(1, -30, 0, 50),
	Position = UDim2.fromOffset(15, 10),
	ZIndex = 47,
	Parent = popup,
})
local popupBar = new("Frame", {
	Size = UDim2.new(1, -30, 0, 6),
	Position = UDim2.fromOffset(15, 66),
	BackgroundColor3 = Color3.fromRGB(60, 170, 230),
	BorderSizePixel = 0,
	ZIndex = 47,
	Parent = popup,
}, { corner(3) })
local acceptB = button(
	{ Size = UDim2.new(0.5, -22, 0, 52), Position = UDim2.fromOffset(15, 84), ZIndex = 47, Parent = popup },
	"ACCEPT",
	GREEN
)
local declineB = button(
	{ Size = UDim2.new(0.5, -22, 0, 52), Position = UDim2.new(0.5, 7, 0, 84), ZIndex = 47, Parent = popup },
	"DECLINE",
	RED
)
-- Requests waiting for an answer: Trade Priority ones first, then oldest first. The popup
-- shows the front one; the rest wait behind it until they run out.
local queue = {} -- { from, fromId, time, expires, priority }
local shown = nil
local shownAt = 0
local popupTween = nil
local state = nil -- last "state" message while a trade is open

local function showNext()
	local now = os.clock()
	for i = #queue, 1, -1 do
		if queue[i].expires <= now then
			table.remove(queue, i)
		end
	end
	local first = if state then nil else queue[1]
	if first == shown then
		return
	end
	shown = first
	shownAt = now
	if popupTween then
		popupTween:Cancel()
	end
	popup.Visible = first ~= nil
	if not first then
		return
	end
	local color = if first.priority then GOLD else BLUE
	popupText.Text = (if first.priority then "⭐ " else "") .. first.from .. " wants to trade!"
	popupText.TextColor3 = if first.priority then Color3.fromRGB(255, 225, 120) else Color3.new(1, 1, 1)
	popupBar.BackgroundColor3 = color
	local edge = popup:FindFirstChildOfClass("UIStroke")
	if edge then
		edge.Color = color
	end
	local left = first.expires - now
	popupBar.Size = UDim2.new(left / first.time, -30 * left / first.time, 0, 6)
	popupTween = TweenService:Create(popupBar, TweenInfo.new(left, Enum.EasingStyle.Linear), {
		Size = UDim2.fromOffset(0, 6),
	})
	popupTween:Play()
	sound(S.Chime, 0.6)
end

local function addRequest(msg)
	for i = #queue, 1, -1 do
		if queue[i].fromId == msg.fromId then
			table.remove(queue, i)
		end
	end
	local time = msg.time or 20
	local req = {
		from = msg.from,
		fromId = msg.fromId,
		time = time,
		expires = os.clock() + time,
		priority = msg.priority == true,
	}
	local at = #queue + 1
	if req.priority then
		at = 1
		while queue[at] and queue[at].priority do
			at += 1
		end
	end
	table.insert(queue, at, req)
	showNext()
	task.delay(time + 0.1, showNext)
end

local function answer(action)
	-- A request that just slid in front isn't the one they were reaching for
	if not shown or os.clock() - shownAt < 0.4 then
		return
	end
	local req = table.remove(queue, 1)
	showNext()
	call(action, req.fromId)
end

acceptB.Activated:Connect(function()
	answer("accept")
end)
declineB.Activated:Connect(function()
	answer("decline")
end)

------------------------------------------------------------------------
-- Trade window
------------------------------------------------------------------------

local SIZE = Vector2.new(900, 620)
local win = Ui.panel("Trade", Color3.fromRGB(60, 170, 230), SIZE)
local frame = win.frame
local titleLabel = win.header:FindFirstChildOfClass("TextLabel")

local function column(x, title)
	local box = new("Frame", {
		Size = UDim2.new(0.5, -25, 0, 250),
		Position = UDim2.new(x, if x == 0 then 15 else 10, 0, 104),
		BackgroundColor3 = Color3.fromRGB(40, 45, 68),
		ZIndex = 21,
		Parent = frame,
	}, { corner(14) })
	local head = text({
		Text = title,
		Size = UDim2.new(1, -20, 0, 26),
		Position = UDim2.new(x, if x == 0 then 15 else 10, 0, 74),
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 21,
		Parent = frame,
	})
	head.Size = UDim2.new(0.5, -25, 0, 26)
	local grid = new("Frame", {
		Size = UDim2.new(1, -16, 1, -16),
		Position = UDim2.fromOffset(8, 8),
		BackgroundTransparency = 1,
		ZIndex = 21,
		Parent = box,
	}, {
		new("UIGridLayout", {
			CellSize = UDim2.fromOffset(100, 112),
			CellPadding = UDim2.fromOffset(6, 6),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
	return box, head, grid
end

local mineBox, mineHead, mineGrid = column(0, "YOUR OFFER")
local theirBox, theirHead, theirGrid = column(0.5, "THEIR OFFER")

local valueLabel = text({
	Text = "",
	Size = UDim2.new(1, -30, 0, 24),
	Position = UDim2.fromOffset(15, 362),
	TextColor3 = Color3.fromRGB(200, 205, 225),
	ZIndex = 21,
	Parent = frame,
})

text({
	Text = "YOUR SQUAD  (tap to add or remove)",
	Size = UDim2.new(1, -30, 0, 22),
	Position = UDim2.fromOffset(15, 392),
	TextXAlignment = Enum.TextXAlignment.Left,
	TextColor3 = Color3.fromRGB(200, 205, 225),
	ZIndex = 21,
	Parent = frame,
})
local squadScroll = new("ScrollingFrame", {
	Size = UDim2.new(1, -30, 0, 122),
	Position = UDim2.fromOffset(15, 418),
	BackgroundColor3 = Color3.fromRGB(40, 45, 68),
	ScrollBarThickness = 6,
	ScrollingDirection = Enum.ScrollingDirection.X,
	AutomaticCanvasSize = Enum.AutomaticSize.X,
	CanvasSize = UDim2.new(),
	ZIndex = 21,
	Parent = frame,
}, {
	corner(14),
	new("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		Padding = UDim.new(0, 6),
		SortOrder = Enum.SortOrder.LayoutOrder,
		VerticalAlignment = Enum.VerticalAlignment.Center,
	}),
	new("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }),
})

local readyB = button(
	{ Size = UDim2.fromOffset(240, 58), Position = UDim2.new(0.5, -250, 1, -70), ZIndex = 21, Parent = frame },
	"READY",
	GREEN
)
local cancelB = button(
	{ Size = UDim2.fromOffset(240, 58), Position = UDim2.new(0.5, 10, 1, -70), ZIndex = 21, Parent = frame },
	"CANCEL",
	RED
)
local statusLabel = text({
	Text = "",
	Size = UDim2.fromOffset(260, 44),
	Position = UDim2.new(0.5, -130, 0, 300),
	TextColor3 = Color3.fromRGB(255, 230, 90),
	Visible = false,
	ZIndex = 30,
	Parent = frame,
})

local myOffer = {} -- squad keys I've put up (kept in step with the server's)

local function rarityOf(i: number)
	return Config.Rarities[i] or Config.Rarities[1]
end

-- A player card: OVR badge, name, income. onTap: called when tapped (nil = not tappable)
local function playerCard(c, parent, order, onTap, picked)
	local r = rarityOf(c.rarity)
	local b = new("TextButton", {
		Size = UDim2.fromOffset(100, 112),
		BackgroundColor3 = if picked then Color3.fromRGB(70, 80, 60) else Color3.fromRGB(55, 60, 88),
		AutoButtonColor = onTap ~= nil,
		Text = "",
		LayoutOrder = order,
		ZIndex = 22,
		Parent = parent,
	}, { corner(10), stroke(3, if c.golden then Color3.fromRGB(255, 210, 60) else r.color) })
	Ui.ovrCard(c.ovr, r, UDim2.fromOffset(44, 30), b).Position = UDim2.fromOffset(28, 6)
	for _, d in b:GetDescendants() do
		if d:IsA("GuiObject") then
			d.ZIndex = 23
		end
	end
	text({
		Text = (if c.golden then "★ " else "") .. c.name,
		Size = UDim2.new(1, -8, 0, 36),
		Position = UDim2.fromOffset(4, 40),
		ZIndex = 23,
		Parent = b,
	})
	text({
		Text = money(c.income),
		Size = UDim2.new(1, -8, 0, 22),
		Position = UDim2.fromOffset(4, 82),
		TextColor3 = Color3.fromRGB(140, 255, 150),
		ZIndex = 23,
		Parent = b,
	})
	if picked then
		text({
			Text = "✓",
			Size = UDim2.fromOffset(24, 24),
			Position = UDim2.new(1, -26, 0, 2),
			TextColor3 = Color3.fromRGB(140, 255, 150),
			ZIndex = 24,
			Parent = b,
		})
	end
	if onTap then
		b.Activated:Connect(onTap)
	end
	return b
end

local function clear(holder)
	for _, c in holder:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
end

local function cardFor(pad: number, id: number, golden: boolean)
	local e = Roster.ById[id]
	if not e then
		return nil
	end
	return {
		key = tostring(pad),
		id = id,
		name = e.name,
		golden = golden,
		rarity = e.rarity,
		ovr = Roster.Ovr(id, golden),
		income = Roster.Income(id, golden),
	}
end

-- Offers still on their way to the server. Until it has answered them all, its messages
-- describe older picks, so quick taps would undo each other if myOffer followed them.
local sending = 0
local drawWindow

local function sendOffer()
	sending += 1
	call("offer", myOffer)
	sending -= 1
	if sending == 0 then
		drawWindow()
	end
end

local function toggleKey(key: string)
	local at = table.find(myOffer, key)
	if at then
		table.remove(myOffer, at)
	elseif state and #myOffer >= (state.max or 8) then
		toast("You can offer up to " .. (state.max or 8) .. " players", Color3.fromRGB(255, 160, 120))
		return
	else
		table.insert(myOffer, key)
	end
	sound(S.Click, 0.5)
	sendOffer()
end

function drawWindow()
	if not state then
		return
	end
	if titleLabel then
		titleLabel.Text = "Trading with " .. state.with
	end
	clear(mineGrid)
	clear(theirGrid)
	clear(squadScroll)
	local give, get = 0, 0
	if sending == 0 then
		myOffer = {}
		for _, c in state.mine do
			table.insert(myOffer, c.key)
		end
	end
	for i, c in state.mine do
		give += c.income
		playerCard(c, mineGrid, i, function()
			toggleKey(c.key)
		end, false)
	end
	for i, c in state.theirs do
		get += c.income
		playerCard(c, theirGrid, i, nil, false)
	end
	mineHead.Text = if state.ready then "YOUR OFFER  ✓ READY" else "YOUR OFFER"
	theirHead.Text = if state.theyReady then "THEIR OFFER  ✓ READY" else "THEIR OFFER"
	mineHead.TextColor3 = if state.ready then Color3.fromRGB(140, 255, 150) else Color3.new(1, 1, 1)
	theirHead.TextColor3 = if state.theyReady then Color3.fromRGB(140, 255, 150) else Color3.new(1, 1, 1)
	mineBox.BackgroundColor3 = if state.ready then Color3.fromRGB(40, 70, 50) else Color3.fromRGB(40, 45, 68)
	theirBox.BackgroundColor3 = if state.theyReady then Color3.fromRGB(40, 70, 50) else Color3.fromRGB(40, 45, 68)
	local diff = get - give
	valueLabel.Text = string.format(
		"You give %s   ·   You get %s   ·   %s%s",
		money(give),
		money(get),
		if diff >= 0 then "+" else "-",
		money(math.abs(diff))
	)
	valueLabel.TextColor3 = if diff > 0
		then Color3.fromRGB(140, 255, 150)
		elseif diff < 0 then Color3.fromRGB(255, 150, 140)
		else Color3.fromRGB(200, 205, 225)
	local data = api.getData()
	local squad = {}
	for _, s in (data and data.squad or {}) do
		local c = cardFor(s.pad, s.id, s.golden == true)
		if c then
			table.insert(squad, c)
		end
	end
	table.sort(squad, function(a, b)
		if a.ovr ~= b.ovr then
			return a.ovr > b.ovr
		end
		return a.key < b.key
	end)
	for i, c in squad do
		playerCard(c, squadScroll, i, function()
			toggleKey(c.key)
		end, table.find(myOffer, c.key) ~= nil)
	end
	local label = readyB:FindFirstChild("Label")
	if label then
		label.Text = if state.ready then "UNREADY" else "READY"
	end
	readyB.BackgroundColor3 = if state.ready then Color3.fromRGB(240, 170, 40) else GREEN
end

local countdownConn = nil
local function showCountdown(seconds: number?)
	if countdownConn then
		countdownConn:Disconnect()
		countdownConn = nil
	end
	if not seconds then
		statusLabel.Visible = false
		return
	end
	local endAt = os.clock() + seconds
	statusLabel.Visible = true
	local last = -1
	countdownConn = RunService.RenderStepped:Connect(function()
		local left = math.max(0, endAt - os.clock())
		local n = math.ceil(left)
		statusLabel.Text = if n > 0 then "TRADING IN " .. n .. "..." else "TRADING..."
		if n ~= last then
			last = n
			if n > 0 then
				sound(S.Click, 0.8, 1 + (3 - n) * 0.15)
			end
		end
	end)
end

readyB.Activated:Connect(function()
	if state then
		call("ready", not state.ready)
	end
end)
cancelB.Activated:Connect(function()
	if state then
		call("cancel")
	end
end)
-- The panel's X cancels the trade too (other panels opening only hide it)
local closeX = win.header:FindFirstChildOfClass("TextButton")
if closeX then
	closeX.Activated:Connect(function()
		if state then
			call("cancel")
		end
	end)
end

Remotes.TradeUpdate.OnClientEvent:Connect(function(msg)
	if type(msg) ~= "table" then
		return
	end
	if msg.kind == "request" then
		addRequest(msg)
	elseif msg.kind == "state" then
		local opening = state == nil
		state = msg
		if opening then
			showNext()
			listPanel.frame.Visible = false
			if not frame.Visible then
				Ui.toggle(win)
			end
			sound(S.Sting, 0.5)
		end
		showCountdown(msg.countdown)
		drawWindow()
	elseif msg.kind == "closed" then
		local was = state
		state = nil
		showCountdown(nil)
		showNext()
		if frame.Visible then
			frame.Visible = false
		end
		if was and msg.reason == "done" then
			sound(S.Fanfare, 0.6)
			api.confetti({ Color3.fromRGB(60, 170, 230), Color3.fromRGB(140, 255, 150), Color3.new(1, 1, 1) })
		end
	end
end)

-- deps: button (side button), getData, confetti
function TradeUi.Init(deps)
	api.getData = deps.getData or api.getData
	api.confetti = deps.confetti or api.confetti
	local opener = deps.button
	local function open()
		if state then
			Ui.toggle(win)
			drawWindow()
		else
			Ui.toggle(listPanel, drawList)
		end
		if frame.Visible or listPanel.frame.Visible then
			require(script.Parent:WaitForChild("FeatureTips")).Show("trading")
		end
	end
	opener.Activated:Connect(open)
	-- The Trading Hut by the kick line opens the same window
	game:GetService("ProximityPromptService").PromptTriggered:Connect(function(prompt)
		if prompt.Name == "TradeHutPrompt" then
			open()
		end
	end)
	Players.PlayerAdded:Connect(function()
		if listPanel.frame.Visible then
			drawList()
		end
	end)
	Players.PlayerRemoving:Connect(function(left)
		for i = #queue, 1, -1 do
			if queue[i].fromId == left.UserId then
				table.remove(queue, i)
			end
		end
		showNext()
		if listPanel.frame.Visible then
			task.defer(drawList)
		end
	end)
end

-- Main calls this when the squad changes (so the squad strip stays right mid-trade)
function TradeUi.Refresh()
	if state and frame.Visible then
		drawWindow()
	end
end

return TradeUi
