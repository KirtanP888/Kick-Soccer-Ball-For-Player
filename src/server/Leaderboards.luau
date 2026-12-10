-- Global leaderboards: Trophies, Best Team OVR and Players Discovered.
-- Every couple of minutes each player's stats are written to an OrderedDataStore and the
-- top 10 of each board is read back, shown on the boards behind the plots and cached for
-- the Leaderboard tab. Everything that touches a DataStore is pcall'd.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

local Leaderboards = {}

local REFRESH = 150 -- seconds
local TOP = 10

Leaderboards.Boards = {
	{ id = "Trophies", title = "TOP TROPHIES", store = "KFP_Trophies_v3", stat = "trophies" },
	{ id = "TeamOvr", title = "BEST TEAM OVR", store = "KFP_TeamOvr_v3", stat = "bestOvr" },
	{ id = "Discovered", title = "PLAYERS FOUND", store = "KFP_Discovered_v3", stat = "discovered" },
}

local stores = {}
local cache = {} -- [boardId] = { { name, value, userId, league? } }
local written = {} -- [userId .. boardId] = last value written
local names = {} -- [userId] = name

local function nameFor(userId: number): string
	if names[userId] then
		return names[userId]
	end
	local p = Players:GetPlayerByUserId(userId)
	if p then
		names[userId] = p.DisplayName
		return p.DisplayName
	end
	local ok, n = pcall(function()
		return Players:GetNameFromUserIdAsync(userId)
	end)
	names[userId] = if ok and n then n else "Player " .. userId
	return names[userId]
end

Leaderboards.NameFor = nameFor

local function buildSurface(part: BasePart, title: string)
	local accent = part:GetAttribute("Accent") or Color3.new(1, 1, 1)
	local sg = Instance.new("SurfaceGui")
	sg.Name = "Board"
	sg.Face = Enum.NormalId.Back
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = 16
	sg.LightInfluence = 0
	sg.Parent = part
	local function label(text, size, pos, color, align)
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency = 1
		t.Size = size
		t.Position = pos
		t.Font = Enum.Font.FredokaOne
		t.TextScaled = true
		t.Text = text
		t.TextColor3 = color
		t.TextXAlignment = align or Enum.TextXAlignment.Center
		local s = Instance.new("UIStroke")
		s.Thickness = 2
		s.Parent = t
		t.Parent = sg
		return t
	end
	label(title, UDim2.fromScale(0.9, 0.13), UDim2.fromScale(0.05, 0.02), accent)
	local rows = {}
	for i = 1, TOP do
		local y = 0.17 + (i - 1) * 0.08
		local rank = label(
			"#" .. i,
			UDim2.fromScale(0.1, 0.07),
			UDim2.fromScale(0.04, y),
			if i <= 3 then Color3.fromRGB(255, 215, 80) else Color3.fromRGB(200, 200, 220)
		)
		local name = label(
			"-",
			UDim2.fromScale(0.58, 0.07),
			UDim2.fromScale(0.16, y),
			Color3.new(1, 1, 1),
			Enum.TextXAlignment.Left
		)
		local value =
			label("", UDim2.fromScale(0.22, 0.07), UDim2.fromScale(0.74, y), accent, Enum.TextXAlignment.Right)
		rows[i] = { rank = rank, name = name, value = value }
	end
	return rows
end

local boardRows = {}

local function draw(board)
	local rows = boardRows[board.id]
	if not rows then
		return
	end
	local list = cache[board.id] or {}
	for i, row in rows do
		local e = list[i]
		if e then
			row.name.Text = (if e.league then Config.TrophyLeagues[e.league].icon .. " " else "") .. e.name
			row.value.Text = tostring(e.value)
		else
			row.name.Text = "-"
			row.value.Text = ""
		end
	end
end

local function refresh(getStats)
	-- Write everyone's current numbers (only when they changed)
	for _, player in Players:GetPlayers() do
		local stats = getStats(player)
		if stats then
			for _, board in Leaderboards.Boards do
				local store = stores[board.id]
				local value = math.floor(stats[board.stat] or 0)
				local key = player.UserId .. board.id
				if store and value > 0 and written[key] ~= value then
					local ok, err = pcall(function()
						store:SetAsync(tostring(player.UserId), value)
					end)
					if ok then
						written[key] = value
					else
						warn("[Leaderboards] write failed:", err)
					end
				end
			end
		end
	end
	-- Read the top of each board
	for _, board in Leaderboards.Boards do
		local store = stores[board.id]
		if store then
			local ok, pages = pcall(function()
				return store:GetSortedAsync(false, TOP)
			end)
			if ok and pages then
				local list = {}
				local ok2, page = pcall(function()
					return pages:GetCurrentPage()
				end)
				if ok2 then
					for _, entry in page do
						local userId = tonumber(entry.key) or 0
						table.insert(list, {
							userId = userId,
							name = nameFor(userId),
							value = entry.value,
							league = if board.id == "Trophies" then Config.TrophyLeagueFor(entry.value) else nil,
						})
					end
					cache[board.id] = list
				end
			else
				warn("[Leaderboards] read failed:", pages)
			end
		end
		draw(board)
	end
end

-- getStats(player) -> { trophies, bestOvr, discovered } or nil
function Leaderboards.Start(getStats)
	for _, board in Leaderboards.Boards do
		local ok, store = pcall(function()
			return DataStoreService:GetOrderedDataStore(board.store)
		end)
		if ok then
			stores[board.id] = store
		else
			warn("[Leaderboards] no store for", board.id, store)
		end
	end
	local map = workspace:FindFirstChild("Map")
	local folder = map and map:FindFirstChild("Leaderboards")
	for _, board in Leaderboards.Boards do
		local part = folder and folder:FindFirstChild(board.id)
		if part then
			boardRows[board.id] = buildSurface(part, board.title)
		end
	end
	task.spawn(function()
		task.wait(10) -- let the first players load in
		while true do
			pcall(refresh, getStats)
			task.wait(REFRESH)
		end
	end)
end

-- Cached tops for the Leaderboard tab.
function Leaderboards.Get()
	return cache
end

return Leaderboards
