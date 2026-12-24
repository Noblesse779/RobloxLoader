--[[
    คนใต้เนทีฟ - ชาวใต้แท้ • สคริปต์ฟาร์ม + ไก่ตัน (ไทย)
    ใช้กับแมพ 129481103505596
    ทำงานเบื้องหลังทั้งหมด ไม่ยุ่งกับเมาส์/คีย์บอร์ด ไม่เปิดมินิเกมสู้ปลาบนจอ
    ปุ่มซ่อน/โชว์หน้าต่าง: RightShift (มือถือกดปุ่มกลมบนจอ)
]]
local VERSION = "1.0"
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
}
pcall(function()
    if isfile and isfile(FILE) then
        for k, v in Http:JSONDecode(readfile(FILE)) do if Cfg[k] ~= nil and type(v) == type(Cfg[k]) then Cfg[k] = v end end
    end
end)
local function save() pcall(function() if writefile then writefile(FILE, Http:JSONEncode(Cfg)) end end) end
local function want(k) return Cfg.kaitun or Cfg[k] end -- ไก่ตัน = เปิดทุกอย่าง ยกเว้นจุติ (ของหาย) ที่ต้องติ๊กเอง
local Brain = { stand = nil, away = nil }
local St = { t0 = os.clock(), caught = 0, lost = 0, sold = 0, earned = 0 }

---------------------------------------------------------------- เดิน (ใช้ทางเดินของ Roblox ไม่วาร์ป ไม่เร่งความเร็ว)
local Walk = {}
function Walk.go(to, near, why) -- true = ถึงแล้ว
    near = near or 4
    local stop = os.clock() + 90
    local stuck = 0
    while X.alive and os.clock() < stop do
        local _, h, r = char()
        if not r then return false, "ตัวละครยังไม่เกิด" end
        if flat(r.Position, to) <= near then return true end
        if why then say(why .. " (อีก " .. math.floor(flat(r.Position, to)) .. " ม.)") end
        if h.Sit then h.Sit = false; task.wait(0.4) end
        local path = game:GetService("PathfindingService"):CreatePath({ AgentRadius = 2, AgentHeight = 5, AgentCanJump = true })
        local ok = pcall(path.ComputeAsync, path, r.Position, to)
        local pts = ok and path.Status == Enum.PathStatus.Success and path:GetWaypoints() or nil
        if not pts then
            if flat(r.Position, to) > 60 then return false, "หาทางเดินไปไม่ได้" end
            pts = { { Position = to, Action = Enum.PathWaypointAction.Walk } }
        end
        for i, p in pts do
            if i > 1 or #pts == 1 then
                if p.Action == Enum.PathWaypointAction.Jump then h.Jump = true end
                h:MoveTo(p.Position)
                local t, moved = os.clock(), false
                while X.alive and os.clock() - t < 3 do
                    local _, _, r2 = char(); if not r2 then return false, "ตัวละครยังไม่เกิด" end
                    if flat(r2.Position, p.Position) < 2.5 then moved = true break end
                    if flat(r2.Position, to) <= near then h:MoveTo(r2.Position) return true end
                    task.wait(0.05)
                end
                if not moved then h.Jump = true; stuck += 1; break end
            end
        end
        if stuck >= 5 then return false, "เดินติด" end
        task.wait()
    end
    return false, "เดินนานเกินไป"
end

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
        if not (want("fish")) then ask("CancelCast"); F.cast = nil; return false, "ปิดตกปลาแล้ว" end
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
function Up.raft()
    local lv = tonumber(attr("RaftLevel", 1)) or 1
    local n = G.Raft.Levels[lv + 1]
    if not n or money() < (tonumber(n.cost) or math.huge) or not rest("raft", 30) then return false end
    local r = ask("UpgradeRaft")
    if r.ok then log("อัปแพเป็นเลเวล " .. (lv + 1) .. " แล้ว", "ok") else log("อัปแพไม่ได้: " .. words(r.key, r.args), "bad"); Up.wait.raft = os.clock() + 300 end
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

---------------------------------------------------------------- ตัวคุมหลัก: ทำทีละอย่างเรียงตามความสำคัญ
function Brain.step()
    local c, _, r = char()
    if not c then say("รอตัวละครเกิด") return 1 end
    if attr("Jailed", false) == true then say("ติดคุกอยู่ รอออกก่อน") return 5 end
    local fishing, atMarket = want("fish"), Cfg.spot == "market"
    -- 1) ปลาในมือ/ถังเต็ม ต้องจัดการก่อน ไม่งั้นโยนต่อไม่ได้
    if held() then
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
        local cost = (G.Raft.Levels[(tonumber(attr("RaftLevel", 1)) or 1) + 1] or {}).cost
        if (not nr or (tonumber(cost) or 0) < nr) and Up.raft() then return 0.5 end
    end
    if not fishing then
        say((Cfg.sell or Cfg.rod or Cfg.raft or Cfg.quest or Cfg.daily or Cfg.mail) and "ยังไม่ได้เปิดตกปลา" or "ว่าง")
        return 1
    end
    -- 3) ตกปลา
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
    local L = corner(mk("Frame", { Position = UDim2.fromOffset(16, 86), Size = UDim2.fromOffset(300, 328), BackgroundColor3 = Th.card, BorderSizePixel = 0 }, win), 10)
    local R = corner(mk("Frame", { Position = UDim2.fromOffset(324, 86), Size = UDim2.fromOffset(300, 328), BackgroundColor3 = Th.card, BorderSizePixel = 0 }, win), 10)
    toggle(L, 8, 8, 284, "kaitun", "★ ไก่ตัน (เปิดทุกอย่าง)", "ตกปลา ขาย ซื้อเบ็ด อัปแพ เควส ของฟรี ทำเองหมด")
    toggle(L, 8, 52, 138, "fish", "ตกปลา", "ชนะมินิเกมให้", true); toggle(L, 154, 52, 138, "sell", "ขายปลา", "ขายเมื่อถังเต็ม", true)
    toggle(L, 8, 96, 138, "rod", "ซื้อเบ็ด", "เงินพอซื้อเลย", true); toggle(L, 154, 96, 138, "raft", "อัปแพ", "ถังใหญ่ขึ้น", true)
    toggle(L, 8, 140, 138, "quest", "รับรางวัลเควส", "รวมโบนัส", true); toggle(L, 154, 140, 138, "daily", "ของรายวัน", "ล็อกอิน+ออนไลน์", true)
    toggle(L, 8, 184, 138, "mail", "กล่องจดหมาย", "รับของให้หมด", true); toggle(L, 154, 184, 138, "afk", "กันหลุด 20 นาที", "ยืนนานไม่หลุด", true)
    toggle(L, 8, 228, 284, "rebirth", "จุติเองเมื่อครบ (ของบางอย่างหาย)", "ไก่ตันไม่เปิดให้ ต้องติ๊กเอง อ่านในเกมก่อนว่าอะไรหาย")
    local sp = btn(L, "", 8, 276, 284, 42, Th.row, function() Cfg.spot = Cfg.spot == "market" and "here" or "market"; Brain.stand, Brain.away = nil, nil; save() end)
    table.insert(paint, function() sp.Text = Cfg.spot == "market" and "จุดตกปลา: ข้างตลาด (ขายได้เลย)" or "จุดตกปลา: ตรงที่ยืนอยู่" end)

    local info = {}
    for i = 1, 5 do info[i] = txt(R, "", 12, 6 + (i - 1) * 19, 276, 18, 12) end
    local box = corner(mk("TextBox", { Position = UDim2.fromOffset(8, 106), Size = UDim2.fromOffset(200, 30), BackgroundColor3 = Th.row, Text = "", PlaceholderText = "ใส่โค้ดแจกของ", TextSize = 13, Font = Md, TextColor3 = Th.text, PlaceholderColor3 = Th.dim, ClearTextOnFocus = false, BorderSizePixel = 0 }, R), 8)
    btn(R, "ใช้โค้ด", 214, 106, 78, 30, Th.row, function() local s = box.Text:gsub("%s", ""); if s ~= "" then box.Text = ""; Free.code(s) end end)
    local rows = {}
    for i = 1, 10 do rows[i] = txt(R, "", 12, 142 + (i - 1) * 18, 276, 17, 11, Th.dim) end
    task.spawn(function()
        while X.alive do
            pcall(function()
            local h = math.max((os.clock() - St.t0) / 3600, 0.01)
            statusL.Text = "ตอนนี้: " .. X.status
            info[1].Text = "เงิน ฿" .. comma(money()) .. "  •  ถัง " .. attr("BucketCount", 0) .. "/" .. attr("BucketCap", 6)
            local _, lv = Rod.best(); local nr = Up.rodNext()
            info[2].Text = "เบ็ดเลเวล " .. lv .. (nr and "  •  อันต่อไป ฿" .. comma(nr) or "  •  สูงสุดแล้ว")
            local rl = tonumber(attr("RaftLevel", 1)) or 1; local nx = G.Raft.Levels[rl + 1]
            info[3].Text = "แพเลเวล " .. rl .. (nx and "  •  ขั้นต่อไป ฿" .. comma(nx.cost) or "")
            info[4].Text = "ได้ปลา " .. St.caught .. "  หลุด " .. St.lost .. "  •  ขายได้ ฿" .. comma(St.earned) .. " (฿" .. comma(St.earned / h) .. "/ชม.)"
            info[5].Text = Free.quest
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
