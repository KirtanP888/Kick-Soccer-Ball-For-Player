-- Draws the long pitch past the plots, chunk by chunk, only as detailed as it needs to be.
-- Chunks near the camera (or near where a kicked ball is going to stop) get full detail:
-- mowed stripes, ad boards, flags, a crowd, lamps. Everything else gets a cheap version
-- (plain grass, empty stands) so the far end still reads as a stadium through the haze.
-- Rebuilds are spread out, one chunk per frame, closest first.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Stadium = require(ReplicatedStorage.Shared.Stadium)

local FieldStream = {}

local NEAR = 1000 -- a chunk this close to the camera gets full detail...
local FAR = 1400 -- ...and drops back to the cheap version past this (no flicker in between)
local PREFETCH_RANGE = 700 -- detail around a kicked ball's stopping point...
local PREFETCH_SECONDS = 25 -- ...for this long

-- Client-only scenery: nothing to bump into (the server has invisible collision) or click.
local BASE = { CanCollide = false, CanTouch = false, CanQuery = false }

local folder = nil
local chunks = {} -- [i] = { model = Folder, detail = bool }
local prefetch = {} -- { z = number, untilTime = number }

local function wantsDetail(i: number, camZ: number, now: number, current: boolean?): boolean
	local z0, z1 = Stadium.ChunkRange(i)
	local function dist(z)
		if z < z0 then
			return z0 - z
		elseif z > z1 then
			return z - z1
		end
		return 0
	end
	local limit = if current then FAR else NEAR
	if dist(camZ) <= limit then
		return true
	end
	for _, p in prefetch do
		if now < p.untilTime and dist(p.z) <= PREFETCH_RANGE then
			return true
		end
	end
	return false
end

local function build(i: number, detail: boolean)
	local old = chunks[i]
	local z0, z1 = Stadium.ChunkRange(i)
	local model = Instance.new("Folder")
	model.Name = string.format("Chunk%02d%s", i, if detail then "" else "_lod")
	Stadium.Segment(z0, z1, model, { lod = not detail, base = BASE })
	model.Parent = folder
	chunks[i] = { model = model, detail = detail }
	if old then
		old.model:Destroy()
	end
end

-- One rebuild per call: the chunk whose wanted detail differs and is closest to the camera.
function FieldStream.Step(camZ: number, now: number?)
	now = now or os.clock()
	local best, bestDist, bestDetail = nil, math.huge, false
	for i = 1, Stadium.ChunkCount() do
		local c = chunks[i]
		local want = wantsDetail(i, camZ, now, c and c.detail)
		if not c or c.detail ~= want then
			local z0, z1 = Stadium.ChunkRange(i)
			local d = math.abs((z0 + z1) / 2 - camZ)
			-- Missing chunks first, then detail upgrades, then downgrades
			if not c then
				d -= 1e6
			elseif want then
				d -= 1e5
			end
			if d < bestDist then
				best, bestDist, bestDetail = i, d, want
			end
		end
	end
	if best then
		build(best, bestDetail)
		return true
	end
	return false
end

-- Make sure the stretch where a kicked ball will stop is detailed before it gets there.
function FieldStream.Prefetch(z: number)
	local now = os.clock()
	for i = #prefetch, 1, -1 do
		if prefetch[i].untilTime < now then
			table.remove(prefetch, i)
		end
	end
	table.insert(prefetch, { z = z, untilTime = now + PREFETCH_SECONDS })
end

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
	RunService.Heartbeat:Connect(function()
		local cam = getCamera()
		if cam then
			FieldStream.Step(cam.CFrame.Position.Z)
		end
	end)
end

return FieldStream
