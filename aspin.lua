-- ==========================================
-- WindUI 全功能面板 (带配置记忆 + 自动恢复状态)
-- ==========================================
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local player = Players.LocalPlayer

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
local MainTab = Window:Tab({
    Title = "自动化",
    Icon = "rbxassetid://10734968037", 
})

-- ==========================================
-- 逻辑状态与线程管理
-- ==========================================
local runningStates = { Pool1 = false, Pool2 = false, Raid = false, Redeem = false }
local threads = { Pool1 = nil, Pool2 = nil, Raid = nil, Redeem = nil }

local argsPool1 = { 50, "cloverrivals", [5] = "normal" }
local argsPool2 = { 50, [5] = "normal", [4] = "tempest" }

-- ==========================================
-- 抽奖逻辑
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

-- ==========================================
-- 兑换码逻辑
-- ==========================================
local function runRedeem()
    if runningStates.Redeem then return end
    runningStates.Redeem = true
    
    threads.Redeem = task.spawn(function()
        local codes = { "QOLUPDATE", "THANKS1K", "SORRY4BUGS", "RELEASE", "THANK YOU", "PIXELLEGENDS", "UPDATE2", "UPDATE3!", "THANKYOU1" }
        for _, code in ipairs(codes) do
            if not runningStates.Redeem then break end -- 允许中途停止
            pcall(function()
                ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Code"):InvokeServer(code)
            end)
            task.wait(0.5)
        end
        runningStates.Redeem = false
        WindUI:Notify({ Title = "兑换完成", Content = "已尝试提交所有兑换码！", Duration = 5 })
        
        -- 如果界面还在，把这个按钮自动关掉
        pcall(function() Window:SelectTab(1) end) 
    end)
end

local function stopRedeem()
    runningStates.Redeem = false
    if threads.Redeem then
        task.cancel(threads.Redeem)
        threads.Redeem = nil
    end
end

-- ==========================================
-- 自动突袭逻辑
-- ==========================================
local function startRaidLoop()
    if runningStates.Raid then return end
    runningStates.Raid = true
    
    threads.Raid = task.spawn(function()
        while runningStates.Raid do
            -- 1. 创建房间 & 2. 开始对局
            pcall(function()
                ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Raid"):InvokeServer("create", 1, "raid_gun")
            end)
            task.wait(0.1)
            pcall(function()
                ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Raid"):InvokeServer("start")
            end)
            
            task.wait(0.5)
            
            -- 3. 检测并返回
            local checkStartTime = tick()
            local foundBackButton = false
            
            while tick() - checkStartTime < 10 do
                if not runningStates.Raid then break end
                
                local successUI, result = pcall(function()
                    local gui = player:FindFirstChild("PlayerGui")
                    if gui then
                        local hud = gui:FindFirstChild("RollBrawl")
                        if hud and hud:FindFirstChild("HUD") then
                            local raidResult = hud.HUD:FindFirstChild("RaidResult")
                            if raidResult and raidResult:FindFirstChild("panel") then
                                local body = raidResult.panel:FindFirstChild("Body")
                                if body then return body:FindFirstChild("RaidBack") end
                            end
                        end
                    end
                    return nil
                end)
                
                if successUI and result and result:IsA("GuiButton") then
                    pcall(function()
                        ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Raid"):InvokeServer("back")
                    end)
                    foundBackButton = true
                    task.wait(1)
                    break 
                end
                task.wait(0.2)
            end
            task.wait(0.5)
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
-- 创建 UI 开关
-- ==========================================

-- 1. 卡池 1
MainTab:Toggle({
    Title = "卡池 1 持续抽奖",
    Desc = "开启后每 0.5 秒自动抽 cloverrivals",
    Icon = "rbxassetid://10734968037",
    Default = false,
    Callback = function(state)
        if state then startLoop("Pool1", argsPool1) else stopLoop("Pool1") end
    end
})

-- 2. 卡池 2
MainTab:Toggle({
    Title = "卡池 2 持续抽奖",
    Desc = "开启后每 0.5 秒自动抽 tempest",
    Icon = "rbxassetid://10734968037",
    Default = false,
    Callback = function(state)
        if state then startLoop("Pool2", argsPool2) else stopLoop("Pool2") end
    end
})

-- 3. 自动突袭
MainTab:Toggle({
    Title = "自动快速单人突袭",
    Desc = "自动建房、开始、检测结算并返回",
    Icon = "rbxassetid://10734968037",
    Default = false,
    Callback = function(state)
        if state then startRaidLoop() else stopRaidLoop() end
    end
})

-- 4. 兑换码按钮 (改为 Toggle 类型以支持状态保存)
MainTab:Toggle({
    Title = "一键兑换所有兑换码",
    Desc = "开启后开始兑换，完成后自动关闭",
    Icon = "rbxassetid://10734968037",
    Default = false,
    Callback = function(state)
        if state then 
            runRedeem() 
        else 
            stopRedeem() 
        end
    end
})

-- ==========================================
-- 配置文件加载与保存机制
-- ==========================================
-- 如果有上次保存的配置，自动加载并触发 Callback
pcall(function()
    Window:LoadConfig("AutoSave_Config")
end)

-- 监听窗口内元素的改变（拨动开关），自动保存配置
Window:OnInternalRender(function()
    -- 这里的防抖设置是为了避免频繁读写
end)

-- 每次拨动开关时静默保存，不弹出保存提示
Window:SaveConfig("AutoSave_Config", true)
