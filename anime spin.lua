-- ==========================================
-- 自动孵化面板 (WindUI 完整修复版 + 状态记忆)
-- ==========================================
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local player = Players.LocalPlayer

-- 1. 加载 WindUI 库（使用已验证可用的 Raw 链接，带 pcall 保护）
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
    Title = "自动孵化辅助",
    Author = "Auto Hatch",
    Folder = "AutoHatchConfig",
    Size = UDim2.fromOffset(450, 320),
    Theme = "Dark",
    SideBarWidth = 140,
})

-- 3. 创建标签页
local MainTab = Window:Tab({
    Title = "自动孵化",
    Icon = "rbxassetid://10734968037",
})

local Section = MainTab:Section({ Title = "孵化参数设置" })

-- ==========================================
-- 核心状态与逻辑
-- ==========================================
local isRunning = false
local intervalTime = 0.50 -- 默认间隔时间(秒)，支持两位小数
local currentLoopThread = nil

-- 执行一次 Hatch 代码
local function executeHatch()
    local args = {
        "Magma",
        3
    }
    local ok, err = pcall(function()
        ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Hatch"):InvokeServer(unpack(args))
    end)
    if not ok then
        warn("[自动孵化] 执行出错: " .. tostring(err))
    end
end

-- 停止循环
local function stopLoop()
    isRunning = false
    if currentLoopThread then
        task.cancel(currentLoopThread)
        currentLoopThread = nil
    end
end

-- 开始循环
local function startLoop()
    if isRunning then return end
    isRunning = true

    currentLoopThread = task.spawn(function()
        while isRunning do
            executeHatch()
            task.wait(intervalTime)
        end
    end)
end

-- ==========================================
-- UI 控件
-- ==========================================

-- 1. 自动孵化开关
MainTab:Toggle({
    Title = "开启自动孵化",
    Desc = "持续循环执行 Hatch 代码",
    Icon = "rbxassetid://10734968037",
    Default = false,
    Callback = function(state)
        if state then
            startLoop()
        else
            stopLoop()
        end
    end,
})

-- 2. 输入框：自定义间隔时间（保留两位小数）
MainTab:Input({
    Title = "循环间隔时间 (秒)",
    Desc = "请输入大于 0 的数字，支持两位小数（例如 0.50）",
    Value = "0.50",
    Placeholder = "例如: 0.50",
    Callback = function(text)
        local num = tonumber(text)
        if not num or num <= 0 then
            WindUI:Notify({
                Title = "输入无效",
                Content = "请输入大于 0 的有效数字！当前仍使用上次设置。",
                Duration = 3,
                Icon = "alert-triangle",
            })
            return
        end

        -- 限制为两位小数
        intervalTime = math.floor(num * 100 + 0.5) / 100

        WindUI:Notify({
            Title = "间隔已更新",
            Content = string.format("循环间隔已设置为 %.2f 秒", intervalTime),
            Duration = 2,
            Icon = "check",
        })
    end,
})

-- 3. 手动执行一次按钮
MainTab:Button({
    Title = "手动执行一次",
    Desc = "立即调用一次 Hatch 接口",
    Callback = function()
        executeHatch()
        WindUI:Notify({
            Title = "执行成功",
            Content = "已发送一次 Magma 孵化请求",
            Duration = 2,
            Icon = "check",
        })
    end,
})

-- ==========================================
-- 配置文件加载与保存机制
-- ==========================================
pcall(function()
    Window:LoadConfig("AutoHatch_Config")
end)

pcall(function()
    Window:SaveConfig("AutoHatch_Config", true)
end)
