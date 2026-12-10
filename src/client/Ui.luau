-- Shared UI helpers and the main ScreenGui.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local SoundService = game:GetService("SoundService")

local Ui = {}

local player = Players.LocalPlayer

-- Licensed SFX from Roblox's free audio library (ProSoundEffects and APM).
local function id(n)
	return "rbxassetid://" .. n
end
Ui.Sounds = {
	Kick = id(9119327493), -- soccer ball kick
	Bounce = id(9119319631), -- ball bounce on grass
	Whistle = id(9117261163), -- referee whistle
	Cheer = id(9112766176), -- crowd cheer and applause
	Groan = id(9114010229), -- crowd disappointment
	Ambience = id(9119562817), -- stadium crowd loop
	Cash = id(9113728756), -- cash register
	Click = id(9119717529), -- UI switch click
	Whoosh = id(9120718279), -- fast swish
	DrumRoll = id(1842251033), -- snare drum roll
	Boom = id(9125404320), -- deep impact
	Chime = id(9114301515), -- synth chime (tier up)
	Sparkle = id(9119447936), -- wind chimes sparkle
	Shimmer = id(9125646918), -- magic shimmer whoosh
	Sting = id(1840076509), -- short victory sting
	Fanfare = id(1836473422), -- victory fanfare sting
	Step = "rbxasset://sounds/action_footsteps_plastic.mp3",
}
Ui.Sounds.Oof = Ui.Sounds.Groan

-- Sound groups so Settings can mute music and effects separately
Ui.SfxGroup = Instance.new("SoundGroup")
Ui.SfxGroup.Name = "KfpSfx"
Ui.SfxGroup.Volume = 1
Ui.SfxGroup.Parent = SoundService
Ui.MusicGroup = Instance.new("SoundGroup")
Ui.MusicGroup.Name = "KfpMusic"
Ui.MusicGroup.Volume = 1
Ui.MusicGroup.Parent = SoundService

function Ui.SetMusic(on: boolean)
	Ui.MusicGroup.Volume = if on then 1 else 0
end

function Ui.SetSfx(on: boolean)
	Ui.SfxGroup.Volume = if on then 1 else 0
end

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

-- A drawn gold coin (Roblox fonts have no coin emoji). props: Size, Position, AnchorPoint, ZIndex, Parent.
function Ui.coinIcon(props)
	local z = props.ZIndex or 1
	local coin = new("Frame", {
		Name = "CoinIcon",
		BackgroundColor3 = Color3.fromRGB(255, 196, 40),
		ZIndex = z,
	}, {
		new("UICorner", { CornerRadius = UDim.new(1, 0) }),
		new("UIAspectRatioConstraint", { AspectRatio = 1 }),
		new("UIStroke", { Thickness = 2, Color = Color3.fromRGB(120, 70, 0) }),
		new("UIGradient", {
			Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(200, 170, 120)),
			Rotation = 90,
		}),
		new("Frame", {
			Size = UDim2.fromScale(0.68, 0.68),
			Position = UDim2.fromScale(0.16, 0.16),
			BackgroundColor3 = Color3.fromRGB(255, 225, 90),
			ZIndex = z,
		}, {
			new("UICorner", { CornerRadius = UDim.new(1, 0) }),
			new("UIStroke", { Thickness = 1.5, Color = Color3.fromRGB(200, 130, 10), Transparency = 0.2 }),
		}),
		new("TextLabel", {
			Size = UDim2.fromScale(0.8, 0.8),
			Position = UDim2.fromScale(0.1, 0.1),
			BackgroundTransparency = 1,
			Font = Enum.Font.FredokaOne,
			TextScaled = true,
			Text = "C",
			TextColor3 = Color3.fromRGB(170, 100, 0),
			ZIndex = z,
		}),
	})
	for k, v in props do
		if k ~= "Parent" and k ~= "ZIndex" then
			coin[k] = v
		end
	end
	coin.Parent = props.Parent
	return coin
end

-- A coin icon with a number beside it, filling the given box. Returns the number label.
function Ui.coinAmount(props)
	local holder = new("Frame", {
		Name = "CoinAmount",
		BackgroundTransparency = 1,
		ZIndex = props.ZIndex or 1,
	})
	for k, v in props do
		if k ~= "Parent" and k ~= "TextColor3" and k ~= "Text" then
			holder[k] = v
		end
	end
	Ui.coinIcon({
		Size = UDim2.fromScale(0.8, 0.8),
		Position = UDim2.fromScale(0, 0.1),
		SizeConstraint = Enum.SizeConstraint.RelativeYY,
		ZIndex = (props.ZIndex or 1) + 1,
		Parent = holder,
	})
	local label = Ui.text({
		Text = props.Text or "0",
		Size = UDim2.fromScale(1, 1),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = props.TextColor3 or Color3.fromRGB(255, 220, 90),
		ZIndex = (props.ZIndex or 1) + 1,
		Parent = holder,
	})
	-- Keep the text just right of the icon whatever the box height
	local function fit()
		local h = holder.AbsoluteSize.Y
		label.Position = UDim2.fromOffset(h * 0.95, 0)
		label.Size = UDim2.new(1, -h * 0.95, 1, 0)
	end
	holder:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	fit()
	holder.Parent = props.Parent
	return label
end

-- Play a one-shot sound. maxLength trims long clips with a short fade-out.
function Ui.sound(soundId, volume, pitch, maxLength)
	local s = new("Sound", {
		SoundId = soundId,
		Volume = volume or 0.5,
		PlaybackSpeed = pitch or 1,
		SoundGroup = Ui.SfxGroup,
		Parent = SoundService,
	})
	s:Play()
	s.Ended:Connect(function()
		s:Destroy()
	end)
	local life = maxLength or 12
	task.delay(life, function()
		if s.Parent then
			if maxLength then
				local tw = TweenService:Create(s, TweenInfo.new(0.6), { Volume = 0 })
				tw:Play()
				tw.Completed:Wait()
			end
			s:Destroy()
		end
	end)
	return s
end

-- Low stadium crowd in the background
local ambience = new(
	"Sound",
	{ SoundId = Ui.Sounds.Ambience, Volume = 0.12, Looped = true, SoundGroup = Ui.MusicGroup, Parent = SoundService }
)
ambience:Play()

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
	Position = UDim2.new(0.5, -280, 0, 132),
	BackgroundTransparency = 1,
	ZIndex = 45, -- over the panels (20+), or "they don't have room" hides behind the trade window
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

function Ui.anyOpen(): boolean
	for _, o in panels do
		if o.frame.Visible then
			return true
		end
	end
	return false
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
