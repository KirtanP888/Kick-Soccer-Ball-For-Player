-- Extra (mostly niche) leagues, clubs and players, merged into Roster.
-- CLUBS lines: key;Club Name;ABBR;badgeStyle;stars;primaryHex;secondaryHex
--   Colors are optional for clubs whose kit already exists in Roster.
--   badgeStyle: plain, stripes, hoops, halves, sash, cross, chevron, round
-- PLAYERS lines use the same format as Roster's DATA.

local Extra = {}

Extra.Leagues = {
	{ id = "ERE", name = "Eredivizzie", icon = "🌷", color = Color3.fromRGB(240, 110, 20) },
	{ id = "POR", name = "Liga Portugoal", icon = "⚓", color = Color3.fromRGB(20, 110, 60) },
	{ id = "TUR", name = "Super Lig-ah", icon = "🌙", color = Color3.fromRGB(200, 20, 30) },
	{ id = "SCO", name = "Scotch Premiership", icon = "🦌", color = Color3.fromRGB(30, 50, 120) },
	{ id = "BRA", name = "Brasileiraoo", icon = "🦜", color = Color3.fromRGB(30, 150, 60) },
	{ id = "ARG", name = "Liga Argentinah", icon = "🧉", color = Color3.fromRGB(100, 170, 230) },
	{ id = "MEX", name = "Liga MeX", icon = "🌮", color = Color3.fromRGB(20, 110, 70) },
	{ id = "ASI", name = "Asia-Pac League", icon = "🐉", color = Color3.fromRGB(190, 40, 60) },
	{ id = "NOR", name = "Nordic League", icon = "❄️", color = Color3.fromRGB(60, 120, 190) },
	{ id = "EUR", name = "Euro Minnows", icon = "🏰", color = Color3.fromRGB(90, 70, 150) },
	{ id = "NON", name = "Non-League", icon = "🥧", color = Color3.fromRGB(120, 90, 60) },
}

Extra.CLUBS = [[
city;Man Citee;MIC;round;0
arsenal;Arsenul;ARZ;plain;0
liverpool;Liverpuddle;LCF;plain;0
chelsea;Chelsee;FCC;round;0
united;Man Untied;MNU;plain;0
spurs;Spuds;TFH;plain;0
newcastle;Newcastel;NUCF;stripes;0
villa;Aston Viller;AVCF;plain;0
westham;West Hamm;WUH;cross;0
brighton;Brightin;BAH;round;0
forest;Nottm Forrest;NFCF;plain;0
palace;Crystal Palis;CPCF;halves;0
bournemouth;Bournemoth;AFBC;stripes;0
fulham;Fulhum;CFF;plain;0
brentford;Brentferd;FBC;stripes;0
wolves;Wolvz;WWCF;plain;0
everton;Evertoon;FEC;plain;0
sunderland;Sunderlan;SACF;stripes;0
leeds;Leedz;LUCF;plain;0
burnley;Burnlee;FBC;plain;0
madrid;Real Madrud;RMFC;round;0
barca;Barcelonah;FBC;stripes;0
atleti;Atletico Madrud;AMT;stripes;0
athletic;Athletic Bilbo;AHT;stripes;0
sociedad;Real Sociedadd;ROS;stripes;0
betis;Real Betiz;BRB;stripes;0
villarreal;Villareel;VFC;plain;0
celta;Celta Vigoo;CCR;plain;0
osasuna;Osasunah;OAS;plain;0
sevilla;Sevillah;FSC;plain;0
girona;Gironah;FGC;stripes;0
mallorca;Mallorker;RDC;plain;0
inter;Inter Meelan;MI;stripes;0
milan;AC Meelan;AMC;stripes;0
juve;Juventuz;JVU;stripes;0
napoli;Napolii;SSNC;round;0
atalanta;Atalantah;AAT;stripes;0
roma;AS Romah;SAR;plain;0
lazio;Lazioo;SLS;plain;0
fiorentina;Fiorentinah;CAF;plain;0
como;Comoo 1907;CMO;plain;0
bologna;Bolognah;FBC;halves;0
cremonese;Cremonezy;UCS;stripes;0
torino;Torinoo;TCF;plain;0
bayern;Bayern Munik;FBC;round;0
leverkusen;Bayer Leverkoozen;B40;round;0
dortmund;Borussia Dortmunt;BBV;round;0
leipzig;RB Leipsick;RLB;round;0
frankfurt;Eintracht Frankfurtz;SEG;plain;0
stuttgart;VfB Stuttgurt;VBF;chevron;0
psg;Paris Saint-Germaine;PGS;round;0
marseille;Olympique Marsay;MO;plain;0
monaco;AS Monacco;AMS;sash;0
lyon;Olympique Lyonn;LO;plain;0
lille;Lill OSC;LOCS;plain;0
nassr;Al Nasr;NRS;round;0
hilal;Al Hillal;HLI;round;0
ittihad;Al Ittihadd;TTI;stripes;0
ahli;Al Ahlee;ALH;plain;0
ettifaq;Al Ettifak;TET;plain;0
qadsiah;Al Qadsia;QDA;plain;0
neom;Neomm SC;NOE;plain;0
miami;Inter Miammi;IMFC;round;0
lafc;LAFCee;LACF;plain;0
galaxy;LA Galaxee;LGA;sash;0
vancouver;Vancouver Whitecapz;VWCF;plain;0
sandiego;San Diego FCee;SDCF;plain;0
columbus;Columbus Crewe;CBL;round;0
charlotte;Charlotte FCee;CTL;round;0
galata;Galatasaraay;SG;halves;0
fener;Fenerbahche;BF;stripes;0
besiktas;Besiktass;BKJ;stripes;0
benfica;Benfeeka;SBL;round;0
porto;FC Portoo;FPC;stripes;0
sporting;Sporting Lisbonn;SPC;hoops;0
ajax;Ajaxx;FAC;round;0
psv;PSV Eindhovn;PVS;stripes;0
celtic;Celtik;FCC;hoops;0
rangers;Rangerz;RCF;plain;0
santos;Santoz;FSC;plain;0
flamengo;Flamengoo;RCF;hoops;0
corinthians;Corinthianz;SCPC;round;0
fluminense;Fluminensy;CFF;stripes;0
cruzeiro;Cruzeiroo;CCE;round;0
boca;Boca Juniorz;CAJB;hoops;0
rosario;Rosario Centrall;CACR;stripes;0
monterrey;Rayadoz Monterey;MYT;stripes;0
chivas;Chivaz Guadalahara;CGD;stripes;0
seoul;FC Seool;FSC;plain;0
alrayyan;Al Rayan;RYA;plain;0
brazil;Brazill;BRA;round;5
argentina;Argentinah;ARG;stripes;3
france;Frants;FRA;round;2
netherlands;Netherlandz;NED;round;0
germany;Germanee;GER;round;4
italy;Itally;ITA;round;4
england;Englund;ENG;cross;1
spain;Spane;ESP;round;1
portugal;Portugall;POR;round;0
hungary;Hungaree;HUN;round;0
ussr;Soviet Unyon;URS;round;0
sweden;Swedenn;SWE;cross;0
ivorycoast;Ivory Coastt;CIV;round;0
cameroon;Cameroonn;CMR;round;0
liberia;Liberiah;LBR;round;0
nigeria;Nigeriah;NGA;round;0
ghana;Ghanah;GHA;round;0
senegal;Senegall;SEN;round;0
ukraine;Ukrayne;UKR;round;0
czech;Czeckia;CZE;round;0
romania;Romaniah;ROU;round;0
bulgaria;Bulgariah;BUL;round;0
colombia;Colombiah;COL;round;0
paraguay;Paraguayy;PAR;stripes;0
japan;Japann;JPN;round;0
korea;Koreah;KOR;round;0
australia;Australiah;AUS;round;0
wales;Walez;WAL;round;0
ireland;Irelund;IRL;round;0
nireland;Norn Iron;NIR;round;0
denmark;Denmarkk;DEN;cross;0
croatia;Croatiah;CRO;round;0
orange;Sunday Rovers;SR;plain;0
green;Park Athletic;PA;hoops;0
purple;Pub Wanderers;PW;plain;0
maroon;Kebab Utd;KU;stripes;0
teal;Seaside Town;ST;plain;0
grey;Grey Sunday XI;GSX;plain;0
yellow;Canary Lane;CL;halves;0
feyenoord;Feyenord;FYE;halves;0;D21F2A;FFFFFF
az;AZ Alkmaarr;ZA;plain;0;D8131B;FFFFFF
twente;FC Twentee;TEW;plain;0;E3051B;FFFFFF
utrecht;FC Utrekt;URT;halves;0;E30613;FFFFFF
heerenveen;Heerenveem;SHC;stripes;0;0046AD;FFFFFF
nec;NEC Nijmeegen;NCE;stripes;0;C8102E;1D9A3C
goahead;Go Ahead Eaglez;GEA;stripes;0;E30613;FFD200
sparta;Sparta Rotterdamm;SRP;stripes;0;E30613;FFFFFF
braga;SC Bragga;SBC;plain;0;D50032;FFFFFF
guimaraes;Vitoria Gimaraes;VCS;plain;0;FFFFFF;111111
famalicao;Famalicaoo;CFF;plain;0;1B3A8C;FFFFFF
rioave;Rio Avee;RACF;stripes;0;139A43;FFFFFF
estoril;Estorill;GED;stripes;0;FCD116;0055A4
trabzon;Trabzonspore;TZ;stripes;0;7B1E3A;6EC1E4
basaksehir;Basakseher;IBKF;plain;0;F15A22;0B2240
samsun;Samsunspore;SMA;plain;0;E30613;FFFFFF
goztepe;Goztepey;GZO;halves;0;FFD200;D7261E
hearts;Heartz;HMCF;plain;0;7A1E35;FFFFFF
hibs;Hibz;HCF;plain;0;0E7C3A;FFFFFF
aberdeen;Aberdeenz;FAC;plain;0;DA020E;FFFFFF
motherwell;Motherwel;FMC;hoops;0;FDB813;7A1E35
dundeeutd;Dundy Utd;DUCF;plain;0;F47920;111111
kilmarnock;Killie;KCF;stripes;0;004B9B;FFFFFF
stmirren;St Mirrin;SMCF;stripes;0;111111;FFFFFF
palmeiras;Palmeiraz;PES;round;0;006437;FFFFFF
saopaulo;Sao Paolo FC;SPCF;hoops;0;FFFFFF;E30613
botafogo;Botafogoo;BRF;stripes;0;111111;FFFFFF
gremio;Gremioo;GFBAP;stripes;0;0D80BF;111111
internacional;Internacionall;SIC;round;0;E30613;FFFFFF
atleticomg;Atletico Mineiroo;CMA;stripes;0;111111;FFFFFF
vasco;Vasco da Gamma;CRGV;sash;0;111111;FFFFFF
bahia;EC Bahiah;EBC;stripes;0;0055A4;E30613
river;River Plait;CAPR;sash;0;FFFFFF;E30613
racing;Racing Clubb;RCA;stripes;0;6EC1E4;FFFFFF
independiente;Independientey;ACI;plain;0;D7261E;FFFFFF
sanlorenzo;San Lorenso;CASAL;stripes;0;002F6C;E30613
estudiantes;Estudiantez;EDPL;stripes;0;E30613;FFFFFF
velez;Velez Sarsfeld;CASV;chevron;0;FFFFFF;0055A4
talleres;Talleress;CTA;stripes;0;002F6C;FFFFFF
america;Club Americah;AEM;plain;0;FFD200;002F6C
tigres;Tigrez UANL;TGI;plain;0;FDB813;003DA5
cruzazul;Cruz Azool;CZA;round;0;0047AB;FFFFFF
pumas;Pumaz UNAM;PMU;plain;0;002F6C;C5A253
toluca;Tolucah;TLO;plain;0;E30613;FFFFFF
pachuca;Pachucah;PCA;stripes;0;FFFFFF;0B2240
jeonbuk;Jeonbuk Motorz;JMH;plain;0;0A7B3E;FFFFFF
ulsan;Ulsan Hyundaee;UDH;plain;0;0055A4;FFD200
kobe;Vissel Kobey;VSI;plain;0;8B1D2C;111111
yokohama;Yokohama F. Marinoz;YMF;plain;0;0047AB;FFFFFF
kawasaki;Kawasaki Frontalay;KWA;stripes;0;00A3E0;111111
urawa;Urawa Redz;UAR;plain;0;E30613;FFFFFF
kashima;Kashima Antlerz;AKS;plain;0;B30838;0B2240
melbcity;Melbourne Citee;MYC;plain;0;6CABDD;FFFFFF
sydney;Sydney FCee;SDY;plain;0;6CABDD;002F6C
wellington;Wellington Phoenicks;WXP;plain;0;FFD200;111111
shanghaiport;Shanghai Portt;SPH;plain;0;E30613;FFFFFF
buriram;Buriramm Utd;BUR;plain;0;002F6C;FDB813
bodo;Bodo/Glimmt;BDO;plain;0;FFD200;111111
molde;Moldey;MKF;plain;0;0055A4;FFFFFF
rosenborg;Rosenborgg;RKB;plain;0;FFFFFF;111111
malmo;Malmo FFF;FMF;plain;0;6CABDD;FFFFFF
fck;FC Copenhagenn;FKC;round;0;FFFFFF;0047AB
midtjylland;Midtjyllandd;FMC;plain;0;111111;E30613
brondby;Brondbee;BFI;plain;0;FFD200;0055A4
djurgarden;Djurgardenn;DFI;stripes;0;6CABDD;002F6C
hjk;HJK Helsinkee;HKJ;stripes;0;0055A4;FFFFFF
brugge;Club Bruggy;CBL;stripes;0;0055A4;111111
anderlecht;Anderlekt;RSAC;plain;0;5B2C83;FFFFFF
genk;KRC Genkk;GKN;plain;0;0055A4;FFFFFF
union;Union St-Gillwaz;UGS;plain;0;FFD200;0055A4
salzburg;RB Salzburgg;RSB;round;0;FFFFFF;E30613
sturm;Sturm Grazz;SSK;stripes;0;111111;FFFFFF
youngboys;Young Boyz;BCS;plain;0;FFD200;111111
basel;FC Basell;FBC;halves;0;E30613;0055A4
olympiacos;Olympiakos;OSPF;stripes;0;E30613;FFFFFF
panathinaikos;Panathinaikoss;POA;plain;0;0A7B3E;FFFFFF
paok;PAOKK;PAKO;stripes;0;111111;FFFFFF
aek;AEK Athenz;AKE;plain;0;FFD200;111111
slavia;Slavia Pragg;SSK;halves;0;E30613;FFFFFF
spartap;Sparta Pragg;CAS;plain;0;8B1D2C;FFFFFF
dinamoz;Dinamo Zagrebb;GKN;round;0;0047AB;FFFFFF
hajduk;Hajduk Splitt;HKN;plain;0;FFFFFF;002F6C
redstar;Red Starr Belgrade;CVZ;stripes;0;E30613;FFFFFF
partizan;Partizann;FPK;stripes;0;111111;FFFFFF
legia;Legia Warsawa;LGE;plain;0;FFFFFF;0A7B3E
shakhtar;Shakhtarr;SKH;stripes;0;F47920;111111
dynamokyiv;Dynamo Kyivv;DNY;round;0;FFFFFF;0047AB
ferencvaros;Ferencvaross;CTF;stripes;0;0A7B3E;FFFFFF
ludogorets;Ludogoretz;LDU;plain;0;0A7B3E;FFFFFF
qarabag;Qarabagg;QRA;plain;0;111111;FFFFFF
maccabi;Maccabi Tel Avivv;MAT;plain;0;FFD200;0047AB
wrexham;Wrexhamm;WACF;plain;0;E30613;FFFFFF
stockport;Stockport Countee;SCCF;plain;0;0055A4;FFFFFF
barnet;Barnett;FBC;plain;0;F47920;111111
yorkcity;York Citee;YCCF;plain;0;E30613;002F6C
dagenham;Dagenham & Redbridgee;DRCF;halves;0;E30613;0055A4
boreham;Boreham Woodd;BWCF;plain;0;FFFFFF;111111
altrincham;Altrinchamm;FAC;stripes;0;E30613;FFFFFF
halifax;Halifax Townn;FHC;plain;0;0055A4;FFFFFF
chesterfield;Chesterfeeld;FCC;plain;0;0055A4;FFFFFF
notts;Notts Countee;NCCF;stripes;0;111111;FFFFFF
hartlepool;Hartlepoool;HUCF;stripes;0;0055A4;FFFFFF
southend;Southund Utd;USFC;plain;0;0055A4;FFFFFF
plymouth;Plymouth Argyll;PACF;plain;0;0A7B3E;FFFFFF
portsmouth;Pompeyy;PCF;round;0;0047AB;FFFFFF
oxford;Oxfurd Utd;OUCF;plain;0;FFD200;002F6C
derby;Derby Countee;DCCF;plain;0;FFFFFF;111111
blackburn;Blackburn Roverz;BRCF;halves;0;0055A4;FFFFFF
stoke;Stoke Citee;SCCF;stripes;0;E30613;FFFFFF
hull;Hull Citee;HCCF;stripes;0;F47920;111111
coventry;Coventree;CCCF;plain;0;6CABDD;FFFFFF
bristol;Bristol Citee;BCCF;plain;0;E30613;FFFFFF
millwall;Millwal;FMC;plain;0;002F6C;FFFFFF
qpr;QPRR;QRP;hoops;0;0055A4;FFFFFF
preston;Preston North Endd;PEN;plain;0;FFFFFF;002F6C
swansea;Swanzee;SCCF;plain;0;FFFFFF;111111
cardiff;Cardiff Citee;CCCF;plain;0;0047AB;FFFFFF
birmingham;Birmingum;BCCF;plain;0;0047AB;FFFFFF
wigan;Wigann;WACF;stripes;0;0055A4;FFFFFF
bolton;Boltonn;BWCF;plain;0;FFFFFF;002F6C
bradford;Bradferd;BCACF;stripes;0;7A1E35;FDB813
charlton;Charltonn;CACF;plain;0;E30613;FFFFFF
sheffwed;Sheff Wensday;SWCF;stripes;0;0055A4;FFFFFF
sheffutd;Shef Yoonited;USFC;stripes;0;E30613;FFFFFF
norwich;Norwitch;NCCF;plain;0;FFD200;0A7B3E
watford;Watferd;WCF;plain;0;FFD200;111111
boro;Middlesbruff;FMC;plain;0;E30613;FFFFFF
westbrom;West Bromm;WAB;stripes;0;002F6C;FFFFFF
ipswich;Ipswitch;ITCF;plain;0;0047AB;FFFFFF
leicester;Leicester Citee;LCCF;round;0;0047AB;FFFFFF
southampton;Southamptonn;FSC;stripes;0;E30613;FFFFFF
luton;Lutonn;LTCF;plain;0;F47920;002F6C
valencia;Valenciah;VFC;plain;0;FFFFFF;111111
rayo;Rayo Vallecanno;RMV;sash;0;FFFFFF;E30613
getafe;Getafey;CGF;plain;0;0047AB;FFFFFF
alaves;Alavez;DLA;stripes;0;0055A4;FFFFFF
espanyol;Espanyoll;RCED;stripes;0;0055A4;FFFFFF
leganes;Leganess;CLD;stripes;0;0055A4;FFFFFF
laspalmas;Las Palmass;UDPL;plain;0;FFD200;0055A4
oviedo;Real Oviedoo;RVO;plain;0;0047AB;FFFFFF
elche;Elchey;CEF;hoops;0;FFFFFF;0A7B3E
levante;Levantey;LDU;halves;0;002F6C;8B1D2C
genoa;Genoah;GCCF;halves;0;8B1D2C;002F6C
udinese;Udinesey;UID;stripes;0;111111;FFFFFF
lecce;Leccey;ULS;stripes;0;FFD200;E30613
cagliari;Cagliarii;CGA;halves;0;8B1D2C;002F6C
verona;Hellas Veronah;HRV;plain;0;FFD200;002F6C
parma;Parmah;PRA;cross;0;FFFFFF;111111
sassuolo;Sassuoloo;SSA;stripes;0;0A7B3E;111111
pisa;Pisah;PCS;stripes;0;002F6C;111111
freiburg;SC Freiburgg;CSF;plain;0;111111;E30613
hoffenheim;Hoffenheimm;TGS;plain;0;0055A4;FFFFFF
wolfsburg;VfL Wolfsburgg;WBO;plain;0;65B32E;FFFFFF
gladbach;Gladbakk;BGM;round;0;FFFFFF;111111
mainz;Mainz Null-Funf;M50;plain;0;E30613;FFFFFF
unionberlin;Union Berlinn;CFU;plain;0;E30613;FFFFFF
augsburg;Augsburgg;FAC;halves;0;FFFFFF;E30613
werder;Werder Bremenn;SWV;plain;0;0A7B3E;FFFFFF
stpauli;St. Paulee;SPT;plain;0;5B3A29;FFFFFF
heidenheim;Heidenheimm;FHC;plain;0;E30613;0055A4
koln;FC Kolnn;KEO;plain;0;FFFFFF;E30613
hamburg;Hamburgg SV;HVS;round;0;FFFFFF;0055A4
nice;OGC Neese;OGNC;stripes;0;E30613;111111
lens;RC Lenz;RLC;stripes;0;FFD200;E30613
rennes;Stade Rennez;SRCF;plain;0;E30613;111111
strasbourg;Strasburgg;RCAS;plain;0;0055A4;FFFFFF
nantes;FC Nantez;FNC;plain;0;FFD200;0A7B3E
toulouse;Toulousey;TCF;plain;0;5B2C83;FFFFFF
brest;Stade Brestoiz;SB92;plain;0;E30613;FFFFFF
auxerre;AJ Auxerr;JAA;plain;0;FFFFFF;0055A4
lorient;Lorientt;FLC;plain;0;F47920;111111
lehavre;Le Havree;HCA;halves;0;6CABDD;002F6C
parisfc;Paris FCee;PCF;plain;0;002F6C;FFFFFF
seattle;Seattle Soundurz;SAE;plain;0;5D9732;0055A4
atlanta;Atlantah Utd;ALT;stripes;0;8B1D2C;111111
nycfc;NYCFCee;NCY;round;0;6CABDD;002F6C
redbulls;NY Red Bullz;RBYN;plain;0;FFFFFF;E30613
philly;Philly Unionn;PIH;plain;0;002F6C;C5A253
cincy;FC Cincinattee;CNI;plain;0;F47920;002F6C
orlando;Orlando Citee;OLR;plain;0;5B2C83;FFFFFF
toronto;Toronto FCee;TCF;plain;0;E30613;FFFFFF
montreal;CF Montreall;MLT;stripes;0;111111;0055A4
austin;Austin FCee;AXT;plain;0;00B140;111111
nashville;Nashville SCee;NHS;plain;0;FFD200;002F6C
portland;Portland Timberz;PRO;plain;0;00482B;D69A00
minnesota;Minnesoda Utd;MNI;plain;0;111111;6CABDD
stlouis;St. Louis Citee;TSL;plain;0;E30613;002F6C
shabab;Al Shababb;SBH;plain;0;FFFFFF;111111
taawoun;Al Taawounn;AAT;plain;0;FFD200;111111
fateh;Al Fatehh;FTA;plain;0;0A7B3E;FFFFFF
khaleej;Al Khaleejj;KAH;plain;0;FFD200;0A7B3E
]]

Extra.PLAYERS = [[
Santiago Gimenezz;80;SA;milan;2;s;k;7
Calvin Stengz;77;ERE;feyenoord;5;s;k;10
Quinten Timberr;79;ERE;feyenoord;5;s;k;8
Anis Hadj Moussah;76;ERE;feyenoord;4;s;k;23
Ayase Uedah;77;ERE;feyenoord;2;s;k;9
Gernot Trauneer;74;ERE;feyenoord;1;s;n;18
David Hancko;80;ERE;feyenoord;1;s;n;33
Timon Wellenreutherr;74;ERE;feyenoord;1;s;y;22
Sem Steijnn;75;ERE;feyenoord;1;s;y;14
Troy Parrottt;76;ERE;az;1;s;n;9
Sven Mijnanss;76;ERE;az;1;s;n;10
Jordy Clasie-ish;72;ERE;az;1;z;n;6
Peer Koopmeinerz;84;SA;juve;1;s;y;8
Ruben van Bommell;72;ERE;az;1;s;n;11
Kees Smitt;71;ERE;az;1;s;y;18
Michel Vlapp;72;ERE;twente;1;s;n;9
Sem Steijn Senior;62;ERE;twente;1;x;w;35
Mats Rotss;71;ERE;twente;1;s;y;19
Lars Unnerstall-ish;70;ERE;twente;1;s;y;1
Ricky van Wolfswinkell;69;ERE;twente;1;x;n;9
Noah Ohioo;70;ERE;utrecht;5;s;k;10
Yoann Cathlinee;72;ERE;utrecht;3;s;k;20
Vasilis Barkass;71;ERE;utrecht;1;s;k;1
Victor Jensenn;70;ERE;utrecht;1;s;y;8
Sydney van Hooijdonkk;68;ERE;heerenveen;1;s;n;9
Levi Smanss;66;ERE;heerenveen;1;s;n;19
Tai Abedd;68;ERE;nec;2;s;k;11
Koki Ogawaa;70;ERE;nec;2;s;k;18
Kodai Sanoo;71;ERE;nec;2;s;k;23
Bas Dostt;69;ERE;nec;1;s;y;9
Victor Edvardsenn;69;ERE;goahead;1;s;y;9
Evert Lindeboomm;66;ERE;goahead;1;s;n;10
Tobias Lauritsenn;68;ERE;sparta;1;s;y;9
Joshua Kitolanoo;69;ERE;sparta;4;s;k;10
Ricardo Pepii;77;ERE;psv;3;s;k;14
Ismael Saibarii;78;ERE;psv;3;s;k;34
Guus Tilll;78;ERE;psv;1;s;y;8
Joey Veermann;79;ERE;psv;1;s;y;23
Ivan Perisicc;79;ERE;psv;1;s;n;5;b
Walter Benitezz;79;ERE;psv;3;s;k;1
Mika Godtss;73;ERE;ajax;1;s;y;11
Kenneth Taylorr;77;ERE;ajax;1;s;y;8
Jorrel Hatoo;77;ERE;ajax;5;s;k;4
Wout Weghorstt;76;ERE;ajax;1;s;y;25
Bertrand Traoreh;74;ERE;ajax;5;s;k;10
Youri Baass;72;ERE;ajax;1;s;n;15
Ricardo Horta-ish;79;POR;braga;2;s;n;21
Roger Fernandezz;76;POR;braga;2;s;k;10
Joao Moutinhoo;72;POR;braga;2;s;n;8
Bruma-ish;73;POR;braga;4;s;k;7
Amine El Ouazzanee;72;POR;braga;3;s;k;11
Gustaf Lagerbiekk;71;POR;braga;1;s;y;6
Nuno Santoss;72;POR;guimaraes;2;s;k;10
Jota Silvah;71;POR;guimaraes;2;s;k;9
Gil Diass;70;POR;famalicao;2;s;n;10
Cristian Bestee;70;POR;rioave;3;s;k;8
Alejandro Marquess;69;POR;estoril;2;s;k;9
Pedro Goncalvezz;80;POR;sporting;2;s;n;8
Viktor Gyokerezz;84;POR;sporting;1;s;n;9
Francisco Trincaoo;80;POR;sporting;2;s;k;17
Morten Hjulmandd;81;POR;sporting;1;s;n;42
Hidemasa Moritaa;77;POR;sporting;2;s;k;5
Ousmane Diomandee;80;POR;sporting;5;s;k;26
Maximiliano Araujoo;76;POR;sporting;2;s;k;20
Geny Catamoo;74;POR;sporting;5;s;k;10
Vangelis Pavlidiss;80;POR;benfica;1;s;k;14
Orkun Kokcuu;80;POR;benfica;1;s;k;10
Fredrik Aursness;77;POR;benfica;1;s;y;8
Nicolas Otamendii;78;POR;benfica;2;s;k;30;b
Antonio Silvaa;79;POR;benfica;2;s;n;4
Anatoliy Trubinn;79;POR;benfica;1;s;n;1
Samu Aghehowahh;79;POR;porto;5;s;k;9
Rodrigo Moraa;77;POR;porto;2;s;k;86
Alan Varelaa;78;POR;porto;2;s;k;22
Pepe Portoo;72;POR;porto;3;s;k;11
Victor Froholdtt;76;POR;porto;1;s;y;8
Mauro Icardee;80;TUR;galata;2;s;k;9;b
Victor Osimhenn;86;TUR;galata;5;s;y;45
Baris Alper Yilmazz;79;TUR;galata;2;s;k;53
Leroy Saneh;82;TUR;galata;4;s;k;10
Lucas Torreiraa;79;TUR;galata;2;l;k;34
Davinson Sanchezz;79;TUR;galata;5;s;k;6
Fernando Muslera-ish;75;TUR;galata;2;s;k;1
Yunus Akgunn;75;TUR;galata;2;s;k;11
Edin Dzekko;78;TUR;fener;1;s;k;9;b
Youssef En-Nesyrii;78;TUR;fener;3;s;k;19
Fred-ish;77;TUR;fener;3;s;k;35
Sebastian Szymanskii;79;TUR;fener;1;s;y;53
Dusan Tadicc;80;TUR;fener;1;s;n;10;b
Milan Skriniarr;80;TUR;fener;1;s;n;37
Ederson Moraez;85;TUR;fener;3;z;k;31
Kerem Akturkogluu;79;TUR;fener;2;s;k;9
Rafa Silvah;79;TUR;besiktas;2;s;k;27
Orkun Kokcu Junior;64;TUR;besiktas;1;s;k;88
Gedson Fernandess;77;TUR;besiktas;4;s;k;83
Ernest Muciii;75;TUR;besiktas;1;s;k;10
Paul Onuachuu;75;TUR;trabzon;5;s;k;30
Edin Visca-ish;71;TUR;trabzon;1;s;k;7
Krzysztof Piatekk;73;TUR;basaksehir;1;s;n;9
Davie Selkee;68;TUR;basaksehir;1;s;n;27
Marius Mouandilmadjee;70;TUR;samsun;5;s;k;9
Romulo Cardosoo;66;TUR;goztepe;3;s;k;10
Lawrence Shankland-ish;72;SCO;hearts;1;s;n;9
Blair Spittall;68;SCO;hearts;1;s;n;14
Craig Gordonn;71;SCO;hearts;1;x;n;1
Martin Boylee;69;SCO;hibs;1;s;n;10
Kieron Bowiee;67;SCO;hibs;1;s;n;9
Nicky Devlinn;66;SCO;aberdeen;1;s;n;2
Kevin Nisbett;68;SCO;aberdeen;1;s;n;9
Duk-ish;70;SCO;aberdeen;5;s;k;11
Tony Watt-ish;64;SCO;motherwell;1;s;k;32
Glenn Middletonn;66;SCO;dundeeutd;1;s;n;7
Kyle Vassellh;66;SCO;kilmarnock;3;s;k;9
Toyosi Olusanyaa;64;SCO;stmirren;5;s;k;9
Kyogo Furuhashii;78;SCO;celtic;2;s;k;8
Callum McGreggorr;79;SCO;celtic;1;s;n;42
Reo Hatatee;77;SCO;celtic;2;s;k;41
Daizen Maedaa;79;SCO;celtic;2;s;k;38
Cameron Carter-Vickerzz;76;SCO;celtic;3;s;k;20
Kasper Schmeichell;76;SCO;celtic;1;s;y;1
Arne Engelss;74;SCO;celtic;1;s;y;27
James Tavernierr;76;SCO;rangers;1;s;n;2
Hamza Igamanee;74;SCO;rangers;3;s;k;29
Cyriel Dessers-ish;74;SCO;rangers;5;s;k;9
Nicolas Raskinn;74;SCO;rangers;1;s;n;43
Jack Butlandd;76;SCO;rangers;1;s;n;1
Vitor Robocopp;78;BRA;palmeiras;3;s;k;9
Raphael Veigah;80;BRA;palmeiras;2;s;k;23
Gustavo Gomezz;79;BRA;palmeiras;2;s;k;15
Weverton-ish;78;BRA;palmeiras;3;s;k;21
Ze Rafaell;75;BRA;palmeiras;2;s;k;8
Flaco Lopezz;77;BRA;palmeiras;2;s;k;42
Lucas Moura-ish;77;BRA;saopaulo;3;s;k;7
Jonathan Calleriii;76;BRA;saopaulo;2;s;k;9
Rafinha Veloso;70;BRA;saopaulo;2;s;k;13
Luciano Netoo;74;BRA;saopaulo;3;s;k;10
Igor Jesuss;75;BRA;botafogo;5;s;k;99
Luiz Henriquee;77;BRA;botafogo;4;s;k;7
Marlon Freitass;76;BRA;botafogo;3;s;k;17
Savarinoo;77;BRA;botafogo;3;s;k;10
Alex Telless;76;BRA;botafogo;2;s;k;13
Arthur Cabraal;73;BRA;gremio;3;s;k;12
Martin Braithwaite-ish;75;BRA;gremio;3;s;k;22
Franco Cristaldoo;74;BRA;gremio;2;s;k;10
Alan Patrickk;77;BRA;internacional;2;s;k;10
Enner Valenciah;76;BRA;internacional;5;s;k;13
Rafael Borreh;76;BRA;internacional;2;s;k;19
Hulkk;78;BRA;atleticomg;3;x;k;7;b
Gustavo Scarpah;77;BRA;atleticomg;2;s;n;6
Deyverson-ish;71;BRA;atleticomg;5;a;k;9
Phillipe Coutinhoo;77;BRA;vasco;2;s;k;11
Pablo Vegettii;74;BRA;vasco;2;s;k;99
Dimitri Payett;75;BRA;vasco;1;x;n;10
Everton Ribeiroo;74;BRA;bahia;2;s;k;10
Pedro Guilhermee;80;BRA;flamengo;2;s;k;9
Giorgian de Arrascaetaa;82;BRA;flamengo;2;s;n;10
Gerson-ish;80;BRA;flamengo;3;s;k;8
Bruno Henriquee;78;BRA;flamengo;3;x;k;27
Leo Pereiraa;77;BRA;flamengo;2;s;k;4
Jorginho Frelloo;79;BRA;flamengo;2;s;n;21
Memphis Depayy;80;BRA;corinthians;4;x;k;10;b
Yuri Albertoo;74;BRA;corinthians;3;s;k;9
Rodrigo Garroo;76;BRA;corinthians;2;s;k;10
German Canoo;76;BRA;fluminense;2;x;w;14;b
Ganso Paulo;75;BRA;fluminense;3;s;k;10
Matheus Pereiraa;79;BRA;cruzeiro;3;s;k;10
Kaio Jorgee;74;BRA;cruzeiro;3;s;k;19
Miguel Borjah;77;ARG;river;5;s;k;9
Franco Armanii;76;ARG;river;2;s;n;1
Enzo Perezz;76;ARG;river;2;s;k;24
Manuel Lanziniii;76;ARG;river;2;s;n;10
Facundo Colidioo;75;ARG;river;2;s;k;11
Gonzalo Montiell;77;ARG;river;2;s;k;29
Edinson Cavanii;77;ARG;boca;2;l;k;10;b
Ander Herreraa;76;ARG;boca;1;s;k;21;b
Sergio Romeroo;74;ARG;boca;2;s;k;1
Miguel Merentiell;75;ARG;boca;2;s;k;16
Adrian Martinezz;75;ARG;racing;2;s;k;9
Juan Fernando Quinteroo;77;ARG;racing;3;s;k;10
Gabriel Arias-ish;75;ARG;racing;2;s;k;21
Santiago Sosah;72;ARG;racing;2;s;n;14
Gabriel Avalloss;70;ARG;independiente;2;s;k;9
Felipe Loyolah;71;ARG;independiente;2;s;k;23
Ivan Leguizamonn;68;ARG;sanlorenzo;2;s;k;10
Guido Carrilloo;72;ARG;estudiantes;2;s;k;9
Jose Sosah;73;ARG;estudiantes;2;s;k;7
Braian Romeroo;71;ARG;velez;2;s;k;9
Claudio Aquinoo;72;ARG;velez;2;s;k;10
Ruben Bottah;69;ARG;talleres;2;s;k;10
Angel Di Mariah;82;ARG;rosario;2;s;k;11
Ever Banegah;70;ARG;rosario;2;s;k;10
Alejandro Zendejass;76;MEX;america;2;s;k;10
Henry Martinn;76;MEX;america;2;s;k;21
Alvaro Fidalgoo;76;MEX;america;1;s;k;8
Brian Rodriguezz;76;MEX;america;2;s;k;7
Andre-Pierre Gignacc;77;MEX;tigres;3;s;k;10;b
Juan Brunettah;76;MEX;tigres;2;s;k;11
Nahuel Guzmann;77;MEX;tigres;2;l;k;1
Angel Sepulvedah;73;MEX;cruzazul;2;s;k;9
Kevin Mierr;76;MEX;cruzazul;3;s;k;1
Lorenzo Faravellii;74;MEX;cruzazul;1;s;n;6
Guillermo Martinezz;70;MEX;pumas;2;s;k;9
Alexis Vegah;74;MEX;toluca;2;s;k;10
Paulinho Toluca;76;MEX;toluca;3;s;k;26
Salomon Rondonn;73;MEX;pachuca;5;x;k;23
Sergio Canaless;77;MEX;monterrey;1;s;n;10
Lucas Ocamposs;77;MEX;monterrey;2;l;k;11
German Berterame-ish;75;MEX;monterrey;2;s;k;7
Roberto Alvaradoo;76;MEX;chivas;2;s;k;25
Javier Hernandezz;72;MEX;chivas;2;s;k;14
Jesse Lingardd;74;ASI;seoul;3;s;k;10
Song Min-kyuu;72;ASI;jeonbuk;2;s;k;10
Lee Seung-woo-ish;70;ASI;jeonbuk;2;s;k;10
Jo Hyeon-wooo;72;ASI;ulsan;2;s;k;21
Um Won-sangg;70;ASI;ulsan;2;s;k;11
Yuya Osakoo;71;ASI;kobe;2;s;k;10
Yoshinori Mutoo;70;ASI;kobe;2;s;k;11
Anderson Lopess;72;ASI;yokohama;3;s;k;10
Yasuto Wakizakaa;71;ASI;kawasaki;2;s;k;14
Shusaku Nishikawaa;69;ASI;urawa;2;s;k;1
Takuya Kidaa;66;ASI;kashima;2;s;k;6
Leo Ceara-ish;72;ASI;kashima;3;s;k;9
Mathew Leckiee;68;ASI;melbcity;1;s;n;7
Andrew Nabboutt;67;ASI;melbcity;1;s;k;9
Joe Lolley-ish;68;ASI;sydney;1;s;n;10
Kosta Barbaroussess;69;ASI;wellington;1;s;k;9
Oscar dos Santoss;74;ASI;shanghaiport;3;s;k;8
Supachok Sarachatt;68;ASI;buriram;2;s;k;19
Kasper Hogh-ish;74;NOR;bodo;1;s;y;9
Patrick Bergg;74;NOR;bodo;1;s;y;7
Ulrik Saltnesss;71;NOR;bodo;1;s;y;14
Jens Petter Haugee;75;NOR;bodo;1;s;y;10
Nikita Haikinn;72;NOR;bodo;1;s;n;12
Magnus Wolff Eikremm;70;NOR;molde;1;s;y;7
Ola Brynhildsenn;68;NOR;molde;1;s;y;9
Ole Selnaess;69;NOR;rosenborg;1;s;y;8
Markus Henriksenn;66;NOR;rosenborg;1;s;y;10
Isaac Kiese Thelinn;70;NOR;malmo;5;s;k;9
Anders Christiansenn;72;NOR;malmo;1;s;y;10
Mohamed Elyounoussiii;73;NOR;fck;3;s;k;10
Jordan Larssonn;74;NOR;fck;1;s;n;11
Kamil Grabarah;71;NOR;fck;1;s;n;1
Aral Simsirr;73;NOR;midtjylland;1;s;k;10
Franculinoo;73;NOR;midtjylland;5;s;k;9
Elias Achouri-ish;71;NOR;fck;3;s;k;30
Nicolai Vallyss;70;NOR;brondby;1;s;y;9
Tobias Gulliksenn;64;NOR;djurgarden;1;s;y;11
Topi Keskinenn;65;NOR;hjk;1;s;y;8
Hans Vanakenn;76;EUR;brugge;1;s;y;20
Christos Tzolisss;77;EUR;brugge;1;s;k;8
Raphael Onyedikah;76;EUR;brugge;5;s;k;15
Simon Mignolett;76;EUR;brugge;1;s;n;22
Ferran Jutglah;72;EUR;brugge;1;s;k;9
Yari Verschaerenn;74;EUR;anderlecht;1;s;y;10
Kasper Dolbergg;74;EUR;anderlecht;1;s;y;12
Tolu Arokodaree;73;EUR;genk;5;s;k;99
Bryan Heynenn;71;EUR;genk;1;s;n;8
Mohamed Amoura-ish;72;EUR;union;3;s;k;9
Anthony Moriss;70;EUR;union;1;s;n;49
Karim Onisiwoo;70;EUR;salzburg;5;x;k;9
Oscar Gloukhh;74;EUR;salzburg;1;s;n;30
Mika Biereth-ish;74;EUR;sturm;1;s;y;9
Otar Kiteishvilii;72;EUR;sturm;1;s;k;10
Kastriot Imeriii;71;EUR;youngboys;1;s;k;10
Cedric Itten-ish;69;EUR;youngboys;1;s;n;9
Xherdan Shaqiriii;76;EUR;basel;2;s;k;10
Kevin Carlos-ish;70;EUR;basel;4;s;k;9
Ayoub El Kaabii;77;EUR;olympiacos;3;s;k;9
Chiquinhoo;74;EUR;olympiacos;3;s;k;22
Gelson Martinss;74;EUR;olympiacos;5;s;k;10
Fotis Ioannidiss;72;EUR;panathinaikos;1;s;k;7
Tete-ish;73;EUR;panathinaikos;3;s;k;7
Fedor Chalovv;72;EUR;paok;1;s;n;14
Andrija Zivkovicc;74;EUR;paok;1;s;k;14
Levi Garciaa;73;EUR;aek;5;s;k;10
Lukas Provodd;74;EUR;slavia;1;s;n;17
Tomas Holess;72;EUR;slavia;1;s;n;3
Veljko Birmancevicc;72;EUR;spartap;1;s;k;10
Bruno Petkovicc;73;EUR;dinamoz;1;x;k;9
Martin Baturinaa;77;EUR;dinamoz;1;s;n;10
Marko Livajah;72;EUR;hajduk;1;s;k;10
Ivan Perisic Senior;58;EUR;hajduk;1;x;w;44
Cherif Ndiayee;71;EUR;redstar;5;s;k;9
Mirko Ivanicc;72;EUR;redstar;1;s;n;4
Aleksandar Mitrovic-lite;66;EUR;partizan;1;s;k;45
Marc Gualll;70;EUR;legia;1;s;n;28
Josue Pescoco;70;EUR;legia;2;s;k;27
Georgiy Sudakovv;77;EUR;shakhtar;1;s;n;10
Danylo Sikann;71;EUR;shakhtar;1;s;n;14
Vladyslav Vanatt;72;EUR;dynamokyiv;1;s;n;10
Barnabas Varga-ish;72;EUR;ferencvaros;1;s;n;19
Kiril Despodovv;70;EUR;ludogorets;1;s;k;9
Juninho Qarabag;70;EUR;qarabag;3;s;k;9
Dor Peretzz;68;EUR;maccabi;1;s;k;10
Paul Mullinn;73;EFL;wrexham;1;s;n;10
Ollie Palmerr;66;NON;dagenham;1;s;n;9
Kieffer Mooree;70;EFL;wrexham;1;x;n;19
Sam Smith Wrexham;69;EFL;wrexham;1;s;n;9
Elliot Lee-ish;68;EFL;wrexham;1;s;n;8
Arthur Okonkwoo;67;EFL;wrexham;5;s;k;1
Jayden Fevrierr;60;NON;stockport;5;s;k;8
Louie Barryy;68;EFL;stockport;3;s;k;10
Kyle Wootton-ish;64;EFL;stockport;3;s;k;19
Rhys Hughes Barnet;52;NON;barnet;1;s;n;9
Nik Tzanevv;54;NON;barnet;1;s;y;1
Dipo Akinyemii;56;NON;yorkcity;5;s;k;9
Ollie Pearcee;53;NON;yorkcity;1;s;n;10
Paul Benson-ish;50;NON;boreham;1;x;n;9
Matty Hancockk;47;NON;altrincham;1;s;n;6
Florent Hoti-ish;51;NON;halifax;1;s;k;10
Will Grigg-ish;62;EFL;chesterfield;1;s;n;9
Armando Dobraa;63;EFL;chesterfield;1;s;k;10
Macaulay Langstaffe;65;EFL;notts;1;s;n;9
Jodi Jonesss;64;EFL;notts;1;s;n;10
Emmanuel Dieseruvwee;48;NON;hartlepool;5;s;k;9
Joe Grey-ish;45;NON;hartlepool;1;s;n;7
Gus Scott-Morriss;46;NON;southend;1;s;n;9
Jack Dunnn;44;NON;southend;1;s;n;11
Michael Obafemii;66;EFL;plymouth;5;s;k;9
Morgan Whittaker-ish;72;EFL;plymouth;1;s;n;10
Colby Bishopp;70;EFL;portsmouth;1;s;n;9
Callum Lang-ish;68;EFL;portsmouth;1;s;n;10
Mark Harrisss;67;EFL;oxford;1;s;n;9
Cameron Brannagann;67;EFL;oxford;1;s;n;8
Jerry Yatess;68;EFL;derby;1;s;n;9
Kenzo Goudmijnn;66;EFL;derby;3;s;k;10
Sammie Szmodicss;72;EFL;blackburn;1;s;n;8
Tyrhys Dolann;70;EFL;blackburn;5;s;k;10
Million Manhoeff;69;EFL;stoke;5;s;k;7
Lewis Baker-ish;68;EFL;stoke;1;s;n;8
Abu Kamaraa;68;EFL;hull;5;s;k;7
Joe Gelhardtt;69;EFL;hull;1;s;n;11
Haji Wrightt;73;EFL;coventry;5;s;k;11
Ellis Simmss;71;EFL;coventry;5;s;k;9
Jack Rudonii;72;EFL;coventry;1;s;n;5
Scott Twinee;70;EFL;bristol;1;s;n;23
Anis Mehmetii;71;EFL;bristol;3;s;k;10
Mihailo Ivanovicc;67;EFL;millwall;1;s;n;9
Femi Azeezz;67;EFL;millwall;5;s;k;10
Ilias Chairr;70;EFL;qpr;3;s;k;10
Emil Riis Jakobsenn;68;EFL;preston;1;s;y;19
Liam Cullen-ish;67;EFL;swansea;1;s;n;20
Zan Vipotnikk;67;EFL;swansea;1;s;n;9
Jay Stansfieldd;72;EFL;birmingham;1;s;n;28
Alfie Mayy;68;EFL;birmingham;1;s;n;9
Thelo Aaszn;61;EFL;wigan;1;s;y;10
Dion Charlesss;64;EFL;bolton;3;s;k;10
Andy Cookk;63;EFL;bradford;1;x;n;9
Miles Leaburnn;64;EFL;charlton;5;s;k;9
Josh Windass-ish;70;EFL;sheffwed;1;s;n;11
Barry Bannann;71;EFL;sheffwed;1;s;n;10
Gustavo Hamerr;72;EFL;sheffutd;1;s;n;8
Tyrese Campbel;69;EFL;sheffutd;5;s;k;9
Borja Sainzz;71;EFL;norwich;2;s;k;7
Josh Sargentt;74;EFL;norwich;1;s;g;9
Vakoun Bayoo;66;EFL;watford;5;s;k;19
Imran Louzaa;69;EFL;watford;3;s;k;6
Tommy Conwayy;70;EFL;boro;1;s;n;9
Hayden Hackneyy;72;EFL;boro;1;s;n;7
Josh Maja-ish;71;EFL;westbrom;5;s;k;9
Tom Fellowss;71;EFL;westbrom;1;s;n;10
Liam Delapp;77;PL;chelsea;1;s;n;9
Omari Hutchinsonn;74;EFL;ipswich;3;s;k;20
Leif Davis-ish;74;EFL;ipswich;1;s;n;3
Stephy Mavididii;73;EFL;leicester;5;s;k;10
Adam Armstrongg;72;EFL;southampton;1;s;n;9
Tyler Dibblingg;74;EFL;southampton;1;s;n;33
Carlton Morriss;69;EFL;luton;5;s;k;9
Jordan Clarkk;68;EFL;luton;1;s;n;18
Hugo Duroo;77;LL;valencia;2;s;k;9
Javi Guerraa;76;LL;valencia;2;s;k;8
Jose Gayaa;78;LL;valencia;1;s;n;14
Giorgi Mamardashviliii;81;LL;valencia;1;s;n;25
Isi Palazonn;77;LL;rayo;2;s;k;7
Jorge de Fruttoss;75;LL;rayo;2;s;k;19
Augusto Batallaa;77;LL;rayo;2;s;k;13
Borja Mayorall;76;LL;getafe;2;s;k;19
Mauro Arambarrii;75;LL;getafe;2;s;k;8
David Soriaa;77;LL;getafe;2;s;k;13
Kike Garciaa;73;LL;alaves;2;s;k;15
Carlos Vicentee;74;LL;alaves;2;s;k;7
Javi Puado-ish;76;LL;espanyol;2;s;k;7
Joan Garciaa;80;LL;espanyol;2;s;n;13
Dani Raba-ish;71;LL;leganes;2;s;k;11
Sandro Ramirezz;72;LL;laspalmas;2;s;k;9
Santi Cazorlah;73;LL;oviedo;1;x;n;8
Salomon Rondon Oviedo;69;LL;oviedo;5;x;k;23
Rafa Mir-ish;72;LL;elche;2;s;k;9
Roger Brugue-ish;68;LL;levante;2;s;k;7
Junior Messiass;76;SA;genoa;3;s;k;10
Morten Thorsbyy;74;SA;genoa;1;s;y;2
Lorenzo Lucca-ish;76;SA;udinese;1;s;n;17
Jaka Bijoll;77;SA;udinese;1;s;n;29
Florian Thauvinn;76;SA;udinese;1;s;n;10
Nikola Krstovicc;75;SA;lecce;1;s;k;9
Wladimiro Falconee;72;SA;lecce;1;s;n;30
Leonardo Pavolettii;68;SA;cagliari;1;x;n;30
Gianluca Gaetanoo;74;SA;cagliari;1;s;n;70
Darko Lazovicc;72;SA;verona;1;s;n;8
Casper Tengstedtt;72;SA;verona;1;s;y;11
Dennis Manh;75;SA;parma;3;s;k;98
Adrian Bernabee;76;SA;parma;2;s;k;10
Domenico Berardii;80;SA;sassuolo;2;s;k;10
Armand Laurientee;77;SA;sassuolo;3;s;k;45
Andrea Pinamontii;75;SA;sassuolo;1;s;n;9
Matteo Tramonii;71;SA;pisa;1;s;n;23
Vincenzo Grifoo;78;BL;freiburg;1;s;n;32
Ritsu Doann;79;BL;freiburg;2;s;k;42
Christian Gunterr;76;BL;freiburg;1;s;y;30
Andrej Kramaricc;78;BL;hoffenheim;1;s;n;27
Anton Stachh;76;BL;hoffenheim;1;s;n;16
Tiago Tomas-ish;73;BL;wolfsburg;3;s;k;19
Maximilian Arnoldd;77;BL;wolfsburg;1;s;n;27
Mohamed Amouraa;78;BL;wolfsburg;3;s;k;9
Tim Kleindienstt;78;BL;gladbach;1;s;n;11
Franck Honoratt;77;BL;gladbach;5;s;k;9
Kevin Stogerr;76;BL;gladbach;1;s;n;7
Jonathan Burkardt;78;BL;mainz;1;s;n;29
Nadiem Amirii;76;BL;mainz;3;s;k;10
Robin Zentnerr;74;BL;mainz;1;s;n;27
Benedict Hollerbachh;72;BL;unionberlin;1;s;n;9
Rani Khediraa;74;BL;unionberlin;3;s;k;8
Alexis Claudee-Maurice;75;BL;augsburg;5;s;k;7
Marvin Duckschh;76;BL;werder;1;s;n;7
Jens Stagee;77;BL;werder;1;s;y;6
Romano Schmidd;74;BL;werder;1;s;n;20
Jackson Irvinee;72;BL;stpauli;1;l;g;7;b
Eric Smith-ish;72;BL;stpauli;1;s;y;8
Marvin Pieringer;68;BL;heidenheim;1;s;n;18
Jan Thielmannn;71;BL;koln;1;s;n;29
Linton Mainaa;72;BL;koln;5;s;k;37
Jean-Luc Dompee;72;BL;hamburg;5;s;k;7
Ransford Konigsdorfferr;72;BL;hamburg;5;s;k;11
Evann Guessandd;77;L1;nice;5;s;k;29
Terem Moffii;76;L1;nice;5;s;k;9
Gaetan Laborde-ish;74;L1;nice;1;s;n;24
Florian Sotocaa;75;L1;lens;1;s;n;7
Neil El Aynaouii;76;L1;lens;3;s;k;23
Brice Samba-ish;80;L1;lens;5;s;k;30
Arnaud Kalimuendoo;78;L1;rennes;5;s;k;9
Ludovic Blass;77;L1;rennes;1;s;n;11
Brahim Diarra-ish;70;L1;rennes;5;s;k;27
Emanuel Emeghaa;76;L1;strasbourg;5;s;k;10
Dilane Bakwaa;76;L1;strasbourg;5;s;k;26
Mostafa Mohamedd;73;L1;nantes;3;s;k;31
Moses Simonn;74;L1;nantes;5;s;k;27
Zakaria Aboukhlall;75;L1;toulouse;3;s;k;10
Thijs Dallingaa;75;L1;toulouse;1;s;y;27
Romain Del Castilloo;74;L1;brest;2;s;k;10
Ludovic Ajorquee;75;L1;brest;1;s;n;19
Lassine Sinayokoo;70;L1;auxerre;5;s;k;11
Gaetan Perrinn;71;L1;auxerre;1;s;n;10
Pablo Pagis-ish;68;L1;lorient;1;s;n;11
Abdoulaye Toure Havre;68;L1;lehavre;5;s;k;94
Jean-Philippe Krasso-ish;70;L1;parisfc;5;s;k;17
Albert Rusnakk;75;MLS;seattle;1;s;n;11
Cristian Rold-ish;72;MLS;seattle;2;s;k;7
Miguel Almironn;76;MLS;atlanta;2;s;k;10
Emmanuel Latte Lathh;74;MLS;atlanta;5;s;k;19
Santiago Rodriguezz;74;MLS;nycfc;2;s;k;10
Alonso Martinezz;72;MLS;nycfc;2;s;k;16
Emil Forsbergg;75;MLS;redbulls;1;s;y;10
Lewis Morgann;72;MLS;redbulls;1;s;n;9
Dani Gazdagg;73;MLS;philly;1;s;n;10
Tai Barribeauu;71;MLS;philly;5;s;k;19
Luciano Acostah;76;MLS;cincy;2;s;k;10
Evander-ish;76;MLS;cincy;3;s;k;10
Kevin Denkeyy;74;MLS;cincy;5;s;k;9
Martin Ojedaa;73;MLS;orlando;2;s;k;11
Luis Murielh;73;MLS;orlando;3;s;k;9
Federico Bernardeschii;74;MLS;toronto;1;s;n;10
Lorenzo Insignee;72;MLS;toronto;2;s;k;24
Prince Owusuu;68;MLS;montreal;5;s;k;99
Sebastian Driussii;74;MLS;austin;2;s;k;7
Sam Surridgee;72;MLS;nashville;1;s;n;9
David Ayalah;74;MLS;portland;2;s;k;24
Felipe Mora-ish;70;MLS;portland;2;s;k;9
Kelvin Yeboahh;70;MLS;minnesota;5;s;k;9
Robin Lodd;72;MLS;minnesota;1;s;y;8
Joao Klauss;70;MLS;stlouis;3;s;k;9
Eduard Lowenn;72;MLS;stlouis;1;s;n;10
Yannick Carrascoo;80;SPL;shabab;3;s;k;10
Abderrazak Hamdallahh;76;SPL;shabab;3;s;k;9
Leandre Tawambaa;71;SPL;taawoun;5;s;k;9
Mourad Batnaa;71;SPL;fateh;3;s;k;10
Joshua King-ish;70;SPL;khaleej;5;s;k;7
Georgios Masourass;74;SPL;khaleej;1;s;k;7
Bobby Zamorah;68;LEG;england;1;s;n;25
Jay-Jay Okochaa;88;LEG;nigeria;5;s;k;10
Kanu Nwankwoo;84;LEG;nigeria;5;x;k;25
Hristo Stoichkovv;89;LEG;bulgaria;1;s;n;8
Gheorghe Hagii;89;LEG;romania;1;s;n;10
Carlos Valderramah;86;LEG;colombia;2;a;y;10
Rene Higuitah;80;LEG;colombia;2;l;k;1
Faustino Asprillaa;84;LEG;colombia;4;s;k;11
Jose Luis Chilavertt;82;LEG;paraguay;2;s;k;1
Nwankwo Kanu Jr;62;LEG;nigeria;5;z;k;4
Abedi Pelee;84;LEG;ghana;5;s;k;10
Matt Le Tissierr;84;LEG;england;1;s;y;7
Paolo Di Canioo;83;LEG;italy;1;x;n;10
Juninho Pernambucanoo;86;LEG;brazil;3;s;k;8
Pablo Aimarr;85;LEG;argentina;2;l;n;10
Hidetoshi Nakataa;83;LEG;japan;2;s;y;7
Ryan Giggz;87;LEG;wales;1;s;k;11
Gareth Balee;88;LEG;wales;1;m;n;11;b
Robbie Keanee;82;LEG;ireland;1;s;n;10
Peter Schmeichell;89;LEG;denmark;1;s;y;1
Michael Laudrupp;90;LEG;denmark;1;s;n;10
Davor Sukerr;85;LEG;croatia;1;s;k;9
Zvonimir Bobann;84;LEG;croatia;1;s;k;10
Dejan Savicevicc;85;LEG;croatia;1;s;k;10
Tomas Rosickyy;83;LEG;czech;1;s;n;10
Pavel Nedvedd;90;LEG;czech;1;l;y;11
Andriy Shevchenkoo;90;LEG;ukraine;1;s;n;7
Oleg Blokhinn;86;LEG;ussr;1;s;n;11
Henrik Larssonn;86;LEG;sweden;3;a;k;7
Ruud Gullitt;90;LEG;netherlands;4;l;k;10
Dennis Bergkampp;90;LEG;netherlands;1;s;y;10
Marco van Bastenn;91;LEG;netherlands;1;s;y;9
Jaap Stamm;87;LEG;netherlands;1;x;n;6
Clarence Seedorff;87;LEG;netherlands;4;s;k;10
Gianfranco Zolah;86;LEG;italy;1;s;k;25
Roberto Baggioo;92;LEG;italy;1;l;k;10
Franco Baresii;91;LEG;italy;1;s;n;6
Fabio Cannavaroo;89;LEG;italy;1;s;k;5
Alessandro Nestah;89;LEG;italy;1;l;k;13
Gabriel Batistutah;90;LEG;argentina;2;l;y;9
Hernan Crespoo;86;LEG;argentina;2;s;k;9
Juan Sebastian Veronn;85;LEG;argentina;2;x;k;11
Javier Zanettii;88;LEG;argentina;2;s;k;4
Claudio Caniggiah;84;LEG;argentina;2;l;y;7
Romarioo;91;LEG;brazil;3;s;k;11
Rivaldoo;90;LEG;brazil;3;s;k;10
Kaka-ish;90;LEG;brazil;2;s;n;22
Roberto Carlosz;89;LEG;brazil;4;x;k;3
Zico-ish;90;LEG;brazil;2;c;k;10
Eric Cantonaa;89;LEG;france;1;s;k;7
Thierry Henreee;92;LEG;france;5;x;k;14
Michel Platinii;92;LEG;france;1;c;n;10
Robert Piress;87;LEG;france;1;l;n;7
Patrick Vieiraa;89;LEG;france;5;x;k;4
Claude Makelelee;86;LEG;france;5;x;k;4
Jean-Pierre Papinn;87;LEG;france;1;s;n;9
David Ginolah;84;LEG;france;2;l;k;14
Paul Gascoignee;88;LEG;england;1;s;y;8
Alan Shearerr;89;LEG;england;1;s;n;9
Steven Gerrardd;89;LEG;england;1;s;n;8
Frank Lampardd;88;LEG;england;1;s;n;8
Paul Scholess;88;LEG;england;1;s;g;18
Gary Linekerr;86;LEG;england;1;s;n;10
Bobby Mooree;90;LEG;england;1;s;y;6
Kenny Dalglishh;89;LEG;england;1;s;n;7
Lothar Matthauss;91;LEG;germany;1;s;n;10
Gerd Mullerr;92;LEG;germany;1;s;k;13
Jurgen Klinsmannn;88;LEG;germany;1;s;y;18
Oliver Kahnn;89;LEG;germany;1;s;y;1
Michael Ballackk;87;LEG;germany;1;s;n;13
Miroslav Klosee;87;LEG;germany;1;s;n;11
Karl-Heinz Rummeniggee;89;LEG;germany;1;c;n;11
Paolo Maldinii;92;LEG;italy;1;l;n;3
Andrea Pirloh;90;LEG;italy;1;l;k;21;b
Francesco Tottii;90;LEG;italy;1;s;n;10
Alessandro Del Pieroo;90;LEG;italy;1;s;k;10
Gianluigi Buffonn;91;LEG;italy;1;s;k;1
Raul Gonzalezz;88;LEG;spain;2;s;k;7
Xavi Hernandezz;91;LEG;spain;2;x;k;6
Carles Puyoll;88;LEG;spain;2;c;n;5
Iker Casillass;89;LEG;spain;2;s;k;1
Luis Figoo;90;LEG;portugal;2;s;k;7
Rui Costah;88;LEG;portugal;2;l;k;10
Eusebioo;92;LEG;portugal;5;s;k;10
Ferenc Puskass;93;LEG;hungary;1;s;k;10
George Weahh;89;LEG;liberia;5;s;k;9
Samuel Eto-oh;89;LEG;cameroon;5;s;k;9
Didier Drogbah;89;LEG;ivorycoast;5;s;k;11
Yaya Toureh;88;LEG;ivorycoast;5;x;k;42
El Hadji Dioufff;80;LEG;senegal;5;s;k;11
Michael Essienn;85;LEG;ghana;5;s;k;5
Hong Myung-boo;80;LEG;korea;2;s;k;20
Shunsuke Nakamuraa;82;LEG;japan;2;s;k;10
Mark Viduka-ish;82;LEG;australia;1;s;n;9
Ian Rushh;87;LEG;wales;1;s;n;9;b
Brian Laudrupp;86;LEG;denmark;1;s;y;11
Zlatan Ibrahimovicc;91;LEG;sweden;1;l;k;10
Hakan Sukurr;84;LEG;spain;1;s;n;9
Rustu Recberr;82;LEG;spain;1;l;k;1
Gica Popescuu;82;LEG;romania;1;s;n;6
Igor Belanovv;83;LEG;ussr;1;s;n;9
Andrei Kanchelskiss;80;LEG;ussr;1;s;n;7
Freddie Ljungbergg;83;LEG;sweden;1;m;g;8
Jari Litmanenn;86;LEG;sweden;1;s;n;10
Nwankwo Okocha Sunday;45;SUN;orange;5;s;k;10
Big Dave From Work;38;SUN;orange;1;x;n;5
Dennis the Postman;35;SUN;green;1;s;w;3
Gary Two Pints;33;SUN;purple;1;s;n;9
Kebab Shop Kev;31;SUN;maroon;2;s;k;7
Uncle Terry;29;SUN;grey;1;x;w;1
Tall Tom;40;SUN;teal;1;s;y;6
Little Lenny;37;SUN;yellow;1;s;g;11
Steve No-Shinpads;34;SUN;orange;1;z;n;2
Hungover Harry II;30;SUN;green;1;s;n;8
Sweeper Sid;42;SUN;purple;1;x;w;4
Goalhanger Graham;39;SUN;teal;1;s;n;9
Vinnie the Van Man;36;SUN;grey;1;z;k;14
Dads Army Dougie;27;SUN;maroon;1;x;w;12
Lanky Luke;41;SUN;yellow;1;s;y;19
Toe-Poke Tony;32;SUN;orange;2;s;k;17
Barry Bucket Hands;28;SUN;green;1;s;n;1
Warm-Up Wayne II;33;SUN;purple;1;s;n;22
Mr Late Tackle;35;SUN;teal;1;z;n;5
Mick the Ref's Mate;31;SUN;grey;1;s;w;15
Shinpad Shane II;30;SUN;yellow;1;s;n;13
Pub Quiz Pete;34;SUN;maroon;1;s;n;20
Offside Owen;38;SUN;orange;1;s;y;11
Dodgy Knee Derek;29;SUN;green;1;x;w;6
Big Sam's Cousin;36;SUN;purple;1;x;n;4
Golden Boot Gav;44;SUN;teal;1;s;n;9
Flat-Track Frank;37;SUN;grey;1;s;k;7
Cramp Colin;30;SUN;yellow;1;s;n;3
Tracksuit Trevor;32;SUN;maroon;1;s;n;23
Socks-Down Simon;35;SUN;orange;1;s;y;16
Nutmeg Nigel;43;SUN;green;3;s;k;10
Rabona Ray;40;SUN;purple;4;s;k;77
Header Hank;38;SUN;teal;1;x;n;5
Penalty Paddy;36;SUN;grey;1;s;g;12
Long-Ball Larry;33;SUN;yellow;1;s;n;2
Banter Ben;31;SUN;maroon;2;s;k;21
Stretchy Stan;34;SUN;orange;1;s;n;1
Boots-On-Wrong Bob;26;SUN;green;1;s;n;24
Tiki-Taka Terry;41;SUN;purple;1;s;n;8
Wonder Strike Will;45;SUN;teal;3;s;k;99
Gaffer Geoff;28;SUN;grey;1;x;w;33
Cone Collector Colin II;27;SUN;yellow;1;s;n;44
]]

return Extra
