-- Quests page: claim daily and weekly quest rewards and lifetime milestones. The server keeps
-- the quests (Main.server); this only draws data.quests / data.weekly / data.life and sends
-- ClaimQuest.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Ui = require(script.Parent:WaitForChild("Ui"))

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local new, text, button, corner, stroke, sound, toast =
	Ui.new, Ui.text, Ui.button, Ui.corner, Ui.stroke, Ui.sound, Ui.toast
local S = Ui.Sounds

local QuestsUi = {}

-- From Main.client (see QuestsUi.Init)
local api = {
	getData = function()
		return nil
	end,
	confetti = function(_) end,
}

local qPanel = Ui.panel("Quests", Color3.fromRGB(240, 180, 30), Vector2.new(660, 600))
local qTab = "daily"
local qTabButtons = {}
local qScroll = new("ScrollingFrame", {
	Size = UDim2.new(1, -20, 1, -172),
	Position = UDim2.fromOffset(10, 162),
	BackgroundTransparency = 1,
	ScrollBarThickness = 8,
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	CanvasSize = UDim2.new(),
	ZIndex = 21,
	Parent = qPanel.frame,
}, {
	new("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }),
	new("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 14), PaddingTop = UDim.new(0, 2) }),
})
local qInfo = text({
	Text = "",
	Size = UDim2.new(1, -40, 0, 22),
	Position = UDim2.fromOffset(24, 132),
	TextColor3 = Color3.fromRGB(200, 205, 225),
	TextXAlignment = Enum.TextXAlignment.Left,
	ZIndex = 21,
	Parent = qPanel.frame,
})
local qClaimAll = button(
	{ Size = UDim2.fromOffset(190, 48), Position = UDim2.new(1, -210, 0, 74), ZIndex = 21, Parent = qPanel.frame },
	"CLAIM ALL",
	Color3.fromRGB(90, 210, 100)
)
local qDot -- red dot on the side button when anything is ready to claim (made in Init)

local function shortNum(n: number): string
	return string.sub(Config.FormatMoney(n), 2)
end

local function rewardText(coins: number, cash: number): string
	if cash > 0 then
		return string.format("%d Coins  +  %s", coins, Config.FormatMoney(cash))
	end
	return string.format("%d Coins", coins)
end

local claiming = false
local function claim(kind, key)
	if claiming then
		return
	end
	claiming = true
	local ok, res = Remotes.ClaimQuest:InvokeServer(kind, key)
	claiming = false
	if ok and type(res) == "table" then
		sound(S.Sting, 0.6)
		api.confetti({ Color3.fromRGB(255, 220, 80), Color3.fromRGB(120, 255, 140), Color3.new(1, 1, 1) })
		toast("Claimed " .. rewardText(res.coins or 0, res.cash or 0), Color3.fromRGB(255, 220, 80))
	elseif type(res) == "string" then
		toast(res, Color3.fromRGB(255, 120, 120))
	end
end

-- One row: title, progress bar, reward and a claim button (state: "claim", "locked", "done")
local function questRow(order, title, value, goal, reward, state, onClaim, sub)
	local row = new("Frame", {
		Size = UDim2.new(1, 0, 0, 86),
		BackgroundColor3 = if state == "claim" then Color3.fromRGB(70, 65, 35) else Color3.fromRGB(45, 50, 75),
		LayoutOrder = order,
		ZIndex = 21,
		Parent = qScroll,
	}, { corner(14), stroke(2, if state == "claim" then Color3.fromRGB(255, 210, 60) else nil) })
	text({
		Text = title,
		Size = UDim2.new(1, -200, 0, 26),
		Position = UDim2.fromOffset(14, 8),
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 22,
		Parent = row,
	})
	local bar = new("Frame", {
		Size = UDim2.new(1, -200, 0, 18),
		Position = UDim2.fromOffset(14, 38),
		BackgroundColor3 = Color3.fromRGB(30, 34, 50),
		ZIndex = 22,
		Parent = row,
	}, { corner(9) })
	new("Frame", {
		Size = UDim2.fromScale(math.clamp(value / math.max(1, goal), 0, 1), 1),
		BackgroundColor3 = if state == "locked" then Color3.fromRGB(90, 200, 110) else Color3.fromRGB(255, 200, 60),
		ZIndex = 22,
		Parent = bar,
	}, { corner(9) })
	text({
		Text = string.format("%s / %s", shortNum(math.min(value, goal)), shortNum(goal)),
		Size = UDim2.fromScale(1, 1),
		ZIndex = 23,
		Parent = bar,
	})
	text({
		Text = (sub or "") .. reward,
		Size = UDim2.new(1, -200, 0, 20),
		Position = UDim2.fromOffset(14, 60),
		TextColor3 = Color3.fromRGB(255, 220, 120),
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 22,
		Parent = row,
	})
	local label = if state == "claim" then "CLAIM" elseif state == "done" then "CLAIMED" else "IN PROGRESS"
	local color = if state == "claim" then Color3.fromRGB(90, 210, 100) else Color3.fromRGB(95, 100, 120)
	local b = button(
		{ Size = UDim2.fromOffset(160, 54), Position = UDim2.new(1, -172, 0.5, -27), ZIndex = 22, Parent = row },
		label,
		color
	)
	b.Label.ZIndex = 23
	if state == "claim" then
		b.Activated:Connect(onClaim)
	else
		b.AutoButtonColor = false
	end
end

local function claimableCount(): number
	local n = 0
	local data = api.getData()
	for _, q in { data and data.quests, data and data.weekly } do
		for _, quest in q.list do
			if quest.done and not quest.claimed then
				n += 1
			end
		end
		if q.bonusReady then
			n += 1
		end
	end
	for _, t in (data and data.life or {}) do
		if t.ready then
			n += 1
		end
	end
	return n
end

function QuestsUi.Refresh()
	local ready = claimableCount()
	if qDot then
		qDot.Visible = ready > 0
	end
	local data = api.getData()
	if not data or not qPanel.frame.Visible then
		return
	end
	for _, c in qScroll:GetChildren() do
		if c:IsA("Frame") then
			c:Destroy()
		end
	end
	for id, b in qTabButtons do
		local st = b:FindFirstChildOfClass("UIStroke")
		st.Color = if id == qTab then Color3.new(1, 1, 1) else Color3.new(0, 0, 0)
		st.Thickness = if id == qTab then 4 else 3
	end
	qClaimAll.Visible = ready > 0
	qClaimAll.Label.Text = string.format("CLAIM ALL (%d)", ready)
	if qTab == "daily" or qTab == "weekly" then
		local q = if qTab == "daily" then data.quests else data.weekly
		local kind = qTab
		local left = math.max(0, (q.resetAt or 0) - os.time())
		qInfo.Text = if left >= 86400
			then string.format("New quests in %dd %dh", left // 86400, (left % 86400) // 3600)
			else string.format("New quests in %dh %02dm", left // 3600, (left % 3600) // 60)
		for i, quest in q.list do
			local state = if quest.claimed then "done" elseif quest.done then "claim" else "locked"
			questRow(i, quest.text, quest.progress, quest.goal, rewardText(q.coins, q.cash), state, function()
				claim(kind, i)
			end)
		end
		local doneCount = 0
		for _, quest in q.list do
			if quest.done then
				doneCount += 1
			end
		end
		local state = if q.bonusClaimed then "done" elseif q.bonusReady then "claim" else "locked"
		questRow(
			#q.list + 1,
			"Finish all " .. kind .. " quests",
			doneCount,
			#q.list,
			rewardText(q.bonusCoins, q.bonusCash or 0),
			state,
			function()
				claim(kind, "bonus")
			end,
			"BONUS  "
		)
	else
		qInfo.Text = "Milestones that never reset, not even when you rebirth"
		-- Ready ones first, then the closest to done
		local list = table.clone(data.life or {})
		table.sort(list, function(a, b)
			if a.ready ~= b.ready then
				return a.ready
			end
			local fa = if a.goal then a.value / a.goal else 2
			local fb = if b.goal then b.value / b.goal else 2
			return fa > fb
		end)
		for i, t in list do
			if t.goal then
				questRow(
					i,
					t.text,
					t.value,
					t.goal,
					rewardText(t.coins, t.cash),
					if t.ready then "claim" else "locked",
					function()
						claim("life", t.id)
					end,
					string.format("Goal %d / %d   ", t.tier + 1, t.tiers)
				)
			else
				questRow(i, t.text, t.value, t.value, "Every goal claimed!", "done", function() end)
			end
		end
	end
end

for i, tab in
	{
		{ "daily", "DAILY", Color3.fromRGB(60, 150, 255) },
		{ "weekly", "WEEKLY", Color3.fromRGB(240, 130, 40) },
		{ "life", "LIFETIME", Color3.fromRGB(170, 90, 230) },
	}
do
	local b = button({
		Size = UDim2.fromOffset(134, 48),
		Position = UDim2.fromOffset(20 + (i - 1) * 142, 74),
		ZIndex = 21,
		Parent = qPanel.frame,
	}, tab[2], tab[3])
	b.Label.ZIndex = 22
	qTabButtons[tab[1]] = b
	b.Activated:Connect(function()
		qTab = tab[1]
		QuestsUi.Refresh()
	end)
end
qClaimAll.Label.ZIndex = 22
qClaimAll.Activated:Connect(function()
	claim("all")
end)
-- a = { button = side menu button, tracker = top-right quest tracker frame,
--       confetti = function(colors), getData = function() -> snapshot }
function QuestsUi.Init(a)
	api = a
	qDot = new("Frame", {
		Size = UDim2.fromOffset(22, 22),
		Position = UDim2.new(1, -14, 0, -8),
		BackgroundColor3 = Color3.fromRGB(255, 50, 60),
		Visible = false,
		ZIndex = 5,
		Parent = a.button,
	}, { corner(11), stroke(2) })
	text({ Text = "!", Size = UDim2.fromScale(1, 1), ZIndex = 6, Parent = qDot })
	a.button.Activated:Connect(function()
		Ui.toggle(qPanel, QuestsUi.Refresh)
	end)
	-- The daily tracker at the top right opens the page too
	local opener = new("TextButton", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Text = "",
		ZIndex = 5,
		Parent = a.tracker,
	})
	opener.Activated:Connect(function()
		qTab = "daily"
		Ui.toggle(qPanel, QuestsUi.Refresh)
	end)
end

return QuestsUi
