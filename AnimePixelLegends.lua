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
-- หน้าต่างสร้างเองในสคริปต์ (ไม่ใช้ไลบรารีภายนอก)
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

-- สวิตช์ในหน้าต่าง (ให้ลูปปิดสวิตช์ตัวเองได้)
local Toggles = {}
local function setToggle(id, v)
    local t = Toggles[id]
    if t then pcall(t.set, v) end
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
                setToggle("APLStoryLoop", false)
            end
            if cfg.storyMax > 0 and stat.storyRuns >= cfg.storyMax and cfg.storyLoop then
                cfg.storyLoop = false
                stat.story = ("ครบ %d รอบ -> หยุด"):format(cfg.storyMax)
                setToggle("APLStoryLoop", false)
            end
            lock("Story", cfg.storyGap)
        elseif kind == "raidend" then
            stat.raidRuns += 1
            if type(p) == "table" and p.win then stat.raidWin += 1 end
            log("Raid จบ " .. ((type(p) == "table" and p.win) and "ชนะ" or ""))
            if cfg.raidMax > 0 and stat.raidRuns >= cfg.raidMax and cfg.raidLoop then
                cfg.raidLoop = false
                setToggle("APLRaidLoop", false)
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
local function rollOnce()
    local d = data()
    if not (d and UI and UI.DoRoll and Defs and Defs.SummonCost) then
        stat.summon = "ใช้ระบบสุ่มของเกมไม่ได้"
        return false
    end
    local okC, cost = pcall(Defs.SummonCost, d, cfg.sumCount)
    cost = okC and tonumber(cost) or 0
    local gems = tonumber(d.gems) or 0
    if gems - cost < cfg.sumKeep then
        stat.summon = ("เพชรไม่พอ: มี %d ใช้ %d เก็บไว้ %d"):format(gems, cost, cfg.sumKeep)
        return false
    end
    local ok, r = pcall(UI.DoRoll, cfg.sumCount, cfg.sumBanner)
    if ok and r then
        stat.rolls += cfg.sumCount
        stat.summon = ("สุ่มไปแล้ว %d ครั้ง • เพชรเหลือ ~%d"):format(stat.rolls, gems - cost)
        return true
    end
    stat.summon = "เกมยังไม่พร้อมสุ่ม (กำลังโชว์ผล / แบนเนอร์ปิด)"
    return false
end
task.spawn(function()
    while alive() do
        if cfg.sumLoop then
            if cfg.sumMax > 0 and stat.rolls >= cfg.sumMax then
                cfg.sumLoop = false
                stat.summon = ("ครบ %d ครั้ง -> หยุด"):format(cfg.sumMax)
                setToggle("APLSumLoop", false)
            else
                pcall(rollOnce)
            end
        end
        task.wait(math.max(1, cfg.sumGap))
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

---------------------------------------------------------------- หน้าต่าง (สร้างเอง ไม่พึ่งไลบรารี)
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local C = {
    bg = Color3.fromRGB(20, 21, 27), top = Color3.fromRGB(26, 27, 35), side = Color3.fromRGB(24, 25, 32),
    card = Color3.fromRGB(33, 35, 44), card2 = Color3.fromRGB(42, 44, 55), line = Color3.fromRGB(55, 58, 72),
    accent = Color3.fromRGB(110, 140, 255), text = Color3.fromRGB(236, 238, 246), dim = Color3.fromRGB(150, 155, 172),
    on = Color3.fromRGB(70, 195, 125), off = Color3.fromRGB(68, 70, 84), red = Color3.fromRGB(230, 90, 90),
}
local FONT, FONTB = Enum.Font.Gotham, Enum.Font.GothamBold

local function new(class, props, kids)
    local o = Instance.new(class)
    for k, v in pairs(props or {}) do
        if k ~= "Parent" then o[k] = v end
    end
    for _, k in ipairs(kids or {}) do k.Parent = o end
    if props and props.Parent then o.Parent = props.Parent end
    return o
end
local function corner(o, r) new("UICorner", { CornerRadius = UDim.new(0, r or 8), Parent = o }) return o end
local function pad(o, l, r, t, b)
    new("UIPadding", { PaddingLeft = UDim.new(0, l), PaddingRight = UDim.new(0, r or l),
        PaddingTop = UDim.new(0, t or l), PaddingBottom = UDim.new(0, b or t or l), Parent = o })
end
local function tw(o, t, props) pcall(function() TweenService:Create(o, TweenInfo.new(t), props):Play() end) end

local guiParent = (typeof(gethui) == "function" and gethui()) or game:GetService("CoreGui")
pcall(function() local old = guiParent:FindFirstChild("APL_UI"); if old then old:Destroy() end end)
pcall(function() local old = LocalPlayer.PlayerGui:FindFirstChild("APL_UI"); if old then old:Destroy() end end)
if env.APLFluent then pcall(function() env.APLFluent:Destroy() end); env.APLFluent = nil end

local gui = new("ScreenGui", { Name = "APL_UI", ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 50 })
local okParent = pcall(function() gui.Parent = guiParent end)
if not okParent or not gui.Parent then gui.Parent = LocalPlayer:WaitForChild("PlayerGui") end

local W, H = 640, 440
local main = corner(new("Frame", {
    Size = UDim2.fromOffset(W, H), Position = UDim2.new(0.5, -W / 2, 0.5, -H / 2),
    BackgroundColor3 = C.bg, BorderSizePixel = 0, Parent = gui,
}), 10)
new("UIStroke", { Color = C.line, Thickness = 1, Parent = main })
local scale = new("UIScale", { Parent = main })
pcall(function()
    local vp = workspace.CurrentCamera.ViewportSize
    scale.Scale = math.clamp(math.min(vp.X / (W + 40), vp.Y / (H + 40)), 0.55, 1)
end)

-- แถบบน
local top = corner(new("Frame", { Size = UDim2.new(1, 0, 0, 40), BackgroundColor3 = C.top, BorderSizePixel = 0, Parent = main }), 10)
new("Frame", { Size = UDim2.new(1, 0, 0, 10), Position = UDim2.new(0, 0, 1, -10), BackgroundColor3 = C.top, BorderSizePixel = 0, Parent = top })
new("TextLabel", { Text = "⚔ อนิเมะพิกเซลเลเจนด์", Font = FONTB, TextSize = 15, TextColor3 = C.text, BackgroundTransparency = 1,
    TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, -120, 1, 0), Position = UDim2.fromOffset(14, 0), Parent = top })
local subLbl = new("TextLabel", { Text = "กด H ซ่อน/โชว์", Font = FONT, TextSize = 12, TextColor3 = C.dim, BackgroundTransparency = 1,
    TextXAlignment = Enum.TextXAlignment.Right, Size = UDim2.new(0, 200, 1, 0), Position = UDim2.new(1, -290, 0, 0), Parent = top })
local function topBtn(x, txt, col)
    local b = corner(new("TextButton", { Text = txt, Font = FONTB, TextSize = 14, TextColor3 = C.text, AutoButtonColor = true,
        BackgroundColor3 = col or C.card, Size = UDim2.fromOffset(28, 28), Position = UDim2.new(1, x, 0.5, -14), Parent = top }), 6)
    return b
end
local btnClose = topBtn(-36, "✕", C.red)
local btnMin = topBtn(-70, "–")

-- ลาก
do
    local dragging, start, startPos
    top.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            dragging, start, startPos = true, i.Position, main.Position
            i.Changed:Connect(function() if i.UserInputState == Enum.UserInputState.End then dragging = false end end)
        end
    end)
    UIS.InputChanged:Connect(function(i)
        if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
            local d = i.Position - start
            main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X / scale.Scale, startPos.Y.Scale, startPos.Y.Offset + d.Y / scale.Scale)
        end
    end)
end

local body = new("Frame", { Size = UDim2.new(1, 0, 1, -40), Position = UDim2.fromOffset(0, 40), BackgroundTransparency = 1, Parent = main })
local side = new("ScrollingFrame", { Size = UDim2.new(0, 150, 1, 0), BackgroundColor3 = C.side, BorderSizePixel = 0,
    ScrollBarThickness = 2, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, Parent = body })
new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder, Parent = side })
pad(side, 8, 8, 10, 10)
local content = new("Frame", { Size = UDim2.new(1, -150, 1, 0), Position = UDim2.fromOffset(150, 0), BackgroundTransparency = 1, Parent = body })

local minimized = false
local function setMin(v)
    minimized = v
    body.Visible = not v
    main.Size = UDim2.fromOffset(W, v and 40 or H)
end
btnMin.MouseButton1Click:Connect(function() setMin(not minimized) end)
UIS.InputBegan:Connect(function(i, gp)
    if not gp and i.KeyCode == Enum.KeyCode.H and alive() then main.Visible = not main.Visible end
end)

-- แท็บ
local tabs, current = {}, nil
local function selectTab(t)
    for _, x in ipairs(tabs) do
        x.page.Visible = false
        x.btn.BackgroundColor3 = C.side
        x.btn.TextColor3 = C.dim
        x.bar.Visible = false
    end
    t.page.Visible = true
    t.btn.BackgroundColor3 = C.card
    t.btn.TextColor3 = C.text
    t.bar.Visible = true
    current = t
end
local function addTab(name)
    local t = { order = 0 }
    t.btn = corner(new("TextButton", { Text = "   " .. name, Font = FONTB, TextSize = 13, TextColor3 = C.dim,
        TextXAlignment = Enum.TextXAlignment.Left, BackgroundColor3 = C.side, AutoButtonColor = false,
        Size = UDim2.new(1, 0, 0, 34), LayoutOrder = #tabs + 1, Parent = side }), 7)
    t.bar = corner(new("Frame", { Size = UDim2.fromOffset(3, 18), Position = UDim2.new(0, 2, 0.5, -9), BackgroundColor3 = C.accent,
        BorderSizePixel = 0, Visible = false, Parent = t.btn }), 2)
    t.page = new("ScrollingFrame", { Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, BorderSizePixel = 0,
        ScrollBarThickness = 4, ScrollBarImageColor3 = C.line, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
        Visible = false, Parent = content })
    new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = t.page })
    pad(t.page, 12, 16, 12, 12)
    t.btn.MouseButton1Click:Connect(function() selectTab(t) end)
    table.insert(tabs, t)
    if not current then selectTab(t) end
    return t
end
local function nextOrder(t) t.order += 1; return t.order end

-- การ์ดหนึ่งแถว: ข้อความซ้าย + ตัวควบคุมขวา
local function row(t, title, desc, ctrlW)
    local card = corner(new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundColor3 = C.card, BorderSizePixel = 0, LayoutOrder = nextOrder(t), Parent = t.page }), 8)
    new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Parent = card })
    local head = new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1,
        LayoutOrder = 1, Parent = card })
    local texts = new("Frame", { Size = UDim2.new(1, -(ctrlW + 24), 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1, Parent = head })
    new("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder, Parent = texts })
    pad(texts, 12, 0, 9, 9)
    new("TextLabel", { Text = title, Font = FONTB, TextSize = 13, TextColor3 = C.text, BackgroundTransparency = 1,
        TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true, Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1, Parent = texts })
    if desc and desc ~= "" then
        new("TextLabel", { Text = desc, Font = FONT, TextSize = 11, TextColor3 = C.dim, BackgroundTransparency = 1,
            TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true, Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2, Parent = texts })
    end
    local ctrl = new("Frame", { Size = UDim2.fromOffset(ctrlW, 30), AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -10, 0.5, 0), BackgroundTransparency = 1, Parent = head })
    return card, ctrl, head
end

local UIERR = 0
local function guard(what, fn)
    local ok, e = pcall(fn)
    if not ok then UIERR += 1; log("สร้าง " .. what .. " ไม่ได้: " .. tostring(e)) end
end

local Lib = {}
function Lib.section(t, text)
    guard(text, function()
        new("TextLabel", { Text = text, Font = FONTB, TextSize = 12, TextColor3 = C.accent, BackgroundTransparency = 1,
            TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, 0, 0, 24), LayoutOrder = nextOrder(t), Parent = t.page })
    end)
end
function Lib.para(t, title)
    local obj = { set = function() end }
    guard(title, function()
        local card = corner(new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundColor3 = C.card2, BorderSizePixel = 0, LayoutOrder = nextOrder(t), Parent = t.page }), 8)
        new("UIListLayout", { Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder, Parent = card })
        pad(card, 12, 12, 9, 9)
        new("TextLabel", { Text = title, Font = FONTB, TextSize = 13, TextColor3 = C.accent, BackgroundTransparency = 1,
            TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, 0, 0, 16), LayoutOrder = 1, Parent = card })
        local bodyL = new("TextLabel", { Text = "-", Font = FONT, TextSize = 12, TextColor3 = C.text, BackgroundTransparency = 1,
            TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true,
            Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2, Parent = card })
        obj.set = function(s) bodyL.Text = s end
    end)
    return obj
end
function Lib.toggle(t, id, title, desc, default, cb)
    local obj = { value = default == true, set = function() end }
    guard(title, function()
        local _, ctrl = row(t, title, desc, 50)
        local sw = corner(new("TextButton", { Text = "", AutoButtonColor = false, Size = UDim2.fromOffset(44, 24),
            AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), BackgroundColor3 = C.off, Parent = ctrl }), 12)
        local knob = corner(new("Frame", { Size = UDim2.fromOffset(18, 18), Position = UDim2.fromOffset(3, 3),
            BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Parent = sw }), 9)
        local function paint()
            tw(sw, 0.15, { BackgroundColor3 = obj.value and C.on or C.off })
            tw(knob, 0.15, { Position = obj.value and UDim2.fromOffset(23, 3) or UDim2.fromOffset(3, 3) })
        end
        obj.set = function(v) -- เปลี่ยนค่าจากโค้ด (เรียก callback ด้วย)
            v = v == true
            if v == obj.value then return end
            obj.value = v; paint(); pcall(cb, v)
        end
        sw.MouseButton1Click:Connect(function() obj.set(not obj.value) end)
        paint()
        pcall(cb, obj.value, true) -- ค่าเริ่มต้น (true = ตอนเปิดสคริปต์)
    end)
    if id then Toggles[id] = obj end
    return obj
end
function Lib.button(t, title, desc, cb, color)
    guard(title, function()
        local _, ctrl = row(t, title, desc, 90)
        local b = corner(new("TextButton", { Text = "กด", Font = FONTB, TextSize = 13, TextColor3 = C.text, AutoButtonColor = true,
            BackgroundColor3 = color or C.accent, Size = UDim2.fromOffset(84, 28), AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.new(1, 0, 0.5, 0), Parent = ctrl }), 6)
        b.MouseButton1Click:Connect(function()
            b.Text = "..."
            task.spawn(function()
                local ok, e = pcall(cb)
                if not ok then log(title .. ": " .. tostring(e)) end
                b.Text = "กด"
            end)
        end)
    end)
end
function Lib.slider(t, title, desc, default, min, max, step, cb)
    local obj = { value = default }
    guard(title, function()
        local _, ctrl = row(t, title, desc, 190)
        local valL = new("TextLabel", { Text = tostring(default), Font = FONTB, TextSize = 12, TextColor3 = C.text,
            BackgroundTransparency = 1, Size = UDim2.fromOffset(40, 30), AnchorPoint = Vector2.new(1, 0),
            Position = UDim2.new(1, 0, 0, 0), Parent = ctrl })
        local bar = corner(new("TextButton", { Text = "", AutoButtonColor = false, BackgroundColor3 = C.off,
            Size = UDim2.new(1, -48, 0, 8), Position = UDim2.new(0, 0, 0.5, -4), Parent = ctrl }), 4)
        local fill = corner(new("Frame", { BackgroundColor3 = C.accent, BorderSizePixel = 0, Size = UDim2.new(0, 0, 1, 0), Parent = bar }), 4)
        local function setV(v, fire)
            v = math.clamp(math.floor((v - min) / step + 0.5) * step + min, min, max)
            obj.value = v
            fill.Size = UDim2.new((v - min) / math.max(max - min, 1e-9), 0, 1, 0)
            valL.Text = tostring(v)
            if fire then pcall(cb, v) end
        end
        local drag = false
        local function at(x)
            local rel = math.clamp((x - bar.AbsolutePosition.X) / math.max(bar.AbsoluteSize.X, 1), 0, 1)
            setV(min + rel * (max - min), true)
        end
        bar.InputBegan:Connect(function(i)
            if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
                drag = true; at(i.Position.X)
            end
        end)
        UIS.InputChanged:Connect(function(i)
            if drag and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then at(i.Position.X) end
        end)
        UIS.InputEnded:Connect(function(i)
            if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then drag = false end
        end)
        setV(default, false)
        pcall(cb, obj.value)
    end)
    return obj
end
function Lib.input(t, title, desc, default, numeric, cb)
    guard(title, function()
        local _, ctrl = row(t, title, desc, 160)
        local box = corner(new("TextBox", { Text = default or "", PlaceholderText = numeric and "ตัวเลข" or "พิมพ์ที่นี่",
            Font = FONT, TextSize = 13, TextColor3 = C.text, PlaceholderColor3 = C.dim, BackgroundColor3 = C.card2,
            ClearTextOnFocus = false, Size = UDim2.fromOffset(160, 28), AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.new(1, 0, 0.5, 0), Parent = ctrl }), 6)
        local last = box.Text
        box.FocusLost:Connect(function()
            local v = box.Text
            if numeric and v ~= "" and not tonumber(v) then box.Text = last; return end
            last = v
            pcall(cb, v)
        end)
        pcall(cb, box.Text)
    end)
end
function Lib.dropdown(t, title, desc, values, defaultIndex, cb)
    local obj = { values = values, value = values[defaultIndex or 1], setValues = function() end }
    guard(title, function()
        local card, ctrl = row(t, title, desc, 200)
        local btn = corner(new("TextButton", { Text = "", Font = FONT, TextSize = 12, TextColor3 = C.text,
            TextTruncate = Enum.TextTruncate.AtEnd, BackgroundColor3 = C.card2, AutoButtonColor = true,
            Size = UDim2.fromOffset(200, 28), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), Parent = ctrl }), 6)
        local list = new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1,
            Visible = false, LayoutOrder = 2, Parent = card })
        new("UIListLayout", { Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder, Parent = list })
        pad(list, 10, 10, 0, 8)
        local function show() btn.Text = tostring(obj.value or "-") .. "  ▾" end
        local function build()
            for _, c in ipairs(list:GetChildren()) do if c:IsA("TextButton") then c:Destroy() end end
            for i, v in ipairs(obj.values) do
                local o = corner(new("TextButton", { Text = "  " .. tostring(v), Font = FONT, TextSize = 12,
                    TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = (v == obj.value) and C.accent or C.text,
                    BackgroundColor3 = C.card2, AutoButtonColor = true, Size = UDim2.new(1, 0, 0, 26), LayoutOrder = i, Parent = list }), 5)
                o.MouseButton1Click:Connect(function()
                    obj.value = v; list.Visible = false; show(); build(); pcall(cb, v)
                end)
            end
        end
        btn.MouseButton1Click:Connect(function() list.Visible = not list.Visible end)
        obj.setValues = function(vals, pick)
            obj.values = vals
            obj.value = pick or vals[1]
            show(); build(); pcall(cb, obj.value)
        end
        show(); build()
        pcall(cb, obj.value)
    end)
    return obj
end

btnClose.MouseButton1Click:Connect(function()
    env.APLRun = (env.APLRun or 0) + 1
    gui:Destroy()
end)

---------------------------------------------------------------- เนื้อหา
local function indexIn(list, v) for i, x in ipairs(list) do if x == v then return i end end return 1 end
local ready = false

------------------------------------------------ Story
local T1 = addTab("📖  Story")
local storyPara = Lib.para(T1, "สถานะ Story")
Lib.section(T1, "เลือกด่าน")
local diffNames, chapterNames = {}, {}
if Story and Story.Diffs then for i, d in ipairs(Story.Diffs) do diffNames[i] = tostring(d.name or i) end end
if Story and Story.Chapters then for i, c in ipairs(Story.Chapters) do chapterNames[i] = ("%d. %s"):format(i, tostring(c.name)) end end
if #diffNames == 0 then diffNames = { "NORMAL" } end
if #chapterNames == 0 then chapterNames = { "1" }; log("อ่านรายชื่อบท Story ไม่ได้") end
local function stageNames(ch)
    local out = {}
    local c = Story and Story.Chapters and Story.Chapters[ch]
    if c and c.stages then for i, s in ipairs(c.stages) do out[i] = ("%d-%d %s"):format(ch, i, tostring(s.name)) end end
    if #out == 0 then out = { "1" } end
    return out
end
Lib.dropdown(T1, "ระดับความยาก", "NORMAL → HARD → NIGHTMARE → ABYSS", diffNames, 1, function(v)
    cfg.storyDiff = indexIn(diffNames, v); storyTarget = nil
end)
local stageDD
Lib.dropdown(T1, "บท (Chapter)", nil, chapterNames, 1, function(v)
    cfg.storyChapter = indexIn(chapterNames, v); cfg.storyIndex = 1; storyTarget = nil
    if stageDD then stageDD.setValues(stageNames(cfg.storyChapter)) end
end)
stageDD = Lib.dropdown(T1, "ด่าน", "ด่าน 5 = บอสประจำบท", stageNames(1), 1, function(v)
    cfg.storyIndex = indexIn(stageNames(cfg.storyChapter), v); storyTarget = nil
end)
Lib.dropdown(T1, "วิธีเล่น", "ซ้ำ = ฟาร์มด่านเดียว • ไล่ต่อ = ผ่านแล้วไปด่านถัดไปเอง • เกมเลือก = ด่านที่ยังไม่ผ่าน",
    { "เล่นด่านที่เลือกซ้ำ", "ไล่ต่อจากด่านที่เลือก", "ด่านที่ยังไม่ผ่าน (เกมเลือก)" }, 1, function(v)
        cfg.storyMode = v; storyTarget = nil
    end)
Lib.section(T1, "การวนลูป")
Lib.toggle(T1, "APLStoryLoop", "▶ วนเล่น Story", "ว่างเมื่อไหร่ลงด่านที่เลือกให้ (ปิดออโต้ของเกมไว้จะไม่ซ้อนกัน)", false, function(v)
    cfg.storyLoop = v
    if v then storyTarget = nil; stat.storyRuns = 0 end
end)
Lib.slider(T1, "พักระหว่างรอบ (วินาที)", nil, 3, 1, 30, 1, function(v) cfg.storyGap = v end)
Lib.input(T1, "หยุดเมื่อครบกี่รอบ", "0 = ไม่จำกัด", "0", true, function(v) cfg.storyMax = tonumber(v) or 0 end)
Lib.toggle(T1, nil, "หยุดเมื่อแพ้", nil, false, function(v) cfg.storyStopLose = v end)
Lib.button(T1, "เริ่มด่านที่เลือกตอนนี้", "ครั้งเดียว", function() startStory() end)
Lib.button(T1, "ออกจากด่าน", "กลับไปโหมด Infinite", function()
    local r, err = invoke("Story", "leave"); stat.story = "ออกจากด่าน: " .. msgOf(r, err)
end, C.red)
Lib.section(T1, "ออโต้ของเกมเอง")
Lib.dropdown(T1, "ปุ่ม AUTO Story ของเกม", "เปลี่ยนค่าในเกมเมื่อเลือกเท่านั้น",
    { "ไม่เปลี่ยน", "ปิด", "NEXT (ไปด่านต่อ)", "REPEAT (ซ้ำด่านเดิม)" }, 1, function(v)
        if not ready or v == "ไม่เปลี่ยน" then return end
        local val = (v == "NEXT (ไปด่านต่อ)" and true) or (v == "REPEAT (ซ้ำด่านเดิม)" and "repeat") or false
        local d = data(); if d then d.storyAuto = val end
        fire("Setting", "storyAuto", val)
        log("ตั้งออโต้ Story ของเกม = " .. tostring(val))
    end)
Lib.toggle(T1, nil, "สู้อัตโนมัติ (ปุ่ม AUTO ตอนสู้)", "ใช้กับทุกโหมด", false, function(v, init)
    if init then return end
    local d = data(); if d then d.auto = v end
    fire("Setting", "auto", v)
end)

------------------------------------------------ Raid / บอส
local T2 = addTab("👹  Raid / บอส")
local raidPara = Lib.para(T2, "สถานะ")
Lib.section(T2, "Raid")
local raidKeys, raidNames = {}, {}
if Raid and Raid.List then
    for i, k in ipairs(Raid.List) do
        raidKeys[i] = k
        local b = Raid.Bosses and Raid.Bosses[k]
        raidNames[i] = b and b.name and tostring(b.name) or k
    end
end
local raidDiffNames = {}
if Raid and Raid.Diffs then for i, d in ipairs(Raid.Diffs) do raidDiffNames[i] = tostring(d.name or i) end end
if #raidNames > 0 then
    cfg.raidBoss = raidKeys[1]
    Lib.dropdown(T2, "บอส Raid", nil, raidNames, 1, function(v) cfg.raidBoss = raidKeys[indexIn(raidNames, v)] end)
end
if #raidDiffNames > 0 then
    Lib.dropdown(T2, "ระดับ Raid", nil, raidDiffNames, 1, function(v) cfg.raidDiff = indexIn(raidDiffNames, v) end)
end
Lib.toggle(T2, "APLRaidLoop", "▶ วนเล่น Raid (คนเดียว)", "สร้างห้องเอง เริ่มทันที จบแล้วลงใหม่", false, function(v)
    cfg.raidLoop = v; if v then stat.raidRuns = 0 end
end)
Lib.slider(T2, "พักระหว่างรอบ Raid (วินาที)", nil, 5, 1, 60, 1, function(v) cfg.raidGap = v end)
Lib.input(T2, "หยุด Raid เมื่อครบกี่รอบ", "0 = ไม่จำกัด", "0", true, function(v) cfg.raidMax = tonumber(v) or 0 end)
Lib.button(T2, "สร้างห้อง + เริ่ม Raid ตอนนี้", nil, function() startRaid() end)
Lib.button(T2, "ออกจากห้อง Raid", nil, function() local r, e = invoke("Raid", "leave"); stat.raid = "ออก: " .. msgOf(r, e) end, C.red)
Lib.toggle(T2, nil, "AUTO RAID ของเกม", "ให้เกมลงซ้ำเองเมื่อเป็นหัวปาร์ตี้", false, function(v, init)
    if init then return end
    local d = data(); if d then d.raidAuto = v end
    fire("Setting", "raidAuto", v)
end)

Lib.section(T2, "Boss Rush (คูลดาวน์ 1 ชม.)")
local rushNames, rushIds = {}, {}
if BossRush and BossRush.Rushes then
    for i, r in ipairs(BossRush.Rushes) do rushNames[i] = tostring(r.name or r.id); rushIds[i] = r.id end
end
if #rushNames > 0 then
    cfg.rushId = rushIds[1]
    Lib.dropdown(T2, "เลือก Rush", nil, rushNames, 1, function(v) cfg.rushId = rushIds[indexIn(rushNames, v)] end)
end
Lib.toggle(T2, "APLRushLoop", "▶ เริ่ม Rush เองเมื่อคูลดาวน์หมด", nil, false, function(v) cfg.rushLoop = v end)
Lib.button(T2, "เริ่ม Rush ตอนนี้", nil, function() startRush() end)
Lib.toggle(T2, nil, "ไปบอสต่อเอง (rushAuto ของเกม)", "ชนะบอสแล้วไปตัวต่อไปโดยไม่ต้องกด", false, function(v, init)
    if init then return end
    local d = data()
    if d then d.opts = type(d.opts) == "table" and d.opts or {}; d.opts.rushAuto = v end
    fire("Setting", "opt", { "rushAuto", v })
end)

Lib.section(T2, "Elemental Rush")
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
    Lib.dropdown(T2, "บอสธาตุ", "ต้องจัดทีมธาตุให้ตรงในเกมก่อน", elemNames, 1, function(v) cfg.elemKey = elemKeys[indexIn(elemNames, v)] end)
end
Lib.toggle(T2, "APLElemLoop", "▶ วนเล่น Elem Rush", "ลงจนหมดสิทธิ์ของวัน", false, function(v) cfg.elemLoop = v end)
Lib.slider(T2, "พักระหว่างรอบ Elem (วินาที)", nil, 5, 1, 60, 1, function(v) cfg.elemGap = v end)
Lib.button(T2, "เริ่ม Elem Rush ตอนนี้", nil, function() startElem() end)

Lib.section(T2, "World Boss")
Lib.toggle(T2, "APLWbLoop", "▶ ลง World Boss ตามรอบ", nil, false, function(v) cfg.wbLoop = v; if v then lastWb = -1e9 end end)
Lib.slider(T2, "ลง World Boss ทุกกี่นาที", nil, 5, 1, 120, 1, function(v) cfg.wbEvery = v * 60 end)
Lib.button(T2, "สู้ World Boss ตอนนี้", nil, function() fightWB() end)
Lib.button(T2, "เปิดกระเป๋ารางวัลบอส", nil, function() local r, e = invoke("WorldBoss", "openbag"); stat.wb = "เปิดกระเป๋า: " .. msgOf(r, e) end)

------------------------------------------------ สุ่ม
local T3 = addTab("🎲  สุ่ม")
local sumPara = Lib.para(T3, "สถานะการสุ่ม")
Lib.section(T3, "ตั้งค่าการสุ่ม")
local bannerNames, bannerIds = { "แบนเนอร์ปกติ (Standard)" }, { false }
pcall(function()
    for _, b in ipairs(Defs.Banners or {}) do
        local live = true
        pcall(function() live = Defs.BannerLive(b, serverNow()) end)
        if live then
            table.insert(bannerNames, tostring(b.name or b.id))
            table.insert(bannerIds, b.id)
        end
    end
end)
Lib.dropdown(T3, "แบนเนอร์", "เฉพาะที่เปิดอยู่ตอนนี้", bannerNames, 1, function(v)
    cfg.sumBanner = bannerIds[indexIn(bannerNames, v)] or nil
end)
Lib.dropdown(T3, "สุ่มครั้งละ", nil, { "1", "10", "50" }, 2, function(v) cfg.sumCount = tonumber(v) or 10 end)
Lib.input(T3, "เก็บเพชรไว้อย่างน้อย", "เพชรเหลือเท่านี้แล้วหยุด", "0", true, function(v) cfg.sumKeep = tonumber(v) or 0 end)
Lib.input(T3, "สุ่มรวมไม่เกิน (ครั้ง)", "0 = จนกว่าเพชรถึงที่เก็บไว้", "0", true, function(v) cfg.sumMax = tonumber(v) or 0 end)
Lib.slider(T3, "เว้นระหว่างครั้ง (วินาที)", nil, 1, 1, 10, 1, function(v) cfg.sumGap = v end)
Lib.toggle(T3, "APLSumLoop", "▶ สุ่มต่อเนื่อง", nil, false, function(v) cfg.sumLoop = v; if v then stat.rolls = 0 end end)
Lib.button(T3, "สุ่มครั้งเดียวตอนนี้", nil, function() rollOnce() end)
Lib.toggle(T3, nil, "ข้ามแอนิเมชันตอนสุ่ม", "AUTO SKIP ของเกม", false, function(v, init)
    if init then return end
    pcall(function()
        if UI and UI.AutoSkipOn and UI.ToggleAutoSkip and (UI.AutoSkipOn() == true) ~= v then UI.ToggleAutoSkip() end
    end)
end)

------------------------------------------------ รางวัล
local T4 = addTab("🎁  รางวัล")
local rewPara = Lib.para(T4, "สถานะรางวัล")
Lib.section(T4, "เลือกรางวัลที่จะรับ")
Lib.toggle(T4, nil, "รางวัลรายวัน", "daily", true, function(v) cfg.claim.daily = v end)
Lib.toggle(T4, nil, "โบนัส", "bonus", true, function(v) cfg.claim.bonus = v end)
Lib.toggle(T4, nil, "รางวัลออฟไลน์", "offline", true, function(v) cfg.claim.offline = v end)
Lib.toggle(T4, nil, "ภารกิจ + ความสำเร็จ", "CLAIM ALL", true, function(v) cfg.claim.all = v end)
Lib.toggle(T4, nil, "รางวัลกลุ่ม", "ต้องอยู่กลุ่มของเกม", false, function(v) cfg.claim.group = v end)
Lib.toggle(T4, "APLClaimLoop", "▶ รับอัตโนมัติตามรอบ", "รับเฉพาะอันที่เปิดไว้ข้างบน", false, function(v) cfg.claimLoop = v end)
Lib.slider(T4, "รับทุกกี่วินาที", nil, 90, 30, 600, 10, function(v) cfg.claimEvery = v end)
Lib.button(T4, "รับตอนนี้", nil, function() claimNow() end)
Lib.section(T4, "Tavern")
Lib.toggle(T4, "APLTavernLoop", "▶ เก็บภารกิจที่ครบเวลาอัตโนมัติ", "เช็คทุก 1 นาที (ส่งภารกิจใหม่ต้องเลือกทีมในเกม)", false, function(v) cfg.tavernLoop = v end)
Lib.button(T4, "เก็บ Tavern ตอนนี้", nil, function() tavernNow() end)
Lib.button(T4, "สุ่มภารกิจใหม่ (Reroll)", "อาจใช้ของตามที่เกมกำหนด", function()
    local r, e = invoke("Tavern", "reroll"); stat.tavern = "Reroll: " .. msgOf(r, e)
end)
Lib.section(T4, "โค้ด")
local codeText = ""
Lib.input(T4, "โค้ด", "หลายโค้ดคั่นด้วย , หรือเว้นวรรค (กด Enter)", "", false, function(v) codeText = v end)
Lib.button(T4, "แลกโค้ด", nil, function()
    local res = {}
    for code in codeText:gmatch("[^,%s]+") do
        local r, err = invoke("Code", code)
        table.insert(res, code .. ": " .. msgOf(r, err))
        task.wait(0.6)
    end
    stat.code = #res > 0 and table.concat(res, "\n") or "ยังไม่ได้ใส่โค้ด"
end)

------------------------------------------------ อื่นๆ
local T5 = addTab("⚙  อื่นๆ")
Lib.section(T5, "ตัวช่วย")
Lib.toggle(T5, nil, "กันหลุด AFK", "เกมจะย้ายเซิร์ฟเองถ้าไม่ขยับ ~18 นาที", false, function(v) cfg.antiAfk = v end)
Lib.button(T5, "เข้าเซิร์ฟใหม่ (Rejoin)", nil, function() TeleportService:Teleport(game.PlaceId, LocalPlayer) end)
Lib.button(T5, "หยุดลูปทั้งหมด", "ปิดทุกอย่างที่วนอยู่ (ไม่ปิดหน้าต่าง)", function()
    for _, id in ipairs({ "APLStoryLoop", "APLRaidLoop", "APLRushLoop", "APLElemLoop", "APLWbLoop", "APLSumLoop", "APLClaimLoop", "APLTavernLoop" }) do
        setToggle(id, false)
    end
end, C.red)
Lib.button(T5, "ปิดสคริปต์", "หยุดทุกอย่างและปิดหน้าต่าง", function()
    env.APLRun = (env.APLRun or 0) + 1
    gui:Destroy()
end, C.red)

------------------------------------------------ สถานะ
local T6 = addTab("📊  สถานะ")
local allPara = Lib.para(T6, "ภาพรวม")
local logPara = Lib.para(T6, "บันทึก")

ready = true
subLbl.Text = UIERR > 0 and ("⚠ สร้างไม่ได้ %d ปุ่ม ดูแท็บสถานะ"):format(UIERR) or "กด H ซ่อน/โชว์"

task.spawn(function()
    while alive() and gui.Parent do
        pcall(function()
            local d = data()
            local gems = d and tonumber(d.gems) or 0
            local where = busyWhere() or "ว่าง / Infinite"
            local nd = d and "" or "\n⚠ ยังไม่ได้ข้อมูลผู้เล่น"
            local sel = "-"
            pcall(function()
                local n = stageNum(cfg.storyChapter, cfg.storyIndex)
                sel = ("%s %s  ดาว %d"):format(diffName(cfg.storyDiff), n and stageCode(n) or "-", (d and n) and starsOf(d, cfg.storyDiff, n) or 0)
            end)
            storyPara.set(("ตอนนี้: %s • เพชร %d%s\nเลือกไว้: %s\nรอบนี้: %d (ชนะ %d แพ้ %d) • ได้เพชร %d\n%s"):format(
                where, gems, nd, sel, stat.storyRuns, stat.storyWin, stat.storyLose, stat.storyGems, stat.story))
            local left = rushLeft()
            raidPara.set(("ตอนนี้: %s\nRaid: %s (รอบ %d ชนะ %d)\nBoss Rush: %s%s\nElem: %s\nWorld Boss: %s"):format(
                where, stat.raid, stat.raidRuns, stat.raidWin, stat.rush,
                left and (left > 0 and ("\nคูลดาวน์ Rush อีก %d นาที"):format(math.ceil(left / 60)) or "\nRush พร้อมลง") or "",
                stat.elem, stat.wb))
            sumPara.set(("เพชร: %d\n%s"):format(gems, stat.summon))
            rewPara.set(("รางวัล: %s\nTavern: %s\nโค้ด:\n%s"):format(stat.claim, stat.tavern, stat.code))
            allPara.set(("ตอนนี้: %s • เพชร %d%s\nStory %d รอบ • Raid %d รอบ • สุ่ม %d • รางวัล %d • Tavern %d\nปุ่มที่สร้างไม่ได้: %d"):format(
                where, gems, nd, stat.storyRuns, stat.raidRuns, stat.rolls, stat.claims, stat.tavernGot, UIERR))
            logPara.set(#logs > 0 and table.concat(logs, "\n") or "-")
        end)
        task.wait(0.5)
    end
    if alive() then env.APLRun += 1 end
end)
