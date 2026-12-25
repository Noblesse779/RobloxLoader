--[[
    คนใต้เนทีฟ - ชาวใต้แท้ • สคริปต์ฟาร์ม + ไก่ตัน (ไทย)
    ใช้กับแมพ 129481103505596
    ทำงานเบื้องหลังทั้งหมด ไม่ยุ่งกับเมาส์/คีย์บอร์ด ไม่เปิดมินิเกมสู้ปลาบนจอ
    ปุ่มซ่อน/โชว์หน้าต่าง: RightShift (มือถือกดปุ่มกลมบนจอ)
]]
local VERSION = "1.1"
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
local function on(sig, fn) local c = sig:Connect(fn); table.insert(X.conns, c); return c end
local function trim(e) return (tostring(e):gsub("^.-:%d+: ", "")) end
local function say(s) X.status = s end
local function log(s, kind)
    table.insert(X.log, 1, { os.date("%H:%M"), s, kind })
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
    G.CageRim = maybe("CageRim"); G.Plots = maybe("Config", "Plots"); G.Orchard = maybe("Config", "Orchard"); G.Claim = maybe("OrchardClaim")
    G.Trunk = maybe("CoconutTrunk"); G.Climb = maybe("Config", "CoconutClimb"); G.Crab = maybe("Config", "CrabTrap"); G.Garden = maybe("Config", "Garden")
    G.Escape = maybe("Config", "JailEscape"); G.Tutor = maybe("Config", "Tutorial")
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
local function ask(name, ...) -- เรียกคำสั่งเกม 1 ครั้ง คืนตารางเสมอ (ช้าเกิน 12 วิ = ถือว่าไม่ตอบ จะได้ไม่ค้างทั้งสคริปต์)
    local a, out, me = table.pack(...), nil, coroutine.running()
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
    kaitun = false, fish = false, spot = "market", sell = false, rod = false, raft = false, rebirth = false, -- ปิดหมดไว้ก่อน จะได้ไม่ใช้เงินเองโดยไม่ได้สั่ง
    quest = false, daily = false, mail = false, afk = false,
    travel = "warp", enter = false, tutor = false, trap = false, garden = false, bail = false, flee = false, fleeAt = 35,
    steal = false, coco = false, pick = false, -- สามอันนี้เสี่ยง ไก่ตันไม่เปิดให้
}
pcall(function()
    if isfile and isfile(FILE) then
        for k, v in Http:JSONDecode(readfile(FILE)) do if Cfg[k] ~= nil and type(v) == type(Cfg[k]) then Cfg[k] = v end end
    end
end)
local function save() pcall(function() if writefile then writefile(FILE, Http:JSONEncode(Cfg)) end end) end
local function want(k) return Cfg.kaitun or Cfg[k] end -- ไก่ตัน = เปิดทุกอย่าง ยกเว้นที่ต้องติ๊กเอง: จุติ ขโมยสวน ปีนมะพร้าว สะเดาะกุญแจ
local Brain = { stand = nil, away = nil }
local St = { t0 = os.clock(), caught = 0, lost = 0, sold = 0, earned = 0 }

---------------------------------------------------------------- เดินทาง: วาร์ป หรือ เดิน (เลือกได้)
local Walk = { jump = 0, snap = 0, noWarp = false }
function Walk.warping() return Cfg.travel == "warp" and not Walk.noWarp end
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
function Walk.put(r, p) r.CFrame = CFrame.new(p) * (r.CFrame - r.CFrame.Position); r.AssemblyLinearVelocity = Vector3.zero end
function Walk.load(p) pcall(function() LP:RequestStreamAroundAsync(p, 5) end) end
function Walk.warp(to, near) -- true = ถึงแล้ว
    local _, h, r = char(); if not r then return false, "ตัวละครยังไม่เกิด" end
    if h.Sit then h.Sit = false; task.wait(0.4) end
    if flat(r.Position, to) > 150 then Walk.load(to) end
    local j, g, stop = Walk.jump, nil, os.clock() + 5
    repeat g = Walk.ground(to, near); if not g then task.wait(0.25) end until g or os.clock() > stop or not X.alive
    if not g then return false, "ไม่เจอพื้นให้ยืนตรงนั้น" end
    if Walk.jump ~= j then return false, "กำลังหนีอยู่" end
    _, _, r = char(); if not r then return false, "ตัวละครยังไม่เกิด" end
    Walk.put(r, g)
    task.wait(0.4)
    if Walk.jump ~= j then return false, "กำลังหนีอยู่" end
    _, _, r = char(); if not r then return false, "ตัวละครยังไม่เกิด" end
    if flat(r.Position, g) > 12 then -- เกมดึงตัวกลับ: ไม่ฝืน พอครบ 3 ครั้งกลับไปใช้เดิน
        Walk.snap += 1
        if Walk.snap >= 3 then Walk.noWarp = true; log("เกมดึงตัวกลับทุกครั้งที่วาร์ป เปลี่ยนเป็นเดินให้แทน", "bad") end
        return false, "เกมดึงตัวกลับ"
    end
    Walk.snap = 0
    return true
end
function Walk.go(to, near, why) -- true = ถึงแล้ว
    near = near or 4
    local stop, stuck, j = os.clock() + 90, 0, Walk.jump
    do
        local _, _, r = char()
        if r and Walk.warping() and (flat(r.Position, to) > math.max(near, 14) or math.abs(r.Position.Y - to.Y) > 10) then
            if why then say(why .. " (วาร์ป)") end
            local ok, e = Walk.warp(to, near)
            if ok then _, _, r = char(); if r and flat(r.Position, to) <= near then return true end end
            if Walk.jump ~= j then return false, e or "กำลังหนีอยู่" end
        end
    end
    while X.alive and os.clock() < stop do
        local _, h, r = char()
        if not r then return false, "ตัวละครยังไม่เกิด" end
        if Walk.jump ~= j then return false, "กำลังหนีอยู่" end
        if flat(r.Position, to) <= near then return true end
        if why then say(why .. " (อีก " .. math.floor(flat(r.Position, to)) .. " ม.)") end
        if h.Sit then h.Sit = false; task.wait(0.4) end
        local goal, far = to, flat(r.Position, to) > 400
        if far then goal = r.Position + (to - r.Position).Unit * 300; goal = rayDown(Vector3.new(goal.X, r.Position.Y, goal.Z), 60, 140) or goal end -- ไกลมาก: เดินเป็นช่วง
        local path = game:GetService("PathfindingService"):CreatePath({ AgentRadius = 2, AgentHeight = 5, AgentCanJump = true })
        local ok = pcall(path.ComputeAsync, path, r.Position, goal)
        local pts = ok and path.Status == Enum.PathStatus.Success and path:GetWaypoints() or nil
        if not pts then
            if flat(r.Position, to) > 60 then return false, Cfg.travel == "warp" and "ไปไม่ถึง" or "หาทางเดินไปไม่ได้ ลองเปลี่ยนเป็นวาร์ป" end
            pts = { { Position = to, Action = Enum.PathWaypointAction.Walk } }
        end
        for i, p in pts do
            if i > 1 or #pts == 1 then
                if p.Action == Enum.PathWaypointAction.Jump then h.Jump = true end
                h:MoveTo(p.Position)
                local t, moved = os.clock(), false
                while X.alive and os.clock() - t < 3 do
                    local _, _, r2 = char(); if not r2 then return false, "ตัวละครยังไม่เกิด" end
                    if Walk.jump ~= j then return false, "กำลังหนีอยู่" end
                    if flat(r2.Position, p.Position) < 2.5 then moved = true break end
                    if flat(r2.Position, to) <= near then h:MoveTo(r2.Position) return true end
                    task.wait(0.05)
                end
                if not moved then h.Jump = true; stuck += 1; break end
            end
        end
        if far then stop = math.max(stop, os.clock() + 60) end
        if stuck >= 5 then return false, "เดินติด" end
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
task.spawn(function()
    local did = {}
    while X.alive and Enter.busy() do
        if want("enter") then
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
end)

---------------------------------------------------------------- ตลาดปลา
local Mk = {}
function Mk.leave() -- โหมดตกตรงที่ยืน: จำที่เดิมไว้ ทำธุระเสร็จจะเดินกลับ
    local _, _, r = char()
    if r and Cfg.spot == "here" and not Brain.away then Brain.away = r.Position end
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
function Rod.hold()
    local c, h = char()
    if not c then return nil end
    local t = Rod.best()
    if not t then return nil end
    if t.Parent ~= c then
        h:EquipTool(t)
        local stop = os.clock() + 2
        while t.Parent ~= c and os.clock() < stop do task.wait() end
    end
    return t.Parent == c and t or nil
end
local Spot = { bad = {} }
function Spot.aim(from, rod) -- หาทิศ+แรงโยนที่ลงน้ำจริง ด้วยกฎเดียวกับเกม
    local lv = G.Rods.get(tonumber(rod:GetAttribute("RodLevel")) or 1)
    local ignore = G.Cast.defaultIgnore()
    local zones = workspace:FindFirstChild("Map") and workspace.Map:FindFirstChild("Zones")
    if zones then table.insert(ignore, zones) end
    local lines = workspace:FindFirstChild("FishingLines"); if lines then table.insert(ignore, lines) end
    local rp = RaycastParams.new()
    rp.FilterType = Enum.RaycastFilterType.Exclude; rp.FilterDescendantsInstances = ignore; rp.IgnoreWater = true; rp.RespectCanCollide = true
    local clear = tonumber(G.Fishing.WATER_CLEARANCE) or 0.5
    for _, power in { 1, 0.75, 0.5, 0.25 } do
        for i = 0, 15 do
            local a = i * math.pi / 8
            local dir = Vector3.new(math.cos(a), 0, math.sin(a))
            local at = from + dir * (lv.cast.min + (lv.cast.max - lv.cast.min) * power)
            local y = G.Water.getHeight(at.X, at.Z)
            local hit = workspace:Raycast(Vector3.new(at.X, y + 60, at.Z), Vector3.new(0, -120, 0), rp)
            if not (hit and hit.Position.Y > y + clear) then
                local land = Vector3.new(at.X, y, at.Z)
                if not G.Cast.pathBlocked(from + Vector3.new(0, 1.5, 0), dir, land, ignore) then
                    local okb, sure = true, true
                    if G.CastBoat then okb, sure = pcall(G.CastBoat.sure, LP, land) end
                    if not okb or sure then return dir, power, land end
                end
            end
        end
    end
end
function Spot.key(p) return math.floor(p.X / 3) .. ":" .. math.floor(p.Z / 3) end
function Spot.find(sell, rod) -- ที่ยืนใกล้คนรับซื้อ ที่โยนลงทะเลได้ จะได้ตกแล้วขายโดยไม่ต้องเดิน
    local _, _, r = char(); if not r then return nil end
    local rp = RaycastParams.new()
    rp.FilterType = Enum.RaycastFilterType.Exclude; rp.FilterDescendantsInstances = G.Cast.defaultIgnore(); rp.IgnoreWater = true; rp.RespectCanCollide = true
    for ring = 4, SELL_IN - 4, 3 do
        for i = 0, 11 do
            local a = i * math.pi / 6 + ring
            local p = sell + Vector3.new(math.cos(a) * ring, 0, math.sin(a) * ring)
            if not Spot.bad[Spot.key(p)] then
                local hit = workspace:Raycast(p + Vector3.new(0, 7, 0), Vector3.new(0, -12, 0), rp)
                if hit and hit.Normal.Y > 0.9 and math.abs(hit.Position.Y - sell.Y) < 3 and hit.Position.Y > G.Water.getHeight(p.X, p.Z) + 1 then
                    local stand = hit.Position + Vector3.new(0, 3, 0)
                    if not G.Cast.indoors(stand + Vector3.new(0, 1.5, 0)) and Spot.aim(stand, rod) then return stand end
                end
            end
        end
        task.wait()
    end
end

---------------------------------------------------------------- ตกปลา
local F = { cast = nil, bite = nil, over = nil, params = nil, last = 0, fails = 0 }
on(G.Remotes.get("FishingEvent").OnClientEvent, function(kind, d)
    d = type(d) == "table" and d or {}
    if kind == "Bite" then F.bite = d.castId
    elseif kind == "Lost" or kind == "Ended" then
        if d.castId == F.cast then F.over = d.key or "FISH_LOST" end
    elseif kind == "Dart" then
        if d.castId == F.cast and F.params and F.params.sur == nil and type(d.to) == "number" then F.params.sur = { to = d.to } end
    elseif kind == "Caught" and type(d.fish) == "table" then
        local s = G.Fish.Species[d.fish.species]
        St.caught += 1
        local name = s and words(s.nameKey) or tostring(d.fish.species)
        log("ได้ " .. name .. " " .. tostring(d.fish.weightKg or "?") .. " กก.", "ok")
        if s and s.illegal then -- ปลาผิดกฎหมาย: ปล่อยเสมอ เก็บไว้โดนจับ
            task.spawn(function() local r = ask("IllegalChoice", d.fish.id, "Release"); if r.ok then log("ปล่อย " .. name .. " (ปลาผิดกฎหมาย)") end end)
        end
    end
end)
function F.hold(sim) -- คนคุมคันเบ็ด: เล็งกลางแถบให้ทับปลา โดยเผื่อแรงเฉื่อยของแถบ
    local center = sim.zonePos + sim.zs / 2 + sim.zoneVel * 0.2
    return center < sim.shown
end
function F.fight(id, params) -- เล่นมินิเกมด้วยตัวจำลองของเกมเอง ตามเวลาจริง ไม่เปิดหน้าจอมินิเกม
    F.params = params
    local sim, trace, hold = G.Sim.new(params), {}, false
    local max, bank, result = G.Sim.maxSteps(params), 0, nil
    while X.alive and result == nil and not F.over do
        bank += math.min(Run.Heartbeat:Wait(), G.Sim.MAX_FRAME)
        while bank >= G.Sim.STEP and result == nil do
            bank -= G.Sim.STEP
            local h = F.hold(sim)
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
    local r = ask("MinigameResult", id, result, trace, sim.steps, dart)
    return result and r.ok, not result and sim.broken and "ปลาแรงเกินเบ็ด สายขาด" or nil
end
function F.once(rod) -- โยน 1 ครั้ง คืน true ถ้าได้ปลา, หรือ false + เหตุผล
    local c, _, r = char()
    if not c then return false, "รอตัวละครเกิด" end
    local ok, why = pcall(G.Cast.why, LP, c, nil, G.Cast.nearHole(r.Position))
    if ok and why then return false, words(why), why end
    local dir, power = Spot.aim(r.Position, rod)
    if G.Cast.nearHole(r.Position) then dir, power = r.CFrame.LookVector * Vector3.new(1, 0, 1), 0.5 end
    if not dir then return false, "ตรงนี้โยนไม่ลงน้ำ", "NO_WATER" end
    local rest = (tonumber(G.Fishing.CAST_COOLDOWN) or 1) + 0.1 - (os.clock() - F.last)
    if rest > 0 then task.wait(rest) end
    F.cast, F.bite, F.over = nil, nil, nil
    r.CFrame = CFrame.lookAt(r.Position, r.Position + dir)
    say("กำลังโยนเบ็ด")
    G.Remotes.get("FishCharge"):FireServer(true)
    task.wait(power * (tonumber(G.Fishing.CHARGE_TIME) or 1.2))
    local a = ask("CastLine", power, dir)
    F.last = os.clock()
    local id = a.ok and type(a.args) == "table" and a.args.castId
    if not id then G.Remotes.get("FishCharge"):FireServer(false); return false, words(a.key, a.args), a.key end
    F.cast = id
    say("รอปลากินเบ็ด")
    local stop = os.clock() + 75
    while X.alive and F.bite ~= id and not F.over and os.clock() < stop do
        if rod.Parent ~= LP.Character then ask("CancelCast"); F.cast = nil; return false, "เบ็ดหลุดมือ" end
        if rod:GetAttribute("CastState") == "Bite" then break end
        if not (want("fish") or Brain.tutFish) then ask("CancelCast"); F.cast = nil; return false, "ปิดตกปลาแล้ว" end
        task.wait()
    end
    if not X.alive then ask("CancelCast"); return false, "ปิดสคริปต์แล้ว" end
    if F.over then local k = F.over; F.cast = nil; return false, words(k) end
    if os.clock() >= stop then ask("CancelCast"); F.cast = nil; return false, "รอนานเกินไป โยนใหม่" end
    local hk = ask("HookFish", id)
    local params = hk.ok and type(hk.args) == "table" and hk.args.params
    if not params then F.cast = nil; return false, words(hk.key, hk.args) end
    say("กำลังสู้ปลา")
    local won, lost = F.fight(id, params)
    F.cast = nil
    if not won then St.lost += 1 end
    return won, not won and (lost or "ปลาหลุด") or nil
end

---------------------------------------------------------------- ขาย
local Sell = { at = 0 }
local function held() local c = LP.Character; return c and c:FindFirstChild("HeldFish") end
function Sell.full() return (tonumber(attr("BucketCount", 0)) or 0) >= (tonumber(attr("BucketCap", 6)) or 6) end
function Sell.any() return (tonumber(attr("BucketCount", 0)) or 0) > 0 or held() ~= nil end
function Sell.now() -- ขายทุกอย่างที่ขายได้ในครั้งเดียว
    if os.clock() - Sell.at < 1.5 then task.wait(1.5) end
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
    if #fish + #crab == 0 then return false, "ไม่มีของที่ขายได้" end
    local r = ask("FishFlow", "SellAll", fish, crab)
    if not r.ok then return false, words(r.key, r.args) end
    local got = type(r.data) == "table" and tonumber(r.data.money) or 0
    St.sold += #fish; St.earned += got
    log("ขาย " .. (#fish + #crab) .. " รายการ ได้ ฿" .. comma(got), "money")
    return true
end
function Sell.trip() -- เดินไปขายถ้าอยู่ไกล
    local at, d = Mk.near()
    if not at then return false, "ไม่เจอตลาด" end
    if d > SELL_IN then
        Mk.leave()
        local ok, why = Walk.go(at, 12, "เดินไปขายปลา")
        if not ok then return false, why end
    end
    say("กำลังขายปลา")
    return Sell.now()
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
    if r.ok then log("ซื้อเบ็ดเลเวล " .. (lv + 1) .. " แล้ว", "ok"); task.wait(1) else log("ซื้อเบ็ดไม่ได้: " .. words(r.key, r.args), "bad"); Up.wait.rod = os.clock() + 120 end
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
        if type(d) ~= "table" then Up.wait.cost = os.clock() + 600 end
        Up.real = type(d) == "table" and tonumber(d.raftLevel or lv) == lv and tonumber(d.nextCost) or nil
    end
    return Up.real or tonumber(n.cost)
end
function Up.raft()
    local lv, cost = tonumber(attr("RaftLevel", 1)) or 1, Up.cost()
    if not cost or money() < cost or not rest("raft", 30) then return false end
    local r = ask("UpgradeRaft")
    if r.ok then log("อัปแพเป็นเลเวล " .. (lv + 1) .. " แล้ว", "ok") else log("อัปแพไม่ได้: " .. words(r.key, r.args), "bad"); Up.wait.raft = os.clock() + 300 end
    Up.costLv = nil
    return true
end
function Up.rebirth()
    if not Cfg.rebirth or not rest("rebirth", 60) then return false end
    local s = ask("Rebirth", "State")
    local d = s.ok and s.data
    if type(d) ~= "table" or not d.enabled or d.full or not d.ready then return false end
    if Sell.any() then Sell.trip() end
    local r = ask("Rebirth", "Do", d.n)
    log(r.ok and "จุติแล้ว!" or "จุติไม่ได้: " .. words(r.key, r.args), r.ok and "ok" or "bad")
    if not r.ok then Up.wait.rebirth = os.clock() + 600 end
    return true
end

---------------------------------------------------------------- ของฟรี + เควส (ไม่ต้องเดิน ทำขนานไปกับตกปลา)
local Free = { quest = "ยังไม่ได้เช็ก" }
function Free.quests()
    local r = ask("QuestAction", "Get")
    local d = r.data
    if type(d) ~= "table" then return end
    local list, done = d.list or {}, 0
    for i, q in list do
        if q.done and not q.claimed then
            local c = ask("QuestAction", "Claim", i)
            if c.ok then log("รับรางวัลเควสที่ " .. i, "ok"); q.claimed = true end
            task.wait(0.6)
        end
        if q.claimed then done += 1 end
    end
    for _, k in { "bonus", "week" } do
        local b = d[k]
        if type(b) == "table" and b.ready and not b.claimed then if ask("QuestAction", "Claim", k).ok then log("รับโบนัสเควส", "ok") end; task.wait(0.6) end
    end
    Free.quest = "เควสวันนี้รับแล้ว " .. done .. "/" .. #list
end
function Free.daily()
    local r = ask("DailyAction", "Get")
    local d = r.data
    if type(d) ~= "table" then return end
    if type(d.login) == "table" and not d.login.claimedToday then if ask("DailyAction", "Claim").ok then log("รับของล็อกอินรายวัน", "ok") end; task.wait(0.6) end
    if type(d.play) == "table" and d.play.ready and not d.play.done then if ask("DailyAction", "ClaimPlay").ok then log("รับของเวลาออนไลน์", "ok") end end
end
function Free.mail()
    local r = ask("MailAction", "List")
    if not (r.ok and type(r.letters) == "table") then return end
    for _, m in r.letters do
        if type(m.items) == "table" and #m.items > 0 and not m.claimed then
            task.wait(0.4)
            if ask("MailAction", "ClaimAll").ok then log("รับของในกล่องจดหมาย", "ok") end
            return
        end
    end
end
function Free.code(text)
    local r = ask("RedeemAction", "Try", text)
    log(r.ok and "ใช้โค้ด " .. text .. " สำเร็จ" or "โค้ด " .. text .. ": " .. words(r.key, r.args), r.ok and "ok" or "bad")
end
task.spawn(function()
    task.wait(4)
    while X.alive do
        for _, j in { { "daily", Free.daily }, { "mail", Free.mail }, { "quest", Free.quests } } do
            if X.alive and want(j[1]) then
                local ok, e = pcall(j[2])
                if not ok then log("รับของฟรีพลาด: " .. trim(e), "bad") end
                task.wait(1)
            end
        end
        task.wait(60)
    end
end)
on(LP.Idled, function()
    if not want("afk") then return end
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
function Home.rim() -- ขอบกระชังที่เกมให้ยืน, ยืนอยู่แล้วหรือยัง
    if not G.CageRim then return nil end
    local _, _, r = char(); if not r then return nil end
    local i, _, a, list = G.CageRim.mine(LP)
    if not (a and list and #list > 0) then return nil end
    if i then return r.Position, true end
    local raft = G.Plots and a.Parent and a.Parent:FindFirstChild(G.Plots.RAFT_INSTANCE_NAME)
    local half, at = G.CageRim.half(raft), a.CFrame:PointToObjectSpace(r.Position)
    local spot = list[1]
    local e = G.CageRim.point(at, spot, half)
    local out = Vector3.new(e.X - spot.X, 0, e.Z - spot.Z)
    out = out.Magnitude > 0.001 and out.Unit or Vector3.new(0, 0, 1)
    return a.CFrame * (Vector3.new(e.X, G.CageRim.DECK_Y, e.Z) + out * (G.CageRim.INSET + 1.5)), false
end
function Home.goRim(why)
    local p, ok = Home.rim()
    if ok then return true end
    if not p then
        local a = Home.anchor(); if not a then return false, "ไม่เจอแพของเรา" end
        Walk.load(a.Position); p, ok = Home.rim()
        if not p then return false, "ไม่เจอกระชังของเรา" end
    end
    Mk.leave()
    local went, e = Walk.go(p, 2.5, why)
    task.wait(0.3)
    local _, now = Home.rim()
    if now then return true end
    return false, went and "ยืนไม่ถึงขอบกระชัง" or e
end
local function hold(test) -- หยิบของในกระเป๋ามาถือ
    local c, h = char(); if not c then return nil end
    for _, box in { c, LP:FindFirstChild("Backpack") } do
        for _, t in box:GetChildren() do
            if t:IsA("Tool") and test(t) then
                if t.Parent ~= c then h:EquipTool(t); local stop = os.clock() + 2; while t.Parent ~= c and os.clock() < stop do task.wait() end end
                return t.Parent == c and t or nil
            end
        end
    end
end
local function empty() local _, h = char(); if h then h:UnequipTools(); task.wait(0.2) end end
local function named(n) return function(t) return t.Name == n end end
local function fail(k, sec, why) Up.wait[k] = os.clock() + sec; if why then log(why, "bad") end return true end
local function ready(k) return (Up.wait[k] or 0) <= os.clock() end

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
    Walk.put(r, best)
    if os.clock() - (Flee.told or -99) > 20 then Flee.told = os.clock(); log("วาร์ปหนี" .. who .. " (รวม " .. Flee.n .. " ครั้ง)", "ok") end
    return true
end
function Flee.stuck() return attr("Jailed", false) == true or attr("Cuffed", false) == true or attr("GunKnocked", false) == true or tostring(attr("ArrestState", "")) ~= "" end
local Steal = { on = false, bad = {}, n = 0, money = 0, time = 0 }
task.spawn(function() -- เฝ้าระวังตลอดตอนขโมย หรือมีดาว
    while X.alive do
        pcall(function()
            local _, h, r = char()
            local hot = Steal.on or (tonumber(attr("WantedStars", 0)) or 0) > 0 or attr("ThiefTag", false) == true
            if not (r and hot and want("flee")) or Flee.stuck() then Flee.near, Flee.hp = nil, nil return end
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
local SITES = { { "Durian", Vector3.new(225, 7, 990) }, { "Sator", Vector3.new(-186, 8, 960) }, { "Palm", Vector3.new(-56, 8, 940) } }
local BUYER = Vector3.new(-670, 12, 1272)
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
        if (ty == "Durian" or ty == "Sator" or ty == "Palm") and typeof(tip) == "Vector3" and tip.Y > -5 and not m:GetAttribute("Cutting") and not m:GetAttribute("ClimbOnly")
            and (Steal.bad[m.Name] or 0) < os.clock() and flat(tip, Vector3.new(375, 0, 575)) > 80 and Flee.gap(tip, list) > safe then
            local s = Steal.worth(m) / (1 + flat(r.Position, tip) / (Walk.warping() and 4000 or 200))
            if s > score then best, score = m, s end
        end
    end
    return best
end
function Steal.stand(m, t) -- จุดยืนที่เอื้อมถึงขั้ว
    local tip, reach = m:GetAttribute("Tip"), t.reach - 0.8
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
        Steal.site = (Steal.site or 0) % #SITES + 1
        local s = SITES[Steal.site]
        Walk.load(s[2]); task.wait(0.5)
        m = Steal.pick(Flee.threats())
        if not m then
            Steal.miss = (Steal.miss or 0) + 1
            say("ยังไม่มีผลไม้ที่ปลอดภัย หาสวนถัดไป")
            if Steal.miss >= #SITES * 2 then Steal.miss = 0; fail("steal", 120, "ตอนนี้ไม่มีผลไม้ให้เก็บ พักแล้วค่อยมาใหม่") end
            return 1
        end
    end
    Steal.miss = 0
    local t = G.Orchard.Types[m:GetAttribute("TreeType")]
    local at = Steal.stand(m, t)
    if not at then Walk.load(m:GetAttribute("Tip")); at = Steal.stand(m, t) end
    if not at then Steal.bad[m.Name] = os.clock() + 300 return 0.1 end
    local ok, why = Walk.go(at, 1.5, "ไปเก็บ" .. words(t.nameKey))
    if not ok then Steal.bad[m.Name] = os.clock() + 60; say(tostring(why)) return 0.5 end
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
    if not (a.ok and type(a.args) == "table") then Steal.bad[name] = os.clock() + 120; say(words(a.key, a.args)); log("ตัดไม่ได้: " .. words(a.key, a.args), "bad") return 1 end
    local stop = os.clock() + (tonumber(a.args.cutTime) or 4) + 0.1
    while X.alive and os.clock() < stop and Walk.jump == j and char() do task.wait(0.05) end
    if Walk.jump ~= j or not X.alive or not char() then
        ask("CancelCut"); Steal.cut = (Steal.cut or 0) + 1
        if Steal.cut >= 6 then Steal.cut = 0; fail("steal", 180, "โดนไล่ตลอดจนตัดไม่ได้ พักขโมย 3 นาที") end
        return 0.5
    end
    local f = ask("FinishCut", name)
    if not f.ok then Steal.bad[name] = os.clock() + 60; say(words(f.key, f.args)) return 0.8 end
    Steal.n += 1; Steal.cut = 0
    stop = os.clock() + 1.5; while attr("Carrying") == nil and os.clock() < stop do task.wait(0.05) end
    if attr("Carrying") == nil then ask("PickUpFruit", name); task.wait(0.4) end
    return 0.1
end
function Steal.step() -- nil = ไม่มีอะไรทำ ไปตกปลาต่อ
    if not Cfg.steal or not G.Orchard or not ready("steal") then return nil end
    if attr("TutorialNoSteal", false) == true then return nil end
    if Steal.left() <= 0 and attr("Carrying") == nil then return fail("steal", 600, "โควตาขายผลไม้วันนี้หมดแล้ว กลับไปตกปลา") and nil end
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
    if attr("TutorialNoSteal", false) == true then return nil end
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
        if not got.ok then Steal.bad[n.Name] = os.clock() + 120 end
        task.wait(0.4); return 0.1
    end
    local f = workspace; for _, k in G.Climb.TREE_FOLDER do f = f and f:FindFirstChild(k) end
    local tree
    for _, m in f and f:GetChildren() or {} do if (tonumber(m:GetAttribute("CoconutsUp")) or 0) > 0 and (Steal.bad[m.Name] or 0) < os.clock() and G.Trunk.climbable(m) then tree = m break end end
    if not tree then fail("coco", 180, "มะพร้าวบนต้นหมด รอออกลูกใหม่") return nil end
    Steal.bad[tree.Name] = os.clock() + 60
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
function Trap.step(now) -- now = บทสอนสั่งให้ทำเลย
    if not (want("trap") or now) or not G.Crab or held() or not (ready("trap") or now) then return nil end
    local list, ok, why = Trap.mine(), nil, nil
    if #list == 0 then
        if not now and money() < 1000 and (tonumber(attr("CrabTrapsOwned", 0)) or 0) == 0 then return nil end
        ok, why = Trap.drop()
        if ok then Up.wait.trap = os.clock() + (now and 5 or 300) end
    else
        for _, m in list do if (tonumber(m:GetAttribute("Items")) or 0) >= (now and 1 or 2) and m:GetAttribute("State") == "Deployed" then ok, why = Trap.pull(m) break end end
        if ok == nil then Up.wait.trap = os.clock() + 20; return now and 1 or nil end
    end
    if ok then Trap.miss = 0; return 0.5 end
    Trap.miss += 1
    if attr("Carrying") == "Trap" then Trap.back() end
    fail("trap", Trap.miss >= 3 and 1800 or 300, "ไซปู: " .. tostring(why))
    return 1, true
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
function Veg.choose(have) -- มีเมล็ดอยู่แล้วใช้ก่อน ไม่งั้นเลือกที่กำไรดีสุดที่ไม่กินเงินเกินหนึ่งในสาม
    local list = {}
    for _, p in G.Garden.PLANTS do
        local own = type(have) == "table" and (tonumber(have[p.id]) or 0) > 0
        if own or ((p.tier == "Common" or p.tier == "Uncommon" or p.tier == "Rare") and p.seed <= money() / 3) then table.insert(list, { p, own, Veg.rate(p) * (own and 100 or 1) }) end
    end
    table.sort(list, function(a, b) return a[3] > b[3] end)
    return list
end
function Veg.step()
    if not want("garden") or not G.Garden or held() or not rest("garden", 60) then return nil end
    local spots = Veg.spots(); if #spots == 0 then return nil end
    local todo, blank = {}, {}
    for _, s in spots do
        local st = s[2]:GetAttribute("Stage")
        if s[2]:GetAttribute("PlantId") == nil then table.insert(blank, s) elseif st == "Stage3" then table.insert(todo, s) end
    end
    if #todo + #blank == 0 then return nil end
    local d = ask("GardenAction", "Get").data
    Mk.leave()
    local cut = 0
    for _, s in todo do
        local ok = Walk.go(s[2].Position, 5, "ไปเก็บผัก"); if not ok then break end
        local r = ask("GardenAction", "Harvest", s[1]); if r.ok then cut += 1 else log("เก็บผักไม่ได้: " .. words(r.key, r.args), "bad") end
        task.wait(0.5)
    end
    local lost
    if #blank > 0 then
        local have = type(d) == "table" and d.seeds
        local tried = 0
        for _, c in Veg.choose(have) do
            if tried >= 3 then break end
            local p, okb = c[1], c[2]
            if not okb then
                local ok, why = Walk.go(SEEDS, 10, "ไปซื้อเมล็ดผัก"); if not ok then lost = "ไปร้านเมล็ดไม่ได้: " .. tostring(why) break end
                tried += 1; local b = ask("GardenAction", "Buy", p.id, 1); okb = b.ok; lost = not okb and "ซื้อเมล็ดผักไม่ได้: " .. words(b.key, b.args) or nil; task.wait(0.5)
            end
            if okb then
                local s = table.remove(blank, 1)
                if Walk.go(s[2].Position, 5, "ไปปลูกผัก") then local r = ask("GardenAction", "Plant", s[1], p.id); log(r.ok and "ปลูก" .. words(p.nameKey) .. "แล้ว" or "ปลูกไม่ได้: " .. words(r.key, r.args), r.ok and "ok" or "bad"); if not r.ok then break end end
                break -- หลุมที่เหลือทำรอบหน้า
            end
        end
        if lost then fail("garden", 1200, lost) end
    end
    if cut > 0 and Walk.go(VEGBUY, 10, "เอาผักไปขาย") then
        local before = money(); local r = ask("GardenAction", "SellAll"); task.wait(0.8)
        local got = math.max(money() - before, 0); St.earned += got
        log(r.ok and "ขายผัก ได้ ฿" .. comma(got) or "ขายผักไม่ได้: " .. words(r.key, r.args), r.ok and "money" or "bad")
    end
    return 0.5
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
        fail("steal", math.min(300 * Steal.caught, 1800), "โดนจับตอนขโมย พักขโมย " .. math.min(5 * Steal.caught, 30) .. " นาที"); Up.wait.coco = Up.wait.steal
    end
    local left = tonumber(attr("JailRemaining", 0)) or 0
    say("ติดคุกอยู่ เหลือ " .. math.floor(left) .. " วิ")
    if want("bail") and rest("bail", 20) then
        if (tonumber(attr("CouponBail", 0)) or 0) > 0 then local r = ask("CouponUse", "Bail"); log(r.ok and "ใช้บัตรประกันตัวแล้ว" or "ใช้บัตรประกันตัวไม่ได้: " .. words(r.key, r.args), r.ok and "ok" or "bad"); if r.ok then return 3 end end
        local cost = tonumber(attr("BailCost", 0)) or 0
        if cost > 0 and left > 45 and money() >= cost * 3 then local r = ask("JailPayBail"); log(r.ok and "จ่ายค่าประกัน ฿" .. comma(cost) or "จ่ายค่าประกันไม่ได้: " .. words(r.key, r.args), r.ok and "ok" or "bad"); if r.ok then return 3 end end
    end
    if Cfg.pick and G.Escape and left > 30 and rest("pick", 60) then local ok, why = Jail.pick(); log(ok and "สะเดาะกุญแจออกมาได้" or tostring(why), ok and "ok" or "bad") return 2 end
    return 3
end

---------------------------------------------------------------- บทสอน: ทำตามลำดับของเกมจริง ช่วงไหนไม่ผ่าน 3 รอบค่อยกดข้ามเฉพาะช่วงนั้น
local Tut = { d = nil, at = -99, tries = {}, name = "" }
local PARTS = { -- งาน, ชื่อปุ่มข้ามของเกม, คำอธิบาย
    { "fish", "first", "ตกปลาตัวแรก" }, { "cage", "first", "เทปลาลงกระชัง" }, { "feed", "feed", "ให้อาหารปลา" }, { "load", "load", "ขายปลาอ้วน" },
    { "trap_buy", "trap", "ซื้อไซปู" }, { "fuel", "s_fuel", "เติมน้ำมัน" }, { "post_boat", "boat", "ขับเรือ" }, { "trap_pull", "crab", "กู้ไซปู" },
}
function Tut.get(force)
    if not force and os.clock() - Tut.at < 4 then return Tut.d end
    Tut.at = os.clock()
    local r = ask("TutorialAction", "Get")
    if type(r.data) == "table" then Tut.d = r.data end
    return Tut.d
end
function Tut.skip(p)
    local r = ask("TutorialAction", "Skip", p[2])
    if r.key == "TOO_FAST" then task.wait(0.5); r = ask("TutorialAction", "Skip", p[2]) end
    log("ข้ามบทสอนช่วง " .. p[3], r.ok ~= false and "ok" or "bad"); Tut.at = -99
end
function Tut.now() -- ช่วงที่ต้องทำตอนนี้
    local d = Tut.get(); if not d then return nil end
    local done, skip = type(d.done) == "table" and d.done or {}, type(d.skip) == "table" and d.skip or {}
    if d.enabled ~= true or d.old or d.off or done.raft or skip.story or skip.raftgoal then return nil end
    for _, p in PARTS do if not done[p[1]] and not skip[p[2]] and not (p[1] == "trap_pull" and skip.trap) then return p end end
end
local Do = {}
function Do.cage()
    if (tonumber(attr("BucketCount", 0)) or 0) == 0 then Brain.tutFish = true return "fish" end
    local ok, why = Home.goRim("เอาปลาไปเทลงกระชัง"); if not ok then return false, why end
    if not hold(named("Fish bucket")) then return false, "ไม่เจอถังใส่ปลา" end
    local stop = os.clock() + 4
    while not tostring(attr("BucketPourTarget", "")):find("^cage") and os.clock() < stop do task.wait(0.1) end
    local r = ask("FishBucket", "Pour"); return r.ok, words(r.key, r.args)
end
function Do.feed()
    local ok, why = Home.goRim("ไปให้อาหารปลา"); if not ok then return false, why end
    empty()
    local r = ask("FeedCage", attr("PlotIndex"), (G.CageRim.mine(LP)) or 1); return r.ok, words(r.key, r.args)
end
function Do.load()
    if attr("Carrying") == nil then
        local ok, why = Home.goRim("ไปยกลังปลา"); if not ok then return false, why end
        empty()
        local stop = os.clock() + 25 -- เกมเร่งให้ปลาอ้วนตอนบทสอน
        while X.alive and os.clock() < stop do
            local s = ask("GetState").data
            if type(s) == "table" and (tonumber(s.readyCount) or 0) > 0 then break end
            say("รอปลาในกระชังอ้วน"); task.wait(2)
        end
        local r = ask("LoadBike"); task.wait(0.5)
        if attr("Carrying") == nil then return false, words(r.key, r.args) end
    end
    local ok, why = Walk.go((Mk.near()), 10, "แบกลังปลาไปขาย"); if not ok then return false, why end
    return Sell.now()
end
function Do.trap_buy()
    local ok, why = Trap.buy(); if not ok then return false, why end
    return Trap.bait()
end
function Do.fuel(p) Tut.skip(p) return true end -- ต้องขี่รถจริง สคริปต์ไม่ขับแทน
Do.post_boat = Do.fuel
function Do.trap_pull(p)
    local s, bad = Trap.step(true)
    return not bad and s ~= nil, "วาง/กู้ไซปูไม่สำเร็จ"
end
function Tut.step() -- nil = จบแล้ว/ไปฟาร์มปกติ
    Brain.tutFish = false
    if not want("tutor") or attr("TutorialStory", false) ~= true then Tut.name = "" return nil end
    local p = Tut.now()
    if not p then Tut.name = Tut.d and "เหลือแค่เก็บเงินอัปแพ" or "" return nil end
    Tut.name = p[3]
    if p[1] == "fish" then Brain.tutFish = true return nil end
    if held() then return nil end
    say("บทสอน: " .. p[3])
    local before = Walk.jump
    local ok, why = Do[p[1]](p)
    if ok == "fish" then return nil end
    Tut.at = -99
    task.wait(1)
    local again = Tut.now()
    if again ~= p then if (again == nil or again[1] ~= p[1]) and p[1] ~= "fuel" and p[1] ~= "post_boat" then log("ผ่านบทสอน: " .. p[3], "ok") end return 0.3 end
    if Walk.jump ~= before then return 1 end
    -- งานที่ต้องทำหลายรอบ (ไซปู/ลังปลา) สำเร็จแต่ยังไม่จบ ให้เวลามากกว่า
    Tut.tries[p[1]] = (Tut.tries[p[1]] or 0) + (ok and 0.2 or 1)
    if not ok then log("บทสอน " .. p[3] .. ": " .. tostring(why), "bad") end
    if Tut.tries[p[1]] >= 3 then Tut.skip(p) end
    return 2
end

---------------------------------------------------------------- ตัวคุมหลัก: ทำทีละอย่างเรียงตามความสำคัญ
function Brain.step()
    local c, _, r = char()
    if not c then say("รอตัวละครเกิด") return 1 end
    if Enter.busy() then say("กำลังเข้าเกม") return 0.5 end
    if attr("Jailed", false) == true then return Jail.step() end
    if Flee.stuck() then say("โดนจับ/โดนยิงล้ม รอก่อน") return 1 end
    -- 0) บทสอนมาก่อน จบแล้วค่อยฟาร์มปกติ
    local z = Tut.step(); if z then return z end
    local fishing, atMarket = want("fish") or Brain.tutFish, Cfg.spot == "market"
    if attr("Carrying") == "FishCrate" and want("sell") then local ok, why = Sell.trip(); if not ok then say("ขายลังปลาไม่ได้: " .. tostring(why)) return 5 end return 0.5 end
    -- 1) ปลาในมือ/ถังเต็ม ต้องจัดการก่อน ไม่งั้นโยนต่อไม่ได้
    if held() then
        if Brain.tutFish and ask("FishBucket", "Put").ok then return 0.6 end -- บทสอนต้องใช้ปลาไปเลี้ยง
        local _, d = Mk.near()
        if want("sell") and d <= SELL_IN then
            local ok, why = Sell.trip(); if ok then return 0.3 end
            say("ขายไม่ได้: " .. tostring(why)); log("ขายไม่ได้: " .. tostring(why), "bad")
        end
        if held() and not Sell.full() and ask("FishBucket", "Put").ok then return 0.6 end
        if held() and want("sell") then local ok, why = Sell.trip(); if not ok then say("ขายปลาในมือไม่ได้: " .. tostring(why)) return 8 end; return 0.5 end
        if held() then say("ถือปลาอยู่ในมือ ขายหรือเก็บก่อนถึงจะตกต่อได้") return 2 end
    end
    if Sell.full() then
        if not want("sell") then if fishing then say("ถังเต็ม เปิดขายปลาก่อนถึงจะตกต่อได้") return 3 end
        else
            local ok, why = Sell.trip()
            if not ok then say("ถังเต็มแต่ขายไม่ได้: " .. tostring(why)); log("ขายไม่ได้: " .. tostring(why), "bad") return 8 end
            return 0.5
        end
    end
    -- 2) ใช้เงิน: เบ็ดก่อน (ปลาดีขึ้น+กินไวขึ้น) แล้วค่อยแพ
    if want("rod") and Up.rod() then return 0.5 end
    if Up.rebirth() then return 2 end
    if want("raft") then
        local nr = want("rod") and Up.rodNext()
        local cost = Up.cost()
        if cost and (not nr or cost < nr or money() >= cost + nr) and Up.raft() then return 0.5 end
    end
    -- 3) งานที่ติ๊กเพิ่ม: ขโมยสวน (ได้เงินต่อลูกสูง) > มะพร้าว > ไซปู > สวนผัก แล้วกลับมาตกปลา
    if not Brain.tutFish then
        z = Steal.step() or Coco.step(); if z then return z end
        Steal.on = false
        z = Trap.step() or Veg.step(); if z then return z end
    end
    if attr("Carrying") == "Trap" and want("trap") and Trap.back() then return 0.3 end
    if attr("Carrying") ~= nil then say("ถือของอยู่ (" .. tostring(attr("Carrying")) .. ") วางก่อนถึงจะตกปลาได้") return 2 end
    if not fishing then
        say((Cfg.sell or Cfg.rod or Cfg.raft or Cfg.quest or Cfg.daily or Cfg.mail) and "ยังไม่ได้เปิดตกปลา" or "ว่าง")
        return 1
    end
    -- 4) ตกปลา
    local rod = Rod.hold()
    if not rod then say("ไม่เจอเบ็ดในกระเป๋า") return 3 end
    if atMarket then
        local sell, d = Mk.near()
        if Brain.stand and (Brain.stand - sell).Magnitude > SELL_IN then Brain.stand = nil end
        if not Brain.stand then
            if d > SELL_IN then local ok, why = Walk.go(sell, 10, "เดินไปตลาดปลา"); if not ok then say("ไปตลาดไม่ได้: " .. tostring(why)) return 5 end end
            say("หาที่ยืนตกปลาข้างตลาด")
            Brain.stand = Spot.find(sell, rod)
            if not Brain.stand then Spot.bad = {}; say("หาที่ยืนตกปลาข้างตลาดไม่เจอ ลองเลือก \"ตกตรงที่ยืนอยู่\"") return 10 end
        end
        if flat(r.Position, Brain.stand) > 3 then
            local ok, why = Walk.go(Brain.stand, 2, "เดินไปจุดตกปลา")
            if why == "กำลังหนีอยู่" then return 0.5 end
            if not ok then Spot.bad[Spot.key(Brain.stand)] = true; Brain.stand = nil; say("เปลี่ยนจุดตกปลา: " .. tostring(why)) return 1 end
        end
    end
    if not atMarket and Brain.away then
        local back = Brain.away; Brain.away = nil
        local ok, why = Walk.go(back, 3, "เดินกลับไปที่ตกปลาเดิม")
        if not ok then log("กลับที่เดิมไม่ได้: " .. tostring(why), "bad") end
    end
    local ok, why, key = F.once(rod)
    if ok then
        F.fails = 0
        local stop = os.clock() + 1.6 -- เกมเก็บปลาเข้าถังเองหลังโชว์ในมือราว 1 วิ
        while held() and os.clock() < stop do task.wait(0.05) end
        return 0
    end
    say(tostring(why))
    if key then -- โยนไม่ได้ (ไม่ใช่แค่ปลาหลุด)
        F.fails += 1
        if atMarket and (key == "NO_WATER" or F.fails >= 3) and Brain.stand then Spot.bad[Spot.key(Brain.stand)] = true; Brain.stand = nil; F.fails = 0 end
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
    txt(win, "คนใต้ • ฟาร์ม + ไก่ตัน", 18, 10, 300, 24, 17, Th.text, Bd); txt(win, "v" .. VERSION .. " • RightShift ซ่อน/โชว์", 18, 33, 300, 16, 11, Th.dim)
    local statusL = txt(win, "", 18, 56, W - 36, 24, 13, Th.on, Bd)
    local ball = corner(mk("TextButton", { Position = UDim2.new(0, 12, 0.5, 0), Size = UDim2.fromOffset(46, 46), BackgroundColor3 = Th.on, Text = "คนใต้", TextSize = 11, Font = Bd, TextColor3 = Th.bg, Visible = false }, gui), 23)
    local function show(v) win.Visible = v; ball.Visible = not v end
    on(ball.Activated, function() show(true) end)
    on(UIS.InputBegan, function(i, typing) if not typing and i.KeyCode == Enum.KeyCode.RightShift then show(not win.Visible) end end)
    function X.close() X.alive = false; for _, c in X.conns do pcall(c.Disconnect, c) end; pcall(gui.Destroy, gui); if env.__KhonTai == X then env.__KhonTai = nil end end
    btn(win, "–", W - 78, 12, 28, 28, Th.card, function() show(false) end); btn(win, "×", W - 44, 12, 28, 28, Th.card, function() X.close() end)
    do -- ลากหน้าต่าง
        local from, base
        on(win.InputBegan, function(i) if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then from, base = i.Position, win.Position end end)
        on(UIS.InputChanged, function(i) if from and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then local d = i.Position - from; win.Position = UDim2.new(base.X.Scale, base.X.Offset + d.X, base.Y.Scale, base.Y.Offset + d.Y) end end)
        on(UIS.InputEnded, function(i) if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then from = nil end end)
    end
    local paint = {}
    local function toggle(par, x, y, w, key, name, hint, auto)
        local f = corner(mk("TextButton", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, 40), BackgroundColor3 = Th.row, Text = "", AutoButtonColor = false, BorderSizePixel = 0 }, par), 8)
        txt(f, name, 12, 4, w - 64, 18, 13); txt(f, hint, 12, 21, w - 64, 14, 10, Th.dim)
        local t = corner(mk("Frame", { Position = UDim2.fromOffset(w - 46, 11), Size = UDim2.fromOffset(34, 18), BorderSizePixel = 0 }, f), 9)
        local k = corner(mk("Frame", { Size = UDim2.fromOffset(14, 14), BackgroundColor3 = Th.text, BorderSizePixel = 0 }, t), 7)
        table.insert(paint, function() local v = Cfg[key] or (auto and Cfg.kaitun); t.BackgroundColor3 = v and Th.on or Th.bg; k.Position = UDim2.fromOffset(v and 18 or 2, 2) end)
        on(f.Activated, function()
            if auto and Cfg.kaitun then log("ไก่ตันเปิดอันนี้ให้อยู่แล้ว ปิดไก่ตันก่อนถ้าจะเลือกเอง") return end
            Cfg[key] = not Cfg[key]; save()
        end)
    end
    local L = corner(mk("ScrollingFrame", { Position = UDim2.fromOffset(16, 86), Size = UDim2.fromOffset(300, 328), BackgroundColor3 = Th.card, BorderSizePixel = 0, CanvasSize = UDim2.fromOffset(0, 700), ScrollBarThickness = 5, ScrollBarImageColor3 = Th.on }, win), 10)
    local R = corner(mk("Frame", { Position = UDim2.fromOffset(324, 86), Size = UDim2.fromOffset(300, 328), BackgroundColor3 = Th.card, BorderSizePixel = 0 }, win), 10)
    local y = 8
    local function head(t) txt(L, t, 10, y, 270, 18, 12, Th.on, Bd); y += 21 end
    local function wide(k, n, h, auto) toggle(L, 8, y, 280, k, n, h, auto); y += 44 end
    local function pair(a, b) toggle(L, 8, y, 137, a[1], a[2], a[3], a[4]); if b then toggle(L, 151, y, 137, b[1], b[2], b[3], b[4]) end; y += 44 end
    local function pick(paintFn, click) local b = btn(L, "", 8, y, 280, 36, Th.row, function() click(); save() end); table.insert(paint, function() b.Text = paintFn() end); y += 42 end
    wide("kaitun", "★ ไก่ตัน (เปิดให้หมด)", "เข้าเกม > บทสอน > ฟาร์มเงินดีสุด อัปของเอง")
    pick(function() return Cfg.travel == "warp" and (Walk.noWarp and "เดินทาง: เดิน (เกมไม่ยอมให้วาร์ป)" or "เดินทาง: วาร์ป (ไว แต่เสี่ยงกว่า)") or "เดินทาง: เดิน (ช้า แต่เสี่ยงน้อยกว่า)" end,
        function() Cfg.travel = Cfg.travel == "warp" and "walk" or "warp"; Walk.noWarp, Walk.snap = false, 0 end)
    head("เริ่มเกม"); pair({ "enter", "เข้าเกมเอง", "กดปุ่มหน้าโหลด", true }, { "tutor", "เล่นบทสอน", "ทำตามลำดับเกม", true })
    head("หาเงิน"); pair({ "fish", "ตกปลา", "ชนะมินิเกมให้", true }, { "sell", "ขายปลา", "ขายเมื่อถังเต็ม", true })
    pair({ "trap", "ไซปู", "วาง+กู้เอง", true }, { "garden", "สวนผักบนแพ", "ปลูก+เก็บ+ขาย", true })
    pick(function() return Cfg.spot == "market" and "จุดตกปลา: ข้างตลาด (ขายได้เลย)" or "จุดตกปลา: ตรงที่ยืนอยู่" end,
        function() Cfg.spot = Cfg.spot == "market" and "here" or "market"; Brain.stand, Brain.away = nil, nil end)
    head("ขโมย (ไก่ตันไม่เปิดให้ เพราะเสี่ยงติดคุก)")
    wide("steal", "ขโมยสวน ทุเรียน/สะตอ/ปาล์ม", "ตัด+แบกไปขายเอง จนโควตาวันนี้หมด")
    pair({ "coco", "ปีนมะพร้าว", "เงินน้อยกว่าทุเรียน" }, { "pick", "สะเดาะกุญแจ", "พลาด=โทษเพิ่ม" })
    pair({ "flee", "วาร์ปหนี", "ตำรวจ หมา เจ้าของ", true }, { "bail", "ประกันตัวเอง", "ใช้บัตร/เงิน", true })
    pick(function() return "หนีเมื่อเข้าใกล้: " .. Cfg.fleeAt .. " ม." end, function() local n = { [25] = 35, [35] = 50, [50] = 70 }; Cfg.fleeAt = n[Cfg.fleeAt] or 25 end)
    head("อัปของ + ของฟรี"); pair({ "rod", "ซื้อเบ็ด", "เงินพอซื้อเลย", true }, { "raft", "อัปแพ", "ถังใหญ่ขึ้น", true })
    pair({ "quest", "รับรางวัลเควส", "รวมโบนัส", true }, { "daily", "ของรายวัน", "ล็อกอิน+ออนไลน์", true })
    pair({ "mail", "กล่องจดหมาย", "รับของให้หมด", true }, { "afk", "กันหลุด 20 นาที", "ยืนนานไม่หลุด", true })
    wide("rebirth", "จุติเองเมื่อครบ (ของบางอย่างหาย)", "ไก่ตันไม่เปิดให้ อ่านในเกมก่อนว่าอะไรหาย")
    L.CanvasSize = UDim2.fromOffset(0, y + 4)

    local info = {}
    for i = 1, 6 do info[i] = txt(R, "", 12, 6 + (i - 1) * 19, 276, 18, 12) end
    local box = corner(mk("TextBox", { Position = UDim2.fromOffset(8, 125), Size = UDim2.fromOffset(200, 30), BackgroundColor3 = Th.row, Text = "", PlaceholderText = "ใส่โค้ดแจกของ", TextSize = 13, Font = Md, TextColor3 = Th.text, PlaceholderColor3 = Th.dim, ClearTextOnFocus = false, BorderSizePixel = 0 }, R), 8)
    btn(R, "ใช้โค้ด", 214, 125, 78, 30, Th.row, function() local s = box.Text:gsub("%s", ""); if s ~= "" then box.Text = ""; Free.code(s) end end)
    local rows = {}
    for i = 1, 9 do rows[i] = txt(R, "", 12, 161 + (i - 1) * 18, 276, 17, 11, Th.dim) end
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
            info[5].Text = Free.quest .. (Tut.name ~= "" and "  •  บทสอน: " .. Tut.name or "")
            info[6].Text = "สวน " .. Steal.n .. " ลูก ฿" .. comma(Steal.money) .. (Steal.time > 60 and " (฿" .. comma(Steal.money / Steal.time * 3600) .. "/ชม.)" or "") .. "  •  โควตา " .. comma(Steal.left()) .. "  หนี " .. Flee.n
            for i, l in rows do
                local e = X.log[i]
                l.Text = e and e[1] .. "  " .. e[2] or ""
                l.TextColor3 = e and (e[3] == "bad" and Th.bad or e[3] == "ok" and Th.ok or e[3] == "money" and Th.gold) or Th.dim
            end
            for _, p in paint do p() end
            end)
            task.wait(0.25)
        end
    end)
end
log("เปิดสคริปต์แล้ว กดไก่ตันอันเดียวพอ", "ok")
tell("คนใต้ v" .. VERSION, "พร้อมใช้แล้ว กดเปิดไก่ตันได้เลย", 6)
