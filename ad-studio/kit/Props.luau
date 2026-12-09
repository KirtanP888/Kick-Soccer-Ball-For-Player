-- Props: for now, footballs. A ball is a white sphere with dark patches.
-- spec: at (set-relative ground point under the ball), size (default 2), glow (bright neon
-- ball with a light, for space shots), color.
local Util = require(script.Parent.Util)

local Props = {}

local PHI = (1 + math.sqrt(5)) / 2
local PATCH_DIRS = {}
for _, v in
	{
		{ 0, 1, PHI },
		{ 0, -1, PHI },
		{ 0, 1, -PHI },
		{ 0, -1, -PHI },
		{ 1, PHI, 0 },
		{ -1, PHI, 0 },
		{ 1, -PHI, 0 },
		{ -1, -PHI, 0 },
		{ PHI, 0, 1 },
		{ -PHI, 0, 1 },
		{ PHI, 0, -1 },
		{ -PHI, 0, -1 },
	}
do
	table.insert(PATCH_DIRS, Vector3.new(v[1], v[2], v[3]).Unit)
end

local Prop = {}
Prop.__index = Prop

function Prop:aimPoint(): Vector3
	return self.part.Position
end

function Prop:position(): Vector3
	return self.part.Position
end

function Prop:destroy()
	self.part:Destroy()
end

function Props.ball(ctx, name: string, spec)
	local size = spec.size or 2
	local at = ctx:at(spec.at or Vector3.zero) + Vector3.new(0, size / 2, 0)
	local ball = Util.part({
		Name = name,
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(size, size, size),
		Color = Util.color(spec.color or "white"),
		Material = if spec.glow then Enum.Material.Neon else Enum.Material.SmoothPlastic,
		CFrame = CFrame.new(at),
		Parent = ctx.folder,
	})
	if spec.glow then
		local light = Instance.new("PointLight")
		light.Range = size * 6
		light.Brightness = 4
		light.Parent = ball
	else
		for _, n in PATCH_DIRS do
			local patch = Util.part({
				Name = "Patch",
				Shape = Enum.PartType.Cylinder,
				Size = Vector3.new(0.08, 0.42, 0.42) * size,
				Color = Color3.fromRGB(30, 30, 35),
				CFrame = CFrame.lookAt(at + n * size * 0.47, at + n * size) * CFrame.Angles(0, math.pi / 2, 0),
				Massless = true,
				Parent = ball,
			})
			patch.Anchored = false
			local w = Instance.new("WeldConstraint")
			w.Part0 = ball
			w.Part1 = patch
			w.Parent = patch
		end
	end
	return setmetatable({ kind = "prop", name = name, part = ball, size = size }, Prop)
end

return Props
