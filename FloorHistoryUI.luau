-- FloorHistoryUI.lua
-- Shows the player's wipe history: floor reached + what killed them
-- Opened via the UIManager top nav (add "History" to NAV_BUTTONS in UIManager)
-- Place as LocalScript in StarterPlayer > StarterPlayerScripts > UiControllers

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local player    = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local Remotes   = ReplicatedStorage:WaitForChild("Remotes")

local FloorHistoryRE = Remotes:WaitForChild("FloorHistory")

local isOpen = false
local historyData = {}

local function C(p,r) local c=Instance.new("UICorner") c.CornerRadius=UDim.new(0,r or 8) c.Parent=p end
local function S(p,col,t) local s=Instance.new("UIStroke") s.Color=col s.Thickness=t or 1.5 s.Parent=p end

-- ScreenGui
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "FloorHistoryUI"
screenGui.ResetOnSpawn = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.DisplayOrder = 10
screenGui.Parent = playerGui

-- ============================================================
-- MAIN PANEL
-- ============================================================
local panel = Instance.new("Frame")
panel.Size = UDim2.new(0,420,0,560)
panel.Position = UDim2.new(0.5,-210,0,60)
panel.BackgroundColor3 = Color3.fromRGB(10,10,16)
panel.BorderSizePixel = 0
panel.Visible = false
panel.ZIndex = 50
panel.Parent = screenGui
C(panel,12)
S(panel,Color3.fromRGB(60,30,100),2)

-- Title bar
local titleBar = Instance.new("Frame")
titleBar.Size = UDim2.new(1,0,0,50)
titleBar.BackgroundColor3 = Color3.fromRGB(20,12,38)
titleBar.BorderSizePixel = 0
titleBar.ZIndex = 51
titleBar.Parent = panel
C(titleBar,12)

local titleLabel = Instance.new("TextLabel")
titleLabel.Size = UDim2.new(1,-50,1,0)
titleLabel.Position = UDim2.new(0,14,0,0)
titleLabel.BackgroundTransparency = 1
titleLabel.TextColor3 = Color3.fromRGB(200,160,255)
titleLabel.TextScaled = true
titleLabel.Font = Enum.Font.GothamBold
titleLabel.Text = "Floor History"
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

-- Column headers
local headerRow = Instance.new("Frame")
headerRow.Size = UDim2.new(1,-16,0,28)
headerRow.Position = UDim2.new(0,8,0,54)
headerRow.BackgroundColor3 = Color3.fromRGB(22,14,40)
headerRow.BorderSizePixel = 0
headerRow.ZIndex = 51
headerRow.Parent = panel
C(headerRow,5)

local function MakeHdr(text, xPos, w)
	local l = Instance.new("TextLabel")
	l.Size = UDim2.new(0,w,1,0)
	l.Position = UDim2.new(0,xPos,0,0)
	l.BackgroundTransparency = 1
	l.TextColor3 = Color3.fromRGB(160,140,200)
	l.TextScaled = true
	l.Font = Enum.Font.GothamBold
	l.Text = text
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.ZIndex = 52
	l.Parent = headerRow
end
MakeHdr("#",        6,   30)
MakeHdr("Floor",   42,   80)
MakeHdr("Killed By",128, 180)
MakeHdr("Time",    314,  90)

-- Scroll list
local listScroll = Instance.new("ScrollingFrame")
listScroll.Size = UDim2.new(1,-16,1,-90)
listScroll.Position = UDim2.new(0,8,0,86)
listScroll.BackgroundTransparency = 1
listScroll.BorderSizePixel = 0
listScroll.ScrollBarThickness = 5
listScroll.CanvasSize = UDim2.new(0,0,0,0)
listScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
listScroll.ZIndex = 51
listScroll.Parent = panel

local listLayout = Instance.new("UIListLayout")
listLayout.Padding = UDim.new(0,4)
listLayout.SortOrder = Enum.SortOrder.LayoutOrder
listLayout.Parent = listScroll

local emptyLabel = Instance.new("TextLabel")
emptyLabel.Size = UDim2.new(1,0,0,60)
emptyLabel.BackgroundTransparency = 1
emptyLabel.TextColor3 = Color3.fromRGB(100,90,130)
emptyLabel.TextScaled = true
emptyLabel.Font = Enum.Font.Gotham
emptyLabel.Text = "No wipes recorded yet.\nSurvive a floor first!"
emptyLabel.ZIndex = 52
emptyLabel.Parent = listScroll

-- ============================================================
-- ROW BUILDER
-- ============================================================
local function FormatTime(timestamp)
	if not timestamp then return "—" end
	local diff = os.time() - timestamp
	if diff < 60 then return diff.."s ago"
	elseif diff < 3600 then return math.floor(diff/60).."m ago"
	elseif diff < 86400 then return math.floor(diff/3600).."h ago"
	else return math.floor(diff/86400).."d ago" end
end

local function IsBossKill(killedBy)
	return killedBy and killedBy:sub(1,4) == "BOSS"
end

local function MakeRow(idx, entry)
	local isBoss = IsBossKill(entry.killedBy)
	local row = Instance.new("Frame")
	row.Size = UDim2.new(1,0,0,44)
	row.BackgroundColor3 = isBoss and Color3.fromRGB(30,10,10) or Color3.fromRGB(16,12,26)
	row.BackgroundTransparency = 0.2
	row.BorderSizePixel = 0
	row.LayoutOrder = idx
	row.ZIndex = 52
	C(row,6)
	if isBoss then S(row, Color3.fromRGB(200,50,50), 1.5)
	else S(row, Color3.fromRGB(60,40,90), 1) end

	-- Index number
	local idxL = Instance.new("TextLabel")
	idxL.Size = UDim2.new(0,30,1,0)
	idxL.Position = UDim2.new(0,6,0,0)
	idxL.BackgroundTransparency = 1
	idxL.TextColor3 = Color3.fromRGB(120,110,150)
	idxL.TextScaled = true
	idxL.Font = Enum.Font.Gotham
	idxL.Text = "#"..idx
	idxL.ZIndex = 53
	idxL.Parent = row

	-- Floor reached
	local floorL = Instance.new("TextLabel")
	floorL.Size = UDim2.new(0,80,1,0)
	floorL.Position = UDim2.new(0,42,0,0)
	floorL.BackgroundTransparency = 1
	floorL.TextColor3 = Color3.fromRGB(255,220,50)
	floorL.TextScaled = true
	floorL.Font = Enum.Font.GothamBold
	floorL.Text = "Floor "..(entry.floor or "?")
	floorL.TextXAlignment = Enum.TextXAlignment.Left
	floorL.ZIndex = 53
	floorL.Parent = row

	-- Killed by
	local killL = Instance.new("TextLabel")
	killL.Size = UDim2.new(0,180,1,0)
	killL.Position = UDim2.new(0,128,0,0)
	killL.BackgroundTransparency = 1
	killL.TextColor3 = isBoss and Color3.fromRGB(255,80,80) or Color3.fromRGB(220,150,150)
	killL.TextScaled = true
	killL.Font = Enum.Font.Gotham
	killL.Text = entry.killedBy or "Unknown"
	killL.TextXAlignment = Enum.TextXAlignment.Left
	killL.TextTruncate = Enum.TextTruncate.AtEnd
	killL.ZIndex = 53
	killL.Parent = row

	-- Time ago
	local timeL = Instance.new("TextLabel")
	timeL.Size = UDim2.new(0,90,1,0)
	timeL.Position = UDim2.new(0,314,0,0)
	timeL.BackgroundTransparency = 1
	timeL.TextColor3 = Color3.fromRGB(140,130,160)
	timeL.TextScaled = true
	timeL.Font = Enum.Font.Gotham
	timeL.Text = FormatTime(entry.timestamp)
	timeL.ZIndex = 53
	timeL.Parent = row

	return row
end

-- ============================================================
-- RENDER
-- ============================================================
local function RenderHistory()
	for _, c in ipairs(listScroll:GetChildren()) do
		if c:IsA("Frame") then c:Destroy() end
	end
	if #historyData == 0 then
		emptyLabel.Visible = true
		return
	end
	emptyLabel.Visible = false
	for i, entry in ipairs(historyData) do
		MakeRow(i, entry).Parent = listScroll
	end
end

-- ============================================================
-- CONNECTIONS
-- ============================================================
FloorHistoryRE.OnClientEvent:Connect(function(history)
	historyData = history or {}
	-- FIX: isOpen is now correctly tracked, so live server pushes
	-- will re-render the list while the panel is open
	if isOpen then RenderHistory() end
end)

closeBtn.Activated:Connect(function()
	-- FIX: isOpen managed here only via the Visible signal below,
	-- so we just hide the panel and let the signal handle the flag
	panel.Visible = false
	local _ef = playerGui:FindFirstChild("UIEvents")
	local _cu = _ef and _ef:FindFirstChild("CloseUI")
	if _cu then _cu:Fire("FloorHistoryUI") end
end)

-- FIX: isOpen is now correctly set to true on open and false on close.
-- Previously isOpen was never set to true anywhere, so live data
-- pushes from the server never triggered a re-render.
panel:GetPropertyChangedSignal("Visible"):Connect(function()
	if panel.Visible then
		isOpen = true
		RenderHistory()
	else
		isOpen = false
	end
end)
