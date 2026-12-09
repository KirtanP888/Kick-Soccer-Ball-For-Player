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
-- Goal time, so the knee slide follows the reveal's hit-stop and slow motion (Celebrate)
local GoalFx = require(script.Parent:WaitForChild("GoalFx"))

local Mystery = {}

local active = {} -- [model] = hatch state (see cover)
local sliding = {} -- [model] = slide state, after the crack

-- Set by Main: called once per revealed model (celebration cosmetics)
Mystery.OnReveal = nil :: ((Model) -> ())?

local fxFolder = Instance.new("Folder")
fxFolder.Name = "MysteryFx"
fxFolder.Parent = workspace

local START_SCALE = 0.25
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local EMBERS = "rbxasset://textures/particles/sparkles_main.dds"
-- The knee slide starts this far back (into the goal) and this far to one side, and
-- comes out of the goal mouth to where the player stands
local SLIDE_BACK = 6
local SLIDE_SIDE = 9
-- Wobble strength (degrees) per rarity: a Common rocks, a GOAT nearly falls over
local WOBBLE = { 9, 12, 15, 18, 22, 26, 30, 35 }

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

-- The face on the real model. Decals don't follow their part's LocalTransparencyModifier,
-- so it has to be hidden as well, or it floats over the (smaller) hatching silhouette.
local function setFace(model, visible)
	for _, d in model:GetDescendants() do
		if d:IsA("Decal") then
			d.LocalTransparencyModifier = if visible then 0 else 1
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
	-- The face and shirt number: hidden while it's a silhouette, back with the colours
	local marks = {}
	for _, d in copy:GetDescendants() do
		if d:IsA("BillboardGui") or d:IsA("Highlight") or d:IsA("Script") or d:IsA("LocalScript") then
			d:Destroy()
		elseif d:IsA("Decal") then
			table.insert(marks, { inst = d, prop = "Transparency", on = d.Transparency, off = 1 })
		elseif d:IsA("SurfaceGui") then
			table.insert(marks, { inst = d, prop = "Enabled", on = d.Enabled, off = false })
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
	local rootCf = torso.CFrame
	return {
		model = copy,
		parts = parts,
		marks = marks,
		S = S,
		rootCf = rootCf,
		ground = rootCf.Position.Y - 3.03 * S,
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

-- A colour makes it a plain silhouette (no face); no colour puts the real look back
local function paint(c, color: Color3?, material)
	for _, info in c.parts do
		info.part.Color = color or info.color
		info.part.Material = material or info.material
	end
	for _, m in c.marks do
		m.inst[m.prop] = if color then m.off else m.on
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
		entrance = Config.EntranceLength(e),
		golden = model:GetAttribute("Golden") == true,
		seed = math.random() * 100,
	}
	setBody(model, false)
	setFace(model, false)
	setBall(model, false)
	setTags(model, false)
end

-- Around the silhouette: dark smoke curling off it, embers rising, a pool of light on the
-- grass and a glow from inside, all taking the colour of the tier the odds have reached
local function makeAura(c)
	local torso = c.model:FindFirstChild("Torso") or c.parts[1].part
	local S = c.S
	local disc = Instance.new("Part")
	disc.Name = "AuraPool"
	disc.Shape = Enum.PartType.Cylinder
	disc.Anchored = true
	disc.CanCollide = false
	disc.CanQuery = false
	disc.CanTouch = false
	disc.CastShadow = false
	disc.Material = Enum.Material.Neon
	disc.Color = Color3.new(1, 1, 1)
	disc.Transparency = 0.75
	disc.Size = Vector3.new(0.1, 4 * S, 4 * S)
	-- Not in the copy: the silhouette Highlight would paint it black
	disc.Parent = fxFolder
	local light = Instance.new("PointLight")
	light.Range = 9 * S
	light.Brightness = 0.5
	light.Color = Color3.new(1, 1, 1)
	light.Parent = torso
	local smoke = Instance.new("ParticleEmitter")
	smoke.Texture = SMOKE
	smoke.Color = ColorSequence.new(Color3.new(0, 0, 0))
	smoke.LightEmission = 0
	smoke.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.2, 0.45),
		NumberSequenceKeypoint.new(1, 1),
	})
	smoke.Size = NumberSequence.new(1.1 * S, 2.6 * S)
	smoke.Lifetime = NumberRange.new(0.9, 1.5)
	smoke.Speed = NumberRange.new(1.2 * S, 2.4 * S)
	smoke.SpreadAngle = Vector2.new(35, 35)
	smoke.Acceleration = Vector3.new(0, 2 * S, 0)
	smoke.Rotation = NumberRange.new(0, 360)
	smoke.RotSpeed = NumberRange.new(-40, 40)
	smoke.Rate = 10
	smoke.Parent = torso
	local embers = Instance.new("ParticleEmitter")
	embers.Texture = EMBERS
	embers.Color = ColorSequence.new(Color3.new(1, 1, 1))
	embers.LightEmission = 1
	embers.Size = NumberSequence.new(0.35 * S, 0)
	embers.Lifetime = NumberRange.new(0.8, 1.4)
	embers.Speed = NumberRange.new(2 * S, 4 * S)
	embers.SpreadAngle = Vector2.new(60, 60)
	embers.Acceleration = Vector3.new(0, 4 * S, 0)
	embers.Rate = 4
	embers.Parent = torso
	return { disc = disc, light = light, smoke = smoke, embers = embers }
end

local function tintAura(au, color: Color3)
	au.disc.Color = color
	au.light.Color = color
	au.embers.Color = ColorSequence.new(color, Color3.new(1, 1, 1))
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
	a.aura = makeAura(c)
	tintAura(a.aura, a.highlight.OutlineColor)
	return true
end

-- One hatch frame: grow toward full size and wobble in bursts.
local function stepHatch(a, now: number)
	local c = a.copy
	local span = math.max(0.3, a.revealAt - a.entrance - a.startAt)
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
	poseCopy(c, k, c.rootCf, tilt, { raise = if inBurst then 0.15 * x else 0 })
	-- The aura builds toward the crack and throbs with each burst
	local au = a.aura
	if au then
		local throb = 1 + 0.12 * math.sin(t * 9) * strength
		local d = (3 + 4 * k) * c.S * throb
		au.disc.Size = Vector3.new(0.1, d, d)
		au.disc.CFrame = CFrame.new(c.rootCf.Position.X, c.ground + 0.08, c.rootCf.Position.Z)
			* CFrame.Angles(0, 0, math.pi / 2)
		au.disc.Transparency = 0.78 - 0.33 * x - (if inBurst then 0.12 else 0)
		au.light.Brightness = 0.4 + 2.6 * x + (if inBurst then 0.8 else 0)
		au.smoke.Rate = 10 + 22 * x
		au.embers.Rate = 4 + 30 * x
	end
end

-- Their aura light, which would still shine on the pitch while they're hidden
local function setGlow(model, on: boolean)
	for _, d in model:GetDescendants() do
		if d:IsA("PointLight") then
			d.Enabled = on
		end
	end
end

-- For a GOAT's entrance (GoatEntrance.luau). Where: the silhouette's spot on the grass.
function Mystery.Where(model): Vector3?
	local a = active[model]
	local c = a and a.copy
	return if c then Vector3.new(c.rootCf.Position.X, c.ground, c.rootCf.Position.Z) else nil
end

-- Take the silhouette away and keep the real player hidden until Show (or RevealAt)
function Mystery.Take(model)
	local a = active[model]
	if not a or a.taken then
		return
	end
	a.taken = true
	setGlow(model, false)
	if a.copy then
		a.copy.model.Parent = nil
	end
	if a.aura then
		a.aura.disc:Destroy()
		a.aura = nil
	end
end

-- Straight to the real player, with no hatch or knee slide
function Mystery.Show(model)
	local a = active[model]
	if not a then
		return
	end
	active[model] = nil
	if a.copy then
		a.copy.model:Destroy()
	end
	if a.aura then
		a.aura.disc:Destroy()
	end
	a.highlight:Destroy()
	setBall(model, true)
	setBody(model, true)
	setFace(model, true)
	setTags(model, true)
	setGlow(model, true)
	if Mystery.OnReveal then
		task.spawn(Mystery.OnReveal, model)
	end
end

-- Crack open now: white flash on the silhouette, then the knee slide begins.
function Mystery.Reveal(model)
	local a = active[model]
	if not a then
		return
	end
	if a.taken then
		Mystery.Show(model)
		return
	end
	-- A GOAT has moved out in front of the goal by now: slide in to where they really are
	if a.copy and a.entrance > 0 and model.PrimaryPart then
		a.copy.rootCf = a.copy.rootCf.Rotation + model.PrimaryPart.Position
	end
	active[model] = nil
	setBall(model, true)
	if a.fallback or not ensureCopy(model, a) then
		setBody(model, true)
		setFace(model, true)
		setTags(model, true)
		a.highlight:Destroy()
		return
	end
	local c = a.copy
	local h = a.highlight
	local au = a.aura
	if au then
		-- The embers burst, the smoke stops and the pool flashes out across the grass
		au.smoke.Enabled = false
		au.embers:Emit(40)
		au.embers.Rate = 0
		au.light.Brightness = 6
		TweenService:Create(au.light, TweenInfo.new(0.5), { Brightness = 0 }):Play()
		local d = au.disc.Size.Y
		local pool = TweenService:Create(au.disc, TweenInfo.new(0.45, Enum.EasingStyle.Quad), {
			Size = Vector3.new(0.1, d * 2.2, d * 2.2),
			Transparency = 1,
		})
		pool:Play()
		pool.Completed:Connect(function()
			au.disc:Destroy()
		end)
	end
	h.FillColor = Color3.new(1, 1, 1)
	h.FillTransparency = 0
	paint(c, Color3.new(1, 1, 1), Enum.Material.Neon)
	poseCopy(c, 1.08, c.rootCf, CFrame.new(), { raise = 1 })
	-- Cracks open: a ring of light rolls out across the grass
	local ring = Instance.new("Part")
	ring.Shape = Enum.PartType.Cylinder
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanQuery = false
	ring.CanTouch = false
	ring.CastShadow = false
	ring.Material = Enum.Material.Neon
	ring.Color = Color3.new(1, 1, 1)
	ring.Size = Vector3.new(0.2, 2, 2)
	ring.CFrame = CFrame.new(c.rootCf.Position.X, c.ground + 0.15, c.rootCf.Position.Z)
		* CFrame.Angles(0, 0, math.pi / 2)
	ring.Parent = fxFolder
	local grow = TweenService:Create(ring, TweenInfo.new(0.6, Enum.EasingStyle.Quad), {
		Size = Vector3.new(0.2, 26 * c.S / 1.5, 26 * c.S / 1.5),
		Transparency = 1,
	})
	grow:Play()
	grow.Completed:Connect(function()
		ring:Destroy()
	end)
	local slideTime = Config.RevealSlide
	sliding[model] = {
		copy = c,
		highlight = h,
		t0 = GoalFx.Clock() + 0.12,
		dur = slideTime - 0.12,
		side = if math.random() < 0.5 then 1 else -1,
		nextSpray = 0,
	}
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

-- Turf kicked up by the knees
local function spray(pos: Vector3, S: number)
	for _ = 1, 2 do
		local p = Instance.new("Part")
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Material = Enum.Material.Grass
		p.Color = Color3.fromRGB(70 + math.random(0, 30), 140 + math.random(0, 40), 60)
		local sz = (0.25 + math.random() * 0.35) * S
		p.Size = Vector3.new(sz, sz, sz)
		p.CFrame = CFrame.new(pos)
		p.Parent = fxFolder
		local fly = Vector3.new((math.random() - 0.5) * 5, 2 + math.random() * 3, (math.random() - 0.5) * 5) * S
		local tw = TweenService:Create(p, TweenInfo.new(0.5, Enum.EasingStyle.Quad), {
			CFrame = CFrame.new(pos + fly) * CFrame.Angles(math.random() * 6, math.random() * 6, 0),
			Transparency = 1,
		})
		tw:Play()
		tw.Completed:Connect(function()
			p:Destroy()
		end)
	end
end

-- After the crack: slide on the knees out of the goal mouth to the ball, then pop up
-- and turn to face home.
local function stepSlide(s): boolean
	local c = s.copy
	local t = GoalFx.Clock() - s.t0
	if t < 0 then
		return false
	end
	local x = math.clamp(t / math.max(0.2, s.dur), 0, 1)
	local face = c.rootCf.LookVector * Vector3.new(1, 0, 1)
	face = if face.Magnitude > 0.01 then face.Unit else Vector3.new(0, 0, -1)
	local side = face:Cross(Vector3.yAxis) * s.side
	local from = c.rootCf.Position - face * SLIDE_BACK * c.S / 1.5 + side * SLIDE_SIDE * c.S / 1.5
	local travel = Vector3.new(c.rootCf.Position.X - from.X, 0, c.rootCf.Position.Z - from.Z).Unit
	local slideEnd = 0.75 -- share of the time spent sliding; the rest is standing up
	local along = easeOut(math.clamp(x / slideEnd, 0, 1))
	local pos = from:Lerp(c.rootCf.Position, along)
	-- Faces where it's sliding, then swings round to face home while standing up
	local turn = math.clamp((x - slideEnd * 0.8) / (1 - slideEnd * 0.8), 0, 1)
	local look = travel:Lerp(face, turn * turn * (3 - 2 * turn))
	look = if look.Magnitude > 0.01 then look.Unit else face
	local at = CFrame.lookAt(pos, pos + look)
	local kneel = if x < slideEnd then math.clamp(x / 0.12, 0, 1) else 1 - (x - slideEnd) / (1 - slideEnd)
	if x < slideEnd and os.clock() >= s.nextSpray then
		s.nextSpray = os.clock() + 0.04
		spray(Vector3.new(pos.X, c.ground + 0.4, pos.Z), c.S)
	end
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
		setFace(model, true)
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
		if a.aura then
			tintAura(a.aura, color)
		end
	end
end

function Mystery.IsHidden(model): boolean
	return active[model] ~= nil
end

-- Is a hidden silhouette standing within radius studs (flat distance) of pos?
function Mystery.HiddenNear(pos: Vector3, radius: number): boolean
	for model, a in active do
		-- (the copy stays put when a GOAT's real rig moves out to its stage)
		local at = if a.copy
			then a.copy.rootCf.Position
			elseif model.PrimaryPart then model.PrimaryPart.Position
			else nil
		if at then
			local d = Vector3.new(at.X - pos.X, 0, at.Z - pos.Z)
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
				if a.aura then
					a.aura.disc:Destroy()
				end
				a.highlight:Destroy()
			elseif now >= a.revealAt + (if a.taken then 3 else 0) then -- (an entrance calls Show itself)
				Mystery.Reveal(model)
			else
				-- Parts and tags can replicate after the model does
				setTags(model, false)
				if a.fallback then
					continue
				end
				setBody(model, false)
				setFace(model, false)
				if a.taken then
					setBall(model, false)
				elseif ensureCopy(model, a) then
					stepHatch(a, now)
				else
					-- No copy (yet): after a few tries, use the real model as a plain
					-- black silhouette so the player never just vanishes
					a.tries = (a.tries or 0) + 1
					if a.tries > 5 then
						a.fallback = true
						setBody(model, true)
						setFace(model, false)
						a.highlight.Adornee = model
						a.highlight.Parent = model
					end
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
