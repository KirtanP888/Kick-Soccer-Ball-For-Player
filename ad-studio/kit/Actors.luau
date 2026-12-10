-- Characters on screen. Two kinds share one interface:
--   avatar: a real R15 Roblox avatar (cloned from ReplicatedStorage.AdActors), animated with
--           Roblox's own emote animations plus a few hand-made joint moves (kick, sad, charge)
--   rig:    one of the game's blocky footballers (src/shared/Rig.luau), posed in code
--
-- Moves any actor understands (actor:play(name)):
--   idle, walk, run, wave, point, laugh, laughPoint, cheer, celebrate, dance, sad, charge,
--   offer (both hands held out, for handing over a ball),
--   sit, kneel (footballers also kneelPoint: one knee down, pointing up),
--   jumpSpin (jump, full spin, land arms-out), siu (the landing pose)
-- One-off overlays on top of any move: actor:kick(power)
local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Rig = require(ReplicatedStorage.Shared.Rig)
local Roster = require(ReplicatedStorage.Shared.Roster)
local Outfits = require(script.Parent.Outfits)
local Util = require(script.Parent.Util)

local Actors = {}

-- Roblox's default R15 emote and movement animations
local EMOTES = {
	idle = 507766388,
	walk = 507777826,
	run = 507767714,
	jump = 507765000,
	wave = 507770239,
	point = 507770453,
	cheer = 507770677,
	laugh = 507770818,
	dance = 507771019,
	dance2 = 507776043,
	dance3 = 507777268,
	sit = 2506281703,
}
Actors.EMOTES = EMOTES
-- What an avatar plays for each move (moves without an entry are done with joints only)
local AVATAR_ANIM = {
	idle = "idle",
	walk = "walk",
	run = "run",
	wave = "wave",
	point = "point",
	laugh = "laugh",
	laughPoint = "point",
	cheer = "cheer",
	celebrate = "cheer",
	dance = "dance",
	dance2 = "dance2",
	dance3 = "dance3",
	sad = "idle",
	charge = "idle",
	offer = "idle",
	jumpSpin = "cheer",
	siu = "cheer",
	sit = "sit",
	kneel = "idle",
}

local animations = {}
local function animation(name: string): Animation?
	local id = EMOTES[name]
	if not id then
		return nil
	end
	if not animations[name] then
		local a = Instance.new("Animation")
		a.AnimationId = "rbxassetid://" .. id
		animations[name] = a
	end
	return animations[name]
end

function Actors.preload()
	local list = {}
	for name in EMOTES do
		table.insert(list, animation(name))
	end
	pcall(function()
		ContentProvider:PreloadAsync(list)
	end)
end

------------------------------------------------------------------------
-- Poses for footballer rigs (see Rig.Pose for the fields)
------------------------------------------------------------------------

local RIG_POSES = {}
function RIG_POSES.idle(t)
	local s = math.sin(t * 2.2)
	return { bob = 0.04 * s, arm = 0.05 * s, side = 0.08 }
end
function RIG_POSES.walk(t)
	local s = math.sin(t * 7)
	return { leg = 0.5 * s, arm = 0.45 * s, bob = 0.06 * math.abs(s) }
end
function RIG_POSES.run(t)
	local s = math.sin(t * 13)
	return { leg = 0.95 * s, arm = 0.85 * s, bob = 0.15 * math.abs(s), lean = 0.2 }
end
function RIG_POSES.cheer(t)
	return { raise = 1, side = 0.1, bob = 0.3 * math.abs(math.sin(t * 7)), nod = 0.3 }
end
RIG_POSES.celebrate = RIG_POSES.cheer
function RIG_POSES.laugh(t)
	local s = math.sin(t * 22)
	return { lean = -0.18, nod = 0.35 + 0.12 * s, side = 0.15, armL = 0.55, armR = 0.55, bob = 0.05 * s }
end
function RIG_POSES.point(t)
	local s = math.sin(t * 3)
	return { armR = 1.5, armL = 0.1, nod = 0.05, bob = 0.02 * s, turn = -0.1 }
end
function RIG_POSES.laughPoint(t)
	local s = math.sin(t * 22)
	return { lean = -0.14, nod = 0.3 + 0.12 * s, armR = 1.45 + 0.08 * s, armL = 0.6, side = 0.08, bob = 0.05 * s }
end
function RIG_POSES.sad(t)
	return { lean = 0.2, nod = -0.55, bob = -0.06 + 0.02 * math.sin(t * 1.5), side = -0.02 }
end
function RIG_POSES.wave(t)
	return { armR = 2.7, side = 0.05 + 0.25 * (0.5 + 0.5 * math.sin(t * 11)), nod = 0.1 }
end
function RIG_POSES.dance(t)
	local s = math.sin(t * 8)
	return { bob = 0.15 * math.abs(s), armL = 1.2 + 0.8 * s, armR = 1.2 - 0.8 * s, turn = 0.3 * s }
end
RIG_POSES.dance2 = RIG_POSES.dance
RIG_POSES.dance3 = RIG_POSES.dance
function RIG_POSES.siu()
	return { side = 0.85, lean = -0.18, nod = 0.3, armL = -0.45, armR = -0.45 }
end
function RIG_POSES.charge(t)
	return { side = 0.55, lean = 0.08, nod = -0.05, bob = 0.03 * math.sin(t * 40) }
end
function RIG_POSES.offer(t)
	return { armL = 1.25, armR = 1.25, bob = 0.02 * math.sin(t * 2) }
end
-- Down on one knee, and the same while pointing up at something
function RIG_POSES.kneel(t)
	local k = Util.ease("inOut", t / 0.5)
	return { bob = -1.05 * k, legL = 1.25 * k, legR = -1.2 * k, lean = 0.12 * k, nod = -0.3 * k, armL = 0.5 * k }
end
function RIG_POSES.kneelPoint(t)
	local k = Util.ease("inOut", t / 0.4)
	return { bob = -1.05, legL = 1.25, legR = -1.2, lean = 0.12 - 0.15 * k, nod = -0.3 + 0.75 * k, armL = 0.5, armR = 2.45 * k }
end
-- Sliding on both knees, arms out
function RIG_POSES.kneeSlide(t)
	return { bob = -1.15, legL = -1.35, legR = -1.35, lean = -0.22, nod = 0.35, side = 1.05 + 0.08 * math.sin(t * 9), armL = 0.35, armR = 0.35 }
end
-- Arms crossed-ish, chin up: showing off
function RIG_POSES.flex(t)
	return { armL = 0.9, armR = 0.9, side = 0.75, nod = 0.25, lean = -0.1, bob = 0.04 * math.sin(t * 3) }
end
function RIG_POSES.jumpSpin()
	return { raise = 0.7, legL = 0.5, legR = -0.3 }
end

local JUMP_TIME = 0.8

-- Hip angle of a kick at progress a (0..1). Positive swings the leg forward.
local function kickLeg(a: number, power: number): number
	local back = -0.75 * power
	local through = 1.35 * power
	if a < 0.35 then
		return back * Util.ease("out", a / 0.35)
	elseif a < 0.55 then
		return Util.lerp(back, through, (a - 0.35) / 0.2)
	end
	return Util.lerp(through, 0, Util.ease("inOut", (a - 0.55) / 0.45))
end
local function kickKnee(a: number): number
	if a < 0.35 then
		return -1.1 * Util.ease("out", a / 0.35)
	elseif a < 0.5 then
		return Util.lerp(-1.1, 0, (a - 0.35) / 0.15)
	end
	return 0
end
-- Seconds from the start of a kick to the moment the foot meets the ball
Actors.KICK_TIME = 0.55
Actors.CONTACT = 0.55 * 0.45

------------------------------------------------------------------------
-- Building
------------------------------------------------------------------------

local Actor = {}
Actor.__index = Actor

-- Same maths as Rig's own (local) addPart: size and offset are in base units
local function addRigPart(rig, name, size: Vector3, color: Color3, frame: string, offset: CFrame)
	local S = rig.S
	local p = Util.part({
		Name = name,
		Size = size * S,
		Color = color,
		Parent = rig.model,
	})
	local scaled = offset.Rotation + offset.Position * S
	table.insert(rig.parts, { part = p, frame = frame, offset = scaled })
	return p
end

function Actor:buildRig(o)
	local entry = Roster.ByName[o.base] or Roster.List[1]
	local scale = (o.scale or 1.1) * (self.spec.scale or 1)
	local rarityScale = Config.Rarities[entry.rarity].scale
	local rig = Rig.Build(entry.id, false, nil, scale / rarityScale)
	local model = rig.model
	model.Name = self.name

	-- No name tag, sparkles, lights, halo or ball: the ad adds its own effects
	for _, d in model:GetDescendants() do
		if d:IsA("BillboardGui") or d:IsA("ParticleEmitter") or d:IsA("Light") then
			d:Destroy()
		end
	end
	if rig.ball then
		rig.ball:Destroy()
		rig.ball = nil
	end
	for i = #rig.parts, 1, -1 do
		local part = rig.parts[i].part
		if part.Name == "Halo" then
			part:Destroy()
			table.remove(rig.parts, i)
		end
	end

	-- Recolour the kit
	local shirt = o.shirt
	local paint = {
		Torso = shirt,
		LeftSleeve = o.sleeves or shirt,
		RightSleeve = o.sleeves or shirt,
		Shorts = o.shorts,
		LeftLeg = o.socks or shirt,
		RightLeg = o.socks or shirt,
		LeftBoot = o.boots,
		RightBoot = o.boots,
		Head = o.skin,
		LeftArm = o.skin,
		RightArm = o.skin,
	}
	for _, info in rig.parts do
		local part = info.part
		local c = paint[part.Name]
		if c then
			part.Color = c
		elseif o.hair and (string.find(part.Name, "^Hair") or part.Name == "Beard") then
			part.Color = o.hair
		end
		part.Material = Enum.Material.SmoothPlastic
		part.CastShadow = true
	end
	if o.stripes then
		for _, x in { -0.62, 0, 0.62 } do
			addRigPart(rig, "Stripe", Vector3.new(0.3, 2.01, 0.04), o.stripes, "root", CFrame.new(x, 0, -0.5))
		end
		for _, x in { -0.62, 0.62 } do
			addRigPart(rig, "Stripe", Vector3.new(0.3, 2.01, 0.04), o.stripes, "root", CFrame.new(x, 0, 0.5))
		end
	end
	if o.trim then
		addRigPart(rig, "Collar", Vector3.new(1.3, 0.22, 1.04), o.trim, "root", CFrame.new(0, 0.92, 0))
		addRigPart(rig, "TrimL", Vector3.new(1.08, 0.16, 1.08), o.trim, "armL", CFrame.new(0, 0.3, 0))
		addRigPart(rig, "TrimR", Vector3.new(1.08, 0.16, 1.08), o.trim, "armR", CFrame.new(0, 0.3, 0))
	end
	local sg = rig.torso:FindFirstChildOfClass("SurfaceGui")
	if sg then
		if o.number == false then
			sg:Destroy()
		elseif o.number then
			local label = sg:FindFirstChildOfClass("TextLabel")
			if label then
				label.Text = tostring(o.number)
				local bright = shirt and (shirt.R + shirt.G + shirt.B) > 2
				label.TextColor3 = if bright then Color3.fromRGB(25, 25, 25) else Color3.new(1, 1, 1)
			end
		end
	end

	if o.face then
		local tex = ReplicatedStorage:WaitForChild("AdActors"):GetAttribute("Face_" .. o.face)
		local decal = rig.model.Head:FindFirstChildOfClass("Decal")
		if tex and decal then
			decal.Texture = tex
		end
	end

	self.kind = "rig"
	self.rig = rig
	self.model = model
	self.scale = scale
	self.rootH = Rig.RootHeight(rig)
	self.decals = {}
	for _, d in model:GetDescendants() do
		if d:IsA("Decal") then
			table.insert(self.decals, d)
		end
	end
end

function Actor:buildAvatar(o)
	local folder = ReplicatedStorage:WaitForChild("AdActors")
	local tpl = folder:WaitForChild(self.spec.as, 10)
	assert(tpl, "no avatar called " .. tostring(self.spec.as) .. " (add it to Outfits.Avatars)")
	local model = tpl:Clone()
	model.Name = self.name
	local hum = model:FindFirstChildOfClass("Humanoid")
	-- The copy can come back with the description's whole-limb colours: drop the description
	-- (so nothing re-applies it) and paint the outfit again (socks, bare knees, shoes).
	local desc = hum and hum:FindFirstChildOfClass("HumanoidDescription")
	if desc then
		desc:Destroy()
	end
	Outfits.Paint(model, o)
	local root = model:FindFirstChild("HumanoidRootPart")
	root.Anchored = true
	if self.spec.scale and self.spec.scale ~= 1 then
		model:ScaleTo(self.spec.scale)
	end
	hum.EvaluateStateMachine = false
	hum.BreakJointsOnDeath = false
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.CanCollide = false
			d.CanTouch = false
			d.CanQuery = false
		end
	end
	self.kind = "avatar"
	self.model = model
	self.hum = hum
	self.root = root
	self.scale = (self.spec.scale or 1) * (o.height or 1)
	self.rootH = hum.HipHeight + root.Size.Y / 2
	local animator = hum:FindFirstChildOfClass("Animator")
	if not animator then
		animator = Instance.new("Animator")
		animator.Parent = hum
	end
	self.animator = animator
	self.tracks = {}
	self.decals = {}
	-- Joints: classic Motor6Ds, or the newer AnimationConstraints (then the parent-side
	-- attachment is turned). Extra rotation is applied in the parent part's frame.
	self.joints = {}
	for _, d in model:GetDescendants() do
		if d:IsA("Motor6D") then
			local c0 = d.C0
			self.joints[d.Name] = function(off)
				d.C0 = if off then CFrame.new(c0.Position) * off * c0.Rotation else c0
			end
		elseif d:IsA("AnimationConstraint") and d.Attachment0 then
			local att = d.Attachment0
			local base = att.CFrame
			self.joints[d.Name] = function(off)
				att.CFrame = if off then CFrame.new(base.Position) * off * base.Rotation else base
			end
		elseif d:IsA("Decal") then
			table.insert(self.decals, d)
		end
	end
	self.faceControls = model:FindFirstChildWhichIsA("FaceControls", true)
	self.classicFace = model:FindFirstChild("ClassicFace", true)
end

-- spec: as (outfit name), at (Vector3, set-relative ground point), face (point, actor name
-- or yaw in degrees), scale, hidden, anim (starting move), aura, silhouette
function Actors.new(ctx, name: string, spec)
	local self = setmetatable({
		ctx = ctx,
		name = name,
		spec = spec,
		lift = 0,
		spin = 0,
		mode = "idle",
		modeT = 0,
		hidden = false,
	}, Actor)
	local rigOutfit = Outfits.Rigs[spec.as]
	if rigOutfit then
		self:buildRig(rigOutfit)
	else
		self:buildAvatar(Outfits.Avatars[spec.as] or {})
	end
	self.base = CFrame.new(ctx:at(spec.at or Vector3.zero))
	-- (someone's name: Runner turns them once everybody is there)
	self:face(if type(spec.face) == "string" then 0 else spec.face or 0)
	self.model.Parent = ctx.folder
	self:play(spec.anim or "idle")
	if spec.hidden then
		self:hide()
	end
	if spec.silhouette then
		self:setSilhouette(spec.silhouette)
	end
	self:update(0)
	return self
end

------------------------------------------------------------------------
-- Interface
------------------------------------------------------------------------

function Actor:position(): Vector3
	return self.base.Position
end

-- Middle of the body (chest height)
function Actor:centerCF(): CFrame
	return self.base * CFrame.new(0, self.rootH + self.lift + 0.4 * self.scale, 0)
end

-- Where the camera aims when a shot names this actor (upper chest)
function Actor:aimPoint(): Vector3
	return self:centerCF().Position + Vector3.new(0, 0.5 * self.scale, 0)
end

-- The body part effects attach to
function Actor:corePart(): BasePart
	return if self.kind == "rig" then self.rig.torso else self.model:FindFirstChild("UpperTorso") or self.root
end

-- Turn to face a point, an actor's name, or a yaw in degrees (0 = +Z)
function Actor:face(target)
	local pos = self.base.Position
	local look
	if typeof(target) == "number" then
		local r = math.rad(target)
		look = pos + Vector3.new(math.sin(r), 0, math.cos(r))
	else
		look = self.ctx:point(target)
	end
	look = Vector3.new(look.X, pos.Y, look.Z)
	if (look - pos).Magnitude > 0.01 then
		self.base = CFrame.lookAt(pos, look)
	end
end

function Actor:place(pos: Vector3)
	self.base = self.base.Rotation + pos
end

function Actor:hide()
	self.hidden = true
	self.model.Parent = nil
end

function Actor:show()
	self.hidden = false
	self.model.Parent = self.ctx.folder
	self:update(0)
end

-- Face expressions for dynamic heads (FaceControls), 0..1 per control
local EXPRESSIONS = {
	sad = {
		LeftLipCornerDown = 1,
		RightLipCornerDown = 1,
		LeftInnerBrowRaiser = 1,
		RightInnerBrowRaiser = 1,
		LeftEyeClosed = 0.25,
		RightEyeClosed = 0.25,
	},
	laugh = { JawDrop = 0.6, LeftLipCornerPuller = 1, RightLipCornerPuller = 1, LeftEyeClosed = 0.6, RightEyeClosed = 0.6 },
	cheer = { JawDrop = 0.45, LeftLipCornerPuller = 1, RightLipCornerPuller = 1 },
	charge = { LeftBrowLowerer = 1, RightBrowLowerer = 1, LeftLipStretcher = 0.6, RightLipStretcher = 0.6 },
}
EXPRESSIONS.laughPoint = EXPRESSIONS.laugh
EXPRESSIONS.celebrate = EXPRESSIONS.cheer
EXPRESSIONS.siu = EXPRESSIONS.cheer

function Actor:setExpression(mode: string)
	local cf = self.classicFace
	if cf then
		local sad = ReplicatedStorage:WaitForChild("AdActors"):GetAttribute("Face_sad")
		cf.Texture = (mode == "sad" and sad) or "rbxasset://textures/face.png"
	end
	local fc = self.faceControls
	if not fc then
		return
	end
	local want = EXPRESSIONS[mode] or {}
	for _, prop in
		{
			"LeftLipCornerDown",
			"RightLipCornerDown",
			"LeftInnerBrowRaiser",
			"RightInnerBrowRaiser",
			"LeftEyeClosed",
			"RightEyeClosed",
			"JawDrop",
			"LeftLipCornerPuller",
			"RightLipCornerPuller",
			"LeftBrowLowerer",
			"RightBrowLowerer",
			"LeftLipStretcher",
			"RightLipStretcher",
		}
	do
		pcall(function()
			fc[prop] = want[prop] or 0
		end)
	end
end

function Actor:play(mode: string)
	self.mode = mode
	self.modeT = self.ctx.t
	if self.kind == "avatar" then
		self:setExpression(mode)
	end
	if mode == "jumpSpin" then
		self.jumpT = self.ctx.t
	end
	if self.kind == "avatar" then
		local animName = AVATAR_ANIM[mode] or "idle"
		if animName ~= self.animName then
			self.animName = animName
			for _, tr in self.tracks do
				tr:Stop(0.15)
			end
			local anim = animation(animName)
			if anim then
				local track = self.tracks[animName]
				if not track then
					track = self.animator:LoadAnimation(anim)
					track.Looped = true
					self.tracks[animName] = track
				end
				track:Play(0.15)
			end
		end
	end
end

-- Swing the right leg through. power 1 = normal kick, 1.4 = big kick, 0.4 = feeble tap
function Actor:kick(power: number?)
	self.kickT = self.ctx.t
	self.kickPower = power or 1
end

-- Walk or run to a set-relative point over `time` seconds
-- (climb: up or down to the point's height too, for stairs)
function Actor:moveTo(to: Vector3, time: number, gait: string?, after: string?, climb: boolean?)
	local from = self.base.Position
	local target = self.ctx:at(to)
	local flat = Vector3.new(target.X, from.Y, target.Z)
	target = if climb then target else flat
	self:face(flat - self.ctx.origin)
	self:play(gait or "walk")
	local t0 = self.ctx.t
	self.ctx:every(function()
		local a = math.clamp((self.ctx.t - t0) / time, 0, 1)
		-- Keep the current facing, so a "face" action during or right after the move sticks
		self.base = self.base.Rotation + from:Lerp(target, a)
		if a >= 1 then
			self:play(after or "idle")
			return true
		end
		return false
	end)
end

-- Rise (or sink) to `height` studs off the ground over `time` seconds
function Actor:liftTo(height: number, time: number)
	local from = self.lift
	local t0 = self.ctx.t
	self.ctx:every(function()
		local a = Util.ease("inOut", (self.ctx.t - t0) / time)
		self.lift = Util.lerp(from, height, a)
		return a >= 1
	end)
end

-- Outline glow: nil, a Color3 or "rainbow"
function Actor:setGlow(glow)
	self.glow = glow
	self:refreshHighlight()
end

-- Black faceless silhouette; "light" = a shape of bright light instead
function Actor:setSilhouette(on)
	self.silhouette = on
	for _, d in self.decals do
		d.Transparency = if on then 1 else 0
	end
	self:refreshHighlight()
end

function Actor:refreshHighlight()
	if not self.glow and not self.silhouette then
		if self.hl then
			self.hl.Enabled = false
		end
		return
	end
	local hl = self.hl
	if not hl then
		hl = Instance.new("Highlight")
		hl.DepthMode = Enum.HighlightDepthMode.Occluded
		hl.Adornee = self.model
		hl.Parent = self.model
		self.hl = hl
	end
	hl.Enabled = true
	local glow = if typeof(self.glow) == "Color3" then self.glow else Color3.new(1, 1, 1)
	if self.silhouette then
		hl.FillColor = if self.silhouette == "light" then Color3.fromRGB(255, 250, 225) else Color3.new(0, 0, 0)
		hl.FillTransparency = 0
		hl.OutlineColor = glow
		hl.OutlineTransparency = if self.glow then 0 else 1
	else
		hl.FillColor = glow
		hl.FillTransparency = 0.8
		hl.OutlineColor = glow
		hl.OutlineTransparency = 0
	end
end

function Actor:destroy()
	self.model:Destroy()
end

------------------------------------------------------------------------
-- Per frame
------------------------------------------------------------------------

function Actor:update(_dt)
	if self.hidden then
		return
	end
	local t = self.ctx.t
	local mt = t - self.modeT

	-- Jump-spin: up, a full turn in the air, land in the siu pose
	if self.mode == "jumpSpin" and self.jumpT then
		local a = (t - self.jumpT) / JUMP_TIME
		if a >= 1 then
			self.lift = 0
			self.spin = 0
			self.jumpT = nil
			self:play("siu")
			mt = 0
		else
			self.lift = 5 * 4 * a * (1 - a)
			self.spin = 2 * math.pi * Util.ease("inOut", a)
		end
	end

	local kickA = if self.kickT then (t - self.kickT) / Actors.KICK_TIME else nil
	if kickA and kickA >= 1 then
		self.kickT = nil
		kickA = nil
	end

	local root = self.base * CFrame.new(0, self.rootH + self.lift, 0) * CFrame.Angles(0, self.spin, 0)
	if self.jitter and self.jitter > 0 then
		root += Vector3.new(math.noise(t * 27, 3), math.noise(t * 27, 5) * 0.5, math.noise(t * 27, 7)) * self.jitter * 2
		root *= CFrame.Angles(0, 0, math.noise(t * 19, 9) * self.jitter * 0.3)
	end

	if self.kind == "rig" then
		local fn = RIG_POSES[self.mode] or RIG_POSES.idle
		local pose = fn(mt)
		if kickA then
			pose = table.clone(pose)
			local p = self.kickPower
			pose.leg = 0
			pose.legR = kickLeg(kickA, p)
			pose.armL = (pose.armL or 0) + 0.6 * math.sin(kickA * math.pi)
			pose.armR = (pose.armR or 0) - 0.4 * math.sin(kickA * math.pi)
			pose.lean = -0.12 * math.sin(kickA * math.pi) * p
		end
		Rig.PoseNow(self.rig, root, pose)
	else
		self.root.CFrame = root
		local offsets = {}
		if kickA then
			local p = self.kickPower
			offsets.RightHip = CFrame.Angles(kickLeg(kickA, p), 0, 0)
			offsets.RightKnee = CFrame.Angles(kickKnee(kickA) * math.min(p, 1.2), 0, 0)
			offsets.Waist = CFrame.Angles(0.12 * math.sin(kickA * math.pi) * p, 0, 0)
		end
		if self.mode == "sad" then
			offsets.Neck = CFrame.Angles(-0.5, 0, 0)
			offsets.Waist = (offsets.Waist or CFrame.identity) * CFrame.Angles(-0.18, 0, 0)
		elseif self.mode == "charge" then
			local shake = 0.04 * math.sin(mt * 45)
			offsets.RightShoulder = CFrame.Angles(0, 0, 0.7 + shake)
			offsets.LeftShoulder = CFrame.Angles(0, 0, -0.7 - shake)
			offsets.Neck = CFrame.Angles(-0.1, 0, 0)
		elseif self.mode == "kneel" then
			local k = Util.ease("inOut", mt / 0.4)
			offsets.LeftKnee = CFrame.Angles(-1.5 * k, 0, 0)
			offsets.RightKnee = CFrame.Angles(-1.5 * k, 0, 0)
			offsets.Neck = CFrame.Angles(0.3 * k, 0, 0)
			self.root.CFrame = root * CFrame.new(0, -1.05 * self.scale * k, 0)
		elseif self.mode == "offer" then
			offsets.RightShoulder = CFrame.Angles(1.25, 0, -0.12)
			offsets.LeftShoulder = CFrame.Angles(1.25, 0, 0.12)
		end
		for name, set in self.joints do
			local off = offsets[name]
			if off or self.jointsDirty then
				set(off)
			end
		end
		self.jointsDirty = next(offsets) ~= nil
	end

	if self.glow == "rainbow" and self.hl then
		local c = Util.rainbowAt(t, 1.2)
		self.hl.OutlineColor = c
		if not self.silhouette then
			self.hl.FillColor = c
		end
	end
end

return Actors
