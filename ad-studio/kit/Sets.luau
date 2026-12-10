-- The places shots happen. Each set is built once, the first time it is needed, and sits at
-- its own spot in the world. Positions in a shot list are relative to the set's origin.
--   town     bright pastel street. Origin: middle of the road, the street runs along +Z.
--   night    dark back street, one streetlight, brick wall 13 studs ahead (+Z) of the origin.
--   stadium  the game's GOAT stadium end with a packed crowd. Origin: the penalty spot,
--            goal 18 studs ahead (+Z). Side stands from x = +-152 outwards.
--   space    stars, Earth below and ahead (-Y, -Z), the Moon off to the side.
--   sky      a golden stadium on an island above the clouds. Origin: middle of the pitch, goal 60
--            studs ahead (+Z) with a ring of golden stands round it. Cloud sea at y = -45.
--   beach    the end of the town road. The sea starts 6 studs ahead (+Z) of the origin.
--   summit   the highest cloud platform, above and behind the sky stadium (they are one place, so
--            each is seen from the other). 84 wide. Origin: its middle. The throne is at
--            V(0, 4, 27) facing -Z: that is where someone on the seat goes.
--   park     the game's Sunday Park. Origin: the kick line, kicks go along +Z. Plots go behind it.
--   flight   the game's pitch in five zones, for a long kick (see Bits.flight).
--   training the training ground at night. Origin: the penalty spot, goal 18 studs ahead (+Z).
-- Lighting presets (shot.lighting overrides the set's own): day, night, lamplit,
-- bloodlit, dusk, doom, space, skyday, skynight, sunrise, skyhorror, party, floodlit, evening, goat.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Stadium = require(ReplicatedStorage.Shared.Stadium)
local Util = require(script.Parent.Util)

local rgb = Color3.fromRGB
local V = Vector3.new

local Sets = {}

local root = Instance.new("Folder")
root.Name = "AdSets"
root.Parent = workspace

local built = {}

------------------------------------------------------------------------
-- Lighting
------------------------------------------------------------------------

local sky, atmosphere, cc, bloom, clouds
local function lightingObjects()
	if sky then
		return
	end
	for _, d in Lighting:GetChildren() do
		if d:IsA("Sky") or d:IsA("Atmosphere") or d:IsA("PostEffect") then
			d:Destroy()
		end
	end
	sky = Instance.new("Sky")
	sky.StarCount = 5000
	sky.Parent = Lighting
	atmosphere = Instance.new("Atmosphere")
	atmosphere.Parent = Lighting
	cc = Instance.new("ColorCorrectionEffect")
	cc.Parent = Lighting
	bloom = Instance.new("BloomEffect")
	bloom.Parent = Lighting
	clouds = workspace.Terrain:FindFirstChildOfClass("Clouds") or Instance.new("Clouds")
	clouds.Parent = workspace.Terrain
end

local PRESETS = {
	day = {
		ClockTime = 13.5,
		Brightness = 3,
		Ambient = rgb(150, 150, 165),
		OutdoorAmbient = rgb(175, 175, 190),
		FogEnd = 100000,
		FogColor = rgb(200, 220, 255),
		atmo = { Density = 0.28, Offset = 0.1, Color = rgb(200, 225, 255), Decay = rgb(120, 160, 230), Glare = 0, Haze = 0.5 },
		cc = { Saturation = 0.3, Contrast = 0.06, Brightness = 0.03, TintColor = rgb(255, 255, 255) },
		bloom = { Intensity = 0.45, Size = 22, Threshold = 2.1 },
		clouds = { Cover = 0.55, Density = 0.6, Color = rgb(255, 255, 255) },
		celestial = true,
	},
	dusk = {
		ClockTime = 17.85,
		Brightness = 2.2,
		Ambient = rgb(120, 90, 110),
		OutdoorAmbient = rgb(150, 110, 120),
		FogEnd = 100000,
		FogColor = rgb(255, 170, 120),
		atmo = { Density = 0.35, Offset = 0.2, Color = rgb(255, 180, 140), Decay = rgb(200, 90, 120), Glare = 0.6, Haze = 1.6 },
		cc = { Saturation = 0.35, Contrast = 0.1, Brightness = 0, TintColor = rgb(255, 235, 225) },
		bloom = { Intensity = 1, Size = 30, Threshold = 1.3 },
		clouds = { Cover = 0.5, Density = 0.5, Color = rgb(255, 210, 190) },
		celestial = true,
	},
	night = {
		ClockTime = 0,
		Brightness = 1,
		Ambient = rgb(75, 80, 120),
		OutdoorAmbient = rgb(85, 95, 140),
		FogStart = 30,
		FogEnd = 260,
		FogColor = rgb(12, 14, 30),
		atmo = { Density = 0.3, Offset = 0, Color = rgb(40, 50, 90), Decay = rgb(10, 12, 30), Glare = 0, Haze = 0.5 },
		cc = { Saturation = 0.05, Contrast = 0.15, Brightness = 0, TintColor = rgb(220, 225, 255) },
		bloom = { Intensity = 1.2, Size = 30, Threshold = 1.1 },
		clouds = { Cover = 0.3, Density = 0.3, Color = rgb(60, 65, 90) },
		celestial = true,
	},
	-- Night with people lit as if by a lamp. Studio turns real lamps off when it is busy; this
	-- look doesn't need them.
	lamplit = {
		ClockTime = 0,
		Brightness = 2.4,
		Ambient = rgb(150, 128, 112),
		OutdoorAmbient = rgb(165, 142, 128),
		FogStart = 40,
		FogEnd = 300,
		FogColor = rgb(14, 15, 32),
		atmo = { Density = 0.25, Offset = 0, Color = rgb(40, 45, 80), Decay = rgb(10, 12, 30), Glare = 0, Haze = 0.4 },
		cc = { Saturation = 0.15, Contrast = 0.12, Brightness = 0.02, TintColor = rgb(255, 236, 214) },
		bloom = { Intensity = 0.8, Size = 26, Threshold = 1.4 },
		clouds = { Cover = 0.3, Density = 0.3, Color = rgb(60, 65, 90) },
		celestial = true,
	},
	-- The same night, drenched in red
	bloodlit = {
		ClockTime = 0,
		Brightness = 2,
		Ambient = rgb(165, 95, 95),
		OutdoorAmbient = rgb(175, 100, 100),
		FogStart = 40,
		FogEnd = 300,
		FogColor = rgb(40, 5, 10),
		atmo = { Density = 0.3, Offset = 0, Color = rgb(110, 15, 25), Decay = rgb(50, 5, 12), Glare = 0, Haze = 1 },
		cc = { Saturation = 0.1, Contrast = 0.2, Brightness = 0.02, TintColor = rgb(255, 170, 165) },
		bloom = { Intensity = 1, Size = 30, Threshold = 1.2 },
		clouds = { Cover = 0.6, Density = 0.5, Color = rgb(90, 15, 25) },
		celestial = true,
	},
	-- The sky stadium: late-afternoon gold, at night, at sunrise, and when the giant is angry
	skyday = {
		ClockTime = 15.2,
		Brightness = 2.8,
		Ambient = rgb(165, 150, 140),
		OutdoorAmbient = rgb(190, 175, 165),
		FogEnd = 100000,
		FogColor = rgb(255, 235, 200),
		atmo = { Density = 0.2, Offset = 0.2, Color = rgb(255, 235, 205), Decay = rgb(240, 180, 130), Glare = 0.2, Haze = 0.8 },
		cc = { Saturation = 0.25, Contrast = 0.1, Brightness = 0.01, TintColor = rgb(255, 246, 228) },
		bloom = { Intensity = 0.5, Size = 22, Threshold = 1.9 },
		clouds = { Cover = 0.35, Density = 0.4, Color = rgb(255, 245, 230) },
		celestial = true,
	},
	skynight = {
		ClockTime = 0,
		Brightness = 2.2,
		Ambient = rgb(150, 155, 205),
		OutdoorAmbient = rgb(160, 165, 215),
		FogEnd = 100000,
		FogColor = rgb(20, 24, 60),
		atmo = { Density = 0.15, Offset = 0, Color = rgb(50, 60, 120), Decay = rgb(20, 20, 60), Glare = 0, Haze = 0.3 },
		cc = { Saturation = 0.2, Contrast = 0.14, Brightness = 0.02, TintColor = rgb(225, 228, 255) },
		bloom = { Intensity = 0.9, Size = 26, Threshold = 1.4 },
		clouds = { Cover = 0.2, Density = 0.3, Color = rgb(70, 75, 120) },
		celestial = true,
	},
	sunrise = {
		ClockTime = 6.35,
		Brightness = 2.4,
		Ambient = rgb(165, 120, 120),
		OutdoorAmbient = rgb(190, 140, 130),
		FogEnd = 100000,
		FogColor = rgb(255, 180, 120),
		atmo = { Density = 0.28, Offset = 0.1, Color = rgb(255, 175, 120), Decay = rgb(255, 120, 110), Glare = 0.4, Haze = 1.4 },
		cc = { Saturation = 0.3, Contrast = 0.1, Brightness = 0.02, TintColor = rgb(255, 232, 205) },
		bloom = { Intensity = 0.45, Size = 22, Threshold = 2 },
		clouds = { Cover = 0.5, Density = 0.4, Color = rgb(255, 190, 150) },
		celestial = true,
	},
	skyhorror = {
		ClockTime = 0,
		Brightness = 1.7,
		Ambient = rgb(120, 80, 105),
		OutdoorAmbient = rgb(125, 80, 110),
		FogEnd = 1400,
		FogColor = rgb(40, 8, 24),
		atmo = { Density = 0.3, Offset = 0, Color = rgb(90, 20, 45), Decay = rgb(40, 5, 20), Glare = 0, Haze = 1.2 },
		cc = { Saturation = 0, Contrast = 0.24, Brightness = 0, TintColor = rgb(255, 205, 210) },
		bloom = { Intensity = 1, Size = 30, Threshold = 1.2 },
		clouds = { Cover = 0.7, Density = 0.6, Color = rgb(70, 15, 35) },
		celestial = false,
	},
	-- The town at night, everyone out partying
	party = {
		ClockTime = 0,
		Brightness = 2.2,
		Ambient = rgb(205, 155, 215),
		OutdoorAmbient = rgb(210, 160, 220),
		FogStart = 60,
		FogEnd = 500,
		FogColor = rgb(40, 14, 70),
		atmo = { Density = 0.25, Offset = 0, Color = rgb(90, 40, 130), Decay = rgb(40, 10, 70), Glare = 0, Haze = 0.6 },
		cc = { Saturation = 0.35, Contrast = 0.14, Brightness = 0.02, TintColor = rgb(255, 228, 255) },
		bloom = { Intensity = 1.1, Size = 30, Threshold = 1.2 },
		clouds = { Cover = 0.3, Density = 0.3, Color = rgb(90, 50, 130) },
		celestial = true,
	},
	-- Something is very wrong: a purple-black sky over a lit pitch
	doom = {
		ClockTime = 17.9,
		Brightness = 2,
		Ambient = rgb(140, 115, 180),
		OutdoorAmbient = rgb(155, 125, 195),
		FogEnd = 100000,
		FogColor = rgb(60, 30, 90),
		atmo = { Density = 0.25, Offset = 0, Color = rgb(90, 50, 130), Decay = rgb(40, 10, 70), Glare = 0, Haze = 2 },
		cc = { Saturation = 0.1, Contrast = 0.18, Brightness = 0.02, TintColor = rgb(225, 210, 255) },
		bloom = { Intensity = 1.1, Size = 30, Threshold = 1.2 },
		clouds = { Cover = 0.85, Density = 0.8, Color = rgb(70, 45, 95) },
		celestial = false,
	},
	-- The training ground at night under white floodlights
	floodlit = {
		ClockTime = 0,
		Brightness = 3,
		Ambient = rgb(182, 188, 206),
		OutdoorAmbient = rgb(196, 202, 222),
		FogEnd = 100000,
		FogColor = rgb(14, 18, 36),
		atmo = { Density = 0.15, Offset = 0, Color = rgb(40, 50, 90), Decay = rgb(10, 12, 30), Glare = 0, Haze = 0.3 },
		cc = { Saturation = 0.25, Contrast = 0.12, Brightness = 0.02, TintColor = rgb(235, 242, 255) },
		bloom = { Intensity = 0.9, Size = 26, Threshold = 1.3 },
		clouds = { Cover = 0.3, Density = 0.3, Color = rgb(60, 65, 90) },
		celestial = true,
	},
	-- A big match in the evening: warm sky, but the pitch and faces stay bright
	evening = {
		ClockTime = 17.7,
		Brightness = 3,
		Ambient = rgb(176, 156, 168),
		OutdoorAmbient = rgb(196, 172, 182),
		FogEnd = 100000,
		FogColor = rgb(255, 180, 130),
		atmo = { Density = 0.25, Offset = 0.1, Color = rgb(255, 190, 150), Decay = rgb(210, 110, 130), Glare = 0.2, Haze = 1 },
		cc = { Saturation = 0.28, Contrast = 0.08, Brightness = 0.06, TintColor = rgb(255, 240, 230) },
		bloom = { Intensity = 0.8, Size = 26, Threshold = 1.5 },
		clouds = { Cover = 0.5, Density = 0.5, Color = rgb(255, 215, 195) },
		celestial = true,
	},
	-- The GOAT Zone: night, everything tinted the zone's glowing cyan
	goat = {
		ClockTime = 0,
		Brightness = 1.8,
		Ambient = rgb(84, 128, 150),
		OutdoorAmbient = rgb(90, 140, 165),
		FogEnd = 100000,
		FogColor = rgb(5, 40, 50),
		atmo = { Density = 0.22, Offset = 0, Color = rgb(20, 110, 130), Decay = rgb(0, 40, 60), Glare = 0, Haze = 1 },
		cc = { Saturation = 0.3, Contrast = 0.16, Brightness = 0.02, TintColor = rgb(205, 248, 255) },
		bloom = { Intensity = 1.2, Size = 30, Threshold = 1.2 },
		clouds = { Cover = 0.5, Density = 0.5, Color = rgb(20, 70, 90) },
		celestial = false,
	},
	space = {
		ClockTime = 0,
		Brightness = 1.2,
		Ambient = rgb(90, 90, 110),
		OutdoorAmbient = rgb(90, 90, 110),
		FogEnd = 100000,
		FogColor = rgb(0, 0, 0),
		atmo = { Density = 0, Offset = 0, Color = rgb(0, 0, 0), Decay = rgb(0, 0, 0), Glare = 0, Haze = 0 },
		cc = { Saturation = 0.25, Contrast = 0.12, Brightness = 0, TintColor = rgb(255, 255, 255) },
		bloom = { Intensity = 1.2, Size = 32, Threshold = 1.1 },
		clouds = { Cover = 0, Density = 0, Color = rgb(255, 255, 255) },
		celestial = false,
	},
}
Sets.PRESETS = PRESETS

function Sets.light(name: string)
	lightingObjects()
	local p = PRESETS[name] or PRESETS.day
	Lighting.ClockTime = p.ClockTime
	Lighting.Brightness = p.Brightness
	Lighting.Ambient = p.Ambient
	Lighting.OutdoorAmbient = p.OutdoorAmbient
	Lighting.FogStart = p.FogStart or 0
	Lighting.FogEnd = p.FogEnd
	Lighting.FogColor = p.FogColor
	Lighting.GlobalShadows = true
	Lighting.EnvironmentDiffuseScale = 1
	Lighting.EnvironmentSpecularScale = 0.6
	for k, v in p.atmo do
		atmosphere[k] = v
	end
	for k, v in p.cc do
		cc[k] = v
	end
	for k, v in p.bloom do
		bloom[k] = v
	end
	for k, v in p.clouds do
		clouds[k] = v
	end
	sky.CelestialBodiesShown = p.celestial
end

------------------------------------------------------------------------
-- Builders
------------------------------------------------------------------------

local function maker(folder: Instance, origin: Vector3)
	return function(props)
		props.Parent = props.Parent or folder
		if props.Position then
			props.Position = props.Position + origin
		end
		if props.CFrame then
			props.CFrame = props.CFrame + origin
		end
		return Util.part(props)
	end
end

local PASTEL = {
	rgb(255, 182, 210),
	rgb(170, 235, 200),
	rgb(200, 180, 255),
	rgb(255, 214, 170),
	rgb(170, 215, 255),
	rgb(255, 240, 160),
	rgb(255, 200, 190),
}
local ROOFS = { rgb(240, 100, 110), rgb(90, 160, 230), rgb(255, 255, 255), rgb(120, 100, 200), rgb(250, 150, 80) }

local function tree(P, pos: Vector3, s: number)
	P({ Name = "Trunk", Size = V(1.4, 7, 1.4) * s, Position = pos + V(0, 3.5 * s, 0), Color = rgb(140, 95, 60), Material = Enum.Material.Wood })
	P({
		Name = "Leaves",
		Shape = Enum.PartType.Ball,
		Size = V(9, 9, 9) * s,
		Position = pos + V(0, 9.5 * s, 0),
		Color = rgb(110, 210, 90),
	})
	P({
		Name = "Leaves",
		Shape = Enum.PartType.Ball,
		Size = V(6, 6, 6) * s,
		Position = pos + V(2.5, 12 * s, 1) ,
		Color = rgb(130, 225, 105),
	})
end

local function house(P, pos: Vector3, facing: number, color: Color3, roof: Color3, w: number, h: number)
	local cf = CFrame.new(pos) * CFrame.Angles(0, facing, 0)
	local d = 20
	P({ Name = "House", Size = V(w, h, d), CFrame = cf * CFrame.new(0, h / 2, 0), Color = color })
	-- Pitched roof from two wedges
	for _, side in { -1, 1 } do
		P({
			ClassName = "WedgePart",
			Name = "Roof",
			Size = V(d + 2, 7, w / 2 + 1),
			CFrame = cf * CFrame.new(side * (w / 4 + 0.5), h + 3.5, 0) * CFrame.Angles(0, side * math.pi / 2, 0),
			Color = roof,
		})
	end
	-- Door, windows, step (front faces local -Z)
	local front = cf * CFrame.new(0, 0, -d / 2)
	P({ Name = "Door", Size = V(4, 7, 0.4), CFrame = front * CFrame.new(0, 3.5, -0.1), Color = color:Lerp(rgb(90, 60, 50), 0.7) })
	P({ Name = "Step", Size = V(6, 0.6, 2), CFrame = front * CFrame.new(0, 0.3, -1), Color = rgb(235, 235, 235) })
	for _, x in { -w / 2 + 4, w / 2 - 4 } do
		for _, y in { 5, h - 4 } do
			P({ Name = "Window", Size = V(4, 3.4, 0.3), CFrame = front * CFrame.new(x, y, -0.1), Color = rgb(150, 210, 255), Material = Enum.Material.Glass, Transparency = 0.1 })
			P({ Name = "Frame", Size = V(4.6, 0.5, 0.4), CFrame = front * CFrame.new(x, y - 2, -0.15), Color = rgb(255, 255, 255) })
		end
	end
	P({ Name = "Window", Size = V(4, 3.4, 0.3), CFrame = front * CFrame.new(0, h - 4, -0.1), Color = rgb(150, 210, 255), Material = Enum.Material.Glass })
end

local function lamp(P, pos: Vector3, lit: boolean, color: Color3?)
	P({ Name = "LampPole", Size = V(0.6, 14, 0.6), Position = pos + V(0, 7, 0), Color = rgb(60, 60, 70), Material = Enum.Material.Metal })
	P({ Name = "LampArm", Size = V(0.4, 0.4, 3), Position = pos + V(0, 13.8, 1.3), Color = rgb(60, 60, 70), Material = Enum.Material.Metal })
	local bulb = P({
		Name = "LampHead",
		Size = V(1.6, 0.6, 2),
		Position = pos + V(0, 13.5, 2.6),
		Color = if lit then (color or rgb(255, 220, 150)) else rgb(240, 240, 230),
		Material = if lit then Enum.Material.Neon else Enum.Material.SmoothPlastic,
	})
	return bulb
end

function Sets.town()
	local origin = V(0, 0, 0)
	local f = Instance.new("Folder")
	f.Name = "town"
	local P = maker(f, origin)
	P({ Name = "Ground", Size = V(900, 2, 1600), Position = V(0, -1, 300), Color = rgb(120, 215, 95), Material = Enum.Material.Grass })
	P({ Name = "Road", Size = V(24, 0.2, 1600), Position = V(0, 0.05, 300), Color = rgb(95, 100, 115) })
	for z = -480, 1080, 24 do
		P({ Name = "RoadLine", Size = V(0.6, 0.22, 10), Position = V(0, 0.06, z), Color = rgb(255, 235, 120) })
	end
	local rng = Random.new(7)
	for _, side in { -1, 1 } do
		P({ Name = "Sidewalk", Size = V(8, 0.6, 1600), Position = V(side * 16, 0.3, 300), Color = rgb(225, 225, 230) })
		P({ Name = "Curb", Size = V(0.8, 0.7, 1600), Position = V(side * 12.2, 0.35, 300), Color = rgb(250, 250, 250) })
		local i = 0
		for z = -150, 700, 34 do
			i += 1
			local w = rng:NextInteger(22, 28)
			local h = rng:NextInteger(14, 20)
			house(P, V(side * 46, 0, z), if side > 0 then -math.pi / 2 else math.pi / 2, PASTEL[(i + (side > 0 and 3 or 0)) % #PASTEL + 1], ROOFS[(i * 2 + side) % #ROOFS + 1], w, h)
			-- Picket fence, tree and lamp
			for k = -12, 12, 3 do
				P({ Name = "Fence", Size = V(0.4, 2.6, 0.4), Position = V(side * 23, 1.3, z + k), Color = rgb(255, 255, 255) })
			end
			P({ Name = "FenceRail", Size = V(0.3, 0.4, 25), Position = V(side * 23, 1.9, z), Color = rgb(255, 255, 255) })
			if i % 2 == 0 then
				tree(P, V(side * 28, 0, z + 15), 0.9 + rng:NextNumber() * 0.3)
			end
			if i % 3 == 0 then
				lamp(P, V(side * 19, 0, z), false)
			end
		end
	end
	-- A parked car and a hydrant for life
	P({ Name = "Car", Size = V(6, 3, 11), Position = V(-9, 2, 60), Color = rgb(255, 90, 90) })
	P({ Name = "CarTop", Size = V(5.4, 2.2, 6), Position = V(-9, 4.6, 59), Color = rgb(255, 120, 120) })
	P({ Name = "Hydrant", Size = V(1.2, 2.4, 1.2), Position = V(13.5, 1.5, -20), Color = rgb(255, 60, 60) })
	f.Parent = root
	return { folder = f, origin = origin, lighting = "day" }
end

function Sets.night()
	local origin = V(3000, 0, 0)
	local f = Instance.new("Folder")
	f.Name = "night"
	local P = maker(f, origin)
	P({ Name = "Ground", Size = V(400, 2, 400), Position = V(0, -1, 0), Color = rgb(55, 58, 66), Material = Enum.Material.Asphalt })
	P({ Name = "Pavement", Size = V(60, 0.3, 30), Position = V(0, 0.15, 0), Color = rgb(85, 88, 96), Material = Enum.Material.Concrete })
	-- The wall he kicks against
	P({ Name = "Wall", Size = V(70, 16, 2), Position = V(0, 8, 14), Color = rgb(150, 75, 60), Material = Enum.Material.Brick })
	P({ Name = "WallTop", Size = V(70, 0.8, 2.6), Position = V(0, 16.2, 14), Color = rgb(120, 115, 110), Material = Enum.Material.Concrete })
	-- A chalk goal on the wall
	for _, x in { -5, 5 } do
		P({ Name = "Chalk", Size = V(0.3, 6, 0.1), Position = V(x, 3, 12.95), Color = rgb(235, 235, 235) })
	end
	P({ Name = "Chalk", Size = V(10.3, 0.3, 0.1), Position = V(0, 6, 12.95), Color = rgb(235, 235, 235) })
	-- The one streetlight
	local bulb = lamp(P, V(-7, 0, 3), true)
	local spot = Instance.new("SpotLight")
	spot.Face = Enum.NormalId.Bottom
	spot.Angle = 95
	spot.Range = 50
	spot.Brightness = 5
	spot.Color = rgb(255, 205, 140)
	spot.Shadows = true
	spot.Parent = bulb
	local glow = Instance.new("PointLight")
	glow.Range = 18
	glow.Brightness = 1.2
	glow.Color = rgb(255, 205, 140)
	glow.Parent = bulb
	-- Moths in the light
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	pe.Rate = 6
	pe.Lifetime = NumberRange.new(2, 3)
	pe.Speed = NumberRange.new(0.5, 1.5)
	pe.SpreadAngle = Vector2.new(180, 180)
	pe.Size = NumberSequence.new(0.15)
	pe.Color = ColorSequence.new(rgb(255, 230, 180))
	pe.LightEmission = 1
	pe.Parent = bulb
	-- Dark houses behind, a few lit windows
	local rng = Random.new(3)
	for x = -120, 120, 30 do
		local h = rng:NextInteger(18, 30)
		P({ Name = "House", Size = V(26, h, 16), Position = V(x, h / 2, 30), Color = rgb(40, 42, 55) })
		if rng:NextNumber() < 0.5 then
			P({ Name = "LitWindow", Size = V(4, 3, 0.3), Position = V(x + rng:NextInteger(-7, 7), h - 6, 21.9), Color = rgb(255, 200, 110), Material = Enum.Material.Neon })
		end
	end
	P({ Name = "Bin", Size = V(2.4, 3.6, 2.4), Position = V(12, 1.8, 10), Color = rgb(40, 90, 60) })
	f.Parent = root
	return { folder = f, origin = origin, lighting = "night" }
end

-- Fans jump while set.bounce > 0 (a shot turns it on with the "crowd" action)
local function bouncing(set)
	local parts, cfs = {}, {}
	return function(t)
		if set.bounce <= 0 then
			return
		end
		table.clear(parts)
		table.clear(cfs)
		for _, fan in set.fans do
			local y = math.max(0, math.sin(t * fan[4] + fan[3])) * set.bounce
			table.insert(parts, fan[1])
			table.insert(cfs, fan[2] + Vector3.new(0, y, 0))
		end
		workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

-- Packed blocky fans on the lower tier of a stand (same steps as Stadium's stand())
local function packCrowd(P, frame: CFrame, length: number, k: number, rng, fans)
	for step = 0, 5 do
		local x = step * 7
		local h = (10 + step * 5) * k
		for along = -length / 2 + 2, length / 2 - 2, 2.6 do
			if rng:NextNumber() < 0.92 then
				local cf = frame * CFrame.new(x + 3.5 + rng:NextNumber(-1.2, 1.2), h + 1.6, along + rng:NextNumber(-0.4, 0.4))
				local shirt = Color3.fromHSV(rng:NextNumber(), 0.55 + rng:NextNumber() * 0.35, 0.95)
				local body = P({ Name = "Fan", Size = V(1.8, 2.4, 1.6), CFrame = cf, Color = shirt, CastShadow = false })
				local head = P({
					Name = "FanHead",
					Size = V(1.2, 1.2, 1.2),
					CFrame = cf * CFrame.new(0, 1.8, 0),
					Color = Color3.fromHSV(0.07, 0.3 + rng:NextNumber() * 0.4, 0.45 + rng:NextNumber() * 0.5),
					CastShadow = false,
				})
				table.insert(fans, { body, cf, rng:NextNumber() * 6.28, rng:NextNumber(5, 9) })
				table.insert(fans, { head, cf * CFrame.new(0, 1.8, 0), fans[#fans][3], fans[#fans][4] })
			end
		end
	end
	-- Upper tiers: one coloured block per fan
	for step = 0, 7 do
		local x = 48 + step * 7
		local h = (48 + step * 7) * k
		for along = -length / 2 + 2, length / 2 - 2, 2.4 do
			if rng:NextNumber() < 0.85 then
				P({
					Name = "UpperFan",
					Size = V(1.6, 2.2, 1.6),
					CFrame = frame * CFrame.new(x + 3.5 + rng:NextNumber(-1, 1), h + 1.1, along),
					Color = Color3.fromHSV(rng:NextNumber(), 0.6, 0.95),
					CastShadow = false,
				})
			end
		end
	end
end

function Sets.stadium()
	local L = Config.PitchLength
	local origin = V(0, 0, L - 12)
	local f = Instance.new("Folder")
	f.Name = "stadium"
	Stadium.Segment(L - 520, Stadium.END_Z + 1, f, { base = { CanCollide = false, CanQuery = false } })
	-- No words anywhere: blank the scoreboard, ad boards, gate and zone signs
	for _, d in f:GetDescendants() do
		if d:IsA("LayerCollector") then
			d:Destroy()
		end
	end
	local P = maker(f, V(0, 0, 0))
	-- Grass to the horizon so a low camera never sees the void
	P({ Name = "FarGrass", Size = V(300, 2, 2000), Position = V(0, -2.2, L - 1500), Color = rgb(62, 150, 58), Material = Enum.Material.Grass })
	P({ Name = "Spot", Shape = Enum.PartType.Cylinder, Size = V(0.1, 1.2, 1.2), CFrame = CFrame.new(origin + V(0, 0.05, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color = rgb(255, 255, 255) })

	local rng = Random.new(11)
	local fans = {}
	local k = Stadium.Themes[#Stadium.Themes].style.scale or 1
	local half = Config.PitchWidth / 2
	-- Both side stands near the box, and the end stand behind the goal
	for _, side in { -1, 1 } do
		local z = L - 90
		local frame = CFrame.new(side * (half + 2.5), 0, z)
		if side < 0 then
			frame = frame * CFrame.Angles(0, math.pi, 0)
		end
		packCrowd(P, frame, 200, k, rng, fans)
	end
	packCrowd(P, CFrame.new(0, 0, Stadium.END_Z + 1) * CFrame.Angles(0, -math.pi / 2, 0), 2 * half, k, rng, fans)

	-- Phone flashes twinkling in the stands
	for _, side in { -1, 1 } do
		local holder = P({
			Name = "Flashes",
			Size = V(60, 60, 200),
			Position = V(side * (half + 40), 50, L - 90),
			Transparency = 1,
		})
		local pe = Instance.new("ParticleEmitter")
		pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		pe.Rate = 60
		pe.Lifetime = NumberRange.new(0.08, 0.15)
		pe.Speed = NumberRange.new(0)
		pe.Size = NumberSequence.new(1.6)
		pe.LightEmission = 1
		pe.Parent = holder
	end

	f.Parent = root
	local set = { folder = f, origin = origin, lighting = "day", fans = fans, bounce = 0 }
	set.tick = bouncing(set)
	-- Clouds the ball punches through on its way to space (above the spot)
	for i = 1, 26 do
		local y = 140 + i * 14
		local pos = origin + V(rng:NextNumber(-70, 70), y, 30 + y * 0.35 + rng:NextNumber(-40, 40))
		for j = 1, 3 do
			P({
				Name = "Cloud",
				Shape = Enum.PartType.Ball,
				Size = V(1, 1, 1) * rng:NextNumber(16, 30),
				Position = pos + V(j * 9 - 18, rng:NextNumber(-3, 3), rng:NextNumber(-5, 5)),
				Color = rgb(255, 255, 255),
				Transparency = 0.15,
				CastShadow = false,
			})
		end
	end
	return set
end

function Sets.space()
	local origin = V(-40000, 2000, 0)
	local f = Instance.new("Folder")
	f.Name = "space"
	local P = maker(f, origin)
	-- Earth: blue ball, green blobs, thin glowing atmosphere
	local earthC = V(0, -1100, -900)
	local R = 900
	P({ Name = "Earth", Shape = Enum.PartType.Ball, Size = V(2, 2, 2) * R, Position = earthC, Color = rgb(40, 110, 230) })
	P({ Name = "EarthGlow", Shape = Enum.PartType.Ball, Size = V(2, 2, 2) * (R + 25), Position = earthC, Color = rgb(120, 200, 255), Material = Enum.Material.Neon, Transparency = 0.82, CastShadow = false })
	local rng = Random.new(5)
	for _ = 1, 14 do
		local dir = V(rng:NextNumber(-0.8, 0.8), rng:NextNumber(0.4, 1), rng:NextNumber(-0.3, 1)).Unit
		local s = rng:NextNumber(260, 520)
		P({ Name = "Land", Shape = Enum.PartType.Ball, Size = V(s, s * 0.5, s), Position = earthC + dir * (R - s * 0.12), Color = rgb(80, 190, 90) })
	end
	for _ = 1, 10 do
		local dir = V(rng:NextNumber(-0.9, 0.9), rng:NextNumber(0.5, 1), rng:NextNumber(-0.3, 1)).Unit
		local s = rng:NextNumber(120, 260)
		P({ Name = "CloudBand", Shape = Enum.PartType.Ball, Size = V(s, s * 0.3, s * 0.7), Position = earthC + dir * (R + 8), Color = rgb(255, 255, 255), Transparency = 0.25 })
	end
	P({ Name = "Moon", Shape = Enum.PartType.Ball, Size = V(130, 130, 130), Position = V(420, 260, -1300), Color = rgb(200, 200, 205), Material = Enum.Material.Slate })
	-- A sun glow off to one side
	local sun = P({ Name = "Sun", Shape = Enum.PartType.Ball, Size = V(80, 80, 80), Position = V(-900, 400, -1800), Color = rgb(255, 230, 150), Material = Enum.Material.Neon })
	local light = Instance.new("PointLight")
	light.Range = 60
	light.Brightness = 2
	light.Parent = sun
	-- Close-up stars, so there is something to see moving past
	for _ = 1, 260 do
		local p = V(rng:NextNumber(-900, 900), rng:NextNumber(-200, 900), rng:NextNumber(-1800, -200))
		P({ Name = "Star", Shape = Enum.PartType.Ball, Size = V(1, 1, 1) * rng:NextNumber(1.2, 3.5), Position = p, Color = rgb(255, 255, 255), Material = Enum.Material.Neon, CastShadow = false })
	end
	f.Parent = root
	return { folder = f, origin = origin, lighting = "space" }
end

-- A puffy cloud: a few white balls in a row
local function cloud(P, rng, pos: Vector3, s: number, clear: number?)
	for j = -1, 1 do
		P({
			Name = "Cloud",
			Shape = Enum.PartType.Ball,
			Size = V(1, 1, 1) * s * (if j == 0 then 1.25 else rng:NextNumber(0.7, 1)),
			Position = pos + V(j * s * 0.62, rng:NextNumber(-0.12, 0.12) * s, rng:NextNumber(-0.2, 0.2) * s),
			Color = rgb(255, 255, 255),
			Transparency = clear or 0,
			CastShadow = false,
		})
	end
end

-- A flat disc whose top is at pos
local function disc(P, name: string, pos: Vector3, wide: number, thick: number, color: Color3, material)
	return P({
		Name = name,
		Shape = Enum.PartType.Cylinder,
		Size = V(thick, wide, wide),
		CFrame = CFrame.new(pos - V(0, thick / 2, 0)) * CFrame.Angles(0, 0, math.pi / 2),
		Color = color,
		Material = material or Enum.Material.SmoothPlastic,
	})
end

function Sets.sky()
	local origin = V(0, 3000, -30000)
	local f = Instance.new("Folder")
	f.Name = "sky"
	local P = maker(f, origin)
	local rng = Random.new(21)
	local GOLDEN = rgb(255, 200, 70)
	local MARBLE = rgb(222, 212, 196)
	-- The island: grass, a golden rim, rock getting narrower underneath
	disc(P, "Grass", V(0, 0, 0), 150, 3, rgb(105, 200, 90), Enum.Material.Grass)
	disc(P, "Rim", V(0, -0.25, 0), 178, 4, MARBLE)
	disc(P, "Rim", V(0, -0.6, 0), 184, 3.2, GOLDEN, Enum.Material.Metal)
	for i, w in { 160, 124, 84, 40 } do
		disc(P, "Rock", V(0, -4 - (i - 1) * 12, 0), w, 13, rgb(150 - i * 8, 125 - i * 8, 135 - i * 6), Enum.Material.Slate)
	end
	-- Pitch lines
	disc(P, "Line", V(0, 0.06, 0), 26, 0.1, rgb(255, 255, 255))
	disc(P, "Line", V(0, 0.1, 0), 25, 0.1, rgb(112, 208, 96), Enum.Material.Grass)
	P({ Name = "Line", Size = V(140, 0.1, 0.5), Position = V(0, 0.06, 0), Color = rgb(255, 255, 255) })
	-- The giants' goal
	for _, x in { -17, 17 } do
		P({ Name = "Post", Size = V(1.6, 17, 1.6), Position = V(x, 8.5, 52), Color = GOLDEN, Material = Enum.Material.Metal })
	end
	P({ Name = "Post", Size = V(35.6, 1.6, 1.6), Position = V(0, 17, 52), Color = GOLDEN, Material = Enum.Material.Metal })
	for x = -15, 15, 2.5 do
		P({ Name = "Net", Size = V(0.14, 17, 0.14), Position = V(x, 8.5, 57), Color = MARBLE, Transparency = 0.3, CastShadow = false })
	end
	for y = 2, 16, 2.4 do
		P({ Name = "Net", Size = V(34, 0.14, 0.14), Position = V(0, y, 57), Color = MARBLE, Transparency = 0.3, CastShadow = false })
	end
	-- Golden stands in a ring, open towards -Z, packed with glowing legends
	local fans = {}
	for step = 0, 4 do
		local r, y = 72 + step * 6, 4 + step * 5
		for deg = -112, 112, 8 do
			local cf = CFrame.Angles(0, math.rad(deg), 0) * CFrame.new(0, 0, r)
			P({ Name = "Stand", Size = V(r * 0.142, y, 6.2), CFrame = cf * CFrame.new(0, y / 2, 0), Color = if step % 2 == 0 then MARBLE else GOLDEN })
			for k = -1, 1 do
				if rng:NextNumber() < 0.9 then
					local at = cf * CFrame.new(k * 3 + rng:NextNumber(-0.5, 0.5), y + 1.5, 0)
					local color = Color3.fromHSV(rng:NextNumber(), 0.45, 1)
					local phase, speed = rng:NextNumber() * 6.28, rng:NextNumber(5, 9)
					for _, b in { { V(2, 3, 1.6), 0, color }, { V(1.3, 1.3, 1.3), 2.2, rgb(240, 205, 165) } } do
						local part = P({ Name = "Fan", Size = b[1], CFrame = at * CFrame.new(0, b[2], 0), Color = b[3], CastShadow = false })
						table.insert(fans, { part, part.CFrame, phase, speed })
					end
				end
			end
		end
	end
	-- Pillars with glowing tops, joined by a golden ring
	for deg = -120, 120, 20 do
		local cf = CFrame.Angles(0, math.rad(deg), 0) * CFrame.new(0, 0, 104)
		P({ Name = "Pillar", Size = V(5, 52, 5), CFrame = cf * CFrame.new(0, 18, 0), Color = MARBLE })
		P({ Name = "PillarTop", Size = V(7, 2, 7), CFrame = cf * CFrame.new(0, 45, 0), Color = GOLDEN, Material = Enum.Material.Metal })
		P({ Name = "PillarFire", Shape = Enum.PartType.Ball, Size = V(5, 5, 5), CFrame = cf * CFrame.new(0, 49, 0), Color = rgb(255, 225, 130), Material = Enum.Material.Neon })
		if deg < 120 then
			local mid = CFrame.Angles(0, math.rad(deg + 10), 0) * CFrame.new(0, 40, 102.5)
			P({ Name = "Ring", Size = V(37, 3, 2.4), CFrame = mid, Color = GOLDEN, Material = Enum.Material.Metal })
		end
	end
	-- Clouds: a puffy sea far below, and some hugging the island
	disc(P, "CloudSea", V(0, -70, 0), 2048, 10, rgb(246, 248, 255))
	for _ = 1, 90 do
		local a, r = rng:NextNumber() * 6.28, rng:NextNumber(120, 900)
		cloud(P, rng, V(math.cos(a) * r, -66 + rng:NextNumber(-8, 6), math.sin(a) * r), rng:NextNumber(50, 120))
	end
	for deg = 0, 345, 15 do
		local r = rng:NextNumber(98, 118)
		cloud(P, rng, CFrame.Angles(0, math.rad(deg), 0) * V(0, rng:NextNumber(-24, -12), r), rng:NextNumber(18, 32))
	end
	-- Smaller islands drifting around
	for i = 1, 7 do
		local a, r = i * 0.9 + 0.3, rng:NextNumber(230, 420)
		local at = V(math.cos(a) * r, rng:NextNumber(-20, 70), math.sin(a) * r)
		local w = rng:NextNumber(30, 60)
		disc(P, "Islet", at, w, 3, rgb(105, 200, 90), Enum.Material.Grass)
		disc(P, "Islet", at - V(0, 3, 0), w * 0.8, 9, rgb(140, 118, 128), Enum.Material.Slate)
		disc(P, "Islet", at - V(0, 12, 0), w * 0.45, 9, rgb(125, 105, 118), Enum.Material.Slate)
		P({ Name = "Islet", Size = V(4, 22, 4), Position = at + V(0, 11, 0), Color = GOLDEN, Material = Enum.Material.Metal })
	end
	-- The glowing staircase up to the champion's platform
	local SUMMIT = V(0, 84, 200)
	for i = 0, 34 do
		local k = i / 34
		local at = V(0, 30, 96):Lerp(SUMMIT + V(0, 0, -42), k)
		P({ Name = "Stair", Size = V(13, 0.9, 3.4), Position = at, Color = rgb(250, 215, 135), CastShadow = false })
		for _, x in { -7, 7 } do
			P({ Name = "Stair", Size = V(0.8, 3, 0.8), Position = at + V(x, 1, 0), Color = GOLDEN, Material = Enum.Material.Metal })
		end
	end
	-- The platform: marble, golden rings, a spot in the middle
	disc(P, "Summit", SUMMIT, 84, 3, MARBLE)
	disc(P, "Summit", SUMMIT + V(0, -0.4, 0), 90, 3.4, GOLDEN, Enum.Material.Metal)
	disc(P, "Summit", SUMMIT + V(0, 0.05, 0), 60, 0.1, rgb(240, 190, 70))
	disc(P, "Summit", SUMMIT + V(0, 0.09, 0), 58, 0.1, rgb(224, 216, 202))
	disc(P, "Summit", SUMMIT + V(0, 0.12, 0), 18, 0.1, rgb(240, 190, 70))
	disc(P, "Summit", SUMMIT + V(0, 0.15, 0), 16.8, 0.1, rgb(150, 205, 245))
	disc(P, "Summit", SUMMIT + V(0, -4, 0), 66, 12, rgb(145, 122, 132), Enum.Material.Slate)
	disc(P, "Summit", SUMMIT + V(0, -15, 0), 36, 12, rgb(130, 108, 120), Enum.Material.Slate)
	for deg = 0, 340, 20 do
		cloud(P, rng, SUMMIT + CFrame.Angles(0, math.rad(deg), 0) * V(0, rng:NextNumber(-9, -5), rng:NextNumber(46, 54)), rng:NextNumber(13, 20))
	end
	for _, x in { -26, 26 } do
		for _, z in { 4, 24 } do
			P({ Name = "Pillar", Size = V(3, 24, 3), Position = SUMMIT + V(x, 12, z), Color = MARBLE })
			P({ Name = "PillarTop", Size = V(4.4, 1.4, 4.4), Position = SUMMIT + V(x, 24.6, z), Color = GOLDEN, Material = Enum.Material.Metal })
			P({ Name = "PillarFire", Shape = Enum.PartType.Ball, Size = V(3.4, 3.4, 3.4), Position = SUMMIT + V(x, 27, z), Color = rgb(90, 190, 250) })
		end
	end
	-- The throne
	local T = SUMMIT + V(0, 0, 28)
	for i = 0, 2 do
		P({ Name = "Throne", Size = V(18 - i * 4, 1, 14 - i * 3), Position = T + V(0, 0.5 + i, 0.5 * i), Color = if i == 1 then GOLDEN else MARBLE })
	end
	P({ Name = "Throne", Size = V(6, 1.4, 4.4), Position = T + V(0, 3.4, 0.6), Color = GOLDEN, Material = Enum.Material.Metal })
	P({ Name = "Throne", Size = V(4.4, 0.3, 3.6), Position = T + V(0, 4.1, 0.4), Color = rgb(60, 130, 220), Material = Enum.Material.Fabric })
	P({ Name = "Throne", Size = V(6, 11, 1), Position = T + V(0, 8, 2.8), Color = GOLDEN, Material = Enum.Material.Metal })
	P({ Name = "Throne", Size = V(4.4, 8, 0.3), Position = T + V(0, 8, 2.2), Color = rgb(60, 130, 220), Material = Enum.Material.Fabric })
	for _, x in { -3, 3 } do
		P({ Name = "Throne", Size = V(0.9, 2.6, 4), Position = T + V(x, 5, 0.6), Color = GOLDEN, Material = Enum.Material.Metal })
		P({ Name = "Throne", Shape = Enum.PartType.Ball, Size = V(1.4, 1.4, 1.4), Position = T + V(x, 6.6, -1.2), Color = rgb(90, 190, 250) })
		P({ Name = "Throne", Shape = Enum.PartType.Ball, Size = V(1.6, 1.6, 1.6), Position = T + V(x, 14, 2.8), Color = rgb(90, 190, 250) })
	end
	for a = -60, 60, 20 do
		local long = if a == 0 then 8 elseif math.abs(a) == 40 then 6 else 4.5
		P({ Name = "Throne", Size = V(0.8, long, 0.6), CFrame = CFrame.new(T + V(0, 12.5, 2.8)) * CFrame.Angles(0, 0, math.rad(a)) * CFrame.new(0, long / 2 + 1, 0), Color = rgb(255, 205, 80) })
	end
	f.Parent = root
	local set = { folder = f, origin = origin, lighting = "skyday", fans = fans, bounce = 0 }
	set.tick = bouncing(set)
	return set
end

-- The same place as the sky stadium, measured from the platform above it
function Sets.summit()
	local below = Sets.get("sky")
	return { folder = below.folder, origin = below.origin + V(0, 84, 200), lighting = "skyday" }
end

-- The game's pitch at its very start: Sunday Park, with muddy patches. Origin: the kick line
-- (kicks go along +Z); behind it is the grass where the plots stand.
local PITCH = V(12000, 0, 0) -- the town already stands where the pitch starts, so both move sideways
local function pitchPiece(f: Folder, z0: number, z1: number)
	local piece = Instance.new("Folder")
	Stadium.Segment(z0, z1, piece, { base = { CanCollide = false, CanQuery = false } })
	for _, d in piece:GetDescendants() do
		if d:IsA("LayerCollector") then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.CFrame += PITCH
		end
	end
	piece.Parent = f
end

function Sets.park()
	local f = Instance.new("Folder")
	f.Name = "park"
	pitchPiece(f, -195, 400)
	local P = maker(f, PITCH)
	P({ Name = "FarGrass", Size = V(1400, 2, 1400), Position = V(0, -2.6, 100), Color = rgb(86, 148, 62), Material = Enum.Material.Grass })
	local rng = Random.new(4)
	for i = 1, 34 do
		local s = rng:NextNumber(3, 9)
		P({ Name = "Mud", Shape = Enum.PartType.Cylinder, Size = V(0.1, s, s * rng:NextNumber(0.6, 1)), CFrame = CFrame.new(rng:NextNumber(-22, 22), 0.07 + i * 0.002, rng:NextNumber(-14, 90)) * CFrame.Angles(0, 0, math.pi / 2), Color = if i % 3 == 0 then rgb(96, 68, 42) else rgb(118, 86, 54), Material = Enum.Material.Mud, CastShadow = false })
	end
	f.Parent = root
	return { folder = f, origin = PITCH, lighting = "day" }
end

-- Pieces of the game's pitch in five zones, for a kick that flies through all of them. Origin:
-- the kick line, so z is the real distance: 160 Sunday Park, 1600 Pro Leagues, 9000 Champions,
-- 112000 Dream Team, 162000 GOAT Zone (each piece runs 120 back and 300 ahead).
function Sets.flight()
	local f = Instance.new("Folder")
	f.Name = "flight"
	for _, z in { 1600, 9000, 112000, 162000 } do
		pitchPiece(f, z - 120, z + 300)
		task.wait()
	end
	Sets.get("park")
	f.Parent = root
	return { folder = f, origin = PITCH, lighting = "day" }
end

-- The game's training ground at night: a fenced bay with one goal. Origin: the penalty spot,
-- goal line 18 studs ahead (+Z), the "TRAINING GROUND" wall behind it.
function Sets.training()
	local origin = V(6000, 0, 0)
	local f = Instance.new("Folder")
	f.Name = "training"
	local P = maker(f, origin)
	P({ Name = "Ground", Size = V(64, 4, 150), Position = V(0, -2, -32), Color = rgb(62, 140, 55), Material = Enum.Material.Grass })
	for i = 0, 6, 2 do
		P({ Name = "Stripe", Size = V(64, 0.05, 11), Position = V(0, 0.03, 36 - i * 11), Color = rgb(76, 160, 66), Material = Enum.Material.Grass })
	end
	local function line(sx, sz, x, z)
		P({ Name = "Line", Size = V(sx, 0.06, sz), Position = V(x, 0.08, z), Color = rgb(255, 255, 255) })
	end
	line(60, 0.5, 0, 18)
	line(44, 0.5, 0, -8)
	line(0.5, 26, -22, 5)
	line(0.5, 26, 22, 5)
	P({ Name = "Spot", Shape = Enum.PartType.Cylinder, Size = V(0.1, 1.1, 1.1), CFrame = CFrame.new(0, 0.08, 0) * CFrame.Angles(0, 0, math.pi / 2), Color = rgb(255, 255, 255) })
	for _, x in { -32, 32 } do
		P({ Name = "Fence", Size = V(1, 18, 150), Position = V(x, 9, -32), Color = rgb(30, 42, 60) })
		for _, z in { 24, -24 } do
			P({ Name = "Pole", Size = V(0.9, 30, 0.9), Position = V(x * 0.96, 15, z), Color = rgb(120, 126, 140), Material = Enum.Material.Metal })
			-- (no real lamps: Studio turns them off and on when it is busy)
			P({ Name = "Floodlight", Size = V(6, 3.4, 0.8), CFrame = CFrame.lookAt(V(x * 0.96, 30, z), V(0, 0, z * 0.4)), Color = rgb(245, 250, 255), Material = Enum.Material.Neon })
		end
	end
	local wall = P({ Name = "GoalWall", Size = V(66, 30, 1), Position = V(0, 15, 30), Color = rgb(30, 42, 60) })
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 20
	gui.LightInfluence = 0.2
	gui.Parent = wall
	for i, word in { "TRAINING", "GROUND" } do
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.Size = UDim2.fromScale(1, 0.2)
		l.Position = UDim2.fromScale(0, 0.12 + i * 0.17)
		l.Text = word
		l.TextSize = 100
		l.FontFace = Font.new("rbxasset://fonts/families/FredokaOne.json")
		l.TextColor3 = rgb(255, 220, 80)
		l.Parent = gui
	end
	f.Parent = root
	return { folder = f, origin = origin, lighting = "floodlit" }
end

function Sets.beach()
	local origin = V(0, 0, -15000)
	local f = Instance.new("Folder")
	f.Name = "beach"
	local P = maker(f, origin)
	P({ Name = "Sand", Size = V(1200, 2, 400), Position = V(0, -1, -192), Color = rgb(250, 225, 165), Material = Enum.Material.Sand })
	P({ Name = "Wet", Size = V(1200, 2, 4), Position = V(0, -1.05, 9), Color = rgb(215, 185, 130), Material = Enum.Material.Sand })
	P({ Name = "Sea", Size = V(2048, 2, 2048), Position = V(0, -1.4, 1034), Color = rgb(45, 160, 225), Material = Enum.Material.Glass, Reflectance = 0.08 })
	P({ Name = "SeaBed", Size = V(2048, 2, 2048), Position = V(0, -3.6, 1034), Color = rgb(40, 140, 215) })
	P({ Name = "Road", Size = V(16, 0.2, 200), Position = V(0, 0.06, -118), Color = rgb(95, 100, 115) })
	for z = -200, -26, 16 do
		P({ Name = "RoadLine", Size = V(0.6, 0.22, 7), Position = V(0, 0.07, z), Color = rgb(255, 235, 120) })
	end
	-- Waves rolling in
	local rng = Random.new(4)
	local waves = {}
	for i = 1, 26 do
		local w = P({ Name = "Foam", Size = V(rng:NextNumber(16, 60), 0.3, 0.9), Position = V(rng:NextNumber(-70, 70), -0.35, 12 + i * 5), Color = rgb(255, 255, 255), Transparency = 0.2, CastShadow = false })
		table.insert(waves, { w, w.Position, rng:NextNumber(3, 6) })
	end
	-- Palms
	for _, at in { V(-9, 0, -2), V(10, 0, 0), V(-20, 0, -14), V(24, 0, -10), V(-34, 0, 0), V(40, 0, -3) } do
		local lean = if at.X < 0 then -0.14 else 0.14
		for k = 0, 5 do
			P({ Name = "Palm", Size = V(1.3 - k * 0.1, 3, 1.3 - k * 0.1), CFrame = CFrame.new(at) * CFrame.Angles(0, 0, -lean) * CFrame.new(k * k * lean * 0.35, 1.4 + k * 2.7, 0), Color = rgb(165, 115, 70), Material = Enum.Material.Wood })
		end
		local top = (CFrame.new(at) * CFrame.Angles(0, 0, -lean) * CFrame.new(25 * lean * 0.35, 16, 0)).Position
		for a = 0, 315, 45 do
			P({ Name = "PalmLeaf", Size = V(1.8, 0.25, 8), CFrame = CFrame.new(top) * CFrame.Angles(0, math.rad(a), 0) * CFrame.Angles(-0.45, 0, 0) * CFrame.new(0, 0, 3.6), Color = rgb(80, 190, 90) })
		end
	end
	f.Parent = root
	return {
		folder = f,
		origin = origin,
		lighting = "day",
		tick = function(t)
			for _, w in waves do
				w[1].Position = w[2] + V(0, math.sin(t * 1.5 + w[3]) * 0.1, -((t * w[3]) % 8))
			end
		end,
	}
end

function Sets.get(name: string)
	if not built[name] then
		local fn = Sets[name]
		assert(type(fn) == "function" and name ~= "get" and name ~= "light", "no set called " .. tostring(name))
		built[name] = fn()
	end
	return built[name]
end

return Sets
