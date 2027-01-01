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

-- ===== 状态 =====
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

-- ===== 发包 =====
local function doSummon()
    local args = { "summon", selectedPool, selectedCount, nil, POOLS[selectedPool] }
    local ok, err = pcall(function()
        Request:InvokeServer(unpack(args, 1, 5))
    end)
    if not ok then warn("[AutoSummon] 抽奖调用失败: " .. tostring(err)) end
end

local function claimAchievements()
    local ok, err = pcall(function() Request:InvokeServer({ "taskClaimAll" }) end)
    if not ok then warn("[AutoClaim] 成就领取失败: " .. tostring(err)) end
end

local function claimDailyQuests()
    local ok, err = pcall(function() Request:InvokeServer({ "questClaim", "feat", "all" }) end)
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
-- Tab 3: 配置存档（记录上次选的存档名）
-- ==========================================
local TabConfig = Window:Tab({ Title = "配置存档", Icon = "folder" })
local ConfigManager = Window.ConfigManager

-- 用于记录“上次选中的存档名”的小文件（放在执行器根目录）
local LAST_CONFIG_FILE = "AutoSummon_last_config.txt"

local function readLastConfigName()
    if isfile and isfile(LAST_CONFIG_FILE) then
        local ok, v = pcall(readfile, LAST_CONFIG_FILE)
        if ok and type(v) == "string" then
            v = v:gsub("%s+", "")
            if v ~= "" then return v end
        end
    end
    return nil
end

local function writeLastConfigName(name)
    if writefile and name and name ~= "" then
        pcall(writefile, LAST_CONFIG_FILE, name)
    end
end

-- 读取已有配置列表
local configList = ConfigManager:AllConfigs() or {}
if #configList == 0 then configList = { "default" } end

-- 优先使用上次记录的存档名；没有则用第一个
local selectedConfigName = readLastConfigName() or configList[1] or "default"

local ConfigDropdown = TabConfig:Dropdown({
    Title = "Config",
    Values = configList,
    Value = selectedConfigName,
    Callback = function(v)
        selectedConfigName = v
        writeLastConfigName(v) -- 切换时立刻记住
    end,
})

local NameInput = TabConfig:Input({
    Title = "Name",
    Value = selectedConfigName,
    Placeholder = "config name",
    Callback = function(v)
        if v and v ~= "" then
            selectedConfigName = v
            writeLastConfigName(v)
        end
    end,
})

local function refreshConfigDropdown()
    local list = ConfigManager:AllConfigs() or {}
    if #list == 0 then list = { "default" } end
    if ConfigDropdown then
        pcall(function() ConfigDropdown:Refresh(list, true) end)
    end
end

TabConfig:Button({
    Title = "Save",
    Icon = "save",
    Callback = function()
        local name = selectedConfigName
        if not name or name == "" then name = "default" end
        local ok = pcall(function()
            local cfg = ConfigManager:CreateConfig(name)
            cfg:Save()
            cfg:SetAutoLoad(true) -- 保存时顺便设为自动加载
        end)
        if ok then
            writeLastConfigName(name) -- 记住当前保存的名字
            print("[Config] 已保存并设为自动加载: " .. name)
            refreshConfigDropdown()
        end
    end,
})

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
        if ok then
            writeLastConfigName(name)
            print("[Config] 已加载: " .. name)
        end
    end,
})

TabConfig:Button({
    Title = "Delete",
    Icon = "trash",
    Callback = function()
        local name = selectedConfigName
        if not name or name == "" then name = "default" end
        pcall(function() ConfigManager:DeleteConfig(name) end)
        refreshConfigDropdown()
    end,
})

-- 自动加载开关：作用于当前选中的存档
TabConfig:Toggle({
    Title = "Autoload",
    Flag = "autoload_enabled",
    Value = true,
    Callback = function(state)
        pcall(function()
            local cfg = ConfigManager:GetConfig(selectedConfigName) or ConfigManager:CreateConfig(selectedConfigName)
            cfg:SetAutoLoad(state)
        end)
        writeLastConfigName(selectedConfigName)
    end,
})

-- ==========================================
-- 启动时：优先加载上次选中的存档名
-- ==========================================
task.spawn(function()
    task.wait(0.5)

    local lastName = readLastConfigName()
    local autoList = ConfigManager:GetAutoLoadConfigs() or {}

    local targetName = nil

    -- 1. 优先用上次选中的名字（如果它存在）
    if lastName then
        local exists = ConfigManager:GetConfig(lastName)
        if exists then
            targetName = lastName
        end
    end

    -- 2. 没记录或不存在，就用 AutoLoad 列表里的第一个
    if not targetName and #autoList > 0 then
        targetName = autoList[1]
    end

    -- 3. 还不行就用 default
    targetName = targetName or "default"

    selectedConfigName = targetName
    writeLastConfigName(targetName)

    -- 同步 UI 显示
    if ConfigDropdown and ConfigDropdown.SetValue then
        pcall(function() ConfigDropdown:SetValue(targetName) end)
    end
    if NameInput and NameInput.SetText then
        pcall(function() NameInput:SetText(targetName) end)
    end

    -- 真正加载
    local ok, err = pcall(function()
        local cfg = ConfigManager:GetConfig(targetName) or ConfigManager:CreateConfig(targetName)
        cfg:Load()
    end)
    if ok then
        print("[Config] 启动自动加载完成: " .. targetName)
    else
        warn("[Config] 启动自动加载失败: " .. tostring(err))
    end

    -- 兜底：如果 Load 触发了回调但循环还没跑起来，手动补启动一次
    if isAutoSummon then startSummonLoop() end
    if isAutoAch then startAchLoop() end
    if isAutoQuest then startQuestLoop() end
end)
