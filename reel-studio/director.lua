--!nocheck
-- Reel Studio director.
-- Run this in a Studio PLAYTEST, on the Client datamodel (the MCP execute_luau tool with datamodel_type = "Client",
-- or the command bar while the client is focused). Everything it makes is client-side only: it lives under
-- workspace.ReelCast, PlayerGui.ReelOverlay and a local ColorCorrection/Blur in Lighting. Nothing replicates to the
-- server and nothing is saved when you stop the playtest. Never save the place while it is running.
--
-- 1. Edit CONFIG (ground height, stage position, scene lengths D from make_reel.py).
-- 2. Run the script once: it builds the cast and waits.
-- 3. Start video_capture, then set workspace attribute ReelFrom/ReelTo and ReelGo = true to play scenes.
--    Studio caps a recording at about 30 s, so film long stories as two takes (e.g. scenes 1-5, then 6-10).

local CONFIG = {
	GROUND = 2.2,                      -- ground Y of the stage (raycast it with workspace:Raycast first)
	-- Scene lengths in seconds: line audio length + 0.15. make_reel.py prints this table.
	D = {3.68, 1.84, 4.29, 4.32, 2.79, 3.46, 3.12, 3.83, 2.2, 3.64},
	LEAD = 0.6,                        -- black lead-in; make_reel.py finds the first non-black frame
	END_TEXT = "Play Snap an Animal! on Roblox",
}

local RS, Light, Players = game:GetService("RunService"), game:GetService("Lighting"), game:GetService("Players")
local lp = Players.LocalPlayer
local cam = workspace.CurrentCamera
local pg = lp:WaitForChild("PlayerGui")
local V, C3, V2 = Vector3.new, Color3.fromRGB, Vector2.new
local GROUND, D = CONFIG.GROUND, CONFIG.D

-- clean up a previous run
for _, n in ipairs({"ReelCast"}) do local f = workspace:FindFirstChild(n) if f then f:Destroy() end end
for _, n in ipairs({"ReelOverlay", "ReelBubbles"}) do local f = pg:FindFirstChild(n) if f then f:Destroy() end end
for _, c in ipairs(Light:GetChildren()) do if c:IsA("ColorCorrectionEffect") or c:IsA("BlurEffect") then c:Destroy() end end

-- hide the game's own UI and your own avatar (client-side only)
for _, g in ipairs(pg:GetChildren()) do if g:IsA("ScreenGui") then g.Enabled = false end end
pcall(function() game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.All, false) end)
if lp.Character then
	for _, d in ipairs(lp.Character:GetDescendants()) do
		if d:IsA("BasePart") or d:IsA("Decal") then d.Transparency = 1 end
	end
end

local folder = Instance.new("Folder") folder.Name = "ReelCast" folder.Parent = workspace

-- ===== characters: blocky Robloxian look (colored R15 + hair block + classic face) =====
local function anim(h, id)
	local a = Instance.new("Animation") a.AnimationId = "rbxassetid://" .. id
	return h:WaitForChild("Animator"):LoadAnimation(a)
end
local function mk(name, shirt, pants, skin, hair, opts)
	opts = opts or {}
	local m = Players:CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
	m.Name = name m.Parent = folder
	local bc = m:FindFirstChild("Body Colors") if bc then bc:Destroy() end
	for _, p in ipairs(m:GetChildren()) do
		if p:IsA("BasePart") then
			local n = p.Name
			if n:find("UpperTorso") or n:find("LowerTorso") or n:find("UpperArm") then p.Color = shirt
			elseif n:find("Leg") or n:find("Foot") then p.Color = pants
			else p.Color = skin end
		end
	end
	local head = m.Head
	if not opts.blind then
		local face = Instance.new("Decal") face.Texture = "rbxasset://textures/face.png" face.Face = Enum.NormalId.Front face.Parent = head
	end
	local function block(size, off, col)
		local b = Instance.new("Part") b.Size = size b.Color = col b.Material = Enum.Material.SmoothPlastic
		b.CanCollide = false b.Massless = true b.CFrame = head.CFrame * off
		local w = Instance.new("WeldConstraint") w.Part0 = head w.Part1 = b w.Parent = b b.Parent = m
	end
	block(V(1.35, .5, 1.35), CFrame.new(0, .62, .05), hair)
	if opts.ponytail then block(V(.5, 1.2, .5), CFrame.new(0, .1, .75), hair) end
	if opts.blind then block(V(1.25, .3, 1.25), CFrame.new(0, .08, .02), C3(190, 20, 20)) end
	local hum = m.Humanoid
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	m.HumanoidRootPart.Anchored = true
	-- Roblox's own R15 animations (idle, walk, laugh, cheer)
	local tracks = {idle = anim(hum, 507766666), walk = anim(hum, 507777826), laugh = anim(hum, 507770818), cheer = anim(hum, 129423030)}
	tracks.idle:Play()
	return {m = m, hum = hum, t = tracks, head = head, name = name}
end
local function place(c, x, z, tx, tz)
	local pos = V(x, GROUND + 3.0, z)
	c.m:PivotTo(CFrame.lookAt(pos, V(tx, pos.Y, tz)))
end
local function stopAll(c, except)
	for k, tr in pairs(c.t) do if k ~= except and tr.IsPlaying then tr:Stop() end end
	if except and not c.t[except].IsPlaying then c.t[except]:Play() end
end

local K1 = mk("K1", C3(250, 220, 40), C3(40, 170, 80), C3(240, 220, 200), C3(235, 230, 215))
local K2 = mk("K2", C3(40, 200, 225), C3(60, 60, 110), C3(120, 80, 55), C3(25, 25, 30))
local K3 = mk("K3", C3(255, 150, 40), C3(120, 70, 200), C3(210, 160, 120), C3(110, 70, 40))
local K4 = mk("K4", C3(240, 130, 200), C3(110, 110, 130), C3(240, 205, 170), C3(120, 100, 90), {ponytail = true})
local Finn = mk("Finn", C3(205, 35, 35), C3(35, 65, 210), C3(234, 184, 146), C3(95, 55, 35))
local Rival = mk("Rival", C3(25, 25, 32), C3(25, 25, 32), C3(95, 65, 50), C3(20, 20, 24), {blind = true})
local kids = {K1, K2, K3, K4}

-- ===== overlay UI =====
local sg = Instance.new("ScreenGui") sg.Name = "ReelOverlay" sg.IgnoreGuiInset = true sg.ResetOnSpawn = false sg.DisplayOrder = 100 sg.Parent = pg
local bubLayer = Instance.new("ScreenGui") bubLayer.Name = "ReelBubbles" bubLayer.IgnoreGuiInset = true bubLayer.ResetOnSpawn = false bubLayer.DisplayOrder = 60 bubLayer.Parent = pg

-- Name bubbles follow the head in screen space (BillboardGuis did not render in this setup).
local bubbles = {}
local function bubble(c, text, col)
	local old = bubbles[c.name] if old then old.frame:Destroy() end
	local f = Instance.new("Frame") f.AnchorPoint = V2(.5, .5) f.BackgroundColor3 = C3(14, 14, 18) f.BackgroundTransparency = .08 f.Parent = bubLayer
	Instance.new("UICorner", f).CornerRadius = UDim.new(.5, 0)
	local s = Instance.new("UIStroke", f) s.Thickness = 3 s.Color = col
	local t = Instance.new("TextLabel") t.Size = UDim2.fromScale(1, 1) t.BackgroundTransparency = 1 t.Text = text t.TextColor3 = col t.Font = Enum.Font.FredokaOne t.TextScaled = true t.Parent = f
	local pad = Instance.new("UIPadding", t) pad.PaddingTop = UDim.new(.14, 0) pad.PaddingBottom = UDim.new(.14, 0)
	bubbles[c.name] = {c = c, frame = f}
end
local function unbubble(c) local o = bubbles[c.name] if o then o.frame:Destroy() bubbles[c.name] = nil end end
local function updateBubbles()
	local vp = cam.ViewportSize
	for _, b in pairs(bubbles) do
		local p, onScreen = cam:WorldToViewportPoint(b.c.head.Position + V(0, 2.3, 0))
		b.frame.Visible = onScreen and p.Z > 0
		if b.frame.Visible then
			local pxPerStud = vp.Y / (2 * math.tan(math.rad(cam.FieldOfView) / 2) * p.Z)
			local w = math.clamp(4.4 * pxPerStud, 40, 520)
			b.frame.Size = UDim2.fromOffset(w, w * .36)
			b.frame.Position = UDim2.fromOffset(p.X, p.Y)
		end
	end
end

local black = Instance.new("Frame") black.Size = UDim2.fromScale(1, 1) black.BackgroundColor3 = C3(0, 0, 0) black.BorderSizePixel = 0 black.ZIndex = 50 black.Parent = sg
local flash = Instance.new("Frame") flash.Size = UDim2.fromScale(1, 1) flash.BackgroundColor3 = C3(255, 255, 255) flash.BackgroundTransparency = 1 flash.BorderSizePixel = 0 flash.ZIndex = 40 flash.Parent = sg
local cc = Instance.new("ColorCorrectionEffect") cc.Parent = Light
local blur = Instance.new("BlurEffect") blur.Size = 0 blur.Parent = Light

-- 10-column rating panel (same colors as the game's photo rating graph)
local panel = Instance.new("Frame") panel.Size = UDim2.fromScale(1, 1) panel.BackgroundColor3 = C3(12, 22, 42) panel.BackgroundTransparency = 1 panel.Visible = false panel.ZIndex = 20 panel.Parent = sg
local cols = {"549BFF", "43C9FF", "2BE5F7", "2DF0C1", "62F698", "BCF95D", "FFE459", "FFAD51", "FF7E83", "FF82D7"}
local bars = {}
local holder = Instance.new("Frame") holder.AnchorPoint = V2(.5, .5) holder.Position = UDim2.fromScale(.5, .55) holder.Size = UDim2.fromScale(.8, .5) holder.BackgroundTransparency = 1 holder.ZIndex = 21 holder.Parent = panel
for i = 1, 10 do
	local h = .30 + .07 * i
	local cell = Instance.new("Frame") cell.AnchorPoint = V2(0, 1) cell.Position = UDim2.fromScale((i - 1) * .1 + .009, 1) cell.Size = UDim2.fromScale(.082, h) cell.BackgroundColor3 = C3(56, 82, 112) cell.BorderSizePixel = 0 cell.ZIndex = 22 cell.Parent = holder
	Instance.new("UICorner", cell).CornerRadius = UDim.new(.2, 0)
	local lit = Instance.new("Frame") lit.AnchorPoint = V2(0, 1) lit.Position = UDim2.fromScale(0, 1) lit.Size = UDim2.fromScale(1, 0) lit.BackgroundColor3 = Color3.fromHex(cols[i]) lit.BorderSizePixel = 0 lit.ZIndex = 23 lit.Parent = cell
	Instance.new("UICorner", lit).CornerRadius = UDim.new(.2, 0)
	bars[i] = {cell = cell, lit = lit, home = cell.Position}
end
local score = Instance.new("TextLabel") score.AnchorPoint = V2(.5, .5) score.Position = UDim2.fromScale(.5, .2) score.Size = UDim2.fromScale(.7, .1) score.BackgroundTransparency = 1 score.Text = "0 / 100" score.Font = Enum.Font.FredokaOne score.TextScaled = true score.TextColor3 = C3(255, 255, 255) score.ZIndex = 24 score.Parent = panel
local st = Instance.new("UIStroke", score) st.Thickness = 4 st.Color = C3(0, 0, 0)

local endp = Instance.new("TextLabel") endp.AnchorPoint = V2(.5, .5) endp.Position = UDim2.fromScale(.5, .2) endp.Size = UDim2.fromScale(.62, .09) endp.BackgroundColor3 = C3(255, 222, 40) endp.Text = CONFIG.END_TEXT endp.Font = Enum.Font.FredokaOne endp.TextScaled = true endp.TextColor3 = C3(20, 20, 20) endp.ZIndex = 30 endp.Visible = false endp.Parent = sg
Instance.new("UICorner", endp).CornerRadius = UDim.new(.18, 0)
local es = Instance.new("UIStroke", endp) es.Thickness = 3 es.Color = C3(20, 20, 20)
local ep = Instance.new("UIPadding", endp) ep.PaddingTop = UDim.new(.14, 0) ep.PaddingBottom = UDim.new(.14, 0) ep.PaddingLeft = UDim.new(.05, 0) ep.PaddingRight = UDim.new(.05, 0)

-- ===== staging =====
place(K1, -9, 72, -9, 100) place(K2, -3, 72, -3, 100) place(K3, 3, 72, 3, 100) place(K4, 9, 72, 9, 100)
place(Finn, 17, 72, 17, 100)
Rival.m:PivotTo(CFrame.new(0, -500, 0))

local function ease(a) return a * a * (3 - 2 * a) end
local function setCam(fromPos, toPos, lookFrom, lookTo, a, fov)
	cam.CFrame = CFrame.lookAt(fromPos:Lerp(toPos, a), lookFrom:Lerp(lookTo, a)) cam.FieldOfView = fov
end
local function clock(t) Light.ClockTime = t end
local function grade(tint, bright, sat, blurSize) cc.TintColor = tint cc.Brightness = bright cc.Saturation = sat blur.Size = blurSize end
local GREEN, RED, GOLD, WHITE = C3(120, 255, 170), C3(255, 70, 70), C3(255, 228, 89), C3(255, 255, 255)
local H = 5.4
local enter = {}
local scenes = {}

-- 1 "In this town, every ranger is judged by one number."
scenes[1] = function(a)
	if not enter[1] then enter[1] = true for _, k in ipairs(kids) do bubble(k, "100/100", GREEN) end bubble(Finn, "0/100", RED) end
	clock(13) grade(WHITE, 0, .1, 0)
	setCam(V(0, 5.2, 97), V(0, 5.0, 86), V(8, H, 72), V(8, H, 72), ease(a), 58)
end
-- 2 "The rating on their photo."
scenes[2] = function(a)
	clock(13) grade(WHITE, 0, .1, 0) stopAll(K4, "cheer")
	setCam(V(7, 5.6, 80), V(8.4, 5.7, 77), V(9, H + .2, 72), V(9, H + .2, 72), ease(a), 52)
end
-- 3 "Everyone at the station had a perfect score. Except Finn."
scenes[3] = function(a)
	clock(13) grade(WHITE, 0, .1, 0) stopAll(K4, "idle")
	setCam(V(-10, 5.4, 92), V(14, 5.4, 90), V(-4, H, 72), V(16, H, 72), ease(a), 60)
end
-- 4 "His photos always came out blurry. Zero out of a hundred."
scenes[4] = function(a, t)
	clock(18.2) grade(C3(255, 150, 150), -.08, -.1, 3 + math.sin(t * 5) * 2)
	setCam(V(15.5, 5.5, 82), V(16.6, 5.4, 79), V(17, H, 72), V(17, H, 72), ease(a), 46)
end
-- 5 "They called him the ranger who sees nothing."
scenes[5] = function(a)
	clock(13) grade(WHITE, 0, .1, 0)
	if not enter[5] then enter[5] = true for _, k in ipairs(kids) do bubble(k, "100/100", GREEN) end bubble(Finn, "0/100", RED) end
	Rival.m:PivotTo(CFrame.lookAt(V(14, GROUND + 3, 70), V(17, GROUND + 3, 100)))
	for _, k in ipairs(kids) do stopAll(k, "laugh") end
	stopAll(Rival, "laugh")
	setCam(V(-6, 5.4, 86), V(10, 5.6, 86), V(0, H, 72), V(14, H, 72), ease(a), 52)
end
-- 6 "So one night, he walked into Midnight Reef alone."
scenes[6] = function(a)
	if not enter[6] then
		enter[6] = true
		for _, k in ipairs(kids) do unbubble(k) stopAll(k, "idle") end unbubble(Finn)
		Rival.m:PivotTo(CFrame.new(0, -500, 0)) stopAll(Rival, "idle") Finn.t.walk:AdjustSpeed(.5)
	end
	clock(0) grade(C3(150, 170, 255), -.12, -.15, 0) stopAll(Finn, "walk")
	Finn.m:PivotTo(CFrame.lookAt(V(17, GROUND + 3, 74 - 14 * a), V(17, GROUND + 3, 40)))
	setCam(V(17, 5.5, 90), V(17, 4.2, 82), V(17, H - .5, 50), V(17, H - .8, 50), ease(a), 55)
end
-- 7 "He waited until sunrise. One click."  (camera stays high to clear the game's floating trail arrows)
scenes[7] = function(a)
	stopAll(Finn, "idle") clock(4.9 + 1.7 * a) grade(C3(255, 225, 200), 0, .15, 0)
	Finn.m:PivotTo(CFrame.lookAt(V(-5, GROUND + 3, 22), V(-5, GROUND + 3, -60)))
	setCam(V(-1, 7.2, 34), V(-3, 7.6, 31), V(0, 11, -70), V(0, 12, -70), ease(a), 52)
	if a > .84 then flash.BackgroundTransparency = 1 - (a - .84) / .16 end
end
-- 8 "The bars didn't just fill up. They shattered the chart."
scenes[8] = function(a)
	flash.BackgroundTransparency = math.clamp(a * 8, 0, 1)
	panel.Visible = true panel.BackgroundTransparency = .12 clock(6.6) grade(WHITE, 0, 0, 0)
	local fillT = math.clamp(a / .55, 0, 1)
	for i, b in ipairs(bars) do b.lit.Size = UDim2.fromScale(1, math.clamp(fillT * 10 - (i - 1), 0, 1)) end
	score.Text = math.floor(fillT * 100) .. " / 100"
	if a > .55 then
		local s = (a - .55) / .45
		for i, b in ipairs(bars) do
			b.lit.Size = UDim2.fromScale(1, 1)
			b.cell.Position = UDim2.new(b.home.X.Scale, 0, 1 - s * s * 2.2 * (.6 + i * .1), (math.random() - .5) * 10 * (1 - s))
			b.cell.Rotation = (i % 2 == 0 and 1 or -1) * s * 40
			b.cell.BackgroundTransparency = s b.lit.BackgroundTransparency = s
		end
		score.Text = "100 / 100" score.TextColor3 = GOLD
	end
end
-- 9 "The whole town went silent."
scenes[9] = function(a)
	if not enter[9] then enter[9] = true panel.Visible = false for _, k in ipairs(kids) do bubble(k, "...", WHITE) end stopAll(Finn, "idle") end
	clock(12) grade(WHITE, 0, 0, 0)
	Finn.m:PivotTo(CFrame.lookAt(V(17, GROUND + 3, 72), V(17, GROUND + 3, 100)))
	setCam(V(0, 5.2, 92), V(0, 5.2, 86), V(3, H, 72), V(3, H, 72), ease(a), 56)
end
-- 10 "Now nobody laughs at Finn."
scenes[10] = function(a, t)
	if not enter[10] then enter[10] = true for _, k in ipairs(kids) do unbubble(k) end bubble(Finn, "100/100", GOLD) stopAll(Finn, "cheer") end
	clock(12) grade(WHITE, .02, .15, 0)
	setCam(V(17, 5.0, 84), V(17, 5.4, 79), V(17, H - .1, 72), V(17, H, 72), ease(a), 52)
	if t > D[10] - 1.5 then endp.Visible = true end
end

-- ===== player: set ReelFrom / ReelTo, then ReelGo = true =====
cam.CameraType = Enum.CameraType.Scriptable
workspace:SetAttribute("ReelGo", false)
workspace:SetAttribute("ReelFrom", 1) workspace:SetAttribute("ReelTo", 5)
RS.RenderStepped:Connect(updateBubbles)
task.spawn(function()
	while true do
		while not workspace:GetAttribute("ReelGo") do task.wait(0.05) end
		workspace:SetAttribute("ReelGo", false)
		local from, to = workspace:GetAttribute("ReelFrom"), workspace:GetAttribute("ReelTo")
		for k in pairs(enter) do enter[k] = nil end
		if from == 1 then place(Finn, 17, 72, 17, 100) end
		black.BackgroundTransparency = 0 flash.BackgroundTransparency = 1 endp.Visible = false
		scenes[from](0, 0)
		task.wait(CONFIG.LEAD)
		local idx, sstart, finished = from, os.clock(), false
		local conn
		conn = RS.RenderStepped:Connect(function()
			if black.BackgroundTransparency < 1 then black.BackgroundTransparency = math.clamp(black.BackgroundTransparency + .1, 0, 1) end
			local t = os.clock() - sstart
			if t >= D[idx] then
				idx += 1 sstart = os.clock() t = 0
				if idx > to then conn:Disconnect() finished = true return end
			end
			scenes[idx](math.clamp(t / D[idx], 0, 1), t)
		end)
		while not finished do task.wait(0.1) end
		workspace:SetAttribute("ReelLastDone", os.clock())
		task.wait(0.3)
		black.BackgroundTransparency = 0
	end
end)
black.BackgroundTransparency = 0
cam.CFrame = CFrame.lookAt(V(0, 5.2, 97), V(0, H, 72))
return "staged"
