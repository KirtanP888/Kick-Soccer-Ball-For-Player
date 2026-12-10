-- "In this town..." season 1, episode 6: Sudden Death. 22.6 seconds, 7 shots.
-- Times in the comments are seconds in the video; the voice-over is in edits/Ep6SuddenDeath.py.
-- videos/PowerKick.luau explains the shot fields.
local V = Vector3.new

local THRONE = V(0, 3.1, 27.4) -- where someone sits on the throne

return {
	title = "Sudden Death",
	shots = {
		-- 1 (0:00.0-0:03.7) "In this town, my little sister was always the prodigy who unlocked Pessi first."
		{
			name = "the prodigy",
			set = "summit",
			duration = 3.7,
			actors = {
				sis = { as = "champ", at = V(1.4, 0, 12), face = 180, aura = "ice" },
				pessi = { as = "pessi", at = V(-1.9, 0, 13.4), face = 180, scale = 1.1, hidden = true },
			},
			actions = {
				{ at = 0.7, act = "anim", who = "sis", name = "wave" },
				{ at = 2.1, act = "appear", who = "pessi", color = "cyan", aura = "ice", anim = "jumpSpin" },
				{ at = 2.1, act = "anim", who = "sis", name = "cheer" },
				{ at = 2.9, act = "shake", amount = 0.35, time = 0.35 },
				{ at = 2.9, act = "shockwave", where = V(-1.9, 0, 13.4), color = "cyan", size = 14, time = 0.5 },
			},
			camera = {
				move = "keys",
				keys = {
					{ t = 0, pos = V(1.4, 3.6, 4), look = V(1.2, 4, 12), fov = 58 },
					{ t = 1.6, pos = V(1, 3.4, 2.6) },
					{ t = 2.2, pos = V(0, 3, -2.4), look = V(-0.2, 4.6, 12) },
					{ t = 3.7, pos = V(0, 3, -1.4), ease = "out" },
				},
			},
		},
		-- 2 (0:03.7-0:06.6) "Seeing her on the sky stadium throne made everything click."
		{
			name = "everything clicks",
			set = "summit",
			duration = 2.9,
			actors = {
				sis = { as = "champ", at = THRONE, face = 180, anim = "sit", aura = "ice", meter = { value = 0, color = "cyan", size = 0.8 } },
				me = { as = "me", at = V(0.9, 0, 2), face = 0, meter = { value = 700000, color = "gold", size = 0.6 } },
			},
			actions = {
				{ at = 0, act = "boots", who = "me", color = "gold", glow = true },
				{ at = 0, act = "cleats", who = "me", kind = "black" },
				{ at = 1.7, act = "anim", who = "me", name = "charge" },
				{ at = 1.9, act = "flash", color = "white", time = 0.25 },
			},
			camera = {
				move = "cuts",
				cuts = {
					{ t = 0, pos = V(2.2, 3.2, -8), to = V(1.8, 3.6, -5), look = V(0, 6.4, 24), fov = 58 },
					{ t = 1.7, pos = V(1.3, 4.2, 9.5), to = V(1.1, 4.4, 7.6), look = V(0.9, 4.8, 2), fov = 56, ease = "out" },
				},
			},
		},
		-- 3 (0:06.6-0:09.8) "She challenged me to a one-kick sudden-death match for the crown."
		{
			name = "the challenge",
			set = "summit",
			duration = 3.2,
			actors = {
				sis = { as = "champ", at = V(0, 0, 8), face = 180, anim = "point", aura = "ice", meter = { value = 0, color = "cyan", size = 0.8 } },
				me = { as = "me", at = V(0.2, 0, -8), face = 0, meter = { value = 700000, color = "gold", size = 0.6 } },
			},
			props = { ball = { at = V(1.2, 0, -4.5), size = 2 } },
			actions = {
				{ at = 0, act = "boots", who = "me", color = "gold", glow = true },
				{ at = 0, act = "cleats", who = "me", kind = "black" },
				{ at = 1.5, act = "strike", where = V(-7, 0, 14), color = "cyan" },
				{ at = 1.9, act = "strike", where = V(7, 0, 14), color = "cyan" },
				{ at = 1.5, act = "shake", amount = 0.35, time = 0.6 },
			},
			camera = {
				move = "cuts",
				cuts = {
					{ t = 0, pos = V(2.6, 3.6, -17), to = V(2.4, 3.6, -15.6), look = V(0.4, 4.4, 4), fov = 60 },
					{ t = 1.5, pos = V(0.8, 2.6, -1.8), to = V(0.4, 2.8, -0.6), look = V(0, 4.2, 8), fov = 58, ease = "out" },
				},
			},
		},
		-- 4 (0:09.8-0:11.2) "She kicked first,"
		{
			name = "she kicks first",
			set = "summit",
			duration = 1.4,
			actors = {
				sis = { as = "champ", at = V(0, 0, 4), face = 180, aura = "ice", meter = { value = 0, color = "cyan", size = 0.8 } },
			},
			props = { ball = { at = V(0, 0, 2), size = 2.2 } },
			actions = {
				{ at = 0.25, act = "kick", who = "sis", power = 1.5, rocket = V(-0.12, 0.75, -1), speed = 90, accel = 300, trail = "lightning", trailWidth = 3, trailLife = 0.8, color = "cyan", shake = 0.7, flash = "cyan" },
			},
			camera = { move = "push", from = V(2.4, 1.6, -7.5), to = V(2, 1.8, -8.5), look = V(0, 4.2, 4), fov = 62, ease = "out" },
		},
		-- 5 (0:11.2-0:13.1) "and her ball orbited the entire planet"
		{
			name = "around the planet",
			set = "space",
			hide = { "Earth", "EarthGlow", "Land", "CloudBand" },
			duration = 1.9,
			props = {
				earth = { kind = "planet", look = "earth", size = 22, at = V(0, 0, 0) },
				ball = { at = V(0, -1, 16), size = 2.6, glow = true, color = "cyan" },
			},
			actions = {
				{ at = 0, act = "orbit", around = V(0, 0, 0), radius = 16, time = 1.8, turns = 1.25, tilt = 24, roll = 14, from = -60, trail = "lightning", trailWidth = 2.4, trailLife = 0.9 },
			},
			camera = { move = "push", from = V(0, 8, 66), to = V(0, 7, 56), look = V(0, 0, 0), fov = 50 },
		},
		-- 6 (0:13.1-0:16.0) "before slamming back down at one million meters."
		{
			name = "one million meters",
			set = "summit",
			duration = 2.9,
			actors = {
				sis = { as = "champ", at = V(0, 0, 8), face = 180, aura = "ice", meter = { value = 0, color = "cyan", size = 1 } },
			},
			props = { ball = { at = V(0, 150, 2), size = 2.4 } },
			actions = {
				{ at = 0.3, act = "fly", from = V(-30, 110, -30), to = V(0, 0, 1.5), time = 0.45, ease = "linear", trail = "lightning", trailWidth = 3, trailLife = 0.5 },
				{ at = 0.75, act = "shockwave", where = V(0, 0, 1.5), color = "cyan", size = 34, time = 0.7 },
				{ at = 0.75, act = "burst", where = V(0, 1, 1.5), color = "white", count = 70, speed = 34, size = 1.6 },
				{ at = 0.75, act = "shards", where = V(0, 0.3, 1.5), color = { "gold", "white" }, count = 26, size = 0.8, up = 16, speed = 18 },
				{ at = 0.75, act = "shake", amount = 1.1, time = 0.6 },
				{ at = 0.75, act = "flash", color = "white", time = 0.3 },
				{ at = 0.85, act = "meter", who = "sis", to = 1000000, time = 0.6, color = "gold", size = 1.3, pop = 0.5 },
				{ at = 1.5, act = "anim", who = "sis", name = "cheer" },
			},
			camera = { move = "push", from = V(0, 2.6, -9.5), to = V(0, 3, -7), look = V(0, 5.2, 6), fov = 60, ease = "out" },
		},
		-- 7 (0:16.0-0:22.6) "Then I stepped up to the spot and saw my floating distance meter glitching out."  + banner
		{
			name = "the meter glitches",
			set = "summit",
			duration = 6.6,
			actors = {
				me = { as = "me", at = V(0, 0, -9), face = 0, meter = { value = 700000, color = "gold", size = 0.7 } },
				sis = { as = "champ", at = V(3.4, 0, 12), face = 190, aura = "ice", meter = { value = 1000000, color = "gold", size = 0.9 } },
			},
			props = { ball = { at = V(0, 0, 0), size = 2.4 } },
			actions = {
				{ at = 0, act = "boots", who = "me", color = "gold", glow = true },
				{ at = 0, act = "cleats", who = "me", kind = "black" },
				{ at = 0.05, act = "walk", who = "me", to = V(0, 0, -2.6), time = 1.55 },
				{ at = 1.95, act = "meterGlitch", who = "me", time = 4.65 },
				{ at = 1.95, act = "glitch", time = 0.45 },
				{ at = 1.95, act = "shake", amount = 0.3, time = 0.4 },
				{ at = 3, act = "glitch", time = 0.4 },
				{ at = 3.1, act = "anim", who = "me", name = "charge" },
				{ at = 4.5, act = "glitch", time = 0.3, count = 8 },
			},
			camera = {
				move = "cuts",
				cuts = {
					{ t = 0, pos = V(-1.6, 3, -17), to = V(-1.2, 3, -12.5), look = V(0.6, 4.6, 4), fov = 60 },
					{ t = 1.9, pos = V(0.6, 4.6, 7.5), to = V(0.2, 5, 6), look = V(0, 5.6, -2.6), fov = 56, ease = "out" },
				},
			},
		},
	},
}
