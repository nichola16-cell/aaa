
-- Dungeon.lua
-- Floor progression rules and dungeon state logic

local Monsters = require(script.Parent.Monsters)

local Dungeon = {}

-- Number of monsters per floor (scales with floor)
function Dungeon.GetMonsterCount(floor)
	-- Floors 1-10: 3 monsters
	-- Every 10 floors, add 1 more (max 15)
	local base = 3
	local extra = math.floor((floor - 1) / 10)
	return math.min(15, base + extra)
end

-- Returns true if this floor is a boss floor
function Dungeon.IsBossFloor(floor)
	return floor % 25 == 0
end

-- Build the enemy list for a given floor
-- Returns array of scaled monster stat tables
function Dungeon.BuildFloorEnemies(floor)
	local enemies = {}

	if Dungeon.IsBossFloor(floor) then
		-- Boss floor: BOSS ONLY, no helper mobs
		local bossKey = Monsters.GetBossForFloor(floor)
		if bossKey then
			local boss = Monsters.GetScaledStats(bossKey, floor, true)
			boss.instanceId = "boss_1"
			table.insert(enemies, boss)
		end
	else
		-- Regular floor
		local count = Dungeon.GetMonsterCount(floor)
		local pool = Monsters.GetFloorMonsterPool(floor)
		for i = 1, count do
			local key = pool[math.random(1, #pool)]
			local enemy = Monsters.GetScaledStats(key, floor, false)
			enemy.instanceId = "mob_" .. i
			table.insert(enemies, enemy)
		end
	end

	return enemies
end

-- XP bonus for completing a floor
-- Floor 1 = 8xp, Floor 10 = ~43xp, scales with floor
function Dungeon.FloorClearXP(floor)
	return math.floor(8 + (floor - 1) * 3.5)
end

-- Gold bonus for completing a floor (single source - do NOT add Loot currency on top)
-- Floor 1 = ~12g, Floor 10 = ~32g, Floor 50 = ~112g
function Dungeon.FloorClearGold(floor)
	return math.floor(floor * 2 + math.random(5, 15))
end

-- Advance to next floor
function Dungeon.NextFloor(currentFloor)
	return currentFloor + 1 -- infinite
end

return Dungeon
