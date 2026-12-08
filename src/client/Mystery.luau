-- Caught footballers hatch like a mystery egg, for everyone watching:
--   1. Until the server's RevealAt time the real model is hidden and a black silhouette copy
--      stands at the ball. It grows from small to full size and wobbles in bursts that get
--      stronger toward the end; the rarer the player, the harder it shakes.
--   2. At RevealAt it cracks open in a white flash...
--   3. ...and the player, now in colour, knee-slides in to the ball (Config.RevealSlide
--      seconds; the server waits that long before they celebrate and run home).
-- Main.client drives the camera and odds roll for your own catches.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Rig = require(Shared:WaitForChild("Rig"))
local Roster = require(Shared:WaitForChild("Roster"))

local Mystery = {}

local active = {} -- [model] = hatch state (see cover)
local sliding = {} -- [model] = slide state, after the crack

-- Set by Main: called once per revealed model (celebration cosmetics)
Mystery.OnReveal = nil :: ((Model) -> ())?

local fxFolder = Instance.new("Folder")
fxFolder.Name = "MysteryFx"
fxFolder.Parent = workspace

local START_SCALE = 0.35
local SLIDE_FROM = 11 -- studs behind the ball the knee slide starts
-- Wobble strength (degrees) per rarity: a Common barely rocks, a GOAT nearly falls over
local WOBBLE = { 5, 7, 9, 12, 15, 19, 23, 28 }

local function setTags(model, visible)
	for _, d in model:GetDescendants() do
		if d:IsA("BillboardGui") and d.Name == "Tag" then
			d.Enabled = visible
		end
	end
end

-- The kicked ball (drawn by Main.client) rests at their feet while they are hidden,
-- so the server's ball would be a black blob under the silhouette.
local function setBall(model, visible)
	local ball = model:FindFirstChild("Ball")
	if ball then
		ball.LocalTransparencyModifier = if visible then 0 else 1
	end
end

local function setBody(model, visible)
	for _, p in model:GetChildren() do
		if p:IsA("BasePart") and p.Name ~= "Ball" then
			p.LocalTransparencyModifier = if visible then 0 else 1
		end
	end
end

-- A posable local copy of the rig: every body part with its pivot name, offset and size.
local function makeCopy(model)
	local S = model:GetAttribute("S")
	local torso = model.PrimaryPart
	if not S or not torso then
		return nil
	end
	local wasArchivable = model.Archivable
	model.Archivable = true
	local copy = model:Clone()
	model.Archivable = wasArchivable
	if not copy then
		return nil
	end
	copy.Name = "Hatch"
	local parts = {}
	for _, d in copy:GetDescendants() do
		if d:IsA("BillboardGui") or d:IsA("Highlight") or d:IsA("Script") or d:IsA("LocalScript") then
			d:Destroy()
		end
	end
	for _, p in copy:GetChildren() do
		if p:IsA("BasePart") then
			local f, o = p:GetAttribute("F"), p:GetAttribute("O")
			if f and o and p.Name ~= "Ball" then
				p.Anchored = true
				p.CanCollide = false
				p.CanQuery = false
				p.CanTouch = false
				p.LocalTransparencyModifier = 0
				table.insert(parts, {
					part = p,
					frame = f,
					offset = o,
					size = p.Size,
					color = p.Color,
					material = p.Material,
				})
			else
				p:Destroy()
			end
		end
	end
	copy.Parent = fxFolder
	-- Torso pivot is "root" with no offset, so the torso's CFrame is the root frame
	local root = torso.CFrame
	return {
		model = copy,
		parts = parts,
		S = S,
		root = root,
		ground = root.Position.Y - 3.03 * S,
	}
end

-- Pose the copy at scale k (1 = full size), standing on the ground at `at` (root CFrame
-- with any height ignored), tilted by `tilt` (CFrame applied around the feet).
local function poseCopy(c, k: number, at: CFrame, tilt: CFrame, pose)
	local S = c.S * k
	local feet = CFrame.new(at.Position.X, c.ground, at.Position.Z) * at.Rotation
	local root = feet * tilt * CFrame.new(0, 3.03 * S, 0)
	local frames = Rig.Frames(root, S, pose)
	local parts, cfs = {}, {}
	for _, info in c.parts do
		info.part.Size = info.size * k
		table.insert(parts, info.part)
		table.insert(cfs, frames[info.frame] * (info.offset.Rotation + info.offset.Position * k))
	end
	workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
end

local function paint(c, color: Color3?, material)
	for _, info in c.parts do
		info.part.Color = color or info.color
		info.part.Material = material or info.material
	end
end

local function cover(model)
	if active[model] or sliding[model] then
		return
	end
	local revealAt = model:GetAttribute("RevealAt")
	local now = workspace:GetServerTimeNow()
	if not revealAt or revealAt <= now then
		return
	end
	local e = Roster.ById[model:GetAttribute("FootballerId") or 0]
	local rarity = if e then e.rarity else 1
	local h = Instance.new("Highlight")
	h.Name = "Silhouette"
	h.FillColor = Color3.new(0, 0, 0)
	h.FillTransparency = 0
	h.OutlineColor = Color3.new(1, 1, 1)
	h.OutlineTransparency = 0.2
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	-- The copy is made on the next Heartbeat, once the server's pose has replicated
	active[model] = {
		highlight = h,
		copy = nil,
		revealAt = revealAt,
		startAt = now,
		rarity = rarity,
		golden = model:GetAttribute("Golden") == true,
		seed = math.random() * 100,
	}
	setBody(model, false)
	setBall(model, false)
	setTags(model, false)
end

local function ensureCopy(model, a): boolean
	if a.copy then
		return true
	end
	local c = makeCopy(model)
	if not c then
		return false
	end
	paint(c, Color3.new(0, 0, 0), Enum.Material.SmoothPlastic)
	a.highlight.Adornee = c.model
	a.highlight.Parent = c.model
	a.copy = c
	return true
end

-- One hatch frame: grow toward full size and wobble in bursts.
local function stepHatch(a, now: number)
	local c = a.copy
	local span = math.max(0.3, a.revealAt - a.startAt)
	local x = math.clamp((now - a.startAt) / span, 0, 1)
	-- Grows in little pumps rather than a smooth slide, like something pushing to get out
	local grow = x + math.sin(x * math.pi * 6) * 0.04 * (1 - x)
	local k = START_SCALE + (1 - START_SCALE) * math.clamp(grow * grow * (3 - 2 * grow), 0, 1)
	local amp = math.rad(WOBBLE[a.rarity] or 8) * (if a.golden then 1.2 else 1)
	-- Bursts of wobbling with rests between, closer together near the end; the last
	-- stretch never rests
	local t = now - a.startAt
	local burstRate = 1.2 + x * 3.5
	local inBurst = math.sin(t * burstRate * math.pi * 2 + a.seed) > 0.2 - x * 1.4
	local strength = (0.35 + 0.65 * x) * (if inBurst then 1 else 0.12)
	local wob = math.sin(t * (14 + a.rarity * 2.5)) * amp * strength
	local tilt = CFrame.Angles(0, 0, wob)
	-- The rarest ones also jitter in place
	if a.rarity >= 5 then
		local j = (a.rarity - 4) * 0.08 * strength * c.S
		tilt = CFrame.new((math.random() - 0.5) * j, 0, (math.random() - 0.5) * j) * tilt
	end
	poseCopy(c, k, c.root, tilt, { raise = if inBurst then 0.15 * x else 0 })
end

-- Crack open now: white flash on the silhouette, then the knee slide begins.
function Mystery.Reveal(model)
	local a = active[model]
	if not a then
		return
	end
	active[model] = nil
	setBall(model, true)
	if not ensureCopy(model, a) then
		setBody(model, true)
		setTags(model, true)
		a.highlight:Destroy()
		return
	end
	local c = a.copy
	local h = a.highlight
	h.FillColor = Color3.new(1, 1, 1)
	h.FillTransparency = 0
	paint(c, Color3.new(1, 1, 1), Enum.Material.Neon)
	poseCopy(c, 1.08, c.root, CFrame.new(), { raise = 1 })
	local slideTime = Config.RevealSlide
	sliding[model] = { copy = c, highlight = h, t0 = os.clock() + 0.12, dur = slideTime - 0.12 }
	task.delay(0.12, function()
		if sliding[model] then
			paint(c)
			local tw = TweenService:Create(h, TweenInfo.new(0.3), { FillTransparency = 1, OutlineTransparency = 1 })
			tw:Play()
		end
	end)
end

local function easeOut(x: number): number
	return 1 - (1 - x) ^ 3
end

-- After the crack: slide in on the knees from behind the ball, then pop up.
local function stepSlide(s): boolean
	local c = s.copy
	local t = os.clock() - s.t0
	if t < 0 then
		return false
	end
	local x = math.clamp(t / math.max(0.2, s.dur), 0, 1)
	local face = c.root.LookVector * Vector3.new(1, 0, 1)
	face = if face.Magnitude > 0.01 then face.Unit else Vector3.new(0, 0, -1)
	local slideEnd = 0.75 -- share of the time spent sliding; the rest is standing up
	local along = easeOut(math.clamp(x / slideEnd, 0, 1))
	local at = c.root - face * SLIDE_FROM * (1 - along)
	local kneel = if x < slideEnd then math.clamp(x / 0.12, 0, 1) else 1 - (x - slideEnd) / (1 - slideEnd)
	poseCopy(c, 1, at, CFrame.new(), {
		bob = -0.9 * kneel,
		lean = -0.45 * kneel,
		raise = 0.9,
		legL = -1.4 * kneel,
		legR = -1.4 * kneel,
	})
	return x >= 1
end

local function finishSlide(model)
	local s = sliding[model]
	sliding[model] = nil
	if s then
		s.copy.model:Destroy()
	end
	if model.Parent then
		setBody(model, true)
		setTags(model, true)
		if Mystery.OnReveal then
			task.spawn(Mystery.OnReveal, model)
		end
	end
end

-- Tint the silhouette outline (used while the odds climb).
function Mystery.SetOutline(model, color: Color3)
	local a = active[model]
	if a then
		a.highlight.OutlineColor = color
	end
end

function Mystery.IsHidden(model): boolean
	return active[model] ~= nil
end

-- Is a hidden silhouette standing within radius studs (flat distance) of pos?
function Mystery.HiddenNear(pos: Vector3, radius: number): boolean
	for model in active do
		local root = model.PrimaryPart
		if root then
			local d = Vector3.new(root.Position.X - pos.X, 0, root.Position.Z - pos.Z)
			if d.Magnitude <= radius then
				return true
			end
		end
	end
	return false
end

function Mystery.Start()
	local folder = workspace:WaitForChild("Footballers")
	local function watch(m)
		if m:IsA("Model") then
			cover(m)
			m:GetAttributeChangedSignal("RevealAt"):Connect(function()
				cover(m)
			end)
		end
	end
	for _, m in folder:GetChildren() do
		watch(m)
	end
	folder.ChildAdded:Connect(watch)

	RunService.Heartbeat:Connect(function()
		local now = workspace:GetServerTimeNow()
		for model, a in active do
			if not model.Parent then
				active[model] = nil
				if a.copy then
					a.copy.model:Destroy()
				end
				a.highlight:Destroy()
			elseif now >= a.revealAt then
				Mystery.Reveal(model)
			else
				-- Parts and tags can replicate after the model does
				setBody(model, false)
				setTags(model, false)
				if ensureCopy(model, a) then
					stepHatch(a, now)
				end
			end
		end
		for model, s in sliding do
			if not model.Parent or stepSlide(s) then
				finishSlide(model)
			end
		end
	end)
end

return Mystery
