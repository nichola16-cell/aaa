-- ShopUI.lua
local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local player    = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local Remotes   = ReplicatedStorage:WaitForChild("Remotes")

local OpenShopRF      = Remotes:WaitForChild("OpenShop")
local BuyItemRE       = Remotes:WaitForChild("BuyItem")
local ShopRefreshedRE = Remotes:WaitForChild("ShopRefreshed")
local ShopTimerRE     = Remotes:WaitForChild("ShopTimer")
local UpdateGoldRE    = Remotes:WaitForChild("UpdateGold")

local isOpen  = false
local goldAmt = 0
local lastStock = {}

local function C(p,r) local c=Instance.new("UICorner") c.CornerRadius=UDim.new(0,r or 8) c.Parent=p end
local function S(p,col,t) local s=Instance.new("UIStroke") s.Color=col or Color3.fromRGB(160,130,50) s.Thickness=t or 1.5 s.Parent=p end

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "ShopUI"
screenGui.ResetOnSpawn = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.DisplayOrder = 10
screenGui.Parent = playerGui

-- UIManager controls panel.Visible directly

local panel = Instance.new("Frame")
panel.Name = "ShopPanel"
panel.Size = UDim2.new(0, 520, 0, 480)
panel.Position = UDim2.new(0.5,-260,0,60)
panel.BackgroundColor3 = Color3.fromRGB(13,13,18)
panel.BorderSizePixel = 0
panel.Visible = false
panel.ZIndex = 50
panel.Parent = screenGui
C(panel,12)
S(panel,Color3.fromRGB(160,120,40),2)

local titleBar = Instance.new("Frame")
titleBar.Size = UDim2.new(1,0,0,46)
titleBar.BackgroundColor3 = Color3.fromRGB(22,18,6)
titleBar.BorderSizePixel = 0
titleBar.ZIndex = 51
titleBar.Parent = panel
C(titleBar,12)

local titleLabel = Instance.new("TextLabel")
titleLabel.Size = UDim2.new(0.45,0,1,0)
titleLabel.Position = UDim2.new(0,12,0,0)
titleLabel.BackgroundTransparency = 1
titleLabel.TextColor3 = Color3.fromRGB(255,220,80)
titleLabel.TextScaled = true
titleLabel.Font = Enum.Font.GothamBold
titleLabel.Text = "Shop"
titleLabel.TextXAlignment = Enum.TextXAlignment.Left
titleLabel.ZIndex = 52
titleLabel.Parent = titleBar

local goldLabel = Instance.new("TextLabel")
goldLabel.Size = UDim2.new(0.3,0,1,0)
goldLabel.Position = UDim2.new(0.55,0,0,0)
goldLabel.BackgroundTransparency = 1
goldLabel.TextColor3 = Color3.fromRGB(255,210,50)
goldLabel.TextScaled = true
goldLabel.Font = Enum.Font.GothamBold
goldLabel.Text = "G 0"
goldLabel.TextXAlignment = Enum.TextXAlignment.Right
goldLabel.ZIndex = 52
goldLabel.Parent = titleBar

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0,34,0,34)
closeBtn.Position = UDim2.new(1,-38,0,6)
closeBtn.BackgroundColor3 = Color3.fromRGB(180,50,50)
closeBtn.Text = "X"
closeBtn.TextSize = 14
closeBtn.Font = Enum.Font.GothamBold
closeBtn.TextColor3 = Color3.fromRGB(255,255,255)
closeBtn.BorderSizePixel = 0
closeBtn.ZIndex = 52
closeBtn.Parent = titleBar
C(closeBtn,5)

-- Refresh timer bar
local timerBar = Instance.new("Frame")
timerBar.Size = UDim2.new(1,-16,0,22)
timerBar.Position = UDim2.new(0,8,0,52)
timerBar.BackgroundColor3 = Color3.fromRGB(18,15,6)
timerBar.BorderSizePixel = 0
timerBar.ZIndex = 51
timerBar.Parent = panel
C(timerBar,5)
S(timerBar,Color3.fromRGB(100,70,10),1)

local timerFill = Instance.new("Frame")
timerFill.Name = "TimerFill"
timerFill.Size = UDim2.new(1,0,1,0)
timerFill.BackgroundColor3 = Color3.fromRGB(200,140,20)
timerFill.BorderSizePixel = 0
timerFill.ZIndex = 52
timerFill.Parent = timerBar
C(timerFill,5)

local timerLbl = Instance.new("TextLabel")
timerLbl.Size = UDim2.new(1,0,1,0)
timerLbl.BackgroundTransparency = 1
timerLbl.TextColor3 = Color3.fromRGB(255,255,255)
timerLbl.TextScaled = true
timerLbl.Font = Enum.Font.GothamBold
timerLbl.Text = "Refreshes in 5:00"
timerLbl.ZIndex = 53
timerLbl.Parent = timerBar

local gridScroll = Instance.new("ScrollingFrame")
gridScroll.Size = UDim2.new(1,-16,1,-82)
gridScroll.Position = UDim2.new(0,8,0,78)
gridScroll.BackgroundTransparency = 1
gridScroll.BorderSizePixel = 0
gridScroll.ScrollBarThickness = 5
gridScroll.CanvasSize = UDim2.new(0,0,0,0)
gridScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
gridScroll.ZIndex = 51
gridScroll.Parent = panel

local gridLayout = Instance.new("UIGridLayout")
gridLayout.CellSize = UDim2.new(0,114,0,130)
gridLayout.CellPadding = UDim2.new(0,8,0,8)
gridLayout.SortOrder = Enum.SortOrder.LayoutOrder
gridLayout.Parent = gridScroll

local gp = Instance.new("UIPadding") gp.PaddingTop=UDim.new(0,6) gp.PaddingLeft=UDim.new(0,4) gp.Parent=gridScroll

local function MakeItemCard(item, idx)
	local card = Instance.new("Frame")
	card.Size = UDim2.new(0,114,0,130)
	card.BackgroundColor3 = Color3.fromRGB(20,18,8)
	card.BorderSizePixel = 0
	card.LayoutOrder = idx
	card.ZIndex = 52
	C(card,8)
	S(card,Color3.fromRGB(130,100,30),1.5)

	local nameLbl = Instance.new("TextLabel")
	nameLbl.Size = UDim2.new(1,-6,0,34)
	nameLbl.Position = UDim2.new(0,3,0,4)
	nameLbl.BackgroundTransparency = 1
	nameLbl.TextColor3 = Color3.fromRGB(255,220,80)
	nameLbl.TextScaled = true
	nameLbl.Font = Enum.Font.GothamBold
	nameLbl.TextWrapped = true
	nameLbl.Text = item.name or "Item"
	nameLbl.ZIndex = 53
	nameLbl.Parent = card

	local statStr = ""
	if item.attackBonus  and item.attackBonus  > 0 then statStr = "ATK +"..item.attackBonus end
	if item.defenseBonus and item.defenseBonus > 0 then statStr = statStr..(statStr~="" and "  " or "").."DEF +"..item.defenseBonus end
	local statLbl = Instance.new("TextLabel")
	statLbl.Size = UDim2.new(1,-8,0,20)
	statLbl.Position = UDim2.new(0,4,0,40)
	statLbl.BackgroundTransparency = 1
	statLbl.TextColor3 = Color3.fromRGB(160,220,160)
	statLbl.TextScaled = true
	statLbl.Font = Enum.Font.Gotham
	statLbl.Text = statStr
	statLbl.ZIndex = 53
	statLbl.Parent = card

	local priceLbl = Instance.new("TextLabel")
	priceLbl.Size = UDim2.new(1,-8,0,22)
	priceLbl.Position = UDim2.new(0,4,0,63)
	priceLbl.BackgroundTransparency = 1
	priceLbl.TextColor3 = Color3.fromRGB(255,210,50)
	priceLbl.TextScaled = true
	priceLbl.Font = Enum.Font.GothamBold
	priceLbl.Text = "G "..(item.price or 0)
	priceLbl.ZIndex = 53
	priceLbl.Parent = card

	local canAfford = goldAmt >= (item.price or 0)
	local buyBtn = Instance.new("TextButton")
	buyBtn.Size = UDim2.new(1,-8,0,30)
	buyBtn.Position = UDim2.new(0,4,1,-34)
	buyBtn.BackgroundColor3 = canAfford and Color3.fromRGB(35,130,35) or Color3.fromRGB(70,70,70)
	buyBtn.TextColor3 = Color3.fromRGB(255,255,255)
	buyBtn.TextScaled = true
	buyBtn.Font = Enum.Font.GothamBold
	buyBtn.Text = canAfford and "Buy" or "Need more G"
	buyBtn.BorderSizePixel = 0
	buyBtn.ZIndex = 53
	buyBtn.Parent = card
	C(buyBtn,6)

	local capturedIndex = item.shopIndex or idx
	local capturedPrice = item.price or 0
	buyBtn.MouseButton1Click:Connect(function()
		if goldAmt < capturedPrice then return end
		BuyItemRE:FireServer(capturedIndex)
	end)
	return card
end

local function PopulateShop(stock)
	lastStock = stock or {}
	for _, ch in ipairs(gridScroll:GetChildren()) do if ch:IsA("Frame") then ch:Destroy() end end
	for i, item in ipairs(lastStock) do
		MakeItemCard(item,i).Parent = gridScroll
	end
end

local function OpenShop()
	local ok, stock = pcall(function() return OpenShopRF:InvokeServer() end)
	if ok and stock then PopulateShop(stock) end
	panel.Visible = true
	isOpen = true
end

closeBtn.Activated:Connect(function()
	isOpen = false
	panel.Visible = false
	do
		local _ef = playerGui:FindFirstChild("UIEvents")
		local _cu = _ef and _ef:FindFirstChild("CloseUI")
		if _cu then _cu:Fire("ShopUI") end
	end
end)

UpdateGoldRE.OnClientEvent:Connect(function(gold)
	goldAmt = gold or 0
	goldLabel.Text = "G "..goldAmt
	if isOpen then PopulateShop(lastStock) end
end)

ShopRefreshedRE.OnClientEvent:Connect(function(stock)
	if stock then PopulateShop(stock) end
	-- Reset timer bar to full on refresh
	timerFill.Size = UDim2.new(1,0,1,0)
	timerLbl.Text = "Refreshes in 5:00"
end)

-- Trigger stock load when UIManager makes panel visible
panel:GetPropertyChangedSignal("Visible"):Connect(function()
	if panel.Visible then
		OpenShop()
	end
end)

ShopTimerRE.OnClientEvent:Connect(function(secondsLeft)
	local INTERVAL = 300 -- 5 minutes
	local pct = math.clamp(secondsLeft / INTERVAL, 0, 1)
	timerFill.Size = UDim2.new(pct, 0, 1, 0)
	-- Color shifts: green->yellow->orange->red
	if pct > 0.5 then
		timerFill.BackgroundColor3 = Color3.fromRGB(60, 180, 60)
	elseif pct > 0.25 then
		timerFill.BackgroundColor3 = Color3.fromRGB(200, 160, 20)
	else
		timerFill.BackgroundColor3 = Color3.fromRGB(210, 60, 30)
	end
	local mins = math.floor(secondsLeft / 60)
	local secs = secondsLeft % 60
	timerLbl.Text = string.format("Refreshes in %d:%02d", mins, secs)
end)



