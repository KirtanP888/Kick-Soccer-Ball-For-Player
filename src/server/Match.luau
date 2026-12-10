-- Builds teams and simulates matches. Returns a timeline the clients play back.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Roster = require(ReplicatedStorage.Shared.Roster)

local Match = {}

local rng = Random.new()

-- Slot order for a sorted XI (best first). Index = position in the 4-3-3.
Match.Slots = { "ST", "LW", "RW", "CAM", "CM", "CM", "CB", "CB", "LB", "RB", "GK" }

local function avg(list, from, to)
	local sum, n = 0, 0
	for i = from, to do
		if list[i] then
			sum += list[i].ovr
			n += 1
		end
	end
	return if n > 0 then sum / n else 0
end

local function finish(team)
	table.sort(team.players, function(a, b)
		return a.ovr > b.ovr
	end)
	while #team.players < 11 do
		table.insert(team.players, {
			name = "Youth Kid " .. #team.players + 1,
			ovr = Config.YouthOvr,
			number = 30 + #team.players,
			kit = Color3.fromRGB(150, 150, 150),
		})
	end
	for i = 12, #team.players do
		team.players[i] = nil
	end
	team.rating = math.floor(avg(team.players, 1, 11) + 0.5)
	team.attack = avg(team.players, 1, 6)
	team.defense = avg(team.players, 7, 11)
	return team
end

-- squad: array of { id = number, golden = bool }
function Match.TeamFromSquad(name: string, squad, color: Color3)
	local team = { name = name, color = color, players = {} }
	for _, s in squad do
		local e = Roster.ById[s.id]
		if e then
			table.insert(team.players, {
				name = (if s.golden then "Golden " else "") .. e.name,
				ovr = Roster.Ovr(s.id, s.golden),
				number = e.number,
				kit = e.kitPrimary,
			})
		end
	end
	return finish(team)
end

function Match.Rating(squad): number
	local list = {}
	for _, s in squad do
		table.insert(list, Roster.Ovr(s.id, s.golden))
	end
	table.sort(list, function(a, b)
		return a > b
	end)
	local sum = 0
	for i = 1, 11 do
		sum += list[i] or Config.YouthOvr
	end
	return math.floor(sum / 11 + 0.5)
end

function Match.AiTeam(opp)
	local team = { name = opp.name, color = opp.color, players = {} }
	-- Pick real roster players close to the target rating so names show up.
	local pool = {}
	for _, e in Roster.List do
		if math.abs(e.ovr - opp.ovr) <= 4 then
			table.insert(pool, e)
		end
	end
	for _ = 1, 11 do
		if #pool == 0 then
			break
		end
		local e = table.remove(pool, rng:NextInteger(1, #pool))
		table.insert(team.players, { name = e.name, ovr = e.ovr, number = e.number, kit = opp.color })
	end
	-- Nudge so the average lands right on the target.
	finish(team)
	local diff = opp.ovr - team.rating
	for _, p in team.players do
		p.ovr = math.clamp(p.ovr + diff, 20, 99)
	end
	return finish(team)
end

-- Ranked "ghost" opponent: a real club from the roster (for the name, kit and player
-- names), with ratings nudged so the team plays at targetOvr.
local ghostClubs = nil
function Match.GhostTeam(targetOvr: number)
	if not ghostClubs then
		ghostClubs = {}
		local byClub = {}
		for _, e in Roster.List do
			byClub[e.club] = byClub[e.club] or {}
			table.insert(byClub[e.club], e)
		end
		for key, list in byClub do
			local club = Roster.Clubs[key]
			if #list >= 6 and club and club.name ~= key then
				table.insert(ghostClubs, { club = club, players = list })
			end
		end
	end
	local pickClub = ghostClubs[rng:NextInteger(1, #ghostClubs)]
	local club = pickClub.club
	local color = club.primary or Color3.fromRGB(200, 200, 200)
	local team = { name = club.name, color = color, players = {} }
	local pool = table.clone(pickClub.players)
	for _ = 1, 11 do
		if #pool == 0 then
			break
		end
		local e = table.remove(pool, rng:NextInteger(1, #pool))
		table.insert(team.players, { name = e.name, ovr = e.ovr, number = e.number, kit = color })
	end
	finish(team)
	-- Youth fillers keep the kit too
	for _, p in team.players do
		p.kit = color
	end
	local diff = targetOvr - team.rating
	for _, p in team.players do
		p.ovr = math.clamp(math.floor(p.ovr + diff + 0.5), 20, 99)
	end
	return finish(team)
end

local function weightedPick(players, from, to, exclude)
	local total = 0
	for i = from, to do
		local p = players[i]
		if p and p ~= exclude then
			total += math.max(1, p.ovr - 30) ^ 2
		end
	end
	local roll = rng:NextNumber() * total
	for i = from, to do
		local p = players[i]
		if p and p ~= exclude then
			roll -= math.max(1, p.ovr - 30) ^ 2
			if roll <= 0 then
				return p
			end
		end
	end
	return players[from]
end

local GOAL_LINES = {
	"%s smashes it into the top corner!",
	"%s with a cheeky chip!",
	"%s curls it in off the post!",
	"%s taps in from close range!",
	"WHAT A STRIKE from %s!",
	"%s rounds the keeper and scores!",
	"%s heads it home!",
}
local SAVE_LINES = {
	"%s fires... saved by %s!",
	"%s's shot is tipped over by %s!",
	"Big chance for %s, but %s says no!",
}
local MISS_LINES = {
	"%s blazes it over the bar.",
	"%s drags it just wide!",
	"%s skies it into the crowd...",
}
local POST_LINES = {
	"%s hits the POST!",
	"Off the crossbar from %s!",
}

-- Colour for the feed between the chances
local CHAT_LINES = {
	"Crunching tackle from %s!",
	"%s whips in a dangerous cross...",
	"Yellow card for %s. The crowd boos.",
	"%s nutmegs a defender. Olé!",
	"%s goes down easy... play on, says the ref.",
	"Lovely one-two involving %s.",
	"%s takes the corner short.",
	"The manager is screaming at %s from the touchline.",
	"%s rattles off a stepover or six.",
	"Free kick to %s's side, 30 yards out.",
}

local function line(list, ...)
	return string.format(list[rng:NextInteger(1, #list)], ...)
end

function Match.Simulate(home, away)
	local events = {}
	local hg, ag = 0, 0
	local chances = rng:NextInteger(9, 14)
	local minutes = {}
	for _ = 1, chances do
		table.insert(minutes, rng:NextInteger(2, 89))
	end
	table.sort(minutes)

	local pHome = math.clamp(0.5 + (home.rating - away.rating) / 45, 0.1, 0.9)
	local addedHT = false
	for _, minute in minutes do
		if not addedHT and minute > 45 then
			addedHT = true
			table.insert(events, { minute = 45, kind = "ht", text = string.format("Half time: %d - %d", hg, ag) })
		end
		local homeAttacks = rng:NextNumber() < pHome
		local att = if homeAttacks then home else away
		local def = if homeAttacks then away else home
		local side = if homeAttacks then "home" else "away"
		local shooter = weightedPick(att.players, 1, 6)
		local assist = weightedPick(att.players, 2, 8, shooter)
		local keeper = def.players[11]
		local goalP = math.clamp(0.3 + (att.attack - def.defense) / 60, 0.08, 0.72)
		local roll = rng:NextNumber()
		local ev = { minute = minute, side = side, shooter = shooter.name, assist = assist.name, keeper = keeper.name }
		if roll < goalP then
			ev.kind = "goal"
			if homeAttacks then
				hg += 1
			else
				ag += 1
			end
			ev.text = line(GOAL_LINES, shooter.name) .. "  (assist " .. assist.name .. ")"
			ev.score = { hg, ag }
		elseif roll < goalP + 0.05 then
			ev.kind = "post"
			ev.text = line(POST_LINES, shooter.name)
		elseif roll < goalP + 0.45 then
			ev.kind = "save"
			ev.text = line(SAVE_LINES, shooter.name, keeper.name)
		else
			ev.kind = "miss"
			ev.text = line(MISS_LINES, shooter.name)
		end
		table.insert(events, ev)
	end
	if not addedHT then
		table.insert(events, { minute = 45, kind = "ht", text = string.format("Half time: %d - %d", hg, ag) })
	end
	-- A few lines of colour commentary between the chances
	for _ = 1, rng:NextInteger(3, 5) do
		local side = if rng:NextNumber() < 0.5 then home else away
		local who = side.players[rng:NextInteger(1, 10)]
		table.insert(events, {
			minute = rng:NextInteger(3, 88),
			kind = "chat",
			side = if side == home then "home" else "away",
			text = line(CHAT_LINES, who.name),
		})
	end
	table.sort(events, function(a, b)
		return a.minute < b.minute
	end)
	table.insert(events, { minute = 90, kind = "ft", text = string.format("FULL TIME: %d - %d", hg, ag) })
	return { events = events, homeGoals = hg, awayGoals = ag }
end

-- Plain table the client can receive (Color3 values replicate fine).
function Match.Pack(team)
	local players = {}
	for i, p in team.players do
		players[i] = { name = p.name, ovr = p.ovr, number = p.number, kit = p.kit, slot = Match.Slots[i] }
	end
	return {
		name = team.name,
		color = team.color,
		rating = team.rating,
		players = players,
		league = team.league, -- trophy league index, for the badge on the scoreboard
		real = team.real, -- a real player's squad from another server
	}
end

return Match
