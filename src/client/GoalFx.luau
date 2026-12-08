-- A goal that rises out of the grass wherever a kick is going to stop, so every kick
-- ends in the back of the net. The server decides the shot as you kick, so the client
-- knows the resting spot straight away (BallKicked) and builds the goal around it.
--   GoalFx.Spawn(restPos, dir, color, roll, hidden) -> goal
--     hidden: built but kept out of the world until goal:Rise()
--     goal.linePos (goal line centre), goal.dir (into the net), goal.frame (+Z into the net)
--     goal.lineAlong: how far past the landing spot the ball crosses the line
--     goal:Rise()       rises out of the grass (Spawn does this unless hidden)
--     goal:Score(big)   net bulge, pyro on the posts, lights
--     goal:Remove(delay) sinks back into the grass
--   GoalFx.Near(pos)  the live goal whose mouth is nearest pos (camera shots)
--   GoalFx.Banner(color) big "GOAL!" across the screen
-- Everything is local to this client.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Ui = require(script.Parent:WaitForChild("Ui"))

local GoalFx = {}

-- Size in studs: big enough that a GOAT (about 13 studs tall) fits under the bar
GoalFx.Width = 34
GoalFx.Height = 15
GoalFx.Depth = 11

local W, H, D = GoalFx.Width, GoalFx.Height, GoalFx.Depth
local BACK_H = H * 0.78 -- the net slopes down to the back
local POST = 1.3
local MESH = 2.6 -- net grid spacing
local RISE_TIME = 0.7
local SPARKS = "rbxasset://textures/particles/sparkles_main.dds"

local folder = Instance.new("Folder")
folder.Name = "Goals"
folder.Parent = workspace

local live = {} -- [goal] = true

local function part(props)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	for k, v in props do
		p[k] = v
	end
	return p
end

local Goal = {}
Goal.__index = Goal

-- Adds a part spanning local points a -> b (goal space: x across, y up, z into the net).
-- net = how much it moves when the net bulges (0 for the frame).
function Goal:_span(a: Vector3, b: Vector3, thick: number, props, net: number)
	local mid = (a + b) / 2
	local len = (b - a).Magnitude
	local p = part(props)
	p.Size = Vector3.new(thick, thick, len)
	local axis = if math.abs((b - a).Unit.Y) > 0.99 then Vector3.xAxis else Vector3.yAxis
	local localCf = CFrame.lookAt(mid, b, axis)
	self:_add(p, localCf, net)
	return p
end

function Goal:_add(p: BasePart, localCf: CFrame, net: number)
	p.CFrame = self.frame * localCf
	p.Parent = self.model
	table.insert(self.parts, { part = p, cf = localCf, net = net, pos = localCf.Position })
end

-- Net height at depth z (the top slopes from the crossbar down to the back)
local function topAt(z: number): number
	return H + (BACK_H - H) * (z / D)
end

local function build(self, color: Color3)
	local white = Color3.fromRGB(245, 245, 250)
	local frame = { Color = white, Material = Enum.Material.SmoothPlastic }
	local netLine = {
		Color = Color3.fromRGB(235, 240, 255),
		Material = Enum.Material.Neon,
		Transparency = 0.35,
	}
	local half = W / 2
	-- Posts and crossbar
	self:_span(Vector3.new(-half, 0, 0), Vector3.new(-half, H, 0), POST, frame, 0)
	self:_span(Vector3.new(half, 0, 0), Vector3.new(half, H, 0), POST, frame, 0)
	self:_span(Vector3.new(-half - POST / 2, H, 0), Vector3.new(half + POST / 2, H, 0), POST, frame, 0)
	-- Back stanchions and ground bar
	self:_span(Vector3.new(-half, 0, D), Vector3.new(-half, BACK_H, D), 0.5, frame, 0)
	self:_span(Vector3.new(half, 0, D), Vector3.new(half, BACK_H, D), 0.5, frame, 0)
	self:_span(Vector3.new(-half, 0.25, D), Vector3.new(half, 0.25, D), 0.5, frame, 0)
	self:_span(Vector3.new(-half, 0.25, 0), Vector3.new(-half, 0.25, D), 0.5, frame, 0)
	self:_span(Vector3.new(half, 0.25, 0), Vector3.new(half, 0.25, D), 0.5, frame, 0)

	-- Glowing trim on the posts in the zone's colour
	local trim = { Color = color, Material = Enum.Material.Neon }
	for _, x in { -half, half } do
		self:_span(Vector3.new(x, 0, -POST * 0.55), Vector3.new(x, H, -POST * 0.55), 0.25, trim, 0)
	end
	self:_span(Vector3.new(-half, H + POST * 0.55, 0), Vector3.new(half, H + POST * 0.55, 0), 0.25, trim, 0)

	-- Net: a shimmering skin plus a glowing rope grid
	local skin = {
		Color = Color3.fromRGB(220, 235, 255),
		Material = Enum.Material.ForceField,
		Transparency = 0.1,
	}
	local back = part(skin)
	back.Size = Vector3.new(W, BACK_H, 0.1)
	self:_add(back, CFrame.new(0, BACK_H / 2, D), 1)
	local roof = part(skin)
	local roofLen = math.sqrt(D * D + (H - BACK_H) ^ 2)
	roof.Size = Vector3.new(W, 0.1, roofLen)
	self:_add(roof, CFrame.lookAt(Vector3.new(0, (H + BACK_H) / 2, D / 2), Vector3.new(0, BACK_H, D)), 0.6)
	for _, x in { -half, half } do
		local side = part(skin)
		side.Size = Vector3.new(0.1, (H + BACK_H) / 2, D)
		self:_add(side, CFrame.new(x, (H + BACK_H) / 4, D / 2), 0.5)
	end
	-- Back grid
	local cols = math.floor(W / MESH)
	for i = 1, cols - 1 do
		local x = -half + i * W / cols
		self:_span(Vector3.new(x, 0, D), Vector3.new(x, BACK_H, D), 0.12, netLine, 1)
		self:_span(Vector3.new(x, H, 0), Vector3.new(x, BACK_H, D), 0.12, netLine, 0.6)
	end
	local rows = math.floor(BACK_H / MESH)
	for j = 1, rows do
		local y = j * BACK_H / (rows + 1)
		self:_span(Vector3.new(-half, y, D), Vector3.new(half, y, D), 0.12, netLine, 1)
	end
	-- Roof and side grids across the depth
	local deep = math.floor(D / MESH)
	for k = 1, deep do
		local z = k * D / (deep + 1)
		self:_span(Vector3.new(-half, topAt(z), z), Vector3.new(half, topAt(z), z), 0.12, netLine, 0.6)
		for _, x in { -half, half } do
			self:_span(Vector3.new(x, 0, z), Vector3.new(x, topAt(z), z), 0.12, netLine, 0.4)
		end
	end
	for _, x in { -half, half } do
		for j = 1, rows do
			local y = j * BACK_H / (rows + 1)
			self:_span(Vector3.new(x, y, 0), Vector3.new(x, y, D), 0.12, netLine, 0.4)
		end
	end

	-- Goal line and a six-yard box painted on the grass
	local paint = { Color = Color3.new(1, 1, 1), Material = Enum.Material.SmoothPlastic, Transparency = 0.15 }
	local function line(a, b)
		local p = part(paint)
		p.Size = Vector3.new(0.6, 0.08, (b - a).Magnitude + 0.6)
		self:_add(p, CFrame.lookAt((a + b) / 2, b), 0)
	end
	local box = 12
	line(Vector3.new(-half - 8, 0.06, 0), Vector3.new(half + 8, 0.06, 0))
	line(Vector3.new(-half - 8, 0.06, 0), Vector3.new(-half - 8, 0.06, -box))
	line(Vector3.new(half + 8, 0.06, 0), Vector3.new(half + 8, 0.06, -box))
	line(Vector3.new(-half - 8, 0.06, -box), Vector3.new(half + 8, 0.06, -box))

	-- Floodlight under the bar so the silhouette is lit inside the frame
	local lamp = part({ Transparency = 1, Size = Vector3.new(1, 1, 1) })
	self:_add(lamp, CFrame.lookAt(Vector3.new(0, H - 1, -3), Vector3.new(0, 0, D * 0.4)), 0)
	local spot = Instance.new("SpotLight")
	spot.Angle = 80
	spot.Range = 40
	spot.Brightness = 2.5
	spot.Color = Color3.fromRGB(255, 250, 235)
	spot.Face = Enum.NormalId.Front
	spot.Parent = lamp
	self.lamp = spot

	-- Pyro on top of each post, fired when it goes in
	self.pyro = {}
	for _, x in { -half, half } do
		local holder = part({ Transparency = 1, Size = Vector3.new(1, 1, 1) })
		self:_add(holder, CFrame.new(x, H + 0.6, 0), 0)
		local e = Instance.new("ParticleEmitter")
		e.Texture = SPARKS
		e.Color = ColorSequence.new(color, Color3.new(1, 1, 1))
		e.LightEmission = 1
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.4), NumberSequenceKeypoint.new(1, 0) })
		e.Transparency = NumberSequence.new(0, 1)
		e.Lifetime = NumberRange.new(0.8, 1.4)
		e.Speed = NumberRange.new(28, 44)
		e.SpreadAngle = Vector2.new(18, 18)
		e.Acceleration = Vector3.new(0, -40, 0)
		e.EmissionDirection = Enum.NormalId.Top
		e.Rate = 0
		e.Parent = holder
		table.insert(self.pyro, e)
	end
end

-- Puts every part where it belongs this frame: rising out of the ground, bulging net.
function Goal:_place(now: number)
	local rise = if self.born then math.clamp((now - self.born) / RISE_TIME, 0, 1) else 0
	local sink = if self.sinkAt then math.clamp((now - self.sinkAt) / 0.8, 0, 1) else 0
	local y = -(H + 2) * ((1 - rise) ^ 3 + sink * sink)
	local bulge = 0
	if self.scoredAt then
		local t = now - self.scoredAt
		bulge = math.exp(-3.2 * t) * math.sin(t * 13) * (self.bulge or 3.2)
	end
	local parts, cfs = {}, {}
	for _, info in self.parts do
		local cf = info.cf
		if info.net > 0 and bulge ~= 0 then
			-- Strongest right behind where the ball went in, fading toward the frame
			local dx = info.pos.X - self.hitX
			local near = math.exp(-(dx * dx) / (W * W * 0.09))
			cf = cf + Vector3.new(0, 0, bulge * info.net * near)
		end
		table.insert(parts, info.part)
		table.insert(cfs, self.frame * CFrame.new(0, y, 0) * cf)
	end
	workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	local settled = rise >= 1 and (not self.scoredAt or now - self.scoredAt > 1.6) and not self.sinkAt
	return settled, sink >= 1
end

function Goal:_animate()
	if self.conn then
		return
	end
	self.conn = RunService.RenderStepped:Connect(function()
		local settled, gone = self:_place(os.clock())
		if gone then
			self:Destroy()
		elseif settled then
			self.conn:Disconnect()
			self.conn = nil
		end
	end)
end

-- restPos: where the ball stops (centre of the ball). dir: flat direction of travel.
function GoalFx.Spawn(restPos: Vector3, dir: Vector3, color: Color3?, roll: number?, hidden: boolean?)
	dir = Vector3.new(dir.X, 0, dir.Z)
	dir = if dir.Magnitude > 0.01 then dir.Unit else Vector3.zAxis
	local across = dir:Cross(Vector3.yAxis)
	-- The ball stops a little more than halfway into the net (less if it barely rolls,
	-- so it still lands in front of the line)
	local inside = math.min(D * 0.55, math.max(1.5, (roll or D) * 0.6))
	local line = Vector3.new(restPos.X, 0, restPos.Z) - dir * inside
	-- Keep the frame on the pitch; the ball just ends up off-centre in the goal
	local limit = Config.PitchWidth / 2 - W / 2 - 3
	local shift = 0
	if math.abs(line.X) > limit then
		shift = (math.sign(line.X) * limit - line.X) / math.max(0.2, math.abs(across.X)) * math.sign(across.X)
		shift = math.clamp(shift, -(W / 2 - 3), W / 2 - 3)
	end
	line += across * shift
	local self = setmetatable({}, Goal)
	-- Goal space: +Z runs into the net, so the frame looks back out at the kicker
	self.frame = CFrame.lookAt(line, line - dir)
	self.linePos = line
	self.dir = dir
	self.across = across
	self.inside = inside
	self.lineAlong = math.max(0, (roll or 0) - inside)
	self.hitX = self.frame:PointToObjectSpace(restPos).X
	self.parts = {}
	self.model = Instance.new("Model")
	self.model.Name = "Goal"
	build(self, color or Color3.new(1, 1, 1))
	live[self] = true
	if not hidden then
		self:Rise()
	end
	return self
end

-- Out of the grass now (a hidden goal waits for this)
function Goal:Rise()
	if self.born then
		return
	end
	self.born = os.clock()
	self.model.Parent = folder
	self:_place(self.born)
	self:_animate()
end

function Goal:Score(big: boolean?)
	if self.scoredAt then
		return
	end
	self:Rise()
	self.scoredAt = os.clock()
	-- Your own shots hit the net harder
	self.bulge = if big then 4.6 else 3.2
	self:_animate()
	for _, e in self.pyro do
		e:Emit(if big then 60 else 25)
	end
	local lamp = self.lamp
	lamp.Brightness = 9
	TweenService:Create(lamp, TweenInfo.new(1.2), { Brightness = 2.5 }):Play()
	if big then
		-- Second round of pyro as the crowd goes up
		task.delay(0.45, function()
			if self.model.Parent then
				for _, e in self.pyro do
					e:Emit(40)
				end
			end
		end)
	end
end

-- Where the ball crosses the line, in world space (for camera shots)
function Goal:MouthPoint(height: number?): Vector3
	return self.frame * Vector3.new(self.hitX, height or 2, 0)
end

function Goal:Remove(delay: number?)
	task.delay(delay or 0, function()
		if not self.born then
			-- Never came up: nothing to sink
			self:Destroy()
		elseif self.model.Parent and not self.sinkAt then
			self.sinkAt = os.clock()
			self:_animate()
		end
	end)
end

function Goal:Destroy()
	live[self] = nil
	if self.conn then
		self.conn:Disconnect()
		self.conn = nil
	end
	self.model:Destroy()
end

function GoalFx.Near(pos: Vector3, radius: number?)
	local best, bestD = nil, radius or W
	for g in live do
		local d = (Vector3.new(pos.X, 0, pos.Z) - g.linePos).Magnitude
		if d < bestD then
			best, bestD = g, d
		end
	end
	return best
end

-- Big "GOAL!" slammed across the screen
function GoalFx.Banner(color: Color3)
	local label = Ui.text({
		Text = "GOAL!",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.38),
		Size = UDim2.fromScale(0.8, 0.22),
		Font = Enum.Font.GothamBlack,
		TextColor3 = Color3.new(1, 1, 1),
		Rotation = -8,
		ZIndex = 45,
		Parent = Ui.gui,
	})
	local grad = Instance.new("UIGradient")
	grad.Color = ColorSequence.new(Color3.new(1, 1, 1), color)
	grad.Rotation = 90
	grad.Parent = label
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 6
	stroke.Color = Color3.new(0, 0, 0)
	stroke.Parent = label
	local scale = Instance.new("UIScale")
	scale.Scale = 3
	scale.Parent = label
	label.TextTransparency = 1
	TweenService:Create(scale, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
		:Play()
	TweenService:Create(label, TweenInfo.new(0.15), { TextTransparency = 0 }):Play()
	TweenService:Create(label, TweenInfo.new(1.4, Enum.EasingStyle.Sine), { Rotation = -3 }):Play()
	task.delay(1.25, function()
		TweenService:Create(scale, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 1.6 })
			:Play()
		local fade = TweenService:Create(label, TweenInfo.new(0.35), { TextTransparency = 1 })
		fade:Play()
		TweenService:Create(stroke, TweenInfo.new(0.35), { Transparency = 1 }):Play()
		fade.Completed:Connect(function()
			label:Destroy()
		end)
	end)
end

return GoalFx
