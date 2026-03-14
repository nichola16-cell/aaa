-- RemoteSetup.lua
-- Creates all RemoteEvents and RemoteFunctions under ReplicatedStorage/Remotes

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local remotes = Instance.new("Folder")
remotes.Name = "Remotes"
remotes.Parent = ReplicatedStorage

local function RE(name)
	local r = Instance.new("RemoteEvent")
	r.Name = name
	r.Parent = remotes
	return r
end

local function RF(name)
	local r = Instance.new("RemoteFunction")
	r.Name = name
	r.Parent = remotes
	return r
end

-- Combat
RE("PlayerAttack")
RE("CombatResult")
RE("MonsterDied")
RE("PlayerDied")

-- Dungeon
RE("FloorStart")
RE("FloorComplete")
RE("RequestStartFloor")
RE("PauseGame")
RE("ResumeGame")

-- Loot / Gold / XP
RE("LootDrop")
RE("GainXP")
RE("UpdateGold")

-- Inventory
RE("EquipItem")
RE("UnequipSlot")
RE("SellItem")
RE("SellAllItems")
RE("ToggleLockItem")
RE("InventorySync")

-- Attributes / Skills
RE("SpendAttribute")
RE("UnlockSkill")
RE("AttributeSync")

-- Shop
RF("OpenShop")
RE("BuyItem")
RE("ShopRefreshed")
RE("ShopTimer")

-- Party
RE("RollNPC")
RE("AddToParty")
RE("RemoveFromParty")
RE("PartySync")
RE("SellNPC")
RE("SellAllNPCs")
RE("ToggleLockNPC")

-- Leaderboard
RF("GetLeaderboard")

-- Floor History
RE("FloorHistory")

-- Gold Sacrifice
RE("SacrificeGold")
RE("SacrificeSync")   -- Client ? Server: fetch top floors list

print("[RemoteSetup] All remotes created successfully.")
