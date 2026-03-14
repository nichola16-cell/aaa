
-- PauseUI.lua
-- Pause button and overlay

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local PauseRE  = Remotes:WaitForChild("PauseGame")
local ResumeRE = Remotes:WaitForChild("ResumeGame")

local isPaused = false

-- Main ScreenGui
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "PauseUI"
screenGui.ResetOnSpawn = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.DisplayOrder = 20  -- above UIManager (5) and FloorUI (3)
screenGui.Parent = playerGui

-- Pause button (bottom-right corner so it never overlaps any panel)
local pauseBtn = Instance.new("TextButton")
pauseBtn.Name = "PauseButton"
pauseBtn.Size = UDim2.new(0, 48, 0, 36)
pauseBtn.Position = UDim2.new(1, -58, 1, -48)  -- bottom-right, clear of battle HUD
pauseBtn.BackgroundColor3 = Color3.fromRGB(30, 30, 45)
pauseBtn.BackgroundTransparency = 0.2
pauseBtn.Text = "II"
pauseBtn.TextSize = 16
pauseBtn.Font = Enum.Font.GothamBold
pauseBtn.TextColor3 = Color3.fromRGB(200, 200, 255)
pauseBtn.BorderSizePixel = 0
pauseBtn.ZIndex = 50
pauseBtn.Parent = screenGui
local pbStroke = Instance.new("UIStroke") pbStroke.Color=Color3.fromRGB(80,80,130) pbStroke.Thickness=1.5 pbStroke.Parent=pauseBtn

local btnCorner = Instance.new("UICorner")
btnCorner.CornerRadius = UDim.new(0, 6)
btnCorner.Parent = pauseBtn

-- Full-screen pause overlay
local overlay = Instance.new("Frame")
overlay.Name = "PauseOverlay"
overlay.Size = UDim2.new(1, 0, 1, 0)
overlay.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
overlay.BackgroundTransparency = 0.5
overlay.Visible = false
overlay.ZIndex = 100
overlay.Parent = screenGui

local pauseTitle = Instance.new("TextLabel")
pauseTitle.Size = UDim2.new(0, 300, 0, 80)
pauseTitle.Position = UDim2.new(0.5, -150, 0.35, 0)
pauseTitle.BackgroundTransparency = 1
pauseTitle.TextColor3 = Color3.fromRGB(255, 255, 255)
pauseTitle.TextScaled = true
pauseTitle.Font = Enum.Font.GothamBold
pauseTitle.Text = "PAUSED"
pauseTitle.ZIndex = 21
pauseTitle.Parent = overlay

local resumeBtn = Instance.new("TextButton")
resumeBtn.Size = UDim2.new(0, 200, 0, 60)
resumeBtn.Position = UDim2.new(0.5, -100, 0.5, 0)
resumeBtn.BackgroundColor3 = Color3.fromRGB(60, 180, 60)
resumeBtn.Text = "Resume"
resumeBtn.TextSize = 22
resumeBtn.Font = Enum.Font.GothamBold
resumeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
resumeBtn.BorderSizePixel = 0
resumeBtn.ZIndex = 21
resumeBtn.Parent = overlay

local resumeCorner = Instance.new("UICorner")
resumeCorner.CornerRadius = UDim.new(0, 8)
resumeCorner.Parent = resumeBtn

local function SetPaused(paused)
	isPaused = paused
	overlay.Visible = paused
	pauseBtn.Text = paused and ">" or "II"
	if paused then
		PauseRE:FireServer()
	else
		ResumeRE:FireServer()
	end
end

pauseBtn.Activated:Connect(function()
	SetPaused(not isPaused)
end)

resumeBtn.Activated:Connect(function()
	SetPaused(false)
end)

-- Keyboard shortcut: Escape key
UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed then return end
	if input.KeyCode == Enum.KeyCode.Escape then
		SetPaused(not isPaused)
	end
end)
