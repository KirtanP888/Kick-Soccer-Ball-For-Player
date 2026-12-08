-- Game-wide tuning. Everything balance-related lives here.
local Config = {}

-- Rarities, from most common to rarest. minOvr: lowest overall that lands in this tier.
Config.Rarities = {
	{ name = "Common", color = Color3.fromRGB(190, 190, 190), income = 1, scale = 1.5, minOvr = 0 },
	{ name = "Uncommon", color = Color3.fromRGB(90, 220, 90), income = 3, scale = 1.5, minOvr = 65 },
	{ name = "Rare", color = Color3.fromRGB(60, 150, 255), income = 9, scale = 1.55, minOvr = 72 },
	{ name = "Epic", color = Color3.fromRGB(180, 80, 255), income = 28, scale = 1.6, minOvr = 78 },
	{ name = "Legendary", color = Color3.fromRGB(255, 195, 40), income = 90, scale = 1.7, minOvr = 83 },
	{ name = "Mythic", color = Color3.fromRGB(255, 60, 100), income = 320, scale = 1.85, minOvr = 87 },
	{ name = "Icon", color = Color3.fromRGB(255, 245, 200), income = 750, scale = 1.95, minOvr = 90 },
	{ name = "GOAT", color = Color3.fromRGB(0, 255, 230), income = 1600, scale = 2.1, minOvr = 99 },
}
Config.RarityIndex = {}
for i, r in Config.Rarities do
	Config.RarityIndex[r.name] = i
end

-- Pitch layout (studs). Kick line is at Z = 0, the pitch runs toward +Z.
Config.PitchWidth = 300
Config.PitchLength = 2600
Config.ZoneLength = 370

-- Zones: farther = rarer. Weights are percentage chances per rarity index.
-- A specific GOAT is roughly 1 in two million even in the GOAT Zone.
Config.Zones = {
	{ name = "Sunday League", weights = { 90, 9.5, 0.5, 0, 0, 0, 0, 0 } },
	{ name = "Lower Leagues", weights = { 62, 31, 6.5, 0.5, 0, 0, 0, 0 } },
	{ name = "Pro Leagues", weights = { 30, 45, 21, 3.8, 0.2, 0, 0, 0 } },
	{ name = "Top Flight", weights = { 5, 40, 40, 13, 1.9, 0.1, 0, 0 } },
	{ name = "Champions", weights = { 0, 15, 50, 28, 6, 0.97, 0.03, 0.00002 } },
	{ name = "Ballon d'Or", weights = { 0, 3, 35, 42, 17, 2.85, 0.15, 0.00005 } },
	{ name = "GOAT Zone", weights = { 0, 0, 10, 45, 36, 8.6, 0.4, 0.0001 } },
}

-- Seconds the caught player stays a black silhouette while the odds roll up, per rarity.
Config.RevealHold = { 1.2, 1.5, 2.0, 2.6, 3.3, 4.0, 4.8, 6.0 }

-- Upgrades. cost(level) = base * growth ^ level, where level is the current level.
Config.Upgrades = {
	Power = { display = "Kick Power", desc = "Kick the ball farther", base = 50, growth = 2.0, max = 12 },
	Luck = { display = "Lucky Boots", desc = "Better odds of rare players", base = 120, growth = 2.3, max = 10 },
	Slots = { display = "Squad Size", desc = "More pads for players", base = 60, growth = 1.75, max = 14 },
}

Config.StartSlots = 6
Config.MaxSlots = 20
Config.SellMultiplier = 20 -- sell value = income per second * this
Config.GoldenChance = 0.04
Config.GoldenMultiplier = 3
Config.GoldenOvrBonus = 3
Config.KickCooldown = 1.0
Config.RunnerSpeed = 260

-- Rebirth: resets cash, upgrades and squad for a permanent income boost.
Config.RebirthBase = 250000
Config.RebirthGrowth = 4
Config.RebirthBonus = 0.5 -- +50% income per rebirth

function Config.RebirthCost(rebirths: number): number
	return math.floor(Config.RebirthBase * Config.RebirthGrowth ^ rebirths)
end

function Config.IncomeMultiplier(rebirths: number?): number
	return 1 + Config.RebirthBonus * (rebirths or 0)
end

-- Matches against AI clubs. ovr = their team rating.
Config.MatchOpponents = {
	{ name = "Sunday Strollers", ovr = 50, reward = 150, color = Color3.fromRGB(150, 150, 150) },
	{ name = "Pub Rovers FC", ovr = 58, reward = 700, color = Color3.fromRGB(120, 200, 120) },
	{ name = "Lower League Lads", ovr = 65, reward = 3000, color = Color3.fromRGB(90, 220, 90) },
	{ name = "Mid-Table Mediocrity", ovr = 71, reward = 12000, color = Color3.fromRGB(60, 150, 255) },
	{ name = "Europa Nights", ovr = 77, reward = 50000, color = Color3.fromRGB(180, 80, 255) },
	{ name = "Champions Elite", ovr = 82, reward = 220000, color = Color3.fromRGB(255, 195, 40) },
	{ name = "Galacticoz XI", ovr = 87, reward = 1000000, color = Color3.fromRGB(255, 60, 100) },
	{ name = "All-Time Legends XI", ovr = 92, reward = 6000000, color = Color3.fromRGB(0, 255, 230) },
}
Config.MatchCooldown = 25
Config.MatchDuration = 26 -- seconds the match viewer plays for
Config.PvpRewardSeconds = 90 -- PvP winner gets this many seconds of the richer player's income
Config.YouthOvr = 40 -- filler when a squad has fewer than 11 players

function Config.MaxDistance(powerLevel: number): number
	return math.min(400 + 183 * powerLevel, Config.PitchLength - 15)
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

Config.LuckStep = 0.1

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
		out[i] = w * (1 + Config.LuckStep * luckLevel) ^ (i - lowest)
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

-- "1 in 1.2M" style odds text.
function Config.FormatOdds(n: number): string
	n = math.max(1, n)
	if n < 1000 then
		return "1 in " .. tostring(math.floor(n + 0.5))
	end
	local suffixes = { "K", "M", "B", "T" }
	local i = 0
	while n >= 1000 and i < #suffixes do
		n /= 1000
		i += 1
	end
	local fmt = if n >= 100 then "%.0f" elseif n >= 10 then "%.1f" else "%.2f"
	return "1 in " .. string.format(fmt, n) .. suffixes[i]
end

function Config.FormatRate(n: number): string
	if n < 100 and n % 1 ~= 0 then
		return string.format("$%.1f/s", n)
	end
	return Config.FormatMoney(n) .. "/s"
end

return Config
