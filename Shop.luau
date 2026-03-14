
-- Shop.lua
-- Shop stock generation and purchase logic

local Items = require(script.Parent.Items)

local Shop = {}

-- Number of items shown in shop (doubled to 16)
Shop.StockSize = 16
-- Refresh interval in seconds (5 minutes)
Shop.RefreshInterval = 300

-- Tier definitions: weight = how many items of this tier appear per refresh
-- Legendary items have statValue > 1000 (uncapped, up to 5000)
local TIERS = {
	{ name="Common",    weight=5, statMin=1,    statMax=100  },
	{ name="Uncommon",  weight=4, statMin=101,  statMax=300  },
	{ name="Rare",      weight=3, statMin=301,  statMax=600  },
	{ name="Epic",      weight=3, statMin=601,  statMax=1000 },
	{ name="Legendary", weight=1, statMin=1001, statMax=5000 },
}

function Shop.GenerateStock(playerFloor)
	local stock = {}
	local gearTypes = {"Sword","Bow","Staff","Helmet","Chestplate","Plateleggings","Ring","Boots"}

	-- Build weighted pool
	local pool = {}
	for _, tier in ipairs(TIERS) do
		for _ = 1, tier.weight do table.insert(pool, tier) end
	end

	for i = 1, Shop.StockSize do
		-- Pick tier from weighted pool
		local tier = pool[math.random(1, #pool)]
		local statVal = math.random(tier.statMin, tier.statMax)
		local gearType = gearTypes[((i - 1) % #gearTypes) + 1]
		local gear = Items.GenerateGear(statVal, gearType)
		gear.tier = tier.name
		gear.shopIndex = i
		table.insert(stock, gear)
	end

	return stock
end

-- Validate a purchase attempt
-- Returns: canBuy (bool), errorMessage (string or nil)
function Shop.CanPurchase(item, playerGold)
	if not item then return false, "Invalid item." end
	if playerGold < item.price then
		return false, "Not enough gold. Need " .. item.price .. " gold."
	end
	return true, nil
end

-- Returns the next refresh timestamp given current time
function Shop.NextRefreshTime()
	local now = os.time()
	-- Align to 10-minute boundaries
	local boundary = math.ceil(now / Shop.RefreshInterval) * Shop.RefreshInterval
	return boundary
end

return Shop
