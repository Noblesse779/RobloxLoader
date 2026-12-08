-- [UPD3] อนิเมะพิกเซลเลเจนด์ (Anime Pixel Legends) | PlaceId 127888232241302
-- อ่านจากดั้มเกม:
--   เกมเล่นผ่านเมนูทั้งหมด คุยกับเซิร์ฟผ่าน ReplicatedStorage.Shared.Net
--     Net.Func(ชื่อ):InvokeServer(...)  /  Net.Event(ชื่อ):FireServer(...)
--   ข้อมูลผู้เล่นทั้งหมดอยู่ใน require(Client.UI).Data()  (gems, story, opts, tav, rushClearAt ...)
--   Story  : Func("Story"):InvokeServer("start", ด่าน, ระดับ)   ด่านถัดไป = Story.Continue(data)
--            Event("Setting"):FireServer("storyAuto", true | "repeat")  = ออโต้ของเกมเอง
--   สู้ออโต้: Event("Setting"):FireServer("auto", true)
--   Raid   : Event("Setting"):FireServer("raidAuto", true)
--   Boss Rush: Func("Rush"):InvokeServer("start", id)  คูลดาวน์ BossRush.RestLeft(data.rushClearAt, now)
--            Event("Setting"):FireServer("opt", {"rushAuto", true})
--   World Boss: Func("WorldBoss"):InvokeServer("fight") / ("openbag")
--   รับรางวัล: Func("Claim"):InvokeServer("daily"|"bonus"|"offline"|"all"|"group")
--   Tavern : Func("Tavern"):InvokeServer("collect", "s1") เมื่อภารกิจครบเวลา (Tavern.Runs)
--   สุ่ม    : UI.DoRoll(จำนวน, แบนเนอร์) ของเกมเอง  ราคา Defs.SummonCost(data, จำนวน)
--   โค้ด    : Func("Code"):InvokeServer(โค้ด)
--   AFK    : เกมย้ายเซิร์ฟเองเมื่อไม่ขยับ ~18 นาที (Defs.Afk.rejoinAt = 1080)
-- ไม่แตะรีโมท AddCurrency / GiveGems / GiveUnit / UnlockAll / Admin
-- ทุกฟังก์ชันเริ่มที่ "ปิด"

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local VirtualUser = game:GetService("VirtualUser")
local LocalPlayer = Players.LocalPlayer

local env = (typeof(getgenv) == "function" and getgenv()) or _G
env.APLRun = (env.APLRun or 0) + 1
local RUN = env.APLRun
local function alive() return env.APLRun == RUN end

local function req(path)
    local ok, m = pcall(require, path)
    if ok then return m end
    return nil
end

local Net = req(RS:WaitForChild("Shared"):WaitForChild("Net"))
local Story = req(RS.Shared:WaitForChild("Story"))
local Defs = req(RS.Shared:WaitForChild("Defs"))
local BossRush = req(RS.Shared:WaitForChild("BossRush"))
local Tavern = req(RS.Shared:WaitForChild("Tavern"))
local Client = RS:WaitForChild("Client")
local UI = req(Client:WaitForChild("UI"))
local StoryUI = req(Client:WaitForChild("StoryUI"))
local RaidUI = req(Client:WaitForChild("RaidUI"))
local BossRushUI = req(Client:WaitForChild("BossRushUI"))
local SecretUI = req(Client:WaitForChild("SecretUI"))
local DungeonUI = req(Client:WaitForChild("DungeonUI"))
local ElemRushUI = req(Client:WaitForChild("ElemRushUI"))

local cfg = {
    story = false, storyMode = "ไล่ด่านถัดไป",
    autoBattle = false,
    raid = false,
    rush = false, rushId = nil,
    wboss = false, wbossEvery = 300,
    claim = false,
    tavern = false,
    summon = false, summonCount = 10, keepGems = 0, skipAnim = false,
    antiAfk = false,
}
local stat = {
    story = "-", rush = "-", wboss = "-", claim = "-", tavern = "-", summon = "-", code = "-",
    rolls = 0, claims = 0, tavernGot = 0,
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

-- ว่างอยู่ไหม (ไม่ได้อยู่ใน Story/Raid/Rush/Secret/Dungeon/Elem)  โหมด Infinite = ว่าง
local wbLockUntil = 0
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
    if check(SecretUI, "InFight") then return "Secret" end
    if check(DungeonUI, "InFight") then return "Dungeon" end
    if check(ElemRushUI, "InFight") then return "Elem Rush" end
    if os.clock() < wbLockUntil then return "World Boss" end
    return nil
end

---------------------------------------------------------------- Story
local lastStoryTry = 0
local function storyAutoValue()
    if not cfg.story then return false end
    return cfg.storyMode == "เล่นด่านเดิมซ้ำ" and "repeat" or true
end
local function applyStoryAuto()
    local v = storyAutoValue()
    local d = data()
    if d then d.storyAuto = v end
    fire("Setting", "storyAuto", v)
end

local function startStory()
    local d = data()
    if not (d and Story) then stat.story = "ยังไม่ได้ข้อมูลผู้เล่น"; return end
    local ok, diff, stage = pcall(Story.Continue, d)
    if not ok or not stage then stat.story = "หาด่านไม่ได้"; return end
    if cfg.storyMode == "เล่นด่านเดิมซ้ำ" then
        -- ด่านล่าสุดที่ปลดล็อก (ถ้าผ่านหมดแล้ว = ด่านสุดท้าย)
        local ok2, s2 = pcall(Story.Next, Story.Prog(d, diff))
        if ok2 and s2 then stage = s2 end
    end
    local r, err = invoke("Story", "start", stage, diff)
    local st = Story.Stage and Story.Stage(stage)
    local dname = Story.Diffs and Story.Diffs[diff] and Story.Diffs[diff].name or tostring(diff)
    stat.story = ("เริ่ม %s %s: %s"):format(dname, st and st.code or ("ด่าน " .. stage), msgOf(r, err))
end

---------------------------------------------------------------- Boss Rush
local function rushReady()
    local d = data()
    if not (d and BossRush and BossRush.RestLeft) then return false, 0 end
    local ok, left = pcall(BossRush.RestLeft, d.rushClearAt, serverNow())
    if not ok then return false, 0 end
    return left <= 0, left
end
local function startRush()
    local id = cfg.rushId or (BossRush and BossRush.Rushes and BossRush.Rushes[1] and BossRush.Rushes[1].id)
    if not id then stat.rush = "ไม่มีรายการ Rush"; return end
    local r, err = invoke("Rush", "start", id)
    stat.rush = ("เริ่ม %s: %s"):format(tostring(id), msgOf(r, err))
end

---------------------------------------------------------------- World Boss
local lastWb = 0
local function fightWorldBoss()
    lastWb = os.clock()
    local r, err = invoke("WorldBoss", "fight")
    stat.wboss = "สู้: " .. msgOf(r, err)
    if type(r) == "table" and r.ok then wbLockUntil = os.clock() + 150 end
    task.delay(2, function() invoke("WorldBoss", "openbag") end)
end
-- จบการสู้บอสโลก = ปลดล็อก
pcall(function()
    RS.Remotes:WaitForChild("Battle").OnClientEvent:Connect(function(kind)
        if type(kind) == "string" and kind:lower():find("end") and os.clock() < wbLockUntil then
            wbLockUntil = os.clock() + 3
        end
    end)
end)

---------------------------------------------------------------- ตัวจัดคิว (เริ่มได้ทีละโหมดเมื่อว่าง)
task.spawn(function()
    while alive() do
        pcall(function()
            local where = busyWhere()
            if where then return end
            local now = os.clock()
            if cfg.wboss and now - lastWb >= cfg.wbossEvery then
                fightWorldBoss()
                return
            end
            if cfg.rush then
                local ready, left = rushReady()
                if ready then startRush() return end
                stat.rush = ("คูลดาวน์อีก %d นาที"):format(math.ceil((left or 0) / 60))
            end
            if cfg.story and now - lastStoryTry >= 8 then
                lastStoryTry = now
                startStory()
            end
        end)
        task.wait(2)
    end
end)

---------------------------------------------------------------- รับรางวัล / Tavern
local CLAIMS = { "daily", "bonus", "offline", "all", "group" }
task.spawn(function()
    while alive() do
        if cfg.claim then
            local got = 0
            for _, k in ipairs(CLAIMS) do
                local r = invoke("Claim", k)
                if type(r) == "table" and r.ok then got += 1 end
                task.wait(0.4)
            end
            stat.claims += got
            stat.claim = ("รอบล่าสุดได้ %d อย่าง (รวม %d) %s"):format(got, stat.claims, os.date("%H:%M"))
        end
        if cfg.tavern then
            local d = data()
            if d and Tavern and Tavern.Runs then
                local ok, runs = pcall(Tavern.Runs, d, Tavern.Now and Tavern.Now() or nil)
                local done, waiting = 0, 0
                if ok then
                    for _, run in ipairs(runs) do
                        if run.left <= 0 then
                            local r = invoke("Tavern", "collect", run.slot)
                            if type(r) == "table" and r.ok then done += 1 end
                            task.wait(0.5)
                        else
                            waiting += 1
                        end
                    end
                end
                stat.tavernGot += done
                stat.tavern = ("เก็บแล้ว %d • กำลังไป %d"):format(stat.tavernGot, waiting)
            else
                stat.tavern = "ยังไม่ได้ข้อมูลผู้เล่น"
            end
        end
        local t = os.clock() + 90
        while alive() and os.clock() < t do task.wait(0.5) end
    end
end)

---------------------------------------------------------------- สุ่มตัวละคร
task.spawn(function()
    while alive() do
        if cfg.summon then
            pcall(function()
                local d = data()
                if not (d and UI and UI.DoRoll and Defs and Defs.SummonCost) then
                    stat.summon = "ใช้ระบบสุ่มของเกมไม่ได้"
                    return
                end
                local cost = Defs.SummonCost(d, cfg.summonCount)
                local gems = tonumber(d.gems) or 0
                if gems - cost < cfg.keepGems then
                    stat.summon = ("เพชรไม่พอ (มี %d ต้องใช้ %d เก็บไว้ %d)"):format(gems, cost, cfg.keepGems)
                    return
                end
                if UI.DoRoll(cfg.summonCount, nil) then
                    stat.rolls += cfg.summonCount
                    stat.summon = ("สุ่มแล้ว %d ครั้ง • เพชรเหลือ ~%d"):format(stat.rolls, gems - cost)
                end
            end)
        end
        task.wait(1.5)
    end
end)

---------------------------------------------------------------- กันหลุด AFK
LocalPlayer.Idled:Connect(function()
    if not (alive() and cfg.antiAfk) then return end
    pcall(function() VirtualUser:CaptureController(); VirtualUser:ClickButton2(Vector2.new()) end)
end)
task.spawn(function()
    while alive() do
        if cfg.antiAfk then
            pcall(function() VirtualUser:CaptureController(); VirtualUser:ClickButton2(Vector2.new()) end)
        end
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
local ok, Fluent = pcall(loadFluent, true)
if not ok or typeof(Fluent) ~= "table" then ok, Fluent = pcall(loadFluent, false) end
if not ok or typeof(Fluent) ~= "table" then
    warn("[APL] โหลดหน้าต่างไม่ได้: " .. tostring(Fluent))
    return
end
if env.APLFluent then pcall(function() env.APLFluent:Destroy() end) end
env.APLFluent = Fluent

local Window = Fluent:CreateWindow({
    Title = "อนิเมะพิกเซลเลเจนด์",
    SubTitle = "ฟาร์มอัตโนมัติ",
    TabWidth = 150,
    Size = UDim2.fromOffset(580, 440),
    Acrylic = false,
    Theme = "Darker",
    MinimizeKey = Enum.KeyCode.H,
})
local Tabs = {
    farm = Window:AddTab({ Title = "ฟาร์ม", Icon = "swords" }),
    summon = Window:AddTab({ Title = "สุ่ม", Icon = "sparkles" }),
    reward = Window:AddTab({ Title = "รางวัล", Icon = "gift" }),
    misc = Window:AddTab({ Title = "อื่นๆ", Icon = "settings" }),
}

-- ฟาร์ม
local sStory = Tabs.farm:AddSection("Story")
sStory:AddToggle("APLStory", {
    Title = "ฟาร์ม Story อัตโนมัติ",
    Description = "เปิดออโต้ของเกม + ว่างเมื่อไหร่เริ่มด่านให้เอง (แพ้แล้วเกมเด้งไป Infinite ก็เริ่มใหม่ให้)",
    Default = false,
}):OnChanged(function(v) cfg.story = v; applyStoryAuto() end)
sStory:AddDropdown("APLStoryMode", {
    Title = "โหมด",
    Description = "ไล่ด่านถัดไป = ผ่านแล้วไปด่านต่อ • เล่นด่านเดิมซ้ำ = ฟาร์มด่านล่าสุด",
    Values = { "ไล่ด่านถัดไป", "เล่นด่านเดิมซ้ำ" },
    Multi = false,
    Default = 1,
}):OnChanged(function(v) cfg.storyMode = v; if cfg.story then applyStoryAuto() end end)

local sFight = Tabs.farm:AddSection("การสู้ / โหมดอื่น")
sFight:AddToggle("APLAuto", {
    Title = "สู้อัตโนมัติ (ปุ่ม AUTO ของเกม)",
    Default = false,
}):OnChanged(function(v)
    local d = data(); if d then d.auto = v end
    fire("Setting", "auto", v)
end)
sFight:AddToggle("APLRaid", {
    Title = "Raid อัตโนมัติ (AUTO RAID ของเกม)",
    Description = "ต้องเป็นหัวปาร์ตี้ เปิดห้อง Raid เองครั้งแรก แล้วเกมจะลงซ้ำให้",
    Default = false,
}):OnChanged(function(v)
    cfg.raid = v
    local d = data(); if d then d.raidAuto = v end
    fire("Setting", "raidAuto", v)
end)

local rushNames, rushIds = {}, {}
if BossRush and BossRush.Rushes then
    for _, r in ipairs(BossRush.Rushes) do
        local n = tostring(r.name or r.id)
        table.insert(rushNames, n)
        rushIds[n] = r.id
    end
end
sFight:AddToggle("APLRush", {
    Title = "Boss Rush อัตโนมัติ",
    Description = "คูลดาวน์หมดเมื่อไหร่ เริ่มให้ทันที + เปิด rushAuto ของเกม",
    Default = false,
}):OnChanged(function(v)
    cfg.rush = v
    local d = data()
    if d then d.opts = type(d.opts) == "table" and d.opts or {}; d.opts.rushAuto = v end
    fire("Setting", "opt", { "rushAuto", v })
end)
if #rushNames > 0 then
    cfg.rushId = rushIds[rushNames[1]]
    sFight:AddDropdown("APLRushId", {
        Title = "เลือก Rush", Values = rushNames, Multi = false, Default = 1,
    }):OnChanged(function(v) cfg.rushId = rushIds[v] end)
end
sFight:AddToggle("APLWBoss", {
    Title = "World Boss อัตโนมัติ",
    Description = "ลงสู้ตามรอบเวลา + เปิดกระเป๋ารางวัลบอสให้",
    Default = false,
}):OnChanged(function(v) cfg.wboss = v; if v then lastWb = 0 end end)
sFight:AddSlider("APLWBEvery", {
    Title = "ลง World Boss ทุกกี่นาที", Default = 5, Min = 1, Max = 60, Rounding = 0,
}):OnChanged(function(v) cfg.wbossEvery = v * 60 end)
local farmPara = Tabs.farm:AddParagraph({ Title = "สถานะ", Content = "-" })

-- สุ่ม
local sSum = Tabs.summon:AddSection("สุ่มตัวละคร (ใช้เพชรที่มี)")
sSum:AddToggle("APLSummon", {
    Title = "สุ่มอัตโนมัติ",
    Description = "ใช้ระบบสุ่มของเกม แบนเนอร์ปกติ หยุดเองเมื่อเพชรเหลือถึงที่ตั้งไว้",
    Default = false,
}):OnChanged(function(v) cfg.summon = v end)
sSum:AddDropdown("APLSumCount", {
    Title = "ครั้งละ", Values = { "1", "10", "50" }, Multi = false, Default = 2,
}):OnChanged(function(v) cfg.summonCount = tonumber(v) or 10 end)
sSum:AddInput("APLKeep", {
    Title = "เก็บเพชรไว้อย่างน้อย", Default = "0", Numeric = true, Finished = true,
}):OnChanged(function(v) cfg.keepGems = tonumber(v) or 0 end)
sSum:AddToggle("APLSkipAnim", {
    Title = "ข้ามแอนิเมชันตอนสุ่ม (AUTO SKIP ของเกม)", Default = false,
}):OnChanged(function(v)
    pcall(function()
        if UI and UI.AutoSkipOn and UI.ToggleAutoSkip and (UI.AutoSkipOn() == true) ~= v then UI.ToggleAutoSkip() end
    end)
end)
local sumPara = Tabs.summon:AddParagraph({ Title = "สถานะ", Content = "-" })

-- รางวัล
local sRew = Tabs.reward:AddSection("รับของฟรี")
sRew:AddToggle("APLClaim", {
    Title = "รับรางวัลอัตโนมัติ",
    Description = "รายวัน • โบนัส • ออฟไลน์ • ภารกิจ/ความสำเร็จ (CLAIM ALL) • กลุ่ม  ทุก 90 วิ",
    Default = false,
}):OnChanged(function(v) cfg.claim = v end)
sRew:AddToggle("APLTavern", {
    Title = "เก็บภารกิจ Tavern อัตโนมัติ",
    Description = "ภารกิจที่ส่งไปครบเวลาแล้ว เก็บรางวัลให้ (ส่งภารกิจใหม่ต้องเลือกทีมเอง)",
    Default = false,
}):OnChanged(function(v) cfg.tavern = v end)
local codeText = ""
sRew:AddInput("APLCodes", {
    Title = "โค้ด", Description = "ใส่ได้หลายโค้ด คั่นด้วย , หรือเว้นวรรค", Default = "", Finished = false,
}):OnChanged(function(v) codeText = v end)
sRew:AddButton({
    Title = "แลกโค้ด",
    Callback = function()
        task.spawn(function()
            local res = {}
            for code in codeText:gmatch("[^,%s]+") do
                local r, err = invoke("Code", code)
                table.insert(res, code .. ": " .. msgOf(r, err))
                task.wait(0.6)
            end
            stat.code = #res > 0 and table.concat(res, "\n") or "ยังไม่ได้ใส่โค้ด"
        end)
    end,
})
local rewPara = Tabs.reward:AddParagraph({ Title = "สถานะ", Content = "-" })

-- อื่นๆ
local sMisc = Tabs.misc:AddSection("ตัวช่วย")
sMisc:AddToggle("APLAfk", {
    Title = "กันหลุด AFK",
    Description = "เกมจะย้ายเซิร์ฟเองถ้าไม่ขยับ ~18 นาที เปิดอันนี้ไว้ฟาร์มยาวได้",
    Default = false,
}):OnChanged(function(v) cfg.antiAfk = v end)
sMisc:AddButton({
    Title = "ปิดสคริปต์",
    Description = "หยุดทุกอย่าง (ออโต้ที่ตั้งในเกมจะยังอยู่ ปิดสวิตช์ก่อนถ้าไม่อยากให้ค้าง)",
    Callback = function()
        env.APLRun = (env.APLRun or 0) + 1
        pcall(function() Fluent:Destroy() end)
    end,
})

Window:SelectTab(1)
Fluent:Notify({ Title = "อนิเมะพิกเซลเลเจนด์", Content = "โหลดแล้ว • กด H ซ่อน/โชว์", Duration = 5 })

task.spawn(function()
    while alive() and not Fluent.Unloaded do
        pcall(function()
            local d = data()
            local gems = d and tonumber(d.gems) or 0
            local where = busyWhere() or "ว่าง / Infinite"
            farmPara:SetDesc(("ตอนนี้: %s  •  เพชร: %d%s\nStory: %s\nBoss Rush: %s\nWorld Boss: %s"):format(
                where, gems, d and "" or "  (ยังไม่ได้ข้อมูลผู้เล่น)", stat.story, stat.rush, stat.wboss))
            sumPara:SetDesc(("เพชร: %d\n%s"):format(gems, stat.summon))
            rewPara:SetDesc(("รางวัล: %s\nTavern: %s\nโค้ด:\n%s"):format(stat.claim, stat.tavern, stat.code))
        end)
        task.wait(0.5)
    end
    if alive() then env.APLRun += 1 end
end)
