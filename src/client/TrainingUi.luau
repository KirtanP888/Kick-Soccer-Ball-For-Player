-- Training ground on the client: pick a penalty or free kick, aim at the goal, time the
-- power bar. The server decides the result; this draws the ball, wall and keeper.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Roster = require(Shared:WaitForChild("Roster"))
local Rig = require(Shared:WaitForChild("Rig"))
local Training = require(Shared:WaitForChild("Training"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local Ui = require(script.Parent:WaitForChild("Ui"))
local Aim = require(script.Parent:WaitForChild("Aim"))
local KickAnim = require(script.Parent:WaitForChild("KickAnim"))

local new, text, button, corner, stroke, sound = Ui.new, Ui.text, Ui.button, Ui.corner, Ui.stroke, Ui.sound
local S = Ui.Sounds

local TrainingUi = {}

local player = Players.LocalPlayer
local api -- camera, HUD and effects from Main.client (see TrainingUi.Init)

local active = false
local entering = false
local phase = "idle" -- idle | aim | power | busy
local kind = "penalty"
local info = nil -- latest { balls, nextIn, rewards, bay, level, maxBalls, regen, upgradeCost }
local nextBallAt = 0
local origin = Vector3.zero
local aimX, aimY = 0, 3
local power = 0
local powerStart = 0
local session = 0 -- bumps on every enter / leave so old shot animations stop
local ball, reticle, keeper, folder
local wall = {}
local conn = nil

------------------------------------------------------------------------
-- Screen
------------------------------------------------------------------------

local root = new("Frame", {
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1,
	Visible = false,
	Parent = Ui.gui,
})
local dock = new("Frame", {
	Size = UDim2.fromOffset(600, 232),
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -14),
	BackgroundTransparency = 1,
	Parent = root,
})
local dockScale = new("UIScale", { Parent = dock })
local hint = text({
	Text = "",
	Size = UDim2.fromOffset(600, 28),
	Position = UDim2.fromOffset(0, 0),
	TextColor3 = Color3.fromRGB(255, 220, 90),
	Parent = dock,
})
local barFrame = new("Frame", {
	Size = UDim2.fromOffset(440, 30),
	Position = UDim2.fromOffset(80, 34),
	BackgroundColor3 = Color3.fromRGB(20, 20, 30),
	Visible = false,
	Parent = dock,
}, { corner(10), stroke(3) })
new("Frame", {
	Size = UDim2.fromScale(Training.SweetTo - Training.SweetFrom, 1),
	Position = UDim2.fromScale(Training.SweetFrom, 0),
	BackgroundColor3 = Color3.fromRGB(70, 220, 90),
	BorderSizePixel = 0,
	Parent = barFrame,
})
local barMark = new("Frame", {
	Size = UDim2.new(0, 8, 1, 14),
	Position = UDim2.fromOffset(-4, -7),
	BackgroundColor3 = Color3.new(1, 1, 1),
	ZIndex = 3,
	Parent = barFrame,
}, { corner(4), stroke(2) })
local shootButton = button(
	{ Size = UDim2.fromOffset(220, 66), Position = UDim2.fromOffset(190, 74), Parent = dock },
	"SHOOT!",
	Color3.fromRGB(60, 200, 80)
)
local ballsLabel = text({
	Text = "",
	Size = UDim2.fromOffset(600, 24),
	Position = UDim2.fromOffset(0, 146),
	Parent = dock,
})
local kindColors = {
	penalty = Color3.fromRGB(80, 150, 255),
	freekick = Color3.fromRGB(255, 170, 40),
	long = Color3.fromRGB(230, 80, 120),
}
local kindButtons = {}
for i, id in Training.Order do
	kindButtons[id] = button(
		{ Size = UDim2.fromOffset(194, 58), Position = UDim2.fromOffset((i - 1) * 203, 174), Parent = dock },
		Training.Kinds[id].name,
		kindColors[id]
	)
end
local leaveButton = button(
	{ Size = UDim2.fromOffset(150, 52), Position = UDim2.new(0, 18, 0.5, -26), Parent = root },
	"LEAVE",
	Color3.fromRGB(230, 60, 60)
)
-- Training Ground upgrade: more balls, faster return
local upgradeButton = button(
	{ Size = UDim2.fromOffset(150, 74), Position = UDim2.new(0, 18, 0.5, 36), Parent = root },
	"",
	Color3.fromRGB(255, 170, 40)
)
upgradeButton.Label.TextScaled = true
local banner = text({
	Text = "",
	Size = UDim2.new(1, -40, 0, 80),
	Position = UDim2.new(0, 20, 0.22, 0),
	Font = Enum.Font.GothamBlack,
	Visible = false,
	Parent = root,
})
local bannerScale = new("UIScale", { Parent = banner })

local function refreshLabels()
	if not info then
		return
	end
	local wait = math.max(0, math.ceil(nextBallAt - os.clock()))
	local cap = info.maxBalls or Training.MaxBalls
	ballsLabel.Text = string.format("⚽ %d / %d training balls", info.balls, cap)
		.. (if info.balls < cap then string.format("   ·   +1 in %ds", wait) else "")
	local level = info.level or 0
	if info.upgradeCost then
		local money = player:GetAttribute("Money") or 0
		upgradeButton.Label.Text = string.format(
			"GROUND LV %d\n+%d balls · %ds\n%s",
			level + 1,
			Training.BallsPerLevel,
			Training.RegenFor(level + 1),
			Config.FormatMoney(info.upgradeCost)
		)
		upgradeButton.BackgroundColor3 = if money >= info.upgradeCost
			then Color3.fromRGB(255, 170, 40)
			else Color3.fromRGB(150, 70, 70)
	else
		upgradeButton.Label.Text = string.format("GROUND LV %d\nMAXED", level)
		upgradeButton.BackgroundColor3 = Color3.fromRGB(120, 120, 120)
	end
	for id, b in kindButtons do
		b.Label.Text = Training.Kinds[id].name .. "  " .. Config.FormatMoney(info.rewards[id])
		b.BackgroundColor3 = if id == kind then kindColors[id] else kindColors[id]:Lerp(Color3.fromRGB(40, 45, 60), 0.6)
	end
	shootButton.Label.Text = if info.balls <= 0 then "NO BALLS" elseif phase == "power" then "NOW!" else "SHOOT!"
end

local function setInfo(new_)
	info = new_
	nextBallAt = os.clock() + (new_.nextIn or 0)
	refreshLabels()
end

local function showBanner(msg: string, color: Color3)
	banner.Text = msg
	banner.TextColor3 = color
	banner.Visible = true
	bannerScale.Scale = 0.3
	TweenService:Create(bannerScale, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = 1 }):Play()
end

------------------------------------------------------------------------
-- Scene: keeper, wall, ball, reticle (only this player sees them)
------------------------------------------------------------------------

local function dummy(rarity: number, n: number)
	local list = Roster.ByRarity[rarity]
	local entry = list[(n - 1) % #list + 1]
	local rig = Rig.Build(entry.id, false, folder, 1 / Config.Rarities[rarity].scale)
	rig.ball:Destroy()
	local tag = rig.torso:FindFirstChild("Tag")
	if tag then
		tag:Destroy()
	end
	return rig
end

-- t: 0 standing on the line .. 1 fully dived to (x, y)
local function poseKeeper(x: number, y: number, t: number, sway: number)
	local stand = Rig.RootHeight(keeper)
	local height = stand + (math.max(1.8, y) - stand) * t
	local at = origin + Vector3.new(x * t * 0.8 + sway, height, -0.8)
	local roll = -math.clamp(x / 8, -1, 1) * 1.35 * t
	Rig.PoseNow(
		keeper,
		CFrame.lookAt(at, at + Vector3.new(0, 0, -10)) * CFrame.Angles(0, 0, roll),
		{ side = 0.6 * (1 - t), raise = t }
	)
end

local function placeWall()
	local k = Training.Kinds[kind]
	local wallX, half = Training.Wall(kind)
	for i, rig in wall do
		local show = wallX ~= nil and i <= k.wallSize
		rig.model.Parent = if show then folder else nil
		if show then
			local x = wallX - half + (i - 0.5) * half * 2 / k.wallSize
			local at = origin + Vector3.new(x, Rig.RootHeight(rig), k.spot.Z * (1 - k.wallAt))
			local facing = origin + Vector3.new(k.spot.X, Rig.RootHeight(rig), k.spot.Z)
			Rig.PoseNow(rig, CFrame.lookAt(at, facing), { arm = 0.2 })
		end
	end
end

local function buildScene()
	folder = new("Folder", { Name = "TrainingScene", Parent = workspace })
	keeper = dummy(3, 7)
	wall = {}
	for i = 1, 5 do
		wall[i] = dummy(2, i * 11)
	end
	reticle = new("Part", {
		Name = "Reticle",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(1.6, 1.6, 1.6),
		Color = Color3.fromRGB(255, 70, 70),
		Material = Enum.Material.Neon,
		Transparency = 0.25,
		Anchored = true,
		CanCollide = false,
		CanQuery = false,
		Parent = folder,
	})
	ball = api.makeBall()
	ball.Parent = folder
end

local function aimCamera()
	local spot = origin + Training.Kinds[kind].spot
	local goal = origin + Vector3.new(0, 3.5, 0)
	local dir = ((goal - spot) * Vector3.new(1, 0, 1)).Unit
	local right = dir:Cross(Vector3.yAxis)
	local fov = if kind == "penalty" then 62 elseif kind == "freekick" then 48 else 38
	api.setCamera(CFrame.lookAt(spot - dir * 18 + right * 3 + Vector3.new(0, 9, 0), goal), 6, fov)
end

local function standPlayer()
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hum or not hrp then
		return
	end
	local spot = origin + Training.Kinds[kind].spot
	local h = api.standHeight(hum, hrp)
	local at = Vector3.new(spot.X - 4, h, spot.Z - 6)
	hrp.AssemblyLinearVelocity = Vector3.zero
	char:PivotTo(CFrame.lookAt(at, Vector3.new(spot.X, h, spot.Z + 4)))
	api.freeze(char, true)
end

local function startAim(newKind: string)
	kind = newKind
	phase = "aim"
	Aim.Reset()
	aimX, aimY = 0, 3
	banner.Visible = false
	barFrame.Visible = false
	shootButton.Visible = true
	leaveButton.Visible = true
	upgradeButton.Visible = true
	for _, b in kindButtons do
		b.Visible = true
	end
	hint.Text = "Point at the goal (or use WASD), then press SHOOT"
	ball.CFrame = CFrame.new(origin + Training.BallAt(kind, 0, 0, 0))
	reticle.Transparency = 0.25
	placeWall()
	poseKeeper(0, 0, 0, 0)
	standPlayer()
	aimCamera()
	refreshLabels()
end

------------------------------------------------------------------------
-- Shooting
------------------------------------------------------------------------

local function lockAim()
	if phase ~= "aim" or not info or info.balls <= 0 then
		return
	end
	phase = "power"
	powerStart = os.clock()
	barFrame.Visible = true
	hint.Text = "Stop the marker in the GREEN!"
	for _, b in kindButtons do
		b.Visible = false
	end
	leaveButton.Visible = false
	upgradeButton.Visible = false
	sound(S.Click, 0.6)
	refreshLabels()
end

local OUTCOMES = {
	saved = { "SAVED!", Color3.fromRGB(255, 120, 90) },
	blocked = { "BLOCKED BY THE WALL!", Color3.fromRGB(255, 120, 90) },
	post = { "OFF THE POST!", Color3.fromRGB(255, 220, 90) },
	wide = { "WIDE!", Color3.fromRGB(220, 220, 235) },
	over = { "OVER THE BAR!", Color3.fromRGB(220, 220, 235) },
}

-- Calls fn(0..1) every frame for `dur` seconds. False if the player left meanwhile.
local function animate(dur: number, id: number, fn): boolean
	local t0 = os.clock()
	while true do
		if session ~= id then
			return false
		end
		local a = math.clamp((os.clock() - t0) / dur, 0, 1)
		fn(a)
		if a >= 1 then
			return true
		end
		RunService.RenderStepped:Wait()
	end
end

local function flyShot(res, id: number)
	local k = Training.Kinds[kind]
	local flight = k.time * res.stop
	local goalCam = origin + Vector3.new(if res.x > 0 then -9 else 9, 7, -24)
	api.setCamera(CFrame.lookAt(goalCam, origin + Vector3.new(res.x * 0.5, 4, 0)), 3, 55)
	sound(S.Whoosh, 0.4, 1.4)
	local spin = 0
	local pos = ball.CFrame.Position
	if
		not animate(flight, id, function(a)
			pos = origin + Training.BallAt(kind, res.x, res.y, a * res.stop)
			spin += 0.35
			ball.CFrame = CFrame.new(pos) * CFrame.Angles(spin, 0, 0)
			local dive = math.clamp((a - 0.25) / 0.6, 0, 1)
			poseKeeper(res.keeperX, res.keeperY, dive, 0)
		end)
	then
		return
	end

	-- Where the ball goes once it gets there
	local after
	if res.outcome == "goal" then
		after = origin + Vector3.new(res.x * 0.95, 1, 4.5)
		api.burst(pos, Color3.fromRGB(255, 220, 80), res.topCorner)
		api.shake(if res.topCorner then 1.2 else 0.6, 0.35)
		sound(S.Cheer, 0.6, 1, 2.5)
		sound(S.Cash, 0.6)
		showBanner(
			(if res.topCorner then "TOP CORNER! x2  +" else "GOAL!  +") .. Config.FormatMoney(res.reward),
			Color3.fromRGB(120, 255, 130)
		)
		if res.topCorner then
			api.confetti({ Color3.fromRGB(255, 220, 80), Color3.fromRGB(120, 255, 140), Color3.new(1, 1, 1) })
		end
	else
		local o = OUTCOMES[res.outcome]
		if res.outcome == "wide" or res.outcome == "over" then
			after = pos + Vector3.new(res.x * 0.2, if res.outcome == "over" then 2 else -pos.Y + 1, 18)
		else
			after = pos + Vector3.new(if res.x > 0 then 5 else -5, 1 - pos.Y, -14)
			sound(S.Bounce, 1)
			api.shake(0.5, 0.2)
		end
		sound(S.Groan, 0.4, 1, 2)
		showBanner(o[1], o[2])
	end
	local from = pos
	animate(0.45, id, function(a)
		local p = from:Lerp(after, a) + Vector3.new(0, 3 * a * (1 - a), 0)
		ball.CFrame = CFrame.new(p)
	end)
end

local function shoot()
	if phase ~= "power" or os.clock() - powerStart < 0.2 then
		return
	end
	phase = "busy"
	local id = session
	local shotPower = power
	shootButton.Visible = false
	hint.Text = ""
	local ok, res = Remotes.Training:InvokeServer("shoot", kind, aimX, aimY, shotPower)
	if session ~= id then
		return
	end
	if not ok then
		Ui.toast(tostring(res), Color3.fromRGB(255, 120, 120))
		startAim(kind)
		return
	end
	info.balls = res.balls
	nextBallAt = os.clock() + res.nextIn
	refreshLabels()
	barFrame.Visible = false
	reticle.Transparency = 1

	-- Run up and strike
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	local struck = false
	local function strike()
		if struck or session ~= id then
			return
		end
		struck = true
		sound(S.Kick, 1, 0.9 + shotPower * 0.3)
		flyShot(res, id)
		task.wait(1.1)
		if session == id then
			startAim(kind)
		end
	end
	if hum and hrp then
		local spot = origin + Training.Kinds[kind].spot
		local h = api.standHeight(hum, hrp)
		local plant = Vector3.new(spot.X - 0.9, h, spot.Z - 2.4)
		hum.WalkSpeed = 28
		hum:MoveTo(plant)
		local t0 = os.clock()
		while (hrp.Position - plant).Magnitude > 1.2 and os.clock() - t0 < 0.5 do
			task.wait()
		end
		hum.WalkSpeed = 0
		hrp.AssemblyLinearVelocity = Vector3.zero
		char:PivotTo(CFrame.lookAt(plant, plant + Vector3.new(0, 0, 10)))
		KickAnim.Play(char, function()
			task.spawn(strike)
		end)
	end
	-- If the animation never reaches the ball (e.g. mid-respawn), shoot anyway
	task.delay(1, strike)
end

local function press()
	-- Not while the first-time tip is up (its GOT IT! button would also shoot)
	if require(script.Parent:WaitForChild("FeatureTips")).IsOpen() then
		return
	end
	if phase == "aim" then
		lockAim()
	elseif phase == "power" then
		task.spawn(shoot)
	end
end

------------------------------------------------------------------------
-- Every frame while at the training ground
------------------------------------------------------------------------

local function step(dt: number)
	local now = os.clock()
	if info and info.balls < (info.maxBalls or Training.MaxBalls) and now >= nextBallAt then
		info.balls += 1
		nextBallAt = now + (info.regen or Training.RegenSeconds)
		refreshLabels()
	end
	if phase == "aim" then
		local camera = workspace.CurrentCamera
		local dx, dy = Aim.Keys()
		local pointer = Aim.Pointer()
		if pointer then
			-- Put the reticle under the pointer, on the goal plane
			local ray = camera:ViewportPointToRay(pointer.X, pointer.Y)
			if ray.Direction.Z > 0.01 then
				local hit = ray.Origin + ray.Direction * ((origin.Z - ray.Origin.Z) / ray.Direction.Z)
				aimX, aimY = hit.X - origin.X, hit.Y
			end
		else
			aimX -= dx * dt * 12 -- screen right is -X when facing the goal
			aimY += dy * dt * 8
		end
		aimX = math.clamp(aimX, -Training.GoalHalf - 2, Training.GoalHalf + 2)
		aimY = math.clamp(aimY, 0.5, Training.GoalHeight + 1)
		reticle.CFrame = CFrame.new(origin + Vector3.new(aimX, aimY, -0.2))
		poseKeeper(0, 0, 0, math.sin(now * 3) * 1.5)
	elseif phase == "power" then
		local x = ((now - powerStart) * 1.1) % 2
		power = 1 - math.abs(x - 1)
		barMark.Position = UDim2.new(power, -4, 0, -7)
		poseKeeper(0, 0, 0, math.sin(now * 3) * 1.5)
	end
	refreshLabels()
	local vp = workspace.CurrentCamera.ViewportSize
	dockScale.Scale = math.min(1, (vp.X - 20) / 600, vp.Y / 640)
end

------------------------------------------------------------------------
-- Enter / leave
------------------------------------------------------------------------

function TrainingUi.IsActive(): boolean
	return active or entering
end

local function cleanup()
	session += 1
	active = false
	phase = "idle"
	root.Visible = false
	if conn then
		conn:Disconnect()
		conn = nil
	end
	if folder then
		folder:Destroy()
		folder = nil
	end
	api.freeze(player.Character, false)
	api.releaseCamera()
	api.setHud(true)
end

function TrainingUi.Leave()
	if not active then
		return
	end
	cleanup()
	Remotes.Training:InvokeServer("leave")
end

function TrainingUi.Enter()
	if active or entering or api.busy() then
		return
	end
	entering = true
	Ui.closeAll()
	local ok, res = Remotes.Training:InvokeServer("enter")
	entering = false
	if not ok then
		Ui.toast(tostring(res), Color3.fromRGB(255, 120, 120))
		return
	end
	session += 1
	active = true
	origin = Training.Origin(res.bay)
	buildScene()
	api.setHud(false)
	root.Visible = true
	setInfo(res)
	startAim(kind)
	conn = RunService.RenderStepped:Connect(step)
	require(script.Parent:WaitForChild("FeatureTips")).Show("training")
end

function TrainingUi.Init(hooks)
	api = hooks
	shootButton.Activated:Connect(press)
	leaveButton.Activated:Connect(TrainingUi.Leave)
	upgradeButton.Activated:Connect(function()
		if not active or phase ~= "aim" then
			return
		end
		local ok, res = Remotes.Training:InvokeServer("upgrade")
		if not ok then
			Ui.toast(tostring(res), Color3.fromRGB(255, 120, 120))
			return
		end
		sound(S.Click, 0.8, 1.5)
		setInfo(res)
		Ui.toast(
			string.format("Training Ground level %d!  %d balls, one back every %ds", res.level, res.maxBalls, res.regen),
			Color3.fromRGB(120, 255, 140)
		)
	end)
	for id, b in kindButtons do
		b.Activated:Connect(function()
			if phase == "aim" then
				startAim(id)
			end
		end)
	end
	UserInputService.InputBegan:Connect(function(input, processed)
		if not active then
			return
		end
		local type_ = input.UserInputType
		local pressed = input.KeyCode == Enum.KeyCode.Space
			or (not processed and (input.KeyCode == Enum.KeyCode.E or type_ == Enum.UserInputType.MouseButton1))
			-- A finger on the pitch aims; only the SHOOT button locks the aim
			or (not processed and type_ == Enum.UserInputType.Touch and phase == "power")
		if pressed then
			press()
		end
	end)
	player.CharacterAdded:Connect(function()
		if active then
			cleanup() -- the server already put the new character back on the plot
		end
	end)
end

return TrainingUi
