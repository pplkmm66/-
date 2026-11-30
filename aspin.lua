-- 持续抽奖按钮脚本
-- 放置在 StarterPlayerScripts 或 StarterGui 中的 LocalScript

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- ========== 配置区 ==========
local INTERVAL = 0.5 -- 抽奖间隔（秒）
local BUTTON_SIZE = UDim2.new(0, 60, 0, 60) -- 按钮大小（小一些）
local BUTTON_POSITION = UDim2.new(1, -80, 1, -80) -- 右下角位置
-- ============================

-- 创建 ScreenGui
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "AutoRollGui"
screenGui.ResetOnSpawn = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.Parent = playerGui

-- 创建按钮
local button = Instance.new("TextButton")
button.Name = "AutoRollButton"
button.Size = BUTTON_SIZE
button.Position = BUTTON_POSITION
button.AnchorPoint = Vector2.new(1, 1) -- 以右下角为锚点
button.BackgroundColor3 = Color3.fromRGB(60, 60, 60)
button.BackgroundTransparency = 0.2
button.BorderSizePixel = 0
button.Text = "抽奖"
button.TextColor3 = Color3.fromRGB(255, 255, 255)
button.TextScaled = true
button.Font = Enum.Font.GothamBold
button.AutoButtonColor = true
button.Parent = screenGui

-- 圆角
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0.5, 0) -- 圆形
corner.Parent = button

-- 边框（可选，用于美观）
local stroke = Instance.new("UIStroke")
stroke.Color = Color3.fromRGB(100, 200, 100)
stroke.Thickness = 2
stroke.Parent = button

-- ========== 状态变量 ==========
local isRunning = false
local runToken = 0 -- 用于取消旧循环
local currentThread = nil

-- ========== 抽奖函数 ==========
local function doRoll()
    local args = {
        50,
        "cloverrivals",
        [5] = "normal"
    }
    
    -- 安全调用，防止报错中断循环
    local success, err = pcall(function()
        ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Roll"):InvokeServer(unpack(args))
    end)
    
    if not success then
        warn("[自动抽奖] 调用失败: " .. tostring(err))
    end
end

-- ========== 更新按钮外观 ==========
local function updateButtonAppearance()
    if isRunning then
        button.Text = "停止"
        button.BackgroundColor3 = Color3.fromRGB(200, 50, 50)
        stroke.Color = Color3.fromRGB(255, 100, 100)
    else
        button.Text = "抽奖"
        button.BackgroundColor3 = Color3.fromRGB(60, 60, 60)
        stroke.Color = Color3.fromRGB(100, 200, 100)
    end
end

-- ========== 启动循环 ==========
local function startLoop()
    if isRunning then return end
    isRunning = true
    updateButtonAppearance()
    
    runToken = runToken + 1
    local myToken = runToken
    
    currentThread = task.spawn(function()
        while isRunning and runToken == myToken do
            doRoll()
            task.wait(INTERVAL)
        end
    end)
end

-- ========== 停止循环 ==========
local function stopLoop()
    if not isRunning then return end
    isRunning = false
    runToken = runToken + 1 -- 使旧循环失效
    updateButtonAppearance()
end

-- ========== 按钮点击事件 ==========
button.MouseButton1Click:Connect(function()
    if isRunning then
        stopLoop()
    else
        startLoop()
    end
end)

-- 可选：触摸设备支持（TextButton 默认支持触摸点击）
-- 按钮在移动端同样可以点击

print("[自动抽奖] 脚本已加载，按钮位于右下角。")
