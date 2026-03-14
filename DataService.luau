
-- DataService.lua
-- Handles all DataStore saving and loading with retry logic and autosave

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

-- Require modules
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Inventory  = require(ReplicatedStorage.Modules.Inventory)
local Party      = require(ReplicatedStorage.Modules.Party)
local Attributes = require(ReplicatedStorage.Modules.Attributes)

local DataService = {}

local playerStore = DataStoreService:GetDataStore("DungeonRzPG_v1")
local playerData  = {} -- live session data cache keyed by UserId

-- Default data for new players
local function DefaultPlayerData()
	return {
		floor      = 1,
		level      = 1,
		currentXP  = 0,
		gold       = 100,
		isNewPlayer = true,
		attributes   = { HP = 0, Attack = 0, Defense = 0 },
		skills       = {},
		floorHistory  = {},  -- array of { floor, killedBy, timestamp }
		sacrificedHP  = 0,   -- permanent HP from gold sacrifice (1 per 1000g)
		inventory    = Inventory.Serialize(Inventory.New()),
		party        = Party.Serialize(Party.New()),
	}
end

-- Retry wrapper for DataStore calls (up to 3 attempts)
local function withRetry(fn, ...)
	local args = {...}
	for attempt = 1, 3 do
		local ok, result = pcall(fn, table.unpack(args))
		if ok then
			return result
		else
			warn("[DataService] Attempt " .. attempt .. " failed: " .. tostring(result))
			if attempt < 3 then
				task.wait(2 ^ attempt) -- exponential backoff: 2, 4 seconds
			end
		end
	end
	return nil
end

-- Load player data from DataStore
function DataService.LoadPlayer(player)
	local key = "player_" .. player.UserId
	local saved = withRetry(function()
		return playerStore:GetAsync(key)
	end)

	if saved then
		-- Merge saved data with defaults to handle new fields
		local defaults = DefaultPlayerData()
		for k, v in pairs(defaults) do
			if saved[k] == nil then saved[k] = v end
		end
		playerData[player.UserId] = saved
	else
		playerData[player.UserId] = DefaultPlayerData()
	end

	return playerData[player.UserId]
end

-- Save player data to DataStore
function DataService.SavePlayer(player)
	local data = playerData[player.UserId]
	if not data then return end

	local key = "player_" .. player.UserId
	withRetry(function()
		playerStore:SetAsync(key, data)
	end)
end

-- Get live session data (in-memory)
function DataService.GetData(player)
	return playerData[player.UserId]
end

-- Update a top-level field in player data
function DataService.Set(player, field, value)
	local data = playerData[player.UserId]
	if data then
		data[field] = value
	end
end

-- Autosave loop   saves every 60 seconds
local AUTOSAVE_INTERVAL = 60
task.spawn(function()
	while true do
		task.wait(AUTOSAVE_INTERVAL)
		for _, player in ipairs(Players:GetPlayers()) do
			DataService.SavePlayer(player)
		end
		print("[DataService] Autosave complete for " .. #Players:GetPlayers() .. " players.")
	end
end)

-- Save on player leave
Players.PlayerRemoving:Connect(function(player)
	DataService.SavePlayer(player)
	playerData[player.UserId] = nil
	print("[DataService] Saved and cleared data for " .. player.Name)
end)

-- Load on player join
Players.PlayerAdded:Connect(function(player)
	DataService.LoadPlayer(player)
	print("[DataService] Loaded data for " .. player.Name)
end)

-- Also load for players already in game (Studio test)
for _, player in ipairs(Players:GetPlayers()) do
	DataService.LoadPlayer(player)
end

return DataService
