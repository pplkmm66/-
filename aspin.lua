-- ==========================================
-- WindUI 双卡池自动抽奖控制面板
-- ==========================================
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- 1. 加载 WindUI 库
local WindUI
local success, err = pcall(function()
    WindUI = loadstring(game:HttpGet("https://raw.githubusercontent.com/Footagesus/WindUI/main/dist/main.lua"))()
end)

if not success or not WindUI then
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
    Folder = "AutoRollConfig", 
    Size = UDim2.fromOffset(450, 300), -- 稍微加高一点容纳两个开关
    Theme = "Dark",
    SideBarWidth = 140,
})

-- 3. 创建标签页
local MainTab = Window:Tab({
    Title = "自动化",
    Icon = "rbxassetid://10734968037", 
})

-- ==========================================
-- 核心抽奖逻辑 (支持多线程独立运行)
-- ==========================================
local runningStates = {
    Pool1 = false,
    Pool2 = false
}
local threads = {
    Pool1 = nil,
    Pool2 = nil
}

-- 参数配置
local argsPool1 = {
    50,
    "cloverrivals",
    [5] = "normal"
}

local argsPool2 = {
    50,
    [5] = "normal",
    [4] = "tempest"
}

-- 通用循环函数
local function startLoop(poolName, args)
    if runningStates[poolName] then return end
    runningStates[poolName] = true
    
    threads[poolName] = task.spawn(function()
        while runningStates[poolName] do
            pcall(function()
                ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Roll"):InvokeServer(unpack(args))
            end)
            task.wait(0.5) -- 0.5秒间隔
        end
    end)
    print("[自动抽奖] " .. poolName .. " 已开启")
end

local function stopLoop(poolName)
    if not runningStates[poolName] then return end
    runningStates[poolName] = false
    
    if threads[poolName] then
        task.cancel(threads[poolName])
        threads[poolName] = nil
    end
    print("[自动抽奖] " .. poolName .. " 已关闭")
end

-- ==========================================
-- 添加两个滑动开关到 WindUI
-- ==========================================

-- 卡池 1 开关
MainTab:Toggle({
    Title = "卡池 1 持续抽奖",
    Desc = "开启后每 0.5 秒自动抽 cloverrivals",
    Icon = "rbxassetid://10734968037",
    Default = false,
    Callback = function(state)
        if state then
            startLoop("Pool1", argsPool1)
        else
            stopLoop("Pool1")
        end
    end
})

-- 卡池 2 开关
MainTab:Toggle({
    Title = "卡池 2 持续抽奖",
    Desc = "开启后每 0.5 秒自动抽 tempest",
    Icon = "rbxassetid://10734968037",
    Default = false,
    Callback = function(state)
        if state then
            startLoop("Pool2", argsPool2)
        else
            stopLoop("Pool2")
        end
    end
})
