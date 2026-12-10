-- Draws the long pitch past the plots, chunk by chunk, only where it can be seen.
-- Each chunk is in one of three states:
--   detail  near the camera, or near where a kicked ball is about to stop: mowed stripes,
--           ad boards, crowds, trees, lamps
--   cheap   farther along the view: plain grass, empty stands, so the stadium still
--           reads through the haze
--   none    nothing at all (the 40,000-stud pitch would be far too much to keep drawn)
-- Rebuilds are spread out, a couple of chunks per frame, the ones that matter most first.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Stadium = require(ReplicatedStorage.Shared.Stadium)

local FieldStream = {}

local NEAR = 1000 -- a chunk this close to the camera gets full detail...
local FAR = 1400 -- ...and drops back to the cheap version past this (no flicker in between)
local VIEW_AHEAD = 6000 -- cheap chunks this far down the pitch from the camera...
local VIEW_BEHIND = 2500 -- ...and this far back toward the plots
local KEEP = 800 -- extra slack before an unseen chunk is destroyed (no flicker)
local PREFETCH_RANGE = 700 -- detail around a kicked ball's stopping point...
local PREFETCH_VIEW = 3000 -- ...and cheap chunks around it...
local PREFETCH_SECONDS = 25 -- ...for this long
local BUILDS_PER_STEP = 2
-- Riding along with a long kick the camera covers thousands of studs a second. Past this
-- speed only cheap chunks ahead are built, and as many per step as it takes to keep up.
local FAST = 3000
local MAX_BUILDS = 6

-- Client-only scenery: nothing to bump into (the server has invisible collision) or click.
local BASE = { CanCollide = false, CanTouch = false, CanQuery = false }

local folder = nil
local chunks = {} -- [i] = { model = Folder, detail = bool }
local prefetch = {} -- { z = number, untilTime = number }

local DETAIL, CHEAP, NONE = 2, 1, 0

-- heading: 1 or -1 while the camera is flying fast up or down the pitch, else 0
local function wanted(i: number, camZ: number, now: number, current: number, heading: number): number
	local z0, z1 = Stadium.ChunkRange(i)
	local function dist(z)
		if z < z0 then
			return z0 - z
		elseif z > z1 then
			return z - z1
		end
		return 0
	end
	-- Hysteresis: a chunk keeps its state a bit longer than it takes to earn it
	local detailLimit = if current == DETAIL then FAR else NEAR
	local slack = if current ~= NONE then KEEP else 0
	local d = dist(camZ)
	if d <= detailLimit and (heading == 0 or current == DETAIL) then
		return DETAIL
	end
	local state = NONE
	local ahead = z0 >= camZ
	local flownPast = heading ~= 0 and current == NONE and d > 0 and ahead ~= (heading > 0)
	if d <= (if ahead then VIEW_AHEAD else VIEW_BEHIND) + slack and not flownPast then
		state = CHEAP
	end
	for _, p in prefetch do
		if now < p.untilTime then
			local pd = dist(p.z)
			if pd <= PREFETCH_RANGE then
				return DETAIL
			elseif pd <= PREFETCH_VIEW + slack then
				state = CHEAP
			end
		end
	end
	return state
end

local function stateOf(c): number
	if not c then
		return NONE
	end
	return if c.detail then DETAIL else CHEAP
end

local function build(i: number, state: number)
	local old = chunks[i]
	chunks[i] = nil
	if state ~= NONE then
		local z0, z1 = Stadium.ChunkRange(i)
		local detail = state == DETAIL
		local model = Instance.new("Folder")
		model.Name = string.format("Chunk%03d%s", i, if detail then "" else "_lod")
		Stadium.Segment(z0, z1, model, { lod = not detail, base = BASE })
		model.Parent = folder
		chunks[i] = { model = model, detail = detail }
	end
	if old then
		old.model:Destroy()
	end
end

-- Up to BUILDS_PER_STEP rebuilds per call. Missing chunks near the camera come first, then
-- detail upgrades, then downgrades and removals. Returns whether anything changed.
-- speed: studs a second the camera is moving up the pitch (negative = back), dt: frame time.
function FieldStream.Step(camZ: number, now: number?, speed: number?, dt: number?): boolean
	now = now or os.clock()
	local v = speed or 0
	local heading = if math.abs(v) > FAST then math.sign(v) else 0
	local builds = BUILDS_PER_STEP
	if heading ~= 0 then
		builds = math.clamp(math.ceil(math.abs(v) * (dt or 1 / 60) / Stadium.CHUNK) + 1, BUILDS_PER_STEP, MAX_BUILDS)
	end
	local todo = {}
	for i = 1, Stadium.ChunkCount() do
		local have = stateOf(chunks[i])
		local want = wanted(i, camZ, now, have, heading)
		if want ~= have then
			local z0, z1 = Stadium.ChunkRange(i)
			local d = math.abs((z0 + z1) / 2 - camZ)
			if have == NONE then
				d -= 1e6
			elseif want > have then
				d -= 1e5
			end
			table.insert(todo, { i = i, want = want, d = d })
		end
	end
	if #todo == 0 then
		return false
	end
	table.sort(todo, function(a, b)
		return a.d < b.d
	end)
	local last = math.min(builds, #todo)
	for n = 1, last do
		build(todo[n].i, todo[n].want)
	end
	-- Flying past: also drop some of what's left far behind, so a long kick doesn't pile it up
	if heading ~= 0 then
		for n = #todo, math.max(last + 1, #todo - builds + 1), -1 do
			if todo[n].want == NONE then
				build(todo[n].i, NONE)
			end
		end
	end
	return true
end

-- Make sure the stretch where a kicked ball will stop is drawn before it gets there.
function FieldStream.Prefetch(z: number)
	local now = os.clock()
	for i = #prefetch, 1, -1 do
		if prefetch[i].untilTime < now then
			table.remove(prefetch, i)
		end
	end
	table.insert(prefetch, { z = z, untilTime = now + PREFETCH_SECONDS })
end

-- (detailed chunks, drawn chunks)
function FieldStream.DetailCount(): (number, number)
	local d, n = 0, 0
	for _, c in chunks do
		n += 1
		if c.detail then
			d += 1
		end
	end
	return d, n
end

function FieldStream.Start(getCamera: () -> Camera?)
	if folder then
		return
	end
	folder = Instance.new("Folder")
	folder.Name = "FieldStream"
	folder.Parent = workspace
	local lastZ = nil
	RunService.Heartbeat:Connect(function(dt)
		local cam = getCamera()
		if cam then
			local z = cam.CFrame.Position.Z
			local speed = if lastZ and dt and dt > 0 then (z - lastZ) / dt else 0
			lastZ = z
			FieldStream.Step(z, nil, speed, dt)
		end
	end)
end

return FieldStream
