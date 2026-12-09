-- Cosmetics catalog. Bought with Coins (price), Robux (product = key in
-- Config.Monetization.Products) or earned by reaching a trophy league (league = index).
-- The default item of each category is free and always owned.
local Config = require(script.Parent.Config)

local rgb = Color3.fromRGB

local Cosmetics = {}

Cosmetics.Categories = {
	{ id = "ball", name = "Balls", slot = "ball" },
	{ id = "trail", name = "Trails", slot = "trail" },
	{ id = "celebration", name = "Celebrations", slot = "celebration" },
	{ id = "tag", name = "Name Tags", slot = "tag" },
	{ id = "grass", name = "Pitch", slot = "grass" },
	{ id = "net", name = "Nets", slot = "net" },
	{ id = "dugout", name = "Dugouts", slot = "dugout" },
}

local RAINBOW = ColorSequence.new({
	ColorSequenceKeypoint.new(0, rgb(255, 80, 80)),
	ColorSequenceKeypoint.new(0.25, rgb(255, 220, 60)),
	ColorSequenceKeypoint.new(0.5, rgb(80, 255, 120)),
	ColorSequenceKeypoint.new(0.75, rgb(80, 160, 255)),
	ColorSequenceKeypoint.new(1, rgb(220, 80, 255)),
})
Cosmetics.Rainbow = RAINBOW

local function seq(a: Color3, b: Color3?)
	return ColorSequence.new(a, b or a)
end

Cosmetics.List = {
	-- Balls: color, panel color, material, optional glow and effects
	{
		id = "ball_classic",
		cat = "ball",
		name = "Classic",
		default = true,
		color = rgb(250, 250, 248),
		panel = rgb(22, 22, 26),
	},
	{
		id = "ball_retro",
		cat = "ball",
		name = "Retro Leather",
		price = 150,
		color = rgb(150, 95, 50),
		panel = rgb(230, 215, 190),
		material = Enum.Material.Leather,
		panelMaterial = Enum.Material.Leather,
	},
	{
		id = "ball_street",
		cat = "ball",
		name = "Street",
		price = 250,
		color = rgb(255, 120, 30),
		panel = rgb(30, 30, 30),
		material = Enum.Material.Rubber,
		panelMaterial = Enum.Material.Rubber,
	},
	{
		id = "ball_neon",
		cat = "ball",
		name = "Neon",
		price = 450,
		color = rgb(40, 255, 230),
		panel = rgb(10, 40, 60),
		material = Enum.Material.Neon,
	},
	{
		id = "ball_ice",
		cat = "ball",
		name = "Ice",
		price = 550,
		color = rgb(170, 225, 255),
		panel = rgb(240, 250, 255),
		material = Enum.Material.Ice,
	},
	{
		id = "ball_gold",
		cat = "ball",
		name = "Golden",
		price = 900,
		color = rgb(255, 200, 50),
		panel = rgb(255, 245, 200),
		material = Enum.Material.Metal,
		panelMaterial = Enum.Material.Metal,
	},
	{
		id = "ball_fire",
		cat = "ball",
		name = "Fireball",
		price = 1500,
		color = rgb(255, 110, 20),
		panel = rgb(255, 220, 60),
		material = Enum.Material.Neon,
		fire = true,
	},
	{
		id = "ball_starball",
		cat = "ball",
		name = "Starball",
		league = 6,
		color = rgb(255, 255, 255),
		panel = rgb(20, 40, 140),
		sparkle = rgb(120, 160, 255),
	},
	{
		id = "ball_rainbow",
		cat = "ball",
		name = "Rainbow",
		product = "RainbowBall",
		color = rgb(255, 255, 255),
		panel = rgb(255, 80, 200),
		material = Enum.Material.Neon,
		rainbow = true,
	},
	{
		id = "ball_diamond",
		cat = "ball",
		name = "Diamond",
		product = "DiamondBall",
		color = rgb(190, 245, 255),
		panel = rgb(255, 255, 255),
		material = Enum.Material.Glass,
		sparkle = rgb(200, 255, 255),
	},

	-- Kick trails
	{ id = "trail_classic", cat = "trail", name = "Classic", default = true, colors = seq(rgb(255, 255, 255)) },
	{
		id = "trail_grass",
		cat = "trail",
		name = "Fresh Cut",
		price = 120,
		colors = seq(rgb(120, 255, 120), rgb(40, 160, 40)),
	},
	{
		id = "trail_bubblegum",
		cat = "trail",
		name = "Bubblegum",
		price = 250,
		colors = seq(rgb(255, 140, 220), rgb(200, 120, 255)),
		glow = 0.4,
	},
	{
		id = "trail_fire",
		cat = "trail",
		name = "Fire",
		price = 600,
		colors = seq(rgb(255, 230, 80), rgb(255, 60, 20)),
		glow = 1,
	},
	{
		id = "trail_ice",
		cat = "trail",
		name = "Frost",
		price = 600,
		colors = seq(rgb(220, 250, 255), rgb(60, 160, 255)),
		glow = 0.8,
	},
	{
		id = "trail_lightning",
		cat = "trail",
		name = "Lightning",
		price = 1100,
		colors = seq(rgb(255, 255, 255), rgb(160, 90, 255)),
		glow = 1,
		width = 1.6,
	},
	{
		id = "trail_ballondor",
		cat = "trail",
		name = "Ballon d'Or",
		league = 7,
		colors = seq(rgb(255, 240, 170), rgb(255, 180, 20)),
		glow = 1,
		width = 1.8,
	},
	{
		id = "trail_rainbow",
		cat = "trail",
		name = "Rainbow",
		product = "RainbowTrail",
		colors = RAINBOW,
		glow = 1,
		width = 1.8,
	},
	{
		id = "trail_galaxy",
		cat = "trail",
		name = "Galaxy",
		product = "GalaxyTrail",
		colors = ColorSequence.new({
			ColorSequenceKeypoint.new(0, rgb(255, 255, 255)),
			ColorSequenceKeypoint.new(0.3, rgb(140, 80, 255)),
			ColorSequenceKeypoint.new(1, rgb(20, 10, 80)),
		}),
		glow = 1,
		width = 2,
		sparkle = rgb(200, 180, 255),
	},

	-- Celebration effects: play around your new player when they are revealed
	{ id = "celeb_none", cat = "celebration", name = "None", default = true, color = rgb(200, 200, 200) },
	{ id = "celeb_confetti", cat = "celebration", name = "Confetti", price = 300, color = rgb(255, 120, 200) },
	{ id = "celeb_hearts", cat = "celebration", name = "Hearts", price = 400, color = rgb(255, 80, 120) },
	{ id = "celeb_fireworks", cat = "celebration", name = "Fireworks", price = 750, color = rgb(255, 200, 60) },
	{ id = "celeb_lightning", cat = "celebration", name = "Thunderstrike", price = 1000, color = rgb(160, 120, 255) },
	{ id = "celeb_goldrain", cat = "celebration", name = "Gold Rain", product = "GoldRain", color = rgb(255, 210, 50) },

	-- Name tag colours (over your head, seen by everyone)
	{ id = "tag_white", cat = "tag", name = "White", default = true, color = rgb(255, 255, 255) },
	{ id = "tag_sky", cat = "tag", name = "Sky", price = 100, color = rgb(120, 200, 255) },
	{ id = "tag_lime", cat = "tag", name = "Lime", price = 100, color = rgb(150, 255, 90) },
	{ id = "tag_pink", cat = "tag", name = "Pink", price = 150, color = rgb(255, 130, 210) },
	{ id = "tag_orange", cat = "tag", name = "Orange", price = 150, color = rgb(255, 160, 50) },
	{ id = "tag_red", cat = "tag", name = "Red", price = 200, color = rgb(255, 70, 70) },
	{ id = "tag_gold", cat = "tag", name = "Gold", price = 800, color = rgb(255, 210, 60) },
	{
		id = "tag_goat",
		cat = "tag",
		name = "GOAT",
		league = 8,
		color = rgb(0, 255, 230),
		gradient = seq(rgb(0, 255, 230), rgb(255, 255, 255)),
	},
	{
		id = "tag_rainbow",
		cat = "tag",
		name = "Rainbow",
		product = "RainbowTag",
		color = rgb(255, 255, 255),
		gradient = RAINBOW,
	},

	-- Plot theme: mini pitch grass (pattern + colours)
	{
		id = "grass_classic",
		cat = "grass",
		name = "Classic Stripes",
		default = true,
		pattern = "stripes",
		base = rgb(70, 165, 60),
		accent = rgb(84, 182, 72),
	},
	{
		id = "grass_plain",
		cat = "grass",
		name = "Carpet",
		price = 150,
		pattern = "plain",
		base = rgb(80, 185, 70),
		accent = rgb(80, 185, 70),
	},
	{
		id = "grass_checks",
		cat = "grass",
		name = "Checkerboard",
		price = 350,
		pattern = "checks",
		base = rgb(65, 160, 58),
		accent = rgb(92, 192, 78),
	},
	{
		id = "grass_autumn",
		cat = "grass",
		name = "Autumn",
		price = 450,
		pattern = "stripes",
		base = rgb(150, 140, 60),
		accent = rgb(185, 120, 50),
	},
	{
		id = "grass_snow",
		cat = "grass",
		name = "Snow Day",
		price = 550,
		pattern = "checks",
		base = rgb(235, 240, 250),
		accent = rgb(210, 225, 245),
		material = Enum.Material.Snow,
	},
	{
		id = "grass_midnight",
		cat = "grass",
		name = "Midnight",
		price = 800,
		pattern = "stripes",
		base = rgb(25, 35, 70),
		accent = rgb(40, 60, 120),
		material = Enum.Material.SmoothPlastic,
	},
	{
		id = "grass_lava",
		cat = "grass",
		name = "Lava",
		product = "LavaPitch",
		pattern = "stripes",
		base = rgb(45, 30, 30),
		accent = rgb(255, 100, 20),
		material = Enum.Material.Basalt,
		accentMaterial = Enum.Material.Neon,
	},

	-- Plot theme: goal nets
	{ id = "net_white", cat = "net", name = "White", default = true, color = rgb(255, 255, 255) },
	{ id = "net_red", cat = "net", name = "Red", price = 100, color = rgb(230, 50, 50) },
	{ id = "net_blue", cat = "net", name = "Blue", price = 100, color = rgb(50, 110, 240) },
	{ id = "net_black", cat = "net", name = "Black", price = 150, color = rgb(20, 20, 25) },
	{ id = "net_gold", cat = "net", name = "Gold", price = 450, color = rgb(255, 200, 50) },
	{
		id = "net_neon",
		cat = "net",
		name = "Neon",
		price = 650,
		color = rgb(40, 255, 230),
		material = Enum.Material.Neon,
	},

	-- Plot theme: dugout (back wall and bench). "team" uses the plot colour.
	{
		id = "dugout_team",
		cat = "dugout",
		name = "Team Colours",
		default = true,
		color = rgb(120, 120, 140),
		team = true,
	},
	{ id = "dugout_white", cat = "dugout", name = "Clean White", price = 150, color = rgb(235, 235, 240) },
	{ id = "dugout_black", cat = "dugout", name = "Blackout", price = 150, color = rgb(30, 30, 35) },
	{
		id = "dugout_wood",
		cat = "dugout",
		name = "Old Wood",
		price = 300,
		color = rgb(140, 95, 55),
		material = Enum.Material.WoodPlanks,
	},
	{
		id = "dugout_carbon",
		cat = "dugout",
		name = "Carbon",
		price = 500,
		color = rgb(45, 45, 55),
		material = Enum.Material.DiamondPlate,
	},
	{
		id = "dugout_gold",
		cat = "dugout",
		name = "Gold Plated",
		price = 1000,
		color = rgb(255, 200, 60),
		material = Enum.Material.Foil,
	},
}

Cosmetics.ById = {}
Cosmetics.Defaults = {} -- [slot] = id
Cosmetics.ByCategory = {}
for _, c in Cosmetics.Categories do
	Cosmetics.ByCategory[c.id] = {}
end
for i, item in Cosmetics.List do
	item.order = i
	Cosmetics.ById[item.id] = item
	table.insert(Cosmetics.ByCategory[item.cat], item)
	if item.default then
		Cosmetics.Defaults[item.cat] = item.id
	end
	if item.product then
		local p = Config.Monetization.Products[item.product]
		assert(p and p.cosmetic == item.id, "Cosmetic product mismatch for " .. item.id)
	end
end

-- Paint a ball part (and any welded panel parts inside it) with a ball skin.
-- Used by the server for squad balls and by clients for kicked and mini pitch balls.
function Cosmetics.StyleBall(ball: BasePart, id: string?)
	local item = Cosmetics.ById[id or ""]
	if not item or item.cat ~= "ball" then
		item = Cosmetics.ById[Cosmetics.Defaults.ball]
	end
	ball.Color = item.color
	ball.Material = item.material or Enum.Material.SmoothPlastic
	-- Clients draw the pentagons on squad and runner balls (shared/BallLook) and paint them
	-- from this
	ball:SetAttribute("Skin", item.id)
	for _, c in ball:GetChildren() do
		if c:IsA("BasePart") then
			c.Color = item.panel
			c.Material = item.panelMaterial
				or (if item.material == Enum.Material.Neon then Enum.Material.Neon else Enum.Material.SmoothPlastic)
		elseif c.Name == "SkinFx" then
			c:Destroy()
		end
	end
	if item.fire then
		local f = Instance.new("Fire")
		f.Name = "SkinFx"
		f.Size = 2.5
		f.Heat = 0
		f.Color = Color3.fromRGB(255, 120, 20)
		f.SecondaryColor = Color3.fromRGB(255, 230, 80)
		f.Parent = ball
	end
	if item.sparkle then
		local pe = Instance.new("ParticleEmitter")
		pe.Name = "SkinFx"
		pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		pe.Color = ColorSequence.new(item.sparkle)
		pe.LightEmission = 1
		pe.Rate = 8
		pe.Lifetime = NumberRange.new(0.4, 0.8)
		pe.Speed = NumberRange.new(0.5, 2)
		pe.SpreadAngle = Vector2.new(180, 180)
		pe.Size = NumberSequence.new(0.5, 0)
		pe.Parent = ball
	end
	ball:SetAttribute("Rainbow", item.rainbow == true)
end

-- How an item is unlocked, for the shop: "default", "coins", "robux" or "league".
function Cosmetics.Kind(item): string
	if item.default then
		return "default"
	elseif item.product then
		return "robux"
	elseif item.league then
		return "league"
	end
	return "coins"
end

return Cosmetics
