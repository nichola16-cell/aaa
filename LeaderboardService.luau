
-- LeaderboardService.lua
-- Sets up Roblox leaderstats and keeps them updated

local Players = game:GetService("Players")
local ServerScriptService = game:GetService("ServerScriptService")

-- DataService reference (loaded after DataService script runs)
local DataService

-- Wait for DataService to be available
task.spawn(function()
	task.wait(1)
	DataService = require(ServerScriptService.Systems.DataService)
end)

-- Creates leaderstats folder for a player
local function SetupLeaderstats(player)
	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"
	leaderstats.Parent = player

	local floorStat = Instance.new("IntValue")
	floorStat.Name = "Floor"
	floorStat.Value = 1
	floorStat.Parent = leaderstats

	local levelStat = Instance.new("IntValue")
	levelStat.Name = "Level"
	levelStat.Value = 1
	levelStat.Parent = leaderstats

	local goldStat = Instance.new("IntValue")
	goldStat.Name = "Gold"
	goldStat.Value = 0
	goldStat.Parent = leaderstats

	return leaderstats
end

-- Sync leaderstats from DataService data
local function SyncLeaderstats(player)
	if not DataService then return end
	local data = DataService.GetData(player)
	if not data then return end

	local ls = player:FindFirstChild("leaderstats")
	if not ls then return end

	local floorVal = ls:FindFirstChild("Floor")
	local levelVal = ls:FindFirstChild("Level")
	local goldVal  = ls:FindFirstChild("Gold")

	if floorVal then floorVal.Value = data.floor or 1 end
	if levelVal then levelVal.Value = data.level or 1 end
	if goldVal  then goldVal.Value  = data.gold  or 0 end
end

-- Setup leaderstats on join
Players.PlayerAdded:Connect(function(player)
	SetupLeaderstats(player)
	-- Wait a moment for DataService to load data
	task.wait(2)
	SyncLeaderstats(player)
end)

-- For players already in game
for _, player in ipairs(Players:GetPlayers()) do
	SetupLeaderstats(player)
	task.wait(2)
	SyncLeaderstats(player)
end

-- Periodic sync every 5 seconds
task.spawn(function()
	while true do
		task.wait(5)
		for _, player in ipairs(Players:GetPlayers()) do
			SyncLeaderstats(player)
		end
	end
end)

-- Expose sync function for other services
return { SyncLeaderstats = SyncLeaderstats }


