
-- ShopService.lua
-- Manages shop stock, refreshes, and purchase validation

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shop      = require(ReplicatedStorage.Modules.Shop)
local Inventory = require(ReplicatedStorage.Modules.Inventory)

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local OpenShopRF      = Remotes:WaitForChild("OpenShop")
local BuyItemRE       = Remotes:WaitForChild("BuyItem")
local ShopRefreshedRE = Remotes:WaitForChild("ShopRefreshed")
local ShopTimerRE     = Remotes:WaitForChild("ShopTimer")
local UpdateGoldRE    = Remotes:WaitForChild("UpdateGold")
local InventorySyncRE = Remotes:WaitForChild("InventorySync")

local DataService = require(ServerScriptService.Systems.DataService)

-- Shared shop stock (same for all players, refreshes on timer)
local currentStock = {}
local lastRefresh  = 0

-- Generate fresh stock using average player floor
local function RefreshShop()
	-- Calculate average floor across all players
	local totalFloor = 0
	local count = 0
	for _, player in ipairs(Players:GetPlayers()) do
		local data = DataService.GetData(player)
		if data then
			totalFloor = totalFloor + (data.floor or 1)
			count = count + 1
		end
	end
	local avgFloor = count > 0 and math.floor(totalFloor / count) or 1
	currentStock = Shop.GenerateStock(avgFloor)
	lastRefresh  = tick()

	-- Notify all players of new stock
	for _, player in ipairs(Players:GetPlayers()) do
		ShopRefreshedRE:FireClient(player, currentStock)
	end

	print("[ShopService] Shop refreshed with " .. #currentStock .. " items (avg floor " .. avgFloor .. ")")
end

-- Initial stock generation
RefreshShop()

-- Shop refresh loop (every 5 minutes) + timer broadcast every second
task.spawn(function()
	while true do
		local timeLeft = Shop.RefreshInterval
		while timeLeft > 0 do
			task.wait(1)
			timeLeft = timeLeft - 1
			-- Broadcast timer to all players
			for _, p in ipairs(Players:GetPlayers()) do
				ShopTimerRE:FireClient(p, timeLeft)
			end
		end
		RefreshShop()
	end
end)

-- Return current stock to client when shop is opened
OpenShopRF.OnServerInvoke = function(player)
	return currentStock
end

-- Handle purchase
BuyItemRE.OnServerEvent:Connect(function(player, shopIndex)
	local data = DataService.GetData(player)
	if not data then
		warn("[ShopService] No data for " .. player.Name)
		return
	end

	print("[ShopService] " .. player.Name .. " attempting to buy shopIndex=" .. tostring(shopIndex) .. " gold=" .. tostring(data.gold))

	-- Find item by shopIndex (convert to number to be safe)
	local targetIndex = tonumber(shopIndex)
	local item = nil
	for _, stockItem in ipairs(currentStock) do
		if tonumber(stockItem.shopIndex) == targetIndex then
			item = stockItem
			break
		end
	end

	-- Fallback: try direct array index if shopIndex lookup failed
	if not item and targetIndex and targetIndex >= 1 and targetIndex <= #currentStock then
		item = currentStock[targetIndex]
	end

	if not item then
		warn("[ShopService] " .. player.Name .. " invalid shopIndex=" .. tostring(shopIndex) .. " stockSize=" .. #currentStock)
		return
	end

	local canBuy, err = Shop.CanPurchase(item, data.gold)
	if not canBuy then
		warn("[ShopService] " .. player.Name .. " cannot buy '" .. item.name .. "': " .. tostring(err))
		return
	end

	-- Deduct gold
	data.gold = data.gold - item.price

	-- Clone item so the shop stock entry isn't modified
	local purchasedItem = {}
	for k, v in pairs(item) do purchasedItem[k] = v end
	purchasedItem.uid = tostring(os.time()) .. tostring(math.random(100000, 999999))
	purchasedItem.shopIndex = nil -- strip shop metadata

	-- Add to inventory
	local inv = Inventory.Deserialize(data.inventory)
	local ok, addErr = Inventory.AddItem(inv, purchasedItem)
	if not ok then
		data.gold = data.gold + item.price -- refund
		warn("[ShopService] " .. player.Name .. " inventory full: " .. tostring(addErr))
		return
	end
	data.inventory = Inventory.Serialize(inv)

	-- Sync everything to client
	UpdateGoldRE:FireClient(player, data.gold)
	InventorySyncRE:FireClient(player, data.inventory)
	ShopRefreshedRE:FireClient(player, currentStock)

	print("[ShopService] " .. player.Name .. " successfully bought " .. item.name .. " for " .. item.price .. "g  remaining gold=" .. data.gold)
end)

return {}
