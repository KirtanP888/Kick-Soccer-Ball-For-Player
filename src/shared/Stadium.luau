-- The long pitch and its stands, built one stretch at a time.
-- The server builds the stretch by the plots (BACK_Z to NEAR_END) plus an invisible floor
-- and barriers for the whole length. Clients build everything past NEAR_END in chunks
-- (client/FieldStream.luau): full detail near the camera, a cheap version elsewhere.
local Config = require(script.Parent.Config)

local Stadium = {}

local W = Config.PitchWidth
local L = Config.PitchLength
local HALF = W / 2
Stadium.BACK_Z = -112
Stadium.END_Z = L + 18
-- Chunk edges sit on the 20-stud mowing grid so stripes line up across chunks
Stadium.NEAR_END = 490
Stadium.CHUNK = 260
local STRIPE = 20
local MAX_PART = 2000

local BRANDS = { "NIKEE", "ADIBAS", "PUMBA", "BLOX COLA", "KICK FOR PLAYERS", "UMBRO-NOT", "GOOOAL!", "PEPSY" }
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
local WALL = Color3.fromRGB(28, 45, 100)
local GRASS_A = Color3.fromRGB(76, 170, 64)
local GRASS_B = Color3.fromRGB(62, 150, 54)

-- Floodlight towers every LIGHT_EVERY studs, starting behind the plots
local LIGHT_FIRST, LIGHT_EVERY = -60, 900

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

-- Builds [z0, z1) of the stadium into `parent`.
-- opts.lod: cheap version (plain grass, no fans, ad boards, flags or lamps' light)
-- opts.base: default part properties (clients pass CanCollide = false etc.)
function Stadium.Segment(z0: number, z1: number, parent: Instance, opts)
	opts = opts or {}
	local lod = opts.lod == true
	local base = opts.base
	local function part(props)
		props.Parent = parent
		return Stadium.part(props, base)
	end
	local len = z1 - z0
	local mid = (z0 + z1) / 2
	-- Deterministic crowd per chunk, so a chunk looks the same every time it is rebuilt
	local rng = Random.new(math.floor(z0) + 7919)

	-- Grass
	-- (the plots have their own floor behind z = -10)
	local grassFrom = math.max(z0, -10)
	local grassTo = math.min(z1, L + 15)
	if grassTo > grassFrom then
		if lod then
			part({
				Name = "Grass",
				Size = Vector3.new(W, 4, grassTo - grassFrom),
				Position = Vector3.new(0, -2, (grassFrom + grassTo) / 2),
				Color = GRASS_A:Lerp(GRASS_B, 0.5),
				Material = Enum.Material.Grass,
			})
		else
			local z = grassFrom
			while z < grassTo do
				local k = math.floor((z + 10) / STRIPE)
				local stripeEnd = math.min(-10 + (k + 1) * STRIPE, grassTo)
				part({
					Name = "Grass",
					Size = Vector3.new(W, 4, stripeEnd - z),
					Position = Vector3.new(0, -2, (z + stripeEnd) / 2),
					Color = if k % 2 == 0 then GRASS_A else GRASS_B,
					Material = Enum.Material.Grass,
				})
				z = stripeEnd
			end
		end
	end

	if inRange(0, z0, z1) then
		part({
			Name = "KickLine",
			Size = Vector3.new(W, 0.2, 1.4),
			Position = Vector3.new(0, 0, 0),
			Color = Color3.new(1, 1, 1),
		})
	end

	-- Zones: line, glowing band, corner flags and a floating sign mid-zone
	for zi, zone in Config.Zones do
		local zStart = Config.ZoneStart(zi)
		local zEnd = Config.ZoneEnd(zi)
		local color = Config.Rarities[math.min(zi, #Config.Rarities)].color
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
				Material = Enum.Material.Neon,
				Transparency = 0.35,
			})
			for _, side in { -1, 1 } do
				local x = side * (HALF - 4)
				part({
					Name = "FlagPole",
					Shape = Enum.PartType.Cylinder,
					Size = Vector3.new(12, 0.5, 0.5),
					CFrame = CFrame.new(x, 6, zStart + 0.5) * CFrame.Angles(0, 0, math.pi / 2),
					Color = Color3.new(1, 1, 1),
				})
				if not lod then
					part({
						Name = "Flag",
						Size = Vector3.new(0.2, 3, 4),
						Position = Vector3.new(x, 10.5, zStart + 2.5),
						Color = color,
					})
				end
			end
		end
		local signZ = (zStart + zEnd) / 2
		if inRange(signZ, z0, z1) then
			local anchor = part({
				Name = "ZoneSign" .. zi,
				Size = Vector3.new(1, 1, 1),
				Position = Vector3.new(0, 22 + zi * 4, signZ),
				Transparency = 1,
				CanCollide = false,
				CanQuery = false,
			})
			local bb = Instance.new("BillboardGui")
			bb.Size = UDim2.fromScale(44 + zi * 6, 14 + zi * 2)
			bb.LightInfluence = 0
			bb.Parent = anchor
			local t1 = Stadium.label(bb, "ZONE " .. zi, color)
			t1.Size = UDim2.fromScale(1, 0.55)
			local t2 = Stadium.label(bb, zone.name, Color3.new(1, 1, 1))
			t2.Size = UDim2.fromScale(1, 0.4)
			t2.Position = UDim2.fromScale(0, 0.58)
		end
	end

	-- Penalty-box markings by the goal
	if not lod and inRange(L - 40, z0, z1) then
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

	-- Side walls, ad boards, stands and the crowd
	local wallTo = math.min(z1, Stadium.END_Z)
	local wallLen = wallTo - math.max(z0, Stadium.BACK_Z)
	for _, side in { -1, 1 } do
		if wallLen > 0 then
			local wz = (math.max(z0, Stadium.BACK_Z) + wallTo) / 2
			part({
				Name = "SideWall",
				Size = Vector3.new(2, 10, wallLen),
				Position = Vector3.new(side * (HALF + 1), 5, wz),
				Color = WALL,
			})
			for step = 0, 5 do
				local sx = side * (HALF + 6 + step * 7)
				local h = 10 + step * 5
				part({
					Name = "Stand",
					Size = Vector3.new(7, h, wallLen),
					Position = Vector3.new(sx, h / 2, wz),
					Color = Color3.fromRGB(70, 75, 90),
					Material = Enum.Material.Concrete,
				})
				if not lod then
					for cz = math.max(z0, Stadium.BACK_Z) + 4, wallTo - 4, 14 do
						if rng:NextNumber() < 0.55 then
							part({
								Name = "Fan",
								Size = Vector3.new(2, 3, 2),
								Position = Vector3.new(
									sx + rng:NextNumber(-1.5, 1.5),
									h + 1.5,
									cz + rng:NextNumber(-2, 2)
								),
								Color = Color3.fromHSV(rng:NextNumber(), 0.6, 0.9),
								CanCollide = false,
								CastShadow = false,
							})
						end
					end
				end
			end
		end
		-- LED ad boards on a fixed 70-stud grid
		if not lod then
			local first = math.max(0, math.ceil((z0 - 10) / 70))
			local z = 10 + first * 70
			while z < z1 and z <= L - 20 do
				local n = (z - 10) // 70 + 1
				local bi = (n + (if side > 0 then 3 else 0)) % #BRANDS + 1
				local board = part({
					Name = "AdBoard",
					Size = Vector3.new(1, 4, 42),
					Position = Vector3.new(side * (HALF - 0.6), 2.2, z + 21),
					Color = BRAND_COLORS[bi],
					Material = Enum.Material.Neon,
				})
				Stadium.surfaceText(
					board,
					if side > 0 then Enum.NormalId.Left else Enum.NormalId.Right,
					BRANDS[bi],
					Color3.new(1, 1, 1),
					BRAND_COLORS[bi]
				)
				z += 70
			end
		end
		-- Floodlight towers
		local k = math.max(0, math.ceil((z0 - LIGHT_FIRST) / LIGHT_EVERY))
		local fz = LIGHT_FIRST + k * LIGHT_EVERY
		while fz < z1 and fz <= L do
			local fx = side * (HALF + 50)
			part({
				Name = "LightPole",
				Size = Vector3.new(3, 90, 3),
				Position = Vector3.new(fx, 45, fz),
				Color = Color3.fromRGB(80, 80, 90),
			})
			local panel = part({
				Name = "LightPanel",
				Size = Vector3.new(16, 10, 2),
				CFrame = CFrame.lookAt(Vector3.new(fx, 92, fz), Vector3.new(0, 0, fz + 300)),
				Color = Color3.fromRGB(255, 250, 220),
				Material = Enum.Material.Neon,
			})
			if not lod then
				local sl = Instance.new("SpotLight")
				sl.Angle = 70
				sl.Range = 60
				sl.Brightness = 1
				sl.Parent = panel
			end
			fz += LIGHT_EVERY
		end
	end

	-- Back wall behind the plots
	if inRange(Stadium.BACK_Z, z0, z1) then
		part({
			Name = "BackWall",
			Size = Vector3.new(W + 4, 10, 2),
			Position = Vector3.new(0, 5, Stadium.BACK_Z),
			Color = WALL,
		})
	end

	-- End wall, goal and the giant scoreboard
	if inRange(Stadium.END_Z, z0, z1) then
		local zTo = Stadium.END_Z
		part({
			Name = "EndWall",
			Size = Vector3.new(W + 4, 10, 2),
			Position = Vector3.new(0, 5, zTo),
			Color = WALL,
		})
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
			Color = Color3.fromRGB(15, 15, 20),
		})
		for _, x in { -25, 25 } do
			part({
				Name = "ScoreboardLeg",
				Size = Vector3.new(3, 34, 3),
				Position = Vector3.new(x, 17, zTo + 7),
				Color = Color3.fromRGB(60, 60, 70),
			})
		end
		Stadium.surfaceText(
			board,
			Enum.NormalId.Front,
			"KICK FOR PLAYERS",
			Color3.fromRGB(255, 220, 60),
			Color3.fromRGB(15, 15, 20)
		)
	end
	return len, mid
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

return Stadium
