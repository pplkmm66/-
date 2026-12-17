--[[
    自动孵化辅助面板 —— 纯原生 GUI 版
    特点：零外部依赖，不需要 HttpGet / loadstring / WindUI，任何执行器都能跑。
    使用：直接把全部代码粘贴进执行器执行即可。
--]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

-- ================= 可配置项 =================
local HATCH_ARGS = { "Magma", 3 }          -- Hatch 的参数，按你的游戏改
local HATCH_PATHS = {                      -- 远程路径候选，按顺序尝试
    { "Remotes", "Hatch" },
    { "Hatch" },
}
-- ==========================================

-- 防止重复执行：先停掉上一次的循环并销毁旧界面
local G = getgenv and getgenv() or _G
if G.__AutoHatchStop then
    pcall(G.__AutoHatchStop)
end

-- 颜色与前向声明（必须在函数定义之前，避免闭包捕获到 nil）
local COLOR_BG       = Color3.fromRGB(28, 28, 36)
local COLOR_TITLE    = Color3.fromRGB(42, 42, 54)
local COLOR_BTN      = Color3.fromRGB(58, 58, 74)
local COLOR_BTN_HOV  = Color3.fromRGB(72, 72, 92)
local COLOR_TEXT     = Color3.fromRGB(235, 235, 242)
local COLOR_SUB      = Color3.fromRGB(155, 155, 172)
local COLOR_SUCCESS  = Color3.fromRGB(80, 200, 130)
local COLOR_ERROR    = Color3.fromRGB(235, 105, 105)
local COLOR_ACCENT   = Color3.fromRGB(90, 150, 240)

local StatusLabel = nil
local ScreenGui = nil

-- ================= 核心逻辑 =================
local isRunning = false
local intervalTime = 0.50
local currentThread = nil
local loopToken = nil
local hatchCount = 0
local lastError = ""

local function setStatus(text, color)
    if StatusLabel and StatusLabel.Parent then
        StatusLabel.Text = text
        StatusLabel.TextColor3 = color or COLOR_TEXT
    end
end

-- 查找 Hatch 远程
local function getHatchRemote()
    for _, path in ipairs(HATCH_PATHS) do
        local node = ReplicatedStorage
        local found = true
        for _, name in ipairs(path) do
            node = node and node:FindFirstChild(name)
            if not node then
                found = false
                break
            end
        end
        if found and (node:IsA("RemoteFunction") or node:IsA("RemoteEvent")) then
            return node
        end
    end
    return nil
end

-- 执行一次孵化
local function executeHatch()
    local remote = getHatchRemote()
    if not remote then
        lastError = "找不到 Hatch 远程"
        setStatus("找不到 Hatch 远程，请检查 HATCH_PATHS", COLOR_ERROR)
        return false
    end
    local ok, err = pcall(function()
        if remote:IsA("RemoteFunction") then
            remote:InvokeServer(unpack(HATCH_ARGS))
        else
            remote:FireServer(unpack(HATCH_ARGS))
        end
    end)
    if ok then
        hatchCount = hatchCount + 1
        lastError = ""
    else
        lastError = tostring(err)
    end
    return ok
end

local function refreshStatus()
    if not StatusLabel or not StatusLabel.Parent then return end
    if lastError ~= "" then
        StatusLabel.Text = "⚠ " .. lastError:sub(1, 40)
        StatusLabel.TextColor3 = COLOR_ERROR
    else
        StatusLabel.Text = string.format(
            "%s  |  间隔 %.2fs  |  已执行 %d 次",
            isRunning and "● 运行中" or "○ 已停止", intervalTime, hatchCount
        )
        StatusLabel.TextColor3 = isRunning and COLOR_SUCCESS or COLOR_TEXT
    end
end

local function startLoop()
    if isRunning then return end
    isRunning = true
    local token = {}
    loopToken = token
    currentThread = task.spawn(function()
        while isRunning and loopToken == token do
            executeHatch()
            refreshStatus()
            task.wait(intervalTime)
        end
    end)
    refreshStatus()
end

local function stopLoop()
    isRunning = false
    loopToken = nil
    if currentThread then
        task.cancel(currentThread)
        currentThread = nil
    end
    refreshStatus()
end

G.__AutoHatchStop = function()
    stopLoop()
    if ScreenGui and ScreenGui.Parent then ScreenGui:Destroy() end
end

-- ================= GUI 构建 =================
ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "AutoHatchGUI"
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.Parent = PlayerGui

local Main = Instance.new("Frame")
Main.Name = "Main"
Main.Size = UDim2.new(0, 370, 0, 305)
Main.Position = UDim2.new(0.5, -185, 0.5, -152)
Main.BackgroundColor3 = COLOR_BG
Main.BorderSizePixel = 0
Main.Parent = ScreenGui
Instance.new("UICorner", Main).CornerRadius = UDim.new(0, 12)

-- 标题栏（可拖动）
local TitleBar = Instance.new("Frame")
TitleBar.Size = UDim2.new(1, 0, 0, 46)
TitleBar.BackgroundColor3 = COLOR_TITLE
TitleBar.BorderSizePixel = 0
TitleBar.Parent = Main
Instance.new("UICorner", TitleBar).CornerRadius = UDim.new(0, 12)
local TitleCover = Instance.new("Frame")
TitleCover.Size = UDim2.new(1, 0, 0, 12)
TitleCover.Position = UDim2.new(0, 0, 1, -12)
TitleCover.BackgroundColor3 = COLOR_TITLE
TitleCover.BorderSizePixel = 0
TitleCover.Parent = TitleBar

local TitleText = Instance.new("TextLabel")
TitleText.Size = UDim2.new(1, -70, 1, 0)
TitleText.Position = UDim2.new(0, 14, 0, 0)
TitleText.BackgroundTransparency = 1
TitleText.Text = "自动孵化辅助"
TitleText.TextColor3 = COLOR_TEXT
TitleText.TextSize = 18
TitleText.Font = Enum.Font.SourceSansBold
TitleText.TextXAlignment = Enum.TextXAlignment.Left
TitleText.Parent = TitleBar

local CloseBtn = Instance.new("TextButton")
CloseBtn.Size = UDim2.new(0, 34, 0, 34)
CloseBtn.Position = UDim2.new(1, -40, 0, 6)
CloseBtn.BackgroundColor3 = COLOR_BTN
CloseBtn.Text = "×"
CloseBtn.TextColor3 = COLOR_TEXT
CloseBtn.TextSize = 20
CloseBtn.Font = Enum.Font.SourceSansBold
CloseBtn.Parent = TitleBar
Instance.new("UICorner", CloseBtn).CornerRadius = UDim.new(0, 8)
CloseBtn.MouseButton1Click:Connect(function()
    stopLoop()
    ScreenGui:Destroy()
    G.__AutoHatchStop = nil
end)

-- 拖动逻辑
local dragging, dragStart, startPos, dragConn
TitleBar.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPos = Main.Position
        if dragConn then dragConn:Disconnect() end
        dragConn = input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then
                dragging = false
                if dragConn then dragConn:Disconnect() dragConn = nil end
            end
        end)
    end
end)
UserInputService.InputChanged:Connect(function(input)
    if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
        or input.UserInputType == Enum.UserInputType.Touch) then
        local d = input.Position - dragStart
        Main.Position = UDim2.new(
            startPos.X.Scale, startPos.X.Offset + d.X,
            startPos.Y.Scale, startPos.Y.Offset + d.Y
        )
    end
end)

-- 状态栏
StatusLabel = Instance.new("TextLabel")
StatusLabel.Size = UDim2.new(1, -28, 0, 44)
StatusLabel.Position = UDim2.new(0, 14, 0, 56)
StatusLabel.BackgroundColor3 = Color3.fromRGB(36, 36, 46)
StatusLabel.Text = "○ 已停止  |  间隔 0.50s  |  已执行 0 次"
StatusLabel.TextColor3 = COLOR_TEXT
StatusLabel.TextSize = 13
StatusLabel.Font = Enum.Font.SourceSans
StatusLabel.Parent = Main
Instance.new("UICorner", StatusLabel).CornerRadius = UDim.new(0, 8)
local StatusPad = Instance.new("UIPadding", StatusLabel)
StatusPad.PaddingLeft = UDim.new(0, 10)
StatusPad.PaddingRight = UDim.new(0, 10)

-- 开关按钮
local ToggleBtn = Instance.new("TextButton")
ToggleBtn.Size = UDim2.new(1, -28, 0, 44)
ToggleBtn.Position = UDim2.new(0, 14, 0, 110)
ToggleBtn.BackgroundColor3 = COLOR_BTN
ToggleBtn.Text = "▶  开启自动孵化"
ToggleBtn.TextColor3 = COLOR_TEXT
ToggleBtn.TextSize = 15
ToggleBtn.Font = Enum.Font.SourceSansBold
ToggleBtn.Parent = Main
Instance.new("UICorner", ToggleBtn).CornerRadius = UDim.new(0, 8)
ToggleBtn.MouseEnter:Connect(function() ToggleBtn.BackgroundColor3 = COLOR_BTN_HOV end)
ToggleBtn.MouseLeave:Connect(function() ToggleBtn.BackgroundColor3 = isRunning and COLOR_SUCCESS or COLOR_BTN end)
ToggleBtn.MouseButton1Click:Connect(function()
    if isRunning then
        stopLoop()
        ToggleBtn.Text = "▶  开启自动孵化"
        ToggleBtn.BackgroundColor3 = COLOR_BTN
    else
        startLoop()
        ToggleBtn.Text = "■  停止自动孵化"
        ToggleBtn.BackgroundColor3 = COLOR_SUCCESS
    end
end)

-- 间隔输入行
local InputLabel = Instance.new("TextLabel")
InputLabel.Size = UDim2.new(0, 92, 0, 42)
InputLabel.Position = UDim2.new(0, 14, 0, 164)
InputLabel.BackgroundTransparency = 1
InputLabel.Text = "间隔(秒)"
InputLabel.TextColor3 = COLOR_SUB
InputLabel.TextSize = 14
InputLabel.Font = Enum.Font.SourceSans
InputLabel.TextXAlignment = Enum.TextXAlignment.Left
InputLabel.Parent = Main

local InputBox = Instance.new("TextBox")
InputBox.Size = UDim2.new(0, 110, 0, 42)
InputBox.Position = UDim2.new(0, 100, 0, 164)
InputBox.BackgroundColor3 = Color3.fromRGB(20, 20, 26)
InputBox.Text = "0.50"
InputBox.PlaceholderColor3 = COLOR_SUB
InputBox.TextColor3 = COLOR_TEXT
InputBox.TextSize = 15
InputBox.Font = Enum.Font.SourceSans
InputBox.ClearTextOnFocus = false
InputBox.Parent = Main
Instance.new("UICorner", InputBox).CornerRadius = UDim.new(0, 8)

local ApplyBtn = Instance.new("TextButton")
ApplyBtn.Size = UDim2.new(0, 120, 0, 42)
ApplyBtn.Position = UDim2.new(0, 218, 0, 164)
ApplyBtn.BackgroundColor3 = COLOR_ACCENT
ApplyBtn.Text = "应用"
ApplyBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
ApplyBtn.TextSize = 15
ApplyBtn.Font = Enum.Font.SourceSansBold
ApplyBtn.Parent = Main
Instance.new("UICorner", ApplyBtn).CornerRadius = UDim.new(0, 8)
ApplyBtn.MouseButton1Click:Connect(function()
    local num = tonumber(InputBox.Text)
    if not num or num <= 0 then
        setStatus("间隔无效：请输入大于 0 的数字", COLOR_ERROR)
        InputBox.Text = string.format("%.2f", intervalTime)
        return
    end
    intervalTime = math.floor(num * 100 + 0.5) / 100
    InputBox.Text = string.format("%.2f", intervalTime)
    refreshStatus()
end)

-- 手动执行一次
local ManualBtn = Instance.new("TextButton")
ManualBtn.Size = UDim2.new(1, -28, 0, 44)
ManualBtn.Position = UDim2.new(0, 14, 0, 220)
ManualBtn.BackgroundColor3 = COLOR_BTN
ManualBtn.Text = "手动执行一次"
ManualBtn.TextColor3 = COLOR_TEXT
ManualBtn.TextSize = 15
ManualBtn.Font = Enum.Font.SourceSansBold
ManualBtn.Parent = Main
Instance.new("UICorner", ManualBtn).CornerRadius = UDim.new(0, 8)
ManualBtn.MouseEnter:Connect(function() ManualBtn.BackgroundColor3 = COLOR_BTN_HOV end)
ManualBtn.MouseLeave:Connect(function() ManualBtn.BackgroundColor3 = COLOR_BTN end)
ManualBtn.MouseButton1Click:Connect(function()
    local ok = executeHatch()
    setStatus(ok and "已发送一次孵化请求" or ("执行失败：" .. lastError:sub(1, 30)),
        ok and COLOR_SUCCESS or COLOR_ERROR)
    if ok then task.delay(1.5, refreshStatus) end
end)

-- 提示
local Hint = Instance.new("TextLabel")
Hint.Size = UDim2.new(1, -28, 0, 26)
Hint.Position = UDim2.new(0, 14, 0, 274)
Hint.BackgroundTransparency = 1
Hint.Text = "找不到远程时，改脚本顶部的 HATCH_PATHS"
Hint.TextColor3 = COLOR_SUB
Hint.TextSize = 11
Hint.Font = Enum.Font.SourceSans
Hint.TextXAlignment = Enum.TextXAlignment.Left
Hint.Parent = Main

refreshStatus()

-- 启动诊断：把 ReplicatedStorage 里的远程打印到执行器输出，方便核对 HATCH_PATHS
task.spawn(function()
    local ok, names = pcall(function()
        local list = {}
        for _, obj in ipairs(ReplicatedStorage:GetDescendants()) do
            if obj:IsA("RemoteFunction") or obj:IsA("RemoteEvent") then
                list[#list + 1] = obj:GetFullName()
            end
        end
        return list
    end)
    if ok and names then
        print("[自动孵化] 检测到 " .. #names .. " 个远程：")
        for _, n in ipairs(names) do print("  " .. n) end
    end
end)
