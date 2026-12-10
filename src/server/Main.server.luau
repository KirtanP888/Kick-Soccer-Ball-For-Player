-- Server: plots, kicking, catching, runners, income, upgrades, selling, rebirth, saving,
-- Coins (daily streak, milestones, collections), cosmetics, matches and ranked trophies.
-- Robux purchases live in Shop.luau and the global leaderboards in Leaderboards.luau.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local DataStoreService = game:GetService("DataStoreService")
local CollectionService = game:GetService("CollectionService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Training = require(Shared.Training)
local Roster = require(Shared.Roster)
local Rig = require(Shared.Rig)
local Cosmetics = require(Shared.Cosmetics)
local MapBuilder = require(script.Parent.MapBuilder)
local Match = require(script.Parent.Match)
local Shop = require(script.Parent.Shop)
local Trading = require(script.Parent.Trading)
local Leaderboards = require(script.Parent.Leaderboards)
local Rivals = require(script.Parent.Rivals)
local Analytics = require(script.Parent.Analytics)

local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local plots = MapBuilder.Build()

local footballersFolder = Instance.new("Folder")
footballersFolder.Name = "Footballers"
footballersFolder.Parent = workspace

-- v3: saves were wiped for the harder odds, Coins and cosmetics.
local store = nil
pcall(function()
	store = DataStoreService:GetDataStore("KickForPlayers_v3")
end)

local rng = Random.new()
local states = {} -- [Player] = state
local runners = {} -- active running footballers

local XI_SIZE = 11 -- pads 1..11 are the mini pitch, the rest are dugout seats
local PITCH_SCALE = 0.72
local BENCH_SCALE = 0.55
local SQUAD_TAG_DISTANCE = 45

-- Players per club, for club-completion Coins
local byClub = {}
for _, e in Roster.List do
	byClub[e.club] = byClub[e.club] or {}
	table.insert(byClub[e.club], e)
end

------------------------------------------------------------------------
-- Data. Saved by player name so adding players never breaks old saves.
-- Runtime squad: data.squad["pad"] = { id = number, golden = bool, paid = bool }
-- (paid: caught while Lucky Boots or a Luck Potion was active; see Shop.CheckPolicy)
------------------------------------------------------------------------

local NUMBER_KEYS = {
	"money",
	"coins",
	"rebirths",
	"trophies",
	"kicks",
	"bestOvr",
	"bestLeague",
	"bestZone",
	"balls",
	"ballsAt",
	"pity",
	"pityRare",
	"lastSeen",
	"tutorial",
	"potion",
	"totalDistance",
	"rareCaught",
	"wins",
	"trainGoals",
	"trainLevel",
}

-- Every upgrade level lives in the save under its Config key (power, luck, bounce...)
for _, name in Config.UpgradeOrder do
	table.insert(NUMBER_KEYS, Config.Upgrades[name].key)
end

local function defaultData()
	local data = {
		money = 0,
		coins = 0,
		rebirths = 0,
		trophies = 0,
		kicks = 0,
		bestOvr = 0,
		bestLeague = 1,
		bestZone = 1, -- farthest zone ever reached (for the "new stadium" moment)
		pity = 0, -- kicks in a row without an Epic or better
		pityRare = 0, -- kicks in a row without a Rare or better
		balls = Training.MaxBalls, -- training balls left
		ballsAt = 0, -- os.time() the ball refill clock started
		lastSeen = 0, -- os.time() of the last save, for offline earnings
		tutorial = 0, -- tutorial steps finished (Config.TutorialSteps = done)
		-- Daily and weekly quests (Config.QuestSets). day = the day or week they belong to
		quests = { day = -1, goals = {}, progress = {}, done = {}, claimed = {}, bonus = false },
		weekly = { day = -1, goals = {}, progress = {}, done = {}, claimed = {}, bonus = false },
		potion = 0, -- seconds of Luck Potion left (counts down while playing)
		-- Lifetime counters for the lifetime quests (never reset, not even on rebirth)
		totalDistance = 0,
		rareCaught = 0,
		wins = 0,
		trainGoals = 0,
		trainLevel = 0, -- Training Ground upgrades (kept through rebirths)
		life = {}, -- [track id] = goals of that track already claimed
		squad = {},
		discovered = {}, -- [id] = true at runtime
		daily = { day = 0, streak = 0 },
		completed = {}, -- ["C:club"] / ["L:league"] = true
		owned = {}, -- [cosmeticId] = true
		equipped = table.clone(Cosmetics.Defaults),
		receipts = {}, -- recent developer product PurchaseIds (idempotency log)
		settings = { music = true, sfx = true, autoKick = false },
		tips = {}, -- [Config.FeatureTips name] = true once that first-time tip was shown
	}
	for _, name in Config.UpgradeOrder do
		data[Config.Upgrades[name].key] = 0
	end
	return data
end

local function fromSave(saved)
	local data = defaultData()
	if type(saved) ~= "table" then
		return data
	end
	for _, k in NUMBER_KEYS do
		if type(saved[k]) == "number" and saved[k] == saved[k] then
			data[k] = saved[k]
		end
	end
	-- Cash back for levels of upgrades that were removed, or that are now past their max
	-- (Squad Size went from 12 levels to 9). data.refund is only shown once on join.
	local refund = 0
	local function payBack(base, growth, from, to)
		for lv = from, to - 1 do
			refund += math.floor(base * growth ^ lv)
		end
	end
	for key, u in Config.RemovedUpgrades do
		local lv = tonumber(saved[key])
		if lv and lv == lv then
			payBack(u.base, u.growth, 0, math.clamp(math.floor(lv), 0, 1000))
		end
	end
	for _, name in Config.UpgradeOrder do
		local u = Config.Upgrades[name]
		local lv = math.floor(data[u.key])
		if u.max and lv > u.max then
			-- Paid at the old prices: Squad Size was 200 x 2^level
			if name == "Slots" then
				payBack(200, 2, u.max, math.min(lv, 1000))
			end
		end
		data[u.key] = math.clamp(lv, 0, u.max or math.huge)
	end
	if refund > 0 then
		data.money += refund
		data.refund = refund
	end
	data.bestLeague = math.clamp(math.floor(data.bestLeague), 1, #Config.TrophyLeagues)
	data.bestZone = math.clamp(math.floor(data.bestZone), 1, #Config.Zones)
	data.potion = math.clamp(data.potion, 0, Config.PotionMaxSeconds)
	data.trainLevel = math.clamp(math.floor(data.trainLevel), 0, Training.MaxLevel)
	data.balls = math.clamp(math.floor(data.balls), 0, Training.MaxBallsFor(data.trainLevel))
	-- Saves from before the tutorial existed: anyone who has already kicked skips it
	if type(saved.tutorial) ~= "number" and data.kicks > 0 then
		data.tutorial = Config.TutorialSteps
	end
	data.tutorial = math.clamp(math.floor(data.tutorial), 0, Config.TutorialSteps)
	for pad, s in (if type(saved.squad) == "table" then saved.squad else {}) do
		local e = type(s) == "table" and Roster.ByName[s.n]
		if e then
			data.squad[pad] = { id = e.id, golden = s.g == true, paid = s.p == true }
		end
	end
	for name in (if type(saved.discovered) == "table" then saved.discovered else {}) do
		local e = Roster.ByName[name]
		if e then
			data.discovered[e.id] = true
		end
	end
	for _, set in Config.QuestSets do
		local from = saved[set.field]
		if type(from) == "table" and type(from.day) == "number" then
			local q = data[set.field]
			local all = true
			q.day = from.day
			for i = 1, set.count do
				q.goals[i] = tonumber(from.g and from.g[i]) or 1
				q.progress[i] = tonumber(from.p and from.p[i]) or 0
				q.done[i] = from.d and from.d[i] == true or false
				-- Saves from before rewards were claimed by hand had already paid finished quests
				q.claimed[i] = if from.c then from.c[i] == true else q.done[i]
				all = all and q.done[i]
			end
			q.bonus = if from.c then from.b == true else all
		end
	end
	for id, n in (if type(saved.life) == "table" then saved.life else {}) do
		local track = Config.LifetimeById[id]
		if track and type(n) == "number" and n == n then
			data.life[id] = math.clamp(math.floor(n), 0, #track.goals)
		end
	end
	if type(saved.daily) == "table" then
		data.daily.day = tonumber(saved.daily.day) or 0
		data.daily.streak = tonumber(saved.daily.streak) or 0
	end
	for k, v in (if type(saved.completed) == "table" then saved.completed else {}) do
		if type(k) == "string" and v == true then
			data.completed[k] = true
		end
	end
	for id, v in (if type(saved.owned) == "table" then saved.owned else {}) do
		if Cosmetics.ById[id] and v == true then
			data.owned[id] = true
		end
	end
	for slot, id in (if type(saved.equipped) == "table" then saved.equipped else {}) do
		local item = Cosmetics.ById[id]
		if item and item.cat == slot and (item.default or data.owned[id]) then
			data.equipped[slot] = id
		end
	end
	for _, id in (if type(saved.receipts) == "table" then saved.receipts else {}) do
		if type(id) == "string" then
			table.insert(data.receipts, id)
		end
	end
	for name in Config.FeatureTips do
		if type(saved.tips) == "table" and saved.tips[name] == true then
			data.tips[name] = true
		end
	end
	if type(saved.settings) == "table" then
		for k in data.settings do
			if type(saved.settings[k]) == "boolean" then
				data.settings[k] = saved.settings[k]
			end
		end
	end
	return data
end

local function toSave(data)
	local out = {}
	for _, k in NUMBER_KEYS do
		out[k] = data[k]
	end
	out.squad = {}
	for pad, s in data.squad do
		out.squad[pad] = { n = Roster.ById[s.id].name, g = s.golden, p = s.paid or nil }
	end
	out.discovered = {}
	for id in data.discovered do
		out.discovered[Roster.ById[id].name] = true
	end
	out.daily = data.daily
	for _, set in Config.QuestSets do
		local q = data[set.field]
		out[set.field] = { day = q.day, g = q.goals, p = q.progress, d = q.done, c = q.claimed, b = q.bonus }
	end
	out.life = table.clone(data.life)
	out.completed = data.completed
	out.owned = data.owned
	out.equipped = data.equipped
	out.receipts = data.receipts
	out.settings = data.settings
	out.tips = data.tips
	return out
end

-- Ad mode, for filming (Studio only): set the Workspace attribute KfpAd to a footballer's
-- name, then press Play. You start as a brand-new player, the first kick catches them, and
-- nothing is loaded from or written to your real save or the leaderboards.
local AD = RunService:IsStudio() and Roster.ByName[workspace:GetAttribute("KfpAd") or ""] or nil

local function loadData(player)
	if AD then
		local data = defaultData()
		data.tutorial = Config.TutorialSteps
		data.daily.day = os.time() // 86400
		return data, false
	end
	if not store then
		return defaultData(), false
	end
	-- GetAsync can hang (e.g. in Studio without API access), so give up after a few seconds
	local done, ok, result = false, false, "timed out"
	task.spawn(function()
		local o, r = pcall(function()
			return store:GetAsync("u_" .. player.UserId)
		end)
		if not done then
			done, ok, result = true, o, r
		end
	end)
	local t0 = os.clock()
	while not done and os.clock() - t0 < 8 do
		task.wait(0.1)
	end
	done = true
	if not ok then
		warn("[KickForPlayers] Could not load data (saving disabled this session):", result)
		return defaultData(), false
	end
	return fromSave(result), true
end

-- Returns true once the data is safely stored.
local function saveData(player): boolean
	local st = states[player]
	if not st or not st.canSave or not store then
		return false
	end
	st.data.lastSeen = os.time()
	for attempt = 1, 3 do
		-- Built fresh for every try: a retry of an old snapshot could land after a newer save
		-- and bring back a player who was just traded away
		local payload = toSave(st.data)
		local ok, err = pcall(function()
			store:SetAsync("u_" .. player.UserId, payload)
		end)
		if ok then
			return true
		end
		warn("[KickForPlayers] Save failed (attempt " .. attempt .. "):", err)
		task.wait(1)
	end
	return false
end

------------------------------------------------------------------------
-- Remote guards: every remote checks types and is rate limited per player
------------------------------------------------------------------------

local lastCall = {} -- [Player] = { [key] = os.clock() }

local function allow(player, key: string, interval: number): boolean
	local now = os.clock()
	local t = lastCall[player]
	if not t then
		t = {}
		lastCall[player] = t
	end
	if t[key] and now - t[key] < interval then
		return false
	end
	t[key] = now
	return true
end

------------------------------------------------------------------------
-- Helpers
------------------------------------------------------------------------

local function squadList(st)
	local list = {}
	for _, s in st.data.squad do
		table.insert(list, s)
	end
	return list
end

local function hasPass(st, key: string): boolean
	return st.passes[key] == true
end

local function luckMult(st): number
	return Config.LuckMultiplier(st.data.luck, hasPass(st, "LuckyBoots"), st.data.potion > 0)
end

local function leagueIndex(st): number
	return Config.TrophyLeagueFor(st.data.trophies)
end

local function incomeMultiplier(st): number
	return Config.IncomeMultiplier(st.data.rebirths)
		* Config.ClubIncomeMultiplier(st.data)
		* (1 + Config.TrophyLeagues[leagueIndex(st)].income)
		* (if hasPass(st, "DoubleCash") then Config.DoubleCashMultiplier else 1)
end

local function slotCount(st): number
	return Config.SlotCount(st.data.slots, hasPass(st, "VIP"))
end

local function recomputeIncome(st)
	local total = 0
	for _, s in st.data.squad do
		total += Roster.Income(s.id, s.golden)
	end
	total *= incomeMultiplier(st)
	st.income = total
	local ovr = Match.Rating(squadList(st))
	st.data.bestOvr = math.max(st.data.bestOvr, ovr)
	st.player:SetAttribute("Income", total)
	st.player:SetAttribute("IncomeMult", incomeMultiplier(st))
	st.player:SetAttribute("TeamOvr", ovr)
end

local function updateStats(st)
	local ls = st.player:FindFirstChild("leaderstats")
	if ls then
		ls.Cash.Value = Config.FormatMoney(st.data.money)
		ls.Trophies.Value = st.data.trophies
		ls.League.Value = Config.TrophyLeagues[leagueIndex(st)].icon
	end
	st.player:SetAttribute("Trophies", st.data.trophies)
	st.player:SetAttribute("League", leagueIndex(st))
end

local function setMoney(st, value)
	st.data.money = value
	st.player:SetAttribute("Money", value)
	updateStats(st)
end

local function addMoney(st, amount)
	setMoney(st, st.data.money + amount)
end

local function notify(player, text, color)
	Remotes.Notify:FireClient(player, text, color)
end

-- Coins earned in game get the VIP bonus; bought Coins don't.
local function addCoins(st, amount: number, bought: boolean?)
	if not bought and hasPass(st, "VIP") then
		amount = math.floor(amount * (1 + Config.VipCoinBonus) + 0.5)
	end
	st.data.coins += amount
	st.player:SetAttribute("Coins", st.data.coins)
	return amount
end

------------------------------------------------------------------------
-- Daily and weekly quests (Config.QuestSets)
------------------------------------------------------------------------

local pushData -- defined below, once snapshot() exists

local function fullReach(st)
	return Config.MaxDistance(st.data.power) * (1 + Config.RollFraction(st.data.bounce))
end

-- Starts a set's new quests if the day (or week) has changed. Returns its quest kinds.
local function ensureQuests(st, set)
	local period = set.period(os.time())
	local q = st.data[set.field]
	local kinds = set.kindsFor(st.player.UserId, period)
	if q.day ~= period then
		q.day = period
		local info = { reach = fullReach(st) }
		for i, kind in kinds do
			q.goals[i] = set.defs[kind].goal(info)
			q.progress[i] = 0
			q.done[i] = false
			q.claimed[i] = false
		end
		q.bonus = false
	end
	return kinds
end

local function questText(def, goal: number): string
	if def.studs then
		return string.format(def.text, string.sub(Config.FormatMoney(goal), 2))
	end
	return string.format(def.text, goal)
end

-- Sends the player fresh data once the code running now is done, unless that code does it
local function queuePush(st)
	if st.pushQueued then
		return
	end
	st.pushQueued = true
	task.defer(function()
		if st.pushQueued and states[st.player] == st then
			pushData(st)
		end
	end)
end

-- Adds progress to every unfinished daily and weekly quest of this kind.
local function questProgress(st, kind: string, amount: number)
	local changed, dailies = false, 0
	for name, set in Config.QuestSets do
		local q = st.data[set.field]
		for i, k in ensureQuests(st, set) do
			if k == kind and not q.done[i] then
				q.progress[i] = math.min(q.goals[i], q.progress[i] + amount)
				changed = true
				if q.progress[i] >= q.goals[i] then
					q.done[i] = true
					if name == "daily" then
						dailies += 1
					end
					notify(
						st.player,
						set.title .. questText(set.defs[k], q.goals[i]) .. "  -  claim it in Quests",
						Color3.fromRGB(120, 255, 140)
					)
				end
			end
		end
	end
	-- Finishing a daily quest counts for the weekly "Finish daily quests"
	if dailies > 0 then
		questProgress(st, "daily", dailies)
	end
	if changed then
		queuePush(st)
	end
end

-- Every kind of match win (AI club, ranked, challenge) counts for quests through here
local function countWin(st)
	st.data.wins += 1
	questProgress(st, "win", 1)
end

local function questCash(st, set, seconds: number): number
	return math.floor(math.max(set.cashMin, st.income * seconds))
end

-- Lifetime quests ------------------------------------------------------

local function lifeStat(st, id: string): number
	local d = st.data
	if id == "kicks" then
		return d.kicks
	elseif id == "distance" then
		return d.totalDistance
	elseif id == "collected" then
		return st.discoveredCount
	elseif id == "rare" then
		return d.rareCaught
	elseif id == "wins" then
		return d.wins
	elseif id == "goals" then
		return d.trainGoals
	elseif id == "rebirths" then
		return d.rebirths
	end
	return 0
end

local function lifeSnapshot(st)
	local list = {}
	for _, t in Config.Lifetime do
		local claimed = st.data.life[t.id] or 0
		local tier = claimed + 1
		local goal = t.goals[tier]
		local value = lifeStat(st, t.id)
		local coins, cash = 0, 0
		if goal then
			coins, cash = Config.LifetimeReward(tier, st.income)
		end
		table.insert(list, {
			id = t.id,
			text = string.format(t.text, string.sub(Config.FormatMoney(goal or t.goals[#t.goals]), 2)),
			value = value,
			goal = goal,
			tier = claimed,
			tiers = #t.goals,
			ready = goal ~= nil and value >= goal,
			coins = coins,
			cash = cash,
		})
	end
	return list
end

local function questSnapshot(st, set)
	local kinds = ensureQuests(st, set)
	local q = st.data[set.field]
	local list = {}
	local all = true
	for i, kind in kinds do
		all = all and q.done[i]
		table.insert(list, {
			text = questText(set.defs[kind], q.goals[i]),
			progress = q.progress[i],
			goal = q.goals[i],
			done = q.done[i],
			claimed = q.claimed[i],
		})
	end
	return {
		list = list,
		resetAt = set.endsAt(q.day),
		coins = set.coins,
		cash = questCash(st, set, set.cashSeconds),
		bonusCoins = set.bonusCoins,
		bonusCash = questCash(st, set, set.bonusSeconds),
		bonusReady = all and not q.bonus,
		bonusClaimed = q.bonus,
	}
end

local function dailyStatus(st)
	local today = os.time() // 86400
	local d = st.data.daily
	if d.day >= today then
		return false, d.streak
	end
	local streak = if d.day == today - 1 then (d.streak % #Config.DailyRewards) + 1 else 1
	return true, streak
end

local function snapshot(st)
	local d = st.data
	local discovered = {}
	for id in d.discovered do
		table.insert(discovered, id)
	end
	local squad = {}
	for pad, s in d.squad do
		table.insert(squad, { pad = tonumber(pad), id = s.id, golden = s.golden })
	end
	local owned = {}
	for id in d.owned do
		table.insert(owned, id)
	end
	local claimable, streak = dailyStatus(st)
	local snap = {
		rebirths = d.rebirths,
		trophies = d.trophies,
		league = leagueIndex(st),
		bestLeague = d.bestLeague,
		bestZone = d.bestZone,
		coins = d.coins,
		kicks = d.kicks,
		discovered = discovered,
		squad = squad,
		squadCount = #squad,
		slotCount = slotCount(st),
		plot = st.plot and st.plot.index,
		teamOvr = Match.Rating(squadList(st)),
		bestOvr = d.bestOvr,
		owned = owned,
		equipped = table.clone(d.equipped),
		passes = table.clone(st.passes),
		potion = d.potion,
		luckMult = luckMult(st),
		incomeMult = incomeMultiplier(st),
		settings = table.clone(d.settings),
		daily = { claimable = claimable, streak = streak, reward = Config.DailyRewards[streak] },
		quests = questSnapshot(st, Config.QuestSets.daily),
		weekly = questSnapshot(st, Config.QuestSets.weekly),
		tutorial = d.tutorial,
		tips = table.clone(d.tips),
		trainLevel = d.trainLevel,
		offline = st.offline,
		life = lifeSnapshot(st),
	}
	for _, name in Config.UpgradeOrder do
		local key = Config.Upgrades[name].key
		snap[key] = d[key]
	end
	return snap
end

function pushData(st)
	st.pushQueued = nil
	Remotes.DataChanged:FireClient(st.player, snapshot(st))
	Trading.SquadChanged(st.player)
	st.offline = nil
end

local function padRoot(rig, pad: BasePart)
	local top = pad.Position.Y + pad.Size.X / 2
	local pos = Vector3.new(pad.Position.X, top + Rig.RootHeight(rig), pad.Position.Z)
	return CFrame.lookAt(pos, pos + Vector3.new(0, 0, 1))
end

local function poseOnPad(rig, pad, parts, cfs)
	Rig.Pose(rig, padRoot(rig, pad), nil, parts, cfs)
	local top = pad.Position.Y + pad.Size.X / 2
	table.insert(parts, rig.ball)
	table.insert(cfs, CFrame.new(pad.Position.X + 0.6 * rig.S, top + 0.9, pad.Position.Z + 1.5 * rig.S))
end

local function refreshPads(st)
	local plot = st.plot
	if not plot then
		return
	end
	local unlocked = slotCount(st)
	for i, pad in plot.pads do
		local open = i <= unlocked
		local onPitch = pad:GetAttribute("OnPitch")
		pad.Color = if open
			then (if onPitch then Color3.fromRGB(235, 255, 235) else Color3.new(1, 1, 1))
			else Color3.fromRGB(60, 60, 60)
		pad.Transparency = if open then (if onPitch then 0.55 else 0) else 0.6
		pad.Material = if open then Enum.Material.SmoothPlastic else Enum.Material.Glass
		pad.Lock.Enabled = not open
	end
end

------------------------------------------------------------------------
-- Cosmetics the whole server sees: plot theme, name tag, squad balls
------------------------------------------------------------------------

local function applyTheme(plot, equipped)
	local grass = Cosmetics.ById[equipped.grass] or Cosmetics.ById[Cosmetics.Defaults.grass]
	local net = Cosmetics.ById[equipped.net] or Cosmetics.ById[Cosmetics.Defaults.net]
	local dugout = Cosmetics.ById[equipped.dugout] or Cosmetics.ById[Cosmetics.Defaults.dugout]
	local grassMat = grass.material or Enum.Material.Grass
	for _, p in plot.model:GetChildren() do
		if not p:IsA("BasePart") then
			continue
		end
		local name = p.Name
		if name == "MiniPitch" then
			p.Color = grass.base
			p.Material = grassMat
		elseif name == "MiniStripe" or name == "MiniCheck" then
			local want = if name == "MiniStripe" then "stripes" else "checks"
			p.Transparency = if grass.pattern == want then 0 else 1
			p.Color = grass.accent
			p.Material = grass.accentMaterial or grassMat
		elseif name == "MiniNet" then
			p.Color = net.color
			p.Material = net.material or Enum.Material.ForceField
			p.Transparency = if net.material == Enum.Material.Neon then 0.35 else 0.6
		elseif name == "DugoutBack" then
			p.Color = if dugout.team then plot.color:Lerp(Color3.new(0, 0, 0), 0.35) else dugout.color
			p.Material = dugout.material or Enum.Material.SmoothPlastic
		elseif name == "DugoutBench" then
			p.Color = if dugout.team then plot.color else dugout.color:Lerp(Color3.new(1, 1, 1), 0.15)
			p.Material = dugout.material or Enum.Material.SmoothPlastic
		end
	end
end

local function tagColor(st)
	local item = Cosmetics.ById[st.data.equipped.tag]
	if item.default and hasPass(st, "VIP") then
		return Cosmetics.ById.tag_gold.color, nil
	end
	return item.color, item.gradient
end

-- Name tag over the player's own avatar: league, VIP and name in their tag colour.
local function buildNameTag(st)
	local char = st.player.Character
	local head = char and char:FindFirstChild("Head")
	if not head then
		return
	end
	local hum = char:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	end
	local old = head:FindFirstChild("KfpTag")
	if old then
		old:Destroy()
	end
	local league = Config.TrophyLeagues[leagueIndex(st)]
	local bb = Instance.new("BillboardGui")
	bb.Name = "KfpTag"
	bb.Size = UDim2.fromOffset(240, 82)
	bb.StudsOffsetWorldSpace = Vector3.new(0, 2.6, 0)
	bb.MaxDistance = 120
	bb.LightInfluence = 0
	local function label(text, y, h, color)
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency = 1
		t.Size = UDim2.new(1, 0, 0, h)
		t.Position = UDim2.fromOffset(0, y)
		t.Font = Enum.Font.FredokaOne
		t.TextScaled = true
		t.Text = text
		t.TextColor3 = color
		local s = Instance.new("UIStroke")
		s.Thickness = 2
		s.Parent = t
		t.Parent = bb
		return t
	end
	local vip = hasPass(st, "VIP")
	label(
		(if vip then "VIP  " else "") .. league.icon .. " " .. league.name,
		0,
		22,
		if vip then Color3.fromRGB(255, 210, 60) else Config.TrophyLeagueColors[leagueIndex(st)]
	)
	local color, gradient = tagColor(st)
	local name = label(st.player.DisplayName, 22, 36, if gradient then Color3.new(1, 1, 1) else color)
	if gradient then
		local g = Instance.new("UIGradient")
		g.Color = gradient
		g.Parent = name
		CollectionService:AddTag(g, "RainbowGradient")
	end
	local title, titleColor = Config.RebirthTitle(st.data.rebirths)
	label(title, 58, 20, titleColor)
	bb.Parent = head
end

local function styleSquadBalls(st)
	for _, rig in st.rigs do
		Cosmetics.StyleBall(rig.ball, st.data.equipped.ball)
	end
end

local function applyCosmetics(st)
	if st.plot then
		applyTheme(st.plot, st.data.equipped)
	end
	buildNameTag(st)
	styleSquadBalls(st)
	st.player:SetAttribute("BallSkin", st.data.equipped.ball)
	st.player:SetAttribute("Trail", st.data.equipped.trail)
end

local function grantCosmetic(st, id: string, equip: boolean?)
	local item = Cosmetics.ById[id]
	if not item then
		return
	end
	st.data.owned[id] = true
	if equip then
		st.data.equipped[item.cat] = id
		applyCosmetics(st)
	end
	pushData(st)
end

local function resetPlot(plot)
	for _, pad in plot.pads do
		pad.Color = Color3.fromRGB(60, 60, 60)
		pad.Transparency = 0.5
		pad.Lock.Enabled = true
	end
	applyTheme(plot, Cosmetics.Defaults)
	plot.signText.Text = "Empty Plot"
	plot.owner = nil
end

------------------------------------------------------------------------
-- Squad layout and selling
------------------------------------------------------------------------

local sellFootballer -- forward declaration

local function attachSellPrompt(st, padIndex, rig)
	local s = st.data.squad[tostring(padIndex)]
	if not s then
		return
	end
	local value = Roster.Income(s.id, s.golden) * Config.SellValueMultiplier()
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Sell for " .. Config.FormatMoney(value)
	prompt.ObjectText = (if s.golden then "Golden " else "")
		.. rig.entry.name
		.. " ("
		.. Roster.Ovr(s.id, s.golden)
		.. ")"
	prompt.HoldDuration = 0.6
	prompt.MaxActivationDistance = 9
	prompt.RequiresLineOfSight = false
	prompt.KeyboardKeyCode = Enum.KeyCode.F
	prompt.Parent = rig.torso
	prompt.Triggered:Connect(function(who)
		if who == st.player then
			sellFootballer(st, padIndex)
		end
	end)
end

-- Puts every squad member in place: the best XI (by OVR) on the mini pitch,
-- everyone else on the dugout seats. Rigs are rebuilt only when they change size.
-- Data keys in st.data.squad are just storage slots; where a player stands comes from rank.
local function layoutSquad(st)
	if not st.plot then
		return
	end
	local order = {}
	for key in st.data.squad do
		local idx = tonumber(key)
		if idx and not st.arriving[idx] then
			table.insert(order, idx)
		end
	end
	table.sort(order, function(a, b)
		local sa, sb = st.data.squad[tostring(a)], st.data.squad[tostring(b)]
		local oa, ob = Roster.Ovr(sa.id, sa.golden), Roster.Ovr(sb.id, sb.golden)
		if oa ~= ob then
			return oa > ob
		end
		return a < b
	end)

	local parts, cfs = {}, {}
	for rank, idx in order do
		local s = st.data.squad[tostring(idx)]
		local spot = st.plot.pads[rank]
		if not spot then
			break
		end
		local onPitch = rank <= XI_SIZE
		local mul = if onPitch then PITCH_SCALE else BENCH_SCALE
		local rig = st.rigs[idx]
		if rig and rig.mul ~= mul then
			rig.model:Destroy()
			rig = nil
		end
		if not rig then
			rig = Rig.Build(s.id, s.golden, footballersFolder, mul)
			rig.mul = mul
			rig.model:SetAttribute("Owner", st.player.UserId)
			local tag = rig.torso:FindFirstChild("Tag")
			if tag then
				tag.MaxDistance = SQUAD_TAG_DISTANCE
			end
			Cosmetics.StyleBall(rig.ball, st.data.equipped.ball)
			st.rigs[idx] = rig
			attachSellPrompt(st, idx, rig)
		end
		-- Toggle the flags so client animators re-capture the new spot
		rig.model:SetAttribute("OnPad", false)
		rig.model:SetAttribute("OnPitch", false)
		poseOnPad(rig, spot, parts, cfs)
		rig.model:SetAttribute("Rank", rank)
		rig.model:SetAttribute("Center", st.plot.model:GetAttribute("PitchCenter"))
		rig.model:SetAttribute("Home", Vector3.new(spot.Position.X, spot.Position.Y + spot.Size.X / 2, spot.Position.Z))
		rig.pendingFlag = if onPitch then "OnPitch" else "OnPad"
	end
	if #parts > 0 then
		workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	end
	for _, idx in order do
		local rig = st.rigs[idx]
		if rig and rig.pendingFlag then
			rig.model:SetAttribute(rig.pendingFlag, true)
			rig.pendingFlag = nil
		end
	end
end

function sellFootballer(st, padIndex, quiet)
	local key = tostring(padIndex)
	local s = st.data.squad[key]
	if not s then
		return 0
	end
	local value = Roster.Income(s.id, s.golden) * Config.SellValueMultiplier()
	st.data.squad[key] = nil
	local rig = st.rigs[padIndex]
	if rig then
		for i = #runners, 1, -1 do
			if runners[i].rig == rig then
				table.remove(runners, i)
			end
		end
		rig.model:Destroy()
		st.rigs[padIndex] = nil
	end
	st.arriving[padIndex] = nil
	addMoney(st, value)
	recomputeIncome(st)
	if not quiet then
		layoutSquad(st)
		pushData(st)
		notify(
			st.player,
			"Sold " .. Roster.ById[s.id].name .. " for " .. Config.FormatMoney(value),
			Color3.fromRGB(120, 255, 120)
		)
	end
	return value
end

local function freePad(st)
	local unlocked = slotCount(st)
	for i = 1, unlocked do
		if not st.data.squad[tostring(i)] then
			return i
		end
	end
	return nil
end

local function weakestPad(st)
	local worst, worstIncome = nil, math.huge
	for key, s in st.data.squad do
		local inc = Roster.Income(s.id, s.golden)
		-- Never someone on the trade table (server/Trading.luau)
		if inc < worstIncome and not (st.onTable and st.onTable[key]) then
			worst, worstIncome = tonumber(key), inc
		end
	end
	return worst, worstIncome
end

------------------------------------------------------------------------
-- Passes, potions, trophies
------------------------------------------------------------------------

local function setPass(st, key: string, on: boolean)
	st.passes[key] = on
	st.player:SetAttribute("Pass_" .. key, on)
	if key == "VIP" then
		refreshPads(st)
		buildNameTag(st)
	end
	recomputeIncome(st)
end

local function addPotion(st, seconds: number)
	st.data.potion = math.min(Config.PotionMaxSeconds, st.data.potion + seconds)
	st.player:SetAttribute("Potion", st.data.potion)
	pushData(st)
end

local function announce(text, color)
	for _, p in Players:GetPlayers() do
		notify(p, text, color)
	end
end

-- Sets trophies, handling promotion rewards, the promotion shield and demotions.
local function setTrophies(st, value: number)
	local before = leagueIndex(st)
	if st.shieldUntil and os.clock() < st.shieldUntil then
		value = math.max(value, Config.TrophyLeagues[st.shieldLeague].min)
	end
	st.data.trophies = math.max(0, math.floor(value))
	local after = leagueIndex(st)
	if after > before then
		local l = Config.TrophyLeagues[after]
		st.shieldUntil = os.clock() + Config.PromotionShield
		st.shieldLeague = after
		notify(st.player, "PROMOTED to " .. l.icon .. " " .. l.name .. "!", Config.TrophyLeagueColors[after])
		-- First time in each league: one-time reward
		for i = st.data.bestLeague + 1, after do
			local li = Config.TrophyLeagues[i]
			local coins = if li.promo > 0 then addCoins(st, li.promo) else 0
			if li.cosmetic then
				grantCosmetic(st, li.cosmetic)
			end
			Remotes.Reward:FireClient(
				st.player,
				{ kind = "promotion", league = i, coins = coins, cosmetic = li.cosmetic }
			)
			if i >= 6 then
				announce(
					st.player.DisplayName .. " reached " .. li.icon .. " " .. li.name .. "!",
					Config.TrophyLeagueColors[i]
				)
			end
		end
		st.data.bestLeague = math.max(st.data.bestLeague, after)
	elseif after < before then
		local l = Config.TrophyLeagues[after]
		notify(st.player, "Relegated to " .. l.icon .. " " .. l.name, Color3.fromRGB(255, 140, 120))
	end
	updateStats(st)
	if after ~= before then
		recomputeIncome(st)
		buildNameTag(st)
	end
end

------------------------------------------------------------------------
-- Coins from collecting
------------------------------------------------------------------------

local function rewardPopup(st, info)
	Remotes.Reward:FireClient(st.player, info)
end

local function checkCollection(st, entry)
	local d = st.data
	st.discoveredCount += 1
	-- Whole club
	local clubKey = "C:" .. entry.club
	local clubList = byClub[entry.club]
	if not d.completed[clubKey] and #clubList >= Config.ClubCompleteMin then
		local all = true
		for _, e in clubList do
			if not d.discovered[e.id] then
				all = false
				break
			end
		end
		if all then
			d.completed[clubKey] = true
			local got = addCoins(st, Config.ClubCompleteCoins)
			rewardPopup(st, { kind = "club", club = entry.club, coins = got })
		end
	end
	-- Whole roster league
	local leagueKey = "L:" .. entry.league
	if not d.completed[leagueKey] then
		local all = true
		for _, e in Roster.ByLeague[entry.league] do
			if not d.discovered[e.id] then
				all = false
				break
			end
		end
		if all then
			d.completed[leagueKey] = true
			local got = addCoins(st, Config.LeagueCompleteCoins)
			rewardPopup(st, { kind = "league", league = entry.league, coins = got })
			announce(
				st.player.DisplayName .. " completed the " .. Roster.LeagueById[entry.league].name .. "!",
				Color3.fromRGB(255, 220, 90)
			)
		end
	end
end

------------------------------------------------------------------------
-- Players joining / leaving
------------------------------------------------------------------------

local function teleportToPlot(st, character)
	if not st.plot then
		return
	end
	local hrp = character:WaitForChild("HumanoidRootPart", 5)
	if hrp then
		task.wait()
		character:PivotTo(CFrame.lookAt(Vector3.new(st.plot.x + 6, 4, -10), Vector3.new(st.plot.x + 6, 4, 10)))
	end
end

local function spawnSquad(st)
	for key, s in st.data.squad do
		local idx = tonumber(key)
		if idx and Roster.ById[s.id] and st.plot.pads[idx] then
			continue
		end
		st.data.squad[key] = nil
	end
	layoutSquad(st)
end

local function onPlayerAdded(player)
	Analytics.Onboard(player, "Joined")
	local plot = nil
	for _, p in plots do
		if not p.owner then
			plot = p
			break
		end
	end
	if plot then
		plot.owner = player -- claim it now so a second joiner can't take it while we load
	end

	local ls = Instance.new("Folder")
	ls.Name = "leaderstats"
	local cash = Instance.new("StringValue")
	cash.Name = "Cash"
	cash.Parent = ls
	local trophies = Instance.new("IntValue")
	trophies.Name = "Trophies"
	trophies.Parent = ls
	local league = Instance.new("StringValue")
	league.Name = "League"
	league.Parent = ls
	ls.Parent = player

	local data, canSave = loadData(player)
	if not player.Parent then
		if plot then
			plot.owner = nil
		end
		return
	end
	local st = {
		player = player,
		data = data,
		canSave = canSave,
		loaded = false,
		plot = plot,
		rigs = {},
		arriving = {}, -- pads whose new player is still running home
		income = 0,
		kicking = false,
		lastKick = 0,
		lastMatch = -math.huge,
		inMatch = false,
		passes = {},
		receiptSet = {},
		discoveredCount = 0,
	}
	for _ in data.discovered do
		st.discoveredCount += 1
	end
	Shop.IndexReceipts(st)
	states[player] = st

	if plot then
		plot.signText.Text = player.DisplayName .. "'s Squad"
		player:SetAttribute("Plot", plot.index)
	else
		notify(player, "Server is full of plots, sorry!", Color3.fromRGB(255, 80, 80))
	end

	player:SetAttribute("Coins", data.coins)
	player:SetAttribute("Potion", data.potion)
	setMoney(st, data.money)
	task.spawn(Shop.CheckPolicy, player)
	Shop.CheckPasses(player, st)
	if plot then
		refreshPads(st)
		spawnSquad(st)
	end
	recomputeIncome(st)
	-- Offline earnings: the squad kept playing while you were away
	local away = if data.lastSeen > 0 then os.time() - data.lastSeen else 0
	if away >= Config.OfflineMinSeconds and st.income > 0 then
		local secs = math.min(away, Config.OfflineMaxSeconds)
		local earned = math.floor(st.income * secs * Config.OfflineRate)
		if earned > 0 then
			addMoney(st, earned)
			st.offline = { amount = earned, seconds = secs, away = away }
		end
	end
	st.loaded = true
	applyCosmetics(st)
	pushData(st)
	if data.refund then
		notify(player, "Upgrades changed: refunded " .. Config.FormatMoney(data.refund), Color3.fromRGB(120, 255, 140))
		data.refund = nil
	end

	player.CharacterAdded:Connect(function(c)
		st.training = false
		teleportToPlot(st, c)
		c:WaitForChild("Head", 5)
		buildNameTag(st)
	end)
	if player.Character then
		task.spawn(teleportToPlot, st, player.Character)
		buildNameTag(st)
	end
end

local function clearSquadModels(st)
	for _, rig in st.rigs do
		rig.model:Destroy()
	end
	st.rigs = {}
	st.arriving = {}
	for i = #runners, 1, -1 do
		if runners[i].st == st then
			if runners[i].rig.model.Parent then
				runners[i].rig.model:Destroy()
			end
			table.remove(runners, i)
		end
	end
end

local pendingChallenges = {} -- [targetPlayer] = { from = Player, expires = number }
local rankedQueue = {} -- [Player] = os.clock() when they started searching

local function onPlayerRemoving(player)
	pendingChallenges[player] = nil
	rankedQueue[player] = nil
	lastCall[player] = nil
	local st = states[player]
	if not st then
		return
	end
	saveData(player)
	clearSquadModels(st)
	if st.plot then
		resetPlot(st.plot)
	end
	states[player] = nil
end

Players.PlayerAdded:Connect(onPlayerAdded)
Players.PlayerRemoving:Connect(onPlayerRemoving)
Trading.Init({
	states = states,
	allow = allow,
	notify = notify,
	slotCount = slotCount,
	freePad = freePad,
	recomputeIncome = recomputeIncome,
	layoutSquad = layoutSquad,
	checkCollection = checkCollection,
	pushData = pushData,
	saveData = saveData,
})
for _, p in Players:GetPlayers() do
	task.spawn(onPlayerAdded, p)
end

-- Save everyone in parallel when the server shuts down (Roblox allows ~30 s)
game:BindToClose(function()
	local pending = 0
	for _, p in Players:GetPlayers() do
		pending += 1
		task.spawn(function()
			saveData(p)
			pending -= 1
		end)
	end
	local t0 = os.clock()
	while pending > 0 and os.clock() - t0 < 25 do
		task.wait(0.1)
	end
end)

task.spawn(function()
	while true do
		task.wait(60)
		for _, p in Players:GetPlayers() do
			task.spawn(saveData, p)
		end
	end
end)

------------------------------------------------------------------------
-- Kicking
------------------------------------------------------------------------

local function rollRarity(zone, mult)
	local weights = Config.WeightsFor(zone, mult)
	local total = 0
	for _, w in weights do
		total += w
	end
	local roll = rng:NextNumber() * total
	for i, w in weights do
		roll -= w
		if roll <= 0 and w > 0 then
			return i
		end
	end
	for i = #weights, 1, -1 do
		if weights[i] > 0 then
			return i
		end
	end
	return 1
end

local function pickFootballer(rarity)
	for r = rarity, 1, -1 do
		local list = Roster.ByRarity[r]
		if #list > 0 then
			return list[rng:NextInteger(1, #list)]
		end
	end
	return Roster.List[1]
end

local function groundY(z)
	-- Mini pitches (z -27 to -117) sit on the plot bases (z -12 to -186)
	return if z < -27 and z > -117 then 0.8 elseif z < -11 and z > -186 then 0.6 else 0
end

local CELEBRATIONS = { "siuu", "kneeslide", "backflip", "airplane", "juggle", "skypoint", "dive", "robot", "cartwheel" }
-- Ball tricks: rarer players are more likely to show off with one
local TRICKS = { "rainbow", "bicycle", "skyhigh" }
local CELEB_DUR = { rainbow = 1.7, bicycle = 2.1, skyhigh = 2.4, dive = 2.2, robot = 2, cartwheel = 1.9 }
local TRAP_TIME = 0.65 -- first touch: kill the ball dead before celebrating
local SIGNATURE =
	{ Pendaldo = "siuu", Pessi = "skypoint", Mbappy = "airplane", Ronaldinhoo = "juggle", Pelay = "backflip" }

local function onLand(st, landPos: Vector3, zone: number, distance: number, start: Vector3, roll: number)
	st.kicking = false
	if not st.player.Parent or not st.plot then
		return
	end
	local mult = luckMult(st)
	local rarity = rollRarity(zone, mult)
	-- A new player's first few kicks always include a decent player or two
	local floor = Config.StarterPull(st.data.kicks + 1)
	if floor then
		rarity = math.max(rarity, floor)
	end
	-- Pity timers: a dry spell always ends in a Rare (short) or an Epic (longer)
	for _, p in Config.Pity do
		local tier = Config.RarityIndex[p.rarity]
		if st.data[p.key] + 1 >= p.kicks then
			rarity = math.max(rarity, tier)
		end
	end
	for _, p in Config.Pity do
		st.data[p.key] = if rarity >= Config.RarityIndex[p.rarity] then 0 else st.data[p.key] + 1
	end
	st.data.bestZone = math.max(st.data.bestZone, zone)
	local entry = pickFootballer(rarity)
	if AD and st.data.kicks == 0 then
		entry, rarity = AD, AD.rarity
	end
	local golden = not AD and rng:NextNumber() < Config.GoldenChanceFor(mult)
	local paidLuck = hasPass(st, "LuckyBoots") or st.data.potion > 0
	local income = Roster.Income(entry.id, golden)

	local isNew = not st.data.discovered[entry.id]
	st.data.discovered[entry.id] = true
	st.data.kicks += 1
	Analytics.Kicked(st.player, st.data.kicks)
	st.data.totalDistance += math.floor(distance)
	questProgress(st, "kick", 1)
	questProgress(st, "distance", math.floor(distance))
	if rarity >= Config.RarityIndex.Rare then
		st.data.rareCaught += 1
	end
	if zone >= 3 then
		questProgress(st, "far", 1)
	end

	local pad = freePad(st)
	local result = { id = entry.id, golden = golden, isNew = isNew, zone = zone, distance = math.floor(distance) }
	if not pad then
		local weakest, weakestIncome = weakestPad(st)
		if weakest and income > weakestIncome then
			local old = st.data.squad[tostring(weakest)]
			result.replaced = Roster.ById[old.id].name
			-- Quietly: a "Sold ..." toast now, while the ball is still landing, would give
			-- away that the catch beats someone in the squad. The reveal card says it instead.
			result.replacedFor = sellFootballer(st, weakest, true)
			layoutSquad(st)
			pad = weakest
		else
			local value = income * Config.SellValueMultiplier()
			addMoney(st, value)
			result.autoSold = value
		end
	end

	local rig = Rig.Build(entry.id, golden, footballersFolder)
	-- Catches land far outside the streaming radius, so without this the catcher's client
	-- gets the model with no parts: no silhouette, no hatch, no odds cutscene. Keep it sent
	-- to them for the whole run home (it's destroyed, or swapped for a lineup rig, on arrival).
	rig.model.ModelStreamingMode = Enum.ModelStreamingMode.PersistentPerPlayer
	rig.model:AddPersistentPlayer(st.player)
	rig.model:SetAttribute("Owner", st.player.UserId)
	rig.model:SetAttribute("CelebFx", st.data.equipped.celebration)
	Cosmetics.StyleBall(rig.ball, st.data.equipped.ball)
	local h = Rig.RootHeight(rig)
	-- The kicked ball bounced and rolled `roll` studs past where it first landed (the client
	-- draws that). The player stands just behind it, facing home, ball at their feet.
	local dir = Vector3.new(landPos.X - start.X, 0, landPos.Z - start.Z).Unit
	local rest = landPos + dir * roll
	local face = Vector3.new(st.plot.x - rest.X, 0, -4 - rest.Z).Unit
	local standAt = rest - face * 1.3 * rig.S
	landPos = Vector3.new(standAt.X, 0, standAt.Z)
	do
		local parts, cfs = {}, {}
		local root = Vector3.new(landPos.X, h, landPos.Z)
		Rig.Pose(rig, CFrame.lookAt(root, root + face), {}, parts, cfs)
		table.insert(parts, rig.ball)
		table.insert(cfs, CFrame.new(rest.X, 0.9, rest.Z))
		workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	end
	-- Mystery phase: clients show a black silhouette and roll the odds up until RevealAt
	local hold = Config.RevealHold[entry.rarity] + (if golden then 0.6 else 0)
	-- A GOAT then gets an entrance (client/GoatEntrance.luau) that ends out in front of the goal
	local entrance = Config.EntranceLength(entry)
	rig.model:SetAttribute("RevealAt", workspace:GetServerTimeNow() + hold + entrance)
	local standing = landPos
	if entrance > 0 then
		local stage = landPos + face * math.clamp(landPos.Z - 30, 12, Config.GoatStage)
		result.entrance = entrance
		result.stage = stage
		standing = stage
		-- Everyone's client is hiding the real rig by now, so it moves out of sight
		task.delay(hold + 1.5, function()
			if rig.model.Parent then
				local parts, cfs = {}, {}
				local root = Vector3.new(stage.X, h, stage.Z)
				Rig.Pose(rig, CFrame.lookAt(root, root + face), {}, parts, cfs)
				table.insert(parts, rig.ball)
				table.insert(cfs, CFrame.new(stage + face * 1.3 * rig.S + Vector3.new(0, 0.9, 0)))
				workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
			end
		end)
	end

	local waypoints = { Vector3.new(st.plot.x + rng:NextNumber(-6, 6), 0, 6) }
	if pad then
		st.data.squad[tostring(pad)] = { id = entry.id, golden = golden, paid = paidLuck }
		st.rigs[pad] = rig
		st.arriving[pad] = true
		recomputeIncome(st)
		table.insert(waypoints, Vector3.new(st.plot.x, 0, -14))
		table.insert(waypoints, Vector3.new(st.plot.x, 0, -30))
	else
		table.insert(waypoints, Vector3.new(st.plot.x, 0, -4))
	end

	local celeb = SIGNATURE[entry.name]
	if not celeb then
		local trickChance = 0.3 + entry.rarity * 0.07
		celeb = if rng:NextNumber() < trickChance
			then TRICKS[rng:NextInteger(1, #TRICKS)]
			else CELEBRATIONS[rng:NextInteger(1, #CELEBRATIONS)]
	end
	table.insert(runners, {
		st = st,
		rig = rig,
		pos = Vector3.new(standing.X, 0, standing.Z),
		face = face,
		waypoints = waypoints,
		pad = pad,
		celeb = celeb,
		-- Hatch, then the knee slide in (client/Mystery.luau), or a GOAT's whole entrance
		hold = hold + (if entrance > 0 then entrance + 0.6 else Config.RevealSlide),
		celebTime = 0,
		trapTime = 0,
		celebDur = CELEB_DUR[celeb] or (if entry.rarity >= 5 then 2.2 else 1.6),
		phase = 0,
		-- Far catches sprint home faster so nobody waits half a minute
		speed = math.max(rest.Z / 7, Config.RunnerSpeed) + entry.rarity * 4,
	})

	result.model = rig.model
	result.celebration = celeb
	result.hold = hold
	result.odds = Roster.Odds(entry.id, golden)
	Remotes.Caught:FireClient(st.player, result)
	if isNew or rarity >= Config.RarityIndex.Rare then
		-- After the reveal, so the Coins pop and the quest toasts don't spoil it
		task.delay(hold + entrance + 0.5, function()
			if states[st.player] ~= st then
				return
			end
			if rarity >= Config.RarityIndex.Rare then
				questProgress(st, "rare", 1)
			end
			if rarity >= Config.RarityIndex.Epic then
				questProgress(st, "epic", 1)
			end
			if isNew then
				questProgress(st, "new", 1)
				checkCollection(st, entry)
				pushData(st)
			end
		end)
	end
	pushData(st)

	if entry.rarity >= Config.RarityIndex.Mythic then
		local r = Config.Rarities[entry.rarity]
		task.delay(hold + entrance, function()
			for _, p in Players:GetPlayers() do
				if p ~= st.player then
					notify(
						p,
						string.format(
							"%s just caught %s %s! (%s)",
							st.player.DisplayName,
							r.name,
							entry.name,
							Config.FormatOdds(result.odds)
						),
						r.color
					)
				end
			end
		end)
	end
end

Remotes.KickRequest.OnServerEvent:Connect(function(player, power, aim)
	local st = states[player]
	if not st or not st.loaded or not st.plot or st.kicking or st.training then
		return
	end
	local now = os.clock()
	if now - st.lastKick < Config.KickCooldown then
		return
	end
	if type(power) ~= "number" or power ~= power then
		return
	end
	power = math.clamp(power, 0, 1)
	if type(aim) ~= "number" or aim ~= aim then
		aim = 0
	end
	aim = math.clamp(aim, -1, 1)
	st.kicking = true
	st.lastKick = now

	local carry, roll, distance, perfect = Config.Shot(st.data, power, rng:NextNumber())

	local start = st.plot.kickSpot.Position + Vector3.new(0, 1, 0)
	-- The aim picks left or right of the pitch; it never changes the distance or the odds
	local side = aim * math.min(Config.AimMaxStuds, carry * Config.AimSpread)
		+ rng:NextNumber(-1, 1) * math.min(6, carry * 0.008)
	local landX = math.clamp(start.X + side, -Config.PitchWidth / 2 + 10, Config.PitchWidth / 2 - 10)
	local land = Vector3.new(landX, 0, start.Z + carry)
	-- The zone is wherever the ball finally stops, so the bounce and roll count
	local zone = Config.ZoneForDistance(math.max(0, start.Z + distance))
	local flight = Config.FlightTime(carry)
	local height = Config.FlightHeight(carry)
	local style = {
		ball = st.data.equipped.ball,
		trail = st.data.equipped.trail,
		goal = Config.PickGoalStyle(rng:NextNumber()),
	}

	Remotes.BallKicked:FireAllClients(player.UserId, start, land, flight, height, perfect, zone, style, roll)
	task.delay(flight + Config.RollTime(carry, roll), onLand, st, land, zone, distance, start, roll)
end)

------------------------------------------------------------------------
-- Runner animation (server-side, anchored parts moved in bulk)
------------------------------------------------------------------------

local function easeOut(t)
	return 1 - (1 - t) ^ 3
end

local function lerp(a, b, t)
	return a + (b - a) * t
end

-- First touch as the revealed player receives the ball: flick it up off the foot,
-- cushion it on the chest, let it drop dead at their feet. t is 0..1.
local function trapFrame(r, t)
	local rig = r.rig
	local S = rig.S
	local h = Rig.RootHeight(rig)
	local base = Vector3.new(r.pos.X, h, r.pos.Z)
	local face = r.face
	local chestY = h + 0.6 * S
	local fwd, y
	if t < 0.45 then
		local a = easeOut(t / 0.45)
		fwd, y = lerp(1.3, 0.8, a), lerp(0.9, chestY, a)
	else
		local a = (t - 0.45) / 0.55
		fwd = lerp(0.8, 1.3, a)
		y = chestY + 4 * S * a * (1 - a) - (chestY - 0.9) * a * a
	end
	local flick = if t < 0.25 then math.sin(t / 0.25 * math.pi) * 1.1 else 0
	local chest = if t > 0.35 and t < 0.6 then math.sin((t - 0.35) / 0.25 * math.pi) else 0
	local cushion = if t > 0.85 then math.sin((t - 0.85) / 0.15 * math.pi) * 0.4 else 0
	return CFrame.lookAt(base, base + face),
		{ legR = flick + cushion, lean = -0.3 * chest, side = 0.25 + 0.3 * chest, nod = -0.3 * (1 - chest) },
		CFrame.new(r.pos + face * fwd * S + Vector3.new(0, y, 0))
end

-- Returns root CFrame, pose table and ball CFrame for a celebration at time t (0..1).
local function celebrationFrame(r, t)
	local rig = r.rig
	local S = rig.S
	local h = Rig.RootHeight(rig)
	local base = Vector3.new(r.pos.X, h, r.pos.Z)
	local face = r.face
	local look = CFrame.lookAt(base, base + face)
	local ballRest = CFrame.new(r.pos + face * 1.3 * S + Vector3.new(0, 0.9, 0))
	local c = r.celeb

	if c == "siuu" then
		-- Jump, spin 180, land arms out: SIUUU
		local jt = math.clamp((t - 0.15) / 0.5, 0, 1)
		local hop = math.sin(jt * math.pi) * 3.2
		local yaw = easeOut(jt) * math.pi
		local landed = t > 0.65
		return look * CFrame.Angles(0, yaw, 0),
			{
				bob = hop - (if landed then 0.25 else 0),
				side = if landed then 0.55 else 0.2,
				raise = if jt > 0 and not landed then 0.6 else 0,
				legL = if landed then -0.35 else 0.3,
				legR = if landed then 0.35 else 0.3,
			},
			ballRest
	elseif c == "kneeslide" then
		local slide = easeOut(math.clamp(t / 0.6, 0, 1)) * 10
		local kneel = math.clamp(t / 0.2, 0, 1)
		local root = CFrame.lookAt(base + face * slide, base + face * (slide + 1))
		return root,
			{ bob = -0.9 * kneel, lean = -0.45 * kneel, raise = 0.9, legL = -1.4 * kneel, legR = -1.4 * kneel },
			ballRest
	elseif c == "backflip" then
		local ft = math.clamp((t - 0.1) / 0.6, 0, 1)
		local hop = math.sin(ft * math.pi) * 4.5
		local spin = easeOut(ft) * math.pi * 2
		local tuck = math.sin(ft * math.pi)
		local root = look * CFrame.new(0, hop * S, 0) * CFrame.Angles(spin, 0, 0)
		return root, { raise = if ft >= 1 then 1 else 0.4 * tuck, legL = 1.3 * tuck, legR = 1.3 * tuck }, ballRest
	elseif c == "airplane" then
		local a = t * math.pi * 1.8
		local radius = 5
		local center = base - Vector3.new(radius, 0, 0)
		local pos = center + Vector3.new(math.cos(a) * radius, 0, math.sin(a) * radius)
		local tangent = Vector3.new(-math.sin(a), 0, math.cos(a))
		local swing = math.sin(t * 30)
		return CFrame.lookAt(pos, pos + tangent) * CFrame.Angles(0, 0, -0.35),
			{ side = 1, leg = swing * 0.8, bob = math.abs(math.cos(t * 30)) * 0.2 },
			ballRest
	elseif c == "juggle" then
		local bounce = (t * 5) % 1
		local kickLeg = math.floor(t * 5) % 2 == 0
		local ballY = 1 + math.sin(bounce * math.pi) * 4
		local kick = if bounce < 0.2 then (0.2 - bounce) * 4 else 0
		local ball = CFrame.new(base + face * 1.1 * S + Vector3.new(0, ballY - h, 0))
		return look, { legR = if kickLeg then kick else 0, legL = if kickLeg then 0 else kick, side = 0.35 }, ball
	elseif c == "rainbow" then
		-- Drag the ball back with the sole, heel-flick it over their own head, trap it in front
		local function at(fwd, y)
			return CFrame.new(r.pos + face * fwd * S + Vector3.new(0, y, 0))
		end
		if t < 0.2 then
			local a = t / 0.2
			return look, { legR = lerp(0.5, -0.3, a), side = 0.3 }, at(lerp(1.3, -0.7, a), 0.9)
		elseif t < 0.75 then
			local a = (t - 0.2) / 0.55
			local heel = if a < 0.3 then -math.sin(a / 0.3 * math.pi) * 1.5 else 0
			local y = 0.9 + 4 * (h + 2.6 * S) * a * (1 - a)
			return look,
				{ legR = heel, side = 0.6, lean = 0.2, nod = 0.5 * math.sin(a * math.pi) },
				at(lerp(-0.7, 1.7, a), y)
		elseif t < 0.85 then
			local a = (t - 0.75) / 0.1
			return look, { legR = math.sin(a * math.pi) * 0.6, side = 0.4 }, at(lerp(1.7, 1.3, a), 0.9)
		end
		local hop = math.sin((t - 0.85) / 0.15 * math.pi) * 1.2
		return look, { bob = hop, raise = 1 }, ballRest
	elseif c == "bicycle" then
		-- Pop it up off the knee, flip backwards and scissor it into the sky; it drops back to their feet
		local strikeY = h + 5 * S
		local ballCf
		if t < 0.5 then
			local a = easeOut(t / 0.5)
			ballCf = CFrame.new(r.pos + face * lerp(1.3, 0, a) * S + Vector3.new(0, lerp(0.9, strikeY, a), 0))
		else
			local a = (t - 0.5) / 0.5
			local y = lerp(strikeY, 0.9, a) + 4 * 20 * a * (1 - a)
			local fwd = lerp(0, 1.3, a) * S - 7 * math.sin(a * math.pi)
			ballCf = CFrame.new(r.pos + face * fwd + Vector3.new(0, y, 0))
		end
		local knee = if t < 0.18 then math.sin(t / 0.18 * math.pi) * 1.3 else 0
		local ft = math.clamp((t - 0.3) / 0.45, 0, 1)
		local hop = math.sin(ft * math.pi) * 4.5
		local spin = easeOut(ft) * math.pi * 2
		local strike = if ft > 0.3 and ft < 0.7 then math.sin((ft - 0.3) / 0.4 * math.pi) else 0
		local root = look * CFrame.new(0, hop * S, 0) * CFrame.Angles(spin, 0, 0)
		local landed = ft >= 1
		return root,
			{
				legR = knee + strike * 2.3,
				legL = -strike * 0.8,
				side = if landed then 0 else 0.7,
				raise = if landed and t > 0.85 then 1 else 0,
			},
			ballCf
	elseif c == "skyhigh" then
		-- Three keepy-ups, smash it straight up, wait under it and head it down to their feet
		local headY = h + 2.2 * S
		local function at(fwd, y)
			return CFrame.new(r.pos + face * fwd * S + Vector3.new(0, y, 0))
		end
		if t < 0.3 then
			local bounce = (t / 0.1) % 1
			local kick = if bounce < 0.25 then (0.25 - bounce) * 4 else 0
			return look, { legR = kick, side = 0.35 }, at(1.1, 0.9 + math.sin(bounce * math.pi) * 3)
		elseif t < 0.38 then
			local a = (t - 0.3) / 0.08
			return look, { legR = math.sin(a * math.pi) * 1.7, lean = -0.2, side = 0.5 }, at(1.1, 0.9 + a * 0.6)
		elseif t < 0.82 then
			local a = (t - 0.38) / 0.44
			local y = lerp(1.5, headY, a) + 4 * 30 * a * (1 - a)
			return look,
				{ nod = 0.7, side = 0.4, lean = -0.15, bob = math.sin(a * math.pi * 4) * 0.1 },
				at(lerp(1.1, 0.3, a), y)
		end
		local a = (t - 0.82) / 0.18
		local y = lerp(headY, 0.9, a) + 4 * 2 * S * a * (1 - a)
		local jump = if a < 0.5 then math.sin(a * 2 * math.pi) * 1 else 0
		return look,
			{ bob = jump, nod = -0.6 * math.sin(math.min(a * 2, 1) * math.pi), raise = if a > 0.6 then 1 else 0 },
			at(lerp(0.3, 1.3, a), y)
	elseif c == "dive" then
		-- Superman: a few running steps, launch flat out, belly-slide on the grass with
		-- both arms out in front, then pop up and throw the arms up. The ball goes too.
		local run = math.clamp(t / 0.18, 0, 1)
		local fly = math.clamp((t - 0.18) / 0.14, 0, 1)
		local slideA = easeOut(math.clamp((t - 0.32) / 0.38, 0, 1))
		local up = math.clamp((t - 0.78) / 0.12, 0, 1)
		local fwd = run * 3 + fly * 3 + slideA * 7
		local pitch = (math.sin(fly * math.pi / 2) - up) * math.pi / 2
		local y = lerp(h, 0.7 * S, math.sin(fly * math.pi / 2) - up) + math.sin(fly * math.pi) * 1.5
		local root = CFrame.lookAt(
			Vector3.new(base.X, y, base.Z) + face * fwd,
			Vector3.new(base.X, y, base.Z) + face * (fwd + 1)
		) * CFrame.Angles(-pitch, 0, 0)
		local flat = math.sin(fly * math.pi / 2) - up
		local stride = if run < 1 then math.sin(t * 60) * 0.9 else 0
		return root,
			{
				leg = stride,
				arm = -stride,
				raise = if t > 0.9 then 1 else flat,
				nod = -0.6 * flat,
			},
			CFrame.new(r.pos + face * (fwd + 1.6 * S) + Vector3.new(0, 0.9, 0))
	elseif c == "robot" then
		-- The Robot: jerky stepped turns, arms locked at right angles, head ticking
		local step = math.floor(t * 8)
		local yaw = ({ 0, 0.5, 0.5, 0, -0.5, -0.5, 0, 0 })[step + 1] or 0
		local tick = math.floor(t * 16) % 2
		return look * CFrame.Angles(0, yaw, 0),
			{
				armL = 1.57,
				armR = if step % 2 == 0 then 1.57 else 0.4,
				bob = tick * 0.15,
				turn = if step % 4 < 2 then 0.5 else -0.5,
				legL = if step % 2 == 1 then 0.4 else 0,
			},
			ballRest
	elseif c == "cartwheel" then
		-- Two cartwheels: out to the side and back again
		local out = t < 0.5
		local a = easeOut(if out then t / 0.5 else (t - 0.5) / 0.5)
		local spin = a * math.pi * 2 * (if out then 1 else -1)
		local right = look.RightVector
		local dx = (if out then a else 1 - a) * 7
		-- Upside down the body pivots on the hands, so the hips rise
		local lift = (1 - math.cos(spin)) / 2 * 2.6 * S
		local root = CFrame.lookAt(
			base + right * dx + Vector3.new(0, lift, 0),
			base + right * dx + Vector3.new(0, lift, 0) + face
		) * CFrame.Angles(0, 0, spin)
		return root, { side = 1, raise = 0.6, legL = 0.5, legR = -0.5 }, ballRest
	else -- skypoint
		local hop = math.sin(math.clamp(t / 0.3, 0, 1) * math.pi) * 1.5
		return look, { bob = hop, raise = 1 }, ballRest
	end
end

RunService.Heartbeat:Connect(function(dt)
	if #runners == 0 then
		return
	end
	local parts, cfs = {}, {}
	for i = #runners, 1, -1 do
		local r = runners[i]
		local rig = r.rig
		if not rig.model.Parent then
			table.remove(runners, i)
			continue
		end
		local S = rig.S
		local h = Rig.RootHeight(rig)

		if r.hold > 0 then
			r.hold -= dt
			continue
		end
		if r.trapTime < TRAP_TIME then
			r.trapTime += dt
			local root, pose, ballCf = trapFrame(r, math.clamp(r.trapTime / TRAP_TIME, 0, 1))
			Rig.Pose(rig, root, pose, parts, cfs)
			table.insert(parts, rig.ball)
			table.insert(cfs, ballCf)
			continue
		end
		if r.celebTime < r.celebDur then
			r.celebTime += dt
			local root, pose, ballCf = celebrationFrame(r, math.clamp(r.celebTime / r.celebDur, 0, 1))
			Rig.Pose(rig, root, pose, parts, cfs)
			table.insert(parts, rig.ball)
			table.insert(cfs, ballCf)
			if r.celebTime >= r.celebDur and r.celeb == "kneeslide" then
				r.pos += r.face * 10
			elseif r.celebTime >= r.celebDur and r.celeb == "dive" then
				r.pos += r.face * 13
			end
			continue
		end

		local target = r.waypoints[1]
		local flat = Vector3.new(target.X - r.pos.X, 0, target.Z - r.pos.Z)
		local dist = flat.Magnitude
		local step = r.speed * dt
		if dist <= step then
			r.pos = Vector3.new(target.X, 0, target.Z)
			table.remove(r.waypoints, 1)
			if #r.waypoints == 0 then
				table.remove(runners, i)
				if r.pad and r.st.rigs[r.pad] == rig then
					-- Swap the full-size runner for a lineup-sized player in their spot
					r.st.arriving[r.pad] = nil
					layoutSquad(r.st)
				else
					rig.model:Destroy()
				end
				continue
			end
		else
			r.pos += flat.Unit * step
		end
		r.phase += dt * math.min(r.speed, 320) * 0.22
		local dir = if dist > 0.01 then flat.Unit else r.face
		local y = groundY(r.pos.Z) + h
		local pos = Vector3.new(r.pos.X, y, r.pos.Z)
		local swing = math.sin(r.phase) * 0.9
		local bob = math.abs(math.cos(r.phase)) * 0.25
		Rig.Pose(
			rig,
			CFrame.lookAt(pos, pos + dir),
			{ leg = swing, arm = swing * 0.9, bob = bob, lean = 0.12 },
			parts,
			cfs
		)
		-- Dribble: the ball rolls just ahead, tapped every other stride
		local tap = math.abs(math.sin(r.phase * 0.5))
		local ballPos = Vector3.new(r.pos.X, groundY(r.pos.Z) + 0.9, r.pos.Z) + dir * (1.2 + tap * 1.4) * S
		table.insert(parts, rig.ball)
		table.insert(cfs, CFrame.new(ballPos) * CFrame.Angles(r.phase * 2, 0, 0))
	end
	if #parts > 0 then
		workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	end
end)

------------------------------------------------------------------------
-- Income and potions
------------------------------------------------------------------------

task.spawn(function()
	while true do
		task.wait(1)
		for _, st in states do
			if st.income > 0 then
				addMoney(st, st.income)
			end
			if st.data.potion > 0 then
				st.data.potion = math.max(0, st.data.potion - 1)
				st.player:SetAttribute("Potion", st.data.potion)
				if st.data.potion == 0 then
					notify(st.player, "Your Luck Potion wore off", Color3.fromRGB(200, 200, 220))
					pushData(st)
				end
			end
		end
	end
end)

------------------------------------------------------------------------
-- Upgrades, selling, rebirth
------------------------------------------------------------------------

local upgradeKeys = {}
for name, u in Config.Upgrades do
	upgradeKeys[name] = u.key
end

Remotes.BuyUpgrade.OnServerInvoke = function(player, name)
	local st = states[player]
	if type(name) ~= "string" or not upgradeKeys[name] then
		return false, "Unknown upgrade"
	end
	if not st or not st.loaded then
		return false, "Loading..."
	end
	if not allow(player, "upgrade", 0.15) then
		return false, "Slow down!"
	end
	local key = upgradeKeys[name]
	local level = st.data[key]
	if Config.UpgradeMaxed(name, level) then
		return false, "Maxed out!"
	end
	local cost = Config.UpgradeCost(name, level)
	if st.data.money < cost then
		return false, "Not enough cash"
	end
	setMoney(st, st.data.money - cost)
	st.data[key] = level + 1
	Analytics.Onboard(player, "Upgrade")
	if name == "Slots" then
		refreshPads(st)
	end
	recomputeIncome(st) -- Club Level raises income with every upgrade
	pushData(st)
	return true, snapshot(st)
end

------------------------------------------------------------------------
-- Quests page: claiming daily, weekly and lifetime rewards
------------------------------------------------------------------------

-- Pays one reward. Returns coins and cash paid, or nil if there was nothing to claim.
-- kind: "daily" or "weekly" (key = quest number, or "bonus" for the whole set), or "life".
local function claimOne(st, kind, key): (number?, number?)
	local set = type(kind) == "string" and Config.QuestSets[kind]
	if set then
		local kinds = ensureQuests(st, set)
		local q = st.data[set.field]
		if key == "bonus" then
			if q.bonus then
				return nil
			end
			for i = 1, #kinds do
				if not q.done[i] then
					return nil
				end
			end
			q.bonus = true
			local cash = questCash(st, set, set.bonusSeconds)
			addMoney(st, cash)
			return addCoins(st, set.bonusCoins), cash
		end
		if type(key) ~= "number" or not kinds[key] or not q.done[key] or q.claimed[key] then
			return nil
		end
		q.claimed[key] = true
		local cash = questCash(st, set, set.cashSeconds)
		addMoney(st, cash)
		return addCoins(st, set.coins), cash
	elseif kind == "life" then
		local track = type(key) == "string" and Config.LifetimeById[key]
		if not track then
			return nil
		end
		local tier = (st.data.life[key] or 0) + 1
		local goal = track.goals[tier]
		if not goal or lifeStat(st, key) < goal then
			return nil
		end
		st.data.life[key] = tier
		local coins, cash = Config.LifetimeReward(tier, st.income)
		addMoney(st, cash)
		return addCoins(st, coins), cash
	end
	return nil
end

Remotes.ClaimQuest.OnServerInvoke = function(player, kind, key)
	local st = states[player]
	if not st or not st.loaded then
		return false, "Loading..."
	end
	if not allow(player, "claim", 0.2) then
		return false, "Slow down!"
	end
	local coins, cash = 0, 0
	if kind == "all" then
		-- Every reward that's ready: daily and weekly quests, their bonuses, each lifetime goal
		for name, set in Config.QuestSets do
			for i = 1, set.count do
				local c, m = claimOne(st, name, i)
				coins += c or 0
				cash += m or 0
			end
			local c, m = claimOne(st, name, "bonus")
			coins += c or 0
			cash += m or 0
		end
		for _, t in Config.Lifetime do
			repeat
				local c, m = claimOne(st, "life", t.id)
				coins += c or 0
				cash += m or 0
			until c == nil
		end
	else
		local c, m = claimOne(st, kind, key)
		if not c then
			return false, "Nothing to claim"
		end
		coins, cash = c, m or 0
	end
	if coins == 0 and cash == 0 then
		return false, "Nothing to claim"
	end
	Analytics.Onboard(player, "Quest")
	pushData(st)
	return true, { coins = coins, cash = cash }
end

local SELL_LIMITS = { commons = 2, belowRare = 3, belowEpic = 4 } -- sell rarities below this index

Remotes.SellPad.OnServerInvoke = function(player, which)
	local st = states[player]
	if not st or not st.loaded then
		return false
	end
	if not allow(player, "sell", 0.25) then
		return false, "Slow down!"
	end
	local limit = type(which) == "string" and SELL_LIMITS[which]
	if limit then
		local total, count = 0, 0
		for key, s in st.data.squad do
			if Roster.ById[s.id].rarity < limit and not s.golden then
				total += sellFootballer(st, tonumber(key), true)
				count += 1
			end
		end
		layoutSquad(st)
		pushData(st)
		return true, string.format("Sold %d players for %s", count, Config.FormatMoney(total))
	end
	local pad = if type(which) == "number" then which else nil
	if not pad or pad ~= pad or not st.data.squad[tostring(pad)] then
		return false, "Nobody there"
	end
	sellFootballer(st, pad)
	return true
end

Remotes.Rebirth.OnServerInvoke = function(player)
	local st = states[player]
	if not st or not st.loaded then
		return false, "No data"
	end
	if not allow(player, "rebirth", 2) then
		return false, "Slow down!"
	end
	local cost = Config.RebirthCost(st.data.rebirths)
	if st.data.money < cost then
		return false, "Need " .. Config.FormatMoney(cost)
	end
	clearSquadModels(st)
	st.data.squad = {}
	for _, name in Config.UpgradeOrder do
		st.data[Config.Upgrades[name].key] = 0
	end
	st.data.rebirths += 1
	Analytics.Onboard(player, "Rebirth")
	setMoney(st, 0)
	refreshPads(st)
	recomputeIncome(st)
	pushData(st)
	buildNameTag(st)
	local title, titleColor = Config.RebirthTitle(st.data.rebirths)
	announce(
		string.format(
			"%s is now a %s! (x%.1f income)",
			player.DisplayName,
			title,
			Config.IncomeMultiplier(st.data.rebirths)
		),
		titleColor
	)
	return true, snapshot(st)
end

Remotes.GetData.OnServerInvoke = function(player)
	local st = states[player]
	local t0 = os.clock()
	while (not st or not st.loaded) and player.Parent and os.clock() - t0 < 30 do
		task.wait(0.1)
		st = states[player]
	end
	return st and snapshot(st)
end

------------------------------------------------------------------------
-- Shop: cosmetics for Coins, equipping, daily reward, settings
------------------------------------------------------------------------

local SETTINGS = { music = true, sfx = true, autoKick = true }

Remotes.ShopAction.OnServerInvoke = function(player, action, arg, value)
	local st = states[player]
	if not st or not st.loaded then
		return false, "Loading..."
	end
	if type(action) ~= "string" or not allow(player, "shop", 0.2) then
		return false, "Slow down!"
	end
	if action == "buy" then
		local item = type(arg) == "string" and Cosmetics.ById[arg]
		if not item or Cosmetics.Kind(item) ~= "coins" then
			return false, "Can't buy that with Coins"
		end
		if st.data.owned[item.id] then
			return false, "You already own it"
		end
		if st.data.coins < item.price then
			return false, "Not enough Coins"
		end
		st.data.coins -= item.price
		player:SetAttribute("Coins", st.data.coins)
		grantCosmetic(st, item.id, true)
		return true, snapshot(st)
	elseif action == "equip" then
		local item = type(arg) == "string" and Cosmetics.ById[arg]
		if not item then
			return false, "Unknown item"
		end
		if not item.default and not st.data.owned[item.id] then
			return false, "You don't own that yet"
		end
		st.data.equipped[item.cat] = item.id
		applyCosmetics(st)
		pushData(st)
		return true, snapshot(st)
	elseif action == "claimDaily" then
		local claimable, streak = dailyStatus(st)
		if not claimable then
			return false, "Come back tomorrow!"
		end
		st.data.daily.day = os.time() // 86400
		st.data.daily.streak = streak
		local got = addCoins(st, Config.DailyRewards[streak])
		pushData(st)
		return true, got, streak
	elseif action == "tutorial" then
		-- Progress only ever moves forward (or straight to the end when skipped)
		if type(arg) ~= "number" or arg ~= arg then
			return false, "Bad step"
		end
		st.data.tutorial = math.clamp(math.max(st.data.tutorial, math.floor(arg)), 0, Config.TutorialSteps)
		return true, st.data.tutorial
	elseif action == "tip" then
		if type(arg) ~= "string" or not Config.FeatureTips[arg] then
			return false, "Bad tip"
		end
		st.data.tips[arg] = true
		return true
	elseif action == "setting" then
		if type(arg) ~= "string" or not SETTINGS[arg] or type(value) ~= "boolean" then
			return false, "Bad setting"
		end
		if arg == "autoKick" and value and not hasPass(st, "AutoKick") then
			return false, "Needs the Auto-Kick pass"
		end
		st.data.settings[arg] = value
		return true
	end
	return false, "Bad request"
end

------------------------------------------------------------------------
-- Training ground: penalties and free kicks for cash
------------------------------------------------------------------------

local function ballStatus(st)
	local d = st.data
	local nextIn
	d.balls, d.ballsAt, nextIn = Training.Refill(d.balls, d.ballsAt, os.time(), d.trainLevel)
	return d.balls, nextIn
end

local function trainingInfo(st)
	local balls, nextIn = ballStatus(st)
	local rewards = {}
	for _, kind in Training.Order do
		rewards[kind] = Training.Reward(kind, st.income)
	end
	local level = st.data.trainLevel
	return {
		balls = balls,
		nextIn = nextIn,
		rewards = rewards,
		bay = st.plot.index,
		level = level,
		maxBalls = Training.MaxBallsFor(level),
		regen = Training.RegenFor(level),
		upgradeCost = Training.UpgradeCost(level),
	}
end

local function moveCharacter(player, cf: CFrame)
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if hrp then
		-- With StreamingEnabled, ask for the far-off area before standing in it
		pcall(function()
			player:RequestStreamAroundAsync(cf.Position)
		end)
		char:PivotTo(cf)
	end
end

Remotes.Training.OnServerInvoke = function(player, action, kind, aimX, aimY, power)
	local st = states[player]
	if not st or not st.loaded or not st.plot then
		return false, "Loading..."
	end
	if type(action) ~= "string" then
		return false, "Bad request"
	end
	if action == "enter" then
		if st.kicking then
			return false, "Finish your kick first!"
		end
		st.training = true
		Analytics.Onboard(player, "TrainingEntered")
		local at = Training.Origin(st.plot.index) + Vector3.new(0, 4, -48)
		moveCharacter(player, CFrame.lookAt(at, at + Vector3.new(0, 0, 10)))
		return true, trainingInfo(st)
	elseif action == "leave" then
		st.training = false
		if player.Character then
			teleportToPlot(st, player.Character)
		end
		return true
	elseif action == "status" then
		return true, trainingInfo(st)
	elseif action == "upgrade" then
		if not allow(player, "trainUpgrade", 0.3) then
			return false, "Slow down!"
		end
		local cost = Training.UpgradeCost(st.data.trainLevel)
		if not cost then
			return false, "Training Ground is maxed out!"
		end
		if st.data.money < cost then
			return false, "Not enough cash"
		end
		ballStatus(st) -- settle the refill clock at the old rate first
		setMoney(st, st.data.money - cost)
		st.data.trainLevel += 1
		-- The new rack comes stocked
		st.data.balls = math.min(st.data.balls + Training.BallsPerLevel, Training.MaxBallsFor(st.data.trainLevel))
		pushData(st)
		return true, trainingInfo(st)
	elseif action == "shoot" then
		if not st.training then
			return false, "Go to the training ground first"
		end
		if type(kind) ~= "string" or not Training.Kinds[kind] then
			return false, "Bad shot"
		end
		for _, v in { aimX, aimY, power } do
			if type(v) ~= "number" or v ~= v then
				return false, "Bad shot"
			end
		end
		if not allow(player, "train", 1.5) then
			return false, "Slow down!"
		end
		if ballStatus(st) <= 0 then
			return false,
				"No training balls left - one comes back every " .. Training.RegenFor(st.data.trainLevel) .. " seconds"
		end
		st.data.balls -= 1
		local res = Training.Resolve(
			kind,
			math.clamp(aimX, -Training.GoalHalf - 6, Training.GoalHalf + 6),
			math.clamp(aimY, 0, Training.GoalHeight + 5),
			math.clamp(power, 0, 1),
			function()
				return rng:NextNumber()
			end
		)
		res.reward = 0
		if res.outcome == "goal" then
			st.data.trainGoals += 1
			Analytics.Onboard(player, "TrainingGoal")
			res.reward = Training.Reward(kind, st.income) * (if res.topCorner then Training.TopCornerMultiplier else 1)
			-- Paid as the ball hits the net, so the cash counter doesn't spoil the shot
			task.delay(Training.Kinds[kind].time + 0.4, function()
				if states[player] == st then
					addMoney(st, res.reward)
					questProgress(st, "goals", 1)
				end
			end)
		end
		res.balls, res.nextIn = ballStatus(st)
		return true, res
	end
	return false, "Bad request"
end

------------------------------------------------------------------------
-- Matches: friendlies vs AI clubs, friendly challenges, and ranked
------------------------------------------------------------------------

local function playMatch(homeSt, homeTeam, awayTeam, awaySt, onDone, mode)
	local sim = Match.Simulate(homeTeam, awayTeam)
	local packet = {
		home = Match.Pack(homeTeam),
		away = Match.Pack(awayTeam),
		events = sim.events,
		duration = Config.MatchDuration,
		youAre = "home",
		mode = mode,
	}
	homeSt.inMatch = true
	-- Match funnel: Started -> Finished. Someone who leaves mid-match shows up as drop-off.
	local sessionId = Analytics.NewSession()
	local filter = "Mode - " .. mode
	Analytics.Step(homeSt.player, "Match", sessionId, 1, "Match Started", filter)
	Remotes.MatchStart:FireClient(homeSt.player, packet)
	if awaySt then
		Analytics.Step(awaySt.player, "Match", sessionId, 1, "Match Started", filter)
		awaySt.inMatch = true
		local copy = table.clone(packet)
		copy.youAre = "away"
		Remotes.MatchStart:FireClient(awaySt.player, copy)
	end
	task.delay(Config.MatchDuration + 1, function()
		homeSt.inMatch = false
		homeSt.lastMatch = os.clock()
		if awaySt then
			awaySt.inMatch = false
			awaySt.lastMatch = os.clock()
		end
		for _, side in { homeSt, awaySt } do
			Analytics.Step(side.player, "Match", sessionId, 2, "Match Finished")
			Analytics.Onboard(side.player, "Match")
		end
		onDone(sim.homeGoals, sim.awayGoals)
	end)
end

local function cashMult(st): number
	return if hasPass(st, "DoubleCash") then Config.DoubleCashMultiplier else 1
end

-- Friendly results: cash and a couple of Coins for a win.
local function reward(st, cash, coins, text)
	if not st.player.Parent then
		return
	end
	addMoney(st, cash)
	local got = if coins > 0 then addCoins(st, coins) else 0
	Remotes.MatchResult:FireClient(st.player, text, cash, 0, got)
	pushData(st)
end

local function teamFor(st)
	local color = if st.plot then st.plot.color else Color3.fromRGB(80, 160, 255)
	local team = Match.TeamFromSquad(st.player.DisplayName .. " FC", squadList(st), color)
	team.league = leagueIndex(st)
	return team
end

-- Ranked result for one side. oppTrophies is the opponent's count before the match.
local function rankedResult(st, oppTrophies, mine, theirs, ghost, oppName)
	if not st.player.Parent or states[st.player] ~= st then
		return
	end
	local score = if mine > theirs then 1 elseif mine == theirs then 0.5 else 0
	if score == 1 then
		countWin(st)
	end
	questProgress(st, "ranked", 1)
	local before = st.data.trophies
	local delta = Config.TrophyDelta(before, oppTrophies, score, ghost)
	setTrophies(st, before + delta)
	local change = st.data.trophies - before
	local league = Config.TrophyLeagues[leagueIndex(st)]
	local coins = if score == 1 then league.winCoins else 1
	local got = addCoins(st, coins)
	local seconds = if score == 1
		then Config.RankedWinSeconds
		elseif score == 0.5 then Config.RankedDrawSeconds
		else Config.RankedLossSeconds
	local cash = math.floor(math.max(Config.RankedCashMin * seconds / Config.RankedWinSeconds, st.income * seconds))
	addMoney(st, cash)
	local verdict = if score == 1 then "RANKED WIN" elseif score == 0.5 then "RANKED DRAW" else "RANKED LOSS"
	Remotes.MatchResult:FireClient(st.player, verdict .. " vs " .. oppName, cash, change, got)
	pushData(st)
end

local function startGhostMatch(st)
	local myT = st.data.trophies
	local ghostT = math.max(0, myT + rng:NextInteger(-40, 40))
	local home = teamFor(st)
	local away = Match.GhostTeam(Config.GhostOvr(ghostT, home.rating) + rng:NextNumber(-1, 1))
	away.league = Config.TrophyLeagueFor(ghostT)
	playMatch(st, home, away, nil, function(hg, ag)
		rankedResult(st, ghostT, hg, ag, true, away.name)
	end, "ranked")
end

-- A real player who isn't in this server, played by their saved squad. They don't need to be
-- online and nothing of theirs changes; your trophies move as against any human.
local function startRivalMatch(st, rival)
	local away = Match.TeamFromSquad(rival.name .. " FC", rival.squad, Color3.fromRGB(255, 90, 70))
	away.league = Config.TrophyLeagueFor(rival.trophies)
	away.real = true
	playMatch(st, teamFor(st), away, nil, function(hg, ag)
		rankedResult(st, rival.trophies, hg, ag, false, rival.name)
	end, "ranked")
end

local function startHumanRanked(a, b)
	local ta, tb = a.data.trophies, b.data.trophies
	playMatch(a, teamFor(a), teamFor(b), b, function(hg, ag)
		rankedResult(a, tb, hg, ag, false, b.player.DisplayName)
		rankedResult(b, ta, ag, hg, false, a.player.DisplayName)
	end, "ranked")
end

local function matchCooldown(st)
	return Config.MatchCooldown - (os.clock() - st.lastMatch)
end

Remotes.MatchRequest.OnServerInvoke = function(player, kind, arg)
	local st = states[player]
	if not st or not st.loaded then
		return false, "No data"
	end
	if type(kind) ~= "string" or not allow(player, "match", 0.8) then
		return false, "Slow down!"
	end
	if kind == "cancel" then
		rankedQueue[player] = nil
		return true, "Stopped searching"
	end
	if st.inMatch then
		return false, "Already in a match"
	end
	local wait = matchCooldown(st)
	if wait > 0 then
		return false, string.format("Rest your squad: %ds", math.ceil(wait))
	end

	if kind == "ai" then
		local opp = Config.MatchOpponents[if type(arg) == "number" then arg else 0]
		if not opp then
			return false, "Unknown opponent"
		end
		local home = teamFor(st)
		local winCash = Config.MatchWinCash(opp, home.rating, st.income, cashMult(st))
		playMatch(st, home, Match.AiTeam(opp), nil, function(hg, ag)
			if hg > ag then
				countWin(st)
				reward(st, winCash, Config.FriendlyWinCoins, "WIN vs " .. opp.name)
			elseif hg == ag then
				reward(st, math.floor(winCash * Config.MatchDrawShare), 0, "DRAW vs " .. opp.name)
			else
				reward(st, math.floor(winCash * Config.MatchLossShare), 0, "LOSS vs " .. opp.name)
			end
		end, "friendly")
		return true
	elseif kind == "ranked" then
		if rankedQueue[player] then
			return false, "Already searching..."
		end
		-- Someone else searching? Play them.
		for other in rankedQueue do
			local ost = states[other]
			if other ~= player and ost and not ost.inMatch then
				rankedQueue[other] = nil
				startHumanRanked(ost, st)
				return true, "Opponent found: " .. other.DisplayName
			end
		end
		-- Nobody here: while waiting for someone to queue, look for a player in another server
		-- with a similar squad. No luck (or the DataStore is slow) means an AI club.
		local since = os.clock()
		rankedQueue[player] = since
		local rival = nil
		task.spawn(function()
			rival = Rivals.Find(player.UserId, st.data.trophies, Match.Rating(squadList(st)), st.lastRival)
		end)
		task.delay(Config.RankedWait, function()
			if rankedQueue[player] ~= since or states[player] ~= st or st.inMatch then
				return
			end
			rankedQueue[player] = nil
			st.lastRival = rival and rival.userId
			if rival then
				startRivalMatch(st, rival)
			else
				startGhostMatch(st)
			end
		end)
		return true, "Searching for an opponent..."
	elseif kind == "challenge" then
		local target = Players:GetPlayerByUserId(if type(arg) == "number" then arg else 0)
		local tst = target and states[target]
		if not tst or target == player then
			return false, "Player not found"
		end
		if tst.inMatch then
			return false, target.DisplayName .. " is in a match"
		end
		pendingChallenges[target] = { from = player, expires = os.clock() + 15 }
		Remotes.ChallengeIncoming:FireClient(target, player.DisplayName, player.UserId, Match.Rating(squadList(st)))
		return true, "Challenge sent to " .. target.DisplayName
	end
	return false, "Bad request"
end

-- Friendly challenge between two players: winner takes a cash pot, no trophies.
Remotes.ChallengeRespond.OnServerEvent:Connect(function(player, fromUserId, accept)
	if type(fromUserId) ~= "number" or type(accept) ~= "boolean" or not allow(player, "respond", 0.5) then
		return
	end
	local pending = pendingChallenges[player]
	if not pending or pending.from.UserId ~= fromUserId then
		return
	end
	pendingChallenges[player] = nil
	local challenger = pending.from
	local cst, tst = states[challenger], states[player]
	if not cst or not tst then
		return
	end
	if not accept or os.clock() > pending.expires then
		notify(challenger, player.DisplayName .. " declined your challenge", Color3.fromRGB(255, 150, 120))
		return
	end
	if cst.inMatch or tst.inMatch then
		notify(player, "Someone is already in a match", Color3.fromRGB(255, 150, 120))
		return
	end
	local pot = math.max(500, math.max(cst.income, tst.income) * Config.PvpRewardSeconds)
	playMatch(cst, teamFor(cst), teamFor(tst), tst, function(hg, ag)
		if hg == ag then
			reward(cst, math.floor(pot * 0.4) * cashMult(cst), 0, "DRAW vs " .. player.DisplayName)
			reward(tst, math.floor(pot * 0.4) * cashMult(tst), 0, "DRAW vs " .. challenger.DisplayName)
		else
			local winner = if hg > ag then cst else tst
			local loser = if hg > ag then tst else cst
			countWin(winner)
			reward(winner, pot * cashMult(winner), 3, "FRIENDLY WIN vs " .. loser.player.DisplayName)
			reward(loser, math.floor(pot * 0.1) * cashMult(loser), 0, "FRIENDLY LOSS vs " .. winner.player.DisplayName)
		end
	end, "friendly")
end)

------------------------------------------------------------------------
-- Leaderboards and Robux
------------------------------------------------------------------------

Leaderboards.Start(function(player)
	local st = states[player]
	-- (canSave is off when the real save didn't load: those numbers aren't theirs)
	if not st or not st.loaded or not st.canSave then
		return nil
	end
	return { trophies = st.data.trophies, bestOvr = st.data.bestOvr, discovered = st.discoveredCount }
end)

-- Reads another player's save for ranked: their trophies and squad, never written back
Rivals.Init(function(userId: number)
	local saved = store and store:GetAsync("u_" .. userId)
	if type(saved) ~= "table" then
		return nil
	end
	local data = fromSave(saved)
	return data.trophies, squadList({ data = data })
end)

Remotes.GetLeaderboards.OnServerInvoke = function(player)
	if not allow(player, "boards", 1) then
		return nil
	end
	return Leaderboards.Get()
end

Shop.Init({
	getState = function(player)
		return states[player]
	end,
	setPass = setPass,
	addMoney = addMoney,
	addCoins = addCoins,
	addPotion = addPotion,
	grantCosmetic = grantCosmetic,
	pushData = pushData,
	notify = notify,
	saveNow = saveData,
})
