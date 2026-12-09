-- Robux purchases: game pass ownership and developer product receipts.
-- Main.server passes in the hooks it needs through Shop.Init(ctx).
--
-- ProcessReceipt is idempotent: every granted PurchaseId is logged in the player's saved
-- data, and a purchase only reports PurchaseGranted once that log has been saved. If the
-- save fails, Roblox retries later and the logged id stops a second grant.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local PolicyService = game:GetService("PolicyService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

local Shop = {}

local ctx = nil
local RECEIPT_LOG = 100 -- newest receipt ids kept per player

-- Roblox's rules on paid random items differ by country, and a luck boost bought with Robux
-- counts as one. Two attributes on the player say what applies to them:
--   NoPaidLuck: Lucky Boots and Luck Potions can't be sold to them
--   NoPaidTrade: players they caught with paid luck can't be traded away
-- Both start true, so nothing is sold until Roblox has answered.
function Shop.CheckPolicy(player)
	player:SetAttribute("NoPaidLuck", true)
	player:SetAttribute("NoPaidTrade", true)
	for try = 1, 5 do
		local ok, info = pcall(function()
			return PolicyService:GetPolicyInfoForPlayerAsync(player)
		end)
		if ok and info then
			player:SetAttribute("NoPaidLuck", info.ArePaidRandomItemsRestricted ~= false)
			player:SetAttribute("NoPaidTrade", info.IsPaidItemTradingAllowed ~= true)
			return
		end
		warn("[Shop] Could not read policy info", info)
		task.wait(2 ^ try)
		if not player.Parent then
			return
		end
	end
end

local function passIds()
	local list = {}
	for key, p in Config.Monetization.Passes do
		if p.id ~= 0 then
			table.insert(list, { key = key, id = p.id })
		end
	end
	return list
end

-- Checks every configured pass for this player (on join). Yields.
function Shop.CheckPasses(player, st)
	for _, p in passIds() do
		local ok, owns = pcall(function()
			return MarketplaceService:UserOwnsGamePassAsync(player.UserId, p.id)
		end)
		if ok and owns then
			ctx.setPass(st, p.key, true)
		elseif not ok then
			warn("[Shop] Could not check pass", p.key, owns)
		end
	end
end

local function logReceipt(st, purchaseId: string)
	local log = st.data.receipts
	table.insert(log, purchaseId)
	while #log > RECEIPT_LOG do
		table.remove(log, 1)
	end
	st.receiptSet[purchaseId] = true
end

local function grant(st, product)
	if product.kind == "cash" then
		local amount = math.max(product.min, math.floor(st.income * product.seconds))
		ctx.addMoney(st, amount)
		ctx.notify(st.player, product.name .. ": +" .. Config.FormatMoney(amount), Color3.fromRGB(120, 255, 140))
	elseif product.kind == "coins" then
		ctx.addCoins(st, product.amount, true)
		ctx.notify(st.player, product.name .. ": +" .. Config.FormatCoins(product.amount), Color3.fromRGB(255, 220, 90))
	elseif product.kind == "potion" then
		-- The Shop never offers it to them; not granting means Roblox gives the Robux back
		if st.player:GetAttribute("NoPaidLuck") then
			return false
		end
		ctx.addPotion(st, Config.PotionSeconds)
		ctx.notify(st.player, "Luck Potion! Better odds of rarer players for 15 min", Color3.fromRGB(120, 255, 160))
	elseif product.kind == "cosmetic" then
		ctx.grantCosmetic(st, product.cosmetic, true)
		ctx.notify(st.player, "Unlocked " .. product.name .. "!", Color3.fromRGB(255, 200, 255))
	else
		return false
	end
	return true
end

local function processReceipt(info)
	local player = Players:GetPlayerByUserId(info.PlayerId)
	if not player then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	-- Their data may still be loading right after joining
	local st = ctx.getState(player)
	local t0 = os.clock()
	while (not st or not st.loaded) and player.Parent and os.clock() - t0 < 15 do
		task.wait(0.25)
		st = ctx.getState(player)
	end
	if not st or not st.loaded or not st.canSave then
		-- Without working saves the purchase could be lost: let Roblox retry later
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	local purchaseId = tostring(info.PurchaseId)
	if not st.receiptSet[purchaseId] then
		local _, product = Config.ProductById(info.ProductId)
		if not product then
			warn("[Shop] Unknown developer product", info.ProductId, "- add its id to Config.Monetization")
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		if not grant(st, product) then
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		logReceipt(st, purchaseId)
		ctx.pushData(st)
	end
	-- Only confirm once the receipt log is safely saved
	if ctx.saveNow(player) then
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	return Enum.ProductPurchaseDecision.NotProcessedYet
end

function Shop.Init(hooks)
	ctx = hooks
	MarketplaceService.ProcessReceipt = processReceipt
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
		if not purchased then
			return
		end
		local key, pass = Config.PassById(passId)
		local st = ctx.getState(player)
		if key and st then
			ctx.setPass(st, key, true)
			ctx.notify(player, "Thanks! " .. pass.name .. " is active.", Color3.fromRGB(255, 220, 90))
			ctx.pushData(st)
		end
	end)
end

-- For Main: build the lookup set after loading saved data.
function Shop.IndexReceipts(st)
	st.receiptSet = {}
	for _, id in st.data.receipts do
		st.receiptSet[id] = true
	end
end

return Shop
