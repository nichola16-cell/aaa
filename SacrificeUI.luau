-- SacrificeUI.lua
-- Gold Sacrifice interface
-- Place as LocalScript in StarterPlayer > StarterPlayerScripts > UiControllers

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local player    = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local Remotes   = ReplicatedStorage:WaitForChild("Remotes")

local SacrificeGoldRE = Remotes:WaitForChild("SacrificeGold")
local SacrificeSyncRE = Remotes:WaitForChild("SacrificeSync")
local UpdateGoldRE    = Remotes:WaitForChild("UpdateGold")

local currentGold  = 0
local currentSacHP = 0
local GOLD_PER_HP  = 1000

local function C(p,r) local c=Instance.new("UICorner") c.CornerRadius=UDim.new(0,r or 8) c.Parent=p end
local function S(p,col,t) local s=Instance.new("UIStroke") s.Color=col s.Thickness=t or 1.5 s.Parent=p return s end

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "SacrificeUI"
screenGui.ResetOnSpawn = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.DisplayOrder = 10
screenGui.Parent = playerGui

-- -- MAIN PANEL ----------------------------------------------
local panel = Instance.new("Frame")
panel.Name = "SacrificePanel"
panel.Size = UDim2.new(0,420,0,520)   -- slightly taller to fit extra stat row
panel.Position = UDim2.new(0.5,-210,0,60)
panel.BackgroundColor3 = Color3.fromRGB(10,6,16)
panel.BorderSizePixel = 0
panel.Visible = false
panel.ZIndex = 50
panel.Parent = screenGui
C(panel,14)
S(panel,Color3.fromRGB(160,30,30),2)

-- Title bar
local titleBar = Instance.new("Frame")
titleBar.Size = UDim2.new(1,0,0,50)
titleBar.BackgroundColor3 = Color3.fromRGB(40,8,8)
titleBar.BorderSizePixel = 0
titleBar.ZIndex = 51
titleBar.Parent = panel
C(titleBar,14)

local titleLabel = Instance.new("TextLabel")
titleLabel.Size = UDim2.new(1,-50,1,0)
titleLabel.Position = UDim2.new(0,14,0,0)
titleLabel.BackgroundTransparency = 1
titleLabel.TextColor3 = Color3.fromRGB(255,80,80)
titleLabel.TextScaled = true
titleLabel.Font = Enum.Font.GothamBold
titleLabel.Text = "Gold Sacrifice"
titleLabel.TextXAlignment = Enum.TextXAlignment.Left
titleLabel.ZIndex = 52
titleLabel.Parent = titleBar

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0,34,0,34)
closeBtn.Position = UDim2.new(1,-40,0,8)
closeBtn.BackgroundColor3 = Color3.fromRGB(180,40,40)
closeBtn.Text = "X"
closeBtn.TextSize = 14
closeBtn.Font = Enum.Font.GothamBold
closeBtn.TextColor3 = Color3.fromRGB(255,255,255)
closeBtn.BorderSizePixel = 0
closeBtn.ZIndex = 52
closeBtn.Parent = titleBar
C(closeBtn,5)

-- Lore box (UPDATED wording)
local loreBox = Instance.new("Frame")
loreBox.Size = UDim2.new(1,-20,0,70)
loreBox.Position = UDim2.new(0,10,0,58)
loreBox.BackgroundColor3 = Color3.fromRGB(22,8,8)
loreBox.BorderSizePixel = 0
loreBox.ZIndex = 51
loreBox.Parent = panel
C(loreBox,8)
S(loreBox,Color3.fromRGB(100,20,20),1)

local loreLabel = Instance.new("TextLabel")
loreLabel.Size = UDim2.new(1,-16,1,0)
loreLabel.Position = UDim2.new(0,8,0,0)
loreLabel.BackgroundTransparency = 1
loreLabel.TextColor3 = Color3.fromRGB(220,160,160)
loreLabel.TextScaled = true
loreLabel.Font = Enum.Font.Gotham
-- UPDATED: reflects all three bonuses
loreLabel.Text = "Feed your gold to the darkness for permanent power.\nEvery 1,000G grants +1 Max HP, +1 Attack & +1 Defense.\nBonuses are permanent — even death cannot take them."
loreLabel.TextWrapped = true
loreLabel.ZIndex = 52
loreLabel.Parent = loreBox

-- Stats row (UPDATED: 4 stats — Gold, HP, ATK, DEF)
local statsBox = Instance.new("Frame")
statsBox.Size = UDim2.new(1,-20,0,64)
statsBox.Position = UDim2.new(0,10,0,136)
statsBox.BackgroundColor3 = Color3.fromRGB(18,8,8)
statsBox.BorderSizePixel = 0
statsBox.ZIndex = 51
statsBox.Parent = panel
C(statsBox,8)
S(statsBox,Color3.fromRGB(80,20,20),1)

local function StatLbl(text, xPos, w, color)
	local f = Instance.new("Frame")
	f.Size = UDim2.new(0, w or 95, 1, 0)
	f.Position = UDim2.new(0, xPos, 0, 0)
	f.BackgroundTransparency = 1
	f.ZIndex = 52
	f.Parent = statsBox
	local l = Instance.new("TextLabel")
	l.Size = UDim2.new(1,0,1,0)
	l.BackgroundTransparency = 1
	l.TextColor3 = color
	l.TextScaled = true
	l.Font = Enum.Font.GothamBold
	l.Text = text
	l.ZIndex = 53
	l.Parent = f
	return l
end

local goldStatLbl = StatLbl("G  0",     4,   95, Color3.fromRGB(255,210,30))
local hpBonusLbl  = StatLbl("+0 HP",    102, 90, Color3.fromRGB(100,255,100))
local atkBonusLbl = StatLbl("+0 ATK",   196, 90, Color3.fromRGB(255,140,80))
local defBonusLbl = StatLbl("+0 DEF",   290, 90, Color3.fromRGB(80,180,255))

-- Amount input area
local inputSection = Instance.new("Frame")
inputSection.Size = UDim2.new(1,-20,0,90)
inputSection.Position = UDim2.new(0,10,0,210)
inputSection.BackgroundColor3 = Color3.fromRGB(16,8,8)
inputSection.BorderSizePixel = 0
inputSection.ZIndex = 51
inputSection.Parent = panel
C(inputSection,8)
S(inputSection,Color3.fromRGB(100,20,20),1)

local inputHdr = Instance.new("TextLabel")
inputHdr.Size = UDim2.new(1,0,0,22)
inputHdr.Position = UDim2.new(0,0,0,4)
inputHdr.BackgroundTransparency = 1
inputHdr.TextColor3 = Color3.fromRGB(180,120,120)
inputHdr.TextScaled = true
inputHdr.Font = Enum.Font.GothamBold
inputHdr.Text = "Enter amount to sacrifice"
inputHdr.ZIndex = 52
inputHdr.Parent = inputSection

local inputBox = Instance.new("TextBox")
inputBox.Size = UDim2.new(0.6,-6,0,38)
inputBox.Position = UDim2.new(0,6,0,30)
inputBox.BackgroundColor3 = Color3.fromRGB(28,10,10)
inputBox.BorderSizePixel = 0
inputBox.TextColor3 = Color3.fromRGB(255,255,255)
inputBox.PlaceholderText = "e.g. 5000"
inputBox.PlaceholderColor3 = Color3.fromRGB(100,80,80)
inputBox.TextScaled = true
inputBox.Font = Enum.Font.GothamBold
inputBox.Text = ""
inputBox.ClearTextOnFocus = true
inputBox.ZIndex = 52
inputBox.Parent = inputSection
C(inputBox,6)
S(inputBox,Color3.fromRGB(140,30,30),1.5)

-- Preview section
local previewBox = Instance.new("Frame")
previewBox.Size = UDim2.new(1,-20,0,60)
previewBox.Position = UDim2.new(0,10,0,310)
previewBox.BackgroundColor3 = Color3.fromRGB(8,20,8)
previewBox.BorderSizePixel = 0
previewBox.ZIndex = 51
previewBox.Parent = panel
C(previewBox,8)
local previewStroke = S(previewBox,Color3.fromRGB(30,100,30),1.5)

local previewLabel = Instance.new("TextLabel")
previewLabel.Size = UDim2.new(1,-16,1,0)
previewLabel.Position = UDim2.new(0,8,0,0)
previewLabel.BackgroundTransparency = 1
previewLabel.TextColor3 = Color3.fromRGB(100,220,100)
previewLabel.TextScaled = true
previewLabel.Font = Enum.Font.GothamBold
previewLabel.Text = "Enter an amount to preview"
previewLabel.ZIndex = 52
previewLabel.Parent = previewBox

-- Confirm button
local confirmBtn = Instance.new("TextButton")
confirmBtn.Size = UDim2.new(1,-20,0,52)
confirmBtn.Position = UDim2.new(0,10,0,380)
confirmBtn.BackgroundColor3 = Color3.fromRGB(160,20,20)
confirmBtn.Text = "SACRIFICE"
confirmBtn.TextSize = 20
confirmBtn.Font = Enum.Font.GothamBold
confirmBtn.TextColor3 = Color3.fromRGB(255,200,200)
confirmBtn.BorderSizePixel = 0
confirmBtn.ZIndex = 51
confirmBtn.Parent = panel
C(confirmBtn,10)
S(confirmBtn,Color3.fromRGB(255,60,60),2)

-- Result notification
local resultLbl = Instance.new("TextLabel")
resultLbl.Size = UDim2.new(1,-20,0,40)
resultLbl.Position = UDim2.new(0,10,0,438)
resultLbl.BackgroundTransparency = 1
resultLbl.TextColor3 = Color3.fromRGB(100,255,100)
resultLbl.TextScaled = true
resultLbl.TextWrapped = true
resultLbl.Font = Enum.Font.GothamBold
resultLbl.Text = ""
resultLbl.ZIndex = 51
resultLbl.Parent = panel

-- -- CONFIRM DIALOG ------------------------------------------
local confirmDialog = Instance.new("Frame")
confirmDialog.Name = "ConfirmDialog"
confirmDialog.Size = UDim2.new(0,360,0,190)
confirmDialog.Position = UDim2.new(0.5,-180,0.5,-95)
confirmDialog.BackgroundColor3 = Color3.fromRGB(12,8,8)
confirmDialog.BorderSizePixel = 0
confirmDialog.Visible = false
confirmDialog.ZIndex = 80
confirmDialog.Parent = screenGui
C(confirmDialog,12)
S(confirmDialog,Color3.fromRGB(200,40,40),2.5)

local cdTitle = Instance.new("TextLabel")
cdTitle.Size = UDim2.new(1,0,0,36)
cdTitle.Position = UDim2.new(0,0,0,10)
cdTitle.BackgroundTransparency = 1
cdTitle.TextColor3 = Color3.fromRGB(255,80,80)
cdTitle.TextScaled = true
cdTitle.Font = Enum.Font.GothamBold
cdTitle.Text = "Confirm Sacrifice"
cdTitle.ZIndex = 81
cdTitle.Parent = confirmDialog

local cdMsg = Instance.new("TextLabel")
cdMsg.Size = UDim2.new(1,-20,0,70)
cdMsg.Position = UDim2.new(0,10,0,48)
cdMsg.BackgroundTransparency = 1
cdMsg.TextColor3 = Color3.fromRGB(220,180,180)
cdMsg.TextScaled = true
cdMsg.Font = Enum.Font.Gotham
cdMsg.Text = ""
cdMsg.TextWrapped = true
cdMsg.ZIndex = 81
cdMsg.Parent = confirmDialog

local cdYes = Instance.new("TextButton")
cdYes.Size = UDim2.new(0,140,0,40)
cdYes.Position = UDim2.new(0,14,1,-54)
cdYes.BackgroundColor3 = Color3.fromRGB(150,20,20)
cdYes.Text = "Yes, Sacrifice"
cdYes.TextSize = 14
cdYes.Font = Enum.Font.GothamBold
cdYes.TextColor3 = Color3.fromRGB(255,200,200)
cdYes.BorderSizePixel = 0
cdYes.ZIndex = 82
cdYes.Parent = confirmDialog
C(cdYes,6)

local cdNo = Instance.new("TextButton")
cdNo.Size = UDim2.new(0,140,0,40)
cdNo.Position = UDim2.new(1,-154,1,-54)
cdNo.BackgroundColor3 = Color3.fromRGB(40,40,50)
cdNo.Text = "Cancel"
cdNo.TextSize = 14
cdNo.Font = Enum.Font.GothamBold
cdNo.TextColor3 = Color3.fromRGB(200,200,200)
cdNo.BorderSizePixel = 0
cdNo.ZIndex = 82
cdNo.Parent = confirmDialog
C(cdNo,6)

-- Quick buttons (defined after previewBox exists)
local function MakeQuickBtn(label, xOff, pct)
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(0,52,0,28)
	b.Position = UDim2.new(0.62, xOff, 0, 32)
	b.BackgroundColor3 = Color3.fromRGB(60,15,15)
	b.Text = label
	b.TextSize = 12
	b.Font = Enum.Font.GothamBold
	b.TextColor3 = Color3.fromRGB(255,180,180)
	b.BorderSizePixel = 0
	b.ZIndex = 52
	b.Parent = inputSection
	C(b,5) S(b,Color3.fromRGB(120,30,30),1)
	return b
end

-- -- LOGIC ---------------------------------------------------
local pendingAmount = 0

local function UpdatePreview()
	local raw     = tonumber(inputBox.Text) or 0
	raw = math.floor(raw)
	local capped  = math.min(raw, currentGold)
	local rounded = math.floor(capped / 1000) * 1000
	local gain    = math.floor(rounded / 1000)

	if rounded <= 0 then
		previewLabel.Text = "Enter an amount to preview"
		previewLabel.TextColor3 = Color3.fromRGB(140,140,160)
		previewStroke.Color = Color3.fromRGB(50,50,70)
		confirmBtn.BackgroundColor3 = Color3.fromRGB(60,60,70)
		confirmBtn.Text = "SACRIFICE"
		pendingAmount = 0
	else
		-- UPDATED preview text shows all 3 bonuses
		previewLabel.Text = string.format(
			"Sacrifice %sG  ?  +%d HP  +%d ATK  +%d DEF",
			tostring(rounded), gain, gain, gain)
		previewLabel.TextColor3 = Color3.fromRGB(100,255,100)
		previewStroke.Color = Color3.fromRGB(30,160,30)
		confirmBtn.BackgroundColor3 = Color3.fromRGB(160,20,20)
		confirmBtn.Text = "SACRIFICE  "..tostring(rounded).."G"
		pendingAmount = rounded
	end
end

local q25 = MakeQuickBtn("25%", 2,   0.25)
local q50 = MakeQuickBtn("50%", 58,  0.50)
local qmax = MakeQuickBtn("MAX", 114, 1.0)

q25.MouseButton1Click:Connect(function()
	local amt = math.floor(math.floor(currentGold*0.25)/1000)*1000
	if amt < 1000 then amt = 1000 end
	inputBox.Text = tostring(math.min(amt, currentGold))
	UpdatePreview()
end)
q50.MouseButton1Click:Connect(function()
	local amt = math.floor(math.floor(currentGold*0.50)/1000)*1000
	if amt < 1000 then amt = 1000 end
	inputBox.Text = tostring(math.min(amt, currentGold))
	UpdatePreview()
end)
qmax.MouseButton1Click:Connect(function()
	local amt = math.floor(currentGold/1000)*1000
	if amt < 1000 then amt = 1000 end
	inputBox.Text = tostring(math.min(amt, currentGold))
	UpdatePreview()
end)

inputBox:GetPropertyChangedSignal("Text"):Connect(UpdatePreview)

confirmBtn.MouseButton1Click:Connect(function()
	if pendingAmount < 1000 then return end
	local gain = math.floor(pendingAmount / 1000)
	-- UPDATED confirm dialog text shows all 3 bonuses
	cdMsg.Text = string.format(
		"Sacrifice %sG for +%d Max HP, +%d Attack & +%d Defense?\n\nThis cannot be undone.",
		tostring(pendingAmount), gain, gain, gain)
	confirmDialog.Visible = true
end)

cdYes.MouseButton1Click:Connect(function()
	confirmDialog.Visible = false
	if pendingAmount >= 1000 then
		SacrificeGoldRE:FireServer(pendingAmount)
		confirmBtn.Text = "Sacrificing..."
		confirmBtn.BackgroundColor3 = Color3.fromRGB(80,80,80)
		inputBox.Text = ""
		pendingAmount = 0
	end
end)

cdNo.MouseButton1Click:Connect(function()
	confirmDialog.Visible = false
end)

closeBtn.Activated:Connect(function()
	panel.Visible = false
	confirmDialog.Visible = false
	local ef = playerGui:FindFirstChild("UIEvents")
	local cu = ef and ef:FindFirstChild("CloseUI")
	if cu then cu:Fire("SacrificeUI") end
end)

-- Server sync — UPDATED to show HP/ATK/DEF in stats row and result label
SacrificeSyncRE.OnClientEvent:Connect(function(data)
	if data.error then
		resultLbl.Text = data.error
		resultLbl.TextColor3 = Color3.fromRGB(255,100,100)
		confirmBtn.BackgroundColor3 = Color3.fromRGB(160,20,20)
		confirmBtn.Text = "SACRIFICE"
		return
	end
	currentSacHP = data.sacrificedHP or 0
	hpBonusLbl.Text  = "+"..currentSacHP.." HP"
	atkBonusLbl.Text = "+"..currentSacHP.." ATK"  -- 1:1 with HP
	defBonusLbl.Text = "+"..currentSacHP.." DEF"

	if data.hpGained and data.hpGained > 0 then
		resultLbl.Text = string.format(
			"Sacrificed %sG  ?  +%d HP  +%d ATK  +%d DEF!",
			tostring(data.goldSpent or 0), data.hpGained, data.hpGained, data.hpGained)
		resultLbl.TextColor3 = Color3.fromRGB(100,255,100)
		confirmBtn.BackgroundColor3 = Color3.fromRGB(160,20,20)
		confirmBtn.Text = "SACRIFICE"
	end
	if data.currentGold then
		currentGold = data.currentGold
		goldStatLbl.Text = "G  "..currentGold
	end
	UpdatePreview()
end)

UpdateGoldRE.OnClientEvent:Connect(function(gold)
	currentGold = gold or 0
	goldStatLbl.Text = "G  "..currentGold
	UpdatePreview()
end)

panel:GetPropertyChangedSignal("Visible"):Connect(function()
	if panel.Visible then
		UpdatePreview()
	else
		confirmDialog.Visible = false
	end
end)

-- UIManager open listener
task.spawn(function()
	local uiEvents = playerGui:WaitForChild("UIEvents", 10)
	if not uiEvents then return end
	local openUI = uiEvents:WaitForChild("OpenUI", 10)
	if not openUI then return end
	openUI.Event:Connect(function(uiName)
		if uiName == "SacrificeUI" then panel.Visible = true end
	end)
end)
