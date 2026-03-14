-- AttributeUI.lua
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local SpendAttributeRE = Remotes:WaitForChild("SpendAttribute")
local AttributeSyncRE  = Remotes:WaitForChild("AttributeSync")
local SacrificeSyncRE  = Remotes:WaitForChild("SacrificeSync")  -- FIX: listen for sacrifice HP updates

-- Mirrors Attributes.lua constants (kept local to avoid a shared module require on the client)
local BASE_HP      = 100
local HP_PER_POINT = 10  -- matches Attributes.PointValue.HP

local currentData      = nil
local sacrificedHP     = 0   -- FIX: tracks permanent HP bonus from gold sacrifice
local isOpen           = false

local function C(p,r) local c=Instance.new("UICorner") c.CornerRadius=UDim.new(0,r or 8) c.Parent=p end
local function S(p,col,t) local s=Instance.new("UIStroke") s.Color=col s.Thickness=t or 1.5 s.Parent=p end

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "AttributeUI"
screenGui.ResetOnSpawn = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.DisplayOrder = 10
screenGui.Parent = playerGui

-- UIManager controls panel.Visible directly

local panel = Instance.new("Frame")
panel.Size = UDim2.new(0,300,0,380)
panel.Position = UDim2.new(0,10,0,60)
panel.BackgroundColor3 = Color3.fromRGB(13,13,18)
panel.BorderSizePixel = 0
panel.Visible = false
panel.ZIndex = 50
panel.Parent = screenGui
C(panel,10)
S(panel,Color3.fromRGB(40,70,120),1.5)

local titleBar = Instance.new("Frame")
titleBar.Size = UDim2.new(1,0,0,44)
titleBar.BackgroundColor3 = Color3.fromRGB(18,30,55)
titleBar.BorderSizePixel = 0
titleBar.ZIndex = 51
titleBar.Parent = panel
C(titleBar,10)

local titleLabel = Instance.new("TextLabel")
titleLabel.Size = UDim2.new(1,-40,1,0)
titleLabel.Position = UDim2.new(0,10,0,0)
titleLabel.BackgroundTransparency = 1
titleLabel.TextColor3 = Color3.fromRGB(160,200,255)
titleLabel.TextScaled = true
titleLabel.Font = Enum.Font.GothamBold
titleLabel.Text = "Attributes"
titleLabel.ZIndex = 52
titleLabel.Parent = titleBar

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0,32,0,32)
closeBtn.Position = UDim2.new(1,-36,0,6)
closeBtn.BackgroundColor3 = Color3.fromRGB(180,50,50)
closeBtn.Text = "X"
closeBtn.TextSize = 14
closeBtn.Font = Enum.Font.GothamBold
closeBtn.TextColor3 = Color3.fromRGB(255,255,255)
closeBtn.BorderSizePixel = 0
closeBtn.ZIndex = 52
closeBtn.Parent = titleBar
C(closeBtn,5)

local availableLabel = Instance.new("TextLabel")
availableLabel.Name = "AvailablePoints"
availableLabel.Size = UDim2.new(1,-20,0,30)
availableLabel.Position = UDim2.new(0,10,0,50)
availableLabel.BackgroundTransparency = 1
availableLabel.TextColor3 = Color3.fromRGB(100,220,100)
availableLabel.TextScaled = true
availableLabel.Font = Enum.Font.GothamBold
availableLabel.Text = "Points Available: 0"
availableLabel.ZIndex = 51
availableLabel.Parent = panel

local statRows = {}
local STATS = {"HP","Attack","Defense"}
local STAT_LABELS = {HP="HP",Attack="Attack",Defense="Defense"}

for i, stat in ipairs(STATS) do
	local row = Instance.new("Frame")
	row.Size = UDim2.new(1,-20,0,70)
	row.Position = UDim2.new(0,10,0,88+(i-1)*82)
	row.BackgroundColor3 = Color3.fromRGB(18,22,36)
	row.BorderSizePixel = 0
	row.ZIndex = 51
	row.Parent = panel
	C(row,7)
	S(row,Color3.fromRGB(40,60,100),1)

	local statLabel = Instance.new("TextLabel")
	statLabel.Name = "StatLabel"
	statLabel.Size = UDim2.new(0.65,0,1,0)
	statLabel.Position = UDim2.new(0,10,0,0)
	statLabel.BackgroundTransparency = 1
	statLabel.TextColor3 = Color3.fromRGB(200,220,255)
	statLabel.TextScaled = true
	statLabel.Font = Enum.Font.Gotham
	statLabel.Text = STAT_LABELS[stat]..": 0"
	statLabel.TextXAlignment = Enum.TextXAlignment.Left
	statLabel.ZIndex = 52
	statLabel.Parent = row

	local addBtn = Instance.new("TextButton")
	addBtn.Size = UDim2.new(0,50,0,40)
	addBtn.Position = UDim2.new(1,-55,0.5,-20)
	addBtn.BackgroundColor3 = Color3.fromRGB(50,150,50)
	addBtn.Text = "+"
	addBtn.TextSize = 22
	addBtn.Font = Enum.Font.GothamBold
	addBtn.TextColor3 = Color3.fromRGB(255,255,255)
	addBtn.BorderSizePixel = 0
	addBtn.ZIndex = 52
	addBtn.Parent = row
	C(addBtn,6)
	addBtn.Activated:Connect(function() SpendAttributeRE:FireServer(stat) end)

	statRows[stat] = {label=statLabel, btn=addBtn}
end

-- FIX: For HP, show total effective Max HP including sacrifice bonus
-- so the player can see the full picture in one place.
-- Format: "HP: 3 pts  ?  Max HP: 130"  (base 100 + 3*10 + 0 sacrifice)
-- or:     "HP: 3 pts  ?  Max HP: 135"  (+ 5 sacrifice HP)
local function FormatHPLabel(spentPoints)
	local fromPoints   = spentPoints * HP_PER_POINT
	local total        = BASE_HP + fromPoints + sacrificedHP
	if sacrificedHP > 0 then
		return string.format("HP: %d pts  ?  %d total  (+%d sacrifice)", spentPoints, total, sacrificedHP)
	else
		return string.format("HP: %d pts  ?  %d total", spentPoints, total)
	end
end

local function Render(data)
	if not data then return end
	availableLabel.Text = "Points Available: "..(data.availablePoints or 0)
	for _, stat in ipairs(STATS) do
		local spent = data.attributes and data.attributes[stat] or 0
		if stat == "HP" then
			-- FIX: HP row shows total max HP so sacrifice gains are visible here
			statRows[stat].label.Text = FormatHPLabel(spent)
		else
			statRows[stat].label.Text = STAT_LABELS[stat]..": "..spent
		end
		statRows[stat].btn.BackgroundColor3 = (data.availablePoints or 0) > 0
			and Color3.fromRGB(50,150,50) or Color3.fromRGB(60,60,60)
	end
end

AttributeSyncRE.OnClientEvent:Connect(function(data)
	currentData = data
	if isOpen then Render(data) end
end)

-- FIX: Listen for sacrifice syncs so the HP row updates immediately
-- when the player sacrifices gold, even without reopening the panel.
SacrificeSyncRE.OnClientEvent:Connect(function(data)
	if data and data.sacrificedHP ~= nil then
		sacrificedHP = data.sacrificedHP
		if isOpen and currentData then Render(currentData) end
	end
end)

closeBtn.Activated:Connect(function()
	panel.Visible = false
	local _ef = playerGui:FindFirstChild("UIEvents")
	local _cu = _ef and _ef:FindFirstChild("CloseUI")
	if _cu then _cu:Fire("AttributeUI") end
end)

-- FIX: isOpen tracked via Visible signal (same pattern as other panels)
panel:GetPropertyChangedSignal("Visible"):Connect(function()
	if panel.Visible then
		isOpen = true
		if currentData then Render(currentData) end
	else
		isOpen = false
	end
end)
