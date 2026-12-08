-- Caught footballers arrive as a black silhouette until the server's RevealAt time,
-- for everyone watching. Main.client drives the camera and odds roll for your own catches.
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Mystery = {}

local active = {} -- [model] = { highlight, revealAt }

-- Set by Main: called once per revealed model (celebration cosmetics)
Mystery.OnReveal = nil :: ((Model) -> ())?

local function hideTags(model, hidden)
	for _, d in model:GetDescendants() do
		if d:IsA("BillboardGui") and d.Name == "Tag" then
			d.Enabled = not hidden
		end
	end
	-- The kicked ball (drawn by Main.client) rests at their feet while they are hidden,
	-- so the server's ball would be a black blob under the silhouette.
	local ball = model:FindFirstChild("Ball")
	if ball then
		ball.LocalTransparencyModifier = if hidden then 1 else 0
	end
end

local function cover(model)
	if active[model] then
		return
	end
	local revealAt = model:GetAttribute("RevealAt")
	if not revealAt or revealAt <= workspace:GetServerTimeNow() then
		return
	end
	local h = Instance.new("Highlight")
	h.Name = "Silhouette"
	h.FillColor = Color3.new(0, 0, 0)
	h.FillTransparency = 0
	h.OutlineColor = Color3.new(1, 1, 1)
	h.OutlineTransparency = 0.2
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.Adornee = model
	h.Parent = model
	active[model] = { highlight = h, revealAt = revealAt }
	hideTags(model, true)
end

-- Uncover now (with a quick white flash on the silhouette).
function Mystery.Reveal(model)
	local a = active[model]
	if not a then
		return
	end
	active[model] = nil
	hideTags(model, false)
	if Mystery.OnReveal then
		task.spawn(Mystery.OnReveal, model)
	end
	local h = a.highlight
	h.FillColor = Color3.new(1, 1, 1)
	local tw = TweenService:Create(h, TweenInfo.new(0.45), { FillTransparency = 1, OutlineTransparency = 1 })
	tw:Play()
	tw.Completed:Connect(function()
		h:Destroy()
	end)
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
			elseif now >= a.revealAt then
				Mystery.Reveal(model)
			else
				-- Tags can replicate after the model does
				hideTags(model, true)
			end
		end
	end)
end

return Mystery
