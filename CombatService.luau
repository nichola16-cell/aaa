-- CombatService.lua
-- Handles ONLY the PlayerAttack remote (manual player clicks on enemies).
-- Turn-based monster AI is now fully owned by DungeonService.RunCombatRound.

local Players            = game:GetService("Players")
local ReplicatedStorage  = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Combat     = require(ReplicatedStorage.Modules.Combat)
local Inventory  = require(ReplicatedStorage.Modules.Inventory)
local Attributes = require(ReplicatedStorage.Modules.Attributes)
local XP         = require(ReplicatedStorage.Modules.XP)
local Loot       = require(ReplicatedStorage.Modules.Loot)

local Remotes        = ReplicatedStorage:WaitForChild("Remotes")
local AttackRemote   = Remotes:WaitForChild("PlayerAttack")
local CombatResultRE = Remotes:WaitForChild("CombatResult")
local MonsterDiedRE  = Remotes:WaitForChild("MonsterDied")
local LootDropRE     = Remotes:WaitForChild("LootDrop")
local GainXPRE       = Remotes:WaitForChild("GainXP")
local UpdateGoldRE   = Remotes:WaitForChild("UpdateGold")

local DataService = require(ServerScriptService.Systems.DataService)

local DungeonService
task.spawn(function()
	task.wait(1)
	DungeonService = require(ServerScriptService.Systems.DungeonService)
end)

local attackCooldowns = {}

-- ============================================================
-- PLAYER STAT HELPER
-- ============================================================
local function GetPlayerStats(data)
	local invData       = Inventory.Deserialize(data.inventory)
	local weapon        = Inventory.GetEquippedWeapon(invData)
	local attrStats     = Attributes.GetTotalStats(data.attributes)
	local equippedArmor = Inventory.GetEquippedArmor(invData)

	local totalAttack = attrStats.Attack or 0
	if weapon and weapon.attackBonus then
		totalAttack = totalAttack + weapon.attackBonus
	end

	return {
		attack        = totalAttack,
		weapon        = weapon,
		equippedArmor = equippedArmor,
		attributes    = attrStats,
	}
end

local function HandleMonsterDeath(player, monster, data, floorState)
	for i, e in ipairs(floorState.enemies) do
		if e.instanceId == monster.instanceId then
			table.remove(floorState.enemies, i)
			break
		end
	end

	local oldLevel = data.level
	local newLevel, newXP = XP.ProcessGain(data.level, data.currentXP, monster.xpReward)
	data.level     = newLevel
	data.currentXP = newXP
	GainXPRE:FireClient(player, { xpGained = monster.xpReward, levelsGained = newLevel - oldLevel, newLevel = newLevel })

	local drops = Loot.RollMonsterLoot(monster)
	for _, drop in ipairs(drops) do
		if drop.itemType == "Currency" then
			data.gold = (data.gold or 0) + (drop.amount or 0)
			UpdateGoldRE:FireClient(player, data.gold)
		else
			local inv = Inventory.Deserialize(data.inventory)
			Inventory.AddItem(inv, drop)
			data.inventory = Inventory.Serialize(inv)
		end
	end
	LootDropRE:FireClient(player, drops)
	MonsterDiedRE:FireClient(player, { instanceId = monster.instanceId })

	if #floorState.enemies == 0 then
		DungeonService.CompleteFloor(player)
	end
end

-- ============================================================
-- PLAYER ATTACK REMOTE
-- ============================================================
AttackRemote.OnServerEvent:Connect(function(player, targetId)
	local now = tick()
	if attackCooldowns[player.UserId] and now - attackCooldowns[player.UserId] < 0.5 then return end
	attackCooldowns[player.UserId] = now

	local data = DataService.GetData(player)
	if not data then return end
	if not DungeonService then return end

	local floorState = DungeonService.GetFloorState(player)
	if not floorState or floorState.isPaused then return end

	local target = nil
	for _, enemy in ipairs(floorState.enemies) do
		if enemy.instanceId == targetId and enemy.currentHP > 0 then
			target = enemy; break
		end
	end
	if not target then return end

	local stats    = GetPlayerStats(data)
	local attacker = { attack = stats.attack, weapon = stats.weapon, attributes = stats.attributes }
	local defender = { defense = target.defense or 0, isFlying = target.isFlying or false, isBoss = target.isBoss or false }

	local damage, aoeRadius = Combat.CalculateDamage(attacker, defender)
	local isCrit = Combat.IsCriticalHit(0.10)
	if isCrit then damage = Combat.ApplyCrit(damage) end

	target.currentHP = math.max(0, target.currentHP - damage)

	local aoeTargets = {}
	if aoeRadius > 0 then
		for _, enemy in ipairs(floorState.enemies) do
			if enemy.instanceId ~= targetId and enemy.currentHP > 0 then
				local aoeDmg = math.floor(Combat.CalculateDamage(attacker, { defense=enemy.defense or 0, isFlying=enemy.isFlying or false, isBoss=enemy.isBoss or false }) * 0.7)
				enemy.currentHP = math.max(0, enemy.currentHP - aoeDmg)
				table.insert(aoeTargets, { id=enemy.instanceId, damage=aoeDmg, currentHP=enemy.currentHP, maxHP=enemy.maxHP })
				if enemy.currentHP <= 0 then HandleMonsterDeath(player, enemy, data, floorState) end
			end
		end
	end

	CombatResultRE:FireClient(player, {
		targetId    = targetId,
		damage      = damage,
		isCrit      = isCrit,
		targetHP    = target.currentHP,
		targetMaxHP = target.maxHP,
		aoeTargets  = aoeTargets,
	})

	if target.currentHP <= 0 then
		HandleMonsterDeath(player, target, data, floorState)
	end
end)

-- CombatService no longer runs monster AI — DungeonService owns the turn loop.
local CombatService = {}
function CombatService.ProcessMonsterAttacks(_player, _floorState)
	-- intentionally empty — handled by DungeonService.RunCombatRound
end
return CombatService
