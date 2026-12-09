-- The caught player's celebration, scaled on an exponential curve by rarity:
--   Common / Uncommon   quick and snappy: straight into the orbit, gameplay stays brisk
--   Rare / Epic         hit-stop and slow motion on the crack, camera cuts, laser volleys
--   Legendary and up    a multi-angle cutscene: blackout then a lighting slam, a cut every
--                       beat, laser columns, shockwaves, heavy shake; GOAT goes rainbow
--   Celebrate.Play(model, rarity, golden, api) -> seconds the kick must stay open (0 = as is)
--     api.snap(cf, fov)  api.glide(cf, speed, fov?)  api.orbit()  api.active() -> bool
--     api.shake(power, dur, dir?)  api.flash(color, strength, dur)
--   Celebrate.CutsceneLength(rarity) -> seconds of camera cuts (0 below Legendary); the
--     result card and the HUD wait this long so they don't cover the cutscene
--   Celebrate.Stop()  cancels whatever is still scheduled and puts lighting and time back
-- Everything is local to this client.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local GoalBlast = require(script.Parent:WaitForChild("GoalBlast"))
local GoalFx = require(script.Parent:WaitForChild("GoalFx"))
local Ui = require(script.Parent:WaitForChild("Ui"))

local Celebrate = {}

local S = Ui.Sounds
local grade = Instance.new("ColorCorrectionEffect")
grade.Name = "KfpCelebrate"
grade.Parent = Lighting

local token = 0
local running = false

local function tween(obj, time, props, style)
	local tw = TweenService:Create(obj, TweenInfo.new(time, style or Enum.EasingStyle.Quad), props)
	tw:Play()
	return tw
end

local function resetLighting(time: number)
	tween(grade, time, {
		Brightness = 0,
		Contrast = 0,
		Saturation = 0,
		TintColor = Color3.new(1, 1, 1),
	})
end

-- 0..1 on an exponential curve: Common ~0, Epic ~0.06, Mythic ~0.24, GOAT 1
local function curve(r: number): number
	return (2 ^ (r - 1) - 1) / (2 ^ 7 - 1)
end

local function rainbow(t: number): Color3
	return Color3.fromHSV(t % 1, 0.8, 1)
end

-- Legendary and up: how many camera cuts, and how long each lasts
local function cutBeats(r: number): (number, number)
	return 3 + (r - 5), 0.72 - 0.03 * (r - 5) -- 3 Legendary .. 6 GOAT
end

function Celebrate.CutsceneLength(rarity: number): number
	local r = math.clamp(rarity, 1, #Config.Rarities)
	if r < 5 then
		return 0
	end
	local beats, beat = cutBeats(r)
	return beats * beat + 0.4
end

function Celebrate.Stop()
	token += 1
	if running then
		running = false
		GoalFx.ResetTime()
	end
	resetLighting(0.2)
end

-- Runs fn after delay unless Stop() (or a newer Play) came first
local function at(my: number, delay: number, fn)
	task.delay(delay, function()
		if token == my then
			fn()
		end
	end)
end

function Celebrate.Play(model: Model, rarity: number, golden: boolean, api): number
	token += 1
	local my = token
	local root = model and model.PrimaryPart
	if not root then
		api.orbit()
		return 0
	end
	local r = math.clamp(rarity + (if golden then 1 else 0), 1, #Config.Rarities)
	local x = curve(r)
	local color = if golden then Color3.fromRGB(255, 210, 60) else Config.Rarities[rarity].color
	local ext = model:GetExtentsSize()
	local up = Vector3.new(0, ext.Y, 0)
	local far = ext.Y * 1.2 + 6
	-- Where they are and which way they face, worked out again on every cut: after the
	-- slide they celebrate and then sprint home, and the camera has to stay on them
	local mid, feet, chest, look, side
	local function frame()
		if root.Parent then
			mid = root.Position
		end
		feet = mid - Vector3.new(0, ext.Y * 0.45, 0)
		chest = feet + up * 0.6
		local l = root.CFrame.LookVector * Vector3.new(1, 0, 1)
		look = if l.Magnitude > 0.01 then l.Unit else Vector3.new(0, 0, -1)
		side = look:Cross(Vector3.yAxis)
	end
	mid = root.Position
	frame()

	-- Common / Uncommon: no beats, straight into the orbit
	if r <= 2 then
		api.orbit()
		return 0
	end
	running = true

	-- Hit-stop on the crack, then slow motion (the knee slide runs on goal time)
	local big = r >= 5
	GoalFx.SlowMo(if big then 0.35 else 0.5, 0.12 + 0.12 * x, 0.2 + 0.08 * x, 0.06 + 0.1 * x)

	-- A ring of lasers around them, shooting up and out
	local function volley(n: number, length: number, width: number, tint: Color3?)
		for i = 1, n do
			local a = (i / n) * math.pi * 2 + math.random() * 0.3
			local out = Vector3.new(math.cos(a), 0, math.sin(a))
			local from = feet + out * (2 + ext.Y * 0.2)
			local dir = (Vector3.yAxis * 2.2 + out * (0.5 + math.random() * 0.6)).Unit
			local c = tint or (if r >= #Config.Rarities then rainbow(i / n) else color)
			GoalBlast.Laser(from, dir, c, length, width, (i % 3) * 0.025)
		end
	end
	local function boom(k: number)
		Ui.sound(S.Boom, 0.6 + 0.4 * k, 0.55 - 0.15 * k)
		Ui.sound(S.Bounce, 0.8, 0.4)
	end
	local function wave(k: number)
		GoalBlast.Ring(feet + Vector3.new(0, 0.2, 0), color, 30 + 120 * k, 0.5 + 0.3 * k)
	end

	if not big then
		-- Rare / Epic: two quick camera switches, then the orbit
		local epic = r - 3 -- 0 Rare, 1 Epic
		wave(0.2 + 0.2 * epic)
		volley(4 + 4 * epic, 50 + 30 * epic, 0.4 + 0.2 * epic)
		boom(0.3 * epic)
		api.shake(0.9 + 0.5 * epic, 0.35, -look)
		-- Low from the side as they slide in
		local eye = feet + side * far * 0.9 + look * far * 0.5 + up * 0.15
		api.snap(CFrame.lookAt(eye, chest), 58)
		api.glide(CFrame.lookAt(eye + side * 2 + look * 2, chest), 2)
		at(my, 0.5, function()
			if not api.active() then
				return
			end
			frame()
			-- Hero angle from the front, looking up at them
			local hero = feet + look * (ext.Y * 1.1 + 4) + up * 0.05
			api.snap(CFrame.lookAt(hero, mid + up * 0.3), 50)
			api.glide(CFrame.lookAt(hero + look * 3, mid + up * 0.3), 1.5, 56)
			api.flash(color, 0.35, 0.25)
			api.shake(0.6 + 0.4 * epic, 0.25)
			wave(0.3 + 0.2 * epic)
			Ui.sound(S.Whoosh, 0.5, 0.9)
		end)
		at(my, 1.1 + 0.3 * epic, function()
			running = false
			if api.active() then
				api.orbit()
			end
		end)
		return 0
	end

	-- Legendary and up: a dedicated cutscene. Each rarity step adds a beat (cut faster, so
	-- it stays on them through the slide and celebration and follows them as they run home)
	local beats, beat = cutBeats(r)
	local total = Celebrate.CutsceneLength(r)
	local rainbowMode = r >= #Config.Rarities

	-- Blackout, then the lights slam on in their colour
	grade.Brightness = -0.55
	grade.Contrast = 0.4
	grade.Saturation = -0.6
	at(my, 0.12, function()
		-- Kept gentle: the shots are close on a gold player in front of a neon net, and a
		-- strong grade washes the frame out to one colour
		grade.Brightness = 0.1 + 0.1 * x
		grade.Contrast = 0.3
		grade.Saturation = 0.3
		grade.TintColor = Color3.new(1, 1, 1):Lerp(color, 0.15)
		tween(grade, beat, { Brightness = 0.05, Saturation = 0.25 })
	end)
	Ui.sound(S.Boom, 1, 0.3)
	Ui.sound(S.Fanfare, 0.6 + 0.3 * x)
	Ui.sound(S.Cheer, 0.8, 1, total + 1)

	-- The angles, in order (cycled for the rarest)
	local shots = {
		function()
			-- Worm's-eye from right in front, looking up as they slide at the lens
			local eye = feet + look * far * 0.75 + up * 0.03
			return CFrame.lookAt(eye, chest + up * 0.3), CFrame.lookAt(eye + look * 2, chest + up * 0.3), 72
		end,
		function()
			-- Side dolly, tracking along them
			local eye = chest + side * far * 0.9 + look * far * 0.25
			return CFrame.lookAt(eye, chest), CFrame.lookAt(eye - look * far * 0.5, chest), 55
		end,
		function()
			-- Crane down from overhead
			local eye = mid + up * 2.6 + look * far * 0.4 + side * far * 0.3
			return CFrame.lookAt(eye, mid), CFrame.lookAt(eye - up * 1.2 + look * far * 0.3, mid), 65
		end,
		function()
			-- Tight on the face, tilted
			local head = mid + up * 0.3
			local eye = head + look * (ext.Y * 0.55 + 3) - side * 1.5
			local tilt = CFrame.Angles(0, 0, math.rad(-8))
			return CFrame.lookAt(eye, head) * tilt, CFrame.lookAt(eye - look * 1.2, head) * tilt, 34
		end,
		function()
			-- Wide from behind them, the laser columns going up into the sky
			local eye = feet - look * far * 1.3 + up * 0.8 - side * far * 0.4
			return CFrame.lookAt(eye, mid + up * 1.2), CFrame.lookAt(eye - look * far * 0.4, mid + up * 1.6), 78
		end,
		function()
			-- Low orbit sweep from the other side
			local eye = feet - side * far * 0.9 + look * far * 0.6 + up * 0.2
			return CFrame.lookAt(eye, chest), CFrame.lookAt(eye + side * far * 0.9 + look * far * 0.3, chest), 60
		end,
	}

	for i = 1, beats do
		at(my, (i - 1) * beat, function()
			if not api.active() then
				return
			end
			local k = i / beats
			frame()
			local from, to, fov = shots[((i - 1) % #shots) + 1]()
			api.snap(from, fov)
			api.glide(to, 1.2, fov - 6)
			local tint = if rainbowMode then rainbow(i / beats) else (if i % 2 == 0 then Color3.new(1, 1, 1) else color)
			api.flash(tint, 0.16 + 0.1 * x, 0.22)
			api.shake(1.2 + 2.2 * x * k + 0.4 * k, 0.4 + 0.2 * x, if i % 2 == 0 then side else -look)
			grade.TintColor = Color3.new(1, 1, 1):Lerp(tint, 0.1 + 0.1 * x)
			grade.Contrast = 0.35 + 0.2 * k
			tween(grade, beat, { TintColor = Color3.new(1, 1, 1):Lerp(color, 0.15), Contrast = 0.15 })
			volley(8 + math.floor(14 * x * k + 4 * k), 90 + 220 * x, 0.6 + 1.6 * x, if rainbowMode then nil else tint)
			wave(0.4 + 0.6 * x * k)
			boom(k)
			if i % 2 == 1 then
				Ui.sound(S.Whoosh, 0.6, 0.7 + 0.1 * i)
			end
			-- A second slow-motion beat in the middle of the bigger cutscenes
			if i == math.ceil(beats / 2) and r >= 6 then
				GoalFx.SlowMo(0.4, 0.15 + 0.1 * x, 0.2, 0.05 + 0.05 * x)
			end
		end)
	end
	-- Two giant columns of light either side for Mythic and up
	if r >= 6 then
		at(my, beat * 0.5, function()
			frame()
			for _, s in { -1, 1 } do
				GoalBlast.Laser(feet + side * s * (far * 0.6), Vector3.yAxis, color, 400 + 300 * x, 3 + 5 * x, 0)
			end
			Ui.sound(S.Shimmer, 0.8, 0.8)
		end)
	end
	-- Lights back to normal and into the orbit
	at(my, total, function()
		running = false
		resetLighting(0.8)
		if api.active() then
			api.flash(Color3.new(1, 1, 1), 0.3, 0.3)
			api.orbit()
		end
	end)
	return total + 2.4
end

return Celebrate
