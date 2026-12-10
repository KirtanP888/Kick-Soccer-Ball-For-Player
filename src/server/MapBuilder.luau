-- Builds the stadium at server start: pitch, zones, walls, stands and player plots.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Stadium = require(ReplicatedStorage.Shared.Stadium)
local Training = require(ReplicatedStorage.Shared.Training)

local MapBuilder = {}

local W = Config.PitchWidth
local HALF = W / 2
local PLOT_COUNT = 6
local PLOT_WIDTH = 48
local BACK_Z = Stadium.BACK_Z

local part = Stadium.part
local label = Stadium.label
local surfaceText = Stadium.surfaceText

local function setupLighting()
	Lighting.ClockTime = 14.5
	-- A gentler sun: bright whites (fences, lines, kits) stay readable instead of blowing out,
	-- and the shadows are a light touch rather than the main look
	Lighting.Brightness = 1.8
	Lighting.ExposureCompensation = -0.2
	Lighting.OutdoorAmbient = Color3.fromRGB(165, 165, 172)
	Lighting.GlobalShadows = true
	-- Lighting.Technology is set in default.project.json (scripts can't set it): ShadowMap, as
	-- Future's per-pixel lighting and shadows cost a lot of frame time on the long pitch.
	Lighting.ShadowSoftness = 0.5
	Lighting.EnvironmentDiffuseScale = 1
	Lighting.EnvironmentSpecularScale = 1
	-- Thin haze only: the far zones of the long pitch must stay visible
	local a = Lighting:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere")
	a.Density = 0.18
	a.Offset = 0.1
	a.Color = Color3.fromRGB(214, 214, 208) -- soft grey haze instead of bright blue sky
	a.Decay = Color3.fromRGB(160, 160, 152)
	a.Glare = 0.3
	a.Haze = 1.6
	a.Parent = Lighting
	local cc = Lighting:FindFirstChildOfClass("ColorCorrectionEffect") or Instance.new("ColorCorrectionEffect")
	cc.Saturation = 0.2
	cc.Contrast = 0.05
	cc.TintColor = Color3.fromRGB(255, 251, 242) -- a touch of warm afternoon sun
	cc.Parent = Lighting
	-- Bloom: neon (goal trim, fireworks, rarity glows) glows a bit more
	local b = Lighting:FindFirstChildOfClass("BloomEffect") or Instance.new("BloomEffect")
	b.Intensity = 0.8
	b.Threshold = 1.35
	b.Size = 28
	b.Parent = Lighting
	local rays = Lighting:FindFirstChildOfClass("SunRaysEffect") or Instance.new("SunRaysEffect")
	rays.Intensity = 0.03
	rays.Spread = 0.75
	rays.Parent = Lighting
	-- Drifting clouds over the stadium
	local clouds = workspace.Terrain:FindFirstChildOfClass("Clouds") or Instance.new("Clouds")
	clouds.Cover = 0.5
	clouds.Density = 0.55
	clouds.Color = Color3.fromRGB(255, 255, 255)
	clouds.Parent = workspace.Terrain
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
-- Plots run deep behind the kick line so each squad has room to pass without balls
-- crossing into the next plot.
local MINI_Z = -72 -- center of the mini pitch
local MINI_W = 40
local MINI_L = 90
-- Formation spots (x, z offset from the mini pitch center, +z = attacking toward the big pitch).
-- Order = squad rank: best player up front, worst in goal.
local FORMATION = {
	{ 0, 26 }, -- ST
	{ -12, 19 }, -- LW
	{ 12, 19 }, -- RW
	{ 0, 5 }, -- CAM
	{ -10, -4 }, -- CM
	{ 10, -4 }, -- CM
	{ -15, -19 }, -- LB
	{ 15, -19 }, -- RB
	{ -6, -24 }, -- CB
	{ 6, -24 }, -- CB
	{ 0, -38 }, -- GK
}
local BENCH_Z = -150
-- 9 seats from Squad Size + 2 more with VIP (Config.MaxSlots - the XI)
local BENCH_SEATS = 11
local BENCH_W = 42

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
		Size = Vector3.new(BENCH_W + 2, 7, 1),
		Position = Vector3.new(x, 4, BENCH_Z - 4),
		Color = color:Lerp(Color3.new(0, 0, 0), 0.35),
		Parent = model,
	})
	part({
		Name = "DugoutRoof",
		Size = Vector3.new(BENCH_W + 2, 0.5, 7),
		CFrame = CFrame.new(x, 7.8, BENCH_Z - 1) * CFrame.Angles(math.rad(-8), 0, 0),
		Color = Color3.fromRGB(190, 225, 255),
		Material = Enum.Material.Glass,
		Transparency = 0.45,
		CanCollide = false,
		Parent = model,
	})
	part({
		Name = "DugoutBench",
		Size = Vector3.new(BENCH_W, 1, 2.4),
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

		local baseLen = 174
		local baseZ = -12 - baseLen / 2
		part({
			Name = "Base",
			Size = Vector3.new(PLOT_WIDTH - 2, 0.6, baseLen),
			Position = Vector3.new(x, 0.3, baseZ),
			Color = color:Lerp(Color3.new(1, 1, 1), 0.55),
			Material = Enum.Material.SmoothPlastic,
			Parent = model,
		})
		-- Colored kerb and a trimmed hedge on each side, so neighbouring squads stay apart
		for _, sx in { -1, 1 } do
			part({
				Name = "Rail",
				Size = Vector3.new(0.8, 1.6, baseLen),
				Position = Vector3.new(x + sx * (PLOT_WIDTH / 2 - 1), 0.8, baseZ),
				Color = color,
				Parent = model,
			})
			part({
				Name = "Hedge",
				Size = Vector3.new(1.6, 4, baseLen - 24),
				Position = Vector3.new(x + sx * (PLOT_WIDTH / 2 + 0.2), 2, baseZ - 12),
				Color = Color3.fromRGB(48, 100, 42),
				Material = Enum.Material.Grass,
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
		local seatGap = BENCH_W / BENCH_SEATS
		for j = 1, BENCH_SEATS do
			local sx = x - BENCH_W / 2 + seatGap * (j - 0.5)
			makePad(#FORMATION + j, CFrame.new(sx, 0.7, BENCH_Z), 3.4, false)
		end

		local kickSpot = part({
			Name = "KickSpot",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(0.3, 7, 7),
			CFrame = CFrame.new(x, 0.15, -4) * CFrame.Angles(0, 0, math.pi / 2),
			Color = color,
			Material = Enum.Material.SmoothPlastic,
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
				Material = Enum.Material.Metal,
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

-- Training ground, far to the side of the stadium: one goal per plot so nobody shares.
-- The keeper, wall and ball are drawn by the shooter's own client.
local function buildTraining(map)
	local folder = Instance.new("Folder")
	folder.Name = "Training"
	folder.Parent = map
	local white = Color3.new(1, 1, 1)
	local length, back = 150, -125
	local width = Training.BayWidth
	for bay = 1, Training.Bays do
		local o = Training.Origin(bay)
		local function box(name, size, offset, color, props)
			local p = {
				Name = name,
				Size = size,
				Position = o + offset,
				Color = color,
				Parent = folder,
			}
			for k, v in props or {} do
				p[k] = v
			end
			return part(p)
		end
		local grass = { Material = Enum.Material.Grass }
		box(
			"Ground",
			Vector3.new(width, 4, length),
			Vector3.new(0, -2, back + length / 2),
			Color3.fromRGB(62, 140, 55),
			grass
		)
		for i = 0, 6, 2 do
			box(
				"Stripe",
				Vector3.new(width, 0.05, 18),
				Vector3.new(0, 0.03, -i * 18 - 9),
				Color3.fromRGB(76, 160, 66),
				{
					Material = Enum.Material.Grass,
					CanCollide = false,
				}
			)
		end
		local function line(sx, sz, x, z)
			box("Line", Vector3.new(sx, 0.06, sz), Vector3.new(x, 0.08, z), white, { CanCollide = false })
		end
		line(width - 4, 0.5, 0, 0)
		line(52, 0.5, 0, -42)
		line(0.5, 42, -26, -21)
		line(0.5, 42, 26, -21)
		for _, kind in Training.Order do
			local spot = Training.Kinds[kind].spot
			line(1, 1, spot.X, spot.Z)
		end
		-- Goal and net
		local half, height = Training.GoalHalf, Training.GoalHeight
		for _, sx in { -1, 1 } do
			box("Post", Vector3.new(0.7, height, 0.7), Vector3.new(sx * half, height / 2, 0), white)
		end
		box("Crossbar", Vector3.new(half * 2 + 0.7, 0.7, 0.7), Vector3.new(0, height, 0), white)
		local net = { Material = Enum.Material.ForceField, Transparency = 0.4, CanCollide = false }
		box("Net", Vector3.new(half * 2, height, 0.2), Vector3.new(0, height / 2, 6), white, net)
		box("NetTop", Vector3.new(half * 2, 0.2, 6), Vector3.new(0, height, 3), white, net)
		for _, sx in { -1, 1 } do
			box("NetSide", Vector3.new(0.2, height, 6), Vector3.new(sx * half, height / 2, 3), white, net)
		end
		-- Walls all round: tall at the sides and back so each bay feels like its own ground,
		-- and taller still behind the goal to catch wild shots
		local dark = Color3.fromRGB(30, 42, 60)
		local sideH, goalH = 18, 40
		for _, sx in { -1, 1 } do
			box("Fence", Vector3.new(1, sideH, length), Vector3.new(sx * width / 2, sideH / 2, back + length / 2), dark)
		end
		box("BackFence", Vector3.new(width, sideH, 1), Vector3.new(0, sideH / 2, back), dark)
		local wall = box("GoalWall", Vector3.new(width, goalH, 1), Vector3.new(0, goalH / 2, 24), dark)
		surfaceText(wall, Enum.NormalId.Front, "TRAINING GROUND", Color3.fromRGB(255, 220, 80), dark)
	end
end

-- Trading Hut: a little wooden booth on the park path by the kick line, where everyone
-- walks past. Its prompt opens the Trade window (client/TradeUi.luau listens for it).
-- The park's trees there are cleared to make room.
local HUT = Vector3.new(181, 0, 28)
local function buildTradingHut(map)
	local folder = Instance.new("Model")
	folder.Name = "TradingHut"
	folder.Parent = map
	-- Clear the trees standing where the hut goes (every block of a voxel tree carries
	-- the tree's own x, z, so a tree goes whole or not at all)
	for _, d in map:GetDescendants() do
		if d:IsA("BasePart") and (d.Name == "Trunk" or d.Name == "Leaves") then
			local tx = d:GetAttribute("TreeX") or d.CFrame.Position.X
			local tz = d:GetAttribute("TreeZ") or d.CFrame.Position.Z
			if math.abs(tx - HUT.X) < 22 and math.abs(tz - HUT.Z) < 26 then
				d:Destroy()
			end
		end
	end
	-- The park beyond the pitch edge is scenery: an invisible barrier keeps players in and
	-- there's no floor out there. Open the barrier and the fence rails across the front of
	-- the booth and lay a walk-in nook: solid floor up to the counter, walls either side.
	local gap0, gap1 = HUT.Z - 12, HUT.Z + 12
	for _, d in map:GetDescendants() do
		local pos = if d:IsA("BasePart") then d.CFrame.Position else nil
		if not pos or pos.X < HALF - 1 then
			continue
		end
		local z0, z1 = pos.Z - d.Size.Z / 2, pos.Z + d.Size.Z / 2
		local edge = math.abs(pos.X - HALF - 1) < 2
		local post = edge and d.Name == "FencePost" and pos.Z > gap0 and pos.Z < gap1
		-- (and the park's spectator blocks standing in the nook)
		local fan = d.Name == "Fan" and pos.X < HUT.X and pos.Z > gap0 - 2 and pos.Z < gap1 + 2
		if post or fan then
			d:Destroy()
		elseif edge and (d.Name == "Fence" or d.Name == "Barrier") and z0 < gap0 and z1 > gap1 then
			local after = d:Clone()
			after.Size = Vector3.new(d.Size.X, d.Size.Y, z1 - gap1)
			after.CFrame = CFrame.new(pos.X, pos.Y, (gap1 + z1) / 2)
			after.Parent = d.Parent
			d.Size = Vector3.new(d.Size.X, d.Size.Y, gap0 - z0)
			d.CFrame = CFrame.new(pos.X, pos.Y, (z0 + gap0) / 2)
		end
	end
	local front = HUT.X - 9 -- the counter's outer face
	local invisible = {
		Transparency = 1,
		Parent = folder,
	}
	local function solid(name, size, pos)
		local p = table.clone(invisible)
		p.Name, p.Size, p.Position = name, size, pos
		return part(p)
	end
	solid(
		"NookFloor",
		Vector3.new(front - HALF + 4, 2, gap1 - gap0 + 2),
		Vector3.new((HALF - 2 + front + 2) / 2, -1, HUT.Z)
	)
	for _, z in { gap0 - 0.5, gap1 + 0.5 } do
		solid("NookWall", Vector3.new(front - HALF + 2, 40, 1), Vector3.new((HALF + front) / 2 + 1, 20, z))
	end
	local wood = Color3.fromRGB(150, 98, 58)
	local dark = Color3.fromRGB(92, 58, 34)
	local cream = Color3.fromRGB(250, 236, 205)
	local teal = Color3.fromRGB(60, 200, 220)
	-- Built facing -x (toward the pitch): local x is out of the front
	local base = CFrame.lookAt(HUT, HUT + Vector3.new(-1, 0, 0))
	local function box(name, size, offset, color, props)
		local p = {
			Name = name,
			Size = size,
			CFrame = base * CFrame.new(offset),
			Color = color,
			Material = Enum.Material.WoodPlanks,
			Parent = folder,
		}
		for k, v in props or {} do
			p[k] = v
		end
		return part(p)
	end
	-- Size/offset below are in hut space: X across the front, Y up, Z out the back
	box("Floor", Vector3.new(26, 1, 20), Vector3.new(0, 0.5, 0), dark)
	box("Wall", Vector3.new(26, 12, 1), Vector3.new(0, 7, 9.5), wood)
	for _, sx in { -1, 1 } do
		box("Wall", Vector3.new(1, 12, 20), Vector3.new(sx * 12.5, 7, 0), wood)
		box("Post", Vector3.new(1.6, 14, 1.6), Vector3.new(sx * 12.5, 7, -9.5), dark)
	end
	-- Striped awning, tilted down over the counter
	for i = 0, 6 do
		local c = if i % 2 == 0 then teal else cream
		local stripe = box("Awning", Vector3.new(26 / 7, 0.4, 9), Vector3.new(-13 + 26 / 7 * (i + 0.5), 13.2, -12), c, {
			Material = Enum.Material.Fabric,
		})
		stripe.CFrame = stripe.CFrame * CFrame.Angles(math.rad(-18), 0, 0)
	end
	box("Roof", Vector3.new(28, 1.2, 22), Vector3.new(0, 13.6, 0), dark)
	box("Counter", Vector3.new(22, 3.6, 2.4), Vector3.new(0, 2.8, -8.6), wood)
	local top = box("CounterTop", Vector3.new(23, 0.5, 3.2), Vector3.new(0, 4.85, -8.6), cream, {
		Material = Enum.Material.Wood,
	})
	-- Sign over the awning
	local sign = box("Sign", Vector3.new(20, 5, 0.6), Vector3.new(0, 17.6, -9.6), Color3.fromRGB(28, 30, 44), {
		Material = Enum.Material.SmoothPlastic,
	})
	surfaceText(sign, Enum.NormalId.Front, "TRADING HUT", Color3.fromRGB(255, 225, 90))
	for _, sx in { -1, 1 } do
		box("SignTrim", Vector3.new(0.5, 5.4, 0.8), Vector3.new(sx * 10.2, 17.6, -9.6), teal, {
			Material = Enum.Material.Neon,
		})
	end
	local glow = Instance.new("PointLight")
	glow.Color = Color3.fromRGB(255, 210, 140)
	glow.Brightness = 1.4
	glow.Range = 18
	glow.Parent = top
	-- Two player cards pinned to the back wall, up for swaps
	for i, c in { Color3.fromRGB(255, 200, 60), Color3.fromRGB(170, 110, 255) } do
		local sx = if i == 1 then -1 else 1
		local card = box("Card", Vector3.new(4, 5.6, 0.3), Vector3.new(sx * 5, 8, 8.8), c, {
			Material = Enum.Material.SmoothPlastic,
		})
		surfaceText(card, Enum.NormalId.Front, if i == 1 then "90" else "88", Color3.new(1, 1, 1))
	end
	-- Interact from in front of the counter
	local anchor = box("PromptSpot", Vector3.new(4, 4, 1), Vector3.new(0, 4, -10.6), wood, {
		Transparency = 1,
		CanCollide = false,
		CanQuery = false,
	})
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "TradeHutPrompt"
	prompt.ActionText = "Trade"
	prompt.ObjectText = "Trading Hut"
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 14
	prompt.RequiresLineOfSight = false
	prompt.Parent = anchor
	return folder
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
	-- The stretch by the plots is real server parts; the rest of the long pitch is drawn
	-- by each client near its camera (client/FieldStream.luau), over invisible collision.
	Stadium.Segment(Stadium.BACK_Z, Stadium.NEAR_END, map)
	Stadium.Collision(map)
	local plots = buildPlots(map)
	buildLeaderboards(map)
	buildTraining(map)
	buildTradingHut(map)
	return plots
end

return MapBuilder
