-- Server: plots, kicking, catching, runners, income, upgrades, selling, rebirth, matches, saving.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local DataStoreService = game:GetService("DataStoreService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Roster = require(Shared.Roster)
local Rig = require(Shared.Rig)
local MapBuilder = require(script.Parent.MapBuilder)
local Match = require(script.Parent.Match)

local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local plots = MapBuilder.Build()

local footballersFolder = Instance.new("Folder")
footballersFolder.Name = "Footballers"
footballersFolder.Parent = workspace

local store = nil
pcall(function()
	store = DataStoreService:GetDataStore("KickForPlayers_v2")
end)

local rng = Random.new()
local states = {} -- [Player] = state
local runners = {} -- active running footballers

local XI_SIZE = 11 -- pads 1..11 are the mini pitch, the rest are dugout seats
local PITCH_SCALE = 0.72
local BENCH_SCALE = 0.55
local SQUAD_TAG_DISTANCE = 45

------------------------------------------------------------------------
-- Data. Saved by player name so adding players never breaks old saves.
-- Runtime squad: data.squad["pad"] = { id = number, golden = bool }
------------------------------------------------------------------------

local function defaultData()
	return {
		money = 0,
		power = 0,
		luck = 0,
		slots = 0,
		rebirths = 0,
		trophies = 0,
		kicks = 0,
		squad = {},
		discovered = {}, -- [id] = true at runtime
	}
end

local function fromSave(saved)
	local data = defaultData()
	if type(saved) ~= "table" then
		return data
	end
	for _, k in { "money", "power", "luck", "slots", "rebirths", "trophies", "kicks" } do
		if type(saved[k]) == "number" then
			data[k] = saved[k]
		end
	end
	for pad, s in saved.squad or {} do
		local e = Roster.ByName[s.n]
		if e then
			data.squad[pad] = { id = e.id, golden = s.g == true }
		end
	end
	for name in saved.discovered or {} do
		local e = Roster.ByName[name]
		if e then
			data.discovered[e.id] = true
		end
	end
	return data
end

local function toSave(data)
	local out = {}
	for k, v in data do
		if type(v) == "number" then
			out[k] = v
		end
	end
	out.squad = {}
	for pad, s in data.squad do
		out.squad[pad] = { n = Roster.ById[s.id].name, g = s.golden }
	end
	out.discovered = {}
	for id in data.discovered do
		out.discovered[Roster.ById[id].name] = true
	end
	return out
end

local function loadData(player)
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
	while not done and os.clock() - t0 < 6 do
		task.wait(0.1)
	end
	done = true
	if not ok then
		warn("[KickForPlayers] Could not load data (saving disabled this session):", result)
		return defaultData(), false
	end
	return fromSave(result), true
end

local function saveData(player)
	local st = states[player]
	if not st or not st.canSave or not store then
		return
	end
	local ok, err = pcall(function()
		store:SetAsync("u_" .. player.UserId, toSave(st.data))
	end)
	if not ok then
		warn("[KickForPlayers] Save failed:", err)
	end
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

local function recomputeIncome(st)
	local total = 0
	for _, s in st.data.squad do
		total += Roster.Income(s.id, s.golden)
	end
	total *= Config.IncomeMultiplier(st.data.rebirths)
	st.income = total
	st.player:SetAttribute("Income", total)
	st.player:SetAttribute("TeamOvr", Match.Rating(squadList(st)))
end

local function updateStats(st)
	local ls = st.player:FindFirstChild("leaderstats")
	if ls then
		ls.Cash.Value = Config.FormatMoney(st.data.money)
		ls.Trophies.Value = st.data.trophies
		ls.Rebirths.Value = st.data.rebirths
	end
end

local function setMoney(st, value)
	st.data.money = value
	st.player:SetAttribute("Money", value)
	updateStats(st)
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
	return {
		power = d.power,
		luck = d.luck,
		slots = d.slots,
		rebirths = d.rebirths,
		trophies = d.trophies,
		discovered = discovered,
		squad = squad,
		squadCount = #squad,
		slotCount = Config.SlotCount(d.slots),
		plot = st.plot and st.plot.index,
		teamOvr = Match.Rating(squadList(st)),
	}
end

local function pushData(st)
	Remotes.DataChanged:FireClient(st.player, snapshot(st))
end

local function notify(player, text, color)
	Remotes.Notify:FireClient(player, text, color)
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
	local unlocked = Config.SlotCount(st.data.slots)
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

local function resetPlot(plot)
	for _, pad in plot.pads do
		pad.Color = Color3.fromRGB(60, 60, 60)
		pad.Transparency = 0.5
		pad.Lock.Enabled = true
	end
	plot.signText.Text = "Empty Plot"
	plot.owner = nil
end

local sellFootballer -- forward declaration

local function attachSellPrompt(st, padIndex, rig)
	local s = st.data.squad[tostring(padIndex)]
	if not s then
		return
	end
	local value = Roster.Income(s.id, s.golden) * Config.SellMultiplier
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

-- Puts every squad member in place: the best XI (by OVR) on the mini pitch in formation,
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
	local value = Roster.Income(s.id, s.golden) * Config.SellMultiplier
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
	setMoney(st, st.data.money + value)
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
	local unlocked = Config.SlotCount(st.data.slots)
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
		if inc < worstIncome then
			worst, worstIncome = tonumber(key), inc
		end
	end
	return worst, worstIncome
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
	local plot = nil
	for _, p in plots do
		if not p.owner then
			plot = p
			break
		end
	end

	local ls = Instance.new("Folder")
	ls.Name = "leaderstats"
	local cash = Instance.new("StringValue")
	cash.Name = "Cash"
	cash.Parent = ls
	local trophies = Instance.new("IntValue")
	trophies.Name = "Trophies"
	trophies.Parent = ls
	local rebirths = Instance.new("IntValue")
	rebirths.Name = "Rebirths"
	rebirths.Parent = ls
	ls.Parent = player

	local data, canSave = loadData(player)
	if not player.Parent then
		return
	end
	local st = {
		player = player,
		data = data,
		canSave = canSave,
		plot = plot,
		rigs = {},
		arriving = {}, -- pads whose new player is still running home
		income = 0,
		kicking = false,
		lastKick = 0,
		lastMatch = -math.huge,
		inMatch = false,
	}
	states[player] = st

	if plot then
		plot.owner = player
		plot.signText.Text = player.DisplayName .. "'s Squad"
		player:SetAttribute("Plot", plot.index)
		refreshPads(st)
		spawnSquad(st)
	else
		notify(player, "Server is full of plots, sorry!", Color3.fromRGB(255, 80, 80))
	end

	setMoney(st, data.money)
	recomputeIncome(st)
	pushData(st)

	player.CharacterAdded:Connect(function(c)
		teleportToPlot(st, c)
	end)
	if player.Character then
		teleportToPlot(st, player.Character)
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

local function onPlayerRemoving(player)
	pendingChallenges[player] = nil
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
for _, p in Players:GetPlayers() do
	task.spawn(onPlayerAdded, p)
end

game:BindToClose(function()
	for _, p in Players:GetPlayers() do
		saveData(p)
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

local function rollRarity(zone, luckMult)
	local weights = Config.WeightsFor(zone, luckMult)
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
	return if z < -15 and z > -74 then 0.8 elseif z < -11 then 0.6 else 0
end

local CELEBRATIONS = { "siuu", "kneeslide", "backflip", "airplane", "juggle", "skypoint" }
local SIGNATURE =
	{ Pendaldo = "siuu", Pessi = "skypoint", Mbappy = "airplane", Ronaldinhoo = "juggle", Pelay = "backflip" }

local function onLand(st, landPos: Vector3, zone: number, distance: number, start: Vector3)
	st.kicking = false
	if not st.player.Parent or not st.plot then
		return
	end
	local luckMult = Config.LuckMultiplier(st.data.luck)
	local rarity = rollRarity(zone, luckMult)
	local entry = pickFootballer(rarity)
	local golden = rng:NextNumber() < Config.GoldenChanceFor(luckMult)
	local income = Roster.Income(entry.id, golden)

	local isNew = not st.data.discovered[entry.id]
	st.data.discovered[entry.id] = true
	st.data.kicks += 1

	local pad = freePad(st)
	local result = { id = entry.id, golden = golden, isNew = isNew, zone = zone, distance = math.floor(distance) }
	if not pad then
		local weakest, weakestIncome = weakestPad(st)
		if weakest and income > weakestIncome then
			local old = st.data.squad[tostring(weakest)]
			result.replaced = Roster.ById[old.id].name
			sellFootballer(st, weakest)
			pad = weakest
		else
			local value = income * Config.SellMultiplier
			setMoney(st, st.data.money + value)
			result.autoSold = value
		end
	end

	local rig = Rig.Build(entry.id, golden, footballersFolder)
	rig.model:SetAttribute("Owner", st.player.UserId)
	local h = Rig.RootHeight(rig)
	-- The kicked ball bounces on and stops Config.BallRoll studs past the landing spot
	-- (the client draws that). The player stands just behind it, facing home, ball at their feet.
	local dir = Vector3.new(landPos.X - start.X, 0, landPos.Z - start.Z).Unit
	local rest = landPos + dir * Config.BallRoll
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
	rig.model:SetAttribute("RevealAt", workspace:GetServerTimeNow() + hold)

	local waypoints = { Vector3.new(st.plot.x + rng:NextNumber(-6, 6), 0, 6) }
	if pad then
		st.data.squad[tostring(pad)] = { id = entry.id, golden = golden }
		st.rigs[pad] = rig
		st.arriving[pad] = true
		recomputeIncome(st)
		table.insert(waypoints, Vector3.new(st.plot.x, 0, -14))
		table.insert(waypoints, Vector3.new(st.plot.x, 0, -30))
	else
		table.insert(waypoints, Vector3.new(st.plot.x, 0, -4))
	end

	local celeb = SIGNATURE[entry.name] or CELEBRATIONS[rng:NextInteger(1, #CELEBRATIONS)]
	table.insert(runners, {
		st = st,
		rig = rig,
		pos = Vector3.new(landPos.X, 0, landPos.Z),
		face = face,
		waypoints = waypoints,
		pad = pad,
		celeb = celeb,
		hold = hold,
		celebTime = 0,
		celebDur = if entry.rarity >= 5 then 2.2 else 1.6,
		phase = 0,
		speed = Config.RunnerSpeed + entry.rarity * 4,
	})

	result.model = rig.model
	result.celebration = celeb
	result.hold = hold
	result.odds = Roster.Odds(entry.id, golden)
	Remotes.Caught:FireClient(st.player, result)
	pushData(st)

	if entry.rarity >= Config.RarityIndex.Mythic then
		local r = Config.Rarities[entry.rarity]
		task.delay(hold, function()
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

Remotes.KickRequest.OnServerEvent:Connect(function(player, power)
	local st = states[player]
	if not st or not st.plot or st.kicking then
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
	st.kicking = true
	st.lastKick = now

	local perfect = power >= 0.92
	local maxD = Config.MaxDistance(st.data.power)
	local distance = math.max(10, maxD * power * (if perfect then 1.08 else 1))
	distance = math.min(distance, Config.PitchLength - 12)

	local start = st.plot.kickSpot.Position + Vector3.new(0, 1, 0)
	local side = rng:NextNumber(-1, 1) * math.min(30, distance * 0.08)
	local landX = math.clamp(start.X + side, -Config.PitchWidth / 2 + 10, Config.PitchWidth / 2 - 10)
	local land = Vector3.new(landX, 0, start.Z + distance)
	local zone = Config.ZoneForDistance(math.max(0, land.Z))
	local flight = 1.4 + distance / 320
	local height = 14 + distance * 0.18

	Remotes.BallKicked:FireAllClients(player.UserId, start, land, flight, height, perfect, zone)
	task.delay(flight, onLand, st, land, zone, distance, start)
end)

------------------------------------------------------------------------
-- Runner animation (server-side, anchored parts moved in bulk)
------------------------------------------------------------------------

local function easeOut(t)
	return 1 - (1 - t) ^ 3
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
		if r.celebTime < r.celebDur then
			r.celebTime += dt
			local root, pose, ballCf = celebrationFrame(r, math.clamp(r.celebTime / r.celebDur, 0, 1))
			Rig.Pose(rig, root, pose, parts, cfs)
			table.insert(parts, rig.ball)
			table.insert(cfs, ballCf)
			if r.celebTime >= r.celebDur and r.celeb == "kneeslide" then
				r.pos += r.face * 10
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
		r.phase += dt * r.speed * 0.22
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
-- Income
------------------------------------------------------------------------

task.spawn(function()
	while true do
		task.wait(1)
		for _, st in states do
			if st.income > 0 then
				setMoney(st, st.data.money + st.income)
			end
		end
	end
end)

------------------------------------------------------------------------
-- Upgrades, selling, rebirth
------------------------------------------------------------------------

local upgradeKeys = { Power = "power", Luck = "luck", Slots = "slots" }

Remotes.BuyUpgrade.OnServerInvoke = function(player, name)
	local st = states[player]
	local key = upgradeKeys[name]
	if not st or not key then
		return false, "Unknown upgrade"
	end
	local level = st.data[key]
	local u = Config.Upgrades[name]
	if level >= u.max then
		return false, "Maxed out!"
	end
	local cost = Config.UpgradeCost(name, level)
	if st.data.money < cost then
		return false, "Not enough cash"
	end
	setMoney(st, st.data.money - cost)
	st.data[key] = level + 1
	if name == "Slots" then
		refreshPads(st)
	end
	pushData(st)
	return true, snapshot(st)
end

Remotes.SellPad.OnServerInvoke = function(player, which)
	local st = states[player]
	if not st then
		return false
	end
	if which == "belowRare" or which == "belowEpic" then
		local limit = if which == "belowRare" then Config.RarityIndex.Rare else Config.RarityIndex.Epic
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
	local pad = tonumber(which)
	if not pad or not st.data.squad[tostring(pad)] then
		return false, "Nobody there"
	end
	sellFootballer(st, pad)
	return true
end

Remotes.Rebirth.OnServerInvoke = function(player)
	local st = states[player]
	if not st then
		return false, "No data"
	end
	local cost = Config.RebirthCost(st.data.rebirths)
	if st.data.money < cost then
		return false, "Need " .. Config.FormatMoney(cost)
	end
	clearSquadModels(st)
	st.data.squad = {}
	st.data.power = 0
	st.data.luck = 0
	st.data.slots = 0
	st.data.rebirths += 1
	setMoney(st, 0)
	refreshPads(st)
	recomputeIncome(st)
	pushData(st)
	for _, p in Players:GetPlayers() do
		notify(
			p,
			string.format("%s rebirthed! (x%.1f income)", player.DisplayName, Config.IncomeMultiplier(st.data.rebirths)),
			Color3.fromRGB(255, 220, 80)
		)
	end
	return true, snapshot(st)
end

Remotes.GetData.OnServerInvoke = function(player)
	local st = states[player]
	while not st and player.Parent do
		task.wait(0.1)
		st = states[player]
	end
	return st and snapshot(st)
end

------------------------------------------------------------------------
-- Matches: vs AI clubs or another player's best XI
------------------------------------------------------------------------

local function playMatch(homeSt, homeTeam, awayTeam, awaySt, onDone)
	local sim = Match.Simulate(homeTeam, awayTeam)
	local packet = {
		home = Match.Pack(homeTeam),
		away = Match.Pack(awayTeam),
		events = sim.events,
		duration = Config.MatchDuration,
		youAre = "home",
	}
	homeSt.inMatch = true
	Remotes.MatchStart:FireClient(homeSt.player, packet)
	if awaySt then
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
		onDone(sim.homeGoals, sim.awayGoals)
	end)
end

local function reward(st, amount, trophies, text)
	if not st.player.Parent then
		return
	end
	setMoney(st, st.data.money + amount)
	st.data.trophies += trophies
	updateStats(st)
	Remotes.MatchResult:FireClient(st.player, text, amount, trophies)
	pushData(st)
end

local function teamFor(st)
	local color = if st.plot then st.plot.color else Color3.fromRGB(80, 160, 255)
	return Match.TeamFromSquad(st.player.DisplayName .. " FC", squadList(st), color)
end

Remotes.MatchRequest.OnServerInvoke = function(player, kind, arg)
	local st = states[player]
	if not st then
		return false, "No data"
	end
	if st.inMatch then
		return false, "Already in a match"
	end
	local wait = Config.MatchCooldown - (os.clock() - st.lastMatch)
	if wait > 0 then
		return false, string.format("Rest your squad: %ds", math.ceil(wait))
	end

	if kind == "ai" then
		local opp = Config.MatchOpponents[tonumber(arg) or 0]
		if not opp then
			return false, "Unknown opponent"
		end
		playMatch(st, teamFor(st), Match.AiTeam(opp), nil, function(hg, ag)
			if hg > ag then
				reward(st, opp.reward, 1, "WIN vs " .. opp.name)
			elseif hg == ag then
				reward(st, math.floor(opp.reward * 0.25), 0, "DRAW vs " .. opp.name)
			else
				reward(st, math.floor(opp.reward * 0.05), 0, "LOSS vs " .. opp.name)
			end
		end)
		return true
	elseif kind == "challenge" then
		local target = Players:GetPlayerByUserId(tonumber(arg) or 0)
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

Remotes.ChallengeRespond.OnServerEvent:Connect(function(player, fromUserId, accept)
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
			reward(cst, math.floor(pot * 0.4), 0, "DRAW vs " .. player.DisplayName)
			reward(tst, math.floor(pot * 0.4), 0, "DRAW vs " .. challenger.DisplayName)
		else
			local winner = if hg > ag then cst else tst
			local loser = if hg > ag then tst else cst
			reward(winner, pot, 2, "PVP WIN vs " .. loser.player.DisplayName)
			reward(loser, math.floor(pot * 0.1), 0, "PVP LOSS vs " .. winner.player.DisplayName)
		end
	end)
end)
