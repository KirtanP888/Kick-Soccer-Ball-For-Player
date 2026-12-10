-- "In this town..." ad #1: Power Kick. 39 seconds, 9 shots (shot 7 is two halves).
-- Shot times follow the voice-over in edits/PowerKick.py (times in the comments).
-- README.md says how to record it and turn it into the final video.
--
-- Shot fields:
--   name, set (town | night | stadium | space), lighting (optional preset), duration (s)
--   actors   { name = { as = outfit, at = V(...), face = point/name/degrees, hidden, aura, silhouette, anim } }
--   props    { name = { at = V(...), size, glow } }      (balls)
--   actions  { { at = s, act = "...", ... }, ... }      (kit/Actions.luau lists them all)
--   hide     names of set parts to take away for this shot (optional)
--   camera   one move (kit/Cam.luau lists them all)
-- All positions are relative to the set's origin (kit/Sets.luau says where that is).
local V = Vector3.new

return {
	title = "Power Kick",
	shots = {
		------------------------------------------------------------------
		-- 1 (0:00-0:06.2) "In this town, your life is decided by how far you can kick a soccer ball. Everyone unlocks legendary players..."
		------------------------------------------------------------------
		{
			name = "kids glow up",
			set = "town",
			duration = 6.2,
			actors = {
				k1 = { as = "kid1", at = V(-2.7, 0, 1.5), face = 0 },
				k2 = { as = "kid2", at = V(0, 0, 0), face = 0 },
				k3 = { as = "kid3", at = V(2.7, 0, -1.5), face = 0 },
				p1 = { as = "proPurple", hidden = true },
				p2 = { as = "proGreen", hidden = true },
				p3 = { as = "proOrange", hidden = true },
			},
			props = {
				b1 = { at = V(-2.7, 0, 3.2), size = 1.6 },
				b2 = { at = V(0, 0, 1.7), size = 1.6 },
				b3 = { at = V(2.7, 0, 0.2), size = 1.6 },
			},
			actions = {
				{ at = 2.5, act = "kick", who = "k1", ball = "b1", to = V(-40, 0, 330), height = 70, time = 2.2, trail = "white" },
				{ at = 2.85, act = "kick", who = "k2", ball = "b2", to = V(10, 0, 360), height = 85, time = 2.2, trail = "white" },
				{ at = 3.2, act = "kick", who = "k3", ball = "b3", to = V(50, 0, 320), height = 75, time = 2.2, trail = "white" },
				{ at = 4.3, act = "glowUp", who = "k1", into = "p1", color = "purple" },
				{ at = 4.3, act = "shake", amount = 0.25, time = 0.3 },
				{ at = 4.7, act = "glowUp", who = "k2", into = "p2", color = "green", anim = "dance" },
				{ at = 4.7, act = "shake", amount = 0.25, time = 0.3 },
				{ at = 5.1, act = "glowUp", who = "k3", into = "p3", color = "orange" },
				{ at = 5.1, act = "shake", amount = 0.3, time = 0.3 },
			},
			camera = { move = "push", from = V(5, 4.6, 18), to = V(3.4, 4, 13), look = V(0, 3, 0), fov = { 70, 66 } },
		},

		------------------------------------------------------------------
		-- 2 (0:06.2-0:08.5) "...except me." (Bronze Noob)
		------------------------------------------------------------------
		{
			name = "me gets a noob",
			set = "town",
			duration = 2.3,
			actors = {
				me = { as = "me", at = V(-1.7, 0, -40), face = 90 },
				noob = { as = "noob", at = V(2.1, 0, -41.2), face = V(0.4, 0, -29), hidden = true },
			},
			props = {
				ball = { at = V(0, 0, -40), size = 1.6 },
			},
			actions = {
				{ at = 0.25, act = "roll", who = "me", ball = "ball", dist = 3, time = 1.3 },
				{ at = 1.2, act = "appear", who = "noob", fx = "poof", aura = "grey" },
				{ at = 1.45, act = "anim", who = "noob", name = "sad" },
				{ at = 1.6, act = "face", who = "me", to = V(0.4, 0, -29) },
				{ at = 1.7, act = "anim", who = "me", name = "sad" },
			},
			camera = { move = "push", from = V(0.6, 4.4, -24.5), to = V(0.6, 3.9, -27.5), look = V(0.6, 2.8, -40.5), fov = { 60, 55 } },
		},

		------------------------------------------------------------------
		-- 3 (0:08.5-0:12.1) "Even my little sister kicks farther than I do." (Pessi)
		------------------------------------------------------------------
		{
			name = "sister gets Pessi",
			set = "town",
			duration = 3.6,
			actors = {
				sis = { as = "sis", at = V(0.9, 0, 30), face = V(1, 0, 40) },
				pessi = { as = "pessi", at = V(-1.7, 0, 30.8), face = V(1, 0, 40), hidden = true },
			},
			props = {
				ball = { at = V(1, 0, 31.5), size = 1.5 },
			},
			actions = {
				{ at = 1.25, act = "kick", who = "sis", ball = "ball", rocket = V(0.05, 1, 0.25), speed = 60, accel = 500, trail = "rainbow", shockwave = true, color = "pink" },
				{ at = 1.8, act = "anim", who = "sis", name = "cheer" },
				{ at = 2.25, act = "appear", who = "pessi", color = "gold", aura = "gold", anim = "celebrate" },
				{ at = 2.25, act = "shake", amount = 0.35, time = 0.35 },
			},
			camera = {
				move = "keys",
				keys = {
					{ t = 0, pos = V(2.2, 1.4, 37), look = V(0.8, 2.2, 30.5), fov = 66 },
					{ t = 1.5 },
					{ t = 2.05, pos = V(2, 1.2, 36.6), look = "ball", fov = 60, ease = "out" },
					{ t = 2.2 },
					{ t = 2.4, pos = V(0.4, 3, 40.5), look = V(-0.4, 3.2, 30.5), fov = 64 },
					{ t = 3.6, pos = V(0.2, 3.2, 39.2), fov = 60, ease = "out" },
				},
			},
		},

		------------------------------------------------------------------
		-- 4 (0:12.1-0:14.7) "Today is the town championship,"
		------------------------------------------------------------------
		{
			name = "stadium crowd",
			set = "stadium",
			duration = 2.6,
			actions = {
				{ at = 0, act = "crowd", height = 1.4 },
			},
			camera = {
				move = "crane",
				from = V(100, 6, -150),
				to = V(100, 40, -20),
				look = V(170, 22, -135),
				lookTo = V(170, 55, -5),
				fov = 72,
				ease = "linear",
			},
		},

		------------------------------------------------------------------
		-- 5 (0:14.7-0:18.2) "and everyone is already laughing at me." (Penaldo, Mbayype)
		------------------------------------------------------------------
		{
			name = "rivals laugh",
			set = "stadium",
			duration = 3.5,
			actors = {
				me = { as = "me", at = V(0, 0, -13), face = 0 },
				penaldo = { as = "penaldo", at = V(-3.4, 0, 3.5), face = V(0, 0, -6) },
				mbayype = { as = "mbayype", at = V(26, 0, 2), face = V(0, 0, 2) },
			},
			props = {
				ball = { at = V(0, 0, 0), size = 1.8 },
			},
			actions = {
				{ at = 0, act = "crowd", height = 1.2 },
				{ at = 0, act = "walk", who = "me", to = V(0, 0, -1.8), time = 3.1 },
				{ at = 0, act = "trail", who = "mbayype", kind = "lightning", life = 0.6 },
				{ at = 0, act = "aura", who = "mbayype", kind = "lightning", size = 0.7 },
				{ at = 0.05, act = "run", who = "mbayype", to = V(3.4, 0, 3.5), time = 0.55, after = "laughPoint" },
				{ at = 0.15, act = "anim", who = "penaldo", name = "jumpSpin" },
				{ at = 0.62, act = "face", who = "mbayype", to = "me" },
				{ at = 0.62, act = "shake", amount = 0.2, time = 0.2 },
				{ at = 1.45, act = "anim", who = "penaldo", name = "laughPoint" },
				{ at = 1.45, act = "face", who = "penaldo", to = "me" },
				{ at = 2.4, act = "face", who = "mbayype", to = "me" },
				{ at = 2.4, act = "face", who = "penaldo", to = "me" },
			},
			camera = { move = "track", target = "me", offset = V(1.8, 3, -10.5), look = { "me", V(0, -0.6, 10) }, fov = 62 },
		},

		------------------------------------------------------------------
		-- 6 (0:18.2-0:28.0) "What they don't know is... secretly training my power. Working... huss, huss, huss"
		------------------------------------------------------------------
		{
			name = "night training",
			set = "night",
			duration = 9.8,
			actors = {
				me = { as = "me", at = V(0, 0, 0), face = 0 },
			},
			props = {
				ball = { at = V(0, 0, 1.8), size = 1.8 },
			},
			actions = {
				{ at = 0.8, act = "wallKick", who = "me", ball = "ball", to = V(0, 2.2, 12) },
				{ at = 2.3, act = "wallKick", who = "me", ball = "ball", to = V(-1, 2.6, 12) },
				{ at = 3.8, act = "wallKick", who = "me", ball = "ball", to = V(1, 2.4, 12) },
				-- after "Working...": one "huss, huss, huss" per kick
				{ at = 5.8, act = "wallKick", who = "me", ball = "ball", to = V(0, 3, 12), power = 1.2 },
				{ at = 7.15, act = "wallKick", who = "me", ball = "ball", to = V(-1, 2.8, 12), power = 1.2 },
				{ at = 8.5, act = "wallKick", who = "me", ball = "ball", to = V(1, 3, 12), power = 1.3 },
			},
			camera = { move = "crane", from = V(-16, 11, -14), to = V(-6.5, 4.2, -6.5), look = V(0, 2.6, 5), fov = { 66, 56 } },
		},

		------------------------------------------------------------------
		-- 7a (0:28.0-0:30.5) power kick, sonic boom. "As the ball kept flying,"
		------------------------------------------------------------------
		{
			name = "power kick",
			set = "stadium",
			duration = 2.5,
			actors = {
				me = { as = "me", at = V(0, 0, -1.6), face = 0, aura = "rainbow", anim = "charge" },
			},
			props = {
				ball = { at = V(0, 0, 0), size = 1.8 },
			},
			actions = {
				{ at = 0, act = "crowd", height = 2 },
				{ at = 0.3, act = "storm", who = "me", time = 0.6, every = 0.15, radius = 6, color = "lightning" },
				{ at = 0.9, act = "anim", who = "me", name = "idle" },
				{
					at = 0.9,
					act = "kick",
					who = "me",
					ball = "ball",
					power = 1.5,
					rocket = V(0, 1, 0.3),
					speed = 150,
					accel = 900,
					trail = "rainbow",
					trailWidth = 2.5,
					trailLife = 0.8,
					color = "rainbow",
					flash = "white",
					shake = 0.8,
				},
			},
			camera = {
				move = "keys",
				keys = {
					{ t = 0, pos = V(5.5, 1.4, 8), look = V(-0.4, 3, -1.6), fov = 58 },
					{ t = 0.9, pos = V(4.6, 1.3, 6.6), fov = 54 },
					{ t = 1.15 },
					{ t = 1.5, pos = { "ball", V(5, -16, -10) }, look = "ball", fov = 72, ease = "inOut" },
					{ t = 2.5, pos = { "ball", V(3, -12, -8) }, look = "ball", fov = 78 },
				},
			},
		},

		------------------------------------------------------------------
		-- 7b (0:30.5-0:32.0) the ball in space
		------------------------------------------------------------------
		{
			name = "ball in space",
			set = "space",
			duration = 1.5,
			props = {
				ball = { at = V(-40, -320, -520), size = 5, glow = true },
			},
			actions = {
				{ at = 0, act = "fly", ball = "ball", to = V(25, 40, -70), time = 1.4, ease = "in", trail = "rainbow", trailWidth = 4, trailLife = 0.7 },
				{ at = 1.3, act = "burst", where = "ball", color = "rainbow", count = 60, speed = 40 },
			},
			camera = {
				move = "keys",
				keys = {
					{ t = 0, pos = V(0, 0, 0), look = V(-15, -140, -420), fov = 70 },
					{ t = 1.5, pos = V(0, 6, -12), look = "ball", fov = 62, ease = "inOut" },
				},
			},
		},

		------------------------------------------------------------------
		-- 8 (0:32.0-0:39.0) "the rarest aura in the game finally appeared... GOAT." + call to action
		------------------------------------------------------------------
		{
			name = "goat reveal",
			set = "stadium",
			lighting = "dusk",
			duration = 7,
			actors = {
				me = { as = "me", at = V(0, 0, 0), face = 0, silhouette = true },
			},
			actions = {
				{ at = 0.3, act = "storm", who = "me", time = 1.2, every = 0.35, radius = 7, color = "lightning" },
				{ at = 0.6, act = "anim", who = "me", name = "charge" },
				{ at = 1.6, act = "aura", who = "me", kind = "goat", size = 1.6 },
				{ at = 1.6, act = "shockwave", where = V(0, 0, 0), color = "rainbow", size = 32, time = 0.8 },
				{ at = 1.75, act = "shockwave", where = V(0, 0, 0), color = "white", size = 48, time = 0.9 },
				{ at = 1.6, act = "pillar", where = V(0, 0, 0), color = "rainbow", height = 220, radius = 6, time = 1.3 },
				{ at = 1.6, act = "flash", color = "white", time = 0.45 },
				{ at = 1.6, act = "shake", amount = 0.9, time = 1.1 },
				{ at = 1.6, act = "lift", who = "me", height = 1.5, time = 1.2 },
				{ at = 1.6, act = "anim", who = "me", name = "cheer" },
				{ at = 1.6, act = "storm", who = "me", time = 5.4, every = 0.12, radius = 10, color = "rainbow" },
				{ at = 3.6, act = "shockwave", where = V(0, 0, 0), color = "rainbow", size = 30, time = 0.8 },
				{ at = 3.6, act = "shake", amount = 0.3, time = 0.4 },
			},
			camera = {
				move = "keys",
				keys = {
					{ t = 0, pos = V(0, 1, 9.5), look = V(0, 4.4, -1), fov = 58 },
					{ t = 1.55, pos = V(0, 1.1, 8.2), fov = 55 },
					{ t = 1.75, pos = V(0, 1.4, 10.5), fov = 70, ease = "snap" },
					{ t = 7, pos = V(2.6, 0.8, 9.8), look = V(0, 5.4, -1), fov = 62, ease = "out" },
				},
			},
		},
	},
}
