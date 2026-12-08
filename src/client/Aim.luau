-- Where the player is pointing (mouse or finger) while aiming a shot, plus arrow / WASD
-- keys. Input that lands on a button is ignored, so pressing SHOOT never moves the aim.
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local Aim = {}

local pointer: Vector2? = nil

local function track(input, processed)
	if processed then
		return
	end
	if input.UserInputType == Enum.UserInputType.MouseMovement then
		pointer = UserInputService:GetMouseLocation()
	elseif input.UserInputType == Enum.UserInputType.Touch then
		local inset = GuiService:GetGuiInset()
		pointer = Vector2.new(input.Position.X + inset.X, input.Position.Y + inset.Y)
	end
end
UserInputService.InputChanged:Connect(track)
UserInputService.InputBegan:Connect(track)

function Aim.Reset()
	pointer = nil
end

-- Viewport position last pointed at since Reset, or nil
function Aim.Pointer(): Vector2?
	return pointer
end

local function down(a, b): number
	return if UserInputService:IsKeyDown(a) or UserInputService:IsKeyDown(b) then 1 else 0
end

-- -1..1 on each axis. Using keys drops the pointer so the two don't fight.
function Aim.Keys(): (number, number)
	local x = down(Enum.KeyCode.D, Enum.KeyCode.Right) - down(Enum.KeyCode.A, Enum.KeyCode.Left)
	local y = down(Enum.KeyCode.W, Enum.KeyCode.Up) - down(Enum.KeyCode.S, Enum.KeyCode.Down)
	if x ~= 0 or y ~= 0 then
		pointer = nil
	end
	return x, y
end

return Aim
