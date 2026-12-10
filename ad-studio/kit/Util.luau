-- Small helpers shared by the kit.
local Util = {}

Util.RAINBOW = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 70, 70)),
	ColorSequenceKeypoint.new(0.2, Color3.fromRGB(255, 170, 40)),
	ColorSequenceKeypoint.new(0.4, Color3.fromRGB(255, 240, 60)),
	ColorSequenceKeypoint.new(0.6, Color3.fromRGB(70, 255, 120)),
	ColorSequenceKeypoint.new(0.8, Color3.fromRGB(70, 160, 255)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(220, 80, 255)),
})

-- Named colours usable anywhere a colour is asked for in a shot list
Util.COLORS = {
	gold = Color3.fromRGB(255, 205, 60),
	white = Color3.fromRGB(255, 255, 255),
	purple = Color3.fromRGB(170, 90, 255),
	green = Color3.fromRGB(70, 255, 130),
	orange = Color3.fromRGB(255, 150, 40),
	blue = Color3.fromRGB(70, 160, 255),
	cyan = Color3.fromRGB(110, 230, 255),
	red = Color3.fromRGB(255, 60, 60),
	pink = Color3.fromRGB(255, 120, 210),
	grey = Color3.fromRGB(150, 150, 150),
	lightning = Color3.fromRGB(150, 220, 255),
	blood = Color3.fromRGB(255, 28, 38),
	steel = Color3.fromRGB(165, 172, 190),
	rust = Color3.fromRGB(190, 95, 45),
	violet = Color3.fromRGB(150, 60, 255),
	rock = Color3.fromRGB(172, 168, 182),
	rockDark = Color3.fromRGB(132, 127, 145),
	coal = Color3.fromRGB(52, 36, 34),
	bronze = Color3.fromRGB(205, 127, 50),
	black = Color3.fromRGB(0, 0, 0),
	goat = Color3.fromRGB(0, 255, 230), -- the game's GOAT Zone and "The GOAT" title
	mythic = Color3.fromRGB(255, 60, 130),
	cash = Color3.fromRGB(95, 235, 120),
}

function Util.color(c): Color3
	if typeof(c) == "Color3" then
		return c
	end
	return Util.COLORS[c or "white"] or Util.COLORS.white
end

-- Colour of a rainbow at time t (cycles once a second at speed 1)
function Util.rainbowAt(t: number, speed: number?): Color3
	return Color3.fromHSV((t * (speed or 1)) % 1, 0.75, 1)
end

function Util.ease(kind: string?, a: number): number
	a = math.clamp(a, 0, 1)
	if kind == "linear" then
		return a
	elseif kind == "in" then
		return a * a * a
	elseif kind == "out" then
		return 1 - (1 - a) ^ 3
	elseif kind == "back" then
		local c1 = 1.70158
		local c3 = c1 + 1
		return 1 + c3 * (a - 1) ^ 3 + c1 * (a - 1) ^ 2
	elseif kind == "snap" then
		return 1 - (1 - a) ^ 6
	end
	-- "inOut" (default)
	return if a < 0.5 then 4 * a * a * a else 1 - (-2 * a + 2) ^ 3 / 2
end

function Util.lerp(a: number, b: number, t: number): number
	return a + (b - a) * t
end

-- Anchored, non-colliding, smooth part
function Util.part(props): BasePart
	local p = Instance.new(props.ClassName or "Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	local parent = props.Parent
	for k, v in props do
		if k ~= "Parent" and k ~= "ClassName" then
			p[k] = v
		end
	end
	p.Parent = parent
	return p
end

return Util
