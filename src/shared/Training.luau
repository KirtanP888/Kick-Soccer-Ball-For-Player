-- Training ground: penalties and free kicks for cash. Geometry, rewards and the shot
-- result live here so the server decides every shot and the client only draws it.
-- Each player has their own bay (same index as their plot), far from the main stadium.
-- The goal line is at the bay's Z = 0 and the shooter stands at negative Z, facing +Z.
local Training = {}

Training.Bays = 6
Training.BaseX = 1500
Training.BayWidth = 80

Training.GoalHalf = 12
Training.GoalHeight = 8
-- Shot power in this band flies exactly where you aimed
Training.SweetFrom = 0.62
Training.SweetTo = 0.82

-- Training balls cap how much cash practice can add on top of squad income.
-- Balls come back fast, so each goal pays a little less.
Training.MaxBalls = 10 -- at Training Ground level 0
Training.RegenSeconds = 20

-- Training Ground upgrades: bought with cash on the training ground, saved as
-- data.trainLevel and kept through rebirths. Each level adds ball capacity (and fills the
-- new rack right away) and brings balls back faster.
Training.MaxLevel = 5
Training.BallsPerLevel = 4 -- 10 balls at level 0, 30 at level 5
Training.RegenPerLevel = 2 -- a ball every 20 s at level 0, every 10 s at level 5
Training.UpgradeBase = 25000
Training.UpgradeGrowth = 6 -- 25K, 150K, 900K, 5.4M, 32.4M
Training.TopCornerMultiplier = 2

function Training.MaxBallsFor(level: number?): number
	return Training.MaxBalls + Training.BallsPerLevel * math.clamp(level or 0, 0, Training.MaxLevel)
end

function Training.RegenFor(level: number?): number
	return Training.RegenSeconds - Training.RegenPerLevel * math.clamp(level or 0, 0, Training.MaxLevel)
end

-- Cash for the next level, or nil when maxed
function Training.UpgradeCost(level: number): number?
	if level >= Training.MaxLevel then
		return nil
	end
	return math.floor(Training.UpgradeBase * Training.UpgradeGrowth ^ level)
end

-- seconds: reward as seconds of your income (at least `min`).
-- wallAt: how far along the shot the wall stands (0..1). wallSide: which post it covers.
-- arc: how high the ball bends. reach / read: how good the keeper is.
Training.Order = { "penalty", "freekick", "long" }
Training.Kinds = {
	penalty = {
		name = "PENALTY",
		spot = Vector3.new(0, 0, -36),
		seconds = 5,
		min = 40,
		scatter = 0.35,
		reach = 4.2,
		read = 0.2,
		arc = 1,
		time = 0.6,
	},
	freekick = {
		name = "FREE KICK",
		spot = Vector3.new(-9, 0, -60),
		seconds = 12,
		min = 120,
		scatter = 0.6,
		reach = 4.4,
		read = 0.35,
		arc = 6,
		time = 0.9,
		wallAt = 0.3,
		wallSide = -1,
		wallSize = 4,
	},
	long = {
		name = "LONG RANGE",
		spot = Vector3.new(14, 0, -95),
		seconds = 25,
		min = 300,
		scatter = 0.9,
		reach = 4.8,
		read = 0.5,
		arc = 7,
		time = 1.2,
		wallAt = 0.22,
		wallSide = 1,
		wallSize = 5,
	},
}

local MAN_WIDTH = 2.6
local WALL_TOP = 6
local POST_IN = 0.25 -- how close inside / outside the frame counts as hitting it
local POST_OUT = 0.5

function Training.Origin(bay: number): Vector3
	return Vector3.new(Training.BaseX + (bay - 1) * Training.BayWidth, 0, 0)
end

function Training.Reward(kind: string, income: number): number
	local k = Training.Kinds[kind]
	return math.floor(math.max(k.min, income * k.seconds))
end

-- Refills balls for the time passed at this Training Ground level.
-- Returns balls, the new refill clock, seconds to next.
function Training.Refill(balls: number, at: number, now: number, level: number?): (number, number, number)
	local cap, regen = Training.MaxBallsFor(level), Training.RegenFor(level)
	if balls >= cap then
		return cap, now, 0
	end
	local gained = math.max(0, math.floor((now - at) / regen))
	balls = math.min(cap, balls + gained)
	at += gained * regen
	if balls >= cap then
		return balls, now, 0
	end
	return balls, at, math.max(0, math.ceil(at + regen - now))
end

-- Middle and half width of the wall (bay-local X)
function Training.Wall(kind: string): (number?, number?)
	local k = Training.Kinds[kind]
	if not k.wallAt then
		return nil, nil
	end
	local post = k.wallSide * Training.GoalHalf * 0.55
	return k.spot.X + (post - k.spot.X) * k.wallAt, k.wallSize * MAN_WIDTH / 2
end

-- Ball position `f` of the way (0..1) from the spot to the target on the goal plane
function Training.BallAt(kind: string, x: number, y: number, f: number): Vector3
	local k = Training.Kinds[kind]
	return Vector3.new(k.spot.X + (x - k.spot.X) * f, 0.9 + y * f + k.arc * 4 * f * (1 - f), k.spot.Z * (1 - f))
end

-- aimX / aimY: where on the goal plane the player aimed (studs). rand() returns 0..1.
-- outcome: "goal", "saved", "blocked", "post", "wide" or "over". x, y: where it went.
function Training.Resolve(kind: string, aimX: number, aimY: number, power: number, rand: () -> number)
	local k = Training.Kinds[kind]
	local under = math.max(0, Training.SweetFrom - power)
	local over = math.max(0, power - Training.SweetTo)
	local spread = k.scatter + (under + over) * 10
	local x = aimX + (rand() + rand() - 1) * spread
	local y = aimY + (rand() + rand() - 1) * spread * 0.6
	y = math.max(0, y - under * 6 + over * 30)

	-- The keeper dives: sometimes he reads it, otherwise he guesses a side
	local read = k.read + under * 1.5
	local kx, ky
	if rand() < read then
		kx = math.clamp(x, -8.5, 8.5)
		ky = math.clamp(y, 1.5, 6)
	else
		kx = (math.floor(rand() * 3) % 3 - 1) * 7
		ky = if rand() < 0.5 then 2.5 else 5
	end

	local res = { outcome = "goal", x = x, y = y, keeperX = kx, keeperY = ky, topCorner = false, stop = 1 }
	local wallX, wallHalf = Training.Wall(kind)
	if wallX then
		local at = Training.BallAt(kind, x, y, k.wallAt)
		if math.abs(at.X - wallX) <= wallHalf and at.Y <= WALL_TOP then
			res.outcome = "blocked"
			res.stop = k.wallAt
			return res
		end
	end
	local ax = math.abs(x)
	if ax > Training.GoalHalf + POST_OUT then
		res.outcome = "wide"
	elseif y > Training.GoalHeight + POST_OUT then
		res.outcome = "over"
	elseif ax > Training.GoalHalf - POST_IN or y > Training.GoalHeight - POST_IN then
		res.outcome = "post"
	elseif (x - kx) ^ 2 + (y - ky) ^ 2 <= k.reach ^ 2 then
		res.outcome = "saved"
	else
		res.topCorner = ax > 7.5 and y > 4.8
	end
	return res
end

return Training
