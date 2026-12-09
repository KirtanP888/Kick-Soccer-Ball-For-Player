-- Plays the video named in ad-studio/settings.luau as soon as you press Play.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Settings = require(ReplicatedStorage:WaitForChild("AdSettings"))
local Runner = require(ReplicatedStorage:WaitForChild("AdKit"):WaitForChild("Runner"))
local video = require(ReplicatedStorage:WaitForChild("Videos"):WaitForChild(Settings.Video))

Runner.play(video, Settings)
