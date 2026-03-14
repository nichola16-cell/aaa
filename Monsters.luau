
-- Monsters.lua
-- Defines all monster templates and stat scaling logic

local Monsters = {}

-- Base monster templates
Monsters.Templates = {
	Goblin = {
		name = "Goblin",
		baseHP = 20,
		baseAttack = 5,
		baseDefense = 2,
		xpReward = 10,
		goldReward = 3,
		isFlying = false,
		lootTable = {"Vase", "Gold"},
		attackSpeed = 1.5, -- seconds between attacks
	},
	Slime = {
		name = "Slime",
		baseHP = 25,
		baseAttack = 4,
		baseDefense = 4,
		xpReward = 8,
		goldReward = 2,
		isFlying = false,
		lootTable = {"Gold"},
		attackSpeed = 2.0,
	},
	Ork = {
		name = "Ork",
		baseHP = 35,
		baseAttack = 8,
		baseDefense = 3,
		xpReward = 15,
		goldReward = 5,
		isFlying = false,
		lootTable = {"Rusted Sword", "Gold"},
		attackSpeed = 2.5,
	},
	Skeleton = {
		name = "Skeleton",
		baseHP = 20,
		baseAttack = 7,
		baseDefense = 1,
		xpReward = 12,
		goldReward = 4,
		isFlying = false,
		lootTable = {"Vase", "Gold"},
		attackSpeed = 1.8,
	},
	Zombie = {
		name = "Zombie",
		baseHP = 30,
		baseAttack = 6,
		baseDefense = 2,
		xpReward = 11,
		goldReward = 3,
		isFlying = false,
		lootTable = {"Vase"},
		attackSpeed = 2.2,
	},
	Bat = {
		name = "Bat",
		baseHP = 15,
		baseAttack = 6,
		baseDefense = 1,
		xpReward = 9,
		goldReward = 2,
		isFlying = true, -- flying flag for bow bonus
		lootTable = {"Gold"},
		attackSpeed = 1.2,
	},
	Mummy = {
		name = "Mummy",
		baseHP = 40,
		baseAttack = 7,
		baseDefense = 5,
		xpReward = 18,
		goldReward = 6,
		isFlying = false,
		lootTable = {"Vase", "Gold"},
		attackSpeed = 2.8,
	},
}

-- Boss templates: full HP restored, attack nerfed further (attack ~6-8 base)
Monsters.Bosses = {
	GoblinKing = {
		name = "Goblin King",
		baseHP = 500,
		baseAttack = 7,
		baseDefense = 6,
		xpReward = 200,
		goldReward = 100,
		isFlying = false,
		isBoss = true,
		lootTable = {"Rusted Sword", "Gold", "Vase"},
		attackSpeed = 1.8,
	},
	OrkKing = {
		name = "Ork King",
		baseHP = 550,
		baseAttack = 8,
		baseDefense = 8,
		xpReward = 250,
		goldReward = 120,
		isFlying = false,
		isBoss = true,
		lootTable = {"Rusted Sword", "Gold"},
		attackSpeed = 2.5,
	},
	GiantSlime = {
		name = "Giant Slime",
		baseHP = 520,
		baseAttack = 6,
		baseDefense = 12,
		xpReward = 220,
		goldReward = 110,
		isFlying = false,
		isBoss = true,
		lootTable = {"Gold", "Vase"},
		attackSpeed = 3.0,
	},
}

-- Scale monster stats based on floor number
-- Uses a compound growth formula to keep floors challenging
function Monsters.GetScaledStats(monsterKey, floor, isBoss)
	local template = isBoss and Monsters.Bosses[monsterKey] or Monsters.Templates[monsterKey]
	if not template then
		warn("[Monsters] Unknown monster key: " .. tostring(monsterKey))
		return nil
	end

	local scaleFactor = 1 + (floor - 1) * 0.08 -- 8% per floor
	local eliteBonus = 1.0

	-- Every 10 floors, monsters get an elite bonus
	if floor % 10 == 0 and not isBoss then
		eliteBonus = 1.4
	end

	local scaled = {
		name     = template.name,
		maxHP    = math.floor(template.baseHP * scaleFactor * eliteBonus),
		currentHP = math.floor(template.baseHP * scaleFactor * eliteBonus),
		attack   = math.max(1, math.floor(template.baseAttack * scaleFactor * eliteBonus)),
		defense  = math.max(0, math.floor(template.baseDefense * scaleFactor * eliteBonus)),
		xpReward = math.floor(template.xpReward * scaleFactor),
		goldReward = math.floor(template.goldReward * scaleFactor),
		isFlying = template.isFlying,
		isBoss   = template.isBoss or false,
		lootTable = template.lootTable,
		attackSpeed = template.attackSpeed,
		floor    = floor,
		key      = monsterKey,
	}

	return scaled
end

-- Returns which boss spawns at a given floor
-- Bosses appear every 25 floors
function Monsters.GetBossForFloor(floor)
	if floor % 25 ~= 0 then return nil end
	local bossPool = {"GoblinKing", "OrkKing", "GiantSlime"}
	local index = math.floor(floor / 25) % #bossPool
	if index == 0 then index = #bossPool end
	return bossPool[index]
end

-- Returns a pool of regular monsters appropriate for a given floor range
function Monsters.GetFloorMonsterPool(floor)
	if floor <= 10 then
		return {"Goblin", "Slime"}
	elseif floor <= 25 then
		return {"Goblin", "Slime", "Skeleton"}
	elseif floor <= 50 then
		return {"Ork", "Skeleton", "Zombie", "Bat"}
	elseif floor <= 100 then
		return {"Ork", "Zombie", "Mummy", "Bat"}
	else
		-- All monsters scale freely on high floors
		local all = {}
		for k, _ in pairs(Monsters.Templates) do
			table.insert(all, k)
		end
		return all
	end
end

return Monsters

