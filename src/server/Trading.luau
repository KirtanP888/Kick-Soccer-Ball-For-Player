-- Player-to-player trading, all decided here on the server.
--   1. A sends a request to B (Remotes.Trade "request"); B gets a popup for 20 seconds (40, and first in
--      B's queue, when A has the Trade Priority pass).
--   2. B accepts: both get a trade window. Each side puts up to MAX_OFFER squad players on
--      the table ("offer"); any change un-readies both sides.
--   3. Both press Ready: a 3 second countdown, then the swap. Anything changing during the
--      countdown (an offer, a Ready, someone leaving) stops it.
-- The swap re-checks that every player offered is still in that squad and that both squads
-- have room, then moves them and saves both players straight away.
-- Remotes.TradeUpdate tells each client what to show: { kind = "request" | "state" | "closed" }.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Roster = require(ReplicatedStorage:WaitForChild("Shared").Roster)
local Analytics = require(script.Parent.Analytics)

local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local Trading = {}

local MAX_OFFER = 8
local REQUEST_TIME = 20
-- With the Trade Priority pass: requests last longer, can be sent more often and go to the
-- front of the other player's queue (client/TradeUi.luau)
local PRIORITY_TIME = 40
local REQUEST_GAP = 3
local PRIORITY_GAP = 1
local COUNTDOWN = 3

-- From Main.server (see Trading.Init)
local api

local requests = {} -- [target Player] = { [from Player] = expires }
local trades = {} -- [Player] = trade (both players point at the same table)

local function other(t, player)
	return if t.a == player then t.b else t.a
end

local function card(st, key: string)
	local s = st.data.squad[key]
	if not s then
		return nil
	end
	local e = Roster.ById[s.id]
	return {
		key = key,
		id = s.id,
		name = e.name,
		golden = s.golden == true,
		rarity = e.rarity,
		ovr = Roster.Ovr(s.id, s.golden),
		income = Roster.Income(s.id, s.golden),
	}
end

local function view(t, player)
	local them = other(t, player)
	local function side(p)
		local st = api.states[p]
		local cards = {}
		for _, key in t.offer[p] do
			local c = st and card(st, key)
			if c then
				table.insert(cards, c)
			end
		end
		return cards
	end
	return {
		kind = "state",
		with = them.DisplayName,
		withId = them.UserId,
		mine = side(player),
		theirs = side(them),
		ready = t.ready[player] == true,
		theyReady = t.ready[them] == true,
		countdown = if t.goAt then math.max(0, t.goAt - os.clock()) else nil,
		max = MAX_OFFER,
	}
end

local function push(t)
	for _, p in { t.a, t.b } do
		if p.Parent then
			Remotes.TradeUpdate:FireClient(p, view(t, p))
		end
	end
end

-- Keeps st.onTable in step: the squad keys a full squad's catch must not sell to make room
-- (Main.server weakestPad)
local function hold(t)
	for _, p in { t.a, t.b } do
		local st = api.states[p]
		if st then
			local keys = {}
			for _, key in t.offer[p] do
				keys[key] = true
			end
			st.onTable = if t.closed then nil else keys
		end
	end
end

local function close(t, why: string?)
	for _, p in { t.a, t.b } do
		if trades[p] == t then
			trades[p] = nil
			if p.Parent then
				Remotes.TradeUpdate:FireClient(p, { kind = "closed", reason = why })
			end
		end
	end
	t.closed = true
	hold(t)
end

-- Squad keys that can go on the table: in the squad and not still running home
local function tradable(st, key): boolean
	return type(key) == "string" and st.data.squad[key] ~= nil and not st.arriving[tonumber(key)]
end

-- Some countries don't allow trading away what paid luck won (see Shop.CheckPolicy)
local function blocked(st, key): boolean
	return st.data.squad[key].paid == true and st.player:GetAttribute("NoPaidTrade") == true
end

local function squadSize(st): number
	local n = 0
	for _ in st.data.squad do
		n += 1
	end
	return n
end

-- Why these offers can't be swapped right now (nil = they can)
local function problem(t): string?
	local sa, sb = api.states[t.a], api.states[t.b]
	if not sa or not sb or not sa.loaded or not sb.loaded then
		return "Someone left"
	end
	local outA, outB = t.offer[t.a], t.offer[t.b]
	if #outA == 0 and #outB == 0 then
		return "Nothing to trade"
	end
	-- Still the same players that were put on the table (not sold and replaced since)
	for _, side in { { sa, outA, t.picks[t.a] }, { sb, outB, t.picks[t.b] } } do
		for _, key in side[2] do
			if not tradable(side[1], key) or side[1].data.squad[key] ~= side[3][key] then
				return "A player in the offer is gone"
			end
		end
	end
	if squadSize(sa) - #outA + #outB > api.slotCount(sa) then
		return t.a.DisplayName .. " doesn't have room in their squad"
	end
	if squadSize(sb) - #outB + #outA > api.slotCount(sb) then
		return t.b.DisplayName .. " doesn't have room in their squad"
	end
	return nil
end

-- Moves the offered players across. Returns an error message if it can't.
local function swap(t): string?
	local why = problem(t)
	if why then
		return why
	end
	local sa, sb = api.states[t.a], api.states[t.b]
	local outA, outB = t.offer[t.a], t.offer[t.b]
	-- Squads before the swap, so a failure half way can't lose anyone
	local backup = { [sa] = table.clone(sa.data.squad), [sb] = table.clone(sb.data.squad) }
	local function take(st, keys)
		local out = {}
		for _, key in keys do
			table.insert(out, st.data.squad[key])
			st.data.squad[key] = nil
			local idx = tonumber(key)
			local rig = st.rigs[idx]
			if rig then
				rig.model:Destroy()
				st.rigs[idx] = nil
			end
		end
		return out
	end
	local function give(st, list)
		for _, s in list do
			local pad = api.freePad(st)
			st.data.squad[tostring(pad)] = { id = s.id, golden = s.golden, paid = s.paid }
		end
	end
	local fromA, fromB
	local ok, err = pcall(function()
		fromA, fromB = take(sa, outA), take(sb, outB)
		give(sa, fromB)
		give(sb, fromA)
	end)
	if not ok then
		warn("[Trading] swap failed:", err)
		for st, squad in backup do
			st.data.squad = squad
		end
		for _, st in { sa, sb } do
			for idx, rig in st.rigs do
				if not st.data.squad[tostring(idx)] then
					rig.model:Destroy()
					st.rigs[idx] = nil
				end
			end
			pcall(api.layoutSquad, st)
			api.pushData(st)
		end
		return "Trade failed, nobody lost anyone. Try again"
	end
	for st, got in { [sa] = fromB, [sb] = fromA } do
		local okL, errL = pcall(function()
			api.recomputeIncome(st)
			api.layoutSquad(st)
			-- New faces count for the Index, and can finish a club or league
			for _, s in got do
				if not st.data.discovered[s.id] then
					st.data.discovered[s.id] = true
					api.checkCollection(st, Roster.ById[s.id])
				end
			end
		end)
		if not okL then
			warn("[Trading] layout after swap failed:", errL)
		end
		api.pushData(st)
		task.spawn(api.saveData, st.player)
	end
	return nil
end

local function unready(t)
	t.ready[t.a] = false
	t.ready[t.b] = false
	t.goAt = nil
	t.version += 1
end

-- Nothing moved: un-readies both and tells them why
local function refuse(t, why: string)
	unready(t)
	push(t)
	for _, p in { t.a, t.b } do
		api.notify(p, why, Color3.fromRGB(255, 120, 120))
	end
end

local function tryStart(t)
	if not (t.ready[t.a] and t.ready[t.b]) then
		return
	end
	local why = problem(t)
	if why then
		refuse(t, why)
		return
	end
	local version = t.version
	Analytics.Step(t.a, "Trade", t.session, 3, "Both Ready")
	Analytics.Step(t.b, "Trade", t.session, 3, "Both Ready")
	t.goAt = os.clock() + COUNTDOWN
	push(t)
	task.delay(COUNTDOWN, function()
		if t.closed or t.version ~= version then
			return
		end
		t.swapping = true
		local err = swap(t)
		t.swapping = false
		if err then
			refuse(t, err)
			return
		end
		local gotA, gotB = #t.offer[t.b], #t.offer[t.a]
		for _, p in { t.a, t.b } do
			Analytics.Step(p, "Trade", t.session, 4, "Trade Complete")
			Analytics.Onboard(p, "Trade")
		end
		close(t, "done")
		api.notify(
			t.a,
			string.format("Trade complete! You got %d player%s", gotA, if gotA == 1 then "" else "s"),
			Color3.fromRGB(120, 255, 140)
		)
		api.notify(
			t.b,
			string.format("Trade complete! You got %d player%s", gotB, if gotB == 1 then "" else "s"),
			Color3.fromRGB(120, 255, 140)
		)
	end)
end

-- When a save couldn't be loaded, nothing that player gets is kept, so their partner would be
-- giving players away for good. (Neither side saving, as in Studio, is fine.)
local function saveProblem(a, b): string?
	if a.canSave == b.canSave then
		return nil
	end
	local who = if a.canSave then b else a
	return who.player.DisplayName .. "'s save didn't load, so they can't trade until they rejoin"
end

local function handle(player, action, arg)
	local st = api.states[player]
	if not st or not st.loaded then
		return false, "Still loading"
	end
	if action == "request" then
		local target = Players:GetPlayerByUserId(tonumber(arg) or 0)
		if not target or target == player then
			return false, "Player not found"
		end
		local tst = api.states[target]
		if not tst or not tst.loaded then
			return false, "They're still loading"
		end
		local unsaved = saveProblem(st, tst)
		if unsaved then
			return false, unsaved
		end
		if trades[player] then
			return false, "Finish your current trade first"
		end
		if trades[target] then
			return false, target.DisplayName .. " is already trading"
		end
		local priority = st.passes.TradePriority == true
		if not api.allow(player, "tradeRequest", if priority then PRIORITY_GAP else REQUEST_GAP) then
			return false, "Slow down!"
		end
		requests[target] = requests[target] or {}
		local time = if priority then PRIORITY_TIME else REQUEST_TIME
		requests[target][player] = os.clock() + time
		Remotes.TradeUpdate:FireClient(target, {
			kind = "request",
			from = player.DisplayName,
			fromId = player.UserId,
			time = time,
			priority = priority,
		})
		return true, "Trade request sent to " .. target.DisplayName
	elseif action == "accept" or action == "decline" then
		local from = Players:GetPlayerByUserId(tonumber(arg) or 0)
		local mine = requests[player]
		local expires = from and mine and mine[from]
		if mine and from then
			mine[from] = nil
		end
		if not expires or os.clock() > expires then
			return false, "That request ran out"
		end
		if action == "decline" then
			api.notify(from, player.DisplayName .. " declined your trade", Color3.fromRGB(255, 160, 120))
			return true
		end
		if trades[player] or trades[from] then
			return false, "Someone is already trading"
		end
		local t = {
			a = from,
			b = player,
			offer = { [from] = {}, [player] = {} },
			picks = { [from] = {}, [player] = {} }, -- [key] = the squad entry that was offered
			ready = {},
			version = 0,
			session = Analytics.NewSession(), -- Trade funnel: Opened -> Offer -> Both Ready -> Complete
		}
		Analytics.Step(from, "Trade", t.session, 1, "Trade Opened")
		Analytics.Step(player, "Trade", t.session, 1, "Trade Opened")
		trades[from] = t
		trades[player] = t
		push(t)
		return true
	end

	local t = trades[player]
	if not t then
		return false, "You're not trading"
	end
	if action == "offer" then
		if type(arg) ~= "table" then
			return false
		end
		local keys, seen = {}, {}
		local refused = nil
		for _, key in arg do
			if #keys >= MAX_OFFER then
				break
			end
			if type(key) == "string" and st.data.squad[key] and not tradable(st, key) then
				refused = Roster.ById[st.data.squad[key].id].name .. " is still running home, try again in a moment"
			elseif tradable(st, key) and not seen[key] then
				if blocked(st, key) then
					refused = "Players caught with paid luck can't be traded in your region"
					continue
				end
				seen[key] = true
				table.insert(keys, key)
			end
		end
		t.offer[player] = keys
		if #keys > 0 then
			Analytics.Step(player, "Trade", t.session, 2, "Offer Made")
		end
		t.picks[player] = {}
		for _, key in keys do
			t.picks[player][key] = st.data.squad[key]
		end
		hold(t)
		unready(t)
		push(t)
		if refused then
			return false, refused
		end
		return true
	elseif action == "ready" then
		t.ready[player] = arg == true
		if not t.ready[player] then
			t.goAt = nil
			t.version += 1
			push(t)
		elseif t.ready[other(t, player)] then
			tryStart(t)
		else
			push(t)
		end
		return true
	elseif action == "cancel" then
		local them = other(t, player)
		close(t, "cancelled")
		api.notify(them, player.DisplayName .. " cancelled the trade", Color3.fromRGB(255, 160, 120))
		return true
	end
	return false
end

-- Main.server calls this whenever a squad may have changed. Anyone on the table who was sold
-- (or whose slot now holds somebody else) comes off it, and both sides have to ready up again.
function Trading.SquadChanged(player)
	local t = trades[player]
	local st = t and api.states[player]
	if not st or t.swapping then
		return
	end
	local keys = {}
	for _, key in t.offer[player] do
		if st.data.squad[key] == t.picks[player][key] then
			table.insert(keys, key)
		end
	end
	if #keys == #t.offer[player] then
		return
	end
	t.offer[player] = keys
	hold(t)
	unready(t)
	push(t)
	api.notify(other(t, player), player.DisplayName .. "'s offer changed", Color3.fromRGB(255, 160, 120))
end

-- deps: states, allow, notify, slotCount, freePad, recomputeIncome, layoutSquad,
-- checkCollection, pushData, saveData (all from Main.server)
function Trading.Init(deps)
	api = deps
	Remotes.Trade.OnServerInvoke = handle
	Players.PlayerRemoving:Connect(function(player)
		requests[player] = nil
		for _, list in requests do
			list[player] = nil
		end
		local t = trades[player]
		if t then
			local them = other(t, player)
			close(t, "left")
			api.notify(them, player.DisplayName .. " left, trade cancelled", Color3.fromRGB(255, 160, 120))
		end
	end)
end

Trading.MaxOffer = MAX_OFFER

return Trading
