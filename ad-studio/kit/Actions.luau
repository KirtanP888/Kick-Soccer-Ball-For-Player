-- Things that happen during a shot. Each entry in shot.actions is
--   { at = seconds into the shot, act = "<name>", ...fields }
-- (`at` is always the time; effects take their position from `where`.)
-- Points are set-relative Vector3s, or actor/prop names, or { "name", Vector3 offset }.
--
-- Characters
--   anim       who, name                     play a move (Actors.luau lists them)
--   walk/run   who, to, time, after?         walk or run to a point, then `after` move
--   face       who, to                       turn to face a point or someone
--   lift       who, height, time             float up off the ground (or back down)
--   hide/show  who
--   appear     who, fx?, color?, aura?, anim? show a hidden actor with a bang. fx: "shockwave"
--                                            (default), "poof" (grey smoke), "pillar", "strike"
--   glowUp     who, into, color?, aura?, anim? `who` vanishes in a flash of light and the hidden
--                                            actor `into` takes their place, glowing
--   aura       who, kind, size?, bolts?      kinds: colour name, "rainbow", "lightning", "goat", "grey"
--   auraOff    who
--   silhouette who, on (default true)        black faceless silhouette
--   trail      who, kind, width?, life?      trail behind a running actor ("lightning", "rainbow"...)
--   meter      who, to?, time?, color?, size?, jolt?, pop?, light?
--                                            the floating number counts to `to` and changes colour
--                                            (give the actor a `meter` first, see Meter.luau)
--   meterShake who, amount?, time?           the number rattles but doesn't change
--   cleats     who, kind?, size?             lightning crawls round the boots (kind: "black" or a colour)
--   hold       who, ball, time?              carry the ball in both hands (time: seconds to reach them);
--                                            another hold, a kick or drop ends it. Use with anim "offer"
-- Ball
--   drop       ball, to?, time?              let the ball fall to the ground (to: where)
--   kick       who, ball, to, height, time, trail?, power?, rocket?, shockwave?, flash?, shake?
--                rocket = direction Vector3: the ball shoots off that way, faster and faster
--   roll       who, ball, dist, time          a feeble tap; the ball dribbles `dist` studs
--   wallKick   who, ball, to, time?           kick against a wall at `to`, ball rolls back
--   fly        ball, to, time, height?, from?  move a ball without a kick
-- World
--   shockwave  where, color, size, time      pillar  where, color, height, radius, time
--   burst      where, color, count, speed    strike  where, color   (lightning from the sky)
--   storm      who|where, time, every?, radius?, color?  lightning strikes around a spot
--   void       where, size, time, grow?      a swirling black hole opens in the ground
--   sink       ball, time?, depth?           the ball trembles, then goes straight down
--   swallow    what, time?                   the void eats it. what: "goal", a prop's name, or a
--                                            list of set part names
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
	who(ctx, a):moveTo(a.to, a.time or 1.5, a.gait or "walk", a.after)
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
