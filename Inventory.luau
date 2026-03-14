
-- Inventory.lua
-- Inventory state management — pure logic (no RemoteEvents)

local Inventory = {}

-- Max inventory slots
Inventory.MaxSlots = 40

-- Creates a blank inventory for a new player
function Inventory.New()
	return {
		items    = {},   -- array of item tables
		equipped = {     -- map of slot -> item or nil
			Helmet       = nil,
			Chestplate   = nil,
			Plateleggings = nil,
			Ring         = nil,
			Boots        = nil,
			MainHand     = nil,
		}
	}
end

-- Adds an item to inventory; returns true/success or false/error
function Inventory.AddItem(inv, item)
	if #inv.items >= Inventory.MaxSlots then
		return false, "Inventory full."
	end
	-- Assign a unique ID to each item instance
	item.uid = item.uid or (tostring(os.time()) .. tostring(math.random(1000,9999)))
	table.insert(inv.items, item)
	return true, nil
end

-- Removes item by uid; returns removed item or nil
function Inventory.RemoveItem(inv, uid)
	for i, item in ipairs(inv.items) do
		if item.uid == uid then
			table.remove(inv.items, i)
			return item
		end
	end
	return nil
end

-- Equip an item into the appropriate slot
-- Returns true/nil on success or false/error on failure
function Inventory.EquipItem(inv, uid)
	local item = nil
	for _, i in ipairs(inv.items) do
		if i.uid == uid then item = i; break end
	end
	if not item then return false, "Item not found in inventory." end

	local slot = item.slot
	if not slot then return false, "Item has no equipment slot." end
	if not inv.equipped[slot] then
		-- Slot might not exist for this item type
	end

	-- Unequip current item in slot if any
	if inv.equipped[slot] then
		Inventory.UnequipSlot(inv, slot)
	end

	inv.equipped[slot] = item
	return true, nil
end

-- Unequip whatever is in a slot; moves back to bag
function Inventory.UnequipSlot(inv, slot)
	local current = inv.equipped[slot]
	if current then
		inv.equipped[slot] = nil
		-- Item stays in inv.items — it was never removed when equipping
	end
end

-- Get all equipped armor pieces (non-weapon)
function Inventory.GetEquippedArmor(inv)
	local armor = {}
	for slot, item in pairs(inv.equipped) do
		if item and item.itemType == "Armor" then
			table.insert(armor, item)
		end
	end
	return armor
end

-- Get equipped weapon or nil
function Inventory.GetEquippedWeapon(inv)
	return inv.equipped.MainHand
end

-- Serializes inventory for DataStore saving
function Inventory.Serialize(inv)
	return {
		items    = inv.items,
		equipped = inv.equipped,
	}
end

-- Deserializes saved inventory data
function Inventory.Deserialize(data)
	if not data then return Inventory.New() end
	return {
		items    = data.items or {},
		equipped = data.equipped or Inventory.New().equipped,
	}
end

return Inventory

