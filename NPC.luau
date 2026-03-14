
-- NPC.lua
-- NPC class definitions, stat rolling, and AI behavior data

local Items = require(script.Parent.Items)

local NPC = {}

-- NPC classes and their base stat distributions
NPC.Classes = {
	Swordsman = {
		className     = "Swordsman",
		baseHP        = 80,
		baseAttack    = 15,
		baseDefense   = 8,
		preferredSlot = "MainHand",
		preferredType = "Sword",
		attackSpeed   = 1.8,
		description   = "High damage dealer. Uses swords.",
	},
	Archer = {
		className     = "Archer",
		baseHP        = 60,
		baseAttack    = 13,
		baseDefense   = 5,
		preferredSlot = "MainHand",
		preferredType = "Bow",
		attackSpeed   = 1.3,
		description   = "Effective vs flying enemies. Fragile.",
	},
	Mage = {
		className     = "Mage",
		baseHP        = 55,
		baseAttack    = 18,
		baseDefense   = 4,
		preferredSlot = "MainHand",
		preferredType = "Staff",
		attackSpeed   = 2.0,
		description   = "AOE damage dealer. Very fragile.",
	},
	Tank = {
		className     = "Tank",
		baseHP        = 150,
		baseAttack    = 8,
		baseDefense   = 20,
		preferredSlot = "Chestplate",
		preferredType = nil,
		attackSpeed   = 3.0,
		description   = "Absorbs damage. Low offense.",
	},
}

NPC.RollCost = 50 -- gold per roll

-- NPC stat ranges per rarity tier (statRoll 1-1000 picks the tier)
-- Legendary NPCs can have up to 10000 per stat
-- Common/Uncommon/Rare are nerfed to be fair early-game
NPC.StatRanges = {
	-- statRoll range  =>  { statMin, statMax }
	Common    = { statRoll={1,549},   statMin=1,   statMax=80   },  -- nerfed: max 80
	Uncommon  = { statRoll={550,749}, statMin=50,  statMax=250  },  -- nerfed: max 250
	Rare      = { statRoll={750,899}, statMin=200, statMax=600  },  -- nerfed: max 600
	Epic      = { statRoll={900,979}, statMin=500, statMax=1000 },
	Legendary = { statRoll={980,999}, statMin=1000,statMax=10000},  -- up to 10k per stat
}

function NPC.Roll()
	local classNames = {"Swordsman", "Archer", "Mage", "Tank"}
	local chosenClass = classNames[math.random(1, #classNames)]
	local classData = NPC.Classes[chosenClass]

	-- Roll rarity first (1-1000)
	local statRoll = math.random(1, 1000)

	-- Pick the matching tier
	local tierData = NPC.StatRanges.Common
	for _, t in pairs(NPC.StatRanges) do
		if statRoll >= t.statRoll[1] and statRoll <= t.statRoll[2] then
			tierData = t
			break
		end
	end

	local function rStat()
		return math.random(tierData.statMin, tierData.statMax)
	end

	local npcData = {
		uid           = tostring(os.time()) .. tostring(math.random(10000, 99999)),
		className     = chosenClass,
		name          = chosenClass,
		maxHP         = rStat(),
		attack        = rStat(),
		defense       = rStat(),
		attackSpeed   = classData.attackSpeed,
		preferredType = classData.preferredType,
		inventory     = {},
		equipped      = { MainHand = nil, Chestplate = nil },
		statRoll      = statRoll,
	}

	npcData.currentHP = npcData.maxHP
	return npcData
end


-- Equip gear on an NPC if it improves their stats
function NPC.AutoEquip(npcData, item)
	if not item then return end
	local slot = item.slot
	if not npcData.equipped[slot] then return end

	local current = npcData.equipped[slot]
	-- Auto-equip if better or slot empty
	if not current or (item.attackBonus or 0) > (current.attackBonus or 0)
		or (item.defenseBonus or 0) > (current.defenseBonus or 0) then
		npcData.equipped[slot] = item
	end
end

-- Returns NPC effective attack (base + weapon)
function NPC.GetAttack(npcData)
	local base = npcData.attack or 1
	local weapon = npcData.equipped and npcData.equipped.MainHand
	local bonus = weapon and (weapon.attackBonus or 0) or 0
	return base + bonus
end

-- Returns NPC effective defense (base + armor)
function NPC.GetDefense(npcData)
	local base = npcData.defense or 0
	local armor = npcData.equipped and npcData.equipped.Chestplate
	local bonus = armor and (armor.defenseBonus or 0) or 0
	return base + bonus
end

return NPC
