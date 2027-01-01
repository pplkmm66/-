local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Request = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Request")

-- ===== 卡池配置 =====
local POOLS = {
    rateup    = "rateup:2973:fsf_gilgar,fsf_enkid,fsf_ricard::gbs_elfar:fsf_gilgar:fsf_alcid:gbs_priya:nar_pain:gbs_slay:fsf_enkid:fsf_ricard:gbs_dwarf",
    christmas = "christmas:2973:xmas_santa,xmas_krampus::gbs_elfar:fsf_gilgar:fsf_alcid:gbs_priya:nar_pain:gbs_slay:fsf_enkid:fsf_ricard:gbs_dwarf",
    standard  = "standard:1499003:bsk_gatts,hxh_gonn,jjk_mako::gbs_elfar:fsf_gilgar:fsf_alcid:gbs_priya:nar_pain:gbs_slay:fsf_enkid:fsf_ricard:gbs_dwarf",
}

-- 加载 WindUI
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

-- ==========================================
-- Tab 1: 自动抽奖
-- ==========================================
local TabSummon = Window:Tab({ Title = "抽奖设置", Icon = "dice" })

local selectedPool = "rateup"
local selectedCount = 1
local interval = 0.5
local isAutoSummon = false
local summonLoopRunning = false

local function doSummon()
    local args = { "summon", selectedPool, selectedCount, nil, POOLS[selectedPool] }
    local ok, err = pcall(function()
        Request:InvokeServer(unpack(args, 1, 5))
    end)
    if not ok then
        warn("[AutoSummon] 抽奖调用失败: " .. tostring(err))
    end
end

TabSummon:Dropdown({
    Title = "选择卡池",
    Values = { "rateup", "christmas", "standard" },
    Value = "rateup",
    Callback = function(v) selectedPool = v end,
})

TabSummon:Dropdown({
    Title = "单次抽数",
    Values = { "1", "10", "100" },
    Value = "1",
    Callback = function(v) selectedCount = tonumber(v) or 1 end,
})

TabSummon:Slider({
    Title = "抽奖间隔 (秒)",
    Value = { Min = 0.1, Max = 2.0, Default = 0.5 },
    Step = 0.1,
    Callback = function(v) interval = tonumber(v) or 0.5 end,
})

TabSummon:Toggle({
    Title = "开启自动抽奖",
    Value = false,
    Callback = function(state)
        isAutoSummon = state
        if state then
            if summonLoopRunning then return end
            summonLoopRunning = true
            task.spawn(function()
                while isAutoSummon do
                    doSummon()
                    task.wait(interval)
                end
                summonLoopRunning = false
            end)
        end
    end,
})

-- ==========================================
-- Tab 2: 自动领取
-- ==========================================
local TabClaim = Window:Tab({ Title = "自动领取", Icon = "gift" })

local CLAIM_INTERVAL = 900 -- 默认15分钟 (15 * 60 = 900秒)
local isAutoAch = false
local isAutoQuest = false

-- 单次成就领取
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

-- 单次每日任务领取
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

-- 1. 成就自动领取
TabClaim:Toggle({
    Title = "自动领取成就 (每15分钟)",
    Value = false,
    Callback = function(state)
        isAutoAch = state
        if state then
            task.spawn(function()
                -- 开启时先立刻领一次，然后每隔15分钟领一次
                while isAutoAch do
                    claimAchievements()
                    task.wait(CLAIM_INTERVAL)
                end
            end)
        end
    end,
})

-- 2. 每日任务自动领取
TabClaim:Toggle({
    Title = "自动领取每日任务 (每15分钟)",
    Value = false,
    Callback = function(state)
        isAutoQuest = state
        if state then
            task.spawn(function()
                -- 开启时先立刻领一次，然后每隔15分钟领一次
                while isAutoQuest do
                    claimDailyQuests()
                    task.wait(CLAIM_INTERVAL)
                end
            end)
        end
    end,
})

-- 附加：手动测试按钮（方便不用等15分钟验证）
TabClaim:Button({
    Title = "手动立即测试领取一次",
    Callback = function()
        claimAchievements()
        task.wait(0.2)
        claimDailyQuests()
        print("[AutoClaim] 手动测试已触发")
    end,
})
