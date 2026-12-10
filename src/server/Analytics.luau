-- Funnel analytics (Creator Dashboard > Analytics > Funnels). Server only: AnalyticsService
-- ignores the client and anything run in Studio, so nothing shows until the place is published.
--
-- Onboarding funnel (one per player, first time only):
--   Analytics.Onboard(player, "Kick3") logs that step. Each step is sent once per player per
--   server visit, and Roblox itself counts only the first time ever.
-- Recurring funnels ("Match", "Trade"):
--   local id = Analytics.NewSession()
--   Analytics.Step(player, "Match", id, 1, "Match Started", "Mode - ranked")
--
-- Logging a later onboarding step auto-completes the earlier ones, so steps are numbered in
-- the order players normally reach them. Never renumber a step: append new ones at the end.
local AnalyticsService = game:GetService("AnalyticsService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")

local Analytics = {}

-- { key, dashboard name }. The key is what the rest of the server passes to Onboard.
local ONBOARDING = {
	{ "Joined", "Player Joined" },
	{ "Kick1", "Kick 1" },
	{ "Kick3", "Kick 3" },
	{ "Kick5", "Kick 5" },
	{ "Kick10", "Kick 10" },
	{ "Upgrade", "First Upgrade" },
	{ "TrainingEntered", "Entered Training Ground" },
	{ "TrainingGoal", "First Training Goal" },
	{ "Match", "First Match Finished" },
	{ "Quest", "First Quest Claimed" },
	{ "Trade", "First Trade Completed" },
	{ "Rebirth", "First Rebirth" },
}

local stepOf, nameOf = {}, {}
for i, entry in ONBOARDING do
	stepOf[entry[1]] = i
	nameOf[entry[1]] = entry[2]
end

-- The kick count that completes each kick step (Main.server calls Analytics.Kicked)
local KICK_STEPS = { [1] = "Kick1", [3] = "Kick3", [5] = "Kick5", [10] = "Kick10" }

local sent = {} -- [Player] = { [key] = true }

-- A funnel's one filter, e.g. "Mode - ranked", shown as CustomField01
local function fields(filter: string?)
	if not filter then
		return nil
	end
	return { [Enum.AnalyticsCustomFieldKeys.CustomField01.Name] = filter }
end

-- Analytics must never break the game, so every call is protected
local function safe(fn, ...)
	local ok, err = pcall(fn, ...)
	if not ok then
		warn("[Analytics]", err)
	end
end

function Analytics.Onboard(player: Player, key: string)
	local step = stepOf[key]
	if not step then
		warn("[Analytics] unknown onboarding step", key)
		return
	end
	if not player.Parent then
		return
	end
	local done = sent[player]
	if not done then
		done = {}
		sent[player] = done
	end
	if done[key] then
		return
	end
	done[key] = true
	safe(function()
		AnalyticsService:LogOnboardingFunnelStepEvent(player, step, nameOf[key])
	end)
end

-- Call after a kick has been counted; logs the kick milestones
function Analytics.Kicked(player: Player, totalKicks: number)
	local key = KICK_STEPS[totalKicks]
	if key then
		Analytics.Onboard(player, key)
	end
end

function Analytics.NewSession(): string
	return HttpService:GenerateGUID(false)
end

-- filter: optional dashboard filter such as "Mode - ranked"; only the first step's counts
function Analytics.Step(player: Player, funnel: string, sessionId: string, step: number, name: string, filter: string?)
	if not player.Parent then
		return
	end
	safe(function()
		AnalyticsService:LogFunnelStepEvent(player, funnel, sessionId, step, name, fields(filter))
	end)
end

Players.PlayerRemoving:Connect(function(player)
	sent[player] = nil
end)

return Analytics
