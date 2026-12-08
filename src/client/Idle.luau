-- Client-side idle animation for footballers standing on pads:
-- breathing, looking around, and the odd keepy-uppy with their ball.
-- Only moves local copies, so the server never sees it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Rig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Rig"))

local Idle = {}

local cache = {} -- [Model] = info

-- Poses come from the Home/S attributes and each part's pivot attributes, so a
-- re-layout never inherits a half-animated pose.
local function capture(model)
	local home = model:GetAttribute("Home")
	local S = model:GetAttribute("S")
	if not home or not S then
		return
	end
	local rootPos = home + Vector3.new(0, 3.03 * S, 0)
	local info = {
		base = CFrame.lookAt(rootPos, rootPos + Vector3.new(0, 0, 1)),
		parts = {},
		S = S,
		seed = math.random() * 100,
		juggle = 0,
		nextJuggle = os.clock() + math.random(4, 14),
	}
	for _, p in model:GetChildren() do
		if p:IsA("BasePart") then
			local f, o = p:GetAttribute("F"), p:GetAttribute("O")
			if f and o then
				table.insert(info.parts, { part = p, frame = f, offset = o })
			elseif p.Name == "Ball" then
				info.ball = p
				info.ballRest = CFrame.new(home.X + 0.6 * S, home.Y + 0.9, home.Z + 1.5 * S)
			end
		end
	end
	cache[model] = info
end

local function watch(model)
	if not model:IsA("Model") then
		return
	end
	local function check()
		if model:GetAttribute("OnPad") then
			-- Let the server's final pose arrive before snapshotting it.
			task.delay(0.4, function()
				if model.Parent and model:GetAttribute("OnPad") then
					capture(model)
				end
			end)
		else
			cache[model] = nil
		end
	end
	model:GetAttributeChangedSignal("OnPad"):Connect(check)
	-- A new spot can arrive without the flag visibly changing
	model:GetAttributeChangedSignal("Home"):Connect(check)
	model.AncestryChanged:Connect(function()
		if not model.Parent then
			cache[model] = nil
		end
	end)
	check()
end

function Idle.Start()
	local folder = workspace:WaitForChild("Footballers")
	for _, m in folder:GetChildren() do
		watch(m)
	end
	folder.ChildAdded:Connect(watch)

	local camera = workspace.CurrentCamera
	RunService.RenderStepped:Connect(function()
		local t = os.clock()
		local camPos = camera.CFrame.Position
		local parts, cfs = {}, {}
		for _, info in cache do
			if (info.base.Position - camPos).Magnitude > 110 then
				continue
			end
			local s = info.seed
			local bob = math.sin(t * 2 + s) * 0.06
			local yaw = math.sin(t * 0.6 + s) * 0.18 + math.sin(t * 1.7 + s * 2) * 0.05
			local jugY = 0
			if t > info.nextJuggle then
				info.juggle = t + 2
				info.nextJuggle = t + math.random(8, 18)
			end
			local pose = { bob = bob, arm = math.sin(t * 2 + s) * 0.05 }
			if t < info.juggle then
				local ph = (info.juggle - t) * math.pi * 3
				jugY = math.abs(math.sin(ph)) * 2.5 * info.S
				pose.legR = math.max(0, math.cos(ph)) * 0.5
			end
			local frames = Rig.Frames(info.base * CFrame.Angles(0, yaw, 0), info.S, pose)
			for _, p in info.parts do
				table.insert(parts, p.part)
				table.insert(cfs, frames[p.frame] * p.offset)
			end
			if info.ball then
				table.insert(parts, info.ball)
				table.insert(cfs, info.ballRest + Vector3.new(0, jugY, 0))
			end
		end
		if #parts > 0 then
			workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
		end
	end)
end

return Idle
