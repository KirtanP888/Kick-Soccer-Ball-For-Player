-- Client-side mini pitch: each plot's starting XI jog around their formation spots
-- and pass a ball between them. Everything here moves local copies only.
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
			members[model] = nil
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

local function pickTarget(list, from)
	-- Prefer teammates 8-30 studs away, with a pull toward passing forward
	local best, bestScore = nil, -math.huge
	for _, m in list do
		if m ~= from then
			local d = (m.pos - from.pos).Magnitude
			local score = math.random() * 14 - math.abs(d - 16) * 0.5 + (m.pos.Z - from.pos.Z) * 0.08
			if score > bestScore then
				best, bestScore = m, score
			end
		end
	end
	return best
end

local function ballRest(m)
	return Vector3.new(m.pos.X, m.home.Y + 0.6, m.pos.Z) + m.face * 1.35 * m.S
end

local function stepGroup(g, list, t, dt, parts, cfs)
	if not g.ball then
		g.ball = makeBall()
		g.ballPos = ballRest(list[1])
	end
	if not g.holder or not members[g.holder.model] or g.holder.owner ~= g.owner then
		g.holder = list[math.random(1, #list)]
		g.pass = nil
		g.holdUntil = t + 1
	end
	local holder = g.holder
	local pass = g.pass

	-- Ball
	if pass then
		local a = math.clamp((t - pass.t0) / pass.dur, 0, 1)
		local p = pass.p0:Lerp(pass.p1, a) + Vector3.new(0, 4 * pass.h * a * (1 - a), 0)
		g.ballPos = p
		g.spin += dt * 18
		if a >= 1 then
			g.holder = pass.to
			g.holder.touchAt = t
			g.pass = nil
			g.holdUntil = t + 0.45 + math.random() * 1.1
		end
	elseif #list == 1 then
		-- Alone on the pitch: keepy-uppies
		local bounce = (t * 1.6) % 1
		g.ballPos = ballRest(holder) + Vector3.new(0, math.sin(bounce * math.pi) * 3 * holder.S, 0)
		if bounce < 0.08 then
			holder.kickAt = holder.kickAt or t
		end
	else
		g.ballPos = ballRest(holder)
		g.spin += dt * 4
		if t > g.holdUntil and not holder.kickAt then
			holder.kickAt = t
			g.target = pickTarget(list, holder)
		end
		-- Strike the ball partway through the swing
		if holder.kickAt and t - holder.kickAt > 0.24 and g.target then
			local to = g.target
			g.target = nil
			local p0 = g.ballPos
			local lead = to.face * 1.1 * to.S
			local p1 = Vector3.new(to.pos.X, to.home.Y + 0.6, to.pos.Z) + lead
			local dist = (p1 - p0).Magnitude
			local lofted = math.random() < 0.25
			g.pass = {
				to = to,
				p0 = p0,
				p1 = p1,
				t0 = t,
				dur = math.clamp(dist / (if lofted then 22 else 30), 0.3, 1.8),
				h = if lofted then dist * 0.22 else 0.2,
			}
			local snd = g.ball:FindFirstChild("Kick")
			if snd then
				snd.PlaybackSpeed = 0.9 + math.random() * 0.25
				snd:Play()
			end
		end
	end
	table.insert(parts, g.ball)
	table.insert(cfs, CFrame.new(g.ballPos) * CFrame.Angles(g.spin, g.spin * 0.3, 0))

	-- Players
	local receiver = g.pass and g.pass.to
	for _, m in list do
		local S = m.S
		local desired
		if m == receiver then
			desired = Vector3.new(g.pass.p1.X, m.home.Y, g.pass.p1.Z) - m.face * 1.1 * S
		elseif m == g.holder and not g.pass then
			desired = m.pos
		else
			local wander = if m.rank == GK_RANK then 1.2 else 3
			desired = m.home
				+ Vector3.new(math.sin(t * 0.37 + m.seed) * wander, 0, math.cos(t * 0.29 + m.seed * 1.7) * wander)
			-- Drift a little toward the ball, like a real shape shifting
			local toBall = Vector3.new(g.ballPos.X - m.home.X, 0, g.ballPos.Z - m.home.Z)
			desired += toBall * (if m.rank == GK_RANK then 0.05 else 0.18)
		end
		local delta = Vector3.new(desired.X - m.pos.X, 0, desired.Z - m.pos.Z)
		local maxSpeed = (if m == receiver then 13 else 7) * S
		local speed = 0
		if delta.Magnitude > 0.15 then
			speed = math.min(maxSpeed, delta.Magnitude * 3)
			m.pos += delta.Unit * math.min(delta.Magnitude, speed * dt)
		end

		-- Face the ball (or the pass target while kicking)
		local look = Vector3.new(g.ballPos.X - m.pos.X, 0, g.ballPos.Z - m.pos.Z)
		if m == g.holder and not g.pass and g.target then
			look = Vector3.new(g.target.pos.X - m.pos.X, 0, g.target.pos.Z - m.pos.Z)
		end
		if look.Magnitude > 0.3 then
			local want = look.Unit
			m.face = m.face:Lerp(want, math.clamp(dt * 8, 0, 1))
			if m.face.Magnitude < 0.01 then
				m.face = want
			else
				m.face = m.face.Unit
			end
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
		if m.rank == GK_RANK and run < 0.3 then
			pose.side = 0.35
			pose.bob = -0.15
			pose.lean = 0.15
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
				members[model] = nil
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
