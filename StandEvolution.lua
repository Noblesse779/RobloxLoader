-- +1 วิวัฒนาการของสแตนด์ (Stand Evolution) • ไก่ตัน
-- เขียนจากดั้มเกม 20/12 (PlaceId 85462550428477) • ใช้คำสั่งเดียวกับปุ่มของเกมทั้งหมด ไม่ปลอมผลตีมอน / ไม่ใช้คำสั่งแอดมิน
-- หลักการ (อ่านจากโค้ดเกม):
--   พลัง (Data.Power) -> เลเวล = PowerConfig.Level(พลัง)  • พลังมาจาก: ยืนในโซนกระสอบ (เซิร์ฟเช็กตำแหน่งเอง) / ตีมอน
--   เกิดใหม่ (Rebirth) ได้เมื่อเลเวล >= Progression.RebirthLevelRequirement(จำนวนเกิด) -> ตัวคูณพลัง + ปลดกระสอบแรงขึ้น
--   บอสแต่ละโซน: workspace.Worlds.WorldN.Areas.<โซน>.EnemySpawns (Part มี Gate + Level) • ชนะแล้ว Data.Gates[Gate] = true -> โซนถัดไปเปิด
--   ตีมอน/บอส = เปิด Auto Attack ของเกมเอง (SettingsController) แล้วพาไปยืนใกล้ • แร่ตกพื้นกด E เก็บ -> เดินเข้า SafeZone ฝาก -> ขายเป็นเหรียญ
--   เหรียญ (Data.Cash) -> อัปเกรดแร่ (BuyOreUpgrade: Cash/Luck/Health/Carry) + อัปเลเวลสแตนด์ (LevelStand)
local VERSION = "v2.2 • 20/12"
local env = (typeof(getgenv) == "function" and getgenv()) or _G
env.SERun = (env.SERun or 0) + 1
local RUN = env.SERun
local function alive() return env.SERun == RUN end

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local LocalPlayer = Players.LocalPlayer

local logs = {}
local function log(s)
    table.insert(logs, 1, os.date("%H:%M:%S ") .. tostring(s))
    while #logs > 14 do table.remove(logs) end
end

---------------------------------------------------------------- โมดูลของเกม
local M = {}
local function req(path)
    local ok, mod = pcall(function()
        local cur = RS
        for part in string.gmatch(path, "[^%.]+") do cur = cur:WaitForChild(part, 10) end
        return require(cur)
    end)
    if ok then return mod end
    log("โหลด " .. path .. " ไม่ได้")
    return nil
end
M.PlayerState = req("Client.Core.PlayerState")
M.Power = req("Shared.Config.PowerConfig")
M.Prog = req("Shared.Rules.Progression")
M.Rebirth = req("Shared.Config.RebirthConfig")
M.Training = req("Shared.Config.TrainingConfig")
M.Economy = req("Shared.Config.EconomyConfig")
M.Place = req("Shared.Config.PlaceConfig")
M.Teleport = req("Shared.Config.TeleportConfig")
M.Level = req("Shared.Config.LevelConfig")
M.Big = req("Shared.Util.Big")
M.Daily = req("Shared.Rules.Daily")
M.Worlds = req("Shared.WorldFolders")
M.Settings = req("Client.Controllers.SettingsController")
M.Ability = req("Shared.Config.AbilityConfig")
M.Cosmetic = req("Shared.Config.CosmeticConfig")
M.Tutorial = req("Shared.Rules.Tutorial")
M.PetCfg = req("Shared.Config.PetConfig")
M.PetRules = req("Shared.Rules.Pets")
M.ArmorCfg = req("Shared.Config.ArmorConfig")
M.Potion = req("Shared.Config.PotionConfig")
M.ForgeCfg = req("Shared.Config.ForgeConfig")
M.BossMoves = req("Shared.Config.BossMoves")
M.BossZones = req("Shared.Combat.BossZones")
M.BossCasts = req("Client.Core.BossCasts")
local Remotes = RS:WaitForChild("Remotes", 20)

---------------------------------------------------------------- ตั้งค่า (บันทึกแยกตามไอดี)
local cfg = {
    kaitun = false,
    -- ไก่ตันทำอะไรบ้าง (เปิดเป็นค่าเริ่มต้น)
    autoAttack = true, skills = true, skillGap = 0.4, hugBoss = true, hugOffset = 0, dodge = true, bossFarm = true, rebirth = true, boss = true, upgrade = true, standLevel = true, arrows = true,
    equipBest = true, pets = true, auras = true, trails = true, traits = true, spendFirst = "ออร่าก่อน (เก็บเงินรอ)", rewards = true, ores = true, sell = true, antiAfk = true,
    -- ฟาร์ม
    farmMode = "สลับ (ฝึก + ตีมอน)", trainMin = 4, mobMin = 3, mobMargin = 0,
    -- บอส
    bossPct = 100, bossRetryAdd = 10, bossTimeout = 180,
    -- แร่
    keepRarity = "Legendary", forge = true,
    -- อัปเกรด (ลำดับความสำคัญ)
    upCash = true, upLuck = true, upHealth = true, upCarry = true,
    -- เดิน
    moveMode = "วาร์ปทันที", flySpeed = 70, mvVer = 0,
    codes = "",
    tutorial = true, petHatch = true, petMax = 20, armor = true, potions = true,
    hud = true,
}
local SAVE = { dir = "SEHub", file = "SEHub/cfg_" .. tostring(LocalPlayer.UserId) .. ".json", pending = false }
local canFile = typeof(readfile) == "function" and typeof(writefile) == "function" and typeof(isfile) == "function"
pcall(function()
    if canFile and isfile(SAVE.file) then
        local t = HttpService:JSONDecode(readfile(SAVE.file))
        for k, v in pairs(type(t) == "table" and t or {}) do
            if cfg[k] ~= nil and type(cfg[k]) == type(v) then cfg[k] = v end
        end
    end
end)
-- ค่าเก่าจาก v1.0-1.1 ที่ไม่มีในตัวเลือกใหม่แล้ว -> ค่าเริ่มต้น
if cfg.moveMode ~= "วาร์ปทันที" and cfg.moveMode ~= "เดิน + วาร์ปทะลุถ้าติด" and cfg.moveMode ~= "เดินอย่างเดียว" and cfg.moveMode ~= "วาร์ปทะลุทุกอย่าง" then cfg.moveMode = "วาร์ปทันที" end
-- v2.1: ค่าเริ่มต้นเดิม (เดิน/บิน) -> วาร์ปทันที (ขอไว้ 20/12) • ทำครั้งเดียว ถ้าเปลี่ยนเองทีหลังจะไม่ทับ
if (tonumber(cfg.mvVer) or 0) < 2 then
    if cfg.moveMode == "เดิน + วาร์ปทะลุถ้าติด" then cfg.moveMode = "วาร์ปทันที" end
    cfg.mvVer = 2
end
local function save()
    if not canFile or SAVE.pending then return end
    SAVE.pending = true
    task.delay(1, function()
        SAVE.pending = false
        pcall(function()
            if typeof(makefolder) == "function" and not (typeof(isfolder) == "function" and isfolder(SAVE.dir)) then makefolder(SAVE.dir) end
            writefile(SAVE.file, HttpService:JSONEncode(cfg))
            SAVE.at = os.date("%H:%M:%S")
        end)
    end)
end

---------------------------------------------------------------- ตัวช่วย
local S = { state = "ปิดอยู่", boss = "-", farm = "-", up = "-", stand = "-", reward = "-", ore = "-", rebirth = "-",
    bossFail = {}, bossWins = 0, rebirths = 0, ups = 0, start = os.clock() }
local function data() return M.PlayerState and M.PlayerState.Data end
local function num(v)
    if type(v) == "number" then return v end
    local n = tonumber(v)
    if n then return n end
    if M.Big and M.Big.toNumber then
        local ok, r = pcall(M.Big.toNumber, v)
        if ok and tonumber(r) then return tonumber(r) end
    end
    return 0
end
local function level(d)
    d = d or data()
    if not (d and M.Power) then return 0 end
    local ok, lv = pcall(M.Power.Level, num(d.Power))
    return ok and tonumber(lv) or 0
end
local function invoke(name, ...)
    local r = Remotes and Remotes:FindFirstChild(name)
    if not (r and r:IsA("RemoteFunction")) then return nil, "ไม่มีคำสั่ง " .. name end
    local args = table.pack(...)
    local done, ok, res, extra = false, false, nil, nil
    task.spawn(function()
        ok, res, extra = pcall(function() return r:InvokeServer(table.unpack(args, 1, args.n)) end)
        done = true
    end)
    local t = os.clock() + 15
    while not done and os.clock() < t do task.wait(0.05) end
    if not done then return nil, "เซิร์ฟไม่ตอบ" end
    if not ok then return nil, tostring(res) end
    return res, extra
end
local function fire(name, ...)
    local r = Remotes and Remotes:FindFirstChild(name)
    if r and r:IsA("RemoteEvent") then pcall(r.FireServer, r, ...) end
end
local function okOf(r) return r == true or (type(r) == "table" and (r.ok == true or r.Ok == true)) end
local function msgOf(r, e)
    if okOf(r) then return "สำเร็จ" end
    if type(r) == "table" then return tostring(r.err or r.msg or r.Reason or "ไม่สำเร็จ") end
    if type(e) == "string" then return e end
    return tostring(r)
end
local function fmt(n)
    n = tonumber(n) or 0
    local units = { "", "K", "M", "B", "T", "Qd", "Qn", "Sx", "Sp", "Oc", "No", "Dc" }
    local i = 1
    while math.abs(n) >= 1000 and i < #units do n = n / 1000; i += 1 end
    return (i == 1 and tostring(math.floor(n)) or string.format("%.2f%s", n, units[i]))
end
local function root()
    local c = LocalPlayer.Character
    return c and c:FindFirstChild("HumanoidRootPart"), c and c:FindFirstChildOfClass("Humanoid")
end

---------------------------------------------------------------- แผนที่: โซน / บอส / มอน / กระสอบ
local MAP = {}
-- บอสตามลำดับโลก (PlaceConfig) + เลเวลจากจุดเกิดบอสในแมพ
function MAP.bosses()
    local list = {}
    for w = 1, 2 do
        local wc = M.Place and M.Place.Worlds and M.Place.Worlds[w]
        for _, b in ipairs(wc and wc.Bosses or {}) do
            table.insert(list, { id = b.Id, gate = b.Gate, world = w, lvl = b.Levels and b.Levels.Boss or nil })
        end
    end
    return list
end
-- ทะเบียนจุดเกิดมอน/บอสของเกม (ReplicatedStorage.EnemyPads) • มีครบทุกโซนเสมอ ไม่หายตามระยะโหลดแมพเหมือนในแมพ
function MAP.pads()
    local f = RS:FindFirstChild("EnemyPads")
    if not f then return nil end
    local raw, zoneGate = {}, {}
    for _, c in ipairs(f:GetChildren()) do
        local cf, enemy = c:GetAttribute("PadCFrame"), c:GetAttribute("Enemy")
        if typeof(cf) == "CFrame" and type(enemy) == "string" then
            local pos = cf.Position
            local w = (pos.X > 1500) and 2 or 1
            pcall(function() if M.Teleport and M.Teleport.WorldAt then w = M.Teleport.WorldAt(pos) or w end end)
            local zk = ("%d:%s:%s"):format(w, tostring(c:GetAttribute("ZoneMinZ")), tostring(c:GetAttribute("ZoneMaxZ")))
            local gate = c:GetAttribute("Gate")
            if type(gate) == "string" and gate ~= "" then zoneGate[zk] = gate else gate = nil end
            table.insert(raw, { part = { Position = pos }, enemy = enemy, gate = gate, lvl = tonumber(c:GetAttribute("Level")) or 0, world = w, zk = zk, name = c:GetAttribute("Name") })
        end
    end
    if #raw == 0 then return nil end
    for _, s in ipairs(raw) do
        local g = s.gate or zoneGate[s.zk]
        s.area = (g == "Tutorial") and "StageTutorial" or g
    end
    return raw
end
function MAP.spawns(world)
    local pads = MAP.pads()
    if pads then
        local out = {}
        for _, s in ipairs(pads) do if s.world == world then table.insert(out, s) end end
        return out
    end
    local out = {}
    local areas = M.Worlds and M.Worlds.Areas and M.Worlds.Areas(world)
    for _, area in ipairs(areas and areas:GetChildren() or {}) do
        local sp = area:FindFirstChild("EnemySpawns")
        for _, p in ipairs(sp and sp:GetChildren() or {}) do
            if p:IsA("BasePart") and p:GetAttribute("Enemy") then
                table.insert(out, { part = p, area = area:GetAttribute("AreaId"), enemy = p:GetAttribute("Enemy"),
                    gate = p:GetAttribute("Gate"), lvl = tonumber(p:GetAttribute("Level")) or 0, world = world })
            end
        end
    end
    return out
end
function MAP.bossSpawn(gate)
    for w = 1, 2 do
        for _, s in ipairs(MAP.spawns(w)) do if s.gate == gate then return s end end
    end
    return nil
end
function MAP.beaten(d, gate) return type(d.Gates) == "table" and d.Gates[gate] == true end
-- บอสตัวถัดไปที่ยังไม่ผ่าน (โลก 2 นับเมื่อโลก 1 ผ่านครบ)
function MAP.nextBoss(d)
    for _, b in ipairs(MAP.bosses()) do
        if not MAP.beaten(d, b.gate) then
            if b.world == 2 then
                local open = RS:GetAttribute("WorldOpen2") ~= false
                pcall(function() if M.Place.Unlocked then open = M.Place.Unlocked(d, 2) == true end end)
                if not open then return nil, "ผ่านโลก 1 ครบแล้ว รอโลก 2 เปิด" end
            end
            local sp = MAP.bossSpawn(b.gate)
            b.lvl = sp and sp.lvl or b.lvl or 0
            b.spawn = sp
            return b
        end
    end
    return nil, "ผ่านบอสครบทุกตัวแล้ว"
end
-- บอสที่ผ่านแล้ว (เกิดใหม่ได้ ตีซ้ำได้ของ) เรียงจากหลังสุด/แรงสุดลงมา • เอาเฉพาะที่เลเวลเราถึง
function MAP.farmBosses(d)
    local out = {}
    for _, b in ipairs(MAP.bosses()) do
        if MAP.beaten(d, b.gate) then
            local sp = MAP.bossSpawn(b.gate)
            if sp and (sp.lvl or 0) > 0 then
                b.lvl, b.spawn = sp.lvl, sp
                table.insert(out, b)
            end
        end
    end
    table.sort(out, function(a, c) return a.lvl > c.lvl end)
    return out
end
-- โซนที่ไปได้: โซนที่ตีบอสผ่านแล้ว + โซนถัดไป (บอสยังไม่ผ่าน)
function MAP.openAreas(d)
    local open, nextGate = {}, nil
    for _, b in ipairs(MAP.bosses()) do
        if MAP.beaten(d, b.gate) then open[b.gate] = true
        elseif not nextGate then nextGate = b.gate; open[b.gate] = true end
    end
    return open
end
-- จุดตีมอนที่ดีสุด: เลเวลสูงสุดที่ไม่เกินเลเวลเรา + ระยะเผื่อ (ไม่ใช่บอส) ในโซนที่ไปได้
function MAP.bestMobPad(d)
    local lv = level(d) + (cfg.mobMargin or 0)
    local open = MAP.openAreas(d)
    local best, low
    for w = 1, 2 do
        for _, s in ipairs(MAP.spawns(w)) do
            local areaOpen = open[s.area] or open[s.gate or ""] or s.area == "StageTutorial"
            -- ชื่อ Area กับ Gate ตรงกันทุกโซน ยกเว้นโซนแรก (StageTutorial / Tutorial)
            if s.area == "StageTutorial" then areaOpen = true end
            local wOpen = w == 1
            if w == 2 then pcall(function() wOpen = M.Place.Unlocked(d, 2) == true end) end
            if not s.gate and areaOpen and wOpen then
                if s.lvl <= lv and (not best or s.lvl > best.lvl) then best = s end
                if not low or s.lvl < low.lvl then low = s end
            end
        end
    end
    return best or low
end
-- กระสอบที่แรงสุดที่ปลดแล้ว (ไม่เอากระสอบเสียเงิน)
function MAP.bestBag(d)
    local reb = tonumber(d.Rebirths) or 0
    local best, bestM, bestHit
    for _, folder in ipairs(M.Training and M.Training.StationsFolders and M.Training.StationsFolders() or {}) do
        for _, st in ipairs(folder:GetChildren()) do
            local mult = st:GetAttribute("Multiplier")
            local need = type(mult) == "number" and M.Training.Unlock and M.Training.Unlock[mult]
            local tz = st:FindFirstChild("TrainZone")
            local hit = tz and tz:FindFirstChild("Hitbox")
            if need and need <= reb and not st:GetAttribute("PaidBag") and hit and (not bestM or mult > bestM) then
                best, bestM, bestHit = st, mult, hit
            end
        end
    end
    return best, bestM, bestHit
end

---------------------------------------------------------------- การเคลื่อนที่
local MOVE = {}
-- วาร์ปทะลุ: ปิดการชนของตัวละครชั่วคราว แล้วเลื่อนตรงไปจุดหมาย (ทะลุกำแพง/พื้น) • เสร็จแล้วเปิดการชนคืน
function MOVE.fly(pos)
    local hrp = root()
    if not hrp then return false end
    local char = hrp.Parent
    local saved = {}
    for _, p in ipairs(char:GetDescendants()) do
        if p:IsA("BasePart") then saved[p] = p.CanCollide; p.CanCollide = false end
    end
    local speed = math.max(20, tonumber(cfg.flySpeed) or 70)
    local t0 = os.clock()
    while alive() and hrp.Parent and (hrp.Position - pos).Magnitude > 4 and os.clock() - t0 < 60 do
        local dir = pos - hrp.Position
        local step = math.min(dir.Magnitude, speed * 0.05)
        for p in pairs(saved) do pcall(function() p.CanCollide = false end) end
        hrp.CFrame = CFrame.new(hrp.Position + dir.Unit * step, pos)
        hrp.AssemblyLinearVelocity = Vector3.zero
        task.wait(0.05)
    end
    for p, v in pairs(saved) do pcall(function() p.CanCollide = v end) end
    return (hrp.Position - pos).Magnitude <= 6
end
-- เดินตามเส้นทางที่หาได้ (PathfindingService อ้อมกำแพง/สิ่งกีดขวาง) • คืน true = ถึง
function MOVE.walkPath(pos, tol)
    local hrp, hum = root()
    if not (hrp and hum) then return false end
    local path
    local ok = pcall(function()
        path = game:GetService("PathfindingService"):CreatePath({ AgentRadius = 2.5, AgentHeight = 6, AgentCanJump = true, WaypointSpacing = 8 })
        path:ComputeAsync(hrp.Position, pos)
    end)
    if not (ok and path and path.Status == Enum.PathStatus.Success) then return false end
    for _, wp in ipairs(path:GetWaypoints()) do
        if not alive() then return false end
        if wp.Action == Enum.PathWaypointAction.Jump then hum.Jump = true end
        hum:MoveTo(wp.Position)
        local t0, last = os.clock(), (hrp.Position - wp.Position).Magnitude
        while (hrp.Position - wp.Position).Magnitude > 3.5 do
            task.wait(0.1)
            local dd = (hrp.Position - wp.Position).Magnitude
            if dd < last - 0.5 then last, t0 = dd, os.clock() end
            if os.clock() - t0 > 2.5 then return false end -- ติด
        end
        if (hrp.Position - pos).Magnitude <= tol then return true end
    end
    return (hrp.Position - pos).Magnitude <= tol + 2
end
-- ไปจุดหมาย: เดินหาเส้นทางเป็นหลัก • ติด/หาทางไม่ได้ -> วาร์ปทะลุ (ตามที่ตั้ง)
-- วาร์ปทันที: ขอให้เกมโหลดแมพปลายทางก่อน -> ย้ายตัวไปเลย -> พื้นยังไม่โหลดก็ล็อกตัวไว้กลางอากาศ (สูงสุด 2 วิ) กันตกแมพ
function MOVE.tp(pos)
    local hrp = root()
    if not hrp then return false end
    pcall(function() LocalPlayer:RequestStreamAroundAsync(pos, 2) end)
    local dest = pos + Vector3.new(0, 3, 0)
    hrp.CFrame = CFrame.new(dest)
    hrp.AssemblyLinearVelocity = Vector3.zero
    local ok = pcall(function()
        local rp = RaycastParams.new()
        rp.FilterType = Enum.RaycastFilterType.Exclude
        rp.FilterDescendantsInstances = { hrp.Parent }
        if not workspace:Raycast(dest, Vector3.new(0, -40, 0), rp) then
            hrp.Anchored = true
            local t = os.clock() + 2
            while os.clock() < t and not workspace:Raycast(dest, Vector3.new(0, -40, 0), rp) do task.wait(0.1) end
            hrp.Anchored = false
        end
    end)
    if not ok then pcall(function() hrp.Anchored = false end) end
    task.wait(0.3)
    return (hrp.Position - pos).Magnitude <= 15
end
function MOVE.to(pos, tol)
    tol = tol or 6
    local hrp, hum = root()
    if not (hrp and hum) then return false end
    if (hrp.Position - pos).Magnitude <= tol then return true end
    if cfg.moveMode == "วาร์ปทะลุทุกอย่าง" then return MOVE.fly(pos) end
    if cfg.moveMode == "วาร์ปทันที" then
        if MOVE.tp(pos) then return true end
        return MOVE.fly(pos) -- เกมดึงตัวกลับ -> บินทะลุไปแทน
    end
    for _ = 1, 2 do
        if MOVE.walkPath(pos, tol) then return true end
        hum.Jump = true
        task.wait(0.3)
    end
    if cfg.moveMode == "เดินอย่างเดียว" then
        -- เดินตรงไปอีกรอบ (ไม่วาร์ป)
        local t0 = os.clock()
        while alive() and (hrp.Position - pos).Magnitude > tol and os.clock() - t0 < 15 do hum:MoveTo(pos); task.wait(0.3) end
        return (hrp.Position - pos).Magnitude <= tol + 2
    end
    return MOVE.fly(pos)
end
-- โลกที่ยืนอยู่ตอนนี้ (โลก 2 อยู่แกน X ~3000)
function MOVE.world()
    local hrp = root()
    if not (hrp and M.Teleport and M.Teleport.WorldAt) then return 1 end
    local ok, w = pcall(M.Teleport.WorldAt, hrp.Position)
    return ok and w or 1
end
-- กลับบ้านของโลกนั้น (คำสั่งเดียวกับปุ่มกลับบ้าน / ประตูโลกของเกม)
function MOVE.home(world)
    if world then fire("TeleportHome", "World", world) else fire("TeleportHome") end
    task.wait(2.5)
end
-- ไปโซน: วาร์ปของเกม (เฉพาะโซนที่ตีบอสผ่านแล้ว) ไม่ได้ -> เดิน/บินจากตำแหน่งปัจจุบัน
function MOVE.area(areaKey, targetPos, world)
    local hrp = root()
    if not hrp then return false end
    if targetPos and (hrp.Position - targetPos).Magnitude < 250 then return true end
    -- อยู่คนละโลก: ใช้ประตูโลกของเกมก่อน
    if world and MOVE.world() ~= world then MOVE.home(world) end
    local d = data()
    local tp = M.Teleport and M.Teleport.Find and M.Teleport.Find(areaKey)
    if tp and d and M.Teleport.IsBeaten(d, tp) then
        local r = invoke("ZoneTeleport", areaKey)
        if r == true or okOf(r) then task.wait(2.5); return true end
    end
    -- ยังไม่ผ่านบอสโซนนี้ = วาร์ปไม่ได้: วาร์ปไปโซนไกลสุดที่ผ่านแล้ว แล้วเดินต่อ
    local far = d and M.Teleport and M.Teleport.Furthest and M.Teleport.Furthest(d, world)
    if far and far ~= areaKey and far ~= (M.Teleport.HOME or "Home") then
        local r = invoke("ZoneTeleport", far)
        if r == true or okOf(r) then task.wait(2.5) end
    end
    return true
end

-- วงกลมเปิดร้าน (ShopPart ของร้านที่มีแท็ก ShopStand + ค่า Shop) • เกมเปิดร้านเมื่อยืนอยู่ในวงนี้
function MOVE.shopPart(shop)
    local hrp = root()
    local best, bd
    for _, m in ipairs(game:GetService("CollectionService"):GetTagged("ShopStand")) do
        if m:GetAttribute("Shop") == shop and m:IsDescendantOf(workspace) then
            local p = m:FindFirstChild("ShopPart")
            if p and p:IsA("BasePart") then
                local d = hrp and (p.Position - hrp.Position).Magnitude or 0
                if not bd or d < bd then best, bd = p, d end -- เอาวงที่ใกล้สุด (โลกเดียวกัน)
            end
        end
    end
    if best then return best end
    if shop == "Forge" then
        local fs = workspace:FindFirstChild("ForgeStation")
        local p = fs and fs:FindFirstChild("ShopPart")
        if p and p:IsA("BasePart") then return p end
    end
    return nil
end
-- ยืนอยู่ในวงแล้วหรือยัง (สูตรเดียวกับเกม: วงรีแกน X/Z ของชิ้น + ความสูงไม่เกินบนวง 9)
function MOVE.inShop(part)
    local hrp = root()
    if not (hrp and part) then return false end
    local ok, r = pcall(function()
        local v = part.CFrame:PointToObjectSpace(hrp.Position)
        local h = part.Size * 0.5
        local x, z = v.X / h.X, v.Z / h.Z
        return x * x + z * z <= 1 and v.Y >= -h.Y - 1 and v.Y <= h.Y + 9
    end)
    return ok and r
end
-- เล็งไปกลางวงพอดี (บนผิววง ไม่ใช่กลางชิ้น) • ไกล = เดิน/วาร์ปตามที่ตั้ง • ใกล้แล้วยังไม่เข้าวง = วาร์ปเข้ากลางวงตรงๆ
function MOVE.toShop(part)
    if not part then return false end
    if MOVE.inShop(part) then return true end
    local top = part.Position + Vector3.new(0, part.Size.Y / 2 + 3, 0)
    MOVE.to(top, 3)
    if not MOVE.inShop(part) then
        local hrp = root()
        if hrp then hrp.CFrame = CFrame.new(top); hrp.AssemblyLinearVelocity = Vector3.zero end
        task.wait(0.3)
    end
    return MOVE.inShop(part)
end

---------------------------------------------------------------- ตีมอน / แร่
local ORE = {}
function ORE.carried() return tonumber(LocalPlayer:GetAttribute("CarriedOres")) or 0 end
function ORE.capacity()
    local d = data()
    local cap = (M.Economy and M.Economy.BASE_CARRY) or 4
    pcall(function()
        local up = M.Economy.Upgrade("Carry")
        cap = up.Effect(M.Economy.Level(d, "Carry"))
    end)
    return cap
end
-- เก็บแร่ที่ตกอยู่ใกล้ๆ (ปุ่ม "Pick up" ของเกม ระยะ 10)
function ORE.pickup(range, force)
    if (not cfg.ores and not force) or ORE.carried() >= ORE.capacity() then return 0 end
    local hrp = root()
    if not hrp then return 0 end
    local n = 0
    -- เก็บแร่ราคาสูงสุดก่อน (ชื่อแร่บนปุ่มเก็บ -> ราคาขายจากตารางแร่ของเกม) • ราคาเท่ากันเอาตัวใกล้ก่อน
    if not ORE.values then
        ORE.values = {}
        pcall(function() for _, o in pairs(M.Economy.ORES) do ORE.values[o.name] = tonumber(o.sellValue) or 0 end end)
    end
    local list = {}
    for _, pp in ipairs(workspace:GetDescendants()) do
        if pp:IsA("ProximityPrompt") and pp.ActionText == "Pick up" and pp.Enabled and pp.Parent and pp.Parent:IsA("BasePart") then
            local d = (pp.Parent.Position - hrp.Position).Magnitude
            if d <= (range or 40) then table.insert(list, { pp = pp, d = d, v = ORE.values[pp.ObjectText] or 0 }) end
        end
    end
    table.sort(list, function(a, b) if a.v ~= b.v then return a.v > b.v end return a.d < b.d end)
    for _, it in ipairs(list) do
        local pp = it.pp
        if pp.Enabled and pp.Parent then
            local d = (pp.Parent.Position - hrp.Position).Magnitude
            do
                if d > 8 then MOVE.to(pp.Parent.Position, 5) end
                if typeof(fireproximityprompt) == "function" then
                    pcall(fireproximityprompt, pp)
                else
                    pcall(function()
                        local VIM = game:GetService("VirtualInputManager")
                        VIM:SendKeyEvent(true, Enum.KeyCode.E, false, game); task.wait(0.05); VIM:SendKeyEvent(false, Enum.KeyCode.E, false, game)
                    end)
                end
                n += 1
                task.wait(0.15)
                if ORE.carried() >= ORE.capacity() then break end
            end
        end
    end
    return n
end
-- แร่ที่ยังตกอยู่ใกล้ๆ กี่ก้อน
function ORE.nearby(range)
    local hrp = root()
    if not hrp then return 0 end
    local n = 0
    for _, pp in ipairs(workspace:GetDescendants()) do
        if pp:IsA("ProximityPrompt") and pp.ActionText == "Pick up" and pp.Enabled and pp.Parent and pp.Parent:IsA("BasePart")
            and (pp.Parent.Position - hrp.Position).Magnitude <= range then n += 1 end
    end
    return n
end
-- กวาดเก็บหลังบอสตาย: รอแร่ตกลงพื้นครบเวลา (ไม่เลิกตอนยังไม่มีแร่) • กระเป๋าเต็ม (แร่บอสเข้ากระเป๋าเอง) -> กลับไปฝาก แล้วกลับมาเก็บต่อ
function ORE.sweep(range, secs, back)
    local hrp = root()
    local spot = hrp and hrp.Position
    local t = os.clock() + (secs or 10)
    local banked = 0
    while alive() and os.clock() < t do
        if ORE.carried() >= ORE.capacity() then
            if ORE.nearby(range) == 0 or banked >= 2 then break end
            banked += 1
            S.ore = "กระเป๋าเต็ม แต่ยังมีของตก -> ไปฝากแล้วกลับมาเก็บ"
            log(S.ore)
            local w = MOVE.world()
            ORE.bank()
            if back then back() elseif spot then MOVE.home(w) end
            if spot then MOVE.to(spot, 6) end
            t = os.clock() + (secs or 10)
        end
        ORE.pickup(range)
        task.wait(0.3)
    end
end
-- ระดับของแร่ (Common=0, Rare=1, ...) จากตารางแร่ของเกม
function ORE.tier(key)
    local r
    pcall(function() r = M.Economy.ORES[key].rarity end)
    local t = r and M.ForgeCfg and M.ForgeCfg.TIER and M.ForgeCfg.TIER[r]
    return t or 0, r
end
-- ค่าคาดหวังระดับที่จะได้ (สูตรโอกาสของเตาเกม ForgeConfig.Odds)
function ORE.expect(rarities)
    local ok, o = pcall(M.ForgeCfg.Odds, rarities)
    if not (ok and type(o) == "table" and type(o.chances) == "table") then return -1 end
    local e = 0
    for r, c in pairs(o.chances) do e += (M.ForgeCfg.TIER[r] or 0) * c end
    return e
end
-- เลือกแร่ที่ให้โอกาสได้ระดับสูงสุด: เรียงแร่ดีสุดก่อน แล้วลองใส่ 4-10 ก้อน (ไม่เกิน 4 ชนิด) เทียบโอกาสด้วยสูตรเกม
-- แร่ระดับเดียวกันยิ่งเยอะยิ่งดี (เกมให้โบนัส) • แร่ต่ำผสมเข้าไปจะดึงระดับเฉลี่ยลง -> ไม่ใส่
function ORE.bestPick(d)
    local kinds = {}
    for k, v in pairs(type(d.ForgeShards) == "table" and d.ForgeShards or {}) do
        local c = math.floor(tonumber(v) or 0)
        if c > 0 then
            local t, r = ORE.tier(k)
            table.insert(kinds, { k = k, c = c, t = t, r = r })
        end
    end
    table.sort(kinds, function(a, b) if a.t ~= b.t then return a.t > b.t end return a.c > b.c end)
    local units = {}
    for i = 1, math.min(4, #kinds) do
        for _ = 1, math.min(kinds[i].c, 10) do table.insert(units, kinds[i]) end
    end
    if #units < 4 then return {}, #units end
    local bestK, bestE = 4, -math.huge
    if M.ForgeCfg and M.ForgeCfg.Odds then
        for k = 4, math.min(10, #units) do
            local rs = {}
            for i = 1, k do table.insert(rs, units[i].r or "Common") end
            local e = ORE.expect(rs)
            if e > bestE + 1e-6 then bestK, bestE = k, e end
        end
    else
        bestK = math.min(10, #units)
    end
    local pick = {}
    for i = 1, bestK do pick[units[i].k] = (pick[units[i].k] or 0) + 1 end
    return pick, bestK
end
-- ตีเหล็ก: แร่ที่ฝากไว้ ครั้งละ 4-10 ก้อน ไม่เกิน 4 ชนิด (กติกาเตาของเกม) วนจนแร่ไม่พอ
function ORE.forgeAll()
    local n, last = 0, "-"
    for _ = 1, 30 do
        local d = data()
        if not d then break end
        local pick, total = ORE.bestPick(d)
        if total < 4 then last = "แร่เหลือไม่ถึง 4"; break end
        local r, e = invoke("Forge", pick, false)
        if not okOf(r) then last = msgOf(r, e); break end
        n += 1
        last = "ได้ " .. tostring(type(r) == "table" and r.rarity or "ลูกศร")
        task.wait(1.5)
    end
    return n, last
end
-- กระเป๋าเต็ม -> กลับบ้านเข้า SafeZone ให้เกมฝาก -> ขาย (เก็บระดับที่ตั้งไว้ขึ้นไป)
function ORE.bank()
    if ORE.carried() <= 0 then return end
    S.ore = "กระเป๋าแร่เต็ม -> เอาแร่ไปเตาตีเหล็ก"
    local w = MOVE.world()
    MOVE.home(w)
    -- ฝากที่วงเตาตีเหล็ก (ที่เดียวกับบทสอน "Bring Ores To The Forge") • เดิมเดินไปจุดปลอดภัยหลังเตา เลยทะลุวงเตาออกไปข้างหลัง
    local forge = MOVE.shopPart("Forge")
    if forge then MOVE.toShop(forge) end
    local t = os.clock() + 6
    while ORE.carried() > 0 and os.clock() < t do task.wait(0.3) end
    if ORE.carried() > 0 then
        -- สำรอง: ฝากไม่เข้า -> เข้า SafeZone ของโลกนี้
        local zone
        pcall(function()
            local wf = M.Worlds.Find(w)
            local sz = wf and wf:FindFirstChild("SafeZones")
            zone = sz and sz:FindFirstChildWhichIsA("BasePart", true)
        end)
        if zone then MOVE.to(zone.Position, 8) end
        t = os.clock() + 6
        while ORE.carried() > 0 and os.clock() < t do task.wait(0.3) end
    end
    local inTut = false
    pcall(function() inTut = M.Tutorial.Protected(data()) end)
    if inTut then
        S.ore = "ฝากแร่แล้ว (อยู่ในบทสอน ไม่ขาย เก็บไว้ตีเหล็ก)"
    elseif cfg.forge then
        -- ตีเหล็กแร่ทั้งหมดเป็นลูกศรสแตนด์ -> ใช้ลูกศร + ใส่ตัวดีสุด (พลังขึ้น) • แร่ที่เหลือไม่ถึง 4 เก็บไว้รอบหน้า
        if forge and not MOVE.inShop(forge) then MOVE.toShop(forge) end
        local n, last = ORE.forgeAll()
        S.ore = ("ฝากแร่แล้ว • ตีเหล็กได้ลูกศร %d ครั้ง (%s)"):format(n, last)
        if n > 0 and ORE.onForged then task.spawn(ORE.onForged) end
    elseif cfg.sell then
        local keep = cfg.keepRarity ~= "ขายหมด" and cfg.keepRarity or false
        local r, e = invoke("SellAll", keep)
        S.ore = "ฝากแร่แล้ว • ขาย: " .. msgOf(r, e)
    else
        S.ore = "ฝากแร่แล้ว (ไม่ได้เปิดขาย)"
    end
    log(S.ore)
end

---------------------------------------------------------------- ระบบเสริม (ไก่ตันทำให้)
local SYS = {}
function SYS.autoAttack()
    if not (cfg.autoAttack and M.Settings) then return end
    local ok, on = pcall(M.Settings.Get, "AutoAttack")
    if ok and on ~= true then pcall(M.Settings.Set, "AutoAttack", true); log("เปิด Auto Attack ของเกม") end
end
function SYS.rebirth()
    if not cfg.rebirth then return end
    local d = data()
    if not (d and M.Prog) then return end
    local need = M.Prog.RebirthLevelRequirement(tonumber(d.Rebirths) or 0)
    local lv = level(d)
    S.rebirth = ("เลเวล %d / ต้องการ %s (เกิดใหม่ %d ครั้ง)"):format(lv, tostring(need), tonumber(d.Rebirths) or 0)
    if need and need ~= math.huge and lv >= need then
        local r, e = invoke("Rebirth")
        if okOf(r) or (data() and (tonumber(data().Rebirths) or 0) > (tonumber(d.Rebirths) or 0)) then
            S.rebirths += 1
            log(("เกิดใหม่สำเร็จ -> %d ครั้ง"):format(tonumber(data().Rebirths) or 0))
            task.wait(1)
            if cfg.equipBest then invoke("EquipBest") end
        else
            S.rebirth = "เกิดใหม่ไม่ได้: " .. msgOf(r, e)
        end
    end
end
-- ของแต่งตัว (ซื้อด้วยเหรียญ): ออร่า = ตัวคูณพลัง • เทรล = ความเร็วเดิน
--   Kinds.Aura / Kinds.Trail: ShopItems + ById • Data.Auras / Data.Trails (ที่มี) • Data.Aura / Data.Trail (ที่ใส่)
--   BuyCosmetic(ชนิด, ของ) / EquipCosmetic(ชนิด, ของ) • ไม่ซื้อของที่ขายแต่ Robux
function SYS.cosNext(d, kindId)
    local K = M.Cosmetic and M.Cosmetic.Kinds and M.Cosmetic.Kinds[kindId]
    if not K then return nil end
    local stat = kindId == "Aura" and "Multiplier" or "Speed"
    local owned = type(d[K.Owned]) == "table" and d[K.Owned] or {}
    local bestOwned, bestVal = nil, 0
    for id, on in pairs(owned) do
        local it = on and K.ById[id]
        if it and (tonumber(it[stat]) or 0) > bestVal then bestOwned, bestVal = it, tonumber(it[stat]) end
    end
    local nextItem
    for _, it in ipairs(K.ShopItems or K.Items or {}) do
        if not owned[it.Id] and not it.RobuxOnly and tonumber(it.Price) and (tonumber(it[stat]) or 0) > bestVal then
            if not nextItem or it.Price < nextItem.Price then nextItem = it end
        end
    end
    return nextItem, bestOwned, K
end
-- เงินที่กันไว้ซื้อออร่าถัดไป (ตั้ง "ออร่าก่อน")
function SYS.reserve(d)
    if not (cfg.auras and cfg.spendFirst == "ออร่าก่อน (เก็บเงินรอ)") then return 0 end
    local nx = SYS.cosNext(d, "Aura")
    return nx and (tonumber(M.Cosmetic.PriceFor(d, "Aura", nx)) or nx.Price) or 0
end
function SYS.cosmetics()
    local d = data()
    if not (d and M.Cosmetic) then return end
    local did = {}
    for _, kindId in ipairs({ "Aura", "Trail" }) do
        if (kindId == "Aura" and cfg.auras) or (kindId == "Trail" and cfg.trails) then
            for _ = 1, 10 do
                d = data()
                local nx, best, K = SYS.cosNext(d, kindId)
                if not nx then break end
                local price = tonumber(M.Cosmetic.PriceFor(d, kindId, nx)) or nx.Price
                -- เทรลใช้เงินที่เหลือหลังกันไว้ซื้อออร่า
                local budget = num(d.Cash) - (kindId == "Trail" and SYS.reserve(d) or 0)
                if price > budget then break end
                local r, e = invoke("BuyCosmetic", kindId, nx.Id)
                if not (okOf(r) or (data()[K.Owned] or {})[nx.Id]) then table.insert(did, ("ซื้อ %s ไม่ได้: %s"):format(nx.Name or nx.Id, msgOf(r, e))); break end
                table.insert(did, ("ซื้อ %s"):format(nx.Name or nx.Id))
                task.wait(0.5)
            end
            -- ใส่ตัวที่ดีสุดที่มี
            d = data()
            local _, best, K = SYS.cosNext(d, kindId)
            if best and K and d[K.Equipped] ~= best.Id then
                if okOf(invoke("EquipCosmetic", kindId, best.Id)) or true then table.insert(did, ("ใส่ %s"):format(best.Name or best.Id)) end
            end
        end
    end
    if #did > 0 then S.cos = os.date("%H:%M ") .. table.concat(did, " • "); log(S.cos) end
end
-- สุ่มเทรทด้วยแต้มสุ่มที่มี (ไม่ใช้ Robux) • โหมด Auto ของเกม = สุ่มจนได้ระดับที่ตั้ง (Legendary) แล้วหยุดเอง
function SYS.traits()
    if not cfg.traits then return end
    local d = data()
    local tr = d and d.Trait
    if not (type(tr) == "table" and (tonumber(tr.Rolls) or 0) > 0) then return end
    local stand = type(d.Equipped) == "table" and d.Equipped[1]
    if not stand then return end
    local r, e = invoke("TraitRoll", { StandId = stand, Mode = "Auto", Confirm = true, StopAt = tr.StopAt or "Legendary" })
    S.cos = ("%s สุ่มเทรทให้ %s: %s"):format(os.date("%H:%M"), tostring(stand), msgOf(r, e))
    log(S.cos)
end
-- อัปเกรดแร่ด้วยเหรียญ (หน้า Upgrades): ถูกสุดที่เปิดแล้วก่อน
function SYS.upgrades()
    if not (cfg.upgrade and M.Economy) then return end
    local bought = 0
    for _ = 1, 20 do
        local d = data()
        if not d then break end
        local coins = num(d.Cash) - SYS.reserve(d) -- ตั้ง "ออร่าก่อน" = ไม่แตะเงินที่กันไว้ซื้อออร่า
        local pick, pickCost
        for _, id in ipairs({ "Cash", "Luck", "Health", "Carry" }) do
            if cfg["up" .. id] then
                local up = M.Economy.Upgrade(id)
                local lv = M.Economy.Level(d, id)
                if up and lv < up.maxLevel and M.Economy.UpgradeOpen(d, id, lv + 1) then
                    local cost = up.Cost(lv + 1)
                    if cost <= coins and (not pickCost or cost < pickCost) then pick, pickCost = id, cost end
                end
            end
        end
        if not pick then break end
        local r = invoke("BuyOreUpgrade", pick)
        if not okOf(r) then
            -- ซื้อเบื้องหลังไม่ได้ -> ให้ไก่ตันพาไปยืนในวงร้านอัปเกรดแล้วซื้อใหม่ (ลูปหลักทำ ไม่แย่งกันเดิน)
            SYS.upNeedShop = true S.up = ("%s อัปเกรด %s ไม่ได้: %s"):format(os.date("%H:%M"), pick, msgOf(r)); break end
        bought += 1; S.ups += 1
        task.wait(0.3)
    end
    if bought > 0 then S.up = ("%s อัปเกรด %d ครั้ง"):format(os.date("%H:%M"), bought); log(S.up) end
end
-- สแตนด์: ใช้ลูกศรทั้งหมด -> ใส่ตัวดีสุด -> อัปเลเวลด้วยตัวซ้ำ + เหรียญ
function SYS.stands()
    local d = data()
    if not d then return end
    local did = {}
    if cfg.arrows then
        for key, count in pairs(type(d.Arrows) == "table" and d.Arrows or {}) do
            if (tonumber(count) or 0) > 0 then
                local r, e = invoke("UseArrow", key, "All")
                table.insert(did, ("ลูกศร %s x%d: %s"):format(tostring(key), tonumber(count) or 0, msgOf(r, e)))
                task.wait(2)
            end
        end
    end
    if cfg.standLevel and M.Level then
        for key, c in pairs(type(d.Cards) == "table" and d.Cards or {}) do
            local lv, cnt = tonumber(c.Level) or 1, tonumber(c.Count) or 0
            if lv < (M.Level.MAX_LEVEL or 10) and cnt > M.Level.Cost(lv) then
                local r = invoke("LevelStand", key)
                if okOf(r) then table.insert(did, ("อัปเลเวล %s -> %d"):format(tostring(key), lv + 1)) end
                task.wait(0.4)
            end
        end
    end
    if cfg.equipBest then invoke("EquipBest") end
    if cfg.pets and type(d.Pets) == "table" and next(d.Pets.Owned or {}) then invoke("Pets", "EquipBest") end
    if #did > 0 then S.stand = os.date("%H:%M ") .. table.concat(did, " • "); log(S.stand) end
end
-- สัตว์เลี้ยง: ฟักไข่ที่ดีสุดที่ปลดล็อก + มีเงินพอ (ไม่แตะเงินที่กันไว้ซื้อออร่า) -> ใส่ตัวดีสุด -> รวมร่างทอง
function SYS.eggPlan(d)
    if not (cfg.petHatch and M.PetCfg and M.PetRules and d) then return nil end
    local owned = 0
    for _ in pairs(type(d.Pets) == "table" and type(d.Pets.Owned) == "table" and d.Pets.Owned or {}) do owned += 1 end
    if owned >= (M.PetCfg.STORAGE or 50) then return nil, "ช่องเก็บสัตว์เลี้ยงเต็ม" end
    -- ทีมสัตว์เลี้ยงยังไม่เต็มช่อง -> ไม่ต้องกันเงินออร่า (ไข่ถูก พลังขึ้นทันที) • ทีมเต็มแล้วค่อยกันเงินตามที่ตั้ง
    local slots, equipped = (M.PetCfg.FREE_SLOTS or 3), 0
    pcall(function() slots = M.PetRules.SlotCount(d) or slots end)
    pcall(function() equipped = #d.Pets.Equipped end)
    local spare = num(d.Cash) - ((equipped < slots or owned < slots) and 0 or SYS.reserve(d))
    local best
    for _, egg in ipairs(M.PetCfg.EGGS or {}) do
        local ok = pcall(function()
            if not M.PetRules.EggEnabled(egg) then error() end
            if not M.PetRules.Unlocked(d, egg) then error() end
            if (egg.world or 1) > 1 and not (M.Place and M.Place.Unlocked and M.Place.Unlocked(d, egg.world)) then error() end
        end)
        if ok and typeof(egg.anchor) == "Vector3" and (tonumber(egg.price) or 1e300) <= spare and (not best or egg.price > best.price) then best = egg end
    end
    return best
end
function SYS.hatch()
    local d = data()
    local egg = SYS.eggPlan(d)
    if not egg then return false end
    S.state = ("ไปฟักไข่ %s (%s เหรียญ)"):format(tostring(egg.name), fmt(egg.price))
    log(S.state)
    MOVE.home(egg.world or 1)
    local face = typeof(egg.facing) == "Vector3" and egg.facing or Vector3.new(0, 0, 1)
    MOVE.to(egg.anchor + face * 6 + Vector3.new(0, 3, 0), 4)
    local n, last = 0, "-"
    while alive() and cfg.kaitun and n < cfg.petMax do
        d = data()
        if not d or num(d.Cash) < egg.price or (not SYS.eggPlan(d)) then last = "เงินหมด / ถึงเงินที่กันไว้"; break end
        local r, e = invoke("Pets", "Hatch", { Egg = egg.id, Count = 1 })
        if not okOf(r) then last = msgOf(r, e); break end
        n += 1
        task.wait(1)
    end
    if n > 0 then invoke("Pets", "EquipBest") end
    SYS.golden()
    S.pet = ("%s ฟัก %s %d ใบ (%s)%s"):format(os.date("%H:%M"), tostring(egg.name), n, last, n > 0 and " • ใส่ตัวดีสุดแล้ว" or "")
    log(S.pet)
    return n > 0
end
function SYS.golden()
    local d = data()
    if not (d and M.PetRules and M.PetRules.CanGolden) then return end
    for uid in pairs(type(d.Pets) == "table" and type(d.Pets.Owned) == "table" and d.Pets.Owned or {}) do
        local ok, can = pcall(M.PetRules.CanGolden, d, uid)
        if ok and can then
            local r = invoke("Pets", "Golden", { Pet = uid })
            if okOf(r) then log("รวมร่างสัตว์เลี้ยงทอง: " .. tostring(uid)) end
            task.wait(0.5)
        end
    end
end
-- เกราะ: ใส่ชิ้นดีสุดทุกช่อง (Coat = ระดับสูงสุด • Ring = ระดับสูงสุด ถ้าเท่ากันเอา Power > Damage > อื่นๆ แล้วค่ามากสุด)
function SYS.armor()
    if not (cfg.armor and M.ArmorCfg) then return end
    local wear = Remotes and Remotes:FindFirstChild("WearArmor")
    if not wear then return end
    local d = data()
    local st = d and d[M.ArmorCfg.DATA_KEY or "Armor"]
    if type(st) ~= "table" or type(st.Items) ~= "table" then return end
    local rank = {}
    for i, r in ipairs(M.ArmorCfg.RARITIES or {}) do rank[r] = i end
    local statPref = { Power = 3, Damage = 2 }
    local best = {}
    for id, it in pairs(st.Items) do
        if type(it) == "table" and it.S and rank[it.R] then
            local score = rank[it.R] * 1e6 + (it.S == "Ring" and ((statPref[it.K] or 1) * 1e4 + (tonumber(it.V) or 0)) or 0)
            if not best[it.S] or score > best[it.S].score then best[it.S] = { id = id, score = score, R = it.R } end
        end
    end
    local worn = type(st.Worn) == "table" and st.Worn or {}
    for slot, b in pairs(best) do
        if worn[slot] ~= b.id then
            local r, e = invoke("WearArmor", b.id)
            S.stand = ("%s ใส่เกราะ %s (%s): %s"):format(os.date("%H:%M"), slot, tostring(b.R), msgOf(r, e))
            log(S.stand)
            task.wait(0.5)
        end
    end
end
-- ยา: ใช้ยาในกระเป๋า (ระดับสูงสุดก่อน) เฉพาะชนิดที่ไม่มีฤทธิ์อยู่ • ไม่ซื้อด้วย Robux
function SYS.potions()
    if not (cfg.potions and M.Potion) then return end
    local d = data()
    if not d then return end
    local bag = d[M.Potion.BAG_KEY or "PotionBag"]
    local active = type(d[M.Potion.ACTIVE_KEY or "Potions"]) == "table" and d[M.Potion.ACTIVE_KEY or "Potions"] or {}
    local ok, entries = pcall(M.Potion.BagEntries, bag)
    if not ok or type(entries) ~= "table" then return end
    table.sort(entries, function(a, b) return (a.tierIndex or 0) > (b.tierIndex or 0) end)
    local now = os.time()
    pcall(function() now = workspace:GetServerTimeNow() end)
    local used = {}
    for _, e in ipairs(entries) do
        if not used[e.typeId] then
            local on = false
            pcall(function() on = M.Potion.Current(active[e.typeId], now) ~= nil end)
            if not on then
                used[e.typeId] = true
                local r, er = invoke("UsePotion", e.typeId, e.tierId)
                log(("ใช้ยา %s %s: %s"):format(tostring(e.typeId), tostring(e.tierId), msgOf(r, er)))
                task.wait(0.5)
            end
        end
    end
end
ORE.onForged = function() SYS.stands() end -- ตีเหล็กได้ลูกศร -> ใช้ลูกศร + อัปเลเวล + ใส่ตัวดีสุดทันที
-- รางวัล: พลังออฟไลน์ / รายวัน / เควส / สมุดสแตนด์ / ของขวัญกลุ่ม / โค้ด
SYS.codesDone = {}
function SYS.rewards()
    if not cfg.rewards then return end
    local d = data()
    if not d then return end
    local got = {}
    if type(d.OfflinePower) == "table" and num(d.OfflinePower.Pending) > 0 then
        if okOf(invoke("OfflinePowerCollect")) then table.insert(got, "พลังออฟไลน์") end
    end
    pcall(function()
        if M.Daily and M.Daily.Ready and M.Daily.Ready(d, workspace:GetServerTimeNow()) then
            if okOf(invoke("DailyClaim")) then table.insert(got, "รายวัน") end
        end
    end)
    for i, slot in ipairs(type(d.Quests) == "table" and d.Quests.Slots or {}) do
        if type(slot) == "table" and (tonumber(slot.Progress) or 0) >= (tonumber(slot.Target) or math.huge) then
            if okOf(invoke("ClaimQuest", i)) then table.insert(got, "เควส " .. tostring(slot.Kind)) end
        end
    end
    for key in pairs(type(d.Index) == "table" and d.Index or {}) do
        if not (type(d.IndexClaims) == "table" and d.IndexClaims[key]) then
            if okOf(invoke("ClaimIndex", key)) then table.insert(got, "สมุด " .. tostring(key)) end
        end
    end
    if type(d.GroupGift) == "table" and not d.GroupGift.Claimed and os.clock() - (SYS.groupAt or -1e9) > 600 then
        SYS.groupAt = os.clock()
        if okOf(invoke("GroupGift")) then table.insert(got, "ของขวัญกลุ่ม") end
    end
    for code in string.gmatch(cfg.codes or "", "[%w_%-]+") do
        code = code:upper()
        if not SYS.codesDone[code] and not (type(d.PromoCodes) == "table" and d.PromoCodes[code]) then
            SYS.codesDone[code] = true
            local r, e = invoke("PromoCode", code)
            table.insert(got, ("โค้ด %s: %s"):format(code, msgOf(r, e)))
        end
    end
    if #got > 0 then S.reward = os.date("%H:%M ") .. table.concat(got, " • "); log(S.reward) end
end

---------------------------------------------------------------- ไก่ตัน: ฟาร์ม -> พร้อมตีบอส -> ตีบอส -> เกิดใหม่
local SKILL = { fighting = false, used = 0 } -- กดสกิลเฉพาะตอนตีมอน / บอส (ฟังก์ชันอยู่ด้านล่าง)
local KT = { phase = "farm", phaseUntil = 0, mixTrain = true, bossWait = {} }
-- หลบสกิลบอส: ฟังคำเตือนท่าบอสเดียวกับที่เกมใช้วาดวงแดงบนพื้น (EnemyTelegraph) -> คำนวณพื้นที่โดนด้วยสูตรของเกม (BossZones)
-- -> ถ้าจุดที่ยืนอยู่ในพื้นที่ วาร์ปไปจุดปลอดภัยที่ใกล้สุดรอบบอส จนท่าจบแล้วค่อยกลับไปยืนใต้บอส
local DODGE = { list = {}, count = 0 }
function DODGE.onTelegraph(model, abilityId, aim, _, _, origin, cast, extra)
    if not (cfg.dodge and typeof(model) == "Instance" and type(abilityId) == "string" and typeof(aim) == "Vector3") then return end
    local ok = pcall(function()
        local ab = M.Ability.Get(abilityId)
        local mv = ab and ab.BossMove and M.BossMoves.Moves[ab.BossMove]
        local pp = model.PrimaryPart
        if not (mv and pp) then return end
        local from = typeof(origin) == "Vector3" and origin or pp.Position
        local castInfo
        pcall(function() local _, c = M.BossCasts.Get(model); castInfo = c end)
        local facing = (type(extra) == "table" and extra.TideFacing) or pp.CFrame.LookVector
        local zones = M.BossZones.Resolve(mv, from, aim, facing, castInfo, extra)
        local last = tonumber(M.BossMoves.LastHit(mv)) or 2
        table.insert(DODGE.list, { zones = zones, untilT = os.clock() + last + 0.5, model = model })
    end)
    return ok
end
-- จุดนี้อยู่ในพื้นที่สกิลที่ยังไม่จบไหม
function DODGE.danger(pos)
    local now, hit = os.clock(), false
    for i = #DODGE.list, 1, -1 do
        local e = DODGE.list[i]
        if now > e.untilT then
            table.remove(DODGE.list, i)
        elseif not hit then
            for _, z in ipairs(e.zones or {}) do
                local ok, inside = pcall(M.BossZones.Contains, z, pos, 3, 12)
                if ok and inside then hit = true; break end
            end
        end
    end
    return hit
end
-- จุดปลอดภัยใกล้ตัวเราที่สุด รอบตัวบอส (ไกลสุด 60 สตัด)
function DODGE.safeSpot(center, from)
    local best, bd
    for _, r in ipairs({ 0, 8, 14, 20, 28, 38, 50, 60 }) do
        for k = 0, (r == 0 and 0 or 15) do
            local a = k / 16 * math.pi * 2
            local p = Vector3.new(center.X + math.cos(a) * r, from.Y, center.Z + math.sin(a) * r)
            if not DODGE.danger(p) then
                local d = (p - from).Magnitude
                if not bd or d < bd then best, bd = p, d end
            end
        end
        if best then return best end
    end
    return nil
end
pcall(function()
    local ev = Remotes:FindFirstChild("EnemyTelegraph")
    if ev and ev:IsA("RemoteEvent") then
        local con
        con = ev.OnClientEvent:Connect(function(...)
            if not alive() then con:Disconnect(); return end
            local args = table.pack(...)
            task.defer(function() DODGE.onTelegraph(table.unpack(args, 1, args.n)) end)
        end)
    end
end)
-- เลเวลที่ต้องมีก่อนไปตีบอส: เลเวลบอส x % ที่ตั้ง + แพ้ครั้งละ +% (กันไปแพ้ซ้ำ)
function KT.bossNeed(b)
    local fails = S.bossFail[b.gate] or 0
    return math.ceil((b.lvl or 0) * (cfg.bossPct + fails * cfg.bossRetryAdd) / 100)
end
-- โมเดลบอสในแมพ: workspace.Enemies / OwnedEnemies (ค่า Boss = true, Gate = โซน)
function KT.bossModel(b)
    local c = KT.bossCache
    if c and c.Parent and c:GetAttribute("Gate") == b.gate and not (c:GetAttribute("Dead") or c:GetAttribute("DeadLocal")) then return c end
    KT.bossCache = nil
    for _, fname in ipairs({ "Enemies", "OwnedEnemies" }) do
        local f = workspace:FindFirstChild(fname)
        for _, m in ipairs(f and f:GetChildren() or {}) do
            if m:IsA("Model") and m:GetAttribute("Boss") == true and m:GetAttribute("Gate") == b.gate and not (m:GetAttribute("Dead") or m:GetAttribute("DeadLocal")) then
                KT.bossCache = m
                return m
            end
        end
    end
    return nil
end
function KT.fightBoss(b, manual, farm)
    local sp = b.spawn
    if not sp then
        S.boss = "หาจุดบอส " .. tostring(b.id) .. " ไม่เจอ -> ไปตีมอนก่อน 1 นาที"
        KT.bossWait[b.gate] = os.clock() + 60
        return false
    end
    S.state = ("ไปตีบอส %s (Lv %d)"):format(tostring(b.id), b.lvl or 0)
    log(S.state)
    MOVE.area(sp.area, sp.part.Position, sp.world)
    MOVE.to(sp.part.Position + Vector3.new(0, 3, 0), 10)
    local t0 = os.clock()
    local seen = os.clock() -- เห็นบอสล่าสุดเมื่อไหร่
    local everSeen = false
    SKILL.fighting = true
    while alive() and (manual or cfg.kaitun) and os.clock() - t0 < cfg.bossTimeout do
        -- โหมดไล่ตีบอสที่ผ่านแล้ว: เห็นบอสแล้วบอสหาย/ตาย = ฆ่าได้ -> เก็บของ -> ไปบอสตัวถัดไป (บอสเกิดใหม่ 90 วิ)
        if farm then
            if KT.bossModel(b) then everSeen = true end
            if everSeen and not KT.bossModel(b) and os.clock() - seen > 1.5 then
                SKILL.fighting = false
                KT.bossWait[b.gate] = os.clock() + 85
                if cfg.ores then ORE.sweep(80, 10, function() MOVE.area(sp.area, sp.part.Position, sp.world) end) end
                S.bossWins += 1
                S.boss = ("ล้มบอส %s แล้ว -> ไปบอสตัวถัดไป"):format(tostring(b.id))
                log(S.boss)
                return true
            end
        end
        -- บอสยังไม่เกิด / รอเกิดใหม่ เกิน 12 วิ -> ไปตีมอนที่ดีสุดก่อน 60 วิ แล้วค่อยกลับมา (ไม่นับว่าแพ้)
        if KT.bossModel(b) then seen = os.clock() end
        if not manual and os.clock() - seen > 12 and (farm or not MAP.beaten(data() or {}, b.gate)) then
            SKILL.fighting = false
            KT.bossWait[b.gate] = os.clock() + (farm and 30 or 60)
            S.boss = ("บอส %s ยังไม่เกิด -> %s"):format(tostring(b.id), farm and "ไปบอสตัวถัดไป / ตีมอน" or "ไปตีมอนก่อน แล้วกลับมาเช็กใหม่")
            log(S.boss)
            return false
        end
        local d = data()
        if not farm and d and MAP.beaten(d, b.gate) then
            -- บอสตาย: กวาดเก็บของที่ตกแถวนั้นก่อนไป
            SKILL.fighting = false
            if cfg.ores then ORE.sweep(80, 10, function() MOVE.area(sp.area, sp.part.Position, sp.world) end) end
            S.bossWins += 1
            S.boss = ("ชนะ %s แล้ว! โซนถัดไปเปิด"):format(tostring(b.id))
            log(S.boss)
            S.bossFail[b.gate] = nil
            SKILL.fighting = false
            return true
        end
        local hrp, hum = root()
        if not hum or hum.Health <= 0 or LocalPlayer:GetAttribute("Downed") then break end
        local bm = (cfg.hugBoss or cfg.dodge) and KT.bossModel(b)
        if hrp and bm and not cfg.hugBoss and (hrp.Position - bm:GetPivot().Position).Magnitude > 45 then
            -- ปิดยืนใต้บอส แต่เปิดหลบ: เข้าไปใกล้บอสก่อน
            MOVE.to(bm:GetPivot().Position, 12)
        end
        if hrp and bm then
            -- ยืนใต้บอส: ตำแหน่งเดียวกับบอส (แกน X/Z) ที่ความสูงเดิมของเรา • ท่าบอสส่วนใหญ่ยิงออกไปข้างหน้า/รอบตัว
            local bp = bm:GetPivot().Position
            local target = cfg.hugBoss and Vector3.new(bp.X, hrp.Position.Y, bp.Z) or hrp.Position
            if cfg.hugBoss and (cfg.hugOffset or 0) > 0 then target = target + Vector3.new(cfg.hugOffset, 0, 0) end
            -- ท่าบอสกำลังมา และจุดยืนโดน -> วาร์ปไปจุดปลอดภัยที่ใกล้สุด
            if cfg.dodge and #DODGE.list > 0 and DODGE.danger(target) then
                local safe = DODGE.safeSpot(target, hrp.Position)
                if safe then
                    if (safe - target).Magnitude > 1 then DODGE.count += 1 end
                    target = safe
                end
            end
            if (hrp.Position - target).Magnitude > 1.5 then
                hrp.CFrame = CFrame.lookAt(target, Vector3.new(bp.X, hrp.Position.Y, bp.Z + 0.01))
                hrp.AssemblyLinearVelocity = Vector3.zero
            end
            S.state = ("ตีบอส %s (%s) • หลบแล้ว %d ครั้ง • %d วิ"):format(tostring(b.id), (#DODGE.list > 0 and DODGE.danger(hrp.Position)) and "หลบสกิล" or "ยืนใต้บอส", DODGE.count, math.floor(os.clock() - t0))
            task.wait(0.15)
        elseif hrp and cfg.ores and os.clock() - (KT.lastPick or 0) > 2 then
            -- บอสยังไม่เกิด / ตายรอเกิดใหม่: เก็บของที่ตกอยู่ใกล้ๆ
            KT.lastPick = os.clock()
            ORE.pickup(50)
        else
            -- บอสยังไม่เกิด / ปิดโหมดยืนใต้บอส: อยู่ใกล้จุดบอส (Auto Attack ของเกมตีให้)
            if hrp and (hrp.Position - sp.part.Position).Magnitude > 45 then MOVE.to(sp.part.Position, 12) end
            S.state = ("ตีบอส %s • %d วิ"):format(tostring(b.id), math.floor(os.clock() - t0))
            task.wait(0.5)
        end
    end
    SKILL.fighting = false
    -- ปิดไก่ตันกลางทาง = ไม่นับว่าแพ้
    if not manual and not cfg.kaitun then S.boss = "หยุดตีบอส (ปิดไก่ตัน)"; return false end
    if farm then
        -- ไล่ตีบอสแล้วแพ้/นานเกิน: ข้ามบอสตัวนี้ 5 นาที
        KT.bossWait[b.gate] = os.clock() + 300
        S.boss = ("ตีบอส %s ไม่ลง -> ข้ามไป 5 นาที"):format(tostring(b.id))
        log(S.boss)
        task.wait(3)
        return false
    end
    S.bossFail[b.gate] = (S.bossFail[b.gate] or 0) + 1
    S.boss = ("แพ้/หมดเวลา %s (ครั้งที่ %d) -> กลับไปฟาร์ม รอบหน้าต้องเลเวล %d"):format(tostring(b.id), S.bossFail[b.gate], KT.bossNeed(b))
    log(S.boss)
    task.wait(3)
    return false
end
function KT.train(untilT)
    local d = data()
    local bag, mult, hit = MAP.bestBag(d)
    if not (bag and hit) then return false end
    S.farm = ("ฝึกที่ %s (x%s)"):format(tostring(bag:GetAttribute("DisplayName") or bag.Name), tostring(mult))
    local bw = 1
    pcall(function() if M.Worlds.Find(2) and bag:IsDescendantOf(M.Worlds.Find(2)) then bw = 2 end end)
    local hrp = root()
    if hrp and (hrp.Position - hit.Position).Magnitude > 200 then MOVE.home(bw) end
    MOVE.to(hit.Position, 3)
    while alive() and cfg.kaitun and os.clock() < untilT do
        local h = root()
        if h and (h.Position - hit.Position).Magnitude > 6 then MOVE.to(hit.Position, 3) end
        S.state = S.farm .. (" • อีก %d วิ"):format(math.max(0, math.floor(untilT - os.clock())))
        task.wait(1)
        if KT.readyBoss() then break end
    end
    return true
end
-- มอนที่ใกล้สุดรอบจุดเกิด (ไม่เอาบอส / ตัวที่ตายแล้ว / มอนของคนอื่น) • Auto Attack ของเกมตีได้แค่ในระยะหมัด ต้องเข้าไปประชิด
function KT.mobTarget(center, range)
    local best, bd
    local hrp = root()
    if not hrp then return nil end
    for _, m in ipairs(game:GetService("CollectionService"):GetTagged("Enemy")) do
        local r = m:FindFirstChild("HumanoidRootPart")
        local own = m:GetAttribute("Owner")
        if r and m:GetAttribute("Boss") ~= true and not (m:GetAttribute("Dead") or m:GetAttribute("DeadLocal"))
            and (own == nil or own == LocalPlayer.UserId) and (r.Position - center).Magnitude <= range then
            local h = m:FindFirstChildOfClass("Humanoid")
            if not (h and h.Health <= 0) then
                local d = (r.Position - hrp.Position).Magnitude
                if not bd or d < bd then best, bd = r, d end
            end
        end
    end
    return best, bd
end
-- ประชิดมอน: ไกล = เดิน/วาร์ปตามที่ตั้ง • ใกล้ (ไม่เกิน 40) = วาร์ปไปยืนข้างมอนทันที
function KT.hugMob(r)
    local hrp = root()
    if not (hrp and r) then return end
    local d = (r.Position - hrp.Position).Magnitude
    if d <= 4 then return end
    local away = Vector3.new(hrp.Position.X - r.Position.X, 0, hrp.Position.Z - r.Position.Z)
    away = away.Magnitude > 0.1 and away.Unit or Vector3.new(1, 0, 0)
    local spot = r.Position + away * 3
    if d > 40 then MOVE.to(spot, 4) end
    hrp = root()
    if hrp then
        hrp.CFrame = CFrame.lookAt(spot, Vector3.new(r.Position.X, spot.Y, r.Position.Z))
        hrp.AssemblyLinearVelocity = Vector3.zero
    end
end
function KT.mobs(untilT)
    local d = data()
    local pad = MAP.bestMobPad(d)
    if not pad then return false end
    S.farm = ("ตีมอน %s Lv %d (%s)"):format(tostring(pad.enemy), pad.lvl, tostring(pad.area))
    MOVE.area(pad.area, pad.part.Position, pad.world)
    MOVE.to(pad.part.Position, 10)
    SKILL.fighting = true
    while alive() and cfg.kaitun and os.clock() < untilT do
        if cfg.ores and os.clock() - (KT.mobPick or 0) > 1.5 then
            KT.mobPick = os.clock()
            ORE.pickup(45)
            if ORE.carried() >= ORE.capacity() then ORE.bank(); MOVE.area(pad.area, pad.part.Position, pad.world); MOVE.to(pad.part.Position, 10) end
        end
        local tgt = KT.mobTarget(pad.part.Position, 90)
        if tgt then
            KT.hugMob(tgt)
            S.state = S.farm .. (" • ตีมอน • อีก %d วิ"):format(math.max(0, math.floor(untilT - os.clock())))
            task.wait(0.25)
        else
            -- ไม่มีมอน (รอเกิด): กลับไปรอที่จุดเกิด + เก็บแร่ที่ตก
            local h = root()
            if h and (h.Position - pad.part.Position).Magnitude > 15 then MOVE.to(pad.part.Position, 10) end
            S.state = S.farm .. (" • รอมอนเกิด • อีก %d วิ"):format(math.max(0, math.floor(untilT - os.clock())))
            task.wait(1)
        end
        if KT.readyBoss() then break end
    end
    SKILL.fighting = false
    return true
end
function KT.readyBoss()
    if not cfg.boss then return false end
    local d = data()
    local inTut = false
    pcall(function() inTut = M.Tutorial.Protected(d) end)
    if inTut then return false end
    local b = d and MAP.nextBoss(d)
    if b and os.clock() < (KT.bossWait[b.gate] or 0) then return false end
    if b and (not b.spawn or (b.lvl or 0) <= 0) then return false end -- ยังไม่รู้จุด/เลเวลบอส = ยังไม่ไป
    return b and level(d) >= KT.bossNeed(b) or false
end
---------------------------------------------------------------- บทสอนของเกม (ไอดีใหม่): ทำตามขั้นให้จนจบ UI ถึงจะเปิดครบ
-- ขั้น: Train (เลเวล 2) -> Fight (ตีมอนบทสอน) -> Collect (เก็บแร่ 4) -> Bank (เอาแร่ไปเตาตีเหล็ก)
--      -> Forge (ตีเหล็กได้ลูกศร) -> Arrow (ใช้ลูกศร) -> Equip (ใส่สแตนด์ใหม่แทนตัวเริ่มต้น)
-- เกมเช็กแต่ละขั้นจากข้อมูลเอง แล้วส่ง TutorialStep (เหมือนที่ตัวเกมส่งเองตอนผ่านขั้น)
local TUT = { ores = 4, last = nil }
pcall(function() TUT.ores = M.Tutorial.Ores or 4 end)
function TUT.banked(d)
    local ok, n = pcall(M.Tutorial.Banked, d)
    return ok and tonumber(n) or 0
end
function TUT.noobs()
    local out, hrp = {}, root()
    local noob = (M.Tutorial and M.Tutorial.NoobType) or "SchoolDelinquent"
    for _, m in ipairs(game:GetService("CollectionService"):GetTagged("Enemy")) do
        if m:IsA("Model") and m:GetAttribute("EnemyType") == noob then
            local own = m:GetAttribute("Owner")
            if (own == nil or own == LocalPlayer.UserId) and not (m:GetAttribute("Dead") or m:GetAttribute("DeadLocal")) and m.PrimaryPart and m.PrimaryPart.Position.Y < 100000 then
                table.insert(out, m.PrimaryPart)
            end
        end
    end
    if hrp then table.sort(out, function(a, b) return (a.Position - hrp.Position).Magnitude < (b.Position - hrp.Position).Magnitude end) end
    return out
end
function TUT.pad()
    local f = RS:FindFirstChild("EnemyPads")
    for _, v in ipairs(f and f:GetChildren() or {}) do
        if v:GetAttribute("Name") == ((M.Tutorial and M.Tutorial.FightPad) or "Tutorial Noobs") then
            local cf = v:GetAttribute("PadCFrame")
            if typeof(cf) == "CFrame" then return cf.Position end
        end
    end
    return nil
end
function TUT.forgePart() return MOVE.shopPart("Forge") end
-- ตีมอนบทสอน (Auto Attack ของเกมตี) + เก็บแร่ที่ตก
function TUT.fight(untilT)
    SKILL.fighting = true
    while alive() and cfg.kaitun and os.clock() < untilT do
        if ORE.carried() + TUT.banked(data() or {}) < TUT.ores then ORE.pickup(60, true) end
        local list = TUT.noobs()
        local e = list[1]
        if e then
            local hrp = root()
            if hrp and (hrp.Position - e.Position).Magnitude > 6 then MOVE.to(e.Position, 5) end
        else
            local pad = TUT.pad()
            local hrp = root()
            if pad and hrp and (hrp.Position - pad).Magnitude > 40 then MOVE.to(pad, 10) end
            break
        end
        task.wait(0.3)
    end
    SKILL.fighting = false
end
function TUT.forge(d)
    -- เลือกแร่ที่ฝากไว้: อย่างน้อย 4 ก้อน สูงสุด 10 ก้อน ไม่เกิน 4 ชนิด (กติกาเตาของเกม)
    local pick, total, kinds = {}, 0, 0
    for k, v in pairs(type(d.ForgeShards) == "table" and d.ForgeShards or {}) do
        local n = math.floor(tonumber(v) or 0)
        if n > 0 and kinds < 4 and total < 10 then
            n = math.min(n, 10 - total)
            pick[k] = n; total += n; kinds += 1
        end
    end
    if total < 4 then return nil, "แร่ไม่พอ (" .. total .. "/4)" end
    return invoke("Forge", pick, false)
end
function TUT.step(d)
    local i = math.clamp(tonumber(d.Tutorial) or 8, 1, 8)
    local name = M.Tutorial.Steps[i] or "?"
    if TUT.last ~= i then TUT.last = i; log(("บทสอนขั้น %d/7: %s"):format(i, name)) end
    S.boss = ("ทำบทสอนให้อยู่ • ขั้น %d/7: %s • จบแล้วประตูบอสเปิด"):format(i, name)
    local hrp = root()
    if not hrp then task.wait(1); return end
    local done = false
    if name == "Train" then
        S.state = "บทสอน: ฝึกกระสอบจนเลเวล 2"
        local bag
        pcall(function()
            for _, st in ipairs(M.Training.StationsFolder():GetChildren()) do
                local tz = st:FindFirstChild("TrainZone")
                local fl = tz and tz:FindFirstChild("Floor")
                if st:GetAttribute("Multiplier") == 1 and fl and fl:IsA("BasePart") then bag = fl; break end
            end
        end)
        if not bag then local _, _, hit = MAP.bestBag(d); bag = hit end
        if bag then MOVE.to(bag.Position, 3) end
        local t = os.clock() + 20
        while alive() and cfg.kaitun and os.clock() < t and level() < ((M.Tutorial.TrainLevel) or 2) do task.wait(0.5) end
        done = level() >= ((M.Tutorial.TrainLevel) or 2)
    elseif name == "Fight" or name == "Collect" then
        S.state = ("บทสอน: ตีมอนบทสอน + เก็บแร่ %d/%d"):format(math.min(ORE.carried() + TUT.banked(d), TUT.ores), TUT.ores)
        local pad = TUT.pad()
        if pad and #TUT.noobs() == 0 then MOVE.to(pad, 10) end
        TUT.fight(os.clock() + 20)
        ORE.pickup(80, true)
        if name == "Fight" then
            done = (tonumber(d.TutorialOreDrops) or 0) >= 1 and #TUT.noobs() == 0
        else
            done = ORE.carried() + TUT.banked(d) >= TUT.ores
        end
    elseif name == "Bank" or (name == "Forge" and (tonumber(d.ForgeCount) or 0) == 0 and TUT.banked(d) < TUT.ores) then
        if ORE.carried() + TUT.banked(d) < TUT.ores then
            S.state = "บทสอน: แร่ยังไม่ครบ -> ตีมอนเก็บเพิ่ม"
            TUT.fight(os.clock() + 20)
            ORE.pickup(80, true)
        else
            S.state = "บทสอน: เอาแร่ไปเตาตีเหล็ก (ฝากแร่)"
            MOVE.toShop(TUT.forgePart())
            local t = os.clock() + 10
            while alive() and os.clock() < t and TUT.banked(data() or d) < TUT.ores do task.wait(0.3) end
            if TUT.banked(data() or d) < TUT.ores then ORE.bank() end -- สำรอง: เข้า SafeZone ที่บ้าน (บทสอนไม่ขาย)
        end
        done = TUT.banked(data() or d) >= TUT.ores
    elseif name == "Forge" then
        S.state = "บทสอน: ตีเหล็กแร่ -> ลูกศรสแตนด์"
        -- ลองตีเหล็กจากที่ยืนอยู่ก่อน (เบื้องหลัง) • เซิร์ฟไม่ยอม -> ไปยืนในวงเตาแล้วตีใหม่
        local r, e = TUT.forge(d)
        if not okOf(r) then
            MOVE.toShop(TUT.forgePart())
            r, e = TUT.forge(d)
        end
        log("บทสอน: ตีเหล็ก " .. msgOf(r, e))
        task.wait(3)
        done = (tonumber((data() or d).ForgeCount) or 0) > 0
    elseif name == "Arrow" then
        S.state = "บทสอน: ใช้ลูกศรสแตนด์"
        for key, c in pairs(type(d.Arrows) == "table" and d.Arrows or {}) do
            if (tonumber(c) or 0) > 0 then
                local r, e = invoke("UseArrow", key)
                log(("บทสอน: ใช้ลูกศร %s %s"):format(tostring(key), msgOf(r, e)))
                task.wait(4)
                break
            end
        end
        done = (tonumber((data() or d).ArrowsUsed) or 0) > 0
    elseif name == "Equip" then
        S.state = "บทสอน: ใส่สแตนด์ใหม่"
        invoke("EquipBest")
        task.wait(1.5)
        local d2 = data() or d
        local eq = type(d2.Equipped) == "table" and d2.Equipped or {}
        if eq[1] == nil or eq[1] == d2.StarterStand then
            -- ใส่ตัวใหม่ให้อยู่ช่องแรก (ถอดตัวเริ่มต้นออกก่อน)
            for key in pairs(type(d2.Cards) == "table" and d2.Cards or {}) do
                if key ~= d2.StarterStand then
                    if eq[1] == d2.StarterStand then invoke("Unequip", d2.StarterStand); task.wait(0.5) end
                    invoke("Equip", key)
                    break
                end
            end
            task.wait(1.5)
        end
        d2 = data() or d
        done = type(d2.Equipped) == "table" and d2.Equipped[1] ~= nil and d2.Equipped[1] ~= d2.StarterStand
    else
        task.wait(1)
    end
    -- ผ่านขั้นแล้ว: แจ้งเซิร์ฟเหมือนตัวเกม (เกมก็ส่งเองอยู่แล้ว ส่งซ้ำไม่เป็นไร)
    if done then
        fire("TutorialStep", i)
        task.wait(1.5)
        local d3 = data()
        if d3 and math.clamp(tonumber(d3.Tutorial) or 8, 1, 8) >= 8 then
            invoke("TutorialFinish")
            log("บทสอนจบแล้ว! UI เปิดครบ ไปตีบอสต่อได้")
        end
    end
end
function KT.step()
    local d = data()
    if not d then S.state = "รอข้อมูลผู้เล่น..."; task.wait(1); return end
    -- 0) ยังอยู่ในบทสอน: ประตูบอสโซนแรกเปิดเมื่อจบบทสอน (Tutorial.Done) -> ฟาร์มไปก่อน
    local inTut = false
    pcall(function() inTut = M.Tutorial.Protected(d) end)
    if inTut then
        local step = M.Tutorial.Steps[tonumber(d.Tutorial) or 1]
        S.boss = ("ยังอยู่ในบทสอน (ขั้น %s: %s) • ทำบทสอนในเกมให้จบ ประตูบอสถึงจะเปิด • ระหว่างนี้ฟาร์มให้"):format(tostring(d.Tutorial), tostring(step))
        if cfg.tutorial then TUT.step(d); return end
    end
    -- 1) พร้อมตีบอส -> ไปตี
    if cfg.boss and not inTut then
        local b, why = MAP.nextBoss(d)
        if b then
            local need = KT.bossNeed(b)
            S.boss = ("บอสถัดไป %s (%s) Lv %d • ต้องเลเวล %d • ตอนนี้ %d"):format(tostring(b.id), tostring(b.gate), b.lvl or 0, need, level(d))
            local waitT = KT.bossWait[b.gate] or 0
            local known = b.spawn and (b.lvl or 0) > 0
            if not known then
                -- ไม่รู้จุดเกิด/เลเวลบอส: ห้ามนับเป็นเลเวล 0 (เดิมวนไปตีบอสค้าง) -> ฟาร์มตามปกติไปก่อน
                S.boss = ("ยังหาจุดบอส %s ไม่เจอ • ฟาร์มไปก่อน"):format(tostring(b.id))
            elseif level(d) >= need and os.clock() >= waitT then KT.fightBoss(b); return
            elseif level(d) >= need and os.clock() < waitT then
                -- รอบอสเกิด: ตีมอนที่แรงสุดที่เลเวลถึงไปก่อน
                S.boss = S.boss .. (" • รอบอสเกิด อีก %d วิ ตีมอนไปก่อน"):format(math.ceil(waitT - os.clock()))
                if KT.mobs(waitT) then return end
            end
        else
            S.boss = tostring(why)
        end
    end
    -- 2) อัปเกรดเบื้องหลังไม่ผ่าน -> ไปยืนในวงร้านอัปเกรดแล้วซื้อ (เว้น 5 นาทีต่อครั้ง)
    if SYS.upNeedShop and os.clock() - (KT.upShopAt or -1e9) > 300 then
        SYS.upNeedShop = false
        KT.upShopAt = os.clock()
        local part = MOVE.shopPart("Upgrades")
        if part then
            S.state = "ไปร้านอัปเกรด (ซื้อเบื้องหลังไม่ได้)"
            if MOVE.toShop(part) then SYS.upgrades(); SYS.upNeedShop = false end
            return
        end
    end
    -- 2.5) ฟักไข่สัตว์เลี้ยง (เช็กทุก 3 นาที เงินพอค่อยไป)
    if cfg.petHatch and os.clock() - (KT.eggAt or -1e9) > 180 then
        KT.eggAt = os.clock()
        if SYS.eggPlan(d) then SYS.hatch(); return end
    end
    -- 2.8) ไล่ตีบอสที่ผ่านแล้ว จากตัวหลังสุดลงมา • ตัวที่ตายรอเกิด/ตีไม่ลงข้ามไป • หมดทุกตัว = ตีมอนจนกว่าบอสตัวแรกจะเกิด
    if cfg.bossFarm and cfg.boss then
        local list, soonest = MAP.farmBosses(d), nil
        for _, b in ipairs(list) do
            if level(d) >= KT.bossNeed(b) then
                local w = KT.bossWait[b.gate] or 0
                if os.clock() >= w then KT.fightBoss(b, false, true); return end
                if not soonest or w < soonest then soonest = w end
            end
        end
        if soonest then
            S.boss = ("ไล่ตีบอส: ทุกตัวรอเกิด • ตัวแรกเกิดอีก %d วิ -> ตีมอนไปก่อน"):format(math.ceil(soonest - os.clock()))
            if KT.mobs(math.min(soonest, os.clock() + cfg.mobMin * 60)) then return end
        end
    end
    -- 3) ฟาร์ม: ฝึก / ตีมอน / สลับ
    local mode = cfg.farmMode
    if mode == "ฝึกกระสอบอย่างเดียว" then
        KT.train(os.clock() + 30)
    elseif mode == "ตีมอนอย่างเดียว" then
        KT.mobs(os.clock() + 30)
    else
        KT.mixTrain = not KT.mixTrain
        if KT.mixTrain then KT.train(os.clock() + cfg.trainMin * 60) else KT.mobs(os.clock() + cfg.mobMin * 60) end
    end
end

-- ลูปหลักไก่ตัน
task.spawn(function()
    while alive() do
        if cfg.kaitun then
            local ok, e = pcall(KT.step)
            if not ok then log("ไก่ตันพัง: " .. tostring(e)); task.wait(2) end
        else
            S.state = "ปิดอยู่"
            task.wait(1)
        end
        task.wait(0.2)
    end
end)
-- ลูประบบเสริม (ทำเบื้องหลังตลอดตอนไก่ตันเปิด ไม่ต้องรอฟาร์มจบ)
task.spawn(function()
    local nextT = {}
    local jobs = {
        { "autoAttack", 10, SYS.autoAttack }, { "rebirth", 5, SYS.rebirth }, { "upgrade", 10, SYS.upgrades },
        { "cosmetics", 15, SYS.cosmetics }, { "stands", 30, SYS.stands }, { "traits", 60, SYS.traits }, { "rewards", 60, SYS.rewards },
        { "armor", 30, SYS.armor }, { "potions", 30, SYS.potions },
    }
    while alive() do
        if cfg.kaitun then
            for _, j in ipairs(jobs) do
                if os.clock() >= (nextT[j[1]] or 0) then
                    nextT[j[1]] = os.clock() + j[2]
                    local ok, e = pcall(j[3])
                    if not ok then log(j[1] .. " พัง: " .. tostring(e)) end
                end
            end
        end
        task.wait(1)
    end
end)
-- ใช้สกิล: Auto Attack ของเกมกดแค่ท่าหลัก (M1) • สกิลผูกไว้กับปุ่ม AbilityConfig.Keys (E F R Q G T Z X C V = ช่อง 1-10)
--   กดปุ่มเฉพาะช่องที่เกมผูกไว้จริง (ContextActionService "Ability<n>") • เกมเช็กคูลดาวน์ + เล็งศัตรูใกล้สุดให้เอง
--   กดเฉพาะตอนตีมอน / ตีบอส (ตอนฝึกกระสอบไม่กด)
function SKILL.press()
    if not (M.Ability and M.Ability.Keys) then return 0 end
    local CAS = game:GetService("ContextActionService")
    local VIM = game:GetService("VirtualInputManager")
    local n = 0
    for i, key in ipairs(M.Ability.Keys) do
        local bound = false
        pcall(function() local info = CAS:GetBoundActionInfo("Ability" .. i); bound = type(info) == "table" and next(info) ~= nil end)
        if bound then
            pcall(function()
                VIM:SendKeyEvent(true, key, false, game)
                task.wait(0.03)
                VIM:SendKeyEvent(false, key, false, game)
            end)
            n += 1; SKILL.used += 1
            task.wait(0.05)
        end
    end
    return n
end
task.spawn(function()
    while alive() do
        if cfg.kaitun and cfg.skills and SKILL.fighting then pcall(SKILL.press) end
        task.wait(math.clamp(tonumber(cfg.skillGap) or 0.4, 0.1, 5))
    end
end)
-- กันหลุด AFK
pcall(function()
    local VU = game:GetService("VirtualUser")
    LocalPlayer.Idled:Connect(function()
        if alive() and cfg.antiAfk then pcall(function() VU:CaptureController(); VU:ClickButton2(Vector2.new()) end) end
    end)
end)

---------------------------------------------------------------- หน้าต่าง (WindUI)
local UI = { opts = {}, ready = false }
local WindUI
do
    local url = "https://github.com/Footagesus/WindUI/releases/latest/download/main.lua"
    local file = "SEHub/windui.lua"
    local ok, lib = pcall(function()
        local src
        if canFile and isfile(file) then src = readfile(file) end
        if not src or #src < 1000 then
            src = game:HttpGet(url)
            pcall(function()
                if typeof(makefolder) == "function" and not (typeof(isfolder) == "function" and isfolder("SEHub")) then makefolder("SEHub") end
                writefile(file, src)
            end)
        end
        return loadstring(src)()
    end)
    if ok and type(lib) == "table" then WindUI = lib else
        ok, lib = pcall(function() return loadstring(game:HttpGet(url))() end)
        WindUI = ok and type(lib) == "table" and lib or nil
    end
end
if not WindUI then log("โหลด WindUI ไม่ได้"); return end

local Window = WindUI:CreateWindow({
    Title = "Stand Evolution • ไก่ตัน", Author = VERSION, Folder = "SEHub", Icon = "zap",
    Size = UDim2.fromOffset(720, 520), Theme = "Dark", Transparent = false, SideBarWidth = 180,
    OpenButton = { Title = "SE", Enabled = true, Draggable = true },
})
pcall(function() Window:SetToggleKey(Enum.KeyCode.H) end)
pcall(function()
    local cam = workspace.CurrentCamera
    local v = cam.ViewportSize
    Window:SetUIScale(math.clamp(math.min(v.X * 0.6 / 720, v.Y * 0.75 / 520, 1), 0.4, 1.2))
end)

-- ตัวช่วยสร้างปุ่ม: ค่าเริ่มต้นจาก cfg (ที่บันทึกไว้) • เปลี่ยนแล้วบันทึกทันที
local function section(tab, title) local ok, s = pcall(function() return tab:Section({ Title = title, Opened = true }) end) return ok and s or tab end
local function toggle(sec, key, title, desc, fn)
    local el = sec:Toggle({ Title = title, Desc = desc, Value = cfg[key] == true, Callback = function(v)
        cfg[key] = v == true
        if UI.ready then save() end
        if fn then pcall(fn, cfg[key]) end
    end })
    UI.opts[key] = el
    return el
end
local function slider(sec, key, title, desc, min, max, step)
    return sec:Slider({ Title = title, Desc = desc, Step = step or 1, Value = { Min = min, Max = max, Default = cfg[key] }, Callback = function(v)
        cfg[key] = tonumber(v) or cfg[key]
        if UI.ready then save() end
    end })
end
local function dropdown(sec, key, title, desc, values)
    return sec:Dropdown({ Title = title, Desc = desc, Values = values, Value = cfg[key], Callback = function(v)
        if type(v) == "string" then cfg[key] = v; if UI.ready then save() end end
    end })
end
local function para(sec, title) local ok, p = pcall(function() return sec:Paragraph({ Title = title, Desc = "-" }) end) return ok and p or nil end
local function setP(p, t) if p then pcall(function() p:SetDesc(t) end) end end

local T = {
    kt = Window:Tab({ Title = "ไก่ตัน", Icon = "zap" }),
    farm = Window:Tab({ Title = "ฟาร์ม / บอส", Icon = "swords" }),
    up = Window:Tab({ Title = "อัปเกรด / สแตนด์", Icon = "trending-up" }),
    reward = Window:Tab({ Title = "รางวัล / แร่", Icon = "gift" }),
    misc = Window:Tab({ Title = "ตั้งค่า", Icon = "settings" }),
}

-- ไก่ตัน
local P = {}
do
    local s1 = section(T.kt, "1. เปิดไก่ตัน")
    P.kt = para(s1, "สถานะ")
    toggle(s1, "kaitun", "⚡ เปิดโหมดไก่ตัน", "ฟาร์มพลัง -> เลเวลถึงเมื่อไหร่ไปตีบอสโซนถัดไป -> เกิดใหม่เมื่อถึงเกณฑ์ • อัปเกรด/สแตนด์/รางวัล/แร่ ทำเบื้องหลังให้เอง", function(v)
        if UI.ready then log(v and "เปิดไก่ตัน" or "ปิดไก่ตัน") end
        if v then S.start = os.clock() end
    end)
    local s2 = section(T.kt, "2. สิ่งที่ไก่ตันทำ (เปิดให้แล้วทั้งหมด)")
    toggle(s2, "tutorial", "ทำบทสอนของเกมให้ (ไอดีใหม่)", "ฝึก -> ตีมอน -> เก็บแร่ -> เอาแร่ไปเตา -> ตีเหล็กได้ลูกศร -> ใช้ลูกศร -> ใส่สแตนด์ใหม่ • จบแล้ว UI เปิดครบ + ประตูบอสเปิด")
    toggle(s2, "autoAttack", "เปิด Auto Attack ของเกม", "ตีมอน/บอสใกล้ตัวให้เอง (ตั้งค่าเดียวกับในเกม)")
    toggle(s2, "skills", "ใช้สกิลทุกช่อง", "Auto Attack ของเกมกดแค่ M1 • อันนี้กดสกิล E F R Q G T Z X C V ให้ตอนตีมอน/บอส")
    toggle(s2, "boss", "ไปตีบอสเมื่อเลเวลถึง", "ชนะ = โซนถัดไปเปิด • แพ้ = กลับไปฟาร์มเพิ่ม")
    toggle(s2, "rebirth", "เกิดใหม่อัตโนมัติ", "เลเวลถึงเกณฑ์เกิดใหม่เมื่อไหร่กดให้ (ได้ตัวคูณพลัง + กระสอบแรงขึ้น)")
    toggle(s2, "upgrade", "อัปเกรดด้วยเหรียญ", "Cash / Luck / Health / Carry ตัวที่ถูกสุดก่อน")
    toggle(s2, "arrows", "ใช้ลูกศรสแตนด์ทั้งหมด", "ได้สแตนด์ใหม่ / ตัวซ้ำ")
    toggle(s2, "standLevel", "อัปเลเวลสแตนด์", "ใช้ตัวซ้ำ + เหรียญ (สูงสุด Lv 10, +25% พลัง/เลเวล)")
    toggle(s2, "equipBest", "ใส่สแตนด์ที่ดีสุด", "ปุ่ม Equip Best ของเกม")
    toggle(s2, "pets", "ใส่สัตว์เลี้ยงที่ดีสุด")
    toggle(s2, "petHatch", "ฟักไข่สัตว์เลี้ยง", "ไข่ดีสุดที่ปลดล็อกแล้ว + เงินพอ (ไม่แตะเงินที่กันไว้ซื้อออร่า) • ฟักแล้วใส่ตัวดีสุด + รวมร่างทองให้")
    toggle(s2, "armor", "ใส่เกราะที่ดีสุด (Coat / Ring)", "ระดับสูงสุดก่อน • Ring เท่ากันเลือก Power")
    toggle(s2, "potions", "ใช้ยาที่มีในกระเป๋า", "ใช้ระดับสูงสุดก่อน เฉพาะชนิดที่หมดฤทธิ์ • ไม่ซื้อด้วย Robux")
    toggle(s2, "auras", "ซื้อ + ใส่ออร่า (ตัวคูณพลัง)", "ซื้อด้วยเหรียญ x1.5 -> x100 • ตัวถัดไปที่ถูกสุดก่อน")
    toggle(s2, "trails", "ซื้อ + ใส่เทรล (เดินเร็วขึ้น)", "ใช้เงินที่เหลือหลังกันไว้ซื้อออร่า")
    toggle(s2, "traits", "สุ่มเทรท (ใช้แต้มสุ่มที่มี)", "โหมด Auto ของเกม สุ่มจนได้ Legendary แล้วหยุด • ไม่ใช้ Robux")
    toggle(s2, "rewards", "รับรางวัล", "พลังออฟไลน์ • รายวัน • เควส • สมุดสแตนด์ • ของขวัญกลุ่ม • โค้ด")
    toggle(s2, "ores", "เก็บแร่ + ฝาก", "แร่ตกพื้นเก็บให้ • กระเป๋าเต็มกลับบ้านฝาก")
    toggle(s2, "forge", "ตีเหล็กแร่เป็นลูกศร (พลังขึ้น)", "ฝากแร่ที่วงเตา -> ตีเหล็กทั้งหมด -> ใช้ลูกศร + ใส่สแตนด์ดีสุด • เปิดอันนี้จะไม่ขายแร่")
    toggle(s2, "sell", "ขายแร่หลังฝาก", "ได้เหรียญไว้อัปเกรด (เก็บระดับที่ตั้งไว้ในแท็บรางวัล/แร่)")
end

-- ฟาร์ม / บอส
do
    local s1 = section(T.farm, "1. วิธีฟาร์มพลัง")
    dropdown(s1, "farmMode", "วิธีฟาร์ม", "ฝึกกระสอบ = ปลอดภัย AFK • ตีมอน = ได้พลัง + แร่ + เหรียญ", { "สลับ (ฝึก + ตีมอน)", "ฝึกกระสอบอย่างเดียว", "ตีมอนอย่างเดียว" })
    slider(s1, "trainMin", "สลับ: ฝึกกี่นาที", nil, 1, 30)
    slider(s1, "mobMin", "สลับ: ตีมอนกี่นาที", nil, 1, 30)
    slider(s1, "mobMargin", "ตีมอนเลเวลสูงกว่าเราได้กี่เลเวล", "0 = เลือกมอนที่เลเวลไม่เกินเรา", 0, 50)
    local s2 = section(T.farm, "2. ตีบอส")
    P.boss = para(s2, "บอส")
    slider(s2, "bossPct", "ไปตีบอสเมื่อเลเวลถึงกี่ % ของเลเวลบอส", "100 = เลเวลเท่าบอส", 50, 200)
    slider(s2, "bossRetryAdd", "แพ้แล้วรอบหน้าบวกเพิ่มกี่ %", nil, 0, 50)
    slider(s2, "bossTimeout", "ตีบอสนานสุดกี่วินาที", "เกินนี้นับว่าแพ้ กลับไปฟาร์ม", 60, 600)
    toggle(s2, "bossFarm", "ไล่ตีบอสที่ผ่านแล้ว (หลังสุดลงมา)", "วาร์ปไปบอสตัวหลังสุดที่เลเวลถึง -> ล้มแล้วไล่ลงมาทีละตัว • ตัวที่ตายรอเกิดข้ามไป • บอสหมด = ไปตีมอนจนกว่าจะเกิดใหม่")
    toggle(s2, "dodge", "วาร์ปหลบสกิลบอส", "อ่านคำเตือนท่าบอส (วงแดงบนพื้น) ด้วยสูตรเดียวกับเกม • จุดยืนโดน = วาร์ปไปจุดปลอดภัยใกล้สุด ท่าจบแล้วกลับใต้บอส")
    toggle(s2, "hugBoss", "ยืนใต้บอส (หลบสกิลบอส)", "ล็อกตัวเราไว้ใต้บอสตลอด ขยับตามบอสทุก 0.15 วิ • ท่าบอสส่วนใหญ่ยิงออกข้างหน้า/รอบตัว")
    slider(s2, "hugOffset", "ห่างจากกลางตัวบอสกี่สตัด", "0 = ใต้บอสพอดี", 0, 15)
    slider(s2, "skillGap", "กดสกิลทุกกี่วินาที", "เกมเช็กคูลดาวน์เอง กดถี่ได้", 0.1, 3, 0.1)
    s2:Button({ Title = "ไปตีบอสถัดไปเดี๋ยวนี้", Desc = "ไม่รอเลเวล", Callback = function()
        task.spawn(function() local d = data(); local b = d and MAP.nextBoss(d); if b then KT.fightBoss(b, true) end end)
    end })
end

-- อัปเกรด / สแตนด์
do
    local s1 = section(T.up, "1. อัปเกรดด้วยเหรียญ")
    P.up = para(s1, "อัปเกรด")
    toggle(s1, "upCash", "Cash (เหรียญ +%)")
    toggle(s1, "upLuck", "Luck (โชค)")
    toggle(s1, "upHealth", "More HP (เลือด)")
    toggle(s1, "upCarry", "Carry (ถือแร่ได้มากขึ้น)")
    dropdown(s1, "spendFirst", "ใช้เงินกับอะไรก่อน", "ออร่าก่อน = เก็บเงินไว้ซื้อออร่าตัวถัดไป ไม่เอาไปอัปเกรด (ออร่าเพิ่มพลังเยอะสุด)", { "ออร่าก่อน (เก็บเงินรอ)", "อัปเกรดก่อน" })
    s1:Button({ Title = "อัปเกรดตอนนี้", Callback = function() task.spawn(SYS.upgrades) end })
    local s2 = section(T.up, "2. สแตนด์")
    P.stand = para(s2, "สแตนด์")
    s2:Button({ Title = "ใช้ลูกศร + อัปเลเวล + ใส่ดีสุด ตอนนี้", Callback = function() task.spawn(SYS.stands) end })
    slider(s2, "petMax", "ฟักไข่รอบละกี่ใบ", "ไก่ตันเช็กทุก 3 นาที เงินพอค่อยไปฟัก", 1, 100)
    s2:Button({ Title = "ใส่เกราะ + ใช้ยา + ใส่สัตว์เลี้ยงดีสุด ตอนนี้", Callback = function() task.spawn(function() SYS.armor(); SYS.potions(); invoke("Pets", "EquipBest"); SYS.golden() end) end })
    s2:Button({ Title = "เกิดใหม่ตอนนี้ (ถ้าถึงเกณฑ์)", Callback = function() task.spawn(SYS.rebirth) end })
end

-- รางวัล / แร่
do
    local s1 = section(T.reward, "1. รางวัล")
    P.reward = para(s1, "รางวัล")
    s1:Input({ Title = "โค้ด (คั่นด้วยเว้นวรรค)", Desc = "ใส่ครั้งเดียว สคริปต์แลกให้ทุกไอดี", Value = cfg.codes, Placeholder = "CODE1 CODE2", Callback = function(v)
        cfg.codes = tostring(v or ""); if UI.ready then save() end
    end })
    s1:Button({ Title = "รับรางวัลตอนนี้", Callback = function() task.spawn(SYS.rewards) end })
    local s2 = section(T.reward, "2. แร่")
    P.ore = para(s2, "แร่")
    dropdown(s2, "keepRarity", "ขายแร่: เก็บระดับนี้ขึ้นไปไว้", "เก็บไว้ตีเกราะที่ Forge", { "ขายหมด", "Rare", "Epic", "Legendary", "Mythic", "Secret" })
    s2:Button({ Title = "กลับบ้านฝาก + ขายแร่ตอนนี้", Callback = function() task.spawn(ORE.bank) end })
end

-- ตั้งค่า
do
    local s1 = section(T.misc, "1. การเคลื่อนที่")
    dropdown(s1, "moveMode", "วิธีไปจุดหมาย", "เดินหาเส้นทางอ้อมกำแพงเป็นหลัก • ติดแล้ววาร์ปทะลุ (ปิดการชนชั่วคราว พุ่งตรงไป ทะลุกำแพง)", { "วาร์ปทันที", "เดิน + วาร์ปทะลุถ้าติด", "เดินอย่างเดียว", "วาร์ปทะลุทุกอย่าง" })
    slider(s1, "flySpeed", "ความเร็ววาร์ป (สตัด/วิ)", nil, 20, 200)
    local s2 = section(T.misc, "2. อื่นๆ")
    toggle(s2, "antiAfk", "กันหลุด AFK")
    toggle(s2, "hud", "แสดงกล่องสถานะบนจอ")
    P.save = para(s2, "การบันทึก")
    P.log = para(s2, "บันทึก")
end
UI.ready = true

---------------------------------------------------------------- กล่องสถานะบนจอ (HUD)
local HUD = {}
pcall(function()
    local gui = Instance.new("ScreenGui")
    gui.Name = "SEHud"; gui.ResetOnSpawn = false; gui.IgnoreGuiInset = true; gui.DisplayOrder = 50
    gui.Parent = (typeof(gethui) == "function" and gethui()) or LocalPlayer:WaitForChild("PlayerGui")
    local card = Instance.new("Frame")
    card.Size = UDim2.fromOffset(330, 170); card.Position = UDim2.new(1, -344, 0, 70)
    card.BackgroundColor3 = Color3.fromRGB(20, 18, 32); card.BackgroundTransparency = 0.08; card.BorderSizePixel = 0; card.Parent = gui
    Instance.new("UICorner", card).CornerRadius = UDim.new(0, 12)
    local st = Instance.new("UIStroke", card); st.Color = Color3.fromRGB(140, 90, 255); st.Thickness = 1.5
    local lbl = Instance.new("TextLabel")
    lbl.BackgroundTransparency = 1; lbl.Position = UDim2.fromOffset(12, 8); lbl.Size = UDim2.new(1, -24, 1, -16)
    lbl.Font = Enum.Font.GothamMedium; lbl.TextSize = 13; lbl.TextColor3 = Color3.fromRGB(235, 235, 245)
    lbl.TextXAlignment = Enum.TextXAlignment.Left; lbl.TextYAlignment = Enum.TextYAlignment.Top; lbl.TextWrapped = true; lbl.RichText = true
    lbl.Parent = card
    HUD.gui, HUD.card, HUD.lbl = gui, card, lbl
end)

local function fmtTime(s)
    s = math.max(0, math.floor(s))
    return ("%02d:%02d:%02d"):format(s // 3600, (s % 3600) // 60, s % 60)
end
task.spawn(function()
    local base
    while alive() do
        pcall(function()
            local d = data()
            local lv = level(d)
            local pw = d and num(d.Power) or 0
            if d and not base then base = { pw = pw, at = os.clock() } end
            local hrs = base and math.max((os.clock() - base.at) / 3600, 1 / 60) or 1
            local rate = base and (pw - base.pw) / hrs or 0
            local need = d and M.Prog and M.Prog.RebirthLevelRequirement(tonumber(d.Rebirths) or 0) or 0
            setP(P.kt, ("%s\nเลเวล %d • พลัง %s (+%s/ชม.)\nเกิดใหม่ %d ครั้ง (ถัดไปที่ Lv %s)\n%s"):format(
                S.state, lv, fmt(pw), fmt(rate), d and tonumber(d.Rebirths) or 0, tostring(need), S.boss))
            setP(P.boss, S.boss)
            setP(P.up, ("%s\nเหรียญ %s • อัปไปแล้ว %d ครั้ง"):format(S.up, fmt(d and num(d.Cash) or 0), S.ups))
            setP(P.stand, ("%s\n%s\n%s\n%s"):format(S.stand, S.rebirth, tostring(S.cos or "-"), tostring(S.pet or "สัตว์เลี้ยง: -")))
            setP(P.reward, S.reward)
            setP(P.ore, ("%s\nถือแร่ %d/%d"):format(S.ore, ORE.carried(), ORE.capacity()))
            setP(P.save, canFile and ("บันทึกอัตโนมัติทุกครั้งที่เปลี่ยน • ล่าสุด " .. tostring(SAVE.at or "-")) or "ตัวรันนี้บันทึกไฟล์ไม่ได้")
            setP(P.log, table.concat(logs, "\n"))
            if HUD.gui then
                HUD.gui.Enabled = cfg.hud and cfg.kaitun
                HUD.lbl.Text = ("<b>⚡ ไก่ตัน Stand Evolution</b>  <font color='#9a8cff'>%s</font>\n%s\nเลเวล <b>%d</b> • พลัง %s (+%s/ชม.)\nเกิดใหม่ %d • เหรียญ %s • ถือแร่ %d/%d\n%s\n⏱ %s"):format(
                    VERSION, S.state, lv, fmt(pw), fmt(rate), d and tonumber(d.Rebirths) or 0, fmt(d and num(d.Cash) or 0),
                    ORE.carried(), ORE.capacity(), S.boss, fmtTime(os.clock() - S.start))
            end
        end)
        task.wait(1)
    end
    pcall(function() HUD.gui:Destroy() end)
end)

pcall(function() WindUI:Notify({ Title = "Stand Evolution " .. VERSION, Content = "กด H ซ่อน/โชว์ • เปิดไก่ตันที่แท็บแรก", Duration = 6, Icon = "zap" }) end)
log("โหลดเสร็จ " .. VERSION)
