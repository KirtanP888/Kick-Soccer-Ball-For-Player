-- Procedural full-body kick for the player's own character.
-- Writes joint.Transform every frame after the Animator runs, so it works
-- without uploading animation assets. Supports R15 (and a simpler R6 path).
local RunService = game:GetService("RunService")

local KickAnim = {}

-- Angles in radians, per joint, as {x, y, z}. Positive X swings a limb forward.
local KEYS = {
	{ t = 0.0, pose = {} },
	{ -- wind-up: plant left foot, swing right leg back, arms out for balance
		t = 0.22,
		pose = {
			RightHip = { -1.05, 0, 0 },
			RightKnee = { -1.5, 0, 0 },
			LeftKnee = { -0.35, 0, 0 },
			LeftHip = { 0.25, 0, 0 },
			LeftShoulder = { 0.3, 0, -1.1 },
			RightShoulder = { 0.7, 0, 0.5 },
			Waist = { 0, 0.4, 0 },
			Root = { 0.12, 0, 0 },
		},
	},
	{ -- strike
		t = 0.32,
		pose = {
			RightHip = { 1.25, 0, 0 },
			RightKnee = { -0.15, 0, 0 },
			LeftKnee = { -0.4, 0, 0 },
			LeftHip = { 0.2, 0, 0 },
			LeftShoulder = { -0.2, 0, -1.3 },
			RightShoulder = { -0.7, 0, 0.6 },
			Waist = { 0, -0.35, 0 },
			Root = { 0.28, 0, 0 },
		},
	},
	{ -- follow-through, leg high
		t = 0.55,
		pose = {
			RightHip = { 1.75, 0, 0 },
			RightKnee = { -0.3, 0, 0 },
			LeftKnee = { -0.25, 0, 0 },
			LeftShoulder = { -0.4, 0, -0.9 },
			RightShoulder = { -0.9, 0, 0.3 },
			Waist = { 0, -0.5, 0 },
			Root = { 0.2, 0, 0 },
		},
	},
	{ t = 0.95, pose = {} },
}
-- Played a bit faster than authored for a snappier kick
local SPEED = 1.4
for _, key in KEYS do
	key.t /= SPEED
end
KickAnim.StrikeTime = 0.32 / SPEED
KickAnim.Duration = 0.95 / SPEED

local R15 = {
	Root = { "LowerTorso", "Root" },
	Waist = { "UpperTorso", "Waist" },
	RightHip = { "RightUpperLeg", "RightHip" },
	RightKnee = { "RightLowerLeg", "RightKnee" },
	LeftHip = { "LeftUpperLeg", "LeftHip" },
	LeftKnee = { "LeftLowerLeg", "LeftKnee" },
	RightShoulder = { "RightUpperArm", "RightShoulder" },
	LeftShoulder = { "LeftUpperArm", "LeftShoulder" },
}

local function findJoints(char)
	local joints = {}
	for name, path in R15 do
		local part = char:FindFirstChild(path[1])
		local j = part and part:FindFirstChild(path[2])
		if j and (j:IsA("Motor6D") or j:IsA("AnimationConstraint")) then
			joints[name] = j
		end
	end
	if next(joints) then
		return joints, false
	end
	-- R6 fallback
	local torso = char:FindFirstChild("Torso")
	if torso then
		joints.RightHip = torso:FindFirstChild("Right Hip")
		joints.LeftHip = torso:FindFirstChild("Left Hip")
		joints.RightShoulder = torso:FindFirstChild("Right Shoulder")
		joints.LeftShoulder = torso:FindFirstChild("Left Shoulder")
	end
	return joints, true
end

local function smooth(a)
	return a * a * (3 - 2 * a)
end

local function sample(name, t)
	for i = 1, #KEYS - 1 do
		local a, b = KEYS[i], KEYS[i + 1]
		if t >= a.t and t <= b.t then
			local k = smooth((t - a.t) / (b.t - a.t))
			local pa = a.pose[name] or { 0, 0, 0 }
			local pb = b.pose[name] or { 0, 0, 0 }
			return pa[1] + (pb[1] - pa[1]) * k, pa[2] + (pb[2] - pa[2]) * k, pa[3] + (pb[3] - pa[3]) * k
		end
	end
	return 0, 0, 0
end

-- Plays the kick. Calls onStrike at the moment the foot hits the ball.
function KickAnim.Play(char, onStrike)
	local joints, isR6 = findJoints(char)
	local t0 = os.clock()
	local struck = false
	local conn
	conn = RunService.Stepped:Connect(function()
		local t = os.clock() - t0
		if not struck and t >= KickAnim.StrikeTime then
			struck = true
			task.spawn(onStrike)
		end
		if t >= KickAnim.Duration or not char.Parent then
			conn:Disconnect()
			for _, j in joints do
				pcall(function()
					j.Transform = CFrame.identity
				end)
			end
			return
		end
		for name, j in joints do
			local x, y, z = sample(name, t)
			local cf
			if isR6 then
				-- R6 hips/shoulders swing around their own Z axis
				local sign = if string.find(name, "Right") then 1 else -1
				cf = CFrame.Angles(0, 0, sign * x)
			else
				cf = CFrame.Angles(x, y, z)
			end
			pcall(function()
				j.Transform = cf
			end)
		end
	end)
	-- Make sure the ball still flies if the character vanished mid-kick
	task.delay(KickAnim.StrikeTime + 0.3, function()
		if not struck then
			struck = true
			onStrike()
		end
	end)
end

return KickAnim
