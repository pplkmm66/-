-- 正确加载 WindUI（修复 404 报错）
local WindUI = _G.WindUI or loadstring(game:HttpGet("https://github.com/Footagesus/WindUI/releases/latest/download/main.lua"))()

-- 配置窗口
local Window = WindUI:CreateWindow({
    Title = "自动孵化器",
    Icon = "rbxassetid://10709798839",
    Author = "Auto Hatch",
    Size = UDim2.fromOffset(450, 320),
    Theme = "Dark",
    Transparent = true,
    Resizable = false,
})

-- 创建分组
local Tab = Window:Tab({ Title = "自动Hatch", Icon = "zap" })
local Section = Tab:Section({ Title = "参数设置" })

-- 核心变量
local isRunning = false
local intervalTime = 0.50 -- 默认间隔时间(秒)
local currentLoopThread = nil

-- 执行一次目标代码的函数
local function executeHatch()
    local args = {
        "Magma",
        3
    }
    local success, err = pcall(function()
        game:GetService("ReplicatedStorage"):WaitForChild("Remotes"):WaitForChild("Hatch"):InvokeServer(unpack(args))
    end)
    if not success then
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

-- UI 控件：开关
local Toggle = Section:Toggle({
    Title = "开启自动孵化",
    Desc = "持续循环执行 Hatch 代码",
    Value = false,
    Callback = function(state)
        if state then
            startLoop()
        else
            stopLoop()
        end
    end
})

-- UI 控件：输入框（自定义秒数，保留两位小数）
local Input = Section:Input({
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
                Icon = "alert-triangle"
            })
            return
        end
        -- 限制为两位小数
        intervalTime = math.floor(num * 100 + 0.5) / 100
        WindUI:Notify({
            Title = "间隔已更新",
            Content = string.format("循环间隔已设置为 %.2f 秒", intervalTime),
            Duration = 2,
            Icon = "check"
        })
    end
})

-- UI 控件：手动执行一次按钮
Section:Button({
    Title = "手动执行一次",
    Desc = "立即调用一次 Hatch 接口",
    Callback = function()
        executeHatch()
        WindUI:Notify({
            Title = "执行成功",
            Content = "已发送一次 Magma 孵化请求",
            Duration = 2,
            Icon = "check"
        })
    end
})
