-- Every collectible footballer. Names are parodies of real players, current and historical.
-- Rarity comes from the overall (OVR) using Config.Rarities[].minOvr.
-- Legends with 90+ OVR are Icons. Only players flagged G are GOATs.

local Config = require(script.Parent.Config)
local Extra = require(script.Parent.RosterExtra)
local Deep = require(script.Parent.RosterDeep)
local More = require(script.Parent.RosterMore)

local rgb = Color3.fromRGB

local Leagues = {
	{ id = "PL", name = "Premier Leeg", icon = "🦁", color = rgb(70, 20, 90) },
	{ id = "LL", name = "La Ligga", icon = "🐂", color = rgb(230, 80, 40) },
	{ id = "SA", name = "Serie Ayy", icon = "🍕", color = rgb(20, 90, 200) },
	{ id = "BL", name = "Bundesligo", icon = "🦅", color = rgb(200, 20, 30) },
	{ id = "L1", name = "Ligue Un", icon = "🥐", color = rgb(20, 40, 110) },
	{ id = "SPL", name = "Sandi Pro League", icon = "🐪", color = rgb(20, 130, 70) },
	{ id = "MLS", name = "Major League Soccor", icon = "🌴", color = rgb(230, 100, 170) },
	{ id = "ROW", name = "Rest of World", icon = "🌍", color = rgb(20, 150, 150) },
	{ id = "EFL", name = "The Champ & Below", icon = "☔", color = rgb(110, 110, 120) },
	{ id = "SUN", name = "Sunday League", icon = "🍊", color = rgb(240, 140, 30) },
	{ id = "LEG", name = "Legends", icon = "🏆", color = rgb(200, 160, 40) },
}

local function kit(a, b)
	return { a, b }
end
local W = rgb(245, 245, 245)
local K = rgb(25, 25, 25)

local Kits = {
	-- England
	city = kit(rgb(110, 180, 235), W),
	arsenal = kit(rgb(225, 20, 30), W),
	liverpool = kit(rgb(200, 15, 40), rgb(200, 15, 40)),
	chelsea = kit(rgb(20, 60, 170), rgb(20, 60, 170)),
	united = kit(rgb(215, 20, 25), W),
	spurs = kit(W, rgb(20, 30, 70)),
	newcastle = kit(W, K),
	villa = kit(rgb(120, 25, 60), rgb(150, 200, 240)),
	westham = kit(rgb(120, 30, 50), rgb(130, 190, 230)),
	brighton = kit(rgb(20, 90, 190), W),
	forest = kit(rgb(200, 20, 40), W),
	palace = kit(rgb(20, 60, 160), rgb(200, 20, 40)),
	bournemouth = kit(rgb(200, 20, 30), K),
	fulham = kit(W, K),
	brentford = kit(rgb(220, 30, 40), W),
	wolves = kit(rgb(250, 160, 20), K),
	everton = kit(rgb(30, 60, 160), W),
	sunderland = kit(rgb(220, 30, 40), W),
	leeds = kit(W, rgb(20, 60, 160)),
	burnley = kit(rgb(110, 30, 50), rgb(140, 190, 230)),
	-- Spain
	madrid = kit(W, rgb(235, 235, 235)),
	barca = kit(rgb(160, 20, 60), rgb(10, 50, 130)),
	atleti = kit(rgb(210, 30, 40), rgb(30, 50, 120)),
	athletic = kit(rgb(220, 30, 40), K),
	sociedad = kit(rgb(30, 80, 170), W),
	betis = kit(rgb(20, 150, 70), W),
	villarreal = kit(rgb(250, 220, 30), rgb(20, 60, 140)),
	celta = kit(rgb(140, 190, 235), W),
	osasuna = kit(rgb(170, 20, 40), rgb(20, 30, 80)),
	sevilla = kit(W, rgb(200, 20, 30)),
	girona = kit(rgb(210, 30, 40), W),
	mallorca = kit(rgb(190, 20, 30), K),
	-- Italy
	inter = kit(rgb(20, 70, 180), K),
	milan = kit(rgb(200, 20, 30), K),
	juve = kit(K, W),
	napoli = kit(rgb(40, 140, 230), W),
	atalanta = kit(rgb(20, 60, 160), K),
	roma = kit(rgb(140, 20, 40), rgb(240, 160, 30)),
	lazio = kit(rgb(140, 200, 240), W),
	fiorentina = kit(rgb(110, 50, 160), W),
	como = kit(rgb(30, 80, 170), W),
	bologna = kit(rgb(160, 20, 40), rgb(20, 30, 90)),
	cremonese = kit(rgb(160, 30, 40), rgb(130, 130, 130)),
	torino = kit(rgb(120, 25, 40), W),
	-- Germany
	bayern = kit(rgb(210, 20, 40), W),
	leverkusen = kit(rgb(220, 20, 30), K),
	dortmund = kit(rgb(250, 220, 0), K),
	leipzig = kit(W, rgb(200, 20, 40)),
	frankfurt = kit(K, W),
	stuttgart = kit(W, rgb(220, 30, 40)),
	-- France
	psg = kit(rgb(15, 30, 80), rgb(215, 30, 40)),
	marseille = kit(W, rgb(40, 160, 220)),
	monaco = kit(rgb(220, 20, 40), W),
	lyon = kit(W, rgb(20, 60, 160)),
	lille = kit(rgb(200, 20, 40), rgb(20, 30, 80)),
	-- Saudi
	nassr = kit(rgb(255, 210, 0), rgb(20, 50, 140)),
	hilal = kit(rgb(20, 80, 190), W),
	ittihad = kit(rgb(250, 215, 30), K),
	ahli = kit(rgb(20, 120, 60), W),
	ettifaq = kit(rgb(20, 120, 60), rgb(200, 20, 30)),
	qadsiah = kit(rgb(240, 200, 30), rgb(200, 30, 30)),
	neom = kit(rgb(20, 40, 80), rgb(230, 190, 80)),
	-- USA
	miami = kit(rgb(245, 140, 185), K),
	lafc = kit(K, rgb(200, 160, 80)),
	galaxy = kit(W, rgb(20, 40, 100)),
	vancouver = kit(W, rgb(20, 50, 100)),
	sandiego = kit(rgb(30, 40, 60), rgb(220, 120, 160)),
	columbus = kit(rgb(250, 210, 30), K),
	charlotte = kit(rgb(30, 150, 220), K),
	-- Rest of world
	galata = kit(rgb(240, 160, 20), rgb(170, 20, 30)),
	fener = kit(rgb(250, 220, 30), rgb(20, 30, 100)),
	besiktas = kit(K, W),
	benfica = kit(rgb(220, 20, 40), W),
	porto = kit(rgb(20, 70, 170), W),
	sporting = kit(rgb(20, 140, 70), W),
	ajax = kit(W, rgb(210, 30, 40)),
	psv = kit(rgb(220, 30, 40), W),
	celtic = kit(rgb(20, 140, 70), W),
	rangers = kit(rgb(20, 60, 170), W),
	santos = kit(W, K),
	flamengo = kit(rgb(200, 20, 30), K),
	corinthians = kit(W, K),
	fluminense = kit(rgb(120, 20, 40), rgb(20, 120, 60)),
	cruzeiro = kit(rgb(20, 60, 170), W),
	boca = kit(rgb(20, 40, 120), rgb(250, 200, 20)),
	rosario = kit(rgb(20, 60, 160), rgb(250, 210, 30)),
	monterrey = kit(rgb(20, 40, 100), W),
	chivas = kit(rgb(220, 30, 40), W),
	seoul = kit(rgb(200, 20, 30), K),
	alrayyan = kit(rgb(220, 30, 40), K),
	-- National teams (legends)
	brazil = kit(rgb(250, 220, 30), rgb(20, 80, 190)),
	argentina = kit(rgb(140, 200, 240), K),
	france = kit(rgb(20, 40, 120), W),
	netherlands = kit(rgb(250, 120, 20), W),
	germany = kit(W, K),
	italy = kit(rgb(30, 90, 200), W),
	england = kit(W, rgb(20, 30, 80)),
	spain = kit(rgb(200, 20, 30), rgb(20, 30, 100)),
	portugal = kit(rgb(180, 20, 30), rgb(20, 120, 60)),
	hungary = kit(rgb(200, 20, 30), W),
	ussr = kit(rgb(200, 20, 30), W),
	sweden = kit(rgb(250, 210, 20), rgb(20, 70, 170)),
	ivorycoast = kit(rgb(250, 140, 20), W),
	cameroon = kit(rgb(20, 130, 60), rgb(200, 20, 30)),
	liberia = kit(rgb(200, 20, 30), W),
	nigeria = kit(rgb(20, 140, 70), W),
	ghana = kit(W, K),
	senegal = kit(W, rgb(20, 130, 60)),
	ukraine = kit(rgb(250, 210, 20), rgb(20, 70, 170)),
	czech = kit(rgb(200, 20, 30), W),
	romania = kit(rgb(250, 210, 20), rgb(20, 60, 160)),
	bulgaria = kit(W, rgb(20, 120, 60)),
	colombia = kit(rgb(250, 210, 20), rgb(20, 40, 120)),
	paraguay = kit(rgb(200, 20, 30), rgb(20, 40, 120)),
	japan = kit(rgb(20, 40, 140), W),
	korea = kit(rgb(200, 20, 30), K),
	australia = kit(rgb(250, 200, 20), rgb(20, 100, 60)),
	wales = kit(rgb(200, 20, 30), W),
	ireland = kit(rgb(20, 140, 70), W),
	nireland = kit(rgb(20, 120, 60), W),
	denmark = kit(rgb(200, 20, 30), W),
	croatia = kit(W, rgb(200, 20, 30)),
	-- Generic
	orange = kit(rgb(245, 130, 30), K),
	green = kit(rgb(30, 150, 70), W),
	purple = kit(rgb(110, 50, 160), W),
	maroon = kit(rgb(120, 20, 40), rgb(240, 200, 60)),
	teal = kit(rgb(20, 150, 150), K),
	grey = kit(rgb(120, 120, 130), rgb(40, 40, 50)),
	yellow = kit(rgb(245, 220, 40), rgb(30, 90, 50)),
}

for _, l in Extra.Leagues do
	table.insert(Leagues, l)
end
for _, l in More.Leagues do
	table.insert(Leagues, l)
end

-- Club info (badge name, abbreviation, style). Adds kits for clubs that define colors.
local Clubs = {}
for line in string.gmatch(Extra.CLUBS .. "\n" .. Deep.CLUBS .. "\n" .. More.CLUBS, "[^\n]+") do
	local f = string.split(line, ";")
	if #f < 5 then
		continue
	end
	local key = f[1]
	if f[6] and f[7] then
		Kits[key] = kit(Color3.fromHex(f[6]), Color3.fromHex(f[7]))
	end
	Clubs[key] = { key = key, name = f[2], abbr = f[3], style = f[4], stars = tonumber(f[5]) or 0 }
end
for key, k in Kits do
	local c = Clubs[key]
	if not c then
		c = { key = key, name = key, abbr = string.upper(string.sub(key, 1, 3)), style = "plain", stars = 0 }
		Clubs[key] = c
	end
	c.primary = k[1]
	c.secondary = k[2]
end

local Skins = {
	rgb(255, 214, 180),
	rgb(234, 184, 146),
	rgb(198, 145, 105),
	rgb(150, 100, 65),
	rgb(95, 60, 40),
}

local HairStyles = { s = "short", z = "buzz", x = "bald", l = "long", c = "curly", a = "afro", m = "mohawk" }
local HairColors = {
	k = rgb(25, 20, 20),
	n = rgb(90, 55, 30),
	y = rgb(230, 195, 110),
	g = rgb(190, 95, 40),
	w = rgb(170, 170, 170),
}

-- name;ovr;league;kit;skin(1-5);hair;hairColor;number;flags(b = beard, G = GOAT)
local DATA = [[
Pessi;99;MLS;miami;2;s;n;10;bG
Pendaldo;99;SPL;nassr;2;s;k;7;G
Haalamb;91;PL;city;1;l;y;9
Rodrii;88;PL;city;2;s;n;16
Fodden;85;PL;city;1;z;n;47
Gvardioli;84;PL;city;1;s;n;24
Ruben Diaz;86;PL;city;2;s;k;3;b
Bernardo Silvah;85;PL;city;2;c;n;20;b
Donnarumba;88;PL;city;1;s;k;25;b
Dokoo;81;PL;city;5;s;k;11
Reijnderz;82;PL;city;2;s;k;4
Marmoosh;82;PL;city;3;s;k;7
Cherky;80;PL;city;2;c;k;10
Ait-Noory;79;PL;city;3;c;k;21
Kovacich;80;PL;city;1;s;k;8
Stonez;80;PL;city;1;s;n;5
Sakka;87;PL;arsenal;5;s;k;7
Odegoat;86;PL;arsenal;1;s;n;8
Ryce;87;PL;arsenal;1;s;n;41
Salibah;87;PL;arsenal;5;z;k;2
Gabriel Magalhayes;86;PL;arsenal;2;s;k;6;b
Gyokerez;85;PL;arsenal;1;s;n;14;b
Rayah;85;PL;arsenal;2;s;k;1;b
Martinellie;81;PL;arsenal;2;c;k;11
Havertzz;82;PL;arsenal;1;s;n;29
Timberr;82;PL;arsenal;2;s;n;12
Zubimendy;84;PL;arsenal;2;s;n;36
Calafiorri;80;PL;arsenal;1;l;n;33
Eze Peezy;84;PL;arsenal;5;s;k;10
Madueky;79;PL;arsenal;5;s;k;20
Mosquerah;77;PL;arsenal;3;s;k;3
Nwaneeri;76;PL;arsenal;5;s;k;22
Lewis-Skellie;77;PL;arsenal;5;s;k;49
Ben Whyte;82;PL;arsenal;1;s;n;4
Hincapiee;81;PL;arsenal;3;s;k;5
Salahh;89;PL;liverpool;3;a;k;11;b
Van Dyke;89;PL;liverpool;4;s;k;4;b
Alissone;89;PL;liverpool;2;s;n;1;b
Wurtz;87;PL;liverpool;1;s;n;7
MacAlistair;87;PL;liverpool;1;l;g;10
Szobozlie;83;PL;liverpool;1;s;y;8
Isack;86;PL;liverpool;5;s;k;9
Gakpoh;83;PL;liverpool;5;s;k;18
Gravenburger;83;PL;liverpool;1;s;n;38
Konatay;84;PL;liverpool;5;s;k;5
Frimpongg;83;PL;liverpool;5;s;k;30
Ekitikay;83;PL;liverpool;5;s;k;22
Kerkezz;80;PL;liverpool;1;s;n;6
Robbertson;81;PL;liverpool;1;s;n;26
Chiesah;77;PL;liverpool;1;l;n;14
Endoh;77;PL;liverpool;2;s;k;3
Mamardashvilee;82;PL;liverpool;1;s;n;25
Palmor;87;PL;chelsea;4;c;k;10
Enzo Fernandiz;84;PL;chelsea;2;l;n;8
Caicedoh;86;PL;chelsea;4;s;k;25
Joao Pedroh;81;PL;chelsea;3;s;k;20
Cucurellah;83;PL;chelsea;2;c;n;3
Reece Jamez;82;PL;chelsea;5;s;k;24
Colwilll;81;PL;chelsea;1;s;n;6
Pedro Netoh;80;PL;chelsea;3;s;k;7
Garnachoo;78;PL;chelsea;2;l;k;49
Estevaoo;78;PL;chelsea;3;c;k;41
Robert Sanchezz;79;PL;chelsea;2;s;k;1
Delapp;79;PL;chelsea;3;s;n;9
Starling;74;PL;chelsea;5;s;k;7
Bruno Fernandiz;86;PL;united;1;s;n;8
Mbeumoh;84;PL;united;5;s;k;19
Coonha;83;PL;united;3;s;k;10
Seshko;81;PL;united;1;s;n;30
Casemirrow;80;PL;united;3;z;k;18
Maynoo;79;PL;united;5;s;k;37
Dalott;80;PL;united;2;s;k;2
Lisandroo Martinez;83;PL;united;2;l;k;6
De Ligtt;81;PL;united;1;s;y;4
Amadd;79;PL;united;5;s;k;16
Maguirre;76;PL;united;1;s;n;5;b
Shaw-Shank;77;PL;united;1;s;n;23
Yoroh;77;PL;united;5;s;k;15
Maddisonn;81;PL;spurs;1;s;n;10
Kulusevskee;81;PL;spurs;1;s;y;21
Romeroh;85;PL;spurs;2;l;k;17;b
Van de Ven-Ven;84;PL;spurs;1;s;n;37
Solankay;79;PL;spurs;5;s;k;19
Vicarioh;83;PL;spurs;1;s;k;1
Kuduss;82;PL;spurs;5;s;k;20
Xavi Simonss;82;PL;spurs;5;s;k;7
Porroh;81;PL;spurs;2;s;k;23
Bissoumah;78;PL;spurs;5;s;k;8
Richarlisonn;77;PL;spurs;3;s;y;9
Bruno Guimaraez;86;PL;newcastle;2;s;k;39;b
Tonali-Tonali;84;PL;newcastle;1;l;k;8
Gordonn;83;PL;newcastle;1;s;n;10
Woltemadee;80;PL;newcastle;1;s;y;27
Botmann;82;PL;newcastle;1;s;n;4
Trippyer;79;PL;newcastle;1;s;n;2
Nick Popp;80;PL;newcastle;1;s;n;22
Harvey Barnez;79;PL;newcastle;5;s;k;11
Joelinto;81;PL;newcastle;3;l;k;7
Elongah;80;PL;newcastle;5;s;k;20
Ramsdayle;77;PL;newcastle;1;s;n;32
Watkinz;83;PL;villa;4;s;k;11
Emi Martinezz;85;PL;villa;2;s;k;23;b
Tielemanz;82;PL;villa;1;s;y;8
Morgan Rogerz;81;PL;villa;4;s;k;7
Kamaraa;82;PL;villa;5;z;k;44
McGinnn;80;PL;villa;1;s;n;7
Konsah;82;PL;villa;5;s;k;4
Pau Torrez;82;PL;villa;1;s;n;14
Digne-Digne;79;PL;villa;1;s;n;12
Sancho-Sancho;76;PL;villa;5;s;k;19
Mitomah;80;PL;brighton;2;s;k;22
Welbeckk;76;PL;brighton;5;z;k;18
Balebah;79;PL;brighton;5;s;k;20
Mintehh;77;PL;brighton;5;s;k;17
Chris Woodd;80;PL;forest;1;s;n;11;b
Gibbs-Whyte;81;PL;forest;5;s;k;10
Hudson-Odoy;79;PL;forest;5;s;k;7
Murilloh;81;PL;forest;3;s;k;5
Ward-Prowze;74;PL;forest;1;s;n;7
Matetah;80;PL;palace;5;s;k;14
Whartonn;79;PL;palace;1;s;n;20
Guehee;83;PL;palace;5;s;k;6
Ismaila Sarr-Sarr;78;PL;palace;5;s;k;7
Dean Hendersonn;80;PL;palace;1;s;n;1
Semenyoh;82;PL;bournemouth;5;s;k;24
Kluivertt;79;PL;bournemouth;4;s;k;19
Evanilsonn;78;PL;bournemouth;3;s;k;9
Iwobee;78;PL;fulham;5;s;k;22
Andreas Pereirah;78;PL;fulham;2;s;k;18
Leno-Leno;80;PL;fulham;1;s;n;1
Smith Rowe-Rowe;77;PL;fulham;1;s;n;32
Damsgaardd;77;PL;brentford;1;s;y;24
Schadee;76;PL;brentford;5;s;k;7
Henderzon;76;PL;brentford;1;s;n;6
Strand Larsenn;79;PL;wolves;1;l;y;9
Andre-Andre;76;PL;wolves;3;s;k;7
Pickfordd;81;PL;everton;1;s;n;1
Grealush;79;PL;everton;1;l;n;18
Tarkowskee;79;PL;everton;1;s;n;6
Ndiayeee;78;PL;everton;5;s;k;10
Dewsbury-Hall-Hall;77;PL;everton;1;s;n;22
Calvert-Lewis;76;PL;leeds;5;s;k;9
Ampaduu;75;PL;leeds;5;s;k;4
Jarrod Bowenn;82;PL;westham;1;s;n;20
Paquetah;81;PL;westham;3;s;k;10
Fullkrugg;77;PL;westham;1;s;n;11;b
Areolah;78;PL;westham;4;s;k;23
Callum Wilsen;74;PL;westham;5;s;k;9
Xhakaa;81;PL;sunderland;1;s;k;34;b
Le Fee-Fee;77;PL;sunderland;2;s;k;28
Kyle Walkr;76;PL;burnley;5;z;k;2
Mbappy;91;LL;madrid;5;z;k;10
Vinicious Jr;89;LL;madrid;5;s;k;7
Bellinghim;88;LL;madrid;4;z;k;5
Valvurde;88;LL;madrid;2;s;n;8;b
Courtwah;89;LL;madrid;1;s;n;1
Rudigurr;85;LL;madrid;5;x;k;22;b
Tchouamenee;85;LL;madrid;5;z;k;14
Camavingah;84;LL;madrid;4;l;k;6
Alexander-Arnie;85;LL;madrid;1;s;k;12
Huijsenn;82;LL;madrid;1;s;n;24
Militaoh;84;LL;madrid;3;s;k;3
Rodrygoh;84;LL;madrid;3;s;k;11
Arda Gulerr;82;LL;madrid;1;s;k;15
Carvajall;83;LL;madrid;1;s;k;2;b
Mastantuonoh;76;LL;madrid;2;s;n;30
Endrickk;77;LL;madrid;5;s;k;16
Ferland Mendyy;81;LL;madrid;5;s;k;23
Yamall;90;LL;barca;4;c;k;10
Pedrii;89;LL;barca;2;s;k;8
Raphinho;88;LL;barca;4;m;k;11
Lewandowsky;86;LL;barca;1;s;n;9
Frenkie de Jongg;85;LL;barca;1;s;n;21
Ter Steggen;85;LL;barca;1;s;y;1
Joan Garciah;82;LL;barca;1;s;n;13
Kounday;86;LL;barca;5;s;k;23
Cubarsee;83;LL;barca;2;s;k;5
Balde-Balde;81;LL;barca;5;s;k;3
Gavii;82;LL;barca;2;s;k;6
Dani Olmoh;83;LL;barca;1;s;n;20
Rashfork;82;LL;barca;5;s;k;14
Fermin Lopezz;80;LL;barca;2;s;k;16
Ferran Torrez;80;LL;barca;1;s;n;7
Araujoh;83;LL;barca;3;s;k;4
Eric Garciah;79;LL;barca;1;s;n;24
Griezmon;86;LL;atleti;1;s;y;7
Ooblak;87;LL;atleti;1;s;n;13
Julian Alvarezz;86;LL;atleti;2;s;k;19
Koke-Koke;80;LL;atleti;1;s;n;6
Sorlothh;80;LL;atleti;1;s;y;9
Llorentee;81;LL;atleti;1;s;n;14
Le Normandd;82;LL;atleti;1;s;n;24
Pablo Barrioss;80;LL;atleti;3;s;k;8
Alex Baenah;82;LL;atleti;2;s;k;10
Gimenezz;81;LL;atleti;2;s;k;2
Nico Willyams;84;LL;athletic;5;s;k;10
Inaki Willyams;80;LL;athletic;5;s;k;9
Oyarzabbal;83;LL;sociedad;1;s;k;10
Kuboh;81;LL;sociedad;2;s;k;14
Remiroh;82;LL;sociedad;1;s;n;1
Isco-Isco;82;LL;betis;1;s;k;22;b
Antonee;79;LL;betis;4;s;k;7
Fornalss;78;LL;betis;1;s;n;8
Moleiroh;79;LL;villarreal;1;l;n;20
Ayoze Perezz;79;LL;villarreal;1;s;k;22
Parejoh;80;LL;villarreal;1;s;n;10;b
Iago Aspass;80;LL;celta;1;s;k;10;b
Budimirr;78;LL;osasuna;1;s;n;17
Navass;77;LL;sevilla;2;s;k;16
Tsygankovv;78;LL;girona;1;s;n;8
Muriqee;77;LL;mallorca;1;s;k;7;b
Lowtaro;89;SA;inter;2;s;k;10;b
Barellah;86;SA;inter;1;s;k;23
Calhanogloo;85;SA;inter;1;x;n;20;b
Bastonee;87;SA;inter;1;s;n;95
Thuramm;85;SA;inter;5;s;k;9
Dimarcoh;85;SA;inter;1;s;n;32
Yann Sommerr;84;SA;inter;1;s;n;1
Mkhitaryann;81;SA;inter;1;x;k;22;b
Dumfriess;83;SA;inter;5;s;k;2
Frattessi;81;SA;inter;1;s;k;16
Acerbee;80;SA;inter;1;s;n;15
Leeao;84;SA;milan;4;s;k;10
Pulisick;83;SA;milan;1;s;n;11
Modrich;84;SA;milan;1;l;n;14
Mainyan;86;SA;milan;5;s;k;16;b
Rabiot-Rabiot;83;SA;milan;1;l;n;12
Santi Jimenezz;79;SA;milan;2;s;k;7
Tomorii;80;SA;milan;5;s;k;23
Nkunkoo;79;SA;milan;5;z;k;18
Vlahovich;83;SA;juve;1;l;n;9
Yildizz;84;SA;juve;1;s;k;10
Bremerr;84;SA;juve;5;s;k;3
Locatellee;81;SA;juve;1;s;n;5
Koopmeinerz;80;SA;juve;1;s;y;8
Conceicaoo;80;SA;juve;2;s;k;7
Jonathan Davidd;82;SA;juve;5;s;k;30
Mckenny;79;SA;juve;4;s;k;16
Di Gregorioh;83;SA;juve;1;s;n;29
De Brunie;87;SA;napoli;1;s;g;11
Lukakoo;81;SA;napoli;5;x;k;9
McTominayy;85;SA;napoli;1;s;g;8
Lobotkah;84;SA;napoli;1;s;n;68
Di Lorenzoh;83;SA;napoli;1;s;n;22
Hojlundd;80;SA;napoli;1;s;y;19
Politanoh;81;SA;napoli;1;s;k;21
Buongiornoh;82;SA;napoli;1;s;n;4
Anguissah;83;SA;napoli;5;s;k;99
Meret-Meret;80;SA;napoli;1;s;n;1
Lookman-Lookman;84;SA;atalanta;5;s;k;11
De Ketelaerr;83;SA;atalanta;1;s;y;17
Ederson-Ederson;82;SA;atalanta;3;s;k;13
Dybalo;83;SA;roma;2;s;k;21;b
Pellegrinee;81;SA;roma;1;s;n;7
Svilarr;83;SA;roma;1;s;n;99
Mancinee;80;SA;roma;1;s;n;23
Manu Konay;80;SA;roma;5;s;k;17
Soulay;79;SA;roma;2;s;k;18
Zaccagnee;81;SA;lazio;1;s;n;10;b
Castellanoss;79;SA;lazio;2;s;k;11
Ciro Immobilee;76;SA;bologna;1;s;n;17;b
Moise Keann;82;SA;fiorentina;5;s;k;20
De Geaa;83;SA;fiorentina;1;s;k;43;b
Dzekoo;74;SA;fiorentina;1;s;n;9
Nico Pazz;80;SA;como;2;s;n;79
Morataa;79;SA;como;1;s;n;7
Jamie Vardee;72;SA;cremonese;1;s;n;10
Che Adamz;71;SA;torino;5;s;k;19
Kanee;90;BL;bayern;1;s;n;9
Moosiala;88;BL;bayern;4;s;k;10
Kimmitch;87;BL;bayern;1;s;y;6
Noyer;85;BL;bayern;1;s;y;1
Oleese;87;BL;bayern;5;s;k;17
Luis Diaaz;85;BL;bayern;3;c;k;14
Upamecanoh;84;BL;bayern;5;z;k;2
Kim Min-jayy;83;BL;bayern;2;s;k;3
Gnabryy;81;BL;bayern;5;s;k;7
Goretzkah;82;BL;bayern;1;s;n;8
Alphonso Davis;83;BL;bayern;5;s;k;19
Laimerr;81;BL;bayern;1;s;n;27
Jonathan Tahh;84;BL;bayern;5;s;k;4
Lennart Carl;75;BL;bayern;1;s;n;42
Schickk;81;BL;leverkusen;1;s;n;14
Grimaldoh;83;BL;leverkusen;1;s;k;20
Tapsobah;81;BL;leverkusen;5;s;k;3
Flekkenn;80;BL;leverkusen;1;s;y;1
Guirassyy;84;BL;dortmund;5;x;k;9
Julian Brandtt;80;BL;dortmund;1;s;n;10
Kobell;84;BL;dortmund;1;s;n;1
Schlotterbeckk;83;BL;dortmund;1;s;n;4
Adeyemee;80;BL;dortmund;5;s;k;27
Beier-Beier;79;BL;dortmund;1;s;n;14
Jobe Bellinghim;77;BL;dortmund;4;z;k;7
Sabitzerr;80;BL;dortmund;1;s;n;20
David Raumm;80;BL;leipzig;1;s;n;22
Baumgartnerr;79;BL;leipzig;1;s;n;14
Gotze-Gotze;78;BL;frankfurt;1;s;n;27
Larsson-Larsson;79;BL;frankfurt;1;s;y;16
Undavv;80;BL;stuttgart;1;s;n;26
Demirovich;79;BL;stuttgart;1;s;n;9
Nubell;81;BL;stuttgart;1;s;n;33
Dembelly;90;L1;psg;5;s;k;10
Kvaradoodle;87;L1;psg;1;c;n;7
Hakimmy;88;L1;psg;4;s;k;2
Marquinho;86;L1;psg;2;s;k;5
Vitinyah;88;L1;psg;2;s;k;17
Joao Nevez;87;L1;psg;2;c;n;87
Doway;84;L1;psg;5;s;k;14
Nuno Mendezz;87;L1;psg;5;s;k;25
Pacho-Pacho;84;L1;psg;3;s;k;51
Fabian Ruizz;84;L1;psg;1;l;k;8;b
Barcolah;83;L1;psg;5;s;k;29
Goncaloh Ramoss;80;L1;psg;1;s;k;9
Chevalierr;82;L1;psg;1;s;n;30
Zaire-Emery-Emery;80;L1;psg;5;s;k;33
Greenwoodd;82;L1;marseille;5;s;k;10
Aubameyangg;79;L1;marseille;5;s;k;97;b
Rulli-Rulli;80;L1;marseille;2;s;k;1
Hojbjergg;80;L1;marseille;1;s;y;23
Gouiri-Gouiri;79;L1;marseille;3;s;k;9
Pogbah;76;L1;monaco;5;s;y;8
Golovinn;80;L1;monaco;1;s;n;10
Minaminoo;78;L1;monaco;2;s;k;18
Ansu Fatee;76;L1;monaco;5;s;k;31
Akliouchee;80;L1;monaco;3;s;k;11
Tolisso-Tolisso;78;L1;lyon;5;s;k;8
Girood;76;L1;lille;1;s;n;9;b
Haraldssonn;78;L1;lille;1;s;y;10
Manay;82;SPL;nassr;5;z;k;10
Brozovich;81;SPL;nassr;1;s;n;77
Joao Felixx;80;SPL;nassr;2;s;n;79
Kingsley Comann;81;SPL;nassr;5;x;k;21
Milinko-Savich;83;SPL;hilal;1;l;n;22
Noonez;81;SPL;hilal;2;l;k;9
Bonoo;84;SPL;hilal;3;s;k;37;b
Koulibalee;83;SPL;hilal;5;x;k;3;b
Ruben Neves-Neves;84;SPL;hilal;2;s;k;8
Malcomm;81;SPL;hilal;3;s;k;77
Cancelloh;82;SPL;hilal;2;s;k;20
Theo Hernandezz;84;SPL;hilal;1;s;n;19;b
Benzemba;84;SPL;ittihad;4;x;k;9;b
Kantay;83;SPL;ittihad;5;z;k;7
Bergwijnn;79;SPL;ittihad;5;s;k;34
Fabinhoo;80;SPL;ittihad;3;s;k;3
Aouarr;78;SPL;ittihad;3;s;k;10
Firminoh;80;SPL;ahli;4;s;k;10;b
Mahrezz;83;SPL;ahli;3;s;k;7
Ivan Tonie;83;SPL;ahli;5;s;k;99
Edouard Mendy-Mendy;83;SPL;ahli;5;x;k;16
Kessiee;81;SPL;ahli;5;z;k;79
Demiral-Demiral;80;SPL;ahli;1;s;k;28;b
Wijnaldumm;77;SPL;ettifaq;5;s;k;25
Reteguee;80;SPL;qadsiah;1;s;n;32
Lacazettee;78;SPL;neom;5;s;k;10;b
Salem Al-Dosarry;74;SPL;hilal;3;s;k;29
Swarez;80;MLS;miami;2;s;k;9
Busquetz;80;MLS;miami;1;s;k;5;b
Jordi Albah;78;MLS;miami;1;s;n;18
De Paull;82;MLS;miami;2;l;k;7;b
Song Heung-min;84;MLS;lafc;2;s;k;7
Bouangah;80;MLS;lafc;5;s;k;99
Hugo Loriss;81;MLS;lafc;1;s;n;1
Mooller;80;MLS;vancouver;1;s;n;13
Riqui Puigg;75;MLS;galaxy;1;s;k;10
Lozanno;71;MLS;sandiego;3;s;k;11
Cuchoh Hernandezz;71;MLS;columbus;3;s;k;9
Zahah;72;MLS;charlotte;5;s;k;11
Hany Mukhtarr;74;MLS;teal;3;s;k;10
Driussee;73;MLS;orange;2;s;n;7
Jesus Ferreirah;70;MLS;purple;3;s;k;9
Chichoh Arangoh;71;MLS;teal;3;s;k;9
Diego Rossie;71;MLS;maroon;2;l;k;10
Josef Martinezz;68;MLS;teal;3;s;k;17
Jordan Morriss;69;MLS;green;4;s;k;13
Carlos Velah;68;MLS;lafc;3;s;k;10
Alan Pulidoh;66;MLS;green;3;s;k;9
Gyasi Zardez;65;MLS;purple;5;s;k;9
Jozy Altidorp;64;MLS;maroon;5;s;k;17
Kei Kamarah;63;MLS;orange;5;s;k;23
Murielle;70;MLS;purple;3;s;k;9
Osimhenn;86;ROW;galata;5;m;y;45
Icardee;79;ROW;galata;2;s;n;9
Torreirah;78;ROW;galata;2;s;k;34
Leroy Sanay;81;ROW;galata;5;s;k;10
Mertenzz;74;ROW;galata;1;s;n;10
Edurson;83;ROW;fener;2;x;k;31;b
Asensioh;81;ROW;fener;1;s;n;11
En-Nesyree;79;ROW;fener;3;s;k;19
Skriniarr;81;ROW;fener;1;s;n;37;b
Talisca-Talisca;74;ROW;fener;3;s;k;94
Tammy Abrahim;76;ROW;besiktas;5;s;k;9
Otamendee;80;ROW;benfica;2;s;k;30;b
Pavlidiss;79;ROW;benfica;1;s;n;14
Trubinn;81;ROW;benfica;1;s;n;1
Di Mariah;76;ROW;rosario;2;s;k;11
Samu Aghehowah;80;ROW;porto;5;s;k;9
Diogo Costah;84;ROW;porto;2;s;k;99
Trincaoo;80;ROW;sporting;2;s;k;17
Hjulmandd;81;ROW;sporting;1;s;n;42
Wout Weghorse;71;ROW;ajax;1;s;y;25
Luuk de Jongg;76;ROW;psv;1;s;n;9
McGreggorr;77;ROW;celtic;1;s;n;42
Daizen Maedah;79;ROW;celtic;2;s;k;38
Tavernierr;72;ROW;rangers;1;s;n;2
Neymer;83;ROW;santos;2;m;y;10;b
Thiago Silvah;75;ROW;fluminense;2;z;w;3;b
Memphiss;79;ROW;corinthians;5;s;k;10;b
Gabigoll;73;ROW;cruzeiro;3;s;k;9
Arrascaetah;82;ROW;flamengo;2;s;k;10
Jorginhoo;80;ROW;flamengo;1;s;n;21
Cavanni;74;ROW;boca;2;l;k;10;b
Leandro Paredess;78;ROW;boca;1;s;k;5
Marcos Rojoo;70;ROW;boca;2;s;k;6
Sergio Ramoss;78;ROW;monterrey;2;s;k;93;b
Chicharitoh;68;ROW;chivas;3;s;k;14
Lingardd;72;ROW;seoul;5;s;k;10
Mitrovich;79;ROW;alrayyan;1;s;k;9;b
Hulk-Hulk;73;ROW;green;3;s;k;7
Payet-Payet;70;ROW;grey;2;z;k;10
Kieffer Moorre;67;EFL;grey;1;s;n;19;b
Danny Ingz;66;EFL;green;1;s;n;18
Jay Rodriguezz;65;EFL;maroon;2;s;n;9
Scott Hoganne;66;EFL;teal;1;s;n;9
Dwight Gayl;65;EFL;orange;5;s;k;9
Callum Robinsonn;66;EFL;purple;1;s;n;7
Josh Windasss;67;EFL;yellow;1;s;n;11
Danny Wardd;65;EFL;grey;1;s;n;1
Assombalongah;64;EFL;purple;5;s;k;10
Ashley Barnz;64;EFL;maroon;1;s;n;10
Billy Sharpp;64;EFL;maroon;1;s;n;10
Jordan Rhodez;63;EFL;orange;1;s;n;17
Andy Carrol;62;EFL;purple;1;l;n;9;b
Glenn Murrey;60;EFL;brighton;1;s;n;17
Grant Holtt;58;EFL;yellow;1;s;n;9
Troy Deeneyy;57;EFL;yellow;5;x;k;9
Rickie Lambertt;55;EFL;grey;1;s;n;7
Jamie Mackey;52;EFL;teal;1;s;g;10
Joe Hartt;58;EFL;green;1;s;n;1
Sunday League Steve;40;SUN;grey;1;x;k;99;b
Dave From Accounts;42;SUN;orange;2;s;w;0
Benchwarmer Ben;45;SUN;purple;3;c;n;33
Orange Slice Oscar;48;SUN;orange;4;a;k;42
Uncle Gary;44;SUN;green;1;x;w;8;b
Warm-Up Wayne;47;SUN;teal;2;s;n;21
Cone Collector Colin;41;SUN;yellow;1;s;g;3
Shinpad Shane;46;SUN;maroon;3;z;k;5
Captain Corner Flag;43;SUN;grey;5;s;k;1
Big Sam's Nephew;52;SUN;maroon;1;s;n;6
Offside Olly;49;SUN;purple;2;s;y;11
Hungover Harry;50;SUN;green;1;l;g;9;b
Five-a-Side Phil;53;SUN;orange;4;z;k;5
Dad On The Sideline;38;SUN;grey;1;x;w;0;b
Ref's Cousin Ray;39;SUN;teal;2;s;n;12
Pelay;98;LEG;brazil;5;z;k;10
Maradoner;97;LEG;argentina;2;c;k;10
Ronaldoh R9;96;LEG;brazil;3;x;k;9
Zidone;96;LEG;france;2;x;n;10
Cruyf;95;LEG;netherlands;1;l;n;14
Beckenbower;94;LEG;germany;1;s;n;5
Ronaldinhoo;94;LEG;brazil;3;l;k;10
Maldinee;94;LEG;italy;1;l;k;3
Puskass;93;LEG;hungary;1;s;k;10
Van Basstan;93;LEG;netherlands;1;s;y;9
Thierry Henree;93;LEG;france;5;x;k;14
Gerd Mooler;93;LEG;germany;1;s;k;13
Platinee;93;LEG;france;1;c;n;10
Eusebyo;92;LEG;portugal;5;s;k;10
Garrinchah;92;LEG;brazil;3;s;k;7
Kakah;92;LEG;brazil;2;s;n;22
Iniesterr;92;LEG;spain;1;z;n;8
Lev Yashinn;92;LEG;ussr;1;s;k;1
Buffonn;92;LEG;italy;1;l;k;1
Roberto Baggioh;92;LEG;italy;1;l;k;10;b
Bobby Charltonn;92;LEG;england;1;x;n;9
Xavee;91;LEG;spain;1;s;k;6
Zlatam;91;LEG;sweden;1;l;k;10;b
Gulitt;91;LEG;netherlands;4;l;k;10
George Bestt;91;LEG;nireland;1;l;k;7;b
Zicoh;91;LEG;brazil;2;c;k;10
Matthauss;91;LEG;germany;1;s;n;10
Rooneyy;90;LEG;england;1;z;n;10
Gerrardd;90;LEG;england;1;z;n;8
Drogbah;90;LEG;ivorycoast;5;x;k;11
Pirloh;90;LEG;italy;1;l;k;21;b
Roberto Carloss;90;LEG;brazil;4;x;k;6
Kahnn;90;LEG;germany;1;s;y;1
Casillass;90;LEG;spain;1;s;k;1
Romarioh;90;LEG;brazil;3;s;k;11
Rivaldoh;90;LEG;brazil;3;s;k;10
Bergkampp;90;LEG;netherlands;1;s;y;10
Cantonah;90;LEG;france;1;s;k;7
Batistutah;90;LEG;argentina;2;l;n;9
Figoh;90;LEG;portugal;1;s;k;7
Raull;90;LEG;spain;1;s;k;7
Shevchenkoo;90;LEG;ukraine;1;s;y;7
Tottee;90;LEG;italy;1;s;n;10
Del Pierroh;90;LEG;italy;1;s;k;10
Lampardd;89;LEG;england;1;s;n;8
Beckhamm;89;LEG;england;1;l;y;7
Shearerr;89;LEG;england;1;z;n;9
Eto'oh;89;LEG;cameroon;5;s;k;9
Nestaa;89;LEG;italy;1;l;k;13
Cannavaroh;89;LEG;italy;2;s;k;5
Puyoll;89;LEG;spain;1;c;n;5
Cafuu;89;LEG;brazil;4;x;k;2
Philipp Lahmm;89;LEG;germany;1;s;n;16
Schmeichell;89;LEG;denmark;1;s;y;1
Weah-Weah;89;LEG;liberia;5;s;k;9
Rijkaardd;89;LEG;netherlands;4;l;k;3
Socratess;89;LEG;brazil;2;c;k;8;b
Rummeniggee;89;LEG;germany;1;c;n;11
Vieirah;89;LEG;france;5;z;k;4
Riquelmee;89;LEG;argentina;2;s;k;10
Robbenn;89;LEG;netherlands;1;x;n;11
Stoichkovv;89;LEG;bulgaria;1;s;k;8
Nedvedd;89;LEG;czech;1;l;y;11
Klinsmannn;88;LEG;germany;1;s;y;18
Scholess;88;LEG;england;1;z;g;18
Giggss;88;LEG;wales;1;s;k;11
Roy Keanee;88;LEG;ireland;1;s;k;16;b
Fernando Torress;88;LEG;spain;1;s;y;9
David Villah;88;LEG;spain;1;s;k;7;b
John Terree;88;LEG;england;1;s;n;26
Aguerroh;88;LEG;argentina;2;s;k;16
David Silvah;88;LEG;spain;2;z;k;21
Yaya Tourayy;88;LEG;ivorycoast;5;x;k;42
Van Persiee;88;LEG;netherlands;1;s;n;20
Ribereey;88;LEG;france;1;x;n;7
Owenn;88;LEG;england;1;s;n;10
Hagi-Hagi;88;LEG;romania;1;s;k;10
Kompanee;86;LEG;city;5;z;k;4
Hazzard;87;LEG;chelsea;3;s;k;10
Sneijderr;87;LEG;netherlands;1;z;y;10
Schweinsteigerr;87;LEG;germany;1;s;y;7
Kloosee;87;LEG;germany;1;s;n;11
Gary Linekker;87;LEG;england;1;s;n;10
Dalglishh;87;LEG;wales;1;s;g;7
Rio Ferdinandd;87;LEG;england;5;z;k;5
Gazza-Gazza;86;LEG;england;1;s;y;8
Ozzil;86;LEG;germany;1;s;k;10
Adrianno;86;LEG;brazil;5;s;k;9
Crespoh;86;LEG;argentina;2;l;n;9
Inzaghee;86;LEG;italy;1;s;k;9
Bobo Vieri;86;LEG;italy;1;s;k;32
Kevin Keeganne;86;LEG;england;1;c;n;7
Suker-Suker;86;LEG;croatia;1;s;k;9
Tevezz;85;LEG;argentina;2;s;k;32
Valderramah;85;LEG;colombia;3;a;y;10
Fowlerr;85;LEG;england;1;s;n;9
Okochaa;85;LEG;nigeria;5;s;k;10
Le Tissierr;84;LEG;england;1;s;y;7
Ian Wrightt;84;LEG;england;5;z;k;8
Chilavertt;84;LEG;paraguay;2;s;k;1;b
Roger Millah;84;LEG;cameroon;5;s;w;9
Abedi Pelay;84;LEG;ghana;5;s;k;10
Essienn;84;LEG;ghana;5;x;k;5
Park Ji-sungg;82;LEG;korea;2;s;k;13
Nakatah;82;LEG;japan;2;s;y;7
Robinhoo;82;LEG;brazil;5;s;k;10
Kanu-Kanu;83;LEG;nigeria;5;x;k;25
Tim Cahilll;80;LEG;australia;1;s;k;4
Higuitah;80;LEG;colombia;3;l;k;1
Denilsonn;75;LEG;brazil;5;s;k;11
Djibril Cissay;70;LEG;france;5;m;y;9
Quaresmah;70;LEG;portugal;2;m;k;7
Fellainee;66;LEG;ghana;5;a;k;27
Balotelee;66;LEG;italy;5;m;k;45
Heskeyy;64;LEG;england;5;x;k;8
Bendtnerr;62;LEG;denmark;1;s;n;52
Carlton Coal;58;LEG;england;5;s;k;9
Ali Diaa;30;LEG;senegal;5;s;k;33
]]

local Roster = {}
Roster.List = {}
Roster.ById = {}
Roster.ByName = {}
Roster.ByRarity = {}
Roster.ByLeague = {}
Roster.Kits = Kits
Roster.Clubs = Clubs
Roster.Leagues = Leagues
Roster.LeagueById = {}

for _, l in Leagues do
	Roster.LeagueById[l.id] = l
	Roster.ByLeague[l.id] = {}
end
for i in Config.Rarities do
	Roster.ByRarity[i] = {}
end

local function rarityFor(ovr: number, league: string, goat: boolean): number
	if goat then
		return Config.RarityIndex.GOAT
	end
	local icon = Config.RarityIndex.Icon
	if league == "LEG" and ovr >= Config.Rarities[icon].minOvr then
		return icon
	end
	local best = 1
	for i, r in Config.Rarities do
		if i < icon and ovr >= r.minOvr then
			best = i
		end
	end
	return best
end

local seen = {}
for line in string.gmatch(DATA .. "\n" .. Extra.PLAYERS .. "\n" .. Deep.PLAYERS .. "\n" .. More.PLAYERS, "[^\n]+") do
	local f = string.split(line, ";")
	if #f < 8 then
		continue
	end
	local name = f[1]
	if seen[name] then
		warn("[Roster] duplicate name", name)
		continue
	end
	seen[name] = true
	local ovr = tonumber(f[2]) or 50
	local league = f[3]
	local flags = f[9] or ""
	local goat = string.find(flags, "G") ~= nil
	local clubKey = f[4]
	if not Kits[clubKey] then
		warn("[Roster] unknown kit", clubKey, "for", name)
		clubKey = "grey"
	end
	local k = Kits[clubKey]
	if not Roster.LeagueById[league] then
		warn("[Roster] unknown league", league, "for", name)
		league = "ROW"
	end
	local rarity = rarityFor(ovr, league, goat)
	local r = Config.Rarities[rarity]
	local nextMin = if Config.Rarities[rarity + 1] then Config.Rarities[rarity + 1].minOvr else 100
	local span = math.max(1, nextMin - r.minOvr)
	local within = math.clamp((ovr - r.minOvr) / span, 0, 1)
	local income = r.income * Config.PlayerIncomeBoost * (1 + within * 0.5)
	income = math.floor(income * 10 + 0.5) / 10

	local entry = {
		id = #Roster.List + 1,
		name = name,
		ovr = ovr,
		league = league,
		rarity = rarity,
		income = income,
		club = clubKey,
		kitPrimary = k[1],
		kitSecondary = k[2],
		skin = Skins[tonumber(f[5]) or 2] or Skins[2],
		hair = HairStyles[f[6]] or "short",
		hairColor = HairColors[f[7]] or HairColors.k,
		number = tonumber(f[8]) or 0,
		beard = string.find(flags, "b") ~= nil,
	}
	table.insert(Roster.List, entry)
	Roster.ById[entry.id] = entry
	Roster.ByName[entry.name] = entry
	table.insert(Roster.ByRarity[rarity], entry)
	table.insert(Roster.ByLeague[league], entry)
end

-- Odds. For each rarity, the best chance across zones (no luck) of rolling that tier,
-- split evenly between its players: the "1 in X" printed on cards and tags.
Roster.RarityOdds = {}
for r in Config.Rarities do
	local best = 0
	for _, z in Config.Zones do
		local total = 0
		for _, w in z.weights do
			total += w
		end
		best = math.max(best, z.weights[r] / total)
	end
	local count = #Roster.ByRarity[r]
	Roster.RarityOdds[r] = if best > 0 and count > 0 then count / best else math.huge
end
-- With so many Commons, one specific Common can be rarer than one specific Legendary.
-- Floor each tier at 1.5x the tier below so rarer players always read as rarer.
for r = 2, #Config.Rarities do
	Roster.RarityOdds[r] = math.max(Roster.RarityOdds[r], Roster.RarityOdds[r - 1] * 1.5)
end

function Roster.Odds(id: number, golden: boolean?): number
	local e = Roster.ById[id]
	if not e then
		return 1
	end
	local base = Roster.RarityOdds[e.rarity]
	return base / (if golden then Config.GoldenChance else 1 - Config.GoldenChance)
end

function Roster.Income(id: number, golden: boolean?): number
	local e = Roster.ById[id]
	if not e then
		return 0
	end
	return e.income * (if golden then Config.GoldenMultiplier else 1)
end

function Roster.Ovr(id: number, golden: boolean?): number
	local e = Roster.ById[id]
	if not e then
		return 0
	end
	return math.min(99, e.ovr + (if golden then Config.GoldenOvrBonus else 0))
end

return Roster
