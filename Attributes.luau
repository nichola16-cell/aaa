-- Attributes.lua
-- Defines attribute structure and spending logic

local Attributes = {}

-- Default attribute values for a new character
Attributes.Defaults = {
    HP      = 0, -- bonus HP points spent
    Attack  = 0, -- bonus attack points spent
    Defense = 0, -- bonus defense points spent
}

-- Stat value per attribute point invested
Attributes.PointValue = {
    HP      = 10, -- each HP point = +10 max HP
    Attack  = 1,  -- each Attack point = +1 attack damage
    Defense = 1,  -- each Defense point = +1 defense
}

-- Base stats before any attribute spending
Attributes.BaseStats = {
    HP      = 100,
    Attack  = 10,
    Defense = 5,
}

-- Calculates total stats given spent attributes
function Attributes.GetTotalStats(spentAttributes)
    local stats = {}
    for stat, baseVal in pairs(Attributes.BaseStats) do
        local spent = spentAttributes[stat] or 0
        local perPoint = Attributes.PointValue[stat] or 1
        stats[stat] = baseVal + (spent * perPoint)
    end
    return stats
end

-- Validates a spend attempt
-- Returns true/success, or false/errorMessage
function Attributes.CanSpend(stat, availablePoints)
    if not Attributes.Defaults[stat] then
        return false, "Invalid stat: " .. tostring(stat)
    end
    if availablePoints < 1 then
        return false, "Not enough attribute points."
    end
    return true, nil
end

-- Returns how many attribute points a player has earned at a given level
function Attributes.PointsForLevel(level)
    -- 2 points per level starting at level 2
    return math.max(0, (level - 1) * 2)
end

return Attributes

