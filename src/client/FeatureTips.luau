-- First-time tips: a short card the first time someone opens Training, Trading or Matches,
-- in the same style as the welcome tutorial. Seen tips are saved (data.tips) so each one
-- shows once per player. The text lives in Config.FeatureTips.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Ui = require(script.Parent:WaitForChild("Ui"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local new, text, button = Ui.new, Ui.text, Ui.button
local GOLD = Color3.fromRGB(255, 220, 90)
local SIZE = Vector2.new(480, 300)

local FeatureTips = {}

local seen = {} -- [name] = true, from the save plus anything shown this session
local loaded = false
local current = nil

-- On its own ScreenGui above everything else, so it sits over the training HUD too
local gui = new("ScreenGui", {
	Name = "FeatureTips",
	ResetOnSpawn = false,
	DisplayOrder = 50,
	IgnoreGuiInset = true,
	Parent = Players.LocalPlayer:WaitForChild("PlayerGui"),
})

function FeatureTips.SetData(d)
	if type(d) ~= "table" then
		return
	end
	loaded = true
	for name, v in (if type(d.tips) == "table" then d.tips else {}) do
		if v == true then
			seen[name] = true
		end
	end
end

function FeatureTips.IsOpen(): boolean
	return current ~= nil
end

local function close()
	local card = current
	if not card then
		return
	end
	current = nil
	local scale = card:FindFirstChildOfClass("UIScale")
	if scale then
		TweenService:Create(scale, TweenInfo.new(0.15), { Scale = 0 }):Play()
	end
	task.delay(0.16, function()
		card:Destroy()
	end)
end

function FeatureTips.Show(name: string)
	local tip = Config.FeatureTips[name]
	if not tip or not loaded or seen[name] then
		return
	end
	-- Opened another feature with a tip still up: that one's done, show the new one
	close()
	seen[name] = true
	task.spawn(function()
		Remotes.ShopAction:InvokeServer("tip", name)
	end)

	local card = new("Frame", {
		Size = UDim2.fromOffset(SIZE.X, SIZE.Y),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		BackgroundColor3 = Color3.fromRGB(28, 32, 50),
		Parent = gui,
	}, { Ui.corner(20), new("UIStroke", { Thickness = 4, Color = GOLD }) })
	local scale = new("UIScale", { Scale = 0, Parent = card })
	text({
		Text = "NEW: " .. tip.title,
		Size = UDim2.new(1, -30, 0, 38),
		Position = UDim2.fromOffset(15, 14),
		TextColor3 = GOLD,
		Parent = card,
	})
	for i, line in tip.lines do
		local row = new("Frame", {
			Size = UDim2.new(1, -40, 0, 50),
			Position = UDim2.fromOffset(20, 60 + (i - 1) * 56),
			BackgroundTransparency = 1,
			Parent = card,
		})
		new("Frame", {
			Size = UDim2.fromOffset(34, 34),
			Position = UDim2.fromOffset(0, 8),
			BackgroundColor3 = GOLD,
			Parent = row,
		}, {
			Ui.corner(17),
			text({ Text = tostring(i), Size = UDim2.fromScale(0.7, 0.7), Position = UDim2.fromScale(0.15, 0.15) }),
		})
		text({
			Text = line,
			Size = UDim2.new(1, -48, 1, 0),
			Position = UDim2.fromOffset(46, 0),
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			Parent = row,
		})
	end
	local ok = button({
		Size = UDim2.fromOffset(180, 48),
		Position = UDim2.new(0.5, -90, 1, -62),
		Parent = card,
	}, "GOT IT!", Color3.fromRGB(60, 200, 80))
	ok.Activated:Connect(close)

	current = card
	Ui.sound(Ui.Sounds.Chime, 0.4)
	TweenService:Create(scale, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Scale = Ui.fitScale(SIZE) }):Play()
end

return FeatureTips
