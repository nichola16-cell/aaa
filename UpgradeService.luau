-- UpgradeService.lua
-- Gear upgrade system: submit a gear piece to attempt a stat upgrade
-- Costs 100 gold per attempt, success % based on item rarity, max 50 upgrades
-- Place as Script in ServerScriptService > Systems

local Players             = game:GetService("Players")
local ReplicatedStorage   = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local DataService = require(ServerScriptService.Systems.DataService)
local Inventory   = require(ReplicatedStorage.Modules.Inventory)

local Remotes          = ReplicatedStorage:WaitForChild("Remotes")
local UpgradeItemRE    = Remotes:WaitForChild("UpgradeItem")
local UpgradeResultRE  = Remotes:WaitForChild("UpgradeResult")
local InventorySyncRE  = Remotes:WaitForChild("InventorySync")
local UpdateGoldRE     = Remotes:WaitForChild("UpdateGold")

local UPGRADE_COST    = 100
local MAX_UPGRADES    = 50
local STAT_MIN_GAIN   = 1
local STAT_MAX_GAIN   = 30

-- -- Rarity detection ----------------------------------------
-- Inferred from item price; mirrors the thresholds used in UpgradeUI.
local RARITY_TIERS = {
	{ name="Legendary", minPrice=1000, chance=0.20 },
	{ name="Epic",      minPrice=600,  chance=0.35 },
	{ name="Rare",      minPrice=300,  chance=0.50 },
	{ name="Uncommon",  minPrice=100,  chance=0.65 },
	{ name="Common",    minPrice=0,    chance=0.80 },
}

local function GetRarityInfo(item)
	local price = item.price or 0
	for _, tier in ipairs(RARITY_TIERS) do
		if price >= tier.minPrice then
			return tier
		end
	end
	return RARITY_TIERS[#RARITY_TIERS] -- fallback: Common
end

-- -- Find item in inventory by uid ---------------------------
local function FindItem(inv, uid)
	for _, item in ipairs(inv.items or {}) do
		if item.uid == uid then return item end
	end
	-- Also check equipped slots
	for _, item in pairs(inv.equipped or {}) do
		if item and item.uid == uid then return item end
	end
	return nil
end

-- -- Handle upgrade request ----------------------------------
UpgradeItemRE.OnServerEvent:Connect(function(player, uid)
	local data = DataService.GetData(player)
	if not data then return end

	-- Validate uid type
	if type(uid) ~= "string" then
		UpgradeResultRE:FireClient(player, { error = "Invalid item." })
		return
	end

	-- Check gold
	if (data.gold or 0) < UPGRADE_COST then
		UpgradeResultRE:FireClient(player, {
			error = "Not enough gold. Need "..UPGRADE_COST.."G."
		})
		return
	end

	-- Deserialize inventory and find item
	local inv = Inventory.Deserialize(data.inventory)
	local item = FindItem(inv, uid)

	if not item then
		UpgradeResultRE:FireClient(player, { error = "Item not found." })
		return
	end

	-- Check upgrade cap
	local currentLevel = item.upgradeLevel or 0
	if currentLevel >= MAX_UPGRADES then
		UpgradeResultRE:FireClient(player, {
			error = "Item is already at max upgrade level ("..MAX_UPGRADES..")."
		})
		return
	end

	-- Deduct gold first (cost is always paid regardless of outcome)
	data.gold = (data.gold or 0) - UPGRADE_COST
	UpdateGoldRE:FireClient(player, data.gold)

	-- Roll for success
	local rarityInfo = GetRarityInfo(item)
	local roll = math.random()
	local success = roll <= rarityInfo.chance

	if success then
		-- Pick which stat to upgrade
		local hasAtk = (item.attackBonus  or 0) > 0
		local hasDef = (item.defenseBonus or 0) > 0
		local statName

		if hasAtk and hasDef then
			-- Both stats present: pick randomly
			statName = math.random(2) == 1 and "attackBonus" or "defenseBonus"
		elseif hasAtk then
			statName = "attackBonus"
		elseif hasDef then
			statName = "defenseBonus"
		else
			-- No stats yet: grant attack
			statName = "attackBonus"
		end

		local gain = math.random(STAT_MIN_GAIN, STAT_MAX_GAIN)
		item[statName] = (item[statName] or 0) + gain
		item.upgradeLevel = currentLevel + 1

		-- Serialize updated inventory back into data
		data.inventory = Inventory.Serialize(inv)
		DataService.SavePlayer(player)

		-- Push fresh inventory to client
		InventorySyncRE:FireClient(player, data.inventory)

		local statLabel = statName == "attackBonus" and "ATK" or "DEF"
		print(string.format("[UpgradeService] %s upgraded %s: +%d %s (level %d, roll %.2f vs %.0f%%)",
			player.Name, item.name or uid, gain, statLabel,
			item.upgradeLevel, roll, rarityInfo.chance * 100))

		UpgradeResultRE:FireClient(player, {
			success     = true,
			statName    = statLabel,
			gain        = gain,
			newValue    = item[statName],
			newLevel    = item.upgradeLevel,
			rarityName  = rarityInfo.name,
			goldLeft    = data.gold,
		})
	else
		-- Failure: save gold deduction only
		data.inventory = Inventory.Serialize(inv)
		DataService.SavePlayer(player)

		print(string.format("[UpgradeService] %s upgrade FAILED on %s (level %d, roll %.2f vs %.0f%%)",
			player.Name, item.name or uid, currentLevel, roll, rarityInfo.chance * 100))

		UpgradeResultRE:FireClient(player, {
			success    = false,
			newLevel   = currentLevel,
			rarityName = rarityInfo.name,
			goldLeft   = data.gold,
		})
	end
end)
