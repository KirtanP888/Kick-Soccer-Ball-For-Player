-- Copy of the game's src/shared/BallLook.luau (main), so the ad's balls match the game's.
-- The classic football pattern: 12 dark pentagons on a white ball, laid out like a real
-- truncated-icosahedron ball (each pentagon sits on a vertex of an icosahedron, pointing
-- at its five neighbours).
--   BallLook.Dress(ball, detail)  adds the patches as welded, massless child parts
--     detail "full": true pentagons bent over the curve (10 thin parts each), for the
--       balls the camera follows
--     detail "light": one flat disc each, for the many balls around the plots
-- The patches are children of the ball, so the code that animates footballers (which only
-- moves the model's own children) and Cosmetics.StyleBall (which paints a ball's child
-- parts as its panels) work unchanged. They follow the ball's Transparency and
-- LocalTransparencyModifier, so hiding a ball hides its pattern too.
local BallLook = {}

local PHI = (1 + math.sqrt(5)) / 2

-- Icosahedron vertices on the unit sphere
local VERTS = {}
for _, v in
	{
		Vector3.new(0, 1, PHI),
		Vector3.new(0, 1, -PHI),
		Vector3.new(0, -1, PHI),
		Vector3.new(0, -1, -PHI),
		Vector3.new(1, PHI, 0),
		Vector3.new(1, -PHI, 0),
		Vector3.new(-1, PHI, 0),
		Vector3.new(-1, -PHI, 0),
		Vector3.new(PHI, 0, 1),
		Vector3.new(PHI, 0, -1),
		Vector3.new(-PHI, 0, 1),
		Vector3.new(-PHI, 0, -1),
	}
do
	table.insert(VERTS, v.Unit)
end

-- Each vertex's five neighbours (the closest other vertices)
local NEIGHBOURS = {}
for i, v in VERTS do
	local list = {}
	for j, w in VERTS do
		if i ~= j then
			table.insert(list, { w = w, d = (w - v).Magnitude })
		end
	end
	table.sort(list, function(a, b)
		return a.d < b.d
	end)
	NEIGHBOURS[i] = { list[1].w, list[2].w, list[3].w, list[4].w, list[5].w }
end

-- Pentagon circumradius as a share of the ball radius (a real ball's is ~0.34), and how
-- far the patch plane sits out from the centre (just outside the surface, so it shows)
local PENT_R = 0.35
local LIFT = 1.004
-- The bent pentagons' corners sit this far out (the middle of each facet dips just under
-- the corners, and the facet's own thickness keeps it above the surface)
local FAN_LIFT = 1.008
local THICK = 0.03 -- of the radius

local function basePart(className: string): BasePart
	local p = Instance.new(className) :: BasePart
	p.Name = "Panel"
	p.Anchored = false
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	p.Color = Color3.fromRGB(22, 22, 26)
	return p
end

-- A thin right-triangle wedge: right angle at c, legs to a and b (all in one plane)
local function wedge(c: Vector3, a: Vector3, b: Vector3, thick: number): BasePart
	local h = (a - c).Magnitude
	local l = (b - c).Magnitude
	local y = (a - c) / h
	local z = -(b - c) / l
	local x = y:Cross(z)
	local w = basePart("WedgePart")
	w.Size = Vector3.new(thick, h, l)
	w.CFrame = CFrame.fromMatrix(c + (a - c) / 2 + (b - c) / 2, x, y, z)
	return w
end

-- The parts of one pentagon, in ball space (ball centre at the origin), radius R
local function pentagon(i: number, R: number, detail: string): { BasePart }
	local n = VERTS[i]
	local center = n * R * LIFT
	local thick = R * THICK
	-- "Up" in the patch plane points at the first neighbour; the corners point at all five
	local w0 = NEIGHBOURS[i][1]
	local up = (w0 - n * n:Dot(w0)).Unit
	local right = up:Cross(n)
	local r = R * PENT_R
	if detail ~= "full" then
		-- One disc with the same area as the pentagon
		local d = basePart("Part")
		d.Shape = Enum.PartType.Cylinder
		local dia = 2 * r * 0.87
		d.Size = Vector3.new(thick, dia, dia)
		d.CFrame = CFrame.fromMatrix(center, n, up, n:Cross(up))
		return { d }
	end
	-- Regular pentagon, top corner on `up`, bent over the ball: five triangles fanning out
	-- from its centre with every corner on the surface, so it hugs the curve instead of
	-- sticking out at the edges like a flat plate. Each triangle is two right-angle wedges.
	local fanC = n * R * FAN_LIFT
	local corners = {}
	for k = 0, 4 do
		local a = math.rad(90 + 72 * k)
		local flat = center + (right * math.cos(a) + up * math.sin(a)) * r
		corners[k + 1] = flat.Unit * R * FAN_LIFT
	end
	local parts = {}
	for k = 1, 5 do
		local c1, c2 = corners[k], corners[k % 5 + 1]
		local mid = (c1 + c2) / 2
		table.insert(parts, wedge(mid, fanC, c1, thick))
		table.insert(parts, wedge(mid, fanC, c2, thick))
	end
	return parts
end

-- Patterns are built once per (detail, radius) and cloned
local templates = {}

local function template(detail: string, R: number): { { part: BasePart, offset: CFrame } }
	local key = detail .. ":" .. string.format("%.3f", R)
	local t = templates[key]
	if t then
		return t
	end
	t = {}
	for i = 1, #VERTS do
		for _, p in pentagon(i, R, detail) do
			table.insert(t, { part = p, offset = p.CFrame })
		end
	end
	templates[key] = t
	return t
end

function BallLook.Dress(ball: BasePart, detail: string?)
	if ball:GetAttribute("Dressed") then
		return
	end
	ball:SetAttribute("Dressed", true)
	-- Old knobbly panels from before, if any
	for _, c in ball:GetChildren() do
		if c:IsA("BasePart") then
			c:Destroy()
		end
	end
	local R = math.min(ball.Size.X, ball.Size.Y, ball.Size.Z) / 2
	local panels = {}
	for _, info in template(detail or "full", R) do
		local p = info.part:Clone()
		p.CFrame = ball.CFrame * info.offset
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = ball
		weld.Part1 = p
		weld.Parent = p
		p.Parent = ball
		table.insert(panels, p)
	end
	local function sync()
		-- (read guarded: offline test doubles of parts have no LocalTransparencyModifier)
		local ok, ltm = pcall(function()
			return ball.LocalTransparencyModifier
		end)
		for _, p in panels do
			p.Transparency = ball.Transparency
			if ok then
				p.LocalTransparencyModifier = ltm
			end
		end
	end
	sync()
	ball:GetPropertyChangedSignal("Transparency"):Connect(sync)
	ball:GetPropertyChangedSignal("LocalTransparencyModifier"):Connect(sync)
end

return BallLook
