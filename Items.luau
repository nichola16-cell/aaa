
-- Items.lua
-- Item definitions, gear stats, and equipment slot data

local Items = {}

-- Equipment slot names (matches inventory UI)
Items.Slots = {
	"Helmet",
	"Chestplate",
	"Plateleggings",
	"Ring",
	"Boots",
	"MainHand",
}

-- Weapon types with their special mechanics
Items.WeaponTypes = {
	Sword = {
		attackMultiplier = 1.4,    -- high damage
		attackSpeedMod   = 0.7,    -- slow (lower = slower: multiplied against base speed)
		aoeRadius        = 0,
		flyingBonus      = 0,
		playerDamageMod  = 1.0,    -- normal player damage intake
		description      = "High damage, slow attack. Reliable all-rounder.",
	},
	Bow = {
		attackMultiplier = 1.0,
		attackSpeedMod   = 1.1,
		aoeRadius        = 0,
		flyingBonus      = 0.5,    -- +50% damage to flying enemies
		playerDamageMod  = 1.2,    -- player takes 20% more damage (glass cannon)
		description      = "Bonus damage vs flying enemies. Player is more fragile.",
	},
	Staff = {
		attackMultiplier = 0.9,
		attackSpeedMod   = 1.0,
		aoeRadius        = 10,     -- hits all enemies within 10 studs
		flyingBonus      = 0,
		playerDamageMod  = 1.3,    -- player takes 30% more damage
		description      = "AOE attacks hitting all nearby enemies. Fragile user.",
	},
}

-- Loot item definitions
Items.LootItems = {
	Vase = {
		name       = "Vase",
		itemType   = "Loot",
		sellPrice  = 5,
		description = "An old decorative vase. Worth a little gold.",
	},
	["Rusted Sword"] = {
		name       = "Rusted Sword",
		itemType   = "Loot",
		sellPrice  = 15,
		description = "A dull, rusted blade. Still fetches a few coins.",
	},
	Gold = {
		name       = "Gold",
		itemType   = "Currency",
		description = "Shiny gold coins.",
	},
}

-- Generate a random gear piece for the shop
-- statValue: 1 100, used to derive attack/defense bonus and price
function Items.GenerateGear(statValue, weaponTypeOverride)
	-- Legendary items can exceed 1000 (up to 5000)
	statValue = math.clamp(statValue, 1, 5000)

	-- Randomly pick gear type if not overridden
	local gearTypes = {"Sword", "Bow", "Staff", "Helmet", "Chestplate", "Plateleggings", "Ring", "Boots"}
	local gearType = weaponTypeOverride or gearTypes[math.random(1, #gearTypes)]

	local isWeapon = (gearType == "Sword" or gearType == "Bow" or gearType == "Staff")
	local isLegendary = statValue > 1000

	-- Legendary gear gets a special name prefix
	local namePrefix = isLegendary and "[LEGENDARY] " or ""

	local gear = {
		name      = namePrefix .. gearType .. " +" .. statValue,
		gearType  = gearType,
		itemType  = isWeapon and "Weapon" or "Armor",
		statValue = statValue,
		slot      = isWeapon and "MainHand" or gearType,
		isWeapon  = isWeapon,
		weaponType = isWeapon and gearType or nil,
		isLegendary = isLegendary,
		attackBonus  = isWeapon and statValue or 0,
		defenseBonus = (not isWeapon) and math.floor(statValue * 0.6) or 0,
		hpBonus      = (not isWeapon) and math.floor(statValue * 0.4) or 0,
		-- Legendary items cost significantly more
		price = isLegendary
			and (isWeapon and (statValue * 15) or (statValue * 8))
			or  (isWeapon and (statValue * 10) or (statValue * 5)),
	}

	return gear
end

-- Get the base attack speed for a weapon type in seconds
function Items.GetAttackInterval(weaponType, baseInterval)
	baseInterval = baseInterval or 1.5
	local wData = Items.WeaponTypes[weaponType]
	if not wData then return baseInterval end
	return baseInterval / wData.attackSpeedMod
end

return Items

