-- Things that happen during a shot. Each entry in shot.actions is
--   { at = seconds into the shot, act = "<name>", ...fields }
-- (`at` is always the time; effects take their position from `where`.)
-- Points are set-relative Vector3s, or actor/prop names, or { "name", Vector3 offset }.
--
-- Characters
--   anim       who, name                     play a move (Actors.luau lists them)
--   walk/run   who, to, time, after?         walk or run to a point, then `after` move
--                                            (climb = true: up to the point's height, for stairs)
--   face       who, to                       turn to face a point or someone
--   lift       who, height, time             float up off the ground (or back down)
--   hide/show  who
--   appear     who, fx?, color?, aura?, anim? show a hidden actor with a bang. fx: "shockwave"
--                                            (default), "poof" (grey smoke), "pillar", "strike"
--   glowUp     who, into, color?, aura?, anim? `who` vanishes in a flash of light and the hidden
--                                            actor `into` takes their place, glowing
--   aura       who, kind, size?, bolts?      kinds: colour name, "rainbow", "lightning", "goat", "grey"
--   auraOff    who
--   silhouette who, on (default true)        black faceless silhouette, or on = "light" for a shape of bright light
--   trail      who, kind, width?, life?      trail behind a running actor ("lightning", "rainbow"...)
--   meter      who, to?, time?, color?, size?, jolt?, pop?, light?
--                                            the floating number counts to `to` and changes colour
--                                            (give the actor a `meter` first, see Meter.luau)
--   meterShake who, amount?, time?           the number rattles but doesn't change
--   meterGlitch who, time                    it jumps wildly between red minus numbers and gold
--   infinity   who, size?                    it snaps into a glowing infinity sign
--   cleats     who, kind?, size?             lightning crawls round the boots (kind: "black" or a colour)
--   boots      who, color?, glow?            golden boots over the ones they wear
--   eyes       who, color?                   glowing eyes
--   fall       who, time?                    falls flat on their back
--   hold       who, ball, time?              carry the ball in both hands (time: seconds to reach them);
--                                            another hold, a kick or drop ends it. Use with anim "offer"
--   hatch      who = { small, bigger, biggest }, steps = { s, s, s }, time, color?, shake?
--                                            a dark glowing silhouette grows in jumps and shakes harder
--                                            and harder (three hidden actors with silhouette = true)
--   slide      who, to, time, after?         knee slide, grass flying
--   cash       who|where, time, every?, size?, up?   dollar bills float up
-- On the screen (kit/Hud.luau): bar, zone, trade, upgrades, board, count, say
-- Ball
--   drop       ball, to?, time?              let the ball fall to the ground (to: where)
--   kick       who, ball, to, height, time, trail?, power?, rocket?, shockwave?, flash?, shake?
--                rocket = direction Vector3: the ball shoots off that way, faster and faster
--   roll       who, ball, dist, time          a feeble tap; the ball dribbles `dist` studs
--   wallKick   who, ball, to, time?           kick against a wall at `to`, ball rolls back
--   orbit      ball, around, radius, time, turns?, tilt?, from?   flies round something (from: degrees)
--   bonk       ball, who, from, time?        the ball comes from `from` and bounces off who's head
--   stop       ball                          frozen in mid-air
--   split      ball, time?                   cracks in two glowing halves that fly apart sideways
--   explode    ball, color?                  bursts into pieces
--   fly        ball, to, time, height?, from?  move a ball without a kick
-- World
--   crack      where, color, size, time      glowing cracks run over the ground
--   rays       where, color, size, time      beams of light shoot out
--   smoke      where, color, time, size?     thick smoke
--   shockwave  where, color, size, time      pillar  where, color, height, radius, time
--   burst      where, color, count, speed    strike  where, color   (lightning from the sky)
--   storm      who|where, time, every?, radius?, color?  lightning strikes around a spot
--   void       where, size, time, grow?      a swirling black hole opens in the ground
--   sink       ball, time?, depth?           the ball trembles, then goes straight down
--   swallow    what, time?                   the void eats it. what: "goal", a prop's name, or a
--                                            list of set part names
--   shards     where, color, count, speed, size, sharp?, clear?   broken pieces
--   glitch     time, count?                  coloured bars jump over the picture
--   flash      color, time                   full-screen flash
--   shake      amount, time                  camera shake
--   crowd      height (0 stops)              stadium fans jump
--   lighting   preset                        switch lighting mid-shot (day, dusk, night, space)
--   call       fn(ctx)                       anything else
local Actors = require(script.Parent.Actors)
local Fx = require(script.Parent.Fx)
local Sets = require(script.Parent.Sets)
local Util = require(script.Parent.Util)
local Void = require(script.Parent.Void)

local Actions = {}
local A = {}

local function who(ctx, a)
	return ctx:thing(a.who)
end

------------------------------------------------------------------------
-- Ball motion
------------------------------------------------------------------------

-- Arc from where the ball is to `to` (ground point), peaking `height` studs up
local function arc(ctx, ball, to: Vector3, height: number, time: number, ease: string?)
	local from = ball.part.Position
	local r = ball.size / 2
	to = to + Vector3.new(0, r, 0)
	local t0 = ctx.t
	local spinAxis = (to - from):Cross(Vector3.yAxis)
	spinAxis = if spinAxis.Magnitude > 0.01 then spinAxis.Unit else Vector3.xAxis
	ball.moving = (ball.moving or 0) + 1
	local id = ball.moving
	ctx:every(function()
		if ball.moving ~= id then
			return true
		end
		local a = math.clamp((ctx.t - t0) / time, 0, 1)
		local e = if ease then Util.ease(ease, a) else a
		local p = from:Lerp(to, e) + Vector3.new(0, 4 * height * e * (1 - e), 0)
		ball.part.CFrame = CFrame.new(p) * CFrame.fromAxisAngle(spinAxis, -(ctx.t - t0) * 14)
		return a >= 1
	end)
end

-- Straight line, accelerating, forever (until the shot ends)
local function rocket(ctx, ball, dir: Vector3, speed: number, accel: number)
	dir = dir.Unit
	local from = ball.part.Position
	local t0 = ctx.t
	ball.moving = (ball.moving or 0) + 1
	local id = ball.moving
	ctx:every(function()
		if ball.moving ~= id then
			return true
		end
		local t = ctx.t - t0
		local d = speed * t + 0.5 * accel * t * t
		ball.part.CFrame = CFrame.new(from + dir * d) * CFrame.Angles(t * 20, t * 7, 0)
		return false
	end)
end

function A.fly(ctx, a)
	local ball = ctx:thing(a.ball or "ball")
	if a.from then
		ball.part.CFrame = CFrame.new(ctx:point(a.from))
	end
	arc(ctx, ball, ctx:point(a.to), a.height or 0, a.time or 1, a.ease)
	if a.trail then
		Fx.trail(ctx, ball.part, a.trail, a.trailWidth or ball.size, a.trailLife)
	end
end

function A.kick(ctx, a)
	local actor = who(ctx, a)
	local ball = if a.ball ~= false then ctx:thing(a.ball or "ball") else nil
	if a.face then
		actor:face(a.face)
	end
	local power = a.power or 1
	actor:kick(power)
	ctx:after(Actors.CONTACT, function()
		local spot = if ball then ball.part.Position else actor:position()
		if a.shockwave or power >= 1.3 then
			Fx.shockwave(ctx, Vector3.new(spot.X, actor:position().Y, spot.Z), {
				color = a.color or "white",
				size = 14 * power,
				time = 0.5,
			})
			Fx.burst(ctx, spot, { color = a.color or "white", count = 30, speed = 25 })
		end
		if a.flash then
			Fx.flash(a.flash, 0.3)
		end
		if a.shake then
			ctx:shake(a.shake, 0.5)
		end
		if not ball then
			return
		end
		if a.trail then
			Fx.trail(ctx, ball.part, a.trail, a.trailWidth or ball.size, a.trailLife)
		end
		if a.rocket then
			rocket(ctx, ball, a.rocket, a.speed or 120, a.accel or 400)
		else
			arc(ctx, ball, ctx:point(a.to or Vector3.new(0, 0, 100)), a.height or 20, a.time or 1.5)
		end
	end)
end

function A.roll(ctx, a)
	local actor = who(ctx, a)
	local ball = ctx:thing(a.ball or "ball")
	actor:kick(a.power or 0.35)
	ctx:after(Actors.CONTACT, function()
		local from = ball.part.Position
		local dir = actor.base.LookVector
		local to = from + dir * (a.dist or 3)
		local t0 = ctx.t
		local time = a.time or 1.2
		local axis = dir:Cross(Vector3.yAxis)
		ball.moving = (ball.moving or 0) + 1
		local id = ball.moving
		ctx:every(function()
			if ball.moving ~= id then
				return true
			end
			local e = Util.ease("out", (ctx.t - t0) / time)
			local p = from:Lerp(to, e)
			local turn = (p - from).Magnitude / (ball.size / 2)
			ball.part.CFrame = CFrame.new(p) * CFrame.fromAxisAngle(axis, -turn)
			return e >= 1
		end)
	end)
end

function A.wallKick(ctx, a)
	local actor = who(ctx, a)
	local ball = ctx:thing(a.ball or "ball")
	local home = ball.part.Position
	actor:kick(a.power or 1)
	ctx:after(Actors.CONTACT, function()
		local hit = ctx:point(a.to)
		local time = a.time or 0.3
		arc(ctx, ball, hit - Vector3.new(0, ball.size / 2, 0), 0.6, time)
		ctx:after(time, function()
			Fx.burst(ctx, hit, { color = "white", count = 12, speed = 10, size = 0.8, dull = true, texture = "rbxasset://textures/particles/smoke_main.dds" })
			ctx:shake(0.12, 0.15)
			arc(ctx, ball, home - Vector3.new(0, ball.size / 2, 0), 0.8, a.back or 0.55, "out")
		end)
	end)
end

------------------------------------------------------------------------
-- Characters
------------------------------------------------------------------------

function A.anim(ctx, a)
	who(ctx, a):play(a.name)
end

function A.walk(ctx, a)
	who(ctx, a):moveTo(a.to, a.time or 1.5, a.gait or "walk", a.after, a.climb)
end

function A.run(ctx, a)
	who(ctx, a):moveTo(a.to, a.time or 1, a.gait or "run", a.after)
end

function A.face(ctx, a)
	who(ctx, a):face(a.to)
end

function A.lift(ctx, a)
	who(ctx, a):liftTo(a.height or 1, a.time or 0.5)
end

function A.hide(ctx, a)
	who(ctx, a):hide()
end

function A.show(ctx, a)
	who(ctx, a):show()
end

function A.aura(ctx, a)
	local actor = who(ctx, a)
	if actor.auraHandle then
		actor.auraHandle.stop()
	end
	actor.auraHandle = Fx.aura(ctx, actor, a.kind or "gold", { size = a.size, bolts = a.bolts })
end

function A.auraOff(ctx, a)
	local actor = who(ctx, a)
	if actor.auraHandle then
		actor.auraHandle.stop()
		actor.auraHandle = nil
	end
end

function A.silhouette(ctx, a)
	who(ctx, a):setSilhouette(a.on ~= false)
end

function A.trail(ctx, a)
	local actor = who(ctx, a)
	Fx.trail(ctx, actor:corePart(), a.kind or "lightning", (a.width or 2.5) * actor.scale, a.life or 0.5)
end

function A.appear(ctx, a)
	local actor = who(ctx, a)
	actor:show()
	local pos = actor:position()
	local fx = a.fx or "shockwave"
	local color = a.color or "white"
	if fx == "poof" then
		Fx.poof(ctx, pos, color)
	elseif fx == "pillar" then
		Fx.pillar(ctx, pos, { color = color })
		Fx.burst(ctx, pos + Vector3.new(0, 3, 0), { color = color, count = 50 })
	elseif fx == "strike" then
		Fx.strike(ctx, pos, color)
	else
		Fx.shockwave(ctx, pos, { color = color, size = 16, time = 0.55 })
		Fx.burst(ctx, pos + Vector3.new(0, 3, 0), { color = color, count = 50, speed = 22 })
	end
	if a.aura then
		A.aura(ctx, { who = a.who, kind = a.aura })
	end
	if a.anim then
		actor:play(a.anim)
	end
end

function A.meter(ctx, a)
	local m = who(ctx, a).meter
	assert(m, a.who .. " has no meter")
	m:set(a)
end

function A.meterShake(ctx, a)
	who(ctx, a).meter:shake(a.amount or 0.4, a.time or 0.4)
end

function A.cleats(ctx, a)
	Fx.cleats(ctx, who(ctx, a), a.kind, a.size)
end

function A.hold(ctx, a)
	local actor = who(ctx, a)
	local ball = ctx:thing(a.ball or "ball")
	local from = ball.part.Position
	local t0 = ctx.t
	ball.moving = (ball.moving or 0) + 1
	local id = ball.moving
	ctx:every(function()
		if ball.moving ~= id then
			return true
		end
		local l = actor.model:FindFirstChild("LeftHand") or actor.model:FindFirstChild("LeftArm")
		local r = actor.model:FindFirstChild("RightHand") or actor.model:FindFirstChild("RightArm")
		local spot = (l.Position + r.Position) / 2 + actor.base.LookVector * ball.size * 0.35
		ball.part.CFrame = CFrame.new(from:Lerp(spot, Util.ease("inOut", (ctx.t - t0) / (a.time or 0.01))))
		return false
	end)
end

function A.drop(ctx, a)
	local ball = ctx:thing(a.ball or "ball")
	local p = ball.part.Position
	local to = if a.to then ctx:point(a.to) else Vector3.new(p.X, ctx.origin.Y, p.Z)
	arc(ctx, ball, to, a.height or 0.2, a.time or 0.35, "in")
end

function A.glowUp(ctx, a)
	local old = who(ctx, a)
	local new = ctx:thing(a.into)
	local color = a.color or "gold"
	local pos = old:position()
	Fx.pillar(ctx, pos, { color = color, height = 80, radius = 3.5, time = 0.8 })
	Fx.burst(ctx, pos + Vector3.new(0, 3, 0), { color = color, count = 60, speed = 24 })
	Fx.shockwave(ctx, pos, { color = color, size = 12, time = 0.5 })
	old:hide()
	new.base = old.base
	new:show()
	A.aura(ctx, { who = a.into, kind = a.aura or color })
	new:play(a.anim or "cheer")
end

------------------------------------------------------------------------
-- World
------------------------------------------------------------------------

function A.shockwave(ctx, a)
	Fx.shockwave(ctx, ctx:point(a.where), { color = a.color, size = a.size, time = a.time, thickness = a.thickness })
end

function A.pillar(ctx, a)
	Fx.pillar(ctx, ctx:point(a.where), { color = a.color, height = a.height, radius = a.radius, time = a.time })
end

function A.burst(ctx, a)
	Fx.burst(ctx, ctx:point(a.where), { color = a.color, count = a.count, speed = a.speed, size = a.size })
end

function A.strike(ctx, a)
	Fx.strike(ctx, ctx:point(a.where), a.color, a.height)
end

function A.storm(ctx, a)
	local t0 = ctx.t
	local nextT = 0
	local every = a.every or 0.18
	local radius = a.radius or 8
	ctx:every(function()
		if ctx.t - t0 >= (a.time or 2) then
			return true
		end
		if ctx.t >= nextT then
			nextT = ctx.t + every * (0.5 + math.random())
			local center = if a.who then ctx:thing(a.who):position() else ctx:point(a.where)
			local ang = math.random() * math.pi * 2
			local p = center + Vector3.new(math.cos(ang), 0, math.sin(ang)) * radius * (0.4 + math.random() * 0.6)
			local color = a.color
			if color == "rainbow" then
				color = Util.rainbowAt(ctx.t * 3)
			end
			Fx.strike(ctx, p, color, a.height)
		end
		return false
	end)
end

function A.void(ctx, a)
	ctx.void = Void.open(ctx, ctx:point(a.where), { size = a.size, time = a.time, ease = a.ease, grow = a.grow })
end

function A.sink(ctx, a)
	local ball = ctx:thing(a.ball or "ball")
	local from = ball.part.CFrame
	local t0 = ctx.t
	local time = a.time or 0.8
	ball.moving = (ball.moving or 0) + 1
	local id = ball.moving
	ctx:every(function()
		if ball.moving ~= id then
			return true
		end
		local k = math.clamp((ctx.t - t0) / time, 0, 1)
		local fall = math.max(0, k - 0.6) / 0.4
		local rattle = Vector3.new(math.random() - 0.5, math.random() * 0.4, math.random() - 0.5) * 0.25 * k * (1 - fall)
		ball.part.CFrame = from * CFrame.Angles(0, (k * 5) ^ 2, 0) + rattle - Vector3.new(0, (a.depth or 4) * fall * fall, 0)
		return k >= 1
	end)
end

local GOAL = { GoalPost = true, Crossbar = true, GoalNet = true, GoalNetSide = true, GoalNetTop = true }
function A.swallow(ctx, a)
	assert(ctx.void, "swallow needs a void first")
	local want = GOAL
	if type(a.what) == "table" then
		want = {}
		for _, n in a.what do
			want[n] = true
		end
	end
	local parts = {}
	local prop = type(a.what) == "string" and ctx.things[a.what]
	if prop then
		for _, d in (prop.model or prop.part.Parent):GetDescendants() do
			if d:IsA("BasePart") and (prop.model or d == prop.part) then
				table.insert(parts, d)
			end
		end
		Void.swallow(ctx, ctx.void, parts, a.time)
		return
	end
	for _, d in ctx.set.folder:GetChildren() do
		if want[d.Name] and d:IsA("BasePart") then
			table.insert(parts, d)
		end
	end
	Void.swallow(ctx, ctx.void, parts, a.time)
end

function A.meterGlitch(ctx, a)
	who(ctx, a).meter:glitch(a.time or 1)
end

function A.infinity(ctx, a)
	who(ctx, a).meter:infinity(a.size)
end

function A.boots(ctx, a)
	Fx.boots(ctx, who(ctx, a), a.color, a.glow)
end

function A.eyes(ctx, a)
	Fx.eyes(ctx, who(ctx, a), a.color)
end

function A.fall(ctx, a)
	local actor = who(ctx, a)
	local base = actor.base
	local t0 = ctx.t
	ctx:every(function()
		local k = math.clamp((ctx.t - t0) / (a.time or 0.45), 0, 1)
		actor.base = base * CFrame.new(0, 0.5 * k * actor.scale, 0) * CFrame.Angles(k * k * 1.5, 0, 0)
		return k >= 1
	end)
end

function A.orbit(ctx, a)
	local ball = ctx:thing(a.ball or "ball")
	local center = ctx:point(a.around)
	local t0 = ctx.t
	local tilt = CFrame.Angles(math.rad(a.tilt or 20), 0, math.rad(a.roll or 0))
	ball.moving = (ball.moving or 0) + 1
	local id = ball.moving
	if a.trail then
		Fx.trail(ctx, ball.part, a.trail, a.trailWidth or ball.size, a.trailLife)
	end
	ctx:every(function()
		if ball.moving ~= id then
			return true
		end
		local k = math.clamp((ctx.t - t0) / (a.time or 2), 0, 1)
		local ang = math.rad(a.from or 0) + k * (a.turns or 1) * 2 * math.pi
		ball.part.CFrame = CFrame.new(center) * tilt * CFrame.Angles(0, ang, 0) * CFrame.new(0, 0, a.radius or 10) * CFrame.Angles(0, 0, k * 40)
		return k >= 1
	end)
end

function A.bonk(ctx, a)
	local ball = ctx:thing(a.ball or "ball")
	local actor = who(ctx, a)
	local time = a.time or 0.35
	local from = ctx:point(a.from)
	local t0 = ctx.t
	ball.moving = (ball.moving or 0) + 1
	local id = ball.moving
	local hit
	ctx:every(function()
		if ball.moving ~= id then
			return true
		end
		local t = ctx.t - t0
		local head = actor.model:FindFirstChild("Head").Position
		if t < time then
			ball.part.CFrame = CFrame.new(from:Lerp(head, t / time)) * CFrame.Angles(t * 20, 0, 0)
			return false
		end
		if not hit then
			hit = head + (from - head).Unit * ball.size / 2
			Fx.burst(ctx, head, { color = "gold", count = 26, speed = 14, size = 1 })
			ctx:shake(0.5, 0.3)
		end
		local k = t - time
		local away = (from - head) * Vector3.new(1, 0, 1)
		ball.part.CFrame = CFrame.new(hit + away.Unit * k * 7 + Vector3.new(0, 14 * k - 30 * k * k, 0)) * CFrame.Angles(-k * 14, 0, 0)
		return k > 1.2
	end)
end

function A.stop(ctx, a)
	local ball = ctx:thing(a.ball or "ball")
	ball.moving = (ball.moving or 0) + 1
end

function A.explode(ctx, a)
	local ball = ctx:thing(a.ball or "ball")
	A.stop(ctx, a)
	local at = if ball.look == "glass" then ball.model:GetPivot().Position else ball.part.Position
	if ball.look == "glass" then
		Fx.shards(ctx, at, { color = { "cyan", "white", "lightning" }, count = 90, size = 5, sharp = true, clear = 0.2, spread = 14, speed = 60, up = 26 })
		ball:destroy()
		ball.gone = true
		return
	end
	local color = a.color or (if ball.look == "rock" then { "rock", "rockDark" } elseif ball.look == "meteor" then { "coal", "orange" } else "white")
	Fx.shards(ctx, at, { color = color, count = a.count or 30, size = ball.size * 0.28, spread = ball.size * 0.3, speed = a.speed or 26, push = a.push })
	Fx.burst(ctx, at, { color = a.burst or (if ball.look == "meteor" then "orange" else "white"), count = 40, speed = 26, size = ball.size * 0.5 })
	ball:destroy()
	ball.gone = true
end

function A.split(ctx, a)
	local ball = ctx:thing(a.ball or "ball")
	A.stop(ctx, a)
	local at, d = ball.part.Position, ball.size
	ball:destroy()
	ball.gone = true
	local halves = {}
	for _, side in { -1, 1 } do
		local shell = Util.part({ Name = "Half", Size = Vector3.new(d * 0.5, d, d), Color = Util.color("coal"), Material = Enum.Material.Slate, Parent = ctx.folder })
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = shell
		local inside = Util.part({ Name = "Half", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.12, d * 0.86, d * 0.86), Color = Color3.fromRGB(255, 150, 40), Material = Enum.Material.Neon, Parent = ctx.folder })
		local core = Util.part({ Name = "Half", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.16, d * 0.5, d * 0.5), Color = Color3.fromRGB(255, 235, 150), Material = Enum.Material.Neon, Parent = ctx.folder })
		local light = Instance.new("PointLight")
		light.Color = Color3.fromRGB(255, 150, 60)
		light.Range = d * 4
		light.Brightness = 2
		light.Parent = inside
		table.insert(halves, { side, shell, inside, core })
	end
	local t0, time = ctx.t, a.time or 0.9
	local floor = ctx.origin.Y + d / 4
	ctx:every(function()
		local k = math.clamp((ctx.t - t0) / time, 0, 1)
		local out = Util.ease("out", k)
		for _, h in halves do
			local y = Util.lerp(at.Y, floor, k * k) + 5 * k * (1 - k)
			local cf = CFrame.new(at.X + h[1] * (0.1 + (a.dist or 5) * out), y, at.Z + out * (a.push or 2)) * CFrame.Angles(0, h[1] * out * -0.5, h[1] * out * -1.35)
			h[2].CFrame = cf * CFrame.new(h[1] * d * 0.22, 0, 0)
			h[3].CFrame = cf * CFrame.new(h[1] * d * -0.02, 0, 0)
			h[4].CFrame = cf * CFrame.new(h[1] * d * -0.035, 0, 0)
		end
		return false
	end)
	Fx.shards(ctx, at, { color = { "coal", "orange" }, count = 34, size = d * 0.16, spread = d * 0.3, speed = 24 })
	Fx.burst(ctx, at, { color = "orange", count = 60, speed = 34, size = d * 0.5 })
end

function A.shards(ctx, a)
	Fx.shards(ctx, ctx:point(a.where), a)
end

function A.glitch(ctx, a)
	Fx.glitch(ctx, a.time or 0.5, a.count)
end

function A.flash(_ctx, a)
	Fx.flash(a.color or "white", a.time or 0.35)
end

function A.shake(ctx, a)
	ctx:shake(a.amount or 0.5, a.time or 0.5)
end

function A.crowd(ctx, a)
	ctx.set.bounce = a.height or 1.2
	ctx:keep(function()
		ctx.set.bounce = 0
	end)
end

function A.lighting(_ctx, a)
	Sets.light(a.preset)
end

function A.hatch(ctx, a)
	local color = Util.color(a.color or "cyan")
	local now
	for i, name in a.who do
		local actor = ctx:thing(name)
		ctx:after(a.steps[i], function()
			if now then
				now:hide()
			end
			now = actor
			actor:show()
			actor:setSilhouette(true)
			actor:setGlow(color)
			local pos = actor:position()
			Fx.shockwave(ctx, pos, { color = color, size = 9 * i, time = 0.4 })
			Fx.burst(ctx, pos + Vector3.new(0, 2 * i, 0), { color = color, count = 22 * i, speed = 10 + 6 * i })
			ctx:shake(0.15 * i, 0.3)
		end)
	end
	local t0 = ctx.t
	ctx:every(function()
		local a1 = math.clamp((ctx.t - t0) / a.time, 0, 1)
		if now then
			now.jitter = (a.shake or 0.4) * a1 * (0.5 + 0.5 * math.abs(math.sin(ctx.t * 5)))
			if a1 >= 1 then
				now.jitter = 0
			end
		end
		return a1 >= 1
	end)
end

function A.slide(ctx, a)
	local actor = who(ctx, a)
	actor:moveTo(a.to, a.time, "kneeSlide", a.after or "kneeSlide")
	local n = 0
	ctx:every(function()
		n += 1
		if n % 4 == 0 then
			Fx.burst(ctx, actor:position() + Vector3.new(0, 0.3, 0), { color = Color3.fromRGB(110, 200, 90), count = 6, speed = 9 })
		end
		return n > a.time * 60
	end)
end

function A.cash(ctx, a)
	Fx.cash(ctx, function()
		return if a.who then who(ctx, a):position() + Vector3.new(0, 4, 0) else ctx:at(a.where)
	end, a)
end

function A.crack(ctx, a)
	Fx.crack(ctx, ctx:at(a.where), a)
end

function A.rays(ctx, a)
	Fx.rays(ctx, ctx:at(a.where), a)
end

function A.smoke(ctx, a)
	Fx.smoke(ctx, ctx:at(a.where), a)
end

for name, make in require(script.Parent.Hud) do
	A[name] = make
end

function A.call(ctx, a)
	a.fn(ctx)
end

function Actions.run(ctx, a)
	local fn = A[a.act]
	if not fn then
		warn("[AdStudio] unknown action:", a.act)
		return
	end
	local ok, err = pcall(fn, ctx, a)
	if not ok then
		warn("[AdStudio] action " .. tostring(a.act) .. " at " .. tostring(a.at) .. " failed:", err)
	end
end

Actions.List = A
return Actions
