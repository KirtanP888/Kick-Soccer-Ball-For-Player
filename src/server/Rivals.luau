-- Ranked opponents from other servers. The trophy leaderboard (an OrderedDataStore) already
-- lists every ranked player by trophies, so a rival is picked from the ones near yours and
-- their squad is read from their save. They don't have to be online, and nothing of theirs
-- is ever changed.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Match = require(script.Parent.Match)
local Leaderboards = require(script.Parent.Leaderboards)

local Rivals = {}

local WINDOWS = { 150, 500 } -- how far from your trophies to look: close first, then wider
local PAGE = 50
local CACHE_SECONDS = 120
local TRIES = 4 -- saves read per search

local rng = Random.new()
local pages = {} -- ["window:band"] = { at = os.clock(), list = { { userId, trophies } } }

local readSquad = nil -- (userId) -> trophies, squad (or nil)
function Rivals.Init(reader)
	readSquad = reader
end

local function trophyStoreName(): string?
	for _, board in Leaderboards.Boards do
		if board.id == "Trophies" then
			return board.store
		end
	end
	return nil
end

-- Ranked players within `window` trophies. Kept for a couple of minutes, since sorted reads
-- are the scarcest DataStore requests.
local function nearby(trophies: number, window: number)
	local band = trophies // 50 * 50
	local key = window .. ":" .. band
	local cached = pages[key]
	if cached and os.clock() - cached.at < CACHE_SECONDS then
		return cached.list
	end
	local store = DataStoreService:GetOrderedDataStore(trophyStoreName())
	-- From a random end, so a crowded band doesn't always give the same people
	local page =
		store:GetSortedAsync(rng:NextNumber() < 0.5, PAGE, math.max(1, band - window), band + window):GetCurrentPage()
	local list = {}
	for _, entry in page do
		local userId = tonumber(entry.key)
		if userId then
			table.insert(list, userId)
		end
	end
	pages[key] = { at = os.clock(), list = list }
	return list
end

local function search(userId: number, trophies: number, ovr: number, lastRival: number?)
	local tries = 0
	local seen = { [userId] = true }
	if lastRival then
		seen[lastRival] = true -- not the same person twice in a row
	end
	for _, window in WINDOWS do
		local list = table.clone(nearby(trophies, window))
		while #list > 0 do
			local id = table.remove(list, rng:NextInteger(1, #list))
			-- People in this server are found by the ranked queue instead
			if not seen[id] and not Players:GetPlayerByUserId(id) then
				if tries >= TRIES then
					return nil
				end
				tries += 1
				seen[id] = true
				local theirTrophies, squad = readSquad(id)
				-- (nobody home: they just rebirthed)
				local rating = if squad and #squad > 0 then Match.Rating(squad) else nil
				if rating and rating >= ovr - Config.RivalMaxBelow and rating <= ovr + Config.RivalMaxAbove then
					return { userId = id, name = Leaderboards.NameFor(id), trophies = theirTrophies, squad = squad }
				end
			end
		end
	end
	return nil
end

-- A real player near these trophies with a squad near this OVR, or nil. Yields on DataStores.
-- -> { userId, name, trophies, squad }
function Rivals.Find(userId: number, trophies: number, ovr: number, lastRival: number?)
	local ok, rival = pcall(search, userId, trophies, ovr, lastRival)
	if not ok then
		warn("[Rivals] search failed:", rival)
		return nil
	end
	return rival
end

return Rivals
