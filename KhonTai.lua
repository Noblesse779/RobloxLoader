--[[
    คนใต้เนทีฟ - ชาวใต้แท้ • สคริปต์ฟาร์มแบบแยกแท็บ เปิดทีละอย่างเอง (ไทย)
    ใช้กับแมพ 129481103505596
    ทำงานเบื้องหลังทั้งหมด ไม่ยุ่งกับเมาส์/คีย์บอร์ด ไม่เปิดมินิเกมสู้ปลาบนจอ
    ปุ่มซ่อน/โชว์หน้าต่าง: RightShift (มือถือกดปุ่มกลมบนจอ)
]]
local VERSION = "4.1"
local PLACE = 129481103505596

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Run = game:GetService("RunService")
local Http = game:GetService("HttpService")
local UIS = game:GetService("UserInputService")
local LP = Players.LocalPlayer
local env = (getgenv and getgenv()) or _G

local function tell(title, text, sec)
    task.spawn(function()
        for _ = 1, 20 do
            if pcall(function() game:GetService("StarterGui"):SetCore("SendNotification", { Title = title, Text = text, Duration = sec or 6 }) end) then return end
            task.wait(0.5)
        end
    end)
end
if game.PlaceId ~= PLACE then tell("สคริปต์คนใต้", "สคริปต์นี้ใช้ได้เฉพาะแมพ คนใต้เนทีฟ") return end
if env.__KhonTai and env.__KhonTai.close then pcall(env.__KhonTai.close) end

local X = { alive = true, conns = {}, status = "กำลังเปิดสคริปต์", log = {} }
env.__KhonTai = X
local function trim(e) return (tostring(e):gsub("^.-:%d+: ", "")) end
-- [1] ConnectionManager: เก็บการเชื่อมต่ออีเวนต์ไว้ที่เดียว ตัดทิ้งครบตอนปิดสคริปต์
local ConnectionManager = { list = X.conns }
function ConnectionManager:Add(c) table.insert(self.list, c); return c end
function ConnectionManager:WipeAll()
    for _, c in self.list do pcall(function() c:Disconnect() end) end
    table.clear(self.list)
end
-- [2] isolate: ส่วนไหนพังก็พังแค่ส่วนนั้น
local function isolate(cb, ...)
    if type(cb) ~= "function" then return false, "not a function" end
    local r = table.pack(pcall(cb, ...))
    if not r[1] then warn("[KhonTai] " .. tostring(r[2])) end
    return table.unpack(r, 1, r.n)
end
local function on(sig, fn) return ConnectionManager:Add(sig:Connect(function(...) isolate(fn, ...) end)) end
local function say(s) X.status = s end
local function log(s, kind)
    local top = X.log[1]
    if top and top.raw == s then top.n += 1; top[1], top[2] = os.date("%H:%M"), s .. " (x" .. top.n .. ")" return end -- ข้อความซ้ำ นับรวมบรรทัดเดียว
    table.insert(X.log, 1, { os.date("%H:%M"), s, kind, raw = s, n = 1 })
    if #X.log > 60 then table.remove(X.log) end
end
local function comma(n)
    local s, k = tostring(math.floor((tonumber(n) or 0) + 0.5)), nil
    repeat s, k = s:gsub("^(-?%d+)(%d%d%d)", "%1,%2") until k == 0
    return s
end
tell("คนใต้ v" .. VERSION, "กำลังเปิดสคริปต์...", 4)

---------------------------------------------------------------- ข้อมูลเกม (อ่านจากเกมสด ๆ)
if not game:IsLoaded() then game.Loaded:Wait() end
local Shared = RS:WaitForChild("Shared", 60)
if not Shared then tell("สคริปต์คนใต้", "เกมยังโหลดไม่เสร็จ ลองรันใหม่อีกครั้ง") return end
local function need(...)
    local o = Shared
    for _, n in { ... } do o = o:WaitForChild(n, 20); if not o then error("ไม่เจอข้อมูลเกม: " .. n, 0) end end
    return require(o)
end
local function maybe(...) local ok, m = pcall(need, ...); return ok and m or nil end
local G = {}
do
    local ok, e = pcall(function()
        G.Remotes = need("Remotes"); G.Fishing = need("Config", "Fishing"); G.Rods = need("Config", "Rods")
        G.Fish = need("Config", "Fish"); G.Economy = need("Config", "Economy"); G.Raft = need("Config", "RaftLevels")
        G.Market = need("Config", "Market"); G.Shops = need("Config", "Shops")
        G.Cast = need("CastRules"); G.Sim = need("ReelSim"); G.Water = need("Water")
    end)
    if not ok then tell("สคริปต์คนใต้", "เกมอัปเดตจนสคริปต์อ่านไม่ได้: " .. trim(e), 12) return end
    G.Text = maybe("Text"); G.CastBoat = maybe("CastBoat"); G.RaftMarkers = maybe("RaftMarkers")
    G.Orchard = maybe("Config", "Orchard"); G.Claim = maybe("OrchardClaim")
    G.Trunk = maybe("CoconutTrunk"); G.Climb = maybe("Config", "CoconutClimb"); G.Crab = maybe("Config", "CrabTrap"); G.Garden = maybe("Config", "Garden")
    G.Gfx = maybe("GraphicsQuality"); G.Escape = maybe("Config", "JailEscape"); G.Tutor = maybe("Config", "Tutorial")
    G.Xmas = maybe("Config", "Xmas"); G.FM = maybe("FishMath"); G.Rim = maybe("CageRim"); G.Plots = maybe("Config", "Plots")
    G.Zones = maybe("Config", "Zones"); G.Shapes = maybe("SeaZoneShapes"); G.Board = maybe("Config", "BoatBoard"); G.Fuel = maybe("Config", "Fuel")
    if G.Orchard and G.Orchard.applyChisel then pcall(G.Orchard.applyChisel) end
end
local function words(key, args) -- แปลคำตอบของเกมเป็นไทย
    if not key then return "เกมไม่ตอบ" end
    if G.Text then
        local ok, s = pcall(G.Text.translate, key, args)
        if ok and type(s) == "string" and s ~= "" then return s end
    end
    return tostring(key)
end
-- [3] RateLimiter: ส่งคำสั่งรวมกันไม่เกิน 3 ครั้ง/วินาที เกินแล้วรอคิว
local RateLimiter = {}
RateLimiter.__index = RateLimiter
function RateLimiter.new(max, rate) return setmetatable({ tokens = max, max = max, rate = rate, at = os.clock() }, RateLimiter) end
function RateLimiter:Consume(cost)
    local t = os.clock()
    self.tokens = math.min(self.max, self.tokens + (t - self.at) * self.rate); self.at = t
    if self.tokens < cost then return false end
    self.tokens -= cost
    return true
end
local limiter = RateLimiter.new(3, 3)
local TIMED = { HookFish = true, MinigameResult = true, FinishCut = true, CoconutClimb = true, TrapPullBeat = true, JailEscape = true } -- เกมจับจังหวะ รอคิวแล้วพลาด
local function ask(name, ...) -- เรียกคำสั่งเกม 1 ครั้ง คืนตารางเสมอ (ช้าเกิน 12 วิ = ถือว่าไม่ตอบ จะได้ไม่ค้างทั้งสคริปต์)
    local a, out, me = table.pack(...), nil, coroutine.running()
    while not limiter:Consume(1) and not TIMED[name] do task.wait(0.05) end
    local waiting = false
    task.spawn(function()
        local ok, r = pcall(function() return G.Remotes.get(name):InvokeServer(table.unpack(a, 1, a.n)) end)
        out = ok and type(r) == "table" and r or { ok = false, key = ok and "BAD_REQUEST" or "NOT_READY" }
        if waiting then waiting = false; task.spawn(me) end
    end)
    if not out then
        waiting = true
        task.delay(12, function() if waiting then waiting = false; task.spawn(me) end end)
        coroutine.yield()
    end
    return out or { ok = false, key = "NOT_READY" }
end
local function attr(n, d) local v = LP:GetAttribute(n); if v == nil then return d end return v end
local function money() return tonumber(attr("Money", 0)) or 0 end
local function char()
    local c = LP.Character
    local h, r = c and c:FindFirstChildOfClass("Humanoid"), c and c:FindFirstChild("HumanoidRootPart")
    if h and r and h.Health > 0 then return c, h, r end
end
local function flat(a, b) return Vector2.new(a.X - b.X, a.Z - b.Z).Magnitude end

---------------------------------------------------------------- ตั้งค่า (จำแยกตามรหัส)
local FILE = "KhonTai_" .. LP.UserId .. ".json"
local Cfg = {
    fish = false, rod = false, raft = false, rebirth = false, -- ปิดไว้ก่อน จะได้ไม่ใช้เงินเองโดยไม่ได้สั่ง
    sell = true, sellOn = false, -- ขายปลาเอง เปิดไว้ให้ (sellOn = เคยเปิดให้คนที่มีค่าเก่าแล้ว ทำครั้งเดียว)
    quest = false, daily = true, mail = false, afk = false, -- daily = หน้า "รางวัล" รับฟรี ไม่เสียเงิน เลยเปิดไว้ให้
    dailyOn = false, -- เคยเปิด daily ให้คนที่มีค่าเก่าแล้ว (ทำครั้งเดียว ปิดเองทีหลังได้)
    travel = "warp", enter = false, tutor = false, trap = false, garden = false, bail = false, flee = false, fleeAt = 35,
    steal = false, coco = false, pick = false, -- สามอันนี้เสี่ยงติดคุก
    cage = true, -- ถังเต็ม: เอาตัวที่คุ้มไปขุนในกระชังก่อนขาย
    loop = true, -- วนเรือ: ไปจุดดีสุด ตก กลับมาขาย เติมน้ำมัน วนไป
    smooth = false, -- ระยะใกล้เดินไปแทนวาร์ป
    hop = 100, -- วาร์ปจากเรือขึ้นฝั่งได้ไกลสุดกี่เมตร (ลดเองเมื่อวาร์ปไม่ผ่าน)
    crate = true, -- ตกบนเรือ: ใส่ลังสีฟ้าบนเรือให้เต็มก่อนแล้วขายทีเดียว
    boat = true, boatTo = "auto", -- ขึ้นนั่งขับเรือแล้วขับไปจุดตกปลาเอง
    startOn = false, -- เคยเปิดเข้าเกมเอง/ข้ามบทสอนให้แล้ว (ทำครั้งเดียว ปิดเองทีหลังได้)
    auto = true, autoOn = false, -- รันปุ๊บเริ่มตกปลา+ขาย+วนเรือเลย (autoOn = เคยเปิดซื้อเบ็ด/วนเรือให้คนที่มีค่าเก่าแล้ว ทำครั้งเดียว)
    held = "", -- งานที่ใช้เงินซึ่งถูกปิดด้วยปุ่มหยุดทุกงาน รันรอบหน้าจะเปิดคืนให้
    lowOn = false, -- เคยปรับภาพเบาสุดให้แล้ว (ทำครั้งเดียว ปรับภาพเองทีหลังได้)
    xmas = true, -- เกล็ดหิมะครบ: แลกกล่องคริสต์มาสแล้วเปิดเลย
    gardenOn = false, -- เคยเปิดสวนผักให้แล้ว (ทำครั้งเดียว ปิดเองทีหลังได้)
    mini = true, -- เข้าเกมแล้วย่อหน้าต่างสคริปต์ + ปิดหน้าต่างของเกมที่เด้งขึ้นมา
    cageAll = false, -- ขุนปลาดีทุกรอบแม้แพไกล (ปิด = แวะเฉพาะรอบที่คุ้มกว่าขายสด)
    fuelAt = 30, -- น้ำมันเหลือกี่ % ถึงขับไปเติม
    float = true, -- กันจมน้ำ: มีพื้นใสรองเท้าบนผิวน้ำ
    nick = "", -- ชื่อที่โชว์บนจอเราตอนถ่ายคลิป ("" = ชื่อจริง)
    legOn = false, -- เคยล้างระยะวาร์ปที่จำผิดตอนจมน้ำแล้ว (ทำครั้งเดียว)
    leg = 0, -- วาร์ปรวดเดียวไม่ผ่าน: วาร์ปทีละกี่เมตร (0 = รวดเดียว)
    giftOn = false, -- เคยเปิดรับเควส/จดหมายให้แล้ว (ทำครั้งเดียว ปิดเองทีหลังได้)
    durian = true, sator = true, palm = true, -- ผลไม้ที่จะเก็บตอนเปิดขโมยสวน
}
local Fresh = true -- รหัสที่ยังไม่เคยรันสคริปต์นี้
pcall(function()
    if isfile and isfile(FILE) then
        Fresh = false
        for k, v in Http:JSONDecode(readfile(FILE)) do if Cfg[k] ~= nil and type(v) == type(Cfg[k]) then Cfg[k] = v end end
    end
end)
local function save() pcall(function() if writefile then writefile(FILE, Http:JSONEncode(Cfg)) end end) end
if not isfile then Fresh = false end -- ตัวรันจำค่าไม่ได้: แยกรหัสใหม่/เก่าไม่ออก
if not Cfg.startOn then Cfg.startOn, Cfg.enter, Cfg.tutor = true, true, true; save() end
if Cfg.auto then -- ไม่ดูว่ารหัสใหม่หรือเก่า: รหัสที่เคยรันเวอร์ชันก่อนมีค่า "ปิด" จำไว้ เลยยืนเฉย
    Cfg.fish, Cfg.sell = true, true
    if not Cfg.autoOn then Cfg.autoOn, Cfg.rod, Cfg.loop = true, true, true end
    for k in Cfg.held:gmatch("%a+") do if k == "rod" or k == "raft" or k == "garden" then Cfg[k] = true end end
    Cfg.held = ""; save()
end
if not Cfg.gardenOn then Cfg.gardenOn, Cfg.garden = true, true; save() end
if not Cfg.legOn then Cfg.legOn, Cfg.leg, Cfg.hop, Cfg.travel = true, 0, 100, "warp"; save() end
if not Cfg.giftOn then Cfg.giftOn, Cfg.quest, Cfg.mail = true, true, true; save() end
if not Cfg.dailyOn then Cfg.dailyOn, Cfg.daily = true, true; save() end
if not Cfg.sellOn then Cfg.sellOn, Cfg.sell = true, true; save() end
local Hold, Fleet_ -- ลังบนเรือ / วนเรือ (นิยามอยู่ด้านล่าง)
local Brain = { away = nil, rod = nil, grab = Cfg.fish } -- rod = เบ็ดที่ผู้เล่นถือตกอยู่, grab = เบ็ดหลุดมือเพราะเกม/สคริปต์ ต้องหยิบคืน (ผู้เล่นเก็บเอง = ไม่หยิบ)
on(LP.CharacterAdded, function() if Cfg.fish then Brain.grab = true end end) -- เกิดใหม่: หยิบเบ็ดตกต่อ
local St = { t0 = os.clock(), caught = 0, lost = 0, sold = 0, earned = 0 }

---------------------------------------------------------------- เดินทาง: วาร์ป หรือ เดิน (เลือกได้)
local Deck = {} -- ที่ยืนบนเรือ (นิยามอยู่ด้านล่าง)
local Walk = { jump = 0, snap = 0, good = 0, at = nil }
local LEG = 14 -- ช่วงวาร์ปสั้นสุด สั้นกว่านี้เดินเอาดีกว่า
function Walk.warping() return Walk.force or Cfg.travel == "warp" end -- force = ระยะสั้นจากเรือขึ้นฝั่ง เดินไปไม่ได้
function Walk.giveUp(why) -- เซิร์ฟเวอร์ไม่ยอมให้วาร์ป: ไม่ฝืน เปลี่ยนเป็นเดินแล้วจำไว้
    if Cfg.travel ~= "warp" or Walk.force then return end
    Cfg.travel = "walk"; Walk.at = nil; save()
    log(why .. " เปลี่ยนเป็นเดินให้แล้ว", "bad")
end
function Walk.pulled() -- โดนดึงกลับหลังวาร์ป (ใช้ตอนที่ยังไม่ได้เดินไปไหน)
    local _, _, r = char()
    if not (r and Walk.at and flat(r.Position, Walk.at) > 12) then return false end
    if r ~= Walk.body or Walk.from and flat(r.Position, Walk.from) > (Walk.len or 0) * 2 + 60 then Walk.at = nil return false end -- ตาย/เกิดใหม่/เกมพาไปที่อื่น ไม่ใช่โดนดึงกลับ
    Walk.at = nil; Walk.snap += 1; Walk.good = 0; Walk.hops = 0
    if Walk.sea or Cfg.leg > 0 and (Walk.len or 0) > Cfg.leg * 1.2 then return true end -- วาร์ปจากเรือ: ตัวขับเรือจะเข้าใกล้ฝั่งกว่าเดิมเอง
    local leg = math.floor(math.min(Walk.len or 0, Cfg.leg > 0 and Cfg.leg or math.huge) * 0.6)
    Walk.bad = math.min(Walk.bad or math.huge, Walk.len or math.huge)
    if leg >= LEG then -- ไกลไป: ครั้งต่อไปวาร์ปเป็นช่วงสั้นลง
        Cfg.leg, Walk.snap = leg, 0; save()
        log("วาร์ปไกลไปโดนดึงกลับ จะวาร์ปทีละ " .. leg .. " ม. แทน")
    elseif Walk.snap >= 2 then Walk.giveUp("เซิร์ฟเวอร์ดึงตัวกลับทุกครั้งที่วาร์ป") end
    return true
end
local function rayDown(p, up, down) -- หาพื้นใต้จุดนี้ (ไม่นับตัวคน ผลไม้ น้ำ)
    local ig = {}
    for _, q in Players:GetPlayers() do if q.Character then table.insert(ig, q.Character) end end
    for _, n in { "OrchardFruit", "OrchardDropped", "OrchardOwners", "PoliceNPCs", "Vehicles", "FishingLines" } do local o = workspace:FindFirstChild(n); if o then table.insert(ig, o) end end
    local zones = workspace:FindFirstChild("Map") and workspace.Map:FindFirstChild("Zones"); if zones then table.insert(ig, zones) end
    local rp = RaycastParams.new()
    rp.FilterType = Enum.RaycastFilterType.Exclude; rp.FilterDescendantsInstances = ig; rp.IgnoreWater = true; rp.RespectCanCollide = true
    local hit = workspace:Raycast(p + Vector3.new(0, up or 8, 0), Vector3.new(0, -(down or 45), 0), rp)
    if hit and hit.Normal.Y > 0.75 and hit.Position.Y > G.Water.getHeight(p.X, p.Z) + 0.3 then return hit.Position + Vector3.new(0, 3, 0) end
end
function Walk.ground(p, near) -- จุดยืนจริงที่ใกล้ p ที่สุด ห่างไม่เกิน near
    local g = rayDown(p, (near or 9) <= 2.5 and 1 or 8); if g then return g end
    for _, ring in { 2, 4, 7, 10 } do
        if ring <= math.max(near or 0, 2) then
            for i = 0, 7 do local a = i * math.pi / 4; g = rayDown(p + Vector3.new(math.cos(a) * ring, 0, math.sin(a) * ring)); if g then return g end end
        end
    end
end
function Walk.put(r, p) Walk.body, Walk.from = r, r.Position; r.CFrame = CFrame.new(p) * (r.CFrame - r.CFrame.Position); r.AssemblyLinearVelocity = Vector3.zero end
function Walk.load(p) pcall(function() LP:RequestStreamAroundAsync(p, 5) end) end
function Walk.next(from, to, leg) -- พื้นที่ยืนได้ห่างไปไม่เกิน leg ในทางที่ใกล้เป้าขึ้น
    local d, base = flat(from, to), math.atan2(to.Z - from.Z, to.X - from.X)
    for _, k in { 1, 0.7, 0.45 } do
        for _, turn in { 0, 20, -20, 45, -45, 70, -70 } do
            local a = base + math.rad(turn)
            local p = from + Vector3.new(math.cos(a), 0, math.sin(a)) * (leg * k)
            local g = rayDown(p, 8, 45) or rayDown(p, 60, 140)
            if g and flat(g, to) < d - leg * k * 0.25 then return g end
        end
    end
    local best -- ทางตรงเป็นน้ำ/กำแพง: ไปตามทางเดินจริง
    for _, w in Walk.far(from, to) or {} do
        if flat(w.Position, from) > leg then break end
        best = w.Position
    end
    local g = best and flat(best, from) > 4 and rayDown(best, 8, 45)
    return g or nil
end
function Walk.legs(to, near, quick, close) -- วาร์ปทีละช่วงจนถึง (close = แค่เข้าไปใกล้พอวาร์ปช่วงสุดท้าย)
    local j, stop, seen = Walk.jump, os.clock() + 90, {}
    Walk.dry = nil
    while X.alive and os.clock() < stop and Cfg.leg > 0 and Walk.warping() do
        local _, _, r = char(); if not r then return false, "ตัวละครยังไม่เกิด" end
        local d = flat(r.Position, to)
        if d <= Cfg.leg * 1.1 then
            if close then return true end
            local ok, e, snap = Walk.leap(to, near, quick); if not snap or Walk.sea then return ok, e end
        else
            Walk.load(r.Position + (to - r.Position).Unit * Cfg.leg)
            local g = Walk.next(r.Position, to, Cfg.leg)
            if not g and close and d / Cfg.leg * 0.45 > 6 then Walk.dry = true return false, "เรืออยู่ไกลเกินจะข้ามน้ำทีละช่วง" end -- อยู่เหนือน้ำนานเกมนับว่าจม
            if not g and close then g = r.Position + Vector3.new(to.X - r.Position.X, 0, to.Z - r.Position.Z).Unit * Cfg.leg; g = Vector3.new(g.X, G.Water.getHeight(g.X, g.Z) + 4, g.Z) end -- ไปหาเรือ: ข้ามน้ำทีละช่วง
            local k = g and math.floor(g.X / 6) .. "," .. math.floor(g.Z / 6)
            if not g or seen[k] == Cfg.leg then Walk.dry = true return false, "ไม่เจอพื้นให้วาร์ปต่อไปทางนั้น" end -- วนที่เดิม = ไม่มีทาง
            seen[k] = Cfg.leg
            say("วาร์ปทีละช่วง (อีก " .. math.floor(d) .. " ม.)")
            Walk.len = flat(r.Position, g); Walk.put(r, g); Walk.at = g
            local till = os.clock() + 0.4
            repeat
                task.wait(0.05)
                if Walk.jump ~= j then return false, "กำลังหนีอยู่" end
                if not char() then return false, "ตัวละครยังไม่เกิด" end
            until Walk.pulled() or os.clock() > till
            Walk.hops = (Walk.hops or 0) + 1
            if Walk.hops >= 8 and Cfg.leg > 0 and Cfg.leg * 1.4 < (Walk.bad or math.huge) then Cfg.leg = math.floor(Cfg.leg * 1.4); Walk.hops = 0; save() end -- ผ่านมาหลายช่วงแล้ว ลองยาวขึ้น
        end
        if Walk.jump ~= j then return false, "กำลังหนีอยู่" end
    end
    return false, "เซิร์ฟเวอร์ดึงตัวกลับ"
end
function Walk.close(to) -- ก่อนวาร์ปขึ้นเรือ: ไกลเกินช่วงที่ผ่านก็ขยับเข้าไปทีละช่วงก่อน
    local _, _, r = char()
    if r and Cfg.leg > 0 and flat(r.Position, to) > Cfg.leg * 1.1 and not Deck.under() then Walk.sea = nil; Walk.legs(to, nil, true, true) end
    Walk.at = nil
end
function Walk.warp(to, near, quick) -- true = ถึงแล้ว
    local _, _, r = char(); if not r then return false, "ตัวละครยังไม่เกิด" end
    Walk.sea = Deck.under() and true or nil; Walk.dry = nil
    if Cfg.leg <= 0 or flat(r.Position, to) <= Cfg.leg * 1.1 then
        local ok, e, snap = Walk.leap(to, near, quick)
        if not snap or Walk.sea or Cfg.leg <= 0 or not Walk.warping() then return ok, e end
    end
    return Walk.legs(to, near, quick)
end
function Walk.leap(to, near, quick) -- วาร์ปรวดเดียว (ค่าที่ 3 = โดนดึงกลับ)
    local _, h, r = char(); if not r then return false, "ตัวละครยังไม่เกิด" end
    if h.Sit then h.Sit = false; task.wait(0.4) end
    if flat(r.Position, to) > 150 then Walk.load(to) end
    local j, g, stop = Walk.jump, nil, os.clock() + 5
    repeat g = Walk.ground(to, near); if not g then task.wait(0.25) end until g or os.clock() > stop or not X.alive
    if not g then return false, "ไม่เจอพื้นให้ยืนตรงนั้น" end
    if Walk.jump ~= j then return false, "กำลังหนีอยู่" end
    _, _, r = char(); if not r then return false, "ตัวละครยังไม่เกิด" end
    Walk.len = flat(r.Position, g); Walk.put(r, g)
    Walk.at = g
    local till = os.clock() + ((quick or Walk.good >= 2) and 0.4 or 3) -- 2 ครั้งแรกเฝ้าดูนานหน่อย เซิร์ฟเวอร์อาจดึงกลับช้า
    repeat
        task.wait(0.1)
        if Walk.jump ~= j then return false, "กำลังหนีอยู่" end
        if not char() then return false, "ตัวละครยังไม่เกิด" end
        if Walk.pulled() then return false, "เซิร์ฟเวอร์ดึงตัวกลับ", true end
    until os.clock() > till or not X.alive
    Walk.good += 1
    if Walk.good >= 2 then Walk.snap = 0 end
    return true
end
function Walk.hop(g) -- ข้ามไปจุดนี้ทีเดียว (ระยะสั้นจากเรือขึ้นแพ) ไม่สนระยะต่อช่วง
    local _, h, r = char(); if not r then return false, "ตัวละครยังไม่เกิด" end
    if h.Sit then h.Sit = false; task.wait(0.4); _, _, r = char(); if not r then return false, "ตัวละครยังไม่เกิด" end end
    local j = Walk.jump
    Walk.sea, Walk.len = true, flat(r.Position, g); Walk.put(r, g); Walk.at = g
    local stop = os.clock() + 0.4
    repeat
        task.wait(0.05)
        if Walk.jump ~= j then return false, "สั่งหยุดแล้ว" end
        if not char() then return false, "ตัวละครยังไม่เกิด" end
        if Walk.pulled() then return false, "เซิร์ฟเวอร์ดึงตัวกลับ" end
    until os.clock() > stop
    return true
end
function Walk.glide(g) -- ลอยไปช้า ๆ เท่าความเร็ววิ่ง (วาร์ปไม่ผ่านก็ยังไปได้)
    local _, h, r = char(); if not r then return false, "ตัวละครยังไม่เกิด" end
    if h.Sit then h.Sit = false; task.wait(0.4) end
    local j, stop = Walk.jump, os.clock() + flat(r.Position, g) / 10 + 3
    Walk.at, Walk.gliding = nil, true
    local ok, why = false, "ลอยไปไม่ถึง"
    while X.alive and os.clock() < stop do
        local dt = math.min(task.wait(), 0.1)
        if Walk.jump ~= j then why = "สั่งหยุดแล้ว" break end
        _, h, r = char(); if not r then why = "ตัวละครยังไม่เกิด" break end
        local p, step = r.Position, math.clamp(h.WalkSpeed, 14, 22) * dt
        local left = flat(p, g)
        if left <= step + 0.5 then Walk.put(r, g); ok = true break end
        local to = p + Vector3.new(g.X - p.X, 0, g.Z - p.Z) / left * step
        Walk.put(r, Vector3.new(to.X, math.max(g.Y + 0.5, p.Y - 20 * dt), to.Z))
    end
    Walk.gliding = nil
    if ok then task.wait(0.3) end
    return ok, why
end
function Walk.wet(a, b) -- ทางตรงจาก a ไป b มีช่วงที่เป็นน้ำไหม (คืนความยาวช่วงน้ำ หรือ nil)
    local d = flat(a, b); local n, bad = math.max(1, math.ceil(d / 3)), 0
    for i = 1, n do if not rayDown(a:Lerp(b, i / n), 8, 45) then bad += 1 end end
    return bad > 0 and bad * d / n or nil
end
function Walk.cross(to, near) -- ทางเดินมีน้ำขวาง: ลอยข้ามไปหาพื้น ไม่ลงน้ำ
    local _, _, r = char(); if not r then return false, "ตัวละครยังไม่เกิด" end
    local g = Walk.ground(to, near or 10); if not g then return false, "ตรงนั้นเป็นน้ำ ไม่เดินลงไป" end
    if (Walk.wet(r.Position, g) or 0) > 150 then return false, "ทางผ่านน้ำไกลเกินไป ไม่เดินลงไป" end
    return Walk.glide(g)
end
function Walk.path(from, to)
    local path = game:GetService("PathfindingService"):CreatePath({ AgentRadius = 2, AgentHeight = 5, AgentCanJump = true })
    local ok = pcall(path.ComputeAsync, path, from, to)
    return ok and path.Status == Enum.PathStatus.Success and path:GetWaypoints() or nil
end
function Walk.far(from, to) -- ไกลมาก: หาช่วงที่เดินได้จริงไปทางเป้า ลองเบี่ยงซ้ายขวาเมื่อทางตรงเป็นน้ำ
    local pts = Walk.path(from, to); if pts then return pts end
    local base, d = math.atan2(to.Z - from.Z, to.X - from.X), flat(from, to)
    for _, len in { 280, 160, 80 } do
        for _, turn in { 0, 30, -30, 60, -60 } do
            local a = base + math.rad(turn)
            local p = from + Vector3.new(math.cos(a), 0, math.sin(a)) * len
            local g = rayDown(p, 60, 140)
            if g and flat(g, to) < d - 25 then pts = Walk.path(from, g); if pts then return pts end end
        end
    end
end
-- [4] smoothGo: ระยะใกล้เดินด้วย Humanoid:MoveTo | false = เดินไม่ถึง ให้ใช้วิธีเดิม
function Walk.smoothGo(to, near)
    local j, _, h, r = Walk.jump, char(); if not r then return false end
    local stop = os.clock() + flat(r.Position, to) / math.max(8, h.WalkSpeed) * 1.5 + 1
    local best, at = math.huge, os.clock()
    if Walk.wet(r.Position, to) then return false end -- มีน้ำขวาง: ไม่เดิน
    if h.Sit then h.Sit = false; task.wait(0.4) end
    while X.alive and Walk.jump == j and os.clock() < stop do
        _, h, r = char(); if not r then return false end
        local d = flat(r.Position, to)
        if d <= near then h:MoveTo(r.Position); return math.abs(to.Y - r.Position.Y) < 10 end
        if d < best - 0.5 then best, at = d, os.clock() elseif os.clock() - at > 1.5 then break end -- ติดกำแพง
        h:MoveTo(to); task.wait(0.1)
    end
    if r.Parent then h:MoveTo(r.Position) end
    return false
end
function Walk.go(to, near, why, quick) -- true = ถึงแล้ว
    near = near or 4
    do -- กลางทะเลบนเรือเรา: เกมดึงกลับทุกครั้ง อย่าฝืน (ไม่งั้นโดนเปลี่ยนเป็นโหมดเดินด้วย)
        local _, _, r = char()
        if r and not Walk.force and flat(r.Position, to) > 150 and Hold.far() then return false, "อยู่บนเรือกลางทะเล ขับเรือเข้าใกล้ฝั่งก่อน" end
    end
    local stop, stuck, j = os.clock() + 90, 0, Walk.jump
    do local _, _, r = char(); if r then stop += flat(r.Position, to) / 10 end end
    do
        local _, _, r = char()
        if r and Cfg.smooth and Walk.warping() and not Walk.force and not Deck.under() and flat(r.Position, to) < 60 and math.abs(r.Position.Y - to.Y) < 10 then
            if why then say(why .. " (เดิน)") end
            Walk.at = nil
            if Walk.smoothGo(to, near) then return true end
            if Walk.jump ~= j then return false, "กำลังหนีอยู่" end
            _, _, r = char()
        end
        if r and Walk.warping() and (flat(r.Position, to) > math.max(near, 14) or math.abs(r.Position.Y - to.Y) > 10) then
            if why then say(why .. " (วาร์ป)") end
            local ok, e = Walk.warp(to, near, quick)
            if ok then _, _, r = char(); if r and flat(r.Position, to) <= near then return true end end
            if not ok and Walk.jump == j and Walk.warping() then -- ทางปกติไม่ผ่าน แต่ใกล้: ข้ามไปทีเดียว ไม่ได้ก็ลอยไป
                local _, _, me = char(); local gap = me and flat(me.Position, to) or math.huge
                if me and gap >= 150 and Walk.dry then Walk.load(to) end
                local g = me and (gap < 150 or Walk.dry) and Walk.ground(to, near)
                if g then
                    local tried = Cfg.leg <= 0
                    ok = not tried and Walk.hop(g) or false
                    if not ok and gap < 150 and Walk.jump == j then ok = Walk.glide(g) end
                    if ok then _, _, r = char(); if r and flat(r.Position, to) <= near then return true end end
                end
            end
            if not ok and Walk.warping() and (Walk.force or not Walk.dry) then return false, e end -- ไม่มีพื้นให้วาร์ปต่อ: เดินต่อเอง
            if Walk.jump ~= j then return false, e or "กำลังหนีอยู่" end
        end
        Walk.at = nil
    end
    while X.alive and os.clock() < stop do
        local _, h, r = char()
        if not r then return false, "ตัวละครยังไม่เกิด" end
        if Walk.jump ~= j then return false, "กำลังหนีอยู่" end
        if flat(r.Position, to) <= near then return true end
        if why then say(why .. " (อีก " .. math.floor(flat(r.Position, to)) .. " ม.)") end
        if h.Sit then h.Sit = false; task.wait(0.4) end
        local far = flat(r.Position, to) > 60
        local pts
        if far then pts = Walk.far(r.Position, to) else pts = Walk.path(r.Position, to) end
        if not pts then
            if far then return false, "หาทางเดินไปไม่ได้" end
            pts = { { Position = to, Action = Enum.PathWaypointAction.Walk } }
        end
        for i, p in pts do
            local _, _, me = char(); if not me then return false, "ตัวละครยังไม่เกิด" end
            if (i > 1 or #pts == 1) and Walk.wet(me.Position, p.Position) then
                local k = i; while k < #pts and not rayDown(pts[k].Position, 8, 45) do k += 1 end -- ข้ามไปขึ้นพื้นจุดถัดไป
                local ok, e = Walk.cross(pts[k].Position, k == #pts and near or 6); if not ok then return false, e end
                break
            elseif i > 1 or #pts == 1 then
                if p.Action == Enum.PathWaypointAction.Jump then h.Jump = true end
                h:MoveTo(p.Position)
                local t, moved = os.clock(), false
                while X.alive and os.clock() - t < 3 do
                    local _, _, r2 = char(); if not r2 then return false, "ตัวละครยังไม่เกิด" end
                    if Walk.jump ~= j then return false, "กำลังหนีอยู่" end
                    if flat(r2.Position, p.Position) < (i == #pts and math.clamp(near - 0.5, 0.8, 2.5) or 2.5) then moved = true break end
                    if flat(r2.Position, to) <= near then h:MoveTo(r2.Position) return true end
                    task.wait(0.05)
                end
                if not moved then h.Jump = true; stuck += 1; break end
            end
        end
        if stuck >= 5 then
            local _, _, me = char()
            if me and flat(me.Position, to) < 150 and Walk.cross(to, near) then return true end -- เดินติด: ลอยไปแทน
            return false, "เดินติด"
        end
        task.wait()
    end
    return false, "เดินนานเกินไป"
end

---------------------------------------------------------------- หน้าเข้าเกม (ป้ายเลือกภาพ + ปุ่มเข้าเกม)
local Enter = { t0 = os.clock() }
local function press(b) -- กดปุ่มในเกมโดยไม่ใช้เมาส์
    if firesignal then return (pcall(firesignal, b.Activated)) end
    if getconnections then local n = 0; for _, c in getconnections(b.Activated) do if pcall(function() c:Fire() end) then n += 1 end end; return n > 0 end
    return false
end
local function shown(b) local o = b; while o and o:IsA("GuiObject") do if not o.Visible then return false end; o = o.Parent end; return true end
function Enter.gui() local p = LP:FindFirstChild("PlayerGui"); return p and p:FindFirstChild("NS_Loading") end
function Enter.busy() return Enter.gui() ~= nil and attr("LoadSeconds") == nil and os.clock() - Enter.t0 < 120 end
function Enter.low(set) -- ภาพเบาสุดที่เกมมีให้
    local q = G.Gfx; if not q then return false end
    local ok = pcall(function()
        local want = q.fastOn and not q.fastOn() and "Low" or "Fast"
        if set and q.picked() ~= want then q.set(want, true) end
    end)
    return ok
end
function Enter.pick() -- หน้าเลือกภาพ: กดป้ายเบาสุด (nil = หน้านี้ไม่ขึ้น)
    local gui = Enter.gui(); if not gui then return nil end
    for _, n in { "Fast", "Low" } do
        for _, b in gui:GetDescendants() do
            if b.Name == n and b:IsA("GuiButton") and shown(b) then return press(b) or Enter.low(true) end -- กดปุ่มไม่ได้: ตั้งค่าผ่านระบบภาพของเกมแทน
        end
    end
end
task.spawn(function()
    local did = {}
    while X.alive and Enter.busy() do
        if Cfg.enter then
            if not did.pic and LP:GetAttribute("GfxPicking") ~= nil then
                local ok = Enter.pick()
                if ok ~= nil then did.pic = true; log(ok and "เลือกภาพเบาสุดให้แล้ว" or "เลือกภาพให้ไม่ได้ เลือกเองได้เลย", ok and "ok" or "bad"); task.wait(0.3) end
            end
            for _, n in { "Start", "Skip" } do
                local b = Enter.gui() and Enter.gui():FindFirstChild(n, true)
                if b and not did[n] and b:IsA("GuiButton") and shown(b) then
                    task.wait(1)
                    did[n] = true
                    if press(b) then log(n == "Start" and "กดเข้าเกมให้แล้ว" or "กดข้ามหน้าโหลดให้แล้ว", "ok") else log("ตัวรันกดปุ่มไม่ได้ เกมจะเข้าเองใน 20 วิ") end
                end
            end
        end
        task.wait(0.5)
    end
    if Cfg.enter and not Cfg.lowOn and X.alive and Enter.low(true) then Cfg.lowOn = true; save() end -- รันไม่ทันหน้าเลือกภาพ หรือเกมข้ามหน้านั้นเพราะเคยเลือกไว้
end)

function Enter.tidy() -- ปิดหน้าต่างของเกมที่เปิดค้างอยู่ คืนจำนวนที่ปิด
    local p, n = LP:FindFirstChild("PlayerGui"), 0
    for _, g in p and p:GetChildren() or {} do
        if g:IsA("ScreenGui") and g.Enabled and g.Name:match("^NS_") and g.Name ~= "NS_Loading" then
            for _, b in g:GetDescendants() do
                if b.Name == "Close" and b:IsA("GuiButton") and b.Parent and shown(b) and press(b) then n += 1 end
            end
        end
    end
    return n
end
Enter.ad = setmetatable({}, { __mode = "k" })
function Enter.poster() -- ป้ายโฆษณาอีเวนต์ (ทุเรียนทอง ปลาในตำนาน ฯลฯ) เกมเด้งเองช้าได้ถึง 2 นาที คืนจำนวนที่ปิด
    local p, n = LP:FindFirstChild("PlayerGui"), 0
    for _, g in p and p:GetChildren() or {} do
        if g:IsA("ScreenGui") and g.Enabled and g.Name:match("^NS_%w*Poster$") then
            local tries = (Enter.ad[g] or 0) + 1; Enter.ad[g] = tries
            if tries == 1 then n += 1 end
            if tries >= 4 then pcall(g.Destroy, g) -- กดปิดแล้วไม่หาย: เอาป้ายออกเลย
            else
                for _, name in { "X", "Later", "Dim" } do
                    local b = g:FindFirstChild(name, true)
                    if b and b:IsA("GuiButton") and shown(b) and press(b) then break end
                end
            end
        end
    end
    return n
end
task.spawn(function() -- ป้ายอีเวนต์เด้งเองเท่านั้น ปิดให้ได้ตลอด
    while X.alive do
        if Cfg.mini then local ok, n = pcall(Enter.poster); if ok and n > 0 then log("ปิดป้ายอีเวนต์ให้แล้ว", "ok") end end
        task.wait(1)
    end
end)
task.spawn(function() -- เข้าเกมใหม่ ๆ: ปิดหน้าต่างที่เด้งเอง (หลังจากนั้นไม่ยุ่ง จะได้เปิดดูเองได้)
    if not Cfg.mini then return end
    task.wait(1)
    while X.alive and Enter.busy() do task.wait(0.5) end
    local stop, n = os.clock() + 45, 0
    while X.alive and Cfg.mini and os.clock() < stop do
        local ok, k = pcall(Enter.tidy); if ok then n += k end
        task.wait(1)
    end
    if n > 0 then log("ปิดหน้าต่างที่เด้งตอนเข้าเกมให้แล้ว", "ok") end
end)

---------------------------------------------------------------- เรือ: จำที่ยืนบนเรือไว้ จะได้กลับขึ้นลำเดิมถูก
function Deck.under() -- เรือที่ยืน/นั่งอยู่ หรือ nil
    local ok, m = pcall(function() return G.CastBoat and G.CastBoat.hullUnder and G.CastBoat.hullUnder(LP) end)
    return ok and m and m.PrimaryPart and m or nil
end
function Deck.stand(m, h, r) -- จุดยืนบนพื้นเรือตามข้อมูลเกม (เทียบกับตัวเรือ)
    local ok, hull = pcall(function() return G.Board and G.Board.hull(m) end)
    local at = ok and type(hull) == "table" and hull.STAND or Vector3.new(-0.2, 1.3, 1.4)
    local up = (h.RigType == Enum.HumanoidRigType.R6 and 2 or tonumber(h.HipHeight) or 2) + r.Size.Y / 2
    return at + Vector3.new(0, up + 0.3, 0)
end
function Deck.note() -- จำเรือลำที่อยู่ตอนนี้ (nil = ไม่ได้อยู่บนเรือ)
    local m = Deck.under(); if not m then return nil end
    return { m = m, name = m.Name, owner = m:GetAttribute("OwnerUserId"), at = m.PrimaryPart.Position }
end
function Deck.find(d) -- ไปไกลแล้วกลับมา เกมอาจโหลดเรือเป็นชิ้นใหม่ หาจากเจ้าของ+รุ่น
    if d.m.PrimaryPart and d.m:IsDescendantOf(workspace) then return d.m end
    local box = workspace:FindFirstChild("Vehicles")
    for _, m in box and box:GetChildren() or {} do
        if m.Name == d.name and m:GetAttribute("OwnerUserId") == d.owner and m.PrimaryPart and flat(m.PrimaryPart.Position, d.at) < 200 then return m end
    end
end
function Deck.back(d) -- กลับขึ้นเรือ
    if not Walk.warping() then return false, "โหมดเดินกลับขึ้นเรือกลางน้ำไม่ได้ ขึ้นเรือเองนะ" end
    say("กลับขึ้นเรือ")
    Walk.load(d.at)
    local j, m, stop = Walk.jump, nil, os.clock() + 6
    repeat m = Deck.find(d); if not m then task.wait(0.25) end until m or os.clock() > stop or not X.alive
    if not m then return false, "ไม่เจอเรือตรงที่จอดไว้" end
    if Walk.jump ~= j then return false, "กำลังหนีอยู่" end
    local _, h, r = char(); if not r then return false, "ตัวละครยังไม่เกิด" end
    if h.Sit then h.Sit = false; task.wait(0.4) end
    Walk.close(m.PrimaryPart.Position)
    _, h, r = char(); if not r then return false, "ตัวละครยังไม่เกิด" end
    if Walk.jump ~= j then return false, "กำลังหนีอยู่" end
    Walk.put(r, m.PrimaryPart.CFrame:PointToWorldSpace(Deck.stand(m, h, r)))
    task.wait(1)
    if Deck.under() ~= m then return false, "ขึ้นเรือไม่สำเร็จ" end
    return true
end

---------------------------------------------------------------- ตลาดปลา
local Mk = {}
function Mk.leave() -- กำลังตกปลาอยู่: จำที่เดิมไว้ ทำธุระเสร็จจะกลับมา
    local _, _, r = char()
    if r and Cfg.fish and Brain.rod and not Brain.away then Brain.away, Brain.deck, Brain.grab = r.Position, Deck.note(), true end
end
function Mk.list() -- จุดขายทุกตลาดที่โหลดอยู่
    local out = {}
    for _, p in G.Market.MARKET_PATHS do
        local o = workspace
        for _, n in p do o = o and o:FindFirstChild(n) end
        local a = o and o:FindFirstChild("Anchor")
        local s = a and a:FindFirstChild("SellPoint")
        if s then table.insert(out, s:IsA("Attachment") and s.WorldPosition or s.Position) end
    end
    return out
end
function Mk.near() -- จุดขายที่ใกล้สุด, ระยะ
    local _, _, r = char()
    if not r then return nil, math.huge end
    local best, bd = nil, math.huge
    for _, p in Mk.list() do local d = (p - r.Position).Magnitude; if d < bd then best, bd = p, d end end
    return best or Vector3.new(-15.4, 3, -27.4), best and bd or flat(r.Position, Vector3.new(-15.4, 3, -27.4))
end
local SELL_IN = (tonumber(G.Market.SELL_RANGE) or 28) - 3

---------------------------------------------------------------- เบ็ด + จุดโยน
local Rod = {}
function Rod.best()
    local c, best, lv = LP.Character, nil, 0
    for _, box in { c, LP:FindFirstChild("Backpack") } do
        for _, t in box:GetChildren() do
            local l = t:IsA("Tool") and tonumber(t:GetAttribute("RodLevel"))
            if l and l > lv then best, lv = t, l end
        end
    end
    return best, lv
end
function Rod.inHand()
    for _, t in LP.Character and LP.Character:GetChildren() or {} do if t:IsA("Tool") and t:GetAttribute("RodLevel") then return t end end
end
function Rod.hold(mine) -- mine = เบ็ดที่อยากถือ (ไม่ระบุ/หายไปแล้ว = อันที่ดีสุด)
    local c, h = char()
    if not c then return nil end
    local t = mine and mine.Parent and mine or Rod.best()
    if not t then return nil end
    if t.Parent ~= c then
        h:EquipTool(t)
        local stop = os.clock() + 2
        while t.Parent ~= c and os.clock() < stop do task.wait() end
    end
    return t.Parent == c and t or nil
end
local Spot = {}
function Spot.aim(from, rod, look, arc) -- arc = เบี่ยงจากทางที่หันได้ไม่เกินกี่องศา (ตอนนั่ง) -- หาทิศ+แรงโยนที่ลงน้ำจริง ด้วยกฎเดียวกับเกม
    local lv = G.Rods.get(tonumber(rod:GetAttribute("RodLevel")) or 1)
    local ignore = G.Cast.defaultIgnore()
    local zones = workspace:FindFirstChild("Map") and workspace.Map:FindFirstChild("Zones")
    if zones then table.insert(ignore, zones) end
    local lines = workspace:FindFirstChild("FishingLines"); if lines then table.insert(ignore, lines) end
    local rp = RaycastParams.new()
    rp.FilterType = Enum.RaycastFilterType.Exclude; rp.FilterDescendantsInstances = ignore; rp.IgnoreWater = true; rp.RespectCanCollide = true
    local clear = tonumber(G.Fishing.WATER_CLEARANCE) or 0.5
    local face, deep = look and math.atan2(look.Z, look.X) or 0, false
    for _, power in { 1, 0.75, 0.5, 0.25 } do
        for i = 0, arc and math.floor(arc / 22.5) * 2 or 15 do -- เริ่มจากทางที่หันหน้าอยู่ แล้วค่อยเบี่ยงซ้ายขวา
            local a = face + math.ceil(i / 2) * (i % 2 == 0 and 1 or -1) * math.pi / 8
            local dir = Vector3.new(math.cos(a), 0, math.sin(a))
            local at = from + dir * (lv.cast.min + (lv.cast.max - lv.cast.min) * power)
            local y = G.Water.getHeight(at.X, at.Z)
            local hit = workspace:Raycast(Vector3.new(at.X, y + 60, at.Z), Vector3.new(0, -120, 0), rp)
            if not (hit and hit.Position.Y > y + clear) then
                local land = Vector3.new(at.X, y, at.Z)
                if not G.Cast.pathBlocked(from + Vector3.new(0, 1.5, 0), dir, land, ignore) then
                    local okb, sure = true, true
                    if G.CastBoat then okb, sure = pcall(G.CastBoat.sure, LP, land) end
                    if not okb or sure then
                        local zone = Spot.zone and Spot.zone(land.X, land.Z)
                        for _, p in { 0.1, 0.25, 0.4, 0.6, 0.8 } do -- ง้างสั้นสุดที่ยังลงน้ำเขตเดียวกัน ปลาเหมือนเดิมแต่โยนไวขึ้น
                            if p >= power then break end
                            local to = from + dir * (lv.cast.min + (lv.cast.max - lv.cast.min) * p)
                            local wy = G.Water.getHeight(to.X, to.Z)
                            local top = workspace:Raycast(Vector3.new(to.X, wy + 60, to.Z), Vector3.new(0, -120, 0), rp)
                            local close = Vector3.new(to.X, wy, to.Z)
                            if not (top and top.Position.Y > wy + clear) and not G.Cast.pathBlocked(from + Vector3.new(0, 1.5, 0), dir, close, ignore) and (not Spot.zone or Spot.zone(to.X, to.Z) == zone) then return dir, p, close end
                        end
                        return dir, power, land
                    end
                    deep = true
                end
            end
        end
    end
    return nil, deep -- deep = มีน้ำให้โยน แต่เขตนั้นต้องใช้เรือขั้นสูงกว่า
end

---------------------------------------------------------------- ตกปลา
local F = { cast = nil, bite = nil, over = nil, params = nil, last = 0, fish = nil, slow = 0 }
on(G.Remotes.get("FishingEvent").OnClientEvent, function(kind, d)
    d = type(d) == "table" and d or {}
    if kind == "Bite" then F.bite = d.castId
    elseif kind == "Lost" or kind == "Ended" then
        if d.castId == F.cast then F.over = d.key or "FISH_LOST" end
    elseif kind == "Dart" then
        if d.castId == F.cast and F.params and F.params.sur == nil and type(d.to) == "number" then F.params.sur = { to = d.to } end
    elseif kind == "Caught" and type(d.fish) == "table" then
        local s = G.Fish.Species[d.fish.species]
        F.fish = d.fish
        St.caught += 1
        local name = s and words(s.nameKey) or tostring(d.fish.species)
        log("ได้ " .. name .. " " .. tostring(d.fish.weightKg or "?") .. " กก.", "ok")
        if s and s.illegal then -- ปลาผิดกฎหมาย: ปล่อยเสมอ เก็บไว้โดนจับ
            task.spawn(function() local r = ask("IllegalChoice", d.fish.id, "Release"); if r.ok then log("ปล่อย " .. name .. " (ปลาผิดกฎหมาย)") end end)
        end
    end
end)
function F.road(params) -- ปลาว่ายทางเดิมไม่ว่าเราคุมแถบยังไง จึงเดินตัวจำลองล่วงหน้าไปดูทางได้
    local p = table.clone(params); if type(p.sur) == "table" then p.sur = table.clone(p.sur) end
    local s, road = G.Sim.new(p), {}
    return function(i) -- ก้าวที่ i: ตำแหน่งปลา, ความกว้างแถบ, ได้/เสียต่อวินาที
        while #road <= i do
            G.Sim.step(s, false); s.progress, s.broken = 0.5, false
            table.insert(road, { p.v2 and s.shown or s.fishPos, s.zs, p.gainPerSec * (s.mood == "tired" and 1.8 or 1), p.lossPerSec * (s.mood == "burst" and 1.3 or 1) })
        end
        return road[i + 1]
    end
end
local TRY, AHEAD = { 1, 4, 8, 16 }, { 0, 6, 12 }
function F.hold(sim, road) -- ลองกด/ปล่อยหลายแบบล่วงหน้า 40 ก้าว (0.7 วิ) แล้วเลือกแบบที่แถบทับปลานานสุด
    local dt, acc, damp = G.Sim.STEP, G.Sim.ACCEL or 2.6, G.Sim.DAMPING or 0.92
    local best, pick = -math.huge, false
    for side = 1, 2 do
        for _, k in TRY do
            for _, off in AHEAD do
                local z, v, sum = sim.zonePos, sim.zoneVel, 0
                for i = 0, 39 do
                    local r = road(sim.steps + i)
                    local w, h = r[2], side == 1
                    if i >= k then h = z + w / 2 + v * 0.2 < road(sim.steps + i + off)[1] end
                    v = (v + (h and acc or -acc) * dt) * damp; z += v * dt
                    if z < 0 then z, v = 0, 0 elseif z > 1 - w then z, v = 1 - w, 0 end
                    local gap = math.abs(r[1] - z - w / 2)
                    sum += (gap <= w / 2 and r[3] or -r[4]) - gap * 0.02
                end
                if sum > best then best, pick = sum, side == 1 end
            end
        end
    end
    return pick
end
function F.fight(id, params) -- เล่นมินิเกมด้วยตัวจำลองของเกมเอง ตามเวลาจริง ไม่เปิดหน้าจอมินิเกม
    F.params = params
    local sim, trace, hold = G.Sim.new(params), {}, false
    local max, bank, result = G.Sim.maxSteps(params), 0, nil
    local road, turned = F.road(params), false
    while X.alive and result == nil and not F.over do
        bank += math.min(Run.Heartbeat:Wait(), G.Sim.MAX_FRAME)
        while bank >= G.Sim.STEP and result == nil do
            bank -= G.Sim.STEP
            if not turned and type(params.sur) == "table" and params.sur.step then turned, road = true, F.road(params) end -- ปลาพุ่งกะทันหัน: คิดทางใหม่
            local h = F.hold(sim, road)
            if h ~= hold and #trace < G.Sim.MAX_TOGGLES then hold = h; table.insert(trace, sim.steps) end
            G.Sim.step(sim, hold)
            if sim.broken then result = false
            elseif sim.progress >= 1 then result = true
            elseif sim.progress <= 0 or sim.steps >= max then result = false end
        end
    end
    F.params = nil
    if result == nil then return false end
    local dart = type(params.sur) == "table" and type(params.sur.step) == "number" and params.sur.step or nil
    local kept = Rod.inHand() ~= nil
    local r = ask("MinigameResult", id, result, trace, sim.steps, dart)
    return result and r.ok, not result and sim.broken and "ปลาแรงเกินเบ็ด สายขาด" or nil, kept
end
function F.once(rod) -- โยน 1 ครั้ง คืน true ถ้าได้ปลา, หรือ false + เหตุผล
    local c, h, r = char()
    if not c then return false, "รอตัวละครเกิด" end
    local seat = h.SeatPart ~= nil -- นั่งอยู่ (เช่นบนเรือ): ห้ามหมุนตัว ไม่งั้นเรือหมุนตาม
    local ok, why = pcall(G.Cast.why, LP, c, nil, G.Cast.nearHole(r.Position))
    if ok and why then return false, words(why), why end
    local dir, power = Spot.aim(r.Position, rod, r.CFrame.LookVector, seat and 45 or nil)
    if G.Cast.nearHole(r.Position) then dir, power = r.CFrame.LookVector * Vector3.new(1, 0, 1), 0.5 end
    if not dir then return false, power and "น้ำแถวนี้ต้องใช้เรือขั้นสูงกว่านี้ ขับกลับเข้าใกล้ฝั่งอีกหน่อย" or seat and "นั่งอยู่แล้วโยนไม่ถึงน้ำ ลุกขึ้นยืนก่อน" or "ตรงนี้โยนไม่ถึงน้ำ ขยับเข้าใกล้น้ำอีกนิด", "NO_WATER" end
    local rest = (tonumber(G.Fishing.CAST_COOLDOWN) or 1) + 0.1 - (os.clock() - F.last)
    if rest > 0 then task.wait(rest) end
    F.cast, F.bite, F.over = nil, nil, nil
    if not seat then r.CFrame = CFrame.lookAt(r.Position, r.Position + dir) end
    say("กำลังโยนเบ็ด")
    G.Remotes.get("FishCharge"):FireServer(true)
    task.wait(power * (tonumber(G.Fishing.CHARGE_TIME) or 1.2) + 0.05)
    local a = ask("CastLine", power, dir)
    F.last = os.clock()
    local id = a.ok and type(a.args) == "table" and a.args.castId
    if not id then G.Remotes.get("FishCharge"):FireServer(false); return false, words(a.key, a.args), a.key end
    F.cast = id
    say("รอปลากินเบ็ด")
    local stop = os.clock() + 75
    while X.alive and F.bite ~= id and not F.over and os.clock() < stop do
        if rod.Parent ~= LP.Character then ask("CancelCast"); F.cast = nil; return false, "เก็บเบ็ดแล้ว" end -- เก็บเบ็ดเอง = หยุดโยน
        if rod:GetAttribute("CastState") == "Bite" then break end
        if not Cfg.fish then ask("CancelCast"); F.cast = nil; return false, "ปิดตกปลาแล้ว" end
        if Brain.job then ask("CancelCast"); F.cast = nil; return false, "พักตกปลา ไปทำตามปุ่มที่กดก่อน" end
        task.wait()
    end
    if not X.alive then ask("CancelCast"); return false, "ปิดสคริปต์แล้ว" end
    if F.over then local k = F.over; F.cast = nil; return false, words(k) end
    if os.clock() >= stop then ask("CancelCast"); F.cast = nil; return false, "รอนานเกินไป โยนใหม่" end
    local hk = ask("HookFish", id)
    local params = hk.ok and type(hk.args) == "table" and hk.args.params
    if not params then F.cast = nil; return false, words(hk.key, hk.args) end
    say("กำลังสู้ปลา")
    local won, lost, kept = F.fight(id, params)
    if kept and not Rod.inHand() then Brain.grab = true end -- ถืออยู่จนจบ แล้วเกมเอาออกจากมือตอนโชว์ปลา
    F.cast = nil
    if not won then St.lost += 1 end
    return won, not won and (lost or "ปลาหลุด") or nil, nil, kept
end

---------------------------------------------------------------- ขาย
local Sell = { at = 0 }
local function held() local c = LP.Character; return c and c:FindFirstChild("HeldFish") end
function Sell.full() return (tonumber(attr("BucketCount", 0)) or 0) >= (tonumber(attr("BucketCap", 6)) or 6) end
function Sell.any() return (tonumber(attr("BucketCount", 0)) or 0) > 0 or held() ~= nil end
function Sell.now() -- ขายทุกอย่างที่ขายได้ในครั้งเดียว
    local gap = Sell.at + 0.7 - os.clock(); if gap > 0 then task.wait(gap) end
    Sell.at = os.clock()
    local q = ask("FishFlow", "SellQuote")
    if not (q.ok and type(q.data) == "table") then return false, words(q.key, q.args) end
    local fish, crab = {}, {}
    local function scan(t, depth)
        if type(t) ~= "table" or depth > 4 then return end
        if type(t.items) == "table" then
            for _, it in t.items do
                local sp = type(it) == "table" and G.Fish.Species[it.species]
                if type(it) == "table" and it.refuse == nil and not (sp and sp.illegal) then -- ไม่ขายปลาผิดกฎหมาย
                    if t.kind == "crab" and it.key then table.insert(crab, it.key) elseif it.id then table.insert(fish, it.id) end
                end
            end
            return
        end
        for _, v in t do scan(v, depth + 1) end
    end
    scan(q.data, 0)
    if #fish + #crab == 0 then return false, "ไม่มีของที่ขายได้", true end
    local r = ask("FishFlow", "SellAll", fish, crab)
    if not r.ok then return false, words(r.key, r.args) end
    local got = type(r.data) == "table" and tonumber(r.data.money) or 0
    St.sold += #fish; St.earned += got
    log("ขาย " .. (#fish + #crab) .. " รายการ ได้ ฿" .. comma(got), "money")
    return true
end
function Sell.bucket() -- ทางสำรอง: คำสั่ง "ขายทั้งถัง" ของเกมเอง ใช้เมื่อหน้ารวมไม่ตอบ
    local n, r = tonumber(attr("BucketCount", 0)) or 0, nil
    if n <= 0 then return false end
    r = ask("FishBucket", "Sell")
    if not r.ok then return false, words(r.key, r.args) end
    local got = type(r.args) == "table" and tonumber(r.args.amount) or 0
    St.sold += n; St.earned += got
    log("ขายปลาทั้งถัง ได้ ฿" .. comma(got), "money")
    return true
end
function Sell.load() return attr("Carrying") == "FishCrate" and (tonumber(attr("CrateFromBoat", 0)) or 0) or nil end -- ปลาในลังที่แบกอยู่ (nil = ไม่ได้แบก)
function Sell.crate() -- ทางสำรอง: คำสั่ง "ขายปลาในลัง" ที่เคาน์เตอร์ของเกม
    local q = ask("CounterSale", "Start", "boat")
    if not q.ok then return false, words(q.key, q.args) end
    for _, f in type(q.data) == "table" and type(q.data.items) == "table" and q.data.items or {} do
        local sp = type(f) == "table" and G.Fish.Species[f.species]
        if sp and sp.illegal then ask("CounterSale", "Cancel") return false, "ในลังมีปลาผิดกฎหมาย ต้องเอาออกเอง" end
    end
    local n, r = Sell.load() or 0, ask("CounterSale", "Confirm")
    if not r.ok then ask("CounterSale", "Cancel") return false, words(r.key, r.args) end
    local got = type(r.data) == "table" and tonumber(r.data.total) or 0
    St.sold += n; St.earned += got
    log("ขายปลาในลัง ได้ ฿" .. comma(got), "money")
    return true
end
function Sell.here() -- ยืนอยู่หน้าป้าพอดี
    local _, _, r = char()
    for _, p in r and Mk.list() or {} do if (p - r.Position).Magnitude <= 14 then return true end end
    return false
end
function Sell.fail(why) -- ขึ้นป้ายบนจอด้วย จะได้รู้เหตุผลโดยไม่ต้องเปิดหน้าต่างสคริปต์
    why = tostring(why)
    say("ขายปลาไม่ได้: " .. why); log("ขายไม่ได้: " .. why, "bad")
    if Sell.told ~= why or os.clock() - (Sell.toldAt or 0) > 60 then Sell.told, Sell.toldAt = why, os.clock(); tell("ขายปลาไม่ได้", why, 8) end
end
function Sell.spots(at) -- จุดยืนในระยะที่ป้ารับซื้อ เรียงจากใกล้ตัวเราสุด (หลังร้านก็ได้)
    local _, _, r = char(); if not r then return {} end
    local me, out = r.Position, {}
    for ring = 3, SELL_IN - 3, 3 do
        for i = 0, 15 do
            local a = i * math.pi / 8
            local g = rayDown(at + Vector3.new(math.cos(a) * ring, 0, math.sin(a) * ring), 5, 14)
            if g and (g - at).Magnitude <= SELL_IN - 2 and math.abs(g.Y - at.Y) < 7 then table.insert(out, g) end
        end
    end
    table.sort(out, function(p, q) return flat(p, me) < flat(q, me) end)
    return out
end
function Sell.trip() -- ไปให้ถึงระยะขายแล้วขาย ทางหนึ่งไม่ได้ก็ลองทางถัดไป
    local at, d = Mk.near()
    if not at then return false, "ไม่เจอตลาด" end
    if d <= SELL_IN then
        local ok, why, none = Sell.deal(); if ok or none or not Sell.away(why) then return ok, why, none end
    end
    Mk.leave()
    local j, spots = Walk.jump, nil
    local function spot(n) -- n = ลำดับที่ใกล้สุด
        spots = spots or Sell.spots(at)
        return spots[math.min(n, #spots)]
    end
    local ways = {
        near = function() local g = spot(1); if not g then return false, "ไม่เจอพื้นใกล้ป้า" end say("วาร์ปไปจุดใกล้ป้าสุด"); return Walk.hop(g) end,
        next = function() local g = spot(8); if not g then return false, "ไม่เจอพื้นใกล้ป้า" end say("วาร์ปไปใกล้ป้าอีกจุด"); return Walk.hop(g) end,
        glide = function() local g = spot(1) or at + Vector3.new(0, 3, 0); say("ลอยไปหาป้า"); return Walk.glide(g) end,
        front = function() return Walk.go(at, 12, "เดินไปขายปลา", true) end, -- ไม่ยืนเฝ้านาน ถ้าโดนดึงกลับจะรู้ตอนขาย
    }
    local order = d > 130 and { "front", "near", "glide" } or { "near", "next", "glide", "front" }
    if not Walk.warping() then order = { "front" } end
    local k = table.find(order, Sell.way); if k and d <= 130 then table.remove(order, k); table.insert(order, 1, Sell.way) end -- ทางที่เคยได้ลองก่อน
    local last
    for _, w in order do
        local _, _, r = char(); if not r then return false, "ตัวละครยังไม่เกิด" end
        if w == "front" or flat(r.Position, at) <= 130 then
            local ok, why = ways[w]()
            if Walk.jump ~= j or not X.alive then return false, "สั่งหยุดแล้ว" end
            if ok then
                local none; ok, why, none = Sell.deal()
                if ok or none then Sell.way = w return ok, why, none end
                if Walk.jump ~= j or not Sell.away(why) then return false, why end
            end
            last = why or last
        end
    end
    return false, last or "ไปหาป้าไม่ได้"
end
function Sell.away(why) -- ขายไม่ได้เพราะเซิร์ฟเวอร์เห็นว่าเราอยู่ไกล
    why = tostring(why)
    return why:find("ดึงตัวกลับ") ~= nil or why:find("ป้ายังไม่รับ") ~= nil or why:find(words("TOO_FAR"), 1, true) ~= nil or why:find("FAR") ~= nil
end
function Sell.deal() -- ยืนในระยะแล้ว: ขาย
    say("กำลังขายปลา")
    -- เพิ่งวาร์ปมา เซิร์ฟเวอร์อาจยังเห็นเราอยู่ที่เดิม: ลองใหม่ถี่ ๆ แทนที่จะรอรอบหน้า
    local stop, j, none, n = os.clock() + 7, Walk.jump, 0, 0
    local load = Sell.load()
    if load then stop += 5 end
    local function gone() local now = Sell.load(); return now == nil or load > 0 and now < load end -- ลังที่แบกมาออกไปจริงไหม
    while true do
        local ok, why, empty = Sell.now()
        if load then -- แบกลังมา: ขายแค่ปลาในถังยังไม่นับว่าเสร็จ
            local till = os.clock() + (ok and 1 or 0)
            while not gone() and os.clock() < till do task.wait(0.05) end
            if gone() then return true end
            if ok or empty then ok, why = false, "ป้ายังไม่รับปลาในลัง" end
            n += 1; empty = false
            if n >= 3 and n % 2 == 1 then local fine, no = Sell.crate(); if fine then return true end; why = tostring(why) .. (no and " (" .. tostring(no) .. ")" or "") end
        end
        if ok then return true end
        if empty then none += 1 end
        if not load then n += 1 end; if not load and n == 3 and not empty and Sell.bucket() then return true end
        if Walk.jump ~= j then return false, "สั่งหยุดแล้ว" end
        if Walk.pulled() then return false, "เซิร์ฟเวอร์ดึงตัวกลับ" end
        if none >= 2 or os.clock() > stop or not X.alive then return false, why, none >= 2 end
    end
end

---------------------------------------------------------------- ซื้อเบ็ด / อัปแพ / จุติ
local Up = { wait = {} }
local function rest(k, s) if (Up.wait[k] or 0) > os.clock() then return false end Up.wait[k] = os.clock() + s; return true end
function Up.rod()
    local _, lv = Rod.best()
    local price = G.Economy.Shop and G.Economy.Shop.Rods and tonumber(G.Economy.Shop.Rods[lv + 1])
    if lv < 1 or not price or not G.Rods.Levels[lv + 1] or money() < price or not rest("rod", 20) then return false end
    local at = Mk.near()
    Mk.leave()
    local ok, why = Walk.go(at, 5, "เดินไปซื้อเบ็ดเลเวล " .. (lv + 1))
    if not ok then log("ซื้อเบ็ดไม่ได้: " .. tostring(why), "bad") return true end
    local r = ask("ShopBuy", "fish_market", "rod_" .. (lv + 1), price)
    if r.key == "SHOP_PRICE_CHANGED" and type(r.data) == "table" then -- ราคาขยับ: ใช้ราคาใหม่ถ้าเงินพอ
        for _, it in r.data.items or {} do
            if it.id == "rod_" .. (lv + 1) and tonumber(it.price) and money() >= it.price then task.wait(0.5); r = ask("ShopBuy", "fish_market", it.id, it.price) break end
        end
    end
    if r.ok then log("ซื้อเบ็ดเลเวล " .. (lv + 1) .. " แล้ว", "ok"); task.wait(1); if Brain.rod then Brain.rod = Rod.hold() or Brain.rod end else log("ซื้อเบ็ดไม่ได้: " .. words(r.key, r.args), "bad"); Up.wait.rod = os.clock() + 30 end
    return true
end
function Up.rodNext() -- ราคาเบ็ดอันต่อไป (nil = เต็มแล้ว)
    local _, lv = Rod.best()
    return G.Rods.Levels[lv + 1] and G.Economy.Shop and G.Economy.Shop.Rods and tonumber(G.Economy.Shop.Rods[lv + 1]) or nil
end
function Up.cost() -- ราคาอัปแพจริงตอนนี้ (มือใหม่ได้ราคาลด) nil = เต็มแล้ว
    local lv = tonumber(attr("RaftLevel", 1)) or 1
    local n = G.Raft.Levels[lv + 1]; if not n then return nil end
    if Up.costLv ~= lv or rest("cost", 60) then
        Up.costLv = lv; Up.wait.cost = os.clock() + 60
        local d = ask("GetState").data
        if type(d) ~= "table" then Up.wait.cost = os.clock() + 30 end
        Up.real = type(d) == "table" and tonumber(d.raftLevel or lv) == lv and tonumber(d.nextCost) or nil
    end
    return Up.real or tonumber(n.cost)
end
function Up.raft()
    local lv, cost = tonumber(attr("RaftLevel", 1)) or 1, Up.cost()
    if not cost or money() < cost or not rest("raft", 30) then return false end
    local r = ask("UpgradeRaft")
    if r.ok then log("อัปแพเป็นเลเวล " .. (lv + 1) .. " แล้ว", "ok") else log("อัปแพไม่ได้: " .. words(r.key, r.args), "bad"); Up.wait.raft = os.clock() + 30 end
    Up.costLv = nil
    return true
end
function Up.rebirth()
    if not Cfg.rebirth or not rest("rebirth", 60) then return false end
    local s = ask("Rebirth", "State")
    local d = s.ok and s.data
    if type(d) ~= "table" or not d.enabled or d.full or not d.ready then return false end
    if Sell.any() then Hold.any() end
    local r = ask("Rebirth", "Do", d.n)
    log(r.ok and "จุติแล้ว!" or "จุติไม่ได้: " .. words(r.key, r.args), r.ok and "ok" or "bad")
    if not r.ok then Up.wait.rebirth = os.clock() + 30 end
    return true
end

---------------------------------------------------------------- ของฟรี + เควส (ไม่ต้องเดิน ทำขนานไปกับตกปลา)
local Free = { quest = "เควส: ยังไม่ได้เช็ก", gift = "รางวัล: ยังไม่ได้เช็ก", got = 0, told = {} }
function Free.ask(...) -- เกมบอกว่ากดเร็วไป: รอแล้วลองใหม่
    local r
    for _ = 1, 4 do r = ask(...); if r.key ~= "TOO_FAST" then break end; task.wait(0.7) end
    return r
end
function Free.once(k, why) if Free.told[k] ~= why then Free.told[k] = why; log(why, "bad") end end -- เรื่องเดิมบอกครั้งเดียว
function Free.take(what, name, ...) -- รับ 1 อย่าง
    local r = Free.ask(name, ...)
    if r.ok then Free.got += 1; log("รับ" .. what .. "แล้ว", "ok") else Free.once(what, "รับ" .. what .. "ไม่ได้: " .. words(r.key, r.args)) end
    task.wait(0.6)
    return r.ok
end
function Free.quests()
    local new = attr("Q3On", false) == true -- เควสระบบใหม่ (วัน/สัปดาห์/เดือน) ใช้คนละคำสั่งกับระบบเก่า
    local r = Free.ask(new and "Q3Action" or "QuestAction", "Get")
    local d = r.data
    if type(d) ~= "table" then Free.once("quest", "เปิดหน้าเควสไม่ได้: " .. words(r.key, r.args)) return end
    local done, all = 0, 0
    if new then
        for _, p in { { "d", "day", "วันนี้" }, { "w", "week", "สัปดาห์นี้" }, { "m", "month", "เดือนนี้" } } do
            local box = d[p[2]]
            if type(box) == "table" and (p[1] == "d" or box.on == true) then
                for i, q in type(box.list) == "table" and box.list or {} do
                    if q.done and not q.claimed and Free.take("รางวัลเควส" .. p[3] .. " ข้อ " .. i, "Q3Action", "Claim", p[1], i) then q.claimed = true end
                    all += 1; if q.claimed then done += 1 end
                end
                local b = box.bonus
                if type(b) == "table" and b.ready and not b.claimed then Free.take("โบนัสเควส" .. p[3], "Q3Action", "Claim", p[1], "bonus") end
            end
        end
    else
        for i, q in d.list or {} do
            if q.done and not q.claimed and Free.take("รางวัลเควสที่ " .. i, "QuestAction", "Claim", i) then q.claimed = true end
            all += 1; if q.claimed then done += 1 end
        end
        for _, k in { "bonus", "week" } do
            local b = d[k]
            if type(b) == "table" and b.ready and not b.claimed then Free.take("โบนัสเควส", "QuestAction", "Claim", k) end
        end
    end
    Free.quest = "เควสรับแล้ว " .. done .. "/" .. all
end
function Free.waiting(d) -- ของที่กดรับได้ตอนนี้ในหน้า "รางวัล": ล็อกอิน, เวลาเล่น, วันของโบนัสต่อเนื่อง, เข้ากลุ่ม
    local login, play, n = d.login, d.play, 0
    local date = type(login) == "table" and login.date
    if type(date) == "table" and type(date.st) == "table" then -- แบบปฏิทิน: มีหลายวันรอรับพร้อมกันได้
        for _, st in date.st do if st == "ready" then n += 1 end end
        if n == 0 and ((tonumber(date.back) or 0) > 0 or (tonumber(date.restReady) or 0) > 0) then n = 1 end
    elseif type(login) == "table" and not login.claimedToday then n = 1 end
    local can = false
    if type(play) == "table" then
        if type(play.ladder) == "table" then can = play.ladder.can == true -- แบบหลายขั้น (15 นาที ... 24 ชม.)
        else can = play.ready == true and not play.done end
    end
    local days = {}
    for _, s in type(d.streak) == "table" and type(d.streak.steps) == "table" and d.streak.steps or {} do
        if type(s) == "table" and s.st == "ready" and s.d then table.insert(days, s.d) end
    end
    local g = type(d.group) == "table" and d.group.got ~= true and tonumber(d.group.id)
    return n, can, days, g or nil
end
function Free.claim(what, ...) -- คืนข้อมูลชุดใหม่หลังรับ หรือ nil ถ้ารับไม่ได้
    local r = Free.ask("DailyAction", ...)
    if r.ok then Free.got += 1; log("รับ" .. what .. "แล้ว", "ok") else Free.once(what, "รับ" .. what .. "ไม่ได้: " .. words(r.key, r.args)) end
    task.wait(0.6)
    return r.ok and (type(r.data) == "table" and r.data or {}) or nil
end
function Free.daily()
    local r = Free.ask("DailyAction", "Get")
    local d = r.data
    if type(d) ~= "table" then Free.gift = "รางวัล: เปิดหน้าไม่ได้"; Free.once("daily", "เปิดหน้ารางวัลไม่ได้: " .. words(r.key, r.args)) return end
    local n, can, days, group = Free.waiting(d)
    if can then Free.claim("รางวัลเวลาเล่น", "ClaimPlay") end
    for _ = 1, 10 do -- รับทีละครั้งจนกว่าเกมจะบอกว่าหมด
        if n == 0 or not X.alive then break end
        local new = Free.claim("รางวัลล็อกอิน", "Claim")
        n = new and new.login and Free.waiting(new) or 0
    end
    for _, day in days do Free.claim("โบนัสล็อกอินต่อเนื่อง " .. day .. " วัน", "ClaimStreak", day) end
    if group and not Free.grouped then
        local ok, member = pcall(function() return LP:IsInGroup(group) end)
        if ok and member then Free.grouped = true; Free.claim("รางวัลเข้ากลุ่ม", "GroupClaim")
        elseif ok then Free.once("group", "รางวัลเข้ากลุ่มยังรับไม่ได้: รหัสนี้ยังไม่ได้เข้ากลุ่มของเกม กดเข้ากลุ่มเองในหน้ารางวัลก่อน") end
    end
    Free.gift = nil
    local dot = attr("DailyClaimable", 0); dot = dot == true and 1 or tonumber(dot) or 0
    if dot > 0 and n == 0 and not can and #days == 0 then Free.once("dot", "เกมบอกว่ามีรางวัลรออยู่ แต่สคริปต์หาไม่เจอ เปิดหน้ารางวัลแล้วถ่ายภาพส่งมาให้ดูหน่อย") end
end
function Free.mail()
    local r = Free.ask("MailAction", "List")
    if not (r.ok and type(r.letters) == "table") then return end
    local list = {}
    for _, m in r.letters do if type(m.items) == "table" and #m.items > 0 and not m.claimed then table.insert(list, m) end end
    if #list == 0 then return end
    task.wait(0.4)
    if #list > 1 then Free.take("ของในจดหมาย " .. #list .. " ฉบับ", "MailAction", "ClaimAll") else Free.take("ของในจดหมาย", "MailAction", "Claim", list[1].id) end
end
function Free.xmas(now) -- เกล็ดหิมะครบราคา: แลกกล่องคริสต์มาส แล้วเปิดทุกกล่องที่มี (ไม่ใช้ Robux)
    local x = G.Xmas; if not x or x.ENABLED == false then return end
    local remote = x.REMOTE or "XmasRequest"
    local function get(...) local r = Free.ask(remote, ...); return r.ok and type(r.data) == "table" and r.data or nil, r end
    local d, r = get("State")
    if not d then if now then log("เปิดหน้าคริสต์มาสไม่ได้: " .. words(r.key, r.args), "bad") end return end
    local cost = 100
    for _, v in type(x.SHOP) == "table" and x.SHOP or {} do if v.id == "box" then cost = tonumber(v.cost) or cost end end
    local function n(k) return tonumber(d and d[k]) or 0 end
    if d.phase == "over" then if now then log("งานคริสต์มาสจบแล้ว แลก/เปิดกล่องไม่ได้") end return end
    local got, opened = 0, 0
    for _ = 1, 30 do
        if not X.alive or n("snow") < cost or not (d.phase == "week" or d.phase == "swap") then break end
        local had = n("snow"); local a = Free.ask(remote, "Swap", "box"); task.wait(0.6)
        if not a.ok then Free.once("xswap", "แลกกล่องคริสต์มาสไม่ได้: " .. words(a.key, a.args)) break end
        got += 1; d = get("State")
        if not d or n("snow") >= had then break end
    end
    if got > 0 then log("แลกกล่องคริสต์มาส " .. got .. " กล่อง", "ok") end
    for _ = 1, 30 do
        if not X.alive or not d or n("box") < 1 then break end
        local had, k = n("box"), math.clamp(n("box"), 1, tonumber(x.OPEN_MAX) or 10)
        local a = Free.ask(remote, "Open", k); task.wait((tonumber(x.OPEN_GAP) or 1.2) + 0.2)
        if not a.ok then Free.once("xopen", "เปิดกล่องคริสต์มาสไม่ได้: " .. words(a.key, a.args)) break end
        opened += k; d = get("State")
        if not d or n("box") >= had then break end
    end
    if opened > 0 then Free.got += opened; log("เปิดกล่องคริสต์มาส " .. opened .. " กล่องแล้ว ดูของในหน้าคริสต์มาส", "ok")
    elseif now and d then log("เกล็ดหิมะ " .. n("snow") .. "/" .. cost .. " ยังไม่พอแลกกล่อง") end
end
function Free.code(text)
    local r = ask("RedeemAction", "Try", text)
    log(r.ok and "ใช้โค้ด " .. text .. " สำเร็จ" or "โค้ด " .. text .. ": " .. words(r.key, r.args), r.ok and "ok" or "bad")
end
task.spawn(function()
    task.wait(4)
    while X.alive and Enter.busy() do task.wait(1) end -- ยังอยู่หน้าโหลด: เซิร์ฟเวอร์ยังไม่มีข้อมูลของเรา เช็กไปก็ว่าง
    while X.alive do
        for _, j in { { "daily", Free.daily }, { "mail", Free.mail }, { "quest", Free.quests }, { "xmas", Free.xmas } } do
            if X.alive and Cfg[j[1]] then
                local ok, e = pcall(j[2])
                if not ok then log("รับของฟรีพลาด: " .. trim(e), "bad") end
                task.wait(1)
            end
        end
        task.wait(60)
    end
end)
on(LP.Idled, function()
    if not Cfg.afk then return end
    pcall(function() local v = game:GetService("VirtualUser"); v:CaptureController(); v:ClickButton2(Vector2.new()) end)
end)

---------------------------------------------------------------- แพของเรา
local Home = {}
function Home.anchor()
    local plots = workspace:FindFirstChild("Map") and workspace.Map:FindFirstChild("Plots")
    for _, p in plots and plots:GetChildren() or {} do
        local a = p:FindFirstChild("Anchor")
        if a and a:GetAttribute("OwnerUserId") == LP.UserId then return a, p end
    end
end
local function lend() if Cfg.fish and Rod.inHand() then Brain.grab = true end end -- สคริปต์เก็บเบ็ดเองเพื่อไปทำงานอื่น: เสร็จแล้วหยิบคืน
local function hold(test) -- หยิบของในกระเป๋ามาถือ
    local c, h = char(); if not c then return nil end
    lend()
    for _, box in { c, LP:FindFirstChild("Backpack") } do
        for _, t in box:GetChildren() do
            if t:IsA("Tool") and test(t) then
                if t.Parent ~= c then h:EquipTool(t); local stop = os.clock() + 2; while t.Parent ~= c and os.clock() < stop do task.wait() end end
                return t.Parent == c and t or nil
            end
        end
    end
end
local function empty() local _, h = char(); if h then lend(); h:UnequipTools(); task.wait(0.2) end end
local function named(n) return function(t) return t.Name == n end end
local function fail(k, sec, why, keep) Up.wait[k] = os.clock() + (keep and sec or math.min(sec, 30)); -- พลาด = ลองใหม่ใน 30 วิ (keep = พักตามจริง เช่นโควตาหมด/โดนจับ)
    if why then log(why, "bad") end return true end
local function ready(k) return (Up.wait[k] or 0) <= os.clock() end

---------------------------------------------------------------- กระชัง: ขุนตัวที่คุ้มให้อ้วนก่อนขาย
-- ปลาอ้วนเต็มที่ขายได้แพงขึ้นตามขั้นแพ แต่ช่องมีจำกัด จึงใส่เฉพาะตัวที่ได้กำไรต่อเวลาที่กินช่องสูงสุด ที่เหลือขายสด
local Cage = { hist = {}, seen = {}, off = 0, bad = 0, home = nil }
local BIG = 30 -- หนักกว่านี้ลงถัง/ลังไม่ได้ ต้องอุ้มทีละตัว
local function again(...) -- เกมบอกว่ากดเร็วไป ลองใหม่
    local r
    for _ = 1, 5 do r = ask(...); if r.key ~= "TOO_FAST" then break end; task.wait(0.4) end
    return r
end
local function till(sec, fn) local stop = os.clock() + sec; while not fn() and os.clock() < stop do task.wait(0.05) end; return fn() end
function Cage.gain(f, st) -- กำไรจากการขุน, วินาทีที่ใช้ (nil = ขุนไม่ได้)
    local sp = G.Fish.Species[f.species]
    if not sp or sp.illegal or sp.noCage or f.illegal or f.noCage then return nil end
    local now, peak = tonumber(f.price), tonumber(f.peak)
    local up = now and peak and peak - now or G.FM.catchPrice(f) * ((tonumber(st.peak) or 1) - 1)
    if up <= 0 then return nil end
    return up, G.FM.growSeconds(f, st.growScale)
end
function Cage.worth(f) return tonumber(f.price) or (select(2, pcall(function() return tonumber(G.FM.catchPrice(f)) end))) or 0 end -- ราคาตัวที่โตแล้ว (โดยประมาณ)
function Cage.look() -- กระชังทั้งหมดตอนนี้
    local st = ask("GetState").data
    if type(st) ~= "table" or type(st.cages) ~= "table" or #st.cages == 0 then return nil end
    local v = { st = st, fish = {}, slots = 0, free = 0, ready = {}, big = {} }
    for i, c in st.cages do
        local n = tonumber(c.slots) or 10
        local all = {}
        for _, f in type(c.fish) == "table" and c.fish or {} do
            table.insert(all, f)
            local sp = G.Fish.Species[f.species]
            if f.id and not f.loaded and not f.keepBreed and sp and not sp.illegal and G.FM.isReady(f, tonumber(st.clock) or 0, st.growScale) then -- กดหัวใจเก็บไว้ = ไม่แตะ
                table.insert((tonumber(f.weightKg) or 0) > BIG and v.big or v.ready, { f = f, i = i })
            end
        end
        v.fish[i] = all; v.slots += n; v.free += math.max(n - #all, 0)
    end
    local due, now = {}, tonumber(st.clock) or 0
    for _, all in v.fish do for _, f in all do if tonumber(f.t0) and not f.loaded then table.insert(due, os.clock() + math.max(G.FM.growSeconds(f, st.growScale) - (now - f.t0), 0)) end end end
    Cage.due = due -- เวลาที่แต่ละตัวโตเต็มที่ (ไว้โชว์)
    return v
end
function Cage.room(v, f) -- กระชังแรกที่ใส่ตัวนี้ได้
    for i, c in v.st.cages do if G.FM.canPlace(v.fish[i], f, { slots = tonumber(c.slots) or 10, depth = c.depth }) then return i end end
end
function Cage.note(id, up, sec) -- จำปลาที่ตกได้ไว้คิดว่าตัวแบบไหนคุ้มช่อง
    if Cage.seen[id] then return end
    Cage.seen[id] = true
    table.insert(Cage.hist, { t = os.clock(), s = up / sec, g = sec })
    if #Cage.hist > 80 then table.remove(Cage.hist, 1) end
end
function Cage.bar(slots) -- กำไรต่อวินาทีขั้นต่ำที่ควรได้ช่อง
    local h = Cage.hist
    if #h < 14 then return 0 end
    local room, used, list = slots * math.max(os.clock() - (Cage.from or h[1].t), 60), 0, table.clone(h)
    if #h >= 80 then room = slots * math.max(os.clock() - h[1].t, 60) end
    table.sort(list, function(a, b) return a.s > b.s end)
    for _, x in list do used += x.g; if used > room then return x.s end end
    return 0
end
function Cage.spot(i) -- ที่ยืนริมกระชังที่ i
    local a, plot = Home.anchor()
    if not a and Cage.home then Walk.load(Cage.home); till(4, function() a, plot = Home.anchor(); return a ~= nil end) end
    if not a then return nil, "ไม่เจอแพของเรา" end
    Cage.home = a.Position
    local _, _, r = char(); if not r then return nil, "ตัวละครยังไม่เกิด" end
    if flat(r.Position, a.Position) > 150 then Walk.load(a.Position) end
    local raft, at = nil, nil
    till(5, function() raft = plot:FindFirstChild(G.Plots and G.Plots.RAFT_INSTANCE_NAME or "Raft"); return raft ~= nil end)
    local marks = G.RaftMarkers and G.RaftMarkers.list(raft, G.RaftMarkers.CAGE) or {}
    at = marks[i] or #marks == 0 and G.Plots and G.Plots.CAGE_CENTER_LOCAL or nil
    if not at then return nil, "ไม่เจอกระชังที่ " .. i end
    local half, best, bd = G.Rim.half(raft), nil, math.huge
    for _, o in { Vector3.new(half.x + 2, 0, 0), Vector3.new(-half.x - 2, 0, 0), Vector3.new(0, 0, half.z + 2), Vector3.new(0, 0, -half.z - 2) } do
        local p = a.CFrame * Vector3.new(at.X + o.X, (G.Rim.DECK_Y or 0.5) + 3, at.Z + o.Z)
        local g = rayDown(p, 2, 8)
        if g and math.abs(g.Y - p.Y) < 4 and flat(p, r.Position) < bd then best, bd = g, flat(p, r.Position) end
    end
    if not best then return nil, "ไม่เจอที่ยืนริมกระชัง" end
    return best
end
function Cage.stand(i)
    if Cage.at == i then return true end
    local p, why = Cage.spot(i); if not p then return false, why end
    local _, _, r = char()
    if r and flat(r.Position, p) > 1.5 then
        local ok, e = Walk.warp(p, 2, true); if not ok then return false, e end
    end
    Cage.at = i
    return true
end
function Cage.fail(why) -- ทำไม่ได้ 2 รอบติด: พักกระชังไว้ ขายสดไปก่อน
    Cage.bad += 1
    log("ใส่กระชังไม่ได้: " .. tostring(why) .. (Cage.bad >= 2 and " ขายสดไปก่อน แล้วลองใหม่" or ""), "bad")
    if Cage.bad >= 2 then Cage.bad = 0; Cage.off = os.clock() + 30 end
    return false
end
function Cage.put(v, pick, all) -- ย้ายจากถังลงกระชัง คืนจำนวนที่ลงได้
    local n, why = 0, nil
    local first = pick[1] and pick[1].i
    if all then for _, x in pick do if x.i ~= first then all = false end end end
    if all and #pick > 1 then -- ลงกระชังเดียวกันหมดทั้งถัง: เททีเดียว
        local ok, e = Cage.stand(first); if not ok then return 0, e end
        if hold(function(t) return t:GetAttribute("FishBucketItem") == true or t.Name == "Fish bucket" end) and till(1.2, function() return attr("BucketPourTarget", "") == "cage" .. first end) then
            local had = tonumber(attr("BucketCount", 0)) or 0
            if again("FishBucket", "Pour").ok then till(2, function() return (tonumber(attr("BucketCount", 0)) or 0) < had end); empty(); return had - (tonumber(attr("BucketCount", 0)) or 0) end
        end
        empty()
    end
    for _, x in pick do
        if Walk.jump ~= v.j then return n, "สั่งหยุดแล้ว" end
        local ok, e = Cage.stand(x.i); if not ok then return n, e end
        say("เอาปลาลงกระชัง " .. (n + 1) .. "/" .. #pick)
        local r = again("FishBucket", "TakeOut", x.f.id)
        if r.ok and till(1.5, held) then
            r = again("PlaceHeldFish", x.i)
            if r.ok then n += 1; till(1.5, function() return not held() end) else why = words(r.key, r.args); again("FishBucket", "Put"); if n == 0 then return 0, why end end
        else why = words(r.key, r.args); if n == 0 then return 0, why end end
    end
    return n, why
end
function Cage.take(v) -- เอาตัวที่อ้วนแล้วออกมาเตรียมขาย คืนจำนวน
    if #v.ready > 0 then
        local ok, e = Cage.stand(v.ready[1].i); if not ok then return 0, e end
        say("ยกปลาอ้วนใส่ลัง"); empty()
        local r = (Cage.nocrate or 0) < 2 and again("LoadBike") or { ok = false, key = "LOAD_BIKE_FAR" } -- เกมยกทุกตัวที่อ้วนแล้วใส่ลังให้ในครั้งเดียว
        if r.ok and till(2, function() return attr("Carrying") == "FishCrate" end) then return type(r.args) == "table" and tonumber(r.args.count) or #v.ready end
        Cage.nocrate = (Cage.nocrate or 0) + 1
        if Sell.full() then -- ถังเต็มอยู่ หยิบใส่ไม่ได้: ขายถังก่อนแล้วกลับมาหยิบ
            local sold, no = Sell.trip(); if not sold then return 0, no end
            Cage.at = nil
            if Walk.jump ~= v.j then return 0, "สั่งหยุดแล้ว" end
        end
        local n = 0 -- ยกลังไม่ได้ (เช่นไม่มีมอไซค์): หยิบทีละตัวใส่ถังแทน
        for _, x in v.ready do
            if Sell.full() or Walk.jump ~= v.j then break end
            if not Cage.stand(x.i) then break end
            r = again("TakeOutFish", x.f.id)
            if not (r.ok and till(1.5, held)) then break end
            n += 1
            if not again("FishBucket", "Put").ok then break end
            till(1, function() return not held() end)
        end
        if n > 0 then return n end
        if #v.big == 0 then return 0, words(r.key, r.args) end
    end
    local x = v.big[1]
    if x and Cage.stand(x.i) then empty(); if again("TakeOutFish", x.f.id).ok and till(1.5, held) then return 1 end end
    return 0, "หยิบปลาอ้วนออกไม่ได้"
end
function Cage.text() -- โชว์ว่าปลาในกระชังโตกี่ตัวแล้ว
    local n, soon = 0, nil
    for _, t in Cage.due or {} do if t <= os.clock() then n += 1 elseif not soon or t < soon then soon = t end end
    if not Cage.due then return "" end
    return "กระชัง: โตเต็มที่ " .. n .. "/" .. #Cage.due .. " ตัว" .. (soon and "  •  ตัวต่อไปอีก " .. math.ceil((soon - os.clock()) / 60) .. " นาที" or "")
end
function Cage.ok() return Cfg.cage and Cfg.sell and G.FM ~= nil and G.Rim ~= nil and os.clock() > Cage.off end
function Cage.on() return Cage.ok() and Walk.warping() and not Hold.mine() end
function Cage.choose(v, items, swap) -- เลือกตัวที่คุ้มช่อง (swap = กระชังเต็มแต่มีตัวโตแล้ว ให้สลับออก)
    local c, pick, sum = {}, {}, 0
    for _, f in items do local up, sec = nil, nil; if f.id then up, sec = Cage.gain(f, v.st) end; if up then Cage.note(f.id, up, sec); table.insert(c, { f = f, up = up, s = up / sec }) end end
    table.sort(c, function(a, b) return a.s > b.s end)
    local bar, free = Cage.bar(v.slots), v.free
    for _, x in c do
        if x.s >= bar or free > v.slots / 2 then
            x.i = Cage.room(v, x.f)
            if not x.i and swap and x.f.src == "crate" then
                for _, q in v.ready do
                    local k = not q.out and table.find(v.fish[q.i], q.f)
                    if k then
                        table.remove(v.fish[q.i], k); x.i = Cage.room(v, x.f)
                        if x.i then q.out = x.f.box; free += 1 break end
                        table.insert(v.fish[q.i], q.f)
                    end
                end
            end
            if x.i then table.insert(v.fish[x.i], x.f); table.insert(pick, x); sum += x.up; free -= 1 end
        end
    end
    table.sort(pick, function(a, b) if a.i == b.i then return a.s > b.s end return a.i < b.i end)
    return pick, sum
end
function Cage.round(force) -- true = จัดการแล้ว ไม่ต้องไปขายสด; false = ให้ขายตามปกติ
    if not force and not Cage.on() then return false end
    Cage.from = Cage.from or os.clock() - 300
    local v = Cage.look(); if not v then return false, "เกมไม่บอกข้อมูลกระชัง" end
    v.j = Walk.jump; Cage.at = nil
    local pick, sum, items = {}, 0, {}
    if not force then
        local d = ask("FishBucket", "List").data
        items = type(d) == "table" and type(d.items) == "table" and d.items or {}
        pick, sum = Cage.choose(v, items)
        if sum < 30 then pick = {} end -- น้อยไป ไม่คุ้มเวลาวิ่งไปแพ
        if #pick == 0 and #v.ready < 5 and #v.big == 0 then return false end
    elseif #v.ready + #v.big == 0 then return false, "ยังไม่มีตัวที่อ้วนเต็มที่" end
    Mk.leave(); say("ไปกระชัง"); empty()
    local n, why = 0, nil
    if #pick > 0 then
        n, why = Cage.put(v, pick, #pick == #items)
        if n > 0 then log("ขุนปลาในกระชัง " .. n .. " ตัว", "ok") end
    end
    local got = 0
    if Walk.jump == v.j and not held() and (force or #v.ready >= 5 or #v.big > 0 or Sell.full() and #v.ready > 0) then
        local e; got, e = Cage.take(v); why = why or e
        if got > 0 then log("เอาปลาอ้วนไปขาย " .. got .. " ตัว", "ok") end
    end
    if Walk.jump ~= v.j then return false, "สั่งหยุดแล้ว" end
    if n + got == 0 then return Cage.fail(why) end
    Cage.bad = 0
    if got > 0 or held() or Sell.full() then return Sell.trip() end
    return true
end
function Cage.lift() -- ตัวใหญ่ในมือที่ลงถังไม่ได้: คุ้มก็เอาลงกระชังเลย
    if not Cage.on() then return false end
    local v = Cage.look(); local f = v and type(v.st.held) == "table" and v.st.held
    if not f or not f.id or type(v.st.held2) == "table" then return false end
    local up, sec = Cage.gain(f, v.st); if not up then return false end
    Cage.from = Cage.from or os.clock() - 300
    Cage.note(f.id, up, sec)
    local i = Cage.room(v, f)
    if not i or up < 30 or up / sec < Cage.bar(v.slots) then return false end
    Mk.leave(); say("เอาตัวใหญ่ไปลงกระชัง"); Cage.at = nil
    local ok, why = Cage.stand(i); if not ok then return Cage.fail(why) end
    local r = again("PlaceHeldFish", i)
    if not r.ok then return Cage.fail(words(r.key, r.args)) end
    till(1.5, function() return not held() end); Cage.bad = 0
    log("ขุนตัวใหญ่ " .. tostring(f.weightKg or "?") .. " กก. ในกระชัง", "ok")
    return true
end

---------------------------------------------------------------- หนีเมื่อตำรวจ/หมา/เจ้าของสวนเข้าใกล้
local Flee = { n = 0, at = -9, busy = false, near = nil, hp = nil }
local Tags = game:GetService("CollectionService")
function Flee.threats() -- { ตำแหน่ง, ชื่อ, ระยะที่ต้องหนี }
    local out, base = {}, Cfg.fleeAt
    local seen = {}
    local function add(m, name, d)
        if seen[m] then return end; seen[m] = true
        local ok, p = pcall(function() return m:IsA("Model") and m:GetPivot().Position or m.Position end)
        if ok and p then table.insert(out, { p, name, d }) end
    end
    local function owner(m)
        local s = tostring(m:GetAttribute("State") or "")
        if s == "Asleep" or s:find("Knock") then return end
        if m.Name:find("^Dog_") then add(m, "หมา", s == "Sleep" and 15 or base) return end
        local gun = m:GetAttribute("GunState")
        add(m, "เจ้าของสวน", gun ~= nil and gun ~= "Slung" and math.max(base, 55) or base) -- ยกปืนแล้ว ยิงถึง 45 ม.
    end
    local f = workspace:FindFirstChild("OrchardOwners")
    for _, m in f and f:GetChildren() or {} do if m:IsA("Model") then owner(m) end end
    for _, m in Tags:GetTagged("OrchardOwnerNpc") do owner(m) end
    local function police(m) if m:GetAttribute("PoliceState") ~= "Asleep" then add(m, "ตำรวจ", m:GetAttribute("GunDrawn") == true and math.max(base, 55) or base) end end
    for _, m in Tags:GetTagged("PoliceNPC") do police(m) end
    for _, n in { "PoliceNPCs", "MarinePoliceNPCs" } do local o = workspace:FindFirstChild(n); for _, m in o and o:GetChildren() or {} do if m:IsA("Model") and m:FindFirstChildOfClass("Humanoid") then police(m) end end end
    for _, q in Players:GetPlayers() do if q ~= LP and q:GetAttribute("PoliceOnDuty") == true and q.Character then add(q.Character, "ตำรวจผู้เล่น", base) end end
    return out
end
function Flee.gap(p, list) local d = math.huge; for _, t in list do d = math.min(d, flat(p, t[1])) end; return d end
function Flee.go(r, list, who)
    local from, best, score = r.Position, nil, 0
    for _, ring in { 90, 130, 170 } do
        for i = 0, 11 do
            local a = i * math.pi / 6
            local g = rayDown(from + Vector3.new(math.cos(a) * ring, 0, math.sin(a) * ring), 25, 80)
            if g and flat(g, Vector3.new(375, 0, 575)) > 80 then local d = Flee.gap(g, list); if d > score then best, score = g, d end end
        end
        if score >= 110 then break end
    end
    if (not best or score < 60) and Flee.safe and Flee.gap(Flee.safe, list) > math.max(score, 60) then best = Flee.safe end
    if not best then return false end
    Walk.jump += 1; Flee.n += 1; Flee.at = os.clock(); Flee.last = who
    local warp = Walk.warping()
    if warp or Walk.wet(r.Position, best) then Walk.put(r, best); Walk.at = best else local _, h = char(); if h then h:MoveTo(best) end end
    if os.clock() - (Flee.told or -99) > 20 then Flee.told = os.clock(); log((warp and "วาร์ปหนี" or "เดินหนี") .. who .. " (รวม " .. Flee.n .. " ครั้ง)", "ok") end
    return true
end
function Flee.stuck() return attr("Jailed", false) == true or attr("Cuffed", false) == true or attr("GunKnocked", false) == true or tostring(attr("ArrestState", "")) ~= "" end
local Steal = { on = false, bad = {}, n = 0, money = 0, time = 0 }
task.spawn(function() -- เฝ้าระวังตลอดตอนขโมย หรือมีดาว
    while X.alive do
        pcall(function()
            local _, h, r = char()
            local hot = Steal.on or (tonumber(attr("WantedStars", 0)) or 0) > 0 or attr("ThiefTag", false) == true
            if not (r and hot and Cfg.flee) or Flee.stuck() then Flee.near, Flee.hp = nil, nil return end
            if Walk.warping() and Walk.at and os.clock() - Flee.at < 0.45 and os.clock() - Flee.at > 0.2 then Walk.pulled() end
            local boat = Deck.under() -- อยู่บนเรือเราห่างฝั่ง: ไม่วาร์ปหนี ไม่งั้นเรือค้างกลางทะเล
            if boat and boat:GetAttribute("OwnerUserId") == LP.UserId and select(2, Mk.near()) > Cfg.hop then Flee.near, Flee.hp = nil, nil return end
            local list, close = Flee.threats(), nil
            for _, t in list do local d = flat(r.Position, t[1]); if d <= t[3] and math.abs(r.Position.Y - t[1].Y) < 40 and (not close or d < close[2]) then close = { t[2], d } end end
            local hurt = Flee.hp and h.Health < Flee.hp - 1 and #list > 0 and Flee.gap(r.Position, list) < 80
            Flee.hp = h.Health
            Flee.near = close
            if (close or hurt) and os.clock() - Flee.at > 1.5 then Flee.go(r, list, close and close[1] or "คนยิง")
            elseif not close and Flee.gap(r.Position, list) > 90 then Flee.safe = r.Position end
        end)
        task.wait(0.1)
    end
end)

---------------------------------------------------------------- ขโมยสวน: ทุเรียน / สะตอ / ปาล์ม
local SITES = { { "Durian", Vector3.new(225, 7, 990), "durian" }, { "Sator", Vector3.new(-186, 8, 960), "sator" }, { "Palm", Vector3.new(-56, 8, 940), "palm" } }
local BUYER = Vector3.new(-670, 12, 1272)
function Steal.sites() local out = {}; for _, s in SITES do if Cfg[s[3]] then table.insert(out, s) end end; return out end -- สวนที่ติ๊กเลือกไว้
function Steal.left() return tonumber(attr("OrchardQuotaLeft", 0)) or 0 end
function Steal.buyer()
    local o = workspace
    for _, n in { "Map", "Island", "BuyerIslet", "Buyer_RubberDurian" } do o = o and o:FindFirstChild(n) end
    return o and (o:IsA("Model") and o:GetPivot().Position or o:IsA("BasePart") and o.Position) or BUYER
end
function Steal.worth(m)
    local t = G.Orchard.Types[m:GetAttribute("TreeType") or ""]
    if not t then return 0 end
    local ok, per = pcall(G.Orchard.pricePerKg, t)
    local s = ((t.scale and (t.scale.min + t.scale.max) / 2) or 1)
    local mut = tostring(m:GetAttribute("Mutation") or "Normal")
    return (ok and tonumber(per) or t.basePricePerKg or 0) * (t.weight and t.weight.k or 1) * s ^ 3 * (mut == "Rainbow" and 8 or mut == "Gold" and 4 or 1)
end
function Steal.pick(list) -- ลูกที่คุ้มสุดที่ไม่มีคนเฝ้าใกล้
    local _, _, r = char(); if not r then return nil end
    local f, best, score = workspace:FindFirstChild("OrchardFruit"), nil, 0
    local safe = math.max(Cfg.fleeAt + 45, 80) -- เจ้าของสวนมองเห็น 60 ม. หมาวิ่ง 20 ม./วิ: เลือกต้นที่ตัดเสร็จก่อนโดนเห็น
    for _, m in f and f:GetChildren() or {} do
        local ty, tip = m:GetAttribute("TreeType"), m:GetAttribute("Tip")
        if (ty == "Durian" and Cfg.durian or ty == "Sator" and Cfg.sator or ty == "Palm" and Cfg.palm) and typeof(tip) == "Vector3" and tip.Y > -5 and not m:GetAttribute("Cutting") and not m:GetAttribute("ClimbOnly")
            and (Steal.bad[m.Name] or 0) < os.clock() and flat(tip, Vector3.new(375, 0, 575)) > 80 and Flee.gap(tip, list) > safe then
            local s = Steal.worth(m) / (1 + flat(r.Position, tip) / (Walk.warping() and 4000 or 200))
            if s > score then best, score = m, s end
        end
    end
    return best
end
function Steal.stand(m, t) -- จุดยืนที่เอื้อมถึงขั้ว
    local tip, reach = m:GetAttribute("Tip"), t.reach - 1.5
    for _, d in { 4, 6, 8, 2.5, 10, 12 } do
        for i = 0, 7 do
            local a = i * math.pi / 4
            local g = rayDown(Vector3.new(tip.X + math.cos(a) * d, tip.Y, tip.Z + math.sin(a) * d), -1, 45)
            if g and (g + Vector3.new(0, 1.5, 0) - tip).Magnitude <= reach then return g end
        end
    end
end
function Steal.sell()
    say("เอาผลไม้ไปขาย")
    local ok, why = Walk.go(Steal.buyer(), 14, "เอาผลไม้ไปขาย")
    if not ok then return false, why end
    local before = money()
    local r = ask("SellFruit")
    if not r.ok then return false, words(r.key, r.args) end
    local stop = os.clock() + 2; while money() <= before and os.clock() < stop do task.wait(0.1) end
    local got = math.max(money() - before, 0)
    Steal.money += got; St.earned += got
    log("ขายผลไม้ ได้ ฿" .. comma(got), "money")
    return true
end
function Steal.once()
    local list = Flee.threats()
    if attr("Carrying") ~= nil then
        local ok, why = Steal.sell()
        if ok then return 0.4 end
        say("ขายผลไม้ไม่ได้: " .. tostring(why)); return 2
    end
    local m = Steal.pick(list)
    if not m then -- ของในสวนโหลดเมื่ออยู่ใกล้ ลองไล่ไปทีละสวน
        local sites = Steal.sites(); if #sites == 0 then return 1 end
        Steal.site = (Steal.site or 0) % #sites + 1
        local s = sites[Steal.site]
        Walk.load(s[2]); task.wait(0.5)
        m = Steal.pick(Flee.threats())
        if not m then
            Steal.miss = (Steal.miss or 0) + 1
            say("ยังไม่มีผลไม้ที่ปลอดภัย หาสวนถัดไป")
            if Steal.miss >= #sites * 2 then Steal.miss = 0; fail("steal", 120, "ตอนนี้ไม่มีผลไม้ให้เก็บ พักแล้วค่อยมาใหม่") end
            return 1
        end
    end
    Steal.miss = 0
    local t = G.Orchard.Types[m:GetAttribute("TreeType")]
    local at = Steal.stand(m, t)
    if not at then Walk.load(m:GetAttribute("Tip")); at = Steal.stand(m, t) end
    if not at then Steal.bad[m.Name] = os.clock() + 30 return 0.1 end
    local ok, why = Walk.go(at, 2, "ไปเก็บ" .. words(t.nameKey))
    if not ok then Steal.bad[m.Name] = os.clock() + 30; say(tostring(why)) return 0.5 end
    local tool = hold(function(x) return x:GetAttribute("HarvestTool") == t.tool end)
    if not tool then
        local a = ask("AskFreeTool", t.tool)
        task.wait(0.8); tool = hold(function(x) return x:GetAttribute("HarvestTool") == t.tool end)
        if not tool then fail("steal", 300, "ไม่มีไม้สอยผลไม้: " .. words(a.key, a.args)) return 1 end
    end
    if m.Parent == nil or (G.Claim and select(2, pcall(G.Claim.warnFor, LP, m)) == true) then Steal.bad[m.Name] = os.clock() + 300 return 0.1 end
    local j, name = Walk.jump, m.Name
    say("กำลังตัด" .. words(t.nameKey))
    local a = ask("StartCut", name)
    for i = 1, 3 do -- เซิร์ฟเวอร์บอกให้ช้าลง: ยืนนิ่งรอแล้วลองใหม่ ไม่รัว
        if a.key ~= "TOO_FAST" or Walk.jump ~= j or not X.alive then break end
        if Walk.pulled() then say("เซิร์ฟเวอร์ดึงตัวกลับ") return 1 end
        say("เซิร์ฟเวอร์ให้รอก่อนตัด"); task.wait(2 + i * 2)
        if Walk.jump == j then a = ask("StartCut", name) end
    end
    if Walk.pulled() then ask("CancelCut"); say("เซิร์ฟเวอร์ดึงตัวกลับ") return 1 end
    if a.key == "TOO_FAST" then
        Steal.slow = (Steal.slow or 0) + 1
        if Walk.warping() and Steal.slow >= 2 then Steal.slow = 0; Walk.giveUp("วาร์ปไปแล้วเซิร์ฟเวอร์ไม่ให้ตัด")
        elseif not Walk.warping() then fail("steal", 300, "เซิร์ฟเวอร์ยังไม่ให้ตัด ลองใหม่ใน 30 วิ") end
        return 1
    end
    Steal.slow = 0
    if not (a.ok and type(a.args) == "table") then Steal.bad[name] = os.clock() + 30; say(words(a.key, a.args)); log("ตัดไม่ได้: " .. words(a.key, a.args), "bad") return 1 end
    local stop = os.clock() + (tonumber(a.args.cutTime) or 4) + 0.1
    while X.alive and os.clock() < stop and Walk.jump == j and char() do task.wait(0.05) end
    if Walk.jump ~= j or not X.alive or not char() then
        ask("CancelCut"); Steal.cut = (Steal.cut or 0) + 1
        if Steal.cut >= 6 then Steal.cut = 0; fail("steal", 180, "โดนไล่ตลอดจนตัดไม่ได้ พัก 30 วิ") end
        return 0.5
    end
    local f = ask("FinishCut", name)
    if not f.ok then Steal.bad[name] = os.clock() + 30; say(words(f.key, f.args)) return 0.8 end
    Steal.n += 1; Steal.cut = 0
    stop = os.clock() + 1.5; while attr("Carrying") == nil and os.clock() < stop do task.wait(0.05) end
    if attr("Carrying") == nil then ask("PickUpFruit", name); task.wait(0.4) end
    return 0.1
end
function Steal.step() -- nil = ไม่มีอะไรทำ ไปตกปลาต่อ
    if not Cfg.steal or not G.Orchard or not ready("steal") then return nil end
    if #Steal.sites() == 0 and attr("Carrying") == nil then return nil end
    if attr("TutorialNoSteal", false) == true and not Brain.tutGone then return nil end
    if Steal.left() <= 0 and attr("Carrying") == nil then return fail("steal", 600, "โควตาขายผลไม้วันนี้หมดแล้ว กลับไปตกปลา", true) and nil end
    if held() or Sell.any() and Sell.full() then return nil end
    Mk.leave()
    Steal.on = true
    if Flee.near then say("หลบ" .. Flee.near[1] .. "อยู่") return 0.4 end
    local t = os.clock()
    local ok, s = pcall(Steal.once)
    Steal.time += os.clock() - t + 0.1
    if not ok then fail("steal", 60, "ขโมยสวนพลาด: " .. trim(s)) return 1 end
    return s
end

---------------------------------------------------------------- ปีนมะพร้าว
local Coco = {}
function Coco.pickup() -- ลูกที่ตกอยู่แล้ว
    local _, _, r = char(); local f = workspace:FindFirstChild("OrchardDropped"); local best, bd = nil, 90
    for _, m in f and f:GetChildren() or {} do
        if m:GetAttribute("TreeType") == "Coconut" and (Steal.bad[m.Name] or 0) < os.clock() then
            local p = m:IsA("Model") and m:GetPivot().Position or m.Position
            local d = flat(r.Position, p)
            if d < bd and not (G.Claim and select(2, pcall(G.Claim.warnFor, LP, m)) == true) then best, bd = m, d end
        end
    end
    return best
end
function Coco.step()
    if not Cfg.coco or not (G.Trunk and G.Climb) or not ready("coco") or held() then return nil end
    if attr("TutorialNoSteal", false) == true and not Brain.tutGone then return nil end
    Mk.leave(); Steal.on = true
    if Flee.near then return 0.4 end
    if attr("Carrying") ~= nil then
        local ok, why = Steal.sell(); if ok then return 0.4 end
        fail("coco", 120, "ขายมะพร้าวไม่ได้: " .. tostring(why)) return 1
    end
    local n = Coco.pickup()
    if n then
        local p = n:IsA("Model") and n:GetPivot().Position or n.Position
        local ok = Walk.go(p, 5, "ไปเก็บมะพร้าวที่ตก")
        local got = ok and ask("PickUpFruit", n.Name) or {}
        if not got.ok then Steal.bad[n.Name] = os.clock() + 30 end
        task.wait(0.4); return 0.1
    end
    local f = workspace; for _, k in G.Climb.TREE_FOLDER do f = f and f:FindFirstChild(k) end
    local tree
    for _, m in f and f:GetChildren() or {} do if (tonumber(m:GetAttribute("CoconutsUp")) or 0) > 0 and (Steal.bad[m.Name] or 0) < os.clock() and G.Trunk.climbable(m) then tree = m break end end
    if not tree then fail("coco", 180, "มะพร้าวบนต้นหมด รอออกลูกใหม่") return nil end
    Steal.bad[tree.Name] = os.clock() + 30
    local path = G.Trunk.path(tree); if not path then return 1 end
    local ok, why = Walk.go(path.pts[1], 5, "ไปต้นมะพร้าว"); if not ok then say(tostring(why)) return 1 end
    empty()
    local a = ask("CoconutClimb", "Start", tree.Name)
    if not (a.ok and type(a.data) == "table") then log("ปีนไม่ได้: " .. words(a.key, a.args), "bad") return 3 end
    local c, h, r = char(); if not c then return 1 end
    say("กำลังปีนต้นมะพร้าว")
    local M, T, j = G.Climb.Move, G.Climb.Twist, Walk.jump
    local s, th = math.clamp(G.Trunk.project(path, r.Position), 2.6, path.total), tonumber(a.data.side) or 0
    local top = tonumber(a.data.topS) or G.Trunk.topS(tree, path, M.HEADROOM)
    local function body()
        local p, up = G.Trunk.at(path, s)
        local out = Vector3.new(math.cos(math.rad(th)), 0, -math.sin(math.rad(th)))
        out = (out - up * out:Dot(up)).Unit
        r.CFrame = CFrame.fromMatrix(p + out * (path.radius + M.BODY_OFFSET), up:Cross(out), up, out)
        r.AssemblyLinearVelocity = Vector3.zero
    end
    local keep = Run.Heartbeat:Connect(function() if r.Parent then pcall(body) end end)
    local got = 0
    local fine, e = pcall(function()
        h.PlatformStand = true
        local up = false -- เกมติดป้ายว่ากำลังปีนอยู่ ป้ายหายเมื่อไหร่แปลว่าเกมให้ลงแล้ว
        local function going()
            if c:GetAttribute("CoconutClimb") ~= nil then up = true elseif up then return false end
            return X.alive and Cfg.coco and Walk.jump == j and h.Health > 0
        end
        while going() and s < top do s = math.min(s + 0.2, top); task.wait(0.1) end
        local frames = G.Trunk.nutFrames(tree, "High") or {}
        for slot, cf in frames do
            if not going() then break end
            if bit32.btest(tonumber(tree:GetAttribute("CoconutsUp")) or 0, bit32.lshift(1, slot - 1)) then
                local mid = G.Trunk.at(path, s)
                local goal = math.deg(math.atan2(-(cf.Position.Z - mid.Z), cf.Position.X - mid.X))
                while going() and math.abs((goal - th + 180) % 360 - 180) > 8 do local d = (goal - th + 180) % 360 - 180; th += math.clamp(d, -7, 7); task.wait(0.1) end
                if going() and (cf.Position - r.Position).Magnitude <= T.REACH and ask("CoconutClimb", "TwistBegin", slot).ok then
                    task.wait(T.SECONDS)
                    if ask("CoconutClimb", "Twist", slot).ok then got += 1 end
                    task.wait(T.COOLDOWN + 0.1)
                end
            end
        end
        while X.alive and Walk.jump == j and s > 2.6 do s = math.max(s - 0.8, 2.6); task.wait(0.1) end
    end)
    keep:Disconnect(); h.PlatformStand = false
    ask("CoconutClimb", "End")
    if not fine then fail("coco", 300, "ปีนมะพร้าวพลาด: " .. trim(e)) return 1 end
    if got == 0 then Steal.bad[tree.Name] = os.clock() + 400 end
    log("บิดมะพร้าวได้ " .. got .. " ลูก", got > 0 and "ok" or "bad")
    return 0.5
end

---------------------------------------------------------------- ไซปู
local Trap = { stand = {}, miss = 0 }
local BOX = { { -190, 190, -60, 345 }, { 230, 610, -60, 345 }, { 386, 450, 345, 460 }, { -32, 32, 345, 460 } }
function Trap.mine()
    local f, out = workspace:FindFirstChild("CrabTraps"), {}
    for _, m in f and f:GetChildren() or {} do if m:GetAttribute("OwnerUserId") == LP.UserId and m:GetAttribute("State") ~= nil then table.insert(out, m) end end
    return out
end
function Trap.pos(m) local f = m:FindFirstChild("Float", true); return f and f.Position or m:GetPivot().Position end
function Trap.spot() -- ริมน้ำนอกเขตหมู่บ้าน ลึกพอวางไซ
    if Trap.at then return Trap.at end
    local list = G.Tutor and G.Tutor.STORY_CRAB_SPOTS or {}
    for n = 1, math.min(#list, 8) do
        Trap.next = (Trap.next or 0) % #list + 1
        local c = list[Trap.next]
        local w = Vector3.new(c[1], G.Water.getHeight(c[1], c[2]), c[2])
        Walk.load(w); task.wait(0.4)
        for _, ring in { 8, 16, 26, 38, 55 } do
            for i = 0, 11 do
                local a = i * math.pi / 6
                local g = rayDown(w + Vector3.new(math.cos(a) * ring, 4, math.sin(a) * ring), 20, 40)
                if g then
                    for k = 0, 7 do
                        local b = k * math.pi / 4; local dir = Vector3.new(math.cos(b), 0, math.sin(b))
                        local p = g + dir * 6; local y = G.Water.getHeight(p.X, p.Z)
                        local rp = RaycastParams.new(); rp.IgnoreWater = true
                        local hit = workspace:Raycast(Vector3.new(p.X, y + 6, p.Z), Vector3.new(0, -30, 0), rp)
                        local out = true; for _, q in BOX do if p.X >= q[1] and p.X <= q[2] and p.Z >= q[3] and p.Z <= q[4] then out = false end end
                        if out and hit and y - hit.Position.Y >= 2.5 and y - hit.Position.Y <= 18 then Trap.at = { g, dir }; return Trap.at end
                    end
                end
            end
            task.wait()
        end
    end
end
function Trap.bait() -- เหยื่อพร้อมไหม (ซื้อให้ถ้าหมด)
    if (tonumber(attr("BaitChunk", 0)) or 0) > 0 then return true end
    local b = G.Crab.Bait.Chunk
    if money() < b.price * b.perBag then return false, "เงินไม่พอซื้อเหยื่อปู" end
    local ok, why = Walk.go((Mk.near()), 8, "ไปซื้อเหยื่อปู"); if not ok then return false, why end
    local r = ask("ShopBuy", "fish_market", "bait_chunk", b.price * b.perBag); return r.ok, words(r.key, r.args)
end
function Trap.buy() -- ซื้อไซอันแรก
    if (tonumber(attr("CrabTrapsOwned", 0)) or 0) > 0 then return true end
    local p = G.Crab.trapPrice(0)
    if money() < p then return false, "เงินไม่พอซื้อไซปู" end
    local ok, why = Walk.go((Mk.near()), 8, "ไปซื้อไซปู"); if not ok then return false, why end
    local r = ask("ShopBuy", "fish_market", "crab_trap", p); return r.ok, words(r.key, r.args)
end
function Trap.pull(m)
    local id, at = m.Name, Trap.pos(m)
    Mk.leave()
    local st = Trap.stand[id]
    if not st then local g; for _, ring in { 6, 9, 12 } do for i = 0, 11 do local a = i * math.pi / 6; g = g or rayDown(at + Vector3.new(math.cos(a) * ring, 0, math.sin(a) * ring), 10, 30) end end; st = g end
    if not st then return false, "ไม่มีที่ยืนกู้ไซ" end
    local ok, why = Walk.go(st, 2, "ไปกู้ไซปู"); if not ok then return false, why end
    empty(); say("กำลังกู้ไซปู")
    local b = ask("TrapBeginPull", id)
    if not (b.ok and type(b.args) == "table") then return false, words(b.key, b.args) end
    local gap = math.max(tonumber(b.args.autoGap) or 0.75, 0.5)
    for _ = 1, tonumber(b.args.beats) or 0 do -- จังหวะเดียวกับโหมดดึงอัตโนมัติของเกม
        task.wait(gap)
        if not X.alive then ask("TrapCancelPull", id) return false, "ปิดสคริปต์แล้ว" end
        for _ = 1, 4 do local r = ask("TrapPullBeat", id, true); if r.key ~= "TRAP_PULL_TOO_FAST" then break end; task.wait(0.25) end
    end
    task.wait(0.6)
    local r = ask("TrapFinishPull", id, 0)
    if not r.ok then return false, words(r.key, r.args) end
    log("กู้ไซปูแล้ว", "ok")
    task.wait(0.4)
    local again = (tonumber(attr("BaitChunk", 0)) or 0) > 0 and ask("TrapAfterPull", id, "Chunk")
    if not (again and again.ok) then ask("TrapAfterPull", id, "Fold"); if attr("Carrying") == "Trap" then ask("TrapStore") end end
    return true
end
function Trap.rack()
    local f = workspace:FindFirstChild("CrabTraps"); local k = f and f:FindFirstChild("Racks_" .. LP.UserId)
    local a = Home.anchor()
    local b = k and not k:IsA("Model") and k:FindFirstChildWhichIsA("BasePart", true)
    return k and k:IsA("Model") and k:GetPivot().Position or b and b.Position or a and a.Position
end
function Trap.back() -- ถือไซค้างมือ เอาไปเก็บ จะได้ตกปลาต่อได้
    ask("TrapStore"); task.wait(0.3)
    if attr("Carrying") ~= "Trap" then return true end
    local p = Trap.rack(); if p then Walk.go(p, 7, "เอาไซไปเก็บ"); ask("TrapStore"); task.wait(0.3) end
    return attr("Carrying") ~= "Trap"
end
function Trap.drop()
    local ok, why = Trap.buy(); if not ok then return false, why end
    ok, why = Trap.bait(); if not ok then return false, why end
    local s = Trap.spot(); if not s then return false, "หาริมน้ำวางไซไม่เจอ" end
    local p = Trap.rack()
    if not p then return false, "ไม่เจอชั้นวางไซ" end
    if not Walk.warping() and flat(p, s[1]) > 500 then return false, "จุดวางไซไกลเกินเดิน ต้องเปิดวาร์ป" end
    if attr("Carrying") == nil then
        ok, why = Walk.go(p, 7, "ไปหยิบไซปู"); if not ok then return false, why end
        if not hold(named("Crab trap")) then empty() end
        if attr("Carrying") ~= "Trap" then local r = ask("TrapTake"); task.wait(0.4); if attr("Carrying") ~= "Trap" then return false, words(r.key, r.args) end end
    end
    if attr("Carrying") ~= "Trap" then return false, "มือไม่ว่าง" end
    ok, why = Walk.go(s[1], 2, "เอาไซไปวาง"); if not ok then return false, why end
    local _, _, r = char(); if not r then return false, "ตัวละครยังไม่เกิด" end
    r.CFrame = CFrame.lookAt(r.Position, r.Position + s[2]); task.wait(0.3)
    local d = ask("TrapDeploy", "Chunk")
    if not d.ok then Trap.at = nil; return false, words(d.key, d.args) end
    log("วางไซปูแล้ว", "ok"); task.wait(1)
    for _, m in Trap.mine() do if flat(Trap.pos(m), s[1]) < 14 then Trap.stand[m.Name] = s[1] end end
    return true
end
function Trap.step(once)
    if not (once or Cfg.trap) or not G.Crab or held() or not ready("trap") then return nil end
    local list, ok, why = Trap.mine(), nil, nil
    if #list == 0 then
        if money() < 1000 and (tonumber(attr("CrabTrapsOwned", 0)) or 0) == 0 then return nil end
        ok, why = Trap.drop()
        if ok then Up.wait.trap = os.clock() + 300 end
    else
        for _, m in list do if (tonumber(m:GetAttribute("Items")) or 0) >= 2 and m:GetAttribute("State") == "Deployed" then ok, why = Trap.pull(m) break end end
        if ok == nil then Up.wait.trap = os.clock() + 20; return nil end
    end
    if ok then Trap.miss = 0; return 0.5 end
    Trap.miss += 1
    if attr("Carrying") == "Trap" then Trap.back() end
    fail("trap", Trap.miss >= 3 and 1800 or 300, "ไซปู: " .. tostring(why))
    return 1
end

---------------------------------------------------------------- สวนผักบนแพ
local Veg = {}
local SEEDS, VEGBUY = Vector3.new(144, 10, 585), Vector3.new(36.6, 7.2, 543.4)
function Veg.spots() -- { เลขหลุม, ชิ้นส่วน }
    local _, plot = Home.anchor(); local out = {}
    for _, g in plot and plot:GetDescendants() or {} do
        if g.Name == "Garden" and g:FindFirstChild("Spots") then
            for _, s in g.Spots:GetChildren() do local i = tonumber(s.Name:match("%d+")); if i and s:IsA("BasePart") then table.insert(out, { i, s }) end end
            break
        end
    end
    table.sort(out, function(a, b) return a[1] < b[1] end)
    return out
end
function Veg.rate(p) -- กำไรต่อชั่วโมง
    if p.kind == "perm" then return p.qty * p.sell / p.every * 3600 end
    if p.kind == "multi" then return (p.n * p.qty * p.sell - p.seed) / (p.first + p.every * (p.n - 1)) * 3600 end
    return (p.qty * p.sell - p.seed) / p.first * 3600
end
function Veg.choose(have, skip) -- มีเมล็ดอยู่แล้วใช้ก่อน ไม่งั้นเลือกที่กำไรดีสุดที่ไม่กินเงินเกินหนึ่งในสาม
    local list = {}
    for _, p in G.Garden.PLANTS do
        local own = type(have) == "table" and (tonumber(have[p.id]) or 0) > 0
        if own or not (skip and skip[p.id]) and ((p.tier == "Common" or p.tier == "Uncommon" or p.tier == "Rare") and p.seed <= money() / 3) then table.insert(list, { p, own, Veg.rate(p) * (own and 100 or 1) }) end
    end
    table.sort(list, function(a, b) return a[3] > b[3] end)
    return list
end
function Veg.menu() -- เกมเปิดให้ซื้อเมล็ดจากเมนูได้ไหม (ไม่ต้องไปร้าน)
    local v = RS:GetAttribute(G.Garden.SEED_MENU_ATTRIBUTE or "SeedMenuOn")
    if type(v) == "boolean" then return v end
    return G.Garden.SEED_MENU == true
end
function Veg.look() -- หลุมที่สุกแล้ว, หลุมว่าง, หลุมที่ต้นแก่เก็บไม่ได้แล้ว
    local ripe, blank, old = {}, {}, {}
    for _, s in Veg.spots() do
        local st = s[2]:GetAttribute("Stage")
        if st == "Old" then table.insert(old, s) elseif st == "Stage3" then table.insert(ripe, s) elseif s[2]:GetAttribute("PlantId") == nil then table.insert(blank, s) end
    end
    return ripe, blank, old
end
function Veg.seeds(have, n) -- เตรียมเมล็ดให้ครบ n หลุม คืนรายการที่จะปลูก + เหตุผลที่ได้ไม่ครบ
    local plan, bad, miss, lost, there = {}, {}, 0, nil, false
    have = type(have) == "table" and table.clone(have) or {}
    while #plan < n and miss < 8 and X.alive do
        local c = Veg.choose(have, bad)[1]; if not c then lost = lost or "เงินไม่พอซื้อเมล็ด" break end
        local p, own = c[1], c[2]
        if own then have[p.id] = (tonumber(have[p.id]) or 1) - 1; table.insert(plan, p)
        else
            local menu = Veg.menu()
            if not menu and not there then
                local ok, why = Walk.go(SEEDS, 10, "ไปซื้อเมล็ดผัก"); if not ok then lost = "ไปร้านเมล็ดไม่ได้: " .. tostring(why) break end
                there = true
            end
            say("ซื้อเมล็ด" .. words(p.nameKey))
            local b = ask("GardenAction", menu and "MenuBuy" or "Buy", p.id, 1); task.wait(0.5)
            if b.ok then table.insert(plan, p) else bad[p.id] = true; miss += 1; lost = "ซื้อเมล็ดผักไม่ได้: " .. words(b.key, b.args) end
        end
    end
    return plan, #plan < n and lost or nil
end
function Veg.step(once)
    if not (once or Cfg.garden) or not G.Garden or held() or attr("Carrying") ~= nil or not rest("garden", 60) then return nil end
    local ripe, blank, old = Veg.look()
    if #blank > 0 and not once and not ready("seeds") then blank = {} end
    if #ripe + #blank + #old == 0 and not Veg.bag then return nil end
    local j = Walk.jump
    local function halt() return Walk.jump ~= j or not X.alive end
    local d = ask("GardenAction", "Get").data; d = type(d) == "table" and d or {}
    Mk.leave()
    local cut = 0
    for _, s in ripe do
        if halt() then return 0.3 end
        local ok = Walk.go(s[2].Position, 5, "ไปเก็บผักที่โตแล้ว"); if not ok then break end
        local r = ask("GardenAction", "Harvest", s[1]); if r.ok then cut += 1 else log("เก็บผักไม่ได้: " .. words(r.key, r.args), "bad") end
        task.wait(0.5)
        if r.ok and s[2]:GetAttribute("PlantId") == nil then table.insert(blank, s) elseif s[2]:GetAttribute("Stage") == "Old" then table.insert(old, s) end
    end
    if cut > 0 then Veg.bag = true; log("เก็บผัก " .. cut .. " หลุม", "ok") end
    for _, s in old do -- ต้นแก่แล้วไม่ออกอีก: ถอนทิ้ง จะได้ปลูกใหม่
        if halt() then return 0.3 end
        if not Walk.go(s[2].Position, 5, "ไปถอนต้นที่แก่แล้ว") then break end
        local pl = type(d.plants) == "table" and (d.plants[tostring(s[1])] or d.plants[s[1]])
        local r = again("GardenAction", "Uproot", s[1], type(pl) == "table" and pl.no or nil)
        if r.ok then table.insert(blank, s) else log("ถอนต้นแก่ไม่ได้: " .. words(r.key, r.args), "bad") end
        task.wait(0.5)
    end
    if #blank > 0 and not halt() then
        local plan, lost = Veg.seeds(d.seeds, #blank)
        for i, p in plan do
            if halt() then return 0.3 end
            local s = blank[i]
            if not Walk.go(s[2].Position, 5, "ไปปลูกผัก") then break end
            local r = again("GardenAction", "Plant", s[1], p.id); task.wait(0.4)
            log(r.ok and "ปลูก" .. words(p.nameKey) .. "แล้ว" or "ปลูกไม่ได้: " .. words(r.key, r.args), r.ok and "ok" or "bad"); if not r.ok then break end
        end
        if lost then fail("seeds", 300, lost) end -- ของในร้านเปลี่ยนทุก 5 นาที
    end
    if Veg.bag and not halt() and Walk.go(VEGBUY, 10, "เอาผักไปขาย") then
        local before = money(); local r = again("GardenAction", "SellAll"); task.wait(0.8)
        local got = math.max(money() - before, 0); St.earned += got; Veg.bag = nil
        log(r.ok and "ขายผัก ได้ ฿" .. comma(got) or "ขายผักไม่ได้: " .. words(r.key, r.args), r.ok and "money" or "bad")
    end
    return 0.5
end
function Veg.shore(m) -- เรือจอดใกล้ฝั่งอยู่: ลงไปดูสวน เก็บ ขาย ปลูก แล้วกลับขึ้นเรือ
    if not Cfg.garden or not G.Garden or held() or attr("Carrying") ~= nil or (Up.wait.garden or 0) > os.clock() then return end
    if not Home.anchor() and typeof(attr("BoatDock")) == "Vector3" then Walk.load(attr("BoatDock")); till(3, Home.anchor) end
    local ripe, blank, old = Veg.look()
    if #ripe + #old + (ready("seeds") and #blank or 0) == 0 and not Veg.bag then return end
    local a, at = Home.anchor(), Mk.near()
    if a and flat(a.Position, m.PrimaryPart.Position) < flat(at, m.PrimaryPart.Position) then at = a.Position end
    if flat(at, m.PrimaryPart.Position) > Cfg.hop + 20 then return end
    local j, deck = Walk.jump, Deck.note()
    Walk.force = true
    local fine, e = pcall(function()
        if Walk.go(at, 12, "ไปดูสวนผัก") then Veg.step(); if Walk.jump == j then Walk.go(at, 12, "กลับไปที่เรือ") end end
    end)
    Walk.force = nil
    if Walk.jump == j and X.alive then Hold.back(deck) end
    if not fine then error(e, 0) end
end

---------------------------------------------------------------- ติดคุก: ใช้บัตร > จ่ายเงิน > สะเดาะกุญแจ (ติ๊กเอง) > รอ
local Jail = {}
function Jail.pick()
    local q = ask("JailEscape", "Quote"); if not q.ok then return false, words(q.key, q.args) end
    local s = ask("JailEscape", "Start"); local aim = s.ok and type(s.data) == "table" and s.data.aim
    if type(aim) ~= "table" then return false, words(s.key, s.args) end
    say("กำลังสะเดาะกุญแจ")
    local stop = os.clock() + 90
    while X.alive and os.clock() < stop and attr("Jailed", false) == true do
        local t = workspace:GetServerTimeNow()
        local mid = table.clone(aim); mid.window = (tonumber(aim.window) or 0.15) * 0.5 -- กดตอนอยู่กลางช่อง เผื่อเน็ตหน่วง
        if t >= (tonumber(aim.t0) or 0) and G.Escape.judge(mid, t, 0) == "hit" then
            local r = ask("JailEscape", "Press"); local d = type(r.data) == "table" and r.data or {}
            if d.done then return d.done == "out", d.done == "out" and nil or "สะเดาะไม่สำเร็จ" end
            aim = type(d.next) == "table" and d.next or aim
            task.wait(0.05)
        elseif tonumber(aim.untilT) and t > aim.untilT + 2 then return false, "หมดเวลาสะเดาะ" end
        task.wait()
    end
    return attr("Jailed", false) ~= true, "หมดเวลาสะเดาะ"
end
function Jail.step()
    if Steal.on then -- โดนจับตอนขโมย: พักก่อน ยิ่งโดนบ่อยยิ่งพักนาน จะได้ไม่จ่ายค่าประกันวนไป
        Steal.on = false; Steal.caught = (Steal.caught or 0) + 1
        fail("steal", math.min(300 * Steal.caught, 1800), "โดนจับตอนขโมย พักขโมย " .. math.min(5 * Steal.caught, 30) .. " นาที", true); Up.wait.coco = Up.wait.steal
    end
    local left = tonumber(attr("JailRemaining", 0)) or 0
    say("ติดคุกอยู่ เหลือ " .. math.floor(left) .. " วิ")
    if Cfg.bail and rest("bail", 20) then
        if (tonumber(attr("CouponBail", 0)) or 0) > 0 then local r = ask("CouponUse", "Bail"); log(r.ok and "ใช้บัตรประกันตัวแล้ว" or "ใช้บัตรประกันตัวไม่ได้: " .. words(r.key, r.args), r.ok and "ok" or "bad"); if r.ok then return 3 end end
        local cost = tonumber(attr("BailCost", 0)) or 0
        if cost > 0 and left > 45 and money() >= cost * 3 then local r = ask("JailPayBail"); log(r.ok and "จ่ายค่าประกัน ฿" .. comma(cost) or "จ่ายค่าประกันไม่ได้: " .. words(r.key, r.args), r.ok and "ok" or "bad"); if r.ok then return 3 end end
    end
    if Cfg.pick and G.Escape and left > 30 and rest("pick", 60) then local ok, why = Jail.pick(); log(ok and "สะเดาะกุญแจออกมาได้" or tostring(why), ok and "ok" or "bad") return 2 end
    return 3
end

---------------------------------------------------------------- บทสอน: กด "ข้ามทั้งหมด" ของเกม
local Tut = { n = 0 }
function Tut.step() -- nil = ไม่มีบทสอน ไปฟาร์มได้เลย
    if not Cfg.tutor or attr("TutorialStory", false) ~= true or Tut.n >= 3 or not rest("tutor", 5) then return nil end
    Tut.n += 1
    say("ข้ามบทสอน")
    local function gone(sec) local stop = os.clock() + sec; while attr("TutorialStory", false) == true and os.clock() < stop do task.wait(0.1) end; return attr("TutorialStory", false) ~= true end
    local gui = LP:FindFirstChild("PlayerGui")
    local b = gui and gui:FindFirstChild("SkipAll", true) -- ปุ่มเดียวกับที่กดเอง ป้ายสอนบนจอจะหายไปด้วย
    if b and b:IsA("GuiButton") and press(b) and gone(4) then log("ข้ามบทสอนทั้งหมดแล้ว", "ok") return 0.5 end
    local r = ask("TutorialAction", "Skip", "story")
    if r.key == "TOO_FAST" then task.wait(1); r = ask("TutorialAction", "Skip", "story") end
    if r.ok then
        Tut.n = 9; Brain.tutGone = true
        log(gone(4) and "ข้ามบทสอนทั้งหมดแล้ว" or "ข้ามบทสอนแล้ว ถ้าป้ายสอนยังค้างบนจอ เข้าเกมใหม่จะหาย", "ok")
        return 0.5
    end
    if Tut.n >= 3 then log("ข้ามบทสอนไม่ได้: " .. words(r.key, r.args) .. " ไปฟาร์มต่อเลย", "bad") end
    return 0.5
end

---------------------------------------------------------------- ร้านค้า: ซื้อ/เปิดหน้าต่างร้านได้จากทุกที่
local Shop = { arm = nil, at = 0, price = {} }
Shop.YARD = Vector3.new(-312.5, 3, 399.5) -- ลุงขายเรือที่อู่เรือ
function Shop.list() -- ของที่กดซื้อได้ { ร้าน, id, ชื่อ, ราคา, มีแล้ว }
    local out, _, lv = {}, Rod.best()
    for i = 2, #G.Rods.Levels do
        local p = G.Economy.Shop and G.Economy.Shop.Rods and tonumber(G.Economy.Shop.Rods[i])
        if p then table.insert(out, { "fish_market", "rod_" .. i, words(G.Rods.Levels[i].nameKey or ("เบ็ดเลเวล " .. i)) .. " Lv" .. i, p, lv >= i }) end
    end
    local own = "," .. tostring(attr("BoatsOwned", "")):gsub("[^%d]+", ",") .. ","
    for i = 2, 3 do
        local p = G.Economy.Shop and G.Economy.Shop.Boats and tonumber(G.Economy.Shop.Boats[i])
        if p then table.insert(out, { "boat_shop", "boat_" .. i, "เรือขั้น " .. i, p, own:find("," .. i .. ",", 1, true) ~= nil }) end
    end
    local b = G.Crab and G.Crab.Bait and G.Crab.Bait.Chunk
    if b then table.insert(out, { "fish_market", "bait_chunk", "เหยื่อปู " .. b.perBag .. " ชิ้น", b.price * b.perBag, false }) end
    return out
end
function Shop.buy(it)
    local shop, id, name = it[1], it[2], it[3]
    local price = Shop.price[id] or it[4]
    if money() < price then return false, "เงินไม่พอ ต้องมี ฿" .. comma(price) end
    say("ซื้อ" .. name)
    local function try() return ask("ShopBuy", shop, id, price) end
    local r = try()
    local far = not r.ok and type(r.key) == "string" and (r.key:find("FAR") or r.key:find("RANGE"))
    local why
    if far then -- เซิร์ฟเวอร์ไม่ขายให้จากไกล: แวบไปซื้อแล้วกลับที่เดิม
        local _, _, me = char(); if not me then return false, "ตัวละครยังไม่เกิด" end
        local deck, home = Deck.note(), me.Position
        local ok, e = Walk.go(shop == "boat_shop" and Shop.YARD or (Mk.near()), 5, "ไปซื้อ" .. name)
        if ok then task.wait(0.5); r = try() else why = "ไปร้านไม่ได้: " .. tostring(e) end
        local okb, eb
        if deck then okb, eb = Deck.back(deck) else okb, eb = Walk.go(home, 4, "กลับที่เดิม") end
        if not okb then log("กลับที่เดิมไม่ได้: " .. tostring(eb), "bad") end
    end
    if r.ok then
        log("ซื้อ" .. name .. "แล้ว ฿" .. comma(price), "ok"); Shop.price[id] = nil
        if id:find("rod_", 1, true) then task.wait(1); if Brain.rod then Brain.rod = Rod.hold() or Brain.rod end end
        return true
    end
    if r.key == "SHOP_PRICE_CHANGED" and type(r.data) == "table" then -- ราคาขยับ: จำราคาใหม่ ให้ผู้เล่นตัดสินใจกดเองอีกรอบ
        for _, n in r.data.items or {} do if n.id == id and tonumber(n.price) then Shop.price[id] = tonumber(n.price); why = "ราคาเปลี่ยนเป็น ฿" .. comma(n.price) .. " กดซื้ออีกครั้งถ้ายังเอา" end end
    end
    return false, why or words(r.key, r.args)
end
function Shop.press(it) -- กดครั้งแรก = ถามยืนยัน กดซ้ำใน 4 วิ = ซื้อ
    if it[5] then log("มี" .. it[3] .. "อยู่แล้ว") return end
    if Shop.arm == it[2] and os.clock() - Shop.at < 4 then Shop.arm = nil; Brain.order("ซื้อ" .. it[3], function() return Shop.buy(it) end)
    else Shop.arm, Shop.at = it[2], os.clock() end
end
function Shop.label(it)
    local p = "฿" .. comma(Shop.price[it[2]] or it[4])
    if it[5] then return it[3] .. "  •  มีแล้ว" end
    if Shop.arm == it[2] and os.clock() - Shop.at < 4 then return "กดอีกครั้งเพื่อซื้อ " .. it[3] .. " " .. p end
    return it[3] .. "  •  " .. p .. (money() < it[4] and "  (เงินไม่พอ)" or "")
end
function Shop.open(name, page, arg) -- เปิดหน้าต่างร้านจริงของเกม
    local _, h = char()
    if h and h.SeatPart then log("ลุกขึ้นยืนก่อน เกมปิดหน้าร้านเองถ้านั่งอยู่", "bad") return end
    local ui = LP:FindFirstChild("PlayerGui"); ui = ui and ui:FindFirstChild("NS_UI"); ui = ui and ui:FindFirstChild("Open")
    if not (ui and ui:IsA("BindableFunction")) then log("หน้าต่างของเกมยังไม่พร้อม", "bad") return end
    task.spawn(function()
        local ok, yes = pcall(function() return ui:Invoke(page, arg) end)
        if not (ok and yes) then log("เปิด" .. name .. "ไม่ได้ เกมไม่มีหน้านี้แล้ว", "bad") else log("สั่งเปิด" .. name .. "แล้ว ถ้าซื้อแล้วขึ้นว่าอยู่ไกล ใช้ปุ่มซื้อด้านบน") end
    end)
end

---------------------------------------------------------------- ขับเรือไปจุดตกปลา: เหยียบคันเร่ง/หมุนพวงมาลัยแทน ไม่วาร์ปเรือ
local Boat = { used = nil, t = 0, s = 0, on = false, mine = nil, past = {}, idle = false, since = nil }
Boat.RATE = { -- เงินต่อชั่วโมงโดยประมาณ แยกตามเลเวลเบ็ด 1-5 (คิดจากราคาปลา โอกาสได้ และแรงเบ็ดในเกม)
    OpenSea = { 15607, 21631, 25895, 28585, 30844 }, Mangrove = { 18704, 25462, 30386, 33740, 36760 }, RockIsland = { 15596, 26056, 33107, 37899, 42224 },
    KohTapu = { 12602, 24704, 46551, 59226, 70077 }, DeepSea = { 13272, 25383, 54756, 76351, 106108 }, FarDeep = { 13155, 26394, 57540, 81722, 118506 },
}
Boat.NAME = { OpenSea = "ทะเลเปิด", Mangrove = "ป่าโกงกางน้ำลึก", RockIsland = "เกาะหิน", KohTapu = "เกาะตาปูน", DeepSea = "ทะเลลึก", FarDeep = "ทะเลลึกไกล" }
Boat.ORDER = { "auto", "OpenSea", "Mangrove", "RockIsland", "KohTapu", "DeepSea", "FarDeep" }
function Boat.circle(id) -- วงของเขต: ศูนย์กลาง x, z, รัศมี
    local z = G.Zones and G.Zones[id]; local a = z and z.area
    if not a then return nil end
    local mz = RS:FindFirstChild("MapZones"); local rc = mz and mz:GetAttribute(id)
    if typeof(rc) == "Rect" then return (rc.Min.X + rc.Max.X) / 2, (rc.Min.Y + rc.Max.Y) / 2, (rc.Max.X - rc.Min.X) / 2 end
    if a.circle then return a.circle.x, a.circle.z, a.circle.r end
    if a.point then
        local map = workspace:FindFirstChild("Map"); local box = map and map:FindFirstChild("Zones"); local p = box and box:FindFirstChild(a.point, true)
        if p and p:IsA("BasePart") then return p.Position.X, p.Position.Z, tonumber(a.radius) or 170 end
    end
    if id == "RockIsland" then return 230, -760, 170 elseif id == "KohTapu" then return 1490, 1050, 160 end
end
function Boat.inside(id, x, z, m) -- อยู่ในเขต id ลึกเข้ามาอย่างน้อย m ไหม
    local zn = G.Zones and G.Zones[id]; if not zn then return false end
    local a, sh = zn.area, G.Shapes
    if not a then return false end
    if a.near then
        if not sh or sh.nearDist(a.near, x, z) > a.near.d - m then return false end
        return not (zn.fishNearShore and zn.fishNearShore.near and sh.nearDist(zn.fishNearShore.near, x, z) < zn.fishNearShore.near.d + m)
    end
    if a.outsideCircle then local c = a.outsideCircle; return math.sqrt((x - c.x) ^ 2 + (z - c.z) ^ 2) > c.r + m end
    local cx, cz, r = Boat.circle(id)
    return cx ~= nil and math.sqrt((x - cx) ^ 2 + (z - cz) ^ 2) < r - m
end
function Spot.zone(x, z) -- ลายเซ็นของเขต ใช้เทียบว่าสองจุดได้ปลาชุดเดียวกันไหม
    local t = {}
    for _, id in G.Fishing.ZONE_ORDER or {} do table.insert(t, Boat.inside(id, x, z, 0) and "1" or "0") end
    return table.concat(t)
end
function Boat.at(id, x, z, m) -- เหมือน inside แต่คิดเขตที่ทับกันด้วย
    if id == "OpenSea" then
        for _, o in { "RaftHole", "Mangrove", "RockIsland", "KohTapu", "DeepSea" } do if Boat.inside(o, x, z, -m) then return false end end
        return not Boat.bad(x, z)
    end
    if id == "DeepSea" and G.Zones and G.Zones.FarDeep and Boat.inside("FarDeep", x, z, -m) then return false end
    return Boat.inside(id, x, z, m)
end
function Boat.bad(x, z) return math.sqrt((x - 1440) ^ 2 + (z + 110) ^ 2) < 380 end -- เขตห้ามจับปลา
function Boat.can(id, m) -- เรือลำนี้ตกเขตนั้นได้ไหม
    local z = G.Zones and G.Zones[id]; if not z then return false, "แมพตอนนี้ไม่มีเขตนี้" end
    local need = tonumber(z.needsBoatLevel) or 0
    local info = G.CastBoat and G.CastBoat.hullInfo and G.CastBoat.hullInfo(m)
    if need > (info and info.rank or 1) then return false, "ต้องใช้เรือขั้น " .. need end
    if z.ownerOnly and RS:GetAttribute(z.ownerOffAttr or "FarDeepOwnerOff") ~= true and G.CastBoat and G.CastBoat.ownRank and G.CastBoat.ownRank(LP) < need then return false, "ต้องเป็นเจ้าของเรือขั้น " .. need end
    return true
end
function Boat.best(m)
    local _, lv = Rod.best(); lv = math.clamp(lv, 1, 5)
    local id, top = nil, 0
    for k, v in Boat.RATE do if v[lv] > top and Boat.can(k, m) then id, top = k, v[lv] end end
    return id
end
function Boat.spot(id, p) -- จุดหมาย + ระยะที่ถือว่าถึง
    if id == "Mangrove" then return Vector3.new(-1010, 0, 700), 18 end
    if id == "OpenSea" then return Vector3.new(-700, 0, -170), 25 end
    local a = G.Zones[id].area
    if a and a.outsideCircle then -- ขอบเขตด้านเหนือที่ใกล้เรือสุด
        local c = a.outsideCircle
        local w = math.clamp(math.atan2(p.X - c.x, math.max(c.z - p.Z, 1)), -0.2, 0.2)
        return Vector3.new(c.x + math.sin(w) * (c.r + 80), 0, c.z - math.cos(w) * (c.r + 80)), 20
    end
    local cx, cz, r = Boat.circle(id)
    if cx then return Vector3.new(cx, 0, cz), r - 40 end
end
-- แผนที่คร่าว ๆ ของที่ที่เรือไม่ควรผ่าน (แผ่นดิน ป่าโกงกาง หมู่แพ เกาะ เขตห้าม)
Boat.RECT = { { -520, 380, 520, 1200, 40 }, { -800, 400, -450, 1180, 40 }, { -810, 1160, -530, 1380, 40 }, { -920, 360, -800, 590, 20 }, { -1310, 400, -1040, 650, 20 }, { -1310, 900, -890, 1180, 20 }, { -200, -75, 200, 380, 4 }, { 210, -75, 640, 380, 4 }, { -420, 220, -205, 420, 4 } }
Boat.WALL = {} -- ของแข็งที่เรือผ่านไม่ได้: หัวท่า สะพานทางเดิน 2 เส้น แพ 20 หลัง
for _, wx in { 0, 418 } do
    table.insert(Boat.WALL, { wx - 12, -60, wx + 12, 470 }); table.insert(Boat.WALL, { wx - 42, -88, wx + 42, -5 })
    for k = 0, 4 do
        local z = 40 + k * 70
        table.insert(Boat.WALL, { wx + 12, z - 24, wx + 78, z + 24 }); table.insert(Boat.WALL, { wx - 78, z - 24, wx - 12, z + 24 })
    end
end
local SOLID, NEAR, GRID = 400, 15, 10 -- ค่าผ่านของแข็ง / ค่าผ่านชิดของแข็ง / ขนาดช่องที่สแกน
Boat.seen = {} -- ช่องที่เจอของแข็งจริง = เวลาหมดอายุ
local function key_(x, z) return math.floor(x / GRID) * 100000 + math.floor(z / GRID) end
function Boat.mark(x, z, sec) local k = key_(x, z); local new = (Boat.seen[k] or 0) < os.clock(); Boat.seen[k] = os.clock() + sec; return new end
function Boat.block(x, z) -- ค่าผ่านจากของแข็งที่สแกนเจอ
    if next(Boat.seen) == nil then return 1 end
    local now = os.clock()
    if (Boat.seen[key_(x, z)] or 0) > now then return SOLID end
    for dx = -GRID, GRID, GRID do for dz = -GRID, GRID, GRID do if (Boat.seen[key_(x + dx, z + dz)] or 0) > now then return NEAR end end end
    return 1
end
function Boat.scan(p, R, rp) -- มองรอบเรือว่าตรงไหนมีของโผล่พ้นน้ำ: true = เจอของใหม่
    local y, new = G.Water.getHeight(p.X, p.Z), false
    for x = p.X - R, p.X + R, GRID do for z = p.Z - R, p.Z + R, GRID do
        local d = (x - p.X) ^ 2 + (z - p.Z) ^ 2
        if d < R * R and d > 400 then
            local cx, cz = (math.floor(x / GRID) + 0.5) * GRID, (math.floor(z / GRID) + 0.5) * GRID
            local hit = workspace:Blockcast(CFrame.new(Vector3.new(cx, y + 14, cz)), Vector3.new(GRID - 1, 1, GRID - 1), Vector3.new(0, -13, 0), rp)
            if hit then new = Boat.mark(cx, cz, 90) or new end
        end
    end end
    return new
end
function Boat.fixed(x, z) -- ค่าผ่านจากแผนที่ที่รู้อยู่แล้ว
    local c = 1
    if x > -100 and x < 520 and z > -110 and z < 490 then
        for _, q in Boat.WALL do
            local d = math.max(q[1] - x, x - q[3], q[2] - z, z - q[4])
            if d <= 0 then return SOLID elseif d < 10 then c = NEAR end
        end
    end
    for _, q in Boat.RECT do if x >= q[1] and x <= q[3] and z >= q[2] and z <= q[4] then c = math.max(c, q[5]) end end
    if Boat.bad(x, z) then c = math.max(c, 40) end
    for _, o in { { 1250, -1650, 330 }, { -820, -1000, 170 }, { "RockIsland", 110 }, { "KohTapu", 100 } } do
        local ox, oz, r = o[1], o[2], o[3]
        if type(ox) == "string" then r = o[2]; ox, oz = Boat.circle(ox) end
        if ox and (x - ox) ^ 2 + (z - oz) ^ 2 < r * r then c = math.max(c, 40) end
    end
    return c
end
function Boat.cost(x, z) return math.max(Boat.fixed(x, z), Boat.block(x, z)) end
Boat.base = {}
function Boat.plan(from, to) -- เส้นทางอ้อมแผ่นดิน สะพาน และแพ (A* บนตาราง 20 สตัด)
    local S, X0, Z0, W, D = 20, -1700, -2200, 180, 200
    local function cell(p) return math.clamp(math.floor((p.X - X0) / S), 0, W - 1) + math.clamp(math.floor((p.Z - Z0) / S), 0, D - 1) * W end
    local function mid(i) return X0 + (i % W + 0.5) * S, Z0 + (math.floor(i / W) + 0.5) * S end
    local a, b = cell(from), cell(to)
    local bx, bz = mid(b)
    local g, came, shut, cost, heap = { [a] = 0 }, {}, {}, {}, {}
    local function push(f, i)
        local n = #heap + 1; heap[n] = { f, i }
        while n > 1 do local u = n // 2; if heap[u][1] <= heap[n][1] then break end; heap[u], heap[n] = heap[n], heap[u]; n = u end
    end
    local function pop()
        local top, last = heap[1], table.remove(heap)
        if #heap > 0 then
            heap[1] = last; local n = 1
            while true do
                local k = n * 2; if k > #heap then break end
                if k < #heap and heap[k + 1][1] < heap[k][1] then k += 1 end
                if heap[n][1] <= heap[k][1] then break end
                heap[n], heap[k] = heap[k], heap[n]; n = k
            end
        end
        return top[2]
    end
    push(0, a)
    while #heap > 0 do
        local i = pop()
        if i == b then break end
        if not shut[i] then
            shut[i] = true
            local ix, iz = i % W, i // W
            for dx = -1, 1 do for dz = -1, 1 do
                local nx, nz = ix + dx, iz + dz
                if (dx ~= 0 or dz ~= 0) and nx >= 0 and nz >= 0 and nx < W and nz < D then
                    local n = nx + nz * W
                    if not shut[n] then
                        local x, z = mid(n)
                        if not cost[n] then Boat.base[n] = Boat.base[n] or Boat.fixed(x, z); cost[n] = math.max(Boat.base[n], Boat.block(x, z)) end
                        local c = g[i] + (dx ~= 0 and dz ~= 0 and 1.414 or 1) * cost[n]
                        if c < (g[n] or math.huge) then g[n] = c; came[n] = i; push(c + math.sqrt((x - bx) ^ 2 + (z - bz) ^ 2) / S, n) end
                    end
                end
            end end
        end
    end
    local pts, i = { to }, came[b]
    while i and i ~= a do local x, z = mid(i); table.insert(pts, 1, Vector3.new(x, 0, z)); i = came[i] end
    return pts
end
function Boat.toll(p, q) -- ค่าผ่านรวมของทางตรง
    local d = flat(p, q); local n = math.max(math.ceil(d / (d < 600 and 10 or 25)), 1)
    local sum = 0
    for k = 1, n do local v = p:Lerp(q, (k - 0.5) / n); sum += Boat.cost(v.X, v.Z) end
    return sum * d / n
end
function Boat.clear(p, a, b) return Boat.toll(p, b) <= Boat.toll(p, a) + Boat.toll(a, b) + 1 end -- ลัดไป b เลยไม่แพงกว่าแวะ a ก่อน
function Boat.seat() -- โมเดลเรือ + ที่คนขับ ถ้ากำลังนั่งขับอยู่
    local _, h = char(); local s = h and h.SeatPart
    if not (s and s.Name == "DriverSeat" and s:IsA("VehicleSeat")) then return nil end
    local m = s:FindFirstAncestorOfClass("Model")
    while m and m:GetAttribute("VehicleType") == nil do m = m:FindFirstAncestorOfClass("Model") end
    if m and m.PrimaryPart and m:GetAttribute("BoatLevel") ~= nil then return m, s, h end
end
function Boat.params(m)
    local ig = { m }
    for _, q in Players:GetPlayers() do if q.Character then table.insert(ig, q.Character) end end
    for _, n in { "OceanClient", "OceanTest", "FishingLines", "CrabTraps" } do local o = workspace:FindFirstChild(n); if o then table.insert(ig, o) end end
    local map = workspace:FindFirstChild("Map"); local z = map and map:FindFirstChild("Zones"); if z then table.insert(ig, z) end
    local rp = RaycastParams.new()
    rp.FilterType = Enum.RaycastFilterType.Exclude; rp.FilterDescendantsInstances = ig; rp.IgnoreWater = true; rp.RespectCanCollide = true
    return rp
end
function Boat.free(p, dir, len, rp) -- ระยะโล่งไปทางนั้น
    local y = G.Water.getHeight(p.X, p.Z) + 2.5
    local o = Vector3.new(p.X, y, p.Z)
    local hit = workspace:Blockcast(CFrame.lookAt(o, o + dir), Vector3.new(9, 4, 1), dir * len, rp)
    return hit and hit.Distance or len, hit and hit.Position
end
Boat.KEYS = { "W", "A", "S", "D", "Up", "Down", "Left", "Right" }
function Boat.pressed(t, w) -- ผู้เล่นกดขับเองจริงไหม: ดูปุ่มที่กด ไม่เดาจากค่าคันเร่ง (เกม/เซิร์ฟเวอร์เขียนค่าเก่ากลับมาได้)
    if UIS.KeyboardEnabled then
        local ok, typing = pcall(UIS.GetFocusedTextBox, UIS); if ok and typing then return nil end
        for _, k in Boat.KEYS do if UIS:IsKeyDown(Enum.KeyCode[k]) then return k end end
        return nil
    end
    if math.abs(t) <= 0.15 and math.abs(w) <= 0.15 then return nil end
    for _, q in Boat.past do if math.abs(t - q[1]) < 0.02 and math.abs(w - q[2]) < 0.02 then return nil end end -- ค่าที่เราเพิ่งใส่เอง
    return "คันบังคับ"
end
function Boat.write()
    if not Boat.on or Boat.mine then return end
    local _, s = Boat.seat(); if s then s.ThrottleFloat, s.SteerFloat = Boat.t, Boat.s end
end
on(Run.Stepped, function() -- เขียนคันเร่งหลังตัวคุมของเกม (ก่อนเกมอ่านตอน Heartbeat) กดขับเองค้าง 0.6 วิ = ยกให้คนขับ
    if not Boat.on or Boat.mine then return end
    local _, s = Boat.seat(); if not s then return end
    local now, k = os.clock(), Boat.pressed(s.ThrottleFloat, s.SteerFloat)
    if not k then Boat.idle, Boat.since = true, nil -- ปุ่มที่ค้างมาตั้งแต่เดินขึ้นเรือไม่นับ ต้องปล่อยก่อนแล้วกดใหม่
    elseif Boat.idle and now > Boat.from + 1.5 then
        Boat.since = Boat.since or now
        if now - Boat.since > 0.6 then Boat.mine = k return end
    end
    if #Boat.past >= 120 then table.remove(Boat.past, 1) end
    table.insert(Boat.past, { Boat.t, Boat.s })
    Boat.write()
end)
on(Run.Heartbeat, Boat.write) -- เผื่อเกมเขียนทับหลังจังหวะแรก
function Boat.let() -- ปล่อยคันเร่ง
    Boat.on, Boat.t, Boat.s = false, 0, 0
    local _, s = Boat.seat(); if s and not Boat.mine then s.ThrottleFloat, s.SteerFloat = 0, 0 end
end
function Boat.fuel(m, dist) -- น้ำมันพอไปไหม
    local f, cap = tonumber(m:GetAttribute("Fuel")), tonumber(m:GetAttribute("FuelCapacity"))
    if not f then return true end
    if f <= 0 then return false, "น้ำมันหมด เติมก่อน" end
    if cap and cap > 0 and G.Fuel and G.Fuel.boatFullMinutes then
        local ok, min = pcall(G.Fuel.boatFullMinutes, nil, tonumber(m:GetAttribute("BoatLevel")) or 1)
        if ok and tonumber(min) and f / cap * min * 60 < dist / 55 * 1.15 then return false, "น้ำมันเหลือไม่พอไปถึง เติมก่อน" end
    end
    return true
end
function Boat.drive(id, goal) -- (goal = {to, name, done} ขับไปพิกัดแทนเขต) ขับไปเขต id: true = ถึงแล้วและเรือหยุด, หรือ false + เหตุผล (เหตุผล nil = ผู้เล่นขับเอง)
    local m = Boat.seat(); if not m then return false, "ต้องนั่งที่คนขับเรือก่อน" end
    if not goal then local okc, whyc = Boat.can(id, m); if not okc then return false, whyc end end
    local root = m.PrimaryPart
    local to, ring
    if goal then to, ring = goal.to, goal.ring or 20 else to, ring = Boat.spot(id, root.Position) end
    if not to then return false, "หาตำแหน่งจุดตกปลาไม่เจอ" end
    local rp, scanT, revs = Boat.params(m), os.clock(), 0
    Boat.scan(root.Position, 150, rp)
    local pts = Boat.plan(root.Position, to)
    local dist, last = 0, root.Position
    for _, p in pts do dist += flat(last, p); last = p end
    if not (goal and goal.push) then local okf, whyf = Boat.fuel(m, dist); if not okf then return false, whyf end end
    local j, name = Walk.jump, goal and goal.name or Boat.NAME[id]
    local t0, i, side, sideT, turn = os.clock(), 1, 0, 0, nil
    local best, bestT, back, tries, slow = math.huge, os.clock(), 0, 0, nil
    local stop = t0 + 60 + dist / 20
    local tie, dock, loose, still = nil, nil, 0, os.clock() -- เริ่มแก้เชือกเมื่อไหร่, เวลาเทียบท่าล่าสุด, ปล่อยคันเร่งถึงเมื่อไหร่, ขยับล่าสุดเมื่อไหร่
    Boat.t, Boat.s, Boat.mine, Boat.idle, Boat.since, Boat.from, Boat.on = 0, 0, nil, false, nil, os.clock(), true
    table.clear(Boat.past)
    local fuel0, at0, gone, fuelT = tonumber(m:GetAttribute("Fuel")) or 0, root.Position, 0, os.clock()
    local function run()
        while true do
            task.wait(0.05)
            local now = os.clock()
            if not X.alive then return false, "ปิดสคริปต์แล้ว" end
            local m2 = Boat.seat(); if m2 ~= m then return false, "ลุกจากที่คนขับแล้ว" end
            if Fleet_.gas.inside() then return false, "เรือเข้าอู่อยู่" end
            if Walk.jump ~= j then return false, "สั่งหยุดแล้ว" end
            if Boat.mine then log("เห็นคุณกด " .. Boat.mine .. " ค้างไว้") return false, nil end
            if Brain.job then return false, "ไปทำตามปุ่มที่กดก่อน" end
            if attr("Jailed", false) == true or Flee.stuck() then return false, "โดนจับ" end
            if now > stop then return false, "ขับนานเกินไป" end
            local fu = tonumber(m:GetAttribute("Fuel"))
            if fu and fu <= 0 then return false, "น้ำมันหมดกลางทาง" end
            if fu and not goal and now - fuelT > 1 then -- ขาไป: วัดที่กินจริงตลอดทาง เหลือแค่พอกลับเมื่อไหร่ให้หันกลับ
                fuelT = now; gone += flat(at0, root.Position); at0 = root.Position
                local cap, shop = tonumber(m:GetAttribute("FuelCapacity")) or 0, Mk.near()
                local can = Fleet_.fleet.range(m)
                if cap > 0 and gone > 300 and fuel0 - fu > cap * 0.02 then can = math.min(can, gone / (fuel0 - fu) * fu * 0.9) end
                if shop and flat(root.Position, shop) > 250 and flat(root.Position, to) > 60 and can < flat(root.Position, shop) * Fleet_.fleet.slack() + 200 then return false, "น้ำมันเหลือแค่พอกลับ" end
            end
            if m:GetAttribute("TowedBy") ~= nil then return false, "เรือโดนลากอยู่" end
            local p, v = root.Position, root.AssemblyLinearVelocity
            local f, rt = root.CFrame.LookVector, root.CFrame.RightVector
            local speed = v.X * f.X + v.Z * f.Z
            local left = flat(p, to)
            local dk = m:GetAttribute("DockAt")
            if dk ~= dock then dock = dk; if dk ~= nil then loose = now + 0.5 end end -- เทียบท่าแล้วเกมไม่รับคันเร่งจนกว่าจะปล่อยก่อน 1 ครั้ง
            if tie and m:GetAttribute("MooredAt") == nil then stop += now - tie; tie, loose = nil, math.max(loose, now + 0.4) end
            if math.abs(speed) > 1 or Boat.t == 0 then still = now elseif now - still > 3 then still, loose = now, now + 0.5 end -- เร่งแล้วเรือนิ่ง: ปล่อยแล้วกดใหม่
            if slow or goal and goal.done and goal.done() or left <= ring and (goal or Boat.at(id, p.X, p.Z, 15)) or left <= math.min(ring, 25) then -- ถึงแล้ว เบรกจนหยุด
                slow = slow or now
                Boat.s, Boat.t = 0, speed > 5 and -1 or 0
                say("ถึง" .. name .. "แล้ว กำลังหยุดเรือ")
                if math.abs(speed) < 2 or now - slow > 12 then return true end
            elseif m:GetAttribute("MooredAt") ~= nil then -- เรือผูกเชือกอยู่: เกมแก้ให้เมื่อเห็นคนขับกดคันเร่ง (ปล่อยก่อน แล้วกดเดินหน้า/ถอยสลับกัน)
                tie = tie or now; bestT = now
                local k = now - tie
                Boat.t, Boat.s = k % 3.5 < 0.5 and 0 or k % 7 < 3.5 and 1 or -1, 0
                say("กำลังแก้เชือกเรือ")
                if k > 25 then return false, "แก้เชือกเรือไม่ออก" end
            elseif loose > now then Boat.t, Boat.s = 0, 0
            elseif m:GetAttribute("EngineOn") == false then
                Boat.t, Boat.s = 0.5, 0
                say("รอเครื่องเรือติด"); bestT = now
                if now - t0 > 20 then return false, "เครื่องเรือไม่ติด" end
            elseif back > now then Boat.t, Boat.s = -1, turn or 0.6
            else
                if now - scanT > 1.5 then scanT = now; if Boat.scan(p, 90, rp) then pts, i = Boat.plan(p, to), 1 end end
                while i < #pts and (flat(p, pts[i]) < 14 or Boat.clear(p, pts[i], pts[i + 1])) do i += 1 end
                local goal, rest = pts[i], flat(p, pts[i])
                for k = i + 1, #pts do rest += flat(pts[k - 1], pts[k]) end
                if rest < best - 8 then best, bestT, revs = rest, now, 0 end
                local d = Vector3.new(goal.X - p.X, 0, goal.Z - p.Z)
                local look = math.min(math.clamp(math.abs(speed) * 1.7 + 15, 35, 190), flat(p, goal) + 20)
                local base, pickA, pickB, pickF = math.atan2(d.Z, d.X), nil, nil, 0
                if now - sideT > 6 then side = 0 end
                for _, off in { 0, 15, 30, 50, 75, 100, 130 } do -- หาทิศโล่งที่เบี่ยงจากเป้าน้อยสุด เลี้ยวข้างไหนแล้วยึดข้างนั้นไว้ก่อน
                    for _, sg in side < 0 and { -1, 1 } or { 1, -1 } do
                        if off > 0 or sg == 1 then
                            local a = base + math.rad(off) * sg
                            local len = math.min(look, i == #pts and math.max(left - ring, 20) or look)
                            local fr = Boat.free(p, Vector3.new(math.cos(a), 0, math.sin(a)), len, rp)
                            if fr >= len - 1 then pickA = a; if off > 0 then side, sideT = sg, now end break end
                            if fr > pickF then pickF, pickB = fr, a end
                        end
                    end
                    if pickA then break end
                end
                local a = pickA or pickB or base
                local dir = Vector3.new(math.cos(a), 0, math.sin(a))
                local err = math.atan2(dir.X * rt.X + dir.Z * rt.Z, dir.X * f.X + dir.Z * f.Z)
                turn = err > 0 and -0.8 or 0.8 -- ถ้าติดแล้วต้องถอย หมุนพวงมาลัยกลับข้าง
                Boat.s = math.clamp(err * 1.8, -1, 1)
                if math.abs(Boat.s) < 0.1 then Boat.s = 0 end
                local want = math.min(120, math.max(12, math.sqrt(36 * math.max(rest - ring, 0)))) -- ใกล้ถึงแล้วค่อย ๆ ลดความเร็ว
                if math.abs(err) > 1 then want = math.min(want, 30) end
                if not pickA then want = math.min(want, 15) end
                if math.abs(err) > 0.6 and revs < 10 and Boat.free(p, f, 34, rp) < 26 and Boat.free(p, f * -1, 26, rp) > 16 then -- หัวเรือจ่ออยู่ เลี้ยวไม่พ้น: ถอยก่อน
                    revs += 1; back = now + 2.5; bestT = math.max(bestT, now - 3)
                end
                Boat.t = speed > want + 8 and -1 or speed > want and 0 or 1
                say("ขับเรือไป" .. name .. " (อีก " .. math.floor(math.max(rest - ring, 0)) .. " ม.) กด W A S D ค้างเพื่อขับเอง")
                if now - bestT > 8 then -- ไม่คืบหน้า: ถอยแล้ววางเส้นทางใหม่
                    tries += 1; if tries > 5 then return false, "เรือติด ไปต่อไม่ได้" end
                    back = now + 3 + tries; bestT = back; revs = 0
                    for _, w in { f, dir } do local fr, at = Boat.free(p, w, 40, rp); if fr < 40 then at = at or p + w * (fr + 4); Boat.mark(at.X, at.Z, 120) end end -- จำที่ชนไว้ ไม่วางเส้นเดิมซ้ำ
                    if tries >= 2 then Boat.mark(p.X + dir.X * 25, p.Z + dir.Z * 25, 60) end
                    best = math.huge; side = tries % 2 == 0 and 1 or -1; sideT = back
                    pts, i = Boat.plan(p, to), 1
                end
            end
        end
    end
    local ok, a, b = pcall(run)
    Boat.let()
    if not ok then error(a, 0) end
    return a, b
end
function Boat.rise(m) -- ลุกจากที่คนขับ ยืนบนเรือ (นั่งขับอยู่เกมไม่ให้ตกปลา)
    for n = 1, 4 do
        local _, h = char(); if not h then return false, "ตัวละครยังไม่เกิด" end
        if not h.SeatPart then break end
        local root, calm = m.PrimaryPart, os.clock() + 4
        while root and h.SeatPart and os.clock() < calm and Vector3.new(root.AssemblyLinearVelocity.X, 0, root.AssemblyLinearVelocity.Z).Magnitude > 4 do task.wait(0.05) end -- เรือยังไหล เกมไม่ให้ลง
        if n == 1 or n == 3 then h.Jump = true -- ปุ่มกระโดด = ลงจากที่นั่งแบบเดียวกับกดเอง
        elseif n == 2 then task.spawn(function() pcall(function() G.Remotes.get("VehicleControl"):FireServer("Exit") end) end) -- คำสั่งเดียวกับที่ปุ่มลงส่ง
        else h.Sit = false end
        local stop = os.clock() + 3.5 -- เกมรอเรือช้าลงก่อนให้ลงได้ถึง 3 วิ
        while h.SeatPart and os.clock() < stop do task.wait(0.05) end
    end
    task.wait(1.2)
    local _, h, r = char(); if not r then return false, "ตัวละครยังไม่เกิด" end
    if h.SeatPart then return false, "ลุกจากที่คนขับไม่ได้ ลุกเองแล้วถือเบ็ด" end
    if Deck.under() ~= m and m.PrimaryPart then
        Walk.put(r, m.PrimaryPart.CFrame:PointToWorldSpace(Deck.stand(m, h, r))); task.wait(0.6)
        if Deck.under() ~= m then return false, "ลุกแล้วไม่ได้ยืนบนเรือ ขึ้นเรือแล้วถือเบ็ดเอง" end
    end
    return true
end
function Boat.go(id) -- ขับไป + ลุก + หยิบเบ็ด
    local m = Boat.seat(); if not m then return false, "ต้องนั่งที่คนขับเรือก่อน" end
    if id == "auto" then id = Boat.best(m); if not id then return false, "ไม่เจอจุดที่เรือลำนี้ไปได้" end end
    local p = m.PrimaryPart.Position
    if not Boat.at(id, p.X, p.Z, 15) then
        log("ขับเรือไป" .. Boat.NAME[id])
        local ok, why = Boat.drive(id)
        if not ok then if why == nil then log("ขับเองแล้ว ปล่อยให้เลย อยากให้ขับต่อกด \"ขับไปจุดหมายตอนนี้\"") return true end return false, why end
        log("ถึง" .. Boat.NAME[id] .. "แล้ว", "ok")
    elseif Boat.quiet then log("อยู่ตรง" .. Boat.NAME[id] .. "แล้ว ขับเองได้เลย") return true end
    if not Cfg.fish then log("เปิด \"ตกปลา\" ไว้ ถึงแล้วจะลุกไปตกให้เอง") return true end
    local ok, why = Boat.rise(m); if not ok then return false, why end
    Brain.away, Brain.deck = nil, nil
    Brain.grab, Brain.rod = true, Rod.best()
    return true
end
function Boat.step() -- ขึ้นนั่งที่คนขับเมื่อไหร่ ขับให้ครั้งเดียวต่อการขึ้น 1 ครั้ง
    local m = Boat.seat()
    if not m then Boat.used = nil return nil end
    if not Cfg.boat or Boat.used == m then return nil end
    Boat.used = m
    if Cfg.sell and Hold.full(m) then -- ลังเต็มแล้ว: ไปขายก่อนค่อยออก
        local ok, why = Hold.trip(); if ok and Hold.free ~= m then ok, why = Hold.sit(m) end
        if not ok then Sell.fail(why) end
        if not ok or Hold.free == m then return 0.3 end
    end
    Boat.quiet = true
    local ok, why = Boat.go(Cfg.boatTo); Boat.quiet = false
    if not ok then log("ขับเรือไปจุดตกปลาไม่ได้: " .. tostring(why), "bad") end
    return 0.3
end

---------------------------------------------------------------- ลังปลาบนเรือ (ลังสีฟ้า): ใส่ให้เต็มแล้วขายทีเดียว
Hold = { off = 0, slow = 0, wait = 0 }
function Hold.mine() -- เรือของเราที่กำลังยืน/นั่งอยู่
    local m = Deck.under()
    return m and m:GetAttribute("OwnerUserId") == LP.UserId and m or nil
end
function Hold.boat(any) -- เรือของเราที่กำลังยืนอยู่ และมีลัง (any = ไม่สนสวิตช์)
    if not (Cfg.crate or any) or (tonumber(attr("PartyBoatHost", 0)) or 0) ~= 0 then return nil end
    local _, h = char(); if not h or h.SeatPart then return nil end
    local m = Hold.mine()
    if m and (m:FindFirstChild("BoatCrate") or m:FindFirstChild("BoatCrate1")) then return m end
end
-- Cfg.hop = ใกล้จุดขายแค่นี้ถึงวาร์ปขึ้นฝั่ง ไกลกว่านี้ขับเรือเข้าไปก่อน (วาร์ปไม่ผ่านเมื่อไหร่ลดลงเองแล้วจำไว้)
function Hold.far() -- อยู่บนเรือของเราและไกลจุดขาย: วาร์ปกลับไม่ได้ ต้องขับ
    local m = Hold.mine(); if not m then return nil end
    if (tonumber(m:GetAttribute("Fuel")) or 1) <= 0 and Fleet_.gas.inYard(m) then return nil end -- น้ำมันหมดแต่จอดหน้าอู่แล้ว: เดินไปขายจากตรงนี้ได้
    local at = Mk.near()
    return at and flat(m.PrimaryPart.Position, at) > Cfg.hop and m or nil
end
function Hold.water(p) -- น้ำที่เรือเข้าได้ ใกล้จุดนี้ที่สุด
    for ring = 0, 400, 10 do
        for i = 0, 23 do
            local a = i * math.pi / 12
            local x, z = p.X + math.cos(a) * ring, p.Z + math.sin(a) * ring
            if Boat.cost(x, z) < NEAR then return Vector3.new(x, 0, z) end
        end
    end
    return p
end
local function num(m, k, d) return tonumber(m:GetAttribute(k)) or d end
function Hold.dry(m) -- น้ำมันหมดหน้าอู่ และเกมยังไม่ให้เอาปลาออกจากลังตรงนี้: ใช้ถังแทนลังไปก่อนจนมีเงินเติม
    return m:GetAttribute("CrateSeaLock") == true and (tonumber(m:GetAttribute("Fuel")) or 1) <= 0 and Fleet_.gas.inYard(m)
end
function Hold.load(m) return Hold.dry(m) and 0 or num(m, "CrateFish", 0) + num(m, "CrateTiedCount", 0) end
function Hold.full(m) return num(m, "CrateFish", 0) >= num(m, "CrateCap", 8) end
function Hold.due(m) -- ต้องขายก่อนออกเรือไหม: ลังเต็ม หรือยังอยู่ใกล้ร้านทั้งที่มีปลา
    if not Cfg.sell or Hold.dry(m) then return false end
    return Hold.full(m) or Hold.load(m) > 0 and not Hold.far()
end
function Hold.room(m, kg) -- ใส่ตัวนี้เพิ่มได้ไหม (ตัวใหญ่ผูกข้างเรือแทน)
    if m:GetAttribute("CrateLifted") ~= nil then return false end
    if (kg or 0) > 30 then
        local top = num(m, "CrateTiedMaxKg", 0)
        return num(m, "CrateTiedCount", 0) < num(m, "CrateTiedMax", 1) and (top <= 0 or kg <= top)
    end
    return num(m, "CrateFish", 0) < num(m, "CrateCap", 8)
end
function Hold.put(kg) -- ปลาในมือ -> ลังเรือ
    if Hold.slow >= 3 and os.clock() > Hold.wait then Hold.slow = 0 end -- พักครบแล้วลองใหม่
    if Hold.slow >= 3 then return false end
    local m = Hold.boat((kg or 0) > 30); if not m or Hold.dry(m) or not Hold.room(m, kg) then return false end -- ตัวใหญ่ต้องผูกข้างเรือเสมอ ถืออยู่จะขับเรือไม่ได้
    local r = again("BoatCrate", "Put")
    if not r.ok then Hold.slow += 1; if Hold.slow == 3 then Hold.wait = os.clock() + 30; log("ใส่ลังบนเรือไม่ได้: " .. words(r.key, r.args) .. " ใช้ถังอย่างเดียว", "bad") end return false end
    Hold.slow = 0; till(1, function() return not held() end)
    return true
end
function Hold.fill() -- ย้ายปลาในถังไปลังจนลังเต็ม
    local m = Hold.boat(); if not m or Hold.slow >= 3 or not Hold.room(m) then return false end
    local d = ask("FishBucket", "List").data
    local j, n = Walk.jump, 0
    for _, f in type(d) == "table" and type(d.items) == "table" and d.items or {} do
        if Walk.jump ~= j or not Hold.room(m) then break end
        if f.id and not f.illegal then
            if n == 0 then empty() end
            say("ย้ายปลาจากถังไปลังบนเรือ")
            if not (again("FishBucket", "TakeOut", f.id).ok and till(1.5, held)) then break end
            if not Hold.put() then again("FishBucket", "Put") break end
            n += 1
        end
    end
    if n > 0 then log("ย้ายปลาใส่ลังบนเรือ " .. n .. " ตัว", "ok") end
    return n > 0
end
function Hold.sit(m) -- ขึ้นนั่งที่คนขับ
    local s = m:FindFirstChild("DriverSeat", true); if not s then return false, "ไม่เจอที่คนขับ" end
    local function sat() return Boat.seat() == m end
    local j, why = Walk.jump, nil
    for n = 1, 3 do -- เกมหน่วงหรือยืนห่างไป: ขยับไปข้างที่คนขับแล้วลองใหม่
        if sat() then break end
        if Walk.jump ~= j or not X.alive then return false, "สั่งหยุดแล้ว" end
        local who = s.Occupant; if who and who.Parent ~= LP.Character then return false, "มีคนนั่งที่คนขับอยู่" end
        local _, h, r = char(); if not r then return false, "ตัวละครยังไม่เกิด" end
        if n > 1 and not h.SeatPart and Deck.under() == m then Walk.put(r, s.Position + Vector3.new(0, r.Size.Y / 2 + 2, 0)); task.wait(0.4) end
        empty(); local a = ask("VehicleMount", s)
        if till(a.ok == false and 1 or 4, sat) then break end
        why = a.key and a.key ~= "BAD_REQUEST" and a.key ~= "NOT_READY" and words(a.key, a.args) or why
        task.wait(0.5)
    end
    if not sat() then return false, "ขึ้นนั่งที่คนขับไม่ได้" .. (why and " (" .. why .. ")" or "") end
    Boat.used = m -- ไม่ให้ตัวขับอัตโนมัติพาไปที่อื่น
    return true
end
function Hold.lift(m, only) -- ยกลังที่มีปลาขึ้นมา 1 ใบ
    empty()
    local why
    for _, b in m:GetChildren() do
        if b:IsA("Model") and b.Name:match("^BoatCrate%d*$") and (not only or (tonumber(b:GetAttribute("CrateIndex")) or tonumber(b.Name:match("%d+$")) or 1) == only) then
            local _, h, r = char(); if not r then return false, "ตัวละครยังไม่เกิด" end
            local p = b:GetPivot().Position
            if (p - r.Position).Magnitude > 5 then -- ต้องอยู่ใกล้ลังไม่เกิน 6 สตัด
                local at, up = m.PrimaryPart.CFrame:PointToObjectSpace(p), Deck.stand(m, h, r)
                Walk.put(r, m.PrimaryPart.CFrame:PointToWorldSpace(Vector3.new(up.X, up.Y, at.Z + (up.Z >= at.Z and 2.6 or -2.6)))); task.wait(0.4)
            end
            local q = again("BoatCrate", "Lift", tonumber(b:GetAttribute("CrateIndex")) or tonumber(b.Name:match("%d+$")) or 1)
            if q.ok and till(2, function() return attr("Carrying") == "FishCrate" end) then return true end
            why = q; if q.key == "SEA_LOCK" then break end
        end
    end
    return false, why and words(why.key, why.args) or "ไม่เจอลัง", why and why.key
end
function Hold.sail(m, to, name, done) -- นั่งอยู่แล้ว: ขับไปพิกัดนี้
    local ok, why
    for _ = 1, 4 do -- น้ำมันหมดกลางทาง: เทขวดสำรองแล้วไปต่อ
        ok, why = Boat.drive(nil, { to = to, ring = 18, name = name, done = done, push = true })
        if ok or why ~= "น้ำมันหมดกลางทาง" or not Fleet_.gas.save(m) or not Hold.sit(m) then break end
    end
    return ok, why
end
function Hold.back(deck) -- กลับไปยืนบนเรือ + วางลังคืน
    Brain.away, Brain.deck = nil, nil
    local back, no = Deck.back(deck)
    if not back then back, no = Fleet_.fleet.board(); if back then back, no = Boat.rise(Boat.seat()) end end -- ยืนบนเรือไม่ติด: ขึ้นที่คนขับแทน
    if back and not Fleet_.fleet.unload() then log("วางลังคืนเรือไม่ได้", "bad") end
    return back, no
end
function Hold.home(m) -- ขับเรือเข้าไปใกล้จุดขาย (เกมให้เอาปลาออกจากเรือได้แถวแพ/ร้านปลาเท่านั้น)
    local function locked() return m:GetAttribute("CrateSeaLock") == true end
    local at = Mk.near()
    local gas, ok, why = Fleet_.gas, true, nil
    if num(m, "Fuel", 1) <= 0 and flat(m.PrimaryPart.Position, at) > Cfg.hop and not gas.save(m) and flat(m.PrimaryPart.Position, at) > Cfg.hop then return false, "น้ำมันหมดกลางทะเล ไม่มีขวดสำรอง และเรียกเรือลากไม่ได้ กดเรียกเองในเกม" end
    if num(m, "Fuel", 1) <= 0 and not locked() then return true end -- เรือลากมาส่งใกล้ร้านแล้ว ขายได้เลย ค่อยเติม
    if Boat.seat() ~= m then ok, why = Hold.sit(m); if not ok then return false, why end end
    log("ขับเรือกลับไปใกล้จุดขาย")
    local function go(...) ok, why = Hold.sail(m, ...) return ok end
    local function near() return flat(m.PrimaryPart.Position, at) <= Cfg.hop end
    if not go(Hold.water(at), "ใกล้จุดขาย", nil) then
        if why == nil then return false, "ขับเองแล้ว" end
        if near() and Walk.jump == Hold.j then ok = true end -- ติดของแถวท่า แต่ใกล้พอวาร์ปแล้ว
    end
    if ok and locked() then -- ตรงนี้ยังเอาปลาออกไม่ได้: ไปจอดข้างแพเรา
        local a = Home.anchor()
        if a then go(Hold.water(a.Position), "แพของเรา", function() return not locked() end); if why == nil and not ok then return false, "ขับเองแล้ว" end; ok = ok or not locked() end
    end
    local e = why
    if Boat.seat() then local up, no = Boat.rise(m); if not up then return false, no end end
    if not ok then return false, e end
    return true
end
function Hold.sell(m) -- จอดใกล้จุดขายแล้ว: ขายลัง ถัง ตัวที่ผูก แล้วกลับขึ้นเรือ
    local deck = Deck.note() or { m = m, name = m.Name, owner = LP.UserId, at = m.PrimaryPart.Position }
    local function halt() return Walk.jump ~= Hold.j or not X.alive end
    local function trip()
        local ok, why, none = Sell.trip(); if halt() then return false, "สั่งหยุดแล้ว" end
        ok = ok or none -- ในมือเหลือแต่ของที่ป้าไม่รับ: เอากลับเรือ ไม่ยืนค้าง
        if ok and Cfg.rod and attr("Carrying") == nil then Up.rod(); if halt() then return false, "สั่งหยุดแล้ว" end end -- ถึงร้านแล้ว เงินพอก็ซื้อเบ็ดเลย
        local back, no = Hold.back(deck)
        m = Hold.mine() or m
        if not ok then return false, why end
        return back, no
    end
    local n = 0
    while not Hold.dry(m) and num(m, "CrateFish", 0) > 0 and n < 6 and not halt() do
        local had = num(m, "CrateFish", 0)
        local ok, why, key = Hold.lift(m); if not ok then return false, why, key end
        n += 1; say("เอาลังไปขาย")
        ok, why = trip(); if not ok then return false, why end
        if num(m, "CrateFish", 0) >= had then return false, "ลังกลับมาเท่าเดิม ยังไม่ได้ขาย" end
    end
    if Sell.any() and not halt() then local ok, why = trip(); if not ok then return false, why end end
    n = 0
    while not Hold.dry(m) and num(m, "CrateTiedCount", 0) > 0 and n < 12 and not halt() do
        empty()
        local q = again("BoatCrate", "Untie"); if not (q.ok and till(2, held)) then return false, words(q.key, q.args), q.key end
        n += 1
        local ok, why = trip(); if not ok then return false, why end
    end
    return true
end
function Hold.trip() -- อยู่บนเรือ: ขับเข้าไปใกล้จุดขาย วาร์ปไปขายทุกอย่าง แล้วขับกลับมาตกที่เดิม
    local m = Hold.mine(); if not m then return false, "ต้องอยู่บนเรือของเราก่อน" end
    if Hold.load(m) == 0 and not Sell.any() then return false, "ยังไม่มีปลาให้ขาย" end
    local from, rod, drove = m.PrimaryPart.Position, Brain.rod, false
    Hold.j = Walk.jump
    local function halt() return Walk.jump ~= Hold.j or not X.alive end
    local function mine() Hold.free = m; log("ขับเองแล้ว ปล่อยให้เลย ปล่อยปุ่ม 10 วิหรือลุกแล้วจะทำต่อให้") return true end
    local ok, why, key = true, nil, nil
    local function sale()
    ok, why, key = true, nil, nil
    if Hold.load(m) == 0 and not Sell.any() then return end -- ลงกระชังหมดแล้ว
    for try = 1, 3 do
    if Hold.far() or m:GetAttribute("CrateSeaLock") == true and Hold.load(m) > 0 then drove = true; ok, why = Hold.home(m) end
    if halt() or why == "ขับเองแล้ว" then return end
    local gap = flat(m.PrimaryPart.Position, (Mk.near()))
    if ok then
        local _, h = char(); if h and h.SeatPart then ok, why = Boat.rise(m) end
        if ok then
            Walk.force = true
            local fine, a, b, c = pcall(Hold.sell, m)
            Walk.force = nil
            if not fine then error(a, 0) end
            ok, why, key = a, b, c
        end
    end
    m = Hold.mine() or m
    if ok or halt() or gap <= 40 or not (tostring(why):find("ดึงตัวกลับ") or tostring(why):find("ไม่เจอพื้น") or tostring(why):find("ลอยไปไม่ถึง") or tostring(why):find(words("TOO_FAR"), 1, true)) then break end
    Cfg.hop = math.clamp(math.floor(gap * 0.75), 35, Cfg.hop); save() -- วาร์ปไกลขนาดนี้ไม่ผ่าน: ขับเข้าไปใกล้กว่าเดิมแล้วลองใหม่
    log("วาร์ปจากเรือ " .. math.floor(gap) .. " ม. ไม่ผ่าน จะขับเข้าใกล้กว่านี้ (" .. Cfg.hop .. " ม.)", "bad")
    ok, why, key = true, nil, nil
    end
    end
    local function cage(late) -- แวะกระชังหลังบ้าน: เอาตัวดีลงไปขุน เอาตัวที่โตแล้วออกมา (true = ผู้เล่นขับเอง)
        local fine, n, no, sailed = pcall(Cage.dock, m, late)
        Walk.force = nil; m = Hold.mine() or m
        if not fine then log("แวะกระชังพลาด: " .. trim(n), "bad"); Cage.off = os.clock() + 30 return false, 0 end
        drove = drove or sailed
        return no == "ขับเองแล้ว", n
    end
    local me = cage(); if me then return mine() end
    if halt() then return false, "สั่งหยุดแล้ว" end
    sale()
    if halt() then return false, "สั่งหยุดแล้ว" end
    if why == "ขับเองแล้ว" then return mine() end
    m = Hold.mine() or m
    if ok then -- ลังว่างแล้ว: ตัวที่โตแล้วแต่รอบแรกไม่มีที่ใส่ เอาออกมาขายต่อ
        local me, n = cage(true); if me then return mine() end
        if halt() then return false, "สั่งหยุดแล้ว" end
        if n > 0 then sale(); if halt() then return false, "สั่งหยุดแล้ว" end; if why == "ขับเองแล้ว" then return mine() end end
        m = Hold.mine() or m
        if ok and Hold.mine() then Veg.shore(m); if halt() then return false, "สั่งหยุดแล้ว" end; m = Hold.mine() or m end
    end
    Cage.last = os.clock()
    if drove and ok and Hold.mine() and not Fleet_.fleet.on() then -- กลับไปจุดเดิม
        local far = flat(m.PrimaryPart.Position, from) * 2.6
        local fed, dry = Fleet_.fleet.enough(m, far); if halt() then return false, "สั่งหยุดแล้ว" end
        if not fed then log("เติมน้ำมันไม่ได้: " .. tostring(dry), "bad") end
        local up, no
        if not fed and Fleet_.fleet.range(m) < far then no = "น้ำมันไม่พอไปกลับ ตกแถวนี้ก่อน" else up, no = Hold.sit(m) end
        if up then
            up, no = Boat.drive(nil, { to = from, ring = 25, name = "กลับจุดตกปลาเดิม" })
            if not up and no == nil then return mine() end
            if Boat.seat() then local a, b = Boat.rise(m); if not a then up, no = a, b end end
        end
        if not up then log("ขับกลับจุดเดิมไม่ได้: " .. tostring(no), "bad") end
    end
    if halt() then return false, "สั่งหยุดแล้ว" end
    if Cfg.fish then Brain.away, Brain.deck, Brain.grab, Brain.rod = nil, nil, true, rod end
    return ok, why, key
end
function Cage.cargo() -- ปลาทุกตัวที่อยู่กับเรือ: ลัง ตัวที่ผูก ถัง
    local out, box = {}, {}
    local d = ask("StoreView", "Boat").data; d = type(d) == "table" and d or {}
    for i, c in type(d.crates) == "table" and d.crates or {} do
        box[i] = { n = #c, cap = tonumber(type(d.caps) == "table" and d.caps[i] or d.per) or 8 }
        for _, f in c do f.src, f.box = "crate", i; table.insert(out, f) end
    end
    for _, f in type(d.tied) == "table" and d.tied or {} do if f.mine ~= false then f.src = "tied"; table.insert(out, f) end end
    d = ask("FishBucket", "List").data
    for _, f in type(d) == "table" and type(d.items) == "table" and d.items or {} do f.src = "bucket"; table.insert(out, f) end
    return out, box
end
function Cage.fuel(m, at) -- น้ำมันพอแวะแพแล้วไปร้านต่อไหม
    return Fleet_.fleet.range(m) >= (flat(m.PrimaryPart.Position, at) + flat(at, (Mk.near()))) * 1.5 + 2200 -- + ช่วงเข้าจอด/ออกจากท่าที่กินน้ำมันแต่ไม่ได้ระยะ
end
function Cage.swap(i, ins, outs) -- แบกลังเรืออยู่ริมกระชัง i: เอา ins ลง เอา outs ขึ้นลัง คืนจำนวนลง, ขึ้น
    if #ins + #outs == 0 then return 0, 0 end
    local why
    if not Cage.noswap then
        local r = again("CrateSwap", "Do", i, ins, outs)
        if r.ok then Cage.swapbad = 0 return #ins, #outs end
        why = words(r.key, r.args); Cage.swapbad = (Cage.swapbad or 0) + 1; Cage.noswap = Cage.swapbad >= 3
    end
    if #ins == 0 then return 0, 0, why end
    local n0 = Sell.load() or 0 -- สลับทีละตัวไม่ได้: เททั้งลังลงกระชังแบบกดปุ่มในเกม
    if not till(1.5, function() return attr("CrateActTarget") == "pour_cage" end) then return 0, 0, why or "กระชังไม่รับปลา" end
    local r = again("CrateAct"); if not r.ok then return 0, 0, words(r.key, r.args) end
    till(1.5, function() return (Sell.load() or 0) < n0 end)
    return type(r.args) == "table" and tonumber(r.args.count) or n0 - (Sell.load() or 0), 0
end
function Cage.cost(m, at, late, items) -- แวะแพรอบนี้เสียเงินไปเท่าไหร่: เวลาที่อ้อม x รายได้ต่อวินาทีของการตกปกติ + ค่าน้ำมัน
    local p, shop, load = m.PrimaryPart.Position, (Mk.near()), 0
    for _, f in items or {} do load += tonumber(f.price) or 0 end
    if not late and load > 0 then -- วัดจากรอบตกจริง (ไม่ใช้ยอดรวม: ยิ่งแวะยอดยิ่งตก จะหลงว่าคุ้ม)
        local now = load / math.max(os.clock() - (Cage.last or St.t0) + 60, 120)
        Cage.rate = Cage.rate and Cage.rate * 0.7 + now * 0.3 or now
    end
    local more = late and flat(p, at) * 2 or math.max(flat(p, at) + flat(at, shop) - flat(p, shop), 0) -- ทางที่ขับเพิ่ม
    return (more / 25 + 45) * (Cage.rate or 0) + more * 0.12
end
function Cage.dock(m, late) -- อยู่บนเรือ: คุ้มก็ขับไปหลังบ้าน เอาตัวดีลงกระชัง เอาตัวที่โตแล้วขึ้นมาขาย | คืนจำนวนที่ได้มาขาย, เหตุผล, ขับไปหรือเปล่า
    if not Cage.ok() or (tonumber(attr("PartyBoatHost", 0)) or 0) ~= 0 then return 0 end
    Cage.from = Cage.from or os.clock() - 300
    local v = Cage.look(); if not v then return 0 end
    v.j = Walk.jump
    local pick, sum, items, box = {}, 0, Cage.cargo()
    if not late then
        pick, sum = Cage.choose(v, items, true)
    end
    local a = Home.anchor(); local dock = attr("BoatDock")
    local at = a and a.Position or Cage.home or typeof(dock) == "Vector3" and dock or nil; if not at then return 0 end
    local cost = math.max(60, Cage.cost(m, at, late, items) * 0.7); if Cfg.cageAll then cost = 60 end
    if #pick > 0 and sum < cost * (#v.ready + #v.big > 0 and 1 or 2) then pick = {}; for _, q in v.ready do q.out = nil end end -- กำไรจากการขุนไม่คุ้มเวลาแวะ ขายสดดีกว่า (ยังไม่มีตัวโตให้เก็บกลับ = ต้องมาอีกรอบ คิดสองเที่ยว)
    local ripe, worth = #v.ready + #v.big, 0
    for _, l in { v.ready, v.big } do for _, q in l do worth += Cage.worth(q.f) end end
    if #pick == 0 and worth < cost * 2 then return 0 end
    local crated, hand, tied = {}, {}, {}
    for _, x in pick do table.insert(x.f.src == "crate" and crated or x.f.src == "tied" and tied or hand, x) end
    for k, b in box do -- ที่ว่างในลังที่จะยกไป: ใส่ตัวที่โตแล้วเพิ่มจนเต็ม
        local n, go = b.n, b.n > 0 and #crated == 0
        for _, x in crated do if x.f.box == k then n -= 1; go = true end end
        for _, q in v.ready do if q.out == k then n += 1 end end
        if go then for _, q in v.ready do if n < b.cap and not q.out then q.out = k; n += 1; b.lift = true end end end
        for _, x in crated do if x.f.box == k then b.lift = true end end
    end
    local bag = (tonumber(attr("BucketCap", 6)) or 6) - (tonumber(attr("BucketCount", 0)) or 0) + #hand
    local lifts, left = false, 0
    for _, b in box do lifts = lifts or b.lift == true end
    for _, q in v.ready do if not q.out then left += 1 end end
    if #pick == 0 and not lifts and (left == 0 or bag <= 0) and #v.big == 0 then return 0 end -- ไม่มีที่ใส่เลย ไปขายก่อน
    local function halt() return Walk.jump ~= v.j or not X.alive end
    local function near() return flat(m.PrimaryPart.Position, at) <= Cfg.hop and m:GetAttribute("CrateSeaLock") ~= true end
    local sailed = false
    if not near() then
        if not Cage.fuel(m, at) then -- น้ำมันไม่พอแวะ: จอดใกล้ปั๊มอยู่ก็เติมก่อน ไม่งั้นไปขายเลย
            if not late or Fleet_.gas.share(m) > Cfg.fuelAt or not Fleet_.gas.fill(m) or halt() then return 0 end
            m = Hold.mine() or m; if not Cage.fuel(m, at) then return 0 end
        end
        local ok, why = true, nil
        if Boat.seat() ~= m then ok, why = Hold.sit(m) end
        if ok then
            sailed = true
            log("ขับเรือไปหลังบ้าน" .. (#pick > 0 and " เอาปลาดี " .. #pick .. " ตัวลงกระชัง" or " เอาปลาที่โตแล้วไปขาย"))
            ok, why = Hold.sail(m, Hold.water(at), "แพของเรา", nil)
        end
        if halt() then return 0, "สั่งหยุดแล้ว", sailed end
        if not ok and why == nil then return 0, "ขับเองแล้ว", sailed end
        if not near() then Cage.fail(why or "จอดใกล้แพไม่ได้") return 0, why, sailed end
    end
    if Boat.seat() then local ok, why = Boat.rise(m); if not ok then Cage.fail(why) return 0, why, sailed end end
    if ripe > 0 then log("ปลาในกระชังโตครบเวลาแล้ว " .. ripe .. " ตัว", "ok") end
    empty()
    local deck, put, got, why = Deck.note() or { m = m, name = m.Name, owner = LP.UserId, at = m.PrimaryPart.Position }, 0, 0, nil
    local function stand(i) Walk.force = true; local ok, e = Cage.stand(i); Walk.force = nil; why = not ok and e or why; return ok end
    local function back() Cage.at = nil; if halt() then return false end; local ok, e = Hold.back(deck); why = not ok and e or why; return ok end
    Cage.at = nil
    -- 1) ลัง: ยกไปริมกระชัง สลับตัวดีลง ตัวโตขึ้น แล้วยกกลับเรือ
    for k, b in box do
        if b.lift and not halt() then
            local ok, e = Hold.lift(m, k); if not ok then why = e break end
            local n = b.n
            for round = 1, 2 do -- รอบ 2 = ตัวที่โตแล้วซึ่งรอบแรกลังยังไม่มีที่ใส่
                for i = 1, #v.st.cages do
                    local ins, outs, mine = {}, {}, {}
                    for _, x in crated do if round == 1 and x.f.box == k and x.i == i then table.insert(ins, x.f.id) end end
                    for _, q in v.ready do if q.out == k and q.i == i and not q.gone and n - #ins + #outs < b.cap then table.insert(outs, q.f.id); table.insert(mine, q) end end
                    if #ins + #outs > 0 then
                        if halt() or not stand(i) then break end
                        say("สลับปลาในกระชังช่อง " .. i)
                        local p, g, no = Cage.swap(i, ins, outs); put += p; got += g; n += g - p; why = no or why
                        if g > 0 then for _, q in mine do q.gone = true end end
                    end
                end
            end
            for _, q in v.ready do if not q.gone then q.out = nil end end -- สลับไม่ได้: หยิบใส่ถังทีหลัง
            if not back() then break end
        end
    end
    -- 2) ถัง: ตัวดีลงกระชัง แล้วหยิบตัวที่โตแล้วใส่ถังแทน
    local rest_ = {}
    for _, q in v.ready do if not q.out then table.insert(rest_, q) end end
    if (#hand > 0 or #rest_ > 0 and bag > 0) and not halt() then
        Walk.force = true
        if #hand > 0 then local n, e = Cage.put(v, hand, #hand == (tonumber(attr("BucketCount", 0)) or 0)); put += n; why = e or why end
        Walk.force = nil
        for _, q in rest_ do
            if halt() or held() or Sell.full() or not stand(q.i) then break end
            say("หยิบปลาที่โตแล้วใส่ถัง"); empty()
            local r = again("TakeOutFish", q.f.id); if not (r.ok and till(1.5, held)) then why = words(r.key, r.args) break end
            got += 1; if not again("FishBucket", "Put").ok then break end
            till(1, function() return not held() end)
        end
        back()
    end
    -- 3) ตัวใหญ่ที่ผูกข้างเรือ: อุ้มไปลงทีละตัว
    for _, x in tied do
        if halt() or held() then break end
        local r = again("StoreView", "BoatTake", x.f.id); if not (r.ok and till(1.5, held)) then why = words(r.key, r.args) break end
        if stand(x.i) then r = again("PlaceHeldFish", x.i); if r.ok then put += 1; till(1.5, function() return not held() end) else why = words(r.key, r.args) end end
        if not back() then break end
        if held() then Hold.put(tonumber(x.f.weightKg)) break end
    end
    -- 4) ตัวใหญ่ที่โตแล้ว: อุ้มกลับมาผูกข้างเรือ
    for _, q in v.big do
        if halt() or held() or num(m, "CrateTiedCount", 0) >= num(m, "CrateTiedMax", 1) or not stand(q.i) then break end
        empty(); local r = again("TakeOutFish", q.f.id); if not (r.ok and till(1.5, held)) then back() break end
        if not back() then break end
        got += 1; if not Hold.put(tonumber(q.f.weightKg)) then break end -- ค้างมือ: ขายให้ตอนถึงร้าน
    end
    if halt() then return got, "สั่งหยุดแล้ว", sailed end
    if put > 0 then log("เอาปลาดีลงกระชัง " .. put .. " ตัว รอโตแล้วค่อยขาย", "ok") end
    if got > 0 then log("เอาปลาที่โตแล้วขึ้นเรือ " .. got .. " ตัว จะเอาไปขาย", "ok") end
    if put + got == 0 then Cage.fail(why) else Cage.bad = 0; Cage.look() end
    return got, nil, sailed
end
function Hold.any() if Hold.mine() then return Hold.trip() end return Sell.trip() end -- ปุ่มขาย: อยู่บนเรือก็ขับไปให้

---------------------------------------------------------------- วนเรือ: เรียก/หาเรือ -> เติมน้ำมัน -> ขับไปจุดดีสุด -> ตก -> กลับมาขาย
local Gas = { off = 0 }
local Fleet = { off = 0, call = 0, bad = 0, told = nil }
local HOSE = 60 -- สายปั๊มยาวจริง 72 เผื่อไว้
local function press_(p) -- กดปุ่ม E/F ลอยของเกม
    if fireproximityprompt and pcall(fireproximityprompt, p) then return true end
    return (pcall(function() p:InputHoldBegin(); task.wait((tonumber(p.HoldDuration) or 0) + 0.15); p:InputHoldEnd() end))
end
local function spot_(p) local q = p.Parent; return q and (q:IsA("Attachment") and q.WorldPosition or q:IsA("BasePart") and q.Position) or nil end
function Fleet.level() return tonumber(attr("BoatLevel", 0)) or 0 end
function Fleet.top() -- เรือขั้นสูงสุด (1-3) ที่เรามี
    local top = 1
    for n in tostring(attr("BoatsOwned", "")):gmatch("%d+") do n = tonumber(n); if n <= 3 and n > top then top = n end end
    return top
end
function Fleet.want()
    if not (Cfg.loop and Cfg.fish and Cfg.sell) then return false end
    return tostring(attr("BoatsOwned", "")):match("%d") ~= nil and (tonumber(attr("PartyBoatHost", 0)) or 0) == 0 and attr("PoliceOnDuty") ~= true
end
function Fleet.on() return os.clock() >= Fleet.off and Fleet.want() end
function Fleet.find() -- เรือของเราที่เรียกออกมาแล้ว + พิกัด (ไกลจนยังไม่โหลดก็รู้พิกัดจาก MapPos)
    local box = workspace:FindFirstChild("Vehicles")
    for _, m in box and box:GetChildren() or {} do
        if m:GetAttribute("OwnerUserId") == LP.UserId and m:GetAttribute("BoatLevel") ~= nil and m:GetAttribute("Sunk") == nil then
            local p, at = m.PrimaryPart, m:GetAttribute("MapPos")
            local pos = p and p.Position or typeof(at) == "Vector2" and Vector3.new(at.X, 3, at.Y) or nil
            if pos then Fleet.seen = pos return m, pos end
        end
    end
end
function Fleet.board() -- วาร์ปไปขึ้นเรือ (นั่งที่คนขับ = เซิร์ฟเวอร์ยืนยันตำแหน่งให้ และลังในมือกลับเข้าเรือเอง)
    local j, why = Walk.jump, "ไม่เจอเรือ"
    for _ = 1, 3 do
        if Walk.jump ~= j or not X.alive then return false, "สั่งหยุดแล้ว" end
        local m, pos = Fleet.find(); if not m then return false, why end
        say("วาร์ปไปที่เรือ"); Walk.load(pos)
        till(6, function() m = Fleet.find(); return m ~= nil and m.PrimaryPart ~= nil end)
        if not m or not m.PrimaryPart then why = "เรือยังโหลดไม่ขึ้น"
        else
            local _, h, r = char(); if not r then return false, "ตัวละครยังไม่เกิด" end
            if h.Sit then h.Sit = false; task.wait(0.4) end
            Walk.close(m.PrimaryPart.Position)
            _, h, r = char(); if not r then return false, "ตัวละครยังไม่เกิด" end
            if Walk.jump ~= j then return false, "สั่งหยุดแล้ว" end
            local far = Deck.under() ~= m and flat(r.Position, m.PrimaryPart.Position) or 0
            Walk.put(r, m.PrimaryPart.CFrame:PointToWorldSpace(Deck.stand(m, h, r))); task.wait(0.5)
            local ok; ok, why = Hold.sit(m); if ok then return true end
            _, _, r = char()
            if r and far > 30 and flat(r.Position, m.PrimaryPart.Position) > 25 then Walk.sea, Walk.len, Walk.at = nil, far, m.PrimaryPart.Position; Walk.pulled() end -- โดนดึงกลับ: รอบหน้าเข้าไปทีละช่วง
        end
        task.wait(1)
    end
    return false, why
end
function Fleet.unload() -- ลังค้างในมือ: วางคืนเรือ
    if attr("Carrying") ~= "FishCrate" then return true end
    local function free() return attr("Carrying") ~= "FishCrate" end
    if Hold.mine() then ask("CrateAct"); if till(1.2, free) then return true end end
    if Fleet.find() and Fleet.board() then
        till(1.5, free); local m = Boat.seat(); if m then Boat.rise(m) end
        if free() then return true end
    end
    again("PutDown"); return till(1.5, free)
end
function Fleet.post() -- เสาเรียกเรือที่แพเรา
    local a, plot = Home.anchor()
    if not a and typeof(attr("BoatDock")) == "Vector3" then Walk.load(attr("BoatDock")); till(4, function() a, plot = Home.anchor(); return a ~= nil end) end
    local post, at
    till(4, function() post = plot and plot:FindFirstChild("VehiclePost_PlayerBoat", true); at = post and post:FindFirstChild("PromptAt", true); return at ~= nil end)
    if at then return at.WorldPosition end
    return post and post:GetPivot().Position or a and a.Position or nil
end
function Fleet.hire(at) -- เรืออยู่ไกล: จ้างลุงลากมาที่แพ (เงินในเกม) แล้วรอจนมาถึง | ต้องยืนข้างเสาเรียกเรือ
    local function st() return tostring(attr("BoatCallState", "")) end
    local j, had = Walk.jump, money()
    if not st():find("TOW_COMING") then
        local cost = tonumber(attr("BoatTowPrice", 0)) or 0
        if os.clock() < (Fleet.hireAt or 0) then return false, "เพิ่งจ้างลุงลากเรือไป รอก่อน" end
        if cost > had then return false, "เรืออยู่ไกล เงินไม่พอจ้างลุงลาก (฿" .. comma(cost) .. ")" end
        local box = RS:FindFirstChild("VehicleRemotes"); local call = box and box:FindFirstChild("CallVehicle")
        if not call then return false, "ไม่เจอคำสั่งเรียกเรือ" end
        empty(); say("จ้างลุงลากเรือกลับมา")
        local res; task.spawn(function() local fine, a = pcall(call.InvokeServer, call, "Boat", { tow = true }); res = fine and type(a) == "table" and a or {} end)
        till(6, function() return st():find("TOW_COMING") ~= nil or res ~= nil and res.ok == false end)
        if res and res.ok == false then Fleet.hireAt = os.clock() + 15 return false, "จ้างลุงไม่ได้: " .. words(res.key, res.args) end
        if not st():find("TOW_COMING") and not (res and res.ok) and money() >= had then Fleet.hireAt = os.clock() + 15 return false, "จ้างลุงแล้วเกมไม่ตอบ" end
        Fleet.hireAt = os.clock() + 240
        log("เรืออยู่ไกล จ้างลุงลากกลับมาให้แล้ว" .. (cost > 0 and " (฿" .. comma(cost) .. ")" or " (ฟรี)"), "ok")
    end
    local stop, came, m, pos = os.clock() + 180, false, nil, nil
    while os.clock() < stop and X.alive do
        if Walk.jump ~= j then return false, "สั่งหยุดแล้ว" end
        m, pos = Fleet.find(); local s = st()
        if s:find("TOW_COMING") then came = true
        elseif came and s:find("TOW_OFFER") then Fleet.hireAt = os.clock() + 15 return false, "ลุงยกเลิกลากเรือ" end
        if m and not s:find("TOW") and (came or flat(pos, at) < 140) then Fleet.there = nil; task.wait(1.5) return true end
        say("รอลุงลากเรือมาส่งที่แพ"); task.wait(0.5)
    end
    Fleet.hireAt = os.clock() + 15
    return false, "ลุงยังลากเรือมาไม่ถึง"
end
function Fleet.spawn() -- ยังไม่มีเรือ: วาร์ปไปเสาเรียกเรือแล้วเรียก
    if os.clock() < Fleet.call then return false, "รอเรียกเรือรอบใหม่" end
    local at = Fleet.post(); if not at then return false, "ไม่เจอเสาเรียกเรือที่แพ" end
    local ok, why = Walk.go(at, 6, "ไปเรียกเรือที่แพ"); if not ok then return false, why end
    empty(); task.wait(0.4)
    local st = tostring(attr("BoatCallState", ""))
    if st:find("TOW") then return Fleet.hire(at) end
    local box = RS:FindFirstChild("VehicleRemotes"); local call = box and box:FindFirstChild("CallVehicle")
    if not call then return false, "ไม่เจอคำสั่งเรียกเรือ" end
    say("กำลังเรียกเรือ")
    local r; task.spawn(function() local fine, a = pcall(call.InvokeServer, call, "Boat", { level = math.max(Fleet.level(), Fleet.top()) }); r = fine and a or {} end)
    if till(8, Fleet.find) then log("เรียกเรือออกมาแล้ว", "ok"); task.wait(1) return true end
    Fleet.call = os.clock() + 15
    st = tostring(attr("BoatCallState", ""))
    local key = type(r) == "table" and r.key or st ~= "" and st or nil
    return false, key and words(key, type(r) == "table" and r.args or nil) or "เกมไม่ตอบ"
end
function Fleet.swap(m) -- มีเรือขั้นดีกว่าลำที่ใช้อยู่: ไปเรียกลำนั้นที่แพ (true = ได้ลำใหม่แล้ว)
    local lv, top = tonumber(m:GetAttribute("BoatLevel")) or 1, Fleet.top()
    if lv > 3 or top <= lv or os.clock() < (Fleet.swapAt or 0) or Hold.load(m) > 0 or Hold.far() then return false end
    Fleet.swapAt = os.clock() + 30
    local at = Fleet.post(); if not at then return false end
    log("มีเรือขั้น " .. top .. " แล้ว ไปเรียกมาใช้แทน")
    if Boat.seat() then local up = Boat.rise(m); if not up then return false end end
    local j = Walk.jump
    Walk.force = true; local ok, why = Walk.go(at, 6, "ไปเรียกเรือขั้น " .. top); Walk.force = nil
    local function got() local b = Fleet.find(); return b ~= nil and tonumber(b:GetAttribute("BoatLevel")) == top end
    if ok and Walk.jump == j then
        local box = RS:FindFirstChild("VehicleRemotes"); local call = box and box:FindFirstChild("CallVehicle")
        if call and not tostring(attr("BoatCallState", "")):find("TOW_OFFER") then
            empty(); say("กำลังเรียกเรือขั้น " .. top)
            task.spawn(function() pcall(call.InvokeServer, call, "Boat", { level = top }) end)
            ok = till(8, got); why = "เกมไม่ให้เรียก"
        else ok, why = false, "เรียกเรือตอนนี้ไม่ได้" end
    end
    if ok then Fleet.there, Fleet.per = nil, nil; log("เปลี่ยนเป็นเรือขั้น " .. top .. " แล้ว", "ok"); task.wait(1)
    elseif Walk.jump == j then log("เปลี่ยนเรือไม่ได้: " .. tostring(why) .. " ใช้ลำเดิมไปก่อน", "bad") end
    return true
end
function Fleet.range(m) -- ขับต่อได้อีกกี่เมตร, เต็มถังได้กี่เมตร
    local f, cap = tonumber(m:GetAttribute("Fuel")), tonumber(m:GetAttribute("FuelCapacity"))
    if not f or not cap or cap <= 0 then return math.huge, math.huge end
    local ok, min = pcall(function() return G.Fuel.boatFullMinutes(nil, tonumber(m:GetAttribute("BoatLevel")) or 1) end)
    local full = math.min((ok and tonumber(min) or 12) * 60 * 55 / 1.15 * (Fleet.per and 1 or 0.8), Fleet.per and Fleet.per * 0.9 or math.huge) -- วัดจากที่ขับจริงแล้วใช้ค่าจริง ยังไม่เคยวัดคิดเผื่อไว้ก่อน
    return f / cap * full, full
end
function Fleet.target(m) -- เขตที่ได้เงินดีสุดของเรือขั้นนี้ ที่น้ำมันเต็มถังไปกลับไหว
    local at = Fleet.there
    if at and at[3] == Cfg.boatTo and flat(m.PrimaryPart.Position, at[2]) < 60 and Boat.can(at[1], m) then return at[1] end -- ตกอยู่ตรงนี้แล้ว ไม่ย้ายกลางคันให้เปลืองน้ำมัน
    local alt = Fleet.alt
    if alt then if Gas.share(m) <= alt[2] + 3 and Boat.can(alt[1], m) then return alt[1] end; Fleet.alt = nil end -- น้ำมันไม่พอไปจุดหลัก ใช้จุดใกล้จนกว่าจะเติม
    local _, full = Fleet.range(m); local home = Mk.near()
    full *= 1.3 - Cfg.fuelAt / 100 -- ไปกลับแล้วต้องเหลือสำรอง (2.6 ด้านล่างเผื่อทางอ้อมไว้ 1.3 เท่าแล้ว)
    if Cfg.boatTo ~= "auto" and Boat.can(Cfg.boatTo, m) then
        local p = Boat.spot(Cfg.boatTo, home); if not Fleet.per or not p or flat(p, home) * 2.6 < full then return Cfg.boatTo end
        if Fleet.short ~= Cfg.boatTo then Fleet.short = Cfg.boatTo; log("จุดหมายที่เลือกไกลเกินถังของเรือลำนี้ ใช้จุดที่ไปกลับไหวแทน", "bad") end
    end
    local _, lv = Rod.best(); lv = math.clamp(lv, 1, 5)
    local id, top = nil, 0
    for k, v in Boat.RATE do
        if v[lv] > top and Boat.can(k, m) then
            local p = Boat.spot(k, home); if p and flat(p, home) * 2.6 < full then id, top = k, v[lv] end
        end
    end
    return id or Boat.best(m)
end
function Gas.pump(from) -- หัวปั๊มริมท่าที่ใกล้สุด
    local best, bp, bd = nil, nil, math.huge
    local map = workspace:FindFirstChild("Map")
    for _, n in { "Village", "Pier2Head" } do
        local st = map and map:FindFirstChild(n); st = st and st:FindFirstChild("FuelStall")
        for _, o in st and st:GetDescendants() or {} do
            if o:IsA("ProximityPrompt") and o:GetAttribute("FuelPrompt") == "Hose" then
                local p = spot_(o); local d = p and flat(p, from) or math.huge
                if d < bd then best, bp, bd = o, p, d end
            end
        end
    end
    return best, bp
end
function Gas.berth(p) -- น้ำที่จอดได้ในระยะสายปั๊ม (nil = ไม่มี)
    local best, bs = nil, math.huge
    for ring = 20, HOSE - 8, 8 do
        for i = 0, 15 do
            local a = i * math.pi / 8
            local q = Vector3.new(p.X + math.cos(a) * ring, p.Y, p.Z + math.sin(a) * ring)
            local c = Boat.cost(q.X, q.Z)
            if c <= 4 and c * 100 + ring < bs then
                local wet = true
                for _, o in { Vector3.zero, Vector3.new(11, 0, 0), Vector3.new(-11, 0, 0), Vector3.new(0, 0, 11), Vector3.new(0, 0, -11) } do if rayDown(q + o, 10, 45) then wet = false break end end
                if wet then best, bs = q, c * 100 + ring end
            end
        end
    end
    return best
end
function Gas.cap(m) -- ปุ่มเติมที่ตัวเรือ
    for _, o in m:GetDescendants() do if o:IsA("ProximityPrompt") and o:GetAttribute("FuelPrompt") == "Refuel" then return o end end
end
function Gas.near(m, at) -- ยืนบนเรือให้ใกล้ช่องเติม
    local _, h, r = char(); if not r then return false end
    local up, q = Deck.stand(m, h, r), m.PrimaryPart.CFrame:PointToObjectSpace(at)
    Walk.at = nil; Walk.put(r, m.PrimaryPart.CFrame:PointToWorldSpace(Vector3.new(up.X, up.Y, q.Z + (up.Z >= q.Z and 2 or -2)))); task.wait(0.5)
    return true
end
function Gas.tow(m) -- ไม่มีขวดสำรอง: เรียกลุงเรือลากของเกม (เงินในเกม เงินไม่พอเกมลากให้ฟรี)
    if os.clock() < (Gas.towoff or 0) or num(m, "Fuel", 1) > 0 or Gas.inYard(m) then return false end
    if Gas.towed and os.clock() < Gas.towed + 120 and flat(m.PrimaryPart.Position, (Gas.zone())) < 150 then return false end -- เพิ่งลากมาหน้าอู่ ไม่จ่ายซ้ำ
    local box = RS:FindFirstChild("Remotes"); local re = box and box:FindFirstChild("MarineInspect") or RS:FindFirstChild("MarineInspect")
    if not re then return false end
    local j, paid = Walk.jump, money()
    local function halt() return Walk.jump ~= j or not X.alive end
    Gas.towoff = os.clock() + 30
    if attr("TowState") == nil then re:FireServer("tow") end
    if not till(5, function() return attr("TowState") ~= nil end) then log("เรียกเรือลากไม่ได้", "bad") return false end
    log("น้ำมันหมดกลางทะเล เรียกลุงเรือลากให้แล้ว")
    if Cfg.mini then pcall(Enter.tidy) end -- ปิดหน้าต่าง "น้ำมันแห้งแล้ว"
    local stop = os.clock() + 150
    while attr("TowState") ~= nil and os.clock() < stop and not halt() do say("รอเรือลากพากลับฝั่ง"); task.wait(0.5) end
    if halt() or attr("TowState") ~= nil then return false end
    task.wait(1); log("เรือลากมาส่งแล้ว (฿" .. comma(math.max(paid - money(), 0)) .. ")", "ok")
    Gas.towed = os.clock()
    if num(m, "Fuel", 0) > 0 then return true end
    if (Gas.yard(m)) then return true end -- ลุงมาส่งหน้าอู่ ถังยังว่าง: เข้าอู่เติมเอง
    Gas.towoff = os.clock() + 30 return false
end
function Gas.save(m) return Gas.bottle(m) or Gas.inYard(m) and (Gas.yard(m)) or Gas.tow(m) end
function Gas.zone() -- ลานน้ำหน้าอู่เรือของนุ้ย: กลางลาน, ขนาด, ตัวกล่องในแมพ
    local z = workspace:FindFirstChild("Map"); z = z and z:FindFirstChild("BoatGarage"); z = z and z:FindFirstChild("EntryZone")
    if z and z:IsA("BasePart") then return z.Position, z.Size, z end
    return Vector3.new(-305, 4, 298), Vector3.new(72, 24, 70)
end
function Gas.inYard(m, pad)
    local at, size, z = Gas.zone()
    local p = m.PrimaryPart.Position; local d = z and z.CFrame:PointToObjectSpace(p) or p - at
    return math.abs(d.X) <= size.X / 2 - (pad or 0) and math.abs(d.Z) <= size.Z / 2 - (pad or 0)
end
function Gas.inside() return attr("InBoatGarage") == true or attr("BoatGaragePhase") == "room" end
function Gas.share(m) return num(m, "Fuel", 0) / math.max(num(m, "FuelCapacity", 20), 0.1) * 100 end
function Gas.yard(m) -- เข้าอู่ กดเติมเต็มถัง แล้วออก (คำสั่งเดียวกับปุ่มในเกม)
    local j = Walk.jump
    local function halt() return Walk.jump ~= j or not X.alive end
    if not Gas.inside() then
        if money() < 30 then return false, "เงินไม่พอเติมน้ำมัน" end
        if not Gas.inYard(m) then
            if num(m, "Fuel", 1) <= 0 then return false, "น้ำมันหมด เรืออยู่นอกลานอู่" end
            if Boat.seat() ~= m then local ok, why = Hold.sit(m); if not ok then return false, why end end
            log("ขับเรือไปเติมน้ำมันที่อู่")
            local ok, why = Boat.drive(nil, { to = (Gas.zone()), ring = 10, name = "อู่เรือ", push = true })
            if not ok and why == nil then return false, "ขับเองแล้ว" end
            if halt() then return false, "สั่งหยุดแล้ว" end
            if not Gas.inYard(m) then return false, why or "ขับเข้าลานอู่ไม่ได้" end
        end
        local a
        for n = 1, 4 do
            if Boat.seat() ~= m then local ok, why = Hold.sit(m); if not ok then return false, why end end
            local v = m.PrimaryPart.AssemblyLinearVelocity
            if num(m, "Fuel", 1) > 0 and (n > 1 or not Gas.inYard(m, 20) or Vector3.new(v.X, 0, v.Z).Magnitude > 4) then -- ต้องจอดนิ่งกลางลาน (ระหว่างทุ่นเหลือง) เกมถึงให้เข้า
                local ok, why = Boat.drive(nil, { to = (Gas.zone()), ring = n > 1 and 5 or 10, name = "กลางลานอู่เรือ", push = true })
                if not ok and why == nil then return false, "ขับเองแล้ว" end
                if halt() then return false, "สั่งหยุดแล้ว" end
            end
            local stop = os.clock() + 65
            while os.clock() < stop and not halt() do -- เกมให้เข้าอู่ได้ทุก 60 วิ
                local left = (tonumber(attr("BoatGarageCooldown", 0)) or 0) - workspace:GetServerTimeNow(); if left <= 0 then break end
                say("รอเข้าอู่ได้อีกครั้ง " .. math.ceil(left) .. " วิ"); task.wait(0.5)
            end
            if halt() then return false, "สั่งหยุดแล้ว" end
            say("กำลังเข้าอู่เรือ"); Gas.mine = true
            a = ask("BoatGarage", "Enter")
            if till(a.ok == false and 1.5 or 12, function() return attr("BoatGaragePhase") == "room" or halt() end) then break end
            task.wait(1.5)
        end
        if halt() then return false, "สั่งหยุดแล้ว" end
        if not Gas.inside() then Gas.mine = nil return false, "เข้าอู่ไม่ได้: " .. words(a.key, a.args) end
    end
    Gas.mine = true
    till(10, function() return attr("BoatGaragePhase") == "room" or halt() end); task.wait(0.8)
    local f0, had, why = num(m, "Fuel", 0), money(), nil
    if Gas.share(m) < 98 then
        for _ = 1, 3 do
            if halt() then return false, "สั่งหยุดแล้ว" end
            say("กดเติมน้ำมันในอู่")
            local a = ask("BoatGarage", "Fill")
            if till(a.ok == false and 1 or 6, function() return num(m, "Fuel", 0) > f0 + 0.05 or halt() end) then
                local last, t = num(m, "Fuel", 0), os.clock() -- รอจนเข็มหยุดขึ้น
                while os.clock() - t < 0.8 and not halt() do local f = num(m, "Fuel", 0); if f > last then last, t = f, os.clock() end; task.wait(0.1) end
                break
            end
            why = words(a.key, a.args); task.wait(1)
        end
    end
    local got = num(m, "Fuel", 0) > f0 + 0.05
    if got then log("เข้าอู่เติมน้ำมันแล้ว " .. math.floor(Gas.share(m)) .. "% (฿" .. comma(math.max(had - money(), 0)) .. ")", "ok") end
    for _ = 1, 4 do
        if halt() then return false, "สั่งหยุดแล้ว" end
        if not Gas.inside() then break end
        say("ออกจากอู่"); local a = ask("BoatGarage", "Leave")
        till(a.ok == false and 1.5 or 10, function() return not Gas.inside() or halt() end)
    end
    if Gas.inside() then return false, "ออกจากอู่ไม่ได้ จะลองใหม่" end
    Gas.mine = nil; task.wait(1.2)
    if halt() then return false, "สั่งหยุดแล้ว" end
    if got or Gas.share(m) >= 98 then
        Gas.off, Gas.lowOff = 0, nil
        if not Hold.mine() then return Fleet_.fleet.board() end
        return true
    end
    return false, "เติมในอู่ไม่ได้: " .. tostring(why)
end
Gas.bad = { yard = 0, pump = 0 } -- ที่นี่เพิ่งเติมไม่ได้ (ถึงเวลาไหน)
function Gas.fill(m) -- เติมน้ำมัน: อู่กับหัวปั๊ม เลือกที่ใกล้ก่อน ไม่ได้ก็ไปอีกที่
    local j = Walk.jump
    local function over(ok, why) return ok or Walk.jump ~= j or why == "ขับเองแล้ว" or why == "เงินไม่พอเติมน้ำมัน" end
    local ok, why
    if not Gas.inside() and num(m, "Fuel", 1) <= 0 then
        if Gas.inYard(m) and money() < 30 then return false, "เงินไม่พอเติมน้ำมัน" end
        if not Gas.save(m) then return false, Gas.inYard(m) and "จอดหน้าอู่แล้วแต่เข้าอู่ไม่ได้" or "น้ำมันหมด กำลังรอเรียกลุงเรือลากใหม่" end
        m = Hold.mine() or m; if Gas.share(m) > 85 then return true end
    end
    local p = m.PrimaryPart.Position; local _, pp = Gas.pump(p)
    local now, bad = os.clock(), Gas.bad
    local yard = flat(p, (Gas.zone())) < (pp and flat(p, pp) or math.huge)
    if now < bad.yard ~= (now < bad.pump) then yard = now < bad.pump end -- ที่เพิ่งเติมไม่ได้ ไปอีกที่ก่อน จะได้ไม่วิ่งไปกลับ
    if Gas.inside() or Gas.inYard(m) or not pp or yard then
        ok, why = Gas.yard(m); if over(ok, why) then return ok, why end
        bad.yard = os.clock() + 900
        log("เติมที่อู่ไม่ได้: " .. tostring(why) .. " ไปหัวปั๊มแทน", "bad")
        return Gas.pour(Hold.mine() or m)
    end
    ok, why = Gas.pour(m); if over(ok, why) then return ok, why end
    bad.pump = os.clock() + 900
    log("เติมที่หัวปั๊มไม่ได้: " .. tostring(why) .. " ไปอู่แทน", "bad")
    return Gas.yard(Hold.mine() or m)
end
function Gas.bottle(m) -- น้ำมันหมดกลางทะเล: เทขวดสำรองที่มีในกระเป๋า
    local function is(t) return t:GetAttribute("FuelBottle") == true end
    local has; for _, b in { LP.Character, LP:FindFirstChild("Backpack") } do for _, t in b:GetChildren() do if t:IsA("Tool") and is(t) then has = true end end end
    if not has then return false end
    if Boat.seat() then local ok = Boat.rise(m); if not ok then return false end end
    local p; for _, o in m:GetDescendants() do if o:IsA("ProximityPrompt") and o:GetAttribute("FuelPrompt") == "Bottle" then p = o break end end
    if not p or not hold(is) then return false end
    local f0 = num(m, "Fuel", 0)
    say("เทน้ำมันขวดสำรอง"); Gas.near(m, spot_(p)); till(2, function() return p.Enabled end); press_(p)
    local ok = till(6, function() return num(m, "Fuel", 0) > f0 + 0.3 end)
    task.wait(0.5); empty()
    if ok then log("น้ำมันหมด เทขวดสำรองให้แล้ว") end
    return ok
end
function Gas.pour(m) -- ขับไปจอดข้างปั๊ม หยิบหัวจ่าย เติม แล้วแขวนคืน
    if os.clock() < Gas.off then return false, "เพิ่งเติมไม่สำเร็จ พักก่อน" end
    local j = Walk.jump
    local function halt() return Walk.jump ~= j or not X.alive end
    local pump, pp = Gas.pump(m.PrimaryPart.Position)
    if not pump then Walk.load((Mk.near())); till(4, function() pump, pp = Gas.pump(m.PrimaryPart.Position); return pump ~= nil end) end
    if not pump then return false, "ไม่เจอปั๊มน้ำมัน" end
    if money() < 100 then return false, "เงินไม่พอเติมน้ำมัน" end
    if flat(m.PrimaryPart.Position, pp) > HOSE then
        local dry = "น้ำมันหมดกลางทะเล ไม่มีขวดสำรอง และเรียกเรือลากไม่ได้ กดเรียกเองในเกม"
        if num(m, "Fuel", 1) <= 0 and not Gas.save(m) then return false, dry end
        local to = Gas.berth(pp) or Hold.water(pp)
        if Boat.seat() ~= m then local ok, why = Hold.sit(m); if not ok then return false, why end end
        log("ขับเรือไปเติมน้ำมัน")
        local ok, why
        for _ = 1, 4 do
            ok, why = Boat.drive(nil, { to = to, ring = 12, name = "ปั๊มน้ำมัน", push = true })
            if ok or why ~= "น้ำมันหมดกลางทาง" then break end
            why = dry; if not Gas.save(m) or not Hold.sit(m) then break end
        end
        if not ok and why == nil then return false, "ขับเองแล้ว" end
        if halt() then return false, "สั่งหยุดแล้ว" end
        if flat(m.PrimaryPart.Position, pp) > HOSE + 8 then return false, why or "จอดใกล้ปั๊มไม่ได้" end
    end
    if Boat.seat() then local ok, why = Boat.rise(m); if not ok then return false, why end end
    empty()
    local cap = Gas.cap(m); if not cap then return false, "ไม่เจอช่องเติมน้ำมันบนเรือ" end
    local function nozzle() local c = LP.Character; return c and (c:FindFirstChild("FuelNozzle") or c:GetAttribute("FuelNozzle") == true) end
    local f0, full, spent = num(m, "Fuel", 0), num(m, "FuelCapacity", 20), money()
    say("หยิบหัวจ่ายน้ำมัน")
    Walk.force = true; local okw, whyw = Walk.go(pp, 6, nil, true); Walk.force = nil
    if not okw then return false, whyw end
    till(1.5, function() return pump.Enabled end); press_(pump)
    local ok, why = till(2.5, nozzle), "หยิบหัวจ่ายไม่ได้"
    if ok and not halt() then
        Gas.near(m, spot_(cap)); till(2, function() return cap.Enabled end); press_(cap)
        local t0, last, lastT = os.clock(), f0, os.clock()
        while not halt() and os.clock() - t0 < 150 do -- เต็มถัง หรือครบ 2 นาทีครึ่ง (เรือใหญ่ถังใหญ่ ไม่ยืนรอนาน)
            local f = num(m, "Fuel", 0)
            if f > last + 0.01 then last, lastT = f, os.clock() end
            say("กำลังเติมน้ำมัน " .. math.floor(f / full * 100) .. "%")
            if f >= full - 0.05 or os.clock() - lastT > 9 then break end
            task.wait(0.2)
        end
        if attr("FuelRefueling") == true then press_(cap); task.wait(0.4) end
        ok, why = num(m, "Fuel", 0) > f0 + 0.3, "เติมแล้วน้ำมันไม่ขึ้น"
    end
    if nozzle() then -- แขวนหัวจ่ายคืน
        Walk.force = true; Walk.go(pp, 6, nil, true); Walk.force = nil
        till(1.5, function() return pump.Enabled end); press_(pump); till(2, function() return not nozzle() end)
    end
    if halt() then return false, "สั่งหยุดแล้ว" end
    local up, no = Fleet.board() -- กลับขึ้นเรือ
    if up and not Fleet.on() then Boat.rise(m) end
    if not ok then Gas.off = os.clock() + 30 return false, why end
    log("เติมน้ำมันแล้ว " .. math.floor(num(m, "Fuel", 0) / full * 100) .. "% (฿" .. comma(math.max(spent - money(), 0)) .. ")", "ok")
    return up, no
end
function Fleet.slack() return Fleet.per and 1.1 or 1.3 end -- เผื่อทางอ้อม (วัดจากที่ขับจริงแล้ว ทางอ้อมรวมอยู่ในตัว)
function Fleet.reach(m, dist, out) -- น้ำมันที่มีไปกลับไหวไหม และไปถึง (out) แล้วยังเหลือเกินเกณฑ์เติม ไม่งั้นถึงปุ๊บต้องกลับทันที
    local have, full = Fleet.range(m)
    return have >= math.min(math.max(dist + full * 0.05, out and out + full * (Cfg.fuelAt + 1) / 100 or 0), full * 0.9)
end
function Fleet.trip(p, to) -- ระยะไปจุดนั้นแล้วกลับร้าน
    local k = Fleet.slack()
    return (flat(p, to) + flat(to, (Mk.near()))) * k, flat(p, to) * k -- ขากลับแวะกระชังไหวไหม Cage.dock เช็กเอง
end
function Fleet.nearer(m, not_) -- จุดเงินดีสุดที่น้ำมันตอนนี้ไปกลับไหว
    local p = m.PrimaryPart.Position
    local _, lv = Rod.best(); lv = math.clamp(lv, 1, 5)
    local id, top = nil, 0
    for k, v in Boat.RATE do
        if k ~= not_ and v[lv] > top and Boat.can(k, m) then
            local to = Boat.spot(k, p); if to and Fleet.reach(m, Fleet.trip(p, to)) then id, top = k, v[lv] end
        end
    end
    return id
end
function Fleet.enough(m, dist, out) -- น้ำมันพอไหม ไม่พอไปเติม: true = ไปต่อได้
    if Fleet.reach(m, dist, out) then return true end
    local _, full = Fleet.range(m)
    local ok, why = true, nil
    if os.clock() < (Gas.lowOff or 0) then return false, "เพิ่งเติมน้ำมันไม่สำเร็จ" end
    local j = Walk.jump
    if not (Gas.poor and money() < Gas.poor) then
        log("น้ำมัน " .. math.floor(Gas.share(m)) .. "% ไม่พอไปกลับจุดตกปลา เติมก่อน")
        ok, why = Gas.fill(m)
    end
    if not ok then
        if Walk.jump == j and why ~= "ขับเองแล้ว" then Gas.lowOff = os.clock() + 30 end
        return false, why
    end
    if Fleet.range(m) >= math.min(dist + full * 0.1, full * 0.9) then return true end -- เติมได้แค่ตามเงินที่มี: ดูซ้ำว่าไปกลับไหวจริง
    Gas.poor = money() + 150
    return false, "เงินไม่พอเติมน้ำมันให้ไปกลับไหว ตกแถวนี้หาเงินก่อน"
end
function Gas.low(m) -- ถึงเวลาไปเติมหรือยัง: เหลือไม่ถึง Cfg.fuelAt % หรือเหลือแค่พอกลับ
    local f, cap = tonumber(m:GetAttribute("Fuel")), tonumber(m:GetAttribute("FuelCapacity"))
    if not f or not cap or cap <= 0 or os.clock() < math.max(Gas.off, Gas.lowOff or 0) then return false end
    local gap = flat(m.PrimaryPart.Position, (Mk.near()))
    if gap > 250 and Fleet.range(m) < gap * Fleet.slack() + 300 then return true end
    return f / cap * 100 <= Cfg.fuelAt and not (Gas.poor and money() < Gas.poor and gap <= 250)
end
function Gas.top(m) -- น้ำมันเหลือน้อย: หมดแล้วเรียกลุงก่อน ขายปลาเอาเงิน แล้วเติม
    local j = Walk.jump
    local function halt() return Walk.jump ~= j or not X.alive end
    log("น้ำมันเหลือ " .. math.floor(num(m, "Fuel", 0) / num(m, "FuelCapacity", 20) * 100) .. "% ไปเติมก่อน")
    if num(m, "Fuel", 1) <= 0 and Hold.far() then
        local ok = Gas.save(m); if halt() then return end
        if not ok and Hold.far() then Gas.lowOff = os.clock() + 30; say("น้ำมันหมด รอเรียกลุงเรือลากรอบใหม่") return end
        m = Hold.mine() or m
    end
    if Cfg.sell and os.clock() >= Hold.off and (Hold.load(m) > 0 or Sell.any()) then
        local ok, why = Hold.trip(); if halt() then return end
        if why == "ขับเองแล้ว" then return end
        if not ok then Hold.off, Hold.why = os.clock() + 20, why end
        m = Hold.mine() or m
    end
    if num(m, "Fuel", 0) / num(m, "FuelCapacity", 20) * 100 > 85 then return end -- เติมระหว่างทางไปแล้ว
    local ok, why = Gas.fill(m); if halt() then return end
    if why == "ขับเองแล้ว" then Hold.free = m return end
    if not ok then Gas.lowOff = os.clock() + 30; log("เติมน้ำมันไม่ได้: " .. tostring(why), "bad") return end
    m = Hold.mine() or m
    Gas.poor = num(m, "Fuel", 0) / num(m, "FuelCapacity", 20) * 100 <= Cfg.fuelAt and money() + 150 or nil -- เงินหมดก่อนเต็ม: มีเงินเพิ่มค่อยเติมต่อ
end
function Fleet.fail(why, sec) -- พลาด: ลองใหม่ใน 5-10 วิจนกว่าจะถึง (ไม่โยนเบ็ดก่อนถึงจุด) เกิน 6 รอบค่อยตกแถวนี้สลับกับลองใหม่ทุก 30 วิ
    Fleet.bad += 1; Fleet.why = tostring(why)
    Fleet.poor = Fleet.why:find("เงินไม่พอ") ~= nil -- ไม่มีเงินเติมน้ำมัน: ตกแถวนี้หาเงินก่อน
    local rest_ = Fleet.poor or Fleet.bad > 6
    sec = rest_ and 30 or math.min(sec or 5, 10); Fleet.off = os.clock() + sec
    if Fleet.bad % 3 == 0 then table.clear(Boat.seen) end -- จำของที่ชนผิดจนไม่เหลือทางไป: ล้างแล้วหาทางใหม่
    log("วนเรือไม่ได้: " .. Fleet.why .. " ลองใหม่ใน " .. sec .. " วิ", "bad")
    if Fleet.told ~= why then Fleet.told = why; tell("วนเรือไม่ได้", Fleet.why, 8) end
    if rest_ and Boat.seat() then Boat.rise(Boat.seat()) end
    Brain.away, Brain.deck, Brain.grab = nil, nil, true
    return 0.5
end
function Fleet.slip() -- ตกจากเรือกลางทะเล เรืออยู่ข้างตัว: กลับขึ้นก่อนทำอย่างอื่น ไม่งั้นงานถัดไปจะวาร์ปเข้าฝั่งแล้วทิ้งเรือไว้
    if not Fleet.on() or os.clock() < (Fleet.slipAt or 0) or Hold.mine() then return nil end
    local _, h, r = char(); if not r or h.Health <= 0 then return nil end
    local m, pos = Fleet.find(); if not m or flat(r.Position, pos) > 150 then return nil end
    local shop = Mk.near(); if not shop or flat(pos, shop) <= Cfg.hop or flat(r.Position, shop) <= Cfg.hop then return nil end
    task.wait(0.3); if Hold.mine() then return nil end -- แค่กระโดด/คลื่นซัด
    local j = Walk.jump; log("หลุดจากเรือกลางทะเล กลับขึ้นเรือก่อน")
    local ok = Fleet.board()
    if ok then local b = Boat.seat(); if b then Boat.rise(b) end elseif Walk.jump == j then Fleet.slipAt = os.clock() + 30 end
    return 0.3
end
function Fleet.step()
    if not Fleet.on() then
        if Fleet.want() and Fleet.bad <= 6 and not Fleet.poor then say("วนเรือไม่ได้: " .. tostring(Fleet.why) .. " (ลองใหม่ใน " .. math.ceil(Fleet.off - os.clock()) .. " วิ)") return 1 end
        return nil
    end
    local j, m = Walk.jump, Hold.mine()
    if not m then -- ไม่ได้อยู่บนเรือ
        local ok, why
        if not Fleet.find() and Fleet.seen then Walk.load(Fleet.seen); till(3, Fleet.find) end -- เรืออยู่ไกลจนเกมไม่โหลด: โหลดตรงที่เห็นครั้งสุดท้าย
        local out = Fleet.find(); if not out then Fleet.seen = nil end
        if out then ok, why = Fleet.board() end
        if not ok and Walk.jump == j and (not out or tostring(attr("BoatCallState", "")):find("TOW")) then -- ไม่มีเรือ หรือเรืออยู่ไกลขึ้นไม่ถึง: เรียก/จ้างลุงลากมาที่แพ
            ok, why = Fleet.spawn(); if ok and Walk.jump == j then ok, why = Fleet.board() end
        end
        if Walk.jump ~= j then return 0.3 end
        if not ok then return Fleet.fail(why, 20) end
        Brain.away, Brain.deck = nil, nil
        return 0.1
    end
    if Gas.low(m) then Gas.top(m) return 0.3 end
    local id, p = Fleet.target(m), m.PrimaryPart.Position
    if not id then return Fleet.fail("ไม่เจอจุดที่เรือลำนี้ไปได้") end
    if Boat.at(id, p.X, p.Z, 15) or Fleet.there and Fleet.there[1] == id and flat(p, Fleet.there[2]) < 60 then -- ถึงแล้ว ตกได้
        if Boat.seat() then local ok, why = Boat.rise(m); if not ok then return Fleet.fail(why) end end
        if not Rod.inHand() and Fleet.fresh then Brain.grab, Brain.rod = true, Rod.best() end
        Fleet.fresh = nil
        return nil
    end
    if Hold.due(m) then -- ยังไม่ได้ขาย: ห้ามออกเรือ
        if os.clock() < Hold.off then say("ยังขายปลาในลังไม่ได้ ไม่ออกเรือ: " .. tostring(Hold.why)) return 1 end
        local ok, why = Hold.trip()
        if not ok and Walk.jump == j then Hold.off, Hold.why = os.clock() + 20, why; Sell.fail(why) end
        return 0.3
    end
    if Fleet.swap(m) then return 0.3 end
    local to = Boat.spot(id, p)
    local need, out = 0, nil
    if to then need, out = Fleet.trip(p, to) end
    if not Fleet.reach(m, need, out) then -- น้ำมันยังไม่ถึงเกณฑ์เติม แต่จุดนี้ไกลไป: ใช้จุดที่ไปกลับไหวก่อน ไม่ต้องวิ่งไปเติม
        local k = Fleet.nearer(m, id)
        if k then
            Fleet.alt = { k, Gas.share(m) }
            log("น้ำมัน " .. math.floor(Gas.share(m)) .. "% ไป" .. Boat.NAME[id] .. "กลับไม่ไหว ไป" .. Boat.NAME[k] .. "ก่อน")
            return 0.1
        end
    end
    local ok, why = Fleet.enough(m, need, out)
    if Walk.jump ~= j then return 0.3 end
    if not ok and why ~= "ขับเองแล้ว" then
        local have, full = Fleet.range(m)
        if have < (to and flat(p, to) + flat(to, (Mk.near())) or 0) * 1.3 + full * 0.1 + 300 then return Fleet.fail(why, 60) end -- ไปแล้วกลับไม่ถึง: ไม่ออก จะได้ไม่ค้างกลางทะเล
        ok = true
    end
    if ok and Boat.seat() ~= m then ok, why = Hold.sit(m); if not ok then return Fleet.fail(why) end end
    if ok then
        log("ขับเรือไป" .. Boat.NAME[id]); Boat.used = m
        local f0, cap = num(m, "Fuel", 0), num(m, "FuelCapacity", 0)
        ok, why = Boat.drive(id)
        local used, went = f0 - num(m, "Fuel", 0), flat(p, m.PrimaryPart.Position)
        if cap > 0 and went > 300 and used > 0 then Fleet.per = went / used * cap end -- เต็มถังไปได้กี่เมตร
        if not ok and why == nil then why = "ขับเองแล้ว" end
    end
    if Walk.jump ~= j then return 0.3 end
    if why == "ขับเองแล้ว" then Hold.free = m; log("ขับเองแล้ว ปล่อยให้เลย ปล่อยปุ่ม 10 วิหรือลุกแล้วจะทำต่อให้") return 0.3 end
    if not ok then
        if why == "ไปทำตามปุ่มที่กดก่อน" then return 0.1 end
        if why == "น้ำมันเหลือแค่พอกลับ" or why == "น้ำมันหมดกลางทาง" then Gas.lowOff = nil; if Gas.low(m) then Gas.top(m) return 0.3 end end
        return Fleet.fail(why)
    end
    log("ถึง" .. Boat.NAME[id] .. "แล้ว", "ok")
    Fleet.there, Fleet.fresh, Fleet.told, Fleet.bad = { id, m.PrimaryPart.Position, Cfg.boatTo }, true, nil, 0
    return 0.1
end

Fleet_ = { fleet = Fleet, gas = Gas }

---------------------------------------------------------------- กันจมน้ำ: พื้นใสใต้เท้าบนผิวน้ำ + เกมยังนับว่าอยู่ในน้ำก็พากลับเรือ/ฝั่ง
function Walk.dryPad()
    local _, h, r = char()
    local pad = Walk.pad
    local function hide() if pad then pad.Parent = nil end end
    if not (Cfg.float and r and h.Health > 0) or h.SeatPart or Walk.gliding then return hide() end
    local p = r.Position
    local y = G.Water.getHeight(p.X, p.Z)
    local wet = attr("SwimWet", false) == true or h:GetState() == Enum.HumanoidStateType.Swimming
    if p.Y > y + 14 or p.Y < y - 1 and not wet or p.Y < y - 25 or Deck.under() then return hide() end
    local rp = RaycastParams.new()
    rp.FilterType = Enum.RaycastFilterType.Exclude; rp.IgnoreWater = true; rp.RespectCanCollide = true
    rp.FilterDescendantsInstances = pad and { LP.Character, pad } or { LP.Character }
    local from = math.max(p.Y, y + 1)
    local hit = workspace:Raycast(Vector3.new(p.X, from, p.Z), Vector3.new(0, y - 1.5 - from, 0), rp)
    if hit then return hide() end -- มีพื้น/เรือ/สะพานรองอยู่แล้ว หรือน้ำตื้นยืนถึง
    if not pad then
        pad = Instance.new("Part"); pad.Name = "Pad"; pad.Size = Vector3.new(6, 1, 6); pad.Transparency = 1
        pad.Anchored = true; pad.CanCollide = true; pad.CanTouch = false; pad.CastShadow = false; Walk.pad = pad
    end
    pad.CFrame = CFrame.new(p.X, y - 0.3, p.Z) -- ผิวบนสูงกว่าน้ำ 0.2
    if not pad.Parent then pad.Parent = workspace end
    local stand = y + 0.4 + (h.RigType == Enum.HumanoidRigType.R6 and 2 or tonumber(h.HipHeight) or 2) + r.Size.Y / 2
    if p.Y < stand - 1 then Walk.put(r, Vector3.new(p.X, stand, p.Z)) end -- จมไปแล้ว: ยกขึ้นมายืนบนพื้น
end
on(Run.Heartbeat, Walk.dryPad)
ConnectionManager:Add({ Disconnect = function() if Walk.pad then Walk.pad:Destroy(); Walk.pad = nil end end })
function Walk.ashore() -- เกมยังนับว่าอยู่ในน้ำ (ครบ 10 วิ = จม): วาร์ปกลับเรือเรา ไม่มีก็ขึ้นฝั่ง/แพที่ใกล้สุด
    local _, h, r = char(); if not r or h.Health <= 0 or h.SeatPart then return false end
    local m, pos = Fleet.find()
    if m and m.PrimaryPart and flat(pos, r.Position) < 300 then
        return "กลับขึ้นเรือ", m.PrimaryPart.CFrame:PointToWorldSpace(Deck.stand(m, h, r))
    end
    local best, bd = nil, math.huge
    for _, ring in { 15, 30, 60, 100, 150 } do
        for i = 0, 11 do
            local a = i * math.pi / 6
            local g = rayDown(r.Position + Vector3.new(math.cos(a) * ring, 0, math.sin(a) * ring), 25, 60)
            if g and flat(g, r.Position) < bd then best, bd = g, flat(g, r.Position) end
        end
        if best then break end
    end
    if not best then return false end
    return "ขึ้นฝั่ง", best
end
task.spawn(function()
    local since
    while X.alive do
        pcall(function()
            local _, h = char()
            if not (Cfg.float and h) or h.SeatPart or Walk.gliding or Flee.stuck() or not (attr("SwimWet", false) == true or h:GetState() == Enum.HumanoidStateType.Swimming) then since = nil return end
            since = since or os.clock()
            if os.clock() - since < ((Cfg.fish or Brain.busy()) and 0.8 or 4) then return end -- ว่ายเล่นเองไม่กวน จนใกล้จะจม
            local how, to = Walk.ashore()
            if how then
                log("ตกน้ำอยู่ พา" .. how .. "ก่อนจม", "ok")
                local ok = Walk.hop(to); local _, _, r = char()
                if not ok and r and r == Walk.body and flat(r.Position, to) < 150 then Walk.glide(to) end -- วาร์ปไม่ผ่าน: ลอยไป
            end
            since = os.clock()
        end)
        task.wait(0.2)
    end
end)
---------------------------------------------------------------- ตัวคุมหลัก: ทำทีละอย่างเรียงตามความสำคัญ
function Brain.order(name, fn) -- รับคำสั่งจากปุ่ม (กดซ้ำ = ใช้อันล่าสุด)
    if attr("Jailed", false) == true then log("ติดคุกอยู่ ใช้ปุ่มนี้ไม่ได้", "bad") return end
    Brain.job = { name, fn }; log("รับคำสั่ง: " .. name)
end
local WORK = { "steal", "coco", "trap", "garden", "sell", "rod", "raft", "rebirth" }
function Brain.busy() for _, k in WORK do if Cfg[k] then return true end end return false end
function Brain.stop() -- ปิดทุกงานที่ใช้ตัวละครหรือเงิน (ของฟรี กันหลุด หนี ประกันตัว ไม่แตะ)
    local was = {}; for _, k in { "rod", "raft", "garden" } do if Cfg[k] then table.insert(was, k) end end
    if #was > 0 then Cfg.held = table.concat(was, " ") end
    Cfg.fish = false; for _, k in WORK do Cfg[k] = false end
    Brain.job, Brain.away, Brain.deck, Brain.rod, Brain.grab = nil, nil, nil, nil, false; Walk.jump += 1; save(); log("หยุดทุกงานแล้ว", "ok")
end
function Brain.part(name, fn) -- งานหนึ่งพัง พักงานนั้น 30 วิ งานอื่นทำต่อ
    local k = "part_" .. name
    if (Up.wait[k] or 0) > os.clock() then return nil end
    local ok, z = isolate(fn); if ok then return z end
    Up.wait[k] = os.clock() + 30; log(name .. " พลาด พัก 30 วิ: " .. trim(z), "bad")
    return nil
end
function Brain.step()
    local c, _, r = char()
    if not c then say("รอตัวละครเกิด") return 1 end
    if Enter.busy() then Enter.saw = true; say("กำลังเข้าเกม") return 0.5 end
    if attr("Jailed", false) == true then return Jail.step() end
    if Gas.inside() then -- อยู่ในโรงอู่: น้ำมันพร่อง (หรือเราพาเข้ามาเอง) เติมแล้วออก
        local m = Fleet.find()
        if m and m.PrimaryPart and Fleet.want() and (Gas.mine or Gas.share(m) < 85 and money() >= 30) then
            local ok, why = Gas.yard(m); if not ok then say(tostring(why)) end
            return 1
        end
        say("อยู่ในอู่เรือ ออกแล้วจะทำต่อให้") return 1
    end
    if Flee.stuck() then say("โดนจับ/โดนยิงล้ม รอก่อน") return 1 end
    if (Fresh or Enter.saw and (tonumber(attr("RaftLevel", 1)) or 1) <= 1) and Cfg.tutor and Tut.n == 0 and attr("TutorialStory", false) ~= true then -- บทสอนขึ้นช้ากว่าตัวละคร: รอข้ามก่อนออกเรือ
        Tut.t0 = Tut.t0 or os.clock()
        if os.clock() - Tut.t0 < 12 then say("รอบทสอนขึ้น จะได้ข้ามให้") return 0.3 end
    end
    local z = Tut.step(); if z then return z end
    local job = Brain.job
    if job then -- ปุ่มสั่งทำทันที: ทำในคิวเดียวกับงานอื่น จะได้ไม่แย่งตัวละครกัน
        Brain.job = nil; say(job[1])
        local ok, done, why = pcall(job[2])
        if not ok then log(job[1] .. " พลาด: " .. trim(done), "bad") elseif not done then log(job[1] .. " ไม่ได้: " .. tostring(why or "ยังไม่มีอะไรให้ทำ"), "bad") end
        return 0.5
    end
    if Boat.seat() and Fleet.on() and Hold.free ~= Boat.seat() then Boat.used = Boat.seat() end -- วนเรือขับเอง ไม่ใช้ตัวขับแบบขึ้นแล้วไป
    if Hold.free then -- ผู้เล่นแย่งขับเอง: ไม่ดึงออกจากเรือจนกว่าจะลุก
        local b, st = Boat.seat()
        if b == Hold.free then
            if Hold.freed ~= b or Boat.pressed(st.ThrottleFloat, st.SteerFloat) then Hold.freed, Hold.freeT = b, os.clock() end
            local left = Fleet.want() and 10 - (os.clock() - Hold.freeT) or 1
            if left > 0 then say("ขับเรือเองอยู่ " .. (Fleet.want() and "ปล่อยปุ่ม " .. math.ceil(left) .. " วิ หรือลุก แล้วจะขับต่อให้" or "ลุกแล้วจะทำต่อให้")) return 0.5 end
            log("ปล่อยปุ่มแล้ว ขับต่อให้")
        end
        Hold.freed = nil; Hold.free = nil; if Cfg.fish then Brain.grab = true end
    end
    z = not Fleet.want() and Brain.part("ขับเรือ", Boat.step); if z then return z end
    z = Brain.part("กลับขึ้นเรือ", Fleet.slip); if z then return z end
    local fishing = Cfg.fish
    if not fishing then Brain.away, Brain.rod, Brain.grab = nil, nil, false elseif not Brain.grab then Brain.rod = Rod.inHand() end
    if attr("Carrying") == "FishCrate" and Cfg.sell then -- ถือลังอยู่: ขาย แล้ววางคืนเรือ ห้ามยืนค้าง
        local ok, why = Sell.trip()
        if not ok then say("ขายลังปลาไม่ได้: " .. tostring(why)) end
        if attr("Carrying") == "FishCrate" and not Fleet.unload() then say("วางลังคืนเรือไม่ได้ กด Backspace วางเองก่อน") return 5 end
        return 0.5
    end
    -- 1) ปลาในมือ/ถังเต็ม ต้องจัดการก่อน ไม่งั้นโยนต่อไม่ได้
    if held() then
        local _, d = Mk.near()
        if Cfg.sell and d <= SELL_IN then
            local ok, why = Sell.trip(); if ok then return 0.3 end
            Sell.fail(why)
        end
        if held() and not Sell.full() and ask("FishBucket", "Put").ok then return 0.6 end
        if held() and not Sell.full() and Cage.lift() then return 0.5 end
        if held() and Hold.far() then -- ปลาใหญ่ค้างมือกลางทะเล: ผูกข้างเรือ
            if Boat.seat() then say("ถือปลาใหญ่อยู่ ลุกจากที่คนขับแล้วจะผูกข้างเรือให้") return 0.5 end
            local d = ask("GetState").data; local f = type(d) == "table" and type(d.held) == "table" and d.held
            if f and Hold.put(tonumber(f.weightKg)) then Hold.jam = 0 return 0.3 end
            Hold.jam = (Hold.jam or 0) + 1
            if f and Fleet.on() and Hold.jam >= 5 then -- ถือปลาอยู่เกมไม่ให้ขับเรือ ผูกไม่ได้ก็กลับไปขายไม่ได้: ปล่อยตัวนี้ วนต่อ
                Hold.jam = 0
                local i = ask("ReleaseHeldFish", "Info").data; local id = type(i) == "table" and i.id or f.id
                if id and (ask("ReleaseHeldFish", "Release", id).ok or not held()) then log("ผูกปลาใหญ่ข้างเรือไม่ได้ ปล่อยไป 1 ตัวเพื่อทำต่อ", "bad") return 0.5 end
            end
            if Hold.off < os.clock() then Hold.off = os.clock() + 30; Sell.fail("ปลาใหญ่ค้างมือ ที่ผูกข้างเรือเต็ม ขายหรือปล่อยเอง") end
            return 2
        end
        if held() and Cfg.sell then local ok, why = Sell.trip(); if not ok then Sell.fail(why) return 3 end; return 0.5 end
        if held() then say("ถือปลาอยู่ในมือ ขายหรือเก็บก่อนถึงจะตกต่อได้") return 2 end
    end
    local tied = Cfg.sell and Hold.mine() -- ที่ผูกปลาใหญ่เต็ม: ไปขายก่อน ไม่งั้นตัวใหญ่ตัวต่อไปค้างมือแล้วขับเรือไม่ได้
    if tied and num(tied, "CrateTiedCount", 0) > 0 and num(tied, "CrateTiedCount", 0) >= num(tied, "CrateTiedMax", 1) and not Boat.seat() and os.clock() > Hold.off then
        local j = Walk.jump; local ok, why = Hold.trip(); if not ok and Walk.jump == j then Hold.off, Hold.why = os.clock() + 20, why; Sell.fail(why) end
        return 0.3
    end
    if Sell.full() then
        if not Cfg.sell then if fishing then say("ถังเต็ม เปิดขายปลาก่อนถึงจะตกต่อได้") return 3 end
        else
            local j = Walk.jump
            local m = Hold.mine()
            if m then
                if Boat.seat() and not Fleet.on() then say("ถังเต็ม ลุกจากที่คนขับแล้วจะขายให้") return 0.5 end
                if os.clock() < Hold.off then say("ถังเต็ม ขายไม่ได้: " .. tostring(Hold.why)) return 2 end
                local _, h = char(); if h.SeatPart then Boat.rise(m) end
                if Hold.fill() then return 0.1 end
                local ok, why = Hold.trip()
                if ok or Walk.jump ~= j then return 0.3 end
                Hold.off, Hold.why = os.clock() + 20, why; Sell.fail(why)
                return 1
            end
            if Cage.round() or Walk.jump ~= j then return 0.3 end -- กดหยุด/หนีกลางทาง: อย่าไปขายต่อ
            local ok, why = Sell.trip()
            if not ok then Sell.fail(why) return 3 end
            return 0.5
        end
    elseif Cfg.sell and Sell.any() and os.clock() > (Sell.skip or 0) and Sell.here() then -- ยืนหน้าป้าแล้ว ไม่ต้องรอถังเต็ม
        local ok, why = Sell.trip(); if ok then return 0.3 end
        Sell.skip = os.clock() + 20; Sell.fail(why)
    end
    -- 2) ใช้เงิน: เบ็ดก่อน (ปลาดีขึ้น+กินไวขึ้น) แล้วค่อยแพ
    if Cfg.rod and not Hold.far() and Up.rod() then return 0.5 end
    if Up.rebirth() then return 2 end
    if Cfg.raft then
        local nr = Cfg.rod and Up.rodNext()
        local cost = Up.cost()
        if cost and (not nr or cost < nr or money() >= cost + nr) and Up.raft() then return 0.5 end
    end
    z = Brain.part("วนเรือ", Fleet.step); if z then return z end -- วนเรือมาก่อนงานบนฝั่ง
    -- 3) งานที่ติ๊กเพิ่ม: ขโมยสวน (ได้เงินต่อลูกสูง) > มะพร้าว > ไซปู > สวนผัก แล้วกลับมาตกปลา
    local sea = Hold.far() -- ตกอยู่กลางทะเล: งานบนฝั่งพักไว้ก่อน
    z = not sea and (Brain.part("สวน", Steal.step) or Brain.part("มะพร้าว", Coco.step)); if z then return z end
    Steal.on = false
    z = not sea and (Brain.part("ไซปู", Trap.step) or Brain.part("สวนผัก", Veg.step)); if z then return z end
    if attr("Carrying") == "Trap" and Cfg.trap and Trap.back() then return 0.3 end
    if attr("Carrying") ~= nil then say("ถือของอยู่ (" .. tostring(attr("Carrying")) .. ") วางก่อนถึงจะตกปลาได้") return 2 end
    if not fishing then
        say(Brain.busy() and "รอรอบงานถัดไป" or "ว่าง เลือกงานจากแท็บด้านซ้ายได้เลย")
        return 1
    end
    -- 4) ตกปลาตรงที่ยืนอยู่: ถือเบ็ดเมื่อไหร่ก็โยน ไม่พาไปไหน
    if Brain.away then -- กลับจากขายปลา/งานอื่น
        local back, deck = Brain.away, Brain.deck; Brain.away, Brain.deck = nil, nil
        local ok, why
        if deck then ok, why = Deck.back(deck) else ok, why = Walk.go(back, 3, "กลับไปที่ตกปลาเดิม") end
        if not ok then log("กลับที่เดิมไม่ได้: " .. tostring(why), "bad") end
    end
    local rod = Rod.inHand() or Brain.grab and not Boat.seat() and Rod.hold(Brain.rod)
    if rod then Brain.rod, Brain.grab = rod, false end
    if not rod and Boat.seat() then say("ขับเรืออยู่ ลุกจากที่คนขับแล้วถือเบ็ดถึงจะตกได้") return 0.5 end
    if not rod then say("ถือเบ็ดไว้ แล้วจะโยนให้เอง") return 0.2 end
    local _, h = char()
    if h and h.MoveDirection.Magnitude > 0.1 then say("หยุดเดินแล้วจะโยนให้") return 0.2 end
    local ok, why, key, kept = F.once(rod)
    if ok then
        local stop = os.clock() + 1.6 -- เกมเก็บปลาเข้าถังเองหลังโชว์ในมือราว 1 วิ
        while held() and os.clock() < stop do
            local f = F.fish; F.fish = nil
            local s = f and G.Fish.Species[f.species]
            if s and not s.illegal and Hold.put(tonumber(f.weightKg)) then break end -- อยู่บนเรือ: ลงลังก่อน
            if s and not s.illegal and (tonumber(f.weightKg) or 99) <= 30 and F.slow < 3 and not Sell.full() then -- เก็บเข้าถังเองเลย ไม่ต้องรอ 1 วิ
                if ask("FishBucket", "Put").ok then F.slow = 0 else F.slow += 1 end
            end
            task.wait()
        end
        if kept and not Rod.inHand() then Brain.grab = true end
        return 0
    end
    say(tostring(why))
    if key then -- โยนไม่ได้ (ไม่ใช่แค่ปลาหลุด)
        return 1.5
    end
    return 0.3
end
task.spawn(function()
    while X.alive do
        local ok, s = pcall(Brain.step)
        if not ok then log("ผิดพลาด: " .. trim(s), "bad"); say("ผิดพลาด: " .. trim(s)); s = 3 end
        task.wait(s)
    end
end)

---------------------------------------------------------------- เปลี่ยนชื่อที่โชว์ (เห็นแค่บนจอเรา ไว้ถ่ายคลิป)
local Nick = { was = setmetatable({}, { __mode = "k" }), sig = setmetatable({}, { __mode = "k" }), roots = {}, real = {} }
for _, n in { LP.DisplayName, LP.Name } do if type(n) == "string" and #n >= 2 and not table.find(Nick.real, n) then table.insert(Nick.real, n) end end
table.sort(Nick.real, function(a, b) return #a > #b end)
function Nick.clean(t) -- ตัดช่องว่างหัวท้าย ยาวไม่เกิน 30 ตัวอักษร
    t = tostring(t or ""):gsub("[%c<>&]", ""):match("^%s*(.-)%s*$")
    local n = utf8.len(t); if not n then return "" end
    return n > 30 and t:sub(1, utf8.offset(t, 31) - 1) or t
end
function Nick.swap(t) -- แทนชื่อจริงทุกจุดในข้อความ (เฉพาะทั้งคำ ไม่โดนคำอื่นที่บังเอิญมีชื่อเราอยู่ข้างใน)
    for _, n in Nick.real do
        local out, i = {}, 1
        while true do
            local a, b = t:find(n, i, true); if not a then break end
            local whole = not (n:sub(1, 1):find("[%w_]") and a > 1 and t:sub(a - 1, a - 1):find("[%w_]")) and not (n:sub(-1):find("[%w_]") and t:sub(b + 1, b + 1):find("[%w_]"))
            table.insert(out, t:sub(i, a - 1) .. (whole and "\0" or n)); i = b + 1
        end
        if i > 1 then t = table.concat(out) .. t:sub(i) end
    end
    return (t:gsub("%z", function() return Cfg.nick end))
end
function Nick.fix(l)
    pcall(function()
        local t, w = l.Text, Nick.was[l]
        if w and t ~= w[2] then w = nil end -- เกมเขียนข้อความใหม่แล้ว
        local real = w and w[1] or t
        local new = X.alive and Cfg.nick ~= "" and Nick.swap(real) or real
        Nick.was[l] = new ~= real and { real, new } or nil
        if new ~= t then l.Text = new end
    end)
end
function Nick.watch(l)
    if Nick.sig[l] or not (l:IsA("TextLabel") or l:IsA("TextButton")) or X.gui and l:IsDescendantOf(X.gui) then return end
    Nick.sig[l] = l:GetPropertyChangedSignal("Text"):Connect(function() if X.alive then Nick.fix(l) end end)
    Nick.fix(l)
end
function Nick.head() -- ป้ายชื่อเหนือหัวแบบของ Roblox
    local c = LP.Character; local h = c and c:FindFirstChildOfClass("Humanoid"); if not h then return end
    pcall(function()
        if X.alive and Cfg.nick ~= "" then
            if h.DisplayName ~= Cfg.nick then Nick.hum = Nick.hum and Nick.hum[1] == h and Nick.hum or { h, h.DisplayName }; h.DisplayName = Cfg.nick end
        elseif Nick.hum and Nick.hum[1] == h then h.DisplayName = Nick.hum[2]; Nick.hum = nil end
    end)
end
function Nick.scan() -- ครั้งแรกที่ใช้: ไล่หาป้ายทั้งหมด แบ่งทำทีละนิดไม่ให้กระตุก
    if Nick.busy or Nick.ready then return end
    Nick.busy = true
    local list = { LP:FindFirstChild("PlayerGui"), workspace }
    pcall(function() table.insert(list, game:GetService("CoreGui")) end) -- รายชื่อผู้เล่น/แชต (ตัวรันบางตัวไม่ให้แตะ)
    for _, root in list do
        pcall(function()
            on(root.DescendantAdded, function(o) pcall(Nick.watch, o) end)
            for i, o in root:GetDescendants() do
                pcall(Nick.watch, o)
                if i % 1500 == 0 then task.wait() end
            end
        end)
    end
    Nick.busy, Nick.ready = nil, true
end
function Nick.set(t)
    Cfg.nick = Nick.clean(t); save()
    if Cfg.nick ~= "" then task.spawn(Nick.scan) end
    for l in table.clone(Nick.sig) do Nick.fix(l) end
    Nick.head()
    log(Cfg.nick ~= "" and "เปลี่ยนชื่อบนจอเป็น " .. Cfg.nick .. " แล้ว (เห็นแค่เรา)" or "กลับไปใช้ชื่อจริงแล้ว", "ok")
end
task.spawn(function()
    task.wait(1); if Cfg.nick ~= "" then Nick.scan() end
    while X.alive do if Cfg.nick ~= "" then Nick.head() end; task.wait(1) end -- เกิดใหม่/เกมเขียนทับ: ใส่ให้อีก
end)

---------------------------------------------------------------- หน้าต่าง
do
    local C3 = Color3.fromRGB
    local Th = { bg = C3(12, 22, 30), card = C3(20, 34, 45), row = C3(29, 47, 61), text = C3(236, 246, 250), dim = C3(146, 170, 184), on = C3(72, 214, 190), gold = C3(255, 205, 102), bad = C3(255, 120, 130), ok = C3(120, 231, 160) }
    local Bd, Md = Enum.Font.GothamBold, Enum.Font.GothamMedium
    local function mk(c, p, par) local o = Instance.new(c); for k, v in p do o[k] = v end; o.Parent = par; return o end
    local function corner(o, r) mk("UICorner", { CornerRadius = UDim.new(0, r) }, o); return o end
    local function txt(par, s, x, y, w, h, size, color, font)
        return mk("TextLabel", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundTransparency = 1, Text = s, TextSize = size, TextColor3 = color or Th.text, Font = font or Md, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd }, par)
    end
    local function btn(par, s, x, y, w, h, bg, fn)
        local b = corner(mk("TextButton", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundColor3 = bg, Text = s, TextSize = 13, Font = Bd, TextColor3 = Th.text, AutoButtonColor = false, BorderSizePixel = 0 }, par), 8)
        on(b.Activated, function() local ok, e = pcall(fn, b); if not ok then log("ผิดพลาด: " .. trim(e), "bad") end end)
        return b
    end
    local gui = mk("ScreenGui", { Name = "KhonTai", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 60 }, nil)
    if not pcall(function() gui.Parent = (gethui and gethui()) or game:GetService("CoreGui") end) or not gui.Parent then gui.Parent = LP:WaitForChild("PlayerGui") end
    X.gui = gui
    local W, H = 640, 430
    local win = corner(mk("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(W, H), BackgroundColor3 = Th.bg, BorderSizePixel = 0, Active = true }, gui), 14)
    mk("UIStroke", { Color = Th.on, Thickness = 1.5, Transparency = 0.4 }, win)
    local sc = mk("UIScale", {}, win)
    local function fit() local v = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize; if v and v.X > 50 then sc.Scale = math.clamp(math.min(v.X * 0.96 / W, v.Y * 0.92 / H), 0.45, 1) end end
    fit(); if workspace.CurrentCamera then on(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"), fit) end
    txt(win, "คนใต้ • ฟาร์มแยกแท็บ", 18, 10, 300, 24, 17, Th.text, Bd); txt(win, "v" .. VERSION .. " • RightShift ซ่อน/โชว์", 18, 33, 300, 16, 11, Th.dim)
    local statusL = txt(win, "", 18, 56, W - 36, 24, 13, Th.on, Bd)
    local ball = corner(mk("TextButton", { Position = UDim2.new(0, 12, 0.5, 0), Size = UDim2.fromOffset(46, 46), BackgroundColor3 = Th.on, Text = "คนใต้", TextSize = 11, Font = Bd, TextColor3 = Th.bg, Visible = false }, gui), 23)
    local function show(v) win.Visible = v; ball.Visible = not v end
    on(ball.Activated, function() show(true) end)
    on(UIS.InputBegan, function(i, typing) if not typing and i.KeyCode == Enum.KeyCode.RightShift then show(not win.Visible) end end)
    function X.close() X.alive = false; for l, c in table.clone(Nick.sig) do pcall(c.Disconnect, c); Nick.fix(l) end; Nick.head(); ConnectionManager:WipeAll(); pcall(gui.Destroy, gui); if env.__KhonTai == X then env.__KhonTai = nil end end
    if Cfg.mini then show(false); tell("คนใต้", "ย่อหน้าต่างไว้ให้แล้ว กดปุ่มกลม \"คนใต้\" ซ้ายจอเพื่อเปิด", 8) end
    btn(win, "–", W - 78, 12, 28, 28, Th.card, function() show(false) end); btn(win, "×", W - 44, 12, 28, 28, Th.card, function() X.close() end)
    do -- ลากหน้าต่าง
        local from, base
        on(win.InputBegan, function(i) if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then from, base = i.Position, win.Position end end)
        on(UIS.InputChanged, function(i) if from and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then local d = i.Position - from; win.Position = UDim2.new(base.X.Scale, base.X.Offset + d.X, base.Y.Scale, base.Y.Offset + d.Y) end end)
        on(UIS.InputEnded, function(i) if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then from = nil end end)
    end
    local paint = {}
    -- แถบแท็บด้านซ้าย + หน้าของแต่ละแท็บด้านขวา
    local side = corner(mk("Frame", { Position = UDim2.fromOffset(16, 86), Size = UDim2.fromOffset(132, 328), BackgroundColor3 = Th.card, BorderSizePixel = 0 }, win), 10)
    local PX, PW = 156, W - 156 - 16
    local lastL = txt(win, "", PX + 4, H - 38, PW - 8, 22, 11, Th.dim)
    local tabs, L, y = {}, nil, 8
    local function open(i)
        for n, t in tabs do t.page.Visible = n == i; t.b.BackgroundColor3 = n == i and Th.on or Th.row; t.b.TextColor3 = n == i and Th.bg or Th.text end
    end
    local function done() if L then L.CanvasSize = UDim2.fromOffset(0, y + 4) end end
    local function tab(name) -- เริ่มแท็บใหม่ ของที่สร้างต่อจากนี้อยู่ในแท็บนี้
        done()
        local i = #tabs + 1
        L = corner(mk("ScrollingFrame", { Name = name, Position = UDim2.fromOffset(PX, 86), Size = UDim2.fromOffset(PW, 300), BackgroundColor3 = Th.card, BorderSizePixel = 0, CanvasSize = UDim2.fromOffset(0, 300), ScrollBarThickness = 5, ScrollBarImageColor3 = Th.on, Visible = false }, win), 10)
        y = 8
        tabs[i] = { page = L, b = btn(side, name, 6, 6 + (i - 1) * 32, 120, 28, Th.row, function() open(i) end) }
    end
    local FW = PW - 20 -- เต็มแถว
    local HW = math.floor((FW - 8) / 2) -- ครึ่งแถว
    local function toggle(x, w, key, name, hint)
        local f = corner(mk("TextButton", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, 40), BackgroundColor3 = Th.row, Text = "", AutoButtonColor = false, BorderSizePixel = 0 }, L), 8)
        txt(f, name, 12, 4, w - 64, 18, 13); txt(f, hint, 12, 21, w - 64, 14, 10, Th.dim)
        local t = corner(mk("Frame", { Position = UDim2.fromOffset(w - 46, 11), Size = UDim2.fromOffset(34, 18), BorderSizePixel = 0 }, f), 9)
        local k = corner(mk("Frame", { Size = UDim2.fromOffset(14, 14), BackgroundColor3 = Th.text, BorderSizePixel = 0 }, t), 7)
        table.insert(paint, function() local v = Cfg[key]; t.BackgroundColor3 = v and Th.on or Th.bg; k.Position = UDim2.fromOffset(v and 18 or 2, 2) end)
        on(f.Activated, function() Cfg[key] = not Cfg[key]; if key == "fish" then Brain.grab = Cfg.fish end; save() end)
    end
    local function head(t) txt(L, t, 12, y, FW, 18, 12, Th.on, Bd); y += 21 end
    local function wide(k, n, h) toggle(8, FW, k, n, h); y += 44 end
    local function pair(a, b) toggle(8, HW, a[1], a[2], a[3]); if b then toggle(16 + HW, HW, b[1], b[2], b[3]) end; y += 44 end
    local function pick(paintFn, click) local b = btn(L, "", 8, y, FW, 34, Th.row, function() click(); save() end); table.insert(paint, function() b.Text = paintFn() end); y += 40 end
    local function acts(a, b) -- ปุ่มสั่งทำทันที แถวละไม่เกินสอง
        btn(L, a[1], 8, y, b and HW or FW, 34, Th.row, a[2]); if b then btn(L, b[1], 16 + HW, y, HW, 34, Th.row, b[2]) end; y += 40
    end
    local function job(name, fn) return { name, function() Brain.order(name, fn) end } end
    local function goto_(name, at, near) -- at คืนตำแหน่ง หรือ nil ถ้ายังหาไม่เจอ
        return job(name, function()
            local p = at(); if not p then return false, "ยังหาตำแหน่งไม่เจอ" end
            Brain.away = nil
            local m = Hold.far()
            if m then -- อยู่กลางทะเล: ขับเรือเข้าฝั่งก่อน ไม่วาร์ปทิ้งเรือ
                Hold.j = Walk.jump
                local ok, why = Hold.home(m); if not ok then return false, why end
            end
            return Walk.go(p, near or 10, name)
        end)
    end
    local function market() return (Mk.near()) end

    ------------------------------------------------ 1
    tab("ภาพรวม")
    local info = {}
    for i = 1, 7 do info[i] = txt(L, "", 12, y, FW - 8, 18, 12); y += 19 end
    y += 4
    acts({ "หยุดทุกงาน", Brain.stop })
    head("บันทึกล่าสุด")
    local rows = {}
    for i = 1, 20 do rows[i] = txt(L, "", 12, y, FW - 8, 17, 11, Th.dim); y += 18 end
    ------------------------------------------------ 2
    tab("ตกปลา")
    head("ยืนริมน้ำตรงไหนก็ได้ แล้วเปิด"); wide("fish", "ตกปลา", "เปิดปุ๊บหยิบเบ็ดแล้วโยน+สู้ปลาให้เอง เก็บเบ็ดเพื่อพัก")
    wide("sell", "ขายปลาเอง", "ถังเต็มจะไปขายแล้วกลับมาที่เดิม หรือยืนหน้าป้าก็ขายให้เลย")
    wide("crate", "ตกบนเรือ: ใส่ลังสีฟ้าให้เต็มก่อนขาย", "เต็มแล้วขับเรือกลับไปใกล้จุดขาย วาร์ปไปขาย แล้วขับกลับที่เดิม")
    acts(job("ขายปลาบนเรือตอนนี้", Hold.trip))
    wide("cage", "เอาปลาดีไปขุนในกระชังก่อนขาย", "เต็มแล้วแวะแพเรา ลงตัวดี เอาตัวที่โตครบเวลาไปขาย (อยู่บนเรือก็ขับไปให้)")
    wide("cageAll", "ขุนทุกรอบแม้แพอยู่ไกล", "ปิดไว้ = คิดให้ว่าแวะรอบนี้คุ้มไหม ไม่คุ้มก็ขายสด (ได้เงินไวกว่า)")
    acts(job("ขายปลาอ้วนในกระชังตอนนี้", function() return Cage.round(true) end))
    head("สั่งทำทันที"); acts(job("ขายปลาตอนนี้", Hold.any), goto_("ไปหาป้าขายปลา", market, 10))
    head("วนเรือ (เปิดตกปลา + ขายปลาเอง ด้วย)")
    wide("loop", "วนตกปลาด้วยเรืออัตโนมัติ", "เรียกเรือ > ขับไปจุดดีสุดของเรือขั้นนี้ > ตกจนเต็ม > กลับมาขาย > เติมน้ำมัน แล้ววนใหม่")
    pick(function() return "ไปเติมน้ำมันเมื่อเหลือ: " .. Cfg.fuelAt .. "%" end, function() Cfg.fuelAt = ({ [20] = 30, [30] = 40, [40] = 50 })[Cfg.fuelAt] or 20 end)
    acts(job("เติมน้ำมันเรือตอนนี้", function() local m = Hold.mine(); if not m then return false, "ต้องอยู่บนเรือของเราก่อน" end return Gas.fill(m) end))
    head("เรือ"); wide("boat", "ขึ้นเรือแล้วขับไปจุดตกปลาเอง", "นั่งที่คนขับแล้วไปเลย กดขับเองเมื่อไหร่ก็ยกเลิก")
    pick(function()
        if Cfg.boatTo ~= "auto" then return "จุดหมาย: " .. (Boat.NAME[Cfg.boatTo] or "?") end
        local id = Boat.best(Boat.seat() or Deck.under()); return "จุดหมาย: ได้เงินดีสุดอัตโนมัติ" .. (id and " (" .. Boat.NAME[id] .. ")" or "")
    end, function() Cfg.boatTo = Boat.ORDER[(table.find(Boat.ORDER, Cfg.boatTo) or 1) % #Boat.ORDER + 1] end)
    acts(job("ขับไปจุดหมายตอนนี้", function() return Boat.go(Cfg.boatTo) end))
    ------------------------------------------------ 3
    tab("อัปเกรด")
    head("ซื้อให้เองเมื่อเงินพอ"); pair({ "rod", "ซื้อเบ็ด", "ซื้อขั้นต่อไปเรื่อย ๆ" }, { "raft", "อัปแพ", "ถังใหญ่ขึ้น" })
    head("ซื้อครั้งเดียวตอนนี้")
    acts(job("ซื้อเบ็ดขั้นต่อไป", function() Up.wait.rod = nil; return Up.rod(), "เงินไม่พอ หรือเบ็ดเต็มขั้นแล้ว" end),
        job("อัปแพขั้นต่อไป", function() Up.wait.raft = nil; return Up.raft(), "เงินไม่พอ หรือแพเต็มขั้นแล้ว" end))
    head("จุติ"); wide("rebirth", "จุติเองเมื่อครบ (ของบางอย่างหาย)", "ย้อนกลับไม่ได้ อ่านในเกมก่อนว่าอะไรหาย")
    ------------------------------------------------ 3.5
    tab("ร้านค้า")
    head("ซื้อได้จากทุกที่ (กด 2 ครั้งเพื่อยืนยัน)")
    for i, it in Shop.list() do pick(function() return Shop.label(Shop.list()[i] or it) end, function() Shop.press(Shop.list()[i] or it) end) end
    head("เปิดหน้าต่างร้านของเกม (ต้องยืนอยู่)")
    local function win_(name, page, arg) return { name, function() Shop.open(name, page, arg) end } end
    acts(win_("ร้านเบ็ด", "shop", { shop = "rod_shop" }), win_("ร้านเรือ", "shop", { shop = "boat_shop" }))
    acts(win_("ร้านเมล็ดผัก", "gardenSeeds", {}), win_("ร้านอาหาร", "food", {}))
    acts(win_("ร้านของชำ", "shop", { shop = "grocery" }), win_("ร้านมอไซค์", "bikeShowroom", {}))
    ------------------------------------------------ 4
    tab("ไซปู + ผัก")
    head("ไซปู"); wide("trap", "ไซปู", "ซื้อไซ+เหยื่อ วาง แล้วกู้เองเมื่อมีปู")
    acts(job("วาง/กู้ไซรอบเดียว", function() Up.wait.trap = nil; return Trap.step(true) ~= nil, "ยังไม่มีไซที่พร้อมกู้ เงินไม่พอ หรือมือไม่ว่าง" end))
    head("สวนผักบนแพ"); wide("garden", "ปลูกผักอัตโนมัติ", "ปลูกทุกหลุมว่าง โตแล้วเก็บไปขาย ปลูกใหม่ (ซื้อเมล็ดด้วยเงินในเกม)")
    acts(job("ทำสวนผักรอบเดียว", function() Up.wait.garden = nil; return Veg.step(true) ~= nil, "ยังไม่มีผักให้เก็บหรือหลุมว่าง" end))
    ------------------------------------------------ 5
    tab("ขโมยสวน")
    head("เสี่ยงติดคุก: เปิด \"หนีเอง\" ในแท็บตำรวจ + คุก ไว้ด้วย"); wide("steal", "ขโมยสวน", "ตัด+แบกไปขายเอง จนโควตาวันนี้หมด")
    head("เลือกผลไม้"); pair({ "durian", "ทุเรียน", "สวนทุเรียน" }, { "sator", "สะตอ", "สวนสะตอ" }); wide("palm", "ปาล์ม", "สวนปาล์ม")
    head("มะพร้าว"); wide("coco", "ปีนมะพร้าว", "ปีน บิดลูก แล้วเอาไปขาย")
    head("สั่งทำทันที"); acts(job("ขายผลไม้ที่ถืออยู่", function() if attr("Carrying") == nil then return false, "ไม่ได้ถือผลไม้อยู่" end return Steal.sell() end))
    ------------------------------------------------ 6
    tab("ตำรวจ + คุก")
    head("หนี (ทำงานตอนขโมยหรือมีดาว)"); wide("flee", "หนีเอง", "ตำรวจ หมา เจ้าของสวน เข้าใกล้แล้วหนี")
    pick(function() return "หนีเมื่อเข้าใกล้: " .. Cfg.fleeAt .. " ม." end, function() local n = { [25] = 35, [35] = 50, [50] = 70 }; Cfg.fleeAt = n[Cfg.fleeAt] or 25 end)
    head("ติดคุก"); wide("bail", "ประกันตัวเอง", "ใช้บัตรก่อน ไม่มีค่อยจ่ายเงิน"); wide("pick", "สะเดาะกุญแจ", "พลาดแล้วโทษเพิ่ม")
    ------------------------------------------------ 7
    tab("ของฟรี")
    head("รับให้เอง"); pair({ "quest", "รางวัลเควส", "วัน/สัปดาห์/เดือน+โบนัส" }, { "daily", "หน้ารางวัล", "ล็อกอิน+เวลาเล่น" }); pair({ "mail", "กล่องจดหมาย", "รับของให้หมด" }, { "xmas", "กล่องคริสต์มาส", "เกล็ดหิมะครบแลก+เปิด" })
    local taking = false
    acts({ "รับทั้งหมดตอนนี้", function()
        if taking then return end
        taking = true
        for _, f in { Free.daily, Free.mail, Free.quests, Free.xmas } do local ok, e = pcall(f, true); if not ok then log("รับของฟรีพลาด: " .. trim(e), "bad") end end
        taking = false; log("เช็กของฟรีครบแล้ว", "ok")
    end })
    head("โค้ดแจกของ")
    local box = corner(mk("TextBox", { Position = UDim2.fromOffset(8, y), Size = UDim2.fromOffset(FW - 98, 34), BackgroundColor3 = Th.row, Text = "", PlaceholderText = "ใส่โค้ดแจกของ", TextSize = 13, Font = Md, TextColor3 = Th.text, PlaceholderColor3 = Th.dim, ClearTextOnFocus = false, BorderSizePixel = 0 }, L), 8)
    btn(L, "ใช้โค้ด", FW - 82, y, 90, 34, Th.row, function() local s = box.Text:gsub("%s", ""); if s ~= "" then box.Text = ""; Free.code(s) end end); y += 40
    ------------------------------------------------ 8
    tab("เดินทาง")
    pick(function() return Cfg.travel == "warp" and "เดินทาง: วาร์ป (ไว แต่เสี่ยงกว่า)" or "เดินทาง: เดิน (ช้า แต่เสี่ยงน้อยกว่า)" end,
        function() Cfg.travel = Cfg.travel == "warp" and "walk" or "warp"; Walk.snap, Walk.good, Walk.at = 0, 0, nil; Cfg.leg = 0 end)
    head("ไปที่ (ถือเบ็ดอยู่ ไปถึงแล้วจะตกตรงนั้นต่อ)")
    acts(goto_("ไปแพของเรา", function() local a = Home.anchor(); return a and a.Position end), goto_("ไปตลาดปลาใกล้สุด", market))
    acts(goto_("ไปร้านเมล็ดผัก", function() return SEEDS end), goto_("ไปที่รับซื้อผัก", function() return VEGBUY end))
    acts(goto_("ไปสวนทุเรียน", function() return SITES[1][2] end), goto_("ไปสวนสะตอ", function() return SITES[2][2] end))
    acts(goto_("ไปสวนปาล์ม", function() return SITES[3][2] end), goto_("ไปที่รับซื้อผลไม้", Steal.buyer, 14))
    ------------------------------------------------ 9
    tab("ตั้งค่า")
    head("ตอนเข้าเกม"); wide("auto", "รันแล้วเริ่มงานเองทันที", "ตกปลา+ขาย+วนเรือ ไม่ต้องกดอะไร ปิดถ้าอยากเลือกงานเอง"); pair({ "enter", "เข้าเกมเอง", "เลือกภาพเบาสุดให้" }, { "tutor", "ข้ามบทสอน", "ข้ามทั้งหมดเลย" }); wide("mini", "ย่อทุกหน้าต่างตอนเข้าเกม", "ย่อสคริปต์เหลือปุ่มกลม + ปิดหน้าต่าง/ป้ายอีเวนต์ที่เด้งขึ้นมา")
    head("ถ่ายคลิป: เปลี่ยนชื่อที่โชว์ (เห็นแค่บนจอเรา)")
    local nick = corner(mk("TextBox", { Position = UDim2.fromOffset(8, y), Size = UDim2.fromOffset(FW - 98, 34), BackgroundColor3 = Th.row, Text = Cfg.nick, PlaceholderText = "พิมพ์ชื่อที่อยากให้โชว์", TextSize = 13, Font = Md, TextColor3 = Th.text, PlaceholderColor3 = Th.dim, ClearTextOnFocus = false, BorderSizePixel = 0 }, L), 8)
    btn(L, "เปลี่ยน", FW - 82, y, 90, 34, Th.row, function() Nick.set(nick.Text); nick.Text = Cfg.nick end); y += 40
    acts({ "ใช้ชื่อจริง", function() nick.Text = ""; Nick.set("") end })
    head("ระบบกันพัง"); wide("float", "กันจมน้ำ", "มีพื้นใสรองเท้า เดินบนน้ำได้ ถ้ายังเปียกอยู่จะพากลับเรือ/ฝั่ง"); wide("smooth", "ระยะใกล้ให้เดินแทนวาร์ป", "ไม่เกิน 60 ม. เดินไม่ถึงค่อยวาร์ป")
    head("ทั่วไป"); wide("afk", "กันหลุด 20 นาที", "ยืนนานไม่หลุด")
    acts({ "ปิดสคริปต์", function() X.close() end })
    done(); open(1)

    task.spawn(function()
        while X.alive do
            pcall(function()
            local h = math.max((os.clock() - St.t0) / 3600, 0.01)
            statusL.Text = "ตอนนี้: " .. X.status
            info[1].Text = "เงิน ฿" .. comma(money()) .. "  •  ถัง " .. attr("BucketCount", 0) .. "/" .. attr("BucketCap", 6)
            local _, lv = Rod.best(); local nr = Up.rodNext()
            info[2].Text = "เบ็ดเลเวล " .. lv .. (nr and "  •  อันต่อไป ฿" .. comma(nr) or "  •  สูงสุดแล้ว")
            local rl = tonumber(attr("RaftLevel", 1)) or 1; local nx = Up.real or (G.Raft.Levels[rl + 1] or {}).cost
            info[3].Text = "แพเลเวล " .. rl .. (nx and "  •  ขั้นต่อไป ฿" .. comma(nx) or "")
            info[4].Text = "ได้ปลา " .. St.caught .. "  หลุด " .. St.lost .. "  •  ขายได้ ฿" .. comma(St.earned) .. " (฿" .. comma(St.earned / h) .. "/ชม.)"
            info[5].Text = (Free.gift or "รับของฟรีแล้ว " .. Free.got .. " อย่าง") .. "  •  " .. Free.quest
            info[6].Text = "สวน " .. Steal.n .. " ลูก ฿" .. comma(Steal.money) .. (Steal.time > 60 and " (฿" .. comma(Steal.money / Steal.time * 3600) .. "/ชม.)" or "") .. "  •  โควตา " .. comma(Steal.left()) .. "  หนี " .. Flee.n
            info[7].Text = Cage.text()
            local function line(l, e)
                l.Text = e and e[1] .. "  " .. e[2] or ""
                l.TextColor3 = e and (e[3] == "bad" and Th.bad or e[3] == "ok" and Th.ok or e[3] == "money" and Th.gold) or Th.dim
            end
            for i, l in rows do line(l, X.log[i]) end
            line(lastL, X.log[1])
            for _, p in paint do p() end
            end)
            task.wait(0.25)
        end
    end)
end
log(Cfg.auto and "เปิดสคริปต์แล้ว เริ่มตกปลาวนเรือให้เลย" or "เปิดสคริปต์แล้ว เลือกงานจากแท็บด้านซ้ายได้เลย", "ok")
tell("คนใต้ v" .. VERSION, Cfg.auto and "เริ่มตกปลาวนเรือให้แล้ว กดหยุดได้ในแท็บภาพรวม" or "พร้อมใช้แล้ว เลือกเปิดทีละอย่างในแต่ละแท็บ", 6)
