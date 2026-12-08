-- Game-wide tuning. Everything balance-related lives here.
local Config = {}

-- Rarities, from most common to rarest.
Config.Rarities = {
	{ name = "Common", color = Color3.fromRGB(190, 190, 190), income = 1, scale = 1.5 },
	{ name = "Uncommon", color = Color3.fromRGB(90, 220, 90), income = 3, scale = 1.5 },
	{ name = "Rare", color = Color3.fromRGB(60, 150, 255), income = 9, scale = 1.55 },
	{ name = "Epic", color = Color3.fromRGB(180, 80, 255), income = 28, scale = 1.6 },
	{ name = "Legendary", color = Color3.fromRGB(255, 195, 40), income = 90, scale = 1.7 },
	{ name = "Mythic", color = Color3.fromRGB(255, 60, 100), income = 320, scale = 1.85 },
	{ name = "GOAT", color = Color3.fromRGB(0, 255, 230), income = 1500, scale = 2.1 },
}
Config.RarityIndex = {}
for i, r in Config.Rarities do
	Config.RarityIndex[r.name] = i
end

-- Pitch layout (studs). Kick line is at Z = 0, the pitch runs toward +Z.
Config.PitchWidth = 300
Config.PitchLength = 540
Config.ZoneLength = 75

-- Zones: farther = rarer. Weights are relative chances per rarity index.
Config.Zones = {
	{ name = "Sunday League", weights = { 80, 18, 2, 0, 0, 0, 0 } },
	{ name = "Lower Leagues", weights = { 45, 40, 14, 1, 0, 0, 0 } },
	{ name = "Pro Leagues", weights = { 0, 45, 40, 14, 1, 0, 0 } },
	{ name = "Top Flight", weights = { 0, 0, 50, 40, 9.5, 0.5, 0 } },
	{ name = "Champions", weights = { 0, 0, 0, 55, 38, 6.9, 0.1 } },
	{ name = "Ballon d'Or", weights = { 0, 0, 0, 20, 55, 24, 1 } },
	{ name = "GOAT Zone", weights = { 0, 0, 0, 0, 45, 47, 8 } },
}

-- Upgrades. cost(level) = base * growth ^ level, where level is the current level.
Config.Upgrades = {
	Power = {
		display = "Kick Power",
		desc = "Kick the ball farther",
		base = 50,
		growth = 2.0,
		max = 12,
	},
	Luck = {
		display = "Lucky Boots",
		desc = "Better odds of rare players",
		base = 120,
		growth = 2.3,
		max = 10,
	},
	Slots = {
		display = "Squad Size",
		desc = "More pads for players",
		base = 60,
		growth = 1.75,
		max = 14,
	},
}

Config.StartSlots = 6
Config.MaxSlots = 20
Config.SellMultiplier = 20 -- sell value = income per second * this
Config.GoldenChance = 0.04
Config.GoldenMultiplier = 3
Config.KickCooldown = 1.0
Config.RunnerSpeed = 75

function Config.MaxDistance(powerLevel: number): number
	return math.min(80 + 38 * powerLevel, Config.PitchLength - 15)
end

function Config.UpgradeCost(name: string, level: number): number
	local u = Config.Upgrades[name]
	return math.floor(u.base * u.growth ^ level)
end

function Config.ZoneForDistance(d: number): number
	return math.clamp(math.floor(d / Config.ZoneLength) + 1, 1, #Config.Zones)
end

function Config.SlotCount(slotLevel: number): number
	return math.min(Config.StartSlots + slotLevel, Config.MaxSlots)
end

-- Rarity weights for a zone after applying luck: each luck level makes rarer
-- tiers inside the zone more likely.
function Config.WeightsFor(zoneIndex: number, luckLevel: number)
	local base = Config.Zones[zoneIndex].weights
	local lowest = 1
	for i, w in base do
		if w > 0 then
			lowest = i
			break
		end
	end
	local out = {}
	for i, w in base do
		out[i] = w * (1 + 0.18 * luckLevel) ^ (i - lowest)
	end
	return out
end

function Config.FormatMoney(n: number): string
	n = math.floor(n)
	local suffixes = { "", "K", "M", "B", "T", "Qa", "Qi" }
	local i = 1
	local v = n
	while math.abs(v) >= 1000 and i < #suffixes do
		v /= 1000
		i += 1
	end
	if i == 1 then
		return "$" .. tostring(n)
	end
	local s = if v >= 100
		then string.format("%.0f", v)
		elseif v >= 10 then string.format("%.1f", v)
		else string.format("%.2f", v)
	return "$" .. s .. suffixes[i]
end

function Config.FormatRate(n: number): string
	if n < 100 and n % 1 ~= 0 then
		return string.format("$%.1f/s", n)
	end
	return Config.FormatMoney(n) .. "/s"
end

return Config
