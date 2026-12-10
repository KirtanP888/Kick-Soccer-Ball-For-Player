-- What the game shows on the player's screen: the shot bar, zone signs, trade window, upgrades,
-- leaderboard and counters. Every piece is an action in a shot list (fields below). Sizes are
-- pixels of the finished 1080x1920 picture; y is the middle of the piece.
--   bar       time, stop, value, speed?, result?, broken?, y?
--             the needle sweeps `speed` bars a second and stops at `stop` seconds on `value` (0..1; the
--             green spot is 0.84 to 1). result: "PERFECT!" or "MISS!". broken: bent, red, shaking
--   zone      text, color, time?, y?            a sign with the zone's name (a new one replaces it)
--   trade     time, accept, give, get           give/get = { name, rate, color }
--   upgrades  time, rows                        rows = { { "POWER", "LV 3", "MAX", at }, ... }
--   board     time, rows, moveAt                  the leaderboard; the last row ("me") climbs to #1 at `moveAt`
--   count     from, to, time, hold?, prefix?, suffix?, decimals?, color?, y?, size?   a number counting
--   say       text, color?, time, y?, size?     big words that pop in
local Players = game:GetService("Players")

local Util = require(script.Parent.Util)

local Hud = {}

local INK = Color3.fromRGB(14, 14, 24)
local FONT = Font.new("rbxasset://fonts/families/FredokaOne.json")

-- A 1080x1920 canvas that fits the 9:16 picture in the middle of the window
local function stage(ctx)
	if ctx.hud then
		return ctx.hud
	end
	local gui = Instance.new("ScreenGui")
	gui.Name = "AdHud"
	gui.IgnoreGuiInset = true
	gui.ScreenInsets = Enum.ScreenInsets.None
	gui.DisplayOrder = 3
	gui.Parent = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local root = Instance.new("Frame")
	root.BackgroundTransparency = 1
	root.AnchorPoint = Vector2.new(0.5, 0.5)
	root.Position = UDim2.fromScale(0.5, 0.5)
	root.Size = UDim2.fromOffset(1080, 1920)
	root.Parent = gui
	local scale = Instance.new("UIScale")
	local view = workspace.CurrentCamera.ViewportSize
	scale.Scale = math.min(view.Y / 1920, view.X / 1080)
	scale.Parent = root
	ctx.hud = root
	ctx:keep(gui)
	return root
end

local function round(obj, r)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = obj
end

local function stroke(obj, t, color)
	local s = Instance.new("UIStroke")
	s.Thickness = t
	s.Color = color or Color3.new(0, 0, 0)
	s.ApplyStrokeMode = if obj:IsA("TextLabel") then Enum.ApplyStrokeMode.Contextual else Enum.ApplyStrokeMode.Border
	s.Parent = obj
	return s
end

local function box(parent, x, y, w, h, color, r)
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromOffset(x, y)
	f.Size = UDim2.fromOffset(w, h)
	f.BackgroundColor3 = color
	f.BorderSizePixel = 0
	f.Parent = parent
	if r then
		round(f, r)
	end
	return f
end

local function words(parent, text, x, y, size, color, align)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.AnchorPoint = Vector2.new(if align == "left" then 0 elseif align == "right" then 1 else 0.5, 0.5)
	l.Position = UDim2.fromOffset(x, y)
	l.Size = UDim2.fromOffset(900, size * 1.3)
	l.TextXAlignment = if align == "left" then Enum.TextXAlignment.Left elseif align == "right" then Enum.TextXAlignment.Right else Enum.TextXAlignment.Center
	l.FontFace = FONT
	l.TextSize = math.min(size, 100)
	l.Text = text
	l.TextColor3 = color or Color3.new(1, 1, 1)
	l.ZIndex = 5
	l.Parent = parent
	stroke(l, math.max(5, size * 0.09))
	if size > 100 then -- text stops growing at 100
		local s = Instance.new("UIScale")
		s.Scale = size / 100
		s.Parent = l
	end
	return l
end

-- Pops in big, then settles
local function pop(ctx, obj, from: number?)
	local s = obj:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
	local full = s.Scale
	s.Parent = obj
	local t0 = ctx.t
	ctx:every(function()
		local a = math.clamp((ctx.t - t0) / 0.18, 0, 1)
		s.Scale = full * Util.lerp(from or 0.5, 1, Util.ease("back", a))
		return a >= 1
	end)
end

local function life(ctx, obj, time)
	if time then
		ctx:after(time, function()
			obj:Destroy()
		end)
	end
end

local function tri(x)
	x = x % 2
	return if x <= 1 then x else 2 - x
end

function Hud.bar(ctx, o)
	local root = stage(ctx)
	local y = o.y or 400
	local frame = box(root, 540, y, 900, 112, Color3.fromRGB(20, 20, 30), 30)
	stroke(frame, 9)
	local fill = box(frame, 450, 56, 868, 80, Color3.new(1, 1, 1), 20)
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(230, 50, 50)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 220, 40)),
		ColorSequenceKeypoint.new(0.84, Color3.fromRGB(60, 220, 70)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(60, 220, 70)),
	})
	g.Parent = fill
	local sweet = box(frame, 16 + 868 * 0.92, 56, 868 * 0.16, 92, Color3.fromRGB(110, 255, 135), 20)
	local rim = stroke(sweet, 6, Color3.new(1, 1, 1))
	words(frame, "SHOT POWER", 20, -42, 46, Color3.new(1, 1, 1), "left")
	words(frame, "PERFECT", 890, -42, 46, Color3.fromRGB(140, 255, 150), "right")
	local needle = box(frame, 20, 56, 22, 176, Color3.new(1, 1, 1), 10)
	needle.ZIndex = 4
	stroke(needle, 7)
	if o.broken then
		needle.Rotation = 13
	end
	pop(ctx, frame)
	local t0, speed, done = ctx.t, o.speed or 1.6, false
	ctx:every(function()
		if not frame.Parent then
			return true
		end
		local t = ctx.t - t0
		local p = if t < o.stop then tri(o.value + speed * (t - o.stop) + 40) else o.value
		needle.Position = UDim2.fromOffset(16 + 868 * math.clamp(p, 0.01, 0.99), 56)
		sweet.BackgroundTransparency = 0.12 + 0.12 * math.sin(t * 14)
		rim.Thickness = 6 + 4 * math.max(0, math.sin(t * 14))
		if o.broken then
			needle.BackgroundColor3 = if math.floor(t * 14) % 2 == 0 then Color3.fromRGB(255, 60, 60) else Color3.new(1, 1, 1)
			frame.Rotation = math.noise(t * 22) * 5
		end
		if t >= o.stop and not done then
			done = true
			if o.result then
				local good = o.value >= 0.84
				local l = words(frame, o.result, 450, 190, 140, if good then Color3.fromRGB(110, 255, 135) else Color3.fromRGB(255, 70, 70))
				pop(ctx, l, 1.7)
			end
		end
		return false
	end)
	life(ctx, frame, o.time)
end

function Hud.zone(ctx, o)
	local root = stage(ctx)
	if ctx.hudZone then
		ctx.hudZone:Destroy()
	end
	local color = Util.color(o.color)
	local text = string.upper(o.text)
	local f = box(root, 540, o.y or 330, #text * 56 + 120, 130, INK, 60)
	f.BackgroundTransparency = 0.1
	stroke(f, 9, color)
	words(f, text, (#text * 56 + 120) / 2, 65, 84, color:Lerp(Color3.new(1, 1, 1), 0.15))
	ctx.hudZone = f
	pop(ctx, f, 0.8)
	life(ctx, f, o.time)
end

function Hud.trade(ctx, o)
	local root = stage(ctx)
	local f = box(root, 540, o.y or 470, 960, 560, Color3.fromRGB(28, 30, 48), 44)
	stroke(f, 10)
	words(f, "TRADE", 480, 58, 70, Color3.fromRGB(255, 221, 0))
	for i, card in { o.give, o.get } do
		local x = if i == 1 then 230 else 730
		words(f, if i == 1 then "YOU GIVE" else "YOU GET", x, 128, 44, Color3.fromRGB(205, 210, 230))
		local c = box(f, x, 280, 400, 230, Util.color(card.color):Lerp(INK, 0.35), 30)
		stroke(c, 8, Util.color(card.color))
		words(c, card.name, 200, 80, 64, Color3.new(1, 1, 1))
		words(c, card.rate, 200, 168, 54, Color3.fromRGB(120, 255, 140))
	end
	words(f, ">", 480, 280, 96, Color3.new(1, 1, 1))
	local b = box(f, 480, 478, 440, 112, Color3.fromRGB(60, 200, 80), 34)
	stroke(b, 8)
	local label = words(b, "ACCEPT", 220, 56, 66)
	local hand = words(f, "👆", 860, 640, 100)
	pop(ctx, f)
	local t0 = ctx.t
	ctx:after(o.accept, function()
		label.Text = "TRADED!"
		b.BackgroundColor3 = Color3.fromRGB(225, 50, 55)
		pop(ctx, b, 0.7)
	end)
	ctx:every(function()
		if not f.Parent then
			return true
		end
		local a = Util.ease("inOut", (ctx.t - t0) / math.max(o.accept - 0.05, 0.1))
		hand.Position = UDim2.fromOffset(Util.lerp(860, 560, a), Util.lerp(680, 545, a))
		return false
	end)
	life(ctx, f, o.time)
end

function Hud.upgrades(ctx, o)
	local root = stage(ctx)
	local n = #o.rows
	local f = box(root, 540, o.y or 400, 900, 120 + n * 130, Color3.fromRGB(28, 30, 48), 44)
	stroke(f, 10)
	words(f, "UPGRADES", 450, 62, 66, Color3.fromRGB(255, 221, 0))
	pop(ctx, f)
	for i, r in o.rows do
		local row = box(f, 450, 56 + i * 130, 840, 112, Color3.fromRGB(46, 50, 78), 26)
		words(row, r[1], 36, 56, 62, Color3.new(1, 1, 1), "left")
		local v = words(row, r[2], 804, 56, 62, Color3.fromRGB(205, 210, 230), "right")
		ctx:after(r[4], function()
			v.Text = r[3]
			v.TextColor3 = Color3.fromRGB(110, 255, 135)
			row.BackgroundColor3 = Color3.fromRGB(32, 92, 58)
			pop(ctx, row, 1.15)
		end)
	end
	life(ctx, f, o.time)
end

function Hud.board(ctx, o)
	local root = stage(ctx)
	local n = #o.rows
	local f = box(root, 540, o.y or 450, 920, 130 + n * 118, Color3.fromRGB(28, 30, 48), 44)
	stroke(f, 10)
	words(f, "LEADERBOARD", 460, 64, 66, Color3.fromRGB(255, 221, 0))
	pop(ctx, f)
	local rows = {}
	for i, r in o.rows do
		local mine = i == n
		local row = box(f, 460, 62 + i * 118, 860, 104, if mine then Color3.fromRGB(0, 150, 150) else Color3.fromRGB(46, 50, 78), 26)
		row.ZIndex = if mine then 4 else 1
		local place = words(row, "#" .. (if mine then r[3] or i else i), 34, 52, 60, Color3.fromRGB(255, 221, 0), "left")
		words(row, r[1], 170, 52, 58, Color3.new(1, 1, 1), "left")
		words(row, r[2], 826, 52, 52, Color3.fromRGB(120, 255, 140), "right")
		rows[i] = { row, place }
	end
	ctx:after(o.moveAt, function()
		local t0 = ctx.t
		for i = 1, n - 1 do
			rows[i][2].Text = "#" .. i + 1
		end
		ctx:every(function()
			local a = math.clamp((ctx.t - t0) / 0.45, 0, 1)
			local e = Util.ease("out", a)
			rows[n][1].Position = UDim2.fromOffset(460, 62 + Util.lerp(n, 1, e) * 118)
			for i = 1, n - 1 do
				rows[i][1].Position = UDim2.fromOffset(460, 62 + (i + e) * 118)
			end
			if a >= 1 then
				rows[n][2].Text = "#1"
				pop(ctx, rows[n][1], 1.25)
			end
			return a >= 1
		end)
	end)
	life(ctx, f, o.time)
end

local function commas(n: number, decimals: number?)
	if decimals and decimals > 0 then
		return string.format("%." .. decimals .. "f", n)
	end
	local s, k = tostring(math.floor(n + 0.5)), 1
	while k > 0 do
		s, k = string.gsub(s, "^(%d+)(%d%d%d)", "%1,%2")
	end
	return s
end

function Hud.count(ctx, o)
	local root = stage(ctx)
	local l = words(root, "", 540, o.y or 360, o.size or 130, Util.color(o.color or "green"))
	pop(ctx, l)
	local t0, from, to = ctx.t, o.from or 0, o.to
	ctx:every(function()
		if not l.Parent then
			return true
		end
		local a = math.clamp((ctx.t - t0) / o.time, 0, 1)
		local v = if to - from > 2000 then from + (to - from + 1) ^ a - 1 else from + (to - from) * a
		l.Text = (o.prefix or "") .. commas(v, o.decimals) .. (o.suffix or "")
		return false
	end)
	if o.hold then
		life(ctx, l, o.time + o.hold)
	end
end

function Hud.say(ctx, o)
	local l = words(stage(ctx), o.text, 540, o.y or 400, o.size or 150, Util.color(o.color or "white"))
	pop(ctx, l, 1.8)
	life(ctx, l, o.time)
end

return Hud
