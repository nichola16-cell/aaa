
-- Party.lua
-- Party composition and management logic

local NPC = require(script.Parent.NPC)

local Party = {}

Party.MaxSize = 3 -- max NPCs in party (not counting player)

-- Create a blank party table
function Party.New()
	return {
		members = {}, -- array of NPC data tables (max 3)
		roster  = {}, -- all owned NPCs (bench)
	}
end

-- Add an NPC to the active party
function Party.AddMember(partyData, npcData)
	if #partyData.members >= Party.MaxSize then
		return false, "Party is full (max " .. Party.MaxSize .. " NPCs)."
	end
	table.insert(partyData.members, npcData)
	return true, nil
end

-- Remove an NPC from the party by uid
function Party.RemoveMember(partyData, uid)
	for i, member in ipairs(partyData.members) do
		if member.uid == uid then
			table.remove(partyData.members, i)
			return true
		end
	end
	return false
end

-- Add an NPC to the roster (all owned NPCs)
function Party.AddToRoster(partyData, npcData)
	table.insert(partyData.roster, npcData)
end

-- Find an NPC in the roster by uid
function Party.FindInRoster(partyData, uid)
	for _, npc in ipairs(partyData.roster) do
		if npc.uid == uid then return npc end
	end
	return nil
end

-- Promote an NPC from roster to active party
function Party.PromoteFromRoster(partyData, uid)
	local npc = Party.FindInRoster(partyData, uid)
	if not npc then return false, "NPC not in roster." end
	return Party.AddMember(partyData, npc)
end

-- Get combined party attack power (for display purposes)
function Party.GetTotalAttack(partyData)
	local total = 0
	for _, member in ipairs(partyData.members) do
		total = total + NPC.GetAttack(member)
	end
	return total
end

-- Serialize party for saving
function Party.Serialize(partyData)
	return {
		members = partyData.members,
		roster  = partyData.roster,
	}
end

-- Deserialize saved party data
function Party.Deserialize(data)
	if not data then return Party.New() end
	return {
		members = data.members or {},
		roster  = data.roster or {},
	}
end

return Party
