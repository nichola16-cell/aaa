-- AttributeService.lua
-- Handles SpendAttribute remote and syncs attribute data to the client.
-- Place as a Script in ServerScriptService > Systems

local Players            = game:GetService("Players")
local ReplicatedStorage  = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Attributes = require(ReplicatedStorage.Modules.Attributes)
local DataService = require(ServerScriptService.Systems.DataService)

local Remotes          = ReplicatedStorage:WaitForChild("Remotes")
local SpendAttributeRE = Remotes:WaitForChild("SpendAttribute")
local AttributeSyncRE  = Remotes:WaitForChild("AttributeSync")

-- Helper: calculate available points and fire sync to client
local function SyncAttributes(player)
	local data = DataService.GetData(player)
	if not data then return end

	-- Ensure attributes table exists
	if not data.attributes then
		data.attributes = { HP = 0, Attack = 0, Defense = 0 }
	end

	local totalEarned = Attributes.PointsForLevel(data.level or 1)
	local spentPoints = 0
	for _, v in pairs(data.attributes) do
		spentPoints = spentPoints + v
	end
	local available = math.max(0, totalEarned - spentPoints)

	AttributeSyncRE:FireClient(player, {
		level           = data.level or 1,
		attributes      = data.attributes,
		availablePoints = available,
	})
end

-- Handle spend request from client
SpendAttributeRE.OnServerEvent:Connect(function(player, stat)
	local data = DataService.GetData(player)
	if not data then return end

	if not data.attributes then
		data.attributes = { HP = 0, Attack = 0, Defense = 0 }
	end

	-- Calculate available points
	local totalEarned = Attributes.PointsForLevel(data.level or 1)
	local spentPoints = 0
	for _, v in pairs(data.attributes) do
		spentPoints = spentPoints + v
	end
	local available = math.max(0, totalEarned - spentPoints)

	local canSpend, err = Attributes.CanSpend(stat, available)
	if not canSpend then
		warn("[AttributeService] " .. player.Name .. " cannot spend on " .. tostring(stat) .. ": " .. tostring(err))
		return
	end

	-- Spend the point
	data.attributes[stat] = (data.attributes[stat] or 0) + 1

	DataService.SavePlayer(player)
	SyncAttributes(player)

	print("[AttributeService] " .. player.Name .. " spent 1 point on " .. stat ..
		" (now " .. data.attributes[stat] .. ")")
end)

-- Sync on join (after data loads)
Players.PlayerAdded:Connect(function(player)
	task.wait(3.5) -- wait for DataService to load player
	SyncAttributes(player)
end)

-- Sync any players already in game (Studio test)
for _, player in ipairs(Players:GetPlayers()) do
	task.spawn(function()
		task.wait(1)
		SyncAttributes(player)
	end)
end
