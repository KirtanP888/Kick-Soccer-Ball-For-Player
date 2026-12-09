-- Catch odds, opened from the Lucky Boots and Luck Potion rows in the Shop. Roblox requires
-- the real numbers to be on show before anyone buys a luck boost: for each zone this lists
-- the chance of every rarity right now and with the item, worked out with the same functions
-- the server rolls with (Config.WeightsFor, Config.GoldenChanceFor).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Roster = require(Shared:WaitForChild("Roster"))
local Ui = require(script.Parent:WaitForChild("Ui"))
local new, text, button, corner = Ui.new, Ui.text, Ui.button, Ui.corner

local OddsUi = {}

local ITEMS = {
	LuckyBoots = { name = "Lucky Boots", bonus = Config.LuckyBootsBonus },
	LuckPotion = { name = "Luck Potion", bonus = Config.PotionBonus },
}
local GREEN = Color3.fromRGB(120, 255, 150)
local SOFT = Color3.fromRGB(200, 210, 240)

local panel = Ui.panel("Catch odds", Color3.fromRGB(60, 190, 110), Vector2.new(700, 620))
local f = panel.frame

local zone = 1
local item = "LuckPotion"
local luck = 1 -- luck multiplier without this item
local active = false -- the item is already on
local draw

local zoneLabel = text({
	Size = UDim2.new(1, -160, 0, 36),
	Position = UDim2.fromOffset(80, 76),
	Text = "",
	ZIndex = 22,
	Parent = f,
})
for _, b in { { "<", UDim2.fromOffset(20, 72), -1 }, { ">", UDim2.new(1, -70, 0, 72), 1 } } do
	local arrow = button(
		{ Size = UDim2.fromOffset(50, 44), Position = b[2], ZIndex = 22, Parent = f },
		b[1],
		Color3.fromRGB(80, 90, 130)
	)
	arrow.Activated:Connect(function()
		zone = (zone - 1 + b[3]) % #Config.Zones + 1
		Ui.sound(Ui.Sounds.Click, 0.5)
		draw()
	end)
end

local rows = new("Frame", {
	Size = UDim2.new(1, -40, 0, 420),
	Position = UDim2.fromOffset(20, 126),
	BackgroundTransparency = 1,
	ZIndex = 21,
	Parent = f,
}, { new("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }) })
local note = text({
	Size = UDim2.new(1, -40, 0, 58),
	Position = UDim2.new(0, 20, 1, -68),
	Text = "",
	TextColor3 = SOFT,
	TextWrapped = true,
	ZIndex = 22,
	Parent = f,
})

-- Percentage with five digits from the first one that isn't zero: 17.5%, 0.0000000005%
function OddsUi.Percent(p: number): string
	if p <= 0 then
		return "0%"
	end
	local decimals = math.clamp(4 - math.floor(math.log10(p)), 0, 18)
	local s = string.format("%." .. decimals .. "f", p)
	if string.find(s, ".", 1, true) then
		s = string.gsub(string.gsub(s, "0+$", ""), "%.$", "")
	end
	return s .. "%"
end

-- Chance (in %) of every rarity in a zone, and of a catch being golden
function OddsUi.For(zoneIndex: number, luckMult: number): ({ number }, number)
	local weights = Config.WeightsFor(zoneIndex, luckMult)
	local total = 0
	for _, w in weights do
		total += w
	end
	local out = {}
	for i, w in weights do
		out[i] = w * 100 / total
	end
	return out, Config.GoldenChanceFor(luckMult) * 100
end

local function line(order, height, cells)
	local r = new("Frame", {
		Size = UDim2.new(1, 0, 0, height),
		BackgroundColor3 = Color3.fromRGB(45, 50, 75),
		BackgroundTransparency = if order == 0 then 1 else 0,
		LayoutOrder = order,
		ZIndex = 22,
		Parent = rows,
	}, { corner(10) })
	local x = { 0.02, 0.42, 0.71 }
	local w = { 0.38, 0.27, 0.27 }
	for i, c in cells do
		text({
			Text = c[1],
			TextColor3 = c[2],
			Size = UDim2.fromScale(w[i], 0.62),
			Position = UDim2.fromScale(x[i], 0.19),
			TextXAlignment = if i == 1 then Enum.TextXAlignment.Left else Enum.TextXAlignment.Center,
			ZIndex = 23,
			Parent = r,
		})
	end
end

function draw()
	for _, c in rows:GetChildren() do
		if c:IsA("Frame") then
			c:Destroy()
		end
	end
	local info = ITEMS[item]
	local white = Color3.new(1, 1, 1)
	zoneLabel.Text = Config.Zones[zone].name
	zoneLabel.TextColor3 = Config.Zones[zone].color
	local now, goldNow = OddsUi.For(zone, if active then luck + info.bonus else luck)
	local with, goldWith = OddsUi.For(zone, luck + info.bonus)
	line(0, 34, {
		{ "Rarity (players in it)", SOFT },
		{ "Your odds now", SOFT },
		{ if active then info.name .. " (on)" else "With " .. info.name, GREEN },
	})
	for i, r in Config.Rarities do
		line(i, 37, {
			{ string.format("%s (%d)", r.name, #Roster.ByRarity[i]), r.color },
			{ OddsUi.Percent(now[i]), white },
			{ OddsUi.Percent(with[i]), GREEN },
		})
	end
	line(#Config.Rarities + 1, 37, {
		{ "Golden (any catch)", Color3.fromRGB(255, 215, 80) },
		{ OddsUi.Percent(goldNow), white },
		{ OddsUi.Percent(goldWith), GREEN },
	})
	note.Text = "Every player in a rarity is equally likely: divide its odds by the number of players in it. "
		.. "Long runs without a good catch are cut short, so real odds are never lower than these. "
		.. "Probabilities are rounded; the total shown may not equal 100%."
end

-- which: "LuckyBoots" or "LuckPotion". data: the last snapshot from the server.
function OddsUi.Open(which: string, data)
	item = which
	active = if which == "LuckyBoots"
		then data ~= nil and data.passes.LuckyBoots == true
		else (game:GetService("Players").LocalPlayer:GetAttribute("Potion") or 0) > 0
	luck = (data and data.luckMult or 1) - (if active then ITEMS[which].bonus else 0)
	zone = data and data.bestZone or 1
	Ui.toggle(panel, draw)
end

return OddsUi
