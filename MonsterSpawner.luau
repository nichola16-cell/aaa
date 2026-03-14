
-- MonsterSpawner.lua
-- Spawns visual monster models in the workspace based on floor state
-- Works alongside DungeonService for the visual layer

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local FloorStartRE  = Remotes:WaitForChild("FloorStart")
local MonsterDiedRE = Remotes:WaitForChild("MonsterDied")

-- Spawn positions in the dungeon arena (customize to your map layout)
local SPAWN_POSITIONS = {
	Vector3.new(10, 3, 10),
	Vector3.new(-10, 3, 10),
	Vector3.new(10, 3, -10),
	Vector3.new(-10, 3, -10),
	Vector3.new(0, 3, 15),
	Vector3.new(15, 3, 0),
	Vector3.new(-15, 3, 0),
}

-- Monster color coding for visual feedback
local MONSTER_COLORS = {
	Goblin  = Color3.fromRGB(50, 180, 50),
	Slime   = Color3.fromRGB(0, 200, 100),
	Ork     = Color3.fromRGB(80, 120, 30),
	Skeleton = Color3.fromRGB(220, 220, 200),
	Zombie  = Color3.fromRGB(100, 160, 80),
	Bat     = Color3.fromRGB(80, 40, 80),
	Mummy   = Color3.fromRGB(200, 180, 120),
	["Goblin King"]  = Color3.fromRGB(200, 50, 50),
	["Ork King"]     = Color3.fromRGB(150, 20, 20),
	["Giant Slime"]  = Color3.fromRGB(0, 255, 150),
}

local spawnedModels = {} -- keyed by instanceId -> Model

-- Creates a simple monster model (placeholder — replace with real assets)
local function CreateMonsterModel(enemy, position)
	local model = Instance.new("Model")
	model.Name = enemy.name .. "_" .. enemy.instanceId

	local part = Instance.new("Part")
	part.Name = "HumanoidRootPart"
	part.Size = enemy.isBoss and Vector3.new(6, 6, 6) or Vector3.new(3, 3, 3)
	part.Position = position
	part.Anchored = false
	part.BrickColor = BrickColor.new(MONSTER_COLORS[enemy.name] or Color3.fromRGB(200, 100, 100))
	part.Parent = model

	local humanoid = Instance.new("Humanoid")
	humanoid.MaxHealth = enemy.maxHP
	humanoid.Health    = enemy.currentHP
	humanoid.Parent    = model

	-- Health bar display
	local billboard = Instance.new("BillboardGui")
	billboard.Size        = UDim2.new(4, 0, 0.5, 0)
	billboard.StudsOffset = Vector3.new(0, 3, 0)
	billboard.AlwaysOnTop = false
	billboard.Parent = part

	local nameLabel = Instance.new("TextLabel")
	nameLabel.Size      = UDim2.new(1, 0, 0.5, 0)
	nameLabel.Position  = UDim2.new(0, 0, 0, 0)
	nameLabel.Text      = enemy.name
	nameLabel.BackgroundTransparency = 1
	nameLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
	nameLabel.TextScaled = true
	nameLabel.Font       = Enum.Font.GothamBold
	nameLabel.Parent     = billboard

	local hpLabel = Instance.new("TextLabel")
	hpLabel.Size     = UDim2.new(1, 0, 0.5, 0)
	hpLabel.Position = UDim2.new(0, 0, 0.5, 0)
	hpLabel.Text     = enemy.currentHP .. " / " .. enemy.maxHP
	hpLabel.BackgroundTransparency = 1
	hpLabel.TextColor3 = Color3.fromRGB(255, 80, 80)
	hpLabel.TextScaled = true
	hpLabel.Font       = Enum.Font.Gotham
	hpLabel.Name       = "HPLabel"
	hpLabel.Parent     = billboard

	-- Tag with instanceId for lookup
	local tag = Instance.new("StringValue")
	tag.Name  = "InstanceId"
	tag.Value = enemy.instanceId
	tag.Parent = model

	model.Parent = workspace

	return model
end

-- Update the HP display on a monster model
local function UpdateMonsterHP(instanceId, currentHP, maxHP)
	local model = spawnedModels[instanceId]
	if not model then return end
	local rootPart = model:FindFirstChild("HumanoidRootPart")
	if not rootPart then return end
	local bb = rootPart:FindFirstChildOfClass("BillboardGui")
	if not bb then return end
	local hpLabel = bb:FindFirstChild("HPLabel")
	if hpLabel then
		hpLabel.Text = currentHP .. " / " .. maxHP
	end
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.Health = currentHP
		humanoid.MaxHealth = maxHP
	end
end

-- Handle FloorStart: spawn all enemies for the floor
-- This listens server-side by hooking DungeonService directly
-- We watch for FloorStart RemoteEvent fired to clients and mirror on server
local DungeonService
task.spawn(function()
	task.wait(2)
	DungeonService = require(ServerScriptService.Systems.DungeonService)
end)

-- Listen for CombatResult to update HP on models
local CombatResultRE = Remotes:WaitForChild("CombatResult")

-- MonsterDied cleanup
MonsterDiedRE.OnServerEvent:Connect(function(_, data)
	-- This fires CLIENT->SERVER won't work; monsters die server-side
	-- HP updates fired from server via CombatService
end)

-- Expose functions for DungeonService to call
local MonsterSpawner = {}

-- Called by DungeonService when a floor starts
function MonsterSpawner.SpawnFloor(player, enemies)
	-- Clear previous spawns for this player
	MonsterSpawner.ClearSpawns(player)

	for i, enemy in ipairs(enemies) do
		local pos = SPAWN_POSITIONS[((i - 1) % #SPAWN_POSITIONS) + 1]
		-- Offset slightly per player to avoid overlap in multiplayer
		pos = pos + Vector3.new(0, 0, 0) -- TODO: per-player dungeon rooms

		local model = CreateMonsterModel(enemy, pos)
		spawnedModels[enemy.instanceId] = model
	end
end

-- Called when a monster dies
function MonsterSpawner.DespawnMonster(instanceId)
	local model = spawnedModels[instanceId]
	if model then
		-- Brief death animation
		local root = model:FindFirstChild("HumanoidRootPart")
		if root then
			root.BrickColor = BrickColor.new(Color3.fromRGB(50, 50, 50))
		end
		task.delay(1, function()
			if model then model:Destroy() end
		end)
		spawnedModels[instanceId] = nil
	end
end

-- Clear all spawns for a player (floor transition)
function MonsterSpawner.ClearSpawns(player)
	-- In a full game, each player would have their own dungeon room
	-- For now clear all tracked spawns
	for id, model in pairs(spawnedModels) do
		if model then model:Destroy() end
	end
	spawnedModels = {}
end

-- HP update hook (called by CombatService)
function MonsterSpawner.UpdateHP(instanceId, currentHP, maxHP)
	UpdateMonsterHP(instanceId, currentHP, maxHP)
end

return MonsterSpawner

