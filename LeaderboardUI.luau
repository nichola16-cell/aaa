-- LeaderboardUI.lua
local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local player    = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local Remotes   = ReplicatedStorage:WaitForChild("Remotes")
local GetLeaderboardRF = Remotes:WaitForChild("GetLeaderboard")

local isOpen    = false
local isLoading = false

local function C(p,r) local c=Instance.new("UICorner") c.CornerRadius=UDim.new(0,r or 8) c.Parent=p end
local function S(p,col,t) local s=Instance.new("UIStroke") s.Color=col s.Thickness=t or 1.5 s.Parent=p end

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "LeaderboardUI"
screenGui.ResetOnSpawn = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.DisplayOrder = 10
screenGui.Parent = playerGui

-- UIManager controls panel.Visible directly

local panel = Instance.new("Frame")
panel.Name = "LeaderboardPanel"
panel.Size = UDim2.new(0,420,0,560)
panel.Position = UDim2.new(0.5,-210,0,60)
panel.BackgroundColor3 = Color3.fromRGB(13,13,18)
panel.BorderSizePixel = 0
panel.Visible = false
panel.ZIndex = 50
panel.Parent = screenGui
C(panel,12)
S(panel,Color3.fromRGB(60,100,180),2)

local titleBar = Instance.new("Frame")
titleBar.Size = UDim2.new(1,0,0,50)
titleBar.BackgroundColor3 = Color3.fromRGB(15,22,45)
titleBar.BorderSizePixel = 0
titleBar.ZIndex = 51
titleBar.Parent = panel
C(titleBar,12)

local titleLabel = Instance.new("TextLabel")
titleLabel.Size = UDim2.new(1,-90,1,0)
titleLabel.Position = UDim2.new(0,12,0,0)
titleLabel.BackgroundTransparency = 1
titleLabel.TextColor3 = Color3.fromRGB(255,215,50)
titleLabel.TextScaled = true
titleLabel.Font = Enum.Font.GothamBold
titleLabel.Text = "Top Floors"
titleLabel.TextXAlignment = Enum.TextXAlignment.Left
titleLabel.ZIndex = 52
titleLabel.Parent = titleBar

local refreshBtn = Instance.new("TextButton")
refreshBtn.Size = UDim2.new(0,34,0,34)
refreshBtn.Position = UDim2.new(1,-78,0,8)
refreshBtn.BackgroundColor3 = Color3.fromRGB(30,70,140)
refreshBtn.Text = "R"
refreshBtn.TextSize = 14
refreshBtn.Font = Enum.Font.GothamBold
refreshBtn.TextColor3 = Color3.fromRGB(180,210,255)
refreshBtn.BorderSizePixel = 0
refreshBtn.ZIndex = 52
refreshBtn.Parent = titleBar
C(refreshBtn,6)

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0,34,0,34)
closeBtn.Position = UDim2.new(1,-38,0,8)
closeBtn.BackgroundColor3 = Color3.fromRGB(180,50,50)
closeBtn.Text = "X"
closeBtn.TextSize = 14
closeBtn.Font = Enum.Font.GothamBold
closeBtn.TextColor3 = Color3.fromRGB(255,255,255)
closeBtn.BorderSizePixel = 0
closeBtn.ZIndex = 52
closeBtn.Parent = titleBar
C(closeBtn,5)

local headerRow = Instance.new("Frame")
headerRow.Size = UDim2.new(1,-16,0,28)
headerRow.Position = UDim2.new(0,8,0,54)
headerRow.BackgroundColor3 = Color3.fromRGB(18,28,55)
headerRow.BorderSizePixel = 0
headerRow.ZIndex = 51
headerRow.Parent = panel
C(headerRow,5)

local function MakeHdrLbl(text,x,w)
	local l=Instance.new("TextLabel") l.Size=UDim2.new(0,w,1,0) l.Position=UDim2.new(0,x,0,0)
	l.BackgroundTransparency=1 l.TextColor3=Color3.fromRGB(180,200,255) l.TextScaled=true
	l.Font=Enum.Font.GothamBold l.Text=text l.TextXAlignment=Enum.TextXAlignment.Left l.ZIndex=52 l.Parent=headerRow
end
MakeHdrLbl("Rank",6,50) MakeHdrLbl("Player",62,220) MakeHdrLbl("Floor",290,100)

local listScroll = Instance.new("ScrollingFrame")
listScroll.Size = UDim2.new(1,-16,1,-96)
listScroll.Position = UDim2.new(0,8,0,88)
listScroll.BackgroundTransparency = 1
listScroll.BorderSizePixel = 0
listScroll.ScrollBarThickness = 5
listScroll.CanvasSize = UDim2.new(0,0,0,0)
listScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
listScroll.ZIndex = 51
listScroll.Parent = panel
local ll=Instance.new("UIListLayout") ll.SortOrder=Enum.SortOrder.LayoutOrder ll.Padding=UDim.new(0,3) ll.Parent=listScroll

local statusLabel = Instance.new("TextLabel")
statusLabel.Size = UDim2.new(1,0,0,50)
statusLabel.BackgroundTransparency = 1
statusLabel.TextColor3 = Color3.fromRGB(150,150,180)
statusLabel.TextScaled = true
statusLabel.Font = Enum.Font.Gotham
statusLabel.Text = "Loading..."
statusLabel.ZIndex = 52
statusLabel.Visible = false
statusLabel.Parent = listScroll

local RANK_COLORS = {[1]=Color3.fromRGB(255,215,0),[2]=Color3.fromRGB(192,192,192),[3]=Color3.fromRGB(205,127,50)}

local function MakeRow(rank,displayName,floor,isMe)
	local row=Instance.new("Frame")
	row.Size=UDim2.new(1,0,0,36)
	row.BackgroundColor3=isMe and Color3.fromRGB(22,48,90) or Color3.fromRGB(16,16,26)
	row.BackgroundTransparency=isMe and 0.1 or 0.3
	row.BorderSizePixel=0
	row.LayoutOrder=rank
	row.ZIndex=52
	C(row,5)
	if isMe then S(row,Color3.fromRGB(80,140,255),1.5) end

	local rl=Instance.new("TextLabel") rl.Size=UDim2.new(0,50,1,0) rl.Position=UDim2.new(0,6,0,0)
	rl.BackgroundTransparency=1 rl.TextColor3=RANK_COLORS[rank] or Color3.fromRGB(180,180,200)
	rl.TextScaled=true rl.Font=rank<=3 and Enum.Font.GothamBold or Enum.Font.Gotham
	rl.Text=rank<=3 and ({"#1","#2","#3"})[rank] or ("#"..rank) rl.ZIndex=53 rl.Parent=row

	local nl=Instance.new("TextLabel") nl.Size=UDim2.new(0,220,1,0) nl.Position=UDim2.new(0,62,0,0)
	nl.BackgroundTransparency=1 nl.TextColor3=isMe and Color3.fromRGB(120,180,255) or Color3.fromRGB(220,220,220)
	nl.TextScaled=true nl.Font=isMe and Enum.Font.GothamBold or Enum.Font.Gotham
	nl.TextXAlignment=Enum.TextXAlignment.Left nl.Text=displayName..(isMe and " (You)" or "")
	nl.TextTruncate=Enum.TextTruncate.AtEnd nl.ZIndex=53 nl.Parent=row

	local fl=Instance.new("TextLabel") fl.Size=UDim2.new(0,100,1,0) fl.Position=UDim2.new(0,290,0,0)
	fl.BackgroundTransparency=1 fl.TextColor3=Color3.fromRGB(100,220,100) fl.TextScaled=true
	fl.Font=Enum.Font.GothamBold fl.Text="Floor "..floor fl.ZIndex=53 fl.Parent=row

	return row
end

local nameCache = {}
local function GetDisplayName(userId)
	if nameCache[userId] then return nameCache[userId] end
	local ok,name=pcall(function() return Players:GetNameFromUserIdAsync(tonumber(userId)) end)
	local dn=ok and name or ("Player_"..tostring(userId):sub(-4))
	nameCache[userId]=dn
	return dn
end

local function ClearList()
	for _,ch in ipairs(listScroll:GetChildren()) do if ch:IsA("Frame") then ch:Destroy() end end
end

local function LoadLeaderboard()
	if isLoading then return end
	isLoading=true
	ClearList()
	statusLabel.Visible=true statusLabel.Text="Loading..."
	refreshBtn.Text="..."
	task.spawn(function()
		local ok,entries=pcall(function() return GetLeaderboardRF:InvokeServer(1000) end)
		statusLabel.Visible=false
		if not ok or not entries or #entries==0 then
			statusLabel.Visible=true statusLabel.Text="No data yet. Complete floors to appear!"
			isLoading=false refreshBtn.Text="R" return
		end
		local myId=tostring(player.UserId)
		for _,entry in ipairs(entries) do
			local dn=GetDisplayName(entry.userId)
			local isMe=(entry.userId==myId)
			MakeRow(entry.rank,dn,entry.floor,isMe).Parent=listScroll
		end
		isLoading=false refreshBtn.Text="R"
	end)
end

closeBtn.Activated:Connect(function()
	isOpen=false panel.Visible=false
	do
		local _ef = playerGui:FindFirstChild("UIEvents")
		local _cu = _ef and _ef:FindFirstChild("CloseUI")
		if _cu then _cu:Fire("LeaderboardUI") end
	end
end)
refreshBtn.Activated:Connect(function()
	if isOpen then LoadLeaderboard() end
end)

-- Auto-refresh every 30 seconds
task.spawn(function()
	while true do
		task.wait(30)
		if isOpen then LoadLeaderboard() end
	end
end)
-- Trigger load when UIManager makes panel visible
panel:GetPropertyChangedSignal("Visible"):Connect(function()
	if panel.Visible then LoadLeaderboard() end
end)
