-- The loud part of a goal: explosions, fireworks, confetti and the screen going off.
-- power runs 0..1 (the zone the ball stopped in, so a Sunday League tap-in pops and a GOAT
-- Zone screamer nearly takes the stadium with it).
--   GoalBlast.Blast(pos, groundY, color, power)  explosion where the ball hits the net
--   GoalBlast.Fireworks(points, color, power)    rockets from behind the goal
--   GoalBlast.Confetti(emitter, color, count)    fires a confetti emitter made by Cannon()
--   GoalBlast.Cannon(parent)                     a confetti emitter on a part
--   GoalBlast.Screen(color, power)               impact lines and a pulsing coloured edge
--   GoalBlast.Impact(pos, dir, groundY, color, power, w, h)  lasers, shockwave rings, bass hits
--   GoalBlast.Laser(from, dir, color, length, width, delay?)  one neon bolt (cutscenes reuse it)
--   GoalBlast.Ring(pos, color, size, time)       a flat ring of light racing out on the grass
-- Everything is local to this client.
local TweenService = game:GetService("TweenService")

local Ui = require(script.Parent:WaitForChild("Ui"))

local GoalBlast = {}

local TEX = "rbxasset://textures/particles/"
local CORE = TEX .. "explosion01_core_main.dds"
local SMOKE = TEX .. "explosion01_smoke_main.dds"
local WAVE = TEX .. "explosion01_shockwave_main.dds"
local SPARK = TEX .. "sparkles_main.dds"
local FIRE_SPARK = TEX .. "fire_sparks_main.dds"
local SQUARE = TEX .. "SquareParticle.png"

local folder = Instance.new("Folder")
folder.Name = "GoalBlasts"
folder.Parent = workspace

local function part(props)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in props do
		p[k] = v
	end
	return p
end

local function tween(obj, time, props, style, dir)
	local tw = TweenService:Create(
		obj,
		TweenInfo.new(time, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out),
		props
	)
	tw:Play()
	return tw
end

local function emitter(parent, props)
	local e = Instance.new("ParticleEmitter")
	e.Rate = 0
	e.LightEmission = 1
	e.SpreadAngle = Vector2.new(180, 180)
	for k, v in props do
		e[k] = v
	end
	e.Parent = parent
	return e
end

local function seq(a, b)
	return NumberSequence.new({ NumberSequenceKeypoint.new(0, a), NumberSequenceKeypoint.new(1, b) })
end

local function lighter(c: Color3, k: number): Color3
	return c:Lerp(Color3.new(1, 1, 1), k)
end

-- Expanding ring of light on the grass
local function ring(pos: Vector3, color: Color3, size: number, time: number)
	local r = part({
		Shape = Enum.PartType.Cylinder,
		Color = color,
		Size = Vector3.new(0.25, 3, 3),
		CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.pi / 2),
		Parent = folder,
	})
	tween(r, time, { Size = Vector3.new(0.25, size, size), Transparency = 1 }).Completed:Connect(function()
		r:Destroy()
	end)
end

local function sound(id, volume, pitch)
	Ui.sound(id, volume, pitch)
end

-- The ball hits the back of the net and it goes off.
function GoalBlast.Blast(pos: Vector3, groundY: number, color: Color3, power: number)
	power = math.clamp(power, 0, 1)
	local holder = part({ Transparency = 1, Size = Vector3.new(1, 1, 1), CFrame = CFrame.new(pos), Parent = folder })

	-- Fireball core
	emitter(holder, {
		Texture = CORE,
		Color = ColorSequence.new(Color3.new(1, 1, 1), lighter(color, 0.3)),
		Size = seq(4 + 6 * power, 12 + 18 * power),
		Transparency = seq(0, 1),
		Lifetime = NumberRange.new(0.3, 0.5),
		Speed = NumberRange.new(2, 6),
		Rotation = NumberRange.new(0, 360),
	}):Emit(math.floor(4 + 6 * power))
	-- Shockwave sprite
	emitter(holder, {
		Texture = WAVE,
		Color = ColorSequence.new(lighter(color, 0.5)),
		Size = seq(2, 26 + 40 * power),
		Transparency = seq(0.1, 1),
		Lifetime = NumberRange.new(0.45),
		Speed = NumberRange.new(0),
	}):Emit(1 + math.floor(power * 2))
	-- Sparks flying everywhere
	emitter(holder, {
		Texture = FIRE_SPARK,
		Color = ColorSequence.new(lighter(color, 0.6), color),
		Size = seq(0.9 + 0.6 * power, 0),
		Transparency = seq(0, 0.3),
		Lifetime = NumberRange.new(0.6, 1.3),
		Speed = NumberRange.new(35, 70 + 50 * power),
		Drag = 3,
		Acceleration = Vector3.new(0, -45, 0),
	}):Emit(math.floor(50 + 150 * power))
	-- Smoke rolling out after
	emitter(holder, {
		Texture = SMOKE,
		LightEmission = 0,
		Color = ColorSequence.new(Color3.fromRGB(80, 80, 90), Color3.fromRGB(150, 150, 160)),
		Size = seq(5 + 4 * power, 14 + 14 * power),
		Transparency = seq(0.35, 1),
		Lifetime = NumberRange.new(1.2, 2.2),
		Speed = NumberRange.new(6, 14 + 10 * power),
		Drag = 2,
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-40, 40),
	}):Emit(math.floor(8 + 16 * power))

	-- Ball of light swelling out
	local ball = part({
		Shape = Enum.PartType.Ball,
		Color = lighter(color, 0.4),
		Size = Vector3.new(2, 2, 2),
		CFrame = CFrame.new(pos),
		Parent = folder,
	})
	local swell = 12 + 22 * power
	tween(ball, 0.4, { Size = Vector3.new(swell, swell, swell), Transparency = 1 }).Completed:Connect(function()
		ball:Destroy()
	end)

	-- Light flash
	local light = Instance.new("PointLight")
	light.Color = lighter(color, 0.3)
	light.Brightness = 10 + 10 * power
	light.Range = 30 + 30 * power
	light.Parent = holder
	tween(light, 0.7, { Brightness = 0 })

	-- Shockwaves across the grass (a second, wider one for the big zones)
	local ground = Vector3.new(pos.X, groundY + 0.12, pos.Z)
	ring(ground, color, 40 + 70 * power, 0.55)
	if power > 0.3 then
		task.delay(0.12, function()
			ring(ground + Vector3.new(0, 0.05, 0), Color3.new(1, 1, 1), 60 + 90 * power, 0.75)
		end)
	end

	-- Turf and glowing embers thrown into the air
	local chunks = math.floor(6 + 18 * power)
	for i = 1, chunks do
		local glow = i % 3 == 0
		local s = 0.4 + math.random() * (0.5 + 0.6 * power)
		local p = part({
			Anchored = false,
			CanCollide = true,
			Massless = true,
			Material = if glow then Enum.Material.Neon else Enum.Material.Grass,
			Color = if glow then color else Color3.fromRGB(60 + math.random(0, 30), 130 + math.random(0, 50), 55),
			Size = Vector3.new(s, s, s),
			CFrame = CFrame.new(pos + Vector3.new(math.random() - 0.5, math.random(), math.random() - 0.5) * 2)
				* CFrame.Angles(math.random() * 6, math.random() * 6, 0),
			Parent = folder,
		})
		local a = math.random() * math.pi * 2
		local out = 20 + math.random() * (25 + 40 * power)
		p.AssemblyLinearVelocity =
			Vector3.new(math.cos(a) * out, 30 + math.random() * (30 + 40 * power), math.sin(a) * out)
		p.AssemblyAngularVelocity = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 30
		task.delay(1.6 + math.random(), function()
			tween(p, 0.4, { Transparency = 1, Size = p.Size * 0.3 }).Completed:Connect(function()
				p:Destroy()
			end)
		end)
	end

	sound(Ui.Sounds.Boom, 0.6 + 0.4 * power, 1.05 - 0.25 * power)
	if power > 0.45 then
		task.delay(0.08, function()
			sound(Ui.Sounds.Boom, 0.7, 0.6)
		end)
	end
	task.delay(2.5, function()
		holder:Destroy()
	end)
end

-- One laser: a neon bolt that shoots out from `from` along dir, holds, then thins away
local function laser(from: Vector3, dir: Vector3, color: Color3, length: number, width: number, delay: number)
	task.delay(delay, function()
		local p = part({
			Color = color,
			Size = Vector3.new(width, width, 0.2),
			CFrame = CFrame.lookAt(from, from + dir),
			Parent = folder,
		})
		local core = part({
			Color = Color3.new(1, 1, 1),
			Size = Vector3.new(width * 0.4, width * 0.4, 0.2),
			CFrame = p.CFrame,
			Parent = folder,
		})
		local grow = 0.12
		for _, b in { p, core } do
			local w = b.Size.X
			tween(b, grow, {
				Size = Vector3.new(w, w, length),
				CFrame = CFrame.lookAt(from + dir * (length / 2), from + dir * length),
			}, Enum.EasingStyle.Quart)
		end
		task.delay(grow + 0.18, function()
			for _, b in { p, core } do
				tween(b, 0.45, { Size = Vector3.new(0.05, 0.05, length * 1.05), Transparency = 1 }).Completed:Connect(
					function()
						b:Destroy()
					end
				)
			end
		end)
	end)
end

-- The ball slamming into the back netting: lasers shooting out of the goal, shockwave rings
-- punching out along the shot, a cone of sparks and layered bass hits. dir: into the net.
-- w, h: the goal's size (the lasers fire from along the frame).
function GoalBlast.Impact(
	pos: Vector3,
	dir: Vector3,
	groundY: number,
	color: Color3,
	power: number,
	w: number,
	h: number
)
	power = math.clamp(power, 0, 1)
	local flat = Vector3.new(dir.X, 0, dir.Z)
	dir = if flat.Magnitude > 1e-3 then flat.Unit else Vector3.zAxis
	local across = dir:Cross(Vector3.yAxis)
	local hot = lighter(color, 0.35)

	-- Lasers: up and out of the goal, fanned across its width (more, longer, wider with power)
	local count = 3 + math.floor(power * 11 + 0.5)
	for i = 1, count do
		local u = if count > 1 then (i - 1) / (count - 1) - 0.5 else 0
		local from = Vector3.new(pos.X, groundY + h * (0.15 + 0.5 * math.random()), pos.Z) + across * u * w
		local aim = (Vector3.yAxis * (1.2 + math.random()) + dir * (0.4 + math.random() * 0.8) + across * u * 1.6).Unit
		local length = 70 + math.random() * 60 + 160 * power
		laser(
			from,
			aim,
			if i % 2 == 0 then hot else Color3.new(1, 1, 1):Lerp(color, 0.2),
			length,
			0.5 + 0.9 * power,
			(i % 4) * 0.03
		)
	end
	-- Two huge columns of light either side of the goal for the big zones
	if power > 0.5 then
		for _, side in { -1, 1 } do
			local from = Vector3.new(pos.X, groundY, pos.Z) + across * side * (w / 2 + 2)
			laser(from, Vector3.yAxis, hot, 260 + 200 * power, 3 + 3 * power, 0.05)
		end
	end

	-- Shockwave rings standing up across the shot, flying out of the back of the net
	local holder = part({
		Transparency = 1,
		Size = Vector3.new(1, 1, 1),
		CFrame = CFrame.lookAt(pos, pos + dir),
		Parent = folder,
	})
	local rings = emitter(holder, {
		Texture = WAVE,
		Color = ColorSequence.new(hot),
		Size = seq(3, 40 + 60 * power),
		Transparency = seq(0, 1),
		Lifetime = NumberRange.new(0.5 + 0.2 * power),
		Speed = NumberRange.new(10 + 30 * power),
		SpreadAngle = Vector2.new(0, 0),
		EmissionDirection = Enum.NormalId.Front,
		Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
	})
	local waves = 1 + math.floor(power * 3 + 0.5)
	task.spawn(function()
		for _ = 1, waves do
			if not holder.Parent then
				return
			end
			rings:Emit(1)
			task.wait(0.07)
		end
	end)
	-- Cone of sparks blown out along the shot
	emitter(holder, {
		Texture = SPARK,
		Color = ColorSequence.new(Color3.new(1, 1, 1), color),
		Size = seq(1 + power, 0),
		Transparency = seq(0, 0.2),
		Lifetime = NumberRange.new(0.4, 0.9),
		Speed = NumberRange.new(60, 110 + 80 * power),
		SpreadAngle = Vector2.new(35, 35),
		EmissionDirection = Enum.NormalId.Front,
		Drag = 4,
	}):Emit(math.floor(40 + 120 * power))
	-- A wider ring racing across the grass
	ring(Vector3.new(pos.X, groundY + 0.15, pos.Z), hot, 70 + 140 * power, 0.5 + 0.2 * power)

	-- Layered impact: sub thump, the crack on top, then the rumble
	sound(Ui.Sounds.Boom, 0.9, 0.45)
	sound(Ui.Sounds.Bounce, 1, 0.4)
	task.delay(0.02, function()
		sound(Ui.Sounds.Boom, 0.5 + 0.3 * power, 1.35)
	end)
	task.delay(0.12, function()
		sound(Ui.Sounds.Whoosh, 0.35 + 0.3 * power, 0.55)
	end)
	if power > 0.3 then
		task.delay(0.25, function()
			sound(Ui.Sounds.Boom, 0.6, 0.35)
		end)
	end
	task.delay(2, function()
		holder:Destroy()
	end)
end

-- One rocket: streaks up, then bursts into a shell of colour
local function rocket(from: Vector3, color: Color3, height: number, big: boolean)
	local r = part({
		Size = Vector3.new(0.6, 0.6, 1.4),
		Color = lighter(color, 0.5),
		CFrame = CFrame.new(from),
		Parent = folder,
	})
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, 0.3, 0)
	a0.Parent = r
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, -0.3, 0)
	a1.Parent = r
	local trail = Instance.new("Trail")
	trail.Attachment0 = a0
	trail.Attachment1 = a1
	trail.Color = ColorSequence.new(lighter(color, 0.6), color)
	trail.LightEmission = 1
	trail.Lifetime = 0.4
	trail.Transparency = seq(0, 1)
	trail.WidthScale = seq(1, 0)
	trail.Parent = r
	local top = from + Vector3.new((math.random() - 0.5) * 16, height, (math.random() - 0.5) * 16)
	r.CFrame = CFrame.lookAt(from, top)
	sound(Ui.Sounds.Whoosh, 0.25, 1.6 + math.random() * 0.3)
	tween(r, 0.75, { CFrame = CFrame.lookAt(top, top + (top - from)) }, Enum.EasingStyle.Quad).Completed:Connect(
		function()
			r.Transparency = 1
			-- The shell: a ring of colour, white twinkles that crackle after, and a flash
			local shell = emitter(r, {
				Texture = SPARK,
				Color = ColorSequence.new({
					ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
					ColorSequenceKeypoint.new(0.2, color),
					ColorSequenceKeypoint.new(1, color),
				}),
				Size = seq(if big then 2.2 else 1.6, 0),
				Transparency = seq(0, 0.2),
				Lifetime = NumberRange.new(1.1, 1.7),
				Speed = NumberRange.new(if big then 40 else 30, if big then 50 else 38),
				Drag = 2.5,
				Acceleration = Vector3.new(0, -10, 0),
			})
			shell:Emit(if big then 220 else 140)
			local light = Instance.new("PointLight")
			light.Color = color
			light.Brightness = 8
			light.Range = 60
			light.Parent = r
			tween(light, 0.9, { Brightness = 0 })
			sound(Ui.Sounds.Boom, 0.35, 1.5 + math.random() * 0.4)
			task.delay(0.55, function()
				local crackle = emitter(r, {
					Texture = SPARK,
					Color = ColorSequence.new(Color3.new(1, 1, 1)),
					Size = seq(0.9, 0),
					Lifetime = NumberRange.new(0.3, 0.6),
					Speed = NumberRange.new(20, 34),
					Drag = 2,
				})
				crackle:Emit(if big then 90 else 50)
				sound(Ui.Sounds.Sparkle, 0.3, 1.3)
			end)
			task.delay(2.4, function()
				r:Destroy()
			end)
		end
	)
end

-- Rockets from behind the goal, one after another. points: where they launch from.
function GoalBlast.Fireworks(points: { Vector3 }, color: Color3, power: number)
	local palette = { color, lighter(color, 0.5), Color3.fromRGB(255, 215, 90), Color3.new(1, 1, 1) }
	for i, from in points do
		task.delay((i - 1) * (0.22 - 0.08 * power) + math.random() * 0.08, function()
			local c = if i == 1 then color else palette[math.random(1, #palette)]
			rocket(from, c, 40 + math.random() * 30 + 30 * power, power > 0.5)
		end)
	end
end

-- A confetti cannon on a part; fire it with GoalBlast.Confetti
function GoalBlast.Cannon(parent: Instance)
	return emitter(parent, {
		Texture = SQUARE,
		LightEmission = 0.2,
		Size = seq(0.55, 0.45),
		Lifetime = NumberRange.new(2.5, 3.5),
		Speed = NumberRange.new(35, 60),
		SpreadAngle = Vector2.new(25, 25),
		Drag = 1.6,
		Acceleration = Vector3.new(0, -18, 0),
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-300, 300),
		EmissionDirection = Enum.NormalId.Top,
	})
end

function GoalBlast.Confetti(e: ParticleEmitter, color: Color3, count: number)
	e.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, color),
		ColorSequenceKeypoint.new(0.33, Color3.new(1, 1, 1)),
		ColorSequenceKeypoint.new(0.66, Color3.fromRGB(255, 215, 90)),
		ColorSequenceKeypoint.new(1, lighter(color, 0.4)),
	})
	e:Emit(count)
end

-- Anime impact lines bursting out from the middle and the screen edge glowing in the zone's
-- colour, pulsing harder the rarer the zone.
function GoalBlast.Screen(color: Color3, power: number)
	local gui = Ui.gui
	local root = Instance.new("Frame")
	root.Name = "GoalScreenFx"
	root.BackgroundTransparency = 1
	root.Size = UDim2.fromScale(1, 1)
	root.ZIndex = 40
	root.Parent = gui

	local lines = math.floor(18 + 22 * power)
	for i = 1, lines do
		local pivot = Instance.new("Frame")
		pivot.BackgroundTransparency = 1
		pivot.Size = UDim2.fromOffset(0, 0)
		pivot.Position = UDim2.fromScale(0.5, 0.42)
		pivot.Rotation = (i / lines) * 360 + math.random() * 8
		pivot.ZIndex = 40
		pivot.Parent = root
		local line = Instance.new("Frame")
		line.AnchorPoint = Vector2.new(0, 0.5)
		line.BorderSizePixel = 0
		line.BackgroundColor3 = if i % 3 == 0 then color else Color3.new(1, 1, 1)
		line.BackgroundTransparency = 0.15
		local len = 120 + math.random() * 220
		line.Size = UDim2.fromOffset(len, 3 + math.random() * (3 + 4 * power))
		line.Position = UDim2.fromOffset(90 + math.random() * 60, 0)
		line.ZIndex = 40
		line.Parent = pivot
		tween(line, 0.45 + math.random() * 0.2, {
			Position = UDim2.fromOffset(700 + math.random() * 300, 0),
			Size = UDim2.fromOffset(len * 0.4, 2),
			BackgroundTransparency = 1,
		})
	end

	-- Coloured glow around the screen edge
	local edges = {}
	for _, e in
		{
			{ UDim2.fromScale(1, 0.22), UDim2.fromScale(0, 0), 90 },
			{ UDim2.fromScale(1, 0.22), UDim2.fromScale(0, 0.78), -90 },
			{ UDim2.fromScale(0.16, 1), UDim2.fromScale(0, 0), 0 },
			{ UDim2.fromScale(0.16, 1), UDim2.fromScale(0.84, 0), 180 },
		}
	do
		local f = Instance.new("Frame")
		f.BorderSizePixel = 0
		f.BackgroundColor3 = color
		f.BackgroundTransparency = 1
		f.Size = e[1]
		f.Position = e[2]
		f.ZIndex = 39
		f.Parent = root
		local g = Instance.new("UIGradient")
		g.Rotation = e[3]
		g.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(1, 1),
		})
		g.Parent = f
		table.insert(edges, f)
	end
	local pulses = 1 + math.floor(power * 3)
	task.spawn(function()
		for _ = 1, pulses do
			for _, f in edges do
				f.BackgroundTransparency = 0.15
				tween(f, 0.32, { BackgroundTransparency = 1 })
			end
			task.wait(0.34)
		end
		root:Destroy()
	end)
end

GoalBlast.Laser = function(from: Vector3, dir: Vector3, color: Color3, length: number, width: number, delay: number?)
	laser(from, dir.Unit, color, length, width, delay or 0)
end
GoalBlast.Ring = ring
GoalBlast.Folder = folder

return GoalBlast
