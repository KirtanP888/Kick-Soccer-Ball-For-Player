-- Client-side idle animation for footballers standing on pads:
-- breathing, looking around, and the odd keepy-uppy with their ball.
-- Only moves local copies, so the server never sees it.
local RunService = game:GetService("RunService")

local Idle = {}

local cache = {} -- [Model] = info

local function capture(model)
	local torso = model.PrimaryPart
	if not torso then
		return
	end
	local base = torso.CFrame
	local info = {
		base = base,
		parts = {},
		S = torso.Size.Y / 2,
		seed = math.random() * 100,
		juggle = 0,
		nextJuggle = os.clock() + math.random(4, 14),
	}
	for _, p in model:GetChildren() do
		if p:IsA("BasePart") then
			table.insert(info.parts, { part = p, rel = base:ToObjectSpace(p.CFrame), ball = p.Name == "Ball" })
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
			local bob = math.sin(t * 2 + s) * 0.06 * info.S
			local yaw = math.sin(t * 0.6 + s) * 0.18 + math.sin(t * 1.7 + s * 2) * 0.05
			local torsoCf = info.base * CFrame.new(0, bob, 0) * CFrame.Angles(0, yaw, 0)
			local jugY = 0
			if t > info.nextJuggle then
				info.juggle = t + 2
				info.nextJuggle = t + math.random(8, 18)
			end
			if t < info.juggle then
				jugY = math.abs(math.sin((info.juggle - t) * math.pi * 3)) * 2.5
			end
			for _, p in info.parts do
				if p.ball then
					table.insert(parts, p.part)
					table.insert(cfs, info.base * p.rel + Vector3.new(0, jugY, 0))
				else
					table.insert(parts, p.part)
					table.insert(cfs, torsoCf * p.rel)
				end
			end
		end
		if #parts > 0 then
			workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
		end
	end)
end

return Idle
