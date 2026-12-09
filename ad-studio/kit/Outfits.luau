-- Every character the ad studio can put on screen.
--
-- Avatars: real Roblox R15 avatars, built on the server from a HumanoidDescription
-- (server/Actors.server.luau). Clothes are body-part colours, so no clothing assets are
-- needed: shirt (upper torso), sleeves (upper arms), pants (hips + upper legs),
-- shorts = true shows skin or socks below the knee. hair: catalog hair accessory ids.
-- face: catalog face id (0 = the classic smile). height/width/head: body scales.
--
-- Rigs: the game's own blocky footballers (src/shared/Rig.luau), recoloured. base is the
-- Roster name the rig is built from (it decides hair style, beard and skin).
local rgb = Color3.fromRGB

local Outfits = {}

local SKIN = {
	light = rgb(255, 214, 180),
	tan = rgb(234, 184, 146),
	mid = rgb(198, 145, 105),
	brown = rgb(150, 100, 65),
	dark = rgb(95, 60, 40),
}
Outfits.Skin = SKIN

-- Catalog ids (found with AvatarEditorService:SearchCatalog, checked in Studio)
local HAIR = {
	messyBrown = 5099762304, -- Messy Brown Hair
	blonde = 7067611419, -- Blonde Fluffy Messy Boy Hair
	black = 90727226300640, -- Black Hair
	pigtails = 126996842236966, -- Pigtails
	brownSwoop = 376548738, -- Brown Charmer Hair
}
local FACE = {
	smile = 0, -- classic smile, built in
	chill = 7074764,
	joyful = 209995366,
	silly = 7699174,
	winning = 616380929,
	sad = 391496223, -- Big Sad Eyes
}
-- Faces the footballer rigs can wear (rig field face = "sad"). The server looks up each
-- catalog face's image once and hands it to clients.
Outfits.RigFaces = {
	sad = 391496223, -- Big Sad Eyes
}
Outfits.Hair = HAIR
Outfits.Face = FACE

Outfits.Avatars = {
	-- The hero: messy brown hair, red tee with white sleeves, blue shorts
	me = {
		skin = SKIN.tan,
		shirt = rgb(215, 35, 40),
		sleeves = rgb(245, 245, 245),
		pants = rgb(35, 85, 200),
		shorts = true,
		socks = rgb(245, 245, 245),
		shoes = rgb(30, 30, 30),
		hair = { HAIR.messyBrown },
		face = FACE.smile,
		classic = true, -- classic smile decal instead of the dynamic head face
	},
	kid1 = {
		skin = SKIN.light,
		shirt = rgb(255, 214, 60),
		pants = rgb(60, 180, 90),
		shorts = true,
		socks = rgb(250, 250, 250),
		shoes = rgb(240, 240, 240),
		hair = { HAIR.blonde },
		face = FACE.chill,
		height = 0.82,
	},
	kid2 = {
		skin = SKIN.brown,
		shirt = rgb(60, 200, 210),
		pants = rgb(40, 40, 60),
		shorts = true,
		socks = rgb(40, 40, 60),
		shoes = rgb(230, 60, 60),
		hair = { HAIR.black },
		face = FACE.joyful,
		height = 0.8,
	},
	kid3 = {
		skin = SKIN.mid,
		shirt = rgb(255, 140, 60),
		sleeves = rgb(255, 140, 60),
		pants = rgb(110, 80, 200),
		shoes = rgb(30, 30, 30),
		hair = { HAIR.brownSwoop },
		face = FACE.silly,
		height = 0.84,
	},
	-- Little sister
	sis = {
		skin = SKIN.tan,
		shirt = rgb(255, 140, 200),
		pants = rgb(200, 120, 255),
		shorts = true,
		socks = rgb(255, 255, 255),
		shoes = rgb(255, 90, 160),
		hair = { HAIR.pigtails },
		face = FACE.winning,
		height = 0.68,
		head = 1.05,
	},
}

-- Rig fields: base (Roster name), shirt, shorts, sleeves, socks, boots, hair (colour),
-- skin, number (shirt number; false hides it), stripes (front stripes colour), trim
-- (collar colour), scale (1 = about as tall as an avatar).
Outfits.Rigs = {
	pessi = {
		base = "Pessi",
		shirt = rgb(120, 190, 240),
		stripes = rgb(250, 250, 250),
		shorts = rgb(25, 25, 35),
		socks = rgb(250, 250, 250),
		number = 10,
		scale = 1.12,
	},
	penaldo = {
		base = "Pendaldo",
		shirt = rgb(250, 250, 250),
		sleeves = rgb(250, 250, 250),
		trim = rgb(255, 200, 50),
		shorts = rgb(250, 250, 250),
		socks = rgb(250, 250, 250),
		boots = rgb(255, 200, 50),
		number = 7,
		scale = 1.14,
	},
	mbayype = {
		base = "Kanu-Kanu",
		shirt = rgb(30, 60, 160),
		shorts = rgb(250, 250, 250),
		socks = rgb(220, 40, 50),
		number = 10,
		scale = 1.1,
	},
	-- Grey nobody who turns up when your kick goes nowhere
	noob = {
		base = "Ali Diaa",
		shirt = rgb(150, 150, 150),
		sleeves = rgb(150, 150, 150),
		shorts = rgb(115, 115, 115),
		socks = rgb(140, 140, 140),
		boots = rgb(90, 90, 90),
		skin = rgb(175, 175, 175),
		hair = rgb(110, 110, 110),
		number = false,
		face = "sad",
		scale = 0.88,
	},
	-- Pros the town kids turn into
	proPurple = {
		base = "Haalamb",
		shirt = rgb(150, 70, 240),
		shorts = rgb(250, 250, 250),
		socks = rgb(150, 70, 240),
		boots = rgb(255, 200, 50),
		number = 9,
		scale = 1.08,
	},
	proGreen = {
		base = "Sakka",
		shirt = rgb(40, 200, 100),
		shorts = rgb(20, 60, 40),
		socks = rgb(250, 250, 250),
		number = 7,
		scale = 1.06,
	},
	proOrange = {
		base = "Rodrii",
		shirt = rgb(255, 130, 30),
		shorts = rgb(30, 30, 30),
		socks = rgb(255, 130, 30),
		number = 11,
		scale = 1.1,
	},
}

-- Paints an R15 model's body parts from an avatar outfit (server and client both call it).
function Outfits.Paint(model: Model, o)
	local skin = o.skin or SKIN.tan
	local shirt = o.shirt or rgb(200, 200, 200)
	local sleeves = o.sleeves or shirt
	local pants = o.pants or rgb(60, 60, 80)
	local lowerLeg = if o.shorts then (o.socks or skin) else pants
	local colors = {
		Head = skin,
		UpperTorso = shirt,
		LowerTorso = pants,
		LeftUpperArm = sleeves,
		RightUpperArm = sleeves,
		LeftLowerArm = if o.longSleeves then sleeves else skin,
		RightLowerArm = if o.longSleeves then sleeves else skin,
		LeftHand = skin,
		RightHand = skin,
		LeftUpperLeg = pants,
		RightUpperLeg = pants,
		LeftLowerLeg = lowerLeg,
		RightLowerLeg = lowerLeg,
		LeftFoot = o.shoes or rgb(30, 30, 30),
		RightFoot = o.shoes or rgb(30, 30, 30),
	}
	for _, d in model:GetDescendants() do
		if d:IsA("BodyColors") or d:IsA("Shirt") or d:IsA("Pants") or d:IsA("ShirtGraphic") then
			d:Destroy()
		end
	end
	for name, color in colors do
		local p = model:FindFirstChild(name)
		if p and p:IsA("BasePart") then
			p.Color = color
		end
	end
	-- The default blocky body's upper-arm and upper-leg meshes cover the whole limb, so the
	-- lower parts' colours never show. Thin covers welded to the lower parts show them:
	-- { from, to } are fractions of the part's height, from the top.
	local knee = if o.shorts then { { 0, 0.3, skin }, { 0.3, 1, lowerLeg } } else { { 0, 1, pants } }
	local covers = {
		LeftLowerArm = { { 0, 1, colors.LeftLowerArm } },
		RightLowerArm = { { 0, 1, colors.RightLowerArm } },
		LeftHand = { { 0, 1, skin } },
		RightHand = { { 0, 1, skin } },
		LeftLowerLeg = knee,
		RightLowerLeg = knee,
		LeftFoot = { { 0, 1, colors.LeftFoot } },
		RightFoot = { { 0, 1, colors.RightFoot } },
	}
	for name, bands in covers do
		local p = model:FindFirstChild(name)
		if not (p and p:IsA("BasePart")) then
			continue
		end
		for _, old in p:GetChildren() do
			if old.Name == "Cover" then
				old:Destroy()
			end
		end
		local h = p.Size.Y
		for _, band in bands do
			local c = Instance.new("Part")
			c.Name = "Cover"
			c.Size = Vector3.new(p.Size.X + 0.04, (band[2] - band[1]) * h + 0.01, p.Size.Z + 0.04)
			c.CFrame = p.CFrame * CFrame.new(0, h / 2 - (band[1] + band[2]) / 2 * h, 0)
			c.Color = band[3]
			c.Material = Enum.Material.SmoothPlastic
			c.TopSurface = Enum.SurfaceType.Smooth
			c.BottomSurface = Enum.SurfaceType.Smooth
			c.CanCollide = false
			c.CanTouch = false
			c.CanQuery = false
			c.Massless = true
			c.CastShadow = p.CastShadow
			local w = Instance.new("WeldConstraint")
			w.Part0 = p
			w.Part1 = c
			w.Parent = c
			c.Parent = p
		end
	end
end

return Outfits
