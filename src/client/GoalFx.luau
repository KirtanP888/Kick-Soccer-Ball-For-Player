-- A goal that rises out of the grass wherever a kick is going to stop, so every kick
-- ends in the back of the net. The server decides the shot as you kick, so the client
-- knows the resting spot straight away (BallKicked) and builds the goal around it.
--   GoalFx.Spawn(restPos, dir, color, roll, hidden, style) -> goal
--     hidden: built but kept out of the world until goal:Rise()
--     style: a name from Config.GoalStyles (the server rolls one per kick)
--     goal.linePos (goal line centre), goal.dir (into the net), goal.frame (+Z into the net)
--     goal.lineAlong: how far past the landing spot the ball crosses the line
--     goal:Rise()       pops up out of the grass (Spawn does this unless hidden)
--     goal:Score(big)   pyro on the posts, lights
--     goal:Smash(big)   the ball hits the back netting: it flies back and springs in
--     goal:Pocket()     how far back the net is pushed where the ball hit (studs)
--     goal:Remove(delay) sinks back into the grass
--   GoalFx.Near(pos)  the live goal whose mouth is nearest pos (camera shots)
--   GoalFx.Banner(color) big "GOAL!" across the screen; GoalFx.ClearBanners() hides it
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
local RISE_TIME = 0.75
local SPARKS = "rbxasset://textures/particles/sparkles_main.dds"
-- The back netting: how far it flies back where the ball hits (before damping) and how
-- wide the pocket is
local SMASH_BIG, SMASH = 13, 9
local POCKET_X, POCKET_Y = W * 0.26, BACK_H * 0.55
local HIT_Y = 1.5 -- ball height when it hits the net

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end

-- What each goal looks like. tint = use the zone's colour. Names match Config.GoalStyles.
local STYLES = {
	Classic = {
		frame = { Color = rgb(245, 245, 250), Material = Enum.Material.SmoothPlastic },
		post = 1.3,
		trim = "tint",
		net = { Color = rgb(235, 240, 255), Material = Enum.Material.Neon, Transparency = 0.35 },
		rope = 0.12,
		mesh = 2.6,
		skin = { Color = rgb(220, 235, 255), Material = Enum.Material.ForceField, Transparency = 0.1 },
	},
	-- Arcade: a dark frame and everything else glowing in the zone's colour
	Neon = {
		frame = { Color = rgb(22, 22, 34), Material = Enum.Material.SmoothPlastic },
		post = 1.1,
		trim = "tint",
		net = { tint = true, Material = Enum.Material.Neon, Transparency = 0.1 },
		rope = 0.15,
		mesh = 2.3,
		skin = { tint = true, Material = Enum.Material.ForceField, Transparency = 0.15 },
	},
	-- Cage football: steel posts, hazard stripes and a fine chain-link net
	Street = {
		frame = { Color = rgb(70, 72, 80), Material = Enum.Material.DiamondPlate },
		post = 1.0,
		trim = rgb(255, 200, 40),
		net = { Color = rgb(160, 165, 175), Material = Enum.Material.Metal },
		rope = 0.09,
		mesh = 2.0,
	},
	-- Old-school: chunky wooden posts and a cotton net
	Retro = {
		frame = { Color = rgb(125, 85, 50), Material = Enum.Material.Wood },
		post = 1.7,
		net = { Color = rgb(240, 235, 220), Material = Enum.Material.Fabric },
		rope = 0.14,
		mesh = 3.2,
	},
	Ice = {
		frame = { Color = rgb(175, 225, 255), Material = Enum.Material.Glass, Transparency = 0.2 },
		post = 1.4,
		trim = rgb(120, 230, 255),
		net = { Color = rgb(205, 240, 255), Material = Enum.Material.Ice, Transparency = 0.1 },
		rope = 0.13,
		mesh = 2.6,
		skin = { Color = rgb(150, 220, 255), Material = Enum.Material.ForceField, Transparency = 0.1 },
		spark = rgb(170, 235, 255),
	},
	Golden = {
		frame = { Color = rgb(255, 200, 60), Material = Enum.Material.Foil },
		post = 1.5,
		trim = rgb(255, 255, 255),
		net = { Color = rgb(255, 215, 90), Material = Enum.Material.Neon, Transparency = 0.2 },
		rope = 0.13,
		mesh = 2.6,
		skin = { Color = rgb(255, 225, 130), Material = Enum.Material.ForceField, Transparency = 0.15 },
		spark = rgb(255, 215, 90),
	},
}

local folder = Instance.new("Folder")
folder.Name = "Goals"
folder.Parent = workspace

local live = {} -- [goal] = true
local banners = {} -- [label] = true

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

-- Style props with tint resolved to the zone colour
local function look(props, tint: Color3)
	if not props then
		return nil
	end
	local out = {}
	for k, v in props do
		if k ~= "tint" then
			out[k] = v
		end
	end
	if props.tint then
		out.Color = tint
	end
	return out
end

local function easeOutBack(x: number): number
	local c1 = 1.70158
	return 1 + (c1 + 1) * (x - 1) ^ 3 + c1 * (x - 1) ^ 2
end

local Goal = {}
Goal.__index = Goal

local function spanCf(a: Vector3, b: Vector3): CFrame
	local axis = if math.abs((b - a).Unit.Y) > 0.99 then Vector3.xAxis else Vector3.yAxis
	return CFrame.lookAt((a + b) / 2, b, axis)
end

-- Adds a part spanning local points a -> b (goal space: x across, y up, z into the net).
-- skin = how much it moves back with the netting (0 for everything but the back skin).
function Goal:_span(a: Vector3, b: Vector3, thick: number, props, skin: number?)
	local p = part(props)
	p.Size = Vector3.new(thick, thick, (b - a).Magnitude)
	self:_add(p, spanCf(a, b), skin)
	return p
end

function Goal:_add(p: BasePart, localCf: CFrame, skin: number?)
	p.CFrame = self.frame * localCf
	p.Parent = self.model
	table.insert(self.parts, { part = p, cf = localCf, skin = skin or 0, size = p.Size })
end

-- A rope of the back netting between two grid points; it stretches as they move
function Goal:_rope(a: number, b: number, thick: number, props)
	local pa, pb = self.nodes[a].pos, self.nodes[b].pos
	local p = self:_span(pa, pb, thick, props)
	local info = self.parts[#self.parts]
	info.a, info.b = a, b
	return p
end

-- Net height at depth z (the top slopes from the crossbar down to the back)
local function topAt(z: number): number
	return H + (BACK_H - H) * (z / D)
end

local function build(self, color: Color3, style)
	local frame = style.frame
	local post = style.post
	local netLine = look(style.net, color)
	local rope = style.rope
	local half = W / 2
	-- Posts and crossbar
	self:_span(Vector3.new(-half, 0, 0), Vector3.new(-half, H, 0), post, frame)
	self:_span(Vector3.new(half, 0, 0), Vector3.new(half, H, 0), post, frame)
	self:_span(Vector3.new(-half - post / 2, H, 0), Vector3.new(half + post / 2, H, 0), post, frame)
	-- Back stanchions and ground bar
	self:_span(Vector3.new(-half, 0, D), Vector3.new(-half, BACK_H, D), 0.5, frame)
	self:_span(Vector3.new(half, 0, D), Vector3.new(half, BACK_H, D), 0.5, frame)
	self:_span(Vector3.new(-half, 0.25, D), Vector3.new(half, 0.25, D), 0.5, frame)
	self:_span(Vector3.new(-half, 0.25, 0), Vector3.new(-half, 0.25, D), 0.5, frame)
	self:_span(Vector3.new(half, 0.25, 0), Vector3.new(half, 0.25, D), 0.5, frame)

	-- Glowing trim on the posts and bar
	if style.trim then
		local trim = { Color = if style.trim == "tint" then color else style.trim, Material = Enum.Material.Neon }
		local front = -post * 0.55
		for _, x in { -half, half } do
			self:_span(Vector3.new(x, 0, front), Vector3.new(x, H, front), 0.25, trim)
		end
		self:_span(Vector3.new(-half, H + post * 0.55, 0), Vector3.new(half, H + post * 0.55, 0), 0.25, trim)
	end

	-- Shimmering skin on the net (the back one moves with the ropes)
	local skin = look(style.skin, color)
	if skin then
		local back = part(skin)
		back.Size = Vector3.new(W, BACK_H, 0.1)
		self:_add(back, CFrame.new(0, BACK_H / 2, D), 0.45)
		local roof = part(skin)
		local roofLen = math.sqrt(D * D + (H - BACK_H) ^ 2)
		roof.Size = Vector3.new(W, 0.1, roofLen)
		self:_add(roof, CFrame.lookAt(Vector3.new(0, (H + BACK_H) / 2, D / 2), Vector3.new(0, BACK_H, D)))
		for _, x in { -half, half } do
			local side = part(skin)
			side.Size = Vector3.new(0.1, (H + BACK_H) / 2, D)
			self:_add(side, CFrame.new(x, (H + BACK_H) / 4, D / 2))
		end
	end

	-- Back netting: a grid of points (pinned at the posts and along the top) joined by
	-- ropes, so it can balloon out where the ball hits
	local cols = math.max(4, math.floor(W / style.mesh))
	local rows = math.max(3, math.floor(BACK_H / style.mesh))
	self.cols, self.rows = cols, rows
	self.nodes = {}
	local function node(i, j)
		return j * (cols + 1) + i + 1
	end
	for j = 0, rows + 1 do
		for i = 0, cols do
			local x = -half + i * W / cols
			local y = j * BACK_H / (rows + 1)
			table.insert(self.nodes, {
				pos = Vector3.new(x, y, D),
				-- Tied to the posts, loose along the ground, tied along the top
				hold = math.sin(math.pi * i / cols) * math.cos(0.5 * math.pi * y / BACK_H),
			})
		end
	end
	for i = 1, cols - 1 do
		for j = 0, rows do
			self:_rope(node(i, j), node(i, j + 1), rope, netLine)
		end
	end
	for j = 1, rows do
		for i = 0, cols - 1 do
			self:_rope(node(i, j), node(i + 1, j), rope, netLine)
		end
	end
	-- Roof and side ropes (they don't move)
	for i = 1, cols - 1 do
		local x = -half + i * W / cols
		self:_span(Vector3.new(x, H, 0), Vector3.new(x, BACK_H, D), rope, netLine)
	end
	local deep = math.floor(D / style.mesh)
	for k = 1, deep do
		local z = k * D / (deep + 1)
		self:_span(Vector3.new(-half, topAt(z), z), Vector3.new(half, topAt(z), z), rope, netLine)
		for _, x in { -half, half } do
			self:_span(Vector3.new(x, 0, z), Vector3.new(x, topAt(z), z), rope, netLine)
		end
	end
	for _, x in { -half, half } do
		for j = 1, rows do
			local y = j * BACK_H / (rows + 1)
			self:_span(Vector3.new(x, y, 0), Vector3.new(x, y, D), rope, netLine)
		end
	end

	-- Goal line and a six-yard box painted on the grass
	local paint = { Color = Color3.new(1, 1, 1), Material = Enum.Material.SmoothPlastic, Transparency = 0.15 }
	local function line(a, b)
		local p = part(paint)
		p.Size = Vector3.new(0.6, 0.08, (b - a).Magnitude + 0.6)
		self:_add(p, CFrame.lookAt((a + b) / 2, b))
	end
	local box = 12
	line(Vector3.new(-half - 8, 0.06, 0), Vector3.new(half + 8, 0.06, 0))
	line(Vector3.new(-half - 8, 0.06, 0), Vector3.new(-half - 8, 0.06, -box))
	line(Vector3.new(half + 8, 0.06, 0), Vector3.new(half + 8, 0.06, -box))
	line(Vector3.new(-half - 8, 0.06, -box), Vector3.new(half + 8, 0.06, -box))

	-- Floodlight under the bar so the silhouette is lit inside the frame
	local lamp = part({ Transparency = 1, Size = Vector3.new(1, 1, 1) })
	self:_add(lamp, CFrame.lookAt(Vector3.new(0, H - 1, -3), Vector3.new(0, 0, D * 0.4)))
	local spot = Instance.new("SpotLight")
	spot.Angle = 80
	spot.Range = 40
	spot.Brightness = 2.5
	spot.Color = rgb(255, 250, 235)
	spot.Face = Enum.NormalId.Front
	spot.Parent = lamp
	self.lamp = spot

	-- Pyro on top of each post, fired when it goes in
	self.pyro = {}
	local spark = style.spark or color
	for _, x in { -half, half } do
		local holder = part({ Transparency = 1, Size = Vector3.new(1, 1, 1) })
		self:_add(holder, CFrame.new(x, H + 0.6, 0))
		local e = Instance.new("ParticleEmitter")
		e.Texture = SPARKS
		e.Color = ColorSequence.new(spark, Color3.new(1, 1, 1))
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

-- How far back the netting is pushed at the hit point right now (before the pocket shape)
function Goal:_push(now: number): number
	if not self.smashAt then
		return 0
	end
	local t = now - self.smashAt
	local d = self.smashSize * math.exp(-3.2 * t) * math.sin(t * 12)
	-- It springs forward again, but not as far
	return if d < 0 then d * 0.45 else d
end

-- Pocket shape: 1 at the hit point, fading out across the net
function Goal:_pocket(pos: Vector3): number
	local dx, dy = pos.X - self.hitX, pos.Y - HIT_Y
	return math.exp(-(dx * dx) / (2 * POCKET_X * POCKET_X) - (dy * dy) / (2 * POCKET_Y * POCKET_Y))
end

function Goal:Pocket(): number
	local push = self:_push(os.clock())
	local hold = math.sin(math.pi * math.clamp((self.hitX + W / 2) / W, 0, 1))
	return push * hold * math.cos(0.5 * math.pi * HIT_Y / BACK_H)
end

-- Puts every part where it belongs this frame: popping out of the ground, the netting
-- flying back and the frame rattling after a smash.
function Goal:_place(now: number)
	local rise = if self.born then math.clamp((now - self.born) / RISE_TIME, 0, 1) else 0
	local sink = if self.sinkAt then math.clamp((now - self.sinkAt) / 0.8, 0, 1) else 0
	local y = -(H + 2) * ((1 - easeOutBack(rise)) + sink * sink)
	local push = self:_push(now)
	local rattle = 0
	if self.smashAt then
		local t = now - self.smashAt
		rattle = 0.4 * math.exp(-7 * t) * math.sin(t * 45)
	end
	local base = self.frame * CFrame.new(0, y, rattle)
	local moved = {}
	if push ~= 0 then
		for k, n in self.nodes do
			moved[k] = n.pos + Vector3.new(0, 0, push * n.hold * self:_pocket(n.pos))
		end
	end
	local parts, cfs = {}, {}
	for _, info in self.parts do
		local cf = info.cf
		if info.a then
			if push ~= 0 then
				local a, b = moved[info.a], moved[info.b]
				info.part.Size = Vector3.new(info.size.X, info.size.Y, (b - a).Magnitude)
				info.stretched = true
				cf = spanCf(a, b)
			elseif info.stretched then
				info.stretched = false
				info.part.Size = info.size
			end
		elseif info.skin > 0 and push ~= 0 then
			cf = cf + Vector3.new(0, 0, push * info.skin * self:_pocket(Vector3.new(0, BACK_H / 2, 0)))
		end
		table.insert(parts, info.part)
		table.insert(cfs, base * cf)
	end
	workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	local settled = rise >= 1 and (not self.smashAt or now - self.smashAt > 2) and not self.sinkAt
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
			-- Put any stretched ropes back exactly
			self:_place(os.clock() + 1e6)
			self.conn:Disconnect()
			self.conn = nil
		end
	end)
end

-- restPos: where the ball stops (centre of the ball). dir: flat direction of travel.
function GoalFx.Spawn(
	restPos: Vector3,
	dir: Vector3,
	color: Color3?,
	roll: number?,
	hidden: boolean?,
	styleName: string?
)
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
	self.color = color or Color3.new(1, 1, 1)
	self.style = if styleName and STYLES[styleName] then styleName else "Classic"
	self.parts = {}
	self.model = Instance.new("Model")
	self.model.Name = "Goal"
	self.model:SetAttribute("Style", self.style)
	build(self, self.color, STYLES[self.style])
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
	-- A ring of light rolls out across the grass as it pops up
	local ring = part({
		Shape = Enum.PartType.Cylinder,
		Material = Enum.Material.Neon,
		Color = self.color,
		Size = Vector3.new(0.2, 4, 4),
		CFrame = CFrame.new(self.linePos + self.dir * (D / 2) + Vector3.new(0, 0.1, 0))
			* CFrame.Angles(0, 0, math.pi / 2),
		Parent = folder,
	})
	local grow = TweenService:Create(ring, TweenInfo.new(0.55, Enum.EasingStyle.Quad), {
		Size = Vector3.new(0.2, W * 1.4, W * 1.4),
		Transparency = 1,
	})
	grow:Play()
	grow.Completed:Connect(function()
		ring:Destroy()
	end)
end

function Goal:Score(big: boolean?)
	if self.scoredAt then
		return
	end
	self:Rise()
	self.scoredAt = os.clock()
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

-- The ball hits the back netting: it flies back, springs in and the frame rattles.
-- Your own shots hit harder.
function Goal:Smash(big: boolean?)
	if self.smashAt then
		return
	end
	self:Rise()
	self.smashAt = os.clock()
	self.smashSize = if big then SMASH_BIG else SMASH
	self:_animate()
end

-- How much longer the net is worth watching after the smash (0 once it has settled)
function Goal:Linger(): number
	if not self.smashAt then
		return 0
	end
	return math.max(0, 0.9 - (os.clock() - self.smashAt))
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
	banners[label] = true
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
		if not label.Parent then
			return
		end
		TweenService:Create(scale, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 1.6 })
			:Play()
		local fade = TweenService:Create(label, TweenInfo.new(0.35), { TextTransparency = 1 })
		fade:Play()
		TweenService:Create(stroke, TweenInfo.new(0.35), { Transparency = 1 }):Play()
		fade.Completed:Connect(function()
			banners[label] = nil
			label:Destroy()
		end)
	end)
end

-- Gets any GOAL! banner out of the way fast (the odds cutscene is starting)
function GoalFx.ClearBanners()
	for label in banners do
		banners[label] = nil
		local fade = TweenService:Create(label, TweenInfo.new(0.15), { TextTransparency = 1 })
		fade:Play()
		local stroke = label:FindFirstChildOfClass("UIStroke")
		if stroke then
			TweenService:Create(stroke, TweenInfo.new(0.15), { Transparency = 1 }):Play()
		end
		fade.Completed:Connect(function()
			label:Destroy()
		end)
	end
end

return GoalFx
