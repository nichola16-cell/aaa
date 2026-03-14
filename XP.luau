
-- XP.lua
-- XP thresholds and gain calculations

local XP = {}

-- XP required per level: level 1->2 = 10 XP, ~x1.4 per level, max level 100
function XP.RequiredForLevel(level)
	if level >= 100 then return math.huge end
	return math.floor(10 * (1.4 ^ (level - 1)))
end

-- Returns total XP needed from level 1 to reach target level
function XP.TotalXPForLevel(targetLevel)
	local total = 0
	for i = 1, targetLevel - 1 do
		total = total + XP.RequiredForLevel(i)
	end
	return total
end

-- XP bonus multiplier for floor completion
function XP.FloorCompletionBonus(floor)
	return math.floor(floor * 5) -- 5 XP per floor number
end

-- Calculates new level and leftover XP after gaining xpGain
-- Returns: newLevel, newCurrentXP
function XP.ProcessGain(currentLevel, currentXP, xpGain)
	local newLevel = currentLevel
	local newXP = currentXP + xpGain
	local maxLevel = 100

	while newLevel < maxLevel do
		local needed = XP.RequiredForLevel(newLevel)
		if newXP >= needed then
			newXP = newXP - needed
			newLevel = newLevel + 1
		else
			break
		end
	end

	if newLevel >= maxLevel then
		newXP = 0 -- no overflow at max level
		newLevel = maxLevel
	end

	return newLevel, newXP
end

return XP

