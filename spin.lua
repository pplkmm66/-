local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Request = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Request")

local POOLS = {
    rateup    = "rateup:2973:fsf_gilgar,fsf_enkid,fsf_ricard::gbs_elfar:fsf_gilgar:fsf_alcid:gbs_priya:nar_pain:gbs_slay:fsf_enkid:fsf_ricard:gbs_dwarf",
    christmas = "christmas:2973:xmas_santa,xmas_krampus::gbs_elfar:fsf_gilgar:fsf_alcid:gbs_priya:nar_pain:gbs_slay:fsf_enkid:fsf_ricard:gbs_dwarf",
    standard  = "standard:1499003:bsk_gatts,hxh_gonn,jjk_mako::gbs_elfar:fsf_gilgar:fsf_alcid:gbs_priya:nar_pain:gbs_slay:fsf_enkid:fsf_ricard:gbs_dwarf",
}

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

local selectedPool = "rateup"
local selectedCount = 1
local interval = 0.5
local isAutoSummon = false
local summonLoopRunning = false

local CLAIM_INTERVAL = 900
local isAutoAch = false
local isAutoQuest = false
local achLoopRunning = false
local questLoopRunning = false

local function doSummon()
    local args = { "summon", selectedPool, selectedCount, nil, POOLS[selectedPool] }
    local ok, err = pcall(function()
        Request:InvokeServer(unpack(args, 1, 5))
    end)
    if not ok then warn("[AutoSummon] 抽奖调用失败: " .. tostring(err)) end
end

local function claimAchievements()
    local ok, err = pcall(function()
        Request:InvokeServer({ "taskClaimAll" })
    end)
    if not ok then warn("[AutoClaim] 成就领取失败: " .. tostring(err)) end
end

local function claimDailyQuests()
    local ok, err = pcall(function()
        Request:InvokeServer({ "questClaim", "feat", "all" })
    end)
    if not ok then warn("[AutoClaim] 每日任务领取失败: " .. tostring(err)) end
end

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
    Callback = function(v) selectedPool = v end,
})

TabSummon:Dropdown({
    Title = "单次抽数",
    Flag = "summon_count",
    Values = { "1", "10", "100" },
    Value = "1",
    Callback = function(v) selectedCount = tonumber(v) or 1 end,
})

TabSummon:Slider({
    Title = "抽奖间隔 (秒)",
    Flag = "summon_interval",
    Value = { Min = 0.1, Max = 2.0, Default = 0.5 },
    Step = 0.1,
    Callback = function(v) interval = tonumber(v) or 0.5 end,
})

TabSummon:Toggle({
    Title = "开启自动抽奖",
    Flag = "auto_summon",
    Value = false,
    Callback = function(state)
        isAutoSummon = state
        if state then startSummonLoop() end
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
        if state then startAchLoop() end
    end,
})

TabClaim:Toggle({
    Title = "自动领取每日任务 (每15分钟)",
    Flag = "auto_quest",
    Value = false,
    Callback = function(state)
        isAutoQuest = state
        if state then startQuestLoop() end
    end,
})

TabClaim:Button({
    Title = "手动立即测试领取一次",
    Callback = function()
        claimAchievements()
        task.wait(0.2)
        claimDailyQuests()
    end,
})

-- ==========================================
-- Tab 3: 配置存档
-- ==========================================
local TabConfig = Window:Tab({ Title = "配置存档", Icon = "folder" })
local ConfigManager = Window.ConfigManager

local configList = ConfigManager:AllConfigs()
local selectedConfigName = "default"

local ConfigDropdown = TabConfig:Dropdown({
    Title = "Config",
    Values = (configList and #configList > 0) and configList or { "default" },
    Value = selectedConfigName,
    Callback = function(v) selectedConfigName = v end,
})

local NameInput = TabConfig:Input({
    Title = "Name",
    Value = selectedConfigName,
    Placeholder = "config name",
    Callback = function(v)
        if v and v ~= "" then selectedConfigName = v end
    end,
})

local function refreshConfigDropdown()
    local list = ConfigManager:AllConfigs()
    if not list or #list == 0 then list = { "default" } end
    if ConfigDropdown then
        pcall(function() ConfigDropdown:Refresh(list, true) end)
    end
end

-- 保存时：创建配置并写入当前所有 Flag 的值
TabConfig:Button({
    Title = "Save",
    Icon = "save",
    Callback = function()
        local name = selectedConfigName
        if not name or name == "" then name = "default" end
        local ok = pcall(function()
            local cfg = ConfigManager:CreateConfig(name)
            cfg:Save()
        end)
        if ok then
            print("[Config] 已保存: " .. name)
            refreshConfigDropdown()
        end
    end,
})

-- 加载时：读取配置并自动应用
TabConfig:Button({
    Title = "Load",
    Icon = "folder-open",
    Callback = function()
        local name = selectedConfigName
        if not name or name == "" then name = "default" end
        local ok = pcall(function()
            local cfg = ConfigManager:GetConfig(name) or ConfigManager:CreateConfig(name)
            cfg:Load()
        end)
        if ok then print("[Config] 已加载: " .. name) end
    end,
})

-- 删除配置
TabConfig:Button({
    Title = "Delete",
    Icon = "trash",
    Callback = function()
        local name = selectedConfigName
        if not name or name == "" then name = "default" end
        pcall(function()
            ConfigManager:DeleteConfig(name)
        end)
        refreshConfigDropdown()
    end,
})

-- 自动加载开关（核心：调用 SetAutoLoad）
TabConfig:Toggle({
    Title = "Autoload",
    Flag = "autoload_enabled",
    Value = true,
    Callback = function(state)
        pcall(function()
            local cfg = ConfigManager:GetConfig(selectedConfigName) or ConfigManager:CreateConfig(selectedConfigName)
            cfg:SetAutoLoad(state)
        end)
    end,
})

-- ==========================================
-- 启动时：自动加载上次保存的配置
-- ==========================================
task.spawn(function()
    task.wait(0.5)
    local autoList = ConfigManager:GetAutoLoadConfigs()
    if autoList and #autoList > 0 then
        local name = autoList[1]
        pcall(function()
            local cfg = ConfigManager:GetConfig(name)
            if cfg then cfg:Load() end
        end)
        print("[Config] 已自动加载: " .. tostring(name))
        -- 加载后重新触发循环（因为 Load 会触发 Callback）
        if isAutoSummon then startSummonLoop() end
        if isAutoAch then startAchLoop() end
        if isAutoQuest then startQuestLoop() end
    end
end)
