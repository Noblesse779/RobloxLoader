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

local VERSION = "v9.33 • 20/12"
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

-- อัปเดต 20/12: เกมย้ายโมดูลหน้าจอ (StoryUI / RaidUI / BossRushUI / ...) ไปไว้ใน Client.Screens
--   เดิมหาใน Client ตรงๆ ไม่เจอ -> เช็ก "กำลังตี Boss Rush / Raid" ไม่ได้ -> ไก่ตันวาร์ปไปสตอรี่ทั้งที่บอสยังไม่ตาย
--   ตอนนี้ของใน Client: หาใน Client.Screens ก่อน ไม่เจอค่อยหาใน Client (ใช้ได้ทั้งเกมเวอร์ชันเก่าและใหม่)
local function req(parent, name)
    local ok, m = pcall(function()
        local inst = parent:FindFirstChild(name)
        if not inst and parent.Name == "Client" and parent.Parent == RS then
            local scr = parent:FindFirstChild("Screens") or parent:WaitForChild("Screens", 5)
            inst = scr and (scr:FindFirstChild(name) or scr:WaitForChild(name, 5))
        end
        return require(inst or parent:WaitForChild(name, 10))
    end)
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
local Crests = req(Shared, "Crests")
local Ramen = req(Shared, "Ramen")
local Pets = req(Shared, "Pets")
local Equip = req(Shared, "Equip")
local TokenShop = req(Shared, "TokenShop")
local Guild = req(Shared, "Guild")
local Meta = req(Shared, "Meta")

---------------------------------------------------------------- ค่าตั้ง
local cfg = {
    -- ตัวละคร / เกียร์
    gearMode = "ข้อมูลเกม (พลังจริง)",
    teamAuto = false, gearAuto = false, gearOnce = false, gearUp = false, gearUpMax = 5,
    gearBreak = false, gearBreakSafe = true, gearBreakBelowA = true, gearMinRarity = 1, heroScope = "เฉพาะตัวในทีม",
    scrollAuto = false, scroll = { s = true, m = true, l = true }, scrollKeep = 0,
    dupeAuto = false, dupeTeamOnly = false, awakenAuto = false, awakenTeamOnly = true,
    heroEvery = 30,
    secretAuto = false, secretDelay = 1.5,
    -- Story
    storyLoop = false,
    storyDiff = 1, storyChapter = 1, storyIndex = 1,
    storyMode = "เล่นด่านที่เลือกซ้ำ",
    storyGap = 1, storyMax = 0, storyStopLose = false,
    -- Raid
    raidLoop = false, raidBoss = nil, raidDiff = 1, raidGap = 1, raidMax = 0,
    raidAutoDiff = false, raidPowerPct = 100, raidCycle = false, raidRotate = 0, raidLoseLimit = 3, raidBackDelay = 0.3,
    -- โหมดตัวหลัก: ใช้ได้เฉพาะชื่อผู้ใช้ในรายการนี้ (ตัวเล็ก)
    mainNames = { asura_x78 = true }, mainRaid = false, mainAuto = true,
    -- Rush
    rushLoop = false, rushId = nil, rushFast = true, autoGiveUp = true,
    -- Elem
    elemLoop = false, elemKey = nil, elemGap = 5,
    -- World Boss
    wbLoop = false, wbEvery = 300,
    -- สุ่ม
    sumLoop = false, sumBanner = nil, sumCount = 10, sumKeep = 0, sumMax = 0, sumGap = 1, sumBg = true,
    sumAuto = true, sumMinStars = 7, sumLock = false, sumPick = nil, sumTarget = false, sumTargets = { flamemask = true, tempest = true, watergod = true, braid = true, sawtooth = true, crimsonhound = true }, -- watergod = Water Goddess / Goddess of the Sacred Flood (goddess = Silver Princess)
    tapReveal = false, tapGap = 0.3,
    -- รางวัล
    claimLoop = false, claimEvery = 90,
    claim = { daily = true, bonus = true, offline = true, all = true, group = true },
    tavernLoop = false, tavernSend = false,
    -- ฟาร์มเสริม
    crestLoop = false, crestRarity = 3, crestTeamOnly = true, crestKeep = 0, crestPlan = false,
    ramenLoop = false, ramenMeal = nil, ramenCook = true, ramenEat = true,
    petLoop = false, petBeast = false, petSell = false,
    guildLoop = false,
    shopLoop = false, shopBuy = {},
    gearStack = false, gearGoldFirst = false, gearLockTop = true, gearEatA = true, smithCraft = false, reforgeLoop = false, oreKeep = 1000, teamPairs = { { "antimagic", "windspirit" } }, targetPairs = { { "flamemask", "tempest" }, { "sawtooth", "crimsonhound" } }, teamTargets = false, salvageLoop = false, salvageCommon = true, salvageEpic = true, salvageGoldSurplus = true, salvageBelow = 4, salvageKeepA = true, petBest = false, guildBoss = false,
    extraEvery = 15,
    -- อื่นๆ
    antiAfk = false,
}
local stat = {
    hero = "-", gear = "-", level = "-", secret = "-", secretSeen = 0, secretFought = 0,
    story = "-", raid = "-", rush = "-", elem = "-", wb = "-", summon = "-", claim = "-", tavern = "-", code = "-",
    storyRuns = 0, storyWin = 0, storyLose = 0, storyGems = 0,
    raidRuns = 0, raidWin = 0, rolls = 0, claims = 0, tavernGot = 0,
    crest = "-", ramen = "-", pet = "-", guild = "-", shop = "-",
}

---------------------------------------------------------------- เรียกเซิร์ฟ
-- เรียกเซิร์ฟเวอร์ แบบมีเวลาจำกัด 20 วิ: ถ้าเซิร์ฟไม่ตอบ (InvokeServer ค้าง) ลูปของสคริปต์จะไม่ค้างตายตามไปด้วย
local function invoke(name, ...)
    if not Net then return nil, "โหลด Net ไม่ได้" end
    local args = table.pack(...)
    local done, ok, r = false, false, nil
    task.spawn(function()
        ok, r = pcall(function() return Net.Func(name):InvokeServer(table.unpack(args, 1, args.n)) end)
        done = true
    end)
    local t = os.clock() + 20
    while not done and os.clock() < t do task.wait(0.05) end
    if not done then return nil, "เซิร์ฟไม่ตอบ (เกิน 20 วิ): " .. tostring(name) end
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
-- เกมเอา Remotes.Data ออกแล้ว (ดั้ม 14/12): รอแบบมีกำหนดเวลาเบื้องหลัง ไม่ให้สคริปต์ค้างก่อนเปิดหน้าต่าง
task.spawn(function()
    local remotes = RS:WaitForChild("Remotes", 30)
    local ev = remotes and remotes:WaitForChild("Data", 30)
    if ev then
        pcall(function()
            ev.OnClientEvent:Connect(function(d)
                if type(d) == "table" then captured = d end
            end)
        end)
    end
end)
local function data()
    if UI and UI.Data then
        local ok, d = pcall(UI.Data)
        if ok and type(d) == "table" then return d end
    end
    return captured
end
-- เวลาเซิร์ฟเวอร์: Shared.ServerClock.Now() (ตัวเดียวกับที่หน้าตู้สุ่มใช้) • ไม่มีค่อยใช้ Defs.ServerNow / เวลาเครื่อง
local function serverNow()
    if stat._clock == nil then
        stat._clock = false
        pcall(function() stat._clock = require(Shared:WaitForChild("ServerClock", 5)) end)
    end
    if stat._clock and stat._clock.Now then
        local ok, t = pcall(stat._clock.Now)
        if ok and tonumber(t) then return tonumber(t) end
    end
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
-- หน้าผล Story (STAGE CLEAR / DEFEATED) ค้างรอ ~20 วิ ก่อนกลับ Infinite: ถือว่าจบด่านแล้ว เริ่มด่านต่อไปได้เลย
--   (ปุ่ม NEXT STAGE ของเกม = Func("Story"):InvokeServer("start", ด่าน, ระดับ) แบบเดียวกับสคริปต์)
local SRES = { scan = 0 }
function SRES.open()
    if not (SRES.win and SRES.win.Parent) and os.clock() - SRES.scan > 3 then
        SRES.scan = os.clock()
        SRES.win = nil
        local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
        for _, o in ipairs(pg and pg:GetDescendants() or {}) do
            if o.Name == "StoryResult" and o:IsA("GuiObject") then SRES.win = o; break end
        end
    end
    return SRES.win ~= nil and SRES.win.Visible == true
end
local function busyWhere()
    if check(StoryUI, "InStory") and not SRES.open() then return "Story" end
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

local storyOverride -- โหมดไก่ตันเลือกด่านเอง
local storyTarget -- ด่านที่จะลงรอบถัดไป (โหมดไล่ต่อ)
local function pickStory()
    local d = data()
    if not (d and Story) then return nil, nil, "ยังไม่ได้ข้อมูลผู้เล่น" end
    if storyOverride then
        local on, od = storyOverride(d)
        if on then return on, od end
    end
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
-- พลังทีม = รวม Meta.Power(Meta.FighterStats(data, ตัว)) ของ 4 ตัวในทีม (สูตรเดียวกับเกม)
-- ระดับตามพลัง: ระดับสูงสุดที่ พลังทีม >= Raid.Diffs[i].rec x เปอร์เซ็นต์ที่ตั้ง
local function raidTeamPower(d)
    local sum = 0
    for _, k in ipairs(d and d.team or {}) do
        local ok, p = pcall(function() return Meta.Power(Meta.FighterStats(d, k)) end)
        sum += ok and tonumber(p) or 0
    end
    return math.floor(sum)
end
local function raidPickDiff()
    local d = data()
    if not (cfg.raidAutoDiff and d and Raid and Raid.Diffs) then return cfg.raidDiff end
    local power, best = raidTeamPower(d), 1
    for i, df in ipairs(Raid.Diffs) do
        if power >= (tonumber(df.rec) or 0) * cfg.raidPowerPct / 100 then best = i end
    end
    return best
end
local raidCycleIdx = 0
local raidRestUntil, raidRunUntil = 0, 0
local function raidResting()
    if (cfg.raidRotate or 0) <= 0 then return false end
    local now = os.clock()
    if raidRunUntil == 0 then raidRunUntil = now + cfg.raidRotate * 60 end
    if now >= raidRunUntil and now >= raidRestUntil then
        raidRestUntil = now + cfg.raidRotate * 60
        raidRunUntil = raidRestUntil + cfg.raidRotate * 60
        log(("Raid พัก %d นาที ไปฟาร์มอย่างอื่นก่อน"):format(cfg.raidRotate))
    end
    return now < raidRestUntil
end
local function startRaid()
    local boss = cfg.raidBoss or (Raid and Raid.List and Raid.List[1])
    if cfg.raidCycle and Raid and Raid.List and #Raid.List > 0 then
        raidCycleIdx = raidCycleIdx % #Raid.List + 1
        boss = Raid.List[raidCycleIdx]
        -- ห้องเดิมยังค้างหลังจบรอบ: ถ้าไม่ออกก่อน สร้างห้องใหม่จะไม่ได้แล้วไปเริ่มห้องบอสเดิมซ้ำ
        invoke("Raid", "leave")
        task.wait(0.1)
    end
    if not boss then stat.raid = "ไม่มีรายการบอส"; return false end
    -- ยังค้างหน้าผล Story (ถือว่ายังอยู่ใน Story) -> เซิร์ฟไม่ให้สร้างห้อง Raid แล้วสคริปต์ไปเริ่ม Story ต่อ = ไม่ได้ลง Raid เลย
    -- เกมให้ตีบอส Raid ได้จากหน้า Infinite เท่านั้น: ออกจาก Story (รวมหน้าผล) / ห้อง Raid เก่า ให้หมดก่อน แล้วรอจนกลับหน้า Infinite จริง
    if check(StoryUI, "InStory") or (SRES and SRES.open and SRES.open()) then invoke("Story", "leave") end
    if not cfg.raidCycle then invoke("Raid", "leave") end
    local tw = os.clock() + 4
    while os.clock() < tw and (check(StoryUI, "InStory") or check(RaidUI, "InRaid")) do task.wait(0.05) end
    local diff = raidPickDiff()
    stat.raidCreateAt = os.clock() -- หลังจากนี้ปุ่ม RaidBack บนจอ = LEAVE ของห้องใหม่ ห้ามกด
    local r, err = invoke("Raid", "create", diff, boss)
    if not okOf(r) then
        -- มีห้องอยู่แล้ว ลองเริ่มเลย
        local r2, err2 = invoke("Raid", "start")
        stat.raid = ("สร้างห้อง: %s • เริ่ม: %s"):format(msgOf(r, err), msgOf(r2, err2))
        if okOf(r2) then lock("Raid", 8) elseif os.clock() - (stat.raidLogAt or -1e9) > 60 then stat.raidLogAt = os.clock(); log("Raid เริ่มไม่ได้: " .. stat.raid) end
        return okOf(r2)
    end
    task.wait(0.15)
    local r2, err2 = invoke("Raid", "start")
    local dname = Raid and Raid.Diffs and Raid.Diffs[diff] and Raid.Diffs[diff].name or tostring(diff)
    stat.raid = ("เริ่ม %s (%s): %s"):format(tostring(boss), dname, msgOf(r2, err2))
    if okOf(r2) then
        lock("Raid", 8)
        local gap = os.clock() - (stat.raidEndAt or -1e9)
        if gap < 120 then stat.raid = stat.raid .. (" • บอสตาย -> เริ่มตัวใหม่ %.1f วิ"):format(gap) end
    end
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
-- ชนะบอส Rush แล้วเกมขึ้นหน้า "อสูรถูกเอาชนะแล้ว" (RushChoice) รอ 15 วิ -> กด "ดำเนินการต่อ" ให้ทันที
--   = Func("Rush"):InvokeServer("continue") แบบเดียวกับปุ่มของเกม (หน้าจะปิดเองตอนบอสตัวต่อไปเริ่ม)
task.spawn(function()
    local win, last = nil, 0
    while alive() do
        -- กดให้เสมอเมื่อสคริปต์เล่น Boss Rush อยู่ (ไม่ต้องรอปุ่ม "ชนะแล้วไปบอสต่อไปทันที" ที่โดนรีเซ็ตเป็นปิด)
        if cfg.rushFast or cfg.rushLoop then
            pcall(function()
                if not (win and win.Parent) then
                    local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
                    win = pg and pg:FindFirstChild("RushChoice", true)
                end
                if win and win.Visible and os.clock() - last > 1 then
                    last = os.clock()
                    local r, err = invoke("Rush", "continue")
                    if okOf(r) then stat.rushCont = (stat.rushCont or 0) + 1 end
                    stat.rush = "ชนะบอส -> ไปตัวต่อไป: " .. msgOf(r, err)
                end
            end)
        end
        task.wait(0.3)
    end
end)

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

-- ปุ่ม BACK ในหน้าสรุป Raid ของเกม (RaidUI: ซ่อนหน้าสรุป + Func("Raid"):InvokeServer("back"))
local function shownOnScreen(g)
    local x = g
    while x and x:IsA("GuiObject") do
        if not x.Visible then return false end
        x = x.Parent
    end
    return not (x and x:IsA("LayerCollector") and not x.Enabled)
end
-- ปุ่มเดียวกันนี้ในหน้าห้องก่อนเริ่ม = "LEAVE" (ออกจากห้อง) -> ห้ามกด ไม่งั้นห้องที่เพิ่งสร้างหลุด ต้องสร้างใหม่วนไป
function SRES.isLeave(btn)
    local leave = false
    pcall(function()
        if btn:IsA("TextButton") and tostring(btn.Text):upper():find("LEAVE") then leave = true end
        for _, o in ipairs(btn:GetDescendants()) do
            if (o:IsA("TextLabel") or o:IsA("TextButton")) and tostring(o.Text):upper():find("LEAVE") then leave = true end
        end
    end)
    return leave
end
local function pressRaidBack(onlyIfShown)
    if not alive() then return end
    local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
    local btn = pg and pg:FindFirstChild("RaidBack", true)
    if onlyIfShown and not (btn and btn:IsA("GuiButton") and shownOnScreen(btn)) then return end
    if btn and shownOnScreen(btn) and SRES.isLeave(btn) then return end -- หน้าห้องก่อนเริ่ม (LEAVE) ห้ามกด
    if btn and btn:IsA("GuiButton") and shownOnScreen(btn) then
        local fired = false
        if typeof(firesignal) == "function" then fired = pcall(firesignal, btn.Activated) end
        if not fired and typeof(getconnections) == "function" then
            fired = pcall(function() for _, c in ipairs(getconnections(btn.Activated)) do c:Fire() end end)
        end
        if fired then log("กด BACK หน้าสรุป Raid ให้แล้ว"); return end
    end
    invoke("Raid", "back")
    log("ส่ง Raid back แล้ว")
end
-- ทีมล้ม: เกมขึ้นหน้า "ทีมของคุณล้มลงแล้ว!" (Revive) ให้เลือก ฟื้นคืนชีพ (Robux) / ลองอีกครั้ง / ยอมแพ้ แล้วค้างรอ
--   ไม่กดอะไร = ด่านไม่จบ ไม่นับว่าแพ้ -> กด "ยอมแพ้" ให้ = Func("Revive"):InvokeServer("giveup") (ไม่กดฟื้นคืนชีพเด็ดขาด)
task.spawn(function()
    local win, seenAt = nil, nil
    while alive() do
        if cfg.autoGiveUp then
            pcall(function()
                if not (win and win.Parent) then
                    win = nil
                    local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
                    for _, o in ipairs(pg and pg:GetDescendants() or {}) do
                        if o.Name == "Revive" and o:IsA("TextButton") and o:GetAttribute("Window") then win = o; break end
                    end
                end
                if win and win:IsA("GuiObject") and win.Visible then
                    seenAt = seenAt or os.clock()
                    if os.clock() - seenAt > 1.5 then
                        seenAt = os.clock() + 3 -- กันกดซ้ำรัวๆ
                        local r, err = invoke("Revive", "giveup")
                        log("ทีมล้ม -> กดยอมแพ้ให้ (นับว่าแพ้): " .. msgOf(r, err))
                        pcall(function() win.Visible = false end)
                    end
                else
                    seenAt = nil
                end
            end)
        end
        task.wait(0.5)
    end
end)
-- หน้า "WELCOME BACK!" (รางวัลตอนออฟไลน์) ขึ้นทุกครั้งที่เข้าเกม -> กด COLLECT ให้ = Func("Claim"):InvokeServer("offline") แล้วปิดหน้า
task.spawn(function()
    local done = false
    for _ = 1, 600 do -- เช็ค 10 นาทีแรกหลังรันสคริปต์ (หน้านี้ขึ้นตอนเข้าเกมเท่านั้น)
        if not alive() or done then break end
        pcall(function()
            local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
            for _, o in ipairs(pg and pg:GetDescendants() or {}) do
                if o.Name == "Offline" and o:IsA("TextButton") and o:GetAttribute("Window") and o.Visible then
                    local r, err = invoke("Claim", "offline")
                    log("WELCOME BACK -> กด COLLECT ให้: " .. msgOf(r, err))
                    pcall(function() o:Destroy() end)
                    done = true
                    break
                end
            end
        end)
        task.wait(1)
    end
end)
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
            -- เกมส่ง {result = "win" | ...} (RaidUI.OnEnd: p.result == "win")
            local won = type(p) == "table" and (p.result == "win" or p.win == true)
            if won then stat.raidWin += 1; stat.raidLoseStreak = 0; stat.raidWinStreak = (stat.raidWinStreak or 0) + 1
            else stat.raidLoseStreak = (stat.raidLoseStreak or 0) + 1; stat.raidWinStreak = 0 end
            log("Raid จบ " .. (won and "ชนะ" or ("แพ้ (ติดกัน %d รอบ)"):format(stat.raidLoseStreak)))
            local wasLoop = cfg.raidLoop
            stat.raidEndAt = os.clock()
            -- หน้าสรุป Raid ค้างรอกด BACK (นับถอยหลัง ~40 วิ): ลูปของเราเปิดอยู่ -> กดให้หลัง 3 วิ
            -- ปกติตัวจับปุ่ม BACK กดไปก่อนแล้ว อันนี้กันพลาด: ถ้าปุ่มยังค้างบนจอค่อยกด
            -- บอสตาย/จบรอบ -> ออกจากหน้าสรุปทันที (ไม่รอนับถอยหลัง) แล้วไปตีบอสตัวต่อไปเลย
            if wasLoop then
                task.spawn(function()
                    pressRaidBack(true)
                    invoke("Raid", "back")
                    lockUntil = math.min(lockUntil, os.clock() + 0.1)
                end)
                task.delay(1, function() -- กันพลาด: ปุ่ม BACK ยังค้างบนจอ และยังไม่ได้สร้างห้องใหม่ ค่อยกดอีกที
                    if (stat.raidCreateAt or -1e9) < stat.raidEndAt then pressRaidBack(true) end
                end)
            end
            if cfg.raidMax > 0 and stat.raidRuns >= cfg.raidMax and cfg.raidLoop then
                cfg.raidLoop = false
                pcall(function() env.APLFluent.Options.APLRaidLoop:SetValue(false) end)
            end
            -- แพ้ติดกันเกินที่ตั้ง (บัญชีที่ยังอ่อน): เลิกลง Raid ออกจากห้อง กลับไปเล่นปกติ (Story / Infinite)
            -- ไก่ตัน: แพ้ครบที่ตั้งตอนเลือกตามพลัง -> ลดไประดับต่ำสุดวนบอส (hook คืน true = จัดการแล้ว ไม่ต้องเลิก)
            if cfg.raidLoop and cfg.raidLoseLimit > 0 and stat.raidLoseStreak >= cfg.raidLoseLimit
                and stat.raidLoseHook and stat.raidLoseHook() then
                stat.raidLoseStreak = 0
            elseif cfg.raidLoop and cfg.raidLoseLimit > 0 and stat.raidLoseStreak >= cfg.raidLoseLimit then
                cfg.raidLoop = false
                pcall(function() env.APLFluent.Options.APLRaidLoop:SetValue(false) end)
                stat.raid = ("แพ้ติดกัน %d รอบ -> เลิกลง Raid กลับไปเล่นปกติ"):format(stat.raidLoseStreak)
                stat.raidGaveUpAt = os.clock()
                log(stat.raid)
                stat.raidLoseStreak = 0
                task.delay(5, function() invoke("Raid", "leave") end)
            end
            lock("Raid", wasLoop and 0.1 or cfg.raidGap)
        elseif kind == "rushend" or kind == "erushend" then
            log(kind == "rushend" and "Boss Rush จบ" or "Elem Rush จบ")
            lock("พัก", cfg.elemGap)
            -- Boss Rush แพ้ (ไม่ได้ clear) = เกมไม่ติดคูลดาวน์ -> ลูปจะลงซ้ำแพ้วนไม่จบ
            --   แพ้ครั้งเดียว: ออกทันที (Rush "leave" = ปุ่มกากบาท) แล้วไม่ลงอีก 1 ชม.
            if kind == "rushend" and type(p) == "table" then
                if p.result ~= "clear" then
                    stat.rushLostAt = os.clock()
                    stat.rush = ("แพ้ Boss Rush (ผ่าน %s บอส) -> ออก ไม่ลงอีก 60 นาที"):format(tostring(p.reached or "?"))
                else
                    stat.rush = "Boss Rush ผ่านครบ -> ออกทันที (คูลดาวน์ 1 ชม.)"
                end
                log(stat.rush)
                lock("พัก", 1)
                -- ชนะหรือแพ้ ออกทันที ไม่ต้องรอหน้าผลนับถอยหลัง -> ไปโหมดอื่นต่อเลย
                task.delay(0.5, function()
                    invoke("Rush", "leave")
                    pcall(function()
                        local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
                        for _, o in ipairs(pg and pg:GetDescendants() or {}) do
                            if o.Name == "RushResult" and o:IsA("GuiObject") then o.Visible = false end
                        end
                    end)
                end)
            end
        elseif kind:lower():find("end") and lockName == "World Boss" then
            lock("พัก", 3)
        end
    end)
end)

---------------------------------------------------------------- ตัวจัดคิว (ทีละโหมด เมื่อว่าง)
-- จับปุ่ม BACK หน้าสรุป Raid: เด้งขึ้นเมื่อไหร่กดทันที (ไม่ต้องรอสัญญาณจบจากเซิร์ฟที่มาช้ากว่า)
local raidBackBtn = nil
pcall(function()
    LocalPlayer:WaitForChild("PlayerGui", 30).DescendantAdded:Connect(function(x)
        if x.Name == "RaidBack" then raidBackBtn = x end
    end)
end)
stat.raidEndAt = -1e9
task.spawn(function()
    local lastPress = 0
    while alive() do
        if cfg.raidLoop then
            local btn = raidBackBtn
            -- กดเฉพาะหน้าสรุปหลังบอสตาย (ปุ่ม BACK) ภายใน 30 วิหลังจบรอบ • กดซ้ำได้ทุก 0.3 วิถ้ายังค้าง
            if btn and btn.Parent and btn:IsA("GuiButton") and os.clock() - lastPress > 0.3 and shownOnScreen(btn)
                and not SRES.isLeave(btn) and os.clock() - stat.raidEndAt < 30 and (stat.raidCreateAt or -1e9) < stat.raidEndAt then
                lastPress = os.clock()
                pressRaidBack(true)
                lockUntil = math.min(lockUntil, os.clock() + 0.1)
            end
            task.wait(0.05)
        else
            task.wait(0.5)
        end
    end
end)

-- ลำดับ: World Boss > Boss Rush > Elem Rush > Raid > Story
local tryEvery
do
local lastTry = {}
function tryEvery(k, secs)
    if os.clock() - (lastTry[k] or 0) < secs then return false end
    lastTry[k] = os.clock()
    return true
end
end
task.spawn(function()
    while alive() do
        pcall(function()
            if busyWhere() then return end
            if cfg.wbLoop and os.clock() - lastWb >= cfg.wbEvery then fightWB() return end
            if cfg.rushLoop and os.clock() - (stat.rushLostAt or -1e9) > 3600 then
                local left = rushLeft()
                if left and left <= 0 then
                    if tryEvery("rush", 15) then startRush() return end
                elseif left then
                    stat.rush = ("คูลดาวน์อีก %d:%02d"):format(left // 60, math.floor(left % 60))
                end
            end
            if cfg.elemLoop and tryEvery("elem", 20) then if startElem() then return end end
            if cfg.raidLoop and not raidResting() and tryEvery("raid", 0.3) then if startRaid() then return end end
            if cfg.storyLoop and tryEvery("story", math.max(1, cfg.storyGap)) then startStory() end
        end)
        task.wait(0.1)
    end
end)

---------------------------------------------------------------- รางวัล / Tavern
local function claimNow()
    local got, list = 0, {}
    for _, k in ipairs({ "daily", "bonus", "offline", "all", "group" }) do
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
-- ส่งภารกิจ Tavern (ดั้ม 14/12): Func("Tavern"):InvokeServer("send", ภารกิจที่, {ตัวละคร...})
--   กระดาน = Tavern.Board(UserId, วัน, ครั้งที่สุ่มกระดาน)  ส่งแล้ว = Tavern.Today(data)[3][tostring(ที่)]
--   ต้องครบ mission.size และผ่าน Tavern.Met(data, mission, ทีม).all   ห้ามใช้ตัวในทีม / ตัวที่ออกภารกิจอยู่
stat.tavernSend = "-"
local function tavernPick(d, mission, pool)
    local chosen, used = {}, {}
    for _, req in ipairs(mission.reqs or {}) do
        local have = 0
        for _, k in ipairs(chosen) do if Tavern.Fits(req, k) then have += 1 end end
        for _, k in ipairs(pool) do
            if have >= (req.n or 1) then break end
            if not used[k] and #chosen < mission.size and Tavern.Fits(req, k) then
                table.insert(chosen, k); used[k] = true; have += 1
            end
        end
    end
    for _, k in ipairs(pool) do
        if #chosen >= mission.size then break end
        if not used[k] then table.insert(chosen, k); used[k] = true end
    end
    local ok, met = pcall(Tavern.Met, d, mission, chosen)
    if ok and type(met) == "table" and met.full and met.all then return chosen end
    return nil
end
local function tavernSend()
    local d = data()
    if not (d and Tavern and Tavern.Board and Tavern.Met) then stat.tavernSend = "ยังไม่ได้ข้อมูลผู้เล่น"; return end
    local now = Tavern.Now()
    local day, re, took = Tavern.Today(d, now)
    local busy = 0
    for _, r in ipairs(Tavern.Runs(d, now)) do
        if r.i <= Tavern.SlotCount(d) then busy += 1 end
    end
    local free = Tavern.SlotCount(d) - busy
    if free <= 0 then stat.tavernSend = "ช่องส่งเต็ม (เก็บภารกิจที่ครบก่อน)"; return end
    local board = Tavern.Board(LocalPlayer.UserId, day, re)
    local inTeam = {}
    for _, k in ipairs(d.team or {}) do inTeam[k] = true end
    local sent, skipped = 0, 0
    for idx = 1, Tavern.Count(d) do
        if free <= 0 then break end
        local mission = board[idx]
        if mission and not took[tostring(idx)] then
            -- ตัวที่ว่าง: มีแล้ว ไม่อยู่ในทีม ไม่ได้ออกภารกิจ  เรียงเกรดสูงก่อน (เพิ่มรางวัล)
            local pool = {}
            for k, v in pairs(d.owned or {}) do
                if v and not inTeam[k] and not Tavern.IsAway(d, k, now) then table.insert(pool, k) end
            end
            table.sort(pool, function(a, b) return (tonumber(d.owned[a]) or 0) > (tonumber(d.owned[b]) or 0) end)
            local party = tavernPick(d, mission, pool)
            if party then
                local r, err = invoke("Tavern", "send", idx, party)
                if okOf(r) then
                    sent += 1; free -= 1
                    log(("ส่งภารกิจ Tavern %s (%d ชม.)"):format(tostring(mission.name), tonumber(mission.hours) or 0))
                    d = data() or d
                    task.wait(0.8)
                else
                    skipped += 1
                    stat.tavernSend = "ส่งไม่ได้: " .. msgOf(r, err)
                end
            else
                skipped += 1
            end
        end
    end
    stat.tavernSend = ("%s ส่ง %d ภารกิจ%s"):format(os.date("%H:%M"), sent,
        skipped > 0 and (" • ตัวละครว่างไม่พอ %d ภารกิจ"):format(skipped) or "")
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
        if (cfg.tavernLoop or cfg.tavernSend) and os.clock() >= nextTav then
            nextTav = os.clock() + 60
            if cfg.tavernLoop then pcall(tavernNow) end
            if cfg.tavernSend then
                local ok, e = pcall(tavernSend)
                if not ok then stat.tavernSend = "พัง: " .. tostring(e) end
            end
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
-- สุ่มเบื้องหลัง (ดั้ม 14/12): UI.DoRoll ของเกม = Func("Roll"):InvokeServer(จำนวน, ตู้, nil, ตัวเด่นตู้ปกติ, tier) แล้วเปิดหน้าโชว์ผล
-- เรียกคำสั่งเดียวกันตรงๆ = ไม่เปิดหน้าโชว์ผล / ไม่ล็อก "กำลังสุ่ม" ของเกม (เกมไม่มี event สุ่มส่งกลับมาเปิดจอ)
-- เซิร์ฟเวอร์บังคับเว้น Defs.SummonGap (1 วิ, ครั้งละ 50 = 2 วิ) ถ้าเร็วไป = ตอบ "too fast" แล้วรอบหน้าค่อยสุ่มใหม่
local BannerUI = req(Client, "BannerUI")
local function SUMBG(n, banner, gems, cost)
    local feat, tier = nil, "normal"
    if banner == nil and BannerUI then pcall(function() feat = (BannerUI.FeaturedNow()) end) end
    if BannerUI then pcall(function() tier = BannerUI.TierId() or "normal" end) end
    local r, err = invoke("Roll", n, banner, nil, feat, tier)
    if okOf(r) then
        stat.rolls += n
        stat.summon = ("สุ่มเบื้องหลังแล้ว %d ครั้ง • เพชรเหลือ ~%d"):format(stat.rolls, gems - cost)
        if UI and UI.RebuildCards then task.delay(1, function() pcall(UI.RebuildCards) end) end
        return true
    end
    stat.summon = "สุ่มไม่ได้: " .. tostring(type(r) == "table" and (r.msg or r.reason) or err or "?")
    return false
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
    if cfg.sumBg then return SUMBG(cfg.sumCount, cfg.sumBanner, gems, cost) end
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

-- สุ่มตัวเป้าหมาย (ดั้ม 14/12): Defs.Banners[i] = {id, name, featured = {ตัว...}}  เปิดอยู่ = Defs.BannerLive(ตู้, เวลา)
--   ตัวที่ไม่อยู่หน้าตู้พิเศษตัวไหนเลย = มาจากตู้ปกติ (sumBanner = nil)   ครบ = ดาว (+ตัวซ้ำที่ยังไม่ได้กด) >= Defs.MaxStars
local SUMT = {}
function SUMT.done(d, key)
    local have = (tonumber(d.owned and d.owned[key]) or 0) + (tonumber(d.dupes and d.dupes[key]) or 0)
    return have >= ((Defs and Defs.MaxStars) or 5)
end
-- สแกนตู้จากเกมเอง (ไม่ต้องใส่ชื่อตู้ใหม่ทีละอัน): ตู้ไหนเปิดอยู่ ตัวเด่นของตู้นั้น = ตัวเป้าหมายอัตโนมัติ
-- ดาวของตัวละคร = ระดับ + 2 (Legendary 3 = 5★ • Mythic 4 = 6★ • Secret 5 = 7★ ...)
function SUMT.stars(k)
    local c = Defs and Defs.Chars and Defs.Chars[k]
    return (tonumber(c and c.rarity) or 0) + 2
end
function SUMT.liveFeatured()
    local set, now = {}, serverNow()
    for _, b in ipairs(Defs and Defs.Banners or {}) do
        local live = false
        pcall(function() live = Defs.BannerLive(b, now) == true end)
        if live then
            for _, k in ipairs(b.featured or {}) do
                if SUMT.stars(k) >= (cfg.sumMinStars or 7) then set[k] = true end
            end
        end
    end
    return set
end
-- ตู้ที่มีตัวเด่น 2 ตัว = คู่ Team-Up (เช่น Masked Flame + Tempest, Sawtooth + Crimson, Asta + Yuno) สแกนจากทุกตู้ในเกม
function SUMT.bannerPairs()
    local out, seen = {}, {}
    for _, b in ipairs(Defs and Defs.Banners or {}) do
        local f = b.featured or {}
        if #f == 2 then
            local id = f[1] < f[2] and (f[1] .. "|" .. f[2]) or (f[2] .. "|" .. f[1])
            if not seen[id] then seen[id] = true; table.insert(out, { f[1], f[2] }) end
        end
    end
    return out
end
function SUMT.targets()
    local t = {}
    for k, on in pairs(cfg.sumTargets) do if on then t[k] = true end end
    if cfg.sumAuto then for k in pairs(SUMT.liveFeatured()) do t[k] = true end end
    return t
end
-- คืนค่า: ตู้ที่ควรสุ่ม (id / false = ตู้ปกติ) หรือ nil ถ้าไม่มีอะไรให้สุ่ม, ข้อความสถานะ
function SUMT.pick(d)
    local now = serverNow()
    local liveFor, onlyBanner = {}, {}
    for _, b in ipairs(Defs and Defs.Banners or {}) do
        local live = false
        pcall(function() live = Defs.BannerLive(b, now) == true end)
        for _, k in ipairs(b.featured or {}) do
            onlyBanner[k] = true
            if live and b.id then liveFor[k] = liveFor[k] or b end
        end
    end
    -- ตัว Mythic เด่นของตู้ปกติ (Defs.FeaturedPool) เปลี่ยนทุก 20 นาที: สุ่มตู้ปกติเฉพาะตอนตัวเป้าหมายเป็นตัวเด่นอยู่
    local pool, featNow = {}, nil
    for _, k in ipairs(Defs and Defs.FeaturedPool and Defs.FeaturedPool.keys or {}) do pool[k] = true end
    pcall(function() featNow = (BannerUI.FeaturedNow()) end)
    local left, wait, std = {}, {}, false
    for key, on in pairs(SUMT.targets()) do
        if on and Defs.Chars and Defs.Chars[key] and not SUMT.done(d, key) then
            local nm = tostring(Defs.Chars[key].name or key)
            if liveFor[key] then
                return liveFor[key].id, ("สุ่มตู้ %s เพื่อ %s"):format(tostring(liveFor[key].name or liveFor[key].id), nm)
            elseif pool[key] and featNow == key then
                return false, ("%s เป็นตัวเด่นตู้ปกติตอนนี้ -> สุ่มตู้ปกติ"):format(nm)
            elseif pool[key] then
                local cur = featNow and Defs.Chars[featNow] and Defs.Chars[featNow].name or tostring(featNow)
                table.insert(wait, ("%s (ตัวเด่นตอนนี้: %s)"):format(nm, tostring(cur)))
            elseif onlyBanner[key] then
                table.insert(wait, nm)
            else
                std = true; table.insert(left, nm)
            end
        end
    end
    if std then return false, "สุ่มตู้ปกติเพื่อ " .. table.concat(left, ", ") end
    if #wait > 0 then return nil, "รอตู้ / รอขึ้นตัวเด่นของ " .. table.concat(wait, ", ") end
    return nil, "ได้ตัวเป้าหมายครบ 5 ดาวแล้ว"
end

task.spawn(function()
    while alive() do
        if cfg.sumLoop then
            pcall(function()
                local d = data()
                -- ล็อกตู้: สุ่มเฉพาะตู้ที่เลือกในช่อง "แบนเนอร์ (ตู้)" ไม่ให้ระบบตัวเป้าหมาย / ไก่ตันเปลี่ยนตู้
                if cfg.sumLock and d then
                    local pick = cfg.sumPick or nil
                    if pick then
                        local live = false
                        pcall(function()
                            for _, b in ipairs(Defs.Banners or {}) do
                                if b.id == pick then live = Defs.BannerLive(b, serverNow()) == true end
                            end
                        end)
                        if not live then stat.summon = "ตู้ที่เลือกปิดอยู่ -> รอ (เปลี่ยนตู้ หรือปิด ล็อกตู้)"; stopGameAuto("ตู้ปิด"); return end
                    end
                    if (cfg.sumBanner or false) ~= (pick or false) then cfg.sumBanner = pick; stopGameAuto("เปลี่ยนตู้") end
                elseif cfg.sumTarget and d then
                    -- สุ่มตัวเป้าหมาย = ครั้งละ 50 เสมอ
                    if cfg.sumCount ~= 50 then cfg.sumCount = 50; setToggle("APLSumCount", "50") end
                    local want, why = SUMT.pick(d)
                    if want == nil then
                        stat.summon = why
                        stopGameAuto(why)
                        return
                    end
                    if (cfg.sumBanner or false) ~= want then
                        cfg.sumBanner = want or nil
                        stopGameAuto("เปลี่ยนตู้")
                        log(why)
                        return
                    end
                end
                local st = gameAuto()
                local gems = d and tonumber(d.gems) or 0
                local cost = d and costOf(d, cfg.sumCount) or 0
                if cfg.sumBg then
                    if st and (st.on or st.armed) then stopGameAuto("สุ่มเบื้องหลัง") end
                    if cfg.sumMax > 0 and stat.rolls >= cfg.sumMax then
                        sumOff(("ครบ %d ครั้ง -> หยุด"):format(cfg.sumMax))
                    elseif gems - cost < cfg.sumKeep then
                        sumOff(("เพชรไม่พอ: มี %d ใช้ %d เก็บไว้ %d -> หยุด"):format(gems, cost, cfg.sumKeep))
                    else
                        rollOnce()
                    end
                elseif st and st.on then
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
        task.wait(math.max(cfg.sumBg and (cfg.sumCount == 50 and 2.2 or 1.2) or 1, cfg.sumGap))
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
-- หน้าโชว์ผลของเกมไม่ได้กัน error: การ์ดบางตัวพังกลางทาง -> หน้าค้างถาวร + เกมล็อก "กำลังสุ่ม" (ตัวแปรแรกของ UI.DoRoll)
-- หน้าไม่ขยับเกิน 12 วิ = พังแล้ว: ลบหน้าทิ้ง ปลดล็อก รีเซ็ตออโต้สุ่มของเกมให้ลูปเริ่มใหม่
local function revealSig(b)
    local n, len = 0, 0
    for _, o in ipairs(b:GetDescendants()) do
        n += 1
        if o:IsA("TextLabel") then len += #o.Text end
    end
    return n .. ":" .. len
end
local function unstickReveal(b)
    pcall(function() b:Destroy() end)
    local freed = false
    pcall(function()
        local getu = debug.getupvalue or getupvalue
        local setu = debug.setupvalue or setupvalue
        if getu and setu and getu(UI.DoRoll, 1) == true then
            setu(UI.DoRoll, 1, false)
            freed = true
        end
    end)
    pcall(function() UI.RebuildCards() end)
    stopGameAuto("หน้าผลสุ่มค้าง")
    log("หน้าผลสุ่มค้าง (เกม error) -> ปิดหน้าให้แล้ว" .. (freed and " + ปลดล็อกการสุ่ม" or " (ปลดล็อกการสุ่มไม่ได้ อาจต้อง Rejoin)"))
end
task.spawn(function()
    local lastB, lastSig, since = nil, nil, 0
    while alive() do
        if cfg.tapReveal or cfg.sumLoop then
            pcall(function()
                local b = findReveal()
                if not b then lastB = nil; return end
                local sig = revealSig(b)
                if b ~= lastB or sig ~= lastSig then
                    lastB, lastSig, since = b, sig, os.clock()
                elseif os.clock() - since > 12 then
                    lastB = nil
                    unstickReveal(b)
                    return
                end
                if cfg.tapReveal then tap(b) end
            end)
        end
        task.wait(cfg.tapGap or 0.3)
    end
end)

---------------------------------------------------------------- ตัวละคร / เกียร์ (อ่านจากดั้ม)
--   ทีม      : Event("SetTeam"):FireServer({key1..key4})    data.team / data.owned[key] = เกรด
--   พลังตัว   : Meta.Power(Meta.FighterStats(data, key))     (สูตรเดียวกับเลขพลังในเกม)
--   เกียร์    : Func("Gear"):InvokeServer("equip", key, ช่อง, gearId) / ("upgrade", gearId)
--               data.gear[id] = {t, r, l, s}  data.equip[key] = {id ช่อง1, id ช่อง2}  ใส่ชื่อซ้ำในตัวเดียวไม่ได้
--   อัปเลเวล  : Func("Level"):InvokeServer("scroll", key, "s"|"m"|"l", จำนวน)   data.scrolls
--   เกรด      : Func("Level"):InvokeServer("dupe", key)  เมื่อ data.dupes[key] > 0 (ใช้ตัวซ้ำที่สุ่มได้)
--   ปลุกพลัง  : Func("Evolve"):InvokeServer(key)  เช็คก่อนด้วย Defs.CanAwaken(data, key)
--   บอสลับ    : Remotes.Battle -> ("secret", {op = "offer"}) แล้ว Func("Secret"):InvokeServer("fight")
local Meta = req(Shared, "Meta")
local Balance = req(Shared, "Balance")

local function powerOf(d, key)
    if not (Meta and Meta.Power and Meta.FighterStats) then return 0 end
    local ok, p = pcall(function() return Meta.Power(Meta.FighterStats(d, key)) end)
    return ok and tonumber(p) or 0
end
local function gearSlots() return (Meta and Meta.GearSlots) or 2 end
local function nameOf(key)
    local ok, n = pcall(function() return Defs.Form(key, false).name end)
    return ok and n or tostring(key)
end

-- 1) ทีมที่แรงที่สุด
local function bestTeam(d)
    -- วัดพลังแบบ "ไม่ใส่เกียร์" ทุกตัว: ไม่งั้นตัวที่ใส่เกียร์อยู่ชนะตลอด (เกียร์ถูกย้ายไปตัวอื่น -> ตัวเก่งจริงพลังตก -> ไม่ได้กลับเข้าทีม)
    --   เลือกทีมจากพลังตัวเปล่า แล้วค่อยให้ระบบใส่เกียร์ย้ายเกียร์ดีสุดไปให้ทีมใหม่
    local d = table.clone(d)
    d.equip = {}
    -- ดาว (ระดับ + 2) มาก่อน: ตัวดาวเยอะ = โหดกว่า • ดาวเท่ากันค่อยดูพลังตัวเปล่า
    local function starsOfKey(k) local c = Defs and Defs.Chars and Defs.Chars[k]; return (tonumber(c and c.rarity) or 0) + 2 end
    local list = {}
    for key in pairs(d.owned or {}) do
        list[#list + 1] = { key = key, p = powerOf(d, key), st = starsOfKey(key) }
    end
    table.sort(list, function(a, b) if a.st ~= b.st then return a.st > b.st end return a.p > b.p end)
    local size = (Defs and Defs.TeamSize) or 4
    local team, inT = {}, {}
    -- ตัวเป้าหมาย (ที่ติ๊กไว้ในแท็บสุ่ม) ที่มีแล้ว ใส่ทีมก่อนเสมอ แทนตัวที่อ่อนสุด
    if cfg.teamTargets then
        -- ตัวเป้าหมายที่ต้องมาเป็นคู่ (Masked Flame + Tempest): ใส่เฉพาะตอนมีครบทั้งคู่ ไม่งั้นใช้ Asta/Yuno ไปก่อน
        local inPair = {}
        for _, pr in ipairs(cfg.targetPairs or {}) do for _, k in ipairs(pr) do inPair[k] = pr end end
        for _, it in ipairs(list) do
            if #team < size and cfg.sumTargets[it.key] and not inPair[it.key] then table.insert(team, it.key); inT[it.key] = true end
        end
        for _, pr in ipairs(cfg.targetPairs or {}) do
            local a, b = pr[1], pr[2]
            if #team + 2 <= size and cfg.sumTargets[a] and cfg.sumTargets[b] and d.owned and d.owned[a] ~= nil and d.owned[b] ~= nil
                and not inT[a] and not inT[b] then
                table.insert(team, a); table.insert(team, b); inT[a] = true; inT[b] = true
            end
        end
        -- คู่จากตู้ที่สแกนเจอ (ตู้ใหม่ในอนาคตด้วย): มีครบคู่ก็ใส่ต่อ
        if cfg.sumAuto then
            for _, pr in ipairs(SUMT.bannerPairs()) do
                local a, b = pr[1], pr[2]
                if #team + 2 <= size and d.owned and d.owned[a] ~= nil and d.owned[b] ~= nil and not inT[a] and not inT[b] then
                    table.insert(team, a); table.insert(team, b); inT[a] = true; inT[b] = true
                end
            end
        end
    end
    -- คู่ Team-Up ที่สั่งไว้ (Asta = antimagic / Devil Union + Yuno = windspirit / Spirit Saint): มีครบคู่ ใส่ต่อจากตัวเป้าหมายก่อน
    if cfg.teamTargets then
        for _, pair in ipairs(cfg.teamPairs or {}) do
            local a, b = pair[1], pair[2]
            if #team + 2 <= size and d.owned and d.owned[a] ~= nil and d.owned[b] ~= nil and not inT[a] and not inT[b] then
                table.insert(team, a); table.insert(team, b); inT[a] = true; inT[b] = true
            end
        end
    end
    -- ช่องที่เหลือ: ลองทุกชุดจากตัวที่แรงสุด 12 ตัว แล้ววัดด้วย Meta.TeamPower ของเกม
    --   (นับโบนัส Team-Up ด้วย เช่น Devil Union + Spirit Saint = Promise of the Wizard King จะได้อยู่คู่กัน)
    local need = size - #team
    local cands = {}
    for _, it in ipairs(list) do
        if #cands >= 12 then break end
        if not inT[it.key] then table.insert(cands, it.key) end
    end
    if need > 0 and Meta and Meta.TeamPower and #cands > need then
        local clone = table.clone(d)
        local best, bestS, bestR, bestP, cur, evals = nil, -1, -1, -math.huge, {}, 0
        local function cls(k) local c = Defs and Defs.Chars and Defs.Chars[k]; return c and c.class end
        local function rec(start)
            if #cur == need then
                local t = table.clone(team)
                for _, k in ipairs(cur) do table.insert(t, k) end
                clone.team = t
                local ok, p = pcall(Meta.TeamPower, clone)
                p = ok and tonumber(p) or -1
                -- เทียบ 1) ดาวรวม 2) ครบบทบาท (มีแทงค์ / มีฮีลหรือซัพพอร์ต) 3) พลังทีมตามสูตรเกม
                local st, hasTank, hasHeal = 0, false, false
                for _, k in ipairs(t) do
                    st += starsOfKey(k)
                    local c = cls(k)
                    if c == "tank" then hasTank = true end
                    if c == "healer" or c == "support" then hasHeal = true end
                end
                local role = (hasTank and 1 or 0) + (hasHeal and 1 or 0)
                if st > bestS or (st == bestS and (role > bestR or (role == bestR and p > bestP))) then
                    best, bestS, bestR, bestP = t, st, role, p
                end
                evals += 1
                if evals % 40 == 0 then task.wait() end
                return
            end
            for i = start, #cands - (need - #cur) + 1 do
                table.insert(cur, cands[i]); rec(i + 1); table.remove(cur)
            end
        end
        rec(1)
        if best then return best end
    end
    for _, k in ipairs(cands) do
        if #team >= size then break end
        table.insert(team, k)
    end
    return team
end
local function doBestTeam(force)
    -- ตัวหลัก: ไม่เปลี่ยนตัวในทีมเลย (ใช้ทีมที่ผู้เล่นจัดไว้) เอาไว้ลง Raid อย่างเดียว
    if cfg.mainNames[LocalPlayer.Name:lower()] then stat.hero = "ตัวหลัก: ไม่เปลี่ยนทีม (ใช้ทีมเดิม)"; return false end
    local function sameSet(a, b)
        if #a ~= #b then return false end
        local s = {}
        for _, k in ipairs(a) do s[k] = true end
        for _, k in ipairs(b) do if not s[k] then return false end end
        return true
    end
    local d = data()
    if not d then stat.hero = "ยังไม่ได้ข้อมูลผู้เล่น"; return false end
    -- กำลังตี Raid / Boss Rush / Elem: เปลี่ยนทีมกลางทาง = เกมเริ่ม wave ใหม่ เสียรอบ -> รอจบก่อนค่อยจัด
    local bz = busyWhere()
    if not force and (bz == "Raid" or bz == "Boss Rush" or bz == "Elem Rush") then stat.hero = "กำลังตี " .. bz .. " -> จบแล้วค่อยจัดทีม"; return false end
    local team = bestTeam(d)
    if #team == 0 then return false end
    -- จัดตำแหน่ง: ช่อง 1-2 = แถวหลัง (ยิงไกล / ฮีล / ซัพพอร์ต) • ช่อง 3-4 = แถวหน้า (แทงค์ / ตัวตี)
    do
        local function cls(k) local c = Defs and Defs.Chars and Defs.Chars[k]; return c and c.class end
        local back, front = {}, {}
        for _, k in ipairs(team) do
            local c = cls(k)
            if c == "tank" or c == "fighter" then table.insert(front, k) else table.insert(back, k) end
        end
        while #back > 2 do table.insert(front, table.remove(back)) end
        while #front > 2 and #back < 2 do table.insert(back, table.remove(front)) end
        local ordered = {}
        for _, k in ipairs(back) do table.insert(ordered, k) end
        for _, k in ipairs(front) do table.insert(ordered, k) end
        if #ordered == #team then team = ordered end
    end
    local tg = {}
    for k in pairs(cfg.sumTargets) do if d.owned and d.owned[k] ~= nil then table.insert(tg, nameOf(k)) end end
    local tinfo = cfg.teamTargets and (" • ตัวเป้าหมายที่มี: " .. (#tg > 0 and table.concat(tg, ", ") or "ยังไม่มี")) or " • (ไม่ได้เปิด ใส่ตัวเป้าหมายในทีมก่อน)"
    -- สลับตำแหน่งให้แค่ครั้งเดียวต่อชุดทีม (ถ้าเกมไม่เรียงตามที่ส่ง จะไม่ส่งซ้ำให้ wave เริ่มใหม่ทุกรอบ)
    local setKey
    do local t = table.clone(team); table.sort(t); setKey = table.concat(t, ",") end
    if sameSet(team, d.team or {}) and (table.concat(team, ",") == table.concat(d.team or {}, ",") or stat.teamOrderTried == setKey) then
        stat.hero = "ทีมตรงแล้ว (พลังทีม " .. tostring(Meta and Meta.TeamPower and math.floor(Meta.TeamPower(d)) or "?") .. ")" .. tinfo
        return false
    end
    -- เปลี่ยนตอนสู้ได้ (เกมจะเริ่ม wave นั้นใหม่) • ทีมเดิมไม่ส่งซ้ำภายใน 2 นาที กัน wave เริ่มใหม่รัวๆ
    local sig = table.concat(team, ",")
    if not force and stat.teamSig == sig and os.clock() - (stat.teamAt or 0) < 120 then return false end
    stat.teamSig, stat.teamAt = sig, os.clock()
    if sameSet(team, d.team or {}) then stat.teamOrderTried = setKey end
    fire("SetTeam", team)
    local names = {}
    for i, k in ipairs(team) do names[i] = nameOf(k) end
    stat.hero = "จัดทีมใหม่: " .. table.concat(names, ", ") .. tinfo
    log(stat.hero)
    return true
end

-- 2) เกียร์ที่ดีที่สุดให้ทีม
-- คะแนนเกียร์ (ตามที่ผู้เล่นดูในเกม): ความหายาก (สีกรอบ, gear.r) ก่อน -> % คุณภาพ (Equip.Quality = เกรด S/A/B/C/D) -> เลเวลอัปเกรด (gear.l)
local function gearScore(g)
    if type(g) ~= "table" then return -1 end
    local q = 0
    if Equip and Equip.Quality then
        local ok, v = pcall(Equip.Quality, g)
        q = ok and tonumber(v) or 0
    end
    return (tonumber(g.r) or 0) * 100000 + math.floor(q * 1000) * 10 + math.min(tonumber(g.l) or 0, 9)
end
local function gearName(d, gid)
    local g = d.gear and d.gear[gid]
    if not g then return gid end
    local ok, n = pcall(Meta.GearName, g)
    return ok and n or tostring(g.t)
end
local function doBestGear()
    if cfg.mainNames[LocalPlayer.Name:lower()] then stat.gear = "ตัวหลัก: ไม่สลับเกียร์"; return 0 end
    local d = data()
    if not (d and type(d.gear) == "table") then stat.gear = "ยังไม่ได้ข้อมูลเกียร์"; return 0 end
    local team = table.clone(d.team or {})
    if #team == 0 then return 0 end
    -- ตัวที่แรงสุดในทีมได้ของดีสุดก่อน
    -- ตัวเป้าหมายได้เลือกเกียร์ก่อน (ทองที่ตีบวกแล้ว) แล้วค่อยตัวที่แรงสุด
    -- เรียงด้วยพลัง "ตัวเปล่า" (ไม่นับเกียร์): ถ้านับเกียร์ ตัวที่เพิ่งได้เกียร์จะกลายเป็นตัวแรงสุด -> รอบหน้าแย่งเกียร์กลับ = สลับไปมาไม่จบ
    local bare = table.clone(d); bare.equip = {}
    local bp = {}
    for _, k in ipairs(team) do bp[k] = powerOf(bare, k) end
    table.sort(team, function(a, b)
        local ta, tb = cfg.teamTargets and cfg.sumTargets[a] and 1 or 0, cfg.teamTargets and cfg.sumTargets[b] and 1 or 0
        if ta ~= tb then return ta > tb end
        if bp[a] ~= bp[b] then return bp[a] > bp[b] end
        return tostring(a) < tostring(b)
    end)
    -- ของทั้งหมดที่ใช้ได้ เรียงดีสุดก่อน
    local pool = {}
    for gid, g in pairs(d.gear) do
        if not (d.smithPending and d.smithPending.id == gid) then
            -- gold = เกียร์ทอง (Legendary ขึ้นไป) ที่ตีบวกถึง +5 แล้ว -> ถ้าเปิด "ทองมาก่อน" จะใส่แทนสีม่วงเสมอ
            local gold = (tonumber(g.r) or 0) >= 4 and (tonumber(g.l) or 0) >= ((Meta and Meta.GearMaxLevel) or 5)
            table.insert(pool, { id = gid, score = gearScore(g), name = gearName(d, gid), gold = gold, top = (tonumber(g.r) or 0) >= 5 })
        end
    end
    table.sort(pool, function(a, b) return a.score > b.score end)
    local want, used = {}, {}
    local byGame = cfg.gearMode ~= "เกรดและ %"
    -- จำลองใส่ทั้งชุดให้ตัวนี้ (ถอดชิ้นพวกนี้ออกจากตัวอื่นด้วย เหมือนที่เกมย้ายของจริง) แล้วอ่านพลังด้วยสูตรของเกม
    local function simPower(key, list)
        local eq, take = {}, {}
        for _, g in ipairs(list) do if g ~= "" then take[g] = true end end
        for k, v in pairs(d.equip or {}) do
            local row = {}
            for i = 1, gearSlots() do
                local g = v[i] or ""
                row[i] = take[g] and "" or g
            end
            eq[k] = row
        end
        local mine = {}
        for i = 1, gearSlots() do mine[i] = list[i] or "" end
        eq[key] = mine
        local clone = table.clone(d)
        clone.equip = eq
        return powerOf(clone, key)
    end
    local n = 0
    for _, key in ipairs(team) do
        want[key] = {}
        local names = {}
        for slot = 1, gearSlots() do
            local best, bestP = nil, -math.huge
            for _, it in ipairs(pool) do
                if not used[it.id] and not names[it.name] then
                    if not byGame then best = it; break end
                    local list = table.clone(want[key])
                    list[slot] = it.id
                    local p = simPower(key, list)
                    -- ทองที่ตีบวกแล้ว / Mythic ขึ้นไป ชนะสีม่วงเสมอ (ระหว่างกันเองวัดด้วยพลังจริง)
                    if cfg.gearGoldFirst and (it.gold or it.top) then p += 1e12 end
                    -- ชิ้นที่ใส่อยู่แล้วได้แต้มต่อ 3%: เปลี่ยนเฉพาะตอนชิ้นใหม่ดีกว่าชัดเจน (กันสลับไปมาเพราะต่างกันนิดเดียว)
                    local cur = d.equip and d.equip[key] and d.equip[key][slot]
                    if cur == it.id then p += math.abs(p) * 0.03 end
                    if p > bestP then best, bestP = it, p end
                    n += 1
                    if n % 30 == 0 then task.wait() end
                end
            end
            if best then want[key][slot] = best.id; used[best.id] = true; names[best.name] = true end
        end
    end
    local changed = 0
    for pass = 1, 2 do -- ใส่ซ้ำอีกรอบ เผื่อรอบแรกเกมย้ายของจากตัวอื่นในทีม
        for _, key in ipairs(team) do
            for slot = 1, gearSlots() do
                if not alive() or not cfg.gearAuto and not cfg.gearOnce then return changed end
                local gid = want[key][slot]
                d = data()
                local cur = d.equip and d.equip[key] and d.equip[key][slot] or ""
                if gid and cur ~= gid then
                    local r, err = invoke("Gear", "equip", key, slot, gid)
                    if okOf(r) then
                        changed += 1
                        log(("ใส่ %s ให้ %s ช่อง %d"):format(gearName(d, gid), nameOf(key), slot))
                        local t = os.clock() + 3
                        repeat
                            task.wait(0.2)
                            local nd = data()
                            local now = nd and nd.equip and nd.equip[key] and nd.equip[key][slot]
                        until now == gid or os.clock() > t
                    else
                        stat.gear = "ใส่เกียร์ไม่ได้: " .. msgOf(r, err)
                    end
                end
            end
        end
    end
    stat.gear = changed > 0 and ("ใส่เกียร์ใหม่ %d ชิ้น %s"):format(changed, os.date("%H:%M")) or ("เกียร์ดีสุดแล้ว " .. os.date("%H:%M"))
    return changed
end

-- 3) อัปเกรดเกียร์ที่ทีมใส่อยู่
local function doGearUpgrade()
    local d = data()
    if not (d and d.equip) then return 0 end
    local ups = 0
    for _, key in ipairs(d.team or {}) do
        for _, gid in ipairs(d.equip[key] or {}) do
            if gid ~= "" and d.gear and d.gear[gid] and (tonumber(d.gear[gid].r) or 0) >= cfg.gearMinRarity then
                for _ = 1, 30 do
                    if not alive() or not cfg.gearUp then return ups end
                    local g = data().gear[gid]
                    -- ช่วงนี้ใช้แร่ได้ถึง Meta.GearMaxLevel (+5) เท่านั้น เกินนั้นเป็น Limit Break (ใช้ชิ้นซ้ำ) แยกอีกปุ่ม
                    local cap = math.min(cfg.gearUpMax > 0 and cfg.gearUpMax or 99, (Meta and Meta.GearMaxLevel) or 5)
                    if not g or (tonumber(g.l) or 0) >= cap then break end
                    local r = invoke("Gear", "upgrade", gid)
                    if not okOf(r) then break end
                    ups += 1
                    task.wait(0.3)
                end
            end
        end
    end
    if ups > 0 then stat.gear = ("อัปเกรดเกียร์ %d ครั้ง %s"):format(ups, os.date("%H:%M")); log(stat.gear) end
    return ups
end

-- 3b) ตีบวก +6 ถึง +10 (Limit Break): Func("Gear"):InvokeServer("limit", เกียร์, {ชิ้นซ้ำ})
--   ชิ้นซ้ำที่ใช้ได้ = Meta.BreakDupes(data, เกียร์): ชนิดเดียวกัน ไม่ล็อก ไม่มีใครใส่ เรียงเลเวลต่ำ/% ต่ำสุดก่อน (ชิ้นที่ใช้จะหายถาวร)
--   ทำเฉพาะเกียร์ที่ทีมใส่อยู่ และ (ค่าเริ่มต้น) ใช้เฉพาะชิ้นซ้ำที่ % ต่ำกว่าและเลเวลไม่สูงกว่าชิ้นที่ตีบวก
local function doGearBreak()
    local d = data()
    if not (d and d.equip and Meta and Meta.BreakDupes and Meta.BreakStep) then return 0 end
    local n = 0
    for _, key in ipairs(d.team or {}) do
        for _, gid in ipairs(d.equip[key] or {}) do
            for _ = 1, 5 do
                if not alive() or not cfg.gearBreak then return n end
                d = data()
                local g = gid ~= "" and d.gear and d.gear[gid]
                if not (g and Meta.BreakStep(g)) or (tonumber(g.r) or 0) < cfg.gearMinRarity then break end
                local q = 0
                pcall(function() q = Equip.Quality(g) end)
                local pick
                for _, cid in ipairs(Meta.BreakDupes(d, gid)) do
                    local c = d.gear[cid]
                    local cq = 0
                    pcall(function() cq = Equip.Quality(c) end)
                    -- เกรด A = Quality >= 0.7 (Equip.Grades)  ->  "ต่ำกว่า A" คือ B / C / D
                    local okA = cq < 0.7 -- ชิ้น A ขึ้นไปเป็นชิ้นหลักตีบวกของมันเอง ห้ามกิน
                    local okWorse = not cfg.gearBreakSafe or (cq < q and (tonumber(c.l) or 0) <= (tonumber(g.l) or 0))
                    if c and okA and okWorse and cq < 0.999 then pick = cid; break end -- เกรด X ไม่เอาไปกินเด็ดขาด
                end
                if not pick then break end
                local r, err = invoke("Gear", "limit", gid, { pick })
                if not okOf(r) then stat.gear = "ตีบวก +6 ขึ้นไปไม่ได้: " .. msgOf(r, err); break end
                n += 1
                log(("ตีบวก %s เป็น +%d (ใช้ชิ้นซ้ำ 1 ชิ้น)"):format(gearName(d, gid), (tonumber(g.l) or 0) + 1))
                task.wait(0.6)
            end
        end
    end
    if n > 0 then stat.gear = ("ตีบวก +6 ขึ้นไป %d ครั้ง %s"):format(n, os.date("%H:%M")) end
    return n
end

-- ตัวที่จะอัป: ทีมก่อน ถ้าเลือก "ทุกตัว" ต่อด้วยตัวอื่นที่มี เรียงพลังสูงก่อน
local function heroKeys(d)
    local keys, seen = {}, {}
    -- ตัวเป้าหมายที่มีแล้ว ปั้นก่อน (เลเวล / Awaken) แล้วค่อยตัวอื่นในทีม
    if cfg.teamTargets then
        for k in pairs(cfg.sumTargets) do
            if d.owned and d.owned[k] ~= nil and not seen[k] then keys[#keys + 1] = k; seen[k] = true end
        end
    end
    for _, k in ipairs(d.team or {}) do if not seen[k] then keys[#keys + 1] = k; seen[k] = true end end
    if cfg.heroScope == "ทุกตัว" then
        local rest = {}
        for k, v in pairs(d.owned or {}) do if v and not seen[k] then rest[#rest + 1] = k end end
        table.sort(rest, function(a, b) return powerOf(d, a) > powerOf(d, b) end)
        for _, k in ipairs(rest) do keys[#keys + 1] = k end
    end
    return keys
end

-- 4) ใช้ม้วน XP กับทีม
local function doScrolls()
    local d = data()
    if not d or type(d.scrolls) ~= "table" then return 0 end
    local used = 0
    -- อัปจนตัน: ใช้ซ้ำกับตัวเดิมจนเกมไม่ให้ใช้แล้ว (เลเวลเต็ม) ค่อยไปตัวถัดไป
    for _, key in ipairs(heroKeys(d)) do
        for _, sid in ipairs({ "l", "m", "s" }) do
            for _ = 1, 300 do -- ใช้รัวจนเลเวลตัน / ม้วนหมด (เดิม 30 ครั้งต่อรอบ ช้า)
                if not alive() then return used end
                local have = tonumber(data().scrolls[sid]) or 0
                if have <= cfg.scrollKeep then break end
                local n = math.min(have - cfg.scrollKeep, 10)
                local r, err = invoke("Level", "scroll", key, sid, n)
                if not okOf(r) then stat.scrollMsg = ("%s: %s"):format(nameOf(key), msgOf(r, err)); break end
                used += n
                task.wait(0.1)
            end
        end
    end
    if used > 0 then stat.level = ("ใช้ม้วน XP %d ม้วน %s"):format(used, os.date("%H:%M")); log(stat.level) end
    local sc = data() and data().scrolls or {}
    stat.scrollInfo = ("%s ม้วน XP เหลือ: L %s • M %s • S %s (เก็บไว้ %d) • รอบนี้ใช้ %d"):format(os.date("%H:%M"),
        tostring(sc.l or 0), tostring(sc.m or 0), tostring(sc.s or 0), cfg.scrollKeep, used)
    return used
end

-- 5) อัปเกรดด้วยตัวซ้ำ
local function doDupes()
    local d = data()
    if not d then stat.dupe = "ยังไม่ได้ข้อมูลผู้เล่น"; return 0 end
    if type(d.dupes) ~= "table" then stat.dupe = "ไม่มีข้อมูลตัวซ้ำ (data.dupes)"; return 0 end
    -- ตัวซ้ำใช้ฟรี (ไม่เสียอะไร) -> กดให้ทุกตัวที่มีจุดแดง ไม่สนว่าอยู่ในทีมหรือไม่  (owned = เกรด 0..MaxGrade)
    local maxG = (Balance and Balance.MaxGrade) or 5
    local n, fails, maxed, lastErr = 0, 0, 0, nil
    local keys = {}
    for key, left in pairs(d.dupes) do if (tonumber(left) or 0) > 0 then table.insert(keys, key) end end
    for _, key in ipairs(keys) do
        for _ = 1, maxG do
            if not alive() then return n end
            local nd = data() or d
            if (tonumber(nd.dupes and nd.dupes[key]) or 0) <= 0 then break end
            if (tonumber(nd.owned and nd.owned[key]) or 0) >= maxG then maxed += 1; break end
            local r, err = invoke("Level", "dupe", key)
            if not okOf(r) then
                fails += 1
                lastErr = ("%s: %s"):format(nameOf(key), msgOf(r, err))
                break
            end
            n += 1
            task.wait(0.15)
        end
    end
    stat.dupe = ("%s ตัวซ้ำ: มี %d ตัว • ใช้แล้ว %d ครั้ง • เกรดเต็ม %d • ใช้ไม่ได้ %d%s"):format(os.date("%H:%M"), #keys, n, maxed, fails,
        lastErr and (" (" .. lastErr .. ")") or "")
    if n > 0 or fails > 0 then log(stat.dupe) end
    if n > 0 then stat.level = ("เพิ่มเกรดจากตัวซ้ำ %d ครั้ง %s"):format(n, os.date("%H:%M")) end
    return n
end

-- 6) ปลุกพลัง (Awaken) เมื่อพร้อม
local function doAwaken(onlyTargets)
    local d = data()
    if not (d and Defs and Defs.CanAwaken) then return 0 end
    local keys = heroKeys(d)
    local n = 0
    for _, key in ipairs(keys) do
        local pairKey = false
        for _, pr in ipairs(cfg.teamPairs or {}) do if pr[1] == key or pr[2] == key then pairKey = true end end
        if not onlyTargets or cfg.sumTargets[key] or pairKey then
            local ok, can = pcall(Defs.CanAwaken, d, key)
            if ok and can then
                local r, err = invoke("Evolve", key)
                if okOf(r) then
                    n += 1; log("ปลุกพลัง (Awaken) " .. nameOf(key)); task.wait(0.5)
                else
                    stat.awakenMsg = ("%s: %s"):format(nameOf(key), msgOf(r, err))
                end
            end
        end
    end
    return n
end

-- ตัวจัดการ (ทุก 30 วิ หรือหลังจบด่าน)
local heroKick = false
-- เกรด / ม้วน XP / Awaken: ลูปแยกของตัวเอง (ไม่โดนจัดทีม/เกียร์ที่ช้าถ่วง)
task.spawn(function()
    local nextFree = 0
    while alive() do
        if os.clock() >= nextFree then
            nextFree = os.clock() + cfg.heroEvery
            -- ตัวเป้าหมาย: เกรด -> ม้วน XP ถึง 60 -> Awaken (10,000 เพชร) -> ม้วน XP ต่อถึง 80
            local didSomething = false
            local ok, e = pcall(function()
                if cfg.dupeAuto and doDupes() > 0 then didSomething = true end
                if cfg.scrollAuto and doScrolls() > 0 then didSomething = true end
                local aw = 0
                if cfg.awakenAuto then aw = doAwaken() elseif cfg.teamTargets then aw = doAwaken(true) end
                if aw > 0 and cfg.scrollAuto then doScrolls() end
            end)
            if not ok then stat.heroErr = tostring(e); log("อัปตัวพัง: " .. tostring(e)) end
            stat.upAt = os.date("%H:%M:%S")
            -- รอบนี้ยังอัปได้อยู่ -> รอบถัดไปทำต่อเลยใน 3 วิ ไม่ต้องรอ 30 วิ
            if didSomething then nextFree = os.clock() + 3 end
        end
        task.wait(1)
    end
end)
task.spawn(function()
    local nextRun = 0
    while alive() do
        -- มีตัวเป้าหมายที่ยังไม่อยู่ในทีม -> จัดทีมทันที ไม่รอรอบ 30 วิ
        if cfg.teamAuto and cfg.teamTargets and not heroKick and os.clock() - (stat.kickAt or 0) > 10 then
            stat.kickAt = os.clock()
            pcall(function()
                local d = data()
                if not d then return end
                local inTeam = {}
                for _, k in ipairs(d.team or {}) do inTeam[k] = true end
                local n = 0
                for _ in pairs(inTeam) do n += 1 end
                local partner = {}
                for _, pr in ipairs(cfg.targetPairs or {}) do partner[pr[1]] = pr[2]; partner[pr[2]] = pr[1] end
                for k in pairs(cfg.sumTargets) do
                    local pk = partner[k]
                    if d.owned and d.owned[k] ~= nil and not inTeam[k] and (not pk or d.owned[pk] ~= nil) then
                        -- ทีมเต็มไปด้วยตัวเป้าหมายแล้วไม่ต้องสลับ
                        local full = true
                        for t in pairs(inTeam) do if not cfg.sumTargets[t] then full = false end end
                        if not (full and n >= ((Defs and Defs.TeamSize) or 4)) then heroKick = true end
                        break
                    end
                end
            end)
        end
        -- จัดทีม / เกียร์ ทำได้ตอนสู้อยู่ด้วย (ไก่ตันสู้แทบตลอด รอว่างจะไม่ได้ทำ)
        if os.clock() >= nextRun or heroKick then
            heroKick = false
            nextRun = os.clock() + cfg.heroEvery
            pcall(function()
                if cfg.teamAuto then doBestTeam(false) end
                if cfg.gearAuto then doBestGear() end
                if cfg.gearUp then doGearUpgrade() end
                if cfg.gearBreak then doGearBreak() end
            end)
        end
        task.wait(1)
    end
end)

-- 7) บอสลับ
local function fightSecret()
    local r, err = invoke("Secret", "fight")
    stat.secret = ("บอสลับ: %s %s"):format(msgOf(r, err), os.date("%H:%M"))
    log(stat.secret)
    if okOf(r) then stat.secretFought += 1 end
end
pcall(function()
    RS.Remotes:WaitForChild("Battle").OnClientEvent:Connect(function(kind, p)
        if not alive() then return end
        if kind == "secret" and type(p) == "table" and p.op == "offer" then
            stat.secretSeen += 1
            log("บอสลับโผล่!")
            if cfg.secretAuto then task.delay(cfg.secretDelay, fightSecret) end
        elseif type(kind) == "string" and kind:find("end") then
            heroKick = true -- จบด่าน = ได้ของใหม่ ลองจัดทีม/เกียร์อีกที
        end
    end)
end)

---------------------------------------------------------------- โหมดไก่ตัน (เปิดสวิตช์เดียว เล่นเองทั้งหมด)
-- ทำงานโดยเปิด/คุมสวิตช์ของแท็บอื่นให้เอง + ดันด่าน Story ที่ยังไม่ผ่านไปเรื่อยๆ
-- แพ้ติดกันหลายรอบ -> ไปฟาร์มด่านก่อนหน้าสักพัก (ได้เพชร/ของ -> สุ่ม/อัปตัว/ใส่เกียร์) แล้วค่อยกลับมาดันต่อ
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local kt = {
    -- ค่าเริ่มต้น = ฟังก์ชันที่จำเป็นเปิดให้แล้ว (ไอดีรองฟาร์มเองได้ทันที) • ปิด: ใช้เพชรปลุกพลัง / Elem / ดัน Infinite
    on = false, autoStart = false, altKaitun = true, pets = true, infPush = false, cfgReset = 0,
    story = true, summon = true, hero = true, awaken = false, claim = true, tavern = true,
    secret = true, rush = true, elem = false, wb = true, raidFarm = false, afk = true, gearPlan = true,
    crest = true, raidPlan = true, codes = "", codeAuto = false, webhook = "", webhookOn = false, webhookEvery = 30,
    sumKeep = 0, loseLimit = 3, farmMin = 5,
    hud = true, blackScreen = false, no3d = false, fps = 0, theme = "Darker", uiScale = 100,
}
local ktSave
-- จอนี้บันทึกการตั้งค่าได้ไหม (คืนค่า true/false, เหตุผล)
local function canSaveHere()
    if not (typeof(writefile) == "function" and typeof(readfile) == "function" and typeof(isfile) == "function") then
        return false, "ตัวรันนี้บันทึกไฟล์ไม่ได้ (ไม่มี writefile)"
    end
    return true, "บันทึกอัตโนมัติ (แยกไฟล์ตามไอดี)"
end
-- ตั้งที่ตัวหลักครั้งเดียว ไอดีอื่นตามหมด: ตัวหลักเขียนค่าลง APL/*_shared.json  ไอดีอื่นโหลดค่าของตัวเองแล้วทับด้วยค่าตัวหลัก
--   ยกเว้นปุ่มที่ต้องต่างกันในแต่ละไอดี (เทรด / โหมดตัวหลัก)
local SHARE = { kt = "APL/kaitun_shared.json", ui = "APL/ui_shared.json" }
function SHARE.isMain() return cfg.mainNames[LocalPlayer.Name:lower()] == true end
function SHARE.skip(id)
    return tostring(id):find("^APLTrade") ~= nil or tostring(id):find("^APLAuc") ~= nil or id == "APLMainRaid" or id == "APLMainAuto" or id == "APLMainAuto2" or id == "APLMainNames"
        or id == "APLKaitun" or id == "APLKtAutoStart" -- เปิด/ปิดไก่ตันของตัวหลักไม่ลามไปไอดีรอง (ไอดีรองดู kt.altKaitun แทน)
        or tostring(id):find("^APLRaid") ~= nil or id == "APLGameRaidAuto" -- Raid ของตัวหลัก (ระดับโหดสุด ไม่เลิก) ห้ามลามไปไอดีรอง ไอดีรองให้ไก่ตันคุม
end
function SHARE.read(file)
    local t
    pcall(function()
        if typeof(isfile) == "function" and isfile(file) then t = HttpService:JSONDecode(readfile(file)) end
    end)
    return type(t) == "table" and t or nil
end
function SHARE.write(file, t)
    pcall(function()
        if typeof(makefolder) == "function" and not (typeof(isfolder) == "function" and isfolder("APL")) then makefolder("APL") end
        writefile(file, HttpService:JSONEncode(t))
    end)
end
do
local KT_DIR = "APL"
local KT_FILE = KT_DIR .. "/kaitun_" .. tostring(LocalPlayer.UserId) .. ".json"
local canFile = typeof(readfile) == "function" and typeof(writefile) == "function" and typeof(isfile) == "function"
pcall(function()
    if canFile and isfile(KT_FILE) then
        local saved = HttpService:JSONDecode(readfile(KT_FILE))
        -- รีเซ็ตครั้งเดียว (v9.16): ปุ่มเปิด/ปิดทุกปุ่มกลับเป็นปิด ให้ผู้เล่นไล่เปิดเองแล้วจำค่า • ค่าข้อความ/ตัวเลข (webhook, โค้ด, ขนาดจอ) เก็บไว้
        local fresh = saved.cfgReset ~= 2 -- v9.18: สวิตช์กลับเป็นค่าเริ่มต้นใหม่ (ฟังก์ชันจำเป็นเปิด) ครั้งเดียว
        for k, v in pairs(saved) do
            if k ~= "on" and kt[k] ~= nil and type(kt[k]) == type(v) and not (fresh and type(v) == "boolean") then kt[k] = v end
        end
    end
end)
kt.cfgReset = 2
pcall(function() if canFile then
    if typeof(makefolder) == "function" and not (typeof(isfolder) == "function" and isfolder(KT_DIR)) then makefolder(KT_DIR) end
    writefile(KT_FILE, HttpService:JSONEncode(kt))
end end)
if SHARE.isMain() then
    if canFile and isfile(KT_FILE) then SHARE.write(SHARE.kt, kt) end -- เปิดตัวหลักทีไร ส่งค่าล่าสุดให้ไอดีอื่น
else
    local sh = SHARE.read(SHARE.kt) or {}
    if sh.cfgReset == 2 then -- ค่าตัวหลักที่ยังไม่รีเซ็ต ไม่เอามาใช้
        for k, v in pairs(sh) do
            if k ~= "on" and k ~= "autoStart" and kt[k] ~= nil and type(kt[k]) == type(v) then kt[k] = v; SHARE.usedKt = true end
        end
    end
    -- (เลิกบังคับเปิดหัวข้อไก่ตันบนไอดีรองแล้ว: เปิดเฉพาะที่ผู้เล่นติ๊กเอง)
end
-- ทุกจอบันทึก (รวมจอจาก Roblox Manager) แยกไฟล์ตาม UserId จึงไม่ทับกัน
function ktSave()
    if not canSaveHere() then return end
    pcall(function()
        if typeof(makefolder) == "function" and not (typeof(isfolder) == "function" and isfolder(KT_DIR)) then makefolder(KT_DIR) end
        writefile(KT_FILE, HttpService:JSONEncode(kt))
        stat.savedAt = os.date("%H:%M:%S")
    end)
    if SHARE.isMain() then SHARE.write(SHARE.kt, kt) end
end
end

local ktState = { start = 0, doing = "ปิดอยู่", loseStreak = 0, farmUntil = 0, wins = 0, loses = 0, pushed = 0 }
local function farming() return os.clock() < ktState.farmUntil end

-- เลือกด่าน Story ให้เอง (แทนที่โหมดในแท็บ Story ตอนไก่ตันเปิด)
storyOverride = function(d)
    if not (kt.on and (kt.story or kt.gearPlan) and Story and Story.Continue) then return nil end
    local ok, dd, n = pcall(Story.Continue, d)
    if not (ok and n) then return nil end
    ktState.sweepCur = nil
    -- ยังหาเกียร์ทองไม่ครบ: ไล่ด่าน 1 -> 2 -> 3 ... ชนะไปเรื่อยๆ แพ้เมื่อไหร่กลับไปเริ่มด่าน 1 ใหม่ (ทุกด่านมีโอกาสดรอปเกียร์)
    if kt.gearPlan and not ktState.gearReady then
        if ktState.sweepDiff ~= dd then ktState.sweepDiff = dd; ktState.sweep = 1 end
        local sN = math.clamp(ktState.sweep or 1, 1, n)
        ktState.sweepCur = sN
        ktState.doing = ("ไล่ด่าน %s %s (ถึงได้ %s) • แพ้แล้วเริ่ม 1 ใหม่ • หาเกียร์ทอง"):format(diffName(dd), stageCode(sN), stageCode(n))
        return sN, dd
    end
    if farming() and n > 1 and starsOf(d, dd, n - 1) > 0 then
        ktState.doing = ("ฟาร์ม %s %s (อีก %d นาที แล้วกลับไปดัน)"):format(diffName(dd), stageCode(n - 1),
            math.ceil((ktState.farmUntil - os.clock()) / 60))
        return n - 1, dd
    end
    ktState.doing = ("ดันด่าน %s %s"):format(diffName(dd), stageCode(n))
    return n, dd
end

pcall(function()
    RS.Remotes:WaitForChild("Battle").OnClientEvent:Connect(function(kind, p)
        if not (alive() and kt.on) or kind ~= "storyend" or type(p) ~= "table" then return end
        if ktState.sweepCur then
            if p.win then ktState.wins += 1; ktState.pushed += 1 else ktState.loses += 1 end
            local nx = p.win and ktState.sweepCur + 1 or 1
            if Story and Story.Count and nx > Story.Count then nx = 1 end
            ktState.sweep = nx
            return
        end
        if p.win then
            ktState.wins += 1
            if not farming() then ktState.loseStreak = 0; ktState.pushed += 1 end
        else
            ktState.loses += 1
            ktState.loseStreak += 1
            if ktState.loseStreak >= kt.loseLimit and not farming() then
                ktState.farmUntil = os.clock() + kt.farmMin * 60
                ktState.loseStreak = 0
                heroKick = true
                log(("ไก่ตัน: แพ้ติด %d รอบ -> ฟาร์มด่านก่อนหน้า %d นาที แล้วกลับไปดันต่อ"):format(kt.loseLimit, kt.farmMin))
            end
        end
    end)
end)

local KT_MAP = {
    story = { "APLStoryLoop" }, summon = { "APLSumLoop", "APLTapReveal" },
    hero = { "APLTeamAuto", "APLGearAuto", "APLGearUp", "APLScrollAuto", "APLDupeAuto", "APLGearStack", "APLSalvage", "APLSmithCraft", "APLReforge" },
    awaken = { "APLAwakenAuto" }, claim = { "APLClaimLoop" }, tavern = { "APLTavernLoop" },
    secret = { "APLSecretAuto" }, rush = { "APLRushLoop" }, elem = { "APLElemLoop" }, wb = { "APLWbLoop" },
    afk = { "APLAfk" },
}
KT_MAP.crest = { "APLCrestLoop" }
KT_MAP.pets = { "APLPetSell", "APLPetLoop", "APLPetBest" }
local KT_ORDER = { "afk", "claim", "tavern", "secret", "hero", "awaken", "crest", "pets", "summon", "rush", "elem", "wb", "story" }
local function optVal(id)
    local ok, v = pcall(function() return env.APLFluent.Options[id].Value end)
    return ok and v
end
local function ktCanSummon()
    local d = data()
    if not d then return false end
    return (tonumber(d.gems) or 0) - costOf(d, cfg.sumCount) >= kt.sumKeep
end
-- แผนเกียร์ทอง: ทีมยังมีช่องที่ไม่ใช่ Legendary (gear.r >= 4) -> ฟาร์ม Story + ใส่ชิ้นดีสุด ไม่ตีบวก
--                ครบแล้ว -> ตีบวกเฉพาะ Legendary ขึ้นไป: +1..+5 แร่, +6..+10 กินชิ้นซ้ำเกรดต่ำกว่า A
local function ktGearPlan()
    local d = data()
    if not (d and d.team) then return end
    local gold, total = 0, 0
    for _, key in ipairs(d.team) do
        for slot = 1, gearSlots() do
            total += 1
            local gid = d.equip and d.equip[key] and d.equip[key][slot]
            local g = gid and gid ~= "" and d.gear and d.gear[gid]
            if g and (tonumber(g.r) or 0) >= 4 then gold += 1 end
        end
    end
    local ready = total > 0 and gold >= total
    ktState.gearReady = ready
    cfg.gearGoldFirst = true
    if not optVal("APLGearStack") then setToggle("APLGearStack", true) end
    ktState.gear = ("เกียร์ทอง %d/%d ช่อง%s"):format(gold, total, ready and " • ตีบวกถึง +10" or " • ฟาร์ม Story หาเกียร์ทอง (ทองที่มีตีบวกไปด้วย)")
    -- ตีบวกเสมอ (ไม่ต้องรอทองครบ): เฉพาะเกียร์ทองขึ้นไป (ไม่เปลืองเพชรกับสีม่วง) +1..+5 เพชร -> +6..+10 กินชิ้นซ้ำต่ำกว่า A
    cfg.gearMinRarity = 4
    cfg.gearUpMax = 5; cfg.gearBreakBelowA = true; cfg.gearBreakSafe = false
    if not optVal("APLGearUp") then setToggle("APLGearUp", true) end
    if not optVal("APLGearBreak") then setToggle("APLGearBreak", true) end
end
-- แผน Raid: เตรียมตัวครบ (ตัวเป้าหมายครบ 5 ดาว + เกียร์ทองครบ) -> ลง Raid ระดับตามพลังทีม
--   แพ้ติดกันจนเลิก (raidLoseLimit) -> อยู่ Infinite (ปิด Story) 30 นาที แล้วลองใหม่
local function ktRaidPlan()
    if cfg.mainRaid then ktState.raid = "โหมดตัวหลักทำงานอยู่ (ไก่ตันไม่ยุ่งกับ Raid)"; return end
    local d = data()
    if not d then return end
    -- ของครบ = เกียร์ทองครบทุกช่องของทีม -> ไปลอง Raid เลย (ไม่ต้องรอตัวเป้าหมายครบ 5 ดาว)
    local targetsDone = true
    -- Raid ไว้หลังสุด: ของครบทุกอย่างก่อน (เกียร์ทอง + ตัวเป้าหมาย/Asta/Yuno Awaken เลเวล 80)
    local gearDone = ktState.allDone == true
    local now = os.clock()
    if (stat.raidGaveUpAt or 0) > 0 and now - stat.raidGaveUpAt < 1800 then
        -- แพ้ Raid ระดับต่ำสุดแล้ว -> เลิก Raid ไปเล่น Story (ด่านที่ผ่านได้) 30 นาที แล้วกลับมาลองตามพลังใหม่
        ktState.raid = ("แพ้ Raid ระดับต่ำสุดติดกัน -> เล่น Story หาของอีก %d นาที แล้วลอง Raid ใหม่"):format(math.ceil((1800 - (now - stat.raidGaveUpAt)) / 60))
        ktState.infinite = false
        ktState.raidStage = nil
        if optVal("APLRaidLoop") then setToggle("APLRaidLoop", false) end
        return
    end
    ktState.infinite = false
    if targetsDone and gearDone then
        ktState.raid = ktState.raidStage == "power" and "ลง Raid ตามพลังทีม วนบอสทุกตัว (แพ้ติด 3 -> กลับระดับต่ำสุด)"
            or "ลง Raid ระดับต่ำสุด วนบอสทุกตัว (ชนะติด 3 -> ตามพลัง • แพ้ติด 2 -> ไป Story 30 นาที)"
        cfg.raidAutoDiff = true; cfg.raidLoseLimit = 3
        if optVal("APLRaidLoseLimit") ~= 3 then setToggle("APLRaidLoseLimit", 3) end
        if not optVal("APLRaidAutoDiff") then setToggle("APLRaidAutoDiff", true) end
        ktState.raidReady = true
    else
        ktState.raid = "ยังไม่ลง Raid / Boss Rush: " .. tostring(ktState.allWhy or "ของยังไม่ครบ")
    end
end
-- ของครบทุกอย่างแล้วหรือยัง (ค่อยไป Boss Rush / Raid ทีหลังสุด):
--   เกียร์ทองครบ + ตัวเป้าหมายที่มี และคู่ Asta/Yuno ที่มี ต้อง Awaken แล้ว และเลเวลตัน (80)
-- พร้อมลอง Raid / Boss Rush: ทุกตัวในทีมใส่เกียร์ครบทุกช่อง (สีอะไรก็ได้ ม่วงก็ได้) -> ลองเลย Raid จะให้เกียร์ทองเอง
local function ktAllDone()
    local d = data()
    if not d then return false, "รอข้อมูล" end
    local team = d.team or {}
    if #team == 0 then return false, "ยังไม่มีทีม" end
    local empty = 0
    for _, key in ipairs(team) do
        for slot = 1, gearSlots() do
            local gid = d.equip and d.equip[key] and d.equip[key][slot]
            if not gid or gid == "" or not (d.gear and d.gear[gid]) then empty += 1 end
        end
    end
    if empty > 0 then return false, ("เกียร์ในทีมยังว่าง %d ช่อง"):format(empty) end
    return true, "ใส่เกียร์ครบทุกช่องแล้ว"
end
-- ดัน Infinite (รางวัลออฟไลน์คิดจาก best wave): ทุก 2 ชม. ถ้าทีมแรงขึ้น >= 5% จากรอบที่แล้ว
--   -> หยุด Story / Raid ปล่อยทีมสู้ Infinite • wave ไม่ขึ้น 3 นาที / wave ตก (แพ้) / ครบ 60 นาที = จบรอบ
function ktState.infPush()
    if not kt.infPush or cfg.mainRaid then ktState.pushing = false; return end
    local d = data()
    if not d then return end
    local now = os.clock()
    local wave, best = tonumber(d.wave) or 0, tonumber(d.best) or 0
    local power = 0
    pcall(function() power = tonumber(Meta.TeamPower(d)) or 0 end)
    if not ktState.pushing then
        local due = now - (ktState.pushLast or -1e9) > 7200
        local stronger = power >= (ktState.pushPower or 0) * 1.05
        if due and stronger then
            ktState.pushing = true
            ktState.pushStart, ktState.pushWave, ktState.pushWaveAt, ktState.pushBest0 = now, wave, now, best
            log(("ไก่ตัน: ดัน Infinite (best wave %d, พลัง %d)"):format(math.floor(best), math.floor(power)))
            if check(StoryUI, "InStory") then invoke("Story", "leave") end
            if check(RaidUI, "InRaid") then invoke("Raid", "leave") end
        end
        return
    end
    if wave > (ktState.pushWave or 0) then ktState.pushWave, ktState.pushWaveAt = wave, now end
    local stuck = now - (ktState.pushWaveAt or now) > 180
    local fell = wave + 1 < (ktState.pushWave or 0)
    if stuck or fell or now - (ktState.pushStart or now) > 3600 then
        ktState.pushing = false
        ktState.pushLast, ktState.pushPower = now, power
        log(("ไก่ตัน: ดัน Infinite จบ • best wave %d -> %d"):format(ktState.pushBest0 or 0, best))
    else
        ktState.doing = ("ดัน Infinite: wave %d (best %d)"):format(wave, best)
    end
end
local function ktApply(first)
    if kt.gearPlan then pcall(ktGearPlan) end
    pcall(ktState.infPush)
    do
        local ok, done, why = pcall(ktAllDone)
        ktState.allDone = ok and done == true
        ktState.allWhy = ok and why or "?"
    end
    -- ไก่ตันเลือกด่านเอง: ปิด AUTO ของเกมในหน้าผล (REPEAT = เล่นด่านเดิมซ้ำ / NEXT = แพ้แล้วไป Infinite)
    if kt.story or kt.gearPlan then
        local d = data()
        if d and d.storyAuto ~= false then
            d.storyAuto = false
            fire("Setting", "storyAuto", false)
            log("ไก่ตัน: ปิด AUTO REPEAT/NEXT ของเกม ให้สคริปต์เลือกด่านเอง")
        end
    end
    cfg.crestPlan = kt.crest == true
    -- ไก่ตันติ๊ก "จัดทีม + เกียร์" = เปิดระบบเกียร์ทั้งชุดให้เอง (ไม่ต้องไล่เปิดทีละปุ่ม):
    --   ใส่เกียร์ดีสุด • ตีบวกทุกชิ้นทอง A ขึ้นไป (+1..+5 เพชร -> +6..+10 กิน B/C/D) • Reforge ทำชิ้น A / หา S • คราฟต์ทอง
    --   ย่อยขยะ (Common/Rare/Epic + ทองส่วนเกิน, เก็บชิ้น A) • ล็อกเกียร์สีรุ้ง
    if kt.hero then
        if not kt.gearPlan then pcall(ktGearPlan) end -- ตีบวกเฉพาะทอง +1..+5 / +6..+10 (ตั้งค่าเดียวกับแผนเกียร์ทอง)
        cfg.gearMinRarity = 4; cfg.gearUpMax = 5; cfg.gearBreakBelowA = true; cfg.gearBreakSafe = false -- ไม่เปลืองเพชรกับสีม่วง
        for _, id in ipairs({ "APLGearUp", "APLGearBreak", "APLGearBreakBelowA", "APLGearLockTop", "APLSalvageGoldSurplus", "APLSalvageEpic", "APLSalvageCommon", "APLSalvageKeepA" }) do
            if not optVal(id) then setToggle(id, true) end
        end
    end
    -- ตัวหลัก (Asura_X78) ใช้ทีมแรงสุดของมันเอง ไม่บังคับตัวเป้าหมาย / คู่ Asta-Yuno (พวกนั้นไว้ปั้นไอดีรอง)
    if SHARE.isMain() then
        if cfg.teamTargets then cfg.teamTargets = false; setToggle("APLTeamTargets", false) end
    elseif kt.hero then cfg.teamTargets = true end
    -- ไก่ตันสุ่มตัวละคร = สุ่มเฉพาะตัวเป้าหมาย (ตอนตู้ของมันเปิด / มันเป็นตัวเด่นตู้ปกติ) ไม่สุ่มมั่ว
    if kt.summon and not optVal("APLSumTarget") then cfg.sumTarget = true; setToggle("APLSumTarget", true) end
    for _, k in ipairs(KT_ORDER) do
        for _, id in ipairs(KT_MAP[k]) do
            local want = kt[k] == true
            if id == "APLGearUp" and kt.gearPlan then want = optVal(id) end
            if id == "APLStoryLoop" and (ktState.infinite or ktState.pushing) then want = false end
            if id == "APLSumLoop" then want = want and ktCanSummon() end
            -- Boss Rush ไว้หลังสุด: ลงเมื่อของครบทุกอย่างแล้วเท่านั้น
            if id == "APLRushLoop" then want = want and ktState.allDone == true and not ktState.pushing end
            if optVal(id) ~= want and (first or want or id == "APLRushLoop") then setToggle(id, want) end
        end
    end
    -- Raid เฉพาะตอนฟาร์ม (ไม่งั้น Raid จะแย่งคิว Story ตลอด)
    ktState.raidReady = false
    if kt.raidPlan then pcall(ktRaidPlan) end
    -- ไก่ตันคุม Raid ทุกรอบ (ไม่ใช่แค่ครั้งแรก): ลงเฉพาะตอน (ช่วงฟาร์ม + เปิดลง Raid ตอนฟาร์ม) หรือ (แผน Raid เตรียมตัวครบ)
    --   กันค่าเก่าที่บันทึกไว้ในเครื่อง (เช่นสมัยแชร์ค่า Raid จากตัวหลัก) พาไปลง Raid ระดับโหดตอนยังไม่พร้อม
    -- ล่าเหรียญปลุกพลัง: ตัวเป้าหมาย / คู่ Team-Up ต้องใช้เหรียญจากบอส Raid (เช่น Asta/Yuno = TWIN DEVILS)
    --   -> ทีมแรงสุด (ไม่บังคับตัวเป้าหมาย) ตีบอสนั้นระดับต่ำสุด จนได้เหรียญ • แพ้ 3 รอบ -> พักเรื่องนี้ 30 นาที
    ktState.medalBoss, ktState.medalKey = nil, nil
    if kt.hero and not cfg.mainRaid and ktState.medalCheck and os.clock() - (ktState.medalPauseAt or -1e9) > 1800 then
        local ok, b, k = pcall(ktState.medalCheck)
        if ok and b then ktState.medalBoss, ktState.medalKey = b, k end
    end
    -- ลงล่าเหรียญแค่ 1 รอบ: จบรอบแล้ว (ชนะ = ได้เหรียญ / แพ้) -> เลิก ไปเล่น Story หาของ 30 นาที ค่อยลองใหม่ถ้ายังขาด
    if ktState.medalBoss then
        ktState.medalRuns = ktState.medalRuns or stat.raidRuns
        if stat.raidRuns > ktState.medalRuns then
            ktState.medalPauseAt = os.clock()
            ktState.medalRuns = nil
            ktState.medalBoss, ktState.medalKey = nil, nil
            log("ไก่ตัน: ล่าเหรียญจบ 1 รอบ -> กลับไปเล่น Story (ถ้ายังขาดเหรียญ ลองใหม่ใน 30 นาที)")
            task.delay(3, function() invoke("Raid", "leave") end)
        end
    else
        ktState.medalRuns = nil
    end
    if ktState.medalBoss then cfg.teamTargets = false end
    if not cfg.mainRaid then
        local raidWant = ((kt.raidFarm and farming()) or ktState.raidReady == true or ktState.medalBoss ~= nil) and not ktState.pushing
        if optVal("APLRaidLoop") ~= raidWant then setToggle("APLRaidLoop", raidWant) end
        -- AUTO RAID ของเกม (ลงซ้ำเองหลังจบ) ปิดเสมอ ให้สคริปต์คุมว่าจะลงหรือไม่
        local d0 = data()
        if d0 and d0.raidAuto ~= false then
            d0.raidAuto = false
            fire("Setting", "raidAuto", false)
            log("ไก่ตัน: ปิด AUTO RAID ของเกม (สคริปต์คุมเอง)")
        end
        -- ไม่ได้อยากลง Raid แต่ยังค้างอยู่ในห้อง (เช่น AUTO RAID ของเกมพาเข้า) -> ออก
        if not raidWant and check(RaidUI, "InRaid") and os.clock() - (ktState.raidLeaveAt or 0) > 15 then
            ktState.raidLeaveAt = os.clock()
            invoke("Raid", "leave")
            log("ไก่ตัน: ยังไม่ถึงเวลาลง Raid -> ออกจาก Raid")
        end
        if ktState.medalBoss then
            ktState.raid = ("ล่าเหรียญปลุกพลังให้ %s: ตีบอส %s ระดับต่ำสุด ด้วยทีมแรงสุด"):format(nameOf(ktState.medalKey), tostring(ktState.medalBoss))
            if optVal("APLRaidAutoDiff") then cfg.raidAutoDiff = false; setToggle("APLRaidAutoDiff", false) end
            if optVal("APLRaidCycle") then cfg.raidCycle = false; setToggle("APLRaidCycle", false) end
            cfg.raidDiff = 1
            cfg.raidBoss = ktState.medalBoss
            if (cfg.raidLoseLimit or 0) ~= 3 then cfg.raidLoseLimit = 3; setToggle("APLRaidLoseLimit", 3) end
        elseif raidWant then
            -- ค่าเก่าที่บันทึกไว้ (สลับ Raid / จำกัดรอบ) ทำให้ Raid หยุดเอง -> ปิดตอนไก่ตันพาลง
            if (cfg.raidRotate or 0) > 0 then cfg.raidRotate = 0; setToggle("APLRaidRotate", 0) end
            if (cfg.raidMax or 0) > 0 then cfg.raidMax = 0; pcall(function() setToggle("APLRaidMax", "0") end) end
            -- เริ่มที่ระดับต่ำสุดเสมอ ชนะติดกัน 3 รอบ = ไหว -> เปลี่ยนเป็นเลือกระดับตามพลัง
            if ktState.raidStage ~= "power" and (stat.raidWinStreak or 0) >= 3 then
                ktState.raidStage = "power"
                log("ไก่ตัน: ชนะ Raid ระดับต่ำสุดติดกัน 3 รอบ -> เปลี่ยนเป็นเลือกระดับตามพลังทีม")
            end
            if ktState.raidStage ~= "power" then
                -- ระดับต่ำสุด วนบอสทุกตัว (3 ตัว) แพ้ติด 2 รอบ = เลิกไป Story หาของ
                if optVal("APLRaidAutoDiff") then cfg.raidAutoDiff = false; setToggle("APLRaidAutoDiff", false) end
                cfg.raidDiff = 1
                pcall(function() if optVal("APLRaidDiff") ~= Raid.Diffs[1].name then setToggle("APLRaidDiff", Raid.Diffs[1].name) end end)
                if not optVal("APLRaidCycle") then cfg.raidCycle = true; setToggle("APLRaidCycle", true) end
                if (cfg.raidLoseLimit or 0) ~= 2 then cfg.raidLoseLimit = 2; setToggle("APLRaidLoseLimit", 2) end
            else
                -- ของครบแล้ว: วนบอสทุกตัวสลับไปมา เลือกระดับตามพลังทีม แพ้ติด 3 รอบ -> ลดไประดับต่ำสุด
                if not optVal("APLRaidCycle") then cfg.raidCycle = true; setToggle("APLRaidCycle", true) end
                if not optVal("APLRaidAutoDiff") then cfg.raidAutoDiff = true; setToggle("APLRaidAutoDiff", true) end
                if (cfg.raidLoseLimit or 0) ~= 3 then cfg.raidLoseLimit = 3; setToggle("APLRaidLoseLimit", 3) end
            end
        end
    end
end
-- แพ้ครบในโหมดเลือกตามพลัง -> ลดไประดับต่ำสุด (คืน true = ไม่ต้องเลิก Raid)
stat.raidLoseHook = function()
    -- ล่าเหรียญแพ้ 3 รอบ: พักล่าเหรียญ 30 นาที (กลับไปแผน Raid / Story ปกติ)
    if kt.on and ktState.medalBoss then
        ktState.medalPauseAt = os.clock()
        log("ไก่ตัน: ล่าเหรียญปลุกพลังแพ้ 3 รอบ -> พักเรื่องนี้ 30 นาที")
        return true
    end
    if not (kt.on and kt.raidPlan and not cfg.mainRaid) then return false end
    if ktState.raidStage ~= "power" then ktState.raidStage = nil; return false end -- แพ้ระดับต่ำสุด 3 รอบ = เลิก ไป Story
    ktState.raidStage = nil
    stat.raidWinStreak = 0
    cfg.raidAutoDiff = false; cfg.raidDiff = 1; cfg.raidCycle = true; cfg.raidLoseLimit = 3
    log("ไก่ตัน: แพ้ Raid ระดับตามพลัง 3 รอบ -> กลับไประดับต่ำสุด วนบอสทุกตัว")
    return true
end
local function ktStart()
    kt.on = true
    ktState.start = os.clock(); ktState.loseStreak = 0; ktState.farmUntil = 0
    ktState.wins, ktState.loses, ktState.pushed = 0, 0, 0
    ktState.doing = "เริ่มไก่ตัน..."
    cfg.sumKeep = kt.sumKeep
    setToggle("APLSumKeep", tostring(kt.sumKeep))
    setToggle("APLStoryStopLose", false)
    setToggle("APLStoryMax", "0")
    ktApply(true)
    heroKick = true
    log("เปิดโหมดไก่ตัน")
end
local function ktStop()
    kt.on = false
    for _, ids in pairs(KT_MAP) do for _, id in ipairs(ids) do setToggle(id, false) end end
    if not cfg.mainRaid then setToggle("APLRaidLoop", false) end
    setToggle("APLGearBreak", false)
    cfg.gearMinRarity = 1
    cfg.crestPlan = false
    ktState.infinite = false
    stopGameAuto("ปิดไก่ตัน")
    ktState.doing = "ปิดอยู่"
    log("ปิดโหมดไก่ตัน")
end
task.spawn(function()
    while alive() do
        if kt.on then
            pcall(ktApply, false)
            local b = busyWhere()
            if not ktState.pushing then
                local r = (ktState.raidReady or ktState.medalBoss) and ("Raid: " .. tostring(stat.raid or "รอคิว")) or tostring(ktState.raid or "")
                ktState.doing = (b and ("กำลังเล่น " .. b) or "ว่าง") .. " • " .. r
            end
        end
        task.wait(5)
    end
end)

-- ประหยัดเครื่อง
local function applyPerf(fpsChanged)
    pcall(function() RunService:Set3dRenderingEnabled(not (kt.on and kt.no3d)) end)
    -- จำกัด FPS เอาออกแล้ว: ให้โปรแกรมเปิดหลายจอเป็นคนคุม FPS เอง สคริปต์ไม่แตะ
end

---------------------------------------------------------------- HUD ไก่ตัน (หน้าจอสถานะ)
local function fmt(n)
    n = math.floor(tonumber(n) or 0)
    local s = tostring(math.abs(n)):reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
    return (n < 0 and "-" or "") .. s
end
local function fmtTime(s)
    s = math.max(0, math.floor(s))
    return ("%02d:%02d:%02d"):format(math.floor(s / 3600), math.floor((s % 3600) / 60), s % 60)
end
local function mk(class, props, parent)
    local o = Instance.new(class)
    for k, v in pairs(props) do o[k] = v end
    if parent then o.Parent = parent end
    return o
end
local ACC1, ACC2 = Color3.fromRGB(139, 92, 246), Color3.fromRGB(56, 189, 248)
local C_BG, C_TILE, C_TXT, C_SUB = Color3.fromRGB(16, 16, 24), Color3.fromRGB(26, 26, 38), Color3.fromRGB(240, 240, 248), Color3.fromRGB(150, 150, 172)
local function corner(o, r) mk("UICorner", { CornerRadius = UDim.new(0, r) }, o) end
local function text(parent, props)
    local t = mk("TextLabel", {
        BackgroundTransparency = 1, Font = Enum.Font.GothamMedium, TextColor3 = C_TXT, TextSize = 13,
        TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
    }, parent)
    for k, v in pairs(props) do t[k] = v end
    return t
end

local hud = { tiles = {}, subs = {} }
local HUD_W, HUD_H = 372, 396
local function hudBuild()
    if env.APLHud then pcall(function() env.APLHud:Destroy() end) end
    local gui = mk("ScreenGui", { Name = "APL_Kaitun", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = -1,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Enabled = false })
    local okP = pcall(function() gui.Parent = (typeof(gethui) == "function" and gethui()) or game:GetService("CoreGui") end)
    if not okP or not gui.Parent then gui.Parent = LocalPlayer:WaitForChild("PlayerGui") end
    env.APLHud = gui
    hud.gui = gui

    hud.back = mk("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(6, 6, 10), BorderSizePixel = 0, Visible = false }, gui)
    -- การ์ดชิดขวาบน (ลากย้ายได้) • เปิดจอดำ = ย้ายมากลางจอ
    local card = mk("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 64), Size = UDim2.fromOffset(HUD_W, HUD_H),
        BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0 }, gui)
    hud.card = card
    corner(card, 18)
    mk("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(28, 22, 46), Color3.fromRGB(12, 13, 22)) }, card)
    local stroke = mk("UIStroke", { Thickness = 1.5, Color = Color3.new(1, 1, 1), Transparency = 0.15, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, card)
    mk("UIGradient", { Color = ColorSequence.new(ACC1, ACC2), Rotation = 35 }, stroke)
    hud.scale = mk("UIScale", {}, card)
    -- แสงจางๆ มุมบน
    local glow = mk("Frame", { Size = UDim2.new(1, 0, 0, 90), BackgroundColor3 = ACC1, BackgroundTransparency = 0.82, BorderSizePixel = 0 }, card)
    corner(glow, 18)
    mk("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(0, 1) }, glow)
    local inner = mk("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(14, 12), Size = UDim2.new(1, -28, 1, -24) }, card)

    -- หัว: ไอคอน + ชื่อ + สถานะ
    local icon = mk("Frame", { Size = UDim2.fromOffset(40, 40), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0 }, inner)
    corner(icon, 12)
    mk("UIGradient", { Color = ColorSequence.new(ACC1, ACC2), Rotation = 45 }, icon)
    text(icon, { Text = "⚡", TextSize = 22, Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center })
    text(inner, { Text = "ไก่ตัน", Font = Enum.Font.GothamBlack, TextSize = 20, Position = UDim2.fromOffset(50, 0), Size = UDim2.new(1, -160, 0, 22) })
    text(inner, { Text = LocalPlayer.DisplayName .. "  •  " .. VERSION, TextColor3 = C_SUB, TextSize = 11,
        Position = UDim2.fromOffset(50, 23), Size = UDim2.new(1, -160, 0, 15) })
    local pill = mk("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.fromOffset(100, 22),
        BackgroundColor3 = Color3.fromRGB(40, 40, 56), BorderSizePixel = 0 }, inner)
    corner(pill, 11)
    hud.pill = pill
    hud.pillText = text(pill, { Text = "● ปิดอยู่", Font = Enum.Font.GothamBold, TextSize = 11, Size = UDim2.fromScale(1, 1),
        TextXAlignment = Enum.TextXAlignment.Center })
    hud.time = text(inner, { Text = "⏱ 00:00:00", TextColor3 = C_SUB, TextSize = 11, AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, 0, 0, 25), Size = UDim2.fromOffset(100, 14), TextXAlignment = Enum.TextXAlignment.Center })

    -- ลากย้ายได้ (จับที่หัว)
    local drag = mk("TextButton", { Text = "", BackgroundTransparency = 1, Size = UDim2.new(1, -110, 0, 42), AutoButtonColor = false }, inner)
    local dragging, startPos, startIn
    drag.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            dragging, startPos, startIn = true, card.Position, i.Position
            hud.moved = true
            i.Changed:Connect(function() if i.UserInputState == Enum.UserInputState.End then dragging = false end end)
        end
    end)
    UserInputService.InputChanged:Connect(function(i)
        if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
            local dl = (i.Position - startIn) / math.max(hud.scale.Scale, 0.1)
            card.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + dl.X, startPos.Y.Scale, startPos.Y.Offset + dl.Y)
        end
    end)

    -- กำลังทำ
    local doing = mk("Frame", { Position = UDim2.fromOffset(0, 50), Size = UDim2.new(1, 0, 0, 32), BackgroundColor3 = C_TILE, BorderSizePixel = 0 }, inner)
    corner(doing, 10)
    local dot = mk("Frame", { Size = UDim2.fromOffset(8, 8), Position = UDim2.new(0, 12, 0.5, -4), BackgroundColor3 = ACC2, BorderSizePixel = 0 }, doing)
    corner(dot, 4)
    hud.dot = dot
    hud.doing = text(doing, { Text = "กำลังทำ: -", TextSize = 12, Position = UDim2.fromOffset(28, 0), Size = UDim2.new(1, -36, 1, 0) })

    -- ความคืบหน้า Story
    text(inner, { Text = "📖 Story", TextColor3 = C_SUB, TextSize = 11, Position = UDim2.fromOffset(0, 90), Size = UDim2.new(0.4, 0, 0, 14) })
    hud.progText = text(inner, { Text = "-", TextSize = 11, Font = Enum.Font.GothamBold, Position = UDim2.new(0.3, 0, 0, 90),
        Size = UDim2.new(0.7, 0, 0, 14), TextXAlignment = Enum.TextXAlignment.Right })
    local bar = mk("Frame", { Position = UDim2.fromOffset(0, 108), Size = UDim2.new(1, 0, 0, 6), BackgroundColor3 = C_TILE, BorderSizePixel = 0 }, inner)
    corner(bar, 3)
    hud.fill = mk("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0 }, bar)
    corner(hud.fill, 3)
    mk("UIGradient", { Color = ColorSequence.new(ACC1, ACC2) }, hud.fill)

    -- ช่องตัวเลข 3x3 (ไอคอนสี + ค่า + บรรทัดเล็ก)
    local grid = mk("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 124), Size = UDim2.new(1, 0, 0, 204) }, inner)
    mk("UIGridLayout", { CellSize = UDim2.new(1 / 3, -5, 0, 64), CellPadding = UDim2.fromOffset(7, 6), SortOrder = Enum.SortOrder.LayoutOrder }, grid)
    local tiles = {
        { "gems", "💎", "เพชร", Color3.fromRGB(56, 189, 248) }, { "power", "⚔️", "พลังทีม", Color3.fromRGB(244, 114, 182) },
        { "units", "👥", "ตัวละคร", Color3.fromRGB(167, 139, 250) },
        { "story", "🏆", "Story ชนะ/แพ้", Color3.fromRGB(250, 204, 21) }, { "raid", "🐉", "Raid ชนะ/แพ้", Color3.fromRGB(248, 113, 113) },
        { "rush", "🔥", "Rush ผ่านบอส", Color3.fromRGB(251, 146, 60) },
        { "rolls", "🎲", "สุ่มไปแล้ว", Color3.fromRGB(52, 211, 153) }, { "gear", "🛡️", "เกียร์", Color3.fromRGB(96, 165, 250) },
        { "claims", "🎁", "รับรางวัล", Color3.fromRGB(232, 121, 249) },
    }
    for i, t in ipairs(tiles) do
        local f = mk("Frame", { BackgroundColor3 = C_TILE, BorderSizePixel = 0, LayoutOrder = i }, grid)
        corner(f, 10)
        local chip = mk("Frame", { Size = UDim2.fromOffset(3, 22), Position = UDim2.fromOffset(0, 9), BackgroundColor3 = t[4], BorderSizePixel = 0 }, f)
        corner(chip, 2)
        text(f, { Text = t[2] .. " " .. t[3], TextColor3 = C_SUB, TextSize = 10, Position = UDim2.fromOffset(9, 6), Size = UDim2.new(1, -13, 0, 13) })
        hud.tiles[t[1]] = text(f, { Text = "-", Font = Enum.Font.GothamBold, TextSize = 16, Position = UDim2.fromOffset(9, 21), Size = UDim2.new(1, -13, 0, 20) })
        hud.subs[t[1]] = text(f, { Text = "", TextColor3 = t[4], TextSize = 10, Position = UDim2.fromOffset(9, 43), Size = UDim2.new(1, -13, 0, 13) })
    end

    -- ปุ่มล่าง
    local function btn(txt, x, w, col, fn)
        local b = mk("TextButton", { Text = txt, Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = C_TXT, AutoButtonColor = true,
            BackgroundColor3 = col, BorderSizePixel = 0, Position = UDim2.new(x, x > 0 and 4 or 0, 0, 338), Size = UDim2.new(w, -4, 0, 30) }, inner)
        corner(b, 10)
        b.Activated:Connect(fn)
        return b
    end
    hud.toggleBtn = btn("⏻ ปิดไก่ตัน", 0, 0.5, Color3.fromRGB(88, 56, 170), function() setToggle("APLKaitun", not kt.on) end)
    btn("ซ่อน (RightCtrl)", 0.5, 0.5, C_TILE, function() hud.hidden = true end)
end
local okHud = pcall(hudBuild)
if not okHud then log("สร้าง HUD ไม่ได้") end
UserInputService.InputBegan:Connect(function(i, gp)
    if not gp and i.KeyCode == Enum.KeyCode.RightControl and alive() then hud.hidden = not hud.hidden end
end)
task.spawn(function()
    while alive() and hud.gui do
        pcall(function()
            local show = kt.on and kt.hud and not hud.hidden
            hud.gui.Enabled = kt.on and kt.hud
            hud.card.Visible = show
            hud.back.Visible = kt.on and kt.hud and kt.blackScreen
            -- ย่อตามจอ: กินจอไม่เกิน ~40% กว้าง / 70% สูง (+ ตัวคูณ "ขนาดหน้าต่าง")
            local cam = workspace.CurrentCamera
            if cam then
                local v = cam.ViewportSize
                hud.scale.Scale = math.clamp(math.min(v.X * 0.4 / HUD_W, v.Y * 0.7 / HUD_H, 1) * ((tonumber(kt.uiScale) or 100) / 100), 0.4, 1.3)
            end
            if not hud.moved then
                if kt.blackScreen then
                    hud.card.AnchorPoint = Vector2.new(0.5, 0.5); hud.card.Position = UDim2.fromScale(0.5, 0.5)
                else
                    hud.card.AnchorPoint = Vector2.new(1, 0); hud.card.Position = UDim2.new(1, -14, 0, 64)
                end
            end
            if not (kt.on and kt.hud) then return end
            local d = data()
            local farm = farming()
            hud.pill.BackgroundColor3 = farm and Color3.fromRGB(146, 96, 18) or Color3.fromRGB(22, 120, 60)
            hud.pillText.Text = farm and "● ฟาร์มอยู่" or "● ทำงาน"
            hud.dot.BackgroundColor3 = busyWhere() and Color3.fromRGB(52, 211, 153) or ACC2
            hud.time.Text = "⏱ " .. fmtTime(os.clock() - ktState.start)
            hud.doing.Text = tostring(ktState.doing)
            hud.toggleBtn.Text = "⏻ ปิดไก่ตัน"
            local T, S = hud.tiles, hud.subs
            local gems = d and tonumber(d.gems) or 0
            local okP, tp = pcall(function() return Meta.TeamPower(d) end)
            tp = okP and tonumber(tp) or 0
            if d and not hud.base then hud.base = { gems = gems, power = tp, at = os.clock() } end
            local b = hud.base or { gems = gems, power = tp, at = os.clock() }
            local hrs = math.max((os.clock() - b.at) / 3600, 1 / 60)
            local dg = gems - b.gems
            T.gems.Text = fmt(gems)
            S.gems.Text = (dg >= 0 and "+" or "") .. fmt(dg) .. " • " .. fmt(dg / hrs) .. "/ชม."
            T.power.Text = okP and fmt(tp) or "-"
            S.power.Text = tp - b.power ~= 0 and ((tp - b.power > 0 and "+" or "") .. fmt(tp - b.power)) or ""
            local units, gear, scrolls = 0, 0, 0
            if d then
                for _ in pairs(d.owned or {}) do units += 1 end
                for _ in pairs(d.gear or {}) do gear += 1 end
                for _, c in pairs(d.scrolls or {}) do scrolls += tonumber(c) or 0 end
            end
            T.units.Text = fmt(units)
            S.units.Text = "ม้วน XP " .. fmt(scrolls)
            T.story.Text = ("%d / %d"):format(stat.storyWin or 0, stat.storyLose or 0)
            S.story.Text = "ดันผ่าน " .. tostring(ktState.pushed or 0) .. " ด่าน"
            T.raid.Text = ("%d / %d"):format(stat.raidWin or 0, math.max(0, (stat.raidRuns or 0) - (stat.raidWin or 0)))
            S.raid.Text = cfg.mainRaid and "โหมดตัวหลัก" or ("แพ้ติด " .. tostring(stat.raidLoseStreak or 0))
            T.rush.Text = fmt(stat.rushCont or 0)
            S.rush.Text = ""
            pcall(function()
                local left = BossRush.RestLeft(d.rushClearAt, serverNow())
                S.rush.Text = (tonumber(left) or 0) > 0 and ("คูลดาวน์ %d นาที"):format(math.ceil(left / 60)) or "พร้อมเล่น"
            end)
            T.rolls.Text = fmt(stat.rolls)
            S.rolls.Text = "บอสลับ " .. tostring(stat.secretFought or 0) .. "/" .. tostring(stat.secretSeen or 0)
            T.gear.Text = fmt(gear)
            S.gear.Text = stat.eatsTotal and ("กินชิ้นซ้ำ " .. stat.eatsTotal) or ""
            T.claims.Text = fmt(stat.claims)
            S.claims.Text = ""
            local okC, dd, n = pcall(Story.Continue, d)
            local total = Story and tonumber(Story.Count) or 0
            if okC and n then
                hud.progText.Text = ("%s %s • %d/%d"):format(diffName(dd), stageCode(n), n, total)
                hud.fill.Size = UDim2.fromScale(total > 0 and math.clamp((n - 1) / total, 0, 1) or 0, 1)
            elseif not d then
                hud.progText.Text = "รอข้อมูลผู้เล่น..."
            else
                hud.progText.Text = "ผ่านครบแล้ว"
                hud.fill.Size = UDim2.fromScale(1, 1)
            end
        end)
        task.wait(0.5)
    end
    pcall(function() hud.gui:Destroy() end)
    pcall(function() RunService:Set3dRenderingEnabled(true) end)
end)

---------------------------------------------------------------- กันหลุด AFK
do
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
end

---------------------------------------------------------------- ฟาร์มเสริม: Crest / ราเมง / ไข่สัตว์เลี้ยง / กิลด์ / ร้านเหรียญ
-- Crest  : Func("Crest"):InvokeServer("auto", {ตัวละคร, ระดับเป้าหมาย}) สุ่มทีละครั้ง -> res {hit, out, crest, old, pending}
--          ได้ตามเป้าแต่ตัวนั้นมี Crest อยู่แล้ว -> ("replace") / ไม่เอา -> ("keep")
-- ราเมง  : Func("Ramen"):InvokeServer("cook", เมนู, จำนวน) / ("eat", เมนู, false)
-- ไข่    : Func("Pet"):InvokeServer("hatch" | "beast", จำนวน 1-10)
-- กิลด์  : Func("Guild"):InvokeServer("view" | "checkin" | "claim" | "quest", id | "milestone", id | "openbag")
-- ร้าน   : Func("TokenShop"):InvokeServer("buy", "guild" | "arena", ไอเทม)
local CREST_RARITY = { "ธรรมดา (Common)", "Epic", "Legendary", "Mythic" }
local function charName(key)
    local c = Defs and Defs.Chars and Defs.Chars[key]
    return c and c.name or tostring(key)
end
local function crestRarityOf(id)
    local def = id and Crests and Crests.Defs and Crests.Defs[id]
    return def and def.r or 0
end
local function crestTargets(d)
    local list = {}
    if cfg.crestTeamOnly then
        for _, k in ipairs(d.team or {}) do table.insert(list, k) end
    else
        for _, k in ipairs(d.team or {}) do table.insert(list, k) end
        local inTeam = {}
        for _, k in ipairs(list) do inTeam[k] = true end
        for k, v in pairs(d.owned or {}) do
            if v and not inTeam[k] then table.insert(list, k) end
        end
    end
    return list
end
local function doCrest()
    local d = data()
    if not (d and Crests) then stat.crest = "ยังไม่ได้ข้อมูลผู้เล่น"; return end
    local cost = Crests.RollCost or 1
    local rolls, got = 0, 0
    -- แผนไก่ตัน: ทีมเรียงพลังสูงก่อน • รอบ 1 ทุกตัวให้ได้ Epic (2) • รอบ 2 token เหลือ -> ตัวแรงสุดก่อน หา Mythic (4)
    --   (Crests.Rarities: 1 Common, 2 Epic, 3 Legendary, 4 Mythic, 5 Secret = ได้จาก pity เท่านั้น)
    local plan = {}
    if cfg.crestPlan then
        local team = table.clone(d.team or {})
        table.sort(team, function(a, b) return powerOf(d, a) > powerOf(d, b) end)
        -- ตัวเป้าหมายที่อยู่ในทีม: หา Legendary (3) ให้ก่อน
        -- ตัวเป้าหมายที่มีแล้ว (ในทีมหรือไม่ก็ตาม): หา Legendary (3) ให้ก่อน
        for k in pairs(cfg.sumTargets) do if d.owned and d.owned[k] ~= nil then table.insert(plan, { k, 3 }) end end
        for _, k in ipairs(team) do table.insert(plan, { k, 2 }) end
        for _, k in ipairs(team) do table.insert(plan, { k, 4 }) end
        -- token ยังเหลือ: ไล่หาระดับสูงสุด (Secret) ให้ทีม ตัวแรงสุดก่อน • ใช้ "ROLL UNTIL" แบบฟรี (สุ่มทีละครั้ง นับ pity ไปด้วย)
        --   (ไม่ใช้ INSTANT CREST ROLL เพราะเป็น gamepass)
        local top = #(Crests.Rarities or {})
        if top > 4 then for _, k in ipairs(team) do table.insert(plan, { k, top }) end end
    else
        for _, k in ipairs(crestTargets(d)) do table.insert(plan, { k, cfg.crestRarity }) end
    end
    for _, step in ipairs(plan) do
        local key, want = step[1], step[2]
        if not (alive() and cfg.crestLoop) then break end
        if crestRarityOf(Crests.Of(data() or d, key)) < want then
            while alive() and cfg.crestLoop do
                d = data()
                local tok = d and tonumber(d.crestTokens) or 0
                if tok < cost or tok - cost < cfg.crestKeep then
                    stat.crest = ("Crest token เหลือ %d (เก็บไว้ %d) • สุ่ม %d ครั้ง ได้ %d ตัว"):format(tok, cfg.crestKeep, rolls, got)
                    return
                end
                local r, err = invoke("Crest", "auto", { key, want })
                local res = okOf(r) and r.res
                if not res then stat.crest = "หยุด: " .. msgOf(r, err); return end
                rolls += 1
                if res.hit then
                    if res.pending and res.old then invoke("Crest", "replace") end
                    got += 1
                    local def = Crests.Defs[res.crest]
                    log(("Crest %s -> %s"):format(charName(key), def and def.name or tostring(res.crest)))
                    break
                end
                if res.pending then invoke("Crest", "keep") end
                if res.out then stat.crest = "Crest token หมด"; return end
                stat.crest = ("กำลังสุ่มให้ %s • ครั้งที่ %d"):format(charName(key), rolls)
                task.wait(0.2)
            end
        end
    end
    stat.crest = ("%s สุ่ม %d ครั้ง ได้ตามเป้า %d ตัว"):format(os.date("%H:%M"), rolls, got)
end

-- ราเมง (ดั้ม 14/12): กิน 1 ครั้ง = Ramen.Duration (1 ชม.)  กินเมนูเดิมซ้ำ = บวกเวลา สูงสุด Ramen.MaxTime (5 ชม.)
--   กินเมนูอื่นทับ = เวลาเดิมหาย -> สคริปต์ไม่ทำ    cfg.ramenMeal = nil คือเลือกเมนูเอง
local function ramenNum(fn, d, id)
    local ok, v = pcall(fn, d, id)
    return ok and tonumber(v) or 0
end
local function doRamen()
    local d = data()
    if not (d and Ramen and Ramen.Meals) then stat.ramen = "ยังไม่ได้ข้อมูลผู้เล่น"; return end
    local okM, cur, left = pcall(Ramen.Meal, d)
    if not okM then cur, left = nil, 0 end
    local id = cfg.ramenMeal
    if not id then
        if cur then
            id = cur.id
        else
            for i = #Ramen.Meals, 1, -1 do
                local m = Ramen.Meals[i]
                if ramenNum(Ramen.Food, d, m.id) > 0 or ramenNum(Ramen.MaxCook, d, m.id) > 0 then id = m.id; break end
            end
        end
    end
    if not id then stat.ramen = os.date("%H:%M ") .. "วัตถุดิบยังไม่พอทำเมนูไหนเลย"; return end
    local meal = Ramen.MealById[id]
    local name = meal and meal.name or tostring(id)
    local out = {}
    local n = ramenNum(Ramen.MaxCook, d, id)
    if n > 0 then
        local r, err = invoke("Ramen", "cook", id, n)
        table.insert(out, ("ทำ %s x%d: %s"):format(name, n, msgOf(r, err)))
        task.wait(0.4)
        d = data() or d
    end
    local have = ramenNum(Ramen.Food, d, id)
    local maxT, dur = tonumber(Ramen.MaxTime) or 18000, tonumber(Ramen.Duration) or 3600
    if cur and cur.id ~= id then
        table.insert(out, ("กำลังกิน %s อยู่ (เหลือ %d นาที) รอหมดก่อนค่อยกิน %s"):format(cur.name, math.ceil((left or 0) / 60), name))
    elseif have <= 0 then
        table.insert(out, ("ไม่มี %s ในกระเป๋า"):format(name))
    elseif cur and (left or 0) > maxT - dur then
        table.insert(out, ("เวลาเกือบเต็มแล้ว (%d นาที) มี %s เก็บไว้ %d"):format(math.ceil((left or 0) / 60), name, have))
    else
        local r, err = invoke("Ramen", "eat", id, false)
        if okOf(r) then
            local l = type(r) == "table" and tonumber(r.left) or nil
            table.insert(out, ("กิน %s แล้ว%s"):format(name, l and (" เหลือ %d นาที"):format(math.ceil(l / 60)) or ""))
        else
            table.insert(out, ("กิน %s ไม่ได้: %s"):format(name, msgOf(r, err)))
        end
    end
    stat.ramen = os.date("%H:%M ") .. table.concat(out, " • ")
end

-- ราเมงเช็คทุก 5 วิ (ได้วัตถุดิบเมื่อไหร่ทำ/กินทันที)
task.spawn(function()
    while alive() do
        if cfg.ramenLoop then
            local ok, e = pcall(doRamen)
            if not ok then stat.ramen = "พัง: " .. tostring(e) end
        end
        task.wait(5)
    end
end)

local function doPets()
    local d = data()
    if not (d and Pets and Pets.Eggs) then stat.pet = "ยังไม่ได้ข้อมูลผู้เล่น"; return end
    local out = {}
    for _, kind in ipairs(cfg.petBeast and { "egg", "beast" } or { "egg" }) do
        d = data()
        local okE, have = pcall(Pets.Eggs, d, kind)
        local okR, room = pcall(Pets.Room, d)
        have = okE and tonumber(have) or 0
        room = okR and tonumber(room) or 0
        local n = math.min(have, room, Pets.HatchMany or 10)
        local name = kind == "beast" and "ไข่บีสต์" or "ไข่สัตว์เลี้ยง"
        if have > 0 and room <= 0 then
            table.insert(out, name .. ": ช่องเก็บเต็ม (รวม/ขายในเกมก่อน)")
        elseif n > 0 then
            local r, err = invoke("Pet", kind == "beast" and "beast" or "hatch", n)
            if type(r) == "table" and r.results then
                table.insert(out, ("ฟัก%s %d ฟอง"):format(name, n))
                log(("ฟัก%s %d ฟอง"):format(name, n))
            else
                table.insert(out, name .. ": " .. msgOf(r, err))
            end
            task.wait(1)
        end
    end
    stat.pet = os.date("%H:%M ") .. (#out > 0 and table.concat(out, " • ") or "ไม่มีไข่")
end

local function doGuild()
    local v, err = invoke("Guild", "view")
    if not okOf(v) then stat.guild = "ดูกิลด์ไม่ได้: " .. msgOf(v, err); return end
    local got = {}
    if not v.checked then
        if okOf(invoke("Guild", "checkin")) then table.insert(got, "เช็คอิน") end
        task.wait(0.4)
    end
    if type(v.chest) == "table" and v.chest.claim then
        if okOf(invoke("Guild", "claim")) then table.insert(got, "หีบกิลด์") end
        task.wait(0.4)
    end
    local q = type(v.quests) == "table" and v.quests.list or nil
    for _, it in ipairs(type(q) == "table" and q or {}) do
        if not it.got and (tonumber(it.have) or 0) >= (tonumber(it.goal) or math.huge) then
            if okOf(invoke("Guild", "quest", it.id)) then table.insert(got, "เควส " .. tostring(it.id)) end
            task.wait(0.4)
        end
    end
    for _, it in ipairs(type(v.milestones) == "table" and v.milestones or {}) do
        if not it.got and (tonumber(it.have) or 0) >= (tonumber(it.goal) or math.huge) then
            if okOf(invoke("Guild", "milestone", it.id)) then table.insert(got, "เป้าหมาย " .. tostring(it.id)) end
            task.wait(0.4)
        end
    end
    for _ = 1, 20 do
        if not okOf(invoke("Guild", "openbag")) then break end
        table.insert(got, "ถุงกิลด์")
        task.wait(0.5)
    end
    stat.guild = os.date("%H:%M ") .. (#got > 0 and ("ได้: " .. table.concat(got, ", ")) or "ไม่มีอะไรให้รับ")
end

local SHOP_NAME = { guild = "ร้านกิลด์", arena = "ร้านอารีน่า" }
local ITEM_NAME = {
    ekey = "กุญแจธาตุ", scroll = "ม้วน XP ใหญ่ x5", ore = "แร่ 500", crest = "Crest token",
    egg = "ไข่สัตว์เลี้ยง", bag = "ถุงกิลด์", mtoken = "Mythic token", gems = "เพชร 1,000",
}
local function doShop()
    local function shopWeek()
        local ok, w = pcall(function() return Guild.Week(Meta.Day(Tavern.Now())) end)
        return ok and w or nil
    end
    local d = data()
    if not (d and TokenShop and TokenShop.Shops) then stat.shop = "ยังไม่ได้ข้อมูลผู้เล่น"; return end
    local bought = {}
    for _, shopId in ipairs({ "guild", "arena" }) do
        local shop = TokenShop.Shops[shopId]
        for _, it in ipairs(shop and shop.items or {}) do
            if cfg.shopBuy[shopId .. "." .. it.id] then
                local n = 0
                for _ = 1, it.max or 1 do
                    d = data()
                    local w = shopWeek(d)
                    if w then
                        local okL, left = pcall(TokenShop.Left, d, shopId, it.id, w, d.day)
                        if okL and (tonumber(left) or 0) <= 0 then break end
                    end
                    local okC, coins = pcall(TokenShop.Coins, d, shopId)
                    if okC and (tonumber(coins) or 0) < (it.price or 0) then break end
                    if not okOf(invoke("TokenShop", "buy", shopId, it.id)) then break end
                    n += 1
                    task.wait(0.5)
                end
                if n > 0 then table.insert(bought, ("%s x%d"):format(ITEM_NAME[it.id] or it.id, n)) end
            end
        end
    end
    stat.shop = os.date("%H:%M ") .. (#bought > 0 and ("ซื้อ: " .. table.concat(bought, ", ")) or "ไม่มีอะไรซื้อได้")
end

-- ฟังก์ชันเสริม (ดั้ม 14/12) รวมไว้ในตาราง X ไม่ให้ตัวแปรระดับบนเกิน 200
--   ย่อยเกียร์ : Func("Gear"):InvokeServer("salvagemany", {ชิ้น...})
--   สัตว์เลี้ยง : Func("Pet"):InvokeServer("equip", ตัว) / ("fuse", ตัวที่เก็บ, ตัวที่ใช้รวม)  (Pets.Fodder เลือกตัวที่แย่สุดให้)
--   บอสกิลด์   : view.boss {tries, dead, claim} -> Guild("bossstart") / ("bossclaim") / ("bossquit")
local X = {}
-- ตีเหล็ก (ดั้ม 14/12): ทุกอย่างผ่าน Func("Gear")
--   คราฟต์: ("craft", ชิ้น) ใช้เศษแผนที่ Meta.CraftFrags[ระดับ] (Legendary = 150) ของแผนที่นั้น • Equip.ByMap[แผนที่][4] = ชิ้นทองของแผนที่
--           ต้องผ่านแผนที่นั้นแล้ว (Meta.MapReached) • Mythic คราฟต์ไม่ได้ • ชิ้นบอสคราฟต์ไม่ได้
--   Reforge: ("reforge", เกียร์) ใช้แร่ Meta.ReforgeOre[ระดับ] (ทอง = 50) สุ่มค่า % ใหม่ -> data.smithPending.s -> ("take") / ("keep")
function X.smithCraft()
    local d = data()
    if not (d and Meta and Meta.CraftCostOf and Meta.Frags and Meta.MapReached and Equip and Equip.ByMap and Equip.MapOrder) then
        stat.smith = "ยังไม่ได้ข้อมูลตีเหล็ก"; return
    end
    local owned = {}
    for _, g in pairs(d.gear or {}) do if type(g) == "table" and g.t then owned[g.t] = (owned[g.t] or 0) + 1 end end
    local made = 0
    for _, map in ipairs(Equip.MapOrder) do
        local okR, reached = pcall(Meta.MapReached, d, map)
        local list = okR and reached and Equip.ByMap[map] and Equip.ByMap[map][4]
        if type(list) == "table" and #list > 0 then
            for _ = 1, 10 do
                if not (alive() and cfg.smithCraft) then return end
                d = data() or d
                -- ชิ้นที่มีน้อยสุดก่อน (ทีมจะได้ทองหลายแบบ)
                local pick
                for _, key in ipairs(list) do if not pick or (owned[key] or 0) < (owned[pick] or 0) then pick = key end end
                local okC, cost = pcall(Meta.CraftCostOf, pick)
                local okF, have = pcall(Meta.Frags, d, map)
                if not (okC and type(cost) == "table" and okF and (tonumber(have) or 0) >= (tonumber(cost.frags) or math.huge)) then break end
                local r, err = invoke("Gear", "craft", pick)
                if not okOf(r) then stat.smith = "คราฟต์ไม่ได้: " .. msgOf(r, err); break end
                made += 1
                owned[pick] = (owned[pick] or 0) + 1
                task.wait(0.5)
            end
        end
    end
    if made > 0 then stat.smith = ("%s คราฟต์เกียร์ทอง %d ชิ้น"):format(os.date("%H:%M"), made); log(stat.smith) end
end
function X.reforge()
    local d = data()
    if not (d and type(d.gear) == "table" and Meta and Meta.ReforgeCostOf) then return end
    local function q(g) local v = 0; pcall(function() v = Equip.Quality(g) end); return tonumber(v) or 0 end
    -- ค้างผลจากรอบก่อน: ตัดสินใจก่อน
    local function decide()
        local dd = data() or d
        local pend = dd.smithPending
        if type(pend) ~= "table" or not pend.id then return end
        local g = dd.gear[pend.id]
        if not g then invoke("Gear", "keep"); return end
        local newQ = q({ t = g.t, r = g.r, l = g.l, s = pend.s })
        local better = newQ > q(g)
        invoke("Gear", better and "take" or "keep")
        return better, newQ
    end
    decide()
    -- เกียร์ทองที่ทีมใส่อยู่ % ยังไม่ถึง S (90%) -> Reforge ด้วยแร่ (เก็บแร่ไว้ตามที่ตั้ง)
    local worn = {}
    for _, key in ipairs(d.team or {}) do
        for _, gid in ipairs(d.equip and d.equip[key] or {}) do if gid ~= "" then worn[gid] = true end end
    end
    local n, up = 0, 0
    for gid in pairs(worn) do
        for _ = 1, 15 do
            if not (alive() and cfg.reforgeLoop) then return end
            d = data() or d
            local g = d.gear[gid]
            if not (g and (tonumber(g.r) or 0) >= 4 and q(g) < 0.9) then break end
            local okC, cost = pcall(Meta.ReforgeCostOf, g)
            local need = okC and type(cost) == "table" and tonumber(cost.ore) or 50
            if (tonumber(d.ore) or 0) - need < cfg.oreKeep then stat.smith = ("แร่เหลือ %d (เก็บไว้ %d) -> หยุด Reforge"):format(tonumber(d.ore) or 0, cfg.oreKeep); return end
            local r, err = invoke("Gear", "reforge", gid)
            if not okOf(r) then stat.smith = "Reforge ไม่ได้: " .. msgOf(r, err); break end
            n += 1
            local t = os.clock() + 3
            repeat task.wait(0.2) until (data() and data().smithPending) or os.clock() > t
            local better = decide()
            if better then up += 1 end
            task.wait(0.3)
        end
    end
    -- ชนิดที่ไม่มีชิ้น A ขึ้นไปเลย (มีแต่ B/C/D) = ไม่มีชิ้นหลักให้ตีบวก ของเลยกองเต็มกระเป๋า
    --   -> Reforge ชิ้นที่ดีสุดของชนิดนั้นด้วยแร่จนได้ A ขึ้นไป (>= 70%) แล้วระบบตีบวกใช้เป็นชิ้นหลักกินชิ้นที่เหลือของชนิดนั้น
    d = data() or d
    local best = {}
    for gid, g in pairs(d.gear or {}) do
        if type(g) == "table" and g.t and (tonumber(g.r) or 0) >= 4 and not (d.smithPending and d.smithPending.id == gid) then
            local qq = q(g)
            if not best[g.t] or qq > best[g.t].q then best[g.t] = { id = gid, q = qq } end
        end
    end
    local madeA = 0
    for _, b in pairs(best) do
        if b.q < 0.7 then
            for _ = 1, 40 do
                if not (alive() and cfg.reforgeLoop) then return end
                d = data() or d
                local g = d.gear[b.id]
                if not g or q(g) >= 0.7 then break end
                local okC, cost = pcall(Meta.ReforgeCostOf, g)
                local need = okC and type(cost) == "table" and tonumber(cost.ore) or 50
                if (tonumber(d.ore) or 0) - need < cfg.oreKeep then stat.smith = ("แร่เหลือ %d (เก็บไว้ %d) -> หยุด Reforge"):format(tonumber(d.ore) or 0, cfg.oreKeep); return end
                local r, err = invoke("Gear", "reforge", b.id)
                if not okOf(r) then stat.smith = "Reforge ไม่ได้: " .. msgOf(r, err); break end
                n += 1
                local t = os.clock() + 3
                repeat task.wait(0.2) until (data() and data().smithPending) or os.clock() > t
                if decide() then up += 1 end
                task.wait(0.3)
            end
            local g = (data() or d).gear[b.id]
            if g and q(g) >= 0.7 then madeA += 1; log(("Reforge จนได้เกรด A ขึ้นไป: %s (%d%%) -> ใช้เป็นชิ้นหลักตีบวก"):format(tostring(g.t), math.floor(q(g) * 100))) end
        end
    end
    if n > 0 then stat.smith = ("%s Reforge %d ครั้ง • %% ดีขึ้น %d ครั้ง • ได้ชิ้น A ใหม่ %d ชนิด"):format(os.date("%H:%M"), n, up, madeA); log(stat.smith) end
end
-- เหรียญปลุกพลัง (ดั้ม 14/12): Defs.AwakenReq(ตัว).medal = จำนวนที่ต้องใช้ • data.medals[ตัว] = ที่มี
--   ตัว Mythic ทั่วไป: คราฟต์ด้วยแร่ Defs.MedalCraftCost (650) = Func("Evolve"):InvokeServer(ตัว, "craftmedal")
--   ตัวที่ผูกกับบอส Raid: Raid.MedalBoss(ตัว) -> ตีบอสนั้นชนะ = ได้เหรียญแน่นอน (MedalChance 1)
function X.medalCheck()
    local d = data()
    if not (d and Defs and Defs.AwakenReq) then return nil end
    local keys = {}
    for k in pairs(cfg.sumTargets) do table.insert(keys, k) end
    for _, pair in ipairs(cfg.teamPairs or {}) do for _, k in ipairs(pair) do table.insert(keys, k) end end
    for _, key in ipairs(keys) do
        if d.owned and d.owned[key] ~= nil and not (d.evo and d.evo[key]) then
            local okR, req = pcall(Defs.AwakenReq, key)
            local need = okR and type(req) == "table" and tonumber(req.medal) or 0
            if need > 0 and (tonumber(d.medals and d.medals[key]) or 0) < need then
                local okC, cost = pcall(Defs.MedalCraftCost, key)
                cost = okC and tonumber(cost) or nil
                if cost then
                    if (tonumber(d.ore) or 0) >= cost then
                        local r, err = invoke("Evolve", key, "craftmedal")
                        log(("คราฟต์เหรียญปลุกพลัง %s (%d แร่): %s"):format(nameOf(key), cost, msgOf(r, err)))
                        task.wait(0.5)
                    end
                else
                    local okB, boss = pcall(function() return Raid.MedalBoss(key) end)
                    if okB and boss then return boss, key end
                end
            end
        end
    end
    return nil
end
ktState.medalCheck = function() return X.medalCheck() end
-- ล็อกเกียร์ระดับสูงสุด (Mythic / Limited / Secret = gear.r >= 5 สีรุ้ง) ให้เอง กันโดนย่อย / ใช้เป็นวัตถุดิบ
--   Func("Gear"):InvokeServer("lock", เกียร์, true)
function X.gearLock()
    local d = data()
    if not (d and type(d.gear) == "table") then return end
    local n = 0
    for gid, g in pairs(d.gear) do
        if type(g) == "table" and (tonumber(g.r) or 0) >= 5 and not g.lk then
            if okOf(invoke("Gear", "lock", gid, true)) then
                n += 1
                log("ล็อกเกียร์ระดับสูงสุด: " .. tostring((pcall(Meta.GearName, g)) and Meta.GearName(g) or gid))
                task.wait(0.3)
            end
        end
    end
    if n > 0 then stat.gearLock = ("%s ล็อกเกียร์สีรุ้ง %d ชิ้น"):format(os.date("%H:%M"), n) end
end
-- ตีบวกชิ้นหลักของแต่ละชนิด (ไม่ต้องใส่อยู่): เกียร์ Legendary ขึ้นไป แยกตามชนิด (g.t)
--   ชิ้นหลัก = เกรด A ขึ้นไปที่ดีสุด (% สูง + เลเวลที่ตีไว้แล้ว)  -> +1..+5 ใช้แร่  -> +6..+10 กินชิ้นซ้ำชนิดเดียวกันเกรด B/C/D
--   ไม่กินชิ้น A / S / X, ชิ้นที่ล็อก, ชิ้นที่มีคนใส่ (Meta.BreakDupes กรองล็อก/ใส่อยู่ให้แล้ว)
function X.gearStack()
    local d = data()
    if not (d and type(d.gear) == "table" and Meta and Meta.BreakDupes and Meta.BreakStep) then stat.gearStack = "ยังไม่ได้ข้อมูลเกียร์"; return end
    local function q(g) local v = 0; pcall(function() v = Equip.Quality(g) end); return tonumber(v) or 0 end
    -- แต่ละชนิดเอาชิ้นดีสุดได้หลายชิ้น (เท่าจำนวนตัวในทีม) ทุกตัวในทีมจะได้ใส่ทองที่ตีบวกแล้ว
    local byType = {}
    for gid, g in pairs(d.gear) do
        if type(g) == "table" and (tonumber(g.r) or 0) >= 4 and q(g) >= 0.7 then
            byType[g.t] = byType[g.t] or {}
            table.insert(byType[g.t], { id = gid, s = q(g) * 100 + (tonumber(g.l) or 0) * 3 })
        end
    end
    local mains, inMain = {}, {}
    -- ชิ้นที่ทีมใส่อยู่ (ทองขึ้นไป) = ชิ้นหลักเสมอ -> ตีให้ถึง +10 ก่อน
    for _, key in ipairs(d.team or {}) do
        for _, gid in ipairs(d.equip and d.equip[key] or {}) do
            local g = gid ~= "" and d.gear[gid]
            if g and (tonumber(g.r) or 0) >= 4 and not inMain[gid] then
                inMain[gid] = true
                table.insert(mains, { id = gid, s = 1000 + q(g) * 100 })
            end
        end
    end
    -- ทุกชิ้นเกรด A ขึ้นไป (A / S / X) = ชิ้นหลัก: +1..+5 ด้วยเพชรก่อน แล้วกินชิ้นซ้ำต่ำกว่า A (B/C/D) ชนิดเดียวกันขึ้น +10
    for _, list in pairs(byType) do
        for _, it in ipairs(list) do
            if not inMain[it.id] then inMain[it.id] = true; table.insert(mains, it) end
        end
    end
    X.gearMains = inMain
    table.sort(mains, function(a, b) return a.s > b.s end)
    local ups, eats = 0, 0
    local cap = (Meta and Meta.GearMaxLevel) or 5
    for _, b in ipairs(mains) do
        local gid = b.id
        for _ = 1, cap do
            if not (alive() and cfg.gearStack) then return end
            local g = (data() or d).gear[gid]
            if not g or (tonumber(g.l) or 0) >= cap then break end
            if not okOf(invoke("Gear", "upgrade", gid)) then break end
            ups += 1
            task.wait(0.12)
        end
        for _ = 1, 5 do
            if not (alive() and cfg.gearStack) then return end
            d = data() or d
            local g = d.gear[gid]
            if not (g and Meta.BreakStep(g)) then break end
            local pick
            for _, cid in ipairs(Meta.BreakDupes(d, gid)) do
                local c = d.gear[cid]
                -- วัตถุดิบ: ต่ำกว่า A (B/C/D) • เปิด "กินชิ้น A" = เกรด A ด้วย (เก็บแค่ S / X) • ไม่กินชิ้นดีกว่าชิ้นหลัก
                local cq = q(c)
                if c and not inMain[cid] and cq < 0.7 and cq <= q(g) then pick = cid; break end
            end
            if not pick then break end
            if not okOf(invoke("Gear", "limit", gid, { pick })) then break end
            eats += 1
            task.wait(0.25)
        end
    end
    stat.eatsTotal = (stat.eatsTotal or 0) + eats
    stat.gearStack = ("%s ตีบวกชิ้นหลัก: อัป %d ครั้ง • กินชิ้นซ้ำ %d ชิ้น"):format(os.date("%H:%M"), ups, eats)
    if ups + eats > 0 then log(stat.gearStack) end
end
-- ขายสัตว์เลี้ยง (ดั้ม 14/12): Func("Pet"):InvokeServer("sellmany", {ไอดี...})  ระดับ Pets.Defs[k].rarity: 1 Rare, 2 Epic, 3 Legendary, 4 Mythic ...
--   ขายเฉพาะ Epic ลงไป • ไม่ขายตัวที่ใส่อยู่ / ล็อก / Shiny
function X.petSell()
    local d = data()
    if not (d and type(d.petBag) == "table" and Pets and Pets.Defs) then stat.petSell = "ยังไม่ได้ข้อมูลสัตว์เลี้ยง"; return end
    local ids = {}
    for id, v in pairs(d.petBag) do
        local def = type(v) == "table" and Pets.Defs[v.k]
        local rar = def and tonumber(def.rarity) or 99
        if rar <= 2 and id ~= d.petId and not v.lk and v.sh == nil then
            table.insert(ids, id)
            if #ids >= 50 then break end
        end
    end
    if #ids == 0 then stat.petSell = os.date("%H:%M ") .. "ไม่มี Epic ลงไปให้ขาย"; return end
    local r, err = invoke("Pet", "sellmany", ids)
    if type(r) == "table" and (r.ok or r.sold) then
        stat.petSell = ("%s ขาย %s ตัว +%s เพชร"):format(os.date("%H:%M"), tostring(r.sold or #ids), tostring(r.gems or 0))
        log("ขายสัตว์เลี้ยง: " .. stat.petSell)
    else
        stat.petSell = "ขายไม่ได้: " .. msgOf(r, err)
    end
end
function X.salvage()
    local d = data()
    if not (d and type(d.gear) == "table") then stat.salvage = "ยังไม่ได้ข้อมูลเกียร์"; return end
    local keepType = {}
    for _, key in ipairs(d.team or {}) do
        for _, gid in ipairs(d.equip and d.equip[key] or {}) do
            local g = gid ~= "" and d.gear[gid]
            if g then keepType[g.t] = true end
        end
    end
    local ids = {}
    for gid, g in pairs(d.gear) do
        local worn = false
        pcall(function() worn = Meta.Wearer(d, gid) and true or false end)
        local q = 0
        pcall(function() q = Equip.Quality(g) end)
        local r = tonumber(g.r) or 0
        local free = not worn and not g.lk and not (d.smithPending and d.smithPending.id == gid)
        -- Common / Rare (ต่ำกว่า Epic): ย่อยทิ้งหมดทุกเกรด (S / X ด้วย) เปลืองช่อง • เก็บไว้แค่ที่ใส่อยู่ / ล็อก
        -- Epic (สีม่วง): ของทองดีกว่าแล้ว ย่อยหมดทุกเกรด เก็บแค่ที่ใส่อยู่ / ล็อก (กันกระเป๋าเต็ม)
        if (cfg.salvageCommon and free and r <= 2) or (cfg.salvageEpic and free and r == 3)
            or (free and not keepType[g.t] and r < cfg.salvageBelow and not (cfg.salvageKeepA and q >= 0.7)
            and q < 0.999) then -- Epic ขึ้นไป: เกรด X (100%) ไม่ย่อยเด็ดขาด
            table.insert(ids, gid)
            if #ids >= 50 then break end
        end
    end
    -- ทองส่วนเกิน: เกรด A ลงไป ที่ไม่ใช่ชิ้นหลัก • เก็บไว้เท่าที่ชิ้นหลักชนิดเดียวกันยังต้องใช้ตีบวกให้ถึง +10 ที่เหลือย่อย
    if cfg.salvageGoldSurplus and X.gearMains and #ids < 50 then
        local need, pool = {}, {}
        for gid in pairs(X.gearMains) do
            local g = d.gear[gid]
            if g then need[g.t] = (need[g.t] or 0) + math.max(0, 10 - math.max(5, tonumber(g.l) or 0)) end
        end
        for gid, g in pairs(d.gear) do
            local worn = false
            pcall(function() worn = Meta.Wearer(d, gid) and true or false end)
            local q = 0
            pcall(function() q = Equip.Quality(g) end)
            if (tonumber(g.r) or 0) == 4 and q < 0.9 and not X.gearMains[gid] and not worn and not g.lk
                and not (d.smithPending and d.smithPending.id == gid) then
                pool[g.t] = pool[g.t] or {}
                table.insert(pool[g.t], { id = gid, q = q })
            end
        end
        for t, list in pairs(pool) do
            table.sort(list, function(a, b) return a.q < b.q end) -- ชิ้นแย่สุดเก็บไว้เป็นวัตถุดิบก่อน
            for i = (need[t] or 0) + 1, #list do
                table.insert(ids, list[i].id)
                if #ids >= 50 then break end
            end
            if #ids >= 50 then break end
        end
    end
    if #ids == 0 then stat.salvage = os.date("%H:%M ") .. "ไม่มีเกียร์ให้ย่อย"; return end
    local r, err = invoke("Gear", "salvagemany", ids)
    if okOf(r) then
        local ex = type(r) == "table" and r.extra or {}
        stat.salvage = ("%s ย่อย %d ชิ้น +%s แร่ +%s เพชร"):format(os.date("%H:%M"), tonumber(ex.n) or #ids, tostring(ex.ore or 0), tostring(ex.gems or 0))
        log(stat.salvage)
    else
        stat.salvage = "ย่อยไม่ได้: " .. msgOf(r, err)
    end
end
function X.petScore(v)
    local def = Pets.Defs and Pets.Defs[v.k]
    local q = 0
    pcall(function() q = Pets.Quality(v.k, v.s) end)
    return (def and def.rarity or 0) * 1000 + (v.sh ~= nil and 500 or 0) + (v.st or 0) * 100 + q * 10
end
function X.pets()
    local d = data()
    if not (d and type(d.petBag) == "table" and Pets) then stat.petBest = "ยังไม่ได้ข้อมูลสัตว์เลี้ยง"; return end
    local fused = 0
    -- รวมตัวซ้ำ: ชนิดเดียวกัน เก็บตัวที่ดีสุด (ตัวที่ใช้อยู่ก่อน) รวมเฉพาะตัวที่ไม่ใช่ Shiny / ไม่มีดาว / ไม่ใช่เกรด S / ไม่ล็อก
    local best = {}
    for id, v in pairs(d.petBag) do
        local b = best[v.k]
        if not b or id == d.petId or (b ~= d.petId and X.petScore(v) > X.petScore(d.petBag[b])) then best[v.k] = id end
    end
    for _, keep in pairs(best) do
        local skip = {}
        for _ = 1, 10 do
            d = data()
            local kv = d.petBag[keep]
            if not kv or (kv.st or 0) >= (Pets.MaxStars or 5) then break end
            local ok, f = pcall(Pets.Fodder, d, keep, skip)
            if not ok or not f then break end
            local fv = d.petBag[f]
            local grade = "?"
            pcall(function() grade = Pets.Grade(fv.k, fv.s).id end)
            -- Pets.Rarities: 1 Rare, 2 Epic, 3 Legendary, 4 Mythic, 5 Secret, 6 Divine
            -- Mythic ขึ้นไป ห้ามใช้ • Legendary ใช้เกรด A ลงไปได้ • ที่เหลือใช้ได้แค่ต่ำกว่า A (B / C / D)
            local rar = Pets.Defs and Pets.Defs[fv.k] and Pets.Defs[fv.k].rarity or 99
            local gradeOk = grade == "B" or grade == "C" or grade == "D" or (rar == 3 and grade == "A")
            if fv.sh ~= nil or (fv.st or 0) > 0 or fv.lk or rar >= 4 or not gradeOk then
                skip[f] = true
            else
                local r = invoke("Pet", "fuse", keep, f)
                if not okOf(r) then break end
                fused += 1
                task.wait(0.5)
            end
        end
    end
    -- ใส่ตัวที่ดีที่สุด
    d = data()
    local top, topS
    for id, v in pairs(d.petBag or {}) do
        local sc = X.petScore(v)
        if not topS or sc > topS then top, topS = id, sc end
    end
    local changed = false
    if top and top ~= d.petId then changed = okOf(invoke("Pet", "equip", top)) end
    stat.petBest = ("%s รวมตัวซ้ำ %d ครั้ง%s"):format(os.date("%H:%M"), fused, changed and " • เปลี่ยนสัตว์เลี้ยงเป็นตัวที่ดีสุด" or "")
    if fused > 0 or changed then log(stat.petBest) end
end
function X.guildBoss()
    local v, err = invoke("Guild", "view")
    local b = okOf(v) and type(v.boss) == "table" and v.boss
    if not b then stat.guildBoss = "ดูบอสกิลด์ไม่ได้: " .. msgOf(v, err); return end
    if b.dead then
        if b.claim then
            local r = invoke("Guild", "bossclaim")
            stat.guildBoss = "บอสกิลด์ตายแล้ว รับของ: " .. msgOf(r)
        else
            stat.guildBoss = "บอสกิลด์ตายแล้ว ไม่มีของค้าง"
        end
        return
    end
    if (tonumber(b.tries) or 0) <= 0 then stat.guildBoss = "สิทธิ์ตีบอสกิลด์หมดแล้ววันนี้"; return end
    if busyWhere() then return end
    invoke("Guild", "bossquit")
    task.wait(0.5)
    local r, e = invoke("Guild", "bossstart")
    stat.guildBoss = ("ตีบอสกิลด์ (เหลือ %d ครั้ง): %s"):format(math.max(0, (tonumber(b.tries) or 1) - 1), msgOf(r, e))
    if okOf(r) then lock("บอสกิลด์", 90) end
end
-- แจ้งเตือน Discord: ส่งรายงานจอนี้ไปที่ Webhook (ใช้ request ของตัวรัน)
--   ลิงก์ Webhook เก็บแยกไว้ที่ APL/webhook.txt ด้วย -> ใส่ที่ตัวหลักครั้งเดียว ทุกจอ (รวมจอจาก Roblox Manager) ใช้ลิงก์เดียวกัน
X.wh = { base = nil, last = nil, startAt = os.clock() }
function X.whUrl()
    local url = tostring(kt.webhook or "")
    if url == "" then
        pcall(function() if isfile and isfile("APL/webhook.txt") then url = tostring(readfile("APL/webhook.txt")) end end)
    end
    url = url:gsub("%s", "")
    if url:match("^https://discord%.com/api/webhooks/") or url:match("^https://discordapp%.com/api/webhooks/") then return url end
    return nil
end
function X.whSnap(d)
    local sn = { gems = tonumber(d.gems) or 0, level = tonumber(d.level) or 0, xp = tonumber(d.xp) or 0, power = 0,
        owned = {}, gear = 0, gearR = {}, pets = 0, scrolls = 0, at = os.clock() }
    pcall(function() sn.power = Meta.TeamPower(d) end)
    for k, v in pairs(d.owned or {}) do sn.owned[k] = tonumber(v) or 1 end
    for _, g in pairs(d.gear or {}) do
        sn.gear += 1
        local r = tonumber(type(g) == "table" and g.r) or 0
        sn.gearR[r] = (sn.gearR[r] or 0) + 1
    end
    for _ in pairs(d.petBag or {}) do sn.pets += 1 end
    for _, c in pairs(d.scrolls or {}) do sn.scrolls += tonumber(c) or 0 end
    return sn
end
task.spawn(function()
    for _ = 1, 60 do
        local d = data()
        if d then X.wh.base = X.whSnap(d); X.wh.last = X.wh.base; return end
        task.wait(2)
    end
end)
function X.webhook(test, alert)
    local url = X.whUrl()
    if not url then stat.webhook = "ยังไม่ได้ใส่ลิงก์ Webhook ของ Discord"; return end
    local req = (typeof(request) == "function" and request) or (typeof(http_request) == "function" and http_request)
        or (typeof(syn) == "table" and syn.request) or nil
    if not req then stat.webhook = "ตัวรันนี้ส่งข้อมูลออกไม่ได้ (ไม่มี request)"; return end
    local d = data()
    local function sg(n) n = tonumber(n) or 0; return (n >= 0 and "+" or "") .. fmt(n) end
    local desc, fields, color = {}, {}, 0x22C55E
    local function field(name, value) table.insert(fields, { name = name, value = (value ~= "" and value) or "-", inline = false }) end

    local up = os.clock() - X.wh.startAt
    if alert then
        color = 0xEF4444
        table.insert(desc, "🔴 **" .. alert .. "**")
    elseif kt.on then
        table.insert(desc, "🟢 **ไก่ตันทำงานอยู่** • " .. tostring(ktState.doing))
    else
        color = 0xF59E0B
        table.insert(desc, "🟡 สคริปต์ทำงานอยู่ (ไก่ตันปิด)")
    end
    table.insert(desc, ("⏱ รันมาแล้ว %s • อยู่ที่: %s"):format(fmtTime(up), tostring(busyWhere() or "หน้าหลัก / Infinite")))

    if d then
        local now, base, last = X.whSnap(d), X.wh.base, X.wh.last
        base = base or now; last = last or now
        local hrs = math.max(up / 3600, 1 / 60)
        field("💎 เพชร", ("%s\nตั้งแต่เริ่ม %s (≈%s/ชม.) • รอบนี้ %s"):format(fmt(now.gems), sg(now.gems - base.gems),
            fmt(math.floor((now.gems - base.gems) / hrs)), sg(now.gems - last.gems)))
        field("⭐ เลเวล / พลังทีม", ("เลเวล %d (%s) • XP %s\nพลังทีม %s (%s)"):format(now.level, sg(now.level - base.level),
            fmt(now.xp), fmt(now.power), sg(now.power - base.power)))
        -- ของใหม่ตั้งแต่รายงานที่แล้ว
        local newUnits = {}
        for k, c in pairs(now.owned) do
            local before = last.owned[k] or 0
            if c > before then table.insert(newUnits, nameOf(k) .. (before == 0 and " (ใหม่)" or (" ★%d"):format(c))) end
        end
        local gearNew = {}
        for r, c in pairs(now.gearR) do
            local diff = c - (last.gearR[r] or 0)
            if diff > 0 then table.insert(gearNew, ("R%d +%d"):format(r, diff)) end
        end
        table.sort(gearNew)
        local got = {}
        if #newUnits > 0 then table.insert(got, "ตัวละคร: " .. table.concat(newUnits, ", ")) end
        table.insert(got, ("เกียร์: %d ชิ้น (%s)%s"):format(now.gear, sg(now.gear - last.gear), #gearNew > 0 and (" • ได้ " .. table.concat(gearNew, " ")) or ""))
        table.insert(got, ("สัตว์เลี้ยง: %d (%s) • ม้วน XP: %s (%s)"):format(now.pets, sg(now.pets - last.pets), fmt(now.scrolls), sg(now.scrolls - last.scrolls)))
        local units = 0
        for _ in pairs(now.owned) do units += 1 end
        table.insert(got, ("ตัวละครทั้งหมด %d ตัว (%s ตั้งแต่เริ่ม)"):format(units, sg(units - (function() local n = 0 for _ in pairs(base.owned) do n += 1 end return n end)())))
        field("🎁 ได้อะไรบ้าง (ตั้งแต่รายงานที่แล้ว)", table.concat(got, "\n"))
        -- ความคืบหน้า Story
        pcall(function()
            local dd, n = Story.Continue(d)
            if n then field("📖 Story", ("ถึง %s %s (%d/%d)"):format(diffName(dd), stageCode(n), n, tonumber(Story.Count) or 0)) end
        end)
        -- ไม่มีอะไรขยับเลยตั้งแต่รอบที่แล้ว = อาจค้าง
        if not test and not alert and last ~= base and now.gems == last.gems and now.xp == last.xp and now.level == last.level
            and now.gear == last.gear and stat.rolls == (X.wh.lastRolls or stat.rolls) then
            color = 0xF59E0B
            table.insert(desc, "⚠ **ไม่มีอะไรเปลี่ยนเลยตั้งแต่รายงานที่แล้ว** อาจค้างอยู่ ลองเช็คจอนี้")
        end
        if not test then X.wh.last = now; X.wh.lastRolls = stat.rolls end
    else
        table.insert(desc, "⚠ ยังอ่านข้อมูลผู้เล่นไม่ได้")
    end

    local loseRaid = math.max(0, (stat.raidRuns or 0) - (stat.raidWin or 0))
    field("⚔️ ชนะ / แพ้", table.concat({
        ("Story: ชนะ %d • แพ้ %d (เล่น %d รอบ)"):format(stat.storyWin or 0, stat.storyLose or 0, stat.storyRuns or 0),
        ("Raid: ชนะ %d • แพ้ %d (แพ้ติด %d)"):format(stat.raidWin or 0, loseRaid, stat.raidLoseStreak or 0),
        ("Boss Rush: ผ่านบอส %d ตัว • บอสลับ: สู้ %d / เจอ %d"):format(stat.rushCont or 0, stat.secretFought or 0, stat.secretSeen or 0),
    }, "\n"))
    field("📋 สถานะล่าสุด", table.concat({
        "Raid: " .. tostring(stat.raid), "Rush: " .. tostring(stat.rush), "สุ่ม: " .. tostring(stat.summon) .. (" (สุ่มไป %d ครั้ง)"):format(stat.rolls or 0),
        "เกียร์: " .. tostring(ktState.gear or stat.gear), "รางวัล: รับไป " .. tostring(stat.claims or 0) .. " ครั้ง",
    }, "\n"))
    if ktState.raid then field("🗺 แผน Raid", tostring(ktState.raid)) end
    if cfg.sumTarget and d then pcall(function() local _, why = SUMT.pick(d); field("🎯 ตัวเป้าหมาย", tostring(why)) end) end

    for _, f in ipairs(fields) do if #f.value > 1000 then f.value = f.value:sub(1, 1000) .. "…" end end
    local body = { username = "APL", embeds = { {
        title = ("%s (@%s)%s"):format(tostring(LocalPlayer.DisplayName), tostring(LocalPlayer.Name), test and " • ทดสอบ" or ""),
        description = table.concat(desc, "\n"), color = color, fields = fields,
        footer = { text = "Anime Pixel Legends " .. VERSION .. " • " .. os.date("%d/%m %H:%M") },
    } } }
    local ok, res = pcall(req, { Url = url, Method = "POST", Headers = { ["Content-Type"] = "application/json" },
        Body = HttpService:JSONEncode(body) })
    local code = ok and type(res) == "table" and (res.StatusCode or res.Status) or nil
    stat.webhook = ok and ("%s ส่งแล้ว (%s)"):format(os.date("%H:%M"), tostring(code or "?")) or ("ส่งไม่ได้: " .. tostring(res))
end
task.spawn(function()
    task.wait(30)
    if X.whUrl() and (kt.webhookOn or env.RM_LOADER_RUNNING) then pcall(X.webhook, false) end -- รายงานแรกตอนเริ่ม = รู้ว่าจอนี้รันติด
    while alive() do
        task.wait(math.max(5, tonumber(kt.webhookEvery) or 30) * 60)
        if kt.webhookOn or (env.RM_LOADER_RUNNING and X.whUrl()) then pcall(X.webhook, false) end
    end
end)
-- หลุดจากเกม / โดนเตะ -> แจ้งทันที
pcall(function()
    game:GetService("GuiService").ErrorMessageChanged:Connect(function(msg)
        if not alive() or X.wh.kicked or tostring(msg) == "" then return end
        X.wh.kicked = true
        if kt.webhookOn or (env.RM_LOADER_RUNNING and X.whUrl()) then pcall(X.webhook, false, "หลุดจากเกม: " .. tostring(msg)) end
    end)
end)


task.spawn(function()
    local nextRun = {}
    local jobs = {
        { "gearLockTop", function() X.gearLock() end }, { "gearStack", function() X.gearStack() end }, { "salvageLoop", function() X.salvage() end },
        { "smithCraft", function() X.smithCraft() end }, { "reforgeLoop", function() X.reforge() end }, { "crestLoop", doCrest }, { "petSell", function() X.petSell() end }, { "petLoop", doPets },
        { "guildLoop", doGuild }, { "shopLoop", doShop },
        { "petBest", function() X.pets() end }, { "guildBoss", function() X.guildBoss() end },
    }
    while alive() do
        for _, j in ipairs(jobs) do
            local k, fn = j[1], j[2]
            if cfg[k] and os.clock() >= (nextRun[k] or 0) then
                nextRun[k] = os.clock() + cfg.extraEvery
                local ok, e = pcall(fn)
                if not ok then log(k .. " พัง: " .. tostring(e)) end
            end
        end
        task.wait(1)
    end
end)

---------------------------------------------------------------- Bond + Skill Tree (ไก่ตันทำให้เอง)
-- Bond (ดั้ม 14/12 Shared.Bond): XP สะสมเข้าตัวที่ focus ไว้ (data.bondOn) -> ถึงขั้นเซิร์ฟให้รางวัลเอง (เพชร / โทเค็น / ไข่ / ม้วน XP)
--   ขั้น 5 = HP/ATK +5% • ขั้น 10 = HP/ATK +10% พลังงาน +3% (ถาวรของตัวนั้น นับในพลังทีม)
--   ฝั่งเราเลือกตัว focus: Func("Bond"):InvokeServer("focus", ตัว) • ใช้ Bond.Focus(data, รายชื่อ) ของเกม = ตัวเดิมยังไม่ตันก็คงไว้ ตันแล้วไปตัวถัดไป
-- Skill Tree (Shared.SkillTree): ตัวเลเวล 80 ขึ้นไป ได้แต้มจาก XP (สูงสุด 12) • 3 สาย สายละ 8 โหนด ต้องลงเรียงในสาย
--   Func("Skill"):InvokeServer("spend", ตัว, สาย) ทีละ 1 แต้ม • เกมยังปิดระบบอยู่ (SkillTree.Enabled = false) -> รอจนเกมเปิดค่อยลง
--   เลือกสาย: ลองทุกแบบที่รวมได้ 12 แต้ม (ไม่ต่ำกว่าที่ลงไปแล้ว) วัดด้วยพลังจริงของเกม (Meta.Power) เลือกแบบแรงสุด แล้วลงตามนั้น
X.BOND = req(Shared, "Bond")
X.SKILL = req(Shared, "SkillTree")
function X.bondTick()
    local B, d = X.BOND, data()
    if not (B and B.Focus and d and d.team) then stat.bond = "ยังไม่ได้ข้อมูล Bond"; return end
    -- ตัวในทีม เรียงพลังสูงก่อน (โบนัส % ลงตัวแรงสุดได้พลังเพิ่มมากสุด)
    local list = {}
    for _, k in ipairs(d.team) do if k and k ~= "" then table.insert(list, k) end end
    table.sort(list, function(a, b) return powerOf(d, a) > powerOf(d, b) end)
    local want = B.Focus(d, list)
    if not want then stat.bond = "ตัวในทีม Bond ตันหมดแล้ว (ขั้น 10)"; return end
    local lv = 1
    pcall(function() lv = B.Level(B.Xp(d, want)) end)
    if d.bondOn ~= want then
        local r, err = invoke("Bond", "focus", want)
        stat.bond = ("ตั้ง Bond ให้ %s (ขั้น %d): %s"):format(nameOf(want), lv, msgOf(r, err))
        if okOf(r) then log(stat.bond) end
    else
        stat.bond = ("สะสม Bond ให้ %s ขั้น %d/%d (XP %d/%d)"):format(nameOf(want), lv, tonumber(B.Max) or 10,
            tonumber(B.Xp(d, want)) or 0, tonumber(B.Need and B.Need[B.Max]) or 0)
    end
end
-- แบบลงแต้มที่ดีที่สุดเมื่อครบ 12 แต้ม (ไม่ต่ำกว่าที่ลงไปแล้วในแต่ละสาย)
function X.skillTarget(d, key)
    local T = X.SKILL
    local cur = T.Counts(d, key)
    local maxP, per = tonumber(T.MaxPoints) or 12, tonumber(T.PerBranch) or 8
    local base = table.clone(d)
    base.skill = table.clone(d.skill or {})
    local entry = table.clone(base.skill[key] or {})
    base.skill[key] = entry
    local best, bestP
    for a = cur[1], per do
        for b = cur[2], per do
            local c = maxP - a - b
            if c >= cur[3] and c <= per then
                entry.n = { a, b, c }
                local p = powerOf(base, key)
                if not bestP or p > bestP then best, bestP = { a, b, c }, p end
            end
        end
    end
    return best, cur
end
function X.skillTick()
    local T, d = X.SKILL, data()
    if not (T and T.Counts and T.Free and d) then stat.skill = "ยังไม่ได้ข้อมูล Skill Tree"; return end
    if T.Enabled ~= true then stat.skill = "เกมยังปิดระบบ Skill Tree อยู่ (เปิดเมื่อไหร่ลงแต้มให้เอง)"; return end
    local spent, info = 0, {}
    for _, key in ipairs(d.team or {}) do
        if key ~= "" and T.Unlocked(d, key) then
            for _ = 1, tonumber(T.MaxPoints) or 12 do
                if not alive() then return end
                d = data() or d
                if T.Free(d, key) < 1 then break end
                local target, cur = X.skillTarget(d, key)
                if not target then break end
                -- สายที่ยังไม่ถึงเป้า: ลงสายที่ได้พลังเพิ่มมากสุดก่อน
                local pick, pickP
                for br = 1, 3 do
                    if cur[br] < target[br] then
                        local c2 = table.clone(d)
                        c2.skill = table.clone(d.skill or {})
                        local e2 = table.clone(c2.skill[key] or {})
                        e2.n = { cur[1], cur[2], cur[3] }
                        e2.n[br] += 1
                        c2.skill[key] = e2
                        local p = powerOf(c2, key)
                        if not pickP or p > pickP then pick, pickP = br, p end
                    end
                end
                if not pick then break end
                local r, err = invoke("Skill", "spend", key, pick)
                if not okOf(r) then info[#info + 1] = ("%s: %s"):format(nameOf(key), msgOf(r, err)); break end
                spent += 1
                task.wait(0.3)
            end
            local cnt = T.Counts(data() or d, key)
            info[#info + 1] = ("%s %d/%d/%d"):format(nameOf(key), cnt[1], cnt[2], cnt[3])
        end
    end
    stat.skill = ("%s ลงแต้มสกิล %d แต้ม • %s"):format(os.date("%H:%M"), spent, #info > 0 and table.concat(info, " • ") or "ยังไม่มีตัวเลเวล 80 ในทีม")
    if spent > 0 then log(stat.skill) end
end
-- ไก่ตันเปิด + ติ๊ก "จัดทีม + เกียร์" = ทำให้เอง ทุก 30 วิ (ไม่มีปุ่มแยก)
task.spawn(function()
    while alive() do
        if kt.on and kt.hero then
            pcall(X.bondTick)
            pcall(X.skillTick)
        end
        task.wait(30)
    end
end)

---------------------------------------------------------------- เทรดให้ตัวหลัก (ระหว่างบัญชีของเราเอง)
-- ระบบเทรดของเกม (ดั้ม 14/12):  Func("Trade"):InvokeServer(...)   Event("TradeEv") -> (ชนิด, ข้อมูล)
--   "players" -> {list = {{id, name}}}      "ask", UserId      "yes"/"no", fromId
--   "add", "gear"|"pet"|"char", key  /  "add", "egg", key, จำนวน      "ready", true
--   TradeEv: "request" {fromId, from} / "open"|"update" {partner, you, them, youReady, themReady} / "done" / "closed" / "failed"
-- ฝั่งส่ง: ขอเทรดคนที่เลือก -> ใส่ของที่ติ๊กไว้ -> กดพร้อม      ฝั่งรับ: รับเฉพาะชื่อที่อนุญาต และกดพร้อมเฉพาะตอนเราไม่ได้ใส่ของ
local TR = {
    target = nil, targetId = nil, list = {}, -- ฝั่งส่ง
    send = { egg = true, gear = true, pet = true, char = false },
    autoGive = false, autoAccept = false, allow = {},
    state = nil, session = nil, acceptedAt = {}, busy = false,
    stat = "-", given = 0, received = 0,
}
function TR.players()
    local r = invoke("Trade", "players")
    local out = {}
    for _, v in ipairs(type(r) == "table" and r.list or {}) do
        table.insert(out, { id = v.id, name = tostring(v.name or v.id) })
    end
    if #out == 0 then
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LocalPlayer then table.insert(out, { id = p.UserId, name = p.Name }) end
        end
    end
    table.sort(out, function(a, b) return a.name:lower() < b.name:lower() end)
    TR.list = out
    return out
end
function TR.allowed(userId, name)
    if next(TR.allow) == nil then return true end -- ไม่ได้ใส่ชื่อ = รับจากทุกคน (ยังกดพร้อมเฉพาะตอนเราไม่ได้ใส่ของ)
    local p = Players:GetPlayerByUserId(tonumber(userId) or 0)
    for n in pairs(TR.allow) do
        if (name and n == tostring(name):lower()) or (p and (n == p.Name:lower() or n == p.DisplayName:lower())) then return true end
    end
    return false
end
-- ของที่จะส่ง ตามที่ติ๊กไว้ (ไม่เอาของที่ใส่อยู่ / ตัวในทีม / สัตว์เลี้ยงที่ใช้อยู่)
function TR.giveList(d)
    local out = {}
    if TR.send.egg and Pets and Pets.Stacks then
        for _, v in ipairs(Pets.Stacks) do
            local ok, n = pcall(Pets.Eggs, d, v.key)
            n = ok and tonumber(n) or 0
            if not v.bound and n > 0 then table.insert(out, { "egg", v.key, n }) end
        end
    end
    if TR.send.gear then
        for id, g in pairs(d.gear or {}) do
            local worn = false
            pcall(function() worn = Meta.Wearer(d, id) and true or false end)
            local ok, tradeable = pcall(Meta.GearTradeable, g)
            if not worn and ok and tradeable and not (d.smithPending and d.smithPending.id == id) then table.insert(out, { "gear", id }) end
        end
    end
    if TR.send.pet then
        for i, v in pairs(d.petBag or {}) do
            if i ~= d.petId and Pets.Def(v.k) then table.insert(out, { "pet", i }) end
        end
    end
    if TR.send.char then
        local inTeam = {}
        for _, k in ipairs(d.team or {}) do inTeam[k] = true end
        for k, v in pairs(d.owned or {}) do
            local ok, t = pcall(Defs.CharTradeable, k)
            if (tonumber(v) or 0) >= 1 and ok and t and not inTeam[k] then table.insert(out, { "char", k }) end
        end
    end
    return out
end
local function trWait(cond, secs)
    local t = os.clock() + secs
    while alive() and os.clock() < t do
        if cond() then return true end
        task.wait(0.2)
    end
    return false
end
function TR.giveOnce()
    if TR.busy then return end
    local d = data()
    if not d then TR.stat = "ยังไม่ได้ข้อมูลผู้เล่น"; return end
    if not TR.targetId then TR.stat = "ยังไม่ได้เลือกคนที่จะเทรดให้"; return end
    local items = TR.giveList(d)
    if #items == 0 then TR.stat = "ไม่มีของที่เลือกไว้ให้เทรดแล้ว"; return end
    TR.busy = true
    TR.state = nil
    local r, err = invoke("Trade", "ask", TR.targetId)
    if not okOf(r) then TR.stat = "ขอเทรดไม่ได้: " .. msgOf(r, err); TR.busy = false; return end
    TR.stat = "ขอเทรด " .. tostring(TR.target) .. " แล้ว รออีกฝั่งกดรับ..."
    if not trWait(function() return TR.state ~= nil end, 30) then TR.stat = "อีกฝั่งไม่กดรับภายใน 30 วิ"; TR.busy = false; return end
    local added = 0
    for _, it in ipairs(items) do
        local res = invoke("Trade", "add", table.unpack(it))
        if not okOf(res) then break end
        added += 1
        task.wait(0.25)
    end
    if added == 0 then invoke("Trade", "cancel"); TR.stat = "ใส่ของไม่ได้เลย ยกเลิกเทรด"; TR.busy = false; return end
    task.wait(0.5)
    invoke("Trade", "ready", true)
    TR.stat = ("ใส่ของ %d อย่างแล้ว กดพร้อม รออีกฝั่ง..."):format(added)
    local finished = trWait(function() return TR.state == "done" or TR.state == "closed" end, 45)
    if TR.state == "done" then
        TR.given += added
        TR.stat = ("เทรดสำเร็จ %d อย่าง (รวม %d)"):format(added, TR.given)
        log("เทรดให้ " .. tostring(TR.target) .. " " .. added .. " อย่าง")
    elseif not finished then
        invoke("Trade", "cancel")
        TR.stat = "รอนานเกิน ยกเลิกเทรด"
    else
        TR.stat = "เทรดถูกยกเลิก"
    end
    TR.busy = false
end
task.spawn(function()
    local remotes = RS:WaitForChild("Remotes", 30)
    local ev = remotes and remotes:WaitForChild("TradeEv", 30)
    if not ev then return end
    ev.OnClientEvent:Connect(function(kind, p)
        if not alive() then return end
        p = type(p) == "table" and p or {}
        if kind == "request" then
            if TR.autoAccept and TR.allowed(p.fromId, p.from) then
                TR.acceptedAt[p.fromId] = os.clock()
                task.delay(0.5, function()
                    invoke("Trade", "yes", p.fromId)
                    TR.stat = "รับคำขอเทรดจาก " .. tostring(p.from)
                end)
            end
        elseif kind == "open" or kind == "update" then
            if kind == "open" then TR.state = "open" end
            if TR.state ~= "done" and TR.state ~= "closed" then TR.state = kind end
            -- ฝั่งรับ: กดพร้อมให้เอง เฉพาะเทรดที่เรากดรับจากชื่อที่อนุญาต และเราไม่ได้ใส่ของอะไรเลย
            local recent = false
            for _, t in pairs(TR.acceptedAt) do if os.clock() - t < 120 then recent = true end end
            local mineEmpty = true
            for _, v in pairs(type(p.you) == "table" and p.you or {}) do
                if type(v) == "table" and next(v) ~= nil then mineEmpty = false end
            end
            if TR.autoAccept and recent and not TR.busy and mineEmpty and p.themReady and not p.youReady then
                task.delay(0.4, function() invoke("Trade", "ready", true) end)
                TR.stat = "อีกฝั่งพร้อมแล้ว กดพร้อมให้"
            end
        elseif kind == "done" then
            if not TR.busy then
                TR.received += 1
                TR.stat = ("รับเทรดสำเร็จ (รวม %d ครั้ง)"):format(TR.received)
                log("รับเทรดสำเร็จ")
            end
            TR.state = "done"
            TR.acceptedAt = {}
        elseif kind == "closed" or kind == "failed" then
            TR.state = "closed"
            TR.acceptedAt = {}
        end
    end)
end)
task.spawn(function()
    while alive() do
        if TR.autoGive and not TR.busy then pcall(TR.giveOnce) end
        task.wait(5)
    end
end)

---------------------------------------------------------------- ย้ายเซิร์ฟ
local function serverHop()
    local HttpService = game:GetService("HttpService")
    local ok, body = pcall(function()
        return game:HttpGet(("https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=Asc&limit=100"):format(game.PlaceId))
    end)
    local pick = {}
    if ok then
        local okJ, j = pcall(function() return HttpService:JSONDecode(body) end)
        for _, s in ipairs(okJ and type(j) == "table" and j.data or {}) do
            if s.id ~= game.JobId and (tonumber(s.playing) or 0) < (tonumber(s.maxPlayers) or 0) then table.insert(pick, s.id) end
        end
    end
    if #pick == 0 then log("หาเซิร์ฟอื่นไม่เจอ เข้าเซิร์ฟสุ่มแทน"); TeleportService:Teleport(game.PlaceId, LocalPlayer); return end
    TeleportService:TeleportToPlaceInstance(game.PlaceId, pick[math.random(1, #pick)], LocalPlayer)
end

---------------------------------------------------------------- หน้าต่าง (Fluent)
-- หน้าต่างหลัก = WindUI (github.com/Footagesus/WindUI, MIT) ผ่านตัวแปลงให้ใช้คำสั่งแบบ Fluent ได้เหมือนเดิม
-- โหลด WindUI ไม่ได้ -> กลับไปใช้ Fluent (dawid-scripts) แบบเดิม
local Fluent
do
    local function cached(url, file)
        local canCache = typeof(readfile) == "function" and typeof(writefile) == "function" and typeof(isfile) == "function"
        local function fetch()
            local src = game:HttpGet(url)
            if canCache then
                pcall(function()
                    if typeof(makefolder) == "function" and not (typeof(isfolder) == "function" and isfolder("AutoFish")) then makefolder("AutoFish") end
                    writefile(file, src)
                end)
            end
            return src
        end
        local ok, lib = pcall(function()
            local src = (canCache and isfile(file)) and readfile(file) or fetch()
            return loadstring(src)()
        end)
        if not ok or typeof(lib) ~= "table" then ok, lib = pcall(function() return loadstring(fetch())() end) end
        return ok and typeof(lib) == "table" and lib or nil
    end

    -- ตัวแปลง: Window:AddTab / Section:AddToggle(id, opts):OnChanged(fn) / Options[id]:SetValue ... -> WindUI
    local function windShim(W)
        local F = { Options = {}, Unloaded = false, Themes = {} }
        pcall(function() for name in pairs(W:GetThemes()) do table.insert(F.Themes, name) end table.sort(F.Themes) end)
        local win
        function F:Notify(o) pcall(function() W:Notify({ Title = o.Title, Content = o.Content, Duration = o.Duration or 5, Icon = "bell" }) end) end
        function F:SetTheme(n) pcall(function() W:SetTheme(n) end) end
        function F:ToggleTransparency() end
        function F:Destroy() F.Unloaded = true; pcall(function() win:Destroy() end) end
        local function newOpt(id, kind, value)
            local o = { Type = kind, Value = value, fns = {} }
            function o:OnChanged(fn) table.insert(self.fns, fn); pcall(fn, self.Value); return self end
            function o:Fire(v) self.Value = v; for _, fn in ipairs(self.fns) do pcall(fn, v) end end
            if id then F.Options[id] = o end
            return o
        end
        local function desc(d) return (d and d ~= "") and d or nil end
        local function container(c)
            local S = {}
            function S:AddToggle(id, o)
                local op = newOpt(id, "Toggle", o.Default == true)
                local el = c:Toggle({ Title = o.Title, Desc = desc(o.Description), Value = op.Value, Callback = function(v)
                    v = v == true
                    if v ~= op.Value then op:Fire(v) end
                end })
                function op:SetValue(v)
                    v = v == true
                    pcall(function() el:Set(v) end)
                    if v ~= self.Value then self:Fire(v) end
                end
                return op
            end
            function S:AddDropdown(id, o)
                local values = o.Values or {}
                local cur, list = o.Default, nil
                if o.Multi then
                    cur, list = {}, {}
                    for k, on in pairs(type(o.Default) == "table" and o.Default or {}) do if on then cur[k] = true; table.insert(list, k) end end
                elseif type(cur) == "number" then
                    cur = values[cur]
                end
                local op = newOpt(id, "Dropdown", cur)
                local el = c:Dropdown({ Title = o.Title, Desc = desc(o.Description), Values = values, Value = o.Multi and list or cur,
                    Multi = o.Multi == true, AllowNone = o.Multi == true, Callback = function(v)
                        if o.Multi then
                            local set = {}
                            for _, x in ipairs(type(v) == "table" and v or {}) do set[x] = true end
                            op:Fire(set)
                        elseif v ~= op.Value then
                            op:Fire(v)
                        end
                    end })
                function op:SetValues(vs) values = vs; pcall(function() el:Refresh(vs) end) end
                function op:SetValue(v)
                    if type(v) == "number" then v = values[v] end
                    pcall(function() el:Select(v) end)
                    if v ~= self.Value then self:Fire(v) end
                end
                return op
            end
            function S:AddSlider(id, o)
                local op = newOpt(id, "Slider", o.Default)
                local step = (o.Rounding and o.Rounding > 0) and (10 ^ -o.Rounding) or 1
                local el = c:Slider({ Title = o.Title, Desc = desc(o.Description), Step = step,
                    Value = { Min = o.Min, Max = o.Max, Default = o.Default }, Callback = function(v)
                        v = tonumber(v) or v
                        if v ~= op.Value then op:Fire(v) end
                    end })
                function op:SetValue(v)
                    pcall(function() el:Set(v) end)
                    if v ~= self.Value then self:Fire(v) end
                end
                return op
            end
            function S:AddInput(id, o)
                local op = newOpt(id, "Input", tostring(o.Default or ""))
                local el = c:Input({ Title = o.Title, Desc = desc(o.Description), Value = tostring(o.Default or ""),
                    Placeholder = o.Placeholder or "", Callback = function(v)
                        v = tostring(v or "")
                        if o.Numeric then v = v:gsub("[^%d%.%-]", "") end
                        if v ~= op.Value then op:Fire(v) end
                    end })
                function op:SetValue(v)
                    v = tostring(v)
                    pcall(function() el:Set(v) end)
                    if v ~= self.Value then self:Fire(v) end
                end
                return op
            end
            function S:AddButton(o)
                return c:Button({ Title = o.Title, Desc = desc(o.Description), Callback = o.Callback })
            end
            function S:AddParagraph(o)
                local el = c:Paragraph({ Title = o.Title, Desc = o.Content or "-", Image = o.Image, ImageSize = o.ImageSize })
                local P = {}
                function P:SetDesc(t) pcall(function() el:SetDesc(t) end) end
                function P:SetTitle(t) pcall(function() el:SetTitle(t) end) end
                return P
            end
            return S
        end
        function F:CreateWindow(o)
            local theme = W.Themes and W.Themes[o.Theme] and o.Theme or "Dark"
            win = W:CreateWindow({ Title = o.Title, Author = o.SubTitle, Folder = "APLHub", Icon = "zap",
                Size = UDim2.fromOffset(760, 560), Theme = theme, Transparent = false, HideSearchBar = false,
                SideBarWidth = 190, OpenButton = { Title = "APL", Enabled = true, Draggable = true } })
            pcall(function() win:SetToggleKey(o.MinimizeKey or Enum.KeyCode.H) end)
            -- ย่อ/ขยายหน้าต่างให้พอดีจอ (หน้าต่าง 760x560 ที่สเกล 1) + ตัวคูณจากตัวเลื่อน "ขนาดหน้าต่าง"
            function F.fit()
                local cam = workspace.CurrentCamera
                local vx, vy = 1280, 720
                pcall(function() vx = tonumber(cam.ViewportSize.X) or vx; vy = tonumber(cam.ViewportSize.Y) or vy end)
                local sc = math.min(vx * 0.6 / 760, vy * 0.75 / 560, 1) * ((tonumber(kt.uiScale) or 100) / 100) -- กินจอไม่เกิน ~60% กว้าง / 75% สูง
                pcall(function() win:SetUIScale(math.clamp(sc, 0.35, 1.4)) end)
            end
            F.fit()
            pcall(function()
                local last = 0
                workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
                    if F.Unloaded then return end
                    last += 1
                    local me = last
                    task.delay(0.3, function() if me == last then F.fit() end end) -- ลากขอบจออยู่ รอหยุดก่อนค่อยปรับ
                end)
            end)
            local Wn, tabs = {}, {}
            function Wn:AddTab(t)
                local wt = win:Tab({ Title = t.Title, Icon = t.Icon })
                table.insert(tabs, wt)
                local T = container(wt)
                function T:AddSection(title)
                    local ok, sec = pcall(function() return wt:Section({ Title = title, TextSize = 20, Opened = true }) end)
                    if ok and type(sec) == "table" and sec.Toggle then
                        task.delay(0.5, function() pcall(function() if sec.Open and not sec.Opened then sec:Open() end end) end)
                        return container(sec)
                    end
                    return T
                end
                return T
            end
            function Wn:SelectTab(i) pcall(function() win:SelectTab(i) end) end
            return Wn
        end
        return F
    end

    local W = cached("https://github.com/Footagesus/WindUI/releases/latest/download/main.lua", "AutoFish/windui.lua")
    if W and W.CreateWindow and W.GetThemes and W.Notify then
        local ok, shim = pcall(windShim, W)
        if ok then Fluent = shim end
    end
    if not Fluent then
        Fluent = cached("https://github.com/dawid-scripts/Fluent/releases/latest/download/main.lua", "AutoFish/fluent.lua")
    end
end
if not Fluent then
    warn("[APL] โหลดหน้าต่างไม่ได้")
    return
end
if env.APLFluent then pcall(function() env.APLFluent:Destroy() end) end
env.APLFluent = Fluent

local Window = Fluent:CreateWindow({
    Title = "Anime Pixel Legends  " .. VERSION,
    SubTitle = "ไก่ตัน • ตั้งค่าได้ทุกอย่าง",
    TabWidth = 160,
    Size = UDim2.fromOffset(680, 520),
    Acrylic = false,
    Theme = kt.theme,
    MinimizeKey = Enum.KeyCode.H,
})

-- ปิดความโปร่งใสของหน้าต่าง ตัวหนังสือจะชัดขึ้น (ฉากเกมไม่ทะลุมา)
pcall(function() Fluent:ToggleTransparency(false) end)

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
-- จำปุ่มทุกแท็บ: APL/ui_<UserId>.json  (ทุกจอบันทึก แยกไฟล์ตามไอดี)
local UIS = { vals = {} }
do
    local file = "APL/ui_" .. tostring(LocalPlayer.UserId) .. ".json"
    local canFile = typeof(readfile) == "function" and typeof(writefile) == "function" and typeof(isfile) == "function"
    pcall(function()
        if canFile and isfile(file) then
            local t = HttpService:JSONDecode(readfile(file))
            if type(t) == "table" then UIS.vals = t end
        end
    end)
    -- รีเซ็ตครั้งเดียว (v9.16): สวิตช์ทุกตัวที่บันทึกไว้ = ปิด
    if (tonumber(UIS.vals.__reset) or 0) < 1 then
        for id, v in pairs(UIS.vals) do if type(v) == "boolean" then UIS.vals[id] = false end end
        UIS.vals.__reset = 1
        UIS.resetNow = true
    end
    -- v9.18: ล้างค่าที่บันทึกของสวิตช์ไก่ตัน ให้ใช้ค่าเริ่มต้นใหม่ (ฟังก์ชันจำเป็นเปิด) ครั้งเดียว
    if (tonumber(UIS.vals.__reset) or 0) < 2 then
        for id in pairs(table.clone(UIS.vals)) do
            if tostring(id):find("^APLKt") or id == "APLKaitun" then UIS.vals[id] = nil end
        end
        UIS.vals.__reset = 2
        UIS.resetNow = true
    end
    -- v9.22: ตัวเลือกย่อยที่เดิมเปิดไว้ (ย่อยทองส่วนเกิน / ย่อย Epic / กดไปบอส Rush ต่อ / สุ่มเบื้องหลัง ...) กลับเป็นเปิด ครั้งเดียว
    if (tonumber(UIS.vals.__reset) or 0) < 3 then
        for _, id in ipairs({ "APLAutoGiveUp", "APLRushFast", "APLSumBg", "APLSumAuto", "APLGearBreakBelowA", "APLGearLockTop", "APLGearEatA", "APLGearBreakSafe", "APLCrestTeam", "APLSalvageGoldSurplus", "APLSalvageEpic", "APLSalvageCommon", "APLSalvageKeepA", "APLTradeEgg", "APLTradeGear", "APLTradePet" }) do UIS.vals[id] = nil end
        UIS.vals.__reset = 3
        UIS.resetNow = true
    end
    if not SHARE.isMain() then
        local sh = SHARE.read(SHARE.ui) or {}
        if (tonumber(sh.__reset) or 0) >= 3 then
            for id, v in pairs(sh) do
                if not SHARE.skip(id) then UIS.vals[id] = v; SHARE.usedUi = true end
            end
        end
    end
    if UIS.resetNow and canFile then pcall(function()
        if typeof(makefolder) == "function" and not (typeof(isfolder) == "function" and isfolder("APL")) then makefolder("APL") end
        writefile(file, HttpService:JSONEncode(UIS.vals))
    end) end
    local function shareOut()
        if not SHARE.isMain() then return end
        local t = {}
        for id, v in pairs(UIS.vals) do if not SHARE.skip(id) then t[id] = v end end
        SHARE.write(SHARE.ui, t)
    end
    if next(UIS.vals) ~= nil then shareOut() end
    local pending = false
    function UIS.get(id, default)
        local v = UIS.vals[id]
        if v ~= nil and type(v) == type(default) then return v end
        return default
    end
    function UIS.set(id, v)
        if not ready then return end -- ค่าตอนสร้างหน้าต่างไม่ต้องเซฟ
        if UIS.vals[id] == v then return end
        UIS.vals[id] = v
        if not canSaveHere() or pending then return end
        pending = true
        task.delay(1, function()
            pending = false
            pcall(function()
                if typeof(makefolder) == "function" and not (typeof(isfolder) == "function" and isfolder("APL")) then makefolder("APL") end
                writefile(file, HttpService:JSONEncode(UIS.vals))
                stat.savedAt = os.date("%H:%M:%S")
            end)
            shareOut()
        end)
    end
end
local function toggle(sec, id, title, desc, default, fn)
    safe(title, function()
        sec:AddToggle(id, { Title = title, Description = desc or "", Default = UIS.get(id, default) }):OnChanged(function(v)
            UIS.set(id, v)
            fn(v, ready)
        end)
    end)
end
local function dropdown(sec, id, title, desc, values, default, fn)
    local dd
    safe(title, function()
        local sv = UIS.vals[id]
        if type(sv) == "string" then
            for i, v in ipairs(values) do if v == sv then default = i break end end
        end
        dd = sec:AddDropdown(id, { Title = title, Description = desc or "", Values = values, Multi = false, Default = default })
        dd:OnChanged(function(v) if type(v) == "string" then UIS.set(id, v) end fn(v) end)
    end)
    return dd
end
local function slider(sec, id, title, desc, default, min, max, rounding, fn)
    safe(title, function()
        local d = UIS.get(id, default)
        if type(d) ~= "number" or d < min or d > max then d = default end
        sec:AddSlider(id, { Title = title, Description = desc or "", Default = d, Min = min, Max = max, Rounding = rounding })
            :OnChanged(function(v) UIS.set(id, v) fn(v) end)
    end)
end
local function input(sec, id, title, desc, default, numeric, fn)
    safe(title, function()
        sec:AddInput(id, { Title = title, Description = desc or "", Default = UIS.get(id, default), Numeric = numeric, Finished = true })
            :OnChanged(function(v) UIS.set(id, v) fn(v) end)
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

---------------------------------------------------------------- ประมูล (ดั้ม 14/12: Shared.Auction / Client.AuctionUI)
-- คำสั่งเดียวกับหน้าประมูลของเกม: Func("Auction"):InvokeServer(op, a, b)
--   "browse", {cat, sort, page, q, buy} -> {ok, list = {{id, g, sp, cur, nb, e, bo, mine, top, bn}}, pages, closed, wait}
--   "bid", id, จำนวน (ต้องเท่ากับ Auction.BidAt(รายการ, 1..3) = ขึ้น 10/20/30% พอดี)   "buynow", id, ราคา
--   "list", {k = "gear", id, n = 1}, {p = ราคาเริ่ม, h = ชั่วโมง, b = ซื้อทันที}   "claim", "all" (รับกล่องจดหมาย: ของที่ชนะ / เพชรคืน / เงินขาย)
-- กติกาเกม: เลเวล 50+ • ลงขายได้ Auction.Slots(data) ชิ้นพร้อมกัน (ปกติ 1) • ค่าลงขาย ListFee (Mythic 2,500 ...) • เสนอราคาได้พร้อมกัน MaxBids รายการ
--   เสนอราคาห่างกัน BidGap 1 วิ • ลงขายห่าง ListGap 2 วิ • ดูรายการห่าง BrowseGap 0.3 วิ
X.AUC = {
    mod = req(Shared, "Auction"), mail = req(Shared, "Mail"),
    cfg = {
        bidOn = false, cap = 500000, keep = 100000, minGearR = 5, minPetR = 4, minStars = 7, pages = 3, buyNow = false,
        kinds = { gear = true, pet = false, char = true, skin = true, other = false },
        sellOn = false, sellMinR = 5, sellMaxR = 5, sellPrice = 0, sellHours = 2, sellBuyNow = 0, claimOn = true,
        picks = {}, sellGap = 1,
    },
    stat = "-", sellStat = "-", bids = 0, listed = 0, claimed = 0,
}
-- รายการนี้เข้าเงื่อนไขที่เลือกไหม (ชนิด + ระดับ) • คืน true, ชื่อชนิด
function X.AUC.match(g)
    local A, c = X.AUC.mod, X.AUC.cfg
    if type(g) ~= "table" then return false end
    local kind = A.Kind(g)
    if kind == "gear" then return c.kinds.gear and (tonumber(g.r) or 0) >= c.minGearR, "เกียร์" end
    if kind == "pet" then
        local def = Pets and Pets.Def and Pets.Def(g.t)
        return c.kinds.pet and (tonumber(def and def.rarity) or 0) >= c.minPetR, "สัตว์เลี้ยง"
    end
    local st = Pets and Pets.Stack and Pets.Stack[g.t]
    if st and st.char then return c.kinds.char and SUMT.stars(st.char) >= c.minStars, "ตัวละคร" end
    if st and (st.fskin or st.pskin) then return c.kinds.skin, "ชุด" end
    return c.kinds.other, "ไอเทม"
end
function X.AUC.ready()
    local d = data()
    if not (X.AUC.mod and d) then return nil, "ยังไม่ได้ข้อมูลประมูล" end
    if X.AUC.mod.Enabled == false then return nil, "เกมปิดระบบประมูลอยู่" end
    if X.AUC.mod.Open and not X.AUC.mod.Open(d) then return nil, ("เลเวลยังไม่ถึง %d"):format(tonumber(X.AUC.mod.MinLevel) or 50) end
    return d
end
-- ประมูลซื้อ: เสนอราคาเฉพาะรายการที่เข้าเงื่อนไข ที่เรายังไม่ได้นำ (โดนแซง / ยังไม่มีใครเสนอ) ขึ้นทีละขั้นต่ำ (10%) ไม่เกินเพดานที่ตั้ง
function X.AUC.bidTick()
    local d, why = X.AUC.ready()
    if not d then X.AUC.stat = why; return end
    local A, c = X.AUC.mod, X.AUC.cfg
    local made, seen, skipCap = 0, 0, 0
    for page = 1, math.max(1, c.pages) do
        if not (alive() and c.bidOn) then return end
        local r, err = invoke("Auction", "browse", { cat = "all", sort = "end", page = page, q = "", buy = false })
        if type(r) ~= "table" or r.wait then X.AUC.stat = "รอเกมโหลดรายการ: " .. msgOf(r, err); return end
        if r.closed then X.AUC.stat = "ห้องประมูลปิดอยู่ตอนนี้"; return end
        if not r.ok then X.AUC.stat = "ดูรายการไม่ได้: " .. msgOf(r, err); return end
        for _, e in ipairs(r.list or {}) do
            local ok = X.AUC.match(e.g)
            if ok and not e.mine then
                seen += 1
                local gems = tonumber((data() or d).gems) or 0
                if c.buyNow and tonumber(e.bo) and tonumber(e.bo) <= c.cap and gems - tonumber(e.bo) >= c.keep then
                    local rb, eb = invoke("Auction", "buynow", e.id, tonumber(e.bo))
                    log(("ประมูล: ซื้อทันที %s %d เพชร: %s"):format(tostring(A.Name(e.g)), tonumber(e.bo), msgOf(rb, eb)))
                    if okOf(rb) then made += 1 end
                    task.wait(1.1)
                elseif not e.top then
                    local amt = A.BidAt(e, 1)
                    if amt and amt <= c.cap and gems - amt >= c.keep then
                        local rb, eb = invoke("Auction", "bid", e.id, amt)
                        if okOf(rb) then
                            made += 1; X.AUC.bids += 1
                            log(("ประมูล: เสนอ %s %d เพชร"):format(tostring(A.Name(e.g)), amt))
                        else
                            X.AUC.stat = ("เสนอ %s ไม่ได้: %s"):format(tostring(A.Name(e.g)), msgOf(rb, eb))
                        end
                        task.wait(1.1)
                    elseif amt and amt > c.cap then
                        skipCap += 1
                    end
                end
            end
        end
        if page >= (tonumber(r.pages) or 1) then break end
        task.wait(0.4)
    end
    X.AUC.stat = ("%s เข้าเงื่อนไข %d รายการ • เสนอราคารอบนี้ %d • เกินเพดาน %d • รวม %d ครั้ง"):format(os.date("%H:%M:%S"), seen, made, skipCap, X.AUC.bids)
end
-- ลงขาย: ช่องลงขายว่าง -> หาของชิ้นถัดไปตามที่ติ๊ก (เกียร์ -> สัตว์เลี้ยง -> ของในกระเป๋า) แล้วลงขาย
--   ทุกชิ้นต้องผ่าน Auction.Pick ของเกม (ไม่ได้ใส่ / ไม่ล็อก / ไม่ใช่ของผูกบัญชี / ไม่ใช่สัตว์ตัวที่ใช้อยู่)
--   ของในกระเป๋า: data ผ่าน Pets.Stacks + Pets.Eggs(data, ชนิด) • ตัวละครแบบไอเทม = Pets.Stack[ชนิด].char • ชุด = fskin / pskin • คูปองเกมพาส = voucher
-- สแกนของที่ลงขายได้ทั้งหมด (เกียร์ / สัตว์เลี้ยง / ของในกระเป๋า) แบบเดียวกับหน้า SELL ของเกม -> รายการให้ติ๊กเอง
--   คืน { {key, label} ... } • key: "g:<เกียร์>" / "p:<สัตว์>" / "s:<ชนิดของ>"
function X.AUC.scan()
    local d = data()
    local A, out = X.AUC.mod, {}
    if not (d and A and A.Pick) then return out end
    local function rname(r) return ({ [5] = "Mythic", [6] = "Limited", [7] = "Secret", [8] = "Divine" })[r] or tostring(r) end
    for gid, g in pairs(d.gear or {}) do
        local item = A.Pick(d, { k = "gear", id = gid })
        if item then
            local q = 0
            pcall(function() q = math.floor((tonumber(Equip.Quality(g)) or 0) * 100) end)
            table.insert(out, { key = "g:" .. gid, o = 1, s = tonumber(g.r) or 0,
                label = ("เกียร์ • %s [%s %d%% +%d] #%s"):format(tostring(A.Name(item)), rname(tonumber(g.r) or 0), q, tonumber(g.l) or 0, tostring(gid):sub(-4)) })
        end
    end
    for pid, v in pairs(d.petBag or {}) do
        local item = A.Pick(d, { k = "pet", id = pid })
        if item then
            local def = Pets and Pets.Def and Pets.Def(v.k)
            table.insert(out, { key = "p:" .. pid, o = 2, s = tonumber(def and def.rarity) or 0,
                label = ("สัตว์เลี้ยง • %s%s #%s"):format(tostring(A.Name(item)), v.sh ~= nil and " ✨Shiny" or "", tostring(pid):sub(-4)) })
        end
    end
    for _, sv in ipairs(Pets and Pets.Stacks or {}) do
        local have = 0
        pcall(function() have = tonumber(Pets.Eggs(d, sv.key)) or 0 end)
        if have >= 1 and A.Pick(d, { k = "stack", id = sv.key, n = 1 }) then
            local st = Pets.Stack[sv.key] or {}
            local kind = st.char and ("ตัวละคร " .. SUMT.stars(st.char) .. "★") or ((st.fskin or st.pskin) and "ชุด") or (st.voucher and "คูปอง") or "ไอเทม"
            table.insert(out, { key = "s:" .. sv.key, o = 0, s = 0, label = ("%s • %s (มี %d)"):format(kind, tostring(st.name or sv.key), have) })
        end
    end
    table.sort(out, function(a, b) if a.o ~= b.o then return a.o < b.o end if a.s ~= b.s then return a.s > b.s end return a.label < b.label end)
    return out
end
-- ชิ้นถัดไปที่จะลงขาย: เฉพาะที่ติ๊กไว้ และยังลงได้ (ยังมีอยู่ / ไม่ได้ใส่ / ไม่ล็อก) • ของในกระเป๋าลงทีละสูงสุด 100
function X.AUC.sellPick(d)
    local A = X.AUC.mod
    for key in pairs(X.AUC.cfg.picks or {}) do
        local k, id = tostring(key):match("^(%a):(.+)$")
        if k == "g" or k == "p" then
            local ref = { k = k == "g" and "gear" or "pet", id = id, n = 1 }
            local item = A.Pick(d, ref)
            if item then return ref, item, 1 end
        elseif k == "s" then
            local have = 0
            pcall(function() have = tonumber(Pets.Eggs(d, id)) or 0 end)
            local n = math.min(have, tonumber(A.MaxQty) or 100)
            if n >= 1 then
                local ref = { k = "stack", id = id, n = n }
                local item = A.Pick(d, ref)
                if item then return ref, item, n end
            end
        end
    end
    return nil
end
function X.AUC.sellTick()
    local d, why = X.AUC.ready()
    if not d then X.AUC.sellStat = why; return end
    local A, c = X.AUC.mod, X.AUC.cfg
    local out = 0
    for _ in pairs(type(d.ah) == "table" and type(d.ah.out) == "table" and d.ah.out or {}) do out += 1 end
    local slots = 1
    pcall(function() slots = A.Slots(d) end)
    if out >= slots then X.AUC.sellStat = ("ลงขายอยู่ %d/%d ชิ้น (รอขายได้ / หมดเวลา)"):format(out, slots); return end
    local ref, item, n = X.AUC.sellPick(d)
    if not ref then X.AUC.sellStat = "ของที่ติ๊กไว้ลงขายหมดแล้ว / ยังไม่ได้ติ๊ก (ติ๊กในช่อง ของที่จะส่งประมูล)"; return end
    -- ราคาเริ่ม: ตั้งเอง (ต่อชิ้น) x จำนวน • 0 = ราคาแนะนำต่ำสุดของเกมต่อชิ้น x จำนวน
    local lo = 1
    pcall(function() lo = tonumber((A.UnitRange(item))) or 1 end)
    local price = math.max(1, math.floor((c.sellPrice > 0 and c.sellPrice or lo) * n))
    local fee = 0
    pcall(function() fee = tonumber(A.Fee(price, item)) or 0 end)
    if (tonumber(d.gems) or 0) < fee then X.AUC.sellStat = ("เพชรไม่พอค่าลงขาย (%d)"):format(fee); return end
    local b = c.sellBuyNow > 0 and math.floor(c.sellBuyNow * n) or nil
    if b and b <= price then b = nil end
    local r, err = invoke("Auction", "list", ref, { p = price, h = c.sellHours, b = b })
    if okOf(r) then
        X.AUC.listed += 1
        X.AUC.sellStat = ("%s ลงขาย %s เริ่ม %d เพชร (ค่าลง %s) • รวม %d รายการ"):format(os.date("%H:%M:%S"), tostring(A.Name(item)), price, tostring(r.fee or fee), X.AUC.listed)
        log("ประมูล: " .. X.AUC.sellStat)
    else
        X.AUC.sellStat = "ลงขายไม่ได้: " .. msgOf(r, err)
    end
end
-- กล่องจดหมายประมูล (ของที่ชนะ / เพชรคืนตอนโดนแซง / เงินที่ขายได้) -> รับทั้งหมด
function X.AUC.claimTick()
    local d = data()
    if not (d and X.AUC.mail and X.AUC.mail.Count) then return end
    if X.AUC.mail.Count(d) <= 0 then return end
    local r = invoke("Auction", "claim", "all")
    if okOf(r) then X.AUC.claimed += 1; log("ประมูล: รับกล่องจดหมายแล้ว") end
end
-- ของกลับเข้ากระเป๋า (ประมูลไม่สำเร็จ / ได้ตัวลับ) เกมเด้งหน้า "SECRET FIGHTER! ... อยู่ในกระเป๋าของคุณ" (SecretGot)
--   -> กด OK (ปุ่ม SecretGotOk ของเกม) ให้เลย หน้าจะได้ไม่ค้างบัง
function X.AUC.closePopup()
    local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
    local btn = pg and pg:FindFirstChild("SecretGotOk", true)
    if not (btn and btn:IsA("GuiButton") and shownOnScreen(btn)) then return end
    local fired = false
    if typeof(firesignal) == "function" then fired = pcall(firesignal, btn.Activated) end
    if not fired and typeof(getconnections) == "function" then
        fired = pcall(function() for _, c in ipairs(getconnections(btn.Activated)) do c:Fire() end end)
    end
    if not fired then pcall(function() local w = pg:FindFirstChild("SecretGot", true); if w then w.Visible = false end end) end
end
-- ส่งประมูล: ลูปแยก เช็กทุก "ความไวส่งประมูล" (0.1 - 5 วิ) • ช่องลงขายว่าง = ส่งซ้ำจนกว่าเกมจะรับ
task.spawn(function()
    while alive() do
        if X.AUC.cfg.sellOn then
            pcall(X.AUC.closePopup)
            pcall(X.AUC.sellTick)
        end
        task.wait(math.clamp(tonumber(X.AUC.cfg.sellGap) or 1, 0.1, 5))
    end
end)
task.spawn(function()
    local nextBid, nextSell, nextClaim = 0, 0, 0
    while alive() do
        local now = os.clock()
        if X.AUC.cfg.bidOn and now >= nextBid then nextBid = now + 5; pcall(X.AUC.bidTick) end
        if X.AUC.cfg.claimOn and (X.AUC.cfg.bidOn or X.AUC.cfg.sellOn) and now >= nextClaim then nextClaim = now + 30; pcall(X.AUC.claimTick) end
        task.wait(1)
    end
end)

local Tabs = {
    kaitun = tab("ไก่ตัน", "zap"),
    story = tab("ด่าน Story", "map"),
    raid = tab("บอส / Raid", "swords"),
    hero = tab("ตัวละคร", "user"),
    summon = tab("สุ่มตัว", "star"),
    reward = tab("รางวัล", "gift"),
    extra = tab("ฟาร์มเสริม", "package"),
    trade = tab("เทรด", "repeat"),
    auction = tab("ประมูล", "gavel"),
    misc = tab("ตั้งค่า", "settings"),
    status = tab("สถานะ", "activity"),
}

-- ตัวช่วยกลาง (ใช้หลายแท็บ)
local function indexIn(list, v) for i, x in ipairs(list) do if x == v then return i end end return 1 end
local storyPara, raidPara, sumPara, rewPara, allPara, logPara, heroPara, ktPara, extraPara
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

------------------------------------------------ ไก่ตัน
buildTab("ไก่ตัน", function()
    local howPara = para(Tabs.kaitun, "วิธีใช้")
    if howPara then pcall(function()
        howPara:SetDesc("▶ = เปิดแล้วสคริปต์ทำให้เองเรื่อยๆ\nเกม: = เปิด/ปิดระบบออโต้ที่มีในเกมเอง\nปุ่ม ...ตอนนี้ = ทำครั้งเดียวทันที\nแท็บสถานะ = ดูว่าแต่ละอย่างทำอะไรอยู่ • กด H ซ่อน/โชว์หน้าต่าง")
    end) end
    ktPara = para(Tabs.kaitun, "สถานะไก่ตัน")
    local sK = Tabs.kaitun:AddSection("1. เปิดไก่ตัน")
    toggle(sK, "APLKaitun", "⚡ เปิดโหมดไก่ตัน", "เปิดทีเดียว เล่นเองทั้งหมดตามที่ติ๊กไว้ด้านล่าง: ดันด่าน • สุ่ม • จัดทีม • ใส่/อัปเกียร์ • อัปตัว • รับรางวัล • บอสลับ", false, function(v, isReady)
        if v then ktStart(); applyPerf() elseif isReady then ktStop(); applyPerf() end
    end)
    toggle(sK, "APLKtAltOn", "ไอดีรองเปิดไก่ตันเองเสมอ", "ตั้งที่ตัวหลัก: ไอดีอื่นรันสคริปต์ปุ๊บเริ่มไก่ตันทันที (ตัวหลักไม่ต้องเปิดไก่ตันก็ได้)", kt.altKaitun, function(v) kt.altKaitun = v; ktSave() end)
    toggle(sK, "APLKtAutoStart", "เปิดไก่ตันเองทุกครั้งที่รันสคริปต์", "ใช้คู่กับ autoexec ของตัวรัน: หลุด/เข้าเกมใหม่แล้วไก่ตันทำต่อเอง (บันทึกค่าไว้ในเครื่อง)", kt.autoStart, function(v) kt.autoStart = v; ktSave() end)

    local sW = Tabs.kaitun:AddSection("2. สิ่งที่ไก่ตันทำ")
    local function sub(id, key, title, desc)
        toggle(sW, id, title, desc, kt[key], function(v)
            kt[key] = v; ktSave()
            if not v and kt.on and KT_MAP[key] then for _, o in ipairs(KT_MAP[key]) do setToggle(o, false) end end
        end)
    end
    sub("APLKtStory", "story", "ดันด่าน Story", "เล่นด่านที่ยังไม่ผ่านไปเรื่อยๆ (เกมเลือกด่านต่อให้)")
    sub("APLKtSummon", "summon", "สุ่มตัวละครเมื่อเพชรพอ", "ใช้แบนเนอร์/จำนวนจากแท็บสุ่ม")
    sub("APLKtHero", "hero", "จัดทีม + เกียร์ทั้งชุด + ม้วน XP + เพิ่มเกรด", "เปิดให้เองครบ: Bond สะสมให้ตัวแรงสุดในทีม + Skill Tree ลงแต้มให้ (เมื่อเกมเปิดระบบ) • ใส่เกียร์ดีสุด • ตีบวกทองทุกชิ้น A ขึ้นไป (+1..+5 เพชร → +6..+10 กิน B/C/D) • Reforge ทำชิ้น A / หา S • คราฟต์ทอง • ย่อยขยะ + ทองส่วนเกิน • ล็อกเกียร์สีรุ้ง (ไอดีหลักไม่เปลี่ยนทีม/ไม่สลับเกียร์)")
    sub("APLKtAwaken", "awaken", "ปลุกพลัง (Awaken)", "⚠ ใช้เพชร")
    sub("APLKtClaim", "claim", "รับรางวัลตามรอบ", "")
    sub("APLKtTavern", "tavern", "เก็บภารกิจ Tavern", "")
    sub("APLKtSecret", "secret", "สู้บอสลับเมื่อโผล่", "")
    sub("APLKtRush", "rush", "Boss Rush เมื่อคูลดาวน์หมด", "")
    sub("APLKtElem", "elem", "Elem Rush", "ต้องจัดทีมธาตุให้ตรงในเกมก่อน")
    sub("APLKtWb", "wb", "World Boss ตามรอบ", "")
    sub("APLKtAfk", "afk", "กันหลุด AFK", "")
    sub("APLKtInfPush", "infPush", "ดัน Infinite ทุก 2 ชม. (เพิ่มเพชรตอนออฟไลน์)", "ทีมแรงขึ้น 5% -> หยุด Story/Raid ปล่อยสู้ Infinite จน wave ไม่ขึ้น 3 นาที (สูงสุด 60 นาที)")
    sub("APLKtPets", "pets", "สัตว์เลี้ยง: ขาย Epic ลงไป + ฟักไข่ + รวมตัวซ้ำ", "ขายก่อนให้ช่องว่าง แล้วฟักไข่ แล้วใส่ตัวดีสุด (ไม่ขายตัวที่ใส่อยู่ / ล็อก / Shiny)")
    sub("APLKtCrest", "crest", "สุ่ม Crest ให้ทีม", "ทุกตัวในทีมได้ Epic ก่อน (ตัวแรงสุดก่อน) token เหลือ -> ตัวแรงสุดหา Mythic • ทำเบื้องหลัง ไม่ต้องเปิดหน้า Crest")
    sub("APLKtRaidPlan", "raidPlan", "ลง Raid เมื่อเตรียมตัวครบ", "เกียร์ทองครบ -> Raid ตามพลังทีม • แพ้ติด 3 -> ระดับต่ำสุดวนบอส • แพ้ระดับต่ำสุด -> เล่น Story 30 นาทีแล้วลองใหม่")
    sub("APLKtGear", "gearPlan", "แผนเกียร์ทอง", "เกียร์ทีมยังไม่ใช่ Legendary ครบ -> ฟาร์ม Story ไม่ตีบวก • ครบแล้ว -> ตีบวกเฉพาะเกียร์ทองถึง +10 (กินชิ้นซ้ำเกรดต่ำกว่า A)")

    local sC = Tabs.kaitun:AddSection("3. ตั้งค่าไก่ตัน")
    input(sC, "APLKtSumKeep", "เก็บเพชรไว้อย่างน้อย", "สุ่มเฉพาะเพชรที่เกินจากนี้", tostring(kt.sumKeep), true, function(v)
        kt.sumKeep = tonumber(v) or 0; ktSave(); if kt.on then cfg.sumKeep = kt.sumKeep; setToggle("APLSumKeep", tostring(kt.sumKeep)) end
    end)
    slider(sC, "APLKtLose", "แพ้ติดกันกี่รอบถึงไปฟาร์ม", "", kt.loseLimit, 1, 10, 0, function(v) kt.loseLimit = v; ktSave() end)
    slider(sC, "APLKtFarm", "ฟาร์มด่านก่อนหน้ากี่นาที", "แล้วกลับไปดันด่านใหม่", kt.farmMin, 1, 60, 0, function(v) kt.farmMin = v; ktSave() end)
    toggle(sC, "APLKtRaid", "ช่วงฟาร์มให้ลง Raid ด้วย", "ใช้บอส/ระดับจากแท็บ Raid", kt.raidFarm, function(v) kt.raidFarm = v; ktSave() end)

    local sH = Tabs.kaitun:AddSection("4. หน้าจอ / ประหยัดเครื่อง")
    toggle(sH, "APLKtHud", "โชว์หน้าจอสถานะไก่ตัน (HUD)", "RightCtrl = ซ่อน/โชว์ • ลากหัวการ์ดเพื่อย้าย", kt.hud, function(v) kt.hud = v; hud.hidden = false; ktSave() end)
    toggle(sH, "APLKtBlack", "จอดำหลัง HUD", "บังฉากเกมตอนไก่ตันทำงาน", kt.blackScreen, function(v) kt.blackScreen = v; ktSave() end)
    toggle(sH, "APLKt3d", "ปิดการเรนเดอร์ 3D ตอนไก่ตัน", "ลดการใช้ CPU/GPU มาก (เหมาะเปิดหลายจอ)", kt.no3d, function(v) kt.no3d = v; ktSave(); applyPerf() end)
    slider(sH, "APLUiScale", "ขนาดหน้าต่างสคริปต์ + HUD (%)", "100 = พอดีจออัตโนมัติ • น้อยกว่า = เล็กลง", kt.uiScale, 50, 150, 0, function(v)
        kt.uiScale = v; ktSave(); pcall(function() Fluent.fit() end)
    end)
    local themes = {}
    pcall(function() for _, t in ipairs(Fluent.Themes) do table.insert(themes, t) end end)
    if #themes == 0 then themes = { "Dark", "Darker", "Light", "Aqua", "Amethyst", "Rose" } end
    dropdown(sH, "APLTheme", "ธีมหน้าต่าง", "", themes, indexIn(themes, kt.theme), function(v)
        kt.theme = v; ktSave(); pcall(function() Fluent:SetTheme(v) end)
    end)
end)
------------------------------------------------ Story
buildTab("ด่าน Story", function()
    storyPara = para(Tabs.story, "สถานะด่าน")
    local sS = Tabs.story:AddSection("1. เลือกด่าน")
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

    local sS2 = Tabs.story:AddSection("2. เล่นวน")
    toggle(sS2, "APLStoryLoop", "▶ เล่น Story วน", "ว่างเมื่อไหร่ลงด่านตามที่เลือกให้ (สคริปต์คุมเอง ปิดออโต้ของเกมด้านล่างไว้จะไม่ซ้อนกัน)", false, function(v)
        cfg.storyLoop = v
        if v then storyTarget = nil; stat.storyRuns = 0 end
    end)
    slider(sS2, "APLStoryGap", "พักระหว่างรอบ (วินาที)", nil, 1, 1, 30, 0, function(v) cfg.storyGap = v end)
    input(sS2, "APLStoryMax", "หยุดเมื่อครบกี่รอบ", "0 = ไม่จำกัด", "0", true, function(v) cfg.storyMax = tonumber(v) or 0 end)
    toggle(sS2, "APLStoryStopLose", "หยุดเมื่อแพ้", nil, false, function(v) cfg.storyStopLose = v end)
    button(sS2, "เริ่มด่านที่เลือกตอนนี้ (ครั้งเดียว)", nil, function() startStory() end)
    button(sS2, "ออกจากด่าน", "กลับไปโหมด Infinite", function()
        local r, err = invoke("Story", "leave"); stat.story = "ออกจากด่าน: " .. msgOf(r, err)
    end)

    local sS3 = Tabs.story:AddSection("3. ระบบออโต้ของเกม")
    dropdown(sS3, "APLGameStoryAuto", "เกม: AUTO Story", "ปุ่ม AUTO ในหน้าผลของเกม (เปลี่ยนค่าในเกมเมื่อเลือกเท่านั้น)",
        { "ไม่เปลี่ยน", "ปิด", "NEXT (ไปด่านต่อ)", "REPEAT (ซ้ำด่านเดิม)" }, 1, function(v)
            if not ready or v == "ไม่เปลี่ยน" then return end
            local val = (v == "NEXT (ไปด่านต่อ)" and true) or (v == "REPEAT (ซ้ำด่านเดิม)" and "repeat") or false
            local d = data(); if d then d.storyAuto = val end
            fire("Setting", "storyAuto", val)
            log("ตั้งออโต้ Story ของเกม = " .. tostring(val))
        end)
    toggle(sS3, "APLAutoBattle", "เกม: สู้อัตโนมัติ (ปุ่ม AUTO ตอนสู้)", "ใช้กับทุกโหมด", false, function(v, isReady)
        if not isReady then return end
        local d = data(); if d then d.auto = v end
        fire("Setting", "auto", v)
    end)

end)
------------------------------------------------ Raid / บอส
buildTab("บอส / Raid", function()
    raidPara = para(Tabs.raid, "สถานะบอส")
    local sM0 = Tabs.raid:AddSection("0. โหมดตัวหลัก (AFK ตีบอสโหดสุด)")
    local function isMain() return cfg.mainNames[LocalPlayer.Name:lower()] == true end
    local function mainOn()
        cfg.mainRaid = true
        cfg.raidCycle = true; cfg.raidAutoDiff = false; cfg.raidLoseLimit = 0
        if (cfg.raidRotate or 0) > 0 then setToggle("APLRaidRotate", 0); cfg.raidRotate = 0 end -- ตัวหลักไม่พัก Raid
        cfg.raidDiff = (Raid and Raid.Diffs and #Raid.Diffs) or cfg.raidDiff
        setToggle("APLRaidAutoDiff", false)
        pcall(function() setToggle("APLRaidDiff", Raid.Diffs[cfg.raidDiff].name) end) -- ให้ช่องระดับโชว์ระดับโหดสุดด้วย
        setToggle("APLRaidCycle", true)
        setToggle("APLRaidLoseLimit", 0)
        setToggle("APLGameRaidAuto", false)
        local d = data(); if d then d.raidAuto = false end
        fire("Setting", "raidAuto", false)
        setToggle("APLAfk", true)
        setToggle("APLRaidLoop", true)
        log(("โหมดตัวหลัก: วนบอสทุกตัว ระดับ %s"):format(tostring(Raid and Raid.Diffs and Raid.Diffs[cfg.raidDiff] and Raid.Diffs[cfg.raidDiff].name or cfg.raidDiff)))
    end
    toggle(sM0, "APLMainRaid", "▶ ตัวหลัก: วนบอส Raid ระดับโหดสุด", "ใช้ได้เฉพาะบัญชีในรายชื่อตัวหลัก • วนบอสทุกตัว ไม่เลิกตอนแพ้ • เปิดกันหลุด AFK", false, function(v, isReady)
        if not v then
            if cfg.mainRaid and isReady then cfg.mainRaid = false; setToggle("APLRaidLoop", false); log("ปิดโหมดตัวหลัก") end
            return
        end
        if not isMain() then
            cfg.mainRaid = false
            task.defer(function() setToggle("APLMainRaid", false) end)
            if isReady then pcall(function() Fluent:Notify({ Title = "ไม่ใช่ตัวหลัก", Content = "บัญชี " .. LocalPlayer.Name .. " ใช้โหมดนี้ไม่ได้", Duration = 6 }) end) end
            return
        end
        -- ตอนโหลดค่าที่บันทึกไว้ ปุ่ม Raid ข้างล่างยังไม่ถูกสร้าง -> รอสร้างหน้าต่างเสร็จก่อนค่อยตั้ง (ไม่งั้นค่าเก่าทับ)
        if isReady then mainOn() else cfg.mainRaid = true end
    end)
    -- โหมดตัวหลักเปิดอยู่ = คุม Raid ตลอด: ทุก 5 วิ เช็คว่ายังวนบอสระดับโหดสุดอยู่ (กันค่าที่บันทึกไว้ / ไก่ตัน / อย่างอื่นมาเปลี่ยน)
    task.spawn(function()
        while not ready and alive() do task.wait(0.3) end
        if alive() and cfg.mainRaid and isMain() then mainOn() end
        while alive() do
            task.wait(5)
            if cfg.mainRaid and isMain() then
                local maxD = (Raid and Raid.Diffs and #Raid.Diffs) or cfg.raidDiff
                if not optVal("APLRaidLoop") or cfg.raidAutoDiff or cfg.raidDiff ~= maxD or not cfg.raidCycle or (cfg.raidLoseLimit or 0) ~= 0 or (cfg.raidRotate or 0) > 0 then
                    mainOn()
                end
            end
        end
    end)
    toggle(sM0, "APLMainAuto2", "เปิดเองเมื่อรันบนตัวหลัก", "รันสคริปต์เดียวกันทุกจอได้ เฉพาะตัวหลักที่จะเปิดโหมดนี้ (ตัวหลักไม่เปลี่ยนทีม/ไม่สลับเกียร์)", true, function(v) cfg.mainAuto = v end)
    safe("ชื่อตัวหลัก", function()
        sM0:AddInput("APLMainNames", { Title = "ชื่อผู้ใช้ตัวหลัก", Description = "ชื่อผู้ใช้ (@) หลายชื่อคั่นด้วย , หรือเว้นวรรค", Default = "Asura_X78", Finished = true })
            :OnChanged(function(v)
                local t = {}
                for n in tostring(v):gmatch("[^,%s]+") do t[n:lower()] = true end
                cfg.mainNames = t
            end)
    end)
    task.spawn(function()
        while not ready and alive() do task.wait(0.3) end
        task.wait(1)
        if alive() and cfg.mainAuto and isMain() and not cfg.mainRaid then setToggle("APLMainRaid", true) end
    end)

    local sR = Tabs.raid:AddSection("1. Raid")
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
    toggle(sR, "APLRaidLoop", "▶ เล่น Raid วน (คนเดียว)", "สร้างห้องเอง แล้วเริ่มทันที จบแล้วลงใหม่", false, function(v)
        cfg.raidLoop = v; if v then stat.raidRuns = 0; stat.raidLoseStreak = 0 end
    end)
    toggle(sR, "APLAutoGiveUp", "▶ ทีมล้มแล้วกดยอมแพ้ให้", "หน้า \"ทีมของคุณล้มลงแล้ว\" ค้างรอ -> กดยอมแพ้ ให้จบรอบและนับว่าแพ้ (ไม่กดฟื้นคืนชีพที่ใช้ Robux) • ใช้กับทุกโหมด", true, function(v) cfg.autoGiveUp = v end)
    toggle(sR, "APLRaidAutoDiff", "เลือกระดับตามพลังทีม", "เลือกระดับสูงสุดที่พลังทีมถึงค่าแนะนำของเกม (แทนระดับที่เลือกไว้)", false, function(v) cfg.raidAutoDiff = v end)
    slider(sR, "APLRaidPowerPct", "พลังที่ต้องมี (% ของค่าแนะนำ)", "100 = ต้องถึงค่าแนะนำพอดี • ต่ำกว่า = ลงระดับยากเร็วขึ้น", 100, 50, 200, 0, function(v) cfg.raidPowerPct = v end)
    toggle(sR, "APLRaidCycle", "วนบอสทุกตัว", "เปลี่ยนบอสทุกรอบ • เปิดแล้วจะเปิด ▶ เล่น Raid วน ให้ และปิด AUTO RAID ของเกม (ไม่งั้นเกมลงบอสเดิมซ้ำ)", false, function(v, isReady)
        cfg.raidCycle = v
        if v and isReady then
            setToggle("APLGameRaidAuto", false)
            local d = data(); if d then d.raidAuto = false end
            fire("Setting", "raidAuto", false)
            setToggle("APLRaidLoop", true)
        end
    end)
    slider(sR, "APLRaidRotate", "สลับ Raid / ฟาร์มอย่างอื่น (นาที)", "เล่น Raid กี่นาที แล้วพักให้ Story ฯลฯ เล่นเท่ากัน • 0 = ไม่สลับ", 0, 0, 120, 0, function(v) cfg.raidRotate = v; raidRunUntil = 0; raidRestUntil = 0 end)
    slider(sR, "APLRaidLoseLimit", "แพ้ติดกันกี่รอบให้เลิก Raid", "ถึงแล้วปิด ▶ เล่น Raid วน ออกจากห้อง กลับไปเล่นด่านปกติ / Infinite • 0 = ไม่เลิก", 3, 0, 20, 0, function(v) cfg.raidLoseLimit = v end)
    slider(sR, "APLRaidBackDelay", "กด กลับ หลังจบบอสกี่วินาที", "หน้าสรุปผล Raid • 0 = กดทันที (ไม่เห็นของที่ได้)", 0.3, 0, 5, 1, function(v) cfg.raidBackDelay = v end)
    slider(sR, "APLRaidGap", "พักระหว่างรอบ (วินาที)", nil, 1, 0, 60, 0, function(v) cfg.raidGap = v end)
    input(sR, "APLRaidMax", "หยุดเมื่อครบกี่รอบ", "0 = ไม่จำกัด", "0", true, function(v) cfg.raidMax = tonumber(v) or 0 end)
    button(sR, "สร้างห้อง + เริ่มตอนนี้", nil, function() startRaid() end)
    button(sR, "ออกจากห้อง Raid", nil, function() local r, e = invoke("Raid", "leave"); stat.raid = "ออก: " .. msgOf(r, e) end)
    toggle(sR, "APLGameRaidAuto", "เกม: AUTO RAID", "ให้เกมลงซ้ำเองเมื่อเป็นหัวปาร์ตี้", false, function(v, isReady)
        if not isReady then return end
        local d = data(); if d then d.raidAuto = v end
        fire("Setting", "raidAuto", v)
    end)

    local sB = Tabs.raid:AddSection("2. Boss Rush (คูลดาวน์ 1 ชม.)")
    local rushNames, rushIds = {}, {}
    if BossRush and BossRush.Rushes then
        for i, r in ipairs(BossRush.Rushes) do rushNames[i] = tostring(r.name or r.id); rushIds[i] = r.id end
    end
    if #rushNames > 0 then
        cfg.rushId = rushIds[1]
        dropdown(sB, "APLRushId", "เลือก Rush", nil, rushNames, 1, function(v) cfg.rushId = rushIds[indexIn(rushNames, v)] end)
    end
    toggle(sB, "APLRushLoop", "▶ เล่น Boss Rush เมื่อคูลดาวน์หมด", nil, false, function(v) cfg.rushLoop = v end)
    button(sB, "เริ่ม Rush ตอนนี้", nil, function() startRush() end)
    toggle(sB, "APLRushFast", "▶ ชนะแล้วไปบอสต่อไปทันที", "กด \"ดำเนินการต่อ\" ให้เลยไม่ต้องรอ 15 วิ (ไม่กดออกและฝากเงิน)", true, function(v) cfg.rushFast = v end)
    toggle(sB, "APLGameRushAuto", "เกม: ไปบอสต่อเอง (Rush Auto)", "ชนะบอสแล้วไปตัวต่อไปโดยไม่ต้องกด", false, function(v, isReady)
        if not isReady then return end
        local d = data()
        if d then d.opts = type(d.opts) == "table" and d.opts or {}; d.opts.rushAuto = v end
        fire("Setting", "opt", { "rushAuto", v })
    end)

    local sE = Tabs.raid:AddSection("3. Elemental Rush")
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
    toggle(sE, "APLElemLoop", "▶ เล่น Elemental Rush วน", "ลงจนหมดสิทธิ์ของวัน", false, function(v) cfg.elemLoop = v end)
    slider(sE, "APLElemGap", "พักระหว่างรอบ (วินาที)", nil, 5, 1, 60, 0, function(v) cfg.elemGap = v end)
    button(sE, "เริ่ม Elem Rush ตอนนี้", nil, function() startElem() end)

    local sW = Tabs.raid:AddSection("4. World Boss")
    toggle(sW, "APLWbLoop", "▶ สู้ World Boss ตามรอบ", nil, false, function(v) cfg.wbLoop = v; if v then lastWb = -1e9 end end)
    slider(sW, "APLWbEvery", "ทุกกี่นาที", nil, 5, 1, 120, 0, function(v) cfg.wbEvery = v * 60 end)
    button(sW, "สู้ World Boss ตอนนี้", nil, function() fightWB() end)
    button(sW, "เปิดกระเป๋ารางวัลบอส", nil, function() local r, e = invoke("WorldBoss", "openbag"); stat.wb = "เปิดกระเป๋า: " .. msgOf(r, e) end)

end)
------------------------------------------------ สุ่ม
buildTab("สุ่ม", function()
    sumPara = para(Tabs.summon, "สถานะสุ่มตัว")

    -- สร้างหัวข้อครบทุกอันก่อน: ส่วนไหนพัง/ค้าง หัวข้ออื่นยังขึ้นครบ
    local sA = Tabs.summon:AddSection("1. สุ่มอัตโนมัติ")
    local sSu = Tabs.summon:AddSection("2. ตั้งค่าการสุ่ม")
    local sBan = Tabs.summon:AddSection("3. เลือกตู้ (แบนเนอร์)")
    local sT = Tabs.summon:AddSection("4. สุ่มตัวเป้าหมาย")
    toggle(sA, "APLSumBg", "สุ่มเบื้องหลัง (ไม่เปิดหน้าโชว์ผล)", "เปิด = ส่งคำสั่งสุ่มตรงไปเซิร์ฟเวอร์ จอไม่เด้ง ไม่ค้าง • ปิด = ใช้ปุ่มสุ่ม/อัญเชิญอัตโนมัติของเกม (มีหน้าโชว์ผล)", true, function(v, isReady)
        cfg.sumBg = v
        if v and isReady then stopGameAuto("สุ่มเบื้องหลัง") end
    end)
    toggle(sA, "APLSumLoop", "▶ สุ่มตัว", "สคริปต์หยุดให้เองเมื่อเพชรถึงที่เก็บไว้หรือครบจำนวน", false, function(v, isReady)
        cfg.sumLoop = v
        if v then stat.rolls = 0 elseif isReady then stopGameAuto("หยุดสุ่มออโต้") end
    end)
    toggle(sA, "APLTapReveal", "▶ แตะผ่านหน้าผลสุ่ม", "หน้าผลสุ่มค้างรอแตะ 30 วิ เปิดอันนี้สคริปต์แตะให้เหมือนเราแตะเอง", false, function(v) cfg.tapReveal = v end)
    slider(sA, "APLTapGap", "แตะทุกกี่วินาที", "", 0.3, 0.1, 3, 1, function(v) cfg.tapGap = v end)
    button(sA, "เกม: หยุดอัญเชิญอัตโนมัติ", "ถ้าเกมยังสุ่มต่อเอง กดอันนี้", function() sumOff("หยุดแล้ว") end)
    button(sA, "สุ่มครั้งเดียวตอนนี้", "ตามแบนเนอร์/จำนวนด้านล่าง", function() rollOnce() end)

    dropdown(sSu, "APLSumCount", "สุ่มครั้งละ", "", { "1", "10", "50" }, 2, function(v) cfg.sumCount = tonumber(v) or 10 end)
    input(sSu, "APLSumKeep", "เก็บเพชรไว้อย่างน้อย", "เพชรเหลือเท่านี้แล้วหยุด", "0", true, function(v) cfg.sumKeep = tonumber(v) or 0 end)
    input(sSu, "APLSumMax", "สุ่มรวมไม่เกิน (ครั้ง)", "0 = จนกว่าเพชรจะถึงที่เก็บไว้", "0", true, function(v) cfg.sumMax = tonumber(v) or 0 end)
    slider(sSu, "APLSumGap", "เว้นระหว่างครั้ง (วินาที)", "", 1, 1, 10, 0, function(v) cfg.sumGap = v end)
    toggle(sSu, "APLSkipAnim", "เกม: ข้ามแอนิเมชันสุ่ม", "ของเกมเอง ต้องมีบัตรผ่าน AUTO SKIP (ไม่มีจะเปิดหน้าซื้อของเกม)", false, function(v, isReady)
        if not isReady then return end
        pcall(function()
            if UI and UI.AutoSkipOn and UI.ToggleAutoSkip and (UI.AutoSkipOn() == true) ~= v then UI.ToggleAutoSkip() end
        end)
    end)

    -- แบนเนอร์: สร้างรายการทีหลัง (กันหน้าแท็บค้างตอนอ่านข้อมูลแบนเนอร์)
    -- รายชื่อตู้: ทุกตู้ใน Defs.Banners (= แท็บตู้ด้านบนหน้าสุ่ม) + สถานะเปิด/ปิด + ดาวตัวเด่น
    --   สร้างรายชื่อครบตั้งแต่ตอนสร้างช่อง (ตัว WindUI บางเวอร์ชันเปลี่ยนรายการทีหลังไม่ได้)
    task.spawn(function() local okB, eB = pcall(function()
    local function scanBanners()
        local names, ids, liveN = {}, {}, 0
        local featured = ""
        pcall(function() local f = BannerUI.FeaturedNow(); if f then featured = (" • %d★"):format(SUMT.stars(f)) end end)
        local open, closed = {}, {}
        pcall(function()
            local now = serverNow()
            for _, b in ipairs(Defs and Defs.Banners or {}) do
                if b.id then
                    local live = false
                    pcall(function() live = Defs.BannerLive(b, now) == true end)
                    local st = 0
                    for _, k in ipairs(b.featured or {}) do st = math.max(st, SUMT.stars(k)) end
                    local row = { ("%s %s • %d★"):format(live and "🟢" or "⚪", tostring(b.name or b.id), st), b.id }
                    table.insert(live and open or closed, row)
                    if live then liveN += 1 end
                end
            end
        end)
        for _, r in ipairs(open) do table.insert(names, r[1]); table.insert(ids, r[2]) end
        table.insert(names, "🟢 ตู้ปกติ (Standard)" .. featured); table.insert(ids, false)
        for _, r in ipairs(closed) do table.insert(names, r[1]); table.insert(ids, r[2]) end
        return names, ids, liveN
    end
    local bannerNames, bannerIds = scanBanners()
    local stdIdx = 1
    for i, id in ipairs(bannerIds) do if id == false then stdIdx = i end end
    local bannerDD = dropdown(sBan, "APLBanner", "แบนเนอร์ (ตู้)", "ทุกแท็บตู้ในเกม • 🟢 = เปิดอยู่ตอนนี้ / ⚪ = ปิด (สุ่มไม่ได้)", bannerNames, stdIdx, function(v)
        local id = bannerIds[indexIn(bannerNames, v)] or nil
        cfg.sumBanner = id
        cfg.sumPick = id
    end)
    toggle(sBan, "APLSumLock", "🔒 ล็อกตู้: สุ่มเฉพาะตู้ที่เลือก", "เปิด = สุ่มแต่ตู้ในช่องด้านบน ระบบตัวเป้าหมาย / ไก่ตันจะไม่เปลี่ยนตู้ให้ • ตู้ปิดอยู่ = รอ", false, function(v) cfg.sumLock = v end)
    local function refreshBanners(quiet)
        local n2, i2, liveN = scanBanners()
        bannerNames, bannerIds = n2, i2
        local keep = cfg.sumPick or false
        pcall(function() bannerDD:SetValues(n2) end)
        for i, id in ipairs(i2) do
            if id == keep then pcall(function() bannerDD:SetValue(n2[i]) end); break end
        end
        if not quiet then log(("รายชื่อตู้: เปิดอยู่ %d ตู้ จากทั้งหมด %d ตู้"):format(liveN, #n2 - 1)) end
    end
    button(sBan, "รีเฟรชรายชื่อตู้", "ตู้ใหม่ / ตู้ที่เพิ่งเปิด จะขึ้นในช่อง แบนเนอร์ (ตู้)", function() refreshBanners(false) end)
    task.spawn(function()
        task.wait(2)
        refreshBanners(false)
        while alive() do
            task.wait(300)
            refreshBanners(true)
        end
    end)
    end) if not okB then log("สร้างช่องเลือกตู้ไม่ได้: " .. tostring(eB)) end end)

    toggle(sT, "APLSumAuto", "สแกนแท็บตู้อัตโนมัติ (ตู้ใหม่ไม่ต้องตั้ง)", "สแกนทุกแท็บตู้ด้านบนหน้าสุ่ม • ตู้ที่เปิดอยู่ + ตัวเด่นดาวถึงที่ตั้ง = สุ่มตู้นั้นให้ • ตู้ที่มี 2 ตัว = คู่ Team-Up (ไอดีรอง)", true, function(v) cfg.sumAuto = v end)
    dropdown(sT, "APLSumMinStars", "สแกนเฉพาะตู้ที่ตัวเด่น ... ดาวขึ้นไป", "7★ = Secret ขึ้นไป • 6★ = Mythic ขึ้นไป", { "5★", "6★", "7★", "8★" }, 3, function(v)
        cfg.sumMinStars = tonumber(tostring(v):match("%d+")) or 7
    end)
    toggle(sT, "APLSumTarget", "สุ่มเฉพาะตัวที่อยากได้", "ใช้กับ ▶ สุ่มตัว: เลือกตู้ให้เอง (ตัวที่ขึ้นหน้าตู้พิเศษ -> ตู้นั้น / ไม่มี -> ตู้ปกติ) ได้ครบ 5 ดาวทุกตัวแล้วหยุด", false, function(v) cfg.sumTarget = v end)
    safe("ตัวที่อยากได้", function()
        local names, keyOf, default = {}, {}, {}
        for key, c in pairs(Defs and Defs.Chars or {}) do
            if type(c) == "table" and c.name and not tostring(key):find("_evo$") then
                local label = ("%s (%s)"):format(tostring(c.name), key)
                table.insert(names, label); keyOf[label] = key
                if cfg.sumTargets[key] then default[label] = true end
            end
        end
        table.sort(names)
        local dd = sT:AddDropdown("APLSumTargets", { Title = "ตัวที่อยากได้", Description = "เลือกได้หลายตัว", Values = names, Multi = true, Default = default })
        dd:OnChanged(function(v)
            local t = {}
            for label, on in pairs(v or {}) do if on and keyOf[label] then t[keyOf[label]] = true end end
            cfg.sumTargets = t
        end)
    end)
end)
------------------------------------------------ รางวัล
buildTab("รางวัล", function()
    rewPara = para(Tabs.reward, "สถานะรางวัล")
    local sC = Tabs.reward:AddSection("1. รับรางวัล")
    toggle(sC, "APLClaimLoop", "▶ รับรางวัลทั้งหมด", "รายวัน • โบนัส • ออฟไลน์ • ภารกิจ/ความสำเร็จ • รางวัลกลุ่ม ในปุ่มเดียว", false, function(v) cfg.claimLoop = v end)
    slider(sC, "APLClaimEvery", "รับทุกกี่วินาที", nil, 90, 30, 600, 0, function(v) cfg.claimEvery = v end)
    button(sC, "รับรางวัลทั้งหมดตอนนี้", nil, function() claimNow() end)

    local sT = Tabs.reward:AddSection("2. ภารกิจ Tavern")
    toggle(sT, "APLTavernLoop", "▶ เก็บและส่งภารกิจ Tavern", "เก็บภารกิจที่ครบเวลา แล้วส่งใหม่ด้วยตัวที่ว่างและตรงเงื่อนไข (ไม่ใช้ตัวในทีม) • เช็คทุก 1 นาที", false, function(v)
        cfg.tavernLoop = v; cfg.tavernSend = v
    end)
    button(sT, "เก็บและส่งภารกิจตอนนี้", nil, function() tavernNow(); tavernSend() end)
    button(sT, "สุ่มภารกิจใหม่ (Reroll)", "อาจใช้ของในเกมตามที่เกมกำหนด", function()
        local r, e = invoke("Tavern", "reroll"); stat.tavern = "Reroll: " .. msgOf(r, e)
    end)

    -- โค้ด: เกมไม่ส่งรายการโค้ดให้ฝั่งเรา (มีแค่หน้าแอดมิน) -> ใส่เองครั้งเดียว สคริปต์จำไว้ในไฟล์ (kt.codes) แล้วแลกให้เรื่อยๆ
    local sCode = Tabs.reward:AddSection("3. แลกโค้ด")
    stat.codeDone = stat.codeDone or {}
    -- โค้ดจากดิสคอร์ดเกม (8/12/2569) เติมให้เองถ้ายังไม่มีในรายการ (ต้องมีเลเวลตามที่บอก)
    for _, c in ipairs({ "50KCCU", "100KCCU", "150KCCU", "200KCCU", "310KCCU" }) do
        if not (" " .. tostring(kt.codes):upper():gsub("[,%s]+", " ") .. " "):find(" " .. c .. " ", 1, true) then
            kt.codes = (tostring(kt.codes) == "" and "" or (kt.codes .. " ")) .. c
        end
    end
    local function redeemAll(force)
        local res, tried = {}, 0
        for code in tostring(kt.codes):gmatch("[^,%s]+") do
            local key = code:upper()
            if force or not stat.codeDone[key] then
                local r, err = invoke("Code", code)
                tried += 1
                local msg = msgOf(r, err)
                table.insert(res, code .. ": " .. msg)
                -- แลกแล้ว / ใช้ไม่ได้ / หมดอายุ -> ไม่ลองซ้ำ (เน็ตหลุด / ไม่มีคำตอบ -> ลองใหม่รอบหน้า)
                -- เลเวลยังไม่ถึง -> ลองใหม่รอบหน้า (เก่งขึ้นแล้วจะได้)
                local needLevel = type(r) == "table" and tostring(r.msg or ""):upper():find("LEVEL") ~= nil
                if okOf(r) or (type(r) == "table" and r.msg and not needLevel) then stat.codeDone[key] = true end
                task.wait(0.8)
            end
        end
        stat.code = tried > 0 and (os.date("%H:%M ") .. table.concat(res, "\n")) or (os.date("%H:%M ") .. "ไม่มีโค้ดใหม่ให้แลก")
    end
    safe("ช่องโค้ด", function()
        sCode:AddInput("APLCodes", { Title = "โค้ดทั้งหมด", Description = "ใส่ครั้งเดียวสคริปต์จำไว้ • หลายโค้ดคั่นด้วย , หรือเว้นวรรค • เติมโค้ดใหม่ต่อท้ายได้เรื่อยๆ", Default = kt.codes, Finished = true })
            :OnChanged(function(v) if v ~= kt.codes then kt.codes = v; ktSave() end end)
    end)
    toggle(sCode, "APLCodeAuto", "▶ แลกโค้ดอัตโนมัติ", "ลองแลกโค้ดในช่องทุก 10 นาที (แลกแล้ว / ใช้ไม่ได้ จะไม่ลองซ้ำ)", kt.codeAuto, function(v) kt.codeAuto = v; ktSave() end)
    button(sCode, "แลกโค้ดทั้งหมดตอนนี้", "ลองทุกโค้ดในช่องอีกรอบ", function() redeemAll(true) end)
    task.spawn(function()
        task.wait(10)
        while alive() do
            if kt.codeAuto then pcall(redeemAll, false) end
            task.wait(600)
        end
    end)

end)
------------------------------------------------ ตัวละคร / เกียร์
buildTab("ตัวละคร", function()
    heroPara = para(Tabs.hero, "สถานะตัวละคร")
    local sT = Tabs.hero:AddSection("1. ทีม")
    toggle(sT, "APLTeamAuto", "▶ จัดทีมแรงสุด", "คำนวณพลังแบบเดียวกับเกม เลือก 4 ตัวที่แรงที่สุด (เปลี่ยนได้ตอนสู้อยู่ ไม่ต้องรอ)", false, function(v) cfg.teamAuto = v end)
    toggle(sT, "APLTeamTargets", "ใส่ตัวเป้าหมายในทีมก่อน", "ตัวที่ติ๊กไว้ใน แท็บสุ่ม > ตัวที่อยากได้ ถ้ามีแล้วใส่ทีมแทนตัวที่อ่อนสุด (+ สุ่ม Crest Legendary ให้) • ไก่ตันเปิดให้เอง", false, function(v) cfg.teamTargets = v end)
    button(sT, "จัดทีมแรงสุดตอนนี้", "", function() doBestTeam(true) end)

    local sG = Tabs.hero:AddSection("2. เกียร์")
    dropdown(sG, "APLGearMode", "เลือกเกียร์ตาม", "ข้อมูลเกม = เลขพลังที่เกมคำนวณจากค่าสถานะจริง • เกรดและ % = สีกรอบ > % > +เลเวล", { "ข้อมูลเกม (พลังจริง)", "เกรดและ %" }, 1, function(v) cfg.gearMode = v end)
    toggle(sG, "APLGearAuto", "▶ ใส่เกียร์ดีที่สุดให้ทีม", "ลองทุกชิ้นในกระเป๋า เลือกชิ้นที่ทำให้พลังตัวนั้นสูงสุด (ไม่แย่งของจากตัวอื่นในทีม)", false, function(v) cfg.gearAuto = v end)
    button(sG, "ใส่เกียร์ดีที่สุดตอนนี้", "", function() cfg.gearOnce = true; doBestGear(); cfg.gearOnce = false end)
    toggle(sG, "APLGearUp", "▶ ตีบวก +1 ถึง +5 (ใช้แร่)", "เฉพาะเกียร์ที่ทีมใส่ • ไม่ใช้เกียร์ชิ้นอื่นเลย", false, function(v) cfg.gearUp = v end)
    slider(sG, "APLGearUpMax", "ตีบวกถึง +เท่าไหร่", "สูงสุด +5 (เกินนั้นใช้ปุ่มด้านล่าง)", 5, 1, 5, 0, function(v) cfg.gearUpMax = v end)
    toggle(sG, "APLGearBreak", "▶ ตีบวก +6 ถึง +10 (ใช้เกียร์ชิ้นซ้ำ)", "⚠ ชิ้นซ้ำที่ใช้จะหายถาวร • เฉพาะเกียร์ที่ทีมใส่ • ไม่แตะชิ้นที่ล็อก หรือมีคนใส่อยู่", false, function(v) cfg.gearBreak = v end)
    toggle(sG, "APLGearBreakBelowA", "ใช้เฉพาะชิ้นซ้ำเกรดต่ำกว่า A", "กินได้แค่ชิ้นเกรด B / C / D (ชิ้นเกรด A / S / X เก็บไว้ • X ไม่กินเด็ดขาด)", true, function(v) cfg.gearBreakBelowA = v end)
    toggle(sG, "APLGearStack", "▶ ตีบวกทุกชิ้นเกรด A ขึ้นไป", "เกียร์ทอง (Legendary ขึ้นไป) ไม่ต้องใส่อยู่: ทุกชิ้น A/S/X +1..+5 ด้วยเพชร แล้วกินชิ้นซ้ำ B/C/D ชนิดเดียวกันขึ้น +10 • ไม่กิน A/S/X / ล็อก / ที่ใส่อยู่", false, function(v) cfg.gearStack = v end)
    toggle(sG, "APLSmithCraft", "▶ คราฟต์เกียร์ทองจากเศษแผนที่", "เศษแผนที่ครบ 150 -> คราฟต์ชิ้นทองของแผนที่นั้น (ชิ้นที่มีน้อยสุดก่อน) • เฉพาะแผนที่ที่ผ่านแล้ว", false, function(v) cfg.smithCraft = v end)
    toggle(sG, "APLReforge", "▶ Reforge เกียร์ทองด้วยแร่ (หา S + ทำชิ้น A)", "ชิ้นที่ใส่อยู่: สุ่ม % ใหม่จนถึง 90% (S) • ชนิดที่ไม่มีชิ้น A เลย: Reforge ชิ้นดีสุดจนได้ A ไว้เป็นชิ้นหลักตีบวก • ได้ดีกว่าถึงเปลี่ยน • ทอง 50 แร่ / ครั้ง • เก็บแร่ไว้ตามที่ตั้ง", false, function(v) cfg.reforgeLoop = v end)
    input(sG, "APLOreKeep", "เก็บแร่ไว้อย่างน้อย", "แร่เหลือเท่านี้แล้วหยุด Reforge", "1000", true, function(v) cfg.oreKeep = tonumber(v) or 1000 end)
    toggle(sG, "APLGearLockTop", "ล็อกเกียร์สีรุ้ง (Mythic ขึ้นไป) ให้เอง", "ได้จาก Raid ฯลฯ -> ล็อกทันที กันโดนย่อย / กินเป็นวัตถุดิบ", true, function(v) cfg.gearLockTop = v end)
    toggle(sG, "APLGearGoldFirst", "ทองที่ตีบวก +5 แล้ว / สีรุ้ง ใส่แทนสีม่วงเสมอ", "ใช้กับ ▶ ใส่เกียร์ดีที่สุด • แผนเกียร์ทองในไก่ตันเปิดให้เอง", false, function(v) cfg.gearGoldFirst = v end)
    toggle(sG, "APLGearBreakSafe", "ใช้เฉพาะชิ้นซ้ำที่แย่กว่า", "ใช้เฉพาะชิ้นที่ % ต่ำกว่า และเลเวลไม่สูงกว่าชิ้นที่ตีบวก (แนะนำให้เปิดไว้)", true, function(v) cfg.gearBreakSafe = v end)

    local sL = Tabs.hero:AddSection("3. อัปตัวละคร")
    dropdown(sL, "APLHeroScope", "อัปตัวไหน", "ใช้กับเลเวล / เกรด / Awaken ด้านล่าง • ทุกตัว = ทีมก่อน แล้วไล่ตัวที่แรงรองลงมา", { "เฉพาะตัวในทีม", "ทุกตัว" }, 1, function(v) cfg.heroScope = v end)
    toggle(sL, "APLScrollAuto", "▶ อัปเลเวลจนตัน (ม้วน XP)", "ใช้ม้วนทุกขนาดจนเลเวลเต็มทีละตัว", false, function(v) cfg.scrollAuto = v end)
    input(sL, "APLScrollKeep", "เก็บม้วนไว้อย่างน้อย", "เหลือเท่านี้แล้วหยุดใช้", "0", true, function(v) cfg.scrollKeep = tonumber(v) or 0 end)
    toggle(sL, "APLDupeAuto", "▶ เพิ่มเกรดด้วยตัวซ้ำ", "จุดแดงบนการ์ด = มีตัวซ้ำ -> กด ใช้ +1 ให้ทุกตัว (+1 ถึง +5)", false, function(v) cfg.dupeAuto = v end)
    button(sL, "ใช้ตัวซ้ำทั้งหมดตอนนี้", "ดูผลที่บรรทัด \"ตัวซ้ำ\" ในสถานะด้านบน", function() doDupes() end)
    toggle(sL, "APLAwakenAuto", "▶ ปลุกพลัง (Awaken) เมื่อพร้อม", "⚠ ใช้เพชรตามที่เกมกำหนด", false, function(v) cfg.awakenAuto = v end)
    slider(sL, "APLHeroEvery", "เช็คทุกกี่วินาที", "จบด่านแล้วเช็คให้ทันทีด้วย", 30, 10, 300, 0, function(v) cfg.heroEvery = v end)
    button(sL, "ทำทั้งหมดตอนนี้", "เกรด → ม้วน XP → ปลุกพลัง → ทีม → เกียร์ → อัปเกียร์ (เฉพาะที่เปิดไว้)", function()
        if cfg.dupeAuto then doDupes() end
        if cfg.scrollAuto then doScrolls() end
        if cfg.awakenAuto then doAwaken() end
        doBestTeam(true)
        cfg.gearOnce = true; doBestGear(); cfg.gearOnce = false
        if cfg.gearUp then doGearUpgrade() end
        if cfg.gearBreak then doGearBreak() end
    end)

    local sS = Tabs.hero:AddSection("4. บอสลับ (Secret Boss)")
    toggle(sS, "APLSecretAuto", "▶ สู้บอสลับเมื่อโผล่", "เด้ง \"A SECRET BOSS APPEARED!\" เมื่อไหร่ กดสู้ให้ทันที", false, function(v) cfg.secretAuto = v end)
    slider(sS, "APLSecretDelay", "รอก่อนกดสู้ (วินาที)", "", 1.5, 0.5, 10, 1, function(v) cfg.secretDelay = v end)
    button(sS, "สู้บอสลับที่ค้างอยู่ตอนนี้", "", function() fightSecret() end)
    button(sS, "เกม: เปิด ALWAYS FIGHT", "ตั้งค่าในเกมให้สู้บอสลับเองตลอด (sbAuto)", function()
        local d = data(); if d then d.opts = type(d.opts) == "table" and d.opts or {}; d.opts.sbAuto = true end
        fire("Setting", "opt", { "sbAuto", true }); log("เปิด ALWAYS FIGHT บอสลับของเกมแล้ว")
    end)
end)
------------------------------------------------ ฟาร์มเสริม
buildTab("ฟาร์มเสริม", function()
    extraPara = para(Tabs.extra, "สถานะฟาร์มเสริม")
    local sAll = Tabs.extra:AddSection("1. รอบการทำงาน")
    slider(sAll, "APLExtraEvery", "ทำทุกกี่วินาที", "ใช้กับทุกอย่างในแท็บนี้", 15, 10, 900, 0, function(v) cfg.extraEvery = v end)

    local sC = Tabs.extra:AddSection("2. Crest (ตราตัวละคร)")
    toggle(sC, "APLCrestLoop", "▶ สุ่ม Crest", "ใช้ Crest token ของเกม สุ่มจนได้ระดับที่ตั้งแล้วใส่ให้เลย ตัวที่มีระดับนั้นแล้วจะข้าม", false, function(v) cfg.crestLoop = v end)
    dropdown(sC, "APLCrestRarity", "สุ่มจนได้อย่างน้อย", nil, CREST_RARITY, CREST_RARITY[3], function(v) cfg.crestRarity = indexIn(CREST_RARITY, v) end)
    toggle(sC, "APLCrestTeam", "เฉพาะตัวในทีม", "ปิด = ทำให้ทีมก่อนแล้วไล่ตัวอื่นที่มีทั้งหมด", true, function(v) cfg.crestTeamOnly = v end)
    input(sC, "APLCrestKeep", "เก็บ Crest token ไว้อย่างน้อย", nil, "0", true, function(v) cfg.crestKeep = tonumber(v) or 0 end)

    local sR = Tabs.extra:AddSection("3. ราเมง (อาหารบัฟ)")
    local meals, mealIds = { "อัตโนมัติ (เมนูที่ทำได้ / ที่กินอยู่)" }, {}
    for _, m in ipairs(Ramen and Ramen.Meals or {}) do
        local label = ("%s (%s)"):format(m.name, m.text or "")
        table.insert(meals, label); mealIds[label] = m.id
    end
    if #meals == 0 then meals = { "-" } end
    toggle(sR, "APLRamenLoop", "▶ ทำและกินอาหาร", "ได้วัตถุดิบเมื่อไหร่ทำทันที แล้วกินต่อเนื่อง (เมนูเดิมบวกเวลาได้ถึง 5 ชม. • ไม่กินทับเมนูอื่น) • เช็คทุก 5 วิ", false, function(v) cfg.ramenLoop = v end)
    dropdown(sR, "APLRamenMeal", "เมนู", nil, meals, meals[1], function(v) cfg.ramenMeal = mealIds[v] end)

    local sP = Tabs.extra:AddSection("4. ไข่สัตว์เลี้ยง")
    toggle(sP, "APLPetLoop", "▶ ฟักไข่", "ฟักทีละไม่เกิน 10 ฟองเท่าที่ช่องเก็บยังว่าง", false, function(v) cfg.petLoop = v end)
    toggle(sP, "APLPetBeast", "ฟักไข่บีสต์ด้วย", "ไข่จาก Boss Rush", false, function(v) cfg.petBeast = v end)
    toggle(sP, "APLPetSell", "▶ ขายสัตว์เลี้ยง Epic ลงไป", "ขาย Rare / Epic ทิ้งให้ช่องว่าง (ไม่ขายตัวที่ใส่อยู่ / ล็อก / Shiny) • Legendary ขึ้นไปเก็บไว้", false, function(v) cfg.petSell = v end)
    toggle(sP, "APLPetBest", "▶ ใส่สัตว์เลี้ยงดีสุด + รวมตัวซ้ำ", "รวมตัวซ้ำเพิ่มดาวให้ตัวที่ดีสุด • ตัวตีบวก: ต่ำกว่า A (Legendary ใช้ A ได้) • ไม่ใช้ Mythic ขึ้นไป / Shiny / มีดาว / ล็อก • แล้วใส่ตัวที่ดีที่สุด", false, function(v) cfg.petBest = v end)

    local sG = Tabs.extra:AddSection("5. กิลด์")
    toggle(sG, "APLGuildLoop", "▶ รับของกิลด์", "เช็คอิน • หีบกิลด์ • เควส/เป้าหมายที่ครบ • เปิดถุงกิลด์", false, function(v) cfg.guildLoop = v end)
    button(sG, "รับของกิลด์ตอนนี้", nil, function() doGuild() end)
    toggle(sG, "APLGuildBoss", "▶ ตีบอสกิลด์", "ตีจนสิทธิ์รายวันหมด • บอสตายแล้วรับของให้", false, function(v) cfg.guildBoss = v end)

    local sV = Tabs.extra:AddSection("7. ย่อยเกียร์ขยะ")
    toggle(sV, "APLSalvage", "▶ ย่อยเกียร์ขยะ", "ไม่ย่อยชิ้นที่ล็อก / มีคนใส่ / ชนิดเดียวกับที่ทีมใส่ (เก็บไว้ตีบวก +10)", false, function(v) cfg.salvageLoop = v end)
    toggle(sV, "APLSalvageGoldSurplus", "ย่อยทองส่วนเกิน (เกรด A ลงไป)", "เก็บไว้เท่าที่ชิ้นหลักยังต้องใช้ตีบวกให้ถึง +10 • ชิ้นหลัก / S / X / ที่ใส่อยู่ / ล็อก ไม่ย่อย", true, function(v) cfg.salvageGoldSurplus = v end)
    toggle(sV, "APLSalvageEpic", "ย่อย Epic (สีม่วง) ทิ้งหมดทุกเกรด", "เก็บแค่ชิ้นที่ใส่อยู่ / ล็อก • กระเป๋าจะไม่เต็ม (ทองเก็บไว้หมด)", true, function(v) cfg.salvageEpic = v end)
    toggle(sV, "APLSalvageCommon", "ย่อย Common / Rare ทิ้งหมดทุกเกรด", "ต่ำกว่า Epic ย่อยหมด แม้เกรด S / X (เก็บแค่ชิ้นที่ใส่อยู่ / ล็อก) • Epic ขึ้นไปใช้กฎด้านล่าง", true, function(v) cfg.salvageCommon = v end)
    dropdown(sV, "APLSalvageBelow", "ย่อยชิ้นที่ต่ำกว่า", nil, { "Rare", "Epic", "Legendary", "Mythic" }, 3, function(v)
        cfg.salvageBelow = ({ Rare = 2, Epic = 3, Legendary = 4, Mythic = 5 })[v] or 4
    end)
    toggle(sV, "APLSalvageKeepA", "เก็บชิ้นเกรด A / S / X ไว้", "ถึงจะต่ำกว่าระดับที่ตั้งก็ไม่ย่อย • เกรด X ไม่ย่อยเด็ดขาดแม้ปิดอันนี้", true, function(v) cfg.salvageKeepA = v end)
    button(sV, "ย่อยเกียร์ขยะตอนนี้", nil, function() X.salvage() end)

    local sS = Tabs.extra:AddSection("6. ร้านเหรียญ (กิลด์ / อารีน่า)")
    toggle(sS, "APLShopLoop", "▶ ซื้อของที่ติ๊กไว้", "ใช้เหรียญกิลด์/อารีน่า ซื้อจนครบโควต้าหรือเหรียญหมด", false, function(v) cfg.shopLoop = v end)
    for _, shopId in ipairs({ "guild", "arena" }) do
        local shop = TokenShop and TokenShop.Shops and TokenShop.Shops[shopId]
        for _, it in ipairs(shop and shop.items or {}) do
            local key = shopId .. "." .. it.id
            toggle(sS, "APLShop_" .. shopId .. "_" .. it.id,
                ("%s: %s"):format(SHOP_NAME[shopId], ITEM_NAME[it.id] or it.name),
                ("%d เหรียญ • %d ครั้ง/%s"):format(it.price or 0, it.max or 1, it.daily and "วัน" or "สัปดาห์"),
                false, function(v) cfg.shopBuy[key] = v end)
        end
    end
    button(sS, "ซื้อของตอนนี้", nil, function() doShop() end)
end)
------------------------------------------------ อื่นๆ
------------------------------------------------ ประมูล
buildTab("ประมูล", function()
    local T = Tabs.auction
    local aPara = para(T, "สถานะประมูล")
    local sB = T:AddSection("1. ประมูลซื้อ (ตั้งเพดานราคา)")
    local sS = T:AddSection("2. ลงขายเกียร์")
    local c = X.AUC.cfg
    toggle(sB, "APLAucBid", "▶ ประมูลซื้ออัตโนมัติ", "เสนอราคาเฉพาะรายการที่เข้าเงื่อนไข ตอนเรายังไม่ได้นำ • ขึ้นทีละขั้นต่ำของเกม (10%) • ถึงเพดานแล้วเลิก", false, function(v) c.bidOn = v end)
    input(sB, "APLAucCap", "เพดานราคาต่อชิ้น (เพชร)", "เสนอไม่เกินเท่านี้ เช่น 500000", "500000", true, function(v) c.cap = tonumber(v) or 0 end)
    input(sB, "APLAucKeep", "เก็บเพชรไว้อย่างน้อย", "เพชรเหลือต่ำกว่านี้หลังเสนอ = ไม่เสนอ", "100000", true, function(v) c.keep = tonumber(v) or 0 end)
    toggle(sB, "APLAucKGear", "ซื้อ: เกียร์", nil, true, function(v) c.kinds.gear = v end)
    dropdown(sB, "APLAucGearR", "เกียร์ระดับตั้งแต่", "ห้องประมูลมีเฉพาะ Mythic ขึ้นไป", { "Mythic", "Limited", "Secret", "Divine" }, 1, function(v)
        c.minGearR = ({ Mythic = 5, Limited = 6, Secret = 7, Divine = 8 })[v] or 5
    end)
    toggle(sB, "APLAucKChar", "ซื้อ: ตัวละคร", nil, true, function(v) c.kinds.char = v end)
    dropdown(sB, "APLAucStars", "ตัวละครดาวตั้งแต่", nil, { "5★", "6★", "7★", "8★", "9★" }, 3, function(v) c.minStars = tonumber(tostring(v):match("%d+")) or 7 end)
    toggle(sB, "APLAucKSkin", "ซื้อ: ชุด (สกิน)", nil, true, function(v) c.kinds.skin = v end)
    toggle(sB, "APLAucKPet", "ซื้อ: สัตว์เลี้ยง", nil, false, function(v) c.kinds.pet = v end)
    dropdown(sB, "APLAucPetR", "สัตว์เลี้ยงระดับตั้งแต่", nil, { "Legendary", "Mythic", "Secret", "Divine" }, 2, function(v)
        c.minPetR = ({ Legendary = 3, Mythic = 4, Secret = 5, Divine = 6 })[v] or 4
    end)
    toggle(sB, "APLAucKOther", "ซื้อ: ไอเทมอื่นๆ (ไข่ / กระเป๋า / โทเค็น)", nil, false, function(v) c.kinds.other = v end)
    toggle(sB, "APLAucBuyNow", "กด BUY NOW เมื่อราคาซื้อทันทีไม่เกินเพดาน", "ซื้อจบทันที ไม่ต้องรอประมูล", false, function(v) c.buyNow = v end)
    slider(sB, "APLAucPages", "ดูรายการกี่หน้า (เรียงใกล้หมดเวลาก่อน)", "หน้าละ 10 รายการ", 3, 1, 10, 0, function(v) c.pages = v end)
    toggle(sB, "APLAucClaim", "รับกล่องจดหมายประมูลอัตโนมัติ", "ของที่ชนะ / เพชรคืนตอนโดนแซง / เงินที่ขายได้", true, function(v) c.claimOn = v end)

    -- ปุ่มนี้ปุ่มเดียวไม่บันทึกค่า: รันสคริปต์ใหม่ / สลับไอดี = ปิดเสมอ (กันเผลอส่งของไอดีอื่นขาย) • ปุ่มอื่นในแท็บยังจำค่าตามปกติ
    UIS.vals["APLAucSell"] = nil
    safe("ส่งประมูลอัตโนมัติ", function()
        sS:AddToggle("APLAucSell", { Title = "▶ ส่งประมูลอัตโนมัติ (ของที่ติ๊ก)", Description = "ไม่จำค่า: รันสคริปต์ใหม่ / สลับไอดี = ปิด ต้องกดเปิดเองทุกครั้ง • ช่องลงขายว่างเมื่อไหร่ ลงชิ้นที่ติ๊กถัดไปให้ (เกมให้ลงพร้อมกัน 1 รายการ) • เสียค่าลงขายทุกครั้ง", Default = false })
            :OnChanged(function(v) c.sellOn = v == true end)
    end)
    -- สแกนของที่ลงขายได้จริงตอนเปิดหน้าต่าง (เกียร์ Mythic+ / สัตว์เลี้ยง / ตัวละคร / ชุด / ไข่ / กระเป๋า / โทเค็น ...) ให้ติ๊กเลือกเอง
    local scanned = X.AUC.scan()
    local labels, keyOf, def = {}, {}, {}
    local saved = UIS.get("APLAucPicks", {})
    c.picks = {}
    local function fill(list)
        labels, keyOf = {}, {}
        for _, it in ipairs(list) do table.insert(labels, it.label); keyOf[it.label] = it.key end
    end
    fill(scanned)
    for _, it in ipairs(scanned) do if saved[it.key] then def[it.label] = true; c.picks[it.key] = true end end
    local pickDD
    safe("ของที่จะส่งประมูล", function()
        pickDD = sS:AddDropdown("APLAucPickDD", { Title = "ของที่จะส่งประมูล", Description = ("สแกนแล้ว %d รายการ • ติ๊กได้หลายชิ้น (จำไว้ให้)"):format(#labels),
            Values = #labels > 0 and labels or { "(ไม่มีของที่ลงขายได้)" }, Multi = true, Default = def })
        pickDD:OnChanged(function(v)
            local t = {}
            for label, on in pairs(v or {}) do if on and keyOf[label] then t[keyOf[label]] = true end end
            -- ของที่ติ๊กไว้แต่ตอนนี้ไม่อยู่ในรายการ (ลงขายอยู่ / ส่งไปแล้ว) ยังจำไว้ ขายไม่ออกกลับมาจะลงใหม่
            for k in pairs(c.picks) do if not t[k] then local still = false for _, x in pairs(keyOf) do if x == k then still = true end end if not still then t[k] = true end end end
            c.picks = t
            UIS.set("APLAucPicks", t)
        end)
    end)
    for k in pairs(saved) do c.picks[k] = true end
    button(sS, "🔄 สแกนกระเป๋าใหม่", "ได้ของใหม่มา กดอันนี้ให้รายการอัปเดต", function()
        local list = X.AUC.scan()
        fill(list)
        pcall(function() pickDD:SetValues(#labels > 0 and labels or { "(ไม่มีของที่ลงขายได้)" }) end)
        log(("ประมูล: สแกนกระเป๋าใหม่ %d รายการ"):format(#labels))
    end)
    button(sS, "ล้างที่ติ๊กทั้งหมด", nil, function()
        c.picks = {}
        UIS.set("APLAucPicks", {})
        pcall(function() pickDD:SetValue({}) end)
    end)
    slider(sS, "APLAucSellGap", "ความไวส่งประมูล (วินาที)", "ส่งซ้ำทุกกี่วิจนกว่าเกมจะรับ • เกมรับได้ห่างกันอย่างน้อย ~2 วิ เร็วกว่านั้นเกมตอบว่าเร็วไปแล้วลองใหม่รอบถัดไป", 1, 0.1, 5, 1, function(v) c.sellGap = v end)
    input(sS, "APLAucSellPrice", "ราคาเริ่มต่อชิ้น (ไม่ต้องใส่ก็ได้)", "0 = ราคาแนะนำต่ำสุดของเกม • ของในกระเป๋าคูณจำนวนให้", "0", true, function(v) c.sellPrice = tonumber(v) or 0 end)
    input(sS, "APLAucSellBuyNow", "ราคาซื้อทันทีต่อชิ้น (ไม่ต้องใส่ก็ได้)", "0 = ไม่ตั้ง BUY NOW", "0", true, function(v) c.sellBuyNow = tonumber(v) or 0 end)
    local hrs = {}
    for _, h in ipairs(X.AUC.mod and X.AUC.mod.Hours or { 0.25, 0.5, 1, 2 }) do table.insert(hrs, tostring(h * 60) .. " นาที") end
    dropdown(sS, "APLAucHours", "ระยะเวลาประมูล", nil, hrs, #hrs, function(v)
        local list = X.AUC.mod and X.AUC.mod.Hours or { 0.25, 0.5, 1, 2 }
        c.sellHours = list[indexIn(hrs, v)] or list[#list]
    end)
    button(sS, "ลงขาย 1 ชิ้นตอนนี้", nil, function() X.AUC.sellTick() end)
    task.spawn(function()
        while alive() do
            pcall(function()
                local d = data()
                aPara:SetDesc(("เพชร: %s\nซื้อ: %s\nขาย: %s\nรับกล่องจดหมายแล้ว %d ครั้ง"):format(
                    tostring(d and d.gems or "-"), tostring(X.AUC.stat), tostring(X.AUC.sellStat), X.AUC.claimed))
            end)
            task.wait(2)
        end
    end)
end)
------------------------------------------------ เทรด
buildTab("เทรด", function()
    local tradePara = para(Tabs.trade, "สถานะเทรด")
    task.spawn(function()
        while alive() and not Fluent.Unloaded do
            if tradePara then pcall(function()
                tradePara:SetDesc(("เทรดให้: %s\n%s\nส่งไปแล้ว %d อย่าง • รับแล้ว %d ครั้ง"):format(tostring(TR.target or "-"), TR.stat, TR.given, TR.received))
            end) end
            task.wait(0.5)
        end
    end)

    local sG = Tabs.trade:AddSection("1. ตัวรอง: ส่งของให้ตัวหลัก")
    local names, ids = { "-" }, {}
    local dd = dropdown(sG, "APLTradeTarget", "เทรดให้ใคร", "รายชื่อคนในเซิร์ฟนี้ (กดรีเฟรชถ้าไม่เจอ)", names, 1, function(v)
        TR.target = ids[v] and v or nil
        TR.targetId = ids[v]
    end)
    local function refresh()
        names, ids = {}, {}
        for _, pl in ipairs(TR.players()) do table.insert(names, pl.name); ids[pl.name] = pl.id end
        if #names == 0 then names = { "-" } end
        pcall(function() dd:SetValues(names) end)
        if TR.target and ids[TR.target] then
            pcall(function() dd:SetValue(TR.target) end)
        else
            TR.target, TR.targetId = nil, nil
            pcall(function() dd:SetValue(names[1]) end)
        end
    end
    button(sG, "รีเฟรชรายชื่อ", nil, refresh)
    task.defer(refresh)
    toggle(sG, "APLTradeEgg", "ส่งไอเทม / ไข่ / ถุง", "ของในหน้า + ITEM ของเกม", true, function(v) TR.send.egg = v end)
    toggle(sG, "APLTradeGear", "ส่งเกียร์", "เฉพาะชิ้นที่ไม่ได้ใส่อยู่", true, function(v) TR.send.gear = v end)
    toggle(sG, "APLTradePet", "ส่งสัตว์เลี้ยง", "ไม่ส่งตัวที่ใช้อยู่", true, function(v) TR.send.pet = v end)
    toggle(sG, "APLTradeChar", "ส่งตัวละคร", "⚠ ไม่ส่งตัวที่อยู่ในทีม", false, function(v) TR.send.char = v end)
    button(sG, "เทรดตอนนี้", "ขอเทรด -> ใส่ของที่ติ๊กไว้ทั้งหมด -> กดพร้อม", function() TR.giveOnce() end)
    toggle(sG, "APLTradeAutoGive", "▶ เทรดให้ตัวหลัก", "วนเทรดไปเรื่อยๆ ทุก 5 วิ จนกว่าของที่ติ๊กไว้จะหมด", false, function(v) TR.autoGive = v end)

    local sR = Tabs.trade:AddSection("2. ตัวหลัก: รับเทรดจากตัวรอง")
    safe("ช่องชื่อที่อนุญาต", function()
        sR:AddInput("APLTradeAllow", { Title = "ชื่อตัวรองที่อนุญาต (ไม่ต้องใส่ก็ได้)", Description = "ว่าง = รับจากทุกคน • ใส่ชื่อ = รับเฉพาะชื่อนั้น คั่นด้วย , หรือเว้นวรรค", Default = "", Finished = false })
            :OnChanged(function(v)
                TR.allow = {}
                for n in tostring(v):gmatch("[^,%s]+") do TR.allow[n:lower()] = true end
            end)
    end)
    toggle(sR, "APLTradeAutoAccept", "▶ รับเทรดจากตัวรอง", "กดรับคำขอ + กดพร้อมให้เอง เฉพาะตอนเราไม่ได้ใส่ของ (ไม่มีทางเสียของ) • ไม่ใส่ชื่อ = รับทุกคน", false, function(v) TR.autoAccept = v end)
end)
buildTab("ตั้งค่า", function()
    local sR = Tabs.misc:AddSection("0. บันทึก / รีเซ็ตปุ่ม")
    local savePara = para(Tabs.misc, "การบันทึก")
    pcall(function() savePara:SetDesc("เปิด/ปิดปุ่มไหน หรือเปลี่ยนค่าอะไร = บันทึกให้อัตโนมัติทันที (แยกไฟล์ตามไอดี ตัวหลักส่งค่าให้ไอดีรอง)") end)
    task.spawn(function()
        while alive() do
            pcall(function() savePara:SetDesc(("บันทึกอัตโนมัติทุกครั้งที่กดปุ่ม/เปลี่ยนค่า • บันทึกล่าสุด: %s%s"):format(tostring(stat.savedAt or "ยังไม่มีการเปลี่ยน"),
                canSaveHere() and "" or " • ⚠ ตัวรันนี้บันทึกไฟล์ไม่ได้")) end)
            task.wait(2)
        end
    end)
    local resetAsk = 0
    button(sR, "🔄 รีเซ็ตปุ่มทั้งหมด (ปิดทุกปุ่ม)", "กด 2 ครั้งภายใน 5 วิ • ปิดไก่ตัน + ปิดสวิตช์ทุกแท็บ แล้วบันทึก • ค่าตัวเลข / ข้อความ (webhook, โค้ด) ไม่ถูกล้าง", function()
        if os.clock() - resetAsk > 5 then
            resetAsk = os.clock()
            pcall(function() Fluent:Notify({ Title = "รีเซ็ตปุ่มทั้งหมด?", Content = "กดอีกครั้งภายใน 5 วิ เพื่อยืนยัน", Duration = 5 }) end)
            return
        end
        resetAsk = 0
        if kt.on then setToggle("APLKaitun", false) end
        local n = 0
        for id, o in pairs(env.APLFluent.Options or {}) do
            local ok, v = pcall(function() return o.Value end)
            if ok and v == true then setToggle(id, false); n += 1 end
        end
        for k, v in pairs(kt) do if type(v) == "boolean" and k ~= "hud" then kt[k] = false end end
        ktSave()
        log(("รีเซ็ตแล้ว: ปิด %d ปุ่ม"):format(n))
        pcall(function() Fluent:Notify({ Title = "รีเซ็ตแล้ว", Content = ("ปิด %d ปุ่ม และบันทึกแล้ว"):format(n), Duration = 6 }) end)
    end)
    local sM = Tabs.misc:AddSection("1. เซิร์ฟเวอร์ / กันหลุด")
    toggle(sM, "APLAfk", "▶ กันหลุด AFK", "เกมจะย้ายเซิร์ฟเองถ้าไม่ขยับ ~18 นาที", false, function(v) cfg.antiAfk = v end)
    button(sM, "เข้าเซิร์ฟใหม่ (Rejoin)", nil, function() TeleportService:Teleport(game.PlaceId, LocalPlayer) end)
    button(sM, "ย้ายไปเซิร์ฟอื่น (Server Hop)", "สุ่มเซิร์ฟที่ยังไม่เต็ม", function() serverHop() end)
    local jobText = ""
    safe("ช่อง Job ID", function()
        sM:AddInput("APLJobId", { Title = "Job ID", Description = "วาง Job ID ของเซิร์ฟที่อยากเข้า", Default = "", Finished = false })
            :OnChanged(function(v) jobText = v end)
    end)
    button(sM, "เข้าเซิร์ฟตาม Job ID", nil, function()
        local id = jobText:match("[%w%-]+")
        if id then TeleportService:TeleportToPlaceInstance(game.PlaceId, id, LocalPlayer) end
    end)
    button(sM, "คัดลอก Job ID เซิร์ฟนี้", nil, function()
        if typeof(setclipboard) == "function" then setclipboard(game.JobId) end
        log("Job ID: " .. game.JobId)
    end)
    local sD = Tabs.misc:AddSection("2. แจ้งเตือน Discord")
    safe("Webhook", function()
        sD:AddInput("APLWebhook", { Title = "ลิงก์ Webhook", Description = "ช่องใน Discord > ตั้งค่า > Integrations > Webhooks > Copy URL", Default = kt.webhook, Finished = true })
            :OnChanged(function(v)
                if v ~= kt.webhook then
                    kt.webhook = v; ktSave()
                    -- เก็บลิงก์ไว้ให้ทุกจอใช้ร่วมกัน (เฉพาะตอนรันเองบนตัวหลัก)
                    if canSaveHere() and tostring(v):find("/api/webhooks/") then
                        pcall(function()
                            if makefolder and not (isfolder and isfolder("APL")) then makefolder("APL") end
                            writefile("APL/webhook.txt", tostring(v))
                        end)
                    end
                end
            end)
    end)
    toggle(sD, "APLWebhookOn", "▶ ส่งสถานะเข้า Discord", "ทำงานอยู่ไหม • เพชร/เลเวล/พลังที่ได้ • ของที่ได้ • ชนะ/แพ้ • แจ้งทันทีถ้าหลุด • จอจาก Roblox Manager ส่งเองถ้ามีลิงก์", kt.webhookOn, function(v) kt.webhookOn = v; ktSave() end)
    slider(sD, "APLWebhookEvery", "ส่งทุกกี่นาที", "", kt.webhookEvery, 5, 180, 0, function(v) kt.webhookEvery = v; ktSave() end)
    button(sD, "ส่งทดสอบตอนนี้", nil, function() X.webhook(true) end)

    local sX = Tabs.misc:AddSection("3. สคริปต์")
    button(sX, "หยุดทุกอย่าง", "ปิดทุกสวิตช์ ▶ ที่เปิดอยู่ (ไม่ปิดหน้าต่าง)", function()
        for _, id in ipairs({ "APLKaitun", "APLStoryLoop", "APLRaidLoop", "APLRushLoop", "APLElemLoop", "APLWbLoop", "APLSumLoop", "APLClaimLoop", "APLTavernLoop", "APLTeamAuto", "APLGearAuto", "APLGearUp", "APLScrollAuto", "APLDupeAuto", "APLAwakenAuto", "APLSecretAuto", "APLGearBreak", "APLCrestLoop", "APLRamenLoop", "APLPetLoop", "APLGuildLoop", "APLShopLoop", "APLTradeAutoGive", "APLTradeAutoAccept", "APLSalvage", "APLPetBest", "APLGuildBoss" }) do
            pcall(function() Fluent.Options[id]:SetValue(false) end)
        end
    end)
    button(sX, "ปิดสคริปต์", nil, function()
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
if kt.autoStart or (kt.altKaitun and not SHARE.isMain()) then
    task.delay(3, function() if alive() and not kt.on then setToggle("APLKaitun", true) end end)
end
pcall(function()
    Fluent:Notify({ Title = "อนิเมะพิกเซลเลเจนด์ " .. VERSION, Content = uiErrors > 0
        and ("โหลดแล้ว แต่มี %d ปุ่มสร้างไม่ได้ ดูแท็บสถานะ"):format(uiErrors)
        or ("โหลดแล้ว • กด H ซ่อน/โชว์ • " .. (canSaveHere() and "✅ บันทึกการตั้งค่าได้" or ("❌ " .. select(2, canSaveHere())))), Duration = 8 })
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
        local rinfo = ""
        pcall(function()
            local pd = Raid.Diffs[raidPickDiff()]
            rinfo = ("\nพลังทีม %d • ระดับที่จะลง %s (แนะนำ %d)"):format(raidTeamPower(d), pd and pd.name or "-", pd and tonumber(pd.rec) or 0)
            if raidResting() then rinfo = rinfo .. ("\nRaid พักอยู่ อีก %d นาที"):format(math.ceil((raidRestUntil - os.clock()) / 60)) end
        end)
        setP(raidPara, ("ตอนนี้: %s\nRaid: %s (รอบ %d ชนะ %d)%s\nBoss Rush: %s%s\nElem: %s\nWorld Boss: %s"):format(
            where, stat.raid, stat.raidRuns, stat.raidWin, rinfo, stat.rush,
            left and (left > 0 and ("\nคูลดาวน์ Rush อีก %d นาที"):format(math.ceil(left / 60)) or "\nRush พร้อมลง") or "",
            stat.elem, stat.wb))
        setP(sumPara, ("เพชร: %d\n%s"):format(gems, stat.summon))
        setP(rewPara, ("รางวัล: %s\nTavern: %s\nส่งภารกิจ: %s\nโค้ด:\n%s"):format(stat.claim, stat.tavern, stat.tavernSend, stat.code))
        setP(allPara, ("ตอนนี้: %s • เพชร %d%s\nStory %d รอบ • Raid %d รอบ • สุ่ม %d • รางวัล %d • Tavern %d\nปุ่มที่สร้างไม่ได้: %d\nบันทึกค่า: %s%s"):format(
            where, gems, nd, stat.storyRuns, stat.raidRuns, stat.rolls, stat.claims, stat.tavernGot, uiErrors,
            canSaveHere() and "✅ " or "❌ ", select(2, canSaveHere()) .. (stat.savedAt and (" • ล่าสุด " .. stat.savedAt) or "")
                .. (SHARE.isMain() and "\nตัวหลัก: ไอดีอื่นใช้ค่าจากจอนี้" or ((SHARE.usedKt or SHARE.usedUi) and "\nใช้ค่าจากตัวหลัก" or "\nยังไม่มีค่าจากตัวหลัก (เปิดสคริปต์บนตัวหลักก่อน)"))))
        setP(heroPara, ("ทีม: %s\nเกียร์: %s\nอัปตัว: %s\n%s\nตีบวกชิ้นหลัก: %s\n%s • บอสลับโผล่ %d ครั้ง สู้ %d ครั้ง"):format(
            stat.hero, stat.gear, stat.level, tostring(stat.dupe or ("ตัวซ้ำ: " .. (cfg.dupeAuto and "รอรอบแรก (ทุก 30 วิ)" or "ยังไม่เปิด ▶ เพิ่มเกรดด้วยตัวซ้ำ"))),
            tostring(stat.gearStack or "-") .. "\nตีเหล็ก: " .. tostring(stat.smith or "-") .. "\nBond: " .. tostring(stat.bond or "-") .. "\nSkill Tree: " .. tostring(stat.skill or "-") .. "\nรอบอัปตัวล่าสุด: " .. tostring(stat.upAt or "ยังไม่รัน") .. "\n" .. tostring(stat.scrollInfo or ("ม้วน XP: " .. (cfg.scrollAuto and "รอรอบแรก" or "ยังไม่เปิด ▶ อัปเลเวลจนตัน"))) .. (stat.scrollMsg and ("\nม้วน XP ใช้ไม่ได้: " .. stat.scrollMsg) or "")
                .. (stat.awakenMsg and ("\nAwaken ไม่ได้: " .. stat.awakenMsg) or "") .. (stat.heroErr and ("\nข้อผิดพลาด: " .. stat.heroErr) or ""),
            stat.secret, stat.secretSeen, stat.secretFought))
        setP(ktPara, ("%s • %s\nกำลังทำ: %s\nชนะ %d แพ้ %d • ดันผ่าน %d ด่าน • แพ้ติด %d/%d%s\nเพชร %d • สุ่มแล้ว %d • บอสลับ %d" .. (kt.gearPlan and ktState.gear and ("\n" .. ktState.gear) or "") .. (kt.raidPlan and ktState.raid and ("\n" .. ktState.raid .. "\nRaid ล่าสุด: " .. tostring(stat.raid):gsub("%%", "%%%%")) or "")):format(
            kt.on and "🟢 ทำงาน" or "⚪ ปิดอยู่", kt.on and fmtTime(os.clock() - ktState.start) or "-", ktState.doing,
            ktState.wins, ktState.loses, ktState.pushed, ktState.loseStreak, kt.loseLimit,
            farming() and ("\n🔁 ฟาร์มอยู่ อีก %d นาที"):format(math.ceil((ktState.farmUntil - os.clock()) / 60)) or "",
            gems, stat.rolls, stat.secretFought))
        setP(extraPara, ("Crest token: %d\nCrest: %s\nราเมง: %s\nไข่: %s\nขายสัตว์เลี้ยง: %s\nสัตว์เลี้ยง: %s\nกิลด์: %s\nบอสกิลด์: %s\nร้าน: %s\nย่อยเกียร์: %s\nDiscord: %s"):format(
            d and tonumber(d.crestTokens) or 0, stat.crest, stat.ramen, stat.pet, tostring(stat.petSell or "-"), tostring(stat.petBest or "-"), stat.guild,
            tostring(stat.guildBoss or "-"), stat.shop, tostring(stat.salvage or "-"), tostring(stat.webhook or "-")))
        setP(logPara, #logs > 0 and table.concat(logs, "\n") or "-")
        task.wait(0.5)
    end
    if alive() then env.APLRun += 1 end
end)
