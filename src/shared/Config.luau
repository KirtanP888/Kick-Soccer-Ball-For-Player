-- Game-wide tuning. Everything balance-related lives here.
local Config = {}

-- Rarities, from most common to rarest. minOvr: lowest overall that lands in this tier.
Config.Rarities = {
	{ name = "Common", color = Color3.fromRGB(190, 190, 190), income = 2.5, scale = 1.5, minOvr = 0 },
	{ name = "Uncommon", color = Color3.fromRGB(90, 220, 90), income = 6, scale = 1.5, minOvr = 65 },
	{ name = "Rare", color = Color3.fromRGB(60, 150, 255), income = 15, scale = 1.55, minOvr = 72 },
	{ name = "Epic", color = Color3.fromRGB(180, 80, 255), income = 40, scale = 1.6, minOvr = 78 },
	{ name = "Legendary", color = Color3.fromRGB(255, 195, 40), income = 250, scale = 1.7, minOvr = 83 },
	{ name = "Mythic", color = Color3.fromRGB(255, 60, 100), income = 1200, scale = 1.85, minOvr = 87 },
	{ name = "Icon", color = Color3.fromRGB(255, 245, 200), income = 5000, scale = 1.95, minOvr = 90 },
	{ name = "GOAT", color = Color3.fromRGB(0, 255, 230), income = 20000, scale = 2.1, minOvr = 99 },
}
Config.RarityIndex = {}
for i, r in Config.Rarities do
	Config.RarityIndex[r.name] = i
end

-- Pitch layout (studs). Kick line is at Z = 0, the pitch runs toward +Z.
Config.PitchWidth = 300
Config.PitchLength = 220000
-- Where each zone starts (studs past the kick line). Zones get longer the farther out
-- they are, so every Kick Power and Bouncy Ball level keeps paying off. Each zone is its
-- own stadium, from a Sunday park to the GOAT arena (shared/Stadium.luau).
Config.ZoneStarts = { 0, 400, 1200, 3000, 6500, 13000, 24000, 40000, 65000, 100000, 150000 }

-- Zones: farther = rarer. Weights are percentage chances per rarity index
-- (Common, Uncommon, Rare, Epic, Legendary, Mythic, Icon, GOAT), before luck.
-- Pure RNG: every tier can drop from the early zones, even Pessi on your very first kick
-- from the Sunday League, at absurdly low odds. Farther zones stop handing out Commons
-- and then Uncommons, and Legendaries and Mythics climb. Tuned with the economy sim
-- (.claude/plans/lunetest/economy.luau, KFP_FULL=1 for catches by play time): first
-- Legendary ~45 min, first Mythic ~7 h; from 3 h on Uncommons are ~5% of catches and
-- fading, Legendaries come a few times an hour and Mythics every few hours. With no
-- rebirths a player reaches the World Cup (7) after ~9 h and Club Legends (8) after
-- ~19 h; zones 9 to 11 need rebirths.
Config.Zones = {
	{
		name = "Sunday League",
		color = Color3.fromRGB(190, 190, 190),
		weights = { 80, 17.5, 2.49, 0.01, 0.00005, 0.000001, 0.00000002, 0.0000000005 },
	},
	{
		name = "Lower Leagues",
		color = Color3.fromRGB(90, 220, 90),
		weights = { 62, 32, 5.85, 0.15, 0.0004, 0.000005, 0.0000001, 0.000000002 },
	},
	{
		name = "Pro Leagues",
		color = Color3.fromRGB(60, 150, 255),
		weights = { 42, 40, 16, 1.98, 0.02, 0.00005, 0.0000005, 0.00000001 },
	},
	{
		name = "Top Flight",
		color = Color3.fromRGB(180, 80, 255),
		weights = { 20, 38, 33, 8.85, 0.15, 0.0005, 0.000002, 0.00000003 },
	},
	{
		name = "Champions",
		color = Color3.fromRGB(255, 195, 40),
		weights = { 6, 22, 50, 21.49, 0.5, 0.008, 0.00001, 0.0000001 },
	},
	{
		name = "Ballon d'Or",
		color = Color3.fromRGB(255, 60, 100),
		weights = { 1, 8, 54, 35.79, 1.15, 0.06, 0.00004, 0.0000002 },
	},
	{
		name = "World Cup",
		color = Color3.fromRGB(255, 245, 200),
		weights = { 0, 3, 50, 44.95, 1.9, 0.12, 0.00007, 0.0000004 },
	},
	{
		name = "Club Legends",
		color = Color3.fromRGB(255, 140, 40),
		weights = { 0, 1, 42, 53.95, 2.8, 0.2, 0.0001, 0.0000007 },
	},
	{
		name = "Hall of Fame",
		color = Color3.fromRGB(215, 165, 95),
		weights = { 0, 0, 33, 61.9, 4.6, 0.32, 0.00015, 0.000001 },
	},
	{
		name = "Dream Team",
		color = Color3.fromRGB(255, 90, 220),
		weights = { 0, 0, 22, 69.95, 7.4, 0.6, 0.00025, 0.0000016 },
	},
	{
		name = "GOAT Zone",
		color = Color3.fromRGB(0, 255, 230),
		weights = { 0, 0, 12, 75, 11.8, 1, 0.0004, 0.0000025 },
	},
}

-- A zone's signature colour (gates, zone bands, the power bar ticks)
function Config.ZoneColor(zone: number): Color3
	local z = Config.Zones[math.clamp(zone, 1, #Config.Zones)]
	return z.color
end

-- Seconds the caught player stays a black silhouette while the odds roll up, per rarity.
Config.RevealHold = { 1.6, 1.8, 2.3, 3.0, 3.7, 4.5, 5.3, 6.4 }
-- After the silhouette cracks open, the player knee-slides in for this long before they
-- celebrate and run home (client/Mystery.luau).
Config.RevealSlide = 1.1

-- A GOAT gets an entrance of their own between the odds and the result card
-- (client/GoatEntrance.luau). Seconds; the server waits this long before they celebrate.
Config.GoatEntrance = 13
-- They finish this far out in front of the goal (less when the kick was too short for it)
Config.GoatStage = 45
function Config.EntranceLength(entry): number
	return if entry and entry.rarity == #Config.Rarities then Config.GoatEntrance else 0
end

-- The goal each kick ends in (client/GoalFx.luau draws them). The server rolls one per kick
-- with these weights and sends its index with BallKicked.
Config.GoalStyles = {
	{ name = "Classic", weight = 30 },
	{ name = "Neon", weight = 20 },
	{ name = "Street", weight = 15 },
	{ name = "Retro", weight = 15 },
	{ name = "Ice", weight = 12 },
	{ name = "Golden", weight = 8 },
}

-- r in [0, 1) -> index into Config.GoalStyles
function Config.PickGoalStyle(r: number): number
	local total = 0
	for _, s in Config.GoalStyles do
		total += s.weight
	end
	local at = r * total
	for i, s in Config.GoalStyles do
		at -= s.weight
		if at < 0 then
			return i
		end
	end
	return #Config.GoalStyles
end

-- Upgrades. cost(level) = base * growth ^ level, where level is the current level.
-- key = the field in the player's save data. No level caps (max = nil): the effects below
-- have diminishing returns instead, so every level still helps. Squad Size is the one
-- exception: it fills the 9-seat bench behind your starting XI.
Config.UpgradeOrder = { "Power", "Luck", "Bounce", "Slots" }
Config.Upgrades = {
	Power = { key = "power", display = "Kick Power", desc = "Kick the ball farther", base = 100, growth = 1.41 },
	Luck = {
		key = "luck",
		display = "Lucky Boots",
		desc = "Better odds of every rarer player",
		base = 400,
		growth = 1.4,
	},
	Bounce = {
		key = "bounce",
		display = "Bouncy Ball",
		desc = "Bounces and rolls farther after landing",
		base = 200,
		growth = 1.41,
	},
	Slots = {
		key = "slots",
		display = "Squad Size",
		desc = "One more bench seat",
		base = 500,
		growth = 2.6,
		max = 9,
	},
}

Config.StartSlots = 11 -- a full starting XI from the first kick
Config.VipSlots = 2
Config.MaxSlots = 22 -- 11 + 9 Squad Size bench seats, +2 more with VIP
-- Upgrades that no longer exist. Levels found in old saves are refunded in cash.
Config.RemovedUpgrades = {
	scout = { base = 300, growth = 1.45 },
	sponsor = { base = 350, growth = 1.45 },
}
Config.SellMultiplier = 20 -- sell value = income per second * this
Config.GoldenChance = 0.03
-- Every footballer earns this much more than its rarity's base income above (a straight
-- 1.25x raise across the whole roster)
Config.PlayerIncomeBoost = 1.25
Config.GoldenMultiplier = 3
Config.GoldenOvrBonus = 3
Config.KickCooldown = 1.0
-- Aiming a kick left or right: full aim moves the landing this far sideways per stud of carry
Config.AimSpread = 0.2
Config.AimMaxStuds = 110
Config.RunnerSpeed = 260

-- Upgrade effects ------------------------------------------------------
Config.RollBase = 0.1 -- the ball bounces and rolls on 10% of its carry...
Config.RollExtra = 0.4 -- ...plus up to 40% more from Bouncy Ball...
Config.RollRate = 0.05 -- ...each level closing 5% of the remaining gap
Config.PerfectThreshold = 0.92 -- shot power at or above this is PERFECT
Config.PerfectBonus = 0.08 -- a PERFECT shot carries 8% farther

function Config.RollFraction(bounceLevel: number?): number
	return Config.RollBase + Config.RollExtra * (1 - (1 - Config.RollRate) ^ (bounceLevel or 0))
end

function Config.PerfectAt(): number
	return Config.PerfectThreshold
end

function Config.SellValueMultiplier(): number
	return Config.SellMultiplier
end

-- One kick. levels = the save data (power, bounce), meter = shot bar 0..1,
-- jitter = a random number 0..1 for how lively the bounces are.
-- carry = where it first lands, roll = how far it bounces and rolls on, total = where it
-- stops. The zone (and so the player you get) comes from where it stops.
function Config.Shot(levels, meter: number, jitter: number)
	local perfect = meter >= Config.PerfectAt()
	local bonus = if perfect then 1 + Config.PerfectBonus else 1
	local carry = math.max(10, Config.MaxDistance(levels.power) * meter * bonus)
	carry = math.min(carry, Config.PitchLength - 60)
	local roll = carry * Config.RollFraction(levels.bounce) * (0.8 + 0.4 * jitter)
	roll = math.max(4, math.min(roll, Config.PitchLength - 12 - carry))
	return carry, roll, carry + roll, perfect
end

-- Seconds in the air, and seconds bouncing and rolling after that.
-- A longer kick is a faster ball, not a longer wait: hang time grows up to ~500 studs (2.3 s)
-- and then barely moves, so a 150,000-stud GOAT Zone kick still lands in under 3 s. The
-- chase camera is carried along with the ball, so it reads as raw speed.
function Config.FlightTime(carry: number): number
	local l = math.log(1 + carry / 150)
	return 1.0 + 0.85 * math.min(l, 1.5) + 0.1 * math.max(0, l - 1.5)
end

function Config.FlightHeight(carry: number): number
	return 14 + 90 * math.log(1 + carry / 300)
end

function Config.RollTime(carry: number, roll: number): number
	-- Leaves the first bounce at the speed it landed, then slows down evenly
	local landSpeed = carry / Config.FlightTime(carry)
	return math.clamp(2 * roll / math.max(landSpeed, 1), 0.7, 1.5)
end

-- Rebirth: resets cash, upgrades and squad for a permanent income boost.
Config.RebirthBase = 50000000
Config.RebirthGrowth = 4
Config.RebirthBonus = 1 -- +100% income per rebirth

function Config.RebirthCost(rebirths: number): number
	return math.floor(Config.RebirthBase * Config.RebirthGrowth ^ rebirths)
end

function Config.IncomeMultiplier(rebirths: number?): number
	return 1 + Config.RebirthBonus * (rebirths or 0)
end

-- Club Level: every upgrade level you've bought (Power, Luck, Bounce, Squad Size) raises
-- your squad's income once you're past the first ClubLevelFree levels. The bonus grows with
-- the square of the levels past that, so the early game is untouched but the late game
-- reaches tens of thousands per second and up. It resets with your upgrades on rebirth.
Config.ClubLevelFree = 30
Config.ClubLevelScale = 30 -- this many levels past the free ones doubles income; x5 at twice it

function Config.ClubLevel(data): number
	local total = 0
	for _, name in Config.UpgradeOrder do
		total += (data and data[Config.Upgrades[name].key]) or 0
	end
	return total
end

function Config.ClubIncomeMultiplier(data): number
	local over = math.max(0, Config.ClubLevel(data) - Config.ClubLevelFree)
	return 1 + (over / Config.ClubLevelScale) ^ 2
end

-- Early hook: on these lifetime kicks the catch is at least this rarity, so every new
-- player gets a decent squad member or two in their first minutes.
Config.StarterPulls = {
	[3] = "Rare",
	[8] = "Rare",
	[60] = "Epic",
}

-- Minimum rarity index for the given lifetime kick number, or nil
function Config.StarterPull(kickNumber: number): number?
	local name = Config.StarterPulls[kickNumber]
	return name and Config.RarityIndex[name]
end

-- Pity timers: after this many kicks in a row without the rarity (or better), the next
-- catch is guaranteed it. Never shown to players: it should feel like luck.
Config.Pity = {
	{ rarity = "Rare", kicks = 10, key = "pityRare" },
	{ rarity = "Epic", kicks = 60, key = "pity" },
}

-- First-time tutorial: number of steps (saved per player as data.tutorial)
Config.TutorialSteps = 6

-- Short tips the first time each feature is opened (client/FeatureTips.luau). Seen tips
-- are saved per player as data.tips[name] = true. Keep each to three short lines.
Config.FeatureTips = {
	training = {
		title = "TRAINING GROUND",
		lines = {
			"Pick a shot type, then aim at the goal.",
			"Stop the power bar in the sweet spot. Top corners pay double!",
			"Every goal earns cash. Balls come back over time: upgrade for more.",
		},
	},
	trading = {
		title = "TRADING",
		lines = {
			"Pick someone in the server and send them a trade request.",
			"You both put squad players on the table.",
			"Happy with the deal? Press Ready. The countdown seals it.",
		},
	},
	matches = {
		title = "MATCHES",
		lines = {
			"Your squad plays for you: the better your players, the higher your team OVR.",
			"Ranked plays real squads from any server. Win trophies for bonus income!",
			"Beat AI clubs for cash: a club at your level pays far more than an easy one.",
		},
	},
}

-- Offline earnings: your squad keeps playing while you're away, at a reduced rate.
Config.OfflineRate = 0.25 -- share of normal income earned while offline
Config.OfflineMaxSeconds = 8 * 3600
Config.OfflineMinSeconds = 120

-- Daily quests: three a day, picked per player, reset at midnight UTC.
-- goal(info) gets { reach = studs of a full kick } so goals grow with the player.
-- Rewards: Coins plus cash worth `cashSeconds` of your income (at least `cashMin`).
Config.Quests = {
	kick = {
		text = "Kick the ball %d times",
		goal = function()
			return 40
		end,
	},
	rare = {
		text = "Catch %d Rare or better players",
		goal = function()
			return 6
		end,
	},
	new = {
		text = "Catch %d players you've never had",
		goal = function()
			return 5
		end,
	},
	distance = {
		text = "Kick a total of %s studs",
		goal = function(info)
			-- About 30 good kicks' worth, rounded to a tidy number
			local raw = math.max(5000, info.reach * 30)
			local mag = 10 ^ math.floor(math.log10(raw))
			return math.floor(raw / mag + 0.5) * mag
		end,
		studs = true,
	},
	win = {
		text = "Win %d matches",
		goal = function()
			return 2
		end,
	},
	far = {
		text = "Catch %d players in Zone 3 or farther",
		goal = function()
			return 15
		end,
	},
}
Config.QuestKinds = { "kick", "rare", "new", "distance", "win", "far" }
Config.QuestsPerDay = 3
Config.QuestCoins = 10
Config.QuestCashSeconds = 600
Config.QuestCashMin = 2000
Config.QuestAllBonusCoins = 20
Config.QuestAllBonusSeconds = 900 -- the bonus for finishing all three pays cash too

local function pickQuests(kinds: { string }, count: number, seed: number): { string }
	local r = Random.new(seed)
	local pool = table.clone(kinds)
	local out = {}
	for _ = 1, count do
		local i = r:NextInteger(1, #pool)
		table.insert(out, table.remove(pool, i))
	end
	return out
end

-- The three quest kinds for a player on a day (the same every time it's asked)
function Config.QuestsFor(userId: number, day: number): { string }
	return pickQuests(Config.QuestKinds, Config.QuestsPerDay, (userId % 1000003) * 7919 + day)
end

-- Weekly quests: four bigger ones a week, picked per player, reset Monday 00:00 UTC.
Config.WeeklyQuests = {
	kick = {
		text = "Kick the ball %d times",
		goal = function()
			return 300
		end,
	},
	rare = {
		text = "Catch %d Rare or better players",
		goal = function()
			return 50
		end,
	},
	epic = {
		text = "Catch %d Epic or better players",
		goal = function()
			return 8
		end,
	},
	new = {
		text = "Catch %d players you've never had",
		goal = function()
			return 75
		end,
	},
	distance = {
		text = "Kick a total of %s studs",
		goal = function(info)
			return Config.Quests.distance.goal({ reach = info.reach * 8 })
		end,
		studs = true,
	},
	win = {
		text = "Win %d matches",
		goal = function()
			return 12
		end,
	},
	ranked = {
		text = "Play %d ranked matches",
		goal = function()
			return 10
		end,
	},
	goals = {
		text = "Score %d training goals",
		goal = function()
			return 40
		end,
	},
	daily = {
		text = "Finish %d daily quests",
		goal = function()
			return 10
		end,
	},
}
Config.WeeklyQuestKinds = { "kick", "rare", "epic", "new", "distance", "win", "ranked", "goals", "daily" }
Config.QuestsPerWeek = 4

function Config.WeeklyQuestsFor(userId: number, week: number): { string }
	return pickQuests(Config.WeeklyQuestKinds, Config.QuestsPerWeek, (userId % 1000003) * 6101 + week)
end

-- Both quest sets in one shape, so the server runs them with the same code.
-- field: where the set lives in the save data. period / endsAt: which day or week it is, and
-- the os.time() it ends. Each quest pays coins + cash worth cashSeconds of income (at least
-- cashMin); finishing the whole set pays the bonus on top.
Config.QuestSets = {
	daily = {
		field = "quests",
		title = "QUEST COMPLETE! ",
		defs = Config.Quests,
		count = Config.QuestsPerDay,
		kindsFor = Config.QuestsFor,
		period = function(now: number): number
			return now // 86400
		end,
		endsAt = function(day: number): number
			return (day + 1) * 86400
		end,
		coins = Config.QuestCoins,
		cashSeconds = Config.QuestCashSeconds,
		cashMin = Config.QuestCashMin,
		bonusCoins = Config.QuestAllBonusCoins,
		bonusSeconds = Config.QuestAllBonusSeconds,
	},
	weekly = {
		field = "weekly",
		title = "WEEKLY QUEST COMPLETE! ",
		defs = Config.WeeklyQuests,
		count = Config.QuestsPerWeek,
		kindsFor = Config.WeeklyQuestsFor,
		-- 1 January 1970 was a Thursday, so shift by 3 days to turn over on Mondays
		period = function(now: number): number
			return (now // 86400 + 3) // 7
		end,
		endsAt = function(week: number): number
			return ((week + 1) * 7 - 3) * 86400
		end,
		coins = 50,
		cashSeconds = 30 * 60,
		cashMin = 15000,
		bonusCoins = 150,
		bonusSeconds = 60 * 60,
	},
}

-- Career titles earned by rebirthing, shown over your head. Past the last one the GOAT
-- just keeps counting.
Config.RebirthTitles = {
	{ name = "Academy Kid", color = Color3.fromRGB(200, 200, 200) },
	{ name = "Bench Warmer", color = Color3.fromRGB(170, 220, 170) },
	{ name = "Squad Player", color = Color3.fromRGB(120, 220, 120) },
	{ name = "Regular Starter", color = Color3.fromRGB(90, 200, 255) },
	{ name = "Fan Favourite", color = Color3.fromRGB(80, 160, 255) },
	{ name = "Club Captain", color = Color3.fromRGB(170, 110, 255) },
	{ name = "Derby Hero", color = Color3.fromRGB(220, 90, 255) },
	{ name = "Golden Boot", color = Color3.fromRGB(255, 205, 60) },
	{ name = "Treble Winner", color = Color3.fromRGB(255, 160, 40) },
	{ name = "Club Legend", color = Color3.fromRGB(255, 110, 60) },
	{ name = "Hall of Famer", color = Color3.fromRGB(255, 70, 90) },
	{ name = "Living Legend", color = Color3.fromRGB(255, 60, 200) },
	{ name = "The GOAT", color = Color3.fromRGB(0, 255, 230) },
}

-- Title for a number of rebirths: (name, color)
function Config.RebirthTitle(rebirths: number?): (string, Color3)
	local n = (rebirths or 0) + 1
	local list = Config.RebirthTitles
	if n <= #list then
		return list[n].name, list[n].color
	end
	local last = list[#list]
	return string.format("%s #%d", last.name, n - #list + 1), last.color
end

-- Friendlies against AI clubs: cash plus a couple of Coins, no trophies. `reward` is the
-- least a win pays; see Config.MatchWinCash for the share that grows with your income.
Config.MatchOpponents = {
	{ name = "Sunday Strollers", ovr = 50, reward = 240, color = Color3.fromRGB(150, 150, 150) },
	{ name = "Pub Rovers FC", ovr = 57, reward = 800, color = Color3.fromRGB(120, 200, 120) },
	{ name = "Lower League Lads", ovr = 63, reward = 3000, color = Color3.fromRGB(90, 220, 90) },
	{ name = "Mid-Table Mediocrity", ovr = 69, reward = 12000, color = Color3.fromRGB(60, 150, 255) },
	{ name = "Europa Nights", ovr = 75, reward = 50000, color = Color3.fromRGB(180, 80, 255) },
	{ name = "Champions Elite", ovr = 80, reward = 200000, color = Color3.fromRGB(255, 195, 40) },
	{ name = "Galacticoz XI", ovr = 85, reward = 800000, color = Color3.fromRGB(255, 60, 100) },
	{ name = "All-Time Legends XI", ovr = 90, reward = 3200000, color = Color3.fromRGB(0, 255, 230) },
}
Config.MatchCooldown = 25
Config.MatchDuration = 26 -- seconds the match viewer plays for
Config.PvpRewardSeconds = 120 -- PvP winner gets this many seconds of the richer player's income
Config.YouthOvr = 40 -- filler when a squad has fewer than 11 players
Config.FriendlyWinCoins = 2
Config.MatchDrawShare = 0.35 -- of a win's cash
Config.MatchLossShare = 0.1
Config.MatchWinSeconds = 90 -- a win over a club at your own level pays this much income...
Config.MatchSecondsPerOvr = 0.125 -- ...this share more (or less) per OVR they're above (below) you
Config.RankedCashMin = 1000
Config.RankedWinSeconds = 100
Config.RankedDrawSeconds = 40
Config.RankedLossSeconds = 15

-- Cash for beating an AI club. The income part shrinks fast against clubs below your level,
-- so a fair fight always pays better than farming an easy one.
-- income already counts every bonus; cashMult (the 2x Cash pass) is for the flat part.
function Config.MatchWinCash(opp, myOvr: number, income: number, cashMult: number): number
	local share = math.clamp(1 + Config.MatchSecondsPerOvr * (opp.ovr - myOvr), 0.05, 1.5)
	return math.floor(math.max(opp.reward * cashMult, income * Config.MatchWinSeconds * share))
end

-- Carry of a full-power (non-PERFECT) kick. Early Kick Power levels add about 13% each;
-- the gains shrink toward PowerSoftCap, then late levels keep adding PowerLateGain of
-- the raw growth so the far zones (World Cup to the GOAT Zone) are a long climb.
Config.PowerBase = 380
Config.PowerGrowth = 1.13
Config.PowerSoftCap = 32000
Config.PowerLateGain = 0.5
function Config.MaxDistance(powerLevel: number?): number
	local cap = Config.PowerSoftCap
	local raw = Config.PowerBase * Config.PowerGrowth ^ (powerLevel or 0)
	return cap * (1 - math.exp(-raw / cap)) + Config.PowerLateGain * math.max(0, raw - cap)
end

-- True when the upgrade can't go higher (only upgrades with a max have one)
function Config.UpgradeMaxed(name: string, level: number): boolean
	local u = Config.Upgrades[name]
	return u.max ~= nil and level >= u.max
end

function Config.UpgradeCost(name: string, level: number): number
	local u = Config.Upgrades[name]
	return math.floor(u.base * u.growth ^ level)
end

function Config.ZoneForDistance(d: number): number
	local zone = 1
	for i, start in Config.ZoneStarts do
		if d >= start then
			zone = i
		end
	end
	return zone
end

function Config.ZoneStart(zone: number): number
	return Config.ZoneStarts[zone] or 0
end

function Config.ZoneEnd(zone: number): number
	return Config.ZoneStarts[zone + 1] or Config.PitchLength
end

function Config.SlotCount(slotLevel: number, vip: boolean?): number
	return math.min(Config.StartSlots + slotLevel + (if vip then Config.VipSlots else 0), Config.MaxSlots)
end

-- Luck raises the chance of every tier above Common. Each level adds LuckStep to the
-- multiplier; Uncommon gets a third of the boost, Rare two thirds, Epic and rarer all of it.
Config.LuckStep = 0.065
Config.LuckFullTier = 4 -- Epic: the first tier that gets the whole boost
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

-- How much luck multiplies one tier's chance
function Config.LuckForTier(tier: number, luckMult: number): number
	if tier <= 1 then
		return 1
	end
	return luckMult ^ math.min(1, (tier - 1) / (Config.LuckFullTier - 1))
end

-- Rarity weights for a zone after luck. The extra chance is taken from Common first;
-- in zones with too few Commons to cover it, everything is scaled back to 100.
function Config.WeightsFor(zoneIndex: number, luckMult: number)
	local base = Config.Zones[zoneIndex].weights
	local out = {}
	local added = 0
	for i, w in base do
		out[i] = w * Config.LuckForTier(i, luckMult)
		added += out[i] - w
	end
	local take = math.min(out[1], added)
	out[1] -= take
	added -= take
	if added > 0 then
		local total = 0
		for _, w in out do
			total += w
		end
		for i, w in out do
			out[i] = w * 100 / total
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
	local suffixes = { "", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc" }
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

------------------------------------------------------------------------
-- Robux: game passes and developer products
------------------------------------------------------------------------
--[[
	ROBUX ITEMS
	Each id below is a real game pass or developer product of this experience, created through
	Open Cloud. Their names, descriptions, icons and prices live on Roblox:
	https://create.roblox.com/dashboard/creations, pick the experience, then Monetization.
	The Shop reads prices live from there, so change a price there, not here (the R$ notes are
	only what each one started at).
	To add an item: create it there, add an entry here with its id and publish. An id of 0
	shows as "Coming soon" and can't be bought. Premium cosmetics also need an entry in
	src/shared/Cosmetics.luau. Test purchases in Studio are free and run the same code.
]]
Config.Monetization = {
	Passes = {
		DoubleCash = {
			id = 2117646265, -- 199 R$
			name = "2x Cash",
			desc = "Double the cash your squad earns, forever",
		},
		LuckyBoots = {
			id = 2116344276, -- 249 R$
			name = "Lucky Boots",
			desc = "+25% luck: better odds of every rarer player",
		},
		VIP = {
			id = 2117802258, -- 399 R$
			name = "VIP",
			desc = "+2 bench seats, gold name tag, [VIP] chat tag, +10% Coins",
		},
		AutoKick = {
			id = 2116728279, -- 149 R$
			name = "Auto-Kick",
			desc = "Kicks for you at about 85% power while switched on",
		},
		TradePriority = {
			id = 2117976253, -- 149 R$
			name = "Trade Priority",
			desc = "Your requests jump the queue, plus a gold star in trade lists",
		},
	},
	-- kind = cash: seconds of the buyer's current income (at least min). coins: fixed amount.
	-- potion: one Luck Potion (Config.PotionSeconds of boosted luck, stacks).
	Products = {
		Cash15m = {
			id = 3742168581, -- 25 R$
			name = "Cash Stack",
			kind = "cash",
			seconds = 15 * 60,
			min = 2000,
		},
		Cash1h = {
			id = 3742168596, -- 79 R$
			name = "Cash Briefcase",
			kind = "cash",
			seconds = 60 * 60,
			min = 8000,
		},
		Cash4h = {
			id = 3742168607, -- 249 R$
			name = "Cash Vault",
			kind = "cash",
			seconds = 4 * 60 * 60,
			min = 30000,
		},
		Coins250 = { id = 3742168621, name = "Pouch of Coins", kind = "coins", amount = 250 }, -- 49 R$
		Coins1000 = { id = 3742168626, name = "Bag of Coins", kind = "coins", amount = 1000 }, -- 149 R$
		Coins3000 = { id = 3742168642, name = "Chest of Coins", kind = "coins", amount = 3000 }, -- 399 R$
		LuckPotion = { id = 3742168655, name = "Luck Potion", kind = "potion" }, -- 39 R$
		-- Premium cosmetics (Robux only). One developer product each.
		RainbowBall = { id = 3742168668, name = "Rainbow Ball", kind = "cosmetic", cosmetic = "ball_rainbow" }, -- 79 R$
		DiamondBall = { id = 3742168680, name = "Diamond Ball", kind = "cosmetic", cosmetic = "ball_diamond" }, -- 99 R$
		RainbowTrail = { id = 3742168699, name = "Rainbow Trail", kind = "cosmetic", cosmetic = "trail_rainbow" }, -- 79 R$
		GalaxyTrail = { id = 3742168711, name = "Galaxy Trail", kind = "cosmetic", cosmetic = "trail_galaxy" }, -- 99 R$
		GoldRain = { id = 3742168722, name = "Gold Rain", kind = "cosmetic", cosmetic = "celeb_goldrain" }, -- 99 R$
		RainbowTag = { id = 3742168733, name = "Rainbow Name", kind = "cosmetic", cosmetic = "tag_rainbow" }, -- 49 R$
		LavaPitch = { id = 3742168745, name = "Lava Pitch", kind = "cosmetic", cosmetic = "grass_lava" }, -- 129 R$
	},
}

-- Map a product or pass id back to its entry (ids of 0 are skipped).
function Config.ProductById(id: number)
	if id == 0 then
		return nil
	end
	for key, p in Config.Monetization.Products do
		if p.id == id then
			return key, p
		end
	end
	return nil
end

function Config.PassById(id: number)
	if id == 0 then
		return nil
	end
	for key, p in Config.Monetization.Passes do
		if p.id == id then
			return key, p
		end
	end
	return nil
end

Config.DoubleCashMultiplier = 2
Config.VipCoinBonus = 0.1

------------------------------------------------------------------------
-- Coins (buy cosmetics)
------------------------------------------------------------------------

Config.DailyRewards = { 20, 30, 40, 60, 80, 100, 200 } -- coins for day 1..7 of a login streak
-- Lifetime quests: milestone tracks that never reset (not even on rebirth). Each goal
-- reached is claimed once on the Quests page for Coins plus cash worth some income.
-- stat: which lifetime counter the track reads (see lifeStat in Main.server).
Config.Lifetime = {
	{
		id = "kicks",
		text = "Kick the ball %s times",
		goals = { 25, 100, 250, 500, 1000, 2500, 5000, 10000, 25000, 50000, 100000 },
	},
	{
		id = "distance",
		text = "Kick %s studs in total",
		goals = { 10000, 50000, 250000, 1e6, 2.5e6, 1e7, 2.5e7, 1e8, 2.5e8, 1e9 },
	},
	{
		id = "collected",
		text = "Catch %s different players",
		goals = { 10, 25, 50, 100, 200, 400, 750, 1000, 1500, 2500, 4000, 6000, 8000, 10000 },
	},
	{
		id = "rare",
		text = "Catch %s Rare or better players",
		goals = { 5, 25, 100, 250, 500, 1000, 2500, 5000, 10000 },
	},
	{ id = "wins", text = "Win %s matches", goals = { 1, 5, 10, 25, 50, 100, 250, 500, 1000 } },
	{ id = "goals", text = "Score %s training goals", goals = { 5, 25, 100, 250, 500, 1000, 2500, 5000 } },
	{ id = "rebirths", text = "Rebirth %s times", goals = { 1, 2, 3, 5, 8, 12, 20, 30, 50 } },
}
Config.LifetimeById = {}
for _, t in Config.Lifetime do
	Config.LifetimeById[t.id] = t
end

-- Reward for reaching goal number `tier` of a lifetime track
function Config.LifetimeReward(tier: number, income: number): (number, number)
	local coins = 15 + 10 * (tier - 1)
	local cash = math.floor(math.max(1000 * tier, income * 90 * tier))
	return coins, cash
end
Config.ClubCompleteCoins = 50 -- every player of a club (3+ players) discovered
Config.ClubCompleteMin = 3
Config.LeagueCompleteCoins = 500 -- every player of a roster league discovered

------------------------------------------------------------------------
-- Ranked: trophy leagues
------------------------------------------------------------------------

-- min: trophies needed. income: passive income bonus. winCoins: Coins per ranked win.
-- ghostOvr: team rating of AI ("ghost") opponents at the bottom of the league (a squad gets
-- to OVR 77 in its first quarter hour, 83 in a couple of hours and 88 in about 30).
-- promo: one-time Coins (and cosmetic) the first time you reach it.
Config.TrophyLeagues = {
	{ name = "Sunday League", icon = "🍊", min = 0, income = 0, winCoins = 3, ghostOvr = 64, promo = 0 },
	{ name = "Lower Leagues", icon = "🥉", min = 50, income = 0.05, winCoins = 5, ghostOvr = 70, promo = 25 },
	{ name = "Pro League", icon = "🥈", min = 150, income = 0.1, winCoins = 8, ghostOvr = 75, promo = 50 },
	{ name = "Top Flight", icon = "🥇", min = 350, income = 0.15, winCoins = 12, ghostOvr = 79, promo = 100 },
	{ name = "Europa", icon = "🟠", min = 700, income = 0.2, winCoins = 16, ghostOvr = 82, promo = 200 },
	{
		name = "Champions League",
		icon = "⭐",
		min = 1200,
		income = 0.27,
		winCoins = 22,
		ghostOvr = 84,
		promo = 350,
		cosmetic = "ball_starball",
	},
	{
		name = "Ballon d'Or",
		icon = "🏅",
		min = 2000,
		income = 0.34,
		winCoins = 30,
		ghostOvr = 87,
		promo = 600,
		cosmetic = "trail_ballondor",
	},
	{
		name = "GOAT",
		icon = "🐐",
		min = 3500,
		income = 0.4,
		winCoins = 40,
		ghostOvr = 90,
		promo = 1000,
		cosmetic = "tag_goat",
	},
}
Config.TrophyLeagueColors = {
	Color3.fromRGB(240, 140, 30),
	Color3.fromRGB(205, 127, 50),
	Color3.fromRGB(192, 192, 205),
	Color3.fromRGB(255, 205, 60),
	Color3.fromRGB(255, 120, 30),
	Color3.fromRGB(60, 110, 255),
	Color3.fromRGB(255, 215, 100),
	Color3.fromRGB(0, 255, 230),
}
Config.EloK = 40 -- trophies at stake against an equal human opponent
Config.GhostTrophyShare = 0.6 -- AI ghosts win/lose you this share of that
Config.PromotionShield = 300 -- seconds after a promotion you can't drop below the league floor
Config.RankedWait = 5 -- seconds to look for a human before playing a ghost

function Config.TrophyLeagueFor(trophies: number): number
	local idx = 1
	for i, l in Config.TrophyLeagues do
		if trophies >= l.min then
			idx = i
		end
	end
	return idx
end

-- Team rating of a ghost opponent at this trophy count: rises smoothly through each league,
-- so your trophies settle where your squad's OVR belongs. With your own OVR given, a ghost is
-- never a walkover (a strong squad still climbs, but wins about 6 in 10) and never hopeless.
-- The first league, where new squads start, never goes above your own level.
Config.GhostMaxBelow = 2
Config.GhostMaxAbove = 4
function Config.GhostOvr(trophies: number, myOvr: number?): number
	local i = Config.TrophyLeagueFor(trophies)
	local l = Config.TrophyLeagues[i]
	local nextL = Config.TrophyLeagues[i + 1]
	local ovr
	if nextL then
		local a = (trophies - l.min) / (nextL.min - l.min)
		ovr = l.ghostOvr + (nextL.ghostOvr - l.ghostOvr) * a
	else
		ovr = math.min(96, l.ghostOvr + (trophies - l.min) / 400)
	end
	if myOvr then
		local above = if i == 1 then 0 else Config.GhostMaxAbove
		ovr = math.clamp(ovr, myOvr - Config.GhostMaxBelow, myOvr + above)
	end
	return ovr
end

-- Ranked also plays real players from other servers (server/Rivals.luau) when their squad is
-- in this range around yours.
Config.RivalMaxBelow = 3
Config.RivalMaxAbove = 6

-- Elo-style trophy change. score: 1 win, 0.5 draw, 0 loss.
function Config.TrophyDelta(mine: number, theirs: number, score: number, ghost: boolean?): number
	local expected = 1 / (1 + 10 ^ ((theirs - mine) / 400))
	local delta = Config.EloK * (score - expected)
	if ghost then
		delta *= Config.GhostTrophyShare
	end
	if score == 1 then
		delta = math.max(delta, if ghost then 2 else 4)
	elseif score == 0 then
		delta = math.min(delta, -2)
	end
	return math.floor(delta + 0.5)
end

-- Coins as a bare number ("1.2K"), for labels drawn next to a coin icon (Ui.coinIcon).
function Config.FormatCoinAmount(n: number): string
	return string.sub(Config.FormatMoney(n), 2)
end

-- Coins in plain text ("250 Coins"). Roblox fonts have no coin emoji, so it is spelled out.
function Config.FormatCoins(n: number): string
	return Config.FormatCoinAmount(n) .. (if math.floor(n) == 1 then " Coin" else " Coins")
end

return Config
