-- Plays a video (a list of shots, see ad-studio/videos/) from start to finish.
local ContentProvider = game:GetService("ContentProvider")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")

local Actions = require(script.Parent.Actions)
local Actors = require(script.Parent.Actors)
local Cam = require(script.Parent.Cam)
local Meter = require(script.Parent.Meter)
local Props = require(script.Parent.Props)
local Sets = require(script.Parent.Sets)

local Runner = {}

------------------------------------------------------------------------
-- Shot context: what actions, actors, effects and the camera share during one shot
------------------------------------------------------------------------

local Ctx = {}
Ctx.__index = Ctx

local function newCtx(set)
	local folder = Instance.new("Folder")
	folder.Name = "AdShot"
	folder.Parent = workspace
	return setmetatable({
		set = set,
		origin = set.origin,
		folder = folder,
		things = {},
		actors = {},
		updaters = {},
		cleanups = {},
		t = 0,
		shakeAmp = 0,
		shakeUntil = 0,
	}, Ctx)
end

function Ctx:at(v: Vector3): Vector3
	return self.origin + v
end

function Ctx:thing(name: string)
	local th = self.things[name]
	if not th then
		error("nothing called '" .. tostring(name) .. "' in this shot (add it to actors or props)", 2)
	end
	return th
end

-- Vector3 (set-relative), a name, or { name, offset }
function Ctx:point(p): Vector3
	local kind = typeof(p)
	if kind == "Vector3" then
		return self.origin + p
	elseif kind == "string" then
		return self:thing(p):aimPoint()
	elseif kind == "table" then
		return self:point(p[1]) + (p[2] or Vector3.zero)
	end
	return self.origin
end

-- fn(dt) runs every frame until it returns true
function Ctx:every(fn)
	table.insert(self.updaters, fn)
end

function Ctx:after(delay: number, fn)
	local at = self.t + delay
	self:every(function()
		if self.t >= at then
			fn()
			return true
		end
		return false
	end)
end

-- Runs (function) or destroys (Instance) x when the shot ends
function Ctx:keep(x)
	table.insert(self.cleanups, x)
end

function Ctx:shake(amount: number, time: number)
	self.shakeAmp = math.max(self.shakeAmp, amount)
	self.shakeUntil = math.max(self.shakeUntil, self.t + time)
	self.shakeTime = time
end

function Ctx:step(dt: number)
	local ups = self.updaters
	for i = #ups, 1, -1 do
		local ok, done = pcall(ups[i], dt)
		if not ok then
			warn("[AdStudio]", done)
		end
		if not ok or done then
			table.remove(ups, i)
		end
	end
	for _, actor in self.actors do
		local ok, err = pcall(actor.update, actor, dt)
		if not ok then
			warn("[AdStudio] " .. actor.name .. ":", err)
		end
		if actor.meter then
			actor.meter:update(dt)
		end
	end
	if self.set.tick then
		self.set.tick(self.t)
	end
end

function Ctx:cleanup()
	for _, x in self.cleanups do
		if type(x) == "function" then
			pcall(x)
		elseif typeof(x) == "Instance" then
			x:Destroy()
		end
	end
	for _, th in self.things do
		th:destroy()
	end
	self.folder:Destroy()
end

------------------------------------------------------------------------
-- Screen: no UI, black cover, optional letterbox
------------------------------------------------------------------------

local gui, cover
local function screen(settings)
	for _ = 1, 20 do
		local ok = pcall(function()
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All, false)
		end)
		pcall(function()
			StarterGui:SetCore("TopbarEnabled", false)
		end)
		if ok then
			break
		end
		task.wait(0.1)
	end
	local pg = Players.LocalPlayer:WaitForChild("PlayerGui")
	gui = Instance.new("ScreenGui")
	gui.Name = "AdScreen"
	gui.IgnoreGuiInset = true
	gui.ScreenInsets = Enum.ScreenInsets.None
	gui.DisplayOrder = 10
	gui.ResetOnSpawn = false
	gui.Parent = pg
	cover = Instance.new("Frame")
	cover.Size = UDim2.fromScale(1, 1)
	cover.BackgroundColor3 = Color3.new(0, 0, 0)
	cover.BorderSizePixel = 0
	cover.ZIndex = 10
	cover.Parent = gui
	if settings.Letterbox then
		local bars = {}
		for i = 1, 2 do
			local f = Instance.new("Frame")
			f.BackgroundColor3 = Color3.new(0, 0, 0)
			f.BorderSizePixel = 0
			f.Parent = gui
			bars[i] = f
		end
		local function fit()
			local size = gui.AbsoluteSize
			local w = math.max(0, (size.X - size.Y * 9 / 16) / 2)
			bars[1].Size = UDim2.new(0, w, 1, 0)
			bars[2].Size = UDim2.new(0, w, 1, 0)
			bars[2].Position = UDim2.new(1, -w, 0, 0)
		end
		gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
		fit()
	end
end

------------------------------------------------------------------------
-- Playing
------------------------------------------------------------------------

local SETTLE = 2

local blur
-- hold: seconds to sit on the first frame behind the black cover before the shot starts. A new
-- avatar's hair takes a moment to show, and the first scene takes about 4 s to draw its lights.
local function playShot(shot, settings, hold: number?)
	local set = Sets.get(shot.set)
	Sets.light(shot.lighting or set.lighting)
	local ctx = newCtx(set)
	-- shot.hide: names of set parts to take away for this shot
	for _, d in if shot.hide then set.folder:GetChildren() else {} do
		if table.find(shot.hide, d.Name) then
			d.Parent = nil
			ctx:keep(function()
				d.Parent = set.folder
			end)
		end
	end
	for name, spec in shot.props or {} do
		local prop = Props.new(ctx, name, spec)
		ctx.things[name] = prop
		if spec.meter then
			-- (a meter only needs to know where the top of its thing is)
			prop.meter = Meter.new(ctx, {
				scale = 1,
				model = prop.part,
				centerCF = function()
					return CFrame.new(prop.part.Position + Vector3.new(0, prop.size / 2 - 2, 0))
				end,
			}, spec.meter)
			ctx:every(function(dt)
				prop.meter:update(dt)
				return false
			end)
		end
	end
	for name, spec in shot.actors or {} do
		local actor = Actors.new(ctx, name, spec)
		ctx.things[name] = actor
		table.insert(ctx.actors, actor)
		if spec.meter then
			actor.meter = Meter.new(ctx, actor, spec.meter)
		end
	end
	for name, spec in shot.actors or {} do
		if type(spec.face) == "string" then
			ctx.things[name]:face(spec.face)
			ctx.things[name]:update(0)
		end
		if spec.aura then
			Actions.run(ctx, { act = "aura", who = name, kind = spec.aura })
		end
	end
	local actions = table.clone(shot.actions or {})
	table.sort(actions, function(a, b)
		return (a.at or 0) < (b.at or 0)
	end)

	local camera = workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Scriptable
	local dur = shot.duration or 3
	local speed = settings.Speed or 1
	local nextAction = 1
	local lastDir
	local seed = math.random() * 100

	if hold then
		cover.Visible = true
	end
	local startAt = os.clock() + (hold or 0)

	local function frame(dt)
		dt *= speed
		local waiting = os.clock() < startAt
		if waiting then
			dt = 0
		elseif hold then
			hold = nil
			dt = 0
			cover.Visible = false
		end
		if settings.FreezeAt and ctx.t >= settings.FreezeAt then
			dt = 0
		end
		ctx.t += dt
		local t = ctx.t
		while not waiting and actions[nextAction] and (actions[nextAction].at or 0) <= t do
			Actions.run(ctx, actions[nextAction])
			nextAction += 1
		end
		ctx:step(dt)

		local pos, look, fov, roll = Cam.frame(shot.camera or {}, ctx, t, dur)
		if t < ctx.shakeUntil then
			local left = (ctx.shakeUntil - t) / (ctx.shakeTime or 0.5)
			local amp = ctx.shakeAmp * math.clamp(left, 0, 1)
			local n = t * 28
			local off = Vector3.new(math.noise(n, seed), math.noise(seed, n), math.noise(n, n + seed)) * amp * 2
			pos += off
			look += off * 0.5
		else
			ctx.shakeAmp = 0
		end
		local dir = look - pos
		local cf = if math.abs(dir.Unit.Y) > 0.995
			then CFrame.lookAt(pos, look, Vector3.zAxis)
			else CFrame.lookAt(pos, look)
		camera.CFrame = cf * CFrame.Angles(0, 0, roll)
		camera.FieldOfView = fov
		-- Motion blur on fast turns (whip pans)
		if lastDir and dt > 0 and (shot.camera or {}).move ~= "cuts" then
			local turn = math.acos(math.clamp(lastDir:Dot(dir.Unit), -1, 1)) / dt
			blur.Size = math.clamp((turn - 2.5) * 3, 0, 22)
		end
		lastDir = dir.Unit
	end

	-- First frame before anything is drawn, so the cut is clean (with a hold, the cover is up)
	frame(0)
	RunService:BindToRenderStep("AdShot", Enum.RenderPriority.Camera.Value + 1, frame)
	while ctx.t < dur do
		RunService.RenderStepped:Wait()
	end
	RunService:UnbindFromRenderStep("AdShot")
	blur.Size = 0
	ctx:cleanup()
end

local function findShot(video, which)
	if type(which) == "number" then
		return video.shots[which]
	end
	for _, shot in video.shots do
		if shot.name == which then
			return shot
		end
	end
	return nil
end

function Runner.play(video, settings)
	screen(settings)
	blur = Instance.new("BlurEffect")
	blur.Size = 0
	blur.Parent = Lighting

	-- Get everything ready behind the black cover
	local actorsFolder = ReplicatedStorage:WaitForChild("AdActors")
	while not actorsFolder:GetAttribute("Ready") do
		task.wait(0.1)
	end
	Actors.preload()
	-- Hair and faces stream in; load them now so they're there in the first frame
	pcall(function()
		ContentProvider:PreloadAsync(actorsFolder:GetDescendants())
	end)
	local only = if settings.OnlyShot ~= nil then findShot(video, settings.OnlyShot) else nil
	if settings.OnlyShot ~= nil and not only then
		warn("[AdStudio] no shot called", settings.OnlyShot)
	end
	for _, shot in (if only then { only } else video.shots) do
		Sets.get(shot.set)
		task.wait()
	end
	local hold: number? = settings.PreRoll or 2

	repeat
		if only then
			playShot(only, settings, hold)
			hold = settings.ShotHold
		else
			local first = 1
			if settings.FromShot ~= nil then
				for i, shot in video.shots do
					if i == settings.FromShot or shot.name == settings.FromShot then
						first = i
					end
				end
			end
			local last = math.min(settings.ToShot or #video.shots, #video.shots)
			for i = first, last do
				local shot = video.shots[i]
				local ok, err = pcall(playShot, shot, settings, hold)
				hold = settings.ShotHold
				-- A place just arrived at takes a moment to draw its lights
				if hold and video.shots[i + 1] and video.shots[i + 1].set ~= shot.set then
					hold = math.max(hold, SETTLE)
				end
				if not ok then
					warn("[AdStudio] shot " .. i .. " (" .. tostring(shot.name) .. ") failed:", err)
				end
			end
		end
	until not (only or settings.Loop)

	-- End on black so the recording has a clean last frame
	cover.Visible = true
	print("[AdStudio] video finished")
end

return Runner
