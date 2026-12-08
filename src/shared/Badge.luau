-- Club crests built from UI frames, so they work in BillboardGuis and ScreenGuis alike.
-- Styles: plain, stripes, hoops, halves, sash, cross, chevron (shield shapes) and round (roundel).

local Badge = {}

local BLACK = Color3.fromRGB(15, 15, 20)
local GOLD = Color3.fromRGB(255, 205, 60)

local function make(class, props)
	local o = Instance.new(class)
	for k, v in props do
		o[k] = v
	end
	return o
end

local function brightness(c: Color3): number
	return c.R * 0.3 + c.G * 0.59 + c.B * 0.11
end

-- Two colors that read well side by side, even for all-red or all-white kits.
local function pair(club)
	local a, b = club.primary, club.secondary
	if
		math.abs(brightness(a) - brightness(b)) < 0.12 and (a.R - b.R) ^ 2 + (a.G - b.G) ^ 2 + (a.B - b.B) ^ 2 < 0.05
	then
		b = if brightness(a) > 0.6 then BLACK else Color3.new(1, 1, 1)
	end
	return a, b
end

-- Hard-edged gradient: n bands alternating a/b.
local function bands(a, b, n)
	local kps = {}
	for i = 0, n - 1 do
		local c = if i % 2 == 0 then a else b
		local t0, t1 = i / n, (i + 1) / n
		table.insert(kps, ColorSequenceKeypoint.new(t0, c))
		table.insert(kps, ColorSequenceKeypoint.new(math.max(t0, t1 - 0.001), c))
	end
	-- ColorSequence wants strictly increasing times ending at 1
	local out, last = {}, -1
	for _, k in kps do
		if k.Time > last then
			table.insert(out, k)
			last = k.Time
		end
	end
	if out[#out].Time < 1 then
		table.insert(out, ColorSequenceKeypoint.new(1, out[#out].Value))
	end
	return ColorSequence.new(out)
end

local function patternFor(style, a, b)
	if style == "stripes" then
		return bands(a, b, 5), 0
	elseif style == "hoops" then
		return bands(a, b, 5), 90
	elseif style == "halves" then
		return bands(a, b, 2), 0
	elseif style == "sash" then
		return ColorSequence.new({
			ColorSequenceKeypoint.new(0, a),
			ColorSequenceKeypoint.new(0.38, a),
			ColorSequenceKeypoint.new(0.381, b),
			ColorSequenceKeypoint.new(0.62, b),
			ColorSequenceKeypoint.new(0.621, a),
			ColorSequenceKeypoint.new(1, a),
		}),
			45
	end
	return ColorSequence.new(a), 0
end

-- One filled shield piece (body + pointed base), inset from the parent's edges.
local function shieldShape(parent, inset, z, colorSeq, rotation, solid)
	local body = make("Frame", {
		Name = "Body",
		BorderSizePixel = 0,
		BackgroundColor3 = solid or Color3.new(1, 1, 1),
		Position = UDim2.fromOffset(inset, inset),
		Size = UDim2.new(1, -2 * inset, 0.56, -inset),
		ZIndex = z + 1,
		Parent = parent,
	})
	make("UICorner", { CornerRadius = UDim.new(0.12, 0), Parent = body })
	local point = make("Frame", {
		Name = "Point",
		BorderSizePixel = 0,
		BackgroundColor3 = solid or Color3.new(1, 1, 1),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.56, -inset * 0.5),
		SizeConstraint = Enum.SizeConstraint.RelativeXX,
		Size = UDim2.new(0.707, -inset * 1.414, 0.707, -inset * 1.414),
		Rotation = 45,
		ZIndex = z,
		Parent = parent,
	})
	make("UICorner", { CornerRadius = UDim.new(0.08, 0), Parent = point })
	if colorSeq then
		make("UIGradient", { Color = colorSeq, Rotation = rotation, Parent = body })
		make("UIGradient", { Color = colorSeq, Rotation = rotation - 45, Parent = point })
	end
	return body, point
end

local function label(parent, text, z, size, pos, color)
	local t = make("TextLabel", {
		BackgroundTransparency = 1,
		Text = text,
		Font = Enum.Font.GothamBlack,
		TextScaled = true,
		TextColor3 = color or Color3.new(1, 1, 1),
		Size = size,
		Position = pos,
		ZIndex = z,
		Parent = parent,
	})
	make("UIStroke", { Thickness = 1.5, Color = BLACK, Parent = t })
	return t
end

-- Builds a crest for `club` (a Roster.Clubs entry). size: UDim2. Returns the holder frame.
function Badge.Club(club, size: UDim2, parent: Instance?, zBase: number?)
	local z = zBase or 1
	local holder = make("Frame", { Name = "ClubBadge", BackgroundTransparency = 1, Size = size, ZIndex = z })
	make("UIAspectRatioConstraint", { AspectRatio = 0.86, Parent = holder })
	local a, b = pair(club)

	if club.style == "round" then
		local ring = make("Frame", {
			BackgroundColor3 = a,
			Size = UDim2.fromScale(1, 1),
			ZIndex = z,
			Parent = holder,
		})
		make("UIAspectRatioConstraint", { AspectRatio = 1, Parent = ring })
		make("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = ring })
		make("UIStroke", { Thickness = 2, Color = BLACK, Parent = ring })
		local inner = make("Frame", {
			BackgroundColor3 = b,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(0.68, 0.68),
			ZIndex = z + 1,
			Parent = ring,
		})
		make("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = inner })
		make("UIStroke", { Thickness = 1, Color = BLACK, Transparency = 0.4, Parent = inner })
		label(ring, club.abbr, z + 3, UDim2.fromScale(0.6, 0.34), UDim2.fromScale(0.2, 0.33))
	else
		-- Black outline shape behind, patterned fill on top
		shieldShape(holder, 0, z, nil, 0, BLACK)
		local seq, rot = patternFor(club.style, a, b)
		local body = shieldShape(holder, 2, z + 2, seq, rot)
		if club.style == "cross" then
			make("Frame", {
				BorderSizePixel = 0,
				BackgroundColor3 = b,
				Size = UDim2.fromScale(0.2, 1),
				Position = UDim2.fromScale(0.4, 0),
				ZIndex = z + 4,
				Parent = body,
			})
			make("Frame", {
				BorderSizePixel = 0,
				BackgroundColor3 = b,
				Size = UDim2.fromScale(1, 0.22),
				Position = UDim2.fromScale(0, 0.38),
				ZIndex = z + 4,
				Parent = body,
			})
		elseif club.style == "chevron" then
			local chev = make("Frame", {
				BorderSizePixel = 0,
				BackgroundColor3 = b,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.95),
				SizeConstraint = Enum.SizeConstraint.RelativeXX,
				Size = UDim2.fromScale(0.6, 0.6),
				Rotation = 45,
				ZIndex = z + 4,
				Parent = body,
			})
			make("UIStroke", { Thickness = 1, Color = BLACK, Transparency = 0.5, Parent = chev })
		end
		-- Top band with the club's initials, like a real crest
		local band = make("Frame", {
			BorderSizePixel = 0,
			BackgroundColor3 = BLACK,
			BackgroundTransparency = 0.25,
			Position = UDim2.fromScale(0.08, 0.36),
			Size = UDim2.fromScale(0.84, 0.3),
			ZIndex = z + 5,
			Parent = holder,
		})
		make("UICorner", { CornerRadius = UDim.new(0.25, 0), Parent = band })
		label(band, club.abbr, z + 6, UDim2.fromScale(0.9, 0.84), UDim2.fromScale(0.05, 0.08), Color3.new(1, 1, 1))
	end

	if club.stars and club.stars > 0 then
		label(
			holder,
			string.rep("★", math.min(club.stars, 5)),
			z + 7,
			UDim2.fromScale(1.1, 0.2),
			UDim2.fromScale(-0.05, -0.2),
			GOLD
		)
	end
	holder.Parent = parent
	return holder
end

return Badge
