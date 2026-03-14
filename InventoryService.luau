
-- InventoryService.lua
-- Handles equip, unequip, sell, and inventory sync requests

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Inventory = require(ReplicatedStorage.Modules.Inventory)
local Items     = require(ReplicatedStorage.Modules.Items)

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local EquipItemRE      = Remotes:WaitForChild("EquipItem")
local UnequipSlotRE    = Remotes:WaitForChild("UnequipSlot")
local SellItemRE       = Remotes:WaitForChild("SellItem")
local SellAllItemsRE   = Remotes:WaitForChild("SellAllItems")
local ToggleLockItemRE = Remotes:WaitForChild("ToggleLockItem")
local InventorySyncRE  = Remotes:WaitForChild("InventorySync")
local UpdateGoldRE     = Remotes:WaitForChild("UpdateGold")

local DataService = require(ServerScriptService.Systems.DataService)

-- Helper: sync inventory to client
local function SyncInventory(player)
	local data = DataService.GetData(player)
	if not data then return end
	InventorySyncRE:FireClient(player, data.inventory)
end

-- Equip item request
EquipItemRE.OnServerEvent:Connect(function(player, uid)
	local data = DataService.GetData(player)
	if not data then return end

	local inv = Inventory.Deserialize(data.inventory)
	local ok, err = Inventory.EquipItem(inv, uid)
	if not ok then
		warn("[InventoryService] " .. player.Name .. " equip failed: " .. tostring(err))
		return
	end

	data.inventory = Inventory.Serialize(inv)
	SyncInventory(player)
end)

-- Unequip slot request
UnequipSlotRE.OnServerEvent:Connect(function(player, slot)
	local data = DataService.GetData(player)
	if not data then return end

	local inv = Inventory.Deserialize(data.inventory)
	Inventory.UnequipSlot(inv, slot)
	data.inventory = Inventory.Serialize(inv)
	SyncInventory(player)
end)

-- Sell item request
SellItemRE.OnServerEvent:Connect(function(player, uid)
	local data = DataService.GetData(player)
	if not data then return end

	local inv = Inventory.Deserialize(data.inventory)
	local item = Inventory.RemoveItem(inv, uid)

	if not item then
		warn("[InventoryService] " .. player.Name .. " tried to sell nonexistent item " .. tostring(uid))
		return
	end

	-- Unequip if it was equipped
	for slot, equipped in pairs(inv.equipped) do
		if equipped and equipped.uid == uid then
			inv.equipped[slot] = nil
		end
	end

	-- Get sell price
	local sellPrice = item.sellPrice or math.floor((item.price or 0) * 0.5)
	data.gold = (data.gold or 0) + sellPrice
	data.inventory = Inventory.Serialize(inv)

	UpdateGoldRE:FireClient(player, data.gold)
	SyncInventory(player)

	print("[InventoryService] " .. player.Name .. " sold " .. item.name .. " for " .. sellPrice .. " gold")
end)

-- Toggle lock on a single item (locked items can't be sold individually or via Sell All)
ToggleLockItemRE.OnServerEvent:Connect(function(player, uid)
	local data = DataService.GetData(player)
	if not data then return end

	local inv = Inventory.Deserialize(data.inventory)
	for _, item in ipairs(inv.items) do
		if item.uid == uid then
			item.locked = not item.locked
			break
		end
	end
	data.inventory = Inventory.Serialize(inv)
	SyncInventory(player)
end)

-- Sell all unlocked, unequipped bag items at once
SellAllItemsRE.OnServerEvent:Connect(function(player)
	local data = DataService.GetData(player)
	if not data then return end

	local inv = Inventory.Deserialize(data.inventory)

	-- Build set of equipped item UIDs
	local equippedUIDs = {}
	for _, item in pairs(inv.equipped) do
		if item then equippedUIDs[item.uid] = true end
	end

	local totalGold = 0
	local kept = {}
	for _, item in ipairs(inv.items) do
		-- Skip if equipped or locked
		if equippedUIDs[item.uid] or item.locked then
			table.insert(kept, item)
		else
			local sellPrice = item.sellPrice or math.floor((item.price or 0) * 0.5)
			totalGold = totalGold + sellPrice
		end
	end

	inv.items = kept
	data.inventory = Inventory.Serialize(inv)
	data.gold = (data.gold or 0) + totalGold

	UpdateGoldRE:FireClient(player, data.gold)
	SyncInventory(player)
	print("[InventoryService] " .. player.Name .. " sold all unlocked items for " .. totalGold .. "g")
end)

-- Send inventory to client on join
Players.PlayerAdded:Connect(function(player)
	task.wait(3)
	SyncInventory(player)
end)

return {}

