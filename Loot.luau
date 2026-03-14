
-- Loot.lua
-- Loot table rolling and reward generation

local Items = require(script.Parent.Items)

local Loot = {}

-- Loot drop rates per rarity tier (percent chance)
Loot.DropChances = {
	Gear     = 0.30, -- 30% chance to drop gear
	LootItem = 0.50, -- 50% chance to drop loot item
	Gold     = 0.70, -- 70% chance to drop gold (independent roll)
}

-- Roll for loot drops from a killed monster
-- monster: scaled monster stats table
-- Returns: array of item tables (may be empty)
function Loot.RollMonsterLoot(monster)
	local drops = {}

	-- Gold drop (always from gold-reward monsters)
	if monster.goldReward and monster.goldReward > 0 then
		--  20% variance on gold
		local variance = 1 + (math.random() * 0.4 - 0.2)
		local goldAmount = math.max(1, math.floor(monster.goldReward * variance))
		table.insert(drops, {
			name     = "Gold",
			itemType = "Currency",
			amount   = goldAmount,
		})
	end

	-- Item drop (from lootTable)
	if math.random() < Loot.DropChances.LootItem and monster.lootTable and #monster.lootTable > 0 then
		local itemName = monster.lootTable[math.random(1, #monster.lootTable)]
		if itemName ~= "Gold" then -- Gold already handled above
			local lootDef = Items.LootItems[itemName]
			if lootDef then
				local drop = {}
				for k, v in pairs(lootDef) do drop[k] = v end
				drop.uid = tostring(os.time()) .. tostring(math.random(1000, 9999))
				table.insert(drops, drop)
			end
		end
	end

	-- Gear drop (random stat based on floor)
	if math.random() < Loot.DropChances.Gear then
		local statMin = math.max(1, monster.floor - 10)
		local statMax = math.min(100, monster.floor + 10)
		local statVal = math.random(statMin, statMax)
		local gear = Items.GenerateGear(statVal)
		gear.uid = tostring(os.time()) .. tostring(math.random(1000, 9999))
		table.insert(drops, gear)
	end

	return drops
end

-- Floor clear bonus loot (gear only - gold is handled separately by Dungeon.FloorClearGold)
function Loot.RollFloorClearLoot(floor)
	local drops = {}
	-- 25% chance at bonus gear drop
	if math.random() < 0.25 then
		local statVal = math.max(1, math.min(100, floor + math.random(-5, 5)))
		local gear = Items.GenerateGear(statVal)
		gear.uid = tostring(os.time()) .. tostring(math.random(1000, 9999))
		table.insert(drops, gear)
	end
	return drops
end

return Loot
