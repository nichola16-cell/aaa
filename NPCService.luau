-- NPCService.lua
-- Turn-based auto combat: party attacks first, then monsters attack back each tick
-- NPCs attack in order strongest?weakest. Dead NPCs are skipped.
-- When all party members die, dungeon ends.

local Players            = game:GetService("Players")
local ReplicatedStorage  = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local NPC         = require(ReplicatedStorage.Modules.NPC)
local Party       = require(ReplicatedStorage.Modules.Party)
local Combat      = require(ReplicatedStorage.Modules.Combat)
local DataService = require(ServerScriptService.Systems.DataService)

local Remotes        = ReplicatedStorage:WaitForChild("Remotes")
local CombatResultRE = Remotes:WaitForChild("CombatResult")
local MonsterDiedRE  = Remotes:WaitForChild("MonsterDied")
local PartySync      = Remotes:WaitForChild("PartySync")
local UpdateGoldRE   = Remotes:WaitForChild("UpdateGold")

local NPCService = {}

-- ============================================================
-- TURN-BASED COMBAT TICK
-- Called every second by DungeonService.
-- Phase 1: each living NPC attacks the weakest enemy.
-- Phase 2: each living enemy attacks the front NPC (strongest).
-- ============================================================
function NPCService.ProcessNPCAttacks(player, floorState)
	local data = DataService.GetData(player)
	if not data or floorState.isPaused then return end

	local partyData = Party.Deserialize(data.party)

	-- Collect alive members sorted strongest (highest effective attack) first
	local aliveMembers = {}
	for _, m in ipairs(partyData.members) do
		if (m.currentHP or 0) > 0 then
			table.insert(aliveMembers, m)
		end
	end
	table.sort(aliveMembers, function(a, b)
		return NPC.GetAttack(a) > NPC.GetAttack(b)
	end)

	-- If all NPCs are dead, end the dungeon
	if #aliveMembers == 0 then
		local DungeonService = require(ServerScriptService.Systems.DungeonService)
		DungeonService.HandlePlayerDeath(player)
		return
	end

	-- ---- PHASE 1: Party attacks enemies ----
	for _, npcData in ipairs(aliveMembers) do
		if #floorState.enemies == 0 then break end

		-- Find weakest living enemy
		local target = nil
		local lowestHP = math.huge
		for _, enemy in ipairs(floorState.enemies) do
			if enemy.currentHP > 0 and enemy.currentHP < lowestHP then
				lowestHP = enemy.currentHP
				target = enemy
			end
		end
		if not target then break end

		local attacker = {
			attack     = NPC.GetAttack(npcData),
			weapon     = npcData.equipped and npcData.equipped.MainHand,
			attributes = { Attack = 0 },
		}
		local defender = {
			defense  = target.defense,
			isFlying = target.isFlying,
			isBoss   = target.isBoss,
		}

		local damage = Combat.CalculateDamage(attacker, defender)
		target.currentHP = math.max(0, target.currentHP - damage)

		CombatResultRE:FireClient(player, {
			npcAttack   = true,
			npcName     = npcData.name,
			npcUid      = npcData.uid,
			npcHP       = npcData.currentHP,
			npcMaxHP    = npcData.maxHP,
			targetId    = target.instanceId,
			damage      = damage,
			targetHP    = target.currentHP,
			targetMaxHP = target.maxHP,
		})

		if target.currentHP <= 0 then
			-- Remove dead enemy
			for i, e in ipairs(floorState.enemies) do
				if e.instanceId == target.instanceId then
					table.remove(floorState.enemies, i)
					break
				end
			end
			MonsterDiedRE:FireClient(player, { instanceId = target.instanceId })

			if #floorState.enemies == 0 then
				local DungeonService = require(ServerScriptService.Systems.DungeonService)
				DungeonService.CompleteFloor(player)
				return
			end
		end
	end

	-- ---- PHASE 2: Enemies attack front NPC ----
	-- Re-check alive members (some may have died in a previous tick)
	local frontNPC = aliveMembers[1]  -- strongest alive NPC takes all hits
	if not frontNPC then return end

	for _, enemy in ipairs(floorState.enemies) do
		if enemy.currentHP > 0 then
			-- Simple flat damage reduced by NPC defense
			local rawDmg  = enemy.attack or 1
			local defense = NPC.GetDefense(frontNPC)
			local dmg     = math.max(1, math.floor(rawDmg * (100 / (100 + defense))))

			frontNPC.currentHP = math.max(0, (frontNPC.currentHP or 0) - dmg)

			CombatResultRE:FireClient(player, {
				monsterAttack = true,
				monsterId     = enemy.instanceId,
				monsterName   = enemy.name,
				damage        = dmg,
				npcUid        = frontNPC.uid,
				npcHP         = frontNPC.currentHP,
				npcMaxHP      = frontNPC.maxHP,
			})

			if frontNPC.currentHP <= 0 then
				-- NPC died   write updated HP back to partyData
				for _, m in ipairs(partyData.members) do
					if m.uid == frontNPC.uid then
						m.currentHP = 0
						break
					end
				end
				-- Persist the death
				data.party = Party.Serialize(partyData)
				PartySync:FireClient(player, partyData)

				-- Check if everyone is now dead
				local anyAlive = false
				for _, m in ipairs(partyData.members) do
					if (m.currentHP or 0) > 0 then anyAlive = true break end
				end
				if not anyAlive then
					local DungeonService = require(ServerScriptService.Systems.DungeonService)
					DungeonService.HandlePlayerDeath(player)
					return
				end

				-- Promote next alive NPC to front
				frontNPC = nil
				for _, m in ipairs(partyData.members) do
					if (m.currentHP or 0) > 0 then
						if frontNPC == nil or NPC.GetAttack(m) > NPC.GetAttack(frontNPC) then
							frontNPC = m
						end
					end
				end
				if not frontNPC then return end
			end
		end
	end

	-- Write updated NPC HP back to persistent data
	data.party = Party.Serialize(partyData)
end

-- ============================================================
-- SELL NPC    removes from roster entirely, grants 20 gold
-- ============================================================
local SellNPCRE       = Remotes:WaitForChild("SellNPC")
local SellAllNPCsRE   = Remotes:WaitForChild("SellAllNPCs")
local ToggleLockNPCRE = Remotes:WaitForChild("ToggleLockNPC")
SellNPCRE.OnServerEvent:Connect(function(player, npcUid)
	local data = DataService.GetData(player)
	if not data then return end

	local partyData = Party.Deserialize(data.party)
	local removed = false

	-- Remove from active members
	for i, m in ipairs(partyData.members) do
		if m.uid == npcUid then
			table.remove(partyData.members, i)
			removed = true
			break
		end
	end

	-- Remove from roster (bench)
	if not removed then
		for i, npc in ipairs(partyData.roster) do
			if npc.uid == npcUid then
				table.remove(partyData.roster, i)
				removed = true
				break
			end
		end
	end

	if removed then
		data.party = Party.Serialize(partyData)
		data.gold  = (data.gold or 0) + 20

		-- Fire updated party so client removes the card immediately
		PartySync:FireClient(player, partyData)
		UpdateGoldRE:FireClient(player, data.gold)

		print("[NPCService] " .. player.Name .. " sold NPC " .. tostring(npcUid) .. " for 20g. Gold: " .. data.gold)
	end
end)

-- ============================================================
-- TOGGLE NPC LOCK  (locked NPCs can't be sold individually or via Sell All)
-- ============================================================
ToggleLockNPCRE.OnServerEvent:Connect(function(player, npcUid)
	local data = DataService.GetData(player)
	if not data then return end

	local partyData = Party.Deserialize(data.party)

	-- Search both active party and roster
	local function ToggleInList(list)
		for _, npc in ipairs(list) do
			if npc.uid == npcUid then
				npc.locked = not npc.locked
				return true
			end
		end
		return false
	end

	ToggleInList(partyData.members)
	ToggleInList(partyData.roster)

	data.party = Party.Serialize(partyData)

	local updatedParty = Party.Deserialize(data.party)
	PartySync:FireClient(player, updatedParty)
end)

-- ============================================================
-- SELL ALL NPCs (roster only, skip locked and active party members)
-- ============================================================
SellAllNPCsRE.OnServerEvent:Connect(function(player)
	local data = DataService.GetData(player)
	if not data then return end

	local partyData = Party.Deserialize(data.party)

	-- Build set of active party UIDs (these are never sold)
	local activeUIDs = {}
	for _, m in ipairs(partyData.members) do
		activeUIDs[m.uid] = true
	end

	local goldGained = 0
	local kept = {}
	for _, npc in ipairs(partyData.roster) do
		-- Keep if in active party or locked
		if activeUIDs[npc.uid] or npc.locked then
			table.insert(kept, npc)
		else
			goldGained = goldGained + 20
		end
	end

	partyData.roster = kept
	data.party  = Party.Serialize(partyData)
	data.gold   = (data.gold or 0) + goldGained

	local updatedParty = Party.Deserialize(data.party)
	PartySync:FireClient(player, updatedParty)
	UpdateGoldRE:FireClient(player, data.gold)

	print("[NPCService] " .. player.Name .. " sold all unlocked roster NPCs for " .. goldGained .. "g")
end)

return NPCService
