-- PartyUI.lua -- Tabs, sort by stats, lock NPC, sell all

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local player    = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local Remotes   = ReplicatedStorage:WaitForChild("Remotes")

local AddToPartyRE      = Remotes:WaitForChild("AddToParty")
local RemoveFromPartyRE = Remotes:WaitForChild("RemoveFromParty")
local PartySyncRE       = Remotes:WaitForChild("PartySync")
local SellNPCRE         = Remotes:WaitForChild("SellNPC")
local SellAllNPCsRE     = Remotes:WaitForChild("SellAllNPCs")
local ToggleLockNPCRE   = Remotes:WaitForChild("ToggleLockNPC")

local currentParty = nil
local isOpen       = false

local function C(p,r) local c=Instance.new("UICorner") c.CornerRadius=UDim.new(0,r or 6) c.Parent=p end
local function S(p,col,t) local s=Instance.new("UIStroke") s.Color=col or Color3.fromRGB(80,80,120) s.Thickness=t or 1.5 s.Parent=p return s end

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "PartyUI"
screenGui.ResetOnSpawn = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.DisplayOrder = 10
screenGui.Parent = playerGui

-- ============================================================
-- RARITY
-- ============================================================
local RARITIES = {
	{ name="Common",    minScore=0,   color=Color3.fromRGB(180,180,180) },
	{ name="Uncommon",  minScore=550, color=Color3.fromRGB(80,220,80)   },
	{ name="Rare",      minScore=750, color=Color3.fromRGB(60,140,255)  },
	{ name="Epic",      minScore=900, color=Color3.fromRGB(180,60,255)  },
	{ name="Legendary", minScore=980, color=Color3.fromRGB(255,200,30)  },
}
local function GetRarityColor(npcData)
	local score = npcData.statRoll or 0
	local col = RARITIES[1].color
	for _, t in ipairs(RARITIES) do
		if score >= t.minScore then col = t.color end
	end
	return col
end
local function GetRarityName(npcData)
	local score = npcData.statRoll or 0
	local name = RARITIES[1].name
	for _, t in ipairs(RARITIES) do
		if score >= t.minScore then name = t.name end
	end
	return name
end

local CLASS_COLORS = {
	Swordsman = Color3.fromRGB(220,90,90),
	Archer    = Color3.fromRGB(90,210,90),
	Mage      = Color3.fromRGB(90,130,240),
	Tank      = Color3.fromRGB(210,170,40),
}
local CLASS_ICONS = { Swordsman="S", Archer="A", Mage="M", Tank="T" }

local function NpcScore(npc)
	return (npc.attack or 0) + (npc.defense or 0) + math.floor((npc.maxHP or 0) / 5)
end

-- ============================================================
-- MAIN PANEL
-- ============================================================
local panel = Instance.new("Frame")
panel.Size = UDim2.new(0,460,0,620)
panel.Position = UDim2.new(1,-470,0,60)
panel.BackgroundColor3 = Color3.fromRGB(12,10,18)
panel.BorderSizePixel = 0
panel.Visible = false
panel.ZIndex = 50
panel.Parent = screenGui
C(panel,12)
S(panel,Color3.fromRGB(70,35,100),2)

local titleBar = Instance.new("Frame")
titleBar.Size = UDim2.new(1,0,0,50)
titleBar.BackgroundColor3 = Color3.fromRGB(25,12,42)
titleBar.BorderSizePixel = 0
titleBar.ZIndex = 51
titleBar.Parent = panel
C(titleBar,12)

local titleLabel = Instance.new("TextLabel")
titleLabel.Size = UDim2.new(1,-50,1,0)
titleLabel.Position = UDim2.new(0,14,0,0)
titleLabel.BackgroundTransparency = 1
titleLabel.TextColor3 = Color3.fromRGB(210,160,255)
titleLabel.TextScaled = true
titleLabel.Font = Enum.Font.GothamBold
titleLabel.Text = "Party  (0 / 3)"
titleLabel.TextXAlignment = Enum.TextXAlignment.Left
titleLabel.ZIndex = 52
titleLabel.Parent = titleBar

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0,34,0,34)
closeBtn.Position = UDim2.new(1,-40,0,8)
closeBtn.BackgroundColor3 = Color3.fromRGB(180,45,45)
closeBtn.Text = "X"
closeBtn.TextSize = 14
closeBtn.Font = Enum.Font.GothamBold
closeBtn.TextColor3 = Color3.fromRGB(255,255,255)
closeBtn.BorderSizePixel = 0
closeBtn.ZIndex = 52
closeBtn.Parent = titleBar
C(closeBtn,5)

-- Tab bar
local tabBar = Instance.new("Frame")
tabBar.Size = UDim2.new(1,-16,0,34)
tabBar.Position = UDim2.new(0,8,0,54)
tabBar.BackgroundTransparency = 1
tabBar.ZIndex = 51
tabBar.Parent = panel

local tabActiveBtn = Instance.new("TextButton")
tabActiveBtn.Size = UDim2.new(0.5,-3,1,0)
tabActiveBtn.Position = UDim2.new(0,0,0,0)
tabActiveBtn.BackgroundColor3 = Color3.fromRGB(60,25,90)
tabActiveBtn.Text = "Active Party"
tabActiveBtn.TextSize = 14
tabActiveBtn.Font = Enum.Font.GothamBold
tabActiveBtn.TextColor3 = Color3.fromRGB(210,160,255)
tabActiveBtn.BorderSizePixel = 0
tabActiveBtn.ZIndex = 52
tabActiveBtn.Parent = tabBar
C(tabActiveBtn,6)
local tabActiveSt = S(tabActiveBtn,Color3.fromRGB(120,60,180),2)

local tabRosterBtn = Instance.new("TextButton")
tabRosterBtn.Size = UDim2.new(0.5,-3,1,0)
tabRosterBtn.Position = UDim2.new(0.5,3,0,0)
tabRosterBtn.BackgroundColor3 = Color3.fromRGB(22,18,30)
tabRosterBtn.Text = "Roster"
tabRosterBtn.TextSize = 14
tabRosterBtn.Font = Enum.Font.GothamBold
tabRosterBtn.TextColor3 = Color3.fromRGB(140,120,160)
tabRosterBtn.BorderSizePixel = 0
tabRosterBtn.ZIndex = 52
tabRosterBtn.Parent = tabBar
C(tabRosterBtn,6)
local tabRosterSt = S(tabRosterBtn,Color3.fromRGB(60,50,80),1)

local sellAllBtn = Instance.new("TextButton")
sellAllBtn.Size = UDim2.new(1,-16,0,30)
sellAllBtn.Position = UDim2.new(0,8,0,92)
sellAllBtn.BackgroundColor3 = Color3.fromRGB(130,60,10)
sellAllBtn.Text = "Sell All Unlocked  (20g each)"
sellAllBtn.TextSize = 13
sellAllBtn.Font = Enum.Font.GothamBold
sellAllBtn.TextColor3 = Color3.fromRGB(255,220,130)
sellAllBtn.BorderSizePixel = 0
sellAllBtn.Visible = false
sellAllBtn.ZIndex = 52
sellAllBtn.Parent = panel
C(sellAllBtn,6)
S(sellAllBtn,Color3.fromRGB(190,100,20),1.5)

local sortBar = Instance.new("Frame")
sortBar.Size = UDim2.new(1,-16,0,28)
sortBar.Position = UDim2.new(0,8,0,126)
sortBar.BackgroundTransparency = 1
sortBar.ZIndex = 52
sortBar.Parent = panel

local sortLayout = Instance.new("UIListLayout")
sortLayout.FillDirection = Enum.FillDirection.Horizontal
sortLayout.Padding = UDim.new(0,4)
sortLayout.VerticalAlignment = Enum.VerticalAlignment.Center
sortLayout.Parent = sortBar

local sortLabel = Instance.new("TextLabel")
sortLabel.Size = UDim2.new(0,38,1,0)
sortLabel.BackgroundTransparency = 1
sortLabel.TextColor3 = Color3.fromRGB(140,130,160)
sortLabel.TextScaled = true
sortLabel.Font = Enum.Font.Gotham
sortLabel.Text = "Sort:"
sortLabel.ZIndex = 53
sortLabel.Parent = sortBar

local function MakeSortBtn(label)
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(0,88,1,0)
	btn.BackgroundColor3 = Color3.fromRGB(30,24,44)
	btn.Text = label
	btn.TextSize = 12
	btn.Font = Enum.Font.GothamBold
	btn.TextColor3 = Color3.fromRGB(170,150,200)
	btn.BorderSizePixel = 0
	btn.ZIndex = 53
	btn.Parent = sortBar
	local bc = Instance.new("UICorner") bc.CornerRadius=UDim.new(0,5) bc.Parent=btn
	local bs = Instance.new("UIStroke") bs.Color=Color3.fromRGB(70,50,110) bs.Thickness=1 bs.Parent=btn
	return btn, bs
end

local sortStatBtn,  sortStatSt  = MakeSortBtn("Stats")
local sortRarBtn,   sortRarSt   = MakeSortBtn("Rarity")
local sortClassBtn, sortClassSt = MakeSortBtn("Class")

local contentScroll = Instance.new("ScrollingFrame")
contentScroll.Size = UDim2.new(1,-16,1,-162)
contentScroll.Position = UDim2.new(0,8,0,162)
contentScroll.BackgroundTransparency = 1
contentScroll.BorderSizePixel = 0
contentScroll.ScrollBarThickness = 5
contentScroll.CanvasSize = UDim2.new(0,0,0,0)
contentScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
contentScroll.ZIndex = 51
contentScroll.Parent = panel

local contentLayout = Instance.new("UIListLayout")
contentLayout.Padding = UDim.new(0,6)
contentLayout.SortOrder = Enum.SortOrder.LayoutOrder
contentLayout.Parent = contentScroll

local contentPad = Instance.new("UIPadding")
contentPad.PaddingTop = UDim.new(0,4)
contentPad.PaddingBottom = UDim.new(0,4)
contentPad.Parent = contentScroll

-- ============================================================
-- NPC CARD BUILDER
-- ============================================================
local function MakeNPCCard(npcData, isInParty, layoutOrder)
	local classColor  = CLASS_COLORS[npcData.className] or Color3.fromRGB(140,140,140)
	local rarityColor = GetRarityColor(npcData)
	local rarityName  = GetRarityName(npcData)
	local isLocked    = npcData.locked == true

	local card = Instance.new("Frame")
	card.Size = UDim2.new(1,0,0,82)
	card.BackgroundColor3 = isLocked and Color3.fromRGB(26,20,12) or Color3.fromRGB(18,14,28)
	card.BorderSizePixel = 0
	card.LayoutOrder = layoutOrder or 1
	card.ZIndex = 53
	card.Parent = contentScroll
	C(card,8)
	S(card, isLocked and Color3.fromRGB(200,160,20) or rarityColor, isLocked and 2 or 1.5)

	local accent = Instance.new("Frame")
	accent.Size = UDim2.new(0,4,1,0)
	accent.BackgroundColor3 = classColor
	accent.BorderSizePixel = 0
	accent.ZIndex = 54
	accent.Parent = card
	C(accent,3)

	local iconBg = Instance.new("Frame")
	iconBg.Size = UDim2.new(0,46,0,46)
	iconBg.Position = UDim2.new(0,12,0.5,-23)
	iconBg.BackgroundColor3 = classColor
	iconBg.BackgroundTransparency = 0.45
	iconBg.BorderSizePixel = 0
	iconBg.ZIndex = 54
	iconBg.Parent = card
	C(iconBg,23)
	S(iconBg, rarityColor, 1.5)

	local iconLbl = Instance.new("TextLabel")
	iconLbl.Size = UDim2.new(1,0,1,0)
	iconLbl.BackgroundTransparency = 1
	iconLbl.Text = CLASS_ICONS[npcData.className] or "?"
	iconLbl.TextColor3 = Color3.fromRGB(255,255,255)
	iconLbl.TextScaled = true
	iconLbl.Font = Enum.Font.GothamBold
	iconLbl.ZIndex = 55
	iconLbl.Parent = iconBg

	local nameL = Instance.new("TextLabel")
	nameL.Size = UDim2.new(0,150,0,22)
	nameL.Position = UDim2.new(0,66,0,8)
	nameL.BackgroundTransparency = 1
	nameL.TextColor3 = Color3.fromRGB(240,240,240)
	nameL.TextScaled = true
	nameL.Font = Enum.Font.GothamBold
	nameL.Text = npcData.name or npcData.className
	nameL.TextXAlignment = Enum.TextXAlignment.Left
	nameL.ZIndex = 54
	nameL.Parent = card

	local rarityChip = Instance.new("Frame")
	rarityChip.Size = UDim2.new(0,70,0,18)
	rarityChip.Position = UDim2.new(0,66,0,31)
	rarityChip.BackgroundColor3 = rarityColor
	rarityChip.BackgroundTransparency = 0.35
	rarityChip.BorderSizePixel = 0
	rarityChip.ZIndex = 54
	rarityChip.Parent = card
	C(rarityChip,4)
	S(rarityChip, rarityColor, 1)

	local rarityLbl = Instance.new("TextLabel")
	rarityLbl.Size = UDim2.new(1,0,1,0)
	rarityLbl.BackgroundTransparency = 1
	rarityLbl.Text = rarityName:upper()
	rarityLbl.TextColor3 = Color3.fromRGB(255,255,255)
	rarityLbl.TextScaled = true
	rarityLbl.Font = Enum.Font.GothamBold
	rarityLbl.ZIndex = 55
	rarityLbl.Parent = rarityChip

	local statsL = Instance.new("TextLabel")
	statsL.Size = UDim2.new(0,160,0,18)
	statsL.Position = UDim2.new(0,66,0,54)
	statsL.BackgroundTransparency = 1
	statsL.TextColor3 = Color3.fromRGB(160,160,175)
	statsL.TextScaled = true
	statsL.Font = Enum.Font.Gotham
	statsL.Text = "ATK "..(npcData.attack or 0).."  DEF "..(npcData.defense or 0).."  HP "..(npcData.maxHP or 0)
	statsL.TextXAlignment = Enum.TextXAlignment.Left
	statsL.ZIndex = 54
	statsL.Parent = card

	local lockBtn = Instance.new("TextButton")
	lockBtn.Size = UDim2.new(0,26,0,26)
	lockBtn.Position = UDim2.new(1,-30,0,4)
	lockBtn.BackgroundColor3 = isLocked and Color3.fromRGB(200,160,20) or Color3.fromRGB(40,35,55)
	lockBtn.Text = isLocked and "L" or "U"
	lockBtn.TextSize = 11
	lockBtn.Font = Enum.Font.GothamBold
	lockBtn.TextColor3 = Color3.fromRGB(255,255,255)
	lockBtn.BorderSizePixel = 0
	lockBtn.ZIndex = 56
	lockBtn.Parent = card
	C(lockBtn,5)

	if isLocked then
		local lockLbl = Instance.new("TextLabel")
		lockLbl.Size = UDim2.new(0,50,0,14)
		lockLbl.Position = UDim2.new(1,-55,1,-18)
		lockLbl.BackgroundTransparency = 1
		lockLbl.Text = "LOCKED"
		lockLbl.TextColor3 = Color3.fromRGB(220,170,30)
		lockLbl.TextScaled = true
		lockLbl.Font = Enum.Font.GothamBold
		lockLbl.ZIndex = 54
		lockLbl.Parent = card
	end

	local actionBtn = Instance.new("TextButton")
	actionBtn.Size = UDim2.new(0,82,0,26)
	actionBtn.Position = UDim2.new(1,-90,0,34)
	actionBtn.BackgroundColor3 = isInParty and Color3.fromRGB(160,35,35) or Color3.fromRGB(30,130,30)
	actionBtn.Text = isInParty and "Remove" or "Add"
	actionBtn.TextSize = 12
	actionBtn.Font = Enum.Font.GothamBold
	actionBtn.TextColor3 = Color3.fromRGB(255,255,255)
	actionBtn.BorderSizePixel = 0
	actionBtn.ZIndex = 56
	actionBtn.Parent = card
	C(actionBtn,5)

	local sellBtn = Instance.new("TextButton")
	sellBtn.Size = UDim2.new(0,82,0,22)
	sellBtn.Position = UDim2.new(1,-90,0,64)
	sellBtn.BackgroundColor3 = isLocked and Color3.fromRGB(60,60,60) or Color3.fromRGB(130,65,8)
	sellBtn.Text = isLocked and "Locked" or "Sell 20g"
	sellBtn.TextSize = 11
	sellBtn.Font = Enum.Font.GothamBold
	sellBtn.TextColor3 = isLocked and Color3.fromRGB(120,120,120) or Color3.fromRGB(255,220,130)
	sellBtn.BorderSizePixel = 0
	sellBtn.ZIndex = 56
	sellBtn.Parent = card
	C(sellBtn,5)

	local capturedUID    = npcData.uid
	local capturedLocked = isLocked

	lockBtn.MouseButton1Click:Connect(function()
		ToggleLockNPCRE:FireServer(capturedUID)
	end)

	actionBtn.Activated:Connect(function()
		if isInParty then RemoveFromPartyRE:FireServer(capturedUID)
		else AddToPartyRE:FireServer(capturedUID) end
	end)

	sellBtn.Activated:Connect(function()
		if not capturedLocked then SellNPCRE:FireServer(capturedUID) end
	end)

	return card
end

-- ============================================================
-- EMPTY STATE
-- ============================================================
local function MakeEmpty(msg, order)
	local f = Instance.new("Frame")
	f.Size = UDim2.new(1,0,0,52)
	f.BackgroundColor3 = Color3.fromRGB(18,14,26)
	f.BackgroundTransparency = 0.35
	f.BorderSizePixel = 0
	f.LayoutOrder = order or 99
	f.ZIndex = 53
	f.Parent = contentScroll
	C(f,8)
	local l = Instance.new("TextLabel")
	l.Size = UDim2.new(1,0,1,0)
	l.BackgroundTransparency = 1
	l.TextColor3 = Color3.fromRGB(120,110,140)
	l.TextScaled = true
	l.Font = Enum.Font.Gotham
	l.Text = msg
	l.ZIndex = 54
	l.Parent = f
end

-- ============================================================
-- RENDER
-- ============================================================
local currentTab  = "active"
local currentSort = "stats"

local function SetSortHighlight()
	for _, pair in ipairs({
		{sortStatBtn,  sortStatSt,  "stats"},
		{sortRarBtn,   sortRarSt,   "rarity"},
		{sortClassBtn, sortClassSt, "class"},
		}) do
		local btn, st, key = pair[1], pair[2], pair[3]
		if key == currentSort then
			btn.BackgroundColor3 = Color3.fromRGB(70,35,120)
			btn.TextColor3       = Color3.fromRGB(230,200,255)
			st.Color             = Color3.fromRGB(160,90,255)
			st.Thickness         = 2
		else
			btn.BackgroundColor3 = Color3.fromRGB(30,24,44)
			btn.TextColor3       = Color3.fromRGB(170,150,200)
			st.Color             = Color3.fromRGB(70,50,110)
			st.Thickness         = 1
		end
	end
end

local RARITY_ORDER = { Legendary=5, Epic=4, Rare=3, Uncommon=2, Common=1 }

local function SortNPCs(list)
	local copy = {}
	for _, n in ipairs(list) do table.insert(copy, n) end
	if currentSort == "stats" then
		table.sort(copy, function(a,b) return NpcScore(a) > NpcScore(b) end)
	elseif currentSort == "rarity" then
		table.sort(copy, function(a,b)
			local ra = RARITY_ORDER[GetRarityName(a)] or 1
			local rb = RARITY_ORDER[GetRarityName(b)] or 1
			if ra ~= rb then return ra > rb end
			return NpcScore(a) > NpcScore(b)
		end)
	elseif currentSort == "class" then
		local CLASS_ORDER = { Swordsman=1, Archer=2, Mage=3, Tank=4 }
		table.sort(copy, function(a,b)
			local ca = CLASS_ORDER[a.className] or 9
			local cb = CLASS_ORDER[b.className] or 9
			if ca ~= cb then return ca < cb end
			return NpcScore(a) > NpcScore(b)
		end)
	end
	return copy
end

local function SetTab(tab)
	currentTab = tab
	local isActive = tab == "active"
	tabActiveBtn.BackgroundColor3 = isActive and Color3.fromRGB(60,25,90) or Color3.fromRGB(22,18,30)
	tabActiveBtn.TextColor3 = isActive and Color3.fromRGB(210,160,255) or Color3.fromRGB(140,120,160)
	tabActiveSt.Thickness = isActive and 2 or 1
	tabRosterBtn.BackgroundColor3 = (not isActive) and Color3.fromRGB(60,25,90) or Color3.fromRGB(22,18,30)
	tabRosterBtn.TextColor3 = (not isActive) and Color3.fromRGB(210,160,255) or Color3.fromRGB(140,120,160)
	tabRosterSt.Thickness = (not isActive) and 2 or 1
	sellAllBtn.Visible = not isActive
	sortBar.Visible = true
end

local function RenderParty(partyData)
	if not partyData then return end
	for _, c in ipairs(contentScroll:GetChildren()) do
		if c:IsA("Frame") then c:Destroy() end
	end

	titleLabel.Text = "Party  ("..#partyData.members.." / 3)"

	local inPartyUIDs = {}
	for _, m in ipairs(partyData.members) do inPartyUIDs[m.uid] = true end

	if currentTab == "active" then
		if #partyData.members == 0 then
			MakeEmpty("No NPCs in party. Add from Roster.", 1)
		else
			local sorted = SortNPCs(partyData.members)
			for i, member in ipairs(sorted) do
				MakeNPCCard(member, true, i)
			end
		end
	else
		local rosterOnly = {}
		for _, npc in ipairs(partyData.roster) do
			if not inPartyUIDs[npc.uid] then
				table.insert(rosterOnly, npc)
			end
		end
		if #rosterOnly == 0 then
			MakeEmpty("Roster is empty. Roll for NPCs!", 1)
		else
			rosterOnly = SortNPCs(rosterOnly)
			for i, npc in ipairs(rosterOnly) do
				MakeNPCCard(npc, false, i)
			end
		end
	end
end

-- ============================================================
-- SORT BUTTON CONNECTIONS
-- ============================================================
local function ApplySort(key)
	currentSort = key
	SetSortHighlight()
	if currentParty then RenderParty(currentParty) end
end

sortStatBtn.Activated:Connect(function()  ApplySort("stats")  end)
sortRarBtn.Activated:Connect(function()   ApplySort("rarity") end)
sortClassBtn.Activated:Connect(function() ApplySort("class")  end)

-- ============================================================
-- CONNECTIONS
-- ============================================================

-- FIX: isOpen tracked via Visible signal so that PartySyncRE callbacks
-- after selling/adding/removing an NPC re-render the list correctly.
-- Previously isOpen was never set to true, so sold NPC cards would stay.
PartySyncRE.OnClientEvent:Connect(function(partyData)
	currentParty = partyData
	if isOpen then RenderParty(partyData) end
end)

tabActiveBtn.Activated:Connect(function()
	SetTab("active")
	if currentParty then RenderParty(currentParty) end
end)

tabRosterBtn.Activated:Connect(function()
	SetTab("roster")
	if currentParty then RenderParty(currentParty) end
end)

sellAllBtn.MouseButton1Click:Connect(function()
	SellAllNPCsRE:FireServer()
end)

closeBtn.Activated:Connect(function()
	panel.Visible = false
	local _ef = playerGui:FindFirstChild("UIEvents")
	local _cu = _ef and _ef:FindFirstChild("CloseUI")
	if _cu then _cu:Fire("PartyUI") end
end)

-- FIX: isOpen correctly set true on open, false on close.
panel:GetPropertyChangedSignal("Visible"):Connect(function()
	if panel.Visible then
		isOpen = true
		SetTab("active")
		if currentParty then RenderParty(currentParty) end
	else
		isOpen = false
	end
end)
