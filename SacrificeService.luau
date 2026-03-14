-- SacrificeService.lua
-- Gold Sacrifice: every 1000 gold sacrificed = +1 permanent Max HP, +1 Attack, +1 Defense
-- Place as Script in ServerScriptService > Systems

local Players             = game:GetService("Players")
local ReplicatedStorage   = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local DataService = require(ServerScriptService.Systems.DataService)

local Remotes         = ReplicatedStorage:WaitForChild("Remotes")
local SacrificeGoldRE = Remotes:WaitForChild("SacrificeGold")
local SacrificeSyncRE = Remotes:WaitForChild("SacrificeSync")
local UpdateGoldRE    = Remotes:WaitForChild("UpdateGold")
local AttributeSyncRE = Remotes:WaitForChild("AttributeSync")

local GOLD_PER_HP = 1000  -- 1000 gold = +1 permanent HP, +1 ATK, +1 DEF

-- Send current sacrifice stats to a player
local function SyncSacrifice(player)
	local data = DataService.GetData(player)
	if not data then return end
	SacrificeSyncRE:FireClient(player, {
		sacrificedHP   = data.sacrificedHP or 0,
		totalGoldSpent = (data.sacrificedHP or 0) * GOLD_PER_HP,
		goldPerHP      = GOLD_PER_HP,
		currentGold    = data.gold or 0,
	})
end

-- Handle sacrifice request
SacrificeGoldRE.OnServerEvent:Connect(function(player, amount)
	local data = DataService.GetData(player)
	if not data then return end

	-- Validate amount
	amount = math.floor(tonumber(amount) or 0)
	if amount <= 0 then
		warn("[SacrificeService] "..player.Name.." sent invalid amount: "..tostring(amount))
		return
	end

	-- Cap at what player can afford
	amount = math.min(amount, data.gold or 0)

	-- Must be at least 1000g
	if amount < GOLD_PER_HP then
		SacrificeSyncRE:FireClient(player, {
			error        = "Need at least "..GOLD_PER_HP.."g to sacrifice.",
			sacrificedHP = data.sacrificedHP or 0,
			goldPerHP    = GOLD_PER_HP,
			currentGold  = data.gold or 0,
		})
		return
	end

	-- Round down to nearest 1000
	local rounded  = math.floor(amount / GOLD_PER_HP) * GOLD_PER_HP
	local hpGained = math.floor(rounded / GOLD_PER_HP)  -- same as ATK/DEF gained

	-- Apply gold cost
	data.gold = (data.gold or 0) - rounded

	-- Apply permanent HP bonus
	data.sacrificedHP = (data.sacrificedHP or 0) + hpGained

	-- FIX: Apply +1 Attack and +1 Defense per sacrifice point
	if not data.attributes then data.attributes = {} end
	data.attributes.Attack  = (data.attributes.Attack  or 0) + hpGained
	data.attributes.Defense = (data.attributes.Defense or 0) + hpGained

	DataService.SavePlayer(player)

	-- Sync gold to all displays
	UpdateGoldRE:FireClient(player, data.gold)

	-- Sync sacrifice panel
	SacrificeSyncRE:FireClient(player, {
		sacrificedHP = data.sacrificedHP,
		hpGained     = hpGained,
		goldSpent    = rounded,
		goldPerHP    = GOLD_PER_HP,
		currentGold  = data.gold,
	})

	-- Sync attribute panel so it updates immediately if open
	AttributeSyncRE:FireClient(player, {
		attributes      = data.attributes,
		availablePoints = data.availablePoints or 0,
	})

	print(string.format(
		"[SacrificeService] %s sacrificed %dg ? +%d HP / +%d ATK / +%d DEF (total sacrificed HP: %d)",
		player.Name, rounded, hpGained, hpGained, hpGained, data.sacrificedHP
		))
end)

-- Sync on join
Players.PlayerAdded:Connect(function(player)
	task.wait(3.5)
	SyncSacrifice(player)
end)

for _, player in ipairs(Players:GetPlayers()) do
	task.spawn(function() task.wait(1) SyncSacrifice(player) end)
end
