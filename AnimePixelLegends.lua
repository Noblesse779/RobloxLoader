-- [UPD3] อนิเมะพิกเซลเลเจนด์ (Anime Pixel Legends) | PlaceId 127888232241302
-- อ่านจากดั้มเกม:
--   เกมเล่นผ่านเมนูทั้งหมด คุยกับเซิร์ฟผ่าน ReplicatedStorage.Shared.Net
--     Net.Func(ชื่อ):InvokeServer(...)  /  Net.Event(ชื่อ):FireServer(...)
--   ข้อมูลผู้เล่น = require(Client.UI).Data()  (สำรอง: ดักจาก Remotes.Data)
--   Story   : Func("Story"):InvokeServer("start", ด่าน, ระดับ) / ("leave")
--             ด่าน = Story.Chapters[บท].stages[i].n   ระดับ = Story.Diffs[i] (NORMAL/HARD/NIGHTMARE/ABYSS)
--             ดาวที่ได้ = Story.Prog(data, ระดับ)[ด่าน]
--             ออโต้ของเกม: Event("Setting"):FireServer("storyAuto", true | "repeat" | false)
--   จบด่าน  : Remotes.Battle -> ("storyend", {win, stage, diff, gems, frags})
--   สู้ออโต้ : Event("Setting"):FireServer("auto", bool)
--   Raid    : Func("Raid"):InvokeServer("create", ระดับ, บอส) แล้ว ("start") / ("leave")
--             บอส = Raid.List, ระดับ = Raid.Diffs   ออโต้ของเกม: Setting("raidAuto", bool)
--   Boss Rush: Func("Rush"):InvokeServer("start", id)  คูลดาวน์ BossRush.RestLeft(data.rushClearAt, now)
--             ออโต้ของเกม: Setting("opt", {"rushAuto", bool})
--   Elem Rush: Func("Elem"):InvokeServer("start", key)  key = ElemRush.List
--   World Boss: Func("WorldBoss"):InvokeServer("fight" | "openbag" | "view")
--   รางวัล   : Func("Claim"):InvokeServer("daily"|"bonus"|"offline"|"all"|"group")
--   Tavern  : Func("Tavern"):InvokeServer("collect", "sN") / ("reroll")
--   สุ่ม     : UI.DoRoll(จำนวน, idแบนเนอร์|nil) ของเกมเอง  ราคา Defs.SummonCost(data, จำนวน)
--   โค้ด     : Func("Code"):InvokeServer(โค้ด)
-- ไม่แตะรีโมท AddCurrency / GiveGems / GiveUnit / UnlockAll / Admin
-- ทุกฟังก์ชันเริ่มที่ "ปิด"  เปิดสคริปต์แล้วไม่เปลี่ยนค่าในเกมจนกว่าจะกดเอง

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local VirtualUser = game:GetService("VirtualUser")
local TeleportService = game:GetService("TeleportService")
local LocalPlayer = Players.LocalPlayer

local env = (typeof(getgenv) == "function" and getgenv()) or _G
env.APLRun = (env.APLRun or 0) + 1
local RUN = env.APLRun
local function alive() return env.APLRun == RUN end

local logs = {}
local function log(s)
    table.insert(logs, 1, os.date("%H:%M:%S ") .. tostring(s))
    while #logs > 12 do table.remove(logs) end
end

-- ปิด/เปิดสวิตช์ในหน้าต่างจากโค้ด (ให้ลูปปิดสวิตช์ตัวเองได้)
local function setToggle(id, v)
    pcall(function() env.APLFluent.Options[id]:SetValue(v) end)
end

local function req(parent, name)
    local ok, m = pcall(function() return require(parent:WaitForChild(name, 10)) end)
    if ok then return m end
    log("โหลด " .. name .. " ไม่ได้: " .. tostring(m))
    return nil
end

local Shared = RS:WaitForChild("Shared")
local Client = RS:WaitForChild("Client")
local Net = req(Shared, "Net")
local Story = req(Shared, "Story")
local Defs = req(Shared, "Defs")
local BossRush = req(Shared, "BossRush")
local Raid = req(Shared, "Raid")
local ElemRush = req(Shared, "ElemRush")
local Tavern = req(Shared, "Tavern")
local UI = req(Client, "UI")
local StoryUI = req(Client, "StoryUI")
local RaidUI = req(Client, "RaidUI")
local BossRushUI = req(Client, "BossRushUI")
local SecretUI = req(Client, "SecretUI")
local DungeonUI = req(Client, "DungeonUI")
local ElemRushUI = req(Client, "ElemRushUI")

---------------------------------------------------------------- ค่าตั้ง
local cfg = {
    -- Story
    storyLoop = false,
    storyDiff = 1, storyChapter = 1, storyIndex = 1,
    storyMode = "เล่นด่านที่เลือกซ้ำ",
    storyGap = 3, storyMax = 0, storyStopLose = false,
    -- Raid
    raidLoop = false, raidBoss = nil, raidDiff = 1, raidGap = 5, raidMax = 0,
    -- Rush
    rushLoop = false, rushId = nil,
    -- Elem
    elemLoop = false, elemKey = nil, elemGap = 5,
    -- World Boss
    wbLoop = false, wbEvery = 300,
    -- สุ่ม
    sumLoop = false, sumBanner = nil, sumCount = 10, sumKeep = 0, sumMax = 0, sumGap = 1,
    tapReveal = false, tapGap = 0.8,
    -- รางวัล
    claimLoop = false, claimEvery = 90,
    claim = { daily = true, bonus = true, offline = true, all = true, group = false },
    tavernLoop = false,
    -- อื่นๆ
    antiAfk = false,
}
local stat = {
    story = "-", raid = "-", rush = "-", elem = "-", wb = "-", summon = "-", claim = "-", tavern = "-", code = "-",
    storyRuns = 0, storyWin = 0, storyLose = 0, storyGems = 0,
    raidRuns = 0, raidWin = 0, rolls = 0, claims = 0, tavernGot = 0,
}

---------------------------------------------------------------- เรียกเซิร์ฟ
local function invoke(name, ...)
    if not Net then return nil, "โหลด Net ไม่ได้" end
    local args = table.pack(...)
    local ok, r = pcall(function() return Net.Func(name):InvokeServer(table.unpack(args, 1, args.n)) end)
    if not ok then return nil, tostring(r) end
    return r
end
local function fire(name, ...)
    if not Net then return end
    local args = table.pack(...)
    pcall(function() Net.Event(name):FireServer(table.unpack(args, 1, args.n)) end)
end
local function okOf(r) return type(r) == "table" and r.ok == true end
local function msgOf(r, err)
    if type(r) == "table" then
        if r.ok then return "สำเร็จ" end
        return tostring(r.msg or "ไม่สำเร็จ")
    end
    return err or "ไม่มีคำตอบ"
end

---------------------------------------------------------------- ข้อมูลผู้เล่น
local captured
pcall(function()
    RS:WaitForChild("Remotes"):WaitForChild("Data").OnClientEvent:Connect(function(d)
        if type(d) == "table" then captured = d end
    end)
end)
local function data()
    if UI and UI.Data then
        local ok, d = pcall(UI.Data)
        if ok and type(d) == "table" then return d end
    end
    return captured
end
local function serverNow()
    if Defs and Defs.ServerNow then
        local ok, t = pcall(Defs.ServerNow)
        if ok and t then return t end
    end
    return os.time()
end

-- กำลังอยู่ในโหมดไหน (Infinite = ว่าง)
local lockUntil, lockName = 0, nil
local function check(mod, fn)
    if mod and mod[fn] then
        local ok, r = pcall(mod[fn])
        return ok and r == true
    end
    return false
end
local function busyWhere()
    if check(StoryUI, "InStory") then return "Story" end
    if check(RaidUI, "InRaid") then return "Raid" end
    if check(BossRushUI, "InRush") then return "Boss Rush" end
    if check(ElemRushUI, "InFight") then return "Elem Rush" end
    if check(SecretUI, "InFight") then return "Secret" end
    if check(DungeonUI, "InFight") then return "Dungeon" end
    if os.clock() < lockUntil then return lockName end
    return nil
end
local function lock(name, secs) lockName = name; lockUntil = os.clock() + secs end

---------------------------------------------------------------- Story
local function diffName(i)
    return Story and Story.Diffs and Story.Diffs[i] and Story.Diffs[i].name or tostring(i)
end
local function stageNum(ch, idx)
    local c = Story and Story.Chapters and Story.Chapters[ch]
    local s = c and c.stages and c.stages[idx]
    return s and s.n
end
local function stageCode(n)
    local st = Story and Story.Stage and Story.Stage(n)
    return st and (st.code .. " " .. tostring(st.name)) or ("ด่าน " .. tostring(n))
end
local function starsOf(d, diff, n)
    local ok, prog = pcall(Story.Prog, d, diff)
    return ok and type(prog) == "table" and (tonumber(prog[n]) or 0) or 0
end
local function unlocked(d, diff, n)
    local ok, r = pcall(function() return Story.Unlocked(Story.Prog(d, diff), n) end)
    return ok and r == true
end

local storyTarget -- ด่านที่จะลงรอบถัดไป (โหมดไล่ต่อ)
local lastStoryStart = 0
local function pickStory()
    local d = data()
    if not (d and Story) then return nil, nil, "ยังไม่ได้ข้อมูลผู้เล่น" end
    local diff = cfg.storyDiff
    if cfg.storyMode == "ด่านที่ยังไม่ผ่าน (เกมเลือก)" then
        local ok, dd, n = pcall(Story.Continue, d)
        if ok and n then return n, dd end
        return nil, nil, "หาด่านไม่ได้"
    end
    local base = stageNum(cfg.storyChapter, cfg.storyIndex)
    if not base then return nil, nil, "ด่านที่เลือกไม่ถูกต้อง" end
    local n = base
    if cfg.storyMode == "ไล่ต่อจากด่านที่เลือก" then
        n = storyTarget or base
        -- ผ่านแล้วขยับไปด่านถัดไปที่ปลดล็อก
        while starsOf(d, diff, n) > 0 and n < (Story.Count or n) and unlocked(d, diff, n + 1) do n += 1 end
        storyTarget = n
    end
    if not unlocked(d, diff, n) then
        return nil, nil, ("%s %s ยังไม่ปลดล็อก"):format(diffName(diff), stageCode(n))
    end
    return n, diff
end
local function startStory()
    local n, diff, why = pickStory()
    if not n then stat.story = why; return false end
    local r, err = invoke("Story", "start", n, diff)
    stat.story = ("เริ่ม %s %s: %s"):format(diffName(diff), stageCode(n), msgOf(r, err))
    if okOf(r) then lock("Story", 6) end
    return okOf(r)
end

---------------------------------------------------------------- Raid
local function startRaid()
    local boss = cfg.raidBoss or (Raid and Raid.List and Raid.List[1])
    if not boss then stat.raid = "ไม่มีรายการบอส"; return false end
    local r, err = invoke("Raid", "create", cfg.raidDiff, boss)
    if not okOf(r) then
        -- มีห้องอยู่แล้ว ลองเริ่มเลย
        local r2, err2 = invoke("Raid", "start")
        stat.raid = ("สร้างห้อง: %s • เริ่ม: %s"):format(msgOf(r, err), msgOf(r2, err2))
        if okOf(r2) then lock("Raid", 8) end
        return okOf(r2)
    end
    task.wait(0.8)
    local r2, err2 = invoke("Raid", "start")
    stat.raid = ("เริ่ม %s (%s): %s"):format(tostring(boss), tostring(cfg.raidDiff), msgOf(r2, err2))
    if okOf(r2) then lock("Raid", 8) end
    return okOf(r2)
end

---------------------------------------------------------------- Boss Rush
local function rushLeft()
    local d = data()
    if not (d and BossRush and BossRush.RestLeft) then return nil end
    local ok, left = pcall(BossRush.RestLeft, d.rushClearAt, serverNow())
    return ok and left or nil
end
local function startRush()
    local id = cfg.rushId or (BossRush and BossRush.Rushes and BossRush.Rushes[1] and BossRush.Rushes[1].id)
    if not id then stat.rush = "ไม่มีรายการ Rush"; return false end
    local r, err = invoke("Rush", "start", id)
    stat.rush = ("เริ่ม %s: %s"):format(tostring(id), msgOf(r, err))
    if okOf(r) then lock("Boss Rush", 8) end
    return okOf(r)
end

---------------------------------------------------------------- Elem Rush
local function startElem()
    local key = cfg.elemKey or (ElemRush and ElemRush.List and ElemRush.List[1])
    if not key then stat.elem = "ไม่มีรายการ"; return false end
    local r, err = invoke("Elem", "start", key)
    stat.elem = ("เริ่ม %s: %s"):format(tostring(key), msgOf(r, err))
    if okOf(r) then lock("Elem Rush", 8) end
    return okOf(r)
end

---------------------------------------------------------------- World Boss
local lastWb = -1e9
local function fightWB()
    lastWb = os.clock()
    local r, err = invoke("WorldBoss", "fight")
    stat.wb = "สู้: " .. msgOf(r, err) .. " " .. os.date("%H:%M")
    if okOf(r) then lock("World Boss", 150) end
    task.delay(3, function() invoke("WorldBoss", "openbag") end)
    return okOf(r)
end

---------------------------------------------------------------- ผลการสู้
pcall(function()
    RS.Remotes:WaitForChild("Battle").OnClientEvent:Connect(function(kind, p)
        if not alive() or type(kind) ~= "string" then return end
        if kind == "storyend" and type(p) == "table" then
            stat.storyRuns += 1
            if p.win then stat.storyWin += 1 else stat.storyLose += 1 end
            stat.storyGems += tonumber(p.gems) or 0
            log(("Story %s %s: %s +%d เพชร"):format(diffName(p.diff), stageCode(p.stage), p.win and "ชนะ" or "แพ้", tonumber(p.gems) or 0))
            if not p.win and cfg.storyStopLose and cfg.storyLoop then
                cfg.storyLoop = false
                stat.story = "แพ้ -> หยุดลูป Story แล้ว"
                pcall(function() env.APLFluent.Options.APLStoryLoop:SetValue(false) end)
            end
            if cfg.storyMax > 0 and stat.storyRuns >= cfg.storyMax and cfg.storyLoop then
                cfg.storyLoop = false
                stat.story = ("ครบ %d รอบ -> หยุด"):format(cfg.storyMax)
                pcall(function() env.APLFluent.Options.APLStoryLoop:SetValue(false) end)
            end
            lock("Story", cfg.storyGap)
        elseif kind == "raidend" then
            stat.raidRuns += 1
            if type(p) == "table" and p.win then stat.raidWin += 1 end
            log("Raid จบ " .. ((type(p) == "table" and p.win) and "ชนะ" or ""))
            if cfg.raidMax > 0 and stat.raidRuns >= cfg.raidMax and cfg.raidLoop then
                cfg.raidLoop = false
                pcall(function() env.APLFluent.Options.APLRaidLoop:SetValue(false) end)
            end
            lock("Raid", cfg.raidGap)
        elseif kind == "rushend" or kind == "erushend" then
            log(kind == "rushend" and "Boss Rush จบ" or "Elem Rush จบ")
            lock("พัก", cfg.elemGap)
        elseif kind:lower():find("end") and lockName == "World Boss" then
            lock("พัก", 3)
        end
    end)
end)

---------------------------------------------------------------- ตัวจัดคิว (ทีละโหมด เมื่อว่าง)
-- ลำดับ: World Boss > Boss Rush > Elem Rush > Raid > Story
local lastTry = {}
local function tryEvery(k, secs)
    if os.clock() - (lastTry[k] or 0) < secs then return false end
    lastTry[k] = os.clock()
    return true
end
task.spawn(function()
    while alive() do
        pcall(function()
            if busyWhere() then return end
            if cfg.wbLoop and os.clock() - lastWb >= cfg.wbEvery then fightWB() return end
            if cfg.rushLoop then
                local left = rushLeft()
                if left and left <= 0 then
                    if tryEvery("rush", 15) then startRush() return end
                elseif left then
                    stat.rush = ("คูลดาวน์อีก %d:%02d"):format(left // 60, math.floor(left % 60))
                end
            end
            if cfg.elemLoop and tryEvery("elem", 20) then if startElem() then return end end
            if cfg.raidLoop and tryEvery("raid", 10) then if startRaid() then return end end
            if cfg.storyLoop and tryEvery("story", math.max(3, cfg.storyGap)) then startStory() end
        end)
        task.wait(1)
    end
end)

---------------------------------------------------------------- รางวัล / Tavern
local CLAIM_KEYS = { "daily", "bonus", "offline", "all", "group" }
local function claimNow()
    local got, list = 0, {}
    for _, k in ipairs(CLAIM_KEYS) do
        if cfg.claim[k] then
            local r = invoke("Claim", k)
            if okOf(r) then got += 1; table.insert(list, k) end
            task.wait(0.4)
        end
    end
    stat.claims += got
    stat.claim = ("%s ได้ %d อย่าง %s (รวม %d)"):format(os.date("%H:%M"), got,
        #list > 0 and ("[" .. table.concat(list, ",") .. "]") or "", stat.claims)
end
local function tavernNow()
    local d = data()
    if not (d and Tavern and Tavern.Runs) then stat.tavern = "ยังไม่ได้ข้อมูลผู้เล่น"; return end
    local ok, runs = pcall(Tavern.Runs, d)
    if not ok then stat.tavern = "อ่านข้อมูล Tavern ไม่ได้"; return end
    local done, waiting, soon = 0, 0, nil
    for _, run in ipairs(runs) do
        if run.left <= 0 then
            local r = invoke("Tavern", "collect", run.slot)
            if okOf(r) then done += 1 end
            task.wait(0.5)
        else
            waiting += 1
            soon = soon and math.min(soon, run.left) or run.left
        end
    end
    stat.tavernGot += done
    stat.tavern = ("เก็บแล้ว %d • ไปอยู่ %d%s"):format(stat.tavernGot, waiting,
        soon and (" • เสร็จอันแรกใน %d นาที"):format(math.ceil(soon / 60)) or "")
end
task.spawn(function()
    local nextClaim, nextTav = 0, 0
    while alive() do
        if cfg.claimLoop and os.clock() >= nextClaim then
            nextClaim = os.clock() + cfg.claimEvery
            pcall(claimNow)
        end
        if cfg.tavernLoop and os.clock() >= nextTav then
            nextTav = os.clock() + 60
            pcall(tavernNow)
        end
        task.wait(1)
    end
end)

---------------------------------------------------------------- สุ่ม
-- หน้าผลสุ่มของเกมรอให้แตะ 30 วิ ถ้าไม่ได้เปิด "อัญเชิญอัตโนมัติ" ของเกม (เปิดอยู่ = รอแค่ 1.5 วิ)
-- โหมดออโต้เลยใช้ระบบอัญเชิญอัตโนมัติของเกมเอง (UI.AutoSummon / ToggleAutoSummon / DoRoll) แล้วสคริปต์คุมเงื่อนไขหยุด
local VIM = game:GetService("VirtualInputManager")
local function costOf(d, n)
    local ok, c = pcall(Defs.SummonCost, d, n)
    return ok and tonumber(c) or 0
end
local function gameAuto()
    if not (UI and UI.AutoSummon) then return nil end
    local ok, st = pcall(UI.AutoSummon)
    return ok and type(st) == "table" and st or nil
end
local function stopGameAuto(why)
    local st = gameAuto()
    if st and (st.on or st.armed) then pcall(UI.StopAutoSummon, why) end
end
local function rollOnce()
    local d = data()
    if not (d and UI and UI.DoRoll and Defs and Defs.SummonCost) then
        stat.summon = "ใช้ระบบสุ่มของเกมไม่ได้"
        return false
    end
    local cost = costOf(d, cfg.sumCount)
    local gems = tonumber(d.gems) or 0
    if gems - cost < cfg.sumKeep then
        stat.summon = ("เพชรไม่พอ: มี %d ใช้ %d เก็บไว้ %d"):format(gems, cost, cfg.sumKeep)
        return false
    end
    local ok, r = pcall(UI.DoRoll, cfg.sumCount, cfg.sumBanner)
    if ok and r then
        stat.rolls += cfg.sumCount
        stat.summon = ("สุ่มแล้ว %d ครั้ง • เพชรเหลือ ~%d"):format(stat.rolls, gems - cost)
        return true
    end
    stat.summon = "เกมยังไม่พร้อมสุ่ม (กำลังโชว์ผล / แบนเนอร์ปิด)"
    return false
end

-- เริ่มอัญเชิญอัตโนมัติของเกม: ติดอาวุธ แล้วกดสุ่มครั้งแรก
local autoBase = 0
local function startGameAuto()
    local st = gameAuto()
    if not (st and UI.ToggleAutoSummon) then return rollOnce() end
    if not (st.on or st.armed) then pcall(UI.ToggleAutoSummon) end
    task.wait(0.2)
    autoBase = stat.rolls
    local ok = rollOnce()
    if ok then stat.summon = "อัญเชิญอัตโนมัติทำงาน..." end
    return ok
end

local function sumOff(msg)
    cfg.sumLoop = false
    stat.summon = msg
    stopGameAuto(msg)
    setToggle("APLSumLoop", false)
end

task.spawn(function()
    while alive() do
        if cfg.sumLoop then
            pcall(function()
                local d = data()
                local st = gameAuto()
                local gems = d and tonumber(d.gems) or 0
                local cost = d and costOf(d, cfg.sumCount) or 0
                if st and st.on then
                    -- เกมกำลังสุ่มเอง: นับจำนวน + เช็คเงื่อนไขหยุด
                    stat.rolls = autoBase + (tonumber(st.n) or 0) * cfg.sumCount
                    stat.summon = ("ออโต้: สุ่มแล้ว %d ครั้ง • เพชร %d"):format(stat.rolls, gems)
                    if cfg.sumMax > 0 and stat.rolls >= cfg.sumMax then
                        sumOff(("ครบ %d ครั้ง -> หยุด"):format(cfg.sumMax))
                    elseif gems - cost < cfg.sumKeep then
                        sumOff(("เพชรเหลือ %d ถึงที่เก็บไว้ -> หยุด"):format(gems))
                    end
                elseif cfg.sumMax > 0 and stat.rolls >= cfg.sumMax then
                    sumOff(("ครบ %d ครั้ง -> หยุด"):format(cfg.sumMax))
                elseif gems - cost < cfg.sumKeep then
                    sumOff(("เพชรไม่พอ: มี %d ใช้ %d เก็บไว้ %d -> หยุด"):format(gems, cost, cfg.sumKeep))
                else
                    startGameAuto()
                end
            end)
        end
        task.wait(math.max(1, cfg.sumGap))
    end
end)

-- แตะผ่านหน้าผลสุ่ม (ปุ่มเต็มจอ ZIndex 60 ที่เกมสร้างตอนโชว์ผล) = เหมือนผู้เล่นแตะเอง
local function findReveal()
    local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
    if not pg then return nil end
    for _, o in ipairs(pg:GetDescendants()) do
        if o:IsA("TextButton") and o.ZIndex == 60 and o.Visible and o.Text == ""
            and o.Size == UDim2.fromScale(1, 1) and o.BackgroundTransparency < 0.2 then
            return o
        end
    end
    return nil
end
local function tap(btn)
    if typeof(firesignal) == "function" then
        if pcall(firesignal, btn.Activated) then return end
    end
    if typeof(getconnections) == "function" then
        local ok = pcall(function() for _, c in ipairs(getconnections(btn.Activated)) do c:Fire() end end)
        if ok then return end
    end
    pcall(function()
        local p = btn.AbsolutePosition + btn.AbsoluteSize / 2
        VIM:SendMouseButtonEvent(p.X, p.Y, 0, true, game, 0)
        task.wait(0.05)
        VIM:SendMouseButtonEvent(p.X, p.Y, 0, false, game, 0)
    end)
end
task.spawn(function()
    while alive() do
        if cfg.tapReveal then
            pcall(function()
                local b = findReveal()
                if b then tap(b) end
            end)
        end
        task.wait(cfg.tapGap or 0.8)
    end
end)

---------------------------------------------------------------- กันหลุด AFK
local function poke()
    pcall(function() VirtualUser:CaptureController(); VirtualUser:ClickButton2(Vector2.new()) end)
end
LocalPlayer.Idled:Connect(function() if alive() and cfg.antiAfk then poke() end end)
task.spawn(function()
    while alive() do
        if cfg.antiAfk then poke() end
        task.wait(60)
    end
end)

---------------------------------------------------------------- หน้าต่าง (Fluent)
local FLUENT_URL = "https://github.com/dawid-scripts/Fluent/releases/latest/download/main.lua"
local FLUENT_CACHE = "AutoFish/fluent.lua"
local function loadFluent(useCache)
    local canCache = typeof(readfile) == "function" and typeof(writefile) == "function"
        and typeof(isfile) == "function"
    local source
    if useCache and canCache and isfile(FLUENT_CACHE) then
        source = readfile(FLUENT_CACHE)
    else
        source = game:HttpGet(FLUENT_URL)
        if canCache then
            pcall(function()
                if typeof(makefolder) == "function" and not (typeof(isfolder) == "function" and isfolder("AutoFish")) then
                    makefolder("AutoFish")
                end
                writefile(FLUENT_CACHE, source)
            end)
        end
    end
    return loadstring(source)()
end
local okF, Fluent = pcall(loadFluent, true)
if not okF or typeof(Fluent) ~= "table" then okF, Fluent = pcall(loadFluent, false) end
if not okF or typeof(Fluent) ~= "table" then
    warn("[APL] โหลดหน้าต่างไม่ได้: " .. tostring(Fluent))
    return
end
if env.APLFluent then pcall(function() env.APLFluent:Destroy() end) end
env.APLFluent = Fluent

local Window = Fluent:CreateWindow({
    Title = "อนิเมะพิกเซลเลเจนด์",
    SubTitle = "ตั้งค่าได้ทุกอย่าง",
    TabWidth = 140,
    Size = UDim2.fromOffset(600, 460),
    Acrylic = false,
    Theme = "Darker",
    MinimizeKey = Enum.KeyCode.H,
})

local ready = false -- กันไม่ให้ค่าเริ่มต้นของหน้าต่างไปเปลี่ยนค่าในเกมตอนเปิด
local uiErrors = 0
-- สร้างแต่ละปุ่มแบบกันพัง: ปุ่มไหนพังก็ข้ามไป ที่เหลือยังขึ้นครบ
local buildStep = "-"
local function safe(what, fn)
    buildStep = what
    local ok, e = pcall(fn)
    if not ok then
        uiErrors += 1
        log("สร้าง " .. what .. " ไม่ได้: " .. tostring(e))
        if uiErrors <= 3 then
            pcall(function() Fluent:Notify({ Title = "สร้างปุ่ม " .. what .. " ไม่ได้", Content = tostring(e), Duration = 12 }) end)
        end
    end
end
local function tab(title, icon)
    local t
    local ok = pcall(function() t = Window:AddTab({ Title = title, Icon = icon }) end)
    if not ok or not t then t = Window:AddTab({ Title = title }) end
    return t
end
local function toggle(sec, id, title, desc, default, fn)
    safe(title, function()
        sec:AddToggle(id, { Title = title, Description = desc or "", Default = default }):OnChanged(function(v)
            fn(v, ready)
        end)
    end)
end
local function dropdown(sec, id, title, desc, values, default, fn)
    local dd
    safe(title, function()
        dd = sec:AddDropdown(id, { Title = title, Description = desc or "", Values = values, Multi = false, Default = default })
        dd:OnChanged(function(v) fn(v) end)
    end)
    return dd
end
local function slider(sec, id, title, desc, default, min, max, rounding, fn)
    safe(title, function()
        sec:AddSlider(id, { Title = title, Description = desc or "", Default = default, Min = min, Max = max, Rounding = rounding })
            :OnChanged(function(v) fn(v) end)
    end)
end
local function input(sec, id, title, desc, default, numeric, fn)
    safe(title, function()
        sec:AddInput(id, { Title = title, Description = desc or "", Default = default, Numeric = numeric, Finished = true })
            :OnChanged(function(v) fn(v) end)
    end)
end
local function button(sec, title, desc, fn)
    safe(title, function()
        sec:AddButton({ Title = title, Description = desc or "", Callback = function() task.spawn(function() pcall(fn) end) end })
    end)
end
local function para(t, title)
    local p
    safe(title, function() p = t:AddParagraph({ Title = title, Content = "-" }) end)
    return p
end

local Tabs = {
    story = tab("Story", "map"),
    raid = tab("Raid / บอส", "swords"),
    summon = tab("สุ่ม", "star"),
    reward = tab("รางวัล", "gift"),
    misc = tab("อื่นๆ", "settings"),
    status = tab("สถานะ", "list"),
}

-- ตัวช่วยกลาง (ใช้หลายแท็บ)
local function indexIn(list, v) for i, x in ipairs(list) do if x == v then return i end end return 1 end
local storyPara, raidPara, sumPara, rewPara, allPara, logPara
local tabErrors = {}
-- สร้างแต่ละแท็บแยกกัน: แท็บไหนพัง/ค้าง แท็บอื่นยังขึ้นครบ + เด้งแจ้งเตือนบอกสาเหตุ
local building = 0
local function buildTab(name, fn)
    building += 1
    task.spawn(function()
        local ok, e = xpcall(fn, function(err) return tostring(err) .. "\n" .. (debug and debug.traceback and debug.traceback() or "") end)
        if not ok then
            uiErrors += 1
            local short = tostring(e):match("^[^\n]*") or tostring(e)
            table.insert(tabErrors, name .. ": " .. short)
            log("แท็บ " .. name .. " สร้างไม่ครบ: " .. short)
            pcall(function() Fluent:Notify({ Title = "แท็บ " .. name .. " มีปัญหา", Content = short, Duration = 15 }) end)
        end
        building -= 1
    end)
    task.wait() -- ให้แต่ละแท็บเริ่มสร้างทีละอัน
end

------------------------------------------------ Story
buildTab("Story", function()
    storyPara = para(Tabs.story, "สถานะ Story")
    local sS = Tabs.story:AddSection("เลือกด่าน")
    local diffNames, chapterNames = {}, {}
    if Story and Story.Diffs then for i, d in ipairs(Story.Diffs) do diffNames[i] = d.name or tostring(i) end end
    if Story and Story.Chapters then
        for i, c in ipairs(Story.Chapters) do chapterNames[i] = ("%d. %s"):format(i, tostring(c.name)) end
    end
    local function stageNames(ch)
        local out = {}
        local c = Story and Story.Chapters and Story.Chapters[ch]
        if c and c.stages then
            for i, s in ipairs(c.stages) do out[i] = ("%d-%d %s"):format(ch, i, tostring(s.name)) end
        end
        if #out == 0 then out = { "1" } end
        return out
    end

    if #diffNames > 0 then
        dropdown(sS, "APLStoryDiff", "ระดับความยาก", "NORMAL → HARD → NIGHTMARE → ABYSS", diffNames, 1, function(v)
            cfg.storyDiff = indexIn(diffNames, v); storyTarget = nil
        end)
    end
    local stageDD
    if #chapterNames > 0 then
        dropdown(sS, "APLStoryCh", "บท (Chapter)", nil, chapterNames, 1, function(v)
            cfg.storyChapter = indexIn(chapterNames, v); cfg.storyIndex = 1; storyTarget = nil
            if stageDD then pcall(function() stageDD:SetValues(stageNames(cfg.storyChapter)); stageDD:SetValue(stageNames(cfg.storyChapter)[1]) end) end
        end)
        stageDD = dropdown(sS, "APLStoryStage", "ด่าน", "ด่าน 5 = บอสประจำบท", stageNames(1), 1, function(v)
            cfg.storyIndex = indexIn(stageNames(cfg.storyChapter), v); storyTarget = nil
        end)
    else
        log("อ่านรายชื่อบท Story ไม่ได้")
    end
    dropdown(sS, "APLStoryMode", "วิธีเล่น", "ซ้ำ = ฟาร์มด่านเดียว • ไล่ต่อ = ผ่านแล้วไปด่านถัดไปเอง • เกมเลือก = ด่านที่ยังไม่ผ่านทั้งหมด",
        { "เล่นด่านที่เลือกซ้ำ", "ไล่ต่อจากด่านที่เลือก", "ด่านที่ยังไม่ผ่าน (เกมเลือก)" }, 1, function(v)
            cfg.storyMode = v; storyTarget = nil
        end)

    local sS2 = Tabs.story:AddSection("การวนลูป")
    toggle(sS2, "APLStoryLoop", "▶ วนเล่น Story", "ว่างเมื่อไหร่ลงด่านตามที่เลือกให้ (สคริปต์คุมเอง ปิดออโต้ของเกมด้านล่างไว้จะไม่ซ้อนกัน)", false, function(v)
        cfg.storyLoop = v
        if v then storyTarget = nil; stat.storyRuns = 0 end
    end)
    slider(sS2, "APLStoryGap", "พักระหว่างรอบ (วินาที)", nil, 3, 1, 30, 0, function(v) cfg.storyGap = v end)
    input(sS2, "APLStoryMax", "หยุดเมื่อครบกี่รอบ", "0 = ไม่จำกัด", "0", true, function(v) cfg.storyMax = tonumber(v) or 0 end)
    toggle(sS2, "APLStoryStopLose", "หยุดเมื่อแพ้", nil, false, function(v) cfg.storyStopLose = v end)
    button(sS2, "เริ่มด่านที่เลือกตอนนี้ (ครั้งเดียว)", nil, function() startStory() end)
    button(sS2, "ออกจากด่าน", "กลับไปโหมด Infinite", function()
        local r, err = invoke("Story", "leave"); stat.story = "ออกจากด่าน: " .. msgOf(r, err)
    end)

    local sS3 = Tabs.story:AddSection("ออโต้ของเกมเอง")
    dropdown(sS3, "APLGameStoryAuto", "ออโต้ Story ของเกม", "ปุ่ม AUTO ในหน้าผลของเกม (เปลี่ยนค่าในเกมเมื่อเลือกเท่านั้น)",
        { "ไม่เปลี่ยน", "ปิด", "NEXT (ไปด่านต่อ)", "REPEAT (ซ้ำด่านเดิม)" }, 1, function(v)
            if not ready or v == "ไม่เปลี่ยน" then return end
            local val = (v == "NEXT (ไปด่านต่อ)" and true) or (v == "REPEAT (ซ้ำด่านเดิม)" and "repeat") or false
            local d = data(); if d then d.storyAuto = val end
            fire("Setting", "storyAuto", val)
            log("ตั้งออโต้ Story ของเกม = " .. tostring(val))
        end)
    toggle(sS3, "APLAutoBattle", "สู้อัตโนมัติ (ปุ่ม AUTO ตอนสู้)", "ใช้กับทุกโหมด", false, function(v, isReady)
        if not isReady then return end
        local d = data(); if d then d.auto = v end
        fire("Setting", "auto", v)
    end)

end)
------------------------------------------------ Raid / บอส
buildTab("Raid / บอส", function()
    raidPara = para(Tabs.raid, "สถานะ")
    local sR = Tabs.raid:AddSection("Raid")
    local raidKeys, raidNames = {}, {}
    if Raid and Raid.List then
        for i, k in ipairs(Raid.List) do
            raidKeys[i] = k
            local b = Raid.Bosses and Raid.Bosses[k]
            raidNames[i] = b and b.name and (tostring(b.name) .. " (" .. k .. ")") or k
        end
    end
    local raidDiffNames = {}
    if Raid and Raid.Diffs then for i, d in ipairs(Raid.Diffs) do raidDiffNames[i] = d.name or tostring(i) end end
    if #raidNames > 0 then
        cfg.raidBoss = raidKeys[1]
        dropdown(sR, "APLRaidBoss", "บอส", nil, raidNames, 1, function(v) cfg.raidBoss = raidKeys[indexIn(raidNames, v)] end)
    end
    if #raidDiffNames > 0 then
        dropdown(sR, "APLRaidDiff", "ระดับ", nil, raidDiffNames, 1, function(v) cfg.raidDiff = indexIn(raidDiffNames, v) end)
    end
    toggle(sR, "APLRaidLoop", "▶ วนเล่น Raid (เล่นคนเดียว)", "สร้างห้องเอง แล้วเริ่มทันที จบแล้วลงใหม่", false, function(v)
        cfg.raidLoop = v; if v then stat.raidRuns = 0 end
    end)
    slider(sR, "APLRaidGap", "พักระหว่างรอบ (วินาที)", nil, 5, 1, 60, 0, function(v) cfg.raidGap = v end)
    input(sR, "APLRaidMax", "หยุดเมื่อครบกี่รอบ", "0 = ไม่จำกัด", "0", true, function(v) cfg.raidMax = tonumber(v) or 0 end)
    button(sR, "สร้างห้อง + เริ่มตอนนี้", nil, function() startRaid() end)
    button(sR, "ออกจากห้อง Raid", nil, function() local r, e = invoke("Raid", "leave"); stat.raid = "ออก: " .. msgOf(r, e) end)
    toggle(sR, "APLGameRaidAuto", "AUTO RAID ของเกม", "ให้เกมลงซ้ำเองเมื่อเป็นหัวปาร์ตี้", false, function(v, isReady)
        if not isReady then return end
        local d = data(); if d then d.raidAuto = v end
        fire("Setting", "raidAuto", v)
    end)

    local sB = Tabs.raid:AddSection("Boss Rush (คูลดาวน์ 1 ชม.)")
    local rushNames, rushIds = {}, {}
    if BossRush and BossRush.Rushes then
        for i, r in ipairs(BossRush.Rushes) do rushNames[i] = tostring(r.name or r.id); rushIds[i] = r.id end
    end
    if #rushNames > 0 then
        cfg.rushId = rushIds[1]
        dropdown(sB, "APLRushId", "เลือก Rush", nil, rushNames, 1, function(v) cfg.rushId = rushIds[indexIn(rushNames, v)] end)
    end
    toggle(sB, "APLRushLoop", "▶ เริ่มเองเมื่อคูลดาวน์หมด", nil, false, function(v) cfg.rushLoop = v end)
    button(sB, "เริ่ม Rush ตอนนี้", nil, function() startRush() end)
    toggle(sB, "APLGameRushAuto", "ไปบอสต่อเอง (rushAuto ของเกม)", "ชนะบอสแล้วไปตัวต่อไปโดยไม่ต้องกด", false, function(v, isReady)
        if not isReady then return end
        local d = data()
        if d then d.opts = type(d.opts) == "table" and d.opts or {}; d.opts.rushAuto = v end
        fire("Setting", "opt", { "rushAuto", v })
    end)

    local sE = Tabs.raid:AddSection("Elemental Rush")
    local elemKeys, elemNames = {}, {}
    if ElemRush and ElemRush.List then
        for i, k in ipairs(ElemRush.List) do
            elemKeys[i] = k
            local b = ElemRush.Bosses and ElemRush.Bosses[k]
            elemNames[i] = b and b.name and tostring(b.name) or k
        end
    end
    if #elemNames > 0 then
        cfg.elemKey = elemKeys[1]
        dropdown(sE, "APLElemKey", "บอสธาตุ", "ต้องจัดทีมธาตุให้ตรงในเกมก่อน", elemNames, 1, function(v) cfg.elemKey = elemKeys[indexIn(elemNames, v)] end)
    end
    toggle(sE, "APLElemLoop", "▶ วนเล่น Elem Rush", "ลงจนหมดสิทธิ์ของวัน", false, function(v) cfg.elemLoop = v end)
    slider(sE, "APLElemGap", "พักระหว่างรอบ (วินาที)", nil, 5, 1, 60, 0, function(v) cfg.elemGap = v end)
    button(sE, "เริ่ม Elem Rush ตอนนี้", nil, function() startElem() end)

    local sW = Tabs.raid:AddSection("World Boss")
    toggle(sW, "APLWbLoop", "▶ ลง World Boss ตามรอบ", nil, false, function(v) cfg.wbLoop = v; if v then lastWb = -1e9 end end)
    slider(sW, "APLWbEvery", "ทุกกี่นาที", nil, 5, 1, 120, 0, function(v) cfg.wbEvery = v * 60 end)
    button(sW, "สู้ World Boss ตอนนี้", nil, function() fightWB() end)
    button(sW, "เปิดกระเป๋ารางวัลบอส", nil, function() local r, e = invoke("WorldBoss", "openbag"); stat.wb = "เปิดกระเป๋า: " .. msgOf(r, e) end)

end)
------------------------------------------------ สุ่ม
buildTab("สุ่ม", function()
    sumPara = para(Tabs.summon, "สถานะการสุ่ม")

    local sA = Tabs.summon:AddSection("โหมดสุ่มออโต้")
    toggle(sA, "APLSumLoop", "▶ สุ่มออโต้", "ใช้อัญเชิญอัตโนมัติของเกม (ผลโชว์แค่ 1.5 วิ ไม่ค้าง) สคริปต์คุมให้หยุดเมื่อเพชรถึงที่เก็บไว้หรือครบจำนวน", false, function(v, isReady)
        cfg.sumLoop = v
        if v then stat.rolls = 0 elseif isReady then stopGameAuto("หยุดสุ่มออโต้") end
    end)
    toggle(sA, "APLTapReveal", "แตะผ่านหน้าผลสุ่มให้อัตโนมัติ", "หน้าผลสุ่มค้างรอแตะ 30 วิ เปิดอันนี้สคริปต์แตะให้เหมือนเราแตะเอง", false, function(v) cfg.tapReveal = v end)
    slider(sA, "APLTapGap", "แตะทุกกี่วินาที", "", 0.8, 0.3, 3, 1, function(v) cfg.tapGap = v end)
    button(sA, "หยุดอัญเชิญอัตโนมัติของเกม", "ถ้าเกมยังสุ่มต่อเอง กดอันนี้", function() sumOff("หยุดแล้ว") end)
    button(sA, "สุ่มครั้งเดียวตอนนี้", "ตามแบนเนอร์/จำนวนด้านล่าง", function() rollOnce() end)

    local sSu = Tabs.summon:AddSection("ตั้งค่าการสุ่ม")
    dropdown(sSu, "APLSumCount", "สุ่มครั้งละ", "", { "1", "10", "50" }, 2, function(v) cfg.sumCount = tonumber(v) or 10 end)
    input(sSu, "APLSumKeep", "เก็บเพชรไว้อย่างน้อย", "เพชรเหลือเท่านี้แล้วหยุด", "0", true, function(v) cfg.sumKeep = tonumber(v) or 0 end)
    input(sSu, "APLSumMax", "สุ่มรวมไม่เกิน (ครั้ง)", "0 = จนกว่าเพชรจะถึงที่เก็บไว้", "0", true, function(v) cfg.sumMax = tonumber(v) or 0 end)
    slider(sSu, "APLSumGap", "เว้นระหว่างครั้ง (วินาที)", "", 1, 1, 10, 0, function(v) cfg.sumGap = v end)
    toggle(sSu, "APLSkipAnim", "ข้ามแอนิเมชันตอนสุ่ม", "ของเกมเอง ต้องมีบัตรผ่าน AUTO SKIP (ไม่มีจะเปิดหน้าซื้อของเกม)", false, function(v, isReady)
        if not isReady then return end
        pcall(function()
            if UI and UI.AutoSkipOn and UI.ToggleAutoSkip and (UI.AutoSkipOn() == true) ~= v then UI.ToggleAutoSkip() end
        end)
    end)

    -- แบนเนอร์: สร้างรายการทีหลัง (กันหน้าแท็บค้างตอนอ่านข้อมูลแบนเนอร์)
    local bannerNames, bannerIds = { "แบนเนอร์ปกติ (Standard)" }, { false }
    local bannerDD = dropdown(sSu, "APLBanner", "แบนเนอร์", "เฉพาะแบนเนอร์ที่เปิดอยู่ตอนนี้", bannerNames, 1, function(v)
        cfg.sumBanner = bannerIds[indexIn(bannerNames, v)] or nil
    end)
    task.spawn(function()
        local names, ids = { "แบนเนอร์ปกติ (Standard)" }, { false }
        pcall(function()
            local now = serverNow()
            for _, b in ipairs(Defs and Defs.Banners or {}) do
                local live = false
                pcall(function() live = Defs.BannerLive(b, now) == true end)
                if live and b.id then
                    table.insert(names, tostring(b.name or b.id))
                    table.insert(ids, b.id)
                end
            end
        end)
        if #names > 1 and bannerDD then
            bannerNames, bannerIds = names, ids
            pcall(function() bannerDD:SetValues(names) end)
            pcall(function() bannerDD:SetValue(names[1]) end)
        end
        log(("แบนเนอร์ที่เปิดอยู่: %d"):format(#names - 1))
    end)
end)
------------------------------------------------ รางวัล
buildTab("รางวัล", function()
    rewPara = para(Tabs.reward, "สถานะรางวัล")
    local sC = Tabs.reward:AddSection("รับรางวัล (เลือกได้ทีละอย่าง)")
    toggle(sC, "APLCDaily", "รางวัลรายวัน (daily)", nil, true, function(v) cfg.claim.daily = v end)
    toggle(sC, "APLCBonus", "โบนัส (bonus)", nil, true, function(v) cfg.claim.bonus = v end)
    toggle(sC, "APLCOffline", "รางวัลออฟไลน์ (offline)", nil, true, function(v) cfg.claim.offline = v end)
    toggle(sC, "APLCAll", "ภารกิจ + ความสำเร็จ (CLAIM ALL)", nil, true, function(v) cfg.claim.all = v end)
    toggle(sC, "APLCGroup", "รางวัลกลุ่ม (ต้องอยู่กลุ่มเกม)", nil, false, function(v) cfg.claim.group = v end)
    toggle(sC, "APLClaimLoop", "▶ รับอัตโนมัติตามรอบ", "รับเฉพาะอันที่ติ๊กไว้ข้างบน", false, function(v) cfg.claimLoop = v end)
    slider(sC, "APLClaimEvery", "ทุกกี่วินาที", nil, 90, 30, 600, 0, function(v) cfg.claimEvery = v end)
    button(sC, "รับตอนนี้", nil, function() claimNow() end)

    local sT = Tabs.reward:AddSection("Tavern")
    toggle(sT, "APLTavernLoop", "▶ เก็บภารกิจที่ครบเวลาอัตโนมัติ", "เช็คทุก 1 นาที (ส่งภารกิจใหม่ต้องเลือกทีมในเกม)", false, function(v) cfg.tavernLoop = v end)
    button(sT, "เก็บตอนนี้", nil, function() tavernNow() end)
    button(sT, "สุ่มภารกิจใหม่ (Reroll)", "อาจใช้ของในเกมตามที่เกมกำหนด", function()
        local r, e = invoke("Tavern", "reroll"); stat.tavern = "Reroll: " .. msgOf(r, e)
    end)

    local sCode = Tabs.reward:AddSection("โค้ด")
    local codeText = ""
    safe("ช่องโค้ด", function()
        sCode:AddInput("APLCodes", { Title = "โค้ด", Description = "ใส่หลายโค้ดได้ คั่นด้วย , หรือเว้นวรรค", Default = "", Finished = false })
            :OnChanged(function(v) codeText = v end)
    end)
    button(sCode, "แลกโค้ด", nil, function()
        local res = {}
        for code in codeText:gmatch("[^,%s]+") do
            local r, err = invoke("Code", code)
            table.insert(res, code .. ": " .. msgOf(r, err))
            task.wait(0.6)
        end
        stat.code = #res > 0 and table.concat(res, "\n") or "ยังไม่ได้ใส่โค้ด"
    end)

end)
------------------------------------------------ อื่นๆ
buildTab("อื่นๆ", function()
    local sM = Tabs.misc:AddSection("ตัวช่วย")
    toggle(sM, "APLAfk", "กันหลุด AFK", "เกมจะย้ายเซิร์ฟเองถ้าไม่ขยับ ~18 นาที", false, function(v) cfg.antiAfk = v end)
    button(sM, "เข้าเซิร์ฟใหม่ (Rejoin)", nil, function() TeleportService:Teleport(game.PlaceId, LocalPlayer) end)
    button(sM, "หยุดลูปทั้งหมด", "ปิดทุกอย่างที่วนอยู่ (ไม่ปิดหน้าต่าง)", function()
        for _, id in ipairs({ "APLStoryLoop", "APLRaidLoop", "APLRushLoop", "APLElemLoop", "APLWbLoop", "APLSumLoop", "APLClaimLoop", "APLTavernLoop" }) do
            pcall(function() Fluent.Options[id]:SetValue(false) end)
        end
    end)
    button(sM, "ปิดสคริปต์", nil, function()
        env.APLRun = (env.APLRun or 0) + 1
        pcall(function() Fluent:Destroy() end)
    end)

end)
------------------------------------------------ สถานะรวม
buildTab("สถานะ", function()
    allPara = para(Tabs.status, "ภาพรวม")
    logPara = para(Tabs.status, "บันทึก")

end)
-- รอสร้างครบ (สูงสุด 10 วิ) ค่อยเปิดให้ปุ่มเปลี่ยนค่าในเกมได้
do
    local t = os.clock() + 10
    while building > 0 and os.clock() < t do task.wait(0.1) end
    if building > 0 then
        log(("มี %d แท็บสร้างค้างเกิน 10 วิ (ค้างที่: %s)"):format(building, buildStep))
        pcall(function() Fluent:Notify({ Title = "บางแท็บสร้างค้าง", Content = "แคปแท็บสถานะส่งมาให้ดู", Duration = 15 }) end)
    end
end
ready = true
pcall(function() Window:SelectTab(1) end)
pcall(function()
    Fluent:Notify({ Title = "อนิเมะพิกเซลเลเจนด์", Content = uiErrors > 0
        and ("โหลดแล้ว แต่มี %d ปุ่มสร้างไม่ได้ ดูแท็บสถานะ"):format(uiErrors)
        or "โหลดแล้ว • กด H ซ่อน/โชว์", Duration = 6 })
end)

local function setP(p, s) if p then pcall(function() p:SetDesc(s) end) end end
task.spawn(function()
    while alive() and not Fluent.Unloaded do
        local d = data()
        local gems = d and tonumber(d.gems) or 0
        local where = busyWhere() or "ว่าง / Infinite"
        local nd = d and "" or "\n⚠ ยังไม่ได้ข้อมูลผู้เล่น"
        local sel = ""
        pcall(function()
            local n = stageNum(cfg.storyChapter, cfg.storyIndex)
            sel = ("%s %s  ดาว %d"):format(diffName(cfg.storyDiff), n and stageCode(n) or "-", d and n and starsOf(d, cfg.storyDiff, n) or 0)
        end)
        setP(storyPara, ("ตอนนี้: %s • เพชร %d%s\nเลือกไว้: %s\nรอบนี้: %d (ชนะ %d แพ้ %d) • ได้เพชร %d\n%s"):format(
            where, gems, nd, sel, stat.storyRuns, stat.storyWin, stat.storyLose, stat.storyGems, stat.story))
        local left = rushLeft()
        setP(raidPara, ("ตอนนี้: %s\nRaid: %s (รอบ %d ชนะ %d)\nBoss Rush: %s%s\nElem: %s\nWorld Boss: %s"):format(
            where, stat.raid, stat.raidRuns, stat.raidWin, stat.rush,
            left and (left > 0 and ("\nคูลดาวน์ Rush อีก %d นาที"):format(math.ceil(left / 60)) or "\nRush พร้อมลง") or "",
            stat.elem, stat.wb))
        setP(sumPara, ("เพชร: %d\n%s"):format(gems, stat.summon))
        setP(rewPara, ("รางวัล: %s\nTavern: %s\nโค้ด:\n%s"):format(stat.claim, stat.tavern, stat.code))
        setP(allPara, ("ตอนนี้: %s • เพชร %d%s\nStory %d รอบ • Raid %d รอบ • สุ่ม %d • รางวัล %d • Tavern %d\nปุ่มที่สร้างไม่ได้: %d"):format(
            where, gems, nd, stat.storyRuns, stat.raidRuns, stat.rolls, stat.claims, stat.tavernGot, uiErrors))
        setP(logPara, #logs > 0 and table.concat(logs, "\n") or "-")
        task.wait(0.5)
    end
    if alive() then env.APLRun += 1 end
end)
