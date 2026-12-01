-- ==========================================
-- WindUI 双卡池抽奖 + 自动兑换码面板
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
    Size = UDim2.fromOffset(450, 320), 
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
local runningStates = {
    Pool1 = false,
    Pool2 = false
}
local threads = {
    Pool1 = nil,
    Pool2 = nil
}

local argsPool1 = { 50, "cloverrivals", [5] = "normal" }
local argsPool2 = { 50, [5] = "normal", [4] = "tempest" }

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

-- 添加两个滑动开关
MainTab:Toggle({
    Title = "卡池 1 持续抽奖",
    Desc = "开启后每 0.5 秒自动抽 cloverrivals",
    Icon = "rbxassetid://10734968037",
    Default = false,
    Callback = function(state)
        if state then startLoop("Pool1", argsPool1) else stopLoop("Pool1") end
    end
})

MainTab:Toggle({
    Title = "卡池 2 持续抽奖",
    Desc = "开启后每 0.5 秒自动抽 tempest",
    Icon = "rbxassetid://10734968037",
    Default = false,
    Callback = function(state)
        if state then startLoop("Pool2", argsPool2) else stopLoop("Pool2") end
    end
})

-- ==========================================
-- 自动兑换码功能
-- ==========================================
local isRedeeming = false

MainTab:Button({
    Title = "一键兑换所有兑换码",
    Desc = "自动按顺序兑换内置的 9 个兑换码，间隔 0.5 秒",
    Icon = "rbxassetid://10734968037",
    Callback = function()
        if isRedeeming then
            -- 如果正在兑换，提示用户稍等
            WindUI:Notify({
                Title = "提示",
                Content = "正在兑换中，请稍等...",
                Duration = 3
            })
            return
        end
        
        isRedeeming = true
        
        task.spawn(function()
            -- 兑换码列表 (已清理多余空格)
            local codes = {
                "QOLUPDATE", 
                "THANKS1K", 
                "SORRY4BUGS", 
                "RELEASE", 
                "THANK YOU", 
                "PIXELLEGENDS", 
                "UPDATE2", 
                "UPDATE3!", 
                "THANKYOU1"
            }
            
            for _, code in ipairs(codes) do
                -- 发送兑换请求
                pcall(function()
                    ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Code"):InvokeServer(code)
                end)
                print("[兑换码] 尝试兑换: " .. code)
                
                -- 间隔 0.5 秒
                task.wait(0.5)
            end
            
            isRedeeming = false
            
            -- 兑换完成后发送通知
            WindUI:Notify({
                Title = "兑换完成",
                Content = "已尝试提交所有 9 个兑换码！",
                Duration = 5
            })
            print("[兑换码] 全部兑换执行完毕")
        end)
    end
})
