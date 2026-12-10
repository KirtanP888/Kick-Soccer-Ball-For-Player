-- The floating number over a head: how far that person can kick. It follows the head, faces the
-- camera, and can count up or down and change colour (the "meter" action).
-- In a shot list, give an actor `meter = 310`, or `meter = { value = 310, color = "white", size = 1 }`.
--   value   metres. Shown with commas and an "m": 310m, -1,000,000m
--   color   colour name or Color3 (default: grey for 0, red below 0, white above)
--   size    1 = about 1.2 studs tall
--   up      extra studs above the head
--   unit    what stands after the number (default "m"; "x" for a multiplier: 10,000x)
-- Props can have one too: the number floats over the ball (or cup, planet...) and follows it.
--   text    words instead of a number (a rebirth title, a name, "+$1/s"): meter = { text = "Rookie" }
--   light   true: the number lights up the person under it in its own colour
local Util = require(script.Parent.Util)

local Meter = {}
Meter.__index = Meter

local PX = 100 -- canvas pixels per stud
local HEIGHT = 1.2

function Meter.text(value: number, unit: string?): string
	local n = math.floor(math.abs(value) + 0.5)
	local s = tostring(n)
	while true do
		local k
		s, k = string.gsub(s, "^(%d+)(%d%d%d)", "%1,%2")
		if k == 0 then
			break
		end
	end
	return (if value < 0 and n > 0 then "-" else "") .. s .. (unit or "m")
end

local function natural(value: number)
	return if value < 0 then "blood" elseif value < 0.5 then "steel" else "white"
end

function Meter.new(ctx, actor, spec)
	if type(spec) == "number" then
		spec = { value = spec }
	end
	local self = setmetatable({
		ctx = ctx,
		actor = actor,
		value = spec.value or 0,
		size = spec.size or 1,
		unit = spec.unit,
		text = spec.text,
		up = spec.up or 0,
		pop = 0, -- 1 right after a change, fades to 0
		jolt = 0, -- how hard the number rattles
		phase = math.random() * 6,
	}, Meter)
	self.color = Util.color(spec.color or natural(self.value))

	local part = Util.part({ Name = "Meter", Size = Vector3.new(1, 1, 0.05), Transparency = 1, CastShadow = false, Parent = ctx.folder })
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = PX
	gui.LightInfluence = 0
	gui.Brightness = 1.25
	gui.ClipsDescendants = false
	gui.Parent = part
	local pill = Instance.new("Frame")
	pill.AnchorPoint = Vector2.new(0.5, 0.5)
	pill.Position = UDim2.fromScale(0.5, 0.5)
	pill.BackgroundColor3 = Color3.fromRGB(12, 13, 22)
	pill.BackgroundTransparency = 0.12
	pill.BorderSizePixel = 0
	pill.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = pill
	local rim = Instance.new("UIStroke")
	rim.Parent = pill
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.fromScale(0.5, 0.5)
	label.Size = UDim2.fromScale(1, 1)
	label.FontFace = Font.new("rbxasset://fonts/families/FredokaOne.json")
	label.Parent = pill
	self.part, self.gui, self.pill, self.rim, self.label = part, gui, pill, rim, label
	if spec.light then
		local light = Instance.new("PointLight")
		light.Range = 14
		light.Brightness = 0.7
		light.Parent = part
		self.light = light
	end
	self:draw()
	self:update(0)
	return self
end

function Meter:draw()
	local text = self.text or Meter.text(self.value, self.unit)
	self.label.Text = text
	-- Fredoka's digits are all about as wide; commas and the minus sign are thinner
	if self.text then
		local n = 0
		for c in string.gmatch(text, ".") do
			n += if string.find(c, "[ilIj',%.]") then 0.3 elseif c == " " then 0.28 elseif string.find(c, "[mwMWO@]") then 0.82 elseif string.find(c, "[A-Z%$%+G]") then 0.66 else 0.54
		end
		self.wide = n * 0.9 + 0.9
		return
	end
	local wide = 0
	for c in string.gmatch(text, ".") do
		wide += if c == "," then 0.3 elseif c == "-" then 0.45 elseif c == "m" or c == "x" then 0.85 else 0.57
	end
	self.wide = wide * 0.95 + 0.75
end

-- Counts to opts.to over opts.time seconds. Big changes race through the powers of ten, so the
-- digits visibly spin. opts: color, time, size, jolt (rattle while counting), pop, light
function Meter:set(opts)
	if opts.text then
		self.run = (self.run or 0) + 1
		self.text, self.pop = opts.text, opts.pop or 0.6
		self.color = Util.color(opts.color or "white")
		self.size = opts.size or self.size
		self:draw()
		return
	end
	local from = self.value
	local to = opts.to or from
	local c0, c1 = self.color, Util.color(opts.color or natural(to))
	local s0, s1 = self.size, opts.size or self.size
	local time = math.max(opts.time or 0.8, 0.01)
	local diff = to - from
	local big = math.abs(diff) > 2000
	local t0 = self.ctx.t
	self.run = (self.run or 0) + 1
	local run = self.run
	if opts.light and not self.light then
		self.light = Instance.new("PointLight")
		self.light.Range = 14
		self.light.Brightness = 0.7
		self.light.Parent = self.part
	end
	self.ctx:every(function()
		if self.run ~= run then
			return true
		end
		local a = math.clamp((self.ctx.t - t0) / time, 0, 1)
		if big then
			self.value = from + math.sign(diff) * ((math.abs(diff) + 1) ^ a - 1)
		else
			self.value = from + diff * Util.ease(opts.ease or "out", a)
		end
		self.color = c0:Lerp(c1, math.clamp(a * 4, 0, 1))
		self.size = Util.lerp(s0, s1, a)
		self.jolt = if a < 1 then (opts.jolt or 0) else 0
		if a >= 1 then
			self.value = to
			self.pop = opts.pop or 0.35
		end
		self:draw()
		return a >= 1
	end)
end

-- Rattles for a moment without changing (a number that won't budge)
function Meter:shake(amount: number, time: number)
	self.jolt = amount
	self.ctx:after(time, function()
		self.jolt = 0
	end)
end

-- Jumps wildly between red minus numbers and bright gold ones for `time` seconds
function Meter:glitch(time: number)
	local t0, nextT = self.ctx.t, 0
	local value, color, size = self.value, self.color, self.size
	self.run = (self.run or 0) + 1
	local run = self.run
	self.ctx:every(function()
		if self.run ~= run then
			return true
		end
		if self.ctx.t - t0 >= time then
			self.value, self.color, self.size, self.jolt = value, color, size, 0
			self:draw()
			return true
		end
		if self.ctx.t >= nextT then
			nextT = self.ctx.t + 0.06 + math.random() * 0.05
			local bad = math.random() < 0.5
			self.value = (if bad then -1 else 1) * math.floor(10 ^ (2 + math.random() * 5))
			self.color = Util.color(if bad then "blood" else "gold")
			self.size = size * (0.85 + math.random() * 0.4)
			self.jolt = 0.5
			self:draw()
		end
		return false
	end)
end

-- The number snaps into a glowing infinity sign (an 8 lying down) that shifts through the rainbow
function Meter:infinity(size: number?)
	self.run = (self.run or 0) + 1
	self.forever = true
	self.value, self.jolt, self.pop = 0, 0, 0.7
	self.size = size or self.size * 1.5
	self.label.Text = "8"
	self.label.Rotation = 90
	self.wide = 2
end

function Meter:update(dt)
	local actor = self.actor
	self.gui.Enabled = not (actor.hidden or self.off)
	if self.light then
		self.light.Enabled = self.gui.Enabled
		self.light.Color = self.color
	end
	if actor.hidden then
		return
	end
	self.pop = math.max(0, self.pop - dt * 1.6)
	if self.forever then
		self.color = Util.rainbowAt(self.ctx.t, 0.5)
	end
	local t = self.ctx.t
	local head = actor.model:FindFirstChild("Head")
	local top = if head then head.Position + Vector3.new(0, head.Size.Y / 2, 0) else actor:centerCF().Position + Vector3.new(0, 2, 0)
	local s = self.size * (1 + self.pop)
	local w, h = self.wide * s, HEIGHT * s
	local at = top + Vector3.new(0, 0.75 * math.min(1, actor.scale) + h / 2 + self.up + 0.07 * math.sin(t * 2.4 + self.phase), 0)
	if self.jolt > 0 then
		at += Vector3.new(math.noise(t * 31, 1), math.noise(t * 31, 2), math.noise(t * 31, 3)) * self.jolt
	end
	self.part.Size = Vector3.new(w, h, 0.05)
	self.part.CFrame = CFrame.lookAt(at, workspace.CurrentCamera.CFrame.Position)
	-- 12 px of room for the rim
	-- Text stops growing at size 100, so a big number gets a coarser canvas instead
	local text = (if self.forever then 170 else 86) * s
	local k = math.min(1, 96 / text)
	self.gui.PixelsPerStud = PX * k
	self.pill.Size = UDim2.new(1, -12 * s * k, 1, -12 * s * k)
	self.rim.Thickness = 6 * s * k
	self.rim.Color = self.color
	self.label.TextSize = text * k
	self.label.TextColor3 = self.color:Lerp(Color3.new(1, 1, 1), 0.12)
end

return Meter
