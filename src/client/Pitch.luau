-- Client-side mini pitch: each plot's starting XI trains on their mini pitch, cycling
-- through passing drills, a rondo (two in the middle) and freestyle juggling tricks.
-- Everything here moves local copies only.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Rig = require(Shared:WaitForChild("Rig"))
local Ui = require(script.Parent:WaitForChild("Ui"))

local Pitch = {}

local CULL_DISTANCE = 230
local GK_RANK = 11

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
	local owner = model:GetAttribute("Owner") or 0
	local ground = Vector3.new(home.X, home.Y, home.Z)
	members[model] = {
		model = model,
		owner = owner,
		parts = parts,
		S = S,
		home = ground,
		rank = model:GetAttribute("Rank") or 1,
		pos = ground,
		face = Vector3.new(0, 0, 1),
		phase = math.random() * 10,
		seed = math.random() * 100,
		kickAt = nil,
		touchAt = -10,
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

local function makeBall()
	local b = Instance.new("Part")
	b.Name = "MiniPitchBall"
	b.Shape = Enum.PartType.Ball
	b.Size = Vector3.new(1.2, 1.2, 1.2)
	b.Color = Color3.new(1, 1, 1)
	b.Material = Enum.Material.SmoothPlastic
	b.Anchored = true
	b.CanCollide = false
	b.CanQuery = false
	b.CanTouch = false
	b.CastShadow = true
	local snd = Instance.new("Sound")
	snd.Name = "Kick"
	snd.SoundId = Ui.Sounds.Kick
	snd.Volume = 0.35
	snd.RollOffMode = Enum.RollOffMode.InverseTapered
	snd.RollOffMinDistance = 8
	snd.RollOffMaxDistance = 70
	snd.Parent = b
	b.Parent = workspace
	return b
end

local MODES = { "pass", "juggle", "rondo" }
local MODE_TIME = { pass = 24, juggle = 22, rondo = 24 }
local TRICKS = { "keepy", "keepy", "thigh", "head", "around", "rainbow", "neck" }
local SEPARATION = 6.5 -- studs players try to keep between each other

local function pickTarget(list, from, avoid)
	-- Prefer teammates 10-24 studs away, with a pull toward passing forward
	local best, bestScore = nil, -math.huge
	if not from then
		for _, m in list do
			if not m.chaser then
				return m
			end
		end
		return nil
	end
	for _, m in list do
		if m ~= from and m ~= avoid and not m.chaser then
			local d = (m.pos - from.pos).Magnitude
			local score = math.random() * 14 - math.abs(d - 16) * 0.5 + (m.pos.Z - from.pos.Z) * 0.05
			if score > bestScore then
				best, bestScore = m, score
			end
		end
	end
	if not best and avoid then
		return pickTarget(list, from, nil)
	end
	return best
end

local function ballRest(m)
	return Vector3.new(m.pos.X, m.home.Y + 0.6, m.pos.Z) + m.face * 1.35 * m.S
end

local function playKick(ball, volume)
	local snd = ball:FindFirstChild("Kick")
	if snd then
		snd.Volume = volume or 0.35
		snd.PlaybackSpeed = 0.9 + math.random() * 0.25
		snd:Play()
	end
end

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
		-- Alternating feet, ball popping between knee and waist height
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

local function nextMode(g, t)
	g.modeIndex = ((g.modeIndex or 0) % #MODES) + 1
	g.mode = MODES[g.modeIndex]
	g.modeUntil = t + MODE_TIME[g.mode]
	g.pass = nil
	g.target = nil
	g.holdUntil = t + 0.8
end

local function stepGroup(g, list, t, dt, parts, cfs)
	if not g.ball then
		g.ball = makeBall()
		g.ballPos = ballRest(list[1])
	end
	if not g.mode or t > g.modeUntil then
		nextMode(g, t)
	end
	local mode = if #list < 3 and g.mode == "rondo" then "pass" else g.mode
	if #list == 1 then
		mode = "juggle"
	end

	-- Shape of the drill: where everyone wants to stand
	local center = Vector3.zero
	for _, m in list do
		center += m.home
	end
	center /= #list
	center += Vector3.new(0, 0, 3)
	local chasers = {}
	if mode == "rondo" then
		-- Two in the middle (the lowest-ranked outfielders), the rest in a ring
		local outer = {}
		for _, m in list do
			m.chaser = false
		end
		local picked = 0
		for i = #list, 1, -1 do
			local m = list[i]
			if m.rank ~= GK_RANK and picked < 2 and #list >= 5 then
				m.chaser = true
				picked += 1
				table.insert(chasers, m)
			end
		end
		for _, m in list do
			if not m.chaser then
				table.insert(outer, m)
			end
		end
		local radius = math.clamp(#outer * 1.7, 8, 13)
		for i, m in outer do
			local a = i / #outer * math.pi * 2 + t * 0.03
			m.spot = center + Vector3.new(math.cos(a) * radius, 0, math.sin(a) * radius)
		end
	else
		for _, m in list do
			m.chaser = false
			m.spot = m.home
		end
	end

	-- Shared ball (passing and rondo)
	local sharedVisible = mode ~= "juggle"
	if sharedVisible then
		if not g.holder or not members[g.holder.model] or g.holder.owner ~= g.owner or g.holder.chaser then
			g.holder = pickTarget(list, nil) or list[1]
			g.pass = nil
			g.holdUntil = t + 0.6
		end
		local holder = g.holder
		local pass = g.pass
		if pass then
			local a = math.clamp((t - pass.t0) / pass.dur, 0, 1)
			local hop = 4 * pass.h * a * (1 - a)
			-- Lofted balls take a little bounce before they're controlled
			if a >= 1 and pass.h > 1 and not pass.bounced then
				pass.bounced = true
				pass.p0, pass.p1 = pass.p1, pass.p1 + (pass.p1 - pass.p0).Unit * 1.5
				pass.t0, pass.dur, pass.h = t, 0.3, 1.1
				a, hop = 0, 0
			end
			g.ballPos = pass.p0:Lerp(pass.p1, a) + Vector3.new(0, hop, 0)
			g.spin += dt * 18
			if a >= 1 then
				g.holder = pass.to
				g.holder.touchAt = t
				g.pass = nil
				g.holdUntil = t + (if mode == "rondo" then 0.15 + math.random() * 0.25 else 0.5 + math.random() * 1.0)
			end
		else
			g.ballPos = ballRest(holder)
			g.spin += dt * 4
			if t > g.holdUntil and not holder.kickAt then
				holder.kickAt = t
				g.target = pickTarget(list, holder, g.lastFrom)
			end
			local windUp = if mode == "rondo" then 0.14 else 0.24
			if holder.kickAt and t - holder.kickAt > windUp and g.target then
				local to = g.target
				g.target = nil
				g.lastFrom = holder
				local p0 = g.ballPos
				local p1 = Vector3.new(to.pos.X, to.home.Y + 0.6, to.pos.Z) + to.face * 1.1 * to.S
				local dist = (p1 - p0).Magnitude
				local lofted = mode == "pass" and math.random() < 0.25
				g.pass = {
					to = to,
					p0 = p0,
					p1 = p1,
					t0 = t,
					dur = math.clamp(dist / (if lofted then 22 elseif mode == "rondo" then 38 else 30), 0.25, 1.8),
					h = if lofted then dist * 0.22 else 0.2,
				}
				playKick(g.ball)
			end
		end
		g.ball.LocalTransparencyModifier = 0
		table.insert(parts, g.ball)
		table.insert(cfs, CFrame.new(g.ballPos) * CFrame.Angles(g.spin, g.spin * 0.3, 0))
	else
		g.ball.LocalTransparencyModifier = 1
	end

	-- Players
	local receiver = g.pass and g.pass.to
	for _, m in list do
		local S = m.S
		local desired
		if mode == "juggle" then
			desired = m.spot
		elseif m == receiver then
			desired = Vector3.new(g.pass.p1.X, m.home.Y, g.pass.p1.Z) - m.face * 1.1 * S
		elseif m == g.holder and not g.pass then
			desired = m.pos
		elseif m.chaser then
			-- Pressing in the middle of the rondo
			-- Press from the inside, a few studs off the ball, the pair spread apart
			local ball = Vector3.new(g.ballPos.X, m.home.Y, g.ballPos.Z)
			local inward = Vector3.new(center.X - ball.X, 0, center.Z - ball.Z)
			inward = if inward.Magnitude > 0.1 then inward.Unit else Vector3.new(0, 0, 1)
			local side = inward:Cross(Vector3.yAxis) * (if m == chasers[1] then 3 else -3)
			desired = ball + inward * 4.5 + side
		else
			local wander = if m.rank == GK_RANK or mode == "rondo" then 0.8 else 2.2
			desired = m.spot
				+ Vector3.new(math.sin(t * 0.37 + m.seed) * wander, 0, math.cos(t * 0.29 + m.seed * 1.7) * wander)
			if mode == "pass" then
				local toBall = Vector3.new(g.ballPos.X - m.spot.X, 0, g.ballPos.Z - m.spot.Z)
				desired += toBall * (if m.rank == GK_RANK then 0.02 else 0.05)
			end
		end
		-- Keep some space: push away from teammates who are too close
		local push = Vector3.zero
		for _, o in list do
			if o ~= m then
				local d = Vector3.new(m.pos.X - o.pos.X, 0, m.pos.Z - o.pos.Z)
				local mag = d.Magnitude
				local gap = SEPARATION * math.max(1, (S + o.S) * 0.5)
				if mag < gap and mag > 0.01 then
					push += d.Unit * (gap - mag)
				end
			end
		end
		desired += push * (if m == receiver then 0.7 else 1.0)
		local delta = Vector3.new(desired.X - m.pos.X, 0, desired.Z - m.pos.Z)
		local maxSpeed = (if m == receiver or m.chaser then 12 else 7) * S
		local speed = 0
		if delta.Magnitude > 0.2 then
			speed = math.min(maxSpeed, delta.Magnitude * 3)
			m.pos += delta.Unit * math.min(delta.Magnitude, speed * dt)
		end

		-- Facing: the ball, the pass target, or (juggling) slowly turning on the spot
		local look
		if mode == "juggle" then
			look = Vector3.new(math.sin(t * 0.25 + m.seed), 0, math.cos(t * 0.25 + m.seed) + 1.2)
		else
			look = Vector3.new(g.ballPos.X - m.pos.X, 0, g.ballPos.Z - m.pos.Z)
			if m == g.holder and not g.pass and g.target then
				look = Vector3.new(g.target.pos.X - m.pos.X, 0, g.target.pos.Z - m.pos.Z)
			end
		end
		if look.Magnitude > 0.3 then
			local want = look.Unit
			m.face = m.face:Lerp(want, math.clamp(dt * 8, 0, 1))
			m.face = if m.face.Magnitude < 0.01 then want else m.face.Unit
		end

		-- Pose
		local run = math.clamp(speed / (7 * S), 0, 1.4)
		m.phase += dt * (4 + speed * 0.9 / S)
		local swing = math.sin(m.phase) * 0.85 * run
		local pose = {
			leg = swing,
			arm = swing * 0.8,
			bob = math.abs(math.cos(m.phase)) * 0.18 * run + math.sin(t * 2 + m.seed) * 0.03,
			lean = 0.12 * math.min(run, 1),
		}
		if m.rank == GK_RANK and run < 0.3 and mode == "pass" then
			pose.side = 0.35
			pose.bob = -0.15
			pose.lean = 0.15
		end

		-- Personal ball for freestyle
		if mode == "juggle" then
			if not m.ball then
				m.ball = makeBall()
				m.ball.Size = Vector3.new(1, 1, 1)
			end
			if not m.trick or t - m.trickStart > m.trickLen then
				m.trick = TRICKS[math.random(1, #TRICKS)]
				m.trickStart = t
				m.trickLen = 2.5 + math.random() * 2.5
			end
			if run < 0.4 then
				pose.leg = 0
				pose.arm = 0
			end
			local bp = trickFrame(m, t, pose)
			m.ballSpin = (m.ballSpin or 0) + dt * 10
			m.ball.LocalTransparencyModifier = 0
			table.insert(parts, m.ball)
			table.insert(cfs, CFrame.new(bp) * CFrame.Angles(m.ballSpin, 0, m.ballSpin * 0.5))
		elseif m.ball then
			m.ball.LocalTransparencyModifier = 1
		end

		if m.kickAt then
			local k = t - m.kickAt
			if k < 0.24 then
				pose.legR = -1.0 * (k / 0.24)
				pose.armL = 0.6 * (k / 0.24)
				pose.leg = 0
			elseif k < 0.46 then
				local a = (k - 0.24) / 0.22
				pose.legR = -1.0 + 2.3 * a
				pose.armL = 0.6 - 0.9 * a
				pose.lean = -0.08
				pose.leg = 0
			elseif k < 0.7 then
				local a = (k - 0.46) / 0.24
				pose.legR = 1.3 * (1 - a)
				pose.leg = 0
			else
				m.kickAt = nil
			end
		elseif t - m.touchAt < 0.3 then
			-- First touch: cushion the ball
			pose.legL = 0.5 * (1 - (t - m.touchAt) / 0.3)
			pose.leg = 0
		end

		local root = Vector3.new(m.pos.X, m.home.Y + Rig.RootHeight({ S = S }), m.pos.Z)
		local frames = Rig.Frames(CFrame.lookAt(root, root + m.face), S, pose)
		for _, p in m.parts do
			table.insert(parts, p.part)
			table.insert(cfs, frames[p.frame] * p.offset)
		end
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
				g = { owner = owner, spin = 0, holdUntil = 0 }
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
