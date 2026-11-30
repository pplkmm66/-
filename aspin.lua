-- ==========================================
-- WindUI 自动抽奖控制面板 (修复版)
-- ==========================================
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- 1. 加载 WindUI 库 (带有防报错保护)
local WindUI
local success, err = pcall(function()
    WindUI = loadstring(game:HttpGet("https://raw.githubusercontent.com/Footagesus/WindUI/main/dist/main.lua"))()
end)

if not success or not WindUI then
    -- 如果 GitHub 的源被墙或执行器不支持，这里做备用提示
    return game:GetService("StarterGui"):SetCore("SendNotification", {
        Title = "加载失败",
        Text = "无法加载 WindUI 库，请检查网络或执行器。",
        Duration = 5
    })
end

-- 2. 创建窗口
local Window = WindUI:CreateWindow({
    Title = "抽奖辅助",
    Author = "Auto Roll",
    Folder = "AutoRollConfig", -- 用于保存配置的文件夹名
    Size = UDim2.fromOffset(450, 280), -- 适配手机屏幕的大小
    Theme = "Dark",
    SideBarWidth = 140,
})

-- 3. 创建标签页
local MainTab = Window:Tab({
    Title = "自动化",
    Icon = "rbxassetid://10734968037", 
})

-- ==========================================
-- 抽奖核心逻辑
-- ==========================================
local isRunning = false
local currentThread = nil

local function doRoll()
    -- 你原本的抽奖参数
    local args = {
        50,
        "cloverrivals",
        [5] = "normal"
    }
    
    -- 使用 pcall 防止服务器拒绝请求时导致整个循环崩溃
    pcall(function()
        ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Roll"):InvokeServer(unpack(args))
    end)
end

local function startRolling()
    if isRunning then return end
    isRunning = true
    
    currentThread = task.spawn(function()
        while isRunning do
            doRoll()
            task.wait(0.5) -- 0.5秒间隔
        end
    end)
    print("[自动抽奖] 已开始运行")
end

local function stopRolling()
    if not isRunning then return end
    isRunning = false
    
    if currentThread then
        task.cancel(currentThread)
        currentThread = nil
    end
    print("[自动抽奖] 已停止运行")
end

-- ==========================================
-- 添加滑动开关到 WindUI
-- ==========================================
MainTab:Toggle({
    Title = "持续抽奖",
    Desc = "开启后每 0.5 秒自动抽一次",
    Icon = "rbxassetid://10734968037",
    Default = false,
    Callback = function(state)
        if state then
            startRolling()
        else
            stopRolling()
        end
    end
})
