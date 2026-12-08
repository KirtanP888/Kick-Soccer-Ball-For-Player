-- Shown behind Roblox's Escape menu (where the Leave button lives): big rainbow letters
-- at the top and bottom reminding the player their squad keeps earning while they're gone.
local Players = game:GetService("Players")
local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Ui = require(script.Parent:WaitForChild("Ui"))
local new = Ui.new

local LeaveScreen = {}

local MESSAGE = "YOU EARN MONEY WHILE YOU'RE GONE!"

local player = Players.LocalPlayer

local function rainbow(offset: number): ColorSequence
	local keys = {}
	for i = 0, 6 do
		keys[i + 1] = ColorSequenceKeypoint.new(i / 6, Color3.fromHSV((i / 6 + offset) % 1, 0.85, 1))
	end
	return ColorSequence.new(keys)
end

function LeaveScreen.Start()
	-- Its own ScreenGui so it covers the whole HUD; Roblox's menu still draws on top
	local gui = new("ScreenGui", {
		Name = "LeaveGui",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		DisplayOrder = 100,
		Enabled = false,
		Parent = player:WaitForChild("PlayerGui"),
	})

	local gradients = {}
	local function banner(atBottom: boolean)
		local holder = new("Frame", {
			AnchorPoint = Vector2.new(0.5, if atBottom then 1 else 0),
			Position = UDim2.fromScale(0.5, if atBottom then 1 else 0),
			Size = UDim2.fromScale(1, 0.17),
			BackgroundColor3 = Color3.new(0, 0, 0),
			BackgroundTransparency = 0.3,
			BorderSizePixel = 0,
			Parent = gui,
		})
		local big = Ui.text({
			Text = MESSAGE,
			Size = UDim2.fromScale(0.96, 0.62),
			Position = UDim2.fromScale(0.02, if atBottom then 0.34 else 0.04),
			Font = Enum.Font.GothamBlack,
			Parent = holder,
		})
		big:FindFirstChildOfClass("UIStroke").Thickness = 4
		table.insert(gradients, new("UIGradient", { Color = rainbow(0), Parent = big }))
		return Ui.text({
			Text = "",
			Size = UDim2.fromScale(0.9, 0.28),
			Position = UDim2.fromScale(0.05, if atBottom then 0.05 else 0.68),
			TextColor3 = Color3.fromRGB(140, 255, 150),
			Parent = holder,
		})
	end
	local lines = { banner(false), banner(true) }

	local conn = nil
	local function open()
		local income = player:GetAttribute("Income") or 0
		local most = income * Config.OfflineRate * Config.OfflineMaxSeconds
		local sub = if most >= 1
			then string.format(
				"Your squad can bank up to %s over %d hours",
				Config.FormatMoney(most),
				Config.OfflineMaxSeconds // 3600
			)
			else "Sign a player and they earn for you while you're away"
		for _, l in lines do
			l.Text = sub
		end
		gui.Enabled = true
		if not conn then
			conn = RunService.RenderStepped:Connect(function()
				local colors = rainbow(os.clock() * 0.25)
				for _, g in gradients do
					g.Color = colors
				end
			end)
		end
	end
	local function close()
		gui.Enabled = false
		if conn then
			conn:Disconnect()
			conn = nil
		end
	end

	GuiService.MenuOpened:Connect(open)
	GuiService.MenuClosed:Connect(close)
end

return LeaveScreen
