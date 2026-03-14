-- RollUI.lua  -- Reworked gacha roll interface

local Players       = game:GetService("Players")
local TweenService  = game:GetService("TweenService")
local RunService    = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local player    = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local Remotes   = ReplicatedStorage:WaitForChild("Remotes")

local RollNPCRE    = Remotes:WaitForChild("RollNPC")
local PartySyncRE  = Remotes:WaitForChild("PartySync")
local UpdateGoldRE = Remotes:WaitForChild("UpdateGold")

local currentGold = 0
local isOpen      = false
local isRolling   = false

local function C(p,r) local c=Instance.new("UICorner") c.CornerRadius=UDim.new(0,r or 8) c.Parent=p end
local function S(p,col,t) local s=Instance.new("UIStroke") s.Color=col s.Thickness=t or 2 s.Parent=p return s end
local function Lbl(parent,text,size,font,color,zIndex)
	local l=Instance.new("TextLabel") l.BackgroundTransparency=1 l.Text=text
	l.TextScaled=true l.Font=font or Enum.Font.Gotham l.TextColor3=color or Color3.new(1,1,1)
	l.ZIndex=zIndex or 52 l.Parent=parent l.Size=size return l
end

-- -- RARITY -----------------------------------------------------
local RARITIES = {
	{ name="Common",    minScore=0,   color=Color3.fromRGB(170,170,170), glow=Color3.fromRGB(100,100,100),  stars=1, bg=Color3.fromRGB(28,28,28) },
	{ name="Uncommon",  minScore=550, color=Color3.fromRGB(60,210,60),   glow=Color3.fromRGB(30,140,30),    stars=2, bg=Color3.fromRGB(10,30,10) },
	{ name="Rare",      minScore=750, color=Color3.fromRGB(50,130,255),  glow=Color3.fromRGB(20,70,200),    stars=3, bg=Color3.fromRGB(8,14,36)  },
	{ name="Epic",      minScore=900, color=Color3.fromRGB(180,50,255),  glow=Color3.fromRGB(110,10,210),   stars=4, bg=Color3.fromRGB(20,8,36)  },
	{ name="Legendary", minScore=980, color=Color3.fromRGB(255,200,20),  glow=Color3.fromRGB(220,130,0),    stars=5, bg=Color3.fromRGB(30,22,4)  },
}
local CLASS_COLORS = { Swordsman=Color3.fromRGB(220,80,80), Archer=Color3.fromRGB(60,200,60), Mage=Color3.fromRGB(80,120,240), Tank=Color3.fromRGB(210,165,30) }
local CLASS_ICONS  = { Swordsman="S", Archer="A", Mage="M", Tank="T" }
local CLASS_DESC   = { Swordsman="High damage dealer", Archer="Bonus vs flying", Mage="AOE attacks", Tank="Absorbs damage" }

local function GetRarity(npcData)
	local score = npcData.statRoll or 0
	local r = RARITIES[1]
	for _,t in ipairs(RARITIES) do if score >= t.minScore then r=t end end
	return r
end

-- -- SCREEN GUI -------------------------------------------------
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "RollUI"
screenGui.ResetOnSpawn = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.DisplayOrder = 15
screenGui.Parent = playerGui

-- UIManager controls panel.Visible directly

-- -- MAIN PANEL (narrower, taller) ------------------------------
local panel = Instance.new("Frame")
panel.Size     = UDim2.new(0,380,0,580)
panel.Position = UDim2.new(0.5,-190,0,58)
panel.BackgroundColor3 = Color3.fromRGB(9,7,16)
panel.BorderSizePixel  = 0
panel.Visible = false
panel.ZIndex  = 50
panel.Parent  = screenGui
C(panel,16)
local panelStroke = S(panel, Color3.fromRGB(80,35,150), 2)

-- Title bar
local titleBar = Instance.new("Frame")
titleBar.Size  = UDim2.new(1,0,0,48)
titleBar.BackgroundColor3 = Color3.fromRGB(18,10,36)
titleBar.BorderSizePixel  = 0
titleBar.ZIndex = 51
titleBar.Parent = panel
C(titleBar,16)

Lbl(titleBar,"NPC Roll",UDim2.new(1,-50,1,0),Enum.Font.GothamBold,Color3.fromRGB(210,170,255),52).Position=UDim2.new(0,14,0,0)
local titleL = titleBar:FindFirstChildWhichIsA("TextLabel")
titleL.TextXAlignment = Enum.TextXAlignment.Left

local closeBtn = Instance.new("TextButton")
closeBtn.Size  = UDim2.new(0,32,0,32)
closeBtn.Position = UDim2.new(1,-38,0,8)
closeBtn.BackgroundColor3 = Color3.fromRGB(180,40,40)
closeBtn.Text  = "X" closeBtn.TextSize=13 closeBtn.Font=Enum.Font.GothamBold
closeBtn.TextColor3=Color3.new(1,1,1) closeBtn.BorderSizePixel=0 closeBtn.ZIndex=52 closeBtn.Parent=titleBar
C(closeBtn,5)

-- Gold bar
local goldBar = Instance.new("Frame")
goldBar.Size  = UDim2.new(1,-20,0,30)
goldBar.Position = UDim2.new(0,10,0,52)
goldBar.BackgroundColor3 = Color3.fromRGB(20,16,6)
goldBar.BorderSizePixel  = 0
goldBar.ZIndex = 51
goldBar.Parent = panel
C(goldBar,8) S(goldBar,Color3.fromRGB(180,140,20),1.5)

local goldLabel = Lbl(goldBar,"G  0",UDim2.new(1,0,1,0),Enum.Font.GothamBold,Color3.fromRGB(255,210,30),52)

-- -- CARD AREA -------------------------------------------------
local cardArea = Instance.new("Frame")
cardArea.Name  = "CardArea"
cardArea.Size  = UDim2.new(1,-20,0,280)
cardArea.Position = UDim2.new(0,10,0,88)
cardArea.BackgroundColor3 = Color3.fromRGB(12,9,22)
cardArea.BorderSizePixel  = 0
cardArea.ZIndex = 51
cardArea.Parent = panel
C(cardArea,14)
S(cardArea, Color3.fromRGB(45,28,80), 1)

-- Placeholder
local placeholderLbl = Lbl(cardArea,"Roll to summon\nyour NPC",UDim2.new(1,0,1,0),Enum.Font.GothamBold,Color3.fromRGB(70,55,100),52)

-- Spinner
local spinFrame = Instance.new("Frame")
spinFrame.Size  = UDim2.new(0,60,0,60)
spinFrame.Position = UDim2.new(0.5,-30,0.5,-30)
spinFrame.BackgroundTransparency = 1
spinFrame.BorderSizePixel = 0
spinFrame.Visible = false
spinFrame.ZIndex  = 60
spinFrame.Parent  = cardArea

for i=1,3 do
	local dot = Instance.new("Frame")
	dot.Size  = UDim2.new(0,12,0,12)
	dot.Position = UDim2.new(0.5,-6,0,-6)
	dot.BackgroundColor3 = Color3.fromRGB(140+i*30, 50+i*20, 220+i*10)
	dot.BorderSizePixel = 0
	dot.ZIndex = 61
	dot.Parent = spinFrame
	C(dot,6)
	local inner = Instance.new("Frame")
	inner.Size = UDim2.new(1,0,1,0)
	inner.BackgroundTransparency = 1
	inner.ZIndex = 61
	inner.Rotation = (i-1)*120
	inner.Parent  = spinFrame
	dot.Parent = inner
end

-- Result card (hidden until roll)
local resultCard = Instance.new("Frame")
resultCard.Name  = "ResultCard"
resultCard.Size  = UDim2.new(1,-20,1,-20)
resultCard.Position = UDim2.new(0,10,0,10)
resultCard.BackgroundColor3 = Color3.fromRGB(18,14,30)
resultCard.BorderSizePixel  = 0
resultCard.Visible = false
resultCard.ZIndex  = 52
resultCard.Parent  = cardArea
C(resultCard,12)
local resultStroke = S(resultCard, Color3.fromRGB(80,35,150), 2)

-- Rarity banner (full-width top strip)
local rarityBanner = Instance.new("Frame")
rarityBanner.Size  = UDim2.new(1,0,0,32)
rarityBanner.BackgroundColor3 = Color3.fromRGB(30,20,50)
rarityBanner.BorderSizePixel  = 0
rarityBanner.ZIndex = 53
rarityBanner.Parent = resultCard
C(rarityBanner,10)

local rarityLbl = Lbl(rarityBanner,"COMMON  *",UDim2.new(1,0,1,0),Enum.Font.GothamBold,Color3.new(1,1,1),54)

-- Class circle (left-center)
local circleFrame = Instance.new("Frame")
circleFrame.Size  = UDim2.new(0,80,0,80)
circleFrame.Position = UDim2.new(0,20,0,40)
circleFrame.BackgroundColor3 = Color3.fromRGB(40,25,70)
circleFrame.BorderSizePixel  = 0
circleFrame.ZIndex = 53
circleFrame.Parent = resultCard
C(circleFrame,40)
local circleStroke = S(circleFrame, Color3.fromRGB(120,60,200), 3)

local classIconLbl = Lbl(circleFrame,"?",UDim2.new(1,0,1,0),Enum.Font.GothamBold,Color3.new(1,1,1),54)

-- Right side text
local nameL = Lbl(resultCard,"",UDim2.new(0,190,0,28),Enum.Font.GothamBold,Color3.new(1,1,1),53)
nameL.Position = UDim2.new(0,114,0,40)
nameL.TextXAlignment = Enum.TextXAlignment.Left

local starsL = Lbl(resultCard,"*",UDim2.new(0,190,0,22),Enum.Font.GothamBold,Color3.fromRGB(255,200,20),53)
starsL.Position = UDim2.new(0,114,0,72)
starsL.TextXAlignment = Enum.TextXAlignment.Left

local statsL = Lbl(resultCard,"",UDim2.new(0,190,0,18),Enum.Font.Gotham,Color3.fromRGB(140,180,220),53)
statsL.Position = UDim2.new(0,114,0,100)
statsL.TextXAlignment = Enum.TextXAlignment.Left

local descL = Lbl(resultCard,"",UDim2.new(1,-20,0,16),Enum.Font.Gotham,Color3.fromRGB(120,120,145),53)
descL.Position = UDim2.new(0,10,1,-28)
descL.TextXAlignment = Enum.TextXAlignment.Left

-- Particle layer
local particleLayer = Instance.new("Frame")
particleLayer.Size = UDim2.new(1,0,1,0)
particleLayer.BackgroundTransparency = 1
particleLayer.BorderSizePixel = 0
particleLayer.ZIndex = 70
particleLayer.Parent = cardArea

-- -- HISTORY CHIPS ---------------------------------------------
local histBar = Instance.new("Frame")
histBar.Size  = UDim2.new(1,-20,0,24)
histBar.Position = UDim2.new(0,10,0,374)
histBar.BackgroundTransparency = 1
histBar.ZIndex = 51
histBar.Parent = panel

local histLayout = Instance.new("UIListLayout")
histLayout.FillDirection = Enum.FillDirection.Horizontal
histLayout.Padding = UDim.new(0,4)
histLayout.VerticalAlignment = Enum.VerticalAlignment.Center
histLayout.Parent = histBar

local rollHistory = {}
local function UpdateHistoryChips()
	for _,c in ipairs(histBar:GetChildren()) do if c:IsA("Frame") then c:Destroy() end end
	for i,entry in ipairs(rollHistory) do
		local chip = Instance.new("Frame")
		chip.Size  = UDim2.new(0,48,0,20)
		chip.BackgroundColor3 = entry.color
		chip.BackgroundTransparency = 0.4
		chip.BorderSizePixel = 0
		chip.LayoutOrder = i
		chip.ZIndex = 52
		chip.Parent = histBar
		C(chip,5) S(chip,entry.color,1)
		local l = Lbl(chip,entry.name:sub(1,3):upper(),UDim2.new(1,0,1,0),Enum.Font.GothamBold,Color3.new(1,1,1),53)
	end
end

-- -- ROLL BUTTON -----------------------------------------------
local rollBtn = Instance.new("TextButton")
rollBtn.Size  = UDim2.new(1,-20,0,52)
rollBtn.Position = UDim2.new(0,10,0,404)
rollBtn.BackgroundColor3 = Color3.fromRGB(100,35,180)
rollBtn.Text  = "ROLL  —  50 Gold"
rollBtn.TextSize = 18
rollBtn.Font  = Enum.Font.GothamBold
rollBtn.TextColor3 = Color3.new(1,1,1)
rollBtn.BorderSizePixel = 0
rollBtn.ZIndex = 51
rollBtn.Parent = panel
C(rollBtn,10)
local rollStroke = S(rollBtn, Color3.fromRGB(160,70,255), 2)

-- Rarity legend strip
local legendFrame = Instance.new("Frame")
legendFrame.Size  = UDim2.new(1,-20,0,40)
legendFrame.Position = UDim2.new(0,10,0,462)
legendFrame.BackgroundColor3 = Color3.fromRGB(14,10,24)
legendFrame.BorderSizePixel  = 0
legendFrame.ZIndex = 51
legendFrame.Parent = panel
C(legendFrame,8)
S(legendFrame, Color3.fromRGB(40,25,70), 1)

local legendLayout = Instance.new("UIListLayout")
legendLayout.FillDirection = Enum.FillDirection.Horizontal
legendLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
legendLayout.VerticalAlignment   = Enum.VerticalAlignment.Center
legendLayout.Padding = UDim.new(0,6)
legendLayout.Parent  = legendFrame

for _, r in ipairs(RARITIES) do
	local chip = Instance.new("Frame")
	chip.Size  = UDim2.new(0,58,0,26)
	chip.BackgroundColor3 = r.color
	chip.BackgroundTransparency = 0.5
	chip.BorderSizePixel = 0
	chip.ZIndex = 52
	chip.Parent = legendFrame
	C(chip,5) S(chip,r.color,1)
	Lbl(chip,r.name:sub(1,3):upper(),UDim2.new(1,0,1,0),Enum.Font.GothamBold,Color3.new(1,1,1),53)
end

-- Chances label
local chancesL = Lbl(panel,"Chances: 54.9% / 20% / 15% / 8% / 2.1%",
	UDim2.new(1,-20,0,16),Enum.Font.Gotham,Color3.fromRGB(80,70,110),51)
chancesL.Position = UDim2.new(0,10,0,508)

-- -- PARTICLES -------------------------------------------------
local function SpawnParticle(color)
	local p = Instance.new("Frame")
	p.Size  = UDim2.new(0,8,0,8)
	p.Position = UDim2.new(0.5,-4,0.5,-4)
	p.BackgroundColor3 = color
	p.BorderSizePixel  = 0
	p.ZIndex = 71
	p.Parent = particleLayer
	C(p,4)
	local angle = math.random(0,360)
	local dist  = math.random(60,140)
	local rad   = math.rad(angle)
	TweenService:Create(p, TweenInfo.new(0.65,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{
		Position = UDim2.new(0.5,math.cos(rad)*dist-4,0.5,math.sin(rad)*dist-4),
		BackgroundTransparency=1, Size=UDim2.new(0,3,0,3)
	}):Play()
	task.delay(0.7,function() p:Destroy() end)
end

local function PlayRarityEffect(rarity)
	-- Pulse border
	for i=1,3 do
		TweenService:Create(resultStroke,TweenInfo.new(0.12),{Color=rarity.glow,Thickness=5}):Play()
		task.wait(0.12)
		TweenService:Create(resultStroke,TweenInfo.new(0.12),{Color=rarity.color,Thickness=2}):Play()
		task.wait(0.12)
	end
	-- Panel flash for epic+
	if rarity.stars >= 4 then
		for i=1,3 do
			TweenService:Create(panelStroke,TweenInfo.new(0.1),{Color=rarity.glow,Thickness=5}):Play()
			task.wait(0.1)
			TweenService:Create(panelStroke,TweenInfo.new(0.1),{Color=Color3.fromRGB(80,35,150),Thickness=2}):Play()
			task.wait(0.1)
		end
	end
	local particleCounts = {[1]=0,[2]=0,[3]=0,[4]=20,[5]=36}
	local count = particleCounts[rarity.stars] or 0
	for i=1,count do
		task.delay(i*0.025, function() SpawnParticle(rarity.color) end)
	end
end

-- -- SPIN ANIMATION --------------------------------------------
local spinConn = nil
local function StartSpin()
	spinFrame.Visible   = true
	resultCard.Visible  = false
	placeholderLbl.Visible = false
	local angle = 0
	spinConn = RunService.RenderStepped:Connect(function(dt)
		angle = angle + dt * 300
		for _,inner in ipairs(spinFrame:GetChildren()) do
			if inner:IsA("Frame") then inner.Rotation = angle + (inner.LayoutOrder or 0)*120 end
		end
		spinFrame.Rotation = -angle * 0.3
	end)
end

local function StopSpin()
	if spinConn then spinConn:Disconnect() spinConn=nil end
	spinFrame.Visible = false
end

-- -- SHOW RESULT -----------------------------------------------
local function ShowResult(npcData)
	StopSpin()
	local rarity     = GetRarity(npcData)
	local classColor = CLASS_COLORS[npcData.className] or Color3.fromRGB(180,180,180)

	resultCard.BackgroundColor3 = rarity.bg
	rarityBanner.BackgroundColor3 = rarity.color
	rarityLbl.Text = rarity.name:upper().."  "..string.rep("*",rarity.stars)
	rarityLbl.TextColor3 = rarity.stars>=4 and Color3.fromRGB(15,10,20) or Color3.new(1,1,1)

	circleFrame.BackgroundColor3 = classColor
	circleStroke.Color  = rarity.color
	classIconLbl.Text   = CLASS_ICONS[npcData.className] or "?"
	nameL.Text = npcData.name or npcData.className
	nameL.TextColor3 = classColor
	starsL.Text = string.rep("*",rarity.stars)
	starsL.TextColor3 = rarity.color
	statsL.Text = "ATK "..(npcData.attack or 0).."  DEF "..(npcData.defense or 0).."  HP "..(npcData.maxHP or 0)
	descL.Text  = CLASS_DESC[npcData.className] or ""
	resultStroke.Color = rarity.color

	-- Scale in
	resultCard.Visible = true
	resultCard.Size = UDim2.new(0.5,-10,0.5,-10)
	resultCard.Position = UDim2.new(0.25,5,0.25,5)
	TweenService:Create(resultCard,TweenInfo.new(0.3,Enum.EasingStyle.Back,Enum.EasingDirection.Out),{
		Size=UDim2.new(1,-20,1,-20), Position=UDim2.new(0,10,0,10)
	}):Play()

	table.insert(rollHistory,1,{name=rarity.name,color=rarity.color})
	if #rollHistory>6 then table.remove(rollHistory,#rollHistory) end
	UpdateHistoryChips()

	task.delay(0.3,function() PlayRarityEffect(rarity) end)
end

-- -- ROLL BUTTON LOGIC -----------------------------------------
local function UpdateRollBtn()
	local canRoll = currentGold>=50 and not isRolling
	rollBtn.BackgroundColor3 = canRoll and Color3.fromRGB(100,35,180) or Color3.fromRGB(45,45,55)
	rollStroke.Color = canRoll and Color3.fromRGB(160,70,255) or Color3.fromRGB(65,65,75)
	rollBtn.Text = isRolling and "Rolling..." or "ROLL  —  50 Gold"
end

rollBtn.MouseButton1Click:Connect(function()
	if isRolling or currentGold<50 then return end
	isRolling = true
	UpdateRollBtn()
	StartSpin()
	RollNPCRE:FireServer()
	task.delay(5,function()
		if isRolling then
			isRolling=false StopSpin()
			placeholderLbl.Visible=true
			UpdateRollBtn()
		end
	end)
end)

PartySyncRE.OnClientEvent:Connect(function(partyData)
	if not isRolling then return end
	if partyData.roster and #partyData.roster>0 then
		isRolling=false
		UpdateRollBtn()
		ShowResult(partyData.roster[#partyData.roster])
	end
end)

UpdateGoldRE.OnClientEvent:Connect(function(gold)
	currentGold = gold or 0
	goldLabel.Text = "G  "..currentGold
	UpdateRollBtn()
end)

-- -- OPEN/CLOSE ------------------------------------------------
closeBtn.Activated:Connect(function()
	isOpen=false panel.Visible=false
	do
		local _ef = playerGui:FindFirstChild("UIEvents")
		local _cu = _ef and _ef:FindFirstChild("CloseUI")
		if _cu then _cu:Fire("RollUI") end
	end
end)

