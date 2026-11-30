-- 持续抽奖 WindUI 版
-- 使用滑动开关控制自动抽奖

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer

-- ==========================================
-- 内置一份轻量级 WindUI 库 (防止执行器没自带)
-- ==========================================
local WindUI = loadstring(game:HttpGet("https://raw.githubusercontent.com/Footagesus/WindUI/main/dist/main.lua"))()

-- 创建窗口
local Window = WindUI:CreateWindow({
    Title = "小游戏辅助",
    Icon = "rbxassetid://10734948341", -- 随便找了个图标
    Author = "Auto Roll",
    Folder = "AutoRollScript",
    Size = UDim2.fromOffset(500, 300),
    Transparent = true,
    Theme = "Dark",
    SideBarWidth = 180,
    HasOutline = true,
})

-- 创建标签页
local Tab = Window:Tab({ Title = "自动抽奖", Icon = "rbxassetid://10734968037" })

-- ==========================================
-- 核心逻辑
-- ==========================================
local isRunning = false
local runToken = 0

local function doRoll()
    local args = {
        50,
        "cloverrivals",
        [5] = "normal"
    }
    
    -- 安全调用，防止报错中断
    local success, err = pcall(function()
        ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Roll"):InvokeServer(unpack(args))
    end)
    
    if not success then
        warn("[自动抽奖] 调用失败: " .. tostring(err))
    end
end

-- 开启循环
local function startLoop()
    if isRunning then return end
    isRunning = true
    runToken = runToken + 1
    local myToken = runToken
    
    task.spawn(function()
        while isRunning and runToken == myToken do
            doRoll()
            task.wait(0.5) -- 0.5秒间隔
        end
    end)
    print("[自动抽奖] 已开始")
end

-- 停止循环
local function stopLoop()
    if not isRunning then return end
    isRunning = false
    runToken = runToken + 1
    print("[自动抽奖] 已停止")
end

-- ==========================================
-- 添加滑动开关 (Toggle)
-- ==========================================
Tab:Toggle({
    Title = "自动抽奖",
    Desc = "开启后每 0.5 秒自动抽一次",
    Icon = "rbxassetid://10734968037",
    Type = "Toggle",
    Default = false,
    Callback = function(state)
        if state then
            startLoop()
        else
            stopLoop()
        end
    end
})

print("[自动抽奖] WindUI 脚本已加载，请在界面中拨动开关。")
