-- Hold Shift to sprint. Other scripts change WalkSpeed too (0 while a kick is lined up,
-- 28 for the run-up to the spot), so this only touches the plain walking speeds and
-- leaves those alone.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Sprint = {}

local WALK = 16
local RUN = 26
local player = Players.LocalPlayer

function Sprint.Start()
	RunService.Heartbeat:Connect(function()
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not hum then
			return
		end
		local speed = hum.WalkSpeed
		-- Only walking speeds: 0 (frozen) and the scripted run-up speed are left alone
		if speed ~= WALK and speed ~= RUN then
			return
		end
		local want = if UserInputService:IsKeyDown(Enum.KeyCode.LeftShift)
				or UserInputService:IsKeyDown(Enum.KeyCode.RightShift)
			then RUN
			else WALK
		if speed ~= want then
			hum.WalkSpeed = want
		end
	end)
end

return Sprint
