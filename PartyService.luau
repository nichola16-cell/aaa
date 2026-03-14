-- PartyService.lua
-- Handles NPC rolling, party management, and gear assignment
-- FIXED: SyncParty now sends deserialized party so client gets members array correctly

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local NPC   = require(ReplicatedStorage.Modules.NPC)
local Party = require(ReplicatedStorage.Modules.Party)

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local RollNPCRE         = Remotes:WaitForChild("RollNPC")
local AddToPartyRE      = Remotes:WaitForChild("AddToParty")
local RemoveFromPartyRE = Remotes:WaitForChild("RemoveFromParty")
local PartySyncRE       = Remotes:WaitForChild("PartySync")
local UpdateGoldRE      = Remotes:WaitForChild("UpdateGold")

local DataService = require(ServerScriptService.Systems.DataService)

-- Helper: send DESERIALIZED party to client so members/roster arrays are proper tables
local function SyncParty(player)
	local data = DataService.GetData(player)
	if not data then return end
	-- Always send deserialized so the client gets { members = {...}, roster = {...} }
	local partyData = Party.Deserialize(data.party)
	PartySyncRE:FireClient(player, partyData)
end

-- ============================================================
-- ROLL NPC
-- ============================================================
RollNPCRE.OnServerEvent:Connect(function(player)
	local data = DataService.GetData(player)
	if not data then return end

	if (data.gold or 0) < NPC.RollCost then
		warn("[PartyService] " .. player.Name .. " cannot afford NPC roll (need " .. NPC.RollCost .. " gold)")
		return
	end

	data.gold = data.gold - NPC.RollCost

	local newNPC = NPC.Roll()
	local partyData = Party.Deserialize(data.party)
	Party.AddToRoster(partyData, newNPC)
	data.party = Party.Serialize(partyData)

	UpdateGoldRE:FireClient(player, data.gold)
	SyncParty(player)

	print("[PartyService] " .. player.Name .. " rolled a " .. newNPC.className .. " (statRoll: " .. newNPC.statRoll .. ")")
end)

-- ============================================================
-- ADD TO PARTY
-- ============================================================
AddToPartyRE.OnServerEvent:Connect(function(player, uid)
	local data = DataService.GetData(player)
	if not data then return end

	local partyData = Party.Deserialize(data.party)
	local ok, err = Party.PromoteFromRoster(partyData, uid)
	if not ok then
		warn("[PartyService] AddToParty failed: " .. tostring(err))
		return
	end

	data.party = Party.Serialize(partyData)
	SyncParty(player)
end)

-- ============================================================
-- REMOVE FROM PARTY
-- ============================================================
RemoveFromPartyRE.OnServerEvent:Connect(function(player, uid)
	local data = DataService.GetData(player)
	if not data then return end

	local partyData = Party.Deserialize(data.party)
	Party.RemoveMember(partyData, uid)
	data.party = Party.Serialize(partyData)
	SyncParty(player)
end)

-- ============================================================
-- SYNC ON JOIN
-- ============================================================
Players.PlayerAdded:Connect(function(player)
	task.wait(3)
	SyncParty(player)
end)

return {}
