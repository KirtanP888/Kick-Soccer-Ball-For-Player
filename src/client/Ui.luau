-- Shared UI helpers and the main ScreenGui.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local SoundService = game:GetService("SoundService")

local Ui = {}

local player = Players.LocalPlayer

Ui.Sounds = {
	Kick = "rbxasset://sounds/action_jump_land.mp3",
	Click = "rbxasset://sounds/volume_slider.ogg",
	Big = "rbxasset://sounds/impact_explosion_03.mp3",
	Oof = "rbxasset://sounds/oof.ogg",
	Thud = "rbxasset://sounds/action_get_up.mp3",
	Whoosh = "rbxasset://sounds/action_falling.ogg",
	Step = "rbxasset://sounds/action_footsteps_plastic.mp3",
}

function Ui.new(class, props, children)
	local inst = Instance.new(class)
	for k, v in props or {} do
		if k ~= "Parent" then
			inst[k] = v
		end
	end
	for _, c in children or {} do
		c.Parent = inst
	end
	if props and props.Parent then
		inst.Parent = props.Parent
	end
	return inst
end
local new = Ui.new

function Ui.corner(r)
	return new("UICorner", { CornerRadius = UDim.new(0, r or 12) })
end

function Ui.stroke(t, c)
	return new(
		"UIStroke",
		{ Thickness = t or 3, Color = c or Color3.new(0, 0, 0), ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual }
	)
end

function Ui.text(props)
	local t = new("TextLabel", {
		BackgroundTransparency = 1,
		Font = Enum.Font.FredokaOne,
		TextScaled = true,
		TextColor3 = Color3.new(1, 1, 1),
	})
	for k, v in props do
		if k ~= "Parent" then
			t[k] = v
		end
	end
	Ui.stroke(2).Parent = t
	t.Parent = props.Parent
	return t
end

function Ui.button(props, label, color)
	local b = new("TextButton", { AutoButtonColor = true, BackgroundColor3 = color, Text = "" })
	for k, v in props do
		if k ~= "Parent" then
			b[k] = v
		end
	end
	Ui.corner(14).Parent = b
	new("UIStroke", { Thickness = 3, Color = Color3.new(0, 0, 0), ApplyStrokeMode = Enum.ApplyStrokeMode.Border }).Parent =
		b
	new("UIGradient", { Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(190, 190, 190)), Rotation = 90 }).Parent =
		b
	local t =
		Ui.text({ Text = label, Size = UDim2.fromScale(0.9, 0.75), Position = UDim2.fromScale(0.05, 0.12), Parent = b })
	t.Name = "Label"
	b.Parent = props.Parent
	local scale = new("UIScale", { Parent = b })
	b.MouseButton1Down:Connect(function()
		TweenService:Create(scale, TweenInfo.new(0.06), { Scale = 0.92 }):Play()
	end)
	b.MouseButton1Up:Connect(function()
		TweenService:Create(scale, TweenInfo.new(0.15, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	end)
	b.MouseLeave:Connect(function()
		TweenService:Create(scale, TweenInfo.new(0.15), { Scale = 1 }):Play()
	end)
	return b
end

function Ui.sound(id, volume, pitch)
	local s = new("Sound", { SoundId = id, Volume = volume or 0.5, PlaybackSpeed = pitch or 1, Parent = SoundService })
	s:Play()
	s.Ended:Connect(function()
		s:Destroy()
	end)
	task.delay(5, function()
		if s.Parent then
			s:Destroy()
		end
	end)
end

Ui.gui = new("ScreenGui", {
	Name = "KickGui",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	Parent = player:WaitForChild("PlayerGui"),
})

-- Toasts
local toastHolder = new("Frame", {
	Size = UDim2.fromOffset(560, 200),
	Position = UDim2.new(0.5, -280, 0, 182),
	BackgroundTransparency = 1,
	Parent = Ui.gui,
}, { new("UIListLayout", { HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 6) }) })

function Ui.toast(msg, color)
	local t = Ui.text({
		Text = msg,
		Size = UDim2.fromOffset(560, 30),
		TextColor3 = color or Color3.new(1, 1, 1),
		Parent = toastHolder,
	})
	t.TextTransparency = 1
	TweenService:Create(t, TweenInfo.new(0.2), { TextTransparency = 0 }):Play()
	task.delay(2.8, function()
		local tw = TweenService:Create(t, TweenInfo.new(0.4), { TextTransparency = 1 })
		tw:Play()
		t:FindFirstChildOfClass("UIStroke").Transparency = 1
		tw.Completed:Wait()
		t:Destroy()
	end)
end

-- Modal panels. Only one is open at a time.
local panels = {}

function Ui.panel(title, color, size)
	size = size or Vector2.new(640, 480)
	local f = new("Frame", {
		Size = UDim2.fromOffset(size.X, size.Y),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		BackgroundColor3 = Color3.fromRGB(28, 32, 50),
		Visible = false,
		ZIndex = 20,
		Parent = Ui.gui,
	}, { Ui.corner(20), Ui.stroke(4) })
	local header = new(
		"Frame",
		{ Size = UDim2.new(1, 0, 0, 64), BackgroundColor3 = color, ZIndex = 21, Parent = f },
		{ Ui.corner(20) }
	)
	Ui.text({
		Text = title,
		Size = UDim2.new(0.6, 0, 0, 48),
		Position = UDim2.fromOffset(20, 8),
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 22,
		Parent = header,
	})
	local close = Ui.button(
		{ Size = UDim2.fromOffset(50, 50), Position = UDim2.new(1, -60, 0, 7), ZIndex = 22, Parent = header },
		"X",
		Color3.fromRGB(230, 60, 60)
	)
	close.Activated:Connect(function()
		f.Visible = false
	end)
	local scale = new("UIScale", { Parent = f })
	local p = { frame = f, header = header, scale = scale, size = size }
	table.insert(panels, p)
	return p
end

-- Shrink a fixed-size frame so it always fits the screen (small windows, phones).
function Ui.fitScale(size: Vector2): number
	local vp = workspace.CurrentCamera.ViewportSize
	return math.min(1, (vp.X - 40) / size.X, (vp.Y - 60) / size.Y)
end

function Ui.toggle(p, onOpen)
	local opening = not p.frame.Visible
	for _, o in panels do
		o.frame.Visible = false
	end
	if opening then
		p.frame.Visible = true
		Ui.sound(Ui.Sounds.Click, 0.6)
		local fit = Ui.fitScale(p.size)
		p.scale.Scale = fit * 0.6
		TweenService:Create(p.scale, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Scale = fit }):Play()
		if onOpen then
			onOpen()
		end
	end
end

function Ui.closeAll()
	for _, o in panels do
		o.frame.Visible = false
	end
end

-- League badge: colored rounded square with an emoji.
function Ui.leagueBadge(league, size, parent)
	local b = new(
		"Frame",
		{ Size = size, BackgroundColor3 = league.color, Parent = parent },
		{ Ui.corner(8), Ui.stroke(2) }
	)
	local t = new("TextLabel", {
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(0.86, 0.86),
		Position = UDim2.fromScale(0.07, 0.07),
		TextScaled = true,
		Text = league.icon,
		Parent = b,
	})
	t.Name = "Icon"
	return b
end

-- OVR card colored by rarity.
function Ui.ovrCard(ovr, rarity, size, parent)
	local c = new(
		"Frame",
		{ Size = size, BackgroundColor3 = rarity.color, Parent = parent },
		{ Ui.corner(8), Ui.stroke(2) }
	)
	local t = Ui.text({
		Text = tostring(ovr),
		Size = UDim2.fromScale(0.9, 0.85),
		Position = UDim2.fromScale(0.05, 0.08),
		Font = Enum.Font.GothamBlack,
		Parent = c,
	})
	t.Name = "Ovr"
	return c
end

return Ui
