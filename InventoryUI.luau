-- InventoryUI.lua
-- Panel opened/closed by UIManager top nav bar

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local player    = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local Remotes   = ReplicatedStorage:WaitForChild("Remotes")

local EquipItemRE      = Remotes:WaitForChild("EquipItem")
local UnequipSlotRE    = Remotes:WaitForChild("UnequipSlot")
local SellItemRE       = Remotes:WaitForChild("SellItem")
local SellAllItemsRE   = Remotes:WaitForChild("SellAllItems")
local ToggleLockItemRE = Remotes:WaitForChild("ToggleLockItem")
local InventorySyncRE  = Remotes:WaitForChild("InventorySync")
local Inventory        = require(ReplicatedStorage.Modules.Inventory)

local currentInventory = nil
local isOpen    = false
local activeUID = nil

local function C(p,r) local c=Instance.new("UICorner") c.CornerRadius=UDim.new(0,r or 6) c.Parent=p end
local function S(p,col,t) local s=Instance.new("UIStroke") s.Color=col s.Thickness=t or 1.5 s.Parent=p end

local function GetSellPrice(item)
	if item.sellPrice and item.sellPrice > 0 then return item.sellPrice end
	if item.attackBonus  and item.attackBonus  > 0 then return math.max(1,math.floor(item.attackBonus*8)) end
	if item.defenseBonus and item.defenseBonus > 0 then return math.max(1,math.floor(item.defenseBonus*5)) end
	if item.price        and item.price        > 0 then return math.max(1,math.floor(item.price/3)) end
	return 1
end

-- ScreenGui
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "InventoryUI"
screenGui.ResetOnSpawn = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.DisplayOrder = 10
screenGui.Parent = playerGui

-- Main panel
local panel = Instance.new("Frame")
panel.Name = "InventoryPanel"
panel.Size = UDim2.new(0, 500, 0, 520)
panel.Position = UDim2.new(0, 10, 0, 60)
panel.BackgroundColor3 = Color3.fromRGB(13,13,18)
panel.BorderSizePixel = 0
panel.Visible = false
panel.ZIndex = 50
panel.Parent = screenGui
C(panel,10)
S(panel,Color3.fromRGB(50,50,80),1.5)

-- Title bar
local titleBar = Instance.new("Frame")
titleBar.Size = UDim2.new(1,0,0,42)
titleBar.BackgroundColor3 = Color3.fromRGB(22,22,32)
titleBar.BorderSizePixel = 0
titleBar.ZIndex = 51
titleBar.Parent = panel
C(titleBar,10)

local titleLabel = Instance.new("TextLabel")
titleLabel.Size = UDim2.new(1,-50,1,0)
titleLabel.Position = UDim2.new(0,12,0,0)
titleLabel.BackgroundTransparency = 1
titleLabel.TextColor3 = Color3.fromRGB(255,225,170)
titleLabel.TextScaled = true
titleLabel.Font = Enum.Font.GothamBold
titleLabel.Text = "Inventory"
titleLabel.TextXAlignment = Enum.TextXAlignment.Left
titleLabel.ZIndex = 52
titleLabel.Parent = titleBar

local sellAllBtn = Instance.new("TextButton")
sellAllBtn.Size = UDim2.new(0,68,0,28)
sellAllBtn.Position = UDim2.new(1,-110,0,7)
sellAllBtn.BackgroundColor3 = Color3.fromRGB(160,80,10)
sellAllBtn.Text = "Sell All"
sellAllBtn.TextSize = 12
sellAllBtn.Font = Enum.Font.GothamBold
sellAllBtn.TextColor3 = Color3.fromRGB(255,225,140)
sellAllBtn.BorderSizePixel = 0
sellAllBtn.ZIndex = 52
sellAllBtn.Parent = titleBar
C(sellAllBtn,5)
local sas = Instance.new("UIStroke") sas.Color=Color3.fromRGB(200,110,20) sas.Thickness=1 sas.Parent=sellAllBtn

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0,32,0,32)
closeBtn.Position = UDim2.new(1,-36,0,5)
closeBtn.BackgroundColor3 = Color3.fromRGB(180,50,50)
closeBtn.Text = "X"
closeBtn.TextSize = 14
closeBtn.Font = Enum.Font.GothamBold
closeBtn.TextColor3 = Color3.fromRGB(255,255,255)
closeBtn.BorderSizePixel = 0
closeBtn.ZIndex = 52
closeBtn.Parent = titleBar
C(closeBtn,5)

-- Equipped section header
local equippedHdr = Instance.new("TextLabel")
equippedHdr.Size = UDim2.new(1,-16,0,24)
equippedHdr.Position = UDim2.new(0,8,0,46)
equippedHdr.BackgroundTransparency = 1
equippedHdr.TextColor3 = Color3.fromRGB(180,180,200)
equippedHdr.TextScaled = true
equippedHdr.Font = Enum.Font.GothamBold
equippedHdr.Text = "Equipped"
equippedHdr.TextXAlignment = Enum.TextXAlignment.Left
equippedHdr.ZIndex = 51
equippedHdr.Parent = panel

-- Equipped slots grid
local equippedGrid = Instance.new("Frame")
equippedGrid.Size = UDim2.new(1,-16,0,68)
equippedGrid.Position = UDim2.new(0,8,0,72)
equippedGrid.BackgroundTransparency = 1
equippedGrid.ZIndex = 51
equippedGrid.Parent = panel

local egl = Instance.new("UIListLayout")
egl.FillDirection = Enum.FillDirection.Horizontal
egl.Padding = UDim.new(0,6)
egl.VerticalAlignment = Enum.VerticalAlignment.Center
egl.Parent = equippedGrid

-- Bag divider
local bagHdr = Instance.new("TextLabel")
bagHdr.Size = UDim2.new(1,-16,0,22)
bagHdr.Position = UDim2.new(0,8,0,148)
bagHdr.BackgroundTransparency = 1
bagHdr.TextColor3 = Color3.fromRGB(180,180,200)
bagHdr.TextScaled = true
bagHdr.Font = Enum.Font.GothamBold
bagHdr.Text = "Bag  —  tap item to Equip or Sell"
bagHdr.TextXAlignment = Enum.TextXAlignment.Left
bagHdr.ZIndex = 51
bagHdr.Parent = panel

-- Bag scroll
local bagScroll = Instance.new("ScrollingFrame")
bagScroll.Size = UDim2.new(1,-16,1,-180)
bagScroll.Position = UDim2.new(0,8,0,174)
bagScroll.BackgroundTransparency = 1
bagScroll.BorderSizePixel = 0
bagScroll.ScrollBarThickness = 4
bagScroll.CanvasSize = UDim2.new(0,0,0,0)
bagScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
bagScroll.ZIndex = 51
bagScroll.Parent = panel

local bagGrid = Instance.new("UIGridLayout")
bagGrid.CellSize = UDim2.new(0,88,0,100)
bagGrid.CellPadding = UDim2.new(0,6,0,6)
bagGrid.SortOrder = Enum.SortOrder.LayoutOrder
bagGrid.Parent = bagScroll

-- Popup for equip/sell
local popup = Instance.new("Frame")
popup.Name = "ItemPopup"
popup.Size = UDim2.new(0,160,0,80)
popup.BackgroundColor3 = Color3.fromRGB(18,18,28)
popup.BorderSizePixel = 0
popup.Visible = false
popup.ZIndex = 80
popup.Parent = screenGui
C(popup,8)
S(popup,Color3.fromRGB(80,80,120),1.5)

local popupLL = Instance.new("UIListLayout")
popupLL.Padding = UDim.new(0,4)
popupLL.HorizontalAlignment = Enum.HorizontalAlignment.Center
popupLL.Parent = popup

local popupPad = Instance.new("UIPadding")
popupPad.PaddingTop = UDim.new(0,6)
popupPad.PaddingLeft = UDim.new(0,6)
popupPad.PaddingRight = UDim.new(0,6)
popupPad.Parent = popup

local popupEquipBtn = Instance.new("TextButton")
popupEquipBtn.Size = UDim2.new(1,0,0,30)
popupEquipBtn.BackgroundColor3 = Color3.fromRGB(30,100,180)
popupEquipBtn.Text = "Equip"
popupEquipBtn.TextSize = 14
popupEquipBtn.Font = Enum.Font.GothamBold
popupEquipBtn.TextColor3 = Color3.fromRGB(255,255,255)
popupEquipBtn.BorderSizePixel = 0
popupEquipBtn.ZIndex = 81
popupEquipBtn.Parent = popup
C(popupEquipBtn,5)

local popupSellBtn = Instance.new("TextButton")
popupSellBtn.Size = UDim2.new(1,0,0,30)
popupSellBtn.BackgroundColor3 = Color3.fromRGB(140,75,10)
popupSellBtn.Text = "Sell"
popupSellBtn.TextSize = 14
popupSellBtn.Font = Enum.Font.GothamBold
popupSellBtn.TextColor3 = Color3.fromRGB(255,225,140)
popupSellBtn.BorderSizePixel = 0
popupSellBtn.ZIndex = 81
popupSellBtn.Parent = popup
C(popupSellBtn,5)

local activeItemUID    = nil
local activeItemLocked = false
local function ClosePopup()
	popup.Visible = false
	activeUID = nil
	activeItemUID = nil
	activeItemLocked = false
end

popupEquipBtn.MouseButton1Click:Connect(function()
	if activeItemUID then
		EquipItemRE:FireServer(activeItemUID)
		ClosePopup()
	end
end)
popupSellBtn.MouseButton1Click:Connect(function()
	if activeItemUID and not activeItemLocked then
		SellItemRE:FireServer(activeItemUID)
		ClosePopup()
	end
end)

local SLOT_ICONS = {MainHand="[W]",Helmet="[H]",Chestplate="[C]",Plateleggings="[L]",Ring="[R]",Boots="[B]"}
local SLOT_NAMES = {"MainHand","Helmet","Chestplate","Plateleggings","Ring","Boots"}

local function MakeEquippedSlot(slotName, item)
	local slot = Instance.new("Frame")
	slot.Size = UDim2.new(0,74,0,62)
	slot.BackgroundColor3 = item and Color3.fromRGB(28,38,28) or Color3.fromRGB(22,22,32)
	slot.BorderSizePixel = 0
	slot.ZIndex = 52
	C(slot,5)
	S(slot, item and Color3.fromRGB(60,130,60) or Color3.fromRGB(50,50,70), 1)

	local slotLbl = Instance.new("TextLabel")
	slotLbl.Size = UDim2.new(1,0,0,18)
	slotLbl.BackgroundTransparency = 1
	slotLbl.Text = slotName
	slotLbl.TextColor3 = Color3.fromRGB(150,150,170)
	slotLbl.TextScaled = true
	slotLbl.Font = Enum.Font.Gotham
	slotLbl.ZIndex = 53
	slotLbl.Parent = slot

	local itemLbl = Instance.new("TextLabel")
	itemLbl.Size = UDim2.new(1,-4,0,38)
	itemLbl.Position = UDim2.new(0,2,0,18)
	itemLbl.BackgroundTransparency = 1
	itemLbl.Text = item and (item.name or "?") or "Empty"
	itemLbl.TextColor3 = item and Color3.fromRGB(220,220,120) or Color3.fromRGB(100,100,120)
	itemLbl.TextScaled = true
	itemLbl.TextWrapped = true
	itemLbl.Font = Enum.Font.Gotham
	itemLbl.ZIndex = 53
	itemLbl.Parent = slot

	if item then
		local unequipBtn = Instance.new("TextButton")
		unequipBtn.Size = UDim2.new(0,14,0,14)
		unequipBtn.Position = UDim2.new(1,-16,0,2)
		unequipBtn.BackgroundColor3 = Color3.fromRGB(180,50,50)
		unequipBtn.Text = "X"
		unequipBtn.TextSize = 10
		unequipBtn.Font = Enum.Font.GothamBold
		unequipBtn.TextColor3 = Color3.fromRGB(255,255,255)
		unequipBtn.BorderSizePixel = 0
		unequipBtn.ZIndex = 54
		unequipBtn.Parent = slot
		C(unequipBtn,3)
		unequipBtn.Activated:Connect(function()
			UnequipSlotRE:FireServer(slotName)
		end)
	end

	return slot
end

local function MakeBagTile(item, idx)
	local isLocked = item.locked == true
	local tile = Instance.new("TextButton")
	tile.Size = UDim2.new(0,88,0,106)
	tile.BackgroundColor3 = isLocked and Color3.fromRGB(28,22,12) or Color3.fromRGB(22,22,32)
	tile.BorderSizePixel = 0
	tile.Text = ""
	tile.LayoutOrder = idx
	tile.ZIndex = 52
	C(tile,6)
	S(tile, isLocked and Color3.fromRGB(200,160,30) or Color3.fromRGB(55,55,80), isLocked and 2 or 1)

	local nameLbl = Instance.new("TextLabel")
	nameLbl.Size = UDim2.new(1,-20,0,28)
	nameLbl.Position = UDim2.new(0,2,0,4)
	nameLbl.BackgroundTransparency = 1
	nameLbl.Text = item.name or "Item"
	nameLbl.TextColor3 = Color3.fromRGB(220,220,120)
	nameLbl.TextScaled = true
	nameLbl.TextWrapped = true
	nameLbl.Font = Enum.Font.GothamBold
	nameLbl.ZIndex = 53
	nameLbl.Parent = tile

	local lockBtn = Instance.new("TextButton")
	lockBtn.Size = UDim2.new(0,18,0,18)
	lockBtn.Position = UDim2.new(1,-20,0,2)
	lockBtn.BackgroundColor3 = isLocked and Color3.fromRGB(200,160,20) or Color3.fromRGB(50,50,70)
	lockBtn.Text = isLocked and "L" or "U"
	lockBtn.TextSize = 10
	lockBtn.Font = Enum.Font.GothamBold
	lockBtn.TextColor3 = Color3.fromRGB(255,255,255)
	lockBtn.BorderSizePixel = 0
	lockBtn.ZIndex = 55
	lockBtn.Parent = tile
	C(lockBtn,3)

	local slotLbl = Instance.new("TextLabel")
	slotLbl.Size = UDim2.new(1,-4,0,16)
	slotLbl.Position = UDim2.new(0,2,0,33)
	slotLbl.BackgroundTransparency = 1
	slotLbl.Text = SLOT_ICONS[item.slot] or ""
	slotLbl.TextColor3 = Color3.fromRGB(150,180,150)
	slotLbl.TextScaled = true
	slotLbl.Font = Enum.Font.Gotham
	slotLbl.ZIndex = 53
	slotLbl.Parent = tile

	local statStr = ""
	if item.attackBonus  and item.attackBonus  > 0 then statStr = "ATK +"..item.attackBonus end
	if item.defenseBonus and item.defenseBonus > 0 then
		statStr = statStr .. (statStr~="" and "  " or "") .. "DEF +"..item.defenseBonus
	end
	local statLbl = Instance.new("TextLabel")
	statLbl.Size = UDim2.new(1,-4,0,16)
	statLbl.Position = UDim2.new(0,2,0,50)
	statLbl.BackgroundTransparency = 1
	statLbl.Text = statStr
	statLbl.TextColor3 = Color3.fromRGB(150,220,150)
	statLbl.TextScaled = true
	statLbl.Font = Enum.Font.Gotham
	statLbl.ZIndex = 53
	statLbl.Parent = tile

	local sellVal = GetSellPrice(item)
	local priceLbl = Instance.new("TextLabel")
	priceLbl.Size = UDim2.new(1,-4,0,18)
	priceLbl.Position = UDim2.new(0,2,0,67)
	priceLbl.BackgroundTransparency = 1
	priceLbl.Text = "G "..sellVal
	priceLbl.TextColor3 = Color3.fromRGB(255,210,50)
	priceLbl.TextScaled = true
	priceLbl.Font = Enum.Font.GothamBold
	priceLbl.ZIndex = 53
	priceLbl.Parent = tile

	if isLocked then
		local lockLbl = Instance.new("TextLabel")
		lockLbl.Size = UDim2.new(1,-4,0,14)
		lockLbl.Position = UDim2.new(0,2,1,-16)
		lockLbl.BackgroundTransparency = 1
		lockLbl.Text = "LOCKED"
		lockLbl.TextColor3 = Color3.fromRGB(220,170,30)
		lockLbl.TextScaled = true
		lockLbl.Font = Enum.Font.GothamBold
		lockLbl.ZIndex = 53
		lockLbl.Parent = tile
	end

	local capturedUID    = item.uid
	local capturedSell   = sellVal
	local capturedLocked = isLocked

	lockBtn.MouseButton1Click:Connect(function()
		ToggleLockItemRE:FireServer(capturedUID)
		ClosePopup()
	end)

	tile.MouseButton1Click:Connect(function()
		if activeUID == capturedUID then
			ClosePopup()
			return
		end
		activeUID = capturedUID
		activeItemUID = capturedUID
		activeItemLocked = capturedLocked
		popupSellBtn.Text = capturedLocked and "Locked" or ("Sell  G"..capturedSell)
		popupSellBtn.BackgroundColor3 = capturedLocked and Color3.fromRGB(80,80,80) or Color3.fromRGB(140,75,10)
		local abs = tile.AbsolutePosition
		local screenW = screenGui.AbsoluteSize.X
		local popX = abs.X + tile.AbsoluteSize.X + 4
		if popX + 165 > screenW then popX = abs.X - 165 end
		popup.Position = UDim2.new(0, popX, 0, abs.Y)
		popup.Visible = true
	end)

	return tile
end

local function RenderInventory(invData)
	if not invData then return end
	local inv = Inventory.Deserialize(invData)

	for _, c in ipairs(equippedGrid:GetChildren()) do
		if c:IsA("Frame") then c:Destroy() end
	end
	for _, c in ipairs(bagScroll:GetChildren()) do
		if c:IsA("Frame") or c:IsA("TextButton") then c:Destroy() end
	end
	ClosePopup()

	local equipped = inv.equipped or {}
	for _, slotName in ipairs(SLOT_NAMES) do
		local slotFrame = MakeEquippedSlot(slotName, equipped[slotName])
		slotFrame.Parent = equippedGrid
	end

	local bag = inv.items or {}
	for i, item in ipairs(bag) do
		local tile = MakeBagTile(item, i)
		tile.Parent = bagScroll
	end
end

-- FIX: isOpen is now tracked via the Visible signal so that when the server
-- fires InventorySyncRE after a sell, the re-render actually runs and the
-- sold item's tile is removed from the UI.
InventorySyncRE.OnClientEvent:Connect(function(invData)
	currentInventory = invData
	if isOpen then RenderInventory(currentInventory) end
end)

sellAllBtn.MouseButton1Click:Connect(function()
	SellAllItemsRE:FireServer()
	ClosePopup()
end)

closeBtn.Activated:Connect(function()
	panel.Visible = false
	ClosePopup()
	local _ef = playerGui:FindFirstChild("UIEvents")
	local _cu = _ef and _ef:FindFirstChild("CloseUI")
	if _cu then _cu:Fire("InventoryUI") end
end)

-- FIX: isOpen correctly set true on open, false on close.
-- Previously isOpen was never set to true, so InventorySyncRE callbacks
-- after selling an item would store the new data but never re-render.
panel:GetPropertyChangedSignal("Visible"):Connect(function()
	if panel.Visible then
		isOpen = true
		if currentInventory then RenderInventory(currentInventory) end
	else
		isOpen = false
	end
end)
