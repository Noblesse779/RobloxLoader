--[[
    Ascendia ออนไลน์ • สคริปต์รวมฟังก์ชัน (ไทย)
    ใช้ได้ทั้ง 3 ชั้น: 99739404483021 / 72325233440614 / 73099464682298
    ทุกฟังก์ชันปิดไว้ก่อน เปิดเองทีละอัน หรือกดปุ่ม "เปิดชุดแนะนำ" ที่หน้าหลัก
    ปุ่มซ่อน/โชว์หน้าต่าง: RightShift (มือถือกดปุ่มกลมบนจอ)
]]
local VERSION = "3.7"

local function tell(title, text, sec) -- แจ้งเตือนของ Roblox เอง ใช้ได้แม้หน้าต่างสคริปต์ยังไม่ขึ้น
    task.spawn(function()
        for _ = 1, 20 do
            if pcall(function() game:GetService("StarterGui"):SetCore("SendNotification", { Title = title, Text = text, Duration = sec }) end) then return end
            task.wait(0.5)
        end
    end)
end
tell("Ascendia v" .. VERSION, "กำลังเปิดสคริปต์...", 4)
local env = (getgenv and getgenv()) or _G
local start
-- กันเปิดซ้อน: ตัวรันเปิดให้เอง + คำสั่งรันต่อหลังย้ายแมพ อาจมาพร้อมกันตอนแมพยังโหลดไม่เสร็จ ต้องเหลือหน้าต่างเดียว
local function guard(X, run, rivals)
    local born = os.clock()
    local shut = X.destroy
    function X.close() if env.__AscendiaRun == run then env.__AscendiaRun = nil end; shut() end -- ผู้ใช้กดปิดเอง
    function X.destroy()
        if not X.alive then return end
        shut()
        if env.__AscendiaRun ~= run or os.clock() - born > 60 then return end -- ตัวที่ใหม่กว่ามาแทน หรือผู้ใช้รันตัวอื่นเองทีหลัง
        task.spawn(function() -- ตัวเก่า (v3.3 ลงไป) ที่เปิดตามมาเองปิดเราไป: รอมันขึ้นแล้วปิดมัน เปิดตัวใหม่กลับมา
            local stop, o = os.clock() + 30, nil
            repeat task.wait(0.2); o = env.__AscendiaTH until o and o ~= X and o.destroy or os.clock() > stop or env.__AscendiaRun ~= run
            if env.__AscendiaRun ~= run then return end
            if o and o ~= X and o.destroy then pcall(o.destroy) end
            start()
        end)
    end
    task.spawn(function()
        while X.alive do
            if env.__AscendiaRun ~= run then X.destroy() return end
            local o = env.__AscendiaTH
            if o ~= X then if o and not table.find(rivals, o) then table.insert(rivals, o) end; env.__AscendiaTH = X end
            for i = #rivals, 1, -1 do local q = rivals[i]; if q.destroy then table.remove(rivals, i); pcall(q.destroy); env.__AscendiaTH = X end end
            task.wait(0.2)
        end
    end)
end
local function boot()
local run, rivals = {}, {}
env.__AscendiaRun = run -- ตัวที่เริ่มทีหลังสุดได้ทำงาน
if env.__AscendiaTH and env.__AscendiaTH.destroy then pcall(env.__AscendiaTH.destroy) end
if not game:IsLoaded() then game.Loaded:Wait() end
if env.__AscendiaRun ~= run then return end
if env.__AscendiaTH then table.insert(rivals, env.__AscendiaTH) end

local Sv = setmetatable({}, { __index = function(t, k) local s = game:GetService(k); rawset(t, k, s); return s end })
local LP = Sv.Players.LocalPlayer
while not LP do task.wait(); LP = Sv.Players.LocalPlayer end

local X = { alive = true, conns = {}, undo = {}, epoch = 0, status = "ว่าง", log = {}, version = VERSION }
env.__AscendiaTH = X
local function on(sig, fn) local c = sig:Connect(fn); table.insert(X.conns, c); return c end
local function trim(e) return (tostring(e):gsub("^.-:%d+: ", "")) end
local function V3(x, y, z) return Vector3.new(x, y, z) end

---------------------------------------------------------------- ตั้งค่า (บันทึก/โหลด)
local Cfg = {
    -- ฟาร์ม
    farm = false, autoLevel = true, levelGap = 2, mobs = {}, swimmers = false, pos = "ลอยเหนือหัว", dist = 4, height = 5,
    m1 = true, fast = false, gather = false, gatherMax = 4, skills = false, skillsOff = {}, skillMode = "เฉพาะบัฟ", skillPick = {}, dodge = false, safe = true, retreat = false, hpLow = 35, hpBack = 85, loot = false,
    -- บอส
    boss = false, bosses = {}, bossGap = 10, bossOrder = "เลเวลสูงก่อน", bossHop = false, bossHopMin = 5, bossGiveUp = true, bossEnd = true, kaiGap = 0, bossRetry = 20, bossLow = true, bossFocus = true, bossFocusLv = 40, tower = false, sanct = true, bossSpawn = true, homeSpawn = "", reviveBoss = true, reviveAt = 2, weak = {},
    -- เควส
    quest = false, questFirst = true, questRound = 3, bossRound = 3, questTiers = { F = true, C = true, B = true, A = true, S = true }, questBoss = false, bossQuestOnly = false, chest = false,
    -- ของ
    equip = false, equipClass = false, keepWeapon = false, sell = false, sellRar = { Common = true }, sellCat = { Weapons = true, Armors = true, Accessories = true },
    sellAt = 10, keepHigh = true, mail = false, passClaim = true, passBoost = true, arrows = false, arrowMin = 50,
    -- ตีบวก
    upgrade = false, upTo = 5, kaiUpMax = true, reserve = 500, craft = false, craftId = "", dismantle = false, disRar = { Rare = true },
    -- สกิล / สุ่ม
    tree = false, treePick = { Weapon = true, Movement = false, Ki = false, Blessing = false, Race = false }, bind = false, pray = false,
    spinRace = false, spinRaceMin = "Legendary", spinLineage = false, spinLineageMin = "Legendary", spinBlessing = false, spinBlessingMin = "Legendary",
    -- เทรด
    trade = false, tradeWho = "", tradeMode = "รับของอย่างเดียว", tradeCat = {}, tradeRar = {}, tradeMarks = 0,
    -- เดินทาง
    moveMode = "วาร์ปทันที", speed = 120, nextWorld = true,
    -- ผู้เล่น
    walk = false, walkSpeed = 40, infJump = false, noRag = true, noclip = false, fly = false, flySpeed = 80,
    espBoss = false, espMob = false, espPlayer = false, espChest = false,
    -- ระบบ
    autoEnter = true, slot = "เล่นล่าสุด", kaitun = false, kaiRest = false, kaiOff = {}, kaiMove = false, coded = 0, cfgVer = 7, world = 0, picks = {},
    antiAfk = false, lowGfx = false, no3d = false, rejoin = false, autorun = false, smallFirst = true,
}
local DEFAULTS = {}
for k, v in Cfg do DEFAULTS[k] = type(v) == "table" and table.clone(v) or v end
local FILE = "AscendiaTH/" .. tostring(LP.UserId) .. ".json"
local SHARED = "AscendiaTH/last.json" -- ค่าที่ปรับไว้ล่าสุด ใช้ร่วมกันทุกไอดี
local OWN = { weak = true, homeSpawn = true, coded = true, trade = true, tradeWho = true, tradeMarks = true } -- ของใครของมัน
local Store = { dirty = false }
function Store.load()
    local function read(f)
        local ok, t = pcall(function() return isfile and isfile(f) and Sv.HttpService:JSONDecode(readfile(f)) or nil end)
        return ok and type(t) == "table" and t or nil
    end
    local t, from = read(FILE), nil
    if not t then t = read(SHARED); from = t and true or nil end -- ไอดีใหม่: ใช้ค่าที่ปรับไว้ล่าสุดในเครื่องนี้
    if not t then return end
    for k, v in t do
        if DEFAULTS[k] ~= nil and type(v) == type(DEFAULTS[k]) and not (from and OWN[k]) then Cfg[k] = v end
    end
    if (tonumber(t.cfgVer) or 1) < 2 then Cfg.moveMode = DEFAULTS.moveMode end -- v1.9 เปลี่ยนจากบินเป็นวาร์ป (ครั้งเดียว)
    if (tonumber(t.cfgVer) or 1) < 3 and Cfg.kaitun then -- v2.2 ไก่ตันเปิดสกิลทรีกับสุ่มครบทุกหัวข้อ (คนที่เปิดไก่ตันค้างไว้ ครั้งเดียว)
        for k in DEFAULTS.treePick do Cfg.treePick[k] = true end
        for _, k in { "tree", "spinRace", "spinLineage", "spinBlessing", "fast" } do Cfg[k] = true end
    end
    if (tonumber(t.cfgVer) or 1) < 4 then -- v2.3 (ครั้งเดียว)
        if Cfg.spinBlessingMin == "Divine" then Cfg.spinBlessingMin = "Legendary" end
        if Cfg.kaitun then -- สวิตช์สุ่มถูกปิดเองเพราะเกมไม่ให้สุ่มในเกม เปิดคืนให้ และใช้ค่าไก่ตันชุดใหม่
            for _, k in { "spinRace", "spinLineage", "spinBlessing", "fast", "gather" } do if not Cfg.kaiOff[k] then Cfg[k] = true end end
            Cfg.moveMode, Cfg.speed, Cfg.kaiMove = "บินลื่นๆ", 100, true
        end
    end
    if (tonumber(t.cfgVer) or 1) < 5 and not Cfg.nextWorld and not Cfg.kaiOff.nextWorld then Cfg.nextWorld = true end -- v2.9 รุ่นก่อนพลาด 4 ครั้งแล้วปิดสวิตช์นี้เองถาวร เปิดคืนให้ (คนที่ปิดเองไม่แตะ)
    if (tonumber(t.cfgVer) or 1) < 6 then Cfg.tower = false end -- v3.2 ไม่ไล่ตีบอสทุกห้องในหอคอยแล้ว ลงไปตีตัวที่เปิดประตูโลกตัวเดียว (ปิดให้ครั้งเดียว เปิดเองทีหลังได้)
    if (tonumber(t.cfgVer) or 1) < 7 then Cfg.weak = {} end -- v3.7 ตีบอสจนกว่าจะตาย: ล้างรายชื่อที่เคยข้ามไว้ (ครั้งเดียว)
    Cfg.cfgVer = DEFAULTS.cfgVer; Store.from = from
end
function Store.save()
    Store.dirty = false
    local ok, e = pcall(function()
        if not writefile then error("ตัวรันนี้บันทึกไฟล์ไม่ได้", 0) end
        if makefolder and not (isfolder and isfolder("AscendiaTH")) then pcall(makefolder, "AscendiaTH") end
        local s = Sv.HttpService:JSONEncode(Cfg)
        writefile(FILE, s); pcall(writefile, SHARED, s)
        if readfile and readfile(FILE) ~= s then error("เขียนไฟล์แล้วอ่านกลับมาไม่ตรง", 0) end
    end)
    if ok then Store.at = os.date("%H:%M:%S") end
    Store.err = not ok and tostring(e) or nil
    if not ok then Store.dirty = true; Store.wait = os.clock() + 4 end -- เขียนไม่สำเร็จ เดี๋ยวลองใหม่ ค่าไม่หาย
    return ok
end
Store.load()

---------------------------------------------------------------- เชื่อมกับโมดูลของเกม
local G = { mods = {}, reqs = {}, last = {}, bad = {} }
local setid = setthreadidentity or setidentity or (syn and syn.set_thread_identity)
local getid = getthreadidentity or getidentity or (syn and syn.get_thread_identity)
function G.call(fn, ...) -- เรียกฟังก์ชันของเกมด้วยสิทธิ์เดียวกับเกม แล้วคืนสิทธิ์เดิม
    local old = getid and getid() or 8
    if setid then pcall(setid, 2) end
    local r = table.pack(pcall(fn, ...))
    if setid then pcall(setid, old) end
    return table.unpack(r, 1, r.n)
end
local RS = Sv.ReplicatedStorage
function G.mod(path)
    local m = G.mods[path]
    if m ~= nil then return m or nil end
    local at = RS:FindFirstChild("Modules")
    for seg in string.gmatch(path, "[^.]+") do at = at and at:FindFirstChild(seg) end
    if not at then G.bad[path] = "ไม่มีโมดูลนี้"; return nil end -- อาจยังโหลดไม่มา ไม่จำค่า
    local ok, res = G.call(require, at)
    if not ok and getrenv then ok, res = G.call(getrenv().require, at) end
    if not ok then G.bad[path] = trim(res); G.mods[path] = false; task.delay(20, function() G.mods[path] = nil end); return nil end
    G.bad[path] = nil; G.mods[path] = res
    return res
end
function G.req(name, body, wait_) -- ส่งคำสั่งแบบเดียวกับปุ่มในเกม -> ตาราง | nil, เหตุผล
    local gap = os.clock() - (G.last[name] or -9)
    if gap < 0.3 then task.wait(0.3 - gap) end
    G.last[name] = os.clock()
    local ev = G.reqs[name]
    if not ev then
        local net = G.mod("Packages.NetRay")
        if not net then return nil, "ต่อระบบของเกมไม่ได้" end
        local ok, e = G.call(function() return net:RegisterRequestEvent(name, { timeout = 10 }) end)
        if not ok or not e then return nil, "ไม่มีคำสั่ง " .. name end
        ev = e; G.reqs[name] = ev
    end
    local done, res, err = false, nil, nil
    local ok, e = G.call(function()
        ev:Request(body):andThen(function(r) done, res = true, r end):catch(function(x) done, err = true, x end)
    end)
    if not ok then return nil, trim(e) end
    local stop = os.clock() + (wait_ or 11)
    while not done and os.clock() < stop do task.wait() end
    if type(res) == "table" then return res end
    return nil, done and "เซิร์ฟเวอร์ไม่ตอบ" or "หมดเวลา"
end
local function D(...) -- ค่าในข้อมูลผู้เล่น
    local at = LP:FindFirstChild("Data")
    for i = 1, select("#", ...) do at = at and at:FindFirstChild((select(i, ...))) end
    return at
end
local function DV(def, ...) local o = D(...); if o and o:IsA("ValueBase") then return o.Value end return def end
local function now() return workspace:GetServerTimeNow() end
local function marks() return DV(0, "Currencies", "Marks") end
local function level() return DV(1, "Progression", "Level") end
local function char()
    local c = LP.Character
    local h = c and c:FindFirstChildOfClass("Humanoid")
    local r = c and c:FindFirstChild("HumanoidRootPart")
    if h and r and h.Health > 0 then return c, h, r end
    return nil
end
local function gameBusy()
    return LP:GetAttribute("InCreator") == true or LP:GetAttribute("InSlotMenu") == true or LP:GetAttribute("ChoosingSlot") == true or LP:GetAttribute("InCinematic") == true
end
local function comma(n) local s = tostring(math.floor(n + 0.5)); local k; repeat s, k = s:gsub("^(-?%d+)(%d%d%d)", "%1,%2") until k == 0; return s end
local function clock(s) s = math.max(0, math.floor(s)); if s >= 3600 then return string.format("%d:%02d:%02d", s // 3600, s % 3600 // 60, s % 60) end return string.format("%d:%02d", s // 60, s % 60) end

local notify = function() end
local function say(s) if X.status ~= s then X.status = s end end
local function log(s, kind) table.insert(X.log, 1, { os.date("%H:%M"), s, kind }); if #X.log > 40 then table.remove(X.log) end; X.logVer = (X.logVer or 0) + 1 end
local function floorNo() local a = workspace:GetAttribute("Floor"); if type(a) == "number" and a >= 1 then return a end return ({ [72325233440614] = 2, [73099464682298] = 3, [105793393327713] = 2, [137565446609877] = 3 })[game.PlaceId] or 1 end
-- แยกตามโลก: อันไหนใช้ได้แค่โลกเดียว โลกอื่นจะไม่ทำและไม่โชว์ (ค่าที่ตั้งไว้ไม่หาย กลับโลกเดิมก็ใช้ต่อได้) อันที่ไม่อยู่ในนี้ใช้ได้ทุกโลก
local ONLY = { tower = 1, pray = 1, swimmers = 1, sanct = 2 }
function X.here(k) return ONLY[k] == nil or ONLY[k] == floorNo() end
do -- มอน/บอส/สูตรที่เลือกไว้ จำแยกกันคนละโลก
    local PER, f, from = { "mobs", "bosses", "autoLevel", "craftId" }, floorNo(), Cfg.world
    if from == 0 then -- มาจากรุ่นก่อนที่ยังไม่แยก: บอสที่เลือกไว้ไม่มีในโลกนี้สักตัว = เป็นของโลก 1
        from = f
        if f ~= 1 and next(Cfg.bosses) then
            local bs, hit = RS:FindFirstChild("BossSpawns"), false
            for k, v in Cfg.bosses do if v and bs and bs:FindFirstChild(k) then hit = true end end
            if not hit then from = 1 end
        end
    end
    if from ~= f then
        local keep = {}; for _, k in PER do keep[k] = Cfg[k] end
        Cfg.picks = table.clone(Cfg.picks); Cfg.picks["w" .. from] = keep
        local back = Cfg.picks["w" .. f]; if type(back) ~= "table" then back = {} end
        for _, k in PER do local v = back[k]; if type(v) ~= type(DEFAULTS[k]) then v = DEFAULTS[k] end; Cfg[k] = type(v) == "table" and table.clone(v) or v end
        Cfg.homeSpawn = "" -- จุดเกิดเดิมเป็นของโลกเก่า
    end
    if Cfg.world ~= f then Cfg.world = f; Store.dirty = true end
end
local RANK = { Common = 1, Uncommon = 2, Rare = 3, Epic = 4, Legendary = 5, Divine = 6, Mythic = 7, ["Sacred Treasure"] = 8, Secret = 9 }

---------------------------------------------------------------- เคลื่อนที่
local Mv = { hold = nil, parts = {}, partsAt = 0 }
local function applyHold()
    local cf = Mv.hold; if not cf then return end
    local _, _, r = char(); if not r then return end
    r.CFrame = cf; r.AssemblyLinearVelocity = Vector3.zero; r.AssemblyAngularVelocity = Vector3.zero
end
on(Sv.RunService.Heartbeat, function() if Mv.hold then applyHold(); task.defer(applyHold) end end)
on(Sv.RunService.Stepped, function()
    if Mv.hold or Cfg.noclip then
        local c = LP.Character; if not c then return end
        if Mv.char ~= c or os.clock() - Mv.partsAt > 1 then
            Mv.char, Mv.partsAt = c, os.clock()
            for _, p in c:GetDescendants() do if p:IsA("BasePart") and p.CanCollide then Mv.parts[p] = true end end
        end
        for p in Mv.parts do if p.Parent then p.CanCollide = false else Mv.parts[p] = nil end end
        Mv.ghost = true
    elseif Mv.ghost then
        Mv.ghost = false
        for p in Mv.parts do if p.Parent then p.CanCollide = true end end
        table.clear(Mv.parts); Mv.partsAt = 0
    end
end)
local rayP = RaycastParams.new(); rayP.FilterType = Enum.RaycastFilterType.Exclude; rayP.IgnoreWater = true
function Mv.ground(p, down)
    rayP.FilterDescendantsInstances = { workspace:FindFirstChild("Alive") or LP.Character, LP.Character }
    local h = workspace:Raycast(p + V3(0, 6, 0), V3(0, -(down or 80), 0), rayP)
    return h and h.Position
end
function Mv.release()
    if not Mv.hold then return end
    local _, _, r = char()
    if r then
        local g = Mv.ground(r.Position, 400)
        if g then
            if r.Position.Y - g.Y > 8 then Mv.hold = CFrame.new(g + V3(0, 3.5, 0)); task.wait(0.1) end
        elseif not Mv.forceDrop then return end -- ยังไม่มีพื้น (แมพยังโหลดไม่มา) ค้างไว้ก่อน กันตกแมพ
    end
    Mv.hold = nil
end
-- "แบบในเกม": เดินด้วยระบบเดินของตัวละคร มีท่าวิ่ง ความเร็วเท่าวิ่งของเกม
-- ไม่เรียกคำสั่งวิ่ง/พุ่งของเกม เลยไม่กินสตามินา เหลือไว้ให้สกิลกับการตี
Mv.NAT = "แบบในเกม"
Mv.gain = { Light = 1.8, Medium = 1.92, Heavy = 1.76 } -- วิ่งเต็มที่ / เดินปกติ ของแต่ละน้ำหนักชุด
function Mv.nat() return Cfg.moveMode == Mv.NAT end
function Mv.pace() return Mv.nat() and 28 or Cfg.moveMode == "วาร์ปทันที" and 1000 or Cfg.speed end
function Mv.steer(goal, slow) -- หันไปทางจุดนี้แล้วเดิน คืนระยะแนวราบที่เหลือ (ต้องเรียกซ้ำเรื่อยๆ หยุดเรียก = หยุดเดิน)
    local _, _, r = char(); if not r then Mv.dir = nil; return math.huge end
    local gap = (goal - r.Position) * V3(1, 0, 1); local d = gap.Magnitude
    if d < 0.3 then Mv.dir = nil; return d end
    local want = gap.Unit
    if Mv.dir and d > 8 then local mix = Mv.dir:Lerp(want, 0.35); if mix.Magnitude > 0.2 then want = mix.Unit end end -- เลี้ยวโค้ง ไม่หักมุม
    Mv.dir, Mv.dirAt, Mv.slow = want, os.clock(), slow == true
    return d
end
function Mv.halt() Mv.dir = nil end
function Mv.anim(h, go, speed) -- ท่าวิ่งของเกมเอง ตามน้ำหนักชุดที่ใส่
    if go and Mv.runOf ~= h then
        Mv.runOf, Mv.run = h, nil
        pcall(function()
            local list = G.mod("Controllers.MovementController.WeightAnims"); local w = LP:FindFirstChild("Build")
            local id = list and (list[w and w.Value or "Medium"] or list.Medium).Run; if type(id) ~= "string" then return end
            local a = Instance.new("Animation"); a.AnimationId = id
            local t = h:FindFirstChildOfClass("Animator"):LoadAnimation(a); t.Priority = Enum.AnimationPriority.Movement; t.Looped = true; Mv.run = t
        end)
    end
    local t = Mv.run; if not t then return end
    pcall(function()
        if go then if not Mv.running then t:Play(0.2, 10); Mv.running = true end; t:AdjustSpeed(math.clamp(0.45 + (speed - 15) / 13.8, 0.45, 2.4))
        elseif Mv.running then Mv.running = false; t:Stop(0.2) end
    end)
end
function Mv.stopWalk()
    if not Mv.moving then return end
    Mv.moving, Mv.dir, Mv.build = false, nil, 0
    local _, h = char(); if h then h:Move(Vector3.zero, false); if Mv.raw then h.WalkSpeed = Mv.raw end; Mv.anim(h, false) end
    Mv.raw, Mv.set = nil, nil
end
Mv.build = 0
on(Sv.RunService.Stepped, function(_, dt)
    if Mv.dir and (Mv.hold or os.clock() - Mv.dirAt > 0.3) then Mv.dir = nil end
    if not Mv.dir then return Mv.stopWalk() end
    local _, h = char(); if not h then return Mv.stopWalk() end
    Mv.moving = true
    h:Move(Mv.dir, false)
    -- เกมคิดความเร็วเดินใหม่ทุกเฟรม (รวมติดช้า/บัฟ) เอาค่านั้นมาคูณเป็นความเร็ววิ่ง ถ้าเกมยังไม่คิดใหม่ก็ใช้ค่าเดิม ไม่คูณซ้ำ
    if h.WalkSpeed ~= Mv.set then Mv.raw = h.WalkSpeed end
    Mv.build = math.clamp(Mv.build + (Mv.slow and -3 or 0.7) * math.min(dt or 0.016, 0.1), 0, 1) -- ค่อยๆ เร่งเหมือนวิ่งจริง
    local w = LP:FindFirstChild("Build"); local full = Mv.gain[w and w.Value or "Medium"] or Mv.gain.Medium
    local v = Mv.raw * (Mv.slow and 1 or 1 + (full - 1) * (0.4 + 0.6 * Mv.build))
    if Cfg.walk then v = math.max(v, Cfg.walkSpeed) end
    h.WalkSpeed = v; Mv.set = h.WalkSpeed
    Mv.anim(h, not Mv.slow, v)
end)
function Mv.dry(p, down) -- พื้นที่ยืนได้จริง ไม่ใช่ก้นน้ำ
    rayP.FilterDescendantsInstances = { workspace:FindFirstChild("Alive") or LP.Character, LP.Character }
    rayP.IgnoreWater = false
    local h = workspace:Raycast(p + V3(0, 6, 0), V3(0, -(down or 80), 0), rayP)
    rayP.IgnoreWater = true
    return h and h.Material ~= Enum.Material.Water and h.Position or nil
end
function Mv.path(a, b) -- หาทางเดินอ้อมกำแพง คืนรายการจุด | nil = เดินไปไม่ได้
    local ok, pts = pcall(function()
        local p = Sv.PathfindingService:CreatePath({ AgentRadius = 2.5, AgentHeight = 5.5, AgentCanJump = true, WaypointSpacing = 8, Costs = { Water = math.huge } })
        p:ComputeAsync(a, b)
        return p.Status == Enum.PathStatus.Success and p:GetWaypoints() or nil
    end)
    return ok and pts and #pts > 0 and pts or nil
end
function Mv.follow(pts, last, near, stop) -- เดินตามจุด คืน "ok" | "stuck" | "stop" (โดนสั่งหยุด/ตาย)
    local epoch, i = X.epoch, 1
    local best, at, hops = math.huge, os.clock(), 0
    while X.alive do
        local _, h, r = char(); if not r or X.epoch ~= epoch or gameBusy() then Mv.halt(); return "stop" end
        if stop and stop() or not Mv.nat() then return "ok" end -- เปลี่ยนวิธีไปกลางทาง = เลิกเดิน
        local me = r.Position
        while i < #pts and ((pts[i].Position - me) * V3(1, 0, 1)).Magnitude < 3.5 do i += 1; best, at = math.huge, os.clock(); if pts[i].Action == Enum.PathWaypointAction.Jump then h.Jump = true end end
        local left = ((pts[#pts].Position - me) * V3(1, 0, 1)).Magnitude
        if i == #pts and left <= (last and near or 5) then return "ok" end
        local d = Mv.steer(pts[i].Position, last and left < 7)
        if d < best - 1 then best, at, hops = d, os.clock(), 0 end
        if os.clock() - at > 0.8 then hops += 1; at = os.clock(); if hops > 3 then Mv.halt(); return "stuck" end; h.Jump = true end
        task.wait()
    end
    return "stop"
end
function Mv.walk(target, near, stop) -- คืน true = ถึงแล้ว | false = โดนสั่งหยุด | nil = ปลายทางนี้เดินไปไม่ได้
    local bad = 0
    near = math.max(near, 1.5)
    while X.alive do
        local _, _, r = char(); if not r then return false end
        if stop and stop() then return true end
        if not Mv.nat() then Mv.halt(); return nil end
        local g = Mv.dry(target, 60); local gap = (target - r.Position) * V3(1, 0, 1)
        if gap.Magnitude < 250 and (not g or target.Y - g.Y > (near < 5 and 12 or 32)) then return nil end -- ลอยอยู่กลางอากาศ/กลางน้ำ/แมพไม่มีพื้น
        if gap.Magnitude <= near then Mv.halt(); return g ~= nil and math.abs(r.Position.Y - g.Y) < 10 or nil end
        if Mv.hold then Mv.release(); if Mv.hold then return nil end end
        local me, last, pts = r.Position, gap.Magnitude <= 170, nil
        local foot = me - V3(0, 2.5, 0)
        if last then pts = Mv.path(foot, g + V3(0, 0.5, 0)) end
        if not pts then
            local n = math.min(140, gap.Magnitude * 0.7); last = false
            if n > 12 then for _, a in { 0, 0.6, -0.6, 1.2, -1.2 } do
                local u = gap.Unit; local c, s = math.cos(a), math.sin(a)
                local q = Mv.dry(me + V3(u.X * c - u.Z * s, 0, u.X * s + u.Z * c) * n + V3(0, 90, 0), 260)
                if q then pts = Mv.path(foot, q + V3(0, 0.5, 0)); if pts then break end end
            end end
        end
        local how = pts and Mv.follow(pts, last, near, stop) or "stuck"
        if how == "stop" then return false end
        local _, _, r2 = char(); if not r2 then return false end
        -- เดินแล้วไม่ใกล้ขึ้นหลายรอบ = ติด/ทางตัน/มีน้ำขวาง ลอยข้ามเฉพาะช่วงนั้นแล้วเดินต่อ
        if how == "stuck" or ((target - r2.Position) * V3(1, 0, 1)).Magnitude > gap.Magnitude - 8 and not last then bad += 1 end
        if how == "stuck" and not pts or bad >= 3 then
            bad = 0; Mv.halt()
            local to; for n = 60, gap.Magnitude - 25, 40 do to = Mv.dry(r2.Position + gap.Unit * n + V3(0, 90, 0), 260); if to then break end end
            if not to then return nil end
            if not Mv.fly(to + V3(0, 3.5, 0), 1) then return false end
            Mv.release()
        end
    end
    return false
end
function Mv.hot(target) -- ไปใกล้ๆ ทั้งที่มอนอยู่แถวนี้: ลอยไปแทน ลงพื้นแล้วโดนรุม
    local _, _, r = char(); if not r or not Mv.mobs or (target - r.Position).Magnitude > 90 then return false end
    for _, e in Mv.mobs() do if e.h.Health > 0 and e.r.Parent and math.min((e.r.Position - r.Position).Magnitude, (e.r.Position - target).Magnitude) < 40 then return true end end
    return false
end
function Mv.close(d) -- มีมอนมาประชิดตัวเราไหม
    local _, _, r = char(); if not r or not Mv.mobs then return false end
    for _, e in Mv.mobs() do if e.h.Health > 0 and e.r.Parent and (e.r.Position - r.Position).Magnitude < d then return true end end
    return false
end
function Mv.go(target, near, face, stop) -- ไปที่จุด คืน true เมื่อถึง | stop() = ถึงก่อนได้ (ใช้ตอนเดิน)
    local epoch = X.epoch
    for _ = 1, 8 do
        if not Mv.nat() or face or Cfg.safe and Mv.hot(target) then break end
        if Cfg.safe and Mv.close(16) then -- มอนประชิดอยู่: ลอยข้ามออกจากวงก่อน แล้วค่อยลงวิ่งต่อ
            local _, _, r = char(); local v = (target - r.Position) * V3(1, 0, 1)
            local p = r.Position + v.Unit * math.min(45, v.Magnitude); local g = Mv.ground(p + V3(0, 40, 0), 120)
            if not Mv.fly(V3(p.X, math.max(r.Position.Y, g and g.Y or -1e4) + 14, p.Z), 1) then return false end
        end
        local cut = false
        local ok = Mv.walk(target, near or 1, function()
            if stop and stop() then return true end
            cut = Cfg.safe and Mv.close(11); return cut
        end)
        if ok == nil then break end
        if not (ok and cut) or not X.alive or X.epoch ~= epoch then return ok and X.alive and X.epoch == epoch end
    end
    return Mv.fly(target, near, face)
end
function Mv.fly(target, near, face)
    local epoch = X.epoch
    local _, _, r = char(); if not r then return false end
    near = near or 1
    local from = r.Position
    local flat = V3(target.X - from.X, 0, target.Z - from.Z)
    local total = (target - from).Magnitude
    if total > 250 then task.spawn(pcall, function() LP:RequestStreamAroundAsync(target, 5) end) end
    local dir = flat.Magnitude > 0.5 and flat.Unit or r.CFrame.LookVector
    if total > near then
        if Cfg.moveMode == "วาร์ปทันที" then
            Mv.hold = CFrame.lookAt(target, target + dir); applyHold(); task.wait(0.12)
        else
            local hump = math.min(70, total * 0.22); if total < 40 then hump = 0 end
            local gone = 0
            while X.alive do
                local dt = task.wait()
                local _, _, rr = char(); if not rr then Mv.hold = nil; return false end
                if X.epoch ~= epoch or gameBusy() then return false end
                gone = math.min(total, gone + math.max(20, Cfg.speed) * math.min(dt, 0.1))
                local a = gone / total
                local p = from:Lerp(target, a) + V3(0, hump * math.sin(math.pi * a), 0)
                Mv.hold = CFrame.lookAt(p, p + dir)
                if gone >= total - 0.01 then break end
            end
        end
    end
    Mv.hold = face or CFrame.lookAt(target, target + dir)
    if total > 250 and X.alive then -- รอแมพตรงปลายทางโหลด
        local stop = os.clock() + 4
        while os.clock() < stop and X.alive and not Mv.ground(target, 120) do task.wait(0.1) end
    end
    return X.alive and X.epoch == epoch
end
function Mv.goGround(p, near) -- ไปยืนบนพื้นตรงจุดนั้น
    if not Mv.go(p + V3(0, 4, 0), near) then return false end
    local g = Mv.ground(p + V3(0, 6, 0), 60)
    if g and Mv.hold then Mv.hold = CFrame.new(g + V3(0, 3.5, 0)) * (Mv.hold and Mv.hold.Rotation or CFrame.identity); task.wait(0.05) end
    return true
end
local function distTo(p) local _, _, r = char(); return r and (r.Position - p).Magnitude or math.huge end

---------------------------------------------------------------- ข้อมูลมอน / บอส / แผนที่
local W = { mobs = {}, at = 0, info = {} }
function W.data(t)
    local i = W.info[t]
    if i == nil then
        local M = G.mod("Data.Mobs"); if not M then return nil end
        local ok, d = G.call(M.GetByName, t)
        i = ok and type(d) == "table" and type(d.health) == "number" and d or false
        W.info[t] = i
    end
    return i or nil
end
function W.name(t) local d = W.data(t); return d and d.displayName or t end
function W.lv(t) local d = W.data(t); return d and d.level or 0 end
function W.isBoss(t) local d = W.data(t); return t == "KingCrab" or (d ~= nil and (d.boss == true or d.miniboss == true or d.worldBoss == true)) end
W.ELITE = { ElderBeholder = true, ArcaneGuardian = true } -- ตัวใหญ่ในหอคอย ไม่ใช่มอนฟาร์ม
local SEA = { SeaMonster = true, Leviathankin = true }
function W.scan()
    if os.clock() - W.at < 0.2 then return W.mobs end
    W.at = os.clock()
    local list = {}
    local alive = workspace:FindFirstChild("Alive"); alive = alive and alive:FindFirstChild("Mobs")
    for _, m in alive and alive:GetChildren() or {} do
        if m:IsA("Model") and m:GetAttribute("Summoned") ~= true and m:GetAttribute("Owner") == nil and m:GetAttribute("OwnerUserId") == nil then
            local h, r = m:FindFirstChildOfClass("Humanoid"), m:FindFirstChild("HumanoidRootPart")
            local t = m:GetAttribute("MobType") or m.Name:match("^(.-)%-") or m.Name
            if m:GetAttribute("Swimmer") == true then SEA[t] = true end
            if h and r and h.Health > 0 and not (W.deep(r.Position) and not X.N.flag()) then table.insert(list, { m = m, h = h, r = r, t = t, lv = m:GetAttribute("Level") or W.lv(t) }) end
        end
    end
    W.mobs = list
    return list
end
Mv.mobs = W.scan
function W.iceOpen() -- โลก 2: ประตูทะเลน้ำแข็งเปิดให้เราหรือยัง (เกมบอกไว้ที่ตัวเรา)
    local a = LP:GetAttribute("GatesOpen")
    return type(a) == "string" and a:find(",IceOceanGate,", 1, true) ~= nil or DV(false, "Defeated", "RimefangAlpha") == true
end
function W.shut(p) return floorNo() == 2 and p.Z < -1900 and p.Z > -11000 and not W.iceOpen() end -- จุดนี้อยู่หลังประตูที่ยังไม่เปิด เข้าไปโดนเกมดันกลับ
function W.types() -- มอนธรรมดาที่มีในชั้นนี้ เรียงเลเวล
    local seen, out = {}, {}
    local function add(t) if not seen[t] and W.data(t) and not W.isBoss(t) then seen[t] = true; table.insert(out, t) end end
    local q = RS:FindFirstChild("QuestAreas")
    for _, f in q and q:GetChildren() or {} do if #f:GetChildren() > 0 then add(f.Name) end end
    for _, e in W.scan() do add(e.t) end
    table.sort(out, function(a, b) local x, y = W.lv(a), W.lv(b); if x == y then return a < b end return x < y end)
    return out
end
function W.areas(t)
    local out = {}
    local q = RS:FindFirstChild("QuestAreas"); q = q and q:FindFirstChild(t)
    local l, inner = q and q:GetChildren() or {}, false
    for _, v in l do if v.Name:find("^RootHalls") then inner = true end end
    for _, v in l do
        local deep = v.Name:find("^RootHalls") ~= nil -- อยู่ในหอคอย: ถ้าตอนนี้เข้าไม่ได้ก็ไม่นับ | "TowerGate" เป็นแค่ป้ายชี้ทางเข้า ไม่มีมอนอยู่
        if v:IsA("Vector3Value") and not (inner and v.Name == "TowerGate") and not (deep and not X.N.canEnter()) and not W.shut(v.Value) then table.insert(out, v.Value) end
    end
    return out
end
function W.deep(p) return floorNo() == 2 and p.Z < -11000 and p.Z > -13000 and p.Y > 500 end -- โลก 2: จุดนี้อยู่ในหอคอยน้ำแข็ง
W.gone = {}
W.HUNT = { Skaldris = { V3(-108, 28, -744), 600 }, Tusk = { V3(-775, 112, 1246), 180 } } -- โลก 2: เกมไม่บอกเวลาเกิด ต้องบินไปดูเอง { จุดเกิด, ไม่เจอแล้วพักกี่วิ }
W.SANCT = { Glacius = true, Vaelrime = true } -- บอสในหอคอยโลก 2 (เกมสร้างห้องให้ตอนเข้าไปแล้วเท่านั้น)
function W.bosses() -- { key, t, lv, name, alive, pos, left }
    local out, have = {}, {}
    local f = RS:FindFirstChild("BossSpawns")
    for _, c in f and f:GetChildren() or {} do
        local t, p = c:GetAttribute("MobType"), c:GetAttribute("Position")
        if type(t) == "string" and typeof(p) == "Vector3" then
            have[t] = true
            local ra = c:GetAttribute("RespawnAt") or 0
            table.insert(out, { key = c.Name, t = t, lv = W.lv(t), name = W.name(t), alive = c:GetAttribute("Alive") == true, pos = p,
                left = ra > 0 and math.max(0, ra - now()) or nil, dungeon = c.Name:find("^Dungeon") ~= nil or c.Name:find("^Sanct") ~= nil or W.deep(p),
                room = c.Name:find("^IgrisHall") and distTo(p) <= 400, -- เราเข้าไปอยู่ในห้องลับเองแล้ว
                shut = c.Name:find("^IgrisHall") and distTo(p) > 400 and "ห้องลับ" or W.shut(p) and "ประตูยังปิด" or nil }) -- shut = ตอนนี้ไปหาไม่ได้
        end
    end
    for _, e in W.scan() do
        if not have[e.t] and W.isBoss(e.t) and e.h.Health > 0 then have[e.t] = true; table.insert(out, { key = e.t, t = e.t, lv = e.lv, name = W.name(e.t), alive = true, pos = e.r.Position,
            dungeon = floorNo() == 1 and e.r.Position.Z < -5000 or W.deep(e.r.Position), shut = W.shut(e.r.Position) and "ประตูยังปิด" or nil }) end
    end
    if floorNo() == 2 then
        local function add(t, p, deep) if have[t] or not W.data(t) then return end
            local left = (W.gone[t] or 0) - os.clock()
            table.insert(out, { key = t, t = t, lv = W.lv(t), name = W.name(t), alive = left <= 0, left = left > 0 and left or nil, pos = p, dungeon = deep, guess = true, shut = W.shut(p) and "ประตูยังปิด" or nil })
        end
        for t, h in W.HUNT do add(t, h[1]) end
        for t in W.SANCT do add(t, V3(676.8, 95, -3453), true) end
        for _, b in out do if W.data(b.t) and W.data(b.t).projectileImmune and select(2, X.F.reach()) then b.shut = b.shut or "ต้องใช้อาวุธประชิด" end end
    end
    table.sort(out, function(a, b) if a.lv == b.lv then return a.key < b.key end return a.lv < b.lv end)
    return out
end
-- จุดสำคัญของแต่ละชั้น (จากดัมป์จริง) ใช้ตอนแมพยังโหลดไม่มา
local PLACES = {
    { { "จัตุรัสเมือง", V3(1617, 5, -748) }, { "ร้านพ่อค้า", V3(1569, 7, -729) }, { "โรงตีเหล็ก", V3(1676.7, 5, -799) }, { "กระดานเควสเมือง", V3(1602.3, 5, -718) }, { "ชายหาดปู", V3(860, 4, 70) }, { "พ่อค้าทะเล", V3(798, 6, 59) },
      { "ที่ราบสูง", V3(2380, 59, -30) }, { "สุสาน (จุดสวดมนต์)", V3(2860, 64, 760) }, { "Lazy Dave", V3(1594, 3.5, -165) }, { "ประตูหอคอย", V3(2560, 66, 1400) }, { "ประตูอาซูร์", V3(2246, 66, 843) } },
    { { "เมือง Emberhold", V3(-718, 56, -1606) }, { "ร้านพ่อค้า", V3(-774.2, 57, -1601) }, { "โรงตีเหล็ก", V3(-683.9, 55, -1574) }, { "กระดานเควสเมือง", V3(-701.2, 56, -1586) }, { "Old Refuge", V3(-840, 229, 238) }, { "ค่าย Raider", V3(-1300, 50, -1060) },
      { "Cairn Warden", V3(-694, 137, -1795) }, { "Rimefang Alpha", V3(-756, 314, 985) }, { "Yeti", V3(735, 77, 225) }, { "กระดานทะเลน้ำแข็ง", V3(-699.7, 40, -2117) }, { "Tower Gate", V3(672, 56, -3432) } },
    { },
}
local BEACON_NAME = { Town = "จัตุรัสเมือง", Beach = "ชายหาดปู", Plateau = "ที่ราบสูง", TowerGate = "ประตูหอคอย", WorldGate = "ประตูโลก", WeepingYardGate = "ประตูสุสาน" }
local BOARD_POS = {
    { Town = V3(1602.3, 9.1, -728.9), Beach = V3(804.4, 7.6, 62.5), Plateau = V3(2409.5, 63.7, -75.6) },
    { Emberhold = V3(-701.2, 58.9, -1595.9), F2_IceOcean_Board = V3(-699.7, 42.7, -2126.8), F2_B1_Board = V3(-840, 229, 238) },
}
local BOARD_NEAR = { F2_B1_Board = true } -- รู้แค่ว่าอยู่แถวนั้น ไปถึงแล้วค่อยดูตัวจริง
function W.beacons()
    local out, have = {}, {}
    local f = workspace:FindFirstChild("Beacons")
    for _, b in f and f:GetChildren() or {} do
        local ok, cf = pcall(function() return b:GetPivot() end)
        if ok and cf.Position.Magnitude > 1 then
            have[b.Name] = true
            local B = G.mod("Data.Beacons"); local d = B and B.List and B.List[b.Name]
            table.insert(out, { id = b.Name, name = BEACON_NAME[b.Name] or (d and d.Name) or b.Name, pos = cf.Position, open = DV(false, "Travel", "Beacons", b.Name) == true or (d ~= nil and d.Default == true) })
        end
    end
    local B = floorNo() > 1 and G.mod("Data.Beacons") -- บีคอนไกลๆ แมพยังไม่โหลดมา: ใช้ตำแหน่งจากตารางของเกมไปก่อน
    for id, d in B and B.List or {} do
        if not have[id] and d.World == "Floor" .. floorNo() and typeof(d.At) == "Vector3" and not d.Gate and not d.Stop then
            table.insert(out, { id = id, name = d.Name or id, pos = d.At, open = DV(false, "Travel", "Beacons", id) == true or d.Default == true, guess = true })
        end
    end
    table.sort(out, function(a, b) return a.id < b.id end)
    return out
end
function W.toBeacon(q) -- ไปยืนข้างบีคอน (ตำแหน่งคร่าวๆ = พอตัวจริงโหลดมาแล้วขยับไปหา)
    if not Mv.goGround(q.pos + V3(0, 0, 9), 3) then return false end
    if q.guess then
        local stop, real = os.clock() + 4, nil
        repeat for _, b in W.beacons() do if b.id == q.id and not b.guess then real = b end end; if not real then task.wait(0.2) end until real or os.clock() > stop or not X.alive
        if real then q.pos, q.guess = real.pos, nil; if distTo(real.pos) > 14 then return Mv.goGround(real.pos + V3(0, 0, 9), 3) end end
    end
    return true
end
function W.stall()
    local best, bd = nil, math.huge
    for _, v in Sv.CollectionService:GetTagged("MerchantStall") do
        local s = v:FindFirstChild("ShopSpot")
        if s and s:IsA("BasePart") then local d = distTo(s.Position); if d < bd then best, bd = s.Position, d end end
    end
    if best then return best end
    return ({ V3(1569.1, 7, -734.9), V3(-774.2, 57.2, -1606) })[floorNo()]
end
function W.forge()
    local ts = workspace:FindFirstChild("TownSquare") or Sv.CollectionService:GetTagged("TownSquare")[1]
    local b = ts and ts:FindFirstChild("blacksmith"); local s = b and b:FindFirstChild("ForgeSpot")
    if s and s:IsA("BasePart") then return s.Position end
    return ({ V3(1676.7, 4.4, -804.7), V3(-683.9, 54.6, -1579) })[floorNo()]
end

---------------------------------------------------------------- ต่อสู้
-- เกมนี้มีระบบ Auto M1 / Auto Skills ของตัวเอง สคริปต์แค่เปิดสวิตช์นั้นตอนอยู่ใกล้มอน การตี/คูลดาวน์/ดาเมจเป็นของเกมล้วนๆ
local due = {}
local function I_due(k, every) if (due[k] or 0) > os.clock() then return false end due[k] = os.clock() + every; return true end
local F = { skip = {}, kills = 0, bossKills = 0, area = {} }
X.F = F
function F.native(m1, sk)
    if LP:GetAttribute("AutoM1") ~= m1 then LP:SetAttribute("AutoM1", m1) end
    if LP:GetAttribute("AutoSkills") ~= sk then LP:SetAttribute("AutoSkills", sk) end
    if sk then
        local off, on = X.T.autoLists()
        if LP:GetAttribute("AutoSkillsOff") ~= off then LP:SetAttribute("AutoSkillsOff", off) end
        if LP:GetAttribute("AutoSkillsOn") ~= on then LP:SetAttribute("AutoSkillsOn", on) end
    end
    F.nat = m1 or sk
end
function F.restore() -- คืนสวิตช์ตามที่ตั้งในเกม
    for _, k in { "AutoM1", "AutoSkills", "AutoSkillsOff", "AutoSkillsOn", "AttackWarnings" } do
        local v = DV(nil, "Settings", k)
        if v ~= nil and LP:GetAttribute(k) ~= v then LP:SetAttribute(k, v) end
    end
    F.nat = false
end
-- เกมเล็งธนู/ปืน/ไม้เท้า/สกิลยิง ตามเคอร์เซอร์เมาส์ -> ตอนสคริปต์กำลังตี ให้เล็งที่มอนแทน จะเอาเมาส์ไปทำอย่างอื่นก็ได้
local Aim = {}
function Aim.at(c, e, flat) -- สูตรเดียวกับระบบช่วยเล็งของเกม (เผื่อมอนเดิน + ลูกธนูตก) คืน จุดยิง, ทิศ, จุดเป้า
    local hrp = c:FindFirstChild("HumanoidRootPart"); if not hrp then return nil end
    local o = hrp.Position + V3(0, 1.2, 0) + hrp.CFrame.LookVector * 1.2
    local Wp = G.mod("Data.Weapons"); local ok, d = false, nil
    if Wp then ok, d = G.call(Wp.GetByName, DV("", "Equipment", "Weapon")) end
    local pj = ok and type(d) == "table" and type(d.Projectile) == "table" and d.Projectile or nil
    local speed = math.max(1, (pj and tonumber(pj.Speed) or 120) * (1 + (tonumber(LP:GetAttribute("ProjectileSpeedBonus")) or 0)))
    local p = e.r.Position
    p += e.r.AssemblyLinearVelocity * V3(1, 0, 1) * ((p - o).Magnitude / speed) * 0.8
    if pj and not flat then local t = (p - o).Magnitude / speed; p += V3(0, 0.5 * (tonumber(pj.Gravity) or 0) * t * t, 0) end
    if (p - o).Magnitude < 0.05 then return nil end
    return o, (p - o).Unit, p
end
function Aim.on()
    local WC = G.mod("Controllers.WeaponController"); if Aim.wc or not WC or type(WC.GetAim) ~= "function" then return end
    local old = WC.GetAim
    local function new(c, range, flat)
        local e = F.foe
        if X.alive and F.nat and e and e.r.Parent and e.h.Health > 0 then
            local ok, o, dir, at = pcall(Aim.at, c, e, flat); if ok and o then return o, dir, at end
        end
        return old(c, range, flat)
    end
    if pcall(function() WC.GetAim = new end) then Aim.wc, Aim.old, Aim.new = WC, old, new end
end
function Aim.off() if Aim.wc and Aim.wc.GetAim == Aim.new then Aim.wc.GetAim = Aim.old end Aim.wc = nil end
X.Aim = Aim
function F.reach()
    local Wp = G.mod("Data.Weapons"); local n = DV("", "Equipment", "Weapon")
    if not Wp or n == "" then return 11, false end
    if F.rn ~= n then
        local ok, d = G.call(Wp.GetByName, n)
        if not ok or type(d) ~= "table" then local _, _, d2 = X.I.item(n); ok, d = d2 ~= nil, d2 end
        F.rn, F.rv = n, (ok and type(d) == "table" and type(d.Projectile) == "table") and math.min((d.Projectile.Range or 120) * 0.7, 110) or false
    end
    if F.rv then return F.rv, true end
    return 11, false
end
function F.middle(e) -- รวมมอนอยู่: ขยับไปกลางกลุ่ม และหันด้านกว้างของกล่องตีไปตามแนวที่มอนเรียงกัน
    local sum, n, far, fd = Vector3.zero, 0, nil, 0
    if Cfg.gather and e == F.foe and not e.boss then
        for _, o in W.scan() do
            if o.m ~= e.m and o.h.Health > 0 and o.r.Parent then
                local v = (o.r.Position - e.r.Position) * V3(1, 0, 1); local d = v.Magnitude
                if d < 8 then sum += v; n += 1; if d > fd then far, fd = v, d end end
            end
        end
    end
    if n == 0 or fd < 0.5 then return Vector3.zero, V3(0.05, 0, 0.3) end
    local mid = sum / (n + 1); if mid.Magnitude > 2.5 then mid = mid.Unit * 2.5 end -- ตัวหลักต้องยังอยู่ในกล่องตี
    local u = far.Unit; return mid, V3(-u.Z, 0, u.X) * 0.3
end
-- "จุดที่มอนตีไม่ถึง": กล่องตีของมอนสูงจากกลางตัวแค่ 2-6 ม. แต่อาวุธเราตีลงไปได้ 6-7 ม.
-- เลยลอยเหนือหัวให้สูงสุดเท่าที่ยังตีมันถึง แล้วปรับเองจากผลจริง (ตีไม่เข้า = ลดลง, ยังโดนตี = ขยับขึ้น)
function F.blade() -- ระยะที่ปลายกล่องตีของอาวุธไปถึง (ท่าที่สั้นสุดในชุด)
    F.reach()
    if F.bn ~= F.rn or not F.bv then
        local Wp = G.mod("Data.Weapons"); local ok, d = false, nil
        if Wp and F.rn then ok, d = G.call(Wp.GetByName, F.rn) end
        local v; for _, h in ok and type(d) == "table" and type(d.Hitboxes) == "table" and d.Hitboxes or {} do
            if typeof(h.Size) == "Vector3" then local o = typeof(h.Offset) == "CFrame" and h.Offset.Position.Z or typeof(h.Offset) == "Vector3" and h.Offset.Z or -4; local q = h.Size.Z / 2 - o; v = math.min(v or q, q) end
        end
        F.bn, F.bv = F.rn, math.clamp(v or 6, 3.5, 12)
    end
    return F.bv
end
F.tops = setmetatable({}, { __mode = "k" })
function F.tall(e) -- หัวมอนอยู่สูงจากกลางตัวเท่าไหร่
    local c = F.tops[e.m]; if c and os.clock() - c[1] < 1.5 then return c[2] end
    local at, v = e.r.Position, e.r.Size.Y / 2
    local wide = math.max(e.r.Size.X, e.r.Size.Z) / 2 + 1.5
    for _, p in e.m:GetDescendants() do
        if p:IsA("BasePart") and p.CanQuery ~= false and ((p.Position - at) * V3(1, 0, 1)).Magnitude < wide then v = math.max(v, p.Position.Y + math.min(p.Size.X, p.Size.Y, p.Size.Z) / 2 - at.Y) end
    end
    v = math.min(v, e.r.Size.Y / 2 + 10); F.tops[e.m] = { os.clock(), v }
    return v
end
F.perch = {}
function F.high(e) -- ความสูงที่ลอยเหนือกลางตัวมอน
    local k = F.perch[e.t]; local low = e.r.Size.Y / 2 + 2.5
    return math.max(low, F.blade() + F.tall(e) - 0.8 - (k and k.d or 0)), low
end
function F.tune(e, hit, hurt) -- ปรับความสูงจากผลจริง จำไว้ใช้กับมอนชนิดเดียวกัน
    local k = F.perch[e.t]; if not k then k = { d = 0, at = os.clock() }; F.perch[e.t] = k end
    if k.e ~= e.m then k.e, k.at = e.m, os.clock() end
    if hit then k.at = os.clock(); return end
    if (e.m:GetAttribute("IFramesUntil") or 0) > now() then k.at = os.clock(); return end
    if hurt then
        if k.d >= 0.4 and k.d - 0.4 > (k.miss or -1) then k.d -= 0.4; k.at = os.clock() end
    elseif os.clock() - k.at > 2 then
        local h, low = F.high(e); k.at = os.clock()
        if h > low then k.miss = k.d; k.d += 0.9 end
    end
end
function F.evade() return Cfg.dodge or Cfg.safe end
F.air = setmetatable({}, { __mode = "k" }) -- ตัวที่ยืนพื้นตีไม่ถึง ให้ลอยตีแทน
function F.foot(e) -- โหมดแบบในเกม: ตัวนี้ยืนพื้นสู้ได้ไหม
    if not Mv.nat() or Cfg.safe or F.air[e.m] or SEA[e.t] then return false end
    local g = Mv.dry(e.r.Position, 40 + e.r.Size.Y)
    return g ~= nil and e.r.Position.Y - g.Y < e.r.Size.Y / 2 + 9
end
function F.spot(e) -- จุดยืน + หันหน้า
    local r = e.r; local c = r.Position
    local half = math.max(r.Size.X, r.Size.Z) / 2
    local reach, ranged = F.reach()
    if F.foot(e) then -- เดินเข้าไปหยุดตรงด้านที่เราอยู่ ไม่วิ่งอ้อมหลัง
        local _, _, me = char(); local out = me and (me.Position - c) * V3(1, 0, 1) or Vector3.zero
        out = out.Magnitude > 0.5 and out.Unit or -(r.CFrame.LookVector * V3(1, 0, 1)); out = out.Magnitude > 0.05 and out.Unit or V3(0, 0, 1)
        local d = half + (ranged and math.clamp(reach * 0.5, 12, 45) or F.alt and 1 or math.clamp(Cfg.dist, 1, 4))
        local p = c + out * d; return CFrame.lookAt(p, c)
    end
    if Cfg.safe and (ranged or not F.alt) then
        if ranged then local side = F.alt and 16 or 4; local p = c + V3(0, math.max(18, F.tall(e) + 12), 0); local _, _, me = char(); local b = me and (me.Position - c) * V3(1, 0, 1) or Vector3.zero; p += b.Magnitude > 0.5 and b.Unit * side or V3(0, 0, side); return CFrame.lookAt(p, c) end
        local mid, tilt = F.middle(e); local p = c + mid + V3(0, F.high(e), 0)
        return CFrame.lookAt(p + tilt, c + mid)
    end
    if ranged then
        local d = half + math.clamp(reach * 0.5, 12, 45)
        local back = r.CFrame.LookVector * V3(1, 0, 1); back = back.Magnitude > 0.05 and back.Unit or V3(0, 0, 1)
        local p = c - back * d + V3(0, 3, 0)
        return CFrame.lookAt(p, V3(c.X, p.Y, c.Z))
    end
    local gap = math.clamp(Cfg.dist, 1, 6)
    local pos = Cfg.pos
    if F.alt then pos = pos == "ลอยเหนือหัว" and "ด้านหลัง" or "ลอยเหนือหัว" end
    if pos == "ลอยเหนือหัว" then
        local mid, tilt = F.middle(e)
        local p = c + mid + V3(0, r.Size.Y / 2 + math.clamp(Cfg.height, 2, 6.5), 0)
        return CFrame.lookAt(p + tilt, c + mid)
    end
    local look = r.CFrame.LookVector * V3(1, 0, 1); look = look.Magnitude > 0.05 and look.Unit or V3(0, 0, 1)
    if pos == "วนรอบตัว" then local a = os.clock() * 2.2; look = V3(math.cos(a), 0, math.sin(a)) end
    local p = c - look * (half + gap)
    p = V3(p.X, c.Y, p.Z)
    return CFrame.lookAt(p, c)
end
-- วงแดงเตือนสกิลของเกม (workspace.AttackRings) -> หลบออกนอกวง
function F.rings()
    local f = workspace:FindFirstChild("AttackRings"); if not f then return {} end
    local out = {}
    for _, p in f:GetChildren() do
        if p:IsA("BasePart") then
            local round = true
            local u = p:FindFirstChildWhichIsA("UICorner", true)
            if u then round = u.CornerRadius.Scale > 0.01 elseif math.abs(p.Size.X - p.Size.Z) > 0.1 then round = false end
            table.insert(out, { cf = p.CFrame, x = round and p.Size.X / 4 or p.Size.X / 2, z = round and p.Size.X / 4 or p.Size.Z / 2, round = round })
        end
    end
    return out
end
function F.inside(rings, p, pad)
    for _, g in rings do
        local o = g.cf:PointToObjectSpace(p)
        if math.abs(o.Y) < 60 then
            if g.round then if (o * V3(1, 0, 1)).Magnitude < g.x + pad then return true end
            elseif math.abs(o.X) < g.x + pad and math.abs(o.Z) < g.z + pad then return true end
        end
    end
    return false
end
function F.safeSpot(rings, p)
    for _, d in { 6, 10, 15, 21, 28, 36, 46, 58, 72, 90, 115, 150 } do
        for i = 0, 11 do
            local a = i / 12 * math.pi * 2
            local q = p + V3(math.cos(a) * d, 0, math.sin(a) * d)
            if not F.inside(rings, q, 3.5) then return q end
        end
    end
    return p + V3(0, 160, 0)
end
-- ลูกไฟ/ของที่มอนขว้าง (พุ่งตามทิศที่ยิง ไม่เลี้ยวตาม) -> เบี่ยงออกข้างทาง
F.seen = setmetatable({}, { __mode = "k" })
function F.track() -- จำทิศ/ความเร็วของลูกที่ลอยอยู่ และเวลาที่ตัวที่สู้อยู่ยิงล่าสุด
    local f = workspace:FindFirstChild("ClientVFX"); if not f then return end
    local t, foe = os.clock(), F.foe and F.foe.r.Parent and F.foe.r.Position
    for _, p in f:GetChildren() do
        if p:IsA("BasePart") then
            local s, at = F.seen[p], p.Position
            if not s then F.seen[p] = { p = at, t = t, near = foe and (at - foe).Magnitude < 22 }
            elseif t - s.t > 0.01 then
                s.v = (at - s.p) / (t - s.t); s.p, s.t = at, t
                if s.near and not s.cast and foe and s.v.Magnitude > 35 and s.v.Magnitude < 260 and s.v:Dot(at - foe) > 0 then s.cast = true; F.cast = t end
            end
        end
    end
end
on(Sv.RunService.Heartbeat, function() if F.foe then F.track() end end)
function F.shot(me) -- ทิศของลูกที่กำลังจะโดนเรา
    for p, s in F.seen do
        local v = s.v
        if v and p.Parent and os.clock() - s.t < 0.2 and v.Magnitude > 35 and v.Magnitude < 260 and v:Dot(me - s.p) > 0 then
            for _, g in { 0, 30, 60, 80 } do
                for i = 0, 20 do
                    local k = i * 0.05
                    if (s.p + v * k - V3(0, g * k * k / 2, 0) - me).Magnitude < 12 then return v end
                end
            end
        end
    end
    return nil
end
function F.aside(me, v, from) -- จุดหลบข้างทางลูกที่พุ่งมา
    local s = V3(-v.Z, 0, v.X); s = s.Magnitude > 1 and s.Unit or V3(1, 0, 0)
    local a, b = me + s * 20, me - s * 20
    return (a - from).Magnitude >= (b - from).Magnitude and a or b
end
function F.danger(t) -- ระยะที่มอนตัวนี้ยังไล่/ยิงถึง (อ่านจากข้อมูลเกม)
    local far = 110
    local function look(x, deep)
        for k, v in x do
            if type(v) == "number" and type(k) == "string" and k:lower():find("range$") then far = math.max(far, v) elseif type(v) == "table" and deep < 5 then look(v, deep + 1) end
        end
    end
    local d = W.data(t); if d then look(d, 0) end
    return math.min(far, 440) + 40
end
function F.lowAt(h) -- % เลือดที่ต้องถอย: ตามที่ตั้ง หรือเร็วกว่านั้นถ้าโดนทีเดียวหนักมาก
    return math.max(Cfg.hpLow, math.min(65, (F.big or 0) / h.MaxHealth * 140))
end
-- คุ้มไหมที่จะตีบอสตัวนี้ต่อ: เทียบเลือดบอสรอบนี้กับรอบก่อน (วัดตอนพักเสร็จ/เกิดใหม่ หรือทุก 90 วิถ้ายังไม่เคยพัก)
F.prog = {}
function F.pct(e) return e.h.Health / math.max(1, e.h.MaxHealth) * 100 end
function F.stay(e) -- บอสในแมพ: ตีจนกว่ามันจะตาย ไม่ถอดใจเพราะช้า (ในหอคอยยังถอยเหมือนเดิม กันวนตาย)
    return Cfg.bossEnd and e.r.Parent ~= nil and not W.deep(e.r.Position) and not (floorNo() == 1 and e.r.Position.Z < -5000)
end
function F.hopeless(e) -- true = ตีไม่ไหว ให้เลิก
    local P, p, t = F.prog[e.t], F.pct(e), os.clock()
    local gain = P.p - p
    local stay = F.stay(e)
    if gain <= 0.5 or not stay and p / gain * (t - P.at) > 1200 then P.bad += 1 else P.bad = 0 end -- ไม่ลดเลย หรือต้องใช้เกิน 20 นาที
    P.p, P.at, P.wait = p, t, nil
    return P.bad >= (stay and 6 or P.max) -- ตีจนกว่าจะตาย: พักก็ต่อเมื่อ 6 รอบติดเลือดมันไม่ลดเลย
end
function F.round(e)
    local P = F.prog[e.t]
    if P and os.clock() - P.seen < 600 then
        P.seen = os.clock()
        if P.wait then return P, F.hopeless(e) end
        P.p, P.at = F.pct(e), os.clock(); return P, false
    end
    local d = W.data(e.t); local reset = d and type(d.leashReset) == "table" and d.leashReset.heal -- ตัวนี้ออกจากห้อง = ฟื้นเต็ม พักรอบเดียวก็รู้ผล
    P = { p = F.pct(e), at = os.clock(), seen = os.clock(), bad = 0, max = reset and 1 or 2 }
    F.prog[e.t] = P; return P, false
end
function F.rests() if Cfg.kaitun then return Cfg.kaiRest end return Cfg.retreat end -- ไก่ตัน: ปกติไม่หนี ตีจนตายแล้วกลับมาใหม่
function F.rest(e, P) -- หนีออกนอกระยะยิงแล้วพักจนเลือดกลับมา คืน false = ให้หยุด
    local epoch = X.epoch
    F.native(false, false)
    local _, h0, r0 = char(); if not r0 then return false end
    local back = math.max(Cfg.hpBack, math.min(95, F.lowAt(h0) + 15))
    local home, far, turn = e.r.Position, F.danger(e.t), 0
    local away = (r0.Position - home) * V3(1, 0, 1); away = away.Magnitude > 1 and away.Unit or V3(0, 0, 1)
    local walk = F.foot(e) and not Mv.hold
    local function pick() -- ทิศที่ห่างมอนตัวอื่นที่สุด
        local best, bs
        local others = {}
        for _, m in W.scan() do if m.m ~= e.m then table.insert(others, m.r.Position) end end
        for _, b in W.bosses() do if b.alive and (b.pos - home).Magnitude > 60 then table.insert(others, b.pos) end end
        for i = 0, 11 do
            local a = i / 12 * math.pi * 2 + turn
            local d = V3(math.cos(a), 0, math.sin(a)); local q = home + d * far + V3(0, 90, 0)
            if walk then q = Mv.dry(q, 260); if q then q += V3(0, 3, 0) else continue end end
            local near = 200; for _, o in others do near = math.min(near, (o - q).Magnitude) end
            local s = near + d:Dot(away) * 40
            if not bs or s > bs then best, bs = q, s end
        end
        if not best then walk = false; return home + away * far + V3(0, 90, 0) end -- รอบตัวไม่มีพื้นให้วิ่ง
        return best
    end
    local goal, hp = pick(), h0.Health
    local p0, moved, stuck = r0.Position, os.clock(), 0
    log(("เลือดเหลือ %d%% หนีออกไปพัก"):format(h0.Health / h0.MaxHealth * 100))
    while X.alive and X.epoch == epoch and F.rests() and not gameBusy() do
        local dt = task.wait()
        local _, h, r = char(); if not r then return false end
        local pct = h.Health / h.MaxHealth * 100
        if pct >= back then return true end
        if P and P.bad + 1 >= P.max and e.r.Parent and F.pct(e) >= P.p - 0.5 then return true end -- บอสฟื้นกลับมาเท่าเดิมแล้ว ไม่ต้องรอพักต่อ
        local gap = goal - r.Position; if walk then gap *= V3(1, 0, 1) end
        if h.Health < hp - 0.5 and gap.Magnitude < 5 then far += 80; turn += 0.7; goal = pick(); gap = goal - r.Position end -- ยังโดนอยู่ = หนีไกลขึ้นอีก
        hp = h.Health
        local v = F.shot(r.Position); if v and gap.Magnitude < 5 then goal = F.aside(r.Position, v, home); gap = goal - r.Position end
        if walk then
            if gap.Magnitude > 3 then Mv.steer(goal) else Mv.halt() end
            if gap.Magnitude <= 3 or (r.Position - p0).Magnitude > 2 then p0, moved, stuck = r.Position, os.clock(), 0
            elseif os.clock() - moved > 0.7 then h.Jump = true; moved = os.clock(); stuck += 1; if stuck == 3 then turn += 1.1; goal = pick() elseif stuck > 6 then walk = false; goal = pick() end end
            say(("%s %d%%"):format(gap.Magnitude > 5 and "วิ่งหนีไปพัก • เลือด" or "พักเลือด", pct)); continue
        end
        local step = math.max(60, Cfg.speed) * math.min(dt, 0.1)
        local p = (gap.Magnitude <= step or Cfg.moveMode == "วาร์ปทันที") and goal or r.Position + gap.Unit * step
        Mv.hold = CFrame.new(p)
        say(("%s %d%%"):format(gap.Magnitude > 5 and "หนีไปพัก • เลือด" or "พักเลือด", pct))
    end
    return X.alive and X.epoch == epoch
end
function F.reachFoe(e) -- ไปหาตัวที่จะตี (มอนเดินหนีระหว่างทางก็หยุดเดินไปที่เดิม แล้วเล็งใหม่)
    if Mv.nat() and Cfg.safe then -- วิ่งไปจนใกล้ แล้วลอยขึ้นจุดปลอดภัยก่อนถึงตัวมัน
        if Mv.hold and distTo(e.r.Position) < 60 then return true end -- ลอยอยู่แล้วและตัวถัดไปอยู่ใกล้ ไม่ต้องลงพื้นกลางวงมอน
        return Mv.go(F.spot(e).Position, 3, nil, function() local _, _, r = char(); return not e.r.Parent or e.h.Health <= 0 or r ~= nil and ((r.Position - e.r.Position) * V3(1, 0, 1)).Magnitude < (e.boss and 45 or 28) end)
    end
    if not F.foot(e) then return Mv.go(F.spot(e).Position, 3) end
    local p0 = e.r.Position
    return Mv.go(F.spot(e).Position, 3, nil, function()
        if not e.r.Parent or e.h.Health <= 0 or (e.r.Position - p0).Magnitude > 25 then return true end
        local _, _, r = char(); return r ~= nil and (r.Position - e.r.Position).Magnitude < 16
    end)
end
function F.step(e, spot, dodging) -- ขยับตอนสู้บนพื้น: เดินเข้าระยะ หยุดตี หลบก็วิ่งหลบ คืน false = ให้หยุด
    if Mv.hold then Mv.release(); if Mv.hold then return true end end
    local _, h, r = char(); if not r then return false end
    local gap = ((spot.Position - r.Position) * V3(1, 0, 1)).Magnitude
    local k = F.st; if not k or k.e ~= e then k = { e = e, p = r.Position, at = os.clock(), n = 0 }; F.st = k end
    if gap < (dodging and 1 or F.walking and 0.8 or 2) then -- เข้าระยะแล้วยืนตี ไม่ขยับยุกยิก
        F.walking = false; Mv.halt(); k.p, k.at, k.n = r.Position, os.clock(), 0
        local to = (e.r.Position - r.Position) * V3(1, 0, 1)
        if not dodging and to.Magnitude > 1 and r.CFrame.LookVector:Dot(to.Unit) < 0.9 then r.CFrame = CFrame.lookAt(r.Position, r.Position + to) end
        return true
    end
    F.walking = true
    Mv.steer(spot.Position, not dodging and gap < 4)
    if ((r.Position - k.p) * V3(1, 0, 1)).Magnitude > 1.5 then k.p, k.at, k.n = r.Position, os.clock(), 0
    elseif os.clock() - k.at > 0.7 then -- มีของขวาง: กระโดดก่อน ยังติดก็หาทางอ้อม อ้อมไม่ได้ค่อยลอย
        k.at = os.clock(); k.n += 1; h.Jump = true
        if k.n == 3 and not dodging then return F.reachFoe(e) elseif k.n > 5 then F.air[e.m] = true end
    end
    return true
end
function F.fight(e, boss, valid) -- ตีตัวนี้จนตาย คืน "dead" | "lost" | "stop" | "stuck" | "weak"
    local epoch, startHp, hpAt, swapped, immune = X.epoch, e.h.Health, os.clock(), false, nil
    local nm = W.name(e.t)
    if Cfg.safe then F.alt = F.altOf[e.t] == true elseif F.altOf[e.t] ~= nil then F.alt = F.altOf[e.t] end -- จุดยืนที่ตีตัวนี้เข้า จำไว้ใช้ครั้งหน้า
    Aim.on()
    if F.evade() and LP:GetAttribute("AttackWarnings") == false then LP:SetAttribute("AttackWarnings", true) end
    F.big, F.hp, F.cast, F.side, F.backAt, F.foe = 0, nil, nil, nil, nil, e; e.boss = boss
    local rg = W.data(e.t); rg = rg and type(rg.ranged) == "table" and type(rg.ranged.speed) == "number" and rg.ranged or nil
    do local _, h = char(); if F.rests() and h and h.Health / h.MaxHealth * 100 < Cfg.hpLow and not F.rest(e) then return "stop" end end
    if not e.r.Parent then return "lost" end
    if not F.reachFoe(e) then return "stop" end
    startHp, hpAt = e.h.Health, os.clock() -- เริ่มจับเวลา "ตีไม่เข้า" ตอนไปถึง ไม่นับเวลาเดินทาง
    local P, no; if boss and Cfg.bossGiveUp and e.r.Parent then P, no = F.round(e); if no then return "weak" end end
    while X.alive do
        if X.epoch ~= epoch or gameBusy() then return "stop" end
        local _, h = char(); if not h then if P then P.wait, P.rests = true, true end return "stop" end -- ตาย = จบรอบ เกิดใหม่ค่อยเทียบ
        if P then P.seen = os.clock(); if not P.rests and P.seen - P.at > 90 and F.hopeless(e) or P.rests and P.seen - P.at > (F.stay(e) and 600 or 240) and P.p - F.pct(e) <= 0.5 then return "weak" end end
        if not e.m.Parent or not e.r.Parent then return e.h.Health <= 0 and "dead" or "lost" end
        if e.h.Health <= 0 then return "dead" end
        if valid and not valid() then return "stop" end
        if e.h.Health < startHp - 0.01 then if Cfg.safe then F.tune(e, true) end; F.dmg[e.t] = math.max(F.dmg[e.t] or 0, startHp - e.h.Health); startHp, hpAt = e.h.Health, os.clock() elseif e.h.Health > startHp then startHp = e.h.Health end
        if boss and (e.m:GetAttribute("IFramesUntil") or 0) > now() then -- บอสกำลังอมตะชั่วคราว (ฉากเปลี่ยนร่าง): รอ ไม่นับว่าตีไม่เข้า
            immune = immune or os.clock(); if os.clock() - immune < 120 then hpAt = math.max(hpAt, os.clock() - 5) end
        else immune = nil end
        if os.clock() - hpAt > (boss and 40 or 18) then return "stuck" end
        if not swapped and (Cfg.m1 or Cfg.skills) and os.clock() - hpAt > (Cfg.safe and 12 or 7) then swapped = true; F.alt = not F.alt; F.altOf[e.t] = F.alt; log("ตีไม่เข้า ลองเปลี่ยนจุดยืนให้เอง") end
        if os.clock() - hpAt > 12 and (Cfg.m1 or Cfg.skills) and not F.air[e.m] and F.foot(e) then F.air[e.m] = true; F.alt = false; F.altOf[e.t] = nil; log("ยืนพื้นตีไม่ถึง ลอยตีตัวนี้แทน") end
        -- เลือดน้อย: หนีออกนอกระยะแล้วพัก
        local hurt = F.hp ~= nil and h.Health < F.hp - 0.5
        if F.hp and h.Health < F.hp then F.big = math.max(F.big or 0, F.hp - h.Health)
            if rg and F.hp - h.Health > h.MaxHealth * 0.04 and os.clock() - (F.cast or -9) > 1 then F.cast = os.clock() end -- โดนระยะประชิดจนมองลูกไม่ทัน ก็นับเป็นจังหวะยิง
        end; F.hp = h.Health
        if F.rests() and h.Health / h.MaxHealth * 100 < F.lowAt(h) then
            if P then P.wait, P.rests = true, true end
            if not F.rest(e, P) then return "stop" end
            F.hp = nil; hpAt = os.clock()
            if P then P.seen = hpAt; if e.r.Parent and F.hopeless(e) then return "weak" end end
        end
        if not e.r.Parent then continue end
        local foot = F.foot(e)
        local spot = F.spot(e)
        local dodging = false
        if F.evade() then
            local rings = F.rings()
            if #rings > 0 then
                local _, _, r = char()
                if F.inside(rings, spot.Position, 2.5) or (r and F.inside(rings, r.Position, 2.5)) then
                    dodging = true
                    if not F.dodgeAt or F.inside(rings, F.dodgeAt, 2.5) then F.dodgeAt = F.safeSpot(rings, (foot or Cfg.safe) and r and r.Position or V3(spot.Position.X, e.r.Position.Y + 2, spot.Position.Z)) end
                    spot = CFrame.lookAt(F.dodgeAt, V3(e.r.Position.X, F.dodgeAt.Y, e.r.Position.Z))
                end
            end
        end
        if F.evade() and not dodging then
            local _, _, r = char(); local v = r and F.shot(r.Position)
            if v then F.sideAt, F.side = os.clock(), F.aside(r.Position, v, e.r.Position) end
            if F.side and os.clock() - F.sideAt < 0.35 then dodging = true; spot = CFrame.lookAt(F.side, V3(e.r.Position.X, F.side.Y, e.r.Position.Z)) else F.side = nil end
            -- ตัวที่ขว้างของ: ใกล้ครบคูลดาวน์แล้วถอยออกมารอหลบ พอมันยิงพลาดค่อยกลับไปตี
            if r and rg and F.cast and not F.side and os.clock() - F.cast > math.max(1.5, tonumber(rg.cooldown) or 3.5) - 0.5 then
                F.backAt = F.backAt or os.clock(); local w = os.clock() - F.backAt
                if w > 4.5 then F.backAt = nil elseif w < 1.8 then
                    local a = (r.Position - e.r.Position) * V3(1, 0, 1); a = a.Magnitude > 3 and a.Unit or -(e.r.CFrame.LookVector * V3(1, 0, 1)).Unit
                    local p = e.r.Position + a * 42 + V3(0, Cfg.safe and F.high(e) or 6, 0); dodging = true; spot = CFrame.lookAt(p, V3(e.r.Position.X, p.Y, e.r.Position.Z))
                end
            elseif not F.side then F.backAt = nil end
        end
        if dodging then hpAt = math.max(hpAt, os.clock() - 5) else F.dodgeAt = nil end
        local _, _, r = char(); if not r then return "stop" end
        if Cfg.safe and not F.alt and (Cfg.m1 or Cfg.skills) and not select(2, F.reach()) then
            if dodging or (r.Position - spot.Position).Magnitude > 3 then F.tune(e, true) else F.tune(e, false, hurt) end
        end
        if (r.Position - spot.Position).Magnitude > 60 then
            if not (foot and F.reachFoe(e) or not foot and Mv.go(spot.Position, 3)) then return "stop" end
            hpAt = os.clock()
        elseif foot then if not F.step(e, spot, dodging) then return "stop" end
        else -- เลื่อนตามตัวแบบลื่น ไม่กระโดดทีเดียว
            if Cfg.safe and not F.alt and not dodging and r.Position.Y < spot.Position.Y - 1.5 and ((spot.Position - r.Position) * V3(1, 0, 1)).Magnitude > 5 then spot = spot.Rotation + V3(r.Position.X, spot.Position.Y, r.Position.Z) end -- ขึ้นให้สูงก่อน ค่อยเข้าไปหา ไม่ลอยผ่านหน้ามัน
            local gap, step = (spot.Position - r.Position), math.max(60, Cfg.speed) * 0.06
            if gap.Magnitude > step and Cfg.moveMode ~= "วาร์ปทันที" then Mv.hold = spot.Rotation + (r.Position + gap.Unit * step) else Mv.hold = spot end
        end
        if os.clock() - hpAt > 4 and I_due("menu", 4) then X.I.closeMenu() end -- เมนูเกมเปิดค้าง = เกมหยุดตีให้
        F.native(Cfg.m1, Cfg.skills)
        say((dodging and "หลบสกิล • " or "กำลังตี • ") .. nm .. " " .. math.ceil(e.h.Health / math.max(1, e.h.MaxHealth) * 100) .. "%")
        task.wait(0.06)
    end
    return "stop"
end
-- ตีไวขึ้น: สั่งฟันทุกเฟรมที่ถึงตัว ไม่ต้องรอรอบหาเป้าของเกม (ทุก 0.25 วิ) ช่วงห่างต่อครั้งเซิร์ฟเวอร์เป็นคนกำหนด
on(Sv.RunService.Heartbeat, function()
    local e = F.foe
    if not (Cfg.fast and Cfg.m1 and F.nat and e and e.r.Parent and e.h.Health > 0) or gameBusy() then return end
    local c, h, r = char(); if not c or h.Health <= 0 or c:GetAttribute("Mounted") == true or c:GetAttribute("MountBusy") == true then return end
    if (e.r.Position - r.Position).Magnitude - math.max(e.r.Size.X, e.r.Size.Z) / 2 > F.reach() then return end
    local M, WC = G.mod("Controllers.Menu"), G.mod("Controllers.WeaponController")
    if WC and WC.Use and not (M and M.IsOpen == true) then G.call(WC.Use) end
end)
-- รวมมอน: แวะไปให้มอนเห็นทีละตัวแล้วกลับมาที่ตัวหลัก มอนจะวิ่งตามมากองเอง (ตำแหน่งมอนเป็นของเซิร์ฟเวอร์ ดึงตรงๆ แล้วตีไม่เข้า)
F.dmg, F.slain, F.altOf, F.pulled = {}, {}, {}, setmetatable({}, { __mode = "k" })
local N_KEY = { Moonfang = true } -- บอสที่ต้องล้มก่อนหอคอยถึงจะเปิดให้เข้า
function F.pullable(t) -- ตัวที่ไล่ตามคนและตีประชิด คืนระยะไกลสุดที่ล่อได้
    local d = W.data(t); local mv = d and type(d.movement) == "table" and d.movement
    if not mv or W.isBoss(t) or SEA[t] or type(d.ranged) == "table" then return nil end
    if (tonumber(mv.detectionRange) or 0) < 10 or (tonumber(mv.chaseSpeed) or 0) <= 0 then return nil end
    return math.min(60, (tonumber(mv.loseTargetRange) or 60) - 8)
end
function F.pull(e, set, valid) -- คืน false = มีอย่างอื่นมาแทรก ให้หยุด
    local _, ranged = F.reach()
    if not Cfg.gather or ranged or not F.pullable(e.t) or e.h.MaxHealth <= (F.dmg[e.t] or 0) * 2 then return true end -- ตาย 1-2 ที ตีทีละตัวไวกว่า
    local list, near = {}, 1
    for _, o in W.scan() do
        local far = o.m ~= e.m and set[o.t] and o.h.Health > 0 and o.r.Parent and (F.skip[o.m] or 0) < os.clock() and F.pullable(o.t)
        if far then
            local d = (o.r.Position - e.r.Position).Magnitude
            if d < 9 then near += 1 elseif d < far and os.clock() - (F.pulled[o.m] or -99) > 12 then table.insert(list, { o = o, d = d }) end
        end
    end
    table.sort(list, function(a, b) return a.d < b.d end)
    local n = math.min(#list, Cfg.gatherMax - near); if n <= 0 then return true end
    F.native(false, false)
    for i = n, 1, -1 do -- ไกลสุดก่อน แล้วไล่กลับมาหาตัวหลัก
        local o = list[i].o
        if valid and not valid() then return false end
        if o.r.Parent and o.h.Health > 0 then
            say(("รวมมอน • %s %d/%d"):format(W.name(o.t), n - i + 1, n)); F.pulled[o.m] = os.clock()
            if not Mv.go(o.r.Position + V3(0, Cfg.safe and math.min(F.high(o), 11) or o.r.Size.Y / 2 + 4, 0), 3) then return false end
            local p0, stop = o.r.Position, os.clock() + 0.6
            while o.r.Parent and os.clock() < stop and (o.r.Position - p0).Magnitude < 1.5 do task.wait(0.05) end
        end
    end
    return true
end
function F.crowd(set) -- ยังมีมอนที่ต้องตีอยู่ใกล้ๆ
    local _, _, r = char(); if not r then return false end
    for _, o in W.scan() do if set[o.t] and o.h.Health > 0 and o.r.Parent and (F.skip[o.m] or 0) < os.clock() and (o.r.Position - r.Position).Magnitude < 45 then return true end end
    return false
end
function F.drops() -- ของที่ตกใกล้ๆ
    local out = {}
    local _, _, r = char(); if not r then return out end
    for _, f in workspace:GetChildren() do
        local n = f.Name
        if (n == "ItemDrop" or n == "SkillDrop" or n == "Pickup") and f:IsA("Folder") then
            local p = f:FindFirstChildWhichIsA("BasePart", true)
            if p and (p.Position - r.Position).Magnitude < 160 then table.insert(out, { f, p }) end
        end
    end
    return out
end
function F.collect(secs)
    if not Cfg.loot then return end
    F.lootAt = os.clock()
    local epoch, stop, tried = X.epoch, os.clock() + (secs or 6), {}
    F.native(false, false); task.wait(0.35)
    while X.alive and X.epoch == epoch and os.clock() < stop do
        local pick
        for _, d in F.drops() do if (tried[d[1]] or 0) < 2 then pick = d; break end end
        if not pick then break end
        tried[pick[1]] = (tried[pick[1]] or 0) + 1
        say("เก็บของดรอป")
        if not Mv.go(pick[2].Position + V3(0, 2.5, 0), 1) then break end
        local t = os.clock() + 0.7
        while pick[1].Parent and os.clock() < t do task.wait(0.05) end
    end
end
-- ตายตอนสู้บอส: ครั้งแรกๆ เกิดใหม่ฟรี ถึงครั้งที่ตั้งไว้ค่อยใช้ Resurrection Crystal ลุกตรงที่ตาย (ใช้เฉพาะที่มีในกระเป๋า ไม่ใช้ Robux)
F.falls = {}
function F.crystals() return tonumber(DV(0, "Inventory", "Consumables", "ResurrectionCrystal")) or 0 end
function F.fallen(t) local q = F.falls[t]; return q and os.clock() - q.at < 1800 and q.n or 0 end
function F.canRevive(t) return Cfg.reviveBoss and F.fallen(t) + 1 >= Cfg.reviveAt and F.crystals() > 0 end -- ถ้าตายตอนนี้จะคืนชีพไหม
function F.fell() -- เรียกตอนตัวเราตาย นับครั้งเดียวต่อการตาย
    local e = F.foe; F.foe = nil
    if not (e and e.boss and e.r.Parent and e.h.Health > 0) then return end
    F.revive = F.canRevive(e.t); local n = F.fallen(e.t) + 1; F.falls[e.t] = { n = n, at = os.clock() }
    log(("ตายตอนสู้ %s ครั้งที่ %d%s"):format(W.name(e.t), n, F.revive and " ใช้คริสตัลคืนชีพ" or Cfg.reviveBoss and n >= Cfg.reviveAt and " ไม่มีคริสตัล เกิดใหม่ธรรมดา" or " เกิดใหม่ธรรมดา"))
end
function F.rise(prompt) -- ตอบหน้าต่าง "You have fallen"
    if F.revive then
        F.revive = false
        local had = F.crystals(); say("ใช้คริสตัลคืนชีพ")
        local r, err = G.req("Revive", { Use = true }, 6)
        local stop = os.clock() + 4; while X.alive and not char() and os.clock() < stop do task.wait(0.1) end
        if char() then log("คืนชีพแล้ว เหลือคริสตัล " .. math.min(had - 1, F.crystals()) .. " อัน", "ok"); if prompt.Parent then prompt:Destroy() end; return end
        log("คืนชีพไม่ได้: " .. tostring(r and r.message or err or "ไม่ลุก") .. " เกิดใหม่ธรรมดาแทน", "bad")
    end
    G.req("Revive", { Use = false }, 5)
end
function F.killed(e, boss, set)
    F.kills += 1; F.pulled[e.m] = nil; if boss then F.slain[e.t] = true; if N_KEY[e.t] then X.N.shut = nil end end
    for m in F.pulled do -- ตัวที่รวมมาแล้วตายพร้อมกัน
        local h = m.Parent and m:FindFirstChildOfClass("Humanoid"); if not h or h.Health <= 0 then F.pulled[m] = nil; if h then F.kills += 1 end end
    end
    if boss then F.prog[e.t] = nil; F.falls[e.t] = nil; if Cfg.weak[e.t] then Cfg.weak[e.t] = nil; Store.dirty = true end; F.bossKills += 1; log("ล้มบอส " .. W.name(e.t) .. " แล้ว", "gold"); notify("ล้มบอสแล้ว", W.name(e.t), "gold") end
    if set and (Cfg.fast or Cfg.gather) and os.clock() - (F.lootAt or -99) < 12 and F.crowd(set) then return end -- ตีต่อให้คอมโบไม่ขาด แล้วค่อยเก็บของทีเดียว
    F.collect(boss and 10 or 4)
end
function F.nearest(set, boss)
    local _, _, r = char(); if not r then return nil end
    local best, bd = nil, math.huge
    for _, e in W.scan() do
        if set[e.t] and (F.skip[e.m] or 0) < os.clock() and e.h.Health > 0 and e.r.Parent and not W.shut(e.r.Position) then
            local d = (e.r.Position - r.Position).Magnitude
            if (e.m:GetAttribute("IFramesUntil") or 0) > now() + 3 then d += 500 end
            if d < bd then best, bd = e, d end
        end
    end
    return best, bd
end
function F.hunt(set, valid) -- หามอนในชุดที่ต้องการแล้วตี (มอนไม่โหลดมา = บินไปจุดเกิดเอง)
    local e = F.nearest(set)
    if e then
        if not F.pull(e, set, valid) then return true end
        local r = F.fight(e, false, valid)
        if r == "dead" then F.killed(e, false, set) elseif r == "stuck" then F.skip[e.m] = os.clock() + 60; log("ข้าม " .. W.name(e.t) .. " ตีไม่เข้า") elseif r == "lost" then task.wait(0.1) end
        return true
    end
    -- วนไปตามจุดเกิด: ใกล้สุดที่ยังไม่เพิ่งไป
    F.native(false, false)
    local _, _, r = char(); if not r then return false end
    local best, bs, bt = nil, math.huge, nil
    for t in set do
        for _, p in W.areas(t) do
            local k = tostring(p)
            local s = (p - r.Position).Magnitude + math.max(0, 25 - (os.clock() - (F.area[k] or -99))) * 400
            if s < bs then best, bs, bt = p, s, t end
        end
    end
    if not best then say("ไม่เจอมอนที่เลือกในชั้นนี้"); task.wait(1); return false end
    if not X.N.cross(best) then return true end -- มอนอยู่คนละฝั่งประตูหอคอย: เข้า/ออกทางประตูก่อน
    F.area[tostring(best)] = os.clock()
    say("ไปหา " .. W.name(bt))
    if Mv.nat() and Cfg.safe and Mv.hold and distTo(best) < 80 then if not Mv.fly(best + V3(0, 14, 0), 6) then return true end -- รอเกิดใหม่แถวเดิม: ลอยรอ ไม่ลงไปยืนให้ตี
    elseif not Mv.go(best + V3(0, 14, 0), 6, nil, function() local _, d = F.nearest(set); return d ~= nil and d < 120 end) then return true end
    local stop = os.clock() + 3
    while X.alive and os.clock() < stop and not F.nearest(set) do task.wait(0.1) end
    return true
end
function F.autoSet() -- มอนเลเวลสูงสุดที่ไหว
    local lv, best, bl = level() + Cfg.levelGap, nil, -1
    local low, ll = nil, math.huge
    for _, t in W.types() do
        if (Cfg.swimmers or not SEA[t]) and (#W.areas(t) > 0 or F.nearest({ [t] = true })) then
            local l = W.lv(t)
            if l <= lv and l > bl and t ~= "Ghost" and not W.ELITE[t] then best, bl = t, l end
            if l < ll and t ~= "Ghost" then low, ll = t, l end
        end
    end
    best = best or low
    return best and { [best] = true } or {}
end
function F.mobSet()
    if Cfg.autoLevel then
        if not F.as or os.clock() - F.asAt > 8 or F.asLv ~= level() then F.as, F.asAt, F.asLv = F.autoSet(), os.clock(), level() end
        return F.as
    end
    local s = {}
    for t, v in Cfg.mobs do if v and (Cfg.swimmers or not SEA[t] or true) then s[t] = true end end
    return s
end
---------------------------------------------------------------- บอส
local B = { skip = {}, noSpawn = {}, homeTry = 0 }
function B.power() -- แรงอาวุธที่ถืออยู่
    local id, f = DV("", "Equipment", "WeaponId"), D("Inventory", "Weapons")
    local o = f and id ~= "" and f:FindFirstChild(id); if not o then return 0 end
    local _, _, d = X.I.item(DV("", "Inventory", "Weapons", id, "ItemId")); return d and X.I.scoreWeapon(d, o) or 0
end
function B.weak(t) -- ตัวที่เพิ่งตีไม่ไหว: ข้ามจนเลเวล +2 / อาวุธแรงขึ้น 15% / ครบเวลา
    local w = Cfg.bossGiveUp and Cfg.weak[t]; if type(w) ~= "table" then return false end
    local gone = os.time() - (tonumber(w.at) or 0)
    if gone >= 0 and gone < (tonumber(w.wait) or Cfg.bossRetry) * 60 and level() < (tonumber(w.lv) or 0) + 2 and B.power() < math.max(1, tonumber(w.pow) or 0) * 1.15 then return true end
    Cfg.weak[t] = nil; Store.dirty = true; F.prog[t] = nil; return false
end
function B.mark(t) return Cfg.quest and X.Q and X.Q.bossMarks()[t] or 0 end -- 2 = ถือเควสอยู่ 1 = มีเควสให้รับ 0 = ไม่มี
function B.focus() return Cfg.boss and Cfg.bossFocus and level() >= Cfg.bossFocusLv end -- เลเวลถึงแล้ว เน้นบอสก่อนเควส/มอน
function B.wanted(b)
    if b.shut then return false end
    local any = false; for _, v in Cfg.bosses do if v then any = true end end
    if any then return Cfg.bosses[b.key] == true and (not Cfg.kaitun or X.K.ready(b)) end
    if Cfg.bossLow and Cfg.farm and not B.focus() and b.lv <= level() - 10 and B.mark(b.t) == 0 then return false end -- ต่ำกว่าเรา 10 เลเวล เกมให้รางวัลแค่ 1 ใน 4
    if Cfg.kaitun then return not b.dungeon and X.K.ready(b) end -- ไก่ตัน: เลเวลถึงและของครบก่อนค่อยไป
    return not b.dungeon and b.lv <= level() + Cfg.bossGap
end
function B.needQuest(t) return Cfg.quest and Cfg.bossQuestOnly and X.Q ~= nil and X.Q.exists(t) end -- เกมไม่มีเควสของบอสตัวนี้เลย = ตีได้ ไม่ต้องรอเควส
function B.next()
    local list = {}
    for _, b in W.bosses() do if b.alive and B.wanted(b) and not B.weak(b.t) and (B.skip[b.key] or 0) < os.clock() then
        b.mark = B.mark(b.t)
        if b.mark > 0 or not B.needQuest(b.t) then table.insert(list, b) end
    end end
    local _, _, r = char(); if not r then return nil end
    table.sort(list, function(a, b)
        if a.room or b.room then return a.room and not b.room or false end
        if a.mark ~= b.mark then return a.mark > b.mark end -- ตัวที่มีเควสก่อนเสมอ
        if Cfg.bossOrder == "ใกล้ก่อน" then return (a.pos - r.Position).Magnitude < (b.pos - r.Position).Magnitude end
        if Cfg.bossOrder == "เลเวลต่ำก่อน" then return a.lv < b.lv end
        return a.lv > b.lv
    end)
    return list[1]
end
-- จุดเกิด = บีคอนที่กดใช้ล่าสุด (เกมให้ตั้งได้เฉพาะที่บีคอน)
function B.spawnId()
    local id = DV("", "Travel", "Spawn"); if id ~= "" then return id end
    local M = G.mod("Data.Beacons")
    for _, k in M and M.Order or {} do if M.List[k] and M.List[k].Default then return k end end
    return ""
end
function B.beacon(id) for _, q in W.beacons() do if q.id == id then return q end end return nil end
function B.setSpawn(q) -- true = จุดเกิดเปลี่ยนแล้วจริง | false, เหตุผล | nil = ไปไม่ถึง (ตาย/โดนสั่งหยุด)
    F.native(false, false)
    if not W.toBeacon(q) then return nil end
    task.wait(0.6)
    local res, err = G.req("Beacons", { Action = "Attune", Id = q.id })
    local stop = os.clock() + 3; while X.alive and B.spawnId() ~= q.id and os.clock() < stop do task.wait(0.1) end
    if B.spawnId() == q.id then B.mine = q.id; return true end
    return false, tostring(res and res.message or err or "เกมไม่เปลี่ยนจุดเกิดให้")
end
function B.nearBeacon(b) -- บีคอนที่ใกล้บอสกว่าจุดเกิดตอนนี้ (ไม่มี = nil)
    local M = G.mod("Data.Beacons"); if not M then return nil end
    local cur, best, bd, cd = B.spawnId(), nil, math.huge, math.huge
    for _, q in W.beacons() do
        local d, far = M.List[q.id], (q.pos - b.pos).Magnitude
        if q.id == cur then cd = far end
        if d and not d.Gate and not d.Stop and not W.shut(q.pos) and (B.noSpawn[q.id] or 0) < os.clock() and far < bd then best, bd = q, far end
    end
    if best and best.id ~= cur and bd + 150 < cd then return best, bd end
    return nil
end
function B.prep(b) -- ก่อนตีบอส: ย้ายจุดเกิดมาใกล้บอส คืน false = ไปไม่ถึง
    B.on = { key = b.key, at = os.clock() }
    if not Cfg.bossSpawn or b.dungeon or b.room then return true end
    local q, far = B.nearBeacon(b); if not q then return true end
    local old = B.spawnId()
    say("ไปตั้งจุดเกิดที่ " .. q.name)
    local ok, why = B.setSpawn(q); if ok == nil then return false end
    if ok then
        if Cfg.homeSpawn == "" then Cfg.homeSpawn = old elseif Cfg.homeSpawn == q.id then Cfg.homeSpawn = "" end
        Store.dirty = true; B.homeTry = 0
        log(("ตั้งจุดเกิดที่ %s (ห่างบอส %s ม.)"):format(q.name, comma(math.floor(far))), "ok")
    else B.noSpawn[q.id] = os.clock() + 600; log("ตั้งจุดเกิดที่ " .. q.name .. " ไม่ได้: " .. why) end
    B.on.at = os.clock()
    return true
end
function B.home(turn) -- ตีบอสเสร็จ: คืนจุดเกิดเดิม
    local id = Cfg.homeSpawn; if id == "" then return false end
    local cur = B.spawnId()
    if cur == id or (B.mine and cur ~= B.mine) then Cfg.homeSpawn = ""; Store.dirty = true; return false end -- คืนแล้ว หรือผู้เล่นย้ายเอง
    if X.N.inside() then X.N.at = os.clock() end
    if (B.homeAt or 0) > os.clock() or os.clock() - (X.N.at or -999) < 120 then return false end -- ฟาร์มอยู่ในหอคอย ยังไม่ต้องบินออกไปคืน
    for _, b in W.bosses() do
        local on = B.on and B.on.key == b.key and os.clock() - B.on.at < 120
        if not B.weak(b.t) and (B.skip[b.key] or 0) < os.clock() then
            if on and b.alive then return false end -- ยังตีตัวนี้ไม่จบ (ตายแล้วกำลังกลับไป)
            if turn and not b.alive and b.left and b.left <= 60 and B.wanted(b) then return false end -- อีกแป๊บเดียวเกิด ไม่ต้องบินไปกลับ
        end
    end
    local q = B.beacon(id); local ok, why = false, "ไม่เจอบีคอน"
    if q then say("ไปคืนจุดเกิดที่ " .. q.name); ok, why = B.setSpawn(q); if ok == nil then return true end end
    if ok then Cfg.homeSpawn = ""; Store.dirty = true; log("คืนจุดเกิดเป็น " .. q.name .. " แล้ว", "ok"); return true end
    B.homeTry += 1; B.homeAt = os.clock() + 60
    if B.homeTry >= 3 then Cfg.homeSpawn = ""; B.homeTry = 0; Store.dirty = true end
    log("คืนจุดเกิดไม่ได้: " .. why); return q ~= nil
end
function B.state(b) -- สถานะสั้นๆ ไว้โชว์: ทำไมยังไม่ไปตีตัวนี้
    local need = b.lv - (Cfg.kaitun and Cfg.kaiGap or Cfg.bossGap)
    return b.shut or B.weak(b.t) and "ข้ามไว้ก่อน" or level() < need and next(Cfg.bosses) == nil and "รอเลเวล " .. need or b.alive and (b.guess and "พร้อมไปหา" or "เกิดอยู่") or b.left and clock(b.left) or "ยังไม่เกิด"
end
function B.run(b, inside)
    if b.dungeon and floorNo() == 2 then return X.Sc.run(b.t) end
    if b.dungeon and not inside then -- บอสในหอคอย: เข้าทางประตูก่อน
        local ok, why = X.N.enter()
        if not ok then if why then B.skip[b.key] = os.clock() + 180; log("ไปหา " .. b.name .. " ไม่ได้: " .. why, "bad") end return true end
    end
    if not b.dungeon and not X.N.cross(b.pos) then return true end
    if not B.prep(b) then return true end
    say("ไปหาบอส " .. b.name)
    F.native(false, false)
    local set = { [b.t] = true }
    local e = F.nearest(set)
    if not e then
        if not Mv.go(b.pos + V3(0, b.dungeon and 12 or b.guess and 8 or 25, 0), 6, nil, function() local _, d = F.nearest(set); return d ~= nil and d < 60 end) then return true end
        local stop = os.clock() + (b.guess and 9 or 5)
        repeat e = F.nearest(set); if e then break end; task.wait(0.15) until os.clock() > stop or not X.alive
    end
    if not e and b.guess then local h = W.HUNT[b.t]; W.gone[b.t] = os.clock() + h[2]; log(("ไปดูแล้ว %s ยังไม่เกิด อีก %d นาทีไปดูใหม่"):format(b.name, h[2] // 60)); return true end
    if not e then B.skip[b.key] = os.clock() + 60; log("ยังไม่เห็นตัวบอส " .. b.name .. " พัก 1 นาที"); return true end
    B.done(F.fight(e, true), e, b)
    return true
end
function B.done(r, e, b)
    if r == "dead" then F.killed(e, true); if floorNo() == 2 and (W.HUNT[e.t] or W.SANCT[e.t]) then W.gone[e.t] = os.clock() + (W.HUNT[e.t] and W.HUNT[e.t][2] or 600) end
    elseif r == "weak" then
        F.native(false, false)
        local rest = F.stay(e) and 3 or Cfg.bossRetry
        Cfg.weak[b.t] = { at = os.time(), lv = level(), pow = B.power(), wait = rest }; Store.dirty = true; F.prog[b.t] = nil
        log(("บอส %s ฟื้นทันเราตี ข้ามไปก่อน (ลองใหม่เมื่อเลเวล %d หรืออีก %d นาที)"):format(b.name, level() + 2, rest), "gold"); notify("ข้ามบอสไปก่อน", b.name .. " ยังตีไม่ไหว ไปทำอย่างอื่นก่อน")
    elseif r == "stuck" then local rest = F.stay(e) and 30 or 120; B.skip[b.key] = os.clock() + rest; F.skip[e.m] = os.clock() + rest; log(("บอส %s ตีไม่เข้า พัก %d วิ"):format(b.name, rest)) end
end
---------------------------------------------------------------- เควส
local Q = { near = {}, lost = {}, fail = {}, tries = {}, again = {}, slow = {}, done = 0, boss = 0 }
function Q.active()
    local out, n = {}, 0
    local QD = G.mod("Data.Quests"); local f = D("Quests", "Active")
    for _, v in f and f:GetChildren() or {} do
        local d = QD and QD.Definitions[v.Name]
        if v:IsA("ValueBase") and d then
            out[v.Name] = { got = tonumber(v.Value) or 0, def = d }
            if not d.Outside then n += 1 end
        end
    end
    return out, n
end
function Q.isBoss(d) return type(d.Objective) == "table" and d.Objective.Mob ~= nil and W.isBoss(d.Objective.Mob) end
function Q.bossOn() return Cfg.questBoss or Cfg.boss end
function Q.round() -- นับรอบ: เควสจบครบตามที่ตั้ง -> ได้สิทธิ์ไปตีบอสตามจำนวนที่ตั้ง แล้ววนใหม่
    if D("Quests", "Active") then
        local cur = Q.active()
        for id, a in Q.seen or {} do if not cur[id] and not a.def.Outside and not (Cfg.boss and Q.isBoss(a.def)) then Q.done += 1 end end -- เควสบอสนับในคิวบอส
        Q.seen = cur
    end
    local k = F.bossKills - (Q.kills or F.bossKills); Q.kills = F.bossKills
    if k > 0 and Q.boss > 0 then Q.boss = math.max(0, Q.boss - k); if Q.boss == 0 then log("ตีบอสครบรอบแล้ว กลับไปทำเควส", "ok") end end
    if Q.done >= Cfg.questRound then
        Q.done = 0; Q.boss = Cfg.bossRound
        if Cfg.quest and Cfg.questFirst and Cfg.boss then log(("เควสครบ %d อัน ไปตีบอส %d ตัว"):format(Cfg.questRound, Cfg.bossRound), "gold") end
    end
end
function Q.canHunt(mob)
    if W.isBoss(mob) then
        if not Q.bossOn() or B.weak(mob) then return false end
        for _, b in W.bosses() do if b.t == mob and not b.dungeon and not b.shut and (not Cfg.kaitun or X.K.ready(b)) then return true end end
        return false
    end
    if SEA[mob] and not Cfg.swimmers then return false end
    return #W.areas(mob) > 0
end
function Q.up(mob) -- บอสตัวนี้เกิดอยู่และไปตีได้ตอนนี้
    for _, b in W.bosses() do if b.t == mob and b.alive and not b.dungeon and not b.shut and (B.skip[b.key] or 0) < os.clock() then return b end end
    return nil
end
function Q.targets() -- มอนที่ต้องตี, บอสที่ต้องตี (บอสยังไม่เกิด = ไม่นับ จะได้ไปทำเควสอื่นรอ)
    local set, boss, any = {}, nil, false
    for _, a in Q.active() do
        local o = a.def.Objective
        if type(o) == "table" and o.Kind == "Defeat" and a.got < (o.Count or 1) and Q.canHunt(o.Mob) then
            if W.isBoss(o.Mob) then boss = boss or Q.up(o.Mob) else set[o.Mob] = true; any = true end
        end
    end
    return any and set or nil, boss
end
function Q.boards()
    local QD = G.mod("Data.Quests"); if not QD then return {} end
    local out = {}
    local ok, models = G.call(QD.BoardModels)
    for id, m in ok and models or {} do
        if not (workspace:FindFirstChild("Dungeons") and m:IsDescendantOf(workspace.Dungeons)) and not (workspace:FindFirstChild("Sanctuaries") and m:IsDescendantOf(workspace.Sanctuaries)) then
            local o2, cf = pcall(m.GetBoundingBox, m)
            if o2 and cf.Position.Magnitude > 1 then out[id] = cf.Position end
        end
    end
    table.clear(Q.near)
    for id, p in BOARD_POS[floorNo()] or {} do if not out[id] then out[id] = p; Q.near[id] = BOARD_NEAR[id] end end
    for id, p in out do if W.shut(p) or (Q.lost[id] or 0) > os.clock() then out[id] = nil end end
    return out
end
function Q.offers() -- เควสที่รับได้ตอนนี้ {id, board, pos, tier, lv}
    local QD = G.mod("Data.Quests"); if not QD then return {} end
    local t = now(); local win, hour = QD.Window(t), QD.MinibossHour(t)
    local act = Q.active(); local taken = D("Quests", "Taken"); local out = {}
    for bid, pos in Q.boards() do
        local function add(list, mark)
            for _, id in list or {} do
                local d = QD.Definitions[id]
                local tk = taken and taken:FindFirstChild(id)
                local bs = d and Q.isBoss(d)
                if d and not act[id] and not (tk and tk.Value == mark) and type(d.Objective) == "table" and d.Objective.Kind == "Defeat"
                    and Cfg.questTiers[d.Tier] and (d.LevelRequirement or 1) <= level() and Q.canHunt(d.Objective.Mob)
                    and (bs or W.lv(d.Objective.Mob) <= level() + math.max(4, Cfg.levelGap)) and (Q.fail[id] or 0) < os.clock() then
                    table.insert(out, { id = id, board = bid, pos = pos, tier = d.Tier, name = d.Name, lv = W.lv(d.Objective.Mob), mob = d.Objective.Mob, boss = bs, pick = not Cfg.autoLevel and Cfg.mobs[d.Objective.Mob] == true })
                end
            end
        end
        local ok, l = G.call(QD.Offers, win, bid); if ok then add(l, win) end
        if Q.bossOn() then local ok2, l2 = G.call(QD.MinibossOffers, hour, bid); if ok2 then add(l2, -hour) end end
    end
    local T = { F = 1, C = 2, B = 3, A = 4, S = 5 }
    table.sort(out, function(a, b) if a.pick ~= b.pick then return a.pick end if T[a.tier] ~= T[b.tier] then return (T[a.tier] or 0) > (T[b.tier] or 0) end if a.lv ~= b.lv then return a.lv > b.lv end return a.id < b.id end)
    return out
end
function Q.exists(t) -- ในเกมมีเควสให้ล่ามอน/บอสตัวนี้ไหม
    if not Q.known then
        local QD = G.mod("Data.Quests"); if not (QD and QD.Definitions) then return false end
        Q.known = {}; for _, d in QD.Definitions do if type(d.Objective) == "table" and d.Objective.Kind == "Defeat" and d.Objective.Mob then Q.known[d.Objective.Mob] = true end end
    end
    return Q.known[t] == true
end
function Q.bossMarks()
    if Q.bm and os.clock() < Q.bmAt then return Q.bm end
    local m = {}; Q.bm, Q.bmAt = m, os.clock() + 2
    for _, o in Q.offers() do if o.boss then m[o.mob] = 1 end end
    for _, a in Q.active() do if Q.isBoss(a.def) and a.got < (a.def.Objective.Count or 1) then m[a.def.Objective.Mob] = 2 end end
    return m
end
function Q.max() local QD = G.mod("Data.Quests"); return QD and QD.MaxActive or 3 end
function Q.full(b) -- มีเควสของบอสตัวนี้ แต่ช่องเต็ม: ทำเควสที่ถืออยู่ให้จบก่อนสักอัน
    return B.mark(b.t) == 1 and select(2, Q.active()) >= Q.max() and Q.targets() ~= nil
end
function Q.takeAt(of, keep, wait) -- ไปกระดานของเควสอันแรก แล้วรับทุกอันที่ keep ยอม | คืนจำนวนที่รับได้ (nil = ไปไม่ถึง)
    local bid, p, got = of[1].board, of[1].pos, 0
    F.native(false, false)
    if distTo(p) > 20 or Q.near[bid] then if not Mv.goGround(p + V3(0, -4, 10), 3) then return nil end end
    if Q.near[bid] then -- ถึงแถวนั้นแล้ว รอกระดานตัวจริงโหลดมา
        local stop, at = os.clock() + 5, nil
        repeat at = Q.boards()[bid]; if Q.near[bid] then at = nil; task.wait(0.2) end until at or os.clock() > stop or not X.alive
        if not at then Q.lost[bid] = os.clock() + 900; log("หากระดานเควสแถวนั้นไม่เจอ ไปใช้กระดานอื่นก่อน"); return 0 end
        if distTo(at) > 20 and not Mv.goGround(at + V3(0, -4, 10), 3) then return nil end
    end
    task.wait(0.4)
    local _, n = Q.active(); local ids = {}
    for _, o in of do
        if o.board == bid and n < Q.max() and X.alive and keep(o) then
            local r, err = G.req("Quests", { Action = "Take", Id = o.id })
            if r and r.ok then n += 1; got += 1; table.insert(ids, o.id); log("รับเควส " .. o.name .. " (" .. o.tier .. ")", "ok")
            else Q.fail[o.id] = os.clock() + wait; log("รับเควส " .. o.name .. " ไม่ได้: " .. tostring(r and r.message or err)) end
        end
    end
    local stop = os.clock() + 2 -- รอข้อมูลเควสลงมาก่อน ไม่งั้นจะนึกว่ายังไม่ได้รับ
    while #ids > 0 and X.alive and os.clock() < stop do
        local act = Q.active(); if act[ids[#ids]] then break end
        task.wait(0.1)
    end
    Q.bm = nil
    return got
end
function Q.forBoss(b) -- ก่อนตีบอส: รับเควสของมันก่อน | false = ไปไม่ถึงกระดาน
    if B.mark(b.t) ~= 1 then return true end
    local act, n = Q.active(); if n >= Q.max() then return true end
    local held, dead = 0, 0; for _, a in act do if Q.isBoss(a.def) then held += 1; if not Q.up(a.def.Objective.Mob) then dead += 1 end end end
    if dead >= Q.max() - 1 then return true end -- เควสบอสที่ยังไม่เกิดค้างอยู่เยอะ เหลือช่องไว้ทำเควสมอนเสมอ
    local of, up = {}, {}
    for _, o in Q.offers() do if o.mob == b.t then table.insert(of, o) end end
    if #of == 0 then return true end
    for _, o in Q.offers() do if o.boss and o.mob ~= b.t then table.insert(of, o) end end -- บอสตัวอื่นที่เกิดอยู่และใช้กระดานเดียวกัน รับไปพร้อมกัน
    for _, x in W.bosses() do if x.alive and not x.dungeon and B.wanted(x) and (B.skip[x.key] or 0) < os.clock() then up[x.t] = true end end
    say("ไปรับเควสบอส " .. b.name)
    return Q.takeAt(of, function(o)
        if o.mob ~= b.t and (not up[o.mob] or held >= Q.max() - 1) then return false end
        held += 1; return true
    end, 600) ~= nil
end
function Q.focus(set) -- ทำทีละตัวให้จบ: เลือกมอนที่ปิดเควสได้ไวสุด แล้วอยู่กับมันจนครบ
    local left, sum, t = {}, 0, os.clock()
    for _, a in Q.active() do
        local o = a.def.Objective
        if type(o) == "table" and set[o.Mob] and a.got < (o.Count or 1) then sum += a.got; left[o.Mob] = math.min(left[o.Mob] or math.huge, (o.Count or 1) - a.got) end
    end
    if sum ~= Q.fsum or t - (Q.fcall or 0) > 10 then Q.fsum, Q.fat = sum, t end
    Q.fcall = t
    if Q.fm and t - Q.fat > 120 then Q.slow[Q.fm] = t + 180; Q.fm, Q.fat = nil, t end -- 2 นาทีไม่คืบ สลับไปอันอื่นก่อน
    if not (Q.fm and left[Q.fm]) then
        local _, _, r = char(); local best, bc = nil, math.huge
        for mob, k in left do
            local d = math.huge; for _, p in W.areas(mob) do if r then d = math.min(d, (p - r.Position).Magnitude) end end
            local c = k * 6 + (d < math.huge and d / math.max(20, Mv.pace()) or 60) + ((Q.slow[mob] or 0) > t and 1e5 or 0)
            if c < bc then best, bc = mob, c end
        end
        Q.fm = best
    end
    if not Q.fm then return set end
    local one = { [Q.fm] = true }; if F.nearest(one) then return one end
    local e, d = F.nearest(set); return e and d < 120 and set or one -- ระหว่างรอเกิด มีมอนเควสอื่นอยู่ข้างๆ ก็ตีไปด้วย
end
function Q.drop() -- ช่องเต็มแล้วมีเควสของโลกอื่นค้าง (ทำที่นี่ไม่ได้ ช่องจะเต็มตลอดไป): ยกเลิกทีละอัน
    if (Q.dropAt or 0) > os.clock() then return false end
    for id, a in Q.active() do
        if not a.def.Outside and (tonumber(a.def.Floor) or 1) ~= floorNo() and Q.isKill(a.def) then
            Q.dropAt = os.clock() + 5
            local r, err = G.req("Quests", { Action = "Abandon", Id = id })
            if r and r.ok then log("ยกเลิกเควสของโลกอื่น: " .. a.def.Name); if Q.seen then Q.seen[id] = nil end; task.wait(0.3); return true end
            Q.dropAt = os.clock() + 300; log("ยกเลิกเควส " .. a.def.Name .. " ไม่ได้: " .. tostring(r and r.message or err)); return false
        end
    end
    return false
end
function Q.isKill(d) return type(d.Objective) == "table" and d.Objective.Kind == "Defeat" and #W.areas(d.Objective.Mob) == 0 end
function Q.take() -- รับเควสให้เต็ม 3 อัน
    local QD = G.mod("Data.Quests"); if not QD then return false end
    local _, n = Q.active()
    local max = QD.MaxActive or 3
    if n >= max and Q.drop() then return true end
    if n >= max or (Q.wait or 0) > os.clock() then return false end
    local up = {}; if not Cfg.boss then for _, b in W.bosses() do if b.alive then up[b.t] = true end end end -- เปิดออโต้บอส = เควสบอสไปรับตอนถึงคิวบอส
    local of = {}; for _, o in Q.offers() do if not o.boss or up[o.mob] then table.insert(of, o) end end
    if Mv.nat() and #of > 0 then -- เดินเท้า: เอากระดานใกล้สุด และถ้ามีเควสค้างอยู่แล้วไม่วิ่งไปกระดานไกลๆ เพิ่ม
        local bid, bd; for _, o in of do local d = distTo(o.pos); if not bd or d < bd - 1 then bid, bd = o.board, d end end
        if n > 0 and bd > 250 then of = {} else local l = {}; for _, o in of do if o.board == bid then table.insert(l, o) end end; of = l end
    end
    if #of == 0 then Q.wait, Q.took = os.clock() + 20, nil; return false end
    -- ไปกระดานของเควสที่ดีสุด รับอันที่ใช้มอนตัวเดียวกันก่อน (ฆ่าทีเดียวนับหลายเควส)
    local first, list = of[1], {}
    for _, o in of do if o.board == first.board and o.mob == first.mob then table.insert(list, o) end end
    for _, o in of do if o.board == first.board and o.mob ~= first.mob then table.insert(list, o) end end
    say("ไปรับเควสที่กระดาน")
    if Q.takeAt(list, function() return true end, 120) == nil then return true end
    Q.wait, Q.took = os.clock() + 3, true
    return true
end
function Q.loot(p, tier, old) -- ยืนรอของกระเด็นออกจากกล่อง (เกมเล่นท่าเปิด 0.45-2.4 วิก่อน) แล้วเก็บให้ครบ
    local Qd = G.mod("Data.Quests")
    local build = Qd and Qd.ChestBuild and Qd.ChestBuild[tier] or 2.4
    local epoch, t0, got, quiet, tried, last = X.epoch, os.clock(), 0, nil, {}, {}
    while X.alive and X.epoch == epoch and os.clock() - t0 < build + 14 do
        local pick, wait
        for _, d in F.drops() do
            local f, at = d[1], d[2].Position
            if not old[f] and (tried[f] or 0) < 3 and (at - p).Magnitude < 45 then
                if last[f] and (at - last[f]).Magnitude < 1 then pick = pick or { f, at } else wait = true end -- ยังลอยอยู่ = รอตกพื้นก่อน
                last[f] = at
            end
        end
        if pick then
            quiet, tried[pick[1]] = nil, (tried[pick[1]] or 0) + 1
            say("เก็บของจากกล่อง")
            if Mv.go(pick[2] + V3(0, 2.5, 0), 1) then
                local t = os.clock() + 1
                while pick[1].Parent and os.clock() < t do task.wait(0.05) end
            end
            if not pick[1].Parent then got += 1 end
        else
            say("รอของออกจากกล่อง")
            if Cfg.safe and Mv.hot(p) then -- มอนอยู่ใกล้: ลอยรอเหนือกล่อง
                local _, _, r = char(); if r and r.Position.Y < p.Y + 11 then Mv.hold = r.CFrame.Rotation + V3(r.Position.X, p.Y + 14, r.Position.Z) end
            end
            if wait then quiet = nil
            elseif next(last) then quiet = quiet or os.clock(); if os.clock() - quiet > 0.8 then break end
            elseif os.clock() - t0 > build + 2.5 then break end
            task.wait(0.1)
        end
    end
    return got
end
function Q.chest() -- กล่องของเราเอง
    local f = workspace:FindFirstChild("QuestChests"); if not f then return false end
    local best, bd = nil, math.huge
    for _, m in f:GetChildren() do
        local id = m:GetAttribute("ChestId")
        if id and m:GetAttribute("OwnerUserId") == LP.UserId and m:GetAttribute("OpenedAt") == nil and not m:GetAttribute("Gone") and (Q.tries[id] or 0) < 6 and (Q.again[id] or 0) < os.clock() then
            local ok, cf = pcall(function() return m:GetPivot() end)
            if ok then local d = distTo(cf.Position); if d < bd then best, bd = { id = id, p = cf.Position, m = m, tier = m:GetAttribute("Tier") }, d end end
        end
    end
    if not best then return false end
    F.native(false, false); say("เปิดกล่องเควส")
    Q.tries[best.id] = (Q.tries[best.id] or 0) + 1
    if bd > 9 and not Mv.go(best.p + V3(3, 3, 3), 2) then return true end
    task.wait(0.25)
    local old = {}; for _, d in F.drops() do old[d[1]] = true end
    local r, err = G.req("QuestChest", { Id = best.id })
    if r and r.ok ~= false then
        Q.tries[best.id] = 9
        local n = Q.loot(best.p, best.tier, old)
        log("เปิดกล่องเควสแล้ว" .. (n > 0 and (" เก็บของ " .. n .. " ชิ้น") or ""), "gold")
    else
        Q.again[best.id] = os.clock() + 1.5
        log("เปิดกล่องไม่ได้: " .. tostring(r and r.message or err))
    end
    return true
end
---------------------------------------------------------------- ของในกระเป๋า
local I = { next = {} }
function I.due(k, every) if (I.next[k] or 0) > os.clock() then return false end I.next[k] = os.clock() + every; return true end
local function val(o, n) local v = o:FindFirstChild(n); if v and v:IsA("ValueBase") then return v.Value end return nil end
function I.item(id) -- category, rarity, data
    local R = G.mod("Data.Rarities"); if not R or not id then return nil end
    local ok, c, r, d = G.call(R.FindItem, id); if ok then return c, r, d end
    return nil
end
function I.equipped()
    local s = {}
    local e = D("Equipment"); if not e then return s end
    for _, n in { "WeaponId", "Armor", "Aura" } do local v = val(e, n); if v and v ~= "" then s[v] = true end end
    for _, n in { "Accessories", "Vanity" } do local f = e:FindFirstChild(n); for _, v in f and f:GetChildren() or {} do if v:IsA("StringValue") and v.Value ~= "" then s[v.Value] = true end end end
    return s
end
function I.scoreWeapon(d, o)
    local U = G.mod("Data.Upgrades")
    local up = val(o, "UpgradeLevel") or 0; local mg = val(o, "Merge") or 0
    local mult = 1
    if U then local ok, m = G.call(U.Multiplier, up, mg); if ok then mult = m end end
    local q = tonumber(val(o, "Quality")) or 50
    -- สูตรเดียวกับหน้ากระเป๋าของเกม: ดาเมจ x คุณภาพ x ตีบวก x คริ (x2) x โบนัสตระกูล ต่อวินาที
    local Bal, Lin = G.mod("Data.Balance"), G.mod("Data.Lineages")
    local crit = (d.CriticalMultiplier or (Bal and Bal.CritMultiplier) or 2) - 1
    local lin = 0
    if Lin and Lin.DamageBonus then local ok, b = G.call(Lin.DamageBonus, LP:GetAttribute("Lineage") or DV("", "Lineage"), d); if ok and type(b) == "number" then lin = b end end
    return (d.Damage or 1) * mult * (1 + (q - 50) / 50 * 0.3) * (1 + (d.CriticalChance or 0) * crit) * (1 + lin) / math.max(0.15, d.AttackSpeed or 0.6)
end
function I.scoreArmor(d, o) return (d.Health or 0) + (d.Defense or 0) * 1200 + ((tonumber(val(o, "Quality")) or 50) - 50) * 0.1 end
function I.scoreAcc(d) return (d.Defense or 0) * 10 + (d.HealthRegen or 0) * 3 + (d.StaminaRegen or 0) * 2 + (d.StandDamage or 0) * 3 + (d.StaffDamage or 0) * 2 + (d.PetDamage or 0) end
function I.best(cat, score, filter)
    local out = {}
    local f = D("Inventory", cat)
    for _, o in f and f:GetChildren() or {} do
        local id = val(o, "ItemId"); local _, rar, d = I.item(id)
        if d and (d.LevelRequirement or 1) <= level() and (not filter or filter(d)) then table.insert(out, { key = o.Name, id = id, rar = rar, d = d, s = score(d, o) }) end
    end
    table.sort(out, function(a, b) if a.s == b.s then return a.key < b.key end return a.s > b.s end)
    return out
end
function I.equip()
    local eq = I.equipped(); local n = 0
    local bad = I.badEquip or {}; I.badEquip = bad
    local function send(body, what)
        local r, err = G.req("Inventory", body)
        if r and r.ok then n += 1; log("ใส่ " .. what .. " แล้ว", "ok") else bad[body.Id or what] = os.clock() + 180; log("ใส่ " .. what .. " ไม่ได้: " .. tostring(r and r.message or err)) end
    end
    local cur = DV("", "Equipment", "Weapon"); local class
    if Cfg.equipClass and cur ~= "" then local _, _, d = I.item(cur); class = d and d.Class end
    local function first(list) for _, w in list do if (bad[w.key] or 0) < os.clock() then return w end end end
    local w = first(I.best("Weapons", I.scoreWeapon, class and function(d) return d.Class == class end or nil))
    if w and not eq[w.key] and not (Cfg.keepWeapon and cur ~= "") then send({ Action = "Equip", Id = w.key }, ("%s (พลังตีรวม %.1f/วิ)"):format(w.d.DisplayName or w.id, w.s)) end
    local a = first(I.best("Armors", I.scoreArmor))
    if a and not eq[a.key] then send({ Action = "EquipArmor", Id = a.key }, a.d.DisplayName or a.id) end
    -- เครื่องประดับ 2 ช่อง คนละตำแหน่งกัน
    local want, slots = {}, {}
    for _, c in I.best("Accessories", I.scoreAcc) do
        if #want < 2 and not slots[c.d.Slot or c.id] and (bad[c.key] or 0) < os.clock() then slots[c.d.Slot or c.id] = true; table.insert(want, c) end
    end
    local keep = {}; for _, c in want do keep[c.key] = true end
    local acc = D("Equipment", "Accessories"); local need = false
    for _, c in want do if not eq[c.key] then need = true end end
    if need then
        for _, v in acc and acc:GetChildren() or {} do
            if v:IsA("StringValue") and v.Value ~= "" and not keep[v.Value] then G.req("Inventory", { Action = "UnequipAccessory", Id = v.Value }) end
        end
        for _, c in want do if not eq[c.key] then send({ Action = "EquipAccessory", Id = c.key }, c.d.DisplayName or c.id) end end
    end
    return n
end
local CATS = { "Weapons", "Armors", "Accessories" }
function I.junk(rars, cats) -- ของที่ขาย/ย่อยได้: ไม่แตะของที่ใส่ ล็อก หัวใจ ผูกมัด ตีบวก หรือ Legendary ขึ้นไป
    local eq, out, total = I.equipped(), {}, 0
    for _, cat in CATS do
        if cats[cat] then
            local f = D("Inventory", cat)
            for _, o in f and f:GetChildren() or {} do
                local id = val(o, "ItemId"); local _, rar, d = I.item(id)
                if d and rars[rar] and (RANK[rar] or 9) < RANK.Legendary and not eq[o.Name] and val(o, "Bound") ~= true and val(o, "Starter") ~= true and val(o, "Locked") ~= true
                    and val(o, "Favorited") ~= true and val(o, "Untradeable") ~= true and (tonumber(val(o, "UpgradeLevel")) or 0) <= 0 and (tonumber(val(o, "Merge")) or 0) <= 0
                    and type(val(o, "GrantedById")) ~= "number" and d.Untradeable ~= true and d.Sellable ~= false and type(d.SellValue) == "number" and d.SellValue > 0 then
                    local g = out[cat .. "|" .. id]
                    if not g then g = { cat = cat, id = id, rar = rar, price = d.SellValue, name = d.DisplayName or id, keys = {}, high = (d.LevelRequirement or 1) > level() }; out[cat .. "|" .. id] = g end
                    if not (Cfg.keepHigh and g.high) then table.insert(g.keys, o.Name); total += 1 end
                end
            end
        end
    end
    local list = {}; for _, g in out do if #g.keys > 0 then table.insert(list, g) end end
    table.sort(list, function(a, b) return a.id < b.id end)
    return list, total
end
function I.closeMenu() local M = G.mod("Controllers.Menu"); if M and M.IsOpen and M.Close then G.call(M.Close) end end
function I.toStall()
    local p = W.stall(); if not p then return false, "ยังหาร้านพ่อค้าในชั้นนี้ไม่เจอ" end
    say("ไปร้านพ่อค้า"); F.native(false, false)
    if distTo(p) > 9 and not Mv.goGround(p + V3(0, 0, 5), 2) then return false, "ไปไม่ถึงร้าน" end
    task.wait(0.8); return true
end
function I.toForge()
    local p = W.forge(); if not p then return false, "ยังหาโรงตีเหล็กในชั้นนี้ไม่เจอ" end
    say("ไปโรงตีเหล็ก"); F.native(false, false)
    if distTo(p) > 9 and not Mv.goGround(p + V3(0, 0, 5), 2) then return false, "ไปไม่ถึงโรงตีเหล็ก" end
    task.wait(0.8); return true
end
function I.sell()
    local ok, why = I.toStall(); if not ok then return 0, why end
    local got, n = 0, 0
    for _, g in I.junk(Cfg.sellRar, Cfg.sellCat) do
        local c = #g.keys
        local r, err = G.req("Sell", { Action = "SellMany", Mode = "Item", Category = g.cat, ItemId = g.id, Expect = { Count = c, Marks = c * g.price } })
        if r and r.ok then got += c * g.price; n += c else log("ขาย " .. g.name .. " ไม่ได้: " .. tostring(r and r.message or err)) end
        if not X.alive then break end
    end
    I.closeMenu()
    if n > 0 then log(("ขาย %d ชิ้น ได้ %s Marks"):format(n, comma(got)), "gold") end
    return n
end
function I.buy(item, amount)
    local body = { Action = "Buy", Item = item, Amount = amount }
    local r, err = G.req("Merchant", body)
    return r and r.ok, r and r.message or err
end
---------------------------------------------------------------- ตีบวก / คราฟ / ย่อย
local U = {}
function U.weapon() -- อาวุธที่ถืออยู่ {key, lv, rar, name, crystal, fee, chance}
    local key = DV("", "Equipment", "WeaponId"); local o = key ~= "" and D("Inventory", "Weapons", key) or nil
    if not o then return nil end
    local id = val(o, "ItemId"); local _, rar, d = I.item(id); local Ud = G.mod("Data.Upgrades")
    if not (d and Ud) then return nil end
    local lv = tonumber(val(o, "UpgradeLevel")) or 0
    local _, fee = G.call(Ud.Fee, lv, rar); local _, ch = G.call(Ud.Chance, lv)
    return { key = key, lv = lv, rar = rar, name = d.DisplayName or id, crystal = Ud.Crystals[rar], fee = tonumber(fee) or math.huge, chance = tonumber(ch) or 0, max = Ud.MaxLevel or 20, ok = d.Upgradeable ~= false }
end
function U.goal(w) return Cfg.kaitun and Cfg.kaiUpMax and w.max or math.min(Cfg.upTo, w.max) end -- ไก่ตัน: ตีจนสุดที่เกมให้
function U.trip() -- คุ้มไหมที่จะบินไปโรงตีเหล็กตอนนี้: เกิน +5 แล้วรอให้ตีได้ 5 ครั้งขึ้นไป หรือครบ 10 นาทีค่อยไป
    local w = U.canUp(); if not w then return false end
    if w.lv < 5 or not U.at or os.clock() - U.at > 600 then return true end
    return math.min(DV(0, "Inventory", "Materials", w.crystal), math.floor((marks() - Cfg.reserve) / math.max(1, w.fee))) >= 5
end
function U.canUp()
    local w = U.weapon(); if not w or not w.ok then return nil, "ไม่มีอาวุธที่ตีบวกได้" end
    if w.lv >= U.goal(w) then return nil, "ถึง +" .. w.lv .. " แล้ว" end
    if not w.crystal or DV(0, "Inventory", "Materials", w.crystal) < 1 then return nil, "ไม่มีคริสตัล " .. tostring(w.crystal) end
    if marks() - w.fee < Cfg.reserve then return nil, "Marks ไม่พอ (ค่าตี " .. comma(w.fee) .. ")" end
    return w
end
function U.upgrade()
    if not U.trip() then return false end
    if Cfg.equip then I.equip(); if not U.canUp() then return false end end -- ให้ถือตัวดีสุดก่อน จะได้ไม่ตีบวกผิดชิ้น
    local ok = I.toForge(); if not ok then return true end
    U.at = os.clock()
    for _ = 1, 200 do
        local w = U.canUp(); if not w or not X.alive or not Cfg.upgrade then break end
        say(("ตีบวก %s +%d (โอกาส %d%%)"):format(w.name, w.lv + 1, w.chance * 100 + 0.5))
        local r, err = G.req("Forge", { Action = "Upgrade", Id = w.key })
        if not (r and r.ok) then log("ตีบวกไม่ได้: " .. tostring(r and r.message or err)); I.next.up = os.clock() + 60; break end
        task.wait(0.7)
        local w2 = U.weapon()
        if w2 and w2.lv > w.lv then log(("ตีบวก %s เป็น +%d สำเร็จ"):format(w.name, w2.lv), "gold") else log("ตีบวกไม่ติด (คริสตัลหาย 1)") end
    end
    I.closeMenu(); return true
end
function U.recipes()
    local R = G.mod("Data.Recipes"); if not R then return {} end
    local out = {}
    for _, id in R.Order or {} do
        local rc = R.List[id]
        if rc then
            local locked = false
            if R.Locked then local ok, l = G.call(R.Locked, id); locked = ok and l == true end
            if not locked then local _, rar, d = I.item(id); table.insert(out, { id = id, r = rc, rar = rar or "?", name = d and d.DisplayName or id, lv = d and d.LevelRequirement or 1 }) end
        end
    end
    return out
end
function U.here(id) -- โรงตีเหล็กของโลกนี้ทำสูตรนี้ได้ไหม
    local R = G.mod("Data.Recipes"); if not (R and R.OnFloor) then return true end
    local ok, v = G.call(R.OnFloor, id); return not ok or v == true
end
function U.lack(id, shop) -- ของที่ยังขาด: ซื้อได้ / ซื้อไม่ได้
    local R = G.mod("Data.Recipes"); local rc = R and R.List[id]; if not rc then return nil end
    local buy, miss, cost = {}, {}, rc.Marks or 0
    for _, m in rc.Materials do
        local have = DV(0, "Inventory", "Materials", m[1])
        if have < m[2] then
            local price = R.Supplies and R.Supplies[m[1]]
            if not price and shop then local Me = G.mod("Data.Merchant"); if Me and Me.PriceOf then local ok, v = G.call(Me.PriceOf, m[1], ({ "Town", "Tundra", "Desert" })[floorNo()]); price = ok and tonumber(v) or nil end end
            if price then table.insert(buy, { m[1], m[2] - have }); cost += price * (m[2] - have) else table.insert(miss, m[1] .. " " .. have .. "/" .. m[2]) end
        end
    end
    return buy, miss, cost
end
function U.craft(pick)
    local id = pick or Cfg.craftId; if id == "" or not U.here(id) then return false end
    local buy, miss, cost = U.lack(id, pick ~= nil); if not buy or #miss > 0 or marks() - cost < 0 then return false end
    local _, _, d = I.item(id); if d and (d.LevelRequirement or 1) > level() then return false end
    if #buy > 0 then
        local ok = I.toStall(); if not ok then return true end
        for _, b in buy do local done, m = I.buy(b[1], b[2]); if not done then log("ซื้อ " .. b[1] .. " ไม่ได้: " .. tostring(m)); I.next.craft = os.clock() + 60; I.closeMenu(); return true end end
        I.closeMenu()
    end
    local ok = I.toForge(); if not ok then return true end
    local r, err = G.req("Forge", { Action = "Craft", Id = id })
    if r and r.ok then
        log("คราฟ " .. (d and d.DisplayName or id) .. " สำเร็จ", "gold"); notify("คราฟสำเร็จ", d and d.DisplayName or id, "gold")
        if not pick then X.set("craft", false) end
    else log("คราฟไม่ได้: " .. tostring(r and r.message or err)); I.next.craft = os.clock() + 60 end
    I.closeMenu(); return true
end
function U.dismantle()
    local list = I.junk(Cfg.disRar, { Weapons = true })
    if #list == 0 or marks() < 500 + Cfg.reserve then return false end
    local ok = I.toForge(); if not ok then return true end
    local n = 0
    for _, g in list do for _, k in g.keys do
        if not X.alive or not Cfg.dismantle or marks() < 500 + Cfg.reserve then break end
        local r, err = G.req("Forge", { Action = "Dismantle", Id = k })
        if r and r.ok then n += 1 else log("ย่อย " .. g.name .. " ไม่ได้: " .. tostring(r and r.message or err)); I.next.dis = os.clock() + 120; break end
        task.wait(0.4)
    end end
    if n > 0 then log("ย่อยอาวุธ " .. n .. " ชิ้นเป็นคริสตัล", "gold") end
    I.closeMenu(); return true
end
---------------------------------------------------------------- สกิล / สุ่ม / อื่นๆ
local T = {}
function T.short(k) -- เปิดสุ่มไว้ ยังไม่ถึงระดับที่ตั้ง และยังมีสิทธิ์ฟรีเหลือ
    local s = T.SPIN[k]; if not Cfg[k] or T.rolls(s) <= 0 then return false end
    local cur = DV("", s.cur); if T.got[k] == cur then T.got[k] = nil end
    cur = T.got[k] or cur; local rar = T.rarity(s, cur) -- ข้อมูลเกมยังไม่ลงมา ยึดผลที่เซิร์ฟเวอร์ตอบ
    if cur ~= "" and not rar then return false end -- ไม่รู้ระดับของที่มี อย่าเสี่ยงสุ่มทับ
    return (RANK[rar] or 0) < (RANK[Cfg[k .. "Min"]] or 5)
end
function T.next() for _, k in T.SPINS do if (T.miss[k] or 0) < 3 and T.short(k) then return k end end return nil end
function T.step() -- อัปสกิลทรีทีละช่อง คืนข้อความ
    local ST, Wp = G.mod("Data.SkillTrees"), G.mod("Data.Weapons"); if not (ST and Wp) then return nil end
    local wn = DV("", "Equipment", "Weapon"); local wd
    if wn ~= "" then local ok, d = G.call(Wp.GetByName, wn); wd = ok and d or select(3, I.item(wn)) end
    local race, bless, lin = LP:GetAttribute("Race") or DV("Human", "Race"), LP:GetAttribute("Blessing") or DV("", "Blessing"), LP:GetAttribute("Lineage") or DV("", "Lineage")
    local ok, trees = G.call(ST.Resolve, { WeaponData = wd, Race = race, Blessing = bless ~= "" and bless or nil })
    if not ok then return nil end
    local saved = {}
    local sf = D("SkillTrees"); for _, v in sf and sf:GetChildren() or {} do if v:IsA("StringValue") then saved[v.Name] = v.Value end end
    local best, low; local hold = { Race = T.short("spinRace"), Blessing = T.short("spinBlessing") } -- จะได้ของใหม่ตอนสุ่มรอบหน้า ลงสายเดิมไปแต้มจะค้าง
    for _, kind in { "Weapon", "Race", "Blessing", "Movement", "Ki" } do -- อาวุธมีแต้มของตัวเอง ที่เหลือใช้กองเดียวกัน เลยลงสายที่ได้แต้มน้อยสุดก่อน
        local id = trees[kind]; local tree = Cfg.treePick[kind] and id and not hold[kind] and ST.Trees[id]
        if tree and (kind ~= "Weapon" or wd) then
            local _, set = G.call(ST.WithGiven, id, ST.Decode(saved[id]), DV(nil, "KeptNodes", id))
            local mine; local o0, used = G.call(ST.Spent, id, type(set) == "table" and set or {}); used = o0 and tonumber(used) or 0
            local _, pts = G.call(ST.Available, id, level(), DV(0, "BonusSkillPoints"), saved)
            for nid, node in tree.Nodes do
                if type(set) == "table" and not set[nid] and (node.Cost or 0) <= (pts or 0) and (T.bad and T.bad[id .. nid] or 0) < os.clock() then
                    local o1, why = G.call(ST.Blocker, id, set, nid, race, lin)
                    local _, mc = G.call(ST.MarkCost, node)
                    local mats = true
                    for m, need in type(node.Materials) == "table" and node.Materials or {} do if DV(0, "Inventory", "Materials", m) < need then mats = false end end
                    if o1 and why == nil and mats and marks() - (tonumber(mc) or 0) >= Cfg.reserve then
                        local s = (node.Skill and -50 or Cfg.fast and type(node.Effects) == "table" and (tonumber(node.Effects.AttackSpeed) or 0) > 0 and -40 or 0) + (node.Cost or 0)
                        if not mine or s < mine.s or (s == mine.s and nid < mine.node) then mine = { s = s, tree = id, node = nid, name = node.Name or nid } end
                    end
                end
            end
            if mine and (not best or used < low) then best, low = mine, used end
            if best and kind == "Weapon" then break end
        end
    end
    if not best then return nil end
    T.bad = T.bad or {}; T.bad[best.tree .. best.node] = os.clock() + 6 -- รอข้อมูลใหม่ลงมา จะได้ไม่กดช่องเดิมซ้ำ
    local r, err = G.req("Skills", { Action = "Unlock", Tree = best.tree, Node = best.node })
    if r and r.ok then log("ปลดสกิล " .. best.name, "ok"); return best.name end
    T.bad[best.tree .. best.node] = os.clock() + 120
    log("ปลดสกิล " .. best.name .. " ไม่ได้: " .. tostring(r and r.message or err))
    return nil
end
function T.owned()
    local S, SD = G.mod("Controllers.Skills"), G.mod("Data.Skills"); if not (S and SD) then return {} end
    local ok, l = G.call(S.GetOwned); local out = {}
    for _, id in ok and type(l) == "table" and l or {} do
        local o, d = G.call(SD.Get, id)
        if o and type(d) == "table" and d.Kind == "Active" then table.insert(out, { id = id, d = d, name = d.Name or id }) end
    end
    table.sort(out, function(a, b) return a.name < b.name end)
    return out
end
-- แยกชนิดสกิล: บัฟตัวเอง / ฟื้นเลือด / ที่เหลือคือสกิลโจมตี
local BUFF = {}
for id in ("TheDay ScorchingBody TheOne Godspeed GodlikeSpeed HeavenlyRestriction DemonMark StarPlatinum DemonBack KarmaAwakening Sharingan SlayerMark Limitless SpineImplant UltraInstinct MonarchDomain ShadowExchange WarCry VenomEdge LightningManipulation"):gmatch("%S+") do BUFF[id] = "buff" end
for id in ("KiHeal HealingLight SaintsGrace SpiritCall"):gmatch("%S+") do BUFF[id] = "heal" end
local NOAUTO = { Invisible = true, Parry = true, MountConjuration = true, KiLock = true, KiSense = true, ShadowStep = true, FeatherStep = true }
function T.kind(id, d)
    if BUFF[id] then return BUFF[id] end
    if id == "ImpureAlliance" then return "other" end -- ดูดเลือดเพื่อน
    if d.Toggle and not (d.Damage or d.DamageMultiplier) then return "buff" end -- สกิลใหม่ที่ยังไม่รู้จัก
    return "attack"
end
function T.startsOff(id) -- สกิลที่เกมไม่ใช้อัตโนมัติให้ ถ้าไม่สั่งเปิดเอง (เช่น The Day)
    local A = G.mod("Controllers.AutoFarm"); if not (A and A.StartsOff) then return false end
    local ok, v = G.call(A.StartsOff, id); return ok and v == true
end
function T.uses(s) -- โหมดตอนนี้ให้ใช้สกิลนี้ไหม
    local k = T.kind(s.id, s.d)
    if Cfg.skillMode == "เลือกเอง" then return Cfg.skillPick[s.id] == true end
    if Cfg.skillMode == "เฉพาะบัฟ" then return k == "buff" or k == "heal" end
    if s.d.AimAtMouse or s.id == "MeteorStrike" or s.id == "Apocalypse" then return false end -- เกมให้ลงตรงเคอร์เซอร์เท่านั้น ใช้เองข้างหลังแล้วจะลงมั่ว
    return Cfg.skillsOff[s.id] ~= true and (k == "buff" or not T.startsOff(s.id))
end
function T.autoLists() -- รายชื่อ ห้ามใช้ / สั่งใช้ ส่งให้ระบบ Auto Skills ของเกม
    if T.lists and os.clock() - T.listAt < 2 then return T.lists[1], T.lists[2] end
    local off, on = {}, {}
    for _, s in T.owned() do
        local use = T.uses(s)
        if T.startsOff(s.id) then if use then table.insert(on, s.id) end elseif not use then table.insert(off, s.id) end
    end
    table.sort(off); table.sort(on)
    T.lists, T.listAt = { table.concat(off, ","), table.concat(on, ",") }, os.clock()
    return T.lists[1], T.lists[2]
end
function T.picks() -- รายชื่อสำหรับหน้าเลือกสกิล: บัฟขึ้นก่อน พร้อมปุ่มที่ตั้งไว้
    local S, SD = G.mod("Controllers.Skills"), G.mod("Data.Skills"); local out = {}
    local rank = { buff = 1, heal = 2, attack = 3, other = 4 }
    for _, s in T.owned() do
        if not (s.d.Held or s.d.ClientOnly or NOAUTO[s.id]) and (s.d.Tree ~= "Movement" or s.id == "SpineImplant" or s.id == "UltraInstinct") then -- เกมใช้อัตโนมัติได้เท่านั้น
            local _, key = G.call(S.GetBind, s.id); local o, lb = false, nil
            if type(key) == "string" and SD.KeyLabel then o, lb = G.call(SD.KeyLabel, key) end
            table.insert(out, { id = s.id, name = (o and lb and lb ~= "" and "[" .. lb .. "] " or "") .. s.name, k = T.kind(s.id, s.d), use = T.uses(s) })
        end
    end
    table.sort(out, function(a, b) if a.k ~= b.k then return rank[a.k] < rank[b.k] end return a.name < b.name end)
    return out
end
function T.syncPick() -- ให้ปุ่มที่สว่าง = สกิลที่จะใช้จริงในโหมดนี้
    if Cfg.skillMode ~= "เลือกเอง" then local t = {}; for _, s in T.picks() do if s.use then t[s.id] = true end end; Cfg.skillPick = t end
end
function T.bindNew() -- สกิลที่ยังไม่มีปุ่ม -> ใส่ปุ่มว่างให้ (Auto Skills ของเกมใช้เฉพาะสกิลที่อยู่บนแถบ)
    local S, SD = G.mod("Controllers.Skills"), G.mod("Data.Skills"); if not (S and SD) then return 0 end
    local used, n = {}, 0
    for _, v in D("SkillBinds") and D("SkillBinds"):GetChildren() or {} do if v:IsA("ValueBase") then used[tostring(v.Value)] = true end end
    for _, k in { "MenuKey", "InteractKey", "DrawKey", "DodgeKey", "SprintKey", "DismountKey", "ShiftLockKey" } do used[tostring(DV("", "Settings", k))] = true end
    for _, s in T.owned() do
        local _, cur = G.call(S.GetBind, s.id)
        if cur == nil and not s.d.Held then
            for _, k in SD.AllowedKeys or {} do
                if not used[k] then
                    used[k] = true
                    local r = G.req("Skills", { Action = "Bind", Skill = s.id, Key = k })
                    if r and r.ok then n += 1; log("ใส่สกิล " .. s.name .. " ที่ปุ่ม " .. k, "ok") end
                    break
                end
            end
        end
    end
    return n
end
local SPIN = {
    spinRace = { act = "RollRace", rolls = "RaceRolls", cur = "Race", mod = "Data.Races", key = "race", th = "เผ่า" },
    spinLineage = { act = "RollLineage", rolls = "LineageRolls", cur = "Lineage", mod = "Data.Lineages", key = "lineage", th = "ตระกูล" },
    spinBlessing = { act = "RollBlessing", rolls = "BlessingRolls", cur = "Blessing", mod = "Data.Blessings", key = "blessing", th = "พร" },
}
T.SPIN, T.SPINS, T.miss, T.got = SPIN, { "spinRace", "spinLineage", "spinBlessing" }, {}, {}
function T.rarity(s, id) local m = G.mod(s.mod); local d = m and m.Definitions and m.Definitions[id]; return d and d.Rarity, d and d.Name or id end
function T.rolls(s) return (tonumber(DV(0, s.rolls)) or 0) + (tonumber(LP:GetAttribute("AccountSpins_" .. s.cur)) or 0) end
function T.spin(k) -- หมุน 1 ครั้งด้วยสิทธิ์ฟรี ไม่ใช้ Robux/Crowns (เกมให้สุ่มเฉพาะที่หน้าแต่งตัวละคร)
    local s = SPIN[k]; local rar = T.rarity(s, DV("", s.cur)); local left = T.rolls(s)
    say(("สุ่ม%sก่อนเข้าเกม • เหลือ %d ครั้ง"):format(s.th, left))
    local r, err = G.req("Creator", { Action = s.act, Confirmed = (RANK[rar] or 0) >= RANK.Legendary }, 15)
    if r and r.ok then
        T.miss[k], T.got[k] = 0, r[s.key]
        local rr, nn = T.rarity(s, r[s.key])
        log(("สุ่ม%s ได้ %s (%s)"):format(s.th, tostring(nn), tostring(rr)), (RANK[rr] or 0) >= 5 and "gold" or nil)
        local stop = os.clock() + 4 -- รอข้อมูลใหม่ลงมาก่อน ไม่งั้นจะสุ่มทับของดีที่เพิ่งได้
        repeat task.wait(0.1) until os.clock() > stop or (DV("", s.cur) == r[s.key] and T.rolls(s) < left)
        task.wait(0.9)
        if (RANK[rr] or 0) >= (RANK[Cfg[k .. "Min"]] or 5) then notify("ได้" .. s.th .. "ตามที่ตั้งแล้ว", tostring(nn) .. " • " .. tostring(rr), "gold")
        elseif T.rolls(s) <= 0 then log("สิทธิ์สุ่ม" .. s.th .. "หมดแล้ว") end
    else
        T.miss[k] = (T.miss[k] or 0) + 1; task.wait(1.5)
        if T.miss[k] >= 3 then log("สุ่ม" .. s.th .. "ไม่ได้ ข้ามไปก่อน: " .. tostring(r and r.message or err), "bad") end
    end
end
local CODES = { "SubscribeToiaMiLb", "SmallDelay", "KANESRIGHTABTDATDOE", "ANUBISFIX", "FLOOR3NEW", "ANUBIS", "TUSKDUNGEON", "AURAFIXMONDAY", "LOVEYAGUYS", "LOVEUGUYS", "FORTHECOM", "Wrath", "400CCU", "500CCU", "Rework", "Sunshine", "WhoDecidedThat", "FADE", "100CCU", "Floor2", "IceDragon", "Subaru", "GLOOMWEAVER", "RELEASE", "IBY", "TACO" }
function T.redeem(code)
    local r, err = G.req("Settings", { Action = "Redeem", Code = code })
    return r and r.ok == true, r and r.message or err
end
function T.redeemAll(go)
    local used, n = {}, 0
    for _, v in D("RedeemedCodes") and D("RedeemedCodes"):GetChildren() or {} do used[v.Name:lower()] = true end
    local list = {}
    pcall(function() for _, c in Sv.HttpService:JSONDecode(RS:GetAttribute("ActiveCodes")) do if type(c.N) == "string" then table.insert(list, c.N) end end end) -- โค้ดที่เกมประกาศว่ายังใช้ได้
    for _, c in CODES do if not table.find(list, c) then table.insert(list, c) end end
    for _, c in list do
        if not X.alive or go and not go() then break end
        if not used[c:lower()] then local ok, m = T.redeem(c); if ok then n += 1; log("โค้ด " .. c .. ": " .. tostring(m or "สำเร็จ"), "gold") end; task.wait(0.6) end
    end
    notify("กรอกโค้ดครบแล้ว", n > 0 and ("ใช้ได้ " .. n .. " โค้ด") or "ไม่มีโค้ดใหม่ที่ยังใช้ได้", n > 0 and "gold" or nil)
end
function T.mail()
    local r = G.req("Mail", { Action = "List" }); if not r then return 0 end
    local n = 0
    for _, e in type(r.Entries) == "table" and r.Entries or {} do
        if e.Id then local c = G.req("Mail", { Action = "Claim", Id = e.Id }); if c and c.ok then n += 1 end; task.wait(0.4) end
    end
    if n > 0 then log("รับจดหมาย " .. n .. " ฉบับ", "gold") end
    return n
end
-- Battle Pass: ใช้ตัวเช็กของเกมเองว่าอันไหนรับได้ (ไม่ซื้อ Premium / ไม่ข้ามขั้น)
function T.passAsk(...)
    local P, args = T.pp, table.pack(...); local done, r, err = false, nil, nil
    task.spawn(function() local ok, a, b = G.call(P.request, P, table.unpack(args, 1, args.n)); done = true; if ok then r, err = a, b else err = trim(a) end end)
    local stop = os.clock() + 12; while not done and os.clock() < stop do task.wait() end
    return r, err or (not done and "หมดเวลา" or nil)
end
function T.pass(manual) -- คืนจำนวนที่รับได้, เหตุผลถ้าไม่ได้
    if T.passing then return 0, "กำลังรับอยู่" end
    if not T.pp then
        local M = G.mod("Controllers.Menu.Tabs.Store.BattlePass.Progress"); if not M then return 0, "หน้า Battle Pass ยังโหลดไม่เสร็จ" end
        local ok, p = G.call(M.new); if not ok then return 0, trim(p) end
        T.pp = p
    end
    T.passing = true
    local n, saved, why = 0, 0, nil
    local r, err = T.passAsk("Sync")
    if not r then why = err or "เซิร์ฟเวอร์ไม่ตอบ" else
        T.passTier = T.pp.tier
        local now_, boost = {}, {}
        local ok, list = G.call(T.pp.available, T.pp)
        for _, v in ok and type(list) == "table" and list or {} do table.insert(v.boost and boost or now_, v.id) end
        if #boost > 0 and not (Cfg.passBoost and (manual or Cfg.farm or Cfg.boss or Cfg.quest)) then saved = #boost; boost = {} end -- บูสต์เริ่มนับทันที เก็บไว้ตอนฟาร์ม
        for _, ids in { now_, boost } do
            if #ids > 0 then
                local got, e = T.passAsk("Claim", ids)
                for _, v in got or {} do n += 1; log("Battle Pass: ได้ " .. tostring(v.name), "gold") end
                if not got then why = e end
            end
        end
        if n > 0 then notify("รับรางวัล Battle Pass", n .. " อย่าง", "gold") end
    end
    if why and T.passWhy ~= why then log("รับ Battle Pass ไม่ได้: " .. tostring(why)) end
    T.passWhy, T.passing = why, false
    return n, why, saved
end
function T.prayReady() return (tonumber(LP:GetAttribute("PrayReadyAt")) or 0) <= now() end
function T.pray()
    if not X.here("pray") or not T.prayReady() then return false end
    local g = workspace:FindFirstChild("Graveyard"); local s = g and g:FindFirstChild("PrayerSpot", true)
    local p = s and s:IsA("BasePart") and s.Position or V3(2860, 63, 760)
    say("ไปสวดมนต์ที่สุสาน"); F.native(false, false)
    if not Mv.goGround(p, 3) then return true end
    task.wait(0.6)
    local r, err = G.req("Shrine", { Action = "Pray" })
    if r and r.ok then log("สวดมนต์แล้ว ได้กล่อง", "gold"); task.wait(3) else log("สวดมนต์ไม่ได้: " .. tostring(r and r.message or err)); I.next.pray = os.clock() + 900 end
    return true
end
function T.attune() -- เปิดบีคอนทุกจุดในชั้นนี้
    local n = 0
    for _, b in W.beacons() do
        if not b.open and X.alive and not W.shut(b.pos) then
            say("ไปเปิดบีคอน " .. b.name)
            if not W.toBeacon(b) then break end
            task.wait(0.6)
            local r, err = G.req("Beacons", { Action = "Attune", Id = b.id })
            if r and r.ok then n += 1; log("เปิดบีคอน " .. b.name, "ok") else log("เปิด " .. b.name .. " ไม่ได้: " .. tostring(r and r.message or err)) end
        end
    end
    return n
end
---------------------------------------------------------------- เซิร์ฟเวอร์
local H = {}
local SELF = "https://raw.githubusercontent.com/Noblesse779/RobloxLoader/claude/laughing-dirac-lxunj4/Ascendia.lua"
function H.queue(force)
    local q = queue_on_teleport or queueonteleport or (syn and syn.queue_on_teleport)
    if q and (Cfg.autorun or force) and env.__AscendiaQueued ~= game.JobId then env.__AscendiaQueued = game.JobId; -- เซิร์ฟละครั้งเดียว ถึงจะรันสคริปต์ซ้ำ
        pcall(q, ('task.wait(4); ((getgenv and getgenv()) or _G).__AscendiaSmall = %d; loadstring(game:HttpGet("%s"))()'):format(game.PlaceId, SELF)) end
end
---- รันครั้งแรก: ไปเซิร์ฟที่คนน้อยที่สุดก่อนเริ่มงาน (แมพละครั้งเดียว ย้ายเสร็จแล้วไม่ย้ายซ้ำ)
local MARK = "AscendiaTH/small_" .. tostring(LP.UserId) .. ".json"
function H.arrived() -- เพิ่งย้ายมาด้วยฟังก์ชันนี้แล้วหรือยัง (กันย้ายวนไม่จบ เผื่อตัวรันเปิดสคริปต์ให้เองทุกเซิร์ฟ)
    if env.__AscendiaSmall == game.PlaceId then return true end
    local ok, t = pcall(function() return isfile and isfile(MARK) and Sv.HttpService:JSONDecode(readfile(MARK)) or nil end)
    if not ok or type(t) ~= "table" then return false end
    return t.job == game.JobId or (t.place == game.PlaceId and os.time() - (tonumber(t.at) or 0) < 180)
end
function H.mark(job)
    pcall(function()
        if makefolder and not (isfolder and isfolder("AscendiaTH")) then makefolder("AscendiaTH") end
        writefile(MARK, Sv.HttpService:JSONEncode({ job = job or "", place = game.PlaceId, at = job and os.time() or 0 }))
    end)
end
function H.smaller(go) -- เซิร์ฟที่ไปแล้วคนน้อยกว่าตรงนี้จริง (นับรวมเรา) น้อยสุดขึ้นก่อน | nil = ดึงรายชื่อไม่ได้
    local url = ("https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=Asc&excludeFullGames=true&limit=100"):format(game.PlaceId)
    local data, done
    task.spawn(function() -- แยกออกไป: ตัวรันบางตัวค้างที่ HttpGet ไม่ตอบกลับเลย ห้ามให้งานหลักรอตาม
        for try = 1, 3 do
            local ok, t = pcall(function() return Sv.HttpService:JSONDecode(game:HttpGet(url)) end)
            if done then return end
            if ok and type(t) == "table" and type(t.data) == "table" then data = t.data; break end
            if try < 3 then task.wait(3 * try) end
        end
        done = true
    end)
    local stop = os.clock() + 12
    while not done and os.clock() < stop and go() do task.wait(0.1) end
    done = true
    if not data then return nil end
    local list, here = {}, #Sv.Players:GetPlayers()
    for _, s in data do
        local n, max = tonumber(s.playing), tonumber(s.maxPlayers)
        if type(s.id) == "string" and s.id ~= game.JobId and n and max and n >= 1 and n < max and n + 1 < here then table.insert(list, { id = s.id, n = n, max = max }) end
    end
    table.sort(list, function(a, b) return a.n < b.n end)
    return list
end
function H.first() -- จบแล้วยังอยู่ที่เดิม = ไม่ต้องย้ายหรือย้ายไม่ได้ ให้ทำงานต่อที่เซิร์ฟนี้
    if not Cfg.smallFirst or H.arrived() or (tonumber(game.PrivateServerOwnerId) or 0) ~= 0 then return end
    local epoch = X.epoch
    local function go() return X.alive and Cfg.smallFirst and X.epoch == epoch end
    say("กำลังหาเซิร์ฟคนน้อย")
    local list = H.smaller(go)
    if not go() then return end
    if not list then log("ดึงรายชื่อเซิร์ฟไม่ได้ เล่นเซิร์ฟนี้ต่อ", "bad"); notify("หาเซิร์ฟคนน้อยไม่ได้", "ดึงรายชื่อเซิร์ฟไม่ได้ เล่นเซิร์ฟนี้ต่อ", "bad"); return end
    if #list == 0 then log("เซิร์ฟนี้คนน้อยที่สุดแล้ว", "ok"); return end
    H.busy = true
    local failed, limit = false, os.clock() + 40 -- รวมทุกครั้งไม่เกินนี้ เกมไม่ตอบก็เล่นที่เดิม
    local con = Sv.TeleportService.TeleportInitFailed:Connect(function(who) if who == LP then failed = true end end)
    for i = 1, math.min(5, #list) do -- อันแรกเต็มหรือปิดไปแล้ว ลองอันถัดไป
        if not go() or os.clock() > limit then break end
        local s = list[i]; failed = false
        say(("กำลังไปเซิร์ฟที่มี %d/%d คน"):format(s.n, s.max)); notify("กำลังย้ายไปเซิร์ฟคนน้อย", ("มี %d/%d คน %s"):format(s.n, s.max, (queue_on_teleport or queueonteleport or (syn and syn.queue_on_teleport)) and "รอสักครู่" or "ถึงแล้วรันสคริปต์อีกครั้ง"), "gold")
        H.queue(true); Store.save(); H.mark(s.id)
        local ok = pcall(function() Sv.TeleportService:TeleportToPlaceInstance(game.PlaceId, s.id, LP) end)
        local stop = math.min(os.clock() + 25, limit)
        while ok and not failed and os.clock() < stop and go() do task.wait(0.2) end
        if i < #list then task.wait(1.5) end
    end
    con:Disconnect(); H.mark(nil); H.busy = nil
    if go() then log("ย้ายไปเซิร์ฟคนน้อยไม่สำเร็จ เล่นเซิร์ฟนี้ต่อ", "bad"); notify("ย้ายเซิร์ฟไม่สำเร็จ", "เล่นเซิร์ฟนี้ต่อ", "bad") end
end
function H.hop()
    H.queue(); Store.save()
    local ok, body = pcall(function() return game:HttpGet("https://games.roblox.com/v1/games/" .. game.PlaceId .. "/servers/Public?sortOrder=Asc&excludeFullGames=true&limit=100") end)
    local list = {}
    if ok then
        local o2, t = pcall(function() return Sv.HttpService:JSONDecode(body) end)
        for _, s in o2 and type(t) == "table" and type(t.data) == "table" and t.data or {} do
            if s.id ~= game.JobId and (s.playing or 99) < (s.maxPlayers or 0) - 1 then table.insert(list, s.id) end
        end
    end
    if #list == 0 then notify("ย้ายเซิร์ฟไม่ได้", "ไม่เจอเซิร์ฟว่าง ลองใหม่อีกครั้ง", "bad"); return false end
    notify("กำลังย้ายเซิร์ฟ", "รอสักครู่")
    local ok3, e = pcall(function() Sv.TeleportService:TeleportToPlaceInstance(game.PlaceId, list[math.random(#list)], LP) end)
    if not ok3 then notify("ย้ายเซิร์ฟไม่ได้", trim(e), "bad") end
    return ok3
end
function H.rejoin() H.queue(); Store.save(); pcall(function() Sv.TeleportService:Teleport(game.PlaceId, LP) end) end
---------------------------------------------------------------- เข้าเกมเอง (หน้าเลือกเซฟ -> ล็อบบี้ -> ในเกม) ใช้คำสั่งเดียวกับปุ่มของเกม
local L = { n = 0, next = 0 }
function L.stage()
    if LP:GetAttribute("ChoosingSlot") == true then return "SaveSlots" end
    if LP:GetAttribute("InSlotMenu") == true then return "SlotMenu" end
    if LP:GetAttribute("InCreator") == true then return "Creator" end
    return nil
end
function L.shown(name) -- รอหน้าของเกมขึ้นก่อน เกมจะได้ปิดหน้าและคืนกล้องเองตามปกติ
    local pg = LP:FindFirstChild("PlayerGui"); local g = pg and pg:FindFirstChild(name)
    if g then L.g = L.g or os.clock() end
    return (L.g ~= nil and os.clock() - L.g > 1.5) or os.clock() - L.at > 15, g
end
function L.fail(what, r, err)
    L.n += 1; L.next = os.clock() + math.min(15, 3 * L.n)
    log(what .. "ไม่ได้: " .. tostring(r and r.message or err))
    if L.n == 6 then notify("เข้าเกมเองไม่ได้", "กดเข้าเองได้เลย เดี๋ยวฟาร์มต่อให้", "bad") end
end
function L.slot(list) -- เลือกเซฟ คืน เลขช่อง | nil, เหตุผล
    local want = tonumber(Cfg.slot:match("%d+")); local best, new
    for i, s in list do
        local idx, made = tonumber(s.Index) or i, s.Created ~= false
        if want == idx then if made or Cfg.kaitun then return idx end return nil, "ช่อง " .. idx .. " ยังไม่มีตัวละคร" end
        local at = tonumber(s.LastPlayed) or 0
        if made and (not best or at > best.at) then best = { i = idx, at = at } end
        if not made and (not new or idx < new) then new = idx end
    end
    if want then return nil, "ไม่มีช่อง " .. want end
    if best then return best.i end
    if new and Cfg.kaitun then return new end
    return nil, "ยังไม่มีตัวละคร สร้างเอง หรือเปิดไก่ตัน"
end
function L.go(name, body) -- Pick / Play แล้วรอเกมเปลี่ยนหน้า
    local r, err = G.req("Slots", body, 14)
    if not (r and r.ok) then L.fail(name, r, err); return end
    L.next = os.clock() + 8
    if type(r.Travel) == "string" then -- เซฟอยู่ชั้นอื่น เกมจะย้ายแมพให้
        say("เซฟอยู่ชั้นอื่น กำลังย้ายไป"); log("กำลังย้ายไปชั้นที่เซฟไว้"); L.next = os.clock() + 40
        H.queue(true); Store.save()
        if body.Action == "Pick" then G.req("Slots", { Action = "TravelReady" }, 12) end
    end
end
function L.wantSpin()
    if T.next() then return true end
    if not Cfg.kaitun or X.K.codes() then return false end -- ยังไม่ได้ใส่โค้ด: โค้ดอาจให้สิทธิ์สุ่มเพิ่ม ไปใส่ที่หน้านั้นเลย
    for _, k in T.SPINS do local s = SPIN[k]; local cur = DV("", s.cur); local rar = T.rarity(s, cur); if Cfg[k] and (cur == "" or rar) and (RANK[rar] or 0) < (RANK[Cfg[k .. "Min"]] or 5) then return true end end
    return false
end
function L.step() -- true = ยังไม่เข้าเกม
    if L.done or not Cfg.autoEnter then return false end
    local st = L.stage()
    if st ~= L.st or not L.at then L.st, L.at, L.g, L.n, L.next = st, os.clock(), nil, 0, 0 end
    if not st then
        if LP.Character and LP.Character:FindFirstChild("HumanoidRootPart") and LP:FindFirstChild("Data") then
            if not L.used then L.done = true; return false end
            if os.clock() - L.at > 2 then L.done = true; log("เข้าเกมแล้ว", "ok"); return false end
        end
        say("รอเข้าเกม"); return true
    end
    L.used = true
    if st == "SaveSlots" then L.spun, L.via, L.tries = nil, nil, 0; table.clear(T.miss); table.clear(T.got) end
    local ready, g = L.shown(st)
    if not ready or os.clock() < L.next then say(L.why or "กำลังเข้าเกม"); return true end
    if L.n >= 6 then say("เข้าเกมเองไม่ได้ กดเข้าเองได้เลย"); return true end
    if st == "SaveSlots" then
        if g and g:GetAttribute("PickedSlot") ~= nil then return true end -- ผู้เล่นกดเลือกเองอยู่
        say("กำลังเลือกเซฟ")
        local r, err = G.req("Slots", { Action = "List" }, 12)
        if not (r and r.ok and type(r.Slots) == "table") then L.fail("โหลดเซฟ", r, err); return true end
        if L.stage() ~= st then return true end
        local idx, why = L.slot(r.Slots)
        if not idx then say(why); if L.why ~= why then L.why = why; notify("เลือกเซฟเองก่อน", why, "bad") end; L.next = os.clock() + 3; return true end
        L.why = nil; L.go("เลือกเซฟ", { Action = "Pick", Index = idx })
    elseif st == "SlotMenu" then
        if not L.spun and not LP:FindFirstChild("Data") and os.clock() - L.at < 10 then say("รอข้อมูลเซฟ"); return true end
        if not L.spun and L.wantSpin() then -- ยังสุ่มไม่ถึงระดับที่ตั้ง: ไปหน้าแต่งตัวละครก่อน
            L.tries = (L.tries or 0) + 1
            if L.tries <= 3 then
                say("ไปหน้าสุ่มก่อนเข้าเกม"); L.via = true; L.go("เปิดหน้าสุ่ม", { Action = "Customize" }); return true
            end
            L.via = nil; log("เปิดหน้าสุ่มไม่ได้ เข้าเกมไปก่อน", "bad")
        end
        L.spun = true
        say("กำลังกดเล่น"); L.go("กดเล่น", { Action = "Play" })
    else -- หน้าแต่งตัวละคร: สุ่มฟรีตามที่เปิดไว้จนได้ระดับที่ตั้งหรือสิทธิ์หมด แล้วกด Finish
        L.spun = true
        if Cfg.kaitun and X.K.first(not L.via) then return true end
        local k = T.next(); if k then T.spin(k); return true end
        if not (Cfg.kaitun or L.via) then say("อยู่หน้าสร้างตัวละคร กด Finish เมื่อแต่งเสร็จ"); return true end
        say(L.via and "สุ่มเสร็จแล้ว กำลังเข้าเกม" or "กำลังสร้างตัวละคร")
        local r, err = G.req("Creator", { Action = "Finish" }, 14)
        if r and r.ok then L.next = os.clock() + 8 else L.fail("สร้างตัวละคร", r, err) end
    end
    return true
end
function L.starter() -- ไก่ตัน: ตัวใหม่ยังไม่มีอาวุธ เลือกอันที่เกมแนะนำให้เผ่านี้
    local pg = LP:FindFirstChild("PlayerGui"); local g = pg and pg:FindFirstChild("StarterChoice")
    if not g or g:GetAttribute("Leaving") or not I.due("starter", 5) then return end
    local S = G.mod("Data.Starters"); if not S then return end
    local pick
    for _, w in S.Order do local ok, y = G.call(S.Recommended, LP:GetAttribute("Race"), w); if ok and y and not pick then pick = w end end
    pick = pick or S.Order[1]
    local r, err = G.req("Creator", { Action = "ChooseStarter", Weapon = pick })
    if r and r.ok then log("เลือกอาวุธเริ่มต้น " .. pick, "gold"); g:Destroy() else log("เลือกอาวุธเริ่มต้นไม่ได้: " .. tostring(r and r.message or err)) end
end
---------------------------------------------------------------- ตัวคุมงานหลัก (ทำทีละอย่าง ไม่แย่งตัวละครกัน)
local MOVEKEYS = { farm = true, boss = true, quest = true, questFirst = true, autoLevel = true, levelGap = true, mobs = true, swimmers = true, bosses = true, bossGap = true, bossGiveUp = true, bossEnd = true, kaiGap = true, questTiers = true, questBoss = true, bossQuestOnly = true, bossFocus = true, bossFocusLv = true, tower = true, sanct = true }
X.hook, X.ui = {}, {}
function X.set(k, v)
    Cfg[k] = v; Store.dirty = true
    if MOVEKEYS[k] then X.epoch += 1; F.as = nil; Q.wait = 0 end
    if X.hook[k] then task.spawn(X.hook[k], v) end
    for _, f in X.ui[k] or {} do task.spawn(f, v) end
end
---------------------------------------------------------------- เทรด (เฉพาะคนที่เลือก)
local TR = { wait = 0, bad = {}, fails = 0, sent = 0, note = "" }
function TR.who() local p = Cfg.tradeWho ~= "" and Sv.Players:FindFirstChild(Cfg.tradeWho); return p and p:IsA("Player") and p ~= LP and p or nil end
function TR.bag() -- ของที่จะส่ง: ไม่แตะของที่ใส่ ล็อก หัวใจ หรือผูกมัด
    local eq, out = I.equipped(), {}
    for _, cat in { "Weapons", "Armors", "Accessories", "Auras" } do
        local f = Cfg.tradeCat[cat] and D("Inventory", cat)
        for _, o in f and f:GetChildren() or {} do
            local _, rar, d = I.item(val(o, "ItemId"))
            if d and Cfg.tradeRar[rar] and not eq[o.Name] and d.Untradeable ~= true and type(val(o, "GrantedById")) ~= "number" and not TR.bad[cat .. "/" .. o.Name]
                and val(o, "Bound") ~= true and val(o, "Starter") ~= true and val(o, "Locked") ~= true and val(o, "Favorited") ~= true and val(o, "Untradeable") ~= true then
                table.insert(out, { cat = cat, key = o.Name, name = d.DisplayName or o.Name, rank = RANK[rar] or 0 })
            end
        end
    end
    local f = Cfg.tradeCat.Materials and D("Inventory", "Materials")
    for _, o in f and f:GetChildren() or {} do
        local n = o:IsA("ValueBase") and tonumber(o.Value) or 0; local c, rar, d = I.item(o.Name)
        if n >= 1 and c == "Materials" and Cfg.tradeRar[rar] and d.Untradeable ~= true and not TR.bad["Materials/" .. o.Name] then
            table.insert(out, { cat = "Materials", key = o.Name, name = d.DisplayName or o.Name, amount = math.floor(n), rank = RANK[rar] or 0 })
        end
    end
    table.sort(out, function(a, b) if a.rank ~= b.rank then return a.rank > b.rank end return a.cat .. a.key < b.cat .. b.key end)
    return out
end
function TR.money() return TR.paid and 0 or math.clamp(math.floor(Cfg.tradeMarks), 0, math.max(0, math.floor(marks()))) end
function TR.ask(a, b) b = b or {}; b.Action = a; return G.req("Trade", b) end
function TR.off(s, kind) X.set("trade", false); TR.note = s; log("เทรด: " .. s, kind); notify("เทรด", s, kind) end
function TR.fail(s) TR.fails += 1; TR.note = s; TR.wait = os.clock() + 12; log("เทรดไม่สำเร็จ: " .. s); if TR.fails >= 4 then TR.off("ไม่สำเร็จ 4 รอบ เลยปิดให้", "bad") end end
function TR.with(p) return LP:GetAttribute("TradeWith") == p.UserId end
function TR.side(s) -- จำนวนของ + เงินฝั่งนั้น
    s = type(s) == "table" and s or {}; return type(s.Items) == "table" and #s.Items or 0, (tonumber(s.Marks) or 0), (tonumber(s.Crowns) or 0)
end
function TR.deal(p, give) -- อยู่ในหน้าเทรดกับ p แล้ว ทำจนจบ คืน true = สำเร็จ
    local name, put, pay = p.DisplayName, {}, 0
    local function cancel(why) if TR.with(p) then TR.ask("Cancel") end; return false, why end
    if give then
        for _, it in TR.bag() do
            if #put >= 12 then break end
            if not (X.alive and Cfg.trade and TR.with(p)) then return cancel("ยกเลิก") end
            say("กำลังใส่ของ: " .. it.name)
            local r = TR.ask("Add", { Category = it.cat, Key = it.key, Amount = it.amount }); local ok = false
            for _, v in r and type(r.Mine) == "table" and r.Mine.Items or {} do if v.Category == it.cat and v.Key == it.key then ok = true end end
            if ok then table.insert(put, it) elseif r then TR.bad[it.cat .. "/" .. it.key] = true; log("ใส่ " .. it.name .. " ไม่ได้: " .. tostring(r.message or "เทรดไม่ได้")) end
        end
        pay = TR.money(); if pay > 0 then TR.ask("SetCurrency", { Marks = pay, Crowns = 0 }) end
        if #put == 0 and pay == 0 then return cancel("ไม่มีของที่ใส่ได้") end
    end
    local stop, sure = os.clock() + 120, false
    while X.alive and os.clock() < stop do
        if not Cfg.trade then return cancel("ปิดเทรด") end
        local s = TR.ask("State")
        if s and s.Active ~= nil then
            if s.Active ~= true or not TR.with(p) then
                local left = put[1] and D("Inventory", put[1].cat); left = left and left:FindFirstChild(put[1].key)
                local ok = s.Good == true or (put[1] ~= nil and (not left or (put[1].amount ~= nil and left.Value < put[1].amount))) or (not put[1] and sure and s.Good ~= false)
                if ok then TR.sent += #put; if pay > 0 then TR.paid = true end end
                return ok, s.Message or (not ok and "อีกฝ่ายยกเลิก" or nil)
            end
            local n, m, c = TR.side(s.Mine); local tn, tm, tc = TR.side(s.Theirs)
            local rd, cf = s.Ready or {}, s.Confirmed or {}
            if n ~= #put or m ~= pay or c ~= 0 then say("ของฝั่งเราไม่ตรงกับที่ตั้งไว้ กดยืนยันเองในเกม") -- กันยืนยันของที่ไม่ได้ตั้งใจให้
            elseif cf.Mine then say("รอ " .. name .. " ยืนยัน")
            elseif rd.Mine and rd.Theirs then
                if (tonumber(s.LockLeft) or 0) <= 0 then say("ยืนยันเทรด"); TR.ask("Confirm"); sure = true else say("รอปลดล็อกปุ่มยืนยัน") end
            elseif not rd.Mine then
                if give or tn > 0 or tm > 0 or tc > 0 then TR.ask("Ready", { Value = true }) else say("รอ " .. name .. " ใส่ของ") end
            else say("รอ " .. name .. " กดพร้อม") end
        end
        task.wait(0.5)
    end
    return cancel("รอนานเกินไป")
end
function TR.step() -- true = กำลังเทรดอยู่ งานอื่นรอก่อน
    if os.clock() < TR.wait then return TR.stay == true end
    TR.stay = nil
    if LP:GetAttribute("PaidTradeBlocked") == true then TR.off("บัญชีนี้เกมไม่ให้เทรด", "bad"); return false end
    if level() < 10 then TR.off("ต้องเลเวล 10 ขึ้นไป", "bad"); return false end
    local p = TR.who()
    if not p then TR.note = Cfg.tradeWho == "" and "ยังไม่ได้เลือกคน" or ("รอ " .. Cfg.tradeWho .. " เข้าเซิร์ฟ"); return false end
    local give = Cfg.tradeMode == "ส่งของให้เขา"
    if give and not TR.with(p) and #TR.bag() == 0 and TR.money() == 0 then TR.off(TR.sent > 0 and ("ส่งครบแล้ว " .. TR.sent .. " รายการ") or TR.paid and "ส่ง Marks แล้ว" or "ไม่มีของตามที่เลือกไว้", (TR.sent > 0 or TR.paid) and "gold" or nil); return false end
    if not TR.with(p) then
        if LP:GetAttribute("TradeWith") ~= nil then return false end -- กำลังเทรดกับคนอื่นเอง ไม่ยุ่ง
        if LP:GetAttribute("TradeInviteFrom") == p.UserId and (tonumber(LP:GetAttribute("TradeInviteUntil")) or 0) > now() then
            F.native(false, false); Mv.release(); say("รับคำขอเทรดจาก " .. p.DisplayName)
            local r, err = TR.ask("Accept"); if not r or r.ok == false then TR.fail(tostring(r and r.message or err)); return true end
        elseif not give then TR.note = "รอ " .. p.DisplayName .. " ส่งคำขอมา"; return false
        else
            local function at() local c = p.Character; return c and c:FindFirstChild("HumanoidRootPart") end
            if not at() then TR.note = "มองไม่เห็นตัว " .. p.DisplayName .. " ให้มาอยู่ใกล้กันก่อน"; return false end
            F.native(false, false); say("ไปหา " .. p.DisplayName)
            local _, _, r0 = char(); if not r0 then return false end
            if (r0.Position - at().Position).Magnitude > 14 and not Mv.goGround(at().Position + V3(0, 0, 6), 2) then return true end
            Mv.release()
            local r, err = TR.ask("Request", { UserId = p.UserId })
            if not r or r.ok == false then TR.fail(tostring(r and r.message or err)); return true end
            say("รอ " .. p.DisplayName .. " กดรับ")
        end
        local stop = os.clock() + (give and 31 or 5)
        while X.alive and Cfg.trade and not TR.with(p) and os.clock() < stop do task.wait(0.2) end
        if not Cfg.trade then return true end
        if not TR.with(p) then TR.fail(p.DisplayName .. " ไม่ได้กดรับ"); return true end
    else F.native(false, false); Mv.release() end
    local ok, why = TR.deal(p, give)
    I.closeMenu()
    if ok then TR.fails = 0; TR.wait = os.clock() + 1.5; TR.stay = give; TR.note = "เทรดกับ " .. p.DisplayName .. " สำเร็จ"; log(TR.note, "gold"); notify("เทรดสำเร็จ", p.DisplayName, "gold")
    elseif Cfg.trade then TR.fail(tostring(why or "ถูกยกเลิก")) end
    return true
end
X.TR = TR
Cfg.trade = false -- เปิดสคริปต์ใหม่ต้องกดเปิดเทรดเองทุกครั้ง กันส่งของโดยไม่ตั้งใจ
X.hook.trade = function(v) TR.wait, TR.fails, TR.bad = 0, 0, {}; if v then TR.sent, TR.paid, TR.note = 0, nil, ""; if not X.manual then X.epoch += 1 end end end
on(Sv.RunService.Heartbeat, function() -- คนที่เลือกขอเทรดมา: หยุดตีก่อน คำขออยู่ได้แค่ 30 วิ
    local till = Cfg.trade and not X.manual and tonumber(LP:GetAttribute("TradeInviteUntil")) or 0
    if till == TR.till or till <= now() then return end
    local p = TR.who(); if p and LP:GetAttribute("TradeInviteFrom") == p.UserId then TR.till = till; TR.wait = 0; X.epoch += 1 end
end)
---------------------------------------------------------------- ไปโลกถัดไป: เข้าหอคอย -> ล้มบอสเฝ้าประตู -> เปิดประตูโลก -> ข้ามไป
---------------------------------------------------------------- ไก่ตัน: โค้ด -> เผ่า -> เลเวล+ของ -> บอส -> โลกถัดไป
local K = { skip = {} }
local BLANK = { FindFirstChild = function() return nil end } -- ของที่ยังไม่มีจริง ใช้คิดคะแนนล่วงหน้า
function K.codes(new) -- ใส่โค้ดครบแล้วหรือยัง (ตัวใหม่ใส่ใหม่เสมอ)
    if new then return K.codedNew == true end
    local f = D("RedeemedCodes")
    return K.coded == true or (os.time() - Cfg.coded < 6 * 3600 and f ~= nil and #f:GetChildren() > 0)
end
function K.raceOk() local rar, nm = T.rarity(SPIN.spinRace, DV("", "Race")); return (RANK[rar] or 0) >= (RANK[Cfg.spinRaceMin] or 5), nm, rar end
function K.first(new) -- ใส่โค้ด (การสุ่มอยู่ที่หน้าแต่งตัวละคร ดู L.step) คืน true = ยังทำอยู่
    if not K.codes(new) then
        say("ไก่ตัน 1/5 • ใส่โค้ดทั้งหมด"); F.native(false, false)
        T.redeemAll(function() return Cfg.kaitun end)
        if Cfg.kaitun then K.coded = true; if new then K.codedNew = true end; Cfg.coded = os.time(); Store.dirty = true end
        return true
    end
    return false
end
function K.lack(b) -- ยังขาดอะไรก่อนไปตีบอสตัวนี้
    local out = {}
    if level() < b.lv - Cfg.kaiGap then table.insert(out, "เลเวล " .. b.lv - Cfg.kaiGap) end
    if level() >= b.lv + 5 then return out end -- เลเวลเกินมามากพอแล้ว ไม่ต้องรอของ (กันค้างเพราะดวงดรอปไม่ดี)
    if DV("", "Equipment", "Armor") == "" then table.insert(out, "เกราะ") end
    local acc = false; for _, v in D("Equipment", "Accessories") and D("Equipment", "Accessories"):GetChildren() or {} do if v:IsA("StringValue") and v.Value ~= "" then acc = true end end
    if not acc then table.insert(out, "เครื่องประดับ") end
    local w = U.weapon(); local need = w and math.min(3, U.goal(w)) or 3
    if not w then table.insert(out, "อาวุธ") elseif Cfg.upgrade and w.ok and w.lv < need then table.insert(out, ("ตีบวกอาวุธ +%d/+%d"):format(w.lv, need)) end
    return out
end
function K.ready(b) return #K.lack(b) == 0 end
function K.want() -- ของที่คราฟแล้วดีขึ้นจริง และหาวัตถุดิบ/ซื้อได้ครบตอนนี้
    local R = G.mod("Data.Recipes"); if not R then return nil end
    local lv, cash = level(), marks()
    local w, a = I.best("Weapons", I.scoreWeapon)[1], I.best("Armors", I.scoreArmor)[1]
    local slots, n = {}, 0; for _, c in I.best("Accessories", I.scoreAcc) do local s = c.d.Slot or c.id; if not slots[s] then slots[s] = true; n += 1 end end
    local _, _, cur = I.item(DV("", "Equipment", "Weapon"))
    local best
    for _, r in U.recipes() do
        local _, _, d = I.item(r.id)
        local here = U.here(r.id)
        if d and here and (d.LevelRequirement or 1) <= lv and (K.skip[r.id] or 0) < os.clock() then
            local p, s = 0, 0
            if r.r.Category == "Armors" then s = I.scoreArmor(d, BLANK); p = not a and 3 or s > a.s * 1.25 and 2 or 0
            elseif r.r.Category == "Weapons" and not d.Projectile and not Cfg.keepWeapon and not (Cfg.equipClass and cur and cur.Class ~= d.Class) then s = I.scoreWeapon(d, BLANK); p = s > (w and w.s or 0) * 1.25 and 2 or 0
            elseif r.r.Category == "Accessories" and n < 2 and not slots[d.Slot or r.id] then s = I.scoreAcc(d); p = n == 0 and 2.5 or 1 end
            if p > 0 and (not best or p > best.p or p == best.p and s > best.s) then
                local _, miss, cost = U.lack(r.id, true)
                if miss and #miss == 0 and cost <= cash * 0.8 then best = { id = r.id, name = r.name, p = p, s = s } end
            end
        end
    end
    return best
end
function K.gear()
    local b = K.want(); if not b then return false end
    local epoch = X.epoch
    for _ = 1, 4 do -- ไปทีเดียวทำให้ครบทุกชิ้น ไม่ต้องบินไปกลับหลายรอบ
        K.skip[b.id] = os.clock() + 300
        say("ไก่ตัน • คราฟ " .. b.name)
        U.craft(b.id); task.wait(0.6)
        b = X.alive and Cfg.kaitun and X.epoch == epoch and K.want(); if not b then break end
    end
    I.next.equip = 0; I.next.gear = os.clock() + (Cfg.moveMode == "วาร์ปทันที" and 20 or 120)
    return true
end
function K.text()
    if not Cfg.kaitun then return "โค้ด → สุ่มเผ่า → เก็บเลเวล+ของ → บอส → โลกถัดไป" end
    if not D("Progression") then return "รอเข้าเกม" end
    local ok, nm, rar = K.raceOk()
    local s = ("เผ่า %s (%s)%s"):format(tostring(nm), tostring(rar), ok and "" or " • เหลือสุ่ม " .. T.rolls(SPIN.spinRace))
    if not K.codes() then return "ขั้น 1/5 ใส่โค้ด\n" .. s end
    if LP:GetAttribute("InCreator") == true and T.next() then return "ขั้น 2/5 สุ่มก่อนเข้าเกม\n" .. s end
    if not ok and T.short("spinRace") then s ..= " (สุ่มต่อที่ล็อบบี้)" end
    local nxt, ready
    for _, b in W.bosses() do
        if not b.shut and not (b.lv <= level() - 10) then if K.ready(b) then ready = b elseif not nxt then nxt = b end end
    end
    return (ready and "ขั้น 4/5 ฟาร์ม + ตีบอสที่พร้อมแล้ว" or "ขั้น 3/5 เก็บเลเวล + หาของ") .. "\n" .. s .. (B.focus() and "\nเน้นบอส (เลเวล " .. Cfg.bossFocusLv .. "+)" .. (X.Tw.on() and " • หอคอย: " .. (X.Tw.why() or "กำลังไป") or "") or Cfg.quest and Cfg.questFirst and Cfg.boss and "\n" .. (Q.boss > 0 and ("รอบนี้: คิวบอส เหลือ %d ตัว"):format(Q.boss) or ("รอบนี้: เควส %d/%d แล้วไปบอส"):format(Q.done, Cfg.questRound)) or "") .. (nxt and ("\nบอสถัดไป %s ยังขาด: %s"):format(nxt.name, table.concat(K.lack(nxt), ", ")) or "")
end
X.K = K
local N = { wait = 0, fails = 0, note = "" }
N.NEED = { 38, 98 } -- เลเวลที่ไปแล้วตีมอนโลกใหม่ไหว
N.DOOR = { { "EnterRootHalls", V3(2555, 130, 1444), "TowerGate", V3(2560, 66, 1400) }, { "EnterSanctuary", V3(676.8, 95, -3453), "F2_B2", V3(672, 54, -3440) } }
function N.info() -- อ่านจากตารางของเกม: ประตูของชั้นนี้ เปิดไปไหน ต้องล้มใคร
    local M = G.mod("Data.Beacons"); if not M or type(M.List) ~= "table" then return nil end
    local f = floorNo()
    for id, d in M.List do
        local to = type(d) == "table" and d.Gate and d.World == "Floor" .. f and M.Worlds and M.Worlds[d.Unlocks]
        if to and not to.ComingSoon then return { gate = id, to = d.Unlocks, name = to.Name, sub = to.Subtitle, boss = d.RequiresBoss, floor = f, need = N.NEED[f] or 999 } end
    end
end
function N.open(i) return DV(false, "Travel", "Worlds", i.to) == true or DV(false, "Travel", "Beacons", i.gate) == true end
function N.beat(t) return DV(false, "Defeated", t) == true end -- เกมจดไว้แล้วว่าเราเคยล้มตัวนี้
function N.key() -- บอสที่ต้องล้มก่อนหอคอยถึงจะเปิด (เกมบอกในบันทึกอัปเดต) nil = ผ่านแล้ว
    if N.inside() then return nil end
    if floorNo() == 2 then -- โลก 2: ประตูหอคอยอยู่ในทะเลน้ำแข็ง
        if not W.iceOpen() then for _, b in W.bosses() do if b.t == "RimefangAlpha" then return b end end end
        return nil
    end
    if floorNo() ~= 1 then return nil end
    for t in N_KEY do
        local q = D("Index", "MobsDefeated", t); local seen = F.slain[t] or q and q:IsA("ValueBase") and q.Value ~= false and q.Value ~= 0
        if not N.beat(t) and (N.shut or not seen) then for _, b in W.bosses() do if b.t == t then return b end end end
    end
    return nil
end
function N.what() return floorNo() == 2 and "ทะเลน้ำแข็ง" or "หอคอย" end
function N.pass() -- true = ไปหอคอยได้เลย | false = เพิ่งไปจัดการบอสที่ต้องล้มก่อน
    local k = N.key(); if not (k and k.alive) or (B.skip[k.key] or 0) > os.clock() or B.weak(k.t) then return true end
    log("ไปล้ม " .. k.name .. " ก่อน " .. N.what() .. "ถึงจะเปิดให้เข้า")
    if Q.forBoss(k) then B.run(k) end
    return false
end
function N.canEnter() return floorNo() ~= 1 or N.inside() or (N.noDoor or 0) < os.clock() and not (N.shut and N.key()) end
function N.flag() return LP:GetAttribute(floorNo() == 2 and "InSanctuary" or "InDungeon") ~= nil end -- เกมใช้ชื่อสถานะคนละชื่อในแต่ละโลก
function N.boss(i) -- บอสเฝ้าประตู (หอคอยมีหลายห้องก๊อปปี้ เอาห้องที่เราอยู่)
    local _, _, r = char(); local best, bd = nil, math.huge
    local out = not N.flag() -- ยังอยู่ข้างนอก: ขอแค่มีห้องไหนสักห้องที่บอสเกิดอยู่
    for _, b in W.bosses() do if b.t == i.boss then local d = r and (b.pos - r.Position).Magnitude or 0; local s = d + (out and not b.alive and 1e6 or 0); if s < bd then best, bd = b, s end end end
    return best, best and r and (best.pos - r.Position).Magnitude or bd
end
function N.inside() -- อยู่ในหอคอยจริงไหม (ดูทั้งสถานะและตำแหน่ง)
    if not N.flag() then return false end
    if floorNo() == 2 then return true end
    local i = N.info(); local _, _, r = char(); if not r then return false end
    if floorNo() == 1 then return r.Position.Z < -5000 end
    local b, d = nil, nil; if i then b, d = N.boss(i) end
    return b == nil or d < 2500
end
function N.fail(why)
    N.fails += 1; N.wait = os.clock() + math.min(600, 120 * N.fails); N.note = why
    log("ไปโลกถัดไปไม่สำเร็จ: " .. why, "bad")
    if N.fails == 4 then notify("ยังไปโลกถัดไปไม่ได้", why .. " • จะลองใหม่ทุก 10 นาที", "bad") end -- ไม่ปิดสวิตช์เอง เดี๋ยวเลเวลขึ้นก็ไปได้
    return true
end
function N.halt(why) -- จบกลางทาง: โดนสั่งหยุดเฉยๆ ไม่นับว่าพลาด แต่ตาย/ติดปัญหานับ
    if why == nil and char() then return true end
    return N.fail(why or "ตายระหว่างทาง")
end
function N.prompt(name)
    local _, _, r = char(); local best, bp, bd = nil, nil, math.huge
    for _, root in { workspace:FindFirstChild("TowerGrounds") or false, workspace } do
        for _, o in root and root:GetDescendants() or {} do
            if o.Name == name and o:IsA("ProximityPrompt") and o.Parent then
                local q = o.Parent; local p = q:IsA("Attachment") and q.WorldPosition or q:IsA("BasePart") and q.Position or q:IsA("Model") and q:GetPivot().Position or nil
                local d = p and r and (p - r.Position).Magnitude or math.huge
                if d < bd then best, bp, bd = o, p, d end
            end
        end
        if best then break end
    end
    return best, bp
end
function N.stand(pr, at) -- ไปยืนหน้าประตูในระยะกด
    local reach = math.max(3, math.min(6, (tonumber(pr.MaxActivationDistance) or 10) * 0.6))
    local _, _, r = char(); if not r then return false end
    local out = (r.Position - at) * V3(1, 0, 1); out = out.Magnitude > 0.5 and out.Unit or V3(0, 0, -1)
    if not Mv.go(at + out * reach, 1) then return false end
    local g = Mv.ground(at + out * reach, 30); if g and math.abs(g.Y + 3.5 - at.Y) < 7 then Mv.hold = CFrame.lookAt(g + V3(0, 3.5, 0), V3(at.X, g.Y + 3.5, at.Z)) end
    return true
end
function N.press(pr, there) -- กดค้างแบบเดียวกับปุ่มในเกม คืน true เมื่อเกมย้ายเราแล้ว | nil = ตาย
    for try = 1, 3 do
        if try == 3 and type(fireproximityprompt) == "function" then pcall(fireproximityprompt, pr)
        else pcall(function() pr:InputHoldBegin() end); task.wait((tonumber(pr.HoldDuration) or 0) + 0.25); pcall(function() pr:InputHoldEnd() end) end
        local keep = Mv.hold; Mv.hold = nil -- ปล่อยตัวให้เกมย้ายเรา
        local t = os.clock() + 7
        while X.alive and os.clock() < t and not there() do task.wait(0.1) end
        if there() then return true end
        if not char() then return nil end
        Mv.hold = keep
    end
    return false
end
do local ev = RS:FindFirstChild("DungeonNotice"); if ev and ev:IsA("RemoteEvent") then on(ev.OnClientEvent, function(s) if type(s) == "string" then N.heard, N.heardAt = s:sub(1, 120), os.clock() end end) end end -- ข้อความจากเกมเรื่องหอคอย
function N.enter() -- เข้าหอคอยทางประตูปกติ (กดค้างแบบเดียวกับปุ่มในเกม) คืน true | false, เหตุผล (nil = โดนสั่งหยุด)
    if N.inside() then return true end
    local D_ = N.DOOR[floorNo()]; if not D_ then return false, "ชั้นนี้ไม่มีหอคอย" end
    if W.shut(D_[2]) then return false, "ต้องล้ม Rimefang Alpha ก่อน ทะเลน้ำแข็งถึงจะเปิด" end
    say("ไปหน้าหอคอย"); F.native(false, false)
    if not Mv.go(D_[2], 4) then return false end
    for _, b in W.beacons() do -- เปิดบีคอนหน้าหอคอยก่อน ตายแล้วจะได้เกิดใกล้ๆ
        local old = B.spawnId(); local mv = Cfg.bossSpawn and old ~= b.id and (B.noSpawn[b.id] or 0) < os.clock() -- เปิดแล้วก็ต้องกดซ้ำ จุดเกิดถึงจะย้ายมา
        if b.id == D_[3] and (not b.open or mv) then
            local ok = B.setSpawn(b); if ok == nil then return false end
            if not b.open then log("เปิดบีคอน " .. b.name, "ok") end
            if ok and mv then if Cfg.homeSpawn == "" then Cfg.homeSpawn = old elseif Cfg.homeSpawn == b.id then Cfg.homeSpawn = "" end; Store.dirty = true; B.homeTry = 0; log("ตั้งจุดเกิดที่ " .. b.name, "ok")
            elseif not ok then B.noSpawn[b.id] = os.clock() + 600 end
            if not Mv.go(D_[2], 4) then return false end
        end
    end
    local pr, at; local stop = os.clock() + 8
    repeat pr, at = N.prompt(D_[1]); if not pr then task.wait(0.5) end until pr or os.clock() > stop or not X.alive
    if not pr then return false, "หาประตูหอคอยไม่เจอ" end
    if not N.stand(pr, at) then return false end
    say("กำลังเปิดประตูหอคอย"); task.wait(0.5)
    local was, t0 = LP:GetAttribute("PortalArrived"), os.clock()
    local ok = N.press(pr, function() return N.inside() or LP:GetAttribute("PortalArrived") ~= was end)
    if ok == nil then return false end
    if not ok then
        N.noDoor = os.clock() + 300
        if floorNo() == 1 then N.shut = true end
        local k = N.key()
        return false, "เกมไม่ให้เข้าหอคอย" .. (k and " ต้องล้ม " .. k.name .. " ก่อน" or "") .. ((N.heardAt or -1) >= t0 and " (เกมบอก: " .. N.heard .. ")" or "")
    end
    N.shut, N.noDoor, N.at = nil, nil, os.clock(); N.foot = nil
    local t = os.clock() + 10; while X.alive and os.clock() < t and not N.inside() do task.wait(0.1) end
    task.wait(1.5)
    if not N.inside() then return false, "เข้าหอคอยไม่สำเร็จ" end
    local _, _, me = char(); N.foot = me and me.Position -- จุดที่เกมพามาส่ง ประตูออกอยู่แถวนี้
    return true
end
function N.leave() -- ออกจากหอคอยทางประตูที่เข้ามา คืน true = อยู่ข้างนอกแล้ว
    if not N.inside() then return true end
    if floorNo() > 2 then return true end
    local _, _, r = char(); if not r then return false end
    say("ออกจากหอคอย"); F.native(false, false)
    local name, ice = floorNo() == 1 and "LeaveRootHalls" or "LeaveSanctuary", floorNo() == 2
    if not (ice and N.prompt(name)) and not (ice and not N.foot) and not Mv.go(ice and N.foot or V3(N.base(r.Position), 606, -6012), 4) then return false end
    local pr, at; local stop = os.clock() + 6
    repeat pr, at = N.prompt(name); if not pr then task.wait(0.4) end until pr or os.clock() > stop or not X.alive
    if not pr or not N.stand(pr, at) then return char() ~= nil and not pr end -- หาประตูไม่เจอ: บินออกไปตรงๆ แทน
    task.wait(0.4)
    local ok = N.press(pr, function() return not N.inside() end); if ok then task.wait(1) end
    return ok ~= nil
end
function N.base(p) return math.floor((p.X - 200) / 1500 + 0.5) * 1500 end -- หอคอยมีหลายห้องก๊อปปี้ ห่างกัน 1500
function N.cross(p) -- จุดหมายอยู่คนละฝั่งประตูหอคอยกับเรา: เข้า/ออกทางประตูก่อน คืน false = ยังไปไม่ได้
    if floorNo() == 2 and N.inside() and not W.deep(p) then return N.leave() end
    if floorNo() ~= 1 then return true end
    local deep = p.Z < -5000
    if deep == N.inside() then return true end
    if not deep then return N.leave() end
    if not N.pass() then return false end
    local ok, why = N.enter(); if not ok and why then N.noDoor = os.clock() + 300; F.as = nil; log(why, "bad") end
    return ok
end
function N.gate(i) -- หาตัวประตูโลก (โหลดมาเมื่อเข้าใกล้)
    local best, bd = nil, math.huge; local _, _, r = char(); if not r then return nil end
    local list = {}; pcall(function() list = game:GetService("CollectionService"):GetTagged("GateBeacon") end)
    local f = workspace:FindFirstChild("Beacons"); f = f and f:FindFirstChild(i.gate); if f then table.insert(list, f) end
    for _, m in list do
        if m:IsDescendantOf(workspace) and (m:GetAttribute("BeaconId") or m.Name) == i.gate then
            local p = (m:IsA("Model") and m.PrimaryPart and m.PrimaryPart.Position) or m:GetPivot().Position; local d = (p - r.Position).Magnitude
            if p.Magnitude > 1 and d < bd then best, bd = p, d end
        end
    end
    return best, bd
end
function N.unlock(i, b) -- ไปที่ประตูโลกหลังห้องบอสแล้วเปิด
    say("ไปเปิดประตูโลก"); F.native(false, false)
    local p = N.gate(i)
    for _, o in floorNo() == 1 and { V3(0, 8, -255), V3(0, 12, 0), V3(0, 60, 0) } or { V3(0, 12, 0), V3(0, 60, 0), V3(90, 20, 0), V3(-90, 20, 0), V3(0, 20, 90), V3(0, 20, -90) } do
        if p or not b then break end
        if not Mv.go(b.pos + o, 3) then return false end
        local stop = os.clock() + 5; repeat p = N.gate(i); if not p then task.wait(0.3) end until p or os.clock() > stop or not X.alive
    end
    if not p then return false, "หาประตูโลกไม่เจอ" end
    if not Mv.goGround(p + V3(0, 0, 9), 3) then return false end
    task.wait(0.8)
    local r, err = G.req("Beacons", { Action = "Attune", Id = i.gate }, 15)
    if not (r and r.ok) then return false, "เปิดประตูโลกไม่ได้: " .. tostring(r and r.message or err) end
    log("เปิดประตูโลกแล้ว ไป " .. i.name .. " ได้แล้ว", "gold"); notify("เปิดประตูโลกแล้ว", i.name, "gold")
    local stop = os.clock() + math.min(40, (tonumber(r.scene) or 1) + 2) -- รอฉากในเกมจบ
    while X.alive and os.clock() < stop do task.wait(0.2) end
    local t = os.clock() + 20; while X.alive and gameBusy() and os.clock() < t do task.wait(0.2) end
    return true
end
function N.travel(i)
    local p, d = N.gate(i)
    if (not p or d > 400) and N.inside() then if not N.leave() then return false end; p = nil end -- ค้างอยู่ในหอคอยไกลจากประตูโลก: ออกทางประตูก่อน
    if not p or d > 400 then -- ไม่ได้อยู่ที่ประตู: ใช้บีคอนที่เปิดแล้วอันใกล้สุดแทน
        local _, _, r = char(); if not r then return false end
        p, d = nil, math.huge
        for _, b in W.beacons() do local q = (b.pos - r.Position).Magnitude; if b.open and not W.shut(b.pos) and q < d then p, d = b.pos, q end end
    end
    if not p then return false, "ไม่เจอบีคอนที่เปิดแล้ว" end
    F.native(false, false); say("ไปบีคอนเพื่อข้ามไป " .. i.name)
    if not Mv.goGround(p + V3(0, 0, 9), 3) then return false end
    local epoch, stop = X.epoch, os.clock() + 100
    while X.alive do -- เกมไม่ให้ไปตอนติดสถานะต่อสู้หรือยังติดเวลา
        local left = math.max((tonumber(LP:GetAttribute("CombatUntil")) or 0) - now(), (tonumber(LP:GetAttribute("FloorTravelReadyAt")) or 0) - now())
        if X.epoch ~= epoch or not char() then return false end
        if left <= 0 then break end
        if os.clock() > stop then return false, "ติดสถานะต่อสู้นานเกินไป" end
        say(("รอไป %s อีก %d วิ"):format(i.name, math.ceil(left))); task.wait(0.3)
    end
    task.wait(0.6); Store.save()
    local r, err = G.req("Beacons", { Action = "Floor", Id = i.to }, 20)
    if not (r and r.ok) then return false, "ข้ามไปไม่ได้: " .. tostring(r and r.message or err) end
    H.queue()
    Cfg.homeSpawn = "" -- จุดเกิดเดิมเป็นของโลกเก่า (มอน/บอสที่เลือกไว้เก็บแยกตามโลก สลับให้ตอนเริ่มสคริปต์ในโลกใหม่)
    Store.save(); N.fails = 0; N.wait = os.clock() + 60
    log("กำลังข้ามไป " .. i.name, "gold"); notify("กำลังไป " .. i.name, "รอโหลดสักครู่", "gold"); say("กำลังข้ามไป " .. i.name)
    local t = os.clock() + 45; while X.alive and os.clock() < t do task.wait(0.5) end
    return false, "เกมรับแล้วแต่ไม่ย้ายให้"
end
function N.why() -- ทำไมยังไม่ไปโลกถัดไป (nil = ไปได้เลย)
    if not Cfg.nextWorld then return "ปิดสวิตช์ไว้ (หน้าเดินทาง)" end
    local i = N.info(); if not i then return "อยู่โลกสุดท้ายแล้ว" end
    if level() < i.need and not (N.open(i) and i.floor == 1) then return "รอเลเวล " .. i.need end
    if os.clock() < N.wait then return (N.note ~= "" and N.note .. " • " or "") .. "ลองใหม่ใน " .. clock(N.wait - os.clock()) end
    if N.open(i) then return nil end -- ประตูเปิดแล้ว ไปได้เลย ไม่ต้องสู้ ไม่ต้องรอเลเวล
    local k = N.key() -- หอคอยยังไม่เปิดให้เข้า ต้องล้มตัวนี้ก่อน
    if k and B.weak(k.t) then return "ยังตี " .. k.name .. " ไม่ไหว (ต้องล้มก่อน " .. N.what() .. "ถึงจะเปิด)" end
    if k and not k.alive and (N.shut or floorNo() == 2) then return "รอ " .. k.name .. " เกิด" .. (k.left and " " .. clock(k.left) or "") .. " (ต้องล้มก่อน " .. N.what() .. "ถึงจะเปิด)" end
    if N.beat(i.boss) then return nil end -- เคยล้มแล้ว เหลือแค่ไปเปิดประตูโลก
    if B.weak(i.boss) then return "ยังตี " .. W.name(i.boss) .. " ไม่ไหว พักก่อน" end
    local b = N.boss(i) or { t = i.boss, lv = W.lv(i.boss), name = W.name(i.boss), alive = true } -- รายชื่อบอสในหอคอยอาจยังไม่โหลดจนกว่าจะเข้าไป
    if Cfg.kaitun and level() < i.need + 2 and not K.ready(b) then return "ขาด " .. table.concat(K.lack(b), ", ") end -- เลเวลเกินมา 2 แล้วไปเลย ไม่รอของ
    if not b.alive and not F.slain[i.boss] and (N.inside() or (b.left or 0) > 0) then return "รอ " .. b.name .. " เกิด" .. (b.left and " " .. clock(b.left) or "") end
    return nil
end
function N.ready() return N.why() == nil end
function N.heal() -- เลือดไม่เต็มอย่าเพิ่งลงไปหาบอส พักตรงทางเข้าก่อน (ไม่ฟื้นหรือโดนตี = ไม่รอ)
    local epoch, stop = X.epoch, os.clock() + 60
    local _, h = char(); if not h or h.Health >= h.MaxHealth * 0.8 then return h ~= nil end
    local best, at = h.Health, os.clock(); F.native(false, false)
    while X.alive and os.clock() < stop do
        _, h = char(); if not h or X.epoch ~= epoch then return false end
        if h.Health >= h.MaxHealth * 0.95 or h.Health < best - h.MaxHealth * 0.05 or os.clock() - at > 12 then break end
        if h.Health > best + 0.5 then best, at = h.Health, os.clock() end
        say(("พักเลือดก่อนลงไปหาบอส %d%%"):format(h.Health / h.MaxHealth * 100)); task.wait(0.25)
    end
    return true
end
function N.step() -- ทำต่อเนื่องจนข้ามโลก หรือจนติดอะไรสักอย่าง
    local i = N.info(); if not i then return N.fail("ไม่มีโลกถัดไปแล้ว") end
    N.note = ""
    if not N.open(i) then
        if not N.pass() then return true end
        local ok, why = N.enter()
        if not ok then return N.halt(why) end
        if floorNo() == 2 then -- หอคอยน้ำแข็ง: ไต่ขึ้นทีละชั้น บอสกับประตูโลกอยู่บนยอด
            local beat = N.beat(i.boss)
            local s, w = X.Sc.climb(beat and {} or { [i.boss] = true }, beat)
            if s == "stop" then return true end
            if s == "dead" then return X.Sc.wait <= os.clock() or N.fail("ตายระหว่างขึ้นหอคอย") end
            if s ~= "win" then return N.fail(w or "ขึ้นหอคอยไม่สำเร็จ") end
            ok, why = X.Sc.open(i); if not ok then return N.halt(why) end
            ok, why = N.travel(i); return N.halt(why)
        end
        local b, _, _, r = N.boss(i), char(); if not r then return N.halt() end
        if not b and floorNo() == 1 then b = { key = i.boss, t = i.boss, lv = W.lv(i.boss), name = W.name(i.boss), alive = true, dungeon = true, pos = V3(N.base(r.Position) + 192, 197.5, -6450) } end
        if b and not b.alive and not N.beat(i.boss) and not F.slain[i.boss] then -- เข้ามาแล้วบอสยังไม่เกิด อย่าไปกดประตูที่ยังล็อกอยู่
            local t = os.clock() + 5; repeat task.wait(0.5); b = N.boss(i) or b until b.alive or os.clock() > t or not X.alive
            if not b.alive then return N.halt("รอ " .. b.name .. " เกิด") end
        end
        if b and b.alive and not N.beat(i.boss) then
            if not N.heal() then return N.halt() end
            local n, t0 = F.bossKills, os.clock()
            log("ไปสู้ " .. b.name .. " เพื่อเปิดทางไป " .. i.name)
            B.run(b, true)
            if F.bossKills == n then
                if not char() then
                    local p = F.prog[b.t] -- ได้สู้จริงรอบนี้ค่อยกลับไปต่อ (สู้ไม่ไหวจะเลิกเองด้วยระบบข้ามบอส) ตายก่อนถึงตัวนับว่าพลาด
                    if (Cfg.kaitun and not F.rests() or F.canRevive(b.t)) and p and p.seen > t0 then log("ตายระหว่างสู้ " .. b.name .. " เกิดใหม่แล้วกลับไปตีต่อ"); return true end
                    return N.fail("ตายระหว่างสู้ " .. b.name)
                end
                if B.weak(b.t) then return N.fail("ยังตี " .. b.name .. " ไม่ไหว") end
                if (B.skip[b.key] or 0) > os.clock() then return N.fail("เข้าไม่ถึง " .. b.name) end
                return true
            end
            local t = os.clock() + 5; repeat task.wait(0.5) until N.beat(i.boss) or os.clock() > t or not X.alive -- รอเกมจดว่าล้มแล้ว
        end
        ok, why = N.unlock(i, b)
        if not ok then return N.halt(why) end
    end
    local _, why = N.travel(i)
    return N.halt(why)
end
X.N = N
X.hook.nextWorld = function() N.wait, N.fails, N.note = 0, 0, "" end
function N.text()
    local i = N.info(); if not i then return "อยู่โลกสุดท้ายที่เกมเปิดแล้ว" end
    local b = N.boss(i)
    local s = N.open(i) and "เปิดประตูแล้ว ข้ามได้เลย ไม่ต้องสู้" or N.beat(i.boss) and "ล้มบอสแล้ว เหลือไปเปิดประตูโลก ไม่ต้องสู้ซ้ำ" or ("ต้องล้ม " .. W.name(i.boss) .. " (Lv." .. W.lv(i.boss) .. ") ในหอคอยก่อน" .. (b and not b.alive and b.left and " • เกิดใน " .. clock(b.left) or ""))
    return ("ถัดไป: %s • ไปเองเมื่อเลเวล %d (ตอนนี้ %d)\n%s%s"):format(i.name, i.need, level(), s .. (floorNo() == 2 and not W.iceOpen() and "\nทะเลน้ำแข็งยังปิด: ล้ม Rimefang Alpha (Lv." .. W.lv("RimefangAlpha") .. ") ก่อน" or ""), N.note ~= "" and "\nรอบล่าสุด: " .. N.note or "")
end
---------------------------------------------------------------- บอสในหอคอย (มอนข้างในไม่โหลดจนกว่าจะเข้าไป เลยต้องเข้าแล้วเดินดูทีละห้อง)
local Tw = { wait = 0, went = {}, got = {}, deaths = 0, empty = 0, KIND = W.ELITE, LAST = "Bramwell" }
X.Tw = Tw
function Tw.on() return Cfg.boss and Cfg.tower and not Cfg.nextWorld and X.here("tower") and level() >= 38 and next(Cfg.bosses) == nil end
function Tw.why() -- nil = ไปได้เลย
    if not Tw.on() then return "ปิดอยู่" end
    if os.clock() < Tw.wait then return "รอบหน้าอีก " .. clock(Tw.wait - os.clock()) end
    local k = N.key(); if k and not k.alive and N.shut then return "ต้องล้ม " .. k.name .. " ก่อน" end
    return nil
end
function Tw.ready() return Tw.why() == nil end
function Tw.points(at) -- ทุกห้องในหอคอยก๊อปปี้ที่เราอยู่
    local x0, out = N.base(at), {}
    local function add(p)
        if p.Z > -5000 or p.Y < 100 or math.abs(p.X - x0 - 200) > 740 then return end
        for _, q in out do if (q - p).Magnitude < 40 then return end end
        table.insert(out, p)
    end
    local dg, near, nd = workspace:FindFirstChild("Dungeons"), nil, math.huge
    for _, c in dg and dg:GetChildren() or {} do if c:IsA("Model") then local d = (c:GetPivot().Position - at).Magnitude; if d < nd then near, nd = c, d end end end
    for _, n in { "Maze", "MossGallery" } do
        local f = near and near:FindFirstChild(n)
        for _, m in f and f:GetChildren() or {} do
            local k = m:GetAttribute("Kind"); if m:IsA("Model") and (k == "Hall" or k == "Room") then add((m:GetPivot() * CFrame.new(0, 6, -24)).Position) end
        end
    end
    local q = RS:FindFirstChild("QuestAreas")
    for _, t in q and q:GetChildren() or {} do for _, v in t:GetChildren() do if v:IsA("Vector3Value") and v.Name:find("^RootHalls") then add(v.Value + V3(0, 6, 0)) end end end
    for _, p in { V3(0, 366, -6076), V3(96, 366, -6172) } do add(p + V3(x0, 0, 0)) end
    return out, V3(x0 + 192, 209, -6450)
end
function Tw.find(last) -- บอส/ตัวใหญ่ที่เห็นอยู่ตอนนี้ (Bramwell อยู่ห้องล่างสุด ไว้ตัวสุดท้าย)
    local _, _, r = char(); if not r then return nil end
    local best, bd = nil, math.huge
    for _, e in W.scan() do
        local p = e.r.Position
        if (Tw.KIND[e.t] or W.isBoss(e.t)) and p.Z < -5000 and p.Y > 100 and N.base(p) == N.base(r.Position) and (last or e.t ~= Tw.LAST)
            and (Tw.got[e.t] or 0) < 3 and e.h.Health > 0 and (F.skip[e.m] or 0) < os.clock() and not B.weak(e.t) then -- ตัวที่เกิดไวตีไม่เกิน 3 ต่อรอบ จะได้ไปห้องอื่น
            local d = (p - r.Position).Magnitude; if d < bd then best, bd = e, d end
        end
    end
    return best
end
function Tw.over(gap, why) Tw.wait = os.clock() + gap; table.clear(Tw.went); table.clear(Tw.got); Tw.from = nil; if why then log(why, "gold") end end
function Tw.run() -- เดินทั่วหอคอยหนึ่งรอบ ตีบอสทุกตัวที่เจอ
    if not N.pass() then return true end
    local epoch = X.epoch
    local ok, why = N.enter()
    if not ok then if why then Tw.over(300); log("เข้าหอคอยไม่ได้: " .. why, "bad") end return true end
    Tw.from = Tw.from or F.bossKills
    local _, _, r = char(); if not r then return true end
    local pts, hollow = Tw.points(r.Position)
    local function sweep(last) -- true = ตีหมดแล้วไปต่อได้
        local e = Tw.find(last)
        while e do
            local n = F.bossKills; say("เจอ " .. W.name(e.t) .. " ในหอคอย")
            B.done(F.fight(e, true), e, { key = "tower_" .. e.t, t = e.t, name = W.name(e.t) })
            if F.bossKills > n then Tw.deaths = 0; Tw.got[e.t] = (Tw.got[e.t] or 0) + 1 end
            if not char() then
                Tw.deaths += 1; if Tw.deaths >= 5 then Tw.deaths = 0; Tw.over(900, "ตายในหอคอย 5 รอบติด พักไปทำอย่างอื่นก่อน 15 นาที") end
                return false
            end
            if not X.alive or X.epoch ~= epoch or not Tw.on() or N.ready() then return false end
            e = Tw.find(last)
        end
        return true
    end
    while #pts > 0 do -- จากชั้นบนลงล่าง ห้องใกล้สุดก่อน
        if not sweep() then return true end
        local _, _, me = char(); if not me then return true end
        local top = 0; for _, p in pts do top = math.max(top, p.Y) end
        local bi, bd = 1, math.huge
        for i, p in pts do local d = (p - me.Position).Magnitude; if p.Y > top - 60 and d < bd then bi, bd = i, d end end
        local p = table.remove(pts, bi); local k = tostring(p)
        if os.clock() - (Tw.went[k] or -999) > 300 and (p - hollow).Magnitude > 60 then -- ตายแล้วกลับมาไม่ต้องเริ่มดูใหม่ทุกห้อง
            say("ตรวจห้องในหอคอย • เหลือ " .. #pts + 1); F.native(false, false)
            if not Mv.go(p, 4) then return true end
            local t = os.clock() + 1.2; while X.alive and os.clock() < t and not Tw.find() do task.wait(0.1) end
            Tw.went[k] = os.clock()
        end
    end
    if not sweep() then return true end
    local b, left = nil, nil; for _, q in W.bosses() do if q.t == Tw.LAST and N.base(q.pos) == N.base(hollow) then b = q end end
    if not B.weak(Tw.LAST) and not (b and not b.alive) then
        say("ไปห้องบอสล่างสุด"); if not Mv.go(hollow, 6) then return true end
        local t = os.clock() + 4; while X.alive and os.clock() < t and not Tw.find(true) do task.wait(0.15) end
        if not sweep(true) then return true end
    end
    for _, q in W.bosses() do if q.t == Tw.LAST and q.left and q.left > 0 and N.base(q.pos) == N.base(hollow) then left = q.left end end
    local n = F.bossKills - Tw.from; Tw.empty = n > 0 and 0 or Tw.empty + 1
    Tw.over(n > 0 and math.clamp(left or 120, 60, 300) or math.min(900, 240 * Tw.empty), n > 0 and ("เคลียร์หอคอยครบรอบ ล้มบอส %d ตัว"):format(n) or "ดูครบทุกห้องในหอคอยแล้ว ไม่เจอบอสที่ตีได้")
    if not N.ready() then N.leave() end
    return true
end
---------------------------------------------------------------- หอคอยน้ำแข็งโลก 2 (เคลียร์ทีละชั้นแล้วบันไดชั้นต่อไปถึงจะเปิด: Glacius อยู่ระหว่างทาง Vaelrime อยู่บนยอด)
local Sc = { wait = 0, deaths = 0, TOP = 1392 }
X.Sc = Sc
function Sc.want(b) return not B.weak(b.t) and b.alive and not b.shut and (Cfg.kaitun and K.ready(b) or not Cfg.kaitun and b.lv <= level() + Cfg.bossGap) end
function Sc.goal(only) -- ตัวที่ครบเงื่อนไขแล้วตอนนี้
    local g = {}
    for _, b in W.bosses() do if W.SANCT[b.t] and (only == b.t and b.alive and not b.shut or not only and Sc.want(b)) then g[b.t] = true end end
    return g
end
function Sc.on() return Cfg.boss and Cfg.sanct and floorNo() == 2 and W.iceOpen() and next(Cfg.bosses) == nil end
function Sc.ready() return Sc.on() and os.clock() >= Sc.wait and next(Sc.goal()) ~= nil end
function Sc.fell() -- ตายข้างใน: พักนานขึ้นเรื่อยๆ ไม่วนเข้าไปตาย
    local e = F.foe; if e and e.boss and F.canRevive(e.t) then return "dead" end -- จะคืนชีพตรงนั้น สู้ต่อ
    Sc.deaths += 1; local gap = Sc.deaths >= 3 and 900 or 120 * Sc.deaths; if Sc.deaths >= 3 then Sc.deaths = 0 end
    Sc.wait = os.clock() + gap; log(("ตายในหอคอยน้ำแข็ง พักไปฟาร์มก่อน %d นาที"):format(gap // 60), "bad")
    return "dead"
end
function Sc.foe(at, goal, skipMobs) -- ตัวที่ต้องตีในชั้นนี้: มอนทั่วไป + บอสที่เป็นเป้าหมาย
    local best, bd = nil, math.huge
    for _, e in W.scan() do
        local v = e.r.Position - at; local boss, d = W.isBoss(e.t), v.Magnitude
        if boss then d += 1000 end -- เคลียร์มอนก่อน แล้วค่อยตีบอสของชั้นนั้น
        if (F.skip[e.m] or 0) < os.clock() and e.h.Health > 0 and d < bd and (boss and goal[e.t] and not B.weak(e.t) and v.Magnitude < 260 and (math.abs(v.Y) < 45 or at.Y > Sc.TOP - 25) or not boss and not skipMobs and math.abs(v.Y) < 35 and v.Magnitude < 140) then best, bd = e, d end
    end
    return best
end
local STEP = { "Landing", "Platform", "Terrace", "Summit", "Floor", "Bridge" }
function Sc.up(lvl, at) -- พื้นชั้นถัดไปที่อยู่สูงกว่านี้
    local root = workspace:FindFirstChild("Sanctuaries"); root = root and (root:FindFirstChild("FrozenSanctuary" .. tostring(LP:GetAttribute("InSanctuary"))) or root)
    local list, low = {}, math.huge
    for _, o in root and root:GetDescendants() or {} do
        if o:IsA("BasePart") and o.Size.X >= 10 and o.Size.Z >= 10 then
            for _, n in STEP do
                if o.Name:sub(1, #n) == n then
                    local p = o.Position + V3(0, o.Size.Y / 2, 0)
                    if p.Y > lvl + 5 then table.insert(list, p); low = math.min(low, p.Y) end
                    break
                end
            end
        end
    end
    local best, bd = nil, math.huge
    for _, p in list do local d = (p - at).Magnitude; if p.Y < low + 6 and d < bd then best, bd = p, d end end
    return best
end
function Sc.climb(goal, top) -- คืน "win" | "dead" | "stop" | "lost"/"empty", เหตุผล   (top = แค่ขึ้นไปให้ถึงประตูโลก)
    local epoch, stop, i = X.epoch, os.clock() + 1200, N.info()
    local _, _, r = char(); if not r then return Sc.fell() end
    local lvl, back, blind, kills, since = r.Position.Y - 4, 0, 0, 0, os.clock()
    local left = table.clone(goal)
    local function here() local _, _, q = char(); return q == nil or q.Position.Y > lvl - 25 end -- โดนพากลับลงมาระหว่างสู้ = เลิกสู้ตัวนั้น
    while X.alive and os.clock() < stop do
        local _, _, me = char(); if not me then return Sc.fell() end
        if X.epoch ~= epoch then return "stop" end
        if not N.inside() then return "lost", "หลุดออกจากหอคอย" end
        local at = me.Position
        if at.Y < lvl - 25 then -- เกมพากลับลงมาชั้นล่าง
            back += 1; lvl, kills, since = at.Y - 4, 0, os.clock()
        end
        if back >= 5 then return "lost", "ขึ้นต่อไม่ได้ ติดหรือโดนพากลับลงมาหลายรอบ" end
        local e = Sc.foe(at, left, kills >= 15 or os.clock() - since > 90) -- มอนเกิดใหม่เรื่อยๆ ไม่ต้องรอจนหมดเกลี้ยง
        if e and W.isBoss(e.t) then
            if not N.heal() then continue end
            local n = F.bossKills; log("เจอ " .. W.name(e.t) .. " ในหอคอยน้ำแข็ง")
            local s = F.fight(e, true, here); B.done(s, e, { key = e.t, t = e.t, name = W.name(e.t) }); if s == "stuck" then back += 1 end
            if F.bossKills > n then left[e.t] = nil; Sc.deaths = 0 elseif B.weak(e.t) then left[e.t] = nil; if next(left) == nil and not top then return "lost", "ยังตี " .. W.name(e.t) .. " ไม่ไหว" end end
            if next(left) == nil and not top then return "win" end
        elseif e then
            say("เคลียร์ชั้นนี้ก่อนขึ้นต่อ")
            local s = F.fight(e, false, here)
            if s == "dead" then kills += 1; F.killed(e, false, { [e.t] = true }) elseif s == "stuck" then back += 1; F.skip[e.m] = os.clock() + 60 elseif s == "lost" then task.wait(0.1) end
        else
            F.native(false, false)
            local g, d = nil, nil; if top and i then g, d = N.gate(i) end
            if g and d < 200 then return "win" end
            if not N.heal() then continue end
            local p = Sc.up(lvl, at)
            if not p and at.Y < Sc.TOP then local t = os.clock() + 2; repeat task.wait(0.25); p = Sc.up(lvl, at) until p or os.clock() > t or not X.alive end -- รอแมพชั้นบนโหลด
            if p then
                blind = 0; say("ขึ้นชั้นถัดไป"); if not Mv.go(p + V3(0, 5, 0), 3) then continue end
                lvl = p.Y
            elseif at.Y >= Sc.TOP then -- ถึงยอดแล้ว
                if top then return "win" end
                local t = os.clock() + 8; while X.alive and os.clock() < t and not Sc.foe(at, left) do task.wait(0.2) end
                if not Sc.foe(at, left) then for k in left do W.gone[k] = os.clock() + 300 end; return "empty", "ขึ้นถึงยอดแล้วบอสยังไม่เกิด" end
            else
                blind += 1; if blind > 24 then return "lost", "หาทางขึ้นชั้นบนไม่เจอ" end
                say("ขึ้นชั้นถัดไป"); if not Mv.go(at + V3(0, 40, 0), 3) then continue end
            end
            kills, since = 0, os.clock()
            local t = os.clock() + 1.5; while X.alive and os.clock() < t do local _, _, q = char(); if not q or Sc.foe(q.Position, left) then break end; task.wait(0.15) end
        end
    end
    return "lost", "ขึ้นหอคอยนานเกินไป"
end
function Sc.open(i) -- ล้ม Vaelrime แล้ว: เปิดประตูโลกบนยอด
    local t = os.clock() + 5; while X.alive and os.clock() < t and not N.beat(i.boss) do task.wait(0.5) end -- รอเกมจดว่าล้มแล้ว
    local _, _, r = char(); if not r then return false end
    return N.unlock(i, { pos = r.Position })
end
function Sc.run(only)
    local goal = Sc.goal(only); if next(goal) == nil then return true end
    local function rest(gap) Sc.wait = math.max(Sc.wait, os.clock() + gap); if only then B.skip[only] = Sc.wait end end
    local ok, why = N.enter()
    if not ok then if why then rest(300); log("เข้าหอคอยน้ำแข็งไม่ได้: " .. why, "bad") end return true end
    local s, w = Sc.climb(goal)
    if s == "stop" then return true end
    if s == "dead" then if Sc.wait > os.clock() then rest(0) end return true end
    local i = N.info()
    if s == "win" and i and goal[i.boss] and F.slain[i.boss] and not N.open(i) then local o, y = Sc.open(i); if not o and y then log(y, "bad") end end
    log(s == "win" and "ตีบอสในหอคอยน้ำแข็งเสร็จแล้ว" or "ออกจากหอคอยน้ำแข็ง: " .. (w or "?"), s == "win" and "gold" or "bad")
    rest(s == "win" and 60 or s == "empty" and 300 or 900)
    if not N.ready() then N.leave() end
    return true
end
local Brain = {}
function Brain.fighting() return Cfg.farm or Cfg.boss or Cfg.quest end
function Brain.any() return Brain.fighting() or Cfg.chest or Cfg.sell or Cfg.upgrade or Cfg.craft or Cfg.dismantle or Cfg.arrows or Cfg.pray and X.here("pray") end
function Brain.quiet() -- งานที่ไม่ต้องเดิน
    if Cfg.bind and I.due("bind", 20) then T.bindNew() end
    if Cfg.tree and not T.busy and I.due("tree", 4) then -- แยกไปทำข้างหลัง ลงแต้มรวดเดียวจนหมด ไม่ต้องหยุดฟาร์มรอ
        T.busy = true
        task.spawn(function()
            local ok, e = pcall(function() while X.alive and Cfg.tree and T.step() do task.wait(0.5) end end)
            T.busy = nil; if not ok then warn("[AscendiaTH] tree " .. tostring(e)) end
        end)
    end
    if Cfg.mail and I.due("mail", 180) then T.mail() end
    if Cfg.passClaim and I.due("pass", 60) then task.spawn(T.pass) end
    if Cfg.equip and I.due("equip", 10) then I.equip() end
end
function Brain.step() -- true = ทำงานไปแล้ว
    Q.round()
    if Cfg.chest and Q.chest() then return true end
    if Cfg.sell and I.due("sell", 10) then
        local _, n = I.junk(Cfg.sellRar, Cfg.sellCat)
        if n >= math.max(1, Cfg.sellAt) then
            if I.sell() == 0 then I.next.sell = os.clock() + 120 end
            I.tripAt = 0 -- ไหนๆ ก็มาถึงเมืองแล้ว ทำธุระอื่นต่อเลย
            return true
        end
    end
    if not Mv.nat() or (I.tripAt or 0) < os.clock() then -- เดินเท้า: รวมธุระในเมืองเป็นรอบๆ ห่างกัน 5 นาที
        if Cfg.kaitun and I.due("gear", 20) and K.gear() then I.trip = true; return true end
        if Cfg.upgrade and I.due("up", 12) and U.upgrade() then I.trip = true; return true end
        if Cfg.dismantle and I.due("dis", 45) and U.dismantle() then I.trip = true; return true end
        if Cfg.craft and I.due("craft", 12) and U.craft() then I.trip = true; return true end
        if I.trip then I.trip = nil; I.tripAt = os.clock() + 300 end
    end
    if Cfg.arrows and I.due("arrow", 15) then
        local _, ranged = F.reach()
        local _, _, d = I.item(DV("", "Equipment", "Weapon"))
        if ranged and d and d.Projectile and not d.Projectile.Magic and DV(0, "Inventory", "Consumables", "Arrow") < Cfg.arrowMin and marks() >= 300 then
            if I.toStall() then local ok, m = I.buy("Arrow", 100); log(ok and "ซื้อลูกธนู 100 ดอก" or ("ซื้อลูกธนูไม่ได้: " .. tostring(m)), ok and "ok" or nil); if not ok then I.next.arrow = os.clock() + 120 end; I.closeMenu() end
            return true
        end
    end
    if Cfg.pray and I.due("pray", 20) and T.pray() then return true end
    if Brain.fighting() and N.ready() then return N.step() end
    local qf, focus = Cfg.quest and Cfg.questFirst, B.focus()
    if Cfg.boss and (focus or not qf or Q.boss > 0) and Tw.ready() then return Tw.run() end
    if Cfg.boss and (focus or not qf or Q.boss > 0) and Sc.ready() then return Sc.run() end
    local function hit(b) -- รับเควสของบอสก่อน แล้วค่อยไปตี | nil = ช่องเควสเต็ม ไปเคลียร์เควสก่อน
        if not b or not focus and Q.full(b) then return nil end
        if not Q.forBoss(b) then return true end
        if B.needQuest(b.t) and B.mark(b.t) ~= 2 then B.skip[b.key] = os.clock() + 60; return true end
        return B.run(b)
    end
    if qf and Cfg.boss and (focus or Q.boss > 0) then local h = hit(B.next()); if h ~= nil then return h end end -- เควสครบรอบแล้ว ถึงคิวบอส (ยังไม่เกิด = ทำเควสรอไปก่อน)
    if Cfg.boss and not qf then local h = hit(B.next()); if h ~= nil then return h end end
    if not (focus and Tw.on()) and B.home(Cfg.boss and (not qf or Q.boss > 0)) then return true end -- เน้นบอสอยู่ = ให้จุดเกิดอยู่แถวบอสไปเลย
    local chk = 0
    local function valid() -- เจอบอสเกิดระหว่างตีมอน -> ไปบอสก่อน
        if not Cfg.boss or os.clock() - chk < 1.5 then return true end
        chk = os.clock(); if (focus or not qf or Q.boss > 0) and (Tw.ready() or Sc.ready()) then return false end
        local b = B.next(); return b == nil or not focus and Q.full(b)
    end
    local function turn() return not focus and Q.boss <= 0 or valid() end -- ระหว่างทำเควส: แวะบอสเฉพาะตอนยังตีบอสไม่ครบรอบ
    if Cfg.quest then
        local set, boss = Q.targets()
        if not (set or boss) then Q.fill = true end
        if not qf or Q.fill then -- โหมดสลับรอบ: รับให้เต็มทีเดียว ทำให้หมดก่อนค่อยกลับมารับใหม่
            if Q.take() then return true end
            if qf and Q.took and (Q.wait or 0) > os.clock() and select(2, Q.active()) < 3 then say("ไปรับเควสที่กระดาน"); task.wait(0.2); return true end
            Q.fill = nil; set, boss = Q.targets()
        end
        if boss then return B.run(boss) end
        if set then return F.hunt(Q.focus(set), qf and turn or valid) end
        if qf and Cfg.boss then local h = hit(B.next()); if h ~= nil then return h end end -- เควสที่ทำได้หมดแล้วค่อยไปบอส
    end
    if Cfg.farm then
        local set = F.mobSet()
        if next(set) then
            if Cfg.quest and I.due("noquest", 300) then local QD = G.mod("Data.Quests"); local ok, sec = false, nil; if QD and QD.SecondsLeft then ok, sec = G.call(QD.SecondsLeft, now()) end; log("เควสที่รับได้หมดแล้ว ตีมอนรอรอบใหม่" .. (ok and tonumber(sec) and " อีก " .. clock(sec) or "")) end
            return F.hunt(set, valid)
        end
        say("ยังไม่ได้เลือกมอน (เลือกที่หน้า ฟาร์มมอน)"); return false
    end
    if Cfg.boss then
        local soon, weak
        for _, b in W.bosses() do if B.wanted(b) and B.weak(b.t) then weak = weak or b.name elseif B.wanted(b) and b.left and (not soon or b.left < soon.left) then soon = b end end
        if weak and not soon then say("ยังตี " .. weak .. " ไม่ไหว • เปิดฟาร์มมอนไว้เก็บเลเวลได้"); return false end
        if Cfg.bossHop and (not soon or soon.left > Cfg.bossHopMin * 60) and I.due("hop", 45) then log("บอสหมดเซิร์ฟ ย้ายเซิร์ฟ"); H.hop(); return true end
        say(soon and ("รอบอส " .. soon.name .. (soon.left > 0 and " เกิดใน " .. clock(soon.left) or " ถึงเวลาเกิดแล้ว")) or "รอบอสเกิด"); return false
    end
    say(Cfg.quest and "รอเควสรอบใหม่" or "ว่าง รอเงื่อนไข"); return false
end
function Brain.loop()
    while X.alive do
        task.wait(0.05)
        local ok, e = xpcall(function()
            if L.step() then task.wait(0.2); return end
            local c = char()
            if not c then
                Mv.hold = nil
                if F.nat then F.native(false, false) end
                if Brain.any() then
                    F.fell(); say("ตายแล้ว รอเกิดใหม่")
                    local pg = LP:FindFirstChild("PlayerGui")
                    local pr = pg and pg:FindFirstChild("RevivePrompt"); if pr and I.due("revive", 6) then F.rise(pr) end
                end
                task.wait(0.3); return
            end
            F.revive = false
            if gameBusy() then say("รอเข้าเกม / หน้าสร้างตัวละคร"); if F.nat then F.native(false, false) end; Mv.hold = nil; task.wait(0.4); return end
            if Cfg.kaitun then L.starter(); if not X.manual and K.first() then X.auto = true; return end end
            Brain.quiet()
            if Cfg.trade and not X.manual and TR.step() then X.auto = true; return end
            if not Brain.any() then
                if X.auto then X.auto = false; if F.nat then F.restore() end; if not Cfg.fly then Mv.release() end; if Mv.hold then X.auto = true end; say("ว่าง") elseif not X.manual then say("ว่าง") end
                task.wait(0.15); return
            end
            if X.manual then return end
            X.auto = true
            if c:GetAttribute("Mounted") == true and Brain.fighting() and I.due("dismount", 3) then (function() local ev = RS:FindFirstChild("MountEvent"); if ev then ev:FireServer({ Action = "ToggleMount" }) end end)() end
            F.foe = nil
            if not Brain.step() then
                if F.nat then F.native(false, false) end
                Mv.release(); task.wait(0.35)
            end
        end, function(m) return tostring(m) .. "\n" .. debug.traceback() end)
        if not ok then
            X.err = e
            if X.lastErr ~= trim(e:match("[^\n]*")) then X.lastErr = trim(e:match("[^\n]*")); log("ผิดพลาด: " .. X.lastErr, "bad"); warn("[AscendiaTH] " .. e) end
            task.wait(0.8)
        end
    end
end
function X.manualJob(name, fn) -- งานที่สั่งจากปุ่ม (บินไปที่ต่างๆ)
    X.epoch += 1; local my = X.epoch
    X.manual = name
    task.spawn(function()
        task.wait(0.15)
        local ok, e = pcall(fn)
        if not ok then notify("ทำไม่สำเร็จ", trim(e), "bad"); log("ผิดพลาด: " .. trim(e), "bad") end
        if X.epoch == my or not X.manual then Mv.release() end
        if X.manual == name then X.manual = nil end
        X.auto = true
    end)
end
---------------------------------------------------------------- ผู้เล่น / ภาพ / ESP
on(Sv.RunService.Heartbeat, function()
    if Cfg.walk then local _, h = char(); if h and h.WalkSpeed < Cfg.walkSpeed then h.WalkSpeed = Cfg.walkSpeed end end
end)
-- โดนตีแล้วไม่ล้ม/ไม่กระเด็น: ต่อข้อแขนขากลับและหยุดแรงเหวี่ยงในเครื่องเรา (เลือดและสตันยังเป็นไปตามเกม)
local Rag = { at = 0, n = 0 }
function Rag.step()
    local c, h, r = char()
    if not (Cfg.noRag and r) or c:GetAttribute("Ragdolled") ~= true or LP:GetAttribute("PvPOn") == true then Rag.c = nil; return end
    local n = c:GetAttribute("RagdollRehit") or 0
    if Rag.c ~= c or Rag.n ~= n then Rag.c, Rag.n, Rag.at = c, n, os.clock() end
    local t = c:FindFirstChild("Torso")
    for _, d in t and t:GetChildren() or {} do
        if d:IsA("Motor6D") then if not d.Enabled then d.Enabled = true end
        elseif d.Name == "RagdollSocket" and d.Enabled then d.Enabled = false end
    end
    for _, limb in c:GetChildren() do
        local k = limb:FindFirstChild("RagdollCollider"); if k and k.CanCollide then k.CanCollide = false end
    end
    if h:GetState() == Enum.HumanoidStateType.Physics then h:ChangeState(Enum.HumanoidStateType.Running) end
    if os.clock() - Rag.at < 0.25 then -- ช่วงที่เกมเหวี่ยงตัวเรา
        for _, p in c:GetChildren() do if p:IsA("BasePart") then p.AssemblyLinearVelocity = Vector3.zero; p.AssemblyAngularVelocity = Vector3.zero end end
    end
end
on(Sv.RunService.Stepped, Rag.step); on(Sv.RunService.Heartbeat, Rag.step)
on(Sv.UserInputService.JumpRequest, function()
    if Cfg.infJump and not Mv.hold then local _, h = char(); if h then h:ChangeState(Enum.HumanoidStateType.Jumping) end end
end)
on(Sv.RunService.RenderStepped, function(dt)
    if not Cfg.fly or X.manual or Brain.any() then return end
    local _, h, r = char(); if not r then return end
    local cf = workspace.CurrentCamera.CFrame
    local base = Mv.hold and Mv.hold.Position or r.Position
    local mv, dir = h.MoveDirection, Vector3.zero
    if mv.Magnitude > 0.05 then
        local f = cf.LookVector * V3(1, 0, 1); f = f.Magnitude > 0.05 and f.Unit or V3(0, 0, -1)
        dir = cf.LookVector * mv:Dot(f) + cf.RightVector * mv:Dot(cf.RightVector)
    end
    if Sv.UserInputService:IsKeyDown(Enum.KeyCode.Space) then dir += V3(0, 1, 0) end
    local p = base + dir * Cfg.flySpeed * math.min(dt, 0.1)
    local look = cf.LookVector * V3(1, 0, 1)
    Mv.hold = look.Magnitude > 0.05 and CFrame.lookAt(p, p + look) or CFrame.new(p)
end)
X.hook.fly = function(v) if not v and not Brain.any() then Mv.forceDrop = true; Mv.release(); Mv.forceDrop = nil end end
-- กันหลุดตอนไม่ขยับ: ไม่คลิกเมาส์ ปิดตัวจับเวลา + กดปุ่ม F15 (ปุ่มที่ไม่มีบนคีย์บอร์ดทั่วไป) ส่งเข้าเกมอย่างเดียว
local Afk = { muted = {} }
function Afk.set(v)
    if Afk.conn then Afk.conn:Disconnect(); Afk.conn = nil end
    for _, c in Afk.muted do pcall(function() c:Enable() end) end
    table.clear(Afk.muted)
    if not v then return end
    if type(getconnections) == "function" then
        pcall(function() for _, c in getconnections(LP.Idled) do if pcall(function() c:Disable() end) then table.insert(Afk.muted, c) end end end)
    end
    Afk.conn = LP.Idled:Connect(function()
        local ok = pcall(function()
            local vim = game:GetService("VirtualInputManager")
            vim:SendKeyEvent(true, Enum.KeyCode.F15, false, game); task.wait(0.05); vim:SendKeyEvent(false, Enum.KeyCode.F15, false, game)
        end)
        if not ok and #Afk.muted == 0 then pcall(function() Sv.VirtualUser:CaptureController(); Sv.VirtualUser:ClickButton2(Vector2.new()) end) end -- ตัวรันไม่รองรับสองวิธีแรก: คลิกจำลองในเกม เมาส์จริงไม่ขยับ
    end)
end
X.hook.antiAfk = Afk.set
X.hook.no3d = function(v) pcall(function() Sv.RunService:Set3dRenderingEnabled(not v) end) end
local Low = { off = {}, props = {} }
function Low.one(d)
    if d:IsA("ParticleEmitter") or d:IsA("Trail") or d:IsA("Beam") or d:IsA("Smoke") or d:IsA("Fire") or d:IsA("Sparkles") then
        if d.Enabled then d.Enabled = false; Low.off[d] = true end
    end
end
X.hook.lowGfx = function(v)
    if v and not Low.on then
        Low.on = true
        local L = Sv.Lighting
        Low.props = { GlobalShadows = L.GlobalShadows, FogEnd = L.FogEnd }
        L.GlobalShadows = false
        for _, e in L:GetChildren() do if e:IsA("PostEffect") and e.Enabled then e.Enabled = false; Low.off[e] = true end end
        local n = 0
        for _, d in workspace:GetDescendants() do
            if not (X.alive and Low.on) then break end
            Low.one(d); n += 1; if n % 1500 == 0 then task.wait() end
        end
        if Low.on then Low.con = workspace.DescendantAdded:Connect(function(d) if Low.on then Low.one(d) end end); table.insert(X.conns, Low.con) end
    elseif not v and Low.on then
        Low.on = false
        if Low.con then Low.con:Disconnect(); Low.con = nil end
        for k, o in Low.props do Sv.Lighting[k] = o end
        local n = 0
        for d in Low.off do if d.Parent then d.Enabled = true end; n += 1; if n % 1500 == 0 then task.wait() end end
        table.clear(Low.off)
    end
end
on(Sv.GuiService.ErrorMessageChanged, function()
    if H.busy then return end -- ย้ายไปเซิร์ฟคนน้อยไม่ติด กำลังลองอันถัดไปอยู่ ไม่ใช่หลุด
    if Cfg.rejoin and X.alive then task.wait(5); if Cfg.rejoin and X.alive then H.rejoin() end end
end)
local E = { pool = {}, used = 0 }
function E.mark(part, text, color)
    E.used += 1; local b = E.pool[E.used]
    if not b then
        local g = Instance.new("BillboardGui"); g.Name = "AscMark"; g.AlwaysOnTop = true; g.Size = UDim2.fromOffset(180, 34); g.StudsOffset = V3(0, 4, 0); g.MaxDistance = 6000; g.ResetOnSpawn = false
        local t = Instance.new("TextLabel"); t.BackgroundTransparency = 1; t.Size = UDim2.fromScale(1, 1); t.Font = Enum.Font.GothamBold; t.TextSize = 13; t.TextStrokeTransparency = 0.35; t.Parent = g
        g.Parent = X.gui; b = { g = g, t = t }; E.pool[E.used] = b
    end
    if b.g.Adornee ~= part then b.g.Adornee = part end
    if b.t.Text ~= text then b.t.Text = text end
    b.t.TextColor3 = color; b.g.Enabled = true
end
function E.draw()
    E.used = 0
    local _, _, r = char()
    if r and (Cfg.espBoss or Cfg.espMob or Cfg.espPlayer or Cfg.espChest) then
        local me, list = r.Position, {}
        local function add(part, name, extra, color) table.insert(list, { part, name, extra, color, (part.Position - me).Magnitude }) end
        if Cfg.espBoss or Cfg.espMob then
            for _, e in W.scan() do
                local boss = W.isBoss(e.t)
                if (boss and Cfg.espBoss) or (not boss and Cfg.espMob) then add(e.r, W.name(e.t) .. " Lv." .. e.lv, math.ceil(e.h.Health / math.max(1, e.h.MaxHealth) * 100) .. "% • ", boss and Color3.fromRGB(255, 200, 87) or Color3.fromRGB(255, 122, 138)) end
            end
        end
        if Cfg.espPlayer then for _, p in Sv.Players:GetPlayers() do local h = p ~= LP and p.Character and p.Character:FindFirstChild("HumanoidRootPart"); if h then add(h, p.DisplayName, "", Color3.fromRGB(120, 210, 255)) end end end
        if Cfg.espChest then local f = workspace:FindFirstChild("QuestChests"); for _, m in f and f:GetChildren() or {} do local h = m:FindFirstChildWhichIsA("BasePart", true); if h then add(h, "กล่องเควส", (m:GetAttribute("OwnerName") or "") .. " • ", Color3.fromRGB(150, 255, 170)) end end end
        table.sort(list, function(a, b) return a[5] < b[5] end)
        for i = 1, math.min(#list, 45) do local v = list[i]; E.mark(v[1], v[2] .. "\n" .. v[3] .. math.floor(v[5]) .. " ม.", v[4]) end
    end
    for i = E.used + 1, #E.pool do local b = E.pool[i]; if b.g.Enabled then b.g.Enabled = false; b.g.Adornee = nil end end
end
---------------------------------------------------------------- สถิติรอบนี้
local St = { t0 = os.clock(), xp = 0, marks = 0, lv0 = level() }
do
    local function watch(obj, key)
        if not (obj and obj:IsA("ValueBase")) then return end
        local last = tonumber(obj.Value) or 0
        on(obj.Changed, function() local v = tonumber(obj.Value) or 0; local d = v - last; last = v; if d > 0 then St[key] += d elseif key == "xp" then St.xp += v end end)
    end
    local function ready() return D("Progression", "Experience") and D("Currencies", "Marks") and not L.stage() and LP.Character end
    local function start() watch(D("Progression", "Experience"), "xp"); watch(D("Currencies", "Marks"), "marks") end
    if ready() then start() else task.spawn(function() while X.alive and not ready() do task.wait(0.5) end; task.wait(2); if X.alive then start() end end) end
end
function St.rate(n) local h = (os.clock() - St.t0) / 3600; return h > 0.003 and n / h or 0 end
---------------------------------------------------------------- หน้าต่าง
local Ui = { pages = {}, tabs = {}, cards = {}, scale = 1 }
do
    local C3 = Color3.fromRGB
    local Th = { bg = C3(13, 16, 28), side = C3(17, 21, 36), card = C3(23, 28, 47), row = C3(31, 38, 62), line = C3(52, 62, 96), text = C3(236, 240, 252), dim = C3(150, 160, 190),
        a = C3(94, 234, 212), b = C3(99, 140, 255), gold = C3(255, 205, 102), bad = C3(255, 110, 128), ok = C3(110, 231, 160), dark = C3(9, 12, 22) }
    Ui.Th = Th
    local B, M_, R = Enum.Font.GothamBold, Enum.Font.GothamMedium, Enum.Font.Gotham
    local function mk(c, p, par) local o = Instance.new(c); for k, v in p do o[k] = v end; o.Parent = par; return o end
    local function corner(o, r) mk("UICorner", { CornerRadius = UDim.new(0, r or 8) }, o); return o end
    local function stroke(o, c, t, a) return mk("UIStroke", { Color = c or Th.line, Thickness = t or 1, Transparency = a or 0.35, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, o) end
    local function grad(o, a, b, r) return mk("UIGradient", { Color = ColorSequence.new(a, b), Rotation = r or 0 }, o) end
    local function box(par, x, y, w, h, c, r, a)
        local f = mk("Frame", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundColor3 = c or Th.row, BackgroundTransparency = a or 0, BorderSizePixel = 0 }, par)
        if r then corner(f, r) end
        return f
    end
    local function txt(par, s, x, y, w, h, size, color, font, al)
        return mk("TextLabel", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundTransparency = 1, Text = s, TextSize = size or 13, TextColor3 = color or Th.text, Font = font or M_, TextXAlignment = al or Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd }, par)
    end
    local function hit(par, x, y, w, h, fn)
        local b = mk("TextButton", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundTransparency = 1, BackgroundColor3 = Th.row, Text = "", AutoButtonColor = false, BorderSizePixel = 0 }, par)
        if fn then on(b.Activated, function() local ok, e = pcall(fn); if not ok then notify("ทำไม่สำเร็จ", trim(e), "bad"); log("ผิดพลาด: " .. trim(e), "bad") end end) end
        return b
    end
    local function tw(o, t, g) if o.Parent then Sv.TweenService:Create(o, TweenInfo.new(t), g):Play() end end

    local gui = mk("ScreenGui", { Name = "Panel" .. math.random(1000, 9999), ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 60, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, nil)
    local okp = pcall(function() gui.Parent = (gethui and gethui()) or Sv.CoreGui end)
    if not okp or not gui.Parent then gui.Parent = LP:WaitForChild("PlayerGui") end
    X.gui = gui
    local W_, H_, SIDE = 780, 520, 168
    local win = mk("Frame", { Name = "Win", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(W_, H_), BackgroundColor3 = Th.bg, BorderSizePixel = 0, Active = true }, gui)
    corner(win, 16); grad(stroke(win, C3(255, 255, 255), 1.5, 0.25), Th.a, Th.b, 35)
    local sc = mk("UIScale", { Scale = 1 }, win); Ui.win = win
    local function fit() local v = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize; if v and v.X > 50 then sc.Scale = math.clamp(math.min(v.X * 0.96 / W_, v.Y * 0.92 / H_), 0.45, 1) end end
    fit(); if workspace.CurrentCamera then on(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"), fit) end

    ---- แถบข้าง
    local side = box(win, 0, 0, SIDE, H_, Th.side, 16); box(side, SIDE - 16, 0, 16, H_, Th.side)
    box(side, SIDE - 1, 0, 1, H_, Th.line, nil, 0.4)
    local logo = box(side, 16, 16, 36, 36, C3(255, 255, 255), 11); grad(logo, Th.a, Th.b, 45)
    txt(logo, "A", 0, 0, 36, 36, 20, Th.dark, B, Enum.TextXAlignment.Center)
    txt(side, "Ascendia", 60, 15, 104, 20, 15, Th.text, B); txt(side, "v" .. VERSION .. " • โลก " .. floorNo(), 60, 35, 104, 16, 11, Th.dim, R)
    local mark = box(side, 10, 70, SIDE - 20, 34, Th.b, 9, 0.8); grad(mark, Th.a, Th.b, 0); box(mark, 0, 8, 3, 18, Th.a, 2)
    ---- หัวหน้าต่าง
    local head = mk("Frame", { Position = UDim2.fromOffset(SIDE, 0), Size = UDim2.fromOffset(W_ - SIDE, 56), BackgroundTransparency = 1, Active = true }, win)
    local title = txt(head, "", 20, 9, 260, 22, 17, Th.text, B); local sub = txt(head, "", 20, 31, 330, 16, 11, Th.dim, R)
    local pill = box(head, W_ - SIDE - 350, 15, 226, 26, Th.card, 13); stroke(pill); local dot = box(pill, 10, 9, 8, 8, Th.dim, 4); Ui.statusL = txt(pill, "ว่าง", 26, 0, 192, 26, 11, Th.text, M_)
    local function topBtn(x, s, c, fn) local b = hit(head, x, 14, 28, 28, fn); b.BackgroundTransparency = 0; b.BackgroundColor3 = Th.card; corner(b, 8); stroke(b); b.Text = s; b.TextSize = 14; b.Font = B; b.TextColor3 = c; return b end
    local body = mk("Frame", { Position = UDim2.fromOffset(SIDE, 56), Size = UDim2.fromOffset(W_ - SIDE, H_ - 56), BackgroundTransparency = 1, ClipsDescendants = true }, win)
    box(head, 20, 55, W_ - SIDE - 40, 1, Th.line, nil, 0.5)

    ---- ลากหน้าต่าง
    local function draggable(handle, target)
        local from, base, moved
        on(handle.InputBegan, function(i) if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then from, base, moved = i.Position, target.Position, false end end)
        on(Sv.UserInputService.InputChanged, function(i)
            if from and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
                local d = i.Position - from; if math.abs(d.X) + math.abs(d.Y) > 6 then moved = true end
                target.Position = UDim2.new(base.X.Scale, base.X.Offset + d.X, base.Y.Scale, base.Y.Offset + d.Y)
            end
        end)
        on(Sv.UserInputService.InputEnded, function(i) if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then from = nil end end)
        return function() return moved end
    end
    draggable(head, win); draggable(side, win)

    ---- หน้า / การ์ด 2 คอลัมน์ (วางพิกัดเอง ไม่พึ่งขนาดอัตโนมัติ)
    local CW = 280
    function Ui.page(id, icon, name, desc)
        local n = #Ui.tabs
        local pg = mk("ScrollingFrame", { Name = id, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 4, ScrollBarImageColor3 = Th.a, CanvasSize = UDim2.fromOffset(0, 0), Visible = false, ScrollingDirection = Enum.ScrollingDirection.Y }, body)
        local y = 70 + n * 39
        local b = hit(side, 10, y, SIDE - 20, 34, function() Ui.open(id) end)
        local ic = txt(b, icon, 12, 0, 22, 34, 14, Th.dim, B, Enum.TextXAlignment.Center); local lb = txt(b, name, 40, 0, 104, 34, 13, Th.dim, M_)
        local P = { id = id, f = pg, cards = {}, y = y, name = name, desc = desc, ic = ic, lb = lb }
        Ui.pages[id] = P; table.insert(Ui.tabs, P); return P
    end
    function Ui.open(id)
        for _, P in Ui.tabs do local a = P.id == id; P.f.Visible = a; P.lb.TextColor3 = a and Th.text or Th.dim; P.ic.TextColor3 = a and Th.a or Th.dim; P.lb.Font = a and B or M_ end
        local P = Ui.pages[id]; Ui.cur = id; title.Text = P.name; sub.Text = P.desc; tw(mark, 0.16, { Position = UDim2.fromOffset(10, P.y) }); if P.show then task.spawn(P.show) end
    end
    function Ui.layout(P)
        local y = { 14, 14 }
        for _, c in P.cards do
            local col = c.wide and 1 or c.col; local top = c.wide and math.max(y[1], y[2]) or y[col]
            c.f.Position = UDim2.fromOffset(20 + (col - 1) * (CW + 12), top); c.f.Size = UDim2.fromOffset(c.w, c.h + 10)
            if c.wide then y[1] = top + c.h + 22; y[2] = y[1] else y[col] = top + c.h + 22 end
        end
        P.f.CanvasSize = UDim2.fromOffset(0, math.max(y[1], y[2]) + 4)
    end
    function Ui.card(P, col, name, wide)
        local w = wide and CW * 2 + 12 or CW
        local f = box(P.f, 20, 14, w, 40, Th.card, 12); stroke(f, Th.line, 1, 0.55)
        local c = { P = P, col = col, wide = wide, w = w, f = f, h = 8, rows = {} }
        if name then local g = box(f, 14, 14, 4, 14, C3(255, 255, 255), 2); grad(g, Th.a, Th.b, 90); txt(f, name, 26, 10, w - 40, 22, 13, Th.text, B); c.h = 38 end
        table.insert(P.cards, c); return c
    end
    local function bind(k, f) X.ui[k] = X.ui[k] or {}; table.insert(X.ui[k], f); f(Cfg[k]) end
    ---- ชิ้นควบคุม
    function Ui.toggle(c, k, name, hint)
        if not X.here(k) then return end -- ใช้ได้แค่โลกอื่น ไม่ต้องโชว์
        local h = hint and 44 or 34; local y = c.h; c.h += h + 6
        local r = box(c.f, 10, y, c.w - 20, h, Th.row, 9); txt(r, name, 12, hint and 5 or 0, c.w - 88, hint and 18 or h, 12.5, Th.text, M_); if hint then txt(r, hint, 12, 23, c.w - 88, 15, 10.5, Th.dim, R) end
        local tr = box(r, c.w - 66, h / 2 - 10, 36, 20, C3(255, 255, 255), 10); local g = grad(tr, Th.line, Th.line, 0); local kb = box(tr, 3, 3, 14, 14, C3(255, 255, 255), 7)
        hit(r, 0, 0, c.w - 20, h, function() if X.touch then X.touch(k, not Cfg[k]) end; X.set(k, not Cfg[k]) end)
        bind(k, function(v) g.Color = v and ColorSequence.new(Th.a, Th.b) or ColorSequence.new(Th.line, Th.line); tw(kb, 0.14, { Position = UDim2.fromOffset(v and 19 or 3, 3) }) end)
    end
    function Ui.slider(c, k, name, lo, hi, step, unit)
        local y = c.h; c.h += 50; local w = c.w - 20
        local r = box(c.f, 10, y, w, 44, Th.row, 9); txt(r, name, 12, 4, w - 90, 20, 12, Th.text, M_); local vl = txt(r, "", w - 92, 4, 80, 20, 12, Th.a, B, Enum.TextXAlignment.Right)
        local tr = box(r, 12, 30, w - 24, 5, Th.line, 3); local fl = box(tr, 0, 0, 10, 5, C3(255, 255, 255), 3); grad(fl, Th.a, Th.b, 0); local kn = box(tr, 0, -4, 13, 13, C3(255, 255, 255), 7)
        local b = hit(r, 0, 20, w, 24); local drag
        local function put(px)
            local a = math.clamp((px - tr.AbsolutePosition.X) / math.max(1, tr.AbsoluteSize.X), 0, 1); local v = math.clamp(math.floor((lo + (hi - lo) * a) / step + 0.5) * step, lo, hi)
            if v ~= Cfg[k] then X.set(k, v) end
        end
        on(b.InputBegan, function(i) if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then drag = true; Ui.lock(true); put(i.Position.X) end end)
        on(Sv.UserInputService.InputChanged, function(i) if drag and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then put(i.Position.X) end end)
        on(Sv.UserInputService.InputEnded, function(i) if drag and (i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch) then drag = false; Ui.lock(false) end end)
        bind(k, function(v) local a = math.clamp((v - lo) / (hi - lo), 0, 1); fl.Size = UDim2.fromOffset(math.max(5, a * (w - 24)), 5); kn.Position = UDim2.fromOffset(a * (w - 24) - 6, -4); vl.Text = comma(v) .. (unit or "") end)
    end
    function Ui.lock(v) local P = Ui.pages[Ui.cur]; if P then P.f.ScrollingEnabled = not v end end
    function Ui.choice(c, k, name, list, labels) -- ปุ่มเลื่อนซ้ายขวา
        local y = c.h; c.h += 40; local w = c.w - 20
        local r = box(c.f, 10, y, w, 34, Th.row, 9); txt(r, name, 12, 0, 96, 34, 12, Th.text, M_)
        local s = box(r, 108, 5, w - 114, 24, Th.card, 7); local v = txt(s, "", 22, 0, w - 158, 24, 11.5, Th.a, B, Enum.TextXAlignment.Center)
        local function go(d) local i = table.find(list, Cfg[k]) or 1; X.set(k, list[(i - 1 + d) % #list + 1]) end
        for _, q in { { "‹", 0, -1 }, { "›", w - 136, 1 } } do local b = hit(s, q[2], 0, 22, 24, function() go(q[3]) end); b.Text = q[1]; b.TextSize = 16; b.TextColor3 = Th.dim; b.Font = B end
        bind(k, function(x) v.Text = labels and labels[x] or tostring(x) end)
    end
    function Ui.button(c, name, fn, kind, half)
        local w = c.w - 20; local x = 10
        if half then w = (c.w - 26) / 2; if half == 2 then x = 16 + w; c.h -= 40 end end
        local y = c.h; c.h += 40
        local b = hit(c.f, x, y, w, 34, fn); b.BackgroundTransparency = 0; corner(b, 9); b.Text = name; b.TextSize = 12.5; b.Font = B; b.TextColor3 = Th.text; b.TextTruncate = Enum.TextTruncate.AtEnd
        if kind == "main" then b.BackgroundColor3 = Th.a; b.TextColor3 = Th.dark elseif kind == "bad" then b.BackgroundColor3 = C3(74, 32, 50); b.TextColor3 = Th.bad else b.BackgroundColor3 = Th.row; stroke(b, Th.line, 1, 0.3) end
        return b
    end
    function Ui.note(c, s, lines, color) local n = lines or 1; local l = txt(c.f, s, 14, c.h, c.w - 28, 15 * n, 11, color or Th.dim, R); l.TextWrapped = true; l.TextYAlignment = Enum.TextYAlignment.Top; l.TextTruncate = Enum.TextTruncate.None; c.h += 15 * n + 7; return l end
    function Ui.chips(c, k, getlist, cols) -- เลือกหลายอัน: getlist() -> { {id, ชื่อ, สี?} }
        local holder = mk("Frame", { Position = UDim2.fromOffset(10, c.h), Size = UDim2.fromOffset(c.w - 20, 10), BackgroundTransparency = 1 }, c.f)
        local base, all, last = c.h, {}, nil
        local function paint() for _, q in all do local v = Cfg[k] == q.id or type(Cfg[k]) == "table" and Cfg[k][q.id] == true; q.b.BackgroundColor3 = v and C3(38, 74, 92) or Th.row; q.b.TextColor3 = v and Th.a or (q.color or Th.dim); q.s.Color = v and Th.a or Th.line; q.s.Transparency = v and 0.2 or 0.5 end end
        local function build()
            local list = getlist(); local sig = ""; for _, v in list do sig ..= v[1] .. "|" .. v[2] .. ";" end
            if sig ~= last then
                last = sig; for _, q in all do q.b:Destroy() end; table.clear(all)
                local n = cols or 2; local w = (c.w - 20 - (n - 1) * 6) / n
                for i, v in list do
                    local b = hit(holder, (i - 1) % n * (w + 6), (i - 1) // n * 34, w, 28, function() if type(Cfg[k]) == "string" then X.set(k, Cfg[k] ~= v[1] and v[1] or ""); return end; local t = table.clone(Cfg[k]); t[v[1]] = not t[v[1]] or nil; X.set(k, t) end)
                    b.BackgroundTransparency = 0; corner(b, 8); b.Text = v[2]; b.TextSize = 11.5; b.Font = M_; b.TextTruncate = Enum.TextTruncate.AtEnd
                    table.insert(all, { id = v[1], b = b, s = stroke(b), color = v[3] })
                end
                c.h = base + math.ceil(#list / n) * 34 + 2; holder.Size = UDim2.fromOffset(c.w - 20, math.max(10, c.h - base)); Ui.layout(c.P)
            end
            paint()
        end
        bind(k, build); return build
    end
    function Ui.lines(c, n) -- ตารางข้อความ n แถว
        local t = {}
        for i = 1, n do local r = box(c.f, 10, c.h, c.w - 20, 28, Th.row, 7); t[i] = { r = r, d = box(r, 10, 11, 6, 6, Th.dim, 3), a = txt(r, "", 24, 0, c.w - 170, 28, 12, Th.text, M_), b = txt(r, "", c.w - 142, 0, 112, 28, 11.5, Th.dim, M_, Enum.TextXAlignment.Right) }; c.h += 32 end
        return t
    end
    function Ui.input(c, hint)
        local r = box(c.f, 10, c.h, c.w - 20, 34, Th.dark, 9); stroke(r); c.h += 40
        return mk("TextBox", { Position = UDim2.fromOffset(12, 0), Size = UDim2.fromOffset(c.w - 44, 34), BackgroundTransparency = 1, Text = "", PlaceholderText = hint, PlaceholderColor3 = Th.dim, TextColor3 = Th.text, TextSize = 12.5, Font = M_, ClearTextOnFocus = false, TextXAlignment = Enum.TextXAlignment.Left }, r)
    end
    ---- แจ้งเตือน
    local toasts = {}
    notify = function(t, s, kind)
        if not X.alive then return end
        local c = kind == "gold" and Th.gold or kind == "bad" and Th.bad or Th.a
        local f = mk("Frame", { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -16, 1, -16), Size = UDim2.fromOffset(270, 54), BackgroundColor3 = Th.card, BorderSizePixel = 0 }, gui)
        corner(f, 11); stroke(f, c, 1, 0.45); box(f, 10, 12, 4, 30, c, 2); txt(f, t, 24, 7, 236, 20, 13, Th.text, B); txt(f, s or "", 24, 28, 236, 18, 11, Th.dim, R)
        table.insert(toasts, 1, f); if #toasts > 4 then table.remove(toasts):Destroy() end
        for i, q in toasts do tw(q, 0.18, { Position = UDim2.new(1, -16, 1, -16 - (i - 1) * 62) }) end
        task.delay(4.5, function() local i = table.find(toasts, f); if i then table.remove(toasts, i) end; f:Destroy() end)
    end
    ---- ปุ่มกลม + HUD
    local orb = mk("TextButton", { Name = "Orb", Position = UDim2.new(0, 14, 0.42, 0), Size = UDim2.fromOffset(46, 46), BackgroundColor3 = C3(255, 255, 255), Text = "", AutoButtonColor = false, BorderSizePixel = 0 }, gui)
    corner(orb, 23); grad(orb, Th.a, Th.b, 45); txt(orb, "A", 0, 0, 46, 46, 22, Th.dark, B, Enum.TextXAlignment.Center)
    local moved = draggable(orb, orb)
    local hud = mk("Frame", { Name = "Hud", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 10), Size = UDim2.fromOffset(390, 30), BackgroundColor3 = Th.bg, BackgroundTransparency = 0.12, BorderSizePixel = 0, Visible = false }, gui)
    corner(hud, 15); stroke(hud, Th.a, 1, 0.55); local hudT = txt(hud, "", 14, 0, 362, 30, 12, Th.text, M_, Enum.TextXAlignment.Center)
    function Ui.show(v) win.Visible = v; hud.Visible = not v and Brain.any() end
    on(orb.Activated, function() if not moved() then Ui.show(not win.Visible) end end)
    on(Sv.UserInputService.InputBegan, function(i, busy) if not busy and i.KeyCode == Enum.KeyCode.RightShift then Ui.show(not win.Visible) end end)
    topBtn(W_ - SIDE - 80, "–", Th.dim, function() Ui.show(false) end)
    local armed = 0
    topBtn(W_ - SIDE - 46, "X", Th.bad, function() if os.clock() < armed then X.close() else armed = os.clock() + 3; notify("ปิดสคริปต์?", "กด X อีกครั้งใน 3 วิ เพื่อปิดทั้งหมด", "bad") end end)
    box(topBtn(W_ - SIDE - 114, "", Th.gold, function() X.stopAll(); notify("หยุดทุกอย่างแล้ว", "ปิดงานออโต้ทั้งหมด") end), 9, 9, 10, 10, Th.gold, 2)
    function Ui.tick()
        local busy = Brain.any() or X.manual ~= nil
        Ui.statusL.Text = X.status; dot.BackgroundColor3 = X.err and os.clock() < (X.errAt or 0) and Th.bad or busy and Th.ok or Th.dim
        if not win.Visible then hud.Visible = busy; hudT.Text = X.status .. "  •  Lv." .. level() .. "  •  ฆ่า " .. F.kills .. "  •  " .. comma(St.marks) .. " Marks" end
        local P = win.Visible and Ui.pages[Ui.cur]; if P and P.tick then P.tick() end
    end
end
---------------------------------------------------------------- เนื้อหาแต่ละหน้า
local OFFKEYS = { "farm", "boss", "quest", "chest", "sell", "upgrade", "craft", "dismantle", "arrows", "pray", "equip", "tree", "bind", "mail", "trade", "spinRace", "spinLineage", "spinBlessing", "fly", "bossHop", "kaitun" }
function X.stopAll() for _, k in OFFKEYS do if Cfg[k] then X.set(k, false) end end; X.manual = nil; X.epoch += 1 end
local KAITUN = { "farm", "boss", "quest", "chest", "loot", "equip", "dodge", "skills", "bind", "tree", "mail", "passClaim", "nextWorld", "sanct", "sell", "upgrade", "arrows", "pray", "autoLevel", "m1", "fast", "gather", "spinRace", "spinLineage", "spinBlessing", "antiAfk", "rejoin", "autorun", "autoEnter" }
X.hook.kaitun = function(v)
    if not v then X.stopAll(); return end
    X.K.coded = nil; table.clear(T.miss)
    local all = {}; for k in DEFAULTS.treePick do all[k] = true end; X.set("treePick", all) -- สกิลทรีครบทุกสาย
    if not Cfg.kaiMove then Cfg.kaiMove = true; X.set("moveMode", "บินลื่นๆ"); X.set("speed", 100) end -- ตั้งให้ครั้งแรกครั้งเดียว ปรับเองทีหลังได้
    for _, k in KAITUN do if not Cfg[k] and not Cfg.kaiOff[k] then X.set(k, true) end end
end
function X.touch(k, v) -- จำว่าผู้ใช้ปิดอะไรเอง ไก่ตันรอบหน้าจะไม่เปิดทับ
    if not table.find(KAITUN, k) or k == "farm" or k == "autoLevel" or (not Cfg.kaitun and (k == "boss" or k == "quest")) then return end
    Cfg.kaiOff = table.clone(Cfg.kaiOff); Cfg.kaiOff[k] = not v or nil; Store.dirty = true
end
do
    local Th, C3 = Ui.Th, Color3.fromRGB
    local RC = { Common = C3(190, 198, 215), Uncommon = C3(120, 220, 140), Rare = C3(110, 170, 255), Epic = C3(200, 130, 255), Legendary = C3(255, 190, 90) }
    ---- หน้าหลัก
    local P = Ui.page("home", "🏠", "หน้าหลัก", "ภาพรวมและสถิติรอบนี้")
    do
        local top = Ui.card(P, 1, nil, true)
        local tiles, w = {}, (top.w - 20 - 24) / 4
        for i, v in { { "เลเวล", Th.a }, { "Marks", Th.gold }, { "มอนที่ล้ม", Th.ok }, { "บอสที่ล้ม", Th.bad } } do
            local f = Instance.new("Frame"); f.Position = UDim2.fromOffset(10 + (i - 1) * (w + 8), 10); f.Size = UDim2.fromOffset(w, 66); f.BackgroundColor3 = Th.row; f.BorderSizePixel = 0; f.Parent = top.f
            local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, 10); c.Parent = f
            local function t(y, h, size, color, font) local l = Instance.new("TextLabel"); l.BackgroundTransparency = 1; l.Position = UDim2.fromOffset(12, y); l.Size = UDim2.fromOffset(w - 18, h); l.TextSize = size; l.TextColor3 = color; l.Font = font; l.TextXAlignment = Enum.TextXAlignment.Left; l.TextTruncate = Enum.TextTruncate.AtEnd; l.Text = ""; l.Parent = f; return l end
            t(7, 15, 11, Th.dim, Enum.Font.Gotham).Text = v[1]
            tiles[i] = { t(21, 24, 18, v[2], Enum.Font.GothamBold), t(46, 14, 10.5, Th.dim, Enum.Font.Gotham) }
        end
        top.h = 76
        local k = Ui.card(P, 1, "ไก่ตัน")
        Ui.toggle(k, "kaitun", "เปิดไก่ตัน (ทำให้หมด)", "เริ่มจากตัวใหม่เลเวล 1 ได้เลย"); local kt = Ui.note(k, "", 7)
        Ui.choice(k, "moveMode", "วิธีไป", { "วาร์ปทันที", "บินลื่นๆ", Mv.NAT })
        Ui.toggle(k, "safe", "ยืนจุดที่มอนตีไม่ถึง", "ลอยเหนือหัวมอน เราตีถึง มันตีไม่ถึง")
        Ui.toggle(k, "kaiRest", "ไก่ตัน: เลือดน้อยหนีไปพัก", "ปิดไว้ = ตีจนตาย เกิดใหม่แล้วกลับไปตีต่อ")
        Ui.toggle(k, "fast", "ตีเร็วสุด", "ฟันต่อเนื่องเท่าที่เกมให้ฟันได้"); Ui.toggle(k, "gather", "รวมมอน", "ล่อมอนมากองแล้วตีทีเดียว")
        Ui.slider(k, "questRound", "ทำเควสรอบละ", 1, 15, 1, " อัน"); Ui.slider(k, "bossRound", "แล้วตีบอส", 1, 10, 1, " ตัว")
        Ui.toggle(k, "bossFocus", "เลเวลสูงแล้วเน้นตีบอส", "บอสเกิดเมื่อไหร่ไปตีก่อนเควส"); Ui.slider(k, "bossFocusLv", "เริ่มเน้นบอสตอนเลเวล", 1, 200, 1, ""); Ui.toggle(k, "tower", "ตีบอสในหอคอยทุกตัว", "ทำเฉพาะตอนปิด ไปโลกใหม่ให้เอง"); Ui.toggle(k, "sanct", "ตีบอสในหอคอยน้ำแข็ง", "ขึ้นไปเองเมื่อเลเวลและประตูพร้อม")
        Ui.toggle(k, "bossEnd", "ตีบอสจนกว่าจะตาย", "บอสในแมพ: ตายก็กลับไปตีต่อ ไม่ข้าม"); Ui.slider(k, "kaiGap", "ไก่ตัน: ตีบอสสูงกว่าเราได้", 0, 30, 1, " เลเวล")
        Ui.choice(k, "skillMode", "ใช้สกิล", { "เฉพาะบัฟ", "ทั้งหมด", "เลือกเอง" })
        Ui.toggle(k, "bossSpawn", "ตั้งจุดเกิดใกล้บอสก่อนตี", "ใช้บีคอนที่ใกล้สุด ตีเสร็จคืนที่เดิม"); Ui.toggle(k, "reviveBoss", "ตายตอนสู้บอสให้คืนชีพ", "ใช้คริสตัลที่มี หมดแล้วเกิดใหม่ธรรมดา"); Ui.slider(k, "reviveAt", "เริ่มคืนชีพตอนตายครั้งที่", 1, 10, 1, "")
        Ui.toggle(k, "kaiUpMax", "ไก่ตัน: ตีบวกอาวุธจนสุด", "ตีอาวุธที่ถือถึง +20 หรือจนของหมด")
        Ui.slider(k, "speed", "ความเร็วบิน", 40, 400, 10, " ม./วิ")
        Ui.toggle(k, "autoEnter", "เข้าเกมเองจากหน้าล็อบบี้", "เลือกเซฟ กดเล่น แล้วเริ่มฟาร์มต่อเลย")
        Ui.choice(k, "slot", "เซฟที่จะเข้า", { "เล่นล่าสุด", "ช่อง 1", "ช่อง 2", "ช่อง 3", "ช่อง 4" })
        local a = Ui.card(P, 1, "เริ่มเร็ว")
        Ui.note(a, "เปิดชุดแนะนำ: ฟาร์มตามเลเวล + บอส + เควส + กล่อง + เก็บของ + ใส่ของดีสุด + หลบสกิล + พักเลือด", 2)
        Ui.button(a, "เปิดชุดแนะนำ", function()
            for _, k in { "farm", "boss", "quest", "chest", "loot", "equip", "dodge", "retreat", "skills", "antiAfk", "autoLevel", "m1", "fast" } do if not Cfg[k] then X.set(k, true) end end
            notify("เปิดชุดแนะนำแล้ว", "ปรับเพิ่มได้ในแต่ละหน้า", "gold")
        end, "main")
        Ui.button(a, "หยุดทุกอย่าง", function() X.stopAll(); notify("หยุดทุกอย่างแล้ว", "ปิดงานออโต้ทั้งหมด") end, "bad")
        local b = Ui.card(P, 1, "เควสที่ถืออยู่"); local ql = Ui.lines(b, 3)
        local c = Ui.card(P, 2, "บันทึกล่าสุด"); local ll = {}
        for i = 1, 9 do ll[i] = Ui.note(c, "", 1); ll[i].TextWrapped = false; ll[i].TextTruncate = Enum.TextTruncate.AtEnd end
        P.tick = function()
            kt.Text = X.K.text() .. (Cfg.kaitun and D("Progression") and "\nโลกถัดไป: " .. (X.N.why() or "กำลังไป") or "")
            local lv, xp = level(), DV(0, "Progression", "Experience"); local need = 0
            local PR = G.mod("Data.Progression"); if PR and PR.GetRequiredExperience then local ok, n = G.call(PR.GetRequiredExperience, lv); if ok then need = n end end
            tiles[1][1].Text = tostring(lv); tiles[1][2].Text = need > 0 and ("EXP %d%% • +%s/ชม."):format(math.min(100, xp / need * 100), comma(St.rate(St.xp))) or "+" .. comma(St.xp)
            tiles[2][1].Text = comma(marks()); tiles[2][2].Text = "+" .. comma(St.marks) .. " • " .. comma(St.rate(St.marks)) .. "/ชม."
            tiles[3][1].Text = comma(F.kills); tiles[3][2].Text = "รันมาแล้ว " .. clock(os.clock() - St.t0)
            tiles[4][1].Text = comma(F.bossKills); local up = 0; for _, q in W.bosses() do if q.alive and not q.guess then up += 1 end end; tiles[4][2].Text = "ตอนนี้เกิดอยู่ " .. up .. " ตัว"
            local i = 0
            for _, q in Q.active() do if i < 3 then i += 1; local o = q.def.Objective; ql[i].a.Text = q.def.Name; ql[i].b.Text = type(o) == "table" and o.Count and (math.floor(q.got) .. "/" .. o.Count) or ""; ql[i].d.BackgroundColor3 = Th.a end end
            for n = i + 1, 3 do ql[n].a.Text = "ว่าง"; ql[n].b.Text = ""; ql[n].d.BackgroundColor3 = Th.line end
            if P.lv ~= X.logVer then P.lv = X.logVer; for n = 1, 9 do local v = X.log[n]; ll[n].Text = v and (v[1] .. "  " .. v[2]) or (n == 1 and "ยังไม่มีอะไรเกิดขึ้น" or ""); ll[n].TextColor3 = v and (v[3] == "gold" and Th.gold or v[3] == "bad" and Th.bad or v[3] == "ok" and Th.ok) or Th.dim end end
        end
    end
    ---- ฟาร์มมอน
    P = Ui.page("farm", "⚔️", "ฟาร์มมอน", "ตีมอน เก็บของ หลบสกิล")
    do
        local a = Ui.card(P, 1, "ฟาร์ม")
        Ui.toggle(a, "farm", "ออโต้ฟาร์มมอน", "บินไปหาแล้วตีจนตาย วนไปเรื่อยๆ")
        Ui.toggle(a, "autoLevel", "เลือกมอนตามเลเวลให้เอง", "ตัวเลเวลสูงสุดที่ตีไหว")
        Ui.slider(a, "levelGap", "ตีมอนสูงกว่าเราได้", 0, 20, 1, " เลเวล")
        Ui.toggle(a, "swimmers", "ตีมอนในน้ำด้วย")
        local b = Ui.card(P, 1, "การโจมตี")
        Ui.toggle(b, "m1", "ตีอัตโนมัติ", "สั่งในเกมตรงๆ ไม่ใช้เมาส์"); Ui.toggle(b, "fast", "ตีเร็วสุด", "ฟันต่อเนื่องไม่มีช่วงว่าง คอมโบไม่ขาด")
        Ui.toggle(b, "gather", "รวมมอน", "ล่อมอนใกล้ๆ มากองแล้วตีทีเดียว"); Ui.slider(b, "gatherMax", "รวมทีละไม่เกิน", 2, 8, 1, " ตัว")
        Ui.toggle(b, "skills", "ใช้สกิลอัตโนมัติ", "ใช้สกิลที่อยู่บนแถบ ตามคูลดาวน์จริง")
        Ui.choice(b, "pos", "จุดยืน", { "ลอยเหนือหัว", "ด้านหลัง", "วนรอบตัว" }); Ui.slider(b, "height", "ความสูงเหนือหัว", 2, 6.5, 0.5, " ม."); Ui.slider(b, "dist", "ระยะห่างจากตัว", 1, 6, 0.5, " ม.")
        local c = Ui.card(P, 2, "เอาตัวรอด / เก็บของ")
        Ui.toggle(c, "dodge", "หลบสกิลอัตโนมัติ", "ออกนอกวงแดง และเบี่ยงหลบลูกไฟ"); Ui.toggle(c, "retreat", "เลือดน้อยหนีไปพัก", "ตอนเปิดไก่ตัน ใช้สวิตช์ที่หน้าหลักแทน"); Ui.slider(c, "hpLow", "พักเมื่อเลือดต่ำกว่า", 10, 80, 5, "%"); Ui.slider(c, "hpBack", "กลับไปตีเมื่อเลือดถึง", 40, 100, 5, "%")
        Ui.toggle(c, "loot", "เก็บของที่ดรอป")
        local d = Ui.card(P, 2, "เลือกมอนเอง")
        Ui.note(d, "ใช้ตอนปิด \"เลือกมอนตามเลเวล\"", 1)
        local build = Ui.chips(d, "mobs", function() local t = {}; for _, m in W.types() do table.insert(t, { m, "Lv." .. W.lv(m) .. " " .. W.name(m) }) end; return t end, 2)
        P.show = build
    end
    ---- บอส
    P = Ui.page("boss", "👑", "บอส", "เวลาเกิดบอสและออโต้ล่าบอส")
    do
        local a = Ui.card(P, 1, "ล่าบอส")
        Ui.toggle(a, "boss", "ออโต้ล่าบอส", "เกิดเมื่อไหร่ไปตีทันที"); Ui.slider(a, "bossGap", "ตีบอสสูงกว่าเราได้", 0, 60, 1, " เลเวล"); Ui.choice(a, "bossOrder", "ลำดับ", { "เลเวลสูงก่อน", "เลเวลต่ำก่อน", "ใกล้ก่อน" })
        Ui.toggle(a, "bossFocus", "เลเวลสูงแล้วเน้นตีบอส", "บอสเกิดเมื่อไหร่ไปตีก่อนเควส"); Ui.slider(a, "bossFocusLv", "เริ่มเน้นบอสตอนเลเวล", 1, 200, 1, ""); Ui.toggle(a, "tower", "ตีบอสในหอคอยทุกตัว", "ทำเฉพาะตอนปิด ไปโลกใหม่ให้เอง"); Ui.toggle(a, "sanct", "ตีบอสในหอคอยน้ำแข็ง", "ขึ้นไปเองเมื่อเลเวลและประตูพร้อม")
        Ui.toggle(a, "bossLow", "ข้ามบอสที่เลเวลต่ำไป", "ต่ำกว่าเรา 10 เลเวล ได้รางวัลแค่ 1 ใน 4"); Ui.toggle(a, "bossHop", "บอสหมดแล้วย้ายเซิร์ฟ"); Ui.slider(a, "bossHopMin", "ย้ายเมื่อต้องรอเกิน", 1, 30, 1, " นาที")
        Ui.toggle(a, "bossEnd", "ตีบอสจนกว่าจะตาย", "บอสในแมพ: ตายก็กลับไปตีต่อ ไม่ข้าม")
        Ui.toggle(a, "bossSpawn", "ตั้งจุดเกิดใกล้บอสก่อนตี", "ใช้บีคอนที่ใกล้สุด ตีเสร็จคืนที่เดิม"); Ui.toggle(a, "reviveBoss", "ตายตอนสู้บอสให้คืนชีพ", "ใช้คริสตัลที่มี หมดแล้วเกิดใหม่ธรรมดา"); Ui.slider(a, "reviveAt", "เริ่มคืนชีพตอนตายครั้งที่", 1, 10, 1, ""); Ui.toggle(a, "bossGiveUp", "ตีไม่ไหวให้ข้ามไปก่อน", "บอสฟื้นทันเราตี = ไปฟาร์มอย่างอื่น"); Ui.slider(a, "bossRetry", "กลับมาลองใหม่ทุก", 5, 60, 5, " นาที")
        Ui.button(a, "ลองบอสที่ข้ามไว้ใหม่ตอนนี้", function() local n = 0; for t in Cfg.weak do n += 1; Cfg.weak[t] = nil; F.prog[t] = nil end; Store.dirty = true; X.epoch += 1; notify("บอสที่ข้ามไว้", n > 0 and ("กลับไปลอง " .. n .. " ตัว") or "ไม่มีตัวที่ข้ามไว้") end)
        local b = Ui.card(P, 1, "เลือกเฉพาะตัว"); Ui.note(b, "ไม่เลือกเลย = ตีทุกตัวที่เลเวลถึง", 1)
        local build = Ui.chips(b, "bosses", function() local t = {}; for _, m in W.bosses() do table.insert(t, { m.key, "Lv." .. m.lv .. " " .. m.name }) end; return t end, 2)
        local c = Ui.card(P, 2, "เวลาเกิด"); local ln = Ui.lines(c, 12)
        P.show = build
        P.tick = function()
            local l = W.bosses()
            for i = 1, 12 do local q = l[i]; ln[i].r.Visible = q ~= nil; if q then ln[i].a.Text = q.name; local st = B.state(q); ln[i].b.Text = st; local up = st == "เกิดอยู่" or st == "พร้อมไปหา"; ln[i].b.TextColor3 = up and Th.ok or Th.dim; ln[i].d.BackgroundColor3 = up and Th.ok or Th.line end end
        end
    end
    ---- เควส
    P = Ui.page("quest", "📜", "เควส", "รับเควส ทำเควส เปิดกล่องให้เอง")
    do
        local a = Ui.card(P, 1, "ออโต้เควส")
        Ui.toggle(a, "quest", "ออโต้เควสกระดาน", "รับเควสก่อนตีเสมอ ทั้งมอนและบอส"); Ui.toggle(a, "questFirst", "สลับเควสกับบอสเป็นรอบ", "ปิด = บอสเกิดเมื่อไหร่ไปตีก่อนเสมอ"); Ui.slider(a, "questRound", "ทำเควสรอบละ", 1, 15, 1, " อัน"); Ui.slider(a, "bossRound", "แล้วตีบอส", 1, 10, 1, " ตัว"); Ui.toggle(a, "bossQuestOnly", "ตีเฉพาะบอสที่มีเควส", "ตัวที่เกมไม่มีเควสให้เลย ก็ยังไปตี"); Ui.toggle(a, "questBoss", "ทำเควสบอส แม้ปิดออโต้บอส"); Ui.toggle(a, "chest", "เปิดกล่องเควสของเรา")
        local b = Ui.card(P, 1, "ระดับเควสที่รับ"); Ui.chips(b, "questTiers", function() return { { "F", "F" }, { "C", "C" }, { "B", "B" }, { "A", "A" }, { "S", "S" } } end, 5)
        local c = Ui.card(P, 2, "เควสที่รับได้ตอนนี้"); local ln = Ui.lines(c, 8); local nt = Ui.note(c, "", 1)
        P.tick = function()
            if os.clock() < (P.at or 0) then return end; P.at = os.clock() + 2
            local l, seen = {}, {}; for _, q in Q.offers() do if not seen[q.id] then seen[q.id] = true; table.insert(l, q) end end; for i = 1, 8 do local q = l[i]; ln[i].r.Visible = q ~= nil; if q then ln[i].a.Text = q.name; ln[i].b.Text = "ระดับ " .. q.tier; ln[i].d.BackgroundColor3 = Th.gold end end
            local QD = G.mod("Data.Quests"); local ok, s; if QD and QD.SecondsLeft then ok, s = G.call(QD.SecondsLeft, now()) end
            nt.Text = (#l == 0 and "ไม่มีเควสที่ตรงเงื่อนไข • " or "") .. (ok and tonumber(s) and "เปลี่ยนรอบใน " .. clock(s) or "")
        end
    end
    ---- ของ
    P = Ui.page("items", "🎒", "ไอเทม", "ใส่ของดีสุด ขายของ รับจดหมาย")
    do
        local rl = function() local t = {}; for _, r in { "Common", "Uncommon", "Rare", "Epic" } do table.insert(t, { r, r, RC[r] }) end; return t end
        local a = Ui.card(P, 1, "สวมใส่")
        Ui.toggle(a, "equip", "ใส่ของดีที่สุดให้เอง", "อาวุธ เกราะ เครื่องประดับ 2 ช่อง"); Ui.toggle(a, "equipClass", "ใช้อาวุธแบบเดิมเท่านั้น", "ไม่สลับสายอาวุธ"); Ui.toggle(a, "keepWeapon", "ไม่เปลี่ยนอาวุธให้", "ถือเล่มที่เราเลือกใส่เอง")
        Ui.button(a, "ใส่ของดีสุดตอนนี้", function() local n = I.equip(); notify("ใส่ของแล้ว", n > 0 and ("เปลี่ยน " .. n .. " ชิ้น") or "ใส่ดีที่สุดอยู่แล้ว") end)
        local b = Ui.card(P, 1, "อื่นๆ"); Ui.toggle(b, "mail", "รับจดหมายอัตโนมัติ"); Ui.toggle(b, "passClaim", "รับรางวัล Battle Pass ให้เอง"); Ui.toggle(b, "passBoost", "รับบูสต์ 3 เท่าด้วย", "นับเวลาทันที เลยรับเฉพาะตอนฟาร์ม")
        Ui.button(b, "รับรางวัล Battle Pass ตอนนี้", function() local n, why, saved = T.pass(true); if n == 0 then notify(why and "ยังรับไม่ได้" or "ไม่มีรางวัลค้าง", why or ((saved or 0) > 0 and "เหลือบูสต์ " .. saved .. " อัน (ปิดรับบูสต์ไว้)" or "ขั้นที่ถึงรับครบแล้ว"), why and "bad" or nil) end end)
         Ui.toggle(b, "arrows", "ซื้อลูกธนูเมื่อใกล้หมด", "เฉพาะตอนถือธนู ครั้งละ 100 ดอก"); Ui.slider(b, "arrowMin", "ซื้อเมื่อเหลือน้อยกว่า", 10, 300, 10, " ดอก")
        local c = Ui.card(P, 2, "ขายของ")
        Ui.toggle(c, "sell", "ขายของอัตโนมัติ", "บินไปขายที่ร้านแล้วกลับมาทำต่อ"); Ui.slider(c, "sellAt", "ขายเมื่อมีของครบ", 1, 100, 1, " ชิ้น"); Ui.toggle(c, "keepHigh", "เก็บของที่เลเวลเรายังไม่ถึง")
        Ui.note(c, "ระดับที่ขาย", 1); Ui.chips(c, "sellRar", rl, 2)
        local d = Ui.card(P, 2, "ชนิดที่ขาย"); Ui.chips(d, "sellCat", function() return { { "Weapons", "อาวุธ" }, { "Armors", "เกราะ" }, { "Accessories", "ประดับ" } } end, 3)
        local nt = Ui.note(d, "", 2)
        Ui.button(d, "ขายตอนนี้", function() local _, n = I.junk(Cfg.sellRar, Cfg.sellCat); if n == 0 then notify("ไม่มีของให้ขาย", "ตามระดับที่เลือกไว้") return end; X.manualJob("sell", function() local k, why = I.sell(); notify(k > 0 and "ขายแล้ว" or "ขายไม่ได้", k > 0 and (k .. " ชิ้น") or why or "ดูบันทึกหน้าหลัก", k > 0 and "gold" or "bad") end) end, "main")
        P.tick = function() local l, n = I.junk(Cfg.sellRar, Cfg.sellCat); local m = 0; for _, g in l do m += #g.keys * g.price end; nt.Text = ("ขายได้ %d ชิ้น ประมาณ %s Marks\nไม่ขายของที่ใส่ ล็อก กดหัวใจ หรือตีบวก"):format(n, comma(m)) end
    end
    ---- ตีบวก
    P = Ui.page("forge", "🔨", "ตีบวก / คราฟ", "งานที่โรงตีเหล็ก")
    do
        local a = Ui.card(P, 1, "ตีบวกอาวุธที่ถือ"); local info = Ui.note(a, "", 3, Th.text)
        Ui.toggle(a, "upgrade", "ตีบวกอัตโนมัติ", "ใช้คริสตัล 1 ชิ้นต่อครั้ง ติดหรือไม่ก็เสีย"); Ui.slider(a, "upTo", "ตีจนถึง +", 1, 20, 1); Ui.toggle(a, "kaiUpMax", "ไก่ตัน: ตีบวกอาวุธจนสุด", "ตอนเปิดไก่ตัน ไม่สนตัวเลขด้านบน"); Ui.slider(a, "reserve", "เหลือ Marks ไว้อย่างน้อย", 0, 20000, 250)
        local b = Ui.card(P, 1, "ย่อยอาวุธเป็นคริสตัล"); Ui.toggle(b, "dismantle", "ย่อยอัตโนมัติ", "ครั้งละ 500 Marks")
        Ui.chips(b, "disRar", function() local t = {}; for _, r in { "Common", "Uncommon", "Rare", "Epic" } do table.insert(t, { r, r, RC[r] }) end; return t end, 2)
        local c = Ui.card(P, 2, "คราฟของ"); local need = Ui.note(c, "", 5, Th.text)
        Ui.toggle(c, "craft", "คราฟเมื่อของครบ", "ของที่ร้านมีขายจะไปซื้อให้เอง"); Ui.note(c, "เลือกสูตร (เฉพาะที่เลเวลใกล้เรา)", 1)
        P.show = Ui.chips(c, "craftId", function()
            local t, l = U.recipes(), {}; table.sort(t, function(a, b) if a.lv == b.lv then return a.id < b.id end return a.lv > b.lv end)
            for _, r in t do if (r.lv <= level() + 5 or r.id == Cfg.craftId) and U.here(r.id) and #l < 30 then table.insert(l, { r.id, "Lv." .. r.lv .. " " .. r.name, RC[r.rar] }) end end
            return l
        end, 2)
        P.tick = function()
            local w, why = U.weapon(), nil; local _, y = U.canUp(); why = y
            info.Text = w and ("%s +%d (%s)\nโอกาสติด %d%% • ค่าตี %s Marks • คริสตัล %d\n%s"):format(w.name, w.lv, w.rar, w.chance * 100 + 0.5, w.fee < 1e9 and comma(w.fee) or "-", w.crystal and DV(0, "Inventory", "Materials", w.crystal) or 0, why and "ยังตีไม่ได้: " .. why or "พร้อมตี") or "ยังไม่ได้ถืออาวุธ"
            local R = G.mod("Data.Recipes"); local r = R and R.List and R.List[Cfg.craftId]
            if r then local t = { "ค่าคราฟ " .. comma(r.Marks or 0) .. " Marks" }; for i, m in r.Materials do if i <= 4 then table.insert(t, ("%s %d/%d"):format(m[1], DV(0, "Inventory", "Materials", m[1]), m[2])) end end; need.Text = table.concat(t, "\n") else need.Text = "ยังไม่ได้เลือกสูตร\nกดเลือกจากรายการด้านล่าง" end
        end
    end
    ---- สกิล / สุ่ม
    P = Ui.page("skill", "✨", "สกิล / สุ่ม", "ปลดสกิล ใส่ปุ่ม สุ่มเผ่า")
    do
        local a = Ui.card(P, 1, "สกิลทรี")
        Ui.toggle(a, "tree", "ปลดสกิลทรีอัตโนมัติ", "ใช้แต้มที่มี ปลดสกิลโจมตีก่อน"); Ui.chips(a, "treePick", function() return { { "Weapon", "อาวุธ" }, { "Race", "เผ่า" }, { "Blessing", "พร" }, { "Movement", "เคลื่อนที่" }, { "Ki", "Ki" } } end, 3)
        Ui.toggle(a, "bind", "ใส่ปุ่มให้สกิลใหม่เอง", "สกิลต้องมีปุ่มก่อน ถึงจะใช้อัตโนมัติได้")
        local b = Ui.card(P, 1, "เลือกสกิลที่ใช้อัตโนมัติ")
        Ui.toggle(b, "skills", "ใช้สกิลอัตโนมัติ"); Ui.choice(b, "skillMode", "ใช้แบบไหน", { "เฉพาะบัฟ", "ทั้งหมด", "เลือกเอง" })
        Ui.note(b, "กดชื่อสกิลด้านล่างเพื่อเปิด/ปิดทีละอัน\nปุ่มที่สว่าง = จะใช้", 2)
        local function group(title, want)
            return Ui.chips(Ui.card(P, 1, title), "skillPick", function() T.syncPick(); local t = {}; for _, s in T.picks() do if want == (s.k == "buff" or s.k == "heal") then table.insert(t, { s.id, s.name }) end end; return t end, 2)
        end
        local g1, g2 = group("บัฟ / ฟื้นเลือด", true), group("สกิลโจมตี / อื่นๆ", false)
        local function build() g1(); g2() end
        X.hook.skillMode = function() T.lists = nil; build() end
        X.hook.skillPick = function() T.lists = nil; if Cfg.skillMode ~= "เลือกเอง" then X.set("skillMode", "เลือกเอง") end end
        P.show = build
        local c = Ui.card(P, 2, "สุ่ม (ใช้เฉพาะสิทธิ์ฟรีที่มี)"); local nt = Ui.note(c, "", 3, Th.text)
        local rr = { "Rare", "Epic", "Legendary", "Divine", "Mythic" }
        Ui.toggle(c, "spinRace", "สุ่มเผ่า"); Ui.choice(c, "spinRaceMin", "หยุดเมื่อได้", rr); Ui.toggle(c, "spinLineage", "สุ่มตระกูล"); Ui.choice(c, "spinLineageMin", "หยุดเมื่อได้", rr); Ui.toggle(c, "spinBlessing", "สุ่มพร"); Ui.choice(c, "spinBlessingMin", "หยุดเมื่อได้", rr)
        Ui.note(c, "สุ่มได้ที่หน้าล็อบบี้เท่านั้น จะสุ่มให้ก่อนเข้าเกม\nถึงระดับที่ตั้ง หรือสิทธิ์หมด = เข้าเกมเลย", 2, Th.gold)
        Ui.button(c, "กลับไปสุ่มที่ล็อบบี้", function()
            if not (T.short("spinRace") or T.short("spinLineage") or T.short("spinBlessing")) then notify("ไม่มีอะไรให้สุ่ม", "เปิดสวิตช์สุ่มก่อน หรือได้ถึงระดับที่ตั้ง/สิทธิ์หมดแล้ว"); return end
            if LP:GetAttribute("InCreator") == true or LP:GetAttribute("InSlotMenu") == true then notify("อยู่ล็อบบี้แล้ว", "เดี๋ยวสุ่มให้เอง"); return end
            H.queue(true); H.rejoin()
        end)
        P.tick = function() local t = {}; for _, k in T.SPINS do local s = SPIN[k]; local r, n = T.rarity(s, DV("", s.cur)); table.insert(t, ("%s: %s%s • เหลือ %d ครั้ง"):format(s.th, n ~= "" and tostring(n) or "ไม่มี", r and " (" .. r .. ")" or "", T.rolls(s))) end; nt.Text = table.concat(t, "\n") end
    end
    ---- เดินทาง
    P = Ui.page("travel", "🧭", "เดินทาง", "บินไปจุดต่างๆ และเปิดบีคอน")
    do
        local a = Ui.card(P, 1, "การเคลื่อนที่"); Ui.choice(a, "moveMode", "วิธีไป", { "วาร์ปทันที", "บินลื่นๆ", Mv.NAT }); Ui.slider(a, "speed", "ความเร็วบิน", 40, 400, 10, " ม./วิ"); Ui.note(a, "แบบในเกม = วิ่งบนพื้นและยืนสู้ ไม่กินสตามินา แต่ช้ากว่าบิน ทางที่เดินไม่ได้จะลอยข้ามให้", 2, Th.gold)
        local nw = Ui.card(P, 1, "โลกถัดไป")
        Ui.toggle(nw, "nextWorld", "ไปโลกใหม่ให้เอง", "ล้มบอสในหอคอย เปิดประตู แล้วข้ามไป"); local nt = Ui.note(nw, "", 5)
        Ui.button(nw, "ไปโลกถัดไปตอนนี้", function() X.manualJob("world", function() X.N.wait = 0; X.N.step(); if X.N.note ~= "" then notify("ไปโลกถัดไปไม่สำเร็จ", X.N.note, "bad") end end) end, "main")
        P.tick = function() nt.Text = X.N.text() end
        local b = Ui.card(P, 1, X.here("pray") and "บีคอน / สวดมนต์" or "บีคอน")
        Ui.button(b, "ไปเปิดบีคอนทุกจุดในโลกนี้", function() X.manualJob("attune", function() local n = T.attune(); notify("เปิดบีคอนเสร็จ", "เปิดใหม่ " .. n .. " จุด", "gold") end) end, "main")
        Ui.toggle(b, "pray", "สวดมนต์เมื่อครบเวลา", "ชั้น 1 ทุก 12 ชม. ได้กล่อง"); Ui.button(b, "หยุดเดินทาง", function() X.epoch += 1; X.manual = nil; task.wait(0.2); if not Brain.any() then Mv.release() end end, "bad")
        local c = Ui.card(P, 2, "ไปที่ (โลก " .. floorNo() .. ")")
        local function fly(n, p) if W.shut(p) then notify("ยังไปไม่ได้", "ต้องล้ม Rimefang Alpha ก่อน ทะเลน้ำแข็งถึงจะเปิด", "bad"); return end; X.manualJob("go", function() say("กำลังไป " .. n); if Mv.goGround(p, 2) then notify("ถึงแล้ว", n) end end) end
        local list = PLACES[floorNo()] or {}
        for i, v in list do Ui.button(c, v[1], function() fly(v[1], v[2]) end, nil, (i - 1) % 2 + 1) end
        Ui.button(c, "ร้านพ่อค้าใกล้สุด", function() local p = W.stall(); if p then fly("ร้านพ่อค้า", p + Vector3.new(0, 0, 5)) else notify("ไม่เจอร้าน", "ต้องเข้าใกล้เมืองก่อน", "bad") end end)
        P.show = function() -- บีคอนจริงในแมพ
            if P.done then return end
            local known = { Emberhold = floorNo() == 2 }; for _, v in list do known[v[1]] = true end
            local bs = {}; for _, q in W.beacons() do if not known[q.name] then table.insert(bs, q) end end
            if #bs == 0 then return end; P.done = true
            for i, q in bs do Ui.button(c, q.name, function() fly(q.name, q.pos + Vector3.new(0, 0, 9)) end, nil, (i - 1) % 2 + 1) end; Ui.layout(P)
        end
    end
    ---- ผู้เล่น
    P = Ui.page("me", "👤", "ผู้เล่น / ESP", "เดินเร็ว บิน มองทะลุ")
    do
        local a = Ui.card(P, 1, "ตัวละคร"); Ui.toggle(a, "walk", "เดินเร็ว"); Ui.slider(a, "walkSpeed", "ความเร็วเดิน", 20, 120, 2); Ui.toggle(a, "infJump", "กระโดดไม่จำกัด"); Ui.toggle(a, "noclip", "เดินทะลุกำแพง"); Ui.toggle(a, "noRag", "โดนตีแล้วไม่ล้ม ไม่กระเด็น", "เลือดยังลดตามปกติ")
        Ui.toggle(a, "fly", "บิน", "เดินปกติเพื่อบินตามกล้อง Space = ขึ้น"); Ui.slider(a, "flySpeed", "ความเร็วบินเอง", 20, 250, 10)
        local b = Ui.card(P, 2, "มองทะลุ (ESP)"); Ui.toggle(b, "espBoss", "บอส"); Ui.toggle(b, "espMob", "มอน"); Ui.toggle(b, "espPlayer", "ผู้เล่น"); Ui.toggle(b, "espChest", "กล่องเควส")
        local c = Ui.card(P, 2, "ลดแลค"); Ui.toggle(c, "lowGfx", "ลดภาพ / ปิดเอฟเฟกต์"); Ui.toggle(c, "no3d", "ปิดภาพ 3D", "ประหยัดเครื่องตอนเปิดทิ้งไว้")
    end
    ---- เทรด
    P = Ui.page("trade", "🤝", "เทรด", "ส่งหรือรับของกับคนที่เลือก")
    do
        local a = Ui.card(P, 1, "เทรดอัตโนมัติ"); Ui.toggle(a, "trade", "เปิดเทรด", "เฉพาะคนที่เลือกไว้เท่านั้น"); Ui.choice(a, "tradeMode", "โหมด", { "รับของอย่างเดียว", "ส่งของให้เขา" })
        local st = Ui.note(a, "", 2)
        local w = Ui.card(P, 1, "เทรดกับใคร")
        local people = Ui.chips(w, "tradeWho", function()
            local t, seen = {}, false
            for _, p in Sv.Players:GetPlayers() do if p ~= LP then table.insert(t, { p.Name, p.DisplayName == p.Name and p.Name or p.DisplayName .. " @" .. p.Name }); seen = seen or p.Name == Cfg.tradeWho end end
            if Cfg.tradeWho ~= "" and not seen then table.insert(t, { Cfg.tradeWho, Cfg.tradeWho .. " (ไม่อยู่)" }) end
            table.sort(t, function(x, y) return x[2]:lower() < y[2]:lower() end); return t
        end, 1)
        local b = Ui.card(P, 2, "ของที่จะส่ง"); Ui.note(b, "ใช้เฉพาะโหมดส่งของ • ชนิด", 1)
        Ui.chips(b, "tradeCat", function() return { { "Weapons", "อาวุธ" }, { "Armors", "เกราะ" }, { "Accessories", "ประดับ" }, { "Auras", "ออร่า" }, { "Materials", "วัสดุ" } } end, 3)
        Ui.note(b, "ระดับ", 1); Ui.chips(b, "tradeRar", function() local t = {}; for _, r in { "Common", "Uncommon", "Rare", "Epic", "Legendary", "Divine" } do table.insert(t, { r, r, RC[r] }) end; return t end, 2)
        local tb = Ui.input(b, "จำนวน Marks ที่จะส่ง (ใส่ 0 = ไม่ส่ง)")
        Ui.button(b, "ตั้งจำนวน Marks", function() local n = tonumber((tb.Text:gsub("[,%s]", ""))); if not n or n < 0 or n ~= n or n > 1e12 then notify("ใส่เป็นตัวเลข", "เช่น 5000", "bad"); return end; X.TR.paid = nil; X.set("tradeMarks", math.floor(n)); tb.Text = "" end)
        local nt = Ui.note(b, "", 4, Th.gold)
        P.show = people
        P.tick = function()
            people(); st.Text = Cfg.trade and (X.TR.note ~= "" and X.TR.note or "กำลังทำงาน") or "เลือกคนก่อน แล้วค่อยเปิด"
            local l = X.TR.bag(); local s = {}; for i = 1, math.min(3, #l) do s[i] = l[i].name .. (l[i].amount and " x" .. l[i].amount or "") end
            nt.Text = ("จะส่ง %d รายการ + %s Marks\n%s\nไม่ส่งของที่ใส่ ล็อก หรือกดหัวใจ"):format(#l, comma(Cfg.tradeMarks), #l > 0 and table.concat(s, ", ") .. (#l > 3 and " ..." or "") or "ยังไม่ได้เลือกชนิดและระดับ")
        end
    end
    ---- ตั้งค่า
    P = Ui.page("set", "⚙️", "ตั้งค่า", "โค้ด เซิร์ฟเวอร์ และการบันทึก")
    do
        local a = Ui.card(P, 1, "โค้ดของเกม"); Ui.button(a, "กรอกโค้ดทั้งหมด", function() task.spawn(T.redeemAll) end, "main"); local tb = Ui.input(a, "พิมพ์โค้ดเอง...")
        Ui.button(a, "ใช้โค้ดนี้", function() local s = trim(tb.Text):match("^%s*(.-)%s*$"); if s == "" then return end; local ok, m = T.redeem(s); notify(ok and "ใช้โค้ดได้" or "ใช้โค้ดไม่ได้", tostring(m or s), ok and "gold" or "bad"); if ok then tb.Text = "" end end)
        local b = Ui.card(P, 1, "ระบบ"); Ui.toggle(b, "antiAfk", "กันหลุดตอนไม่ขยับ", "ไม่คลิกเมาส์ ไม่แย่งหน้าจอ"); Ui.toggle(b, "rejoin", "หลุดแล้วเข้าใหม่เอง"); Ui.toggle(b, "autorun", "รันสคริปต์ต่อหลังย้ายเซิร์ฟ")
        local c = Ui.card(P, 2, "เซิร์ฟเวอร์"); Ui.button(c, "ย้ายเซิร์ฟ", function() task.spawn(H.hop) end, nil, 1); Ui.button(c, "เข้าเซิร์ฟใหม่", H.rejoin, nil, 2)
        Ui.toggle(c, "smallFirst", "รันแล้วไปเซิร์ฟคนน้อยสุดก่อน", "ย้ายครั้งเดียวตอนเริ่ม แล้วทำงานต่อให้เอง")
        local d = Ui.card(P, 2, "การตั้งค่า"); local sv = Ui.note(d, "", 2); P.tick = function() sv.Text = Store.err and ("บันทึกไม่ได้: " .. Store.err) or ("บันทึกให้เองทุกครั้งที่กดเปลี่ยน ใช้ร่วมกันทุกไอดี\n" .. (Store.at and "บันทึกล่าสุด " .. Store.at or "ยังไม่มีอะไรเปลี่ยน")); sv.TextColor3 = Store.err and Th.bad or Th.dim end; Ui.button(d, "คืนค่าเริ่มต้นทั้งหมด", function() X.stopAll(); for k, v in DEFAULTS do local n = type(v) == "table" and table.clone(v) or v; if type(v) == "table" or Cfg[k] ~= v then X.set(k, n) end end; notify("คืนค่าเริ่มต้นแล้ว", "ปิดทุกฟังก์ชัน") end)
        Ui.button(d, "ปิดสคริปต์", function() X.close() end, "bad")
        local e = Ui.card(P, 2, "วิธีใช้"); Ui.note(e, "• RightShift หรือปุ่มกลม A = ซ่อน/โชว์\n• สี่เหลี่ยมทองบนหัว = หยุดทุกอย่างทันที\n• เกมนี้มีระบบจับโกงที่แบนได้จริง สคริปต์กันให้ไม่ได้ และวาร์ปเสี่ยงกว่าบิน", 5)
    end
    for _, p in Ui.tabs do Ui.layout(p) end
    Ui.open("home")
end
---------------------------------------------------------------- ปิดสคริปต์ / เริ่มทำงาน
function X.destroy()
    if not X.alive then return end
    X.alive = false; X.epoch += 1
    pcall(Store.save)
    pcall(F.restore); pcall(Aim.off); pcall(Afk.set, false)
    local had = Mv.hold; Mv.hold = nil
    for p in Mv.parts do if p.Parent then p.CanCollide = true end end
    if had then local _, _, r = char(); if r then local g = Mv.ground(r.Position, 400); if g then r.CFrame = CFrame.new(g + V3(0, 3.5, 0)) end end end
    Cfg.lowGfx = false; pcall(X.hook.lowGfx, false); pcall(X.hook.no3d, false)
    for _, c in X.conns do pcall(function() c:Disconnect() end) end; pcall(Mv.stopWalk)
    if X.gui then X.gui:Destroy() end
    if env.__AscendiaTH == X then env.__AscendiaTH = nil end
end
guard(X, run, rivals)
X.cfg, X.Q, X.B, X.I, X.U, X.T, X.W, X.Mv, X.G, X.Ui, X.Brain, X.E, X.H, X.L = Cfg, Q, B, I, U, T, W, Mv, G, Ui, Brain, E, H, L
task.spawn(function() while X.alive do pcall(E.draw); task.wait(0.2) end end)
task.spawn(function() while X.alive do local ok, e = pcall(Ui.tick); if not ok and X.uiErr ~= e then X.uiErr = e; warn("[AscendiaTH] UI " .. tostring(e)) end; task.wait(0.3) end end)
task.spawn(function() while X.alive do task.wait(0.5); if X.alive and Store.dirty and os.clock() >= (Store.wait or 0) then Store.save(); if Store.err and not Store.told then Store.told = true; notify("บันทึกค่าไม่ได้", Store.err, "bad") end end end end)
for _, k in { "lowGfx", "no3d", "antiAfk" } do if Cfg[k] then task.spawn(X.hook[k], true) end end
if Store.from then log("ไอดีใหม่: ใช้ค่าที่ปรับไว้ล่าสุดในเครื่องนี้", "ok") end
notify("พร้อมใช้งาน", "Ascendia v" .. VERSION .. " • กด RightShift ซ่อน/โชว์", "gold")
task.spawn(function()
    local ok, e = pcall(H.first); H.busy = nil
    if not ok then warn("[AscendiaTH] small server " .. tostring(e)) end
    if X.alive then Brain.loop() end
end)
end
function start()
local ok, err = xpcall(boot, function(e) return tostring(e) .. "\n" .. debug.traceback() end)
if not ok then -- พังตอนเปิด: บอกบนจอเลย ไม่ต้องเปิดคอนโซลหา
    warn("[AscendiaTH] เปิดไม่ขึ้น v" .. VERSION .. ": " .. err)
    tell("Ascendia เปิดไม่ขึ้น", err:match("^[^\n]*"):sub(1, 180), 30)
end
end
start()
