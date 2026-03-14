-- Combat.lua
-- Pure damage calculation — no Roblox services, safe for client/server
--
-- STAT RULES:
--   Weapons (Sword/Bow/Staff): attackBonus = +N flat damage per hit
--   Armor  (Helmet/Chest/Legs/Ring/Boots):
--       defenseBonus = negates a percentage of incoming damage
--           formula: damage_taken = raw * (100 / (100 + totalDefense))
--       hpBonus = extra max HP (applied in DungeonService/CombatService)
--   NPCs: use their own attack/defense stats the same way

local Items = require(script.Parent.Items)

local Combat = {}

-- ============================================================
-- PLAYER / NPC  ?  ENEMY
-- attacker: { attack, weapon, attributes }
--   attack     = base attack (from attributes / NPC base stat)
--   weapon     = item table (must have isWeapon=true, attackBonus, weaponType)
--   attributes = { Attack=N, ... }
-- defender: { defense, isFlying, isBoss }
-- Returns: finalDamage, aoeRadius
-- ============================================================
function Combat.CalculateDamage(attacker, defender)
	-- Base damage from attacker's attack stat
	local baseDamage = attacker.attack or 1

	-- Weapon contribution
	local weaponBonus      = 0
	local weaponMultiplier = 1.0
	local flyingBonus      = 0
	local aoeRadius        = 0

	local weapon = attacker.weapon
	if weapon and weapon.isWeapon then
		-- attackBonus = the +N value on the weapon (e.g. Sword +18 ? attackBonus=18)
		weaponBonus = weapon.attackBonus or 0

		local wData = Items.WeaponTypes[weapon.weaponType]
		if wData then
			weaponMultiplier = wData.attackMultiplier
			flyingBonus      = wData.flyingBonus
			aoeRadius        = wData.aoeRadius
		end
	end

	-- Attribute Attack bonus (spent attribute points)
	local attrBonus = 0
	if attacker.attributes then
		attrBonus = attacker.attributes.Attack or 0
	end

	-- Raw damage = (base + weaponBonus + attrBonus) × multiplier
	-- weaponBonus is the flat +N from gear (e.g. +18 sword gives +18 damage)
	local rawDamage = (baseDamage + weaponBonus + attrBonus) * weaponMultiplier

	-- Flying enemy bonus (bow speciality)
	if defender.isFlying and flyingBonus > 0 then
		rawDamage = rawDamage * (1 + flyingBonus)
	end

	-- Defense mitigation: damage = raw × (100 / (100 + defense))
	-- Each point of defenseBonus on armor adds to this total in DungeonService
	local defense = defender.defense or 0
	if defender.isBoss then
		defense = defense * 1.2  -- bosses have 20% extra effective defense
	end

	local finalDamage = rawDamage * (100 / (100 + defense))
	finalDamage = math.max(1, math.floor(finalDamage))

	return finalDamage, aoeRadius
end

-- ============================================================
-- ENEMY  ?  PLAYER
-- monster: scaled monster stats table
-- player: { defense, equippedArmor, attributes, weapon }
--   defense = sum of all armor defenseBonus values
-- ============================================================
function Combat.MonsterDamageToPlayer(monster, player)
	local rawDamage = monster.attack or 1

	-- Total defense = attribute Defense + sum of all equipped armor defenseBonus
	local totalDefense = 0
	if player.attributes then
		totalDefense = player.attributes.Defense or 0
	end
	if player.equippedArmor then
		for _, armor in pairs(player.equippedArmor) do
			totalDefense = totalDefense + (armor.defenseBonus or 0)
		end
	end

	-- If player wields a bow or staff they take more damage (glass cannon penalty)
	local playerDamageMod = 1.0
	local weapon = player.weapon
	if weapon and weapon.isWeapon then
		local wData = Items.WeaponTypes[weapon.weaponType]
		if wData then
			playerDamageMod = wData.playerDamageMod
		end
	end

	-- damage_taken = raw × playerMod × (100 / (100 + totalDefense))
	local finalDamage = rawDamage * playerDamageMod * (100 / (100 + totalDefense))
	finalDamage = math.max(1, math.floor(finalDamage))

	return finalDamage
end

-- ============================================================
-- ENEMY  ?  NPC (used in DungeonService phase 2)
-- npcDefense: NPC.GetDefense(npcData) = base defense + armor defenseBonus
-- ============================================================
function Combat.MonsterDamageToNPC(monster, npcDefense)
	local rawDamage = monster.attack or 1
	local defense   = npcDefense or 0
	local finalDamage = rawDamage * (100 / (100 + defense))
	return math.max(1, math.floor(finalDamage))
end

-- Critical hit check (10% base chance)
function Combat.IsCriticalHit(critChance)
	critChance = critChance or 0.10
	return math.random() < critChance
end

-- Apply crit multiplier (×1.75)
function Combat.ApplyCrit(damage)
	return math.floor(damage * 1.75)
end

return Combat
