-- FloorUI.lua
-- Floor label, Start Floor card, battle HUD with turn feed

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local player    = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local Remotes   = ReplicatedStorage:WaitForChild("Remotes")

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "FloorUI"
screenGui.ResetOnSpawn = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.DisplayOrder = 3
screenGui.Parent = playerGui

local function C(p,r) local c=Instance.new("UICorner") c.CornerRadius=UDim.new(0,r or 8) c.Parent=p end
local function S(p,col,t) local s=Instance.new("UIStroke") s.Color=col s.Thickness=t or 1.5 s.Parent=p end

-- ============================================================
-- FLOOR LABEL (below top nav bar)
-- ============================================================
local topBar = Instance.new("Frame")
topBar.Size = UDim2.new(0,200,0,36)
topBar.Position = UDim2.new(0.5,-100,0,58)
topBar.BackgroundColor3 = Color3.fromRGB(8,8,18)
topBar.BackgroundTransparency = 0.2
topBar.BorderSizePixel = 0
topBar.ZIndex = 3
topBar.Parent = screenGui
C(topBar,10) S(topBar,Color3.fromRGB(55,55,95))

local floorLabel = Instance.new("TextLabel")
floorLabel.Size = UDim2.new(1,0,1,0)
floorLabel.BackgroundTransparency = 1
floorLabel.TextColor3 = Color3.fromRGB(255,220,50)
floorLabel.TextScaled = true
floorLabel.Font = Enum.Font.GothamBold
floorLabel.Text = "Floor 1"
floorLabel.ZIndex = 4
floorLabel.Parent = topBar

-- ============================================================
-- NEXT BOSS INDICATOR (shows how far until next boss floor)
-- ============================================================
local bossIndicator = Instance.new("TextLabel")
bossIndicator.Size = UDim2.new(0,180,0,22)
bossIndicator.Position = UDim2.new(0.5,-90,0,98)
bossIndicator.BackgroundColor3 = Color3.fromRGB(60,10,10)
bossIndicator.BackgroundTransparency = 0.3
bossIndicator.BorderSizePixel = 0
bossIndicator.TextColor3 = Color3.fromRGB(255,140,50)
bossIndicator.TextScaled = true
bossIndicator.Font = Enum.Font.GothamBold
bossIndicator.Text = ""
bossIndicator.ZIndex = 4
bossIndicator.Visible = false
bossIndicator.Parent = screenGui
C(bossIndicator,6)

local function UpdateBossIndicator(floor)
	local nextBoss = math.ceil(floor / 25) * 25
	local diff = nextBoss - floor
	if diff == 0 then
		bossIndicator.Text = "BOSS FLOOR!"
		bossIndicator.TextColor3 = Color3.fromRGB(255,60,60)
		bossIndicator.Visible = true
	elseif diff <= 5 then
		bossIndicator.Text = "Boss in " .. diff .. " floor" .. (diff==1 and "" or "s")
		bossIndicator.TextColor3 = Color3.fromRGB(255,140,50)
		bossIndicator.Visible = true
	else
		bossIndicator.Visible = false
	end
end

-- ============================================================
-- NOTIFICATION
-- ============================================================
local notif = Instance.new("TextLabel")
notif.Size = UDim2.new(0,460,0,56)
notif.Position = UDim2.new(0.5,-230,0,126)
notif.BackgroundTransparency = 1
notif.TextColor3 = Color3.fromRGB(255,255,100)
notif.TextScaled = true
notif.Font = Enum.Font.GothamBold
notif.Text = ""
notif.TextTransparency = 1
notif.ZIndex = 18
notif.Parent = screenGui

local function ShowNotification(msg, dur)
	notif.Text = msg
	notif.TextTransparency = 0
	task.delay(dur or 3, function()
		for i=1,10 do notif.TextTransparency=i/10 task.wait(0.05) end
		notif.Text = ""
	end)
end

-- ============================================================
-- START FLOOR CARD
-- ============================================================
local startCard = Instance.new("Frame")
startCard.Name = "StartCard"
startCard.Size = UDim2.new(0,260,0,76)
startCard.Position = UDim2.new(0.5,-130,1,-100)
startCard.BackgroundColor3 = Color3.fromRGB(12,12,24)
startCard.BackgroundTransparency = 0.08
startCard.BorderSizePixel = 0
startCard.ZIndex = 20
startCard.Visible = true
startCard.Parent = screenGui
C(startCard,14) S(startCard,Color3.fromRGB(139,90,43),2.5)

local cardFloorLbl = Instance.new("TextLabel")
cardFloorLbl.Size = UDim2.new(1,0,0,20)
cardFloorLbl.Position = UDim2.new(0,0,0,6)
cardFloorLbl.BackgroundTransparency = 1
cardFloorLbl.TextColor3 = Color3.fromRGB(170,170,195)
cardFloorLbl.TextScaled = true
cardFloorLbl.Font = Enum.Font.Gotham
cardFloorLbl.Text = "Floor 1"
cardFloorLbl.ZIndex = 21
cardFloorLbl.Parent = startCard

local enterBtn = Instance.new("TextButton")
enterBtn.Size = UDim2.new(1,-16,0,36)
enterBtn.Position = UDim2.new(0,8,0,30)
enterBtn.BackgroundColor3 = Color3.fromRGB(24,24,44)
enterBtn.TextColor3 = Color3.fromRGB(255,255,255)
enterBtn.TextScaled = true
enterBtn.Font = Enum.Font.GothamBold
enterBtn.Text = "Start Floor"
enterBtn.BorderSizePixel = 0
enterBtn.ZIndex = 22
enterBtn.Parent = startCard
C(enterBtn,10) S(enterBtn,Color3.fromRGB(110,110,190),1.5)

local currentFloorNum = 1
local function SetCardFloor(n)
	currentFloorNum = n
	cardFloorLbl.Text = "Floor "..n
	local isBoss = n % 25 == 0
	if isBoss then
		enterBtn.Text = "BOSS Floor "..n.."  Enter"
		enterBtn.BackgroundColor3 = Color3.fromRGB(80,15,15)
		S(enterBtn, Color3.fromRGB(220,60,60), 2)
	else
		enterBtn.Text = n<=1 and "Start Floor" or ("Floor "..n.."  Start")
		enterBtn.BackgroundColor3 = Color3.fromRGB(24,24,44)
	end
	UpdateBossIndicator(n)
end

-- ============================================================
-- AUTO BATTLE / AUTO RESTART TOGGLES
-- ============================================================
local autoBattle  = false
local autoRestart = false

-- Helper: visually update a toggle button
local function StyleToggle(btn, enabled, onColor, label)
	btn.BackgroundColor3 = enabled and onColor or Color3.fromRGB(28,28,44)
	btn.TextColor3       = enabled and Color3.fromRGB(255,255,255) or Color3.fromRGB(140,140,170)
	btn.Text             = label .. (enabled and "  ON" or "  OFF")
end

-- Auto Battle toggle button
local autoBattleBtn = Instance.new("TextButton")
autoBattleBtn.Size = UDim2.new(0,120,0,26)
autoBattleBtn.Position = UDim2.new(0.5,-126,1,-32)
autoBattleBtn.BorderSizePixel = 0
autoBattleBtn.TextSize = 11
autoBattleBtn.Font = Enum.Font.GothamBold
autoBattleBtn.ZIndex = 24
autoBattleBtn.Parent = screenGui
C(autoBattleBtn,6)
S(autoBattleBtn,Color3.fromRGB(40,180,80),1.5)
StyleToggle(autoBattleBtn, false, Color3.fromRGB(30,150,60), "Auto Battle")

-- Auto Restart toggle button
local autoRestartBtn = Instance.new("TextButton")
autoRestartBtn.Size = UDim2.new(0,120,0,26)
autoRestartBtn.Position = UDim2.new(0.5,6,1,-32)
autoRestartBtn.BorderSizePixel = 0
autoRestartBtn.TextSize = 11
autoRestartBtn.Font = Enum.Font.GothamBold
autoRestartBtn.ZIndex = 24
autoRestartBtn.Parent = screenGui
C(autoRestartBtn,6)
S(autoRestartBtn,Color3.fromRGB(200,130,30),1.5)
StyleToggle(autoRestartBtn, false, Color3.fromRGB(180,100,20), "Auto Restart")

autoBattleBtn.MouseButton1Click:Connect(function()
	autoBattle = not autoBattle
	StyleToggle(autoBattleBtn, autoBattle, Color3.fromRGB(30,150,60), "Auto Battle")
	-- If turned on and start card is currently visible, fire immediately
	if autoBattle and startCard.Visible then
		startCard.Visible = false
		Remotes:WaitForChild("RequestStartFloor"):FireServer()
	end
end)

autoRestartBtn.MouseButton1Click:Connect(function()
	autoRestart = not autoRestart
	StyleToggle(autoRestartBtn, autoRestart, Color3.fromRGB(180,100,20), "Auto Restart")
end)

-- Internal helper used by both manual and auto triggers
local function DoStartFloor()
	startCard.Visible = false
	Remotes:WaitForChild("RequestStartFloor"):FireServer()
end

enterBtn.MouseButton1Click:Connect(function()
	DoStartFloor()
end)

-- ============================================================
-- BATTLE HUD
-- ============================================================
local HUD_H = 210
local HUD_P = 8

local hudFrame = Instance.new("Frame")
hudFrame.Name = "BattleHUD"
hudFrame.Size = UDim2.new(1,-(HUD_P*2),0,HUD_H)
hudFrame.Position = UDim2.new(0,HUD_P,1,-(HUD_H+HUD_P))
hudFrame.BackgroundColor3 = Color3.fromRGB(8,8,18)
hudFrame.BackgroundTransparency = 0.18
hudFrame.BorderSizePixel = 0
hudFrame.Visible = false
hudFrame.ZIndex = 5
hudFrame.Parent = screenGui
C(hudFrame,12) S(hudFrame,Color3.fromRGB(45,45,78),1)

-- Left column (your side) - takes 38% width
local leftCol = Instance.new("Frame")
leftCol.Size = UDim2.new(0.38,0,1,-10)
leftCol.Position = UDim2.new(0,6,0,5)
leftCol.BackgroundTransparency = 1
leftCol.ZIndex = 6
leftCol.Parent = hudFrame

local leftHdr = Instance.new("TextLabel")
leftHdr.Size = UDim2.new(1,0,0,20)
leftHdr.BackgroundTransparency = 1
leftHdr.TextColor3 = Color3.fromRGB(80,200,255)
leftHdr.TextScaled = true
leftHdr.Font = Enum.Font.GothamBold
leftHdr.Text = "YOUR SIDE"
leftHdr.ZIndex = 7
leftHdr.Parent = leftCol

local leftScroll = Instance.new("ScrollingFrame")
leftScroll.Size = UDim2.new(1,0,1,-22)
leftScroll.Position = UDim2.new(0,0,0,22)
leftScroll.BackgroundTransparency = 1
leftScroll.BorderSizePixel = 0
leftScroll.ScrollBarThickness = 3
leftScroll.CanvasSize = UDim2.new(0,0,0,0)
leftScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
leftScroll.ZIndex = 7
leftScroll.Parent = leftCol
local leftLL = Instance.new("UIListLayout")
leftLL.Padding = UDim.new(0,3)
leftLL.SortOrder = Enum.SortOrder.LayoutOrder
leftLL.Parent = leftScroll

-- VS divider
local divLine = Instance.new("Frame")
divLine.Size = UDim2.new(0,2,0.7,0)
divLine.Position = UDim2.new(0.38,-1,0.15,0)
divLine.BackgroundColor3 = Color3.fromRGB(65,65,100)
divLine.BorderSizePixel = 0
divLine.ZIndex = 6
divLine.Parent = hudFrame

local vsLbl = Instance.new("TextLabel")
vsLbl.Size = UDim2.new(0,28,0,20)
vsLbl.Position = UDim2.new(0.38,-14,0.5,-10)
vsLbl.BackgroundColor3 = Color3.fromRGB(20,20,38)
vsLbl.TextColor3 = Color3.fromRGB(255,80,80)
vsLbl.TextScaled = true
vsLbl.Font = Enum.Font.GothamBold
vsLbl.Text = "VS"
vsLbl.BorderSizePixel = 0
vsLbl.ZIndex = 7
vsLbl.Parent = hudFrame
C(vsLbl,4)

-- Right column (enemies) - takes 30% width
local rightCol = Instance.new("Frame")
rightCol.Size = UDim2.new(0.30,0,1,-10)
rightCol.Position = UDim2.new(0.39,4,0,5)
rightCol.BackgroundTransparency = 1
rightCol.ZIndex = 6
rightCol.Parent = hudFrame

local rightHdr = Instance.new("TextLabel")
rightHdr.Size = UDim2.new(1,0,0,20)
rightHdr.BackgroundTransparency = 1
rightHdr.TextColor3 = Color3.fromRGB(255,80,80)
rightHdr.TextScaled = true
rightHdr.Font = Enum.Font.GothamBold
rightHdr.Text = "ENEMIES"
rightHdr.ZIndex = 7
rightHdr.Parent = rightCol

local rightScroll = Instance.new("ScrollingFrame")
rightScroll.Size = UDim2.new(1,0,1,-22)
rightScroll.Position = UDim2.new(0,0,0,22)
rightScroll.BackgroundTransparency = 1
rightScroll.BorderSizePixel = 0
rightScroll.ScrollBarThickness = 3
rightScroll.CanvasSize = UDim2.new(0,0,0,0)
rightScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
rightScroll.ZIndex = 7
rightScroll.Parent = rightCol
local rightLL = Instance.new("UIListLayout")
rightLL.Padding = UDim.new(0,3)
rightLL.SortOrder = Enum.SortOrder.LayoutOrder
rightLL.Parent = rightScroll

-- ============================================================
-- TURN FEED (right side of HUD, 30% width)
-- Scrolling log of combat actions
-- ============================================================
local feedDivLine = Instance.new("Frame")
feedDivLine.Size = UDim2.new(0,1,0.7,0)
feedDivLine.Position = UDim2.new(0.70,-1,0.15,0)
feedDivLine.BackgroundColor3 = Color3.fromRGB(55,55,80)
feedDivLine.BorderSizePixel = 0
feedDivLine.ZIndex = 6
feedDivLine.Parent = hudFrame

local feedCol = Instance.new("Frame")
feedCol.Size = UDim2.new(0.29,-4,1,-10)
feedCol.Position = UDim2.new(0.71,0,0,5)
feedCol.BackgroundTransparency = 1
feedCol.ZIndex = 6
feedCol.Parent = hudFrame

local feedHdr = Instance.new("TextLabel")
feedHdr.Size = UDim2.new(1,0,0,20)
feedHdr.BackgroundTransparency = 1
feedHdr.TextColor3 = Color3.fromRGB(180,180,220)
feedHdr.TextScaled = true
feedHdr.Font = Enum.Font.GothamBold
feedHdr.Text = "BATTLE LOG"
feedHdr.ZIndex = 7
feedHdr.Parent = feedCol

local feedScroll = Instance.new("ScrollingFrame")
feedScroll.Name = "TurnFeed"
feedScroll.Size = UDim2.new(1,0,1,-22)
feedScroll.Position = UDim2.new(0,0,0,22)
feedScroll.BackgroundTransparency = 1
feedScroll.BorderSizePixel = 0
feedScroll.ScrollBarThickness = 2
feedScroll.CanvasSize = UDim2.new(0,0,0,0)
feedScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
feedScroll.ZIndex = 7
feedScroll.Parent = feedCol

local feedLayout = Instance.new("UIListLayout")
feedLayout.SortOrder = Enum.SortOrder.LayoutOrder
feedLayout.Padding = UDim.new(0,2)
feedLayout.Parent = feedScroll

local feedEntryCount = 0
local MAX_FEED_ENTRIES = 40

local FEED_COLORS = {
	player  = Color3.fromRGB(255,215,50),
	npc     = Color3.fromRGB(80,200,255),
	enemy   = Color3.fromRGB(255,100,100),
	system  = Color3.fromRGB(180,255,180),
	boss    = Color3.fromRGB(255,80,80),
}

local function AddFeedEntry(text, colorKey)
	feedEntryCount = feedEntryCount + 1
	-- Remove oldest if too many
	local children = feedScroll:GetChildren()
	local frames = {}
	for _, c in ipairs(children) do if c:IsA("Frame") then table.insert(frames,c) end end
	if #frames >= MAX_FEED_ENTRIES then
		frames[1]:Destroy()
		feedEntryCount = feedEntryCount - 1
	end

	local entry = Instance.new("Frame")
	entry.Size = UDim2.new(1,-2,0,16)
	entry.BackgroundTransparency = 1
	entry.BorderSizePixel = 0
	entry.LayoutOrder = feedEntryCount
	entry.ZIndex = 8
	entry.Parent = feedScroll

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(1,0,1,0)
	lbl.BackgroundTransparency = 1
	lbl.TextColor3 = FEED_COLORS[colorKey] or Color3.fromRGB(220,220,220)
	lbl.TextScaled = true
	lbl.Font = Enum.Font.Gotham
	lbl.Text = text
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.TextTruncate = Enum.TextTruncate.AtEnd
	lbl.ZIndex = 9
	lbl.Parent = entry

	-- Auto-scroll to bottom
	task.defer(function()
		feedScroll.CanvasPosition = Vector2.new(0, feedScroll.AbsoluteCanvasSize.Y)
	end)
end

local function ClearFeed()
	for _, c in ipairs(feedScroll:GetChildren()) do
		if c:IsA("Frame") then c:Destroy() end
	end
	feedEntryCount = 0
end

-- ============================================================
-- HP ROW BUILDER
-- ============================================================
local function MakeRow(label,hp,maxHp,barColor,parent,order)
	local row = Instance.new("Frame")
	row.Size = UDim2.new(1,-2,0,28)
	row.BackgroundColor3 = Color3.fromRGB(16,16,30)
	row.BackgroundTransparency = 0.2
	row.BorderSizePixel = 0
	row.LayoutOrder = order or 1
	row.ZIndex = 8
	row.Parent = parent
	C(row,4)

	local nameL = Instance.new("TextLabel")
	nameL.Size = UDim2.new(0.44,0,1,0)
	nameL.Position = UDim2.new(0,4,0,0)
	nameL.BackgroundTransparency = 1
	nameL.TextColor3 = Color3.fromRGB(220,220,220)
	nameL.TextScaled = true
	nameL.Font = Enum.Font.Gotham
	nameL.TextXAlignment = Enum.TextXAlignment.Left
	nameL.Text = label
	nameL.TextTruncate = Enum.TextTruncate.AtEnd
	nameL.ZIndex = 9
	nameL.Parent = row

	local barBg = Instance.new("Frame")
	barBg.Size = UDim2.new(0.54,0,0.44,0)
	barBg.Position = UDim2.new(0.44,0,0.28,0)
	barBg.BackgroundColor3 = Color3.fromRGB(28,8,8)
	barBg.BorderSizePixel = 0
	barBg.ZIndex = 8
	barBg.Parent = row
	C(barBg,3)

	local safeMax = math.max(maxHp,1)
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Size = UDim2.new(math.clamp(hp/safeMax,0,1),0,1,0)
	fill.BackgroundColor3 = barColor
	fill.BorderSizePixel = 0
	fill.ZIndex = 9
	fill.Parent = barBg
	C(fill,3)

	local hpLbl = Instance.new("TextLabel")
	hpLbl.Name = "HPText"
	hpLbl.Size = UDim2.new(1,0,1,0)
	hpLbl.BackgroundTransparency = 1
	hpLbl.TextColor3 = Color3.fromRGB(255,255,255)
	hpLbl.TextScaled = true
	hpLbl.Font = Enum.Font.Gotham
	hpLbl.Text = hp.."/"..maxHp
	hpLbl.ZIndex = 10
	hpLbl.Parent = barBg

	return row, fill, hpLbl
end

-- Tracking
local partyRows = {}
local enemyRows = {}
local playerRow = nil

local function BuildPlayerRow(hp, maxHp)
	if playerRow and playerRow.row then playerRow.row:Destroy() end
	playerRow = nil
	local row,fill,lbl = MakeRow(player.Name,hp,maxHp,Color3.fromRGB(255,200,50),leftScroll,0)
	local ps=Instance.new("UIStroke") ps.Color=Color3.fromRGB(220,180,40) ps.Thickness=1.5 ps.Parent=row
	playerRow = {row=row,fill=fill,lbl=lbl,maxHP=maxHp}
end

local function BuildPartyRows(members)
	for _,e in pairs(partyRows) do if e.row then e.row:Destroy() end end
	partyRows = {}
	for i,m in ipairs(members) do
		local hp=m.currentHP or m.maxHP or 1
		local maxHp=m.maxHP or 1
		local clr=(hp>0) and Color3.fromRGB(50,175,255) or Color3.fromRGB(65,65,65)
		local row,fill,lbl=MakeRow(m.name or m.className or "NPC",hp,maxHp,clr,leftScroll,i)
		partyRows[m.uid]={row=row,fill=fill,lbl=lbl,maxHP=maxHp}
	end
end

local function BuildEnemyRows(enemies)
	for _,c in ipairs(rightScroll:GetChildren()) do if c:IsA("Frame") then c:Destroy() end end
	enemyRows = {}
	for i,e in ipairs(enemies) do
		local hp=e.currentHP or e.maxHP or 1
		local maxHp=e.maxHP or 1
		local clr = e.isBoss and Color3.fromRGB(255,60,60) or Color3.fromRGB(210,50,50)
		local row,fill,lbl=MakeRow((e.isBoss and "BOSS " or "")..e.name,hp,maxHp,clr,rightScroll,i)
		if e.isBoss then
			local bs=Instance.new("UIStroke") bs.Color=Color3.fromRGB(255,80,80) bs.Thickness=2 bs.Parent=row
		end
		enemyRows[e.instanceId]={row=row,fill=fill,lbl=lbl,maxHP=maxHp}
	end
end

local function UpdatePlayerRow(hp, maxHp)
	if not playerRow then return end
	local mx=maxHp or playerRow.maxHP
	playerRow.fill.Size=UDim2.new(math.clamp(hp/math.max(mx,1),0,1),0,1,0)
	playerRow.fill.BackgroundColor3=hp<=0 and Color3.fromRGB(65,65,65) or Color3.fromRGB(255,200,50)
	playerRow.lbl.Text=hp.."/"..mx
end

local function UpdatePartyRow(uid, hp, maxHp)
	local e=partyRows[uid] if not e then return end
	local mx=maxHp or e.maxHP
	local pct=math.clamp(hp/math.max(mx,1),0,1)
	e.fill.Size=UDim2.new(pct,0,1,0)
	e.fill.BackgroundColor3=pct<=0 and Color3.fromRGB(65,65,65) or Color3.fromRGB(50,175,255)
	e.lbl.Text=hp.."/"..mx
end

local function UpdateEnemyRow(id, hp, maxHp)
	local e=enemyRows[id] if not e then return end
	local mx=maxHp or e.maxHP
	e.fill.Size=UDim2.new(math.clamp(hp/math.max(mx,1),0,1),0,1,0)
	e.lbl.Text=hp.."/"..mx
end

local function RemoveEnemyRow(id)
	local e=enemyRows[id]
	if e and e.row then e.row:Destroy() end
	enemyRows[id]=nil
end

-- ============================================================
-- REMOTE CONNECTIONS
-- ============================================================
Remotes:WaitForChild("FloorStart").OnClientEvent:Connect(function(data)
	startCard.Visible = false
	hudFrame.Visible  = true
	local floor=data.floor or 1
	floorLabel.Text="Floor "..floor
	local isBoss=floor%25==0
	floorLabel.TextColor3=isBoss and Color3.fromRGB(255,80,80) or Color3.fromRGB(255,220,50)
	if isBoss then
		ShowNotification("BOSS FLOOR "..floor.."!",4)
		AddFeedEntry("=== BOSS FLOOR "..floor.." ===","boss")
	else
		ShowNotification("Floor "..floor.."  Fight!",3)
		AddFeedEntry("--- Floor "..floor.." started ---","system")
	end
	ClearFeed()
	if isBoss then AddFeedEntry("=== BOSS FLOOR "..floor.." ===","boss") end

	for _,c in ipairs(leftScroll:GetChildren()) do if c:IsA("Frame") then c:Destroy() end end
	partyRows={} playerRow=nil
	BuildPlayerRow(data.playerHP or 100, data.playerMaxHP or 100)
	if data.party and data.party.members then BuildPartyRows(data.party.members) end
	if data.enemies then BuildEnemyRows(data.enemies) end
end)

Remotes:WaitForChild("FloorComplete").OnClientEvent:Connect(function(data)
	hudFrame.Visible = false
	AddFeedEntry("Floor "..data.completedFloor.." cleared! +G"..(data.goldGained or 0),"system")
	ShowNotification("Floor "..data.completedFloor.." Cleared!  +G"..(data.goldGained or 0).."  +"..(data.xpGained or 0).." XP",4)
	task.delay(2.5, function()
		local next=data.nextFloor or (data.completedFloor+1)
		SetCardFloor(next)
		floorLabel.Text="Floor "..next
		local isBoss=next%25==0
		floorLabel.TextColor3=isBoss and Color3.fromRGB(255,80,80) or Color3.fromRGB(255,220,50)
		if autoBattle then
			-- Auto Battle: skip showing the card, start immediately
			AddFeedEntry("Auto Battle: starting Floor "..next.."...","system")
			DoStartFloor()
		else
			startCard.Visible=true
		end
	end)
end)

Remotes:WaitForChild("CombatResult").OnClientEvent:Connect(function(data)
	-- Update HP bars
	if data.playerHP ~= nil then UpdatePlayerRow(data.playerHP, data.playerMaxHP) end
	if data.targetId ~= nil then UpdateEnemyRow(data.targetId, data.targetHP, data.targetMaxHP) end
	if data.npcUid   ~= nil then UpdatePartyRow(data.npcUid, data.npcHP, data.npcMaxHP) end
	if data.aoeTargets then
		for _,t in ipairs(data.aoeTargets) do
			if t.id then UpdateEnemyRow(t.id, t.currentHP or 0, t.maxHP or 1) end
		end
	end

	-- Turn feed entries
	local dmg = data.damage or 0
	if data.playerAttack and data.targetId then
		local row = enemyRows[data.targetId]
		local eName = row and row.lbl and row.lbl.Text or "Enemy"
		AddFeedEntry("You  -"..dmg.." -> "..eName, "player")
	elseif data.npcAttack and data.npcName then
		local row = enemyRows[data.targetId]
		local eName = row and row.lbl and row.lbl.Text or "Enemy"
		AddFeedEntry(data.npcName.."  -"..dmg.." -> "..eName, "npc")
	elseif data.monsterAttack then
		if data.npcUid then
			local pr = partyRows[data.npcUid]
			local nName = pr and pr.lbl and pr.lbl.Text or "NPC"
			AddFeedEntry("Enemy  -"..dmg.." -> "..nName, "enemy")
		elseif data.playerHP ~= nil then
			AddFeedEntry("Enemy  -"..dmg.." -> You", "enemy")
		end
	end
end)

Remotes:WaitForChild("MonsterDied").OnClientEvent:Connect(function(data)
	if data.instanceId then
		local row = enemyRows[data.instanceId]
		local eName = row and row.lbl and row.lbl.Text or "Enemy"
		AddFeedEntry(eName.." defeated!", "system")
		RemoveEnemyRow(data.instanceId)
	end
end)

Remotes:WaitForChild("PartySync").OnClientEvent:Connect(function(partyData)
	if partyData and partyData.members then BuildPartyRows(partyData.members) end
end)

Remotes:WaitForChild("PlayerDied").OnClientEvent:Connect(function(data)
	if data and data.playerOnly then
		UpdatePlayerRow(0, playerRow and playerRow.maxHP or 100)
		AddFeedEntry("You were defeated! Party fights on...", "system")
		ShowNotification("You died! Your party fights on...",4)
		return
	end
	hudFrame.Visible=false
	AddFeedEntry("=== PARTY WIPED ===","boss")
	ShowNotification("Party Wiped!  Returning to Floor 1...",5)
	floorLabel.Text="Floor 1"
	floorLabel.TextColor3=Color3.fromRGB(255,220,50)
	task.delay(3, function()
		SetCardFloor(1)
		if autoRestart and autoBattle then
			-- Both on: auto restart AND auto battle — jump straight back in
			AddFeedEntry("Auto Restart: starting Floor 1...","system")
			DoStartFloor()
		elseif autoRestart then
			-- Auto Restart only: show start card at floor 1 (player clicks manually)
			AddFeedEntry("Auto Restart: ready at Floor 1","system")
			startCard.Visible=true
		else
			startCard.Visible=true
		end
	end)
end)

Remotes:WaitForChild("GainXP").OnClientEvent:Connect(function(data)
	if data.levelsGained and data.levelsGained>0 then
		AddFeedEntry("Level Up! Now Lv."..data.newLevel,"system")
		ShowNotification("Level Up!  Now Level "..data.newLevel,3)
	end
end)
