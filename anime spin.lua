-- 最简自动孵化脚本 (固定 0.3s 间隔)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

-- 防止重复加载旧界面
local G = getgenv and getgenv() or _G
if G.__SimpleHatchStop then pcall(G.__SimpleHatchStop) end

local isRunning = false
local loopThread = nil
local INTERVAL = 0.3 -- 固定间隔 0.3 秒

-- 核心执行函数
local function runHatch()
    local args = {
        "Magma",
        3
    }
    pcall(function()
        ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Hatch"):InvokeServer(unpack(args))
    end)
end

local function stopLoop()
    isRunning = false
    if loopThread then
        task.cancel(loopThread)
        loopThread = nil
    end
end

local function startLoop()
    if isRunning then return end
    isRunning = true
    loopThread = task.spawn(function()
        while isRunning do
            runHatch()
            task.wait(INTERVAL)
        end
    end)
end

-- 创建界面
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "SimpleHatchUI"
ScreenGui.ResetOnSpawn = false
ScreenGui.Parent = PlayerGui

local Btn = Instance.new("TextButton")
Btn.Size = UDim2.new(0, 130, 0, 50)
Btn.Position = UDim2.new(0, 40, 0, 120)
Btn.BackgroundColor3 = Color3.fromRGB(60, 60, 75)
Btn.Text = "开始 (0.3s)"
Btn.TextColor3 = Color3.fromRGB(255, 255, 255)
Btn.TextSize = 16
Btn.Font = Enum.Font.SourceSansBold
Btn.Parent = ScreenGui

local Corner = Instance.new("UICorner")
Corner.CornerRadius = UDim.new(0, 10)
Corner.Parent = Btn

-- 点击切换开关
Btn.MouseButton1Click:Connect(function()
    if isRunning then
        stopLoop()
        Btn.Text = "开始 (0.3s)"
        Btn.BackgroundColor3 = Color3.fromRGB(60, 60, 75)
    else
        startLoop()
        Btn.Text = "停止中..."
        Btn.BackgroundColor3 = Color3.fromRGB(80, 200, 130)
    end
end)

-- 拖动支持
local dragging, dragStart, startPos, dragConn
Btn.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPos = Btn.Position
        if dragConn then dragConn:Disconnect() end
        dragConn = input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then
                dragging = false
                if dragConn then dragConn:Disconnect() dragConn = nil end
            end
        end)
    end
end)

game:GetService("UserInputService").InputChanged:Connect(function(input)
    if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        local delta = input.Position - dragStart
        Btn.Position = UDim2.new(
            startPos.X.Scale, startPos.X.Offset + delta.X,
            startPos.Y.Scale, startPos.Y.Offset + delta.Y
        )
    end
end)

-- 关闭/重载时清理
G.__SimpleHatchStop = function()
    stopLoop()
    if ScreenGui and ScreenGui.Parent then
        ScreenGui:Destroy()
    end
end
