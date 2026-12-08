-- Every collectible footballer. Names are parodies of real players.
-- Fields: name, rarity, rating (1-10, raises income inside its rarity),
-- kit, skin (1 light .. 5 dark), hair style, hair color, shirt number, beard.

local Config = require(script.Parent.Config)

local rgb = Color3.fromRGB

local Kits = {
	miami = { rgb(245, 140, 185), rgb(25, 25, 25) },
	nassr = { rgb(255, 210, 0), rgb(20, 50, 140) },
	madrid = { rgb(245, 245, 245), rgb(235, 235, 235) },
	city = { rgb(110, 180, 235), rgb(245, 245, 245) },
	barca = { rgb(160, 20, 60), rgb(10, 50, 130) },
	bayern = { rgb(210, 20, 40), rgb(245, 245, 245) },
	liverpool = { rgb(200, 15, 40), rgb(200, 15, 40) },
	arsenal = { rgb(225, 20, 30), rgb(245, 245, 245) },
	chelsea = { rgb(20, 60, 170), rgb(20, 60, 170) },
	united = { rgb(215, 20, 25), rgb(245, 245, 245) },
	psg = { rgb(15, 30, 80), rgb(215, 30, 40) },
	inter = { rgb(20, 70, 180), rgb(20, 20, 20) },
	milan = { rgb(200, 20, 30), rgb(20, 20, 20) },
	atleti = { rgb(210, 30, 40), rgb(30, 50, 120) },
	juve = { rgb(30, 30, 30), rgb(245, 245, 245) },
	napoli = { rgb(40, 140, 230), rgb(245, 245, 245) },
	roma = { rgb(140, 20, 40), rgb(240, 160, 30) },
	galata = { rgb(240, 160, 20), rgb(170, 20, 30) },
	villa = { rgb(120, 25, 60), rgb(150, 200, 240) },
	newcastle = { rgb(245, 245, 245), rgb(20, 20, 20) },
	everton = { rgb(30, 60, 160), rgb(245, 245, 245) },
	ittihad = { rgb(250, 215, 30), rgb(20, 20, 20) },
	hilal = { rgb(20, 80, 190), rgb(245, 245, 245) },
	ahli = { rgb(20, 120, 60), rgb(245, 245, 245) },
	athletic = { rgb(220, 30, 40), rgb(20, 20, 20) },
	sociedad = { rgb(30, 80, 170), rgb(245, 245, 245) },
	brighton = { rgb(20, 90, 190), rgb(245, 245, 245) },
	lafc = { rgb(25, 25, 25), rgb(200, 160, 80) },
	boca = { rgb(20, 40, 120), rgb(250, 200, 20) },
	benfica = { rgb(220, 20, 40), rgb(245, 245, 245) },
	santos = { rgb(245, 245, 245), rgb(20, 20, 20) },
	orange = { rgb(245, 130, 30), rgb(30, 30, 30) },
	green = { rgb(30, 150, 70), rgb(245, 245, 245) },
	purple = { rgb(110, 50, 160), rgb(245, 245, 245) },
	maroon = { rgb(120, 20, 40), rgb(240, 200, 60) },
	teal = { rgb(20, 150, 150), rgb(20, 20, 20) },
	grey = { rgb(120, 120, 130), rgb(40, 40, 50) },
	yellow = { rgb(245, 220, 40), rgb(30, 90, 50) },
}

local Skins = {
	rgb(255, 214, 180),
	rgb(234, 184, 146),
	rgb(198, 145, 105),
	rgb(150, 100, 65),
	rgb(95, 60, 40),
}

local HairColors = {
	black = rgb(25, 20, 20),
	brown = rgb(90, 55, 30),
	blond = rgb(230, 195, 110),
	ginger = rgb(190, 95, 40),
	grey = rgb(170, 170, 170),
}

-- name, rarity, rating, kit, skin, hair, hairColor, number, beard
local raw = {
	-- GOAT
	{ "Pessi", "GOAT", 10, "miami", 2, "short", "brown", 10, true },
	{ "Pendaldo", "GOAT", 10, "nassr", 2, "short", "black", 7, false },

	-- Mythic
	{ "Mbappy", "Mythic", 10, "madrid", 5, "buzz", "black", 9 },
	{ "Haalamb", "Mythic", 10, "city", 1, "long", "blond", 9 },
	{ "Yamall", "Mythic", 9, "barca", 4, "curly", "black", 19 },
	{ "Vinicious Jr", "Mythic", 8, "madrid", 5, "short", "black", 7 },
	{ "Bellinghim", "Mythic", 8, "madrid", 4, "buzz", "black", 5 },
	{ "Kanee", "Mythic", 7, "bayern", 1, "short", "brown", 9 },
	{ "Salahh", "Mythic", 7, "liverpool", 3, "afro", "black", 11, true },

	-- Legendary
	{ "Neymer", "Legendary", 10, "santos", 2, "mohawk", "blond", 10, true },
	{ "De Brunie", "Legendary", 9, "napoli", 1, "short", "ginger", 11 },
	{ "Lewandowsky", "Legendary", 8, "barca", 1, "short", "brown", 9 },
	{ "Modrich", "Legendary", 8, "milan", 1, "long", "brown", 14 },
	{ "Rodrii", "Legendary", 9, "city", 2, "short", "brown", 16 },
	{ "Pedrii", "Legendary", 8, "barca", 2, "short", "black", 8 },
	{ "Moosiala", "Legendary", 8, "bayern", 4, "short", "black", 10 },
	{ "Sakka", "Legendary", 8, "arsenal", 5, "short", "black", 7 },
	{ "Fodden", "Legendary", 6, "city", 1, "buzz", "brown", 47 },
	{ "Van Dyke", "Legendary", 7, "liverpool", 4, "short", "black", 4, true },
	{ "Odegoat", "Legendary", 7, "arsenal", 1, "short", "brown", 8 },
	{ "Wurtz", "Legendary", 7, "liverpool", 1, "short", "brown", 7 },
	{ "Palmor", "Legendary", 8, "chelsea", 4, "curly", "black", 10 },
	{ "Valvurde", "Legendary", 7, "madrid", 2, "short", "brown", 8, true },
	{ "Lowtaro", "Legendary", 7, "inter", 2, "short", "black", 10, true },
	{ "Raphinho", "Legendary", 8, "barca", 4, "mohawk", "black", 11 },
	{ "Kvaradoodle", "Legendary", 7, "psg", 1, "curly", "brown", 7 },
	{ "Dembelly", "Legendary", 9, "psg", 5, "short", "black", 10 },

	-- Epic
	{ "Griezmon", "Epic", 9, "atleti", 1, "short", "blond", 7 },
	{ "Ryce", "Epic", 8, "arsenal", 1, "short", "brown", 41 },
	{ "Gyokerez", "Epic", 7, "arsenal", 1, "short", "brown", 14, true },
	{ "Isack", "Epic", 8, "liverpool", 5, "short", "black", 9 },
	{ "Osimhenn", "Epic", 8, "galata", 5, "mohawk", "blond", 45 },
	{ "Leeao", "Epic", 7, "milan", 4, "short", "black", 10 },
	{ "Hakimmy", "Epic", 8, "psg", 4, "short", "black", 2 },
	{ "Rudigurr", "Epic", 6, "madrid", 5, "bald", "black", 22, true },
	{ "Salibah", "Epic", 8, "arsenal", 5, "buzz", "black", 2 },
	{ "Gvardioli", "Epic", 7, "city", 1, "short", "brown", 24 },
	{ "Alissone", "Epic", 7, "liverpool", 2, "short", "brown", 1, true },
	{ "Courtwah", "Epic", 7, "madrid", 1, "short", "brown", 1 },
	{ "Kimmitch", "Epic", 7, "bayern", 1, "short", "blond", 6 },
	{ "Bruno Fernandiz", "Epic", 7, "united", 1, "short", "brown", 8 },
	{ "MacAlistair", "Epic", 6, "liverpool", 1, "long", "ginger", 10 },
	{ "Szobozlie", "Epic", 6, "liverpool", 1, "short", "blond", 8 },
	{ "Alexander-Arnie", "Epic", 6, "madrid", 1, "short", "black", 12 },
	{ "Marquinho", "Epic", 6, "psg", 2, "short", "black", 5 },
	{ "Donnarumba", "Epic", 6, "city", 1, "short", "black", 1, true },
	{ "Oleese", "Epic", 8, "bayern", 5, "short", "black", 17 },
	{ "Nico Willyams", "Epic", 7, "athletic", 5, "short", "black", 10 },
	{ "Joao Nevez", "Epic", 8, "psg", 2, "curly", "brown", 87 },
	{ "Doway", "Epic", 7, "psg", 5, "short", "black", 14 },
	{ "Benzemba", "Epic", 7, "ittihad", 4, "bald", "black", 9, true },
	{ "Song Heung-min", "Epic", 7, "lafc", 2, "short", "black", 7 },

	-- Rare
	{ "Rashfork", "Rare", 7, "villa", 5, "short", "black", 9 },
	{ "Martinellie", "Rare", 7, "arsenal", 2, "curly", "black", 11 },
	{ "Starling", "Rare", 5, "chelsea", 5, "short", "black", 7 },
	{ "Grealush", "Rare", 6, "everton", 1, "long", "brown", 18 },
	{ "Gakpoh", "Rare", 7, "liverpool", 5, "short", "black", 18 },
	{ "Noonez", "Rare", 6, "hilal", 2, "long", "black", 9 },
	{ "Luis Diaaz", "Rare", 7, "bayern", 3, "curly", "black", 14 },
	{ "Mooller", "Rare", 6, "grey", 1, "short", "brown", 13 },
	{ "Noyer", "Rare", 7, "bayern", 1, "short", "blond", 1 },
	{ "Ter Steggen", "Rare", 6, "barca", 1, "short", "blond", 1 },
	{ "Ooblak", "Rare", 7, "atleti", 1, "short", "brown", 13 },
	{ "Mainyan", "Rare", 7, "milan", 5, "short", "black", 16, true },
	{ "Edurson", "Rare", 6, "yellow", 2, "bald", "black", 31, true },
	{ "Pogbah", "Rare", 5, "bayern", 5, "short", "blond", 8 },
	{ "Kantay", "Rare", 6, "ittihad", 5, "buzz", "black", 7 },
	{ "Lukakoo", "Rare", 6, "napoli", 5, "bald", "black", 9 },
	{ "Swarez", "Rare", 6, "miami", 2, "short", "black", 9 },
	{ "Sergio Ramoss", "Rare", 6, "grey", 2, "short", "black", 93, true },
	{ "Dybalo", "Rare", 6, "roma", 2, "short", "black", 21, true },
	{ "Barellah", "Rare", 7, "inter", 1, "short", "black", 23 },
	{ "Calhanogloo", "Rare", 6, "inter", 1, "bald", "brown", 20, true },
	{ "Frenkie de Jongg", "Rare", 7, "barca", 1, "short", "brown", 21 },
	{ "Gavii", "Rare", 6, "barca", 2, "short", "black", 6 },
	{ "Ferran Torrez", "Rare", 5, "barca", 1, "short", "brown", 7 },
	{ "Maynoo", "Rare", 5, "united", 5, "short", "black", 37 },
	{ "Garnachoo", "Rare", 5, "chelsea", 2, "long", "black", 49 },
	{ "Mbeumoh", "Rare", 6, "united", 5, "short", "black", 19 },
	{ "Coonha", "Rare", 6, "united", 3, "short", "black", 10 },
	{ "Watkinz", "Rare", 6, "villa", 4, "short", "black", 11 },
	{ "Mitomah", "Rare", 6, "brighton", 2, "short", "black", 22 },
	{ "Kuboh", "Rare", 6, "sociedad", 2, "short", "black", 14 },
	{ "Pulisick", "Rare", 6, "milan", 1, "short", "brown", 11 },

	-- Uncommon
	{ "Antonee", "Uncommon", 6, "green", 4, "short", "black", 7 },
	{ "Firminoh", "Uncommon", 7, "ahli", 4, "short", "black", 10, true },
	{ "Mahrezz", "Uncommon", 7, "ahli", 3, "short", "black", 7 },
	{ "Manay", "Uncommon", 7, "nassr", 5, "buzz", "black", 10 },
	{ "Brozovich", "Uncommon", 6, "nassr", 1, "short", "brown", 77 },
	{ "Milinko-Savich", "Uncommon", 6, "hilal", 1, "long", "brown", 22 },
	{ "Jordi Albah", "Uncommon", 6, "miami", 1, "short", "brown", 18 },
	{ "Busquetz", "Uncommon", 6, "miami", 1, "short", "black", 5, true },
	{ "Jamie Vardee", "Uncommon", 6, "grey", 1, "short", "brown", 9 },
	{ "Ward-Prowze", "Uncommon", 5, "green", 1, "short", "brown", 7 },
	{ "Lingardd", "Uncommon", 5, "maroon", 5, "short", "black", 10 },
	{ "Zahah", "Uncommon", 5, "orange", 5, "short", "black", 11 },
	{ "Maguirre", "Uncommon", 5, "united", 1, "short", "brown", 5, true },
	{ "Pickfordd", "Uncommon", 6, "everton", 1, "short", "brown", 1 },
	{ "Ramsdayle", "Uncommon", 5, "newcastle", 1, "short", "brown", 32 },
	{ "Ben Whyte", "Uncommon", 6, "arsenal", 1, "short", "brown", 4 },
	{ "Kyle Walkr", "Uncommon", 6, "maroon", 5, "buzz", "black", 2 },
	{ "Trippyer", "Uncommon", 5, "newcastle", 1, "short", "brown", 2 },
	{ "Mitrovich", "Uncommon", 6, "purple", 1, "short", "black", 9, true },
	{ "Wout Weghorse", "Uncommon", 4, "grey", 1, "short", "blond", 25 },
	{ "Henderzon", "Uncommon", 5, "orange", 1, "short", "brown", 6 },
	{ "Calvert-Lewis", "Uncommon", 5, "newcastle", 5, "short", "black", 9 },
	{ "Insigneh", "Uncommon", 5, "teal", 1, "short", "black", 24 },
	{ "Chicharitoh", "Uncommon", 5, "athletic", 3, "short", "black", 14 },
	{ "Girood", "Uncommon", 6, "grey", 1, "short", "brown", 9, true },
	{ "Cavanni", "Uncommon", 6, "boca", 2, "long", "black", 10, true },
	{ "Di Mariah", "Uncommon", 7, "benfica", 2, "short", "black", 11 },
	{ "Thiago Silvah", "Uncommon", 6, "green", 2, "buzz", "grey", 3, true },
	{ "Tammy Abrahim", "Uncommon", 5, "purple", 5, "short", "black", 9 },
	{ "Chris Woodd", "Uncommon", 5, "grey", 1, "short", "brown", 11, true },
	{ "Mckenny", "Uncommon", 5, "juve", 4, "short", "black", 16 },

	-- Common
	{ "Akinfenwah", "Common", 9, "yellow", 5, "bald", "black", 20, true },
	{ "Peter Crouchh", "Common", 8, "grey", 1, "buzz", "brown", 15 },
	{ "Andy Carrol", "Common", 7, "purple", 1, "long", "brown", 9, true },
	{ "Grant Holtt", "Common", 5, "yellow", 1, "short", "brown", 9 },
	{ "Billy Sharpp", "Common", 6, "maroon", 1, "short", "brown", 10 },
	{ "Kieffer Moorre", "Common", 6, "grey", 1, "short", "brown", 19, true },
	{ "Troy Deeneyy", "Common", 7, "yellow", 5, "bald", "black", 9 },
	{ "Glenn Murrey", "Common", 5, "brighton", 1, "short", "brown", 17 },
	{ "Dwight Gayl", "Common", 5, "orange", 5, "short", "black", 9 },
	{ "Che Adamz", "Common", 5, "everton", 5, "short", "black", 10 },
	{ "Ashley Barnz", "Common", 5, "maroon", 1, "short", "brown", 10 },
	{ "Jay Rodriguezz", "Common", 4, "maroon", 2, "short", "brown", 9 },
	{ "Scott Hoganne", "Common", 5, "teal", 1, "short", "brown", 9 },
	{ "Jordan Rhodez", "Common", 4, "orange", 1, "short", "brown", 17 },
	{ "Assombalongah", "Common", 5, "purple", 5, "short", "black", 10 },
	{ "Danny Ingz", "Common", 6, "green", 1, "short", "brown", 18 },
	{ "Callum Wilsen", "Common", 6, "newcastle", 5, "short", "black", 9 },
	{ "Joe Hartt", "Common", 5, "green", 1, "short", "brown", 1 },
	{ "Jamie Mackey", "Common", 4, "teal", 1, "short", "ginger", 10 },
	{ "Rickie Lambertt", "Common", 5, "grey", 1, "short", "brown", 7 },
	{ "Jordan Morriss", "Common", 5, "green", 4, "short", "black", 13 },
	{ "Gyasi Zardez", "Common", 5, "purple", 5, "short", "black", 9 },
	{ "Jozy Altidorp", "Common", 5, "maroon", 5, "short", "black", 17 },
	{ "Chichoh Arangoh", "Common", 6, "teal", 3, "short", "black", 9 },
	{ "Bouangah", "Common", 7, "lafc", 5, "short", "black", 99 },
	{ "Cuchoh", "Common", 7, "yellow", 3, "short", "black", 9 },
	{ "Murielle", "Common", 6, "purple", 3, "short", "black", 9 },
	{ "Bentekey", "Common", 6, "maroon", 5, "short", "black", 20 },
	{ "Josef Martinezz", "Common", 6, "teal", 3, "short", "black", 17 },
	{ "Carlos Velah", "Common", 6, "lafc", 3, "short", "black", 10 },
	{ "Diego Rossie", "Common", 6, "boca", 2, "long", "black", 10 },
	{ "Kei Kamarah", "Common", 4, "orange", 5, "short", "black", 23 },
	{ "Alan Pulidoh", "Common", 4, "green", 3, "short", "black", 9 },
	{ "Jamie Maclarren", "Common", 5, "teal", 1, "short", "brown", 9 },
	{ "Adam Taggartt", "Common", 4, "orange", 1, "short", "blond", 4 },
	{ "Danny Wardd", "Common", 4, "grey", 1, "short", "brown", 1 },
	{ "Sunday League Steve", "Common", 1, "grey", 1, "bald", "black", 99, true },
	{ "Dave From Accounts", "Common", 1, "orange", 2, "short", "grey", 0 },
	{ "Benchwarmer Ben", "Common", 2, "purple", 3, "curly", "brown", 33 },
	{ "Orange Slice Oscar", "Common", 2, "orange", 4, "afro", "black", 42 },
}

local Roster = {}
Roster.List = {}
Roster.ById = {}
Roster.ByRarity = {}
Roster.Kits = Kits

for i, r in Config.Rarities do
	Roster.ByRarity[i] = {}
end

for id, e in raw do
	local rarityIndex = Config.RarityIndex[e[2]]
	assert(rarityIndex, "bad rarity for " .. e[1])
	local kit = Kits[e[4]]
	assert(kit, "bad kit for " .. e[1])
	local rating = e[3]
	local income = Config.Rarities[rarityIndex].income * (1 + (rating - 1) * 0.06)
	income = math.floor(income * 10 + 0.5) / 10
	local entry = {
		id = id,
		name = e[1],
		rarity = rarityIndex,
		rating = rating,
		income = income,
		kitPrimary = kit[1],
		kitSecondary = kit[2],
		skin = Skins[e[5]],
		hair = e[6],
		hairColor = HairColors[e[7]],
		number = e[8],
		beard = e[9] == true,
	}
	table.insert(Roster.List, entry)
	Roster.ById[id] = entry
	table.insert(Roster.ByRarity[rarityIndex], entry)
end

function Roster.Income(id: number, golden: boolean?): number
	local e = Roster.ById[id]
	if not e then
		return 0
	end
	return e.income * (if golden then Config.GoldenMultiplier else 1)
end

return Roster
