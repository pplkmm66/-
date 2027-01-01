local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Request = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Request")

-- ===== 卡池配置 =====
local POOLS = {
    rateup    = "rateup:2973:fsf_gilgar,fsf_enkid,fsf_ricard::gbs_elfar:fsf_gilgar:fsf_alcid:gbs_priya:nar_pain:gbs_slay:fsf_enkid:fsf_ricard:gbs_dwarf",
    christmas = "christmas:2973:xmas_santa,xmas_krampus::gbs_elfar:fsf_gilgar:fsf_alcid:gbs_priya:nar_pain:gbs_slay:fsf_enkid:fsf_ricard:gbs_dwarf",
    standard  = "standard:1499003:bsk_gatts,hxh_gonn,jjk_mako::gbs_elfar:fsf_gilgar:fsf_alcid:gbs_priya:nar_pain:gbs_slay:fsf_enkid:fsf_ricard:gbs_dwarf",
}

-- ===== 加载 WindUI =====
local WindUI = loadstring(game:HttpGet("https://github.com/Footagesus/WindUI/releases/latest/download/main.lua"))()

local Window = WindUI:CreateWindow({
    Title = "自动抽奖与领取",
    Icon = "dice",
    Author = "Auto Summon",
    Folder = "AutoSummon",
    Size = UDim2.fromOffset(480, 440),
    Transparent = true,
    Theme = "Dark",
    SideBarWidth = 160,
})

-- ===== 状态变量 =====
local selectedPool = "rateup"
local selectedCount = 1
local interval = 0.5
local isAutoSummon = false
local summonLoopRunning = false

local CLAIM_INTERVAL = 900 -- 15分钟
local isAutoAch = false
local isAutoQuest = false
local achLoopRunning = false
local questLoopRunning = false

-- ===== 发包函数 =====
local function doSummon()
    local args = { "summon", selectedPool, selectedCount, nil, POOLS[selectedPool] }
    local ok, err = pcall(function()
        Request:InvokeServer(unpack(args, 1, 5))
    end)
    if not ok then
        warn("[AutoSummon] 抽奖调用失败: " .. tostring(err))
    end
end

local function claimAchievements()
    local args = { "taskClaimAll" }
    local ok, err = pcall(function()
        Request:InvokeServer(unpack(args))
    end)
    if not ok then
        warn("[AutoClaim] 成就领取失败: " .. tostring(err))
    else
        print("[AutoClaim] 已执行一次成就领取")
    end
end

local function claimDailyQuests()
    local args = { "questClaim", "feat", "all" }
    local ok, err = pcall(function()
        Request:InvokeServer(unpack(args))
    end)
    if not ok then
        warn("[AutoClaim] 每日任务领取失败: " .. tostring(err))
    else
        print("[AutoClaim] 已执行一次每日任务领取")
    end
end

-- ===== 循环启动控制（支持存档自动恢复时触发） =====
local function startSummonLoop()
    if isAutoSummon and not summonLoopRunning then
        summonLoopRunning = true
        task.spawn(function()
            while isAutoSummon do
                doSummon()
                task.wait(interval)
            end
            summonLoopRunning = false
        end)
    end
end

local function startAchLoop()
    if isAutoAch and not achLoopRunning then
        achLoopRunning = true
        task.spawn(function()
            while isAutoAch do
                claimAchievements()
                task.wait(CLAIM_INTERVAL)
            end
            achLoopRunning = false
        end)
    end
end

local function startQuestLoop()
    if isAutoQuest and not questLoopRunning then
        questLoopRunning = true
        task.spawn(function()
            while isAutoQuest do
                claimDailyQuests()
                task.wait(CLAIM_INTERVAL)
            end
            questLoopRunning = false
        end)
    end
end

-- ==========================================
-- Tab 1: 抽奖设置
-- ==========================================
local TabSummon = Window:Tab({ Title = "抽奖设置", Icon = "dice" })

TabSummon:Dropdown({
    Title = "选择卡池",
    Flag = "summon_pool",
    Values = { "rateup", "christmas", "standard" },
    Value = "rateup",
    Callback = function(v)
        selectedPool = v
    end,
})

TabSummon:Dropdown({
    Title = "单次抽数",
    Flag = "summon_count",
    Values = { "1", "10", "100" },
    Value = "1",
    Callback = function(v)
        selectedCount = tonumber(v) or 1
    end,
})

TabSummon:Slider({
    Title = "抽奖间隔 (秒)",
    Flag = "summon_interval",
    Value = { Min = 0.1, Max = 2.0, Default = 0.5 },
    Step = 0.1,
    Callback = function(v)
        interval = tonumber(v) or 0.5
    end,
})

TabSummon:Toggle({
    Title = "开启自动抽奖",
    Flag = "auto_summon",
    Value = false,
    Callback = function(state)
        isAutoSummon = state
        if state then
            startSummonLoop()
        end
    end,
})

-- ==========================================
-- Tab 2: 自动领取
-- ==========================================
local TabClaim = Window:Tab({ Title = "自动领取", Icon = "gift" })

TabClaim:Toggle({
    Title = "自动领取成就 (每15分钟)",
    Flag = "auto_ach",
    Value = false,
    Callback = function(state)
        isAutoAch = state
        if state then
            startAchLoop()
        end
    end,
})

TabClaim:Toggle({
    Title = "自动领取每日任务 (每15分钟)",
    Flag = "auto_quest",
    Value = false,
    Callback = function(state)
        isAutoQuest = state
        if state then
            startQuestLoop()
        end
    end,
})

TabClaim:Button({
    Title = "手动立即测试领取一次",
    Callback = function()
        claimAchievements()
        task.wait(0.2)
        claimDailyQuests()
        print("[AutoClaim] 手动测试已触发")
    end,
})

-- ==========================================
-- Tab 3: WindUI 原生配置存档界面
-- ==========================================
local TabConfig = Window:Tab({ Title = "配置存档", Icon = "folder" })

local ConfigManager = Window.ConfigManager
local configList = ConfigManager:GetConfigs() -- 获取已有配置名列表

local selectedConfigName = (configList and configList[1]) or "default"

local ConfigDropdown
ConfigDropdown = TabConfig:Dropdown({
    Title = "Config",
    Values = configList and #configList > 0 and configList or { "default" },
    Value = selectedConfigName,
    Callback = function(v)
        selectedConfigName = v
    end,
})

local NameInput = TabConfig:Input({
    Title = "Name",
    Value = "",
    Placeholder = "config name",
    Callback = function(v)
        if v and v ~= "" then
            selectedConfigName = v
        end
    end,
})

local function refreshConfigDropdown()
    local list = ConfigManager:GetConfigs()
    if not list or #list == 0 then
        list = { "default" }
    end
    if ConfigDropdown and ConfigDropdown.Refresh then
        ConfigDropdown:Refresh(list, true)
    end
end

TabConfig:Button({
    Title = "Save",
    Icon = "save",
    Callback = function()
        local name = selectedConfigName
        if not name or name == "" then name = "default" end
        local cfg = ConfigManager:GetConfig(name) or ConfigManager:CreateConfig(name)
        cfg:Save()
        refreshConfigDropdown()
        print("[Config] 已保存: " .. name)
    end,
})

TabConfig:Button({
    Title = "Load",
    Icon = "folder-open",
    Callback = function()
        local name = selectedConfigName
        if not name or name == "" then name = "default" end
        local cfg = ConfigManager:GetConfig(name)
        if cfg then
            cfg:Load()
            print("[Config] 已加载: " .. name)
        else
            warn("[Config] 配置不存在: " .. name)
        end
    end,
})

TabConfig:Button({
    Title = "Delete",
    Icon = "trash",
    Callback = function()
        local name = selectedConfigName
        if not name or name == "" then name = "default" end
        local cfg = ConfigManager:GetConfig(name)
        if cfg then
            cfg:Delete()
            refreshConfigDropdown()
            print("[Config] 已删除: " .. name)
        else
            warn("[Config] 配置不存在: " .. name)
        end
    end,
})

-- 启动时尝试自动加载（如果之前设置过 autoload）
task.spawn(function()
    task.wait(0.5)
    local ok, cfg = pcall(function()
        return ConfigManager:GetConfig(selectedConfigName)
    end)
    if ok and cfg and cfg.AutoLoad then
        cfg:Load()
        print("[Config] 已自动加载默认存档")
    end
end)
