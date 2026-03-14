-- UIManager.lua
-- Directly controls panel visibility — no BindableEvents needed
-- Place as LocalScript in StarterPlayer > StarterPlayerScripts > UiControllers
-- Name it !UIManager

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local player    = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local Remotes   = ReplicatedStorage:WaitForChild("Remotes")
local UpdateGoldRE    = Remotes:WaitForChild("UpdateGold")
local SacrificeSyncRE = Remotes:WaitForChild("SacrificeSync")

local evtFolder = playerGui:FindFirstChild("UIEvents")
if not evtFolder then
	evtFolder = Instance.new("Folder")
	evtFolder.Name = "UIEvents"
	evtFolder.Parent = playerGui
end
local function GetOrMake(name)
	local e = evtFolder:FindFirstChild(name)
	if not e then e = Instance.new("BindableEvent") e.Name = name e.Parent = evtFolder end
	return e
end
local UIOpened = GetOrMake("UIOpened")
local CloseUI  = GetOrMake("CloseUI")

local PANEL_MAP = {
	InventoryUI   = { gui="InventoryUI",    panel="InventoryPanel"  },
	ShopUI        = { gui="ShopUI",         panel="ShopPanel"       },
	PartyUI       = { gui="PartyUI",        panel=nil               },
	AttributeUI   = { gui="AttributeUI",    panel=nil               },
	LeaderboardUI = { gui="LeaderboardUI",  panel="LeaderboardPanel"},
	RollUI        = { gui="RollUI",         panel=nil               },
	FloorHistoryUI= { gui="FloorHistoryUI", panel=nil               },
	SacrificeUI   = { gui="SacrificeUI",    panel="SacrificePanel"  },
	UpgradeUI     = { gui="UpgradeUI",      panel="UpgradePanel"    },
}

local currentOpen = nil

local function GetPanel(name)
	local info = PANEL_MAP[name]
	if not info then return nil end
	local gui = playerGui:FindFirstChild(info.gui)
	if not gui then return nil end
	if info.panel then
		return gui:FindFirstChild(info.panel)
	else
		for _, c in ipairs(gui:GetChildren()) do
			if c:IsA("Frame") and c.ZIndex >= 50 then return c end
		end
	end
	return nil
end

local function GetPanelWait(name)
	local info = PANEL_MAP[name]
	if not info then return nil end
	local ok, gui = pcall(function()
		return playerGui:WaitForChild(info.gui, 5)
	end)
	if not ok or not gui then
		warn("[UIManager] Could not find ScreenGui for: "..name)
		return nil
	end
	if info.panel then
		local ok2, p = pcall(function()
			return gui:WaitForChild(info.panel, 5)
		end)
		if not ok2 or not p then
			warn("[UIManager] Could not find panel '"..info.panel.."' in "..info.gui)
			return nil
		end
		return p
	else
		local deadline = tick() + 5
		while tick() < deadline do
			for _, c in ipairs(gui:GetChildren()) do
				if c:IsA("Frame") and c.ZIndex >= 50 then return c end
			end
			task.wait(0.05)
		end
		warn("[UIManager] Could not find a ZIndex>=50 Frame in "..info.gui)
		return nil
	end
end

local function OpenPanel(name)
	for pname, _ in pairs(PANEL_MAP) do
		if pname ~= name then
			local p = GetPanel(pname)
			if p then p.Visible = false end
			CloseUI:Fire(pname)
		end
	end
	local p = GetPanelWait(name)
	if p then
		p.Visible = true
		UIOpened:Fire(name)
		currentOpen = name
	end
end

-- -- SCREEN GUI ----------------------------------------------
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "UIManagerScreen"
screenGui.ResetOnSpawn = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.DisplayOrder = 5
screenGui.Parent = playerGui

local topBar = Instance.new("Frame")
topBar.Name = "TopBar"
topBar.Size = UDim2.new(1,0,0,52)
topBar.BackgroundColor3 = Color3.fromRGB(13,13,18)
topBar.BorderSizePixel = 0
topBar.ZIndex = 100
topBar.Parent = screenGui
local tbs=Instance.new("UIStroke") tbs.Color=Color3.fromRGB(40,40,55) tbs.Thickness=1 tbs.Parent=topBar

-- Nav container
-- 9 buttons × 80px + 8 gaps × 4px = 720 + 32 = 752px total ? fits with room to spare
local NAV_BTN_W = 80  -- px per button
local NAV_BTN_GAP = 4
local NAV_BTN_COUNT = 9
local NAV_CONTAINER_W = NAV_BTN_COUNT * NAV_BTN_W + (NAV_BTN_COUNT - 1) * NAV_BTN_GAP  -- 752

local navContainer = Instance.new("Frame")
navContainer.Size = UDim2.new(0, NAV_CONTAINER_W, 1, -8)
navContainer.Position = UDim2.new(0.5, -NAV_CONTAINER_W/2, 0, 4)
navContainer.BackgroundTransparency = 1
navContainer.ClipsDescendants = true   -- safety: never silently clip buttons off-screen again
navContainer.ZIndex = 101
navContainer.Parent = topBar
local ll=Instance.new("UIListLayout")
ll.FillDirection=Enum.FillDirection.Horizontal
ll.HorizontalAlignment=Enum.HorizontalAlignment.Center
ll.VerticalAlignment=Enum.VerticalAlignment.Center
ll.Padding=UDim.new(0, NAV_BTN_GAP)
ll.Parent=navContainer

-- Gold display
local goldFrame=Instance.new("Frame")
goldFrame.Size=UDim2.new(0,130,0,36)
goldFrame.Position=UDim2.new(1,-142,0,8)
goldFrame.BackgroundColor3=Color3.fromRGB(22,18,6)
goldFrame.BorderSizePixel=0 goldFrame.ZIndex=101 goldFrame.Parent=topBar
local gc=Instance.new("UICorner") gc.CornerRadius=UDim.new(0,8) gc.Parent=goldFrame
local gs=Instance.new("UIStroke") gs.Color=Color3.fromRGB(180,140,20) gs.Thickness=1.5 gs.Parent=goldFrame
local goldIconL=Instance.new("TextLabel")
goldIconL.Size=UDim2.new(0,28,1,0) goldIconL.Position=UDim2.new(0,5,0,0)
goldIconL.BackgroundTransparency=1 goldIconL.Text="G"
goldIconL.TextColor3=Color3.fromRGB(255,210,30) goldIconL.TextScaled=true
goldIconL.Font=Enum.Font.GothamBold goldIconL.ZIndex=102 goldIconL.Parent=goldFrame
local goldLabel=Instance.new("TextLabel")
goldLabel.Name="GoldAmount" goldLabel.Size=UDim2.new(1,-34,1,0)
goldLabel.Position=UDim2.new(0,32,0,0) goldLabel.BackgroundTransparency=1
goldLabel.Text="0" goldLabel.TextColor3=Color3.fromRGB(255,210,30)
goldLabel.TextScaled=true goldLabel.Font=Enum.Font.GothamBold
goldLabel.TextXAlignment=Enum.TextXAlignment.Left goldLabel.ZIndex=102 goldLabel.Parent=goldFrame

-- -- NAV BUTTONS ---------------------------------------------
local NAV_BUTTONS = {
	{label="Attributes", panel="AttributeUI",   bg=Color3.fromRGB(20,55,100),  tc=Color3.fromRGB(160,200,255)},
	{label="History",    panel="FloorHistoryUI",bg=Color3.fromRGB(18,38,55),   tc=Color3.fromRGB(140,210,255)},
	{label="Inventory",  panel="InventoryUI",   bg=Color3.fromRGB(101,67,33),  tc=Color3.fromRGB(255,225,170)},
	{label="Top Floors", panel="LeaderboardUI", bg=Color3.fromRGB(15,45,85),   tc=Color3.fromRGB(255,215,50) },
	{label="Party",      panel="PartyUI",       bg=Color3.fromRGB(55,15,80),   tc=Color3.fromRGB(200,150,255)},
	{label="Roll",       panel="RollUI",        bg=Color3.fromRGB(45,10,70),   tc=Color3.fromRGB(210,170,255)},
	{label="Shop",       panel="ShopUI",        bg=Color3.fromRGB(100,75,10),  tc=Color3.fromRGB(255,220,80) },
	{label="Sacrifice",  panel="SacrificeUI",   bg=Color3.fromRGB(80,10,10),   tc=Color3.fromRGB(255,100,100)},
	{label="Upgrade",    panel="UpgradeUI",     bg=Color3.fromRGB(10,55,30),   tc=Color3.fromRGB(100,255,160)},
}

local btnStates = {}

local function SetBtnActive(panelName, active)
	local s = btnStates[panelName]
	if not s then return end
	s.btn.BackgroundTransparency = active and 0 or 0.25
	local ul = s.btn:FindFirstChild("UL")
	if ul then ul.Visible = active end
	local st = s.btn:FindFirstChildOfClass("UIStroke")
	if st then st.Thickness = active and 2 or 1 end
	s.isOpen = active
end

for _, nd in ipairs(NAV_BUTTONS) do
	local btn = Instance.new("TextButton")
	btn.Name = nd.panel.."Btn"
	btn.Size = UDim2.new(0, NAV_BTN_W, 0, 36)
	btn.BackgroundColor3 = nd.bg
	btn.BackgroundTransparency = 0.25
	btn.Text = nd.label
	btn.TextSize = 10   -- slightly smaller text to fit in 80px buttons
	btn.Font = Enum.Font.GothamBold
	btn.TextColor3 = nd.tc
	btn.BorderSizePixel = 0
	btn.ZIndex = 102
	btn.Parent = navContainer
	local bc=Instance.new("UICorner") bc.CornerRadius=UDim.new(0,6) bc.Parent=btn
	local bs=Instance.new("UIStroke") bs.Color=nd.tc bs.Thickness=1 bs.Parent=btn
	local ul=Instance.new("Frame")
	ul.Name="UL" ul.Size=UDim2.new(0.75,0,0,2)
	ul.Position=UDim2.new(0.125,0,1,-2)
	ul.BackgroundColor3=nd.tc ul.BorderSizePixel=0
	ul.ZIndex=103 ul.Visible=false ul.Parent=btn

	local pName = nd.panel
	btnStates[pName] = {btn=btn, isOpen=false}

	btn.Activated:Connect(function()
		local state = btnStates[pName]
		if state.isOpen then
			SetBtnActive(pName, false)
			local p = GetPanel(pName)
			if p then p.Visible = false end
			CloseUI:Fire(pName)
			currentOpen = nil
		else
			if currentOpen and currentOpen ~= pName then
				SetBtnActive(currentOpen, false)
			end
			SetBtnActive(pName, true)
			task.spawn(OpenPanel, pName)
		end
	end)
end

CloseUI.Event:Connect(function(name)
	if name ~= "__all" then
		SetBtnActive(name, false)
		if currentOpen == name then currentOpen = nil end
	end
end)

-- Gold sync
local function SetGold(gold)
	goldLabel.Text = tostring(gold or 0)
end

UpdateGoldRE.OnClientEvent:Connect(function(gold)
	SetGold(gold)
end)

SacrificeSyncRE.OnClientEvent:Connect(function(data)
	if data and data.currentGold then
		SetGold(data.currentGold)
	end
end)
