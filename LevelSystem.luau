
-- LevelSystem.lua
-- Manages level-up events and attribute point distribution

local XP = require(script.Parent.XP)
local Attributes = require(script.Parent.Attributes)

local LevelSystem = {}

-- Returns how many attribute points a player has spent
function LevelSystem.GetSpentPoints(playerAttributes)
	local spent = 0
	for _, v in pairs(playerAttributes) do
		spent = spent + v
	end
	return spent
end

-- Returns available (unspent) attribute points
function LevelSystem.GetAvailablePoints(level, spentAttributes)
	local totalEarned = Attributes.PointsForLevel(level)
	local spent = LevelSystem.GetSpentPoints(spentAttributes)
	return math.max(0, totalEarned - spent)
end

-- Returns skill points earned (1 skill point every 5 levels)
function LevelSystem.GetSkillPoints(level, spentSkillCount)
	local earned = math.floor(level / 5)
	return math.max(0, earned - spentSkillCount)
end

-- Full level-up check — returns leveled-up count
function LevelSystem.CheckLevelUp(playerData)
	local oldLevel = playerData.level
	local newLevel, newXP = XP.ProcessGain(playerData.level, playerData.currentXP, 0)
	-- Note: actual XP gain processed via XP.ProcessGain elsewhere
	-- This function returns the difference for notification
	return newLevel - oldLevel
end

return LevelSystem

