-- UpgradeUI.lua
-- Gear Forge — upgrade interface
-- Place as LocalScript in StarterPlayer > StarterPlayerScripts > UiControllers

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService      = game:GetService("TweenService")
local player    = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local Remotes   = ReplicatedStorage:WaitForChild("Remotes")
local Inventory = require(ReplicatedStorage.Modules.Inventory)

local UPGRADE_COST   = 100
local MAX_UPGRADES   = 50
local currentGold    = 0
local isOpen         = false
local currentInvData = nil
local selectedUID    = nil

local RARITY_TIERS = {
	{ name="Legendary", minPrice=1000, chance=20, color=Color3.fromRGB(255,200,30),  glow=Color3.fromRGB(120,90,0)   },
	{ name="Epic",      minPrice=600,  chance=35, color=Color3.fromRGB(180,60,255),  glow=Color3.fromRGB(80,20,120)  },
	{ name="Rare",      minPrice=300,  chance=50, color=Color3.fromRGB(60,140,255),  glow=Color3.fromRGB(20,50,120)  },
	{ name="Uncommon",  minPrice=100,  chance=65, color=Color3.fromRGB(80,220,80),   glow=Color3.fromRGB(20,80,20)   },
	{ name="Common",    minPrice=0,    chance=80, color=Color3.fromRGB(190,190,190), glow=Color3.fromRGB(55,55,55)   },
}
local function GetRarityInfo(item)
	local price = (item and item.price) or 0
	for _, tier in ipairs(RARITY_TIERS) do
		if price >= tier.minPrice then return tier end
	end
	return RARITY_TIERS[#RARITY_TIERS]
end

local function C(p,r) local c=Instance.new("UICorner") c.CornerRadius=UDim.new(0,r or 8) c.Parent=p end
local function S(p,col,t) local s=Instance.new("UIStroke") s.Color=col s.Thickness=t or 1.5 s.Parent=p return s end
local function Lbl(parent, text, size, color, bold, zidx)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Text = text
	l.TextColor3 = color
	l.TextSize = size
	l.Font = bold and Enum.Font.GothamBold or Enum.Font.Gotham
	l.ZIndex = zidx or 52
	l.Parent = parent
	return l
end

-- -- ScreenGui — created immediately -------------------------
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "UpgradeUI"
screenGui.ResetOnSpawn = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.DisplayOrder = 10
screenGui.Parent = playerGui

-- -- MAIN PANEL ----------------------------------------------
local panel = Instance.new("Frame")
panel.Name = "UpgradePanel"
panel.Size = UDim2.new(0,560,0,620)
panel.Position = UDim2.new(0.5,-280,0,60)
panel.BackgroundColor3 = Color3.fromRGB(8,8,12)
panel.BorderSizePixel = 0
panel.Visible = false
panel.ZIndex = 50
panel.Parent = screenGui
C(panel,14)
S(panel,Color3.fromRGB(255,160,20),2)

-- Subtle background texture gradient overlay
local bgGrad = Instance.new("UIGradient")
bgGrad.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(18,12,6)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(6,6,10)),
})
bgGrad.Rotation = 135
bgGrad.Parent = panel

-- -- TITLE BAR -----------------------------------------------
local titleBar = Instance.new("Frame")
titleBar.Size = UDim2.new(1,0,0,54)
titleBar.BackgroundColor3 = Color3.fromRGB(22,14,4)
titleBar.BorderSizePixel = 0
titleBar.ZIndex = 51
titleBar.Parent = panel
C(titleBar,14)
S(titleBar,Color3.fromRGB(200,120,10),1.5)

local titleIcon = Lbl(titleBar,"?",28,Color3.fromRGB(255,180,20),true,52)
titleIcon.Size = UDim2.new(0,36,1,0)
titleIcon.Position = UDim2.new(0,10,0,0)

local titleLabel = Lbl(titleBar,"Gear Forge",22,Color3.fromRGB(255,200,60),true,52)
titleLabel.Size = UDim2.new(1,-110,1,0)
titleLabel.Position = UDim2.new(0,50,0,0)
titleLabel.TextXAlignment = Enum.TextXAlignment.Left

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0,36,0,36)
closeBtn.Position = UDim2.new(1,-44,0,9)
closeBtn.BackgroundColor3 = Color3.fromRGB(160,30,30)
closeBtn.Text = "?"
closeBtn.TextSize = 16
closeBtn.Font = Enum.Font.GothamBold
closeBtn.TextColor3 = Color3.fromRGB(255,200,200)
closeBtn.BorderSizePixel = 0
closeBtn.ZIndex = 52
closeBtn.Parent = titleBar
C(closeBtn,8)
S(closeBtn,Color3.fromRGB(255,60,60),1.5)

-- -- INFO STRIP ----------------------------------------------
local infoStrip = Instance.new("Frame")
infoStrip.Size = UDim2.new(1,-16,0,26)
infoStrip.Position = UDim2.new(0,8,0,60)
infoStrip.BackgroundColor3 = Color3.fromRGB(30,18,4)
infoStrip.BorderSizePixel = 0
infoStrip.ZIndex = 51
infoStrip.Parent = panel
C(infoStrip,5)
S(infoStrip,Color3.fromRGB(120,70,10),1)

local infoLbl = Lbl(infoStrip,
	"? 100G per attempt   •   +1 to +30 stat on success   •   50 upgrades max   •   Gold spent win or lose",
	11, Color3.fromRGB(200,160,80), false, 52)
infoLbl.Size = UDim2.new(1,-10,1,0)
infoLbl.Position = UDim2.new(0,5,0,0)
infoLbl.TextXAlignment = Enum.TextXAlignment.Left

-- -- LEFT COLUMN: ITEM LIST -----------------------------------
local leftCol = Instance.new("Frame")
leftCol.Size = UDim2.new(0,210,1,-100)
leftCol.Position = UDim2.new(0,8,0,94)
leftCol.BackgroundColor3 = Color3.fromRGB(12,10,6)
leftCol.BorderSizePixel = 0
leftCol.ZIndex = 51
leftCol.Parent = panel
C(leftCol,10)
S(leftCol,Color3.fromRGB(100,70,20),1.5)

local leftHdr = Instance.new("Frame")
leftHdr.Size = UDim2.new(1,0,0,30)
leftHdr.BackgroundColor3 = Color3.fromRGB(30,20,6)
leftHdr.BorderSizePixel = 0
leftHdr.ZIndex = 52
leftHdr.Parent = leftCol
C(leftHdr,10)
S(leftHdr,Color3.fromRGB(140,90,20),1)

local leftHdrLbl = Lbl(leftHdr,"SELECT ITEM",12,Color3.fromRGB(220,170,60),true,53)
leftHdrLbl.Size = UDim2.new(1,0,1,0)

local itemScroll = Instance.new("ScrollingFrame")
itemScroll.Size = UDim2.new(1,0,1,-34)
itemScroll.Position = UDim2.new(0,0,0,34)
itemScroll.BackgroundTransparency = 1
itemScroll.BorderSizePixel = 0
itemScroll.ScrollBarThickness = 4
itemScroll.ScrollBarImageColor3 = Color3.fromRGB(180,120,30)
itemScroll.CanvasSize = UDim2.new(0,0,0,0)
itemScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
itemScroll.ZIndex = 52
itemScroll.Parent = leftCol

local itemListLayout = Instance.new("UIListLayout")
itemListLayout.Padding = UDim.new(0,4)
itemListLayout.SortOrder = Enum.SortOrder.LayoutOrder
itemListLayout.Parent = itemScroll
local ilp = Instance.new("UIPadding")
ilp.PaddingTop=UDim.new(0,5) ilp.PaddingLeft=UDim.new(0,5) ilp.PaddingRight=UDim.new(0,5) ilp.PaddingBottom=UDim.new(0,5)
ilp.Parent = itemScroll

-- -- RIGHT COLUMN: FORGE SLOT ---------------------------------
local rightCol = Instance.new("Frame")
rightCol.Size = UDim2.new(1,-230,1,-100)
rightCol.Position = UDim2.new(0,226,0,94)
rightCol.BackgroundColor3 = Color3.fromRGB(10,10,8)
rightCol.BorderSizePixel = 0
rightCol.ZIndex = 51
rightCol.Parent = panel
C(rightCol,10)
S(rightCol,Color3.fromRGB(100,70,20),1.5)

local rightHdr = Instance.new("Frame")
rightHdr.Size = UDim2.new(1,0,0,30)
rightHdr.BackgroundColor3 = Color3.fromRGB(30,20,6)
rightHdr.BorderSizePixel = 0
rightHdr.ZIndex = 52
rightHdr.Parent = rightCol
C(rightHdr,10)
S(rightHdr,Color3.fromRGB(140,90,20),1)

local rightHdrLbl = Lbl(rightHdr,"FORGE SLOT",12,Color3.fromRGB(220,170,60),true,53)
rightHdrLbl.Size = UDim2.new(1,0,1,0)

-- Empty state
local emptyLbl = Lbl(rightCol,"? Select a gear piece\nto begin forging",18,Color3.fromRGB(80,60,20),false,52)
emptyLbl.Size = UDim2.new(1,-20,1,-40)
emptyLbl.Position = UDim2.new(0,10,0,36)
emptyLbl.TextWrapped = true

-- -- ITEM INFO CARD inside right col -------------------------
local infoCard = Instance.new("Frame")
infoCard.Size = UDim2.new(1,-16,0,130)
infoCard.Position = UDim2.new(0,8,0,38)
infoCard.BackgroundColor3 = Color3.fromRGB(18,14,8)
infoCard.BorderSizePixel = 0
infoCard.Visible = false
infoCard.ZIndex = 52
infoCard.Parent = rightCol
C(infoCard,8)
local infoCardStroke = S(infoCard,Color3.fromRGB(100,70,20),1.5)

local itemNameLbl = Lbl(infoCard,"",16,Color3.fromRGB(255,240,160),true,53)
itemNameLbl.Size = UDim2.new(1,-12,0,32)
itemNameLbl.Position = UDim2.new(0,8,0,6)
itemNameLbl.TextXAlignment = Enum.TextXAlignment.Left
itemNameLbl.TextWrapped = true

local rarityBadge = Instance.new("Frame")
rarityBadge.Size = UDim2.new(0,100,0,20)
rarityBadge.Position = UDim2.new(0,8,0,42)
rarityBadge.BackgroundColor3 = Color3.fromRGB(180,180,180)
rarityBadge.BackgroundTransparency = 0.25
rarityBadge.BorderSizePixel = 0
rarityBadge.Visible = false
rarityBadge.ZIndex = 53
rarityBadge.Parent = infoCard
C(rarityBadge,4)
local rarityBadgeStroke = S(rarityBadge,Color3.fromRGB(180,180,180),1)
local rarityBadgeLbl = Lbl(rarityBadge,"",11,Color3.fromRGB(255,255,255),true,54)
rarityBadgeLbl.Size = UDim2.new(1,0,1,0)

local statsLbl = Lbl(infoCard,"",13,Color3.fromRGB(160,220,140),true,53)
statsLbl.Size = UDim2.new(1,-12,0,22)
statsLbl.Position = UDim2.new(0,8,0,66)
statsLbl.TextXAlignment = Enum.TextXAlignment.Left

-- Upgrade level bar
local levelBarTrack = Instance.new("Frame")
levelBarTrack.Size = UDim2.new(1,-16,0,16)
levelBarTrack.Position = UDim2.new(0,8,0,94)
levelBarTrack.BackgroundColor3 = Color3.fromRGB(20,16,8)
levelBarTrack.BorderSizePixel = 0
levelBarTrack.ZIndex = 53
levelBarTrack.Parent = infoCard
C(levelBarTrack,4)
S(levelBarTrack,Color3.fromRGB(70,50,10),1)

local levelBarFill = Instance.new("Frame")
levelBarFill.Size = UDim2.new(0,0,1,0)
levelBarFill.BackgroundColor3 = Color3.fromRGB(220,160,20)
levelBarFill.BorderSizePixel = 0
levelBarFill.ZIndex = 54
levelBarFill.Parent = levelBarTrack
C(levelBarFill,4)

local levelBarGrad = Instance.new("UIGradient")
levelBarGrad.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255,200,40)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(200,100,10)),
})
levelBarGrad.Parent = levelBarFill

local levelBarLbl = Lbl(levelBarTrack,"",10,Color3.fromRGB(255,255,255),true,55)
levelBarLbl.Size = UDim2.new(1,0,1,0)

local levelNumLbl = Lbl(infoCard,"",11,Color3.fromRGB(180,140,40),false,53)
levelNumLbl.Size = UDim2.new(1,-16,0,14)
levelNumLbl.Position = UDim2.new(0,8,0,112)
levelNumLbl.TextXAlignment = Enum.TextXAlignment.Right

-- -- SUCCESS CHANCE ROW ---------------------------------------
local chanceRow = Instance.new("Frame")
chanceRow.Size = UDim2.new(1,-16,0,36)
chanceRow.Position = UDim2.new(0,8,0,176)
chanceRow.BackgroundColor3 = Color3.fromRGB(16,14,6)
chanceRow.BorderSizePixel = 0
chanceRow.Visible = false
chanceRow.ZIndex = 52
chanceRow.Parent = rightCol
C(chanceRow,6)
local chanceRowStroke = S(chanceRow,Color3.fromRGB(80,60,10),1)

local chanceTitleLbl = Lbl(chanceRow,"SUCCESS CHANCE",10,Color3.fromRGB(140,120,60),false,53)
chanceTitleLbl.Size = UDim2.new(0.5,0,1,0)
chanceTitleLbl.Position = UDim2.new(0,8,0,0)
chanceTitleLbl.TextXAlignment = Enum.TextXAlignment.Left

local chanceValLbl = Lbl(chanceRow,"80%",20,Color3.fromRGB(80,220,80),true,53)
chanceValLbl.Size = UDim2.new(0.5,-8,1,0)
chanceValLbl.Position = UDim2.new(0.5,0,0,0)
chanceValLbl.TextXAlignment = Enum.TextXAlignment.Right

-- -- COST ROW -------------------------------------------------
local costRow = Instance.new("Frame")
costRow.Size = UDim2.new(1,-16,0,30)
costRow.Position = UDim2.new(0,8,0,218)
costRow.BackgroundColor3 = Color3.fromRGB(16,12,4)
costRow.BorderSizePixel = 0
costRow.Visible = false
costRow.ZIndex = 52
costRow.Parent = rightCol
C(costRow,6)
S(costRow,Color3.fromRGB(80,60,10),1)

local costLbl = Lbl(costRow,"Cost: 100G",12,Color3.fromRGB(255,210,30),true,53)
costLbl.Size = UDim2.new(0.6,0,1,0)
costLbl.Position = UDim2.new(0,8,0,0)
costLbl.TextXAlignment = Enum.TextXAlignment.Left

local goldLeftLbl = Lbl(costRow,"You have: 0G",11,Color3.fromRGB(180,160,60),false,53)
goldLeftLbl.Size = UDim2.new(0.4,-8,1,0)
goldLeftLbl.Position = UDim2.new(0.6,0,0,0)
goldLeftLbl.TextXAlignment = Enum.TextXAlignment.Right

-- -- FORGE BUTTON ---------------------------------------------
local upgradeBtn = Instance.new("TextButton")
upgradeBtn.Size = UDim2.new(1,-16,0,50)
upgradeBtn.Position = UDim2.new(0,8,0,256)
upgradeBtn.BackgroundColor3 = Color3.fromRGB(30,20,4)
upgradeBtn.Text = "FORGE"
upgradeBtn.TextSize = 20
upgradeBtn.Font = Enum.Font.GothamBold
upgradeBtn.TextColor3 = Color3.fromRGB(255,200,60)
upgradeBtn.BorderSizePixel = 0
upgradeBtn.Visible = false
upgradeBtn.ZIndex = 52
upgradeBtn.Parent = rightCol
C(upgradeBtn,10)
local upgradeBtnStroke = S(upgradeBtn,Color3.fromRGB(220,150,20),2)

local upgradeBtnGrad = Instance.new("UIGradient")
upgradeBtnGrad.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(50,34,6)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(28,18,4)),
})
upgradeBtnGrad.Rotation = 90
upgradeBtnGrad.Parent = upgradeBtn

-- -- RESULT DISPLAY -------------------------------------------
local resultFrame = Instance.new("Frame")
resultFrame.Size = UDim2.new(1,-16,0,54)
resultFrame.Position = UDim2.new(0,8,0,314)
resultFrame.BackgroundColor3 = Color3.fromRGB(12,12,8)
resultFrame.BorderSizePixel = 0
resultFrame.Visible = false
resultFrame.ZIndex = 52
resultFrame.Parent = rightCol
C(resultFrame,8)
local resultFrameStroke = S(resultFrame,Color3.fromRGB(60,60,30),1)

local resultLbl = Lbl(resultFrame,"",13,Color3.fromRGB(200,200,200),true,53)
resultLbl.Size = UDim2.new(1,-12,1,0)
resultLbl.Position = UDim2.new(0,6,0,0)
resultLbl.TextWrapped = true

-- -- LOGIC ----------------------------------------------------
local upgradeCooldown = false

local function GetItemFromInv(uid)
	if not currentInvData then return nil end
	local inv = Inventory.Deserialize(currentInvData)
	for _, item in ipairs(inv.items or {}) do
		if item.uid == uid then return item end
	end
	for _, item in pairs(inv.equipped or {}) do
		if item and item.uid == uid then return item end
	end
	return nil
end

local function BuildStatsString(item)
	local parts = {}
	if (item.attackBonus  or 0) > 0 then table.insert(parts, "ATK +"..item.attackBonus) end
	if (item.defenseBonus or 0) > 0 then table.insert(parts, "DEF +"..item.defenseBonus) end
	if #parts == 0 then return "No stats yet" end
	return table.concat(parts, "   ")
end

local function SetResultSuccess(text)
	resultFrame.Visible = true
	resultFrameStroke.Color = Color3.fromRGB(40,160,60)
	resultFrame.BackgroundColor3 = Color3.fromRGB(8,20,8)
	resultLbl.TextColor3 = Color3.fromRGB(80,255,120)
	resultLbl.Text = "?  "..text
end

local function SetResultFail(text)
	resultFrame.Visible = true
	resultFrameStroke.Color = Color3.fromRGB(160,40,40)
	resultFrame.BackgroundColor3 = Color3.fromRGB(20,8,8)
	resultLbl.TextColor3 = Color3.fromRGB(255,80,80)
	resultLbl.Text = "?  "..text
end

local function LoadItemIntoSlot(item)
	if not item then
		emptyLbl.Visible    = true
		infoCard.Visible    = false
		rarityBadge.Visible = false
		chanceRow.Visible   = false
		costRow.Visible     = false
		upgradeBtn.Visible  = false
		resultFrame.Visible = false
		selectedUID = nil
		return
	end

	local rarity    = GetRarityInfo(item)
	local level     = item.upgradeLevel or 0
	local maxed     = level >= MAX_UPGRADES
	local canAfford = currentGold >= UPGRADE_COST

	emptyLbl.Visible    = false
	infoCard.Visible    = true
	rarityBadge.Visible = true
	chanceRow.Visible   = true
	costRow.Visible     = true
	upgradeBtn.Visible  = true
	resultFrame.Visible = true

	-- Item name + level tag
	itemNameLbl.Text = (item.name or "Unknown")
		..(level > 0 and ("  [+"..level.."]") or "")

	-- Rarity badge
	rarityBadgeLbl.Text             = rarity.name:upper()
	rarityBadge.BackgroundColor3    = rarity.glow
	rarityBadgeStroke.Color         = rarity.color
	infoCardStroke.Color            = rarity.color

	-- Stats
	statsLbl.Text = BuildStatsString(item)
	statsLbl.TextColor3 = rarity.color

	-- Level bar
	local pct = level / MAX_UPGRADES
	levelBarFill.Size = UDim2.new(pct, 0, 1, 0)
	if pct < 0.5 then
		levelBarGrad.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255,200,40)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(200,120,10)),
		})
	elseif pct < 0.85 then
		levelBarGrad.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255,160,20)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(200,80,10)),
		})
	else
		levelBarGrad.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255,80,40)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(180,30,10)),
		})
	end
	levelNumLbl.Text = "Level  "..level.." / "..MAX_UPGRADES

	-- Success chance
	chanceValLbl.Text       = rarity.chance.."%"
	chanceValLbl.TextColor3 = rarity.color
	chanceRowStroke.Color   = rarity.glow

	-- Cost
	goldLeftLbl.Text      = "You have: "..currentGold.."G"
	goldLeftLbl.TextColor3 = canAfford
		and Color3.fromRGB(160,200,80) or Color3.fromRGB(200,80,80)

	-- Forge button state
	if maxed then
		upgradeBtn.Text             = "? MAX LEVEL"
		upgradeBtn.TextColor3       = Color3.fromRGB(160,130,40)
		upgradeBtnStroke.Color      = Color3.fromRGB(100,80,20)
		upgradeBtnGrad.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(30,24,8)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(20,16,4)),
		})
	elseif not canAfford then
		upgradeBtn.Text             = "? NEED MORE GOLD"
		upgradeBtn.TextColor3       = Color3.fromRGB(160,80,80)
		upgradeBtnStroke.Color      = Color3.fromRGB(120,40,40)
		upgradeBtnGrad.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(30,12,12)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(20,8,8)),
		})
	else
		upgradeBtn.Text             = "? FORGE  (-"..UPGRADE_COST.."G)"
		upgradeBtn.TextColor3       = Color3.fromRGB(255,200,60)
		upgradeBtnStroke.Color      = Color3.fromRGB(220,150,20)
		upgradeBtnGrad.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(50,34,6)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(28,18,4)),
		})
	end

	selectedUID = item.uid
end

local function RefreshSlot()
	if not selectedUID then return end
	local item = GetItemFromInv(selectedUID)
	if item then
		LoadItemIntoSlot(item)
	else
		LoadItemIntoSlot(nil)
		SetResultFail("Item no longer in inventory.")
	end
end

local selectedRowStroke = nil

local function MakeItemRow(item, idx)
	local level  = item.upgradeLevel or 0
	local rarity = GetRarityInfo(item)
	local maxed  = level >= MAX_UPGRADES

	local row = Instance.new("TextButton")
	row.Size = UDim2.new(1,0,0,58)
	row.BackgroundColor3 = Color3.fromRGB(18,14,6)
	row.Text = ""
	row.BorderSizePixel = 0
	row.LayoutOrder = idx
	row.ZIndex = 53
	row.Parent = itemScroll
	C(row,6)
	local rowStroke = S(row, rarity.glow, 1.5)

	-- Left rarity bar
	local rarBar = Instance.new("Frame")
	rarBar.Size = UDim2.new(0,4,1,0)
	rarBar.BackgroundColor3 = rarity.color
	rarBar.BorderSizePixel = 0
	rarBar.ZIndex = 55
	rarBar.Parent = row
	C(rarBar,3)

	local nameLbl = Lbl(row, (item.name or "Item")..(level > 0 and " [+"..level.."]" or ""),
		12, maxed and Color3.fromRGB(255,200,30) or Color3.fromRGB(235,225,180), true, 54)
	nameLbl.Size = UDim2.new(1,-14,0,22)
	nameLbl.Position = UDim2.new(0,10,0,4)
	nameLbl.TextXAlignment = Enum.TextXAlignment.Left
	nameLbl.TextTruncate = Enum.TextTruncate.AtEnd

	local subLbl = Lbl(row, rarity.name.."  •  "..BuildStatsString(item),
		10, rarity.color, false, 54)
	subLbl.Size = UDim2.new(1,-14,0,16)
	subLbl.Position = UDim2.new(0,10,0,28)
	subLbl.TextXAlignment = Enum.TextXAlignment.Left
	subLbl.TextTruncate = Enum.TextTruncate.AtEnd

	local chancePill = Instance.new("Frame")
	chancePill.Size = UDim2.new(0,36,0,16)
	chancePill.Position = UDim2.new(1,-42,0,4)
	chancePill.BackgroundColor3 = rarity.glow
	chancePill.BorderSizePixel = 0
	chancePill.ZIndex = 55
	chancePill.Parent = row
	C(chancePill,4)
	local cpLbl = Lbl(chancePill, rarity.chance.."%", 9, Color3.fromRGB(255,255,255), true, 56)
	cpLbl.Size = UDim2.new(1,0,1,0)

	row.MouseButton1Click:Connect(function()
		if selectedRowStroke then
			selectedRowStroke.Color     = GetRarityInfo(item) and rarity.glow or Color3.fromRGB(50,40,10)
			selectedRowStroke.Thickness = 1.5
		end
		rowStroke.Color     = rarity.color
		rowStroke.Thickness = 2.5
		selectedRowStroke   = rowStroke
		LoadItemIntoSlot(item)
		resultFrame.Visible = false
	end)

	return row
end

local function PopulateItemList()
	for _, c in ipairs(itemScroll:GetChildren()) do
		if c:IsA("TextButton") or c:IsA("Frame") then c:Destroy() end
	end
	selectedRowStroke = nil

	if not currentInvData then
		local el = Lbl(itemScroll,"No inventory\ndata yet.",13,Color3.fromRGB(100,80,30),false,53)
		el.Size = UDim2.new(1,-8,0,60)
		el.TextWrapped = true
		return
	end

	local inv = Inventory.Deserialize(currentInvData)
	local bag = inv.items or {}

	if #bag == 0 then
		local el = Lbl(itemScroll,"No items\nin bag.",13,Color3.fromRGB(100,80,30),false,53)
		el.Size = UDim2.new(1,-8,0,60)
		el.TextWrapped = true
		return
	end

	for i, item in ipairs(bag) do
		MakeItemRow(item, i)
	end
end

-- Close button
closeBtn.Activated:Connect(function()
	panel.Visible = false
	local _ef = playerGui:FindFirstChild("UIEvents")
	local _cu = _ef and _ef:FindFirstChild("CloseUI")
	if _cu then _cu:Fire("UpgradeUI") end
end)

-- Visibility
panel:GetPropertyChangedSignal("Visible"):Connect(function()
	if panel.Visible then
		isOpen = true
		PopulateItemList()
		if selectedUID then
			local item = GetItemFromInv(selectedUID)
			LoadItemIntoSlot(item)
		end
	else
		isOpen = false
	end
end)

-- -- Remote connections in background ------------------------
task.spawn(function()
	local function Wait(name)
		local ok, r = pcall(function() return Remotes:WaitForChild(name, 30) end)
		if not ok or not r then warn("[UpgradeUI] Missing remote: "..name) end
		return ok and r or nil
	end

	local UpgradeItemRE   = Wait("UpgradeItem")
	local UpgradeResultRE = Wait("UpgradeResult")
	local InventorySyncRE = Wait("InventorySync")
	local UpdateGoldRE    = Wait("UpdateGold")
	local SacrificeSyncRE = Wait("SacrificeSync")

	if not UpgradeItemRE or not UpgradeResultRE then return end

	-- Forge button
	upgradeBtn.MouseButton1Click:Connect(function()
		if upgradeCooldown then return end
		if not selectedUID then return end
		local item = GetItemFromInv(selectedUID)
		if not item then return end
		if (item.upgradeLevel or 0) >= MAX_UPGRADES then return end
		if currentGold < UPGRADE_COST then return end

		upgradeCooldown = true
		upgradeBtn.Text       = "? Forging..."
		upgradeBtn.TextColor3 = Color3.fromRGB(200,160,40)
		resultFrame.Visible   = false

		UpgradeItemRE:FireServer(selectedUID)

		task.delay(8, function()
			if upgradeCooldown then
				upgradeCooldown = false
				RefreshSlot()
			end
		end)
	end)

	UpgradeResultRE.OnClientEvent:Connect(function(result)
		upgradeCooldown = false

		if result.error then
			SetResultFail(result.error)
			RefreshSlot()
			return
		end

		if result.goldLeft ~= nil then
			currentGold = result.goldLeft
		end

		if result.success then
			SetResultSuccess(string.format(
				"+%d %s  (Level %d  •  %s)",
				result.gain, result.statName, result.newLevel, result.rarityName))
		else
			local item   = GetItemFromInv(selectedUID)
			local chance = item and GetRarityInfo(item).chance or 0
			SetResultFail(string.format(
				"Upgrade failed  (Level %d  •  %d%% chance)",
				result.newLevel, chance))
		end
	end)

	if InventorySyncRE then
		InventorySyncRE.OnClientEvent:Connect(function(invData)
			currentInvData = invData
			if isOpen then
				PopulateItemList()
				RefreshSlot()
			end
		end)
	end

	if UpdateGoldRE then
		UpdateGoldRE.OnClientEvent:Connect(function(gold)
			currentGold = gold or 0
			if isOpen and selectedUID then RefreshSlot() end
		end)
	end

	if SacrificeSyncRE then
		SacrificeSyncRE.OnClientEvent:Connect(function(data)
			if data and data.currentGold ~= nil then
				currentGold = data.currentGold
				if isOpen and selectedUID then RefreshSlot() end
			end
		end)
	end
end)
