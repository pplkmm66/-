-- ==========================================
-- WindUI 全功能面板 (抽奖 + 突袭 + 兑换 + 拍卖录制/循环 + 配置记忆)
-- 【修复版】解决注入后面板空白的问题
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
    Size = UDim2.fromOffset(480, 380),
    Theme = "Dark",
    SideBarWidth = 140,
})

-- 3. 创建标签页
local MainTab = Window:Tab({ Title = "自动化", Icon = "rbxassetid://10734968037" })
local AuctionTab = Window:Tab({ Title = "拍卖行", Icon = "rbxassetid://10734968037" })
local ConfigTab = Window:Tab({ Title = "配置管理", Icon = "rbxassetid://10734968037" })

-- ==========================================
-- 逻辑状态与线程管理
-- ==========================================
local runningStates = { Pool1 = false, Pool2 = false, Raid = false, Redeem = false, Auction = false }
local threads = { Pool1 = nil, Pool2 = nil, Raid = nil, Redeem = nil, Auction = nil }

-- 卡池参数
local argsPool1 = { 50, "queenshounds", [5] = "normal" }
local argsPool2 = { 50, [5] = "normal", [4] = "tempest" }

-- UI 元素全局变量
local Toggles = { Pool1 = nil, Pool2 = nil, Raid = nil, Redeem = nil }
local AuctionUI = {
    RecordToggle = nil,
    LoopToggle = nil,
    Dropdown = nil,
    Selector = nil,
    RecordList = {}
}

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

-- ==========================================
-- 自动突袭逻辑
-- ==========================================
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
-- 拍卖行录制与自动上架逻辑
-- ==========================================
local recordedItems = {} -- { id, itemData, bidData }
local hookEnabled = false
local auctionLoopRunning = false
local auctionThread = nil

local function addRecordedItem(id, itemTable, bidTable)
    local key = id
    for _, v in ipairs(recordedItems) do
        if v.id == key then
            v.itemData = itemTable
            v.bidData = bidTable
            return
        end
    end
    table.insert(recordedItems, {
        id = id,
        -- 【修复】id 可能为 nil，直接拼接会报错，改用 tostring
        label = tostring(id) .. " (" .. tostring(itemTable.k or "") .. ")",
        itemData = itemTable,
        bidData = bidTable
    })
end

-- 【修复】拦截 Auction 的 InvokeServer
-- 原来用 ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Auction")，
-- 不传超时参数会无限 yield；而所有 UI 元素都创建在这行之后，
-- 一旦 Remote 不存在，整个脚本卡死 => 窗口弹出来但是空白。
-- 现在改成 FindFirstChild 非阻塞查找，找不到只禁用录制功能，不影响 UI。
local originalInvoke = nil
local Remotes = ReplicatedStorage:FindFirstChild("Remotes")
local auctionRemote = Remotes and Remotes:FindFirstChild("Auction")

if auctionRemote and auctionRemote:IsA("RemoteFunction") then
    originalInvoke = auctionRemote.InvokeServer
    auctionRemote.InvokeServer = function(self, action, itemData, bidData, ...)
        if hookEnabled and action == "list" then
            if type(itemData) == "table" and type(bidData) == "table" then
                addRecordedItem(itemData.id, itemData, bidData)
            end
        end
        return originalInvoke(self, action, itemData, bidData, ...)
    end
else
    warn("[Brawl辅助] 未找到 Remotes.Auction，录制/循环功能不可用，但面板 UI 已正常显示。")
end

-- 更新录制列表显示
local function refreshRecordedListUI()
    local displayList = {}
    for _, v in ipairs(recordedItems) do
        table.insert(displayList, v.label)
    end
    if #displayList == 0 then
        displayList = { "暂无录制物品" }
    end
    -- WindUI Dropdown 实际用 :Refresh(list) 更新；两种写法都试，pcall 保护
    pcall(function()
        if AuctionUI.Dropdown then
            if AuctionUI.Dropdown.Refresh then
                AuctionUI.Dropdown:Refresh(displayList)
            elseif AuctionUI.Dropdown.SetValues then
                AuctionUI.Dropdown:SetValues(displayList)
            end
        end
    end)
end

-- 顺序循环上架，每次间隔严格 4 秒
local function startAuctionLoop()
    if auctionLoopRunning then return end
    if #recordedItems == 0 then
        WindUI:Notify({ Title = "提示", Content = "请先开启录制并手动上架一次物品！", Duration = 3 })
        if AuctionUI.LoopToggle then AuctionUI.LoopToggle:Set(false) end
        return
    end

    auctionLoopRunning = true
    auctionThread = task.spawn(function()
        local idx = 1
        while auctionLoopRunning do
            local item = recordedItems[idx]
            if not item then
                idx = 1
                item = recordedItems[idx]
            end
            local args = {
                "list",
                item.itemData,
                item.bidData
            }
            pcall(function()
                ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Auction"):InvokeServer(unpack(args))
            end)

            -- 无论是不是最后一件，都严格等待 4 秒
            task.wait(4)

            -- 移动到下一件
            idx = idx + 1
            if idx > #recordedItems then
                idx = 1
            end
        end
    end)
end

local function stopAuctionLoop()
    auctionLoopRunning = false
    if auctionThread then
        task.cancel(auctionThread)
        auctionThread = nil
    end
end

-- ==========================================
-- 创建 UI 开关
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
-- 拍卖行标签页 UI
-- ==========================================
AuctionUI.RecordToggle = AuctionTab:Toggle({
    Title = "开启录制上架物品",
    Desc = "开启后，请在游戏内手动上架你要循环的物品，脚本会记录其参数",
    Icon = "rbxassetid://10734968037",
    Default = false,
    Callback = function(state)
        hookEnabled = state
        if state then
            WindUI:Notify({ Title = "录制中", Content = "请去游戏内手动上架物品！", Duration = 3 })
        else
            WindUI:Notify({ Title = "录制已关闭", Content = "已停止记录，现在可以开启循环。", Duration = 3 })
            refreshRecordedListUI()
        end
    end
})

AuctionUI.Dropdown = AuctionTab:Dropdown({
    Title = "已录制的物品列表",
    Desc = "录制关闭后，这里会显示录制的物品",
    Icon = "rbxassetid://10734968037",
    Values = { "暂无录制物品" },
    Default = "暂无录制物品",
    Callback = function(option)
        -- 仅用于显示，实际循环会按录制顺序执行全部物品
    end
})

AuctionUI.LoopToggle = AuctionTab:Toggle({
    Title = "开启循环自动上架",
    Desc = "所有录制物品按顺序循环上架，每件间隔 4 秒",
    Icon = "rbxassetid://10734968037",
    Default = false,
    Callback = function(state)
        if state then startAuctionLoop() else stopAuctionLoop() end
    end
})

-- ==========================================
-- 配置管理
-- ==========================================
local ConfigFile = "AutoSave_Config.json"
local autoRunToggle = nil

local function saveConfig()
    local dataToSave = {
        Pool1 = Toggles.Pool1:Get(),
        Pool2 = Toggles.Pool2:Get(),
        Raid = Toggles.Raid:Get(),
        Redeem = false,
        Auction = AuctionUI.LoopToggle and AuctionUI.LoopToggle:Get() or false,
        AutoRun = autoRunToggle and autoRunToggle:Get() or false
    }
    writefile(ConfigFile, HttpService:JSONEncode(dataToSave))
    WindUI:Notify({ Title = "成功", Content = "当前状态已保存！", Duration = 3 })
end

local function loadConfig(isStartup)
    if isfile(ConfigFile) then
        local success, content = pcall(readfile, ConfigFile)
        if success and content then
            local successDecode, data = pcall(HttpService:JSONDecode, HttpService, content)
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

-- 【诊断】启动时打印 Remotes 下的子节点，方便确认 Remote 真实名称
task.spawn(function()
    task.wait(0.5)
    local r = ReplicatedStorage:FindFirstChild("Remotes")
    if r then
        local names = {}
        for _, child in ipairs(r:GetChildren()) do
            table.insert(names, child.Name .. "[" .. child.ClassName .. "]")
        end
        print("[Brawl辅助] Remotes 子节点: " .. table.concat(names, ", "))
    else
        warn("[Brawl辅助] ReplicatedStorage 下没有 Remotes，抽奖/兑换/突袭功能会找不到 Remote。")
    end
end)

-- 【修复】默认不再自动最小化窗口。
-- 之前这行会在注入 1.5 秒后把窗口收起，看起来就像"面板空了"。
-- 如果你确实想要自动最小化，取消下面 3 行的注释即可。
-- task.delay(1.5, function()
--     pcall(function() Window:Minimize() end)
-- end)
