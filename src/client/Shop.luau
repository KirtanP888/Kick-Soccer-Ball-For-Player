-- Shop panel: Passes (Robux game passes), Boosts (Robux products: potions, Cash, Coins)
-- and Cosmetics (bought with Coins, a few premium ones with Robux, some earned in Ranked).
-- Anything whose id is still 0 in Config.Monetization shows "Coming soon".
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Cosmetics = require(Shared:WaitForChild("Cosmetics"))
local Ui = require(script.Parent:WaitForChild("Ui"))
local OddsUi = require(script.Parent:WaitForChild("OddsUi"))
local new, text, button, corner, stroke = Ui.new, Ui.text, Ui.button, Ui.corner, Ui.stroke

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local player = Players.LocalPlayer

local Shop = {}

local data = nil
local onData = nil -- callback into Main when an action returns a new snapshot

local GREY = Color3.fromRGB(110, 110, 125)
local GREEN = Color3.fromRGB(60, 200, 80)
local ROBUX = Color3.fromRGB(40, 170, 90)
local GOLD = Color3.fromRGB(255, 200, 50)

local panel = Ui.panel("Shop", Color3.fromRGB(255, 120, 200), Vector2.new(800, 580))
local f = panel.frame
local coinsLabel = Ui.coinAmount({
	Text = "",
	Size = UDim2.fromOffset(200, 34),
	Position = UDim2.new(1, -270, 0, 15),
	TextColor3 = Color3.fromRGB(255, 225, 100),
	ZIndex = 22,
	Parent = panel.header,
})

local tabBar = new("Frame", {
	Size = UDim2.new(1, -30, 0, 46),
	Position = UDim2.fromOffset(15, 72),
	BackgroundTransparency = 1,
	ZIndex = 21,
	Parent = f,
}, {
	new("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		Padding = UDim.new(0, 8),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}),
})
local catBar = new("Frame", {
	Size = UDim2.new(1, -30, 0, 36),
	Position = UDim2.fromOffset(15, 124),
	BackgroundTransparency = 1,
	Visible = false,
	ZIndex = 21,
	Parent = f,
}, {
	new("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		Padding = UDim.new(0, 5),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}),
})
local list = new("ScrollingFrame", {
	Size = UDim2.new(1, -30, 1, -136),
	Position = UDim2.fromOffset(15, 124),
	BackgroundTransparency = 1,
	ScrollBarThickness = 8,
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	CanvasSize = UDim2.new(),
	ZIndex = 21,
	Parent = f,
})

local tab = "Passes"
local category = "ball"
local refresh -- forward

------------------------------------------------------------------------
-- Robux prices (read from Roblox once an id is set)
------------------------------------------------------------------------

local prices = {} -- [infoType .. id] = number | false
local function priceText(id: number, infoType: Enum.InfoType): string
	if id == 0 then
		return "Coming soon"
	end
	local key = tostring(infoType) .. id
	if prices[key] == nil then
		prices[key] = false
		-- Deferred: an instant answer would redraw the page while it's still being built
		task.defer(function()
			local ok, info = pcall(function()
				return MarketplaceService:GetProductInfo(id, infoType)
			end)
			if ok and info and info.PriceInRobux then
				prices[key] = info.PriceInRobux
				if f.Visible then
					refresh()
				end
			end
		end)
	end
	return if prices[key] then "R$ " .. prices[key] else "R$ ..."
end

local function promptPass(key)
	local pass = Config.Monetization.Passes[key]
	if pass.id == 0 then
		Ui.toast("Coming soon!", Color3.fromRGB(255, 200, 120))
		return
	end
	MarketplaceService:PromptGamePassPurchase(player, pass.id)
end

local function promptProduct(key)
	local p = Config.Monetization.Products[key]
	if p.id == 0 then
		Ui.toast("Coming soon!", Color3.fromRGB(255, 200, 120))
		return
	end
	MarketplaceService:PromptProductPurchase(player, p.id)
end

local function action(name, arg, value)
	local ok, res = Remotes.ShopAction:InvokeServer(name, arg, value)
	if ok then
		Ui.sound(Ui.Sounds.Click, 0.7, 1.4)
		if type(res) == "table" and onData then
			onData(res)
		end
	else
		Ui.sound(Ui.Sounds.Oof, 0.3)
		Ui.toast(res or "Can't do that", Color3.fromRGB(255, 120, 120))
	end
	return ok, res
end

------------------------------------------------------------------------
-- Building blocks
------------------------------------------------------------------------

local function clear(holder)
	for _, c in holder:GetChildren() do
		if not c:IsA("UIListLayout") and not c:IsA("UIGridLayout") and not c:IsA("UIPadding") then
			c:Destroy()
		end
	end
end

local function setLayout(kind)
	for _, c in list:GetChildren() do
		if c:IsA("UIListLayout") or c:IsA("UIGridLayout") or c:IsA("UIPadding") then
			c:Destroy()
		end
	end
	if kind == "grid" then
		new("UIGridLayout", {
			CellSize = UDim2.fromOffset(140, 170),
			CellPadding = UDim2.fromOffset(8, 8),
			SortOrder = Enum.SortOrder.LayoutOrder,
			Parent = list,
		})
		new("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4), Parent = list })
	else
		new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = list })
	end
end

-- One wide row: icon, title, description and a button on the right.
local function row(order, icon, title, desc, btnText, btnColor, onClick)
	local r = new("Frame", {
		Size = UDim2.new(1, -12, 0, 84),
		BackgroundColor3 = Color3.fromRGB(45, 50, 75),
		LayoutOrder = order,
		ZIndex = 22,
		Parent = list,
	}, { corner(14), stroke(2) })
	if icon == "coin" then
		Ui.coinIcon({ Size = UDim2.fromOffset(52, 52), Position = UDim2.fromOffset(16, 16), ZIndex = 23, Parent = r })
	else
		text({
			Text = icon,
			Size = UDim2.fromOffset(64, 64),
			Position = UDim2.fromOffset(10, 10),
			ZIndex = 23,
			Parent = r,
		})
	end
	text({
		Text = title,
		Size = UDim2.new(1, -290, 0, 34),
		Position = UDim2.fromOffset(84, 8),
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 23,
		Parent = r,
	})
	text({
		Name = "Desc",
		Text = desc,
		Size = UDim2.new(1, -290, 0, 26),
		Position = UDim2.fromOffset(84, 46),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = Color3.fromRGB(200, 210, 240),
		ZIndex = 23,
		Parent = r,
	})
	local b = button(
		{ Size = UDim2.fromOffset(180, 60), Position = UDim2.new(1, -192, 0.5, -30), ZIndex = 23, Parent = r },
		btnText,
		btnColor
	)
	if onClick then
		b.Activated:Connect(onClick)
	end
	return r, b
end

------------------------------------------------------------------------
-- Tabs
------------------------------------------------------------------------

local PASS_ICONS = { DoubleCash = "💰", LuckyBoots = "🍀", VIP = "👑", AutoKick = "🤖", TradePriority = "⭐" }
local PASS_ORDER = { "DoubleCash", "LuckyBoots", "VIP", "AutoKick", "TradePriority" }

-- Luck boosts change random catches, so their real odds have to be readable before buying
-- and some countries don't allow selling them (server/Shop.luau sets NoPaidLuck).
local LUCK_ITEMS = { LuckyBoots = true, LuckPotion = true }

local function noSale(key): boolean
	return LUCK_ITEMS[key] == true and player:GetAttribute("NoPaidLuck") ~= false
end

local function noSaleToast()
	Ui.toast("Sorry, this item is unavailable for players in your region", Color3.fromRGB(255, 200, 120))
end

local function oddsButton(r, key)
	-- Keep the description clear of the extra button
	r.Desc.Size = UDim2.new(1, -376, 0, 26)
	local b = button(
		{ Size = UDim2.fromOffset(84, 44), Position = UDim2.new(1, -284, 0.5, -22), ZIndex = 23, Parent = r },
		"ODDS",
		Color3.fromRGB(80, 160, 255)
	)
	b.Activated:Connect(function()
		OddsUi.Open(key, data)
	end)
end

local function buildPasses()
	setLayout("list")
	for i, key in PASS_ORDER do
		local pass = Config.Monetization.Passes[key]
		local owned = data and data.passes[key]
		local r
		if owned and key == "AutoKick" then
			local on = data.settings.autoKick
			row(
				i,
				PASS_ICONS[key],
				pass.name,
				pass.desc,
				if on then "AUTO: ON" else "AUTO: OFF",
				if on then GREEN else GREY,
				function()
					action("setting", "autoKick", not data.settings.autoKick)
					data.settings.autoKick = not data.settings.autoKick
					Shop.OnAutoKick(data.settings.autoKick)
					refresh()
				end
			)
		elseif owned then
			r = row(i, PASS_ICONS[key], pass.name, pass.desc, "OWNED", GREY)
		elseif noSale(key) then
			r = row(i, PASS_ICONS[key], pass.name, pass.desc, "UNAVAILABLE", GREY, noSaleToast)
		else
			r = row(
				i,
				PASS_ICONS[key],
				pass.name,
				pass.desc,
				priceText(pass.id, Enum.InfoType.GamePass),
				if pass.id == 0 then GREY else ROBUX,
				function()
					promptPass(key)
				end
			)
		end
		if LUCK_ITEMS[key] then
			oddsButton(r, key)
		end
	end
end

local BOOSTS = {
	{ "LuckPotion", "🧪" },
	{ "Cash15m", "💵" },
	{ "Cash1h", "💼" },
	{ "Cash4h", "🏦" },
	{ "Coins250", "coin" },
	{ "Coins1000", "👛" },
	{ "Coins3000", "🧰" },
}

local function boostDesc(p)
	if p.kind == "cash" then
		local income = player:GetAttribute("Income") or 0
		local amount = math.max(p.min, math.floor(income * p.seconds))
		local mins = p.seconds // 60
		return string.format(
			"%s now (%s of your income)",
			Config.FormatMoney(amount),
			if mins >= 60 then (mins // 60) .. "h" else mins .. " min"
		)
	elseif p.kind == "coins" then
		return Config.FormatCoins(p.amount) .. " to spend on cosmetics"
	end
	local left = player:GetAttribute("Potion") or 0
	return string.format(
		"+%d%% luck for 15 min. Stacks.%s",
		math.floor(Config.PotionBonus * 100),
		if left > 0 then string.format("  (%d:%02d left)", left // 60, left % 60) else ""
	)
end

local function buildBoosts()
	setLayout("list")
	for i, b in BOOSTS do
		local p = Config.Monetization.Products[b[1]]
		local shut = noSale(b[1])
		local r = row(
			i,
			b[2],
			p.name,
			boostDesc(p),
			if shut then "UNAVAILABLE" else priceText(p.id, Enum.InfoType.Product),
			if shut or p.id == 0 then GREY else ROBUX,
			function()
				if shut then
					noSaleToast()
				else
					promptProduct(b[1])
				end
			end
		)
		if LUCK_ITEMS[b[1]] then
			oddsButton(r, b[1])
		end
	end
end

-- Little preview of a cosmetic
local function swatch(item, parent)
	local holder = new("Frame", {
		Size = UDim2.fromOffset(84, 62),
		Position = UDim2.new(0.5, -42, 0, 8),
		BackgroundColor3 = Color3.fromRGB(30, 34, 52),
		ZIndex = 23,
		Parent = parent,
	}, { corner(10) })
	local cat = item.cat
	if cat == "ball" then
		local ball = new("Frame", {
			Size = UDim2.fromOffset(46, 46),
			Position = UDim2.new(0.5, -23, 0.5, -23),
			BackgroundColor3 = item.color,
			ZIndex = 24,
			Parent = holder,
		}, { new("UICorner", { CornerRadius = UDim.new(1, 0) }), stroke(2) })
		for _, pos in { UDim2.fromScale(0.35, 0.3), UDim2.fromScale(0.62, 0.55), UDim2.fromScale(0.25, 0.65) } do
			new("Frame", {
				Size = UDim2.fromOffset(10, 10),
				Position = pos,
				BackgroundColor3 = item.panel,
				ZIndex = 25,
				Parent = ball,
			}, { new("UICorner", { CornerRadius = UDim.new(1, 0) }) })
		end
		if item.rainbow then
			new("UIGradient", { Color = Cosmetics.Rainbow, Parent = ball })
		end
	elseif cat == "trail" then
		new("Frame", {
			Size = UDim2.new(0.85, 0, 0, 16),
			Position = UDim2.new(0.075, 0, 0.5, -8),
			BackgroundColor3 = Color3.new(1, 1, 1),
			ZIndex = 24,
			Parent = holder,
		}, {
			corner(8),
			new("UIGradient", {
				Color = item.colors,
				Transparency = NumberSequence.new(0, 0.6),
			}),
		})
	elseif cat == "tag" then
		local t = text({
			Text = "Name",
			Size = UDim2.fromScale(0.9, 0.6),
			Position = UDim2.fromScale(0.05, 0.2),
			TextColor3 = if item.gradient then Color3.new(1, 1, 1) else item.color,
			ZIndex = 24,
			Parent = holder,
		})
		if item.gradient then
			new("UIGradient", { Color = item.gradient, Parent = t })
		end
	elseif cat == "grass" then
		holder.BackgroundColor3 = item.base
		for i = 0, 3 do
			if item.pattern ~= "plain" then
				new("Frame", {
					Size = if item.pattern == "checks" then UDim2.fromScale(0.25, 0.5) else UDim2.fromScale(1, 0.125),
					Position = if item.pattern == "checks"
						then UDim2.fromScale(i * 0.25, (i % 2) * 0.5)
						else UDim2.fromScale(0, i * 0.25 + 0.06),
					BackgroundColor3 = item.accent,
					BorderSizePixel = 0,
					ZIndex = 24,
					Parent = holder,
				})
			end
		end
	else
		-- net, dugout, celebration: a colour block
		new("Frame", {
			Size = UDim2.fromScale(0.7, 0.7),
			Position = UDim2.fromScale(0.15, 0.15),
			BackgroundColor3 = item.color,
			ZIndex = 24,
			Parent = holder,
		}, { corner(8), stroke(2) })
	end
	return holder
end

local function owns(item)
	return item.default or (data and table.find(data.owned, item.id) ~= nil)
end

local function buildCosmetics()
	setLayout("grid")
	local items = Cosmetics.ByCategory[category]
	for i, item in items do
		local cell = new("Frame", {
			BackgroundColor3 = Color3.fromRGB(45, 50, 75),
			LayoutOrder = i,
			ZIndex = 22,
			Parent = list,
		}, { corner(12), stroke(2) })
		swatch(item, cell)
		text({
			Text = item.name,
			Size = UDim2.new(1, -10, 0, 24),
			Position = UDim2.fromOffset(5, 74),
			ZIndex = 23,
			Parent = cell,
		})
		local kind = Cosmetics.Kind(item)
		local equipped = data and data.equipped[item.cat] == item.id
		local label, color, onClick
		if equipped then
			label, color = "EQUIPPED", Color3.fromRGB(80, 160, 255)
		elseif owns(item) then
			label, color = "EQUIP", GREEN
			onClick = function()
				action("equip", item.id)
			end
		elseif kind == "coins" then
			local afford = data and data.coins >= item.price
			label, color = Config.FormatCoins(item.price), if afford then GOLD else Color3.fromRGB(150, 70, 70)
			onClick = function()
				local short = item.price - (data and data.coins or 0)
				if short > 0 then
					-- Say exactly how far off you are (Coins come from quests, matches, daily rewards)
					Ui.sound(Ui.Sounds.Oof, 0.3)
					Ui.toast(
						"You need "
							.. Config.FormatCoins(short)
							.. " more. Earn them in Quests, Matches and daily rewards!",
						Color3.fromRGB(255, 200, 120)
					)
					return
				end
				action("buy", item.id)
			end
		elseif kind == "robux" then
			local p = Config.Monetization.Products[item.product]
			label = priceText(p.id, Enum.InfoType.Product)
			color = if p.id == 0 then GREY else ROBUX
			onClick = function()
				promptProduct(item.product)
			end
		else
			local l = Config.TrophyLeagues[item.league]
			label, color = "Reach " .. l.icon, GREY
			onClick = function()
				Ui.toast("Reach " .. l.name .. " in Ranked to unlock this!", Config.TrophyLeagueColors[item.league])
			end
		end
		local b = button(
			{ Size = UDim2.new(1, -16, 0, 48), Position = UDim2.new(0, 8, 1, -56), ZIndex = 23, Parent = cell },
			label,
			color
		)
		if kind == "coins" and not equipped and not owns(item) then
			-- Price as a drawn coin + number (the label text is just the number)
			local l = b:FindFirstChild("Label")
			l.Text = Config.FormatCoinAmount(item.price)
			l.Size = UDim2.fromScale(0.6, 0.75)
			l.Position = UDim2.fromScale(0.35, 0.12)
			Ui.coinIcon({
				Size = UDim2.fromScale(0.6, 0.6),
				AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.fromScale(0.07, 0.5),
				SizeConstraint = Enum.SizeConstraint.RelativeYY,
				ZIndex = 24,
				Parent = b,
			})
		end
		if onClick then
			b.Activated:Connect(onClick)
		end
	end
end

local tabButtons = {}
local catButtons = {}

function refresh()
	if not f.Visible then
		return
	end
	coinsLabel.Text = Config.FormatCoinAmount(data and data.coins or 0)
	for name, b in tabButtons do
		local st = b:FindFirstChildOfClass("UIStroke")
		st.Color = if name == tab then Color3.new(1, 1, 1) else Color3.new(0, 0, 0)
		st.Thickness = if name == tab then 4 else 3
	end
	for id, b in catButtons do
		local st = b:FindFirstChildOfClass("UIStroke")
		st.Color = if id == category then Color3.new(1, 1, 1) else Color3.new(0, 0, 0)
		st.Thickness = if id == category then 4 else 3
	end
	catBar.Visible = tab == "Cosmetics"
	list.Position = UDim2.fromOffset(15, if tab == "Cosmetics" then 166 else 124)
	list.Size = UDim2.new(1, -30, 1, if tab == "Cosmetics" then -178 else -136)
	clear(list)
	if tab == "Passes" then
		buildPasses()
	elseif tab == "Boosts" then
		buildBoosts()
	else
		buildCosmetics()
	end
end

for i, name in { "Passes", "Boosts", "Cosmetics" } do
	local b = button(
		{ Size = UDim2.fromOffset(170, 44), LayoutOrder = i, ZIndex = 22, Parent = tabBar },
		name,
		Color3.fromRGB(255, 120, 200)
	)
	b.Activated:Connect(function()
		tab = name
		Ui.sound(Ui.Sounds.Click, 0.5)
		refresh()
	end)
	tabButtons[name] = b
end
for i, c in Cosmetics.Categories do
	local b = button(
		{ Size = UDim2.fromOffset(102, 34), LayoutOrder = i, ZIndex = 22, Parent = catBar },
		c.name,
		Color3.fromRGB(120, 110, 200)
	)
	b.Activated:Connect(function()
		category = c.id
		Ui.sound(Ui.Sounds.Click, 0.5)
		refresh()
	end)
	catButtons[c.id] = b
end

-- Keep timers and income-based prices fresh while open
task.spawn(function()
	while true do
		task.wait(1)
		if f.Visible and tab == "Boosts" then
			for _, c in list:GetChildren() do
				local b = c:IsA("Frame") and BOOSTS[c.LayoutOrder]
				local desc = b and c:FindFirstChild("Desc")
				if desc then
					desc.Text = boostDesc(Config.Monetization.Products[b[1]])
				end
			end
		end
	end
end)

function Shop.SetData(d)
	data = d
	refresh()
end

function Shop.SetHandler(fn)
	onData = fn
end

-- Main sets this to start/stop its auto-kick loop
function Shop.OnAutoKick(_on: boolean) end

function Shop.Toggle(startTab: string?)
	if startTab then
		tab = startTab
	end
	Ui.toggle(panel, refresh)
end

player:GetAttributeChangedSignal("NoPaidLuck"):Connect(function()
	refresh()
end)

-- Refresh after a Robux purchase changes ownership
MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(who, _, purchased)
	if who == player and purchased then
		task.delay(1, refresh)
	end
end)

return Shop
