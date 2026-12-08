-- Server: plots, kicking, catching, runners, income, upgrades, selling, saving.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local DataStoreService = game:GetService("DataStoreService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Roster = require(Shared.Roster)
local Rig = require(Shared.Rig)
local MapBuilder = require(script.Parent.MapBuilder)

local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local plots = MapBuilder.Build()

local runnersFolder = Instance.new("Folder")
runnersFolder.Name = "Footballers"
runnersFolder.Parent = workspace

local store = nil
pcall(function()
	store = DataStoreService:GetDataStore("KickForPlayers_v1")
end)

local rng = Random.new()
local states = {} -- [Player] = state
local runners = {} -- active running footballers

local PAD_TOP_Y = 1.6

------------------------------------------------------------------------
-- Data
------------------------------------------------------------------------

local function defaultData()
	return {
		money = 0,
		power = 0,
		luck = 0,
		slots = 0,
		squad = {}, -- ["padIndex"] = { id = number, golden = bool }
		discovered = {}, -- ["id"] = true
		kicks = 0,
	}
end

local function loadData(player)
	if not store then
		return defaultData(), false
	end
	local ok, result = pcall(function()
		return store:GetAsync("u_" .. player.UserId)
	end)
	if not ok then
		warn("[KickForPlayers] Could not load data (saving disabled this session):", result)
		return defaultData(), false
	end
	local data = defaultData()
	if type(result) == "table" then
		for k, v in result do
			data[k] = v
		end
	end
	return data, true
end

local function saveData(player)
	local st = states[player]
	if not st or not st.canSave or not store then
		return
	end
	local ok, err = pcall(function()
		store:SetAsync("u_" .. player.UserId, st.data)
	end)
	if not ok then
		warn("[KickForPlayers] Save failed:", err)
	end
end

------------------------------------------------------------------------
-- Helpers
------------------------------------------------------------------------

local function recomputeIncome(st)
	local total = 0
	for _, s in st.data.squad do
		total += Roster.Income(s.id, s.golden)
	end
	st.income = total
	st.player:SetAttribute("Income", total)
end

local function setMoney(st, value)
	st.data.money = value
	st.player:SetAttribute("Money", value)
	local ls = st.player:FindFirstChild("leaderstats")
	if ls then
		ls.Cash.Value = Config.FormatMoney(value)
	end
end

local function snapshot(st)
	local d = st.data
	local discovered = {}
	for k in d.discovered do
		table.insert(discovered, tonumber(k))
	end
	local count = 0
	for _ in d.squad do
		count += 1
	end
	return {
		power = d.power,
		luck = d.luck,
		slots = d.slots,
		discovered = discovered,
		squadCount = count,
		slotCount = Config.SlotCount(d.slots),
		plot = st.plot and st.plot.index,
	}
end

local function pushData(st)
	Remotes.DataChanged:FireClient(st.player, snapshot(st))
end

local function notify(player, text, color)
	Remotes.Notify:FireClient(player, text, color)
end

local function padRoot(rig, pad: BasePart)
	local pos = Vector3.new(pad.Position.X, PAD_TOP_Y + Rig.RootHeight(rig), pad.Position.Z)
	return CFrame.lookAt(pos, pos + Vector3.new(0, 0, 1))
end

local function refreshPads(st)
	local plot = st.plot
	if not plot then
		return
	end
	local unlocked = Config.SlotCount(st.data.slots)
	for i, pad in plot.pads do
		local open = i <= unlocked
		pad.Color = if open then Color3.new(1, 1, 1) else Color3.fromRGB(60, 60, 60)
		pad.Transparency = if open then 0 else 0.5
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
	prompt.ObjectText = (if s.golden then "Golden " else "") .. rig.entry.name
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

local function placeOnPad(st, padIndex, rig)
	local pad = st.plot.pads[padIndex]
	rig.model:SetAttribute("Owner", st.player.UserId)
	rig.model:SetAttribute("OnPad", true)
	Rig.PoseNow(rig, padRoot(rig, pad))
	st.rigs[padIndex] = rig
	attachSellPrompt(st, padIndex, rig)
end

function sellFootballer(st, padIndex)
	local key = tostring(padIndex)
	local s = st.data.squad[key]
	if not s then
		return
	end
	local value = Roster.Income(s.id, s.golden) * Config.SellMultiplier
	st.data.squad[key] = nil
	local rig = st.rigs[padIndex]
	if rig then
		-- If it is still running home, stop it.
		for i = #runners, 1, -1 do
			if runners[i].rig == rig then
				table.remove(runners, i)
			end
		end
		rig.model:Destroy()
		st.rigs[padIndex] = nil
	end
	setMoney(st, st.data.money + value)
	recomputeIncome(st)
	pushData(st)
	notify(
		st.player,
		"Sold " .. Roster.ById[s.id].name .. " for " .. Config.FormatMoney(value),
		Color3.fromRGB(120, 255, 120)
	)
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
		income = 0,
		kicking = false,
		lastKick = 0,
	}
	states[player] = st

	if plot then
		plot.owner = player
		plot.signText.Text = player.DisplayName .. "'s Squad"
		player:SetAttribute("Plot", plot.index)
		refreshPads(st)
		for key, s in data.squad do
			local idx = tonumber(key)
			if idx and Roster.ById[s.id] and plot.pads[idx] then
				local rig = Rig.Build(s.id, s.golden, runnersFolder)
				placeOnPad(st, idx, rig)
			else
				data.squad[key] = nil
			end
		end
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

local function onPlayerRemoving(player)
	local st = states[player]
	if not st then
		return
	end
	saveData(player)
	for _, rig in st.rigs do
		rig.model:Destroy()
	end
	for i = #runners, 1, -1 do
		if runners[i].st == st then
			if runners[i].rig.model.Parent then
				runners[i].rig.model:Destroy()
			end
			table.remove(runners, i)
		end
	end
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

local function rollRarity(zone, luck)
	local weights = Config.WeightsFor(zone, luck)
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
	return if z < -11 then 0.6 else 0
end

local function onLand(st, landPos: Vector3, zone: number, distance: number)
	st.kicking = false
	if not st.player.Parent or not st.plot then
		return
	end
	local rarity = rollRarity(zone, st.data.luck)
	local entry = pickFootballer(rarity)
	local golden = rng:NextNumber() < Config.GoldenChance * (1 + 0.1 * st.data.luck)
	local income = Roster.Income(entry.id, golden)

	local key = tostring(entry.id)
	local isNew = not st.data.discovered[key]
	st.data.discovered[key] = true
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

	local rig = Rig.Build(entry.id, golden, runnersFolder)
	rig.model:SetAttribute("Owner", st.player.UserId)
	local startRoot = CFrame.lookAt(
		Vector3.new(landPos.X, Rig.RootHeight(rig), landPos.Z),
		Vector3.new(st.plot.x, Rig.RootHeight(rig), -4)
	)
	Rig.PoseNow(rig, startRoot, 0, 0, 1, 0)

	local waypoints = { Vector3.new(st.plot.x + rng:NextNumber(-6, 6), 0, 6) }
	if pad then
		st.data.squad[tostring(pad)] = { id = entry.id, golden = golden }
		st.rigs[pad] = rig
		recomputeIncome(st)
		local padPart = st.plot.pads[pad]
		table.insert(waypoints, Vector3.new(st.plot.x, 0, -16))
		table.insert(waypoints, Vector3.new(padPart.Position.X, 0, padPart.Position.Z))
	else
		table.insert(waypoints, Vector3.new(st.plot.x, 0, -4))
	end

	table.insert(runners, {
		st = st,
		rig = rig,
		pos = Vector3.new(landPos.X, 0, landPos.Z),
		waypoints = waypoints,
		pad = pad,
		celebrate = 1.0,
		phase = 0,
		speed = Config.RunnerSpeed + entry.rarity * 4,
	})

	Remotes.Caught:FireClient(st.player, result)
	pushData(st)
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
	local flight = 1.0 + distance / 250
	local height = 10 + distance * 0.2

	Remotes.BallKicked:FireAllClients(player.UserId, start, land, flight, height, perfect, zone)
	task.delay(flight, onLand, st, land, zone, distance)
end)

------------------------------------------------------------------------
-- Runner animation (server-side, anchored parts moved in bulk)
------------------------------------------------------------------------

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
		local h = Rig.RootHeight(rig)
		if r.celebrate > 0 then
			-- Arms-up jump at the landing spot
			r.celebrate -= dt
			local t = 1 - r.celebrate
			local hop = math.abs(math.sin(t * math.pi * 3)) * 0.8
			local look = Vector3.new(r.waypoints[1].X, 0, r.waypoints[1].Z)
			local pos = Vector3.new(r.pos.X, h, r.pos.Z)
			Rig.Pose(rig, CFrame.lookAt(pos, Vector3.new(look.X, h, look.Z)), 0, 0, 1, hop, parts, cfs)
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
					local pad = r.st.plot.pads[r.pad]
					Rig.Pose(rig, padRoot(rig, pad), 0, 0, 0, 0, parts, cfs)
					rig.model:SetAttribute("OnPad", true)
					attachSellPrompt(r.st, r.pad, rig)
				else
					rig.model:Destroy()
				end
				continue
			end
		else
			r.pos += flat.Unit * step
		end
		r.phase += dt * r.speed * 0.22
		local dir = if dist > 0.01 then flat.Unit else Vector3.new(0, 0, -1)
		local y = groundY(r.pos.Z) + h
		local pos = Vector3.new(r.pos.X, y, r.pos.Z)
		local swing = math.sin(r.phase) * 0.9
		local bob = math.abs(math.cos(r.phase)) * 0.25
		Rig.Pose(rig, CFrame.lookAt(pos, pos + dir), swing, swing * 0.9, 0, bob, parts, cfs)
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
-- Upgrades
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

Remotes.GetData.OnServerInvoke = function(player)
	local st = states[player]
	while not st and player.Parent do
		task.wait(0.1)
		st = states[player]
	end
	return st and snapshot(st)
end
