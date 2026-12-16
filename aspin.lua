-- ==========================================
-- WindUI 全功能面板 (手动保存 + 启动控制 + 安全兑换)
-- ==========================================
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local player = Players.LocalPlayer
local HttpService = game:GetService("HttpService")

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
    Title = "Brawl 辅助",
    Author = "Auto Script",
    Folder = "BrawlAutoConfig", 
    Size = UDim2.fromOffset(450, 360), 
    Theme = "Dark",
    SideBarWidth = 140,
})

-- 3. 创建标签页
local MainTab = Window:Tab({ Title = "自动化", Icon = "rbxassetid://10734968037" })
local ConfigTab = Window:Tab({ Title = "配置管理", Icon = "rbxassetid://10734968037" })

-- ==========================================
-- 逻辑状态与线程管理
-- ==========================================
local runningStates = { Pool1 = false, Pool2 = false, Raid = false, Redeem = false }
local threads = { Pool1 = nil, Pool2 = nil, Raid = nil, Redeem = nil }

-- 卡池1 已更换为 queenshounds
local argsPool1 = { 50, "queenshounds", [5] = "normal" }
local argsPool2 = { 50, [5] = "normal", [4] = "tempest" }

-- UI 元素全局变量 (用于保存状态和读取状态)
local Toggles = { Pool1 = nil, Pool2 = nil, Raid = nil, Redeem = nil }

-- ==========================================
-- 功能核心逻辑
-- ==========================================
local function startLoop(poolName, args)
    if runningStates[poolName] then return end
    runningStates[poolName] = true
    threads[poolName] = task.spawn(function()
        while runningStates[poolName] do
            pcall(function()
                ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Roll"):InvokeServer(unpack(args))
            end)
            task.wait(0.5)
        end
    end)
end

local function stopLoop(poolName)
    if not runningStates[poolName] then return end
    runningStates[poolName] = false
    if threads[poolName] then
        task.cancel(threads[poolName])
        threads[poolName] = nil
    end
end

local function runRedeem()
    if runningStates.Redeem then return end
    runningStates.Redeem = true
    threads.Redeem = task.spawn(function()
        local codes = { "QOLUPDATE", "THANKS1K", "SORRY4BUGS", "RELEASE", "THANK YOU", "PIXELLEGENDS", "UPDATE2", "UPDATE3!", "THANKYOU1" }
        for _, code in ipairs(codes) do
            if not runningStates.Redeem then break end
            pcall(function()
                ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Code"):InvokeServer(code)
            end)
            task.wait(0.5)
        end
        runningStates.Redeem = false
        WindUI:Notify({ Title = "兑换完成", Content = "已尝试提交所有兑换码！", Duration = 5 })
        if Toggles.Redeem then Toggles.Redeem:Set(false) end
    end)
end

local function stopRedeem()
    runningStates.Redeem = false
    if threads.Redeem then
        task.cancel(threads.Redeem)
        threads.Redeem = nil
    end
end

local function startRaidLoop()
    if runningStates.Raid then return end
    runningStates.Raid = true
    threads.Raid = task.spawn(function()
        while runningStates.Raid do
            pcall(function()
                ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Raid"):InvokeServer("create", 1, "raid_gun")
            end)
            task.wait(0.1)
            pcall(function()
                ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Raid"):InvokeServer("start")
            end)
            task.wait(0.4)
        end
    end)
end

local function stopRaidLoop()
    if not runningStates.Raid then return end
    runningStates.Raid = false
    if threads.Raid then
        task.cancel(threads.Raid)
        threads.Raid = nil
    end
end

-- ==========================================
-- 创建 UI 开关 (绑定到变量上)
-- ==========================================
Toggles.Pool1 = MainTab:Toggle({
    Title = "卡池 1 持续抽奖", Desc = "开启后每 0.5 秒自动抽 queenshounds",
    Icon = "rbxassetid://10734968037", Default = false,
    Callback = function(state) if state then startLoop("Pool1", argsPool1) else stopLoop("Pool1") end end
})

Toggles.Pool2 = MainTab:Toggle({
    Title = "卡池 2 持续抽奖", Desc = "开启后每 0.5 秒自动抽 tempest",
    Icon = "rbxassetid://10734968037", Default = false,
    Callback = function(state) if state then startLoop("Pool2", argsPool2) else stopLoop("Pool2") end end
})

Toggles.Raid = MainTab:Toggle({
    Title = "自动快速单人突袭", Desc = "暴力循环：建房->开始->等待",
    Icon = "rbxassetid://10734968037", Default = false,
    Callback = function(state) if state then startRaidLoop() else stopRaidLoop() end end
})

Toggles.Redeem = MainTab:Toggle({
    Title = "一键兑换所有兑换码", Desc = "开启后开始兑换，完成后自动关闭",
    Icon = "rbxassetid://10734968037", Default = false,
    Callback = function(state) if state then runRedeem() else stopRedeem() end end
})

-- ==========================================
-- 配置管理 (手动保存与加载)
-- ==========================================
local ConfigFile = "AutoSave_Config.json"
local autoRunToggle = nil
local dataToSave = nil

local function saveConfig()
    dataToSave = {
        Pool1 = Toggles.Pool1:Get(),
        Pool2 = Toggles.Pool2:Get(),
        Raid = Toggles.Raid:Get(),
        Redeem = false,
        AutoRun = autoRunToggle:Get()
    }
    writefile(ConfigFile, HttpService:JSONEncode(dataToSave))
    WindUI:Notify({ Title = "成功", Content = "当前状态已保存！", Duration = 3 })
end

local function loadConfig(isStartup)
    if isfile(ConfigFile) then
        local success, content = pcall(readfile, ConfigFile)
        if success and content then
            local successDecode, data = pcall(HttpService.JSONDecode, HttpService, content)
            if successDecode and data then
                if autoRunToggle and data.AutoRun ~= nil then
                    autoRunToggle:Set(data.AutoRun, true)
                end

                if isStartup and data.AutoRun then
                    if data.Pool1 then Toggles.Pool1:Set(true) end
                    if data.Pool2 then Toggles.Pool2:Set(true) end
                    if data.Raid then Toggles.Raid:Set(true) end
                elseif not isStartup then
                    if data.Pool1 then Toggles.Pool1:Set(true) else Toggles.Pool1:Set(false) end
                    if data.Pool2 then Toggles.Pool2:Set(true) else Toggles.Pool2:Set(false) end
                    if data.Raid then Toggles.Raid:Set(true) else Toggles.Raid:Set(false) end
                end
                return data
            end
        end
    end
    return nil
end

-- 配置管理标签页 UI
autoRunToggle = ConfigTab:Toggle({
    Title = "启动时自动应用保存的开关",
    Desc = "开启后，下次进游戏注入脚本将自动运行保存时开着的功能",
    Icon = "rbxassetid://10734968037",
    Default = false,
    Callback = function(state)
        saveConfig()
    end
})

ConfigTab:Button({
    Title = "保存当前配置",
    Desc = "点一下将当前各功能的开关状态保存到本地",
    Icon = "rbxassetid://10734968037",
    Callback = function()
        saveConfig()
    end
})

ConfigTab:Button({
    Title = "手动读取配置",
    Desc = "点一下立刻载入上次保存的状态（强制覆盖当前状态）",
    Icon = "rbxassetid://10734968037",
    Callback = function()
        local data = loadConfig(false)
        if data then
            WindUI:Notify({ Title = "成功", Content = "已手动读取配置！", Duration = 3 })
        else
            WindUI:Notify({ Title = "失败", Content = "找不到保存的配置文件！", Duration = 3 })
        end
    end
})

-- ==========================================
-- 启动初始化
-- ==========================================
task.spawn(function()
    task.wait(1)
    loadConfig(true) 
end)

task.delay(1.5, function()
    pcall(function()
        Window:Minimize()
    end)
end)
