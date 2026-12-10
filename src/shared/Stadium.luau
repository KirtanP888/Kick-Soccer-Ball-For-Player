-- The long pitch and its surroundings, built one stretch at a time. Every zone is its own
-- venue, so kicking farther feels like moving up the football pyramid:
--   1 Sunday League  a park: white fence, trees, hills
--   2 Lower Leagues  a covered terrace with terraced houses behind
--   3 Pro Leagues    red two-tier stands
--   4 Top Flight     blue two-tier stands with an LED ring
--   5 Champions      a tall navy arena with star badges
--   6 Ballon d'Or    a black and gold arena
--   7 GOAT Zone      a huge white and silver super-stadium
-- A gate arch over the pitch announces each new zone.
-- The server builds the stretch by the plots (BACK_Z to NEAR_END) plus invisible collision
-- for the whole length. Clients build the rest in chunks near the camera and the ball
-- (client/FieldStream.luau): full detail close up, a cheap version a little farther out,
-- nothing at all beyond that.
local Config = require(script.Parent.Config)

local Stadium = {}

local W = Config.PitchWidth
local L = Config.PitchLength
local HALF = W / 2
Stadium.BACK_Z = -200 -- deep enough for the plots behind the kick line
Stadium.END_Z = L + 18
-- Chunk edges sit on the 20-stud mowing grid so stripes line up across chunks
Stadium.NEAR_END = 490
Stadium.CHUNK = 260
local MAX_PART = 2000

local BRANDS = { "NYKEE", "ADIBAS", "PUMBA", "BLOX COLA", "POWER KICK", "UMBROKE", "GOOOAL!", "PEPSY" }
local BRAND_COLORS = {
	Color3.fromRGB(230, 40, 40),
	Color3.fromRGB(30, 30, 30),
	Color3.fromRGB(240, 200, 30),
	Color3.fromRGB(200, 20, 40),
	Color3.fromRGB(30, 120, 255),
	Color3.fromRGB(20, 160, 80),
	Color3.fromRGB(255, 120, 0),
	Color3.fromRGB(20, 60, 180),
}
local rgb = Color3.fromRGB

------------------------------------------------------------------------
-- Helpers
------------------------------------------------------------------------

-- Anchored smooth part. Splits Z runs longer than Roblox allows (2048) into pieces.
-- Extra defaults (e.g. CanCollide = false on clients) come from `base`.
function Stadium.part(props, base)
	local size = props.Size
	if size and size.Z > MAX_PART and props.Position and not props.CFrame then
		local count = math.ceil(size.Z / MAX_PART)
		local seg = size.Z / count
		local first
		for i = 1, count do
			local sub = table.clone(props)
			sub.Size = Vector3.new(size.X, size.Y, seg)
			sub.Position = props.Position + Vector3.new(0, 0, -size.Z / 2 + seg * (i - 0.5))
			local made = Stadium.part(sub, base)
			first = first or made
		end
		return first
	end
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	if base then
		for k, v in base do
			p[k] = v
		end
	end
	for k, v in props do
		if k ~= "Parent" then
			p[k] = v
		end
	end
	p.Parent = props.Parent
	return p
end

function Stadium.label(parent, text, color, font)
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.Font = font or Enum.Font.FredokaOne
	t.TextScaled = true
	t.Text = text
	t.TextColor3 = color or Color3.new(1, 1, 1)
	local s = Instance.new("UIStroke")
	s.Thickness = 3
	s.Parent = t
	t.Parent = parent
	return t
end

function Stadium.surfaceText(p: BasePart, face: Enum.NormalId, text: string, color: Color3?, bg: Color3?)
	local sg = Instance.new("SurfaceGui")
	sg.Face = face
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = 20
	sg.LightInfluence = 0
	sg.Parent = p
	if bg then
		local f = Instance.new("Frame")
		f.Size = UDim2.fromScale(1, 1)
		f.BackgroundColor3 = bg
		f.BorderSizePixel = 0
		f.Parent = sg
	end
	local t = Stadium.label(sg, text, color)
	t.Size = UDim2.fromScale(0.94, 0.8)
	t.Position = UDim2.fromScale(0.03, 0.1)
	return t
end

local function inRange(z, z0, z1)
	return z >= z0 and z < z1
end

-- Frame at a sideline: local +X points away from the pitch, local Z runs along it.
local function sideFrame(side: number, z: number): CFrame
	local f = CFrame.new(side * (HALF + 2.5), 0, z)
	return if side > 0 then f else f * CFrame.Angles(0, math.pi, 0)
end

-- A grid position along the pitch that doesn't depend on where the chunk starts
local function gridFrom(z0, step)
	return math.ceil(z0 / step) * step
end

------------------------------------------------------------------------
-- Three-tier bowl (zones 3 to 7, both ends): tall enough, with a deep roof, that a kick
-- never shows open sky over the stands. The chase camera rides just above the ball, and
-- the longest kicks peak around 450 studs up (Config.FlightHeight), so the back wall
-- and roof sit above that in every zone (540 x the zone's scale: 432 to 729 studs).
------------------------------------------------------------------------

local LOWER_STEPS, LOWER_DEPTH = 6, 7
local CONCOURSE_X, CONCOURSE_DEPTH = 42, 6
local UPPER_X, UPPER_STEPS, UPPER_DEPTH = 48, 8, 7
local BOX_X, BOX_DEPTH = 104, 6 -- row of executive boxes between the upper and top tiers
local TOP_X, TOP_STEPS, TOP_DEPTH = 110, 10, 7
local BACK_X = TOP_X + TOP_STEPS * TOP_DEPTH
local ROOF_W = 150
Stadium.STAND_DEPTH = BACK_X + 3

-- One stand of `length` studs along local Z. `frame` sits at the pitch-side edge, ground
-- level, middle of the stand. `s` is the style (colors, scale, LED, crowd, roof).
local function stand(part, frame: CFrame, length: number, lod: boolean, rng, s, noFans: boolean?)
	local k = s.scale or 1
	local function block(name, x, depth, h, color)
		return part({
			Name = name,
			Size = Vector3.new(depth, h, length),
			CFrame = frame * CFrame.new(x + depth / 2, h / 2, 0),
			Color = color,
			Material = Enum.Material.Concrete,
		})
	end
	-- Lower tier with a blocky crowd
	for step = 0, LOWER_STEPS - 1 do
		local x = step * LOWER_DEPTH
		local h = (10 + step * 5) * k
		block("Stand", x, LOWER_DEPTH, h, s.lower)
		if not lod and not noFans then
			for along = -length / 2 + 4, length / 2 - 4, 14 do
				if rng:NextNumber() < (s.crowd or 0.55) then
					part({
						Name = "Fan",
						Size = Vector3.new(2, 3, 2),
						CFrame = frame * CFrame.new(
							x + LOWER_DEPTH / 2 + rng:NextNumber(-1.5, 1.5),
							h + 1.5,
							along + rng:NextNumber(-2, 2)
						),
						Color = if s.fanColor then s.fanColor(rng) else Color3.fromHSV(rng:NextNumber(), 0.6, 0.9),
						Material = s.fanMaterial or Enum.Material.SmoothPlastic,
						CanCollide = false,
						CastShadow = false,
					})
				end
			end
		end
	end
	-- Concourse wall between the tiers, with a painted club-colour band
	local concourseH = 44 * k
	block("Concourse", CONCOURSE_X, CONCOURSE_DEPTH, concourseH, s.wall)
	if s.led then
		part({
			Name = "ClubBand",
			Size = Vector3.new(0.4, 3, length),
			CFrame = frame * CFrame.new(CONCOURSE_X - 0.1, concourseH - 4, 0),
			Color = s.led,
			Material = Enum.Material.SmoothPlastic,
			CanCollide = false,
		})
	end
	-- Crests on the concourse (Champions stars, gold medals, GOAT emblems)
	if s.badge and not lod then
		for along = gridFrom(-length / 2 + 30, 60), length / 2 - 30, 60 do
			part({
				Name = "Badge",
				Shape = Enum.PartType.Cylinder,
				Size = Vector3.new(0.6, 9, 9),
				CFrame = frame * CFrame.new(CONCOURSE_X - 0.4, concourseH - 14, along),
				Color = s.badge,
				Material = Enum.Material.Metal,
				CanCollide = false,
			})
		end
	end
	-- Upper tier: a packed crowd reads as one colorful strip per row from down here
	for step = 0, UPPER_STEPS - 1 do
		local x = UPPER_X + step * UPPER_DEPTH
		local h = (48 + step * 7) * k
		block("UpperStand", x, UPPER_DEPTH, h, s.upper)
		if not lod then
			part({
				Name = "Crowd",
				Size = Vector3.new(UPPER_DEPTH - 2, 1.6, length - 2),
				CFrame = frame * CFrame.new(x + UPPER_DEPTH / 2, h + 0.8, 0),
				Color = if s.fanColor then s.fanColor(rng) else Color3.fromHSV(rng:NextNumber(), 0.45, 0.75),
				Material = s.fanMaterial or Enum.Material.Fabric,
				CanCollide = false,
				CastShadow = false,
			})
		end
	end
	-- Executive boxes: a wall with a strip of tinted glass
	local boxH = 128 * k
	block("Boxes", BOX_X, BOX_DEPTH, boxH, s.wall)
	part({
		Name = "BoxGlass",
		Size = Vector3.new(0.4, 7, length),
		CFrame = frame * CFrame.new(BOX_X - 0.1, boxH - 8, 0),
		Color = rgb(60, 75, 90),
		Material = Enum.Material.Glass,
		Transparency = 0.2,
		CanCollide = false,
	})
	-- Top tier, rising steeply
	for step = 0, TOP_STEPS - 1 do
		local x = TOP_X + step * TOP_DEPTH
		local h = (136 + step * 36) * k
		block("TopStand", x, TOP_DEPTH, h, s.upper)
		if not lod then
			part({
				Name = "Crowd",
				Size = Vector3.new(TOP_DEPTH - 2, 1.6, length - 2),
				CFrame = frame * CFrame.new(x + TOP_DEPTH / 2, h + 0.8, 0),
				Color = if s.fanColor then s.fanColor(rng) else Color3.fromHSV(rng:NextNumber(), 0.4, 0.7),
				Material = s.fanMaterial or Enum.Material.Fabric,
				CanCollide = false,
				CastShadow = false,
			})
		end
	end
	-- Back wall and a deep roof sloping down toward the pitch, reaching out over the
	-- touchline so looking up from a kick shows roof, not sky
	local backH = 540 * k
	block("StandBack", BACK_X, 3, backH, s.wall)
	local roof = part({
		Name = "Roof",
		Size = Vector3.new(ROOF_W, 3, length),
		CFrame = frame * CFrame.new(BACK_X + 3 - ROOF_W / 2, backH + 1, 0) * CFrame.Angles(0, 0, math.rad(6)),
		Color = s.roof,
		Material = Enum.Material.Metal,
	})
	-- Floodlights hang under the roof's front edge
	local lampAt = roof.CFrame * CFrame.new(-ROOF_W / 2 + 4, -3, 0)
	for along = gridFrom(-length / 2 + 20, 60), length / 2 - 20, 60 do
		part({
			Name = "RoofLamp",
			Size = Vector3.new(6, 2, 10),
			CFrame = lampAt * CFrame.new(0, 0, along),
			Color = rgb(255, 250, 235),
			Material = Enum.Material.Glass,
			CanCollide = false,
		})
	end
	if s.roofEdge then
		part({
			Name = "RoofEdge",
			Size = Vector3.new(1.2, 1.2, length),
			CFrame = roof.CFrame * CFrame.new(-ROOF_W / 2, -0.6, 0),
			Color = s.roofEdge,
			Material = Enum.Material.Metal,
			CanCollide = false,
		})
	end
end

------------------------------------------------------------------------
-- Zone themes
------------------------------------------------------------------------

local function sidelineWall(part, side, z, len, color, height, material)
	part({
		Name = "SideWall",
		Size = Vector3.new(2, height, len),
		Position = Vector3.new(side * (HALF + 1), height / 2, z),
		Color = color,
		Material = material or Enum.Material.SmoothPlastic,
	})
end

local function adBoards(part, side, z0, z1, neon)
	local first = math.max(0, math.ceil((z0 - 10) / 70))
	local z = 10 + first * 70
	while z < z1 and z <= L - 20 do
		local n = (z - 10) // 70 + 1
		local bi = (n + (if side > 0 then 3 else 0)) % #BRANDS + 1
		local len = math.min(42, z1 - z)
		local color = (neon or BRAND_COLORS[bi]):Lerp(rgb(90, 90, 90), 0.15)
		local board = part({
			Name = "AdBoard",
			Size = Vector3.new(1, 4, len),
			Position = Vector3.new(side * (HALF - 0.6), 2.2, z + len / 2),
			Color = color,
			Material = Enum.Material.SmoothPlastic,
		})
		Stadium.surfaceText(
			board,
			if side > 0 then Enum.NormalId.Left else Enum.NormalId.Right,
			BRANDS[bi],
			Color3.new(1, 1, 1),
			color
		)
		z += 70
	end
end

-- Floodlight towers on a fixed grid so they don't jump between chunks
local function towers(part, side, z0, z1, every, x, height, color, lod)
	local fz = gridFrom(z0 + 60, every) - 60
	while fz < z1 and fz <= L do
		local fx = side * (HALF + 2.5 + x)
		part({
			Name = "LightPole",
			Size = Vector3.new(3, height, 3),
			Position = Vector3.new(fx, height / 2, fz),
			Color = rgb(80, 80, 90),
		})
		local panel = part({
			Name = "LightPanel",
			Size = Vector3.new(20, 12, 2),
			CFrame = CFrame.lookAt(Vector3.new(fx, height + 2, fz), Vector3.new(0, 0, fz + 300)),
			Color = color,
			Material = Enum.Material.Glass,
		})
		if not lod then
			local sl = Instance.new("SpotLight")
			sl.Angle = 70
			sl.Range = 60
			sl.Brightness = 1
			sl.Parent = panel
		end
		fz += every
	end
end

local Themes = {}

-- 1. Sunday League: a park pitch, white fence, trees and a hill all round
Themes[1] = {
	grass = { rgb(98, 170, 74), rgb(90, 158, 68) },
	stripe = 40,
	pattern = "park",
	sides = function(part, side, z0, z1, lod, rng)
		local len, mid = z1 - z0, (z0 + z1) / 2
		local white = rgb(240, 240, 235)
		for _, y in { 1.2, 2.6 } do
			part({
				Name = "Fence",
				Size = Vector3.new(0.5, 0.5, len),
				Position = Vector3.new(side * (HALF + 1), y, mid),
				Color = white,
				Material = Enum.Material.WoodPlanks,
			})
		end
		-- Hill behind the trees (stepped, so it reads as rolling banks of grass)
		-- Rising banks of hills and a tall wooded ridge behind, so the park is a valley
		for i, h in { 70, 120, 190, 280, 380 } do
			part({
				Name = "Hill",
				Size = Vector3.new(34, h, len),
				Position = Vector3.new(side * (HALF + 38 + i * 32), h / 2, mid),
				Color = rgb(72, 132, 60):Lerp(rgb(50, 95, 48), i / 5),
				Material = Enum.Material.Grass,
			})
		end
		if lod then
			part({
				Name = "TreeLine",
				Size = Vector3.new(40, 46, len),
				Position = Vector3.new(side * (HALF + 30), 23, mid),
				Color = rgb(55, 120, 50),
				Material = Enum.Material.Grass,
			})
			return
		end
		for z = gridFrom(z0, 10), z1 - 1, 10 do
			part({
				Name = "FencePost",
				Size = Vector3.new(0.7, 3.4, 0.7),
				Position = Vector3.new(side * (HALF + 1), 1.7, z),
				Color = white,
				Material = Enum.Material.Wood,
			})
		end
		for row, x in { 16, 34, 52 } do
			for z = gridFrom(z0, 22) + row * 7, z1 - 1, 22 do
				-- Voxel tree: a dark square trunk and a crown of big tilted cubes, with a soft
				-- shadow blob on the grass. Every block carries the tree's x, z so the
				-- Trading Hut can clear whole trees.
				local h = 12 + row * 5 + rng:NextNumber(0, 6)
				local tx = side * (HALF + x + rng:NextNumber(-3, 3))
				local function block(name, size, cf, color, material, shadow)
					local p = part({
						Name = name,
						Size = size,
						CFrame = cf,
						Color = color,
						Material = material,
						CanCollide = shadow == nil,
						CanQuery = shadow == nil,
						CastShadow = shadow == nil,
					})
					p:SetAttribute("TreeX", tx)
					p:SetAttribute("TreeZ", z)
					return p
				end
				local at = CFrame.new(tx, 0, z)
				local trunkW = 2.6 + row * 0.4
				block(
					"Trunk",
					Vector3.new(trunkW, h, trunkW),
					at * CFrame.new(0, h / 2, 0) * CFrame.Angles(0, rng:NextNumber(0, 1.5), 0),
					rgb(44, 28, 24),
					Enum.Material.SmoothPlastic
				)
				-- Crown: one big cube on top and a ring of tilted ones round it, each a
				-- slightly different green so the faces read in the light
				local u = 10 + row * 3 -- main cube edge
				local top = h + u * 0.35
				local function leaf(edge, dx, dy, dz)
					local green = rgb(36, 92, 38):Lerp(rgb(70, 140, 52), rng:NextNumber())
					block(
						"Leaves",
						Vector3.new(edge, edge * rng:NextNumber(0.85, 1.1), edge),
						at
							* CFrame.new(dx, top + dy, dz)
							* CFrame.Angles(
								rng:NextNumber(-0.35, 0.35),
								rng:NextNumber(0, math.pi),
								rng:NextNumber(-0.35, 0.35)
							),
						green,
						Enum.Material.SmoothPlastic
					)
				end
				leaf(u, 0, 0, 0)
				for i = 0, 2 do
					local a = i * 2.1 + rng:NextNumber(0, 1)
					leaf(u * 0.7, math.cos(a) * u * 0.65, -u * 0.15 + rng:NextNumber(-1, 2), math.sin(a) * u * 0.65)
				end
				-- Soft shadow blob on the grass under the crown
				local d = u * 2.2
				local blob = block(
					"TreeShadow",
					Vector3.new(0.2, d, d),
					at * CFrame.new(0, 0.12, 0) * CFrame.Angles(0, 0, math.pi / 2),
					rgb(20, 45, 18),
					Enum.Material.SmoothPlastic,
					true
				)
				blob.Shape = Enum.PartType.Cylinder
				blob.Transparency = 0.55
			end
		end
		-- A few people watching from the touchline
		for z = gridFrom(z0, 30), z1 - 1, 30 do
			if rng:NextNumber() < 0.35 then
				part({
					Name = "Fan",
					Size = Vector3.new(2, 5, 2),
					Position = Vector3.new(side * (HALF + 5 + rng:NextNumber(0, 4)), 2.5, z + rng:NextNumber(-8, 8)),
					Color = Color3.fromHSV(rng:NextNumber(), 0.5, 0.8),
					CanCollide = false,
				})
			end
		end
	end,
}

-- 2. Lower Leagues: brick wall, a covered terrace, terraced houses behind
Themes[2] = {
	grass = { rgb(80, 165, 66), rgb(68, 148, 58) },
	stripe = 20,
	ads = true,
	sides = function(part, side, z0, z1, lod, rng)
		local len, mid = z1 - z0, (z0 + z1) / 2
		local brick = rgb(150, 72, 52)
		sidelineWall(part, side, mid, len, brick, 14, Enum.Material.Brick)
		local frame = sideFrame(side, mid)
		for step = 0, 7 do
			local h = 2 + step * 3
			part({
				Name = "Terrace",
				Size = Vector3.new(4, h, len),
				CFrame = frame * CFrame.new(2 + step * 4, h / 2, 0),
				Color = rgb(120, 120, 125),
				Material = Enum.Material.Concrete,
			})
			if not lod then
				for along = -len / 2 + 5, len / 2 - 5, 12 do
					if rng:NextNumber() < 0.3 then
						part({
							Name = "Fan",
							Size = Vector3.new(2, 4.5, 2),
							CFrame = frame * CFrame.new(2 + step * 4, h + 2.25, along + rng:NextNumber(-3, 3)),
							Color = Color3.fromHSV(rng:NextNumber(), 0.55, 0.85),
							CanCollide = false,
							CastShadow = false,
						})
					end
				end
			end
		end
		part({
			Name = "TerraceBack",
			Size = Vector3.new(2, 70, len),
			CFrame = frame * CFrame.new(35, 35, 0),
			Color = brick,
			Material = Enum.Material.Brick,
		})
		part({
			Name = "TinRoof",
			Size = Vector3.new(36, 1, len),
			CFrame = frame * CFrame.new(18, 70, 0) * CFrame.Angles(0, 0, math.rad(6)),
			Color = rgb(115, 120, 125),
			Material = Enum.Material.CorrodedMetal,
		})
		-- Tall blocks of flats behind the houses: a town hemming the ground in
		part({
			Name = "Flats",
			Size = Vector3.new(60, 420, len),
			CFrame = frame * CFrame.new(130, 210, 0),
			Color = rgb(150, 140, 128),
			Material = Enum.Material.Concrete,
		})
		if lod then
			part({
				Name = "Houses",
				Size = Vector3.new(50, 94, len),
				CFrame = frame * CFrame.new(62, 47, 0),
				Color = rgb(140, 80, 60),
				Material = Enum.Material.Brick,
			})
			return
		end
		for along = -len / 2 + 5, len / 2 - 5, 30 do
			part({
				Name = "RoofPillar",
				Size = Vector3.new(1, 68, 1),
				CFrame = frame * CFrame.new(2, 34, along),
				Color = rgb(60, 70, 60),
			})
		end
		-- Terraced houses: a row of tall narrow houses with dark roofs
		local hx = side * (HALF + 2.5 + 62)
		for z = gridFrom(z0, 24), z1 - 1, 24 do
			local w = math.min(24, z1 - z)
			local h = 78 + rng:NextNumber(0, 18)
			part({
				Name = "House",
				Size = Vector3.new(50, h, w),
				Position = Vector3.new(hx, h / 2, z + w / 2),
				Color = rgb(150, 85, 62):Lerp(rgb(185, 150, 120), rng:NextNumber()),
				Material = Enum.Material.Brick,
			})
			part({
				Name = "HouseRoof",
				Size = Vector3.new(52, 6, w),
				Position = Vector3.new(hx, h + 3, z + w / 2),
				Color = rgb(60, 60, 70),
				Material = Enum.Material.Slate,
			})
		end
		-- Rows of windows on the flats (dark glass, not lit)
		for y = 30, 400, 22 do
			part({
				Name = "FlatWindows",
				Size = Vector3.new(0.4, 8, len - 4),
				CFrame = frame * CFrame.new(99.9, y, 0),
				Color = rgb(55, 65, 75),
				Material = Enum.Material.Glass,
				CanCollide = false,
			})
		end
		towers(part, side, z0, z1, 450, 40, 70, rgb(255, 245, 210), lod)
	end,
}

-- Zones 3 to 11: a two-tier arena in the given style
local function arena(style, opts)
	return {
		style = style,
		grass = opts.grass,
		stripe = opts.stripe or 20,
		pattern = opts.pattern,
		ads = true,
		adsColor = opts.adsColor,
		sides = function(part, side, z0, z1, lod, rng)
			local len, mid = z1 - z0, (z0 + z1) / 2
			sidelineWall(part, side, mid, len, style.wall, 22)
			stand(part, sideFrame(side, mid), len, lod, rng, style)
		end,
	}
end

-- 3. Pro Leagues: red two-tier stands
Themes[3] = arena({
	lower = rgb(150, 50, 52),
	upper = rgb(125, 40, 44),
	wall = rgb(70, 30, 34),
	roof = rgb(210, 210, 215),
	scale = 0.8,
	crowd = 0.45,
}, { grass = { rgb(76, 170, 64), rgb(62, 150, 54) }, pattern = "checker" })

-- 4. Top Flight: blue two-tier stands with an LED ring
Themes[4] = arena({
	lower = rgb(70, 75, 90),
	upper = rgb(58, 62, 78),
	wall = rgb(28, 45, 100),
	roof = rgb(225, 228, 235),
	led = rgb(80, 170, 255),
}, { grass = { rgb(72, 172, 62), rgb(58, 150, 52) }, pattern = "diagonal" })

-- 5. Champions: a tall navy arena, white LED, star badges
Themes[5] = arena({
	lower = rgb(30, 36, 80),
	upper = rgb(22, 27, 62),
	wall = rgb(12, 14, 38),
	roof = rgb(40, 46, 80),
	led = rgb(200, 205, 215),
	badge = rgb(215, 218, 225),
	scale = 1.15,
	crowd = 0.7,
}, {
	grass = { rgb(60, 160, 70), rgb(48, 140, 60) },
	pattern = "rings",
})

-- 6. Ballon d'Or: black and gold
Themes[6] = arena({
	lower = rgb(32, 28, 22),
	upper = rgb(24, 21, 16),
	wall = rgb(18, 15, 10),
	roof = rgb(176, 148, 72),
	led = rgb(180, 150, 80),
	badge = rgb(190, 160, 85),
	scale = 1.25,
	crowd = 0.7,
	fanColor = function(rng)
		return Color3.fromHSV(
			0.1 + rng:NextNumber() * 0.06,
			0.5 + rng:NextNumber() * 0.4,
			0.75 + rng:NextNumber() * 0.25
		)
	end,
}, {
	grass = { rgb(64, 150, 62), rgb(52, 132, 54) },
	pattern = "argyle",
	adsColor = rgb(120, 98, 45),
})

-- 7. World Cup: deep teal with a gold trophy band, big checks mowed in
Themes[7] = arena({
	lower = rgb(22, 92, 110),
	upper = rgb(17, 76, 94),
	wall = rgb(8, 40, 52),
	roof = rgb(238, 238, 242),
	led = rgb(255, 210, 90),
	badge = rgb(255, 210, 90),
	scale = 1.3,
	crowd = 0.75,
}, {
	grass = { rgb(72, 168, 66), rgb(56, 146, 56) },
	pattern = "checker",
	stripe = 40,
})

-- 8. Club Legends: claret and blue, diagonal cut
Themes[8] = arena({
	lower = rgb(112, 30, 46),
	upper = rgb(94, 24, 40),
	wall = rgb(50, 12, 22),
	roof = rgb(206, 208, 214),
	led = rgb(120, 190, 255),
	badge = rgb(120, 190, 255),
	scale = 1.32,
	crowd = 0.75,
}, {
	grass = { rgb(68, 162, 62), rgb(54, 142, 54) },
	pattern = "diagonal",
	adsColor = rgb(90, 24, 40),
})

-- 9. Hall of Fame: cream marble and bronze, rings mowed round the centre spots
Themes[9] = arena({
	lower = rgb(212, 202, 186),
	upper = rgb(192, 180, 162),
	wall = rgb(90, 62, 40),
	roof = rgb(150, 105, 60),
	roofEdge = rgb(215, 165, 95),
	led = rgb(215, 165, 95),
	badge = rgb(215, 165, 95),
	scale = 1.36,
	crowd = 0.78,
}, {
	grass = { rgb(74, 160, 66), rgb(60, 140, 58) },
	pattern = "rings",
	adsColor = rgb(110, 78, 46),
})

-- 10. Dream Team: a night-purple arena with neon pink trim and argyle grass
Themes[10] = arena({
	lower = rgb(48, 24, 74),
	upper = rgb(38, 19, 60),
	wall = rgb(20, 10, 34),
	roof = rgb(34, 26, 56),
	led = rgb(255, 90, 220),
	badge = rgb(255, 90, 220),
	scale = 1.4,
	crowd = 0.8,
	fanColor = function(rng)
		return Color3.fromHSV(0.75 + rng:NextNumber() * 0.2, 0.5 + rng:NextNumber() * 0.4, 1)
	end,
}, {
	grass = { rgb(62, 152, 70), rgb(46, 128, 60) },
	pattern = "argyle",
	adsColor = rgb(70, 30, 100),
})

-- 11. GOAT Zone: a huge white and silver super-stadium with a club crest band
Themes[11] = arena({
	lower = rgb(196, 198, 204),
	upper = rgb(176, 179, 186),
	wall = rgb(70, 74, 82),
	roof = rgb(232, 232, 235),
	roofEdge = rgb(150, 154, 160),
	led = rgb(150, 120, 60),
	badge = rgb(185, 155, 80),
	scale = 1.45,
	crowd = 0.85,
}, {
	grass = { rgb(70, 160, 64), rgb(56, 142, 56) },
	pattern = "checker",
})

Stadium.Themes = Themes

-- The plots end gets the Top Flight look (it matches the blue back wall); the far end
-- gets the GOAT arena
local HOME_STYLE = Themes[4].style
local END_STYLE = Themes[#Themes].style
local endLength = 2 * (HALF + 2.5 + Stadium.STAND_DEPTH)

------------------------------------------------------------------------
-- Mowing patterns and paint on the grass (full detail only). Everything sits on a
-- fixed grid along the pitch, so a chunk looks the same every time it is rebuilt and
-- neighbouring chunks line up. Patterns stay inside their own zone.
------------------------------------------------------------------------

local MOW_Y = 0.025 -- a pattern piece's centre (0.05 thick, on the grass at y = 0)
local PAINT_Y = 0.07 -- painted lines sit just above the patterns

local function mow(part, size, cf, color)
	return part({
		Name = "Mow",
		Size = size,
		CFrame = cf,
		Color = color,
		Material = Enum.Material.Grass,
		CanCollide = false,
		CastShadow = false,
	})
end

-- z0..z1: the piece being built; zs..ze: its whole zone (patterns don't cross zone lines)
local function pattern(part, theme, z0, z1, zs, ze, rng)
	local kind = theme.pattern
	local a, b = theme.grass[1], theme.grass[2]
	if kind == "checker" then
		-- Every other column swaps the stripe colours: a chessboard cut
		local stripe = theme.stripe
		local cols = math.floor(W / (stripe * 1.5))
		local cw = W / cols
		local z = math.max(z0, -10)
		while z < z1 do
			local k = math.floor((z + 10) / stripe)
			local bandEnd = math.min(-10 + (k + 1) * stripe, z1)
			for c = 1, cols, 2 do
				local x = -HALF + (c + 0.5) * cw
				mow(
					part,
					Vector3.new(cw, 0.05, bandEnd - z),
					CFrame.new(x, MOW_Y, (z + bandEnd) / 2),
					if k % 2 == 0 then b else a
				)
			end
			z = bandEnd
		end
	elseif kind == "diagonal" or kind == "argyle" then
		-- 45 degree bands right across the pitch; argyle crosses both ways into diamonds
		local period = 60
		local len = W * math.sqrt(2)
		local from = math.max(gridFrom(z0, period), zs + HALF + 10)
		local to = math.min(z1, ze - HALF - 10)
		local z = from
		while z < to do
			for _, dir in (if kind == "argyle" then { 1, -1 } else { 1 }) do
				mow(
					part,
					Vector3.new(16, 0.05, len),
					CFrame.new(0, MOW_Y + (if dir < 0 then 0.004 else 0), z) * CFrame.Angles(0, dir * math.pi / 4, 0),
					if dir > 0 then b else a:Lerp(b, 0.5)
				)
			end
			z += period
		end
	elseif kind == "rings" then
		-- Rings mowed round a spot every 700 studs: alternating discs, biggest first
		local every = 700
		local z = math.max(gridFrom(z0, every), zs + 150)
		while z < z1 and z < ze - 150 do
			for i = 0, 5 do
				local r = 140 - i * 22
				part({
					Name = "Mow",
					Shape = Enum.PartType.Cylinder,
					Size = Vector3.new(0.05, r * 2, r * 2),
					CFrame = CFrame.new(0, MOW_Y + i * 0.003, z) * CFrame.Angles(0, 0, math.pi / 2),
					Color = if i % 2 == 0 then b else a,
					Material = Enum.Material.Grass,
					CanCollide = false,
					CastShadow = false,
				})
			end
			z += every
		end
	elseif kind == "park" then
		-- A park pitch: worn, bald patches here and there
		for _ = 1, math.floor((z1 - z0) / 60) do
			local r = rng:NextNumber(5, 14)
			local z = rng:NextNumber(z0 + r, math.max(z0 + r, z1 - r))
			part({
				Name = "Worn",
				Shape = Enum.PartType.Cylinder,
				Size = Vector3.new(0.05, r * 2, r * 2 * rng:NextNumber(0.6, 1)),
				CFrame = CFrame.new(rng:NextNumber(-HALF + r, HALF - r), MOW_Y, z)
					* CFrame.Angles(0, rng:NextNumber(0, math.pi), math.pi / 2),
				Color = rgb(128, 150, 80),
				Material = Enum.Material.Grass,
				CanCollide = false,
				CastShadow = false,
			})
		end
	end
end

local function paint(part, size, cf)
	return part({
		Name = "Paint",
		Size = size,
		CFrame = cf,
		Color = rgb(245, 245, 240),
		Material = Enum.Material.SmoothPlastic,
		CanCollide = false,
		CastShadow = false,
	})
end

-- Distance painted on the grass: every 500 studs early on, then more spread out
local function markerAt(z: number): boolean
	if z <= 0 then
		return false
	elseif z <= 5000 then
		return z % 500 == 0
	elseif z <= 30000 then
		return z % 2500 == 0
	end
	return z % 10000 == 0
end

local function distanceMarker(part, z: number)
	paint(part, Vector3.new(W - 6, 0.05, 1), CFrame.new(0, PAINT_Y, z))
	local text = tostring(z):reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
	for _, x in { -100, 0, 100 } do
		local tile = part({
			Name = "DistanceMark",
			Size = Vector3.new(16, 0.05, 48),
			-- turned so the numbers read left to right, upright, from the kick line
			CFrame = CFrame.new(x, PAINT_Y, z + 11) * CFrame.Angles(0, math.pi / 2, 0),
			Transparency = 1,
			CanCollide = false,
			CastShadow = false,
		})
		local sg = Instance.new("SurfaceGui")
		sg.Face = Enum.NormalId.Top
		sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		sg.PixelsPerStud = 10
		sg.LightInfluence = 1
		sg.Parent = tile
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency = 1
		t.Size = UDim2.fromScale(1, 1)
		t.Font = Enum.Font.FredokaOne
		t.TextScaled = true
		t.Text = text
		t.TextColor3 = rgb(245, 245, 240)
		t.TextTransparency = 0.1
		t.Parent = sg
	end
end

-- A halfway line and centre circle in the middle of every zone, like a real pitch
local function centreCircle(part, z: number)
	paint(part, Vector3.new(W - 6, 0.05, 1), CFrame.new(0, PAINT_Y, z))
	local r, n = 34, 28
	local seg = 2 * math.pi * r / n + 0.4
	for i = 0, n - 1 do
		local t = (i + 0.5) / n * math.pi * 2
		paint(
			part,
			Vector3.new(1, 0.05, seg),
			CFrame.new(math.cos(t) * r, PAINT_Y, z + math.sin(t) * r) * CFrame.Angles(0, -t, 0)
		)
	end
	part({
		Name = "Paint",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.05, 3, 3),
		CFrame = CFrame.new(0, PAINT_Y, z) * CFrame.Angles(0, 0, math.pi / 2),
		Color = rgb(245, 245, 240),
		Material = Enum.Material.SmoothPlastic,
		CanCollide = false,
		CastShadow = false,
	})
end

------------------------------------------------------------------------
-- Building
------------------------------------------------------------------------

-- Builds [z0, z1) (all within zone zi) in that zone's style.
local function piece(z0, z1, zi, part, lod, rng)
	local theme = Themes[zi]

	-- Grass (the plots have their own floor behind z = -10)
	local grassFrom = math.max(z0, -10)
	local grassTo = math.min(z1, L + 15)
	if grassTo > grassFrom then
		local a, b = theme.grass[1], theme.grass[2]
		if lod then
			part({
				Name = "Grass",
				Size = Vector3.new(W, 4, grassTo - grassFrom),
				Position = Vector3.new(0, -2, (grassFrom + grassTo) / 2),
				Color = a:Lerp(b, 0.5),
				Material = Enum.Material.Grass,
			})
		else
			-- Diagonal, argyle and ring cuts are mowed into plain grass: on top of the usual
			-- stripes they'd break up into dashes
			local plain = theme.pattern == "diagonal" or theme.pattern == "argyle" or theme.pattern == "rings"
			if plain then
				b = a
			end
			local stripe = theme.stripe
			local z = grassFrom
			while z < grassTo do
				local k = math.floor((z + 10) / stripe)
				local stripeEnd = math.min(-10 + (k + 1) * stripe, grassTo)
				part({
					Name = "Grass",
					Size = Vector3.new(W, 4, stripeEnd - z),
					Position = Vector3.new(0, -2, (z + stripeEnd) / 2),
					Color = if k % 2 == 0 then a else b,
					Material = Enum.Material.Grass,
				})
				z = stripeEnd
			end
			if theme.pattern then
				local zs = if z0 < 0 then -10 else Config.ZoneStart(zi)
				local ze = if zi < #Config.Zones then Config.ZoneEnd(zi) else L + 15
				pattern(part, theme, grassFrom, grassTo, zs, math.min(ze, L + 15), rng)
			end
		end
	end

	-- Surroundings on both sides (only along the pitch, not behind the end walls)
	local sFrom, sTo = math.max(z0, Stadium.BACK_Z), math.min(z1, Stadium.END_Z)
	if sTo > sFrom then
		for _, side in { -1, 1 } do
			theme.sides(part, side, sFrom, sTo, lod, rng)
			if theme.ads and not lod then
				adBoards(part, side, sFrom, sTo, theme.adsColor)
			end
		end
	end
end

-- Gate arch over the pitch where a zone starts, so you know you've arrived somewhere new
local function gate(part, zi, z)
	local zone = Config.Zones[zi]
	-- Painted, not glowing: the rarity colour toned down toward grey
	local color = Config.ZoneColor(zi):Lerp(rgb(120, 120, 120), 0.3)
	local H = 60 + zi * 6
	local dark = rgb(30, 34, 40)
	for _, side in { -1, 1 } do
		part({
			Name = "GatePillar",
			Size = Vector3.new(6, H, 6),
			Position = Vector3.new(side * (HALF - 4), H / 2, z),
			Color = rgb(96, 100, 108),
			Material = Enum.Material.Metal,
		})
		part({
			Name = "GateStripe",
			Size = Vector3.new(6.4, H, 1),
			Position = Vector3.new(side * (HALF - 4), H / 2, z - 3),
			Color = color,
			CanCollide = false,
		})
	end
	local bar = part({
		Name = "GateBanner",
		Size = Vector3.new(W - 2, 14, 3),
		Position = Vector3.new(0, H - 7, z),
		Color = dark,
		CanCollide = false,
	})
	local text = string.format("ZONE %d  -  %s", zi, string.upper(zone.name))
	Stadium.surfaceText(bar, Enum.NormalId.Front, text, color, dark)
	Stadium.surfaceText(bar, Enum.NormalId.Back, text, color, dark)
	part({
		Name = "GateTrim",
		Size = Vector3.new(W - 2, 1, 3.4),
		Position = Vector3.new(0, H - 14.5, z),
		Color = rgb(96, 100, 108),
		Material = Enum.Material.Metal,
		CanCollide = false,
	})
end

-- Builds [z0, z1) of the stadium into `parent`, splitting it at zone lines.
-- opts.lod: cheap version (plain grass, no crowd, ad boards, trees or lamp lights)
-- opts.base: default part properties (clients pass CanCollide = false etc.)
function Stadium.Segment(z0: number, z1: number, parent: Instance, opts)
	opts = opts or {}
	local lod = opts.lod == true
	local base = opts.base
	local function part(props)
		props.Parent = parent
		return Stadium.part(props, base)
	end
	-- Deterministic per chunk, so a chunk looks the same every time it is rebuilt
	local rng = Random.new(math.floor(z0) + 7919)

	-- One piece per zone the range touches (the bit behind the kick line is zone 1)
	local from = z0
	while from < z1 do
		local zi = Config.ZoneForDistance(math.max(0, from))
		local to = z1
		if from < 0 then
			to = math.min(z1, 0)
		elseif zi < #Config.Zones then
			to = math.min(z1, Config.ZoneEnd(zi))
		end
		piece(from, to, zi, part, lod, rng)
		from = to
	end

	if inRange(0, z0, z1) then
		part({
			Name = "KickLine",
			Size = Vector3.new(W, 0.2, 1.4),
			Position = Vector3.new(0, 0, 0),
			Color = Color3.new(1, 1, 1),
		})
	end

	-- Paint: distance markers and a centre circle mid-zone (full detail only)
	if not lod then
		local step = 500
		local z = math.max(gridFrom(z0, step), step)
		while z < z1 and z < L do
			if markerAt(z) then
				distanceMarker(part, z)
			end
			z += step
		end
		for zi = 1, #Config.Zones do
			local cz = math.floor((Config.ZoneStart(zi) + math.min(Config.ZoneEnd(zi), L)) / 2)
			if zi > 1 and inRange(cz, z0, z1) then
				centreCircle(part, cz)
			end
		end
	end

	-- Zone lines, glowing bands, gate arches and a floating sign mid-zone
	for zi, zone in Config.Zones do
		local zStart = Config.ZoneStart(zi)
		local zEnd = Config.ZoneEnd(zi)
		local color = Config.ZoneColor(zi):Lerp(rgb(120, 120, 120), 0.2)
		if zi > 1 and inRange(zStart, z0, z1) then
			part({
				Name = "ZoneLine",
				Size = Vector3.new(W, 0.2, 1),
				Position = Vector3.new(0, 0, zStart),
				Color = Color3.new(1, 1, 1),
			})
			part({
				Name = "ZoneBand",
				Size = Vector3.new(W, 0.16, 3),
				Position = Vector3.new(0, 0, zStart + 2),
				Color = color,
				Material = Enum.Material.SmoothPlastic,
				Transparency = 0.2,
			})
			gate(part, zi, zStart)
		end
		local signZ = math.min((zStart + zEnd) / 2, zStart + 600)
		if inRange(signZ, z0, z1) then
			local anchor = part({
				Name = "ZoneSign" .. zi,
				Size = Vector3.new(1, 1, 1),
				Position = Vector3.new(0, 40 + zi * 6, signZ),
				Transparency = 1,
				CanCollide = false,
				CanQuery = false,
			})
			local bb = Instance.new("BillboardGui")
			bb.Size = UDim2.fromScale(44 + zi * 8, 14 + zi * 2.5)
			bb.LightInfluence = 0
			bb.Parent = anchor
			local t1 = Stadium.label(bb, "ZONE " .. zi, color)
			t1.Size = UDim2.fromScale(1, 0.55)
			local t2 = Stadium.label(bb, zone.name, Color3.new(1, 1, 1))
			t2.Size = UDim2.fromScale(1, 0.4)
			t2.Position = UDim2.fromScale(0, 0.58)
		end
	end

	-- Back wall behind the plots (the leaderboards hang on it) and the home stand
	if inRange(Stadium.BACK_Z, z0, z1) then
		part({
			Name = "BackWall",
			Size = Vector3.new(W + 4, 80, 2),
			Position = Vector3.new(0, 40, Stadium.BACK_Z),
			Color = rgb(28, 45, 100),
		})
		-- Local +X points to -Z, away from the pitch. Its lower tier hides behind the back
		-- wall, so no crowd there.
		local backFrame = CFrame.new(0, 0, Stadium.BACK_Z - 1) * CFrame.Angles(0, math.pi / 2, 0)
		stand(part, backFrame, endLength, lod, rng, HOME_STYLE, true)
	end

	-- Penalty box, end wall, goal, the GOAT end stand and the giant scoreboard
	if inRange(Stadium.END_Z, z0, z1) then
		local zTo = Stadium.END_Z
		if not lod then
			part({
				Name = "Box",
				Size = Vector3.new(80, 0.2, 1),
				Position = Vector3.new(0, 0, L - 40),
				Color = Color3.new(1, 1, 1),
			})
			for _, side in { -1, 1 } do
				part({
					Name = "Box",
					Size = Vector3.new(1, 0.2, 40),
					Position = Vector3.new(side * 40, 0, L - 20),
					Color = Color3.new(1, 1, 1),
				})
			end
		end
		part({
			Name = "EndWall",
			Size = Vector3.new(W + 4, 22, 2),
			Position = Vector3.new(0, 11, zTo),
			Color = END_STYLE.wall,
		})
		stand(part, CFrame.new(0, 0, zTo + 1) * CFrame.Angles(0, -math.pi / 2, 0), endLength, lod, rng, END_STYLE)
		local gz = L + 6
		local gw, gh = 44, 16
		local white = Color3.new(1, 1, 1)
		for _, side in { -1, 1 } do
			part({
				Name = "GoalPost",
				Size = Vector3.new(1.4, gh, 1.4),
				Position = Vector3.new(side * gw / 2, gh / 2, gz),
				Color = white,
				Material = Enum.Material.Metal,
			})
			part({
				Name = "GoalNetSide",
				Size = Vector3.new(0.3, gh, 10),
				Position = Vector3.new(side * gw / 2, gh / 2, gz + 5),
				Color = white,
				Transparency = 0.6,
				Material = Enum.Material.ForceField,
				CanCollide = false,
			})
		end
		part({
			Name = "Crossbar",
			Size = Vector3.new(gw + 1.4, 1.4, 1.4),
			Position = Vector3.new(0, gh, gz),
			Color = white,
			Material = Enum.Material.Metal,
		})
		part({
			Name = "GoalNet",
			Size = Vector3.new(gw, gh, 0.3),
			Position = Vector3.new(0, gh / 2, gz + 10),
			Color = white,
			Transparency = 0.6,
			Material = Enum.Material.ForceField,
			CanCollide = false,
		})
		part({
			Name = "GoalNetTop",
			Size = Vector3.new(gw, 0.3, 10),
			Position = Vector3.new(0, gh, gz + 5),
			Color = white,
			Transparency = 0.6,
			Material = Enum.Material.ForceField,
			CanCollide = false,
		})
		local board = part({
			Name = "Scoreboard",
			Size = Vector3.new(70, 22, 2),
			Position = Vector3.new(0, 44, zTo + 6),
			Color = rgb(15, 15, 20),
		})
		for _, x in { -25, 25 } do
			part({
				Name = "ScoreboardLeg",
				Size = Vector3.new(3, 34, 3),
				Position = Vector3.new(x, 17, zTo + 7),
				Color = rgb(60, 60, 70),
			})
		end
		Stadium.surfaceText(board, Enum.NormalId.Front, "POWER KICK", rgb(255, 220, 60), rgb(15, 15, 20))
	end
end

-- Invisible collision for the whole pitch: a floor to walk on and tall barriers round it.
-- Visible grass and walls past NEAR_END are client-only and don't collide.
function Stadium.Collision(parent: Instance)
	local function part(props)
		props.Parent = parent
		props.Transparency = 1
		return Stadium.part(props)
	end
	local from, to = Stadium.NEAR_END, Stadium.END_Z
	part({
		Name = "Floor",
		Size = Vector3.new(W, 4, to - from),
		Position = Vector3.new(0, -2, (from + to) / 2),
	})
	local zFrom, zTo = Stadium.BACK_Z, Stadium.END_Z
	local len = zTo - zFrom
	for _, side in { -1, 1 } do
		part({
			Name = "Barrier",
			Size = Vector3.new(2, 120, len),
			Position = Vector3.new(side * (HALF + 1), 60, zFrom + len / 2),
		})
	end
	for _, z in { zFrom, zTo } do
		part({
			Name = "Barrier",
			Size = Vector3.new(W + 4, 120, 2),
			Position = Vector3.new(0, 60, z),
		})
	end
end

-- Chunk i (1-based) covers [ChunkStart(i), ChunkStart(i) + CHUNK), clipped to END_Z.
function Stadium.ChunkCount(): number
	return math.ceil((Stadium.END_Z + 1 - Stadium.NEAR_END) / Stadium.CHUNK)
end

function Stadium.ChunkRange(i: number): (number, number)
	local z0 = Stadium.NEAR_END + (i - 1) * Stadium.CHUNK
	return z0, math.min(z0 + Stadium.CHUNK, Stadium.END_Z + 1)
end

-- Which chunk holds z (clamped to the streamed range)
function Stadium.ChunkAt(z: number): number
	return math.clamp(math.floor((z - Stadium.NEAR_END) / Stadium.CHUNK) + 1, 1, Stadium.ChunkCount())
end

return Stadium
