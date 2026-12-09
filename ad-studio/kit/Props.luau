-- Props: for now, footballs. They look like the game's ball: white with 12 dark
-- pentagons (BallLook).
-- spec: at (set-relative ground point under the ball), size (default 2), glow (bright neon
-- ball with a light, for space shots), color.
local BallLook = require(script.Parent.BallLook)
local Util = require(script.Parent.Util)

local Props = {}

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
	end
	BallLook.Dress(ball, "full")
	return setmetatable({ kind = "prop", name = name, part = ball, size = size }, Prop)
end

return Props
