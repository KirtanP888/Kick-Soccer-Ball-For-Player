-- Builds the stadium at server start: pitch, zones, walls, stands and player plots.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

local MapBuilder = {}

local W = Config.PitchWidth
local L = Config.PitchLength
local HALF = W / 2
local PLOT_COUNT = 6
local PLOT_WIDTH = 48
local BACK_Z = -112

local rng = Random.new(42)

local MAX_PART = 2000

local function part(props)
	-- Parts can't be longer than 2048 studs: split very long Z runs (walls, stands) into pieces
	local size = props.Size
	if size and size.Z > MAX_PART and props.Position and not props.CFrame then
		local count = math.ceil(size.Z / MAX_PART)
		local seg = size.Z / count
		local first
		for i = 1, count do
			local sub = table.clone(props)
			sub.Size = Vector3.new(size.X, size.Y, seg)
			sub.Position = props.Position + Vector3.new(0, 0, -size.Z / 2 + seg * (i - 0.5))
			local made = part(sub)
			first = first or made
		end
		return first
	end
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	for k, v in props do
		if k ~= "Parent" then
			p[k] = v
		end
	end
	p.Parent = props.Parent
	return p
end

local function label(parent, text, color, font)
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

local function surfaceText(p: BasePart, face: Enum.NormalId, text: string, color: Color3?, bg: Color3?)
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
	local t = label(sg, text, color)
	t.Size = UDim2.fromScale(0.94, 0.8)
	t.Position = UDim2.fromScale(0.03, 0.1)
	return t
end

local function setupLighting()
	Lighting.ClockTime = 14.5
	Lighting.Brightness = 2.5
	Lighting.OutdoorAmbient = Color3.fromRGB(150, 150, 160)
	Lighting.GlobalShadows = true
	-- Thin haze only: the pitch is 2,600 studs long and the far zones must stay visible
	local a = Lighting:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere")
	a.Density = 0.18
	a.Offset = 0.1
	a.Color = Color3.fromRGB(200, 220, 255)
	a.Decay = Color3.fromRGB(120, 150, 200)
	a.Haze = 0.3
	a.Parent = Lighting
	if not Lighting:FindFirstChildOfClass("ColorCorrectionEffect") then
		local cc = Instance.new("ColorCorrectionEffect")
		cc.Saturation = 0.18
		cc.Contrast = 0.05
		cc.Parent = Lighting
	end
	if not Lighting:FindFirstChildOfClass("BloomEffect") then
		local b = Instance.new("BloomEffect")
		b.Intensity = 0.6
		b.Threshold = 1.6
		b.Size = 24
		b.Parent = Lighting
	end
end

local function buildPitch(map)
	-- Mowed stripes
	local stripe = 20
	local z = -10
	local i = 0
	while z < L + 15 do
		local len = math.min(stripe, L + 15 - z)
		part({
			Name = "Grass",
			Size = Vector3.new(W, 4, len),
			Position = Vector3.new(0, -2, z + len / 2),
			Color = if i % 2 == 0 then Color3.fromRGB(76, 170, 64) else Color3.fromRGB(62, 150, 54),
			Material = Enum.Material.Grass,
			Parent = map,
		})
		z += len
		i += 1
	end

	-- Kick line
	part({
		Name = "KickLine",
		Size = Vector3.new(W, 0.2, 1.4),
		Position = Vector3.new(0, 0, 0),
		Color = Color3.new(1, 1, 1),
		Parent = map,
	})

	-- Zones
	for zi, zone in Config.Zones do
		local zStart = (zi - 1) * Config.ZoneLength
		local color = Config.Rarities[math.min(zi, #Config.Rarities)].color
		if zi > 1 then
			part({
				Name = "ZoneLine",
				Size = Vector3.new(W, 0.2, 1),
				Position = Vector3.new(0, 0, zStart),
				Color = Color3.new(1, 1, 1),
				Parent = map,
			})
			part({
				Name = "ZoneBand",
				Size = Vector3.new(W, 0.16, 3),
				Position = Vector3.new(0, 0, zStart + 2),
				Color = color,
				Material = Enum.Material.Neon,
				Transparency = 0.35,
				Parent = map,
			})
		end
		-- Floating zone sign over the middle of the zone
		local anchor = part({
			Name = "ZoneSign" .. zi,
			Size = Vector3.new(1, 1, 1),
			Position = Vector3.new(0, 22 + zi * 2, zStart + Config.ZoneLength / 2),
			Transparency = 1,
			CanCollide = false,
			CanQuery = false,
			Parent = map,
		})
		local bb = Instance.new("BillboardGui")
		bb.Size = UDim2.fromScale(44, 14)
		bb.LightInfluence = 0
		bb.Parent = anchor
		local t1 = label(bb, "ZONE " .. zi, color)
		t1.Size = UDim2.fromScale(1, 0.55)
		local t2 = label(bb, zone.name, Color3.new(1, 1, 1))
		t2.Size = UDim2.fromScale(1, 0.4)
		t2.Position = UDim2.fromScale(0, 0.58)

		-- Corner flags on the zone line
		for _, side in { -1, 1 } do
			local x = side * (HALF - 4)
			part({
				Name = "FlagPole",
				Shape = Enum.PartType.Cylinder,
				Size = Vector3.new(12, 0.5, 0.5),
				CFrame = CFrame.new(x, 6, zStart + 0.5) * CFrame.Angles(0, 0, math.pi / 2),
				Color = Color3.new(1, 1, 1),
				Parent = map,
			})
			part({
				Name = "Flag",
				Size = Vector3.new(0.2, 3, 4),
				Position = Vector3.new(x, 10.5, zStart + 2.5),
				Color = color,
				Parent = map,
			})
		end
	end

	-- Penalty-box style markings near the goal
	part({
		Name = "Box",
		Size = Vector3.new(80, 0.2, 1),
		Position = Vector3.new(0, 0, L - 40),
		Color = Color3.new(1, 1, 1),
		Parent = map,
	})
	for _, side in { -1, 1 } do
		part({
			Name = "Box",
			Size = Vector3.new(1, 0.2, 40),
			Position = Vector3.new(side * 40, 0, L - 20),
			Color = Color3.new(1, 1, 1),
			Parent = map,
		})
	end
end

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

local function buildWalls(map)
	local wallColor = Color3.fromRGB(28, 45, 100)
	local zFrom, zTo = BACK_Z, L + 18
	local len = zTo - zFrom
	for _, side in { -1, 1 } do
		local x = side * (HALF + 1)
		part({
			Name = "SideWall",
			Size = Vector3.new(2, 10, len),
			Position = Vector3.new(x, 5, zFrom + len / 2),
			Color = wallColor,
			Parent = map,
		})
		-- Invisible tall barrier so nobody climbs out
		part({
			Name = "Barrier",
			Size = Vector3.new(2, 120, len),
			Position = Vector3.new(x, 60, zFrom + len / 2),
			Transparency = 1,
			Parent = map,
		})
		-- LED ad boards along the pitch
		local n = 0
		for z = 10, L - 20, 70 do
			n += 1
			local bi = (n + (if side > 0 then 3 else 0)) % #BRANDS + 1
			local board = part({
				Name = "AdBoard",
				Size = Vector3.new(1, 4, 42),
				Position = Vector3.new(side * (HALF - 0.6), 2.2, z + 21),
				Color = BRAND_COLORS[bi],
				Material = Enum.Material.Neon,
				Parent = map,
			})
			surfaceText(
				board,
				if side > 0 then Enum.NormalId.Left else Enum.NormalId.Right,
				BRANDS[bi],
				Color3.new(1, 1, 1),
				BRAND_COLORS[bi]
			)
		end
		-- Stands: stepped seating with a blocky crowd
		for step = 0, 5 do
			local sx = side * (HALF + 6 + step * 7)
			local h = 10 + step * 5
			part({
				Name = "Stand",
				Size = Vector3.new(7, h, len),
				Position = Vector3.new(sx, h / 2, zFrom + len / 2),
				Color = Color3.fromRGB(70, 75, 90),
				Material = Enum.Material.Concrete,
				Parent = map,
			})
			for cz = zFrom + 4, zTo - 4, 14 do
				if rng:NextNumber() < 0.55 then
					local c = Color3.fromHSV(rng:NextNumber(), 0.6, 0.9)
					part({
						Name = "Fan",
						Size = Vector3.new(2, 3, 2),
						Position = Vector3.new(sx + rng:NextNumber(-1.5, 1.5), h + 1.5, cz + rng:NextNumber(-2, 2)),
						Color = c,
						CanCollide = false,
						CastShadow = false,
						Parent = map,
					})
				end
			end
		end
		-- Floodlight towers
		for _, fz in { -60, L / 3, L * 2 / 3, L - 20 } do
			local fx = side * (HALF + 50)
			part({
				Name = "LightPole",
				Size = Vector3.new(3, 90, 3),
				Position = Vector3.new(fx, 45, fz),
				Color = Color3.fromRGB(80, 80, 90),
				Parent = map,
			})
			local panel = part({
				Name = "LightPanel",
				Size = Vector3.new(16, 10, 2),
				CFrame = CFrame.lookAt(Vector3.new(fx, 92, fz), Vector3.new(0, 0, L / 2)),
				Color = Color3.fromRGB(255, 250, 220),
				Material = Enum.Material.Neon,
				Parent = map,
			})
			local sl = Instance.new("SpotLight")
			sl.Angle = 70
			sl.Range = 60
			sl.Brightness = 1
			sl.Parent = panel
		end
	end

	-- End wall with a goal
	part({
		Name = "EndWall",
		Size = Vector3.new(W + 4, 10, 2),
		Position = Vector3.new(0, 5, zTo),
		Color = wallColor,
		Parent = map,
	})
	part({
		Name = "Barrier",
		Size = Vector3.new(W + 4, 120, 2),
		Position = Vector3.new(0, 60, zTo),
		Transparency = 1,
		Parent = map,
	})
	part({
		Name = "BackWall",
		Size = Vector3.new(W + 4, 10, 2),
		Position = Vector3.new(0, 5, zFrom),
		Color = wallColor,
		Parent = map,
	})
	part({
		Name = "Barrier",
		Size = Vector3.new(W + 4, 120, 2),
		Position = Vector3.new(0, 60, zFrom),
		Transparency = 1,
		Parent = map,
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
			Parent = map,
		})
		part({
			Name = "GoalNetSide",
			Size = Vector3.new(0.3, gh, 10),
			Position = Vector3.new(side * gw / 2, gh / 2, gz + 5),
			Color = white,
			Transparency = 0.6,
			Material = Enum.Material.ForceField,
			CanCollide = false,
			Parent = map,
		})
	end
	part({
		Name = "Crossbar",
		Size = Vector3.new(gw + 1.4, 1.4, 1.4),
		Position = Vector3.new(0, gh, gz),
		Color = white,
		Material = Enum.Material.Metal,
		Parent = map,
	})
	part({
		Name = "GoalNet",
		Size = Vector3.new(gw, gh, 0.3),
		Position = Vector3.new(0, gh / 2, gz + 10),
		Color = white,
		Transparency = 0.6,
		Material = Enum.Material.ForceField,
		CanCollide = false,
		Parent = map,
	})
	part({
		Name = "GoalNetTop",
		Size = Vector3.new(gw, 0.3, 10),
		Position = Vector3.new(0, gh, gz + 5),
		Color = white,
		Transparency = 0.6,
		Material = Enum.Material.ForceField,
		CanCollide = false,
		Parent = map,
	})

	-- Giant scoreboard over the goal
	local board = part({
		Name = "Scoreboard",
		Size = Vector3.new(70, 22, 2),
		Position = Vector3.new(0, 44, zTo + 6),
		Color = Color3.fromRGB(15, 15, 20),
		Parent = map,
	})
	part({
		Name = "ScoreboardLeg",
		Size = Vector3.new(3, 34, 3),
		Position = Vector3.new(-25, 17, zTo + 7),
		Color = Color3.fromRGB(60, 60, 70),
		Parent = map,
	})
	part({
		Name = "ScoreboardLeg",
		Size = Vector3.new(3, 34, 3),
		Position = Vector3.new(25, 17, zTo + 7),
		Color = Color3.fromRGB(60, 60, 70),
		Parent = map,
	})
	surfaceText(
		board,
		Enum.NormalId.Front,
		"KICK FOR PLAYERS",
		Color3.fromRGB(255, 220, 60),
		Color3.fromRGB(15, 15, 20)
	)
end

local PLOT_COLORS = {
	Color3.fromRGB(220, 70, 70),
	Color3.fromRGB(60, 130, 230),
	Color3.fromRGB(240, 180, 40),
	Color3.fromRGB(150, 80, 220),
	Color3.fromRGB(40, 190, 120),
	Color3.fromRGB(240, 120, 40),
}

-- Mini pitch inside each plot: the best XI play on it, the rest sit in the dugout.
local MINI_Z = -45 -- center of the mini pitch
local MINI_W = 40
local MINI_L = 58
-- Formation spots (x, z offset from the mini pitch center, +z = attacking toward the big pitch).
-- Order = squad rank: best player up front, worst in goal.
local FORMATION = {
	{ 0, 16 }, -- ST
	{ -12, 12 }, -- LW
	{ 12, 12 }, -- RW
	{ 0, 2 }, -- CAM
	{ -9, -2 }, -- CM
	{ 9, -2 }, -- CM
	{ -15, -12 }, -- LB
	{ 15, -12 }, -- RB
	{ -5, -15 }, -- CB
	{ 5, -15 }, -- CB
	{ 0, -25 }, -- GK
}
local BENCH_Z = -85
local BENCH_SEATS = 9

local function buildMiniPitch(model, x, color)
	local cz = MINI_Z
	local white = Color3.new(1, 1, 1)
	part({
		Name = "MiniPitch",
		Size = Vector3.new(MINI_W, 0.2, MINI_L),
		Position = Vector3.new(x, 0.7, cz),
		Color = Color3.fromRGB(70, 165, 60),
		Material = Enum.Material.Grass,
		Parent = model,
	})
	-- Mowed stripes
	for i = 0, 5 do
		if i % 2 == 0 then
			part({
				Name = "MiniStripe",
				Size = Vector3.new(MINI_W, 0.05, MINI_L / 6),
				Position = Vector3.new(x, 0.81, cz - MINI_L / 2 + MINI_L / 12 + i * MINI_L / 6),
				Color = Color3.fromRGB(84, 182, 72),
				Material = Enum.Material.Grass,
				CanCollide = false,
				Parent = model,
			})
		end
	end
	-- Checkerboard squares for the "checks" grass theme (hidden until a theme shows them)
	local cols, rows = 4, 6
	for cx = 0, cols - 1 do
		for cr = 0, rows - 1 do
			if (cx + cr) % 2 == 0 then
				part({
					Name = "MiniCheck",
					Size = Vector3.new(MINI_W / cols, 0.05, MINI_L / rows),
					Position = Vector3.new(
						x - MINI_W / 2 + MINI_W / cols * (cx + 0.5),
						0.81,
						cz - MINI_L / 2 + MINI_L / rows * (cr + 0.5)
					),
					Color = Color3.fromRGB(84, 182, 72),
					Material = Enum.Material.Grass,
					Transparency = 1,
					CanCollide = false,
					CastShadow = false,
					Parent = model,
				})
			end
		end
	end
	local function line(sx, sz, px, pz)
		part({
			Name = "MiniLine",
			Size = Vector3.new(sx, 0.06, sz),
			Position = Vector3.new(x + px, 0.85, cz + pz),
			Color = white,
			CanCollide = false,
			Parent = model,
		})
	end
	line(MINI_W, 0.4, 0, MINI_L / 2 - 0.2)
	line(MINI_W, 0.4, 0, -MINI_L / 2 + 0.2)
	line(0.4, MINI_L, MINI_W / 2 - 0.2, 0)
	line(0.4, MINI_L, -MINI_W / 2 + 0.2, 0)
	line(MINI_W, 0.4, 0, 0)
	for _, e in { -1, 1 } do
		-- Penalty boxes
		line(18, 0.4, 0, e * (MINI_L / 2 - 8))
		line(0.4, 8, -9, e * (MINI_L / 2 - 4))
		line(0.4, 8, 9, e * (MINI_L / 2 - 4))
		-- Little goals (no collision so nobody gets stuck)
		local gz = cz + e * (MINI_L / 2 + 0.6)
		for _, gx in { -4, 4 } do
			part({
				Name = "MiniPost",
				Size = Vector3.new(0.5, 4, 0.5),
				Position = Vector3.new(x + gx, 2.8, gz),
				Color = white,
				CanCollide = false,
				Parent = model,
			})
		end
		part({
			Name = "MiniBar",
			Size = Vector3.new(8.5, 0.5, 0.5),
			Position = Vector3.new(x, 4.8, gz),
			Color = white,
			CanCollide = false,
			Parent = model,
		})
		part({
			Name = "MiniNet",
			Size = Vector3.new(8, 4, 0.1),
			Position = Vector3.new(x, 2.8, gz + e * 2),
			Color = white,
			Transparency = 0.6,
			Material = Enum.Material.ForceField,
			CanCollide = false,
			Parent = model,
		})
	end
	-- Center circle (a thin ring of dots)
	for a = 0, 15 do
		local ang = a / 16 * math.pi * 2
		line(0.6, 0.6, math.cos(ang) * 6, math.sin(ang) * 6)
	end

	-- Dugout at the back for the subs
	part({
		Name = "DugoutBack",
		Size = Vector3.new(MINI_W + 2, 7, 1),
		Position = Vector3.new(x, 4, BENCH_Z - 4),
		Color = color:Lerp(Color3.new(0, 0, 0), 0.35),
		Parent = model,
	})
	part({
		Name = "DugoutRoof",
		Size = Vector3.new(MINI_W + 2, 0.5, 7),
		CFrame = CFrame.new(x, 7.8, BENCH_Z - 1) * CFrame.Angles(math.rad(-8), 0, 0),
		Color = Color3.fromRGB(190, 225, 255),
		Material = Enum.Material.Glass,
		Transparency = 0.45,
		CanCollide = false,
		Parent = model,
	})
	part({
		Name = "DugoutBench",
		Size = Vector3.new(MINI_W, 1, 2.4),
		Position = Vector3.new(x, 1.1, BENCH_Z - 2.4),
		Color = color,
		Parent = model,
	})
	local subsBoard = part({
		Name = "SubsBoard",
		Size = Vector3.new(10, 2.4, 0.4),
		Position = Vector3.new(x, 9.6, BENCH_Z - 4),
		Color = Color3.fromRGB(20, 20, 25),
		CanCollide = false,
		Parent = model,
	})
	surfaceText(subsBoard, Enum.NormalId.Back, "SUBS", Color3.fromRGB(255, 220, 60), Color3.fromRGB(20, 20, 25))
end

local function buildPlots(map)
	-- Concrete apron behind the kick line
	part({
		Name = "Apron",
		Size = Vector3.new(W, 4, -BACK_Z - 10),
		Position = Vector3.new(0, -2, (BACK_Z - 10) / 2),
		Color = Color3.fromRGB(55, 125, 50),
		Material = Enum.Material.Grass,
		Parent = map,
	})

	local plotsFolder = Instance.new("Folder")
	plotsFolder.Name = "Plots"
	plotsFolder.Parent = workspace

	local plots = {}
	for i = 1, PLOT_COUNT do
		local x = -HALF + PLOT_WIDTH / 2 + 2 + (i - 1) * (PLOT_WIDTH + 2)
		local color = PLOT_COLORS[i]
		local model = Instance.new("Model")
		model.Name = "Plot" .. i
		model:SetAttribute("Index", i)
		model.Parent = plotsFolder

		local baseLen = 92
		local baseZ = -12 - baseLen / 2
		part({
			Name = "Base",
			Size = Vector3.new(PLOT_WIDTH - 2, 0.6, baseLen),
			Position = Vector3.new(x, 0.3, baseZ),
			Color = color:Lerp(Color3.new(1, 1, 1), 0.55),
			Material = Enum.Material.SmoothPlastic,
			Parent = model,
		})
		-- Colored border
		for _, sx in { -1, 1 } do
			part({
				Name = "Rail",
				Size = Vector3.new(0.8, 1.6, baseLen),
				Position = Vector3.new(x + sx * (PLOT_WIDTH / 2 - 1), 0.8, baseZ),
				Color = color,
				Parent = model,
			})
		end

		buildMiniPitch(model, x, color)
		model:SetAttribute("PitchCenter", Vector3.new(x, 0.8, MINI_Z))
		model:SetAttribute("PitchSize", Vector3.new(MINI_W, 0, MINI_L))

		-- Pads 1-11: formation spots on the mini pitch. Pads 12+: dugout seats.
		local pads = {}
		local function makePad(n, cf, size, onPitch)
			local pad = part({
				Name = "Pad" .. n,
				Shape = Enum.PartType.Cylinder,
				Size = Vector3.new(0.2, size, size),
				CFrame = cf * CFrame.Angles(0, 0, math.pi / 2),
				Color = Color3.fromRGB(60, 60, 60),
				Transparency = 0.5,
				CanCollide = false,
				Parent = model,
			})
			pad:SetAttribute("Index", n)
			pad:SetAttribute("OnPitch", onPitch)
			local lockAnchor = Instance.new("BillboardGui")
			lockAnchor.Name = "Lock"
			lockAnchor.Size = UDim2.fromScale(3, 1.5)
			lockAnchor.StudsOffsetWorldSpace = Vector3.new(0, 1.5, 0)
			lockAnchor.MaxDistance = 60
			lockAnchor.Parent = pad
			label(lockAnchor, "LOCKED", Color3.fromRGB(200, 200, 200))
			pads[n] = pad
		end
		for n, spot in FORMATION do
			makePad(n, CFrame.new(x + spot[1], 0.9, MINI_Z + spot[2]), 4, true)
		end
		local seatGap = MINI_W / BENCH_SEATS
		for j = 1, BENCH_SEATS do
			local sx = x - MINI_W / 2 + seatGap * (j - 0.5)
			makePad(#FORMATION + j, CFrame.new(sx, 0.7, BENCH_Z), 3.4, false)
		end

		local kickSpot = part({
			Name = "KickSpot",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(0.3, 7, 7),
			CFrame = CFrame.new(x, 0.15, -4) * CFrame.Angles(0, 0, math.pi / 2),
			Color = color,
			Material = Enum.Material.Neon,
			CanCollide = false,
			Parent = model,
		})

		-- Owner sign at the back
		local sign = part({
			Name = "Sign",
			Size = Vector3.new(34, 8, 1),
			Position = Vector3.new(x, 9, -101),
			Color = color,
			Parent = model,
		})
		part({
			Name = "SignPost",
			Size = Vector3.new(1.5, 6, 1.5),
			Position = Vector3.new(x - 12, 3, -101),
			Color = Color3.fromRGB(60, 60, 60),
			Parent = model,
		})
		part({
			Name = "SignPost",
			Size = Vector3.new(1.5, 6, 1.5),
			Position = Vector3.new(x + 12, 3, -101),
			Color = Color3.fromRGB(60, 60, 60),
			Parent = model,
		})
		local signText = surfaceText(sign, Enum.NormalId.Back, "Empty Plot", Color3.new(1, 1, 1), color)

		local spawn = Instance.new("SpawnLocation")
		spawn.Name = "Spawn"
		spawn.Anchored = true
		spawn.Neutral = true
		spawn.Size = Vector3.new(6, 0.2, 6)
		spawn.Position = Vector3.new(x, 0.7, -10)
		spawn.Transparency = 1
		spawn.CanCollide = false
		spawn.Duration = 0
		spawn.Parent = model

		plots[i] = {
			index = i,
			model = model,
			x = x,
			color = color,
			pads = pads,
			kickSpot = kickSpot,
			signText = signText,
			owner = nil,
		}
	end
	return plots
end

-- Three big leaderboards on the back wall, behind the plots. Leaderboards.luau fills them in.
local function buildLeaderboards(map)
	local folder = Instance.new("Folder")
	folder.Name = "Leaderboards"
	folder.Parent = map
	local boards = {
		{ "Trophies", -100, Color3.fromRGB(255, 200, 60) },
		{ "TeamOvr", 0, Color3.fromRGB(120, 200, 255) },
		{ "Discovered", 100, Color3.fromRGB(140, 255, 140) },
	}
	for _, b in boards do
		local board = part({
			Name = b[1],
			Size = Vector3.new(60, 32, 1),
			Position = Vector3.new(b[2], 31, BACK_Z + 1.6),
			Color = Color3.fromRGB(18, 20, 30),
			Parent = folder,
		})
		board:SetAttribute("Accent", b[3])
		for _, sx in { -1, 1 } do
			part({
				Name = "BoardFrame",
				Size = Vector3.new(1.2, 33, 1.4),
				Position = Vector3.new(b[2] + sx * 30.4, 31, BACK_Z + 1.6),
				Color = b[3],
				Material = Enum.Material.Neon,
				Parent = folder,
			})
		end
		part({
			Name = "BoardLeg",
			Size = Vector3.new(2, 16, 2),
			Position = Vector3.new(b[2], 8, BACK_Z + 2),
			Color = Color3.fromRGB(60, 60, 70),
			Parent = folder,
		})
	end
end

function MapBuilder.Build()
	for _, name in { "Baseplate", "SpawnLocation" } do
		local old = workspace:FindFirstChild(name)
		if old then
			old:Destroy()
		end
	end
	local existing = workspace:FindFirstChild("Map")
	if existing then
		existing:Destroy()
	end
	setupLighting()
	local map = Instance.new("Folder")
	map.Name = "Map"
	map.Parent = workspace
	buildPitch(map)
	buildWalls(map)
	local plots = buildPlots(map)
	buildLeaderboards(map)
	return plots
end

return MapBuilder
