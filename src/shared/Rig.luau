-- Builds and poses the blocky footballer characters.
-- Rigs are anchored parts moved with BulkMoveTo, so they need no physics.

local CollectionService = game:GetService("CollectionService")

local Config = require(script.Parent.Config)
local Roster = require(script.Parent.Roster)
local Badge = require(script.Parent.Badge)

local Rig = {}

local GOLD = Color3.fromRGB(255, 200, 50)
Rig.RAINBOW = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 80, 80)),
	ColorSequenceKeypoint.new(0.25, Color3.fromRGB(255, 220, 60)),
	ColorSequenceKeypoint.new(0.5, Color3.fromRGB(80, 255, 120)),
	ColorSequenceKeypoint.new(0.75, Color3.fromRGB(80, 160, 255)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(220, 80, 255)),
})

-- frame: which pivot the part follows. offset: CFrame inside that frame (base units).
local function addPart(rig, name, size: Vector3, color: Color3, frame: string, offset: CFrame, shape: string?)
	local S = rig.S
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size * S
	p.Color = color
	p.Material = if rig.golden and color == GOLD then Enum.Material.Foil else Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if shape == "sphere" then
		local m = Instance.new("SpecialMesh")
		m.MeshType = Enum.MeshType.Sphere
		m.Parent = p
	end
	local scaled = offset.Rotation + offset.Position * S
	-- Pivot name and offset let clients re-pose the rig without the server's tables
	p:SetAttribute("F", frame)
	p:SetAttribute("O", scaled)
	p.Parent = rig.model
	table.insert(rig.parts, { part = p, frame = frame, offset = scaled })
	return p
end

local function textLabel(parent, text, color, size, pos)
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = size
	t.Position = pos
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.Text = text
	t.TextColor3 = color
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 2
	stroke.Color = Color3.new(0, 0, 0)
	stroke.Parent = t
	t.Parent = parent
	return t
end

local function buildTag(rig, id, golden)
	local e = rig.entry
	local rarity = Config.Rarities[e.rarity]
	local league = Roster.LeagueById[e.league]
	local bb = Instance.new("BillboardGui")
	bb.Name = "Tag"
	bb.Size = UDim2.fromOffset(240, 118)
	bb.StudsOffsetWorldSpace = Vector3.new(0, 3.3 * rig.S, 0)
	bb.MaxDistance = 140
	bb.LightInfluence = 0
	bb.Parent = rig.torso

	-- Top row: league badge + OVR card
	local row = Instance.new("Frame")
	row.BackgroundTransparency = 1
	row.Size = UDim2.new(1, 0, 0, 30)
	row.Parent = bb
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.Padding = UDim.new(0, 4)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = row

	local badge = Instance.new("Frame")
	badge.Size = UDim2.fromOffset(30, 28)
	badge.BackgroundColor3 = league.color
	badge.Parent = row
	Instance.new("UICorner", badge).CornerRadius = UDim.new(0, 8)
	local bs = Instance.new("UIStroke")
	bs.Thickness = 2
	bs.Parent = badge
	local icon =
		textLabel(badge, league.icon, Color3.new(1, 1, 1), UDim2.fromScale(0.86, 0.86), UDim2.fromScale(0.07, 0.07))
	icon:FindFirstChildOfClass("UIStroke"):Destroy()

	local crest = Badge.Club(Roster.Clubs[e.club], UDim2.fromOffset(26, 30), row)
	crest.LayoutOrder = 1
	badge.LayoutOrder = 0

	local ovrCard = Instance.new("Frame")
	ovrCard.Size = UDim2.fromOffset(46, 28)
	ovrCard.BackgroundColor3 = rarity.color
	ovrCard.LayoutOrder = 2
	ovrCard.Parent = row
	Instance.new("UICorner", ovrCard).CornerRadius = UDim.new(0, 8)
	local ovrStroke = Instance.new("UIStroke")
	ovrStroke.Thickness = 2
	ovrStroke.Parent = ovrCard
	local ovrText = textLabel(
		ovrCard,
		tostring(Roster.Ovr(id, golden)),
		Color3.new(1, 1, 1),
		UDim2.fromScale(0.9, 0.86),
		UDim2.fromScale(0.05, 0.07)
	)
	ovrText.Font = Enum.Font.GothamBlack
	if rarity.name == "GOAT" or rarity.name == "Icon" then
		local g = Instance.new("UIGradient")
		g.Color = if rarity.name == "GOAT" then Rig.RAINBOW else ColorSequence.new(Color3.new(1, 1, 1), GOLD)
		g.Parent = ovrCard
		CollectionService:AddTag(g, "RainbowGradient")
	end

	local nameText = (if golden then "Golden " else "") .. e.name
	textLabel(
		bb,
		nameText,
		if golden then GOLD else Color3.new(1, 1, 1),
		UDim2.new(1, 0, 0, 26),
		UDim2.fromOffset(0, 32)
	)
	local rl = textLabel(bb, rarity.name, rarity.color, UDim2.new(1, 0, 0, 18), UDim2.fromOffset(0, 58))
	if rarity.name == "GOAT" then
		rl.TextColor3 = Color3.new(1, 1, 1)
		local g = Instance.new("UIGradient")
		g.Color = Rig.RAINBOW
		g.Parent = rl
		CollectionService:AddTag(g, "RainbowGradient")
	end
	textLabel(
		bb,
		Config.FormatRate(Roster.Income(id, golden)),
		Color3.fromRGB(120, 255, 120),
		UDim2.new(1, 0, 0, 18),
		UDim2.fromOffset(0, 77)
	)
	local odds = textLabel(
		bb,
		Config.FormatOdds(Roster.Odds(id, golden)),
		rarity.color,
		UDim2.new(1, 0, 0, 18),
		UDim2.fromOffset(0, 97)
	)
	odds.Name = "Odds"
end

-- scaleMul shrinks or grows the whole rig (mini pitch and bench players are smaller).
function Rig.Build(id: number, golden: boolean?, parent: Instance?, scaleMul: number?)
	local e = Roster.ById[id]
	local rarity = Config.Rarities[e.rarity]
	local rig = {
		model = Instance.new("Model"),
		parts = {},
		S = rarity.scale * (scaleMul or 1),
		golden = golden,
		entry = e,
	}
	rig.model.Name = e.name
	rig.model:SetAttribute("FootballerId", id)
	rig.model:SetAttribute("Golden", golden == true)
	rig.model:SetAttribute("S", rig.S)

	local shirt = if golden then GOLD else e.kitPrimary
	local shorts = if golden then GOLD else e.kitSecondary
	local skin = e.skin
	local hairC = e.hairColor

	local torso = addPart(rig, "Torso", Vector3.new(2, 2, 1), shirt, "root", CFrame.new())
	rig.torso = torso
	addPart(rig, "Shorts", Vector3.new(2.04, 0.8, 1.04), shorts, "root", CFrame.new(0, -1.2, 0))
	local head = addPart(rig, "Head", Vector3.new(1.3, 1.3, 1.3), skin, "head", CFrame.new())
	local face = Instance.new("Decal")
	face.Texture = "rbxasset://textures/face.png"
	face.Face = Enum.NormalId.Front
	face.Parent = head

	addPart(rig, "LeftArm", Vector3.new(1, 2, 1), skin, "armL", CFrame.new())
	addPart(rig, "RightArm", Vector3.new(1, 2, 1), skin, "armR", CFrame.new())
	addPart(rig, "LeftSleeve", Vector3.new(1.06, 0.75, 1.06), shirt, "armL", CFrame.new(0, 0.65, 0))
	addPart(rig, "RightSleeve", Vector3.new(1.06, 0.75, 1.06), shirt, "armR", CFrame.new(0, 0.65, 0))
	addPart(rig, "LeftLeg", Vector3.new(1, 2, 1), shirt, "legL", CFrame.new())
	addPart(rig, "RightLeg", Vector3.new(1, 2, 1), shirt, "legR", CFrame.new())
	addPart(
		rig,
		"LeftBoot",
		Vector3.new(1.04, 0.45, 1.25),
		Color3.fromRGB(25, 25, 25),
		"legL",
		CFrame.new(0, -0.8, -0.12)
	)
	addPart(
		rig,
		"RightBoot",
		Vector3.new(1.04, 0.45, 1.25),
		Color3.fromRGB(25, 25, 25),
		"legR",
		CFrame.new(0, -0.8, -0.12)
	)

	-- Hair
	local h = e.hair
	if h == "short" then
		addPart(rig, "Hair", Vector3.new(1.38, 0.35, 1.38), hairC, "head", CFrame.new(0, 0.72, 0.02))
		addPart(rig, "HairBack", Vector3.new(1.38, 0.7, 0.3), hairC, "head", CFrame.new(0, 0.35, 0.58))
	elseif h == "buzz" then
		addPart(rig, "Hair", Vector3.new(1.34, 0.14, 1.34), hairC, "head", CFrame.new(0, 0.68, 0))
	elseif h == "long" then
		addPart(rig, "Hair", Vector3.new(1.4, 0.35, 1.4), hairC, "head", CFrame.new(0, 0.72, 0.02))
		addPart(rig, "HairBack", Vector3.new(1.42, 1.6, 0.35), hairC, "head", CFrame.new(0, 0.05, 0.6))
	elseif h == "curly" then
		addPart(rig, "Hair", Vector3.new(1.55, 0.7, 1.55), hairC, "head", CFrame.new(0, 0.75, 0.05), "sphere")
	elseif h == "afro" then
		addPart(rig, "Hair", Vector3.new(2, 1.3, 1.9), hairC, "head", CFrame.new(0, 0.75, 0.1), "sphere")
	elseif h == "mohawk" then
		addPart(rig, "Hair", Vector3.new(0.4, 0.6, 1.4), hairC, "head", CFrame.new(0, 0.9, 0.05))
		addPart(rig, "HairSides", Vector3.new(1.34, 0.12, 1.34), hairC, "head", CFrame.new(0, 0.68, 0))
	end
	if e.beard then
		addPart(rig, "Beard", Vector3.new(1.36, 0.5, 0.25), hairC, "head", CFrame.new(0, -0.42, -0.6))
	end
	if e.rarity >= Config.RarityIndex.Icon then
		-- Floating halo for Icons and GOATs
		local halo = addPart(
			rig,
			"Halo",
			Vector3.new(0.2, 1.6, 1.6),
			Color3.fromRGB(255, 230, 120),
			"head",
			CFrame.new(0, 1.15, 0) * CFrame.Angles(0, 0, math.pi / 2)
		)
		halo.Shape = Enum.PartType.Cylinder
		halo.Material = Enum.Material.Metal
	end

	-- Shirt number on the back
	local sg = Instance.new("SurfaceGui")
	sg.Face = Enum.NormalId.Back
	sg.CanvasSize = Vector2.new(100, 100)
	sg.Parent = torso
	local numColor = if (shirt.R + shirt.G + shirt.B) > 2 then Color3.new(0.1, 0.1, 0.1) else Color3.new(1, 1, 1)
	local num = textLabel(sg, tostring(e.number), numColor, UDim2.fromScale(0.8, 0.8), UDim2.fromScale(0.1, 0.1))
	num.Font = Enum.Font.GothamBlack
	num:FindFirstChildOfClass("UIStroke"):Destroy()

	buildTag(rig, id, golden)

	-- Sparkle aura for Legendary and up
	if e.rarity >= 5 or golden then
		local pe = Instance.new("ParticleEmitter")
		pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		pe.Color = if e.rarity == #Config.Rarities
			then Rig.RAINBOW
			else ColorSequence.new(if golden then GOLD else rarity.color)
		pe.LightEmission = 1
		pe.Rate = if e.rarity >= 7 then 25 elseif e.rarity >= 6 then 14 else 7
		pe.Lifetime = NumberRange.new(0.8, 1.4)
		pe.Speed = NumberRange.new(1, 3)
		pe.SpreadAngle = Vector2.new(180, 180)
		pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 0) })
		pe.Parent = torso
	end
	if e.rarity >= 6 then
		local light = Instance.new("PointLight")
		light.Color = rarity.color
		light.Range = 14
		light.Brightness = 0.7 -- (any more and it washes the kit out)
		light.Parent = torso
	end

	-- The ball they dribble home
	local ball = Instance.new("Part")
	ball.Name = "Ball"
	ball.Shape = Enum.PartType.Ball
	ball.Size = Vector3.new(1.8, 1.8, 1.8)
	ball.Color = Color3.new(1, 1, 1)
	ball.Material = Enum.Material.SmoothPlastic
	ball.Anchored = true
	ball.CanCollide = false
	ball.CanTouch = false
	ball.Parent = rig.model
	rig.ball = ball

	rig.model.PrimaryPart = torso
	rig.model.Parent = parent or workspace
	return rig
end

local EMPTY = {}

-- Pivot frames for a pose. Shared with the client, which animates mini-pitch players itself.
function Rig.Frames(root: CFrame, S: number, pose)
	pose = pose or EMPTY
	local leg = pose.leg or 0
	local arm = pose.arm or 0
	local raise = pose.raise or 0
	local side = pose.side or 0
	local r = root * CFrame.new(0, (pose.bob or 0) * S, 0) * CFrame.Angles(-(pose.lean or 0), 0, 0)
	local armAngle = -raise * math.pi * 0.95
	local sideAngle = side * 1.45
	return {
		root = r,
		head = r * CFrame.new(0, 1.65 * S, 0) * CFrame.Angles(pose.nod or 0, pose.turn or 0, 0),
		armL = r
			* CFrame.new(-1.5 * S, 0.9 * S, 0)
			* CFrame.Angles(arm + armAngle + (pose.armL or 0), 0, -sideAngle - raise * 0.25)
			* CFrame.new(0, -0.9 * S, 0),
		armR = r
			* CFrame.new(1.5 * S, 0.9 * S, 0)
			* CFrame.Angles(-arm + armAngle + (pose.armR or 0), 0, sideAngle + raise * 0.25)
			* CFrame.new(0, -0.9 * S, 0),
		legL = r
			* CFrame.new(-0.5 * S, -1 * S, 0)
			* CFrame.Angles(-leg + (pose.legL or 0), 0, 0)
			* CFrame.new(0, -1 * S, 0),
		legR = r
			* CFrame.new(0.5 * S, -1 * S, 0)
			* CFrame.Angles(leg + (pose.legR or 0), 0, 0)
			* CFrame.new(0, -1 * S, 0),
	}
end

-- pose fields (all optional): leg, arm (swing, radians), raise (0..1 arms up),
-- side (0..1 arms out sideways), bob (base units), lean (radians forward),
-- legL/legR/armL/armR (extra per-limb swing), nod/turn (head)
function Rig.Pose(rig, root: CFrame, pose, outParts, outCFrames)
	local frames = Rig.Frames(root, rig.S, pose)
	for _, info in rig.parts do
		table.insert(outParts, info.part)
		table.insert(outCFrames, frames[info.frame] * info.offset)
	end
end

function Rig.PoseNow(rig, root: CFrame, pose)
	local parts, cfs = {}, {}
	Rig.Pose(rig, root, pose, parts, cfs)
	workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
end

-- Height of the root (torso center) above the ground the feet stand on.
function Rig.RootHeight(rig): number
	return 3.03 * rig.S
end

return Rig
