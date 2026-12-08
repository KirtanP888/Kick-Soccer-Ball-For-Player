-- Game-wide tuning. Everything balance-related lives here.
local Config = {}

-- Rarities, from most common to rarest. minOvr: lowest overall that lands in this tier.
Config.Rarities = {
	{ name = "Common", color = Color3.fromRGB(190, 190, 190), income = 1, scale = 1.5, minOvr = 0 },
	{ name = "Uncommon", color = Color3.fromRGB(90, 220, 90), income = 2.5, scale = 1.5, minOvr = 65 },
	{ name = "Rare", color = Color3.fromRGB(60, 150, 255), income = 6, scale = 1.55, minOvr = 72 },
	{ name = "Epic", color = Color3.fromRGB(180, 80, 255), income = 15, scale = 1.6, minOvr = 78 },
	{ name = "Legendary", color = Color3.fromRGB(255, 195, 40), income = 45, scale = 1.7, minOvr = 83 },
	{ name = "Mythic", color = Color3.fromRGB(255, 60, 100), income = 150, scale = 1.85, minOvr = 87 },
	{ name = "Icon", color = Color3.fromRGB(255, 245, 200), income = 400, scale = 1.95, minOvr = 90 },
	{ name = "GOAT", color = Color3.fromRGB(0, 255, 230), income = 1000, scale = 2.1, minOvr = 99 },
}
Config.RarityIndex = {}
for i, r in Config.Rarities do
	Config.RarityIndex[r.name] = i
end

-- Pitch layout (studs). Kick line is at Z = 0, the pitch runs toward +Z.
Config.PitchWidth = 300
Config.PitchLength = 2600
Config.ZoneLength = 370

-- Zones: farther = rarer. Weights are percentage chances per rarity index
-- (Common, Uncommon, Rare, Epic, Legendary, Mythic, Icon, GOAT), before luck.
-- Tuned with .claude/plans/lunetest/economy.luau so a normal player finds their first
-- Legendary after about 2 hours, a Mythic after a few days of play, an Icon is about
-- 1 in a million kicks even in the GOAT Zone and one specific GOAT is 1 in 100M+.
Config.Zones = {
	{ name = "Sunday League", weights = { 93, 6.8, 0.2, 0, 0, 0, 0, 0 } },
	{ name = "Lower Leagues", weights = { 74, 23.5, 2.4, 0.1, 0, 0, 0, 0 } },
	{ name = "Pro Leagues", weights = { 52, 38, 9, 1, 0.006, 0, 0, 0 } },
	{ name = "Top Flight", weights = { 30, 45, 20.6, 4.3, 0.05, 0.0004, 0, 0 } },
	{ name = "Champions", weights = { 14, 42, 34, 9.75, 0.15, 0.0015, 0.00001, 0 } },
	{ name = "Ballon d'Or", weights = { 5, 33, 43, 18.7, 0.33, 0.0075, 0.00004, 0.0000002 } },
	{ name = "GOAT Zone", weights = { 0, 22, 48, 29.4, 0.6, 0.015, 0.0001, 0.000001 } },
}

-- Seconds the caught player stays a black silhouette while the odds roll up, per rarity.
Config.RevealHold = { 1.2, 1.5, 2.0, 2.6, 3.3, 4.0, 4.8, 6.0 }

-- Upgrades. cost(level) = base * growth ^ level, where level is the current level.
-- Luck has many small steps: max luck only doubles the chance of Epic and rarer.
Config.Upgrades = {
	Power = { display = "Kick Power", desc = "Kick the ball farther", base = 150, growth = 3.5, max = 12 },
	Luck = { display = "Lucky Boots", desc = "Better odds of Epic and rarer", base = 400, growth = 1.62, max = 20 },
	Slots = { display = "Squad Size", desc = "More pads for players", base = 200, growth = 2.0, max = 12 },
}

Config.StartSlots = 6
Config.MaxSlots = 20 -- 6 + 12 upgrades, +2 more with VIP
Config.SellMultiplier = 20 -- sell value = income per second * this
Config.GoldenChance = 0.03
Config.GoldenMultiplier = 3
Config.GoldenOvrBonus = 3
Config.KickCooldown = 1.0
Config.RunnerSpeed = 260
Config.BallRoll = 9 -- studs the kicked ball bounces and rolls past where it lands

-- Rebirth: resets cash, upgrades and squad for a permanent income boost.
Config.RebirthBase = 25000000
Config.RebirthGrowth = 4
Config.RebirthBonus = 0.5 -- +50% income per rebirth

function Config.RebirthCost(rebirths: number): number
	return math.floor(Config.RebirthBase * Config.RebirthGrowth ^ rebirths)
end

function Config.IncomeMultiplier(rebirths: number?): number
	return 1 + Config.RebirthBonus * (rebirths or 0)
end

-- Friendlies against AI clubs: cash plus a couple of Coins, no trophies.
Config.MatchOpponents = {
	{ name = "Sunday Strollers", ovr = 50, reward = 120, color = Color3.fromRGB(150, 150, 150) },
	{ name = "Pub Rovers FC", ovr = 57, reward = 400, color = Color3.fromRGB(120, 200, 120) },
	{ name = "Lower League Lads", ovr = 63, reward = 1500, color = Color3.fromRGB(90, 220, 90) },
	{ name = "Mid-Table Mediocrity", ovr = 69, reward = 6000, color = Color3.fromRGB(60, 150, 255) },
	{ name = "Europa Nights", ovr = 75, reward = 25000, color = Color3.fromRGB(180, 80, 255) },
	{ name = "Champions Elite", ovr = 80, reward = 100000, color = Color3.fromRGB(255, 195, 40) },
	{ name = "Galacticoz XI", ovr = 85, reward = 400000, color = Color3.fromRGB(255, 60, 100) },
	{ name = "All-Time Legends XI", ovr = 90, reward = 1600000, color = Color3.fromRGB(0, 255, 230) },
}
Config.MatchCooldown = 25
Config.MatchDuration = 26 -- seconds the match viewer plays for
Config.PvpRewardSeconds = 90 -- PvP winner gets this many seconds of the richer player's income
Config.YouthOvr = 40 -- filler when a squad has fewer than 11 players
Config.FriendlyWinCoins = 2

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

function Config.SlotCount(slotLevel: number, vip: boolean?): number
	return math.min(Config.StartSlots + slotLevel + (if vip then 2 else 0), Config.MaxSlots)
end

-- Luck multiplies the chance of every Epic-or-rarer tier. Each level adds LuckStep.
Config.LuckStep = 0.05
Config.LuckFromTier = 4 -- Epic
Config.LuckyBootsBonus = 0.25 -- game pass
Config.PotionBonus = 0.5 -- while a Luck Potion is active
Config.PotionSeconds = 15 * 60
Config.PotionMaxSeconds = 4 * 60 * 60

function Config.LuckMultiplier(luckLevel: number, boots: boolean?, potion: boolean?): number
	return 1
		+ Config.LuckStep * luckLevel
		+ (if boots then Config.LuckyBootsBonus else 0)
		+ (if potion then Config.PotionBonus else 0)
end

-- Rarity weights for a zone after luck. The extra chance for Epic and rarer is taken
-- from the zone's most common tier, so the total stays 100.
function Config.WeightsFor(zoneIndex: number, luckMult: number)
	local base = Config.Zones[zoneIndex].weights
	local out = {}
	local added = 0
	for i, w in base do
		if i >= Config.LuckFromTier then
			out[i] = w * luckMult
			added += out[i] - w
		else
			out[i] = w
		end
	end
	for i = 1, Config.LuckFromTier - 1 do
		if out[i] > 0 then
			local take = math.min(out[i], added)
			out[i] -= take
			added -= take
			if added <= 0 then
				break
			end
		end
	end
	return out
end

-- Golden players: a little more likely with luck.
function Config.GoldenChanceFor(luckMult: number): number
	return Config.GoldenChance * (1 + (luckMult - 1) * 0.5)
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
