-- Client-side mini pitch: each plot's starting XI stands in one big circle and keeps the
-- ball in the air between them, like a pro team's warm-up rondo. Volleys, headers,
-- chest-and-volley, thigh juggles and the odd run of keepy-ups. Nobody leaves their spot:
-- a small step in to meet the ball and a little sway is all. With fewer than three
-- players everyone juggles their own ball in place instead.
-- Everything here moves local copies only.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Rig = require(Shared:WaitForChild("Rig"))
local BallLook = require(Shared:WaitForChild("BallLook"))
local Ui = require(script.Parent:WaitForChild("Ui"))

local Pitch = {}

local CULL_DISTANCE = 230
local BALL_R = 0.6
local MISS_CHANCE = 0.06
local STEP_IN = 1 -- studs a player may step toward the ball

local members = {} -- [Model] = info
local groups = {} -- [ownerUserId] = group

local function capture(model)
	local torso = model.PrimaryPart
	local home = model:GetAttribute("Home")
	local S = model:GetAttribute("S")
	if not torso or not home or not S then
		return
	end
	local parts = {}
	for _, p in model:GetChildren() do
		if p:IsA("BasePart") then
			local f, o = p:GetAttribute("F"), p:GetAttribute("O")
			if f and o then
				table.insert(parts, { part = p, frame = f, offset = o })
			elseif p.Name == "Ball" then
				p.LocalTransparencyModifier = 1
			end
		end
	end
	local ground = Vector3.new(home.X, home.Y, home.Z)
	members[model] = {
		model = model,
		owner = model:GetAttribute("Owner") or 0,
		parts = parts,
		S = S,
		home = ground,
		center = model:GetAttribute("Center"),
		rank = model:GetAttribute("Rank") or 1,
		pos = ground,
		spot = ground,
		face = Vector3.new(0, 0, 1),
		seed = math.random() * 100,
		step = 0,
	}
end

local function release(model)
	local m = members[model]
	if m and m.ball then
		m.ball:Destroy()
	end
	members[model] = nil
	local ball = model:FindFirstChild("Ball")
	if ball then
		ball.LocalTransparencyModifier = 0
	end
end

local function watch(model)
	if not model:IsA("Model") then
		return
	end
	local function check()
		if model:GetAttribute("OnPitch") then
			-- Wait a moment so the server's pose and Home attribute have both arrived
			task.delay(0.3, function()
				if model.Parent and model:GetAttribute("OnPitch") then
					capture(model)
				end
			end)
		else
			release(model)
		end
	end
	model:GetAttributeChangedSignal("OnPitch"):Connect(check)
	-- A new spot can arrive without the flag visibly changing
	model:GetAttributeChangedSignal("Home"):Connect(check)
	model.AncestryChanged:Connect(function()
		if not model.Parent then
			release(model)
		end
	end)
	check()
end

-- owner: whose pitch it is. Your own pitch gets the full pentagons (you see it up close);
-- other players' pitches across the map get the cheap discs
local function makeBall(owner: number?)
	local b = Instance.new("Part")
	b.Name = "MiniPitchBall"
	b.Shape = Enum.PartType.Ball
	b.Size = Vector3.new(BALL_R * 2, BALL_R * 2, BALL_R * 2)
	b.Color = Color3.new(1, 1, 1)
	b.Material = Enum.Material.SmoothPlastic
	b.Anchored = true
	b.CanCollide = false
	b.CanQuery = false
	b.CanTouch = false
	b.CastShadow = true
	BallLook.Dress(b, if owner == Players.LocalPlayer.UserId then "full" else "light")
	local snd = Instance.new("Sound")
	snd.Name = "Kick"
	snd.SoundId = Ui.Sounds.Kick
	snd.Volume = 0.35
	snd.RollOffMode = Enum.RollOffMode.InverseTapered
	snd.RollOffMinDistance = 8
	snd.RollOffMaxDistance = 70
	if Ui.SfxGroup then
		snd.SoundGroup = Ui.SfxGroup
	end
	snd.Parent = b
	b.Parent = workspace
	return b
end

local function playKick(ball, volume, pitch)
	local snd = ball:FindFirstChild("Kick")
	if snd then
		snd.Volume = volume or 0.35
		snd.PlaybackSpeed = (pitch or 1) * (0.9 + math.random() * 0.25)
		snd:Play()
	end
end

------------------------------------------------------------------------
-- Solo freestyle (fewer than 3 players)
------------------------------------------------------------------------

local TRICKS = { "keepy", "keepy", "thigh", "head", "around", "rainbow", "neck" }

-- Freestyle trick at time t for one player with their own ball.
-- Returns the ball position and adds limb movement to pose.
local function trickFrame(m, t, pose)
	local S = m.S
	local up = Vector3.yAxis
	local right = m.face:Cross(up)
	local ground = Vector3.new(m.pos.X, m.home.Y, m.pos.Z)
	local foot = ground + m.face * 1.0 * S
	local k = t - m.trickStart
	local trick = m.trick
	if trick == "keepy" then
		local beat = k * 2.4
		local ph = beat % 1
		local left = math.floor(beat) % 2 == 0
		local h = math.sin(ph * math.pi) * 2.4 * S
		local kick = if ph < 0.18 then (0.18 - ph) / 0.18 else 0
		if left then
			pose.legL = kick * 0.9
		else
			pose.legR = kick * 0.9
		end
		pose.side = 0.25
		return foot + right * (if left then -0.5 else 0.5) * S + up * (0.6 + h)
	elseif trick == "thigh" then
		local beat = k * 2
		local ph = beat % 1
		local left = math.floor(beat) % 2 == 0
		local h = math.sin(ph * math.pi) * 2 * S
		local lift = if ph < 0.22 then (0.22 - ph) / 0.22 else 0
		if left then
			pose.legL = lift * 1.4
		else
			pose.legR = lift * 1.4
		end
		pose.side = 0.3
		return ground + m.face * 0.9 * S + right * (if left then -0.5 else 0.5) * S + up * (2.2 * S + h)
	elseif trick == "head" then
		local ph = (k * 2.6) % 1
		local h = math.sin(ph * math.pi) * 1.8 * S
		pose.nod = if ph < 0.2 then -(0.2 - ph) * 1.5 else 0
		pose.bob = if ph < 0.2 then -0.15 else 0
		pose.side = 0.45
		return ground + up * (4.1 * S + h)
	elseif trick == "around" then
		-- Around the world: ball loops round the foot between touches
		local ph = (k * 1.4) % 1
		local ang = ph * math.pi * 2
		local h = 0.9 * S + math.abs(math.sin(ph * math.pi * 2)) * 1.4 * S
		pose.legR = 0.5 + math.sin(ang) * 0.4
		pose.side = 0.35
		local center = foot + right * 0.5 * S
		return center + (m.face * math.cos(ang) + right * math.sin(ang)) * 0.9 * S + up * h
	elseif trick == "rainbow" then
		-- Heel flick: ball rolls up the back of the leg and arcs over the head
		local ph = (k * 0.8) % 1
		if ph < 0.25 then
			local a = ph / 0.25
			pose.legR = -1.2 * a
			pose.lean = 0.2
			return ground - m.face * 0.6 * S + up * (0.6 + a * 1.2 * S)
		end
		local a = (ph - 0.25) / 0.75
		pose.legR = -1.2 * (1 - math.min(1, a * 4))
		pose.raise = if a > 0.3 and a < 0.7 then 0.4 else 0
		return ground + m.face * (-0.6 + 2.4 * a) * S + up * (0.6 + math.sin(a * math.pi) * 6 * S)
	else -- neck: pop it up, catch it on the back of the neck, roll it off and go again
		local ph = (k * 0.6) % 1
		if ph < 0.3 then
			local a = ph / 0.3
			pose.legR = if a < 0.2 then 0.9 else 0
			return foot + up * (0.6 + math.sin(a * math.pi * 0.5) * 4.6 * S)
		elseif ph < 0.8 then
			pose.lean = 0.55
			pose.side = 0.6
			return ground - m.face * 0.4 * S + up * 3.9 * S
		end
		local a = (ph - 0.8) / 0.2
		pose.lean = 0.55 * (1 - a)
		return ground + m.face * a * 1.2 * S + up * (3.9 * S * (1 - a) + 0.6)
	end
end

------------------------------------------------------------------------
-- The circle
------------------------------------------------------------------------

-- Where the ball meets each body part. Players step in to play the ball, so this is
-- measured from one step in from their spot, facing the middle.
local function contactPoint(m, kind)
	local S = m.S
	local base = m.spot + m.inward * STEP_IN
	local ground = Vector3.new(base.X, m.home.Y, base.Z)
	local f = m.inward
	if kind == "head" then
		return ground + f * (0.45 * S + BALL_R) + Vector3.new(0, 5.0 * S, 0)
	elseif kind == "chest" then
		return ground + f * (0.5 * S + BALL_R) + Vector3.new(0, 3.5 * S, 0)
	elseif kind == "thigh" then
		return ground + f * (1.1 * S) + Vector3.new(0, 2.2 * S, 0)
	elseif kind == "ground" then
		return ground + f * (1.3 * S) + Vector3.new(0, BALL_R, 0)
	end
	-- foot: a volley at shin height, out in front
	return ground + f * (1.35 * S) + Vector3.new(0, 0.9 * S, 0)
end

local RECEIVE = { "foot", "foot", "foot", "head", "head", "chest", "chest", "thigh", "thigh" }

-- Lay the players out evenly on a ring around the pitch centre, facing in.
local function layoutRing(g, list)
	local center = list[1].center
	if not center then
		center = Vector3.zero
		for _, m in list do
			center += m.home
		end
		center /= #list
	end
	local n = #list
	local radius = if n >= 3 then math.clamp(5 + n * 0.8, 8, 13.5) else 4
	g.center = center
	g.radius = radius
	g.size = n
	for i, m in list do
		m.index = i
		m.ring = g
		if n == 1 then
			m.spot = center
			m.inward = Vector3.new(0, 0, 1)
		else
			local a = (i - 1) / n * math.pi * 2
			-- Rank 1 stands at the front, nearest the kick line
			m.spot = Vector3.new(center.X + math.sin(a) * radius, m.home.Y, center.Z + math.cos(a) * radius)
			m.inward = Vector3.new(center.X - m.spot.X, 0, center.Z - m.spot.Z).Unit
		end
		m.pos = m.spot
		m.face = m.inward
	end
end

local function pickReceiver(g, list, from)
	local n = #list
	local i = from.index
	local roll = math.random()
	local offset
	if roll < 0.55 then
		offset = if math.random() < 0.5 then 1 else -1
	elseif roll < 0.75 then
		offset = if math.random() < 0.5 then 2 else -2
	else
		-- Across the circle
		offset = math.floor(n / 2) + math.random(-1, 1)
	end
	local j = ((i - 1 + offset) % n) + 1
	local to = list[j]
	if to == from or (to == g.lastFrom and n > 3 and math.random() < 0.8) then
		to = list[(i % n) + 1]
	end
	return to
end

-- Starts a new segment of ball flight.
local function segment(g, t, kind, p0, p1, dur, h, extra)
	local s = extra or {}
	s.kind, s.p0, s.p1, s.t0, s.dur, s.h = kind, p0, p1, t, dur, h
	g.seg = s
	return s
end

local function act(m, kind, t)
	m.act = kind
	m.actAt = t
end

-- Strike the ball to someone else in the ring.
local function startPass(g, list, t, from, header)
	local to = pickReceiver(g, list, from)
	local contact = RECEIVE[math.random(1, #RECEIVE)]
	local p0 = g.ballPos
	local p1 = contactPoint(to, contact)
	local dist = (p1 - p0).Magnitude
	segment(g, t, "pass", p0, p1, math.clamp(0.55 + dist / 26, 0.6, 1.6), 2.2 + dist * 0.2, {
		by = from,
		to = to,
		contact = contact,
		miss = math.random() < MISS_CHANCE,
	})
	g.holder = to
	g.lastFrom = from
	act(from, if header then "head" else "kick", t)
	playKick(g.ball, if header then 0.22 else 0.35, if header then 1.25 else 1)
end

-- A touch to yourself: keepy-up or settle from a chest/thigh/head/ground touch.
local function startSelf(g, t, m, from, h)
	local p1 = contactPoint(m, "foot")
	segment(g, t, "self", from, p1, 0.32 + h * 0.06, h, { to = m })
end

-- Called when the current segment finishes.
local function segmentDone(g, list, t)
	local s = g.seg
	local m = s.to
	if s.kind == "pass" then
		if s.miss then
			-- Off the body and down: drops in front of them and bounces once
			local ground = contactPoint(m, "ground") + m.inward * 1.6 * m.S
			segment(g, t, "drop", g.ballPos, ground, 0.4, 0.3, { to = m })
			act(m, s.contact, t)
			return
		end
		act(m, s.contact, t)
		if s.contact == "foot" then
			playKick(g.ball, 0.3)
			if math.random() < 0.55 then
				startPass(g, list, t, m, false)
			else
				g.keepies = math.random(1, 3)
				startSelf(g, t, m, g.ballPos, 1.6 * m.S + math.random() * 0.8)
			end
		elseif s.contact == "head" then
			playKick(g.ball, 0.2, 1.3)
			if math.random() < 0.45 then
				startPass(g, list, t, m, true)
			else
				g.keepies = math.random(0, 1)
				startSelf(g, t, m, g.ballPos, 1.2)
			end
		else
			-- Chest or thigh: cushion it down onto the foot, then volley it on
			playKick(g.ball, 0.15, 0.8)
			g.keepies = if math.random() < 0.3 then 1 else 0
			startSelf(g, t, m, g.ballPos, 0.8)
		end
	elseif s.kind == "self" then
		if g.keepies > 0 then
			g.keepies -= 1
			act(m, "keepy", t)
			playKick(g.ball, 0.2, 1.15)
			startSelf(g, t, m, g.ballPos, 1.5 * m.S + math.random() * 0.9)
		else
			startPass(g, list, t, m, false)
		end
	elseif s.kind == "drop" then
		-- One bounce, then they scoop it back up
		playKick(g.ball, 0.12, 0.6)
		local scoop = contactPoint(m, "ground")
		segment(g, t, "bounce", g.ballPos, scoop, 0.5, 1.5, { to = m })
	elseif s.kind == "bounce" then
		act(m, "scoop", t)
		playKick(g.ball, 0.2, 1.1)
		g.keepies = math.random(0, 1)
		startSelf(g, t, m, g.ballPos, 1.8 * m.S)
	end
end

-- Limb movement for a touch that happened k seconds ago (and anticipation for the next one).
local function touchPose(m, g, t, pose)
	local k = if m.actAt then t - m.actAt else 99
	local kind = m.act
	if kind == "kick" and k < 0.4 then
		-- Strike and follow through
		pose.legR = if k < 0.1 then 0.3 + 9.5 * k else 1.25 * (1 - (k - 0.1) / 0.3)
		pose.armL = 0.4 * (1 - k / 0.4)
		pose.lean = -0.08
	elseif kind == "head" and k < 0.35 then
		local a = 1 - k / 0.35
		pose.nod = -0.4 * a
		pose.bob = 0.12 * a
		pose.side = 0.3 * a
	elseif kind == "chest" and k < 0.45 then
		local a = 1 - k / 0.45
		pose.lean = -0.3 * a
		pose.side = 0.55 * a
	elseif kind == "thigh" and k < 0.4 then
		pose.legL = 1.35 * (1 - k / 0.4)
	elseif kind == "keepy" and k < 0.28 then
		local a = 1 - k / 0.28
		if math.floor(m.seed) % 2 == 0 then
			pose.legL = 0.85 * a
		else
			pose.legR = 0.85 * a
		end
	elseif kind == "scoop" and k < 0.35 then
		pose.legR = if k < 0.1 then -0.5 + 13 * k else 0.8 * (1 - (k - 0.1) / 0.25)
		pose.lean = 0.2
	elseif kind == "foot" and k < 0.3 then
		pose.legR = 0.6 * (1 - k / 0.3)
	end

	-- Getting ready for an incoming ball
	local s = g.seg
	if s and s.to == m and s.kind == "pass" and not s.miss then
		local left = s.t0 + s.dur - t
		if left < 0.25 and left > 0 then
			local a = 1 - left / 0.25
			if s.contact == "foot" then
				pose.legR = -0.7 * a
			elseif s.contact == "thigh" then
				pose.legL = 0.9 * a
			elseif s.contact == "chest" then
				pose.lean = -0.25 * a
				pose.side = 0.45 * a
			elseif s.contact == "head" then
				pose.bob = -0.1 * a
			end
		end
	end
end

local function wantsStep(m, g, t)
	local s = g.seg
	if not s or s.to ~= m then
		return false
	end
	-- Step in for the last half second of an incoming pass, and while they play it
	return s.kind ~= "pass" or (s.t0 + s.dur - t) < 0.5
end

-- Test hook for the Lune harness
Pitch._groups = groups

-- Set by Main: SkinOf(ownerUserId) -> ball skin id, StyleBall(ball, skinId) paints it
Pitch.SkinOf = nil :: ((number) -> string?)?
Pitch.StyleBall = nil :: ((BasePart, string?) -> ())?

local function styleFor(holder, ball, owner)
	if not Pitch.StyleBall or not Pitch.SkinOf then
		return
	end
	-- Look the owner's skin up about once a second; repaint only when it changed
	local now = os.clock()
	if holder.styledAt and now - holder.styledAt < 1 then
		return
	end
	holder.styledAt = now
	local skin = Pitch.SkinOf(owner)
	if holder.skin ~= skin or holder.styledBall ~= ball then
		holder.skin = skin
		holder.styledBall = ball
		Pitch.StyleBall(ball, skin)
	end
end

-- True when the line-up changed since the ring was laid out.
local function needsLayout(g, list)
	if g.size ~= #list then
		return true
	end
	for i, m in list do
		if m.ring ~= g or m.index ~= i then
			return true
		end
	end
	return false
end

local function stepCircle(g, list, t, dt, parts, cfs)
	if needsLayout(g, list) then
		layoutRing(g, list)
		g.seg = nil
	end
	if not g.ball then
		g.ball = makeBall(g.owner)
	end
	styleFor(g, g.ball, g.owner)
	if not g.seg or not members[g.seg.to.model] or (g.seg.by and not members[g.seg.by.model]) then
		-- (Re)start: the first player pops it up to themselves
		local m = list[1]
		g.holder = m
		g.keepies = 1
		g.ballPos = contactPoint(m, "foot")
		startSelf(g, t, m, g.ballPos, 1.6 * m.S)
	end

	-- Ball
	local s = g.seg
	local a = math.clamp((t - s.t0) / s.dur, 0, 1)
	g.ballPos = s.p0:Lerp(s.p1, a) + Vector3.new(0, 4 * s.h * a * (1 - a), 0)
	g.spin += dt * (if s.kind == "pass" then 14 else 6)
	if a >= 1 then
		segmentDone(g, list, t)
	end
	g.ball.LocalTransparencyModifier = 0
	table.insert(parts, g.ball)
	table.insert(cfs, CFrame.new(g.ballPos) * CFrame.Angles(g.spin, g.spin * 0.3, 0))

	-- Players: rooted to their spot, a small step in toward the ball, a little sway
	for _, m in list do
		local S = m.S
		local target = if wantsStep(m, g, t) then STEP_IN else 0
		m.step += (target - m.step) * math.clamp(dt * 6, 0, 1)
		local sway = math.sin(t * 0.9 + m.seed) * 0.2
		m.pos = m.spot + m.inward * (m.step + sway)

		-- Face the ball, never turning fully away from the middle
		local look = Vector3.new(g.ballPos.X - m.pos.X, 0, g.ballPos.Z - m.pos.Z)
		local want = m.inward
		if look.Magnitude > 1.5 then
			want = (look.Unit + m.inward * 0.6).Unit
		end
		m.face = m.face:Lerp(want, math.clamp(dt * 6, 0, 1))
		m.face = if m.face.Magnitude < 0.01 then want else m.face.Unit

		local pose = {
			bob = math.sin(t * 2 + m.seed) * 0.03,
			arm = math.sin(t * 1.3 + m.seed) * 0.05,
			side = 0.12,
		}
		touchPose(m, g, t, pose)
		local root = Vector3.new(m.pos.X, m.home.Y + Rig.RootHeight({ S = S }), m.pos.Z)
		local frames = Rig.Frames(CFrame.lookAt(root, root + m.face), S, pose)
		for _, p in m.parts do
			table.insert(parts, p.part)
			table.insert(cfs, frames[p.frame] * p.offset)
		end
	end
end

local function stepSolo(g, list, t, dt, parts, cfs)
	if needsLayout(g, list) then
		layoutRing(g, list)
	end
	if g.ball then
		g.ball.LocalTransparencyModifier = 1
	end
	for _, m in list do
		local S = m.S
		m.pos = m.spot
		-- Slowly turn on the spot while juggling
		local want = (m.inward + Vector3.new(math.sin(t * 0.25 + m.seed), 0, math.cos(t * 0.31 + m.seed)) * 0.6)
		if want.Magnitude > 0.1 then
			m.face = m.face:Lerp(want.Unit, math.clamp(dt * 2, 0, 1)).Unit
		end
		if not m.ball then
			m.ball = makeBall(m.owner)
		end
		styleFor(m, m.ball, m.owner)
		if not m.trick or t - m.trickStart > m.trickLen then
			m.trick = TRICKS[math.random(1, #TRICKS)]
			m.trickStart = t
			m.trickLen = 2.5 + math.random() * 2.5
		end
		local pose = { bob = math.sin(t * 2 + m.seed) * 0.03 }
		local bp = trickFrame(m, t, pose)
		m.ballSpin = (m.ballSpin or 0) + dt * 10
		m.ball.LocalTransparencyModifier = 0
		table.insert(parts, m.ball)
		table.insert(cfs, CFrame.new(bp) * CFrame.Angles(m.ballSpin, 0, m.ballSpin * 0.5))

		local root = Vector3.new(m.pos.X, m.home.Y + Rig.RootHeight({ S = S }), m.pos.Z)
		local frames = Rig.Frames(CFrame.lookAt(root, root + m.face), S, pose)
		for _, p in m.parts do
			table.insert(parts, p.part)
			table.insert(cfs, frames[p.frame] * p.offset)
		end
	end
end

local function stepGroup(g, list, t, dt, parts, cfs)
	if #list >= 3 then
		for _, m in list do
			if m.ball then
				m.ball:Destroy()
				m.ball = nil
			end
		end
		stepCircle(g, list, t, dt, parts, cfs)
	else
		stepSolo(g, list, t, dt, parts, cfs)
	end
end

function Pitch.Start()
	local folder = workspace:WaitForChild("Footballers")
	for _, m in folder:GetChildren() do
		watch(m)
	end
	folder.ChildAdded:Connect(watch)

	local camera = workspace.CurrentCamera
	RunService.RenderStepped:Connect(function(dt)
		dt = math.min(dt, 0.1)
		local t = os.clock()
		-- Group pitch players by owner
		local byOwner = {}
		for model, m in members do
			if not model.Parent then
				release(model)
				continue
			end
			byOwner[m.owner] = byOwner[m.owner] or {}
			table.insert(byOwner[m.owner], m)
		end
		for owner, g in groups do
			if not byOwner[owner] then
				if g.ball then
					g.ball:Destroy()
				end
				groups[owner] = nil
			end
		end

		local camPos = camera.CFrame.Position
		local parts, cfs = {}, {}
		for owner, list in byOwner do
			local g = groups[owner]
			if not g then
				g = { owner = owner, spin = 0 }
				groups[owner] = g
			end
			table.sort(list, function(a, b)
				return a.rank < b.rank
			end)
			if (list[1].home - camPos).Magnitude > CULL_DISTANCE then
				continue
			end
			stepGroup(g, list, t, dt, parts, cfs)
		end
		if #parts > 0 then
			workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
		end
	end)
end

return Pitch
