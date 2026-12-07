-- Neighbors (ไทย) อีเวนต์คริสต์มาส: รวมทุกฟังก์ชัน  | PlaceId 115914347060653
-- อ่านจากดั้มเกม:
--   ของที่เก็บได้อยู่ใน workspace.Places.<บ้าน>.Server
--     PresentLocations.<จุด>.CandyCane / Ornament1-3 / Present   ("Pick up" / "Open Gift")
--     SantaPresentLocations.<เลข>.CandyCane / OrnamentN
--     ElfZones.<โซน>.Elf  ("Catch the elf")  = Hidden Elves
--   แคนดี้ = LocalPlayer:GetAttribute("CandyCane")
--   ปฏิทิน Advent: Jolt.Client("AdventCalendar"):Fire()  รับได้วันละครั้ง
--     (วันนี้ = workspace:GetAttribute("AdventDay"), ที่รับแล้ว = LocalPlayer "AdventClaims")
--   ClientAntiCheat: ออกนอกเขตบ้านที่อยู่ (CurrentInternalMap) จะถูกดึงกลับ
--     -> ค่าเริ่มต้นเก็บเฉพาะบ้านของเรา
--   เข้าบ้านแล้วเกมสุ่มให้นั่งเก้าอี้ -> ลุกก่อนทุกครั้ง (Sit=false + ลบ SeatWeld) ไม่งั้นวาร์ปไม่ไป
--   หน้าต่างใช้ Fluent (dawid-scripts) เหมือนสคริปต์อื่นใน repo
-- ทุกฟังก์ชันเริ่มที่ "ปิด"

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local VirtualUser = game:GetService("VirtualUser")
local LocalPlayer = Players.LocalPlayer

local env = (typeof(getgenv) == "function" and getgenv()) or _G
env.XmasRun = (env.XmasRun or 0) + 1
local RUN = env.XmasRun -- รันซ้ำ = ตัวเก่าหยุดเอง
local function alive() return env.XmasRun == RUN end

local cfg = {
    candy = false,     -- เก็บแคนดี้เคน
    ornament = false,  -- เก็บของประดับ (Ornament)
    gift = false,      -- เปิดของขวัญ (Present)
    elf = false,       -- จับเอลฟ์ที่ซ่อนอยู่
    allHouses = false, -- รวมบ้านคนอื่น (อาจถูกดึงกลับ)
    goBack = true,     -- เก็บเสร็จกลับจุดเดิม
    advent = false,
    daily = false,     -- รับของขวัญรายวัน    -- รับรางวัลปฏิทินอัตโนมัติ
    esp = false,       -- โชว์ตำแหน่งของทั้งหมด
    espSnow = false,   -- โชว์กองหิมะ (Take Snowball)
    antiAfk = false,   -- กันหลุดเพราะไม่ขยับ
    move = "เดิน",     -- วิธีไป: เดิน / ลอย / วาร์ป
    standDist = 4,     -- ยืนห่างของกี่ studs (ไม่ยืนซ้อน)
    flySpeed = 30,     -- ความเร็วตอนลอย (studs/วิ)
    settle = 0.5,      -- รอให้เซิร์ฟเห็นตัวก่อนกด E (วิ)
    delay = 0.35,
    loopWait = 5,
}
local stat = { candy = 0, ornament = 0, gift = 0, elf = 0, last = "-", found = 0, advent = "-", daily = "-", method = "-" }

local function root()
    local c = LocalPlayer.Character
    return c and c:FindFirstChild("HumanoidRootPart")
end
local function getHum()
    local c = LocalPlayer.Character
    return c and c:FindFirstChildOfClass("Humanoid")
end

-- เข้าบ้าน/สุ่มห้องแล้วตัวจะนั่งเก้าอี้อยู่ ต้องลุกก่อน ไม่งั้นวาร์ปแล้วเก้าอี้ดึงตัวกลับ
local function unseat()
    local hum = getHum()
    if not hum or not (hum.SeatPart or hum.Sit) then return true end
    for _ = 1, 3 do
        local seat = hum.SeatPart
        hum.Sit = false
        hum.Jump = true
        pcall(function() hum:ChangeState(Enum.HumanoidStateType.Jumping) end)
        if seat then
            for _, w in ipairs(seat:GetChildren()) do
                if w:IsA("JointInstance") and w.Name == "SeatWeld" then pcall(w.Destroy, w) end
            end
        end
        local t = os.clock() + 0.6
        while hum.SeatPart and os.clock() < t do task.wait(0.05) end
        if not hum.SeatPart then break end
    end
    task.wait(0.15)
    return hum.SeatPart == nil
end

local function candyCount() return tonumber(LocalPlayer:GetAttribute("CandyCane")) or 0 end

---------------------------------------------------------------- หาบ้าน / ของ
local Places = workspace:WaitForChild("Places")

local function myHouse()
    for _, p in ipairs(Places:GetChildren()) do
        if p:GetAttribute("OwnerId") == LocalPlayer.UserId then return p end
    end
    local cur = LocalPlayer:GetAttribute("CurrentInternalMap")
    return cur and Places:FindFirstChild(cur) or nil
end

local function posOf(inst)
    if not inst then return nil end
    if inst:IsA("BasePart") then return inst.Position end
    if inst:IsA("Attachment") then return inst.WorldPosition end
    if inst:IsA("Model") then return inst:GetPivot().Position end
    local bp = inst:FindFirstChildWhichIsA("BasePart", true)
    return bp and bp.Position
end

-- แยกประเภทจากปุ่ม E
local function kindOf(pp)
    local obj = pp.Parent
    local name = obj and obj.Name or ""
    local act = pp.ActionText or ""
    if act == "Catch the elf" or name == "HidingElf" or name == "Elf" then return "elf", obj end
    if name == "CandyCane" then return "candy", obj end
    if name:sub(1, 8) == "Ornament" then return "ornament", obj end
    if name == "Present" or act == "Open Gift" then return "gift", obj end
    return nil
end

local FOLDERS = { "PresentLocations", "SantaPresentLocations", "ElfZones" }

-- คืน { prompt, pos, kind, obj } ของประเภทที่ want[kind] == true
local function scan(want, includeAll)
    local list = {}
    local mine = myHouse()
    for _, house in ipairs(Places:GetChildren()) do
        if includeAll or house == mine then
            local server = house:FindFirstChild("Server")
            if server then
                for _, fn in ipairs(FOLDERS) do
                    local folder = server:FindFirstChild(fn)
                    if folder then
                        for _, d in ipairs(folder:GetDescendants()) do
                            if d:IsA("ProximityPrompt") and d.Enabled then
                                local kind, obj = kindOf(d)
                                if kind and want[kind] then
                                    local pos = posOf(obj)
                                    if pos then
                                        table.insert(list, { prompt = d, pos = pos, kind = kind, obj = obj, house = house })
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end
    end
    local r = root()
    if r then
        local p = r.Position
        table.sort(list, function(a, b) return (a.pos - p).Magnitude < (b.pos - p).Magnitude end)
    end
    return list
end

---------------------------------------------------------------- เดินไปยืนข้างๆ แล้วกด E
-- ทำไมเดิมกดไม่ติด: วาร์ปแล้วกดทันที (0.15 วิ) เซิร์ฟยังเห็นตัวเราอยู่ที่เดิม -> ระยะเกินเลยไม่นับ
-- และยืนซ้อนบนของ = มุมกล้อง/สายตาบัง ปุ่ม E ไม่ขึ้น
-- แก้: ยืนห่าง ~4 studs บนพื้น หันหน้าเข้าหา รอให้เซิร์ฟเห็นก่อน แล้วค่อยกด + เช็คผลจริง
local TweenService = game:GetService("TweenService")
local VIM = game:GetService("VirtualInputManager")

local function charParts()
    local list = {}
    if LocalPlayer.Character then table.insert(list, LocalPlayer.Character) end
    return list
end

-- หาจุดยืนข้างของ (บนพื้น ห่างประมาณ cfg.standDist)
local function standSpot(objPos)
    local r = root()
    local from = r and r.Position or objPos + Vector3.new(5, 0, 0)
    local dir = Vector3.new(from.X - objPos.X, 0, from.Z - objPos.Z)
    if dir.Magnitude < 0.5 then dir = Vector3.new(1, 0, 0) end
    dir = dir.Unit
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = charParts()
    local hum = getHum()
    local lift = (hum and hum.HipHeight or 2) + (r and r.Size.Y / 2 or 1)
    -- ลองหลายทิศ เอาจุดที่มีพื้น
    for _, ang in ipairs({ 0, 45, -45, 90, -90, 135, -135, 180 }) do
        local d = CFrame.Angles(0, math.rad(ang), 0):VectorToWorldSpace(dir)
        local spot = objPos + d * cfg.standDist
        local hit = workspace:Raycast(spot + Vector3.new(0, 6, 0), Vector3.new(0, -14, 0), params)
        if hit and math.abs(hit.Position.Y - objPos.Y) < 8 then
            return hit.Position + Vector3.new(0, lift, 0)
        end
    end
    return objPos + dir * cfg.standDist + Vector3.new(0, 1, 0)
end

local function faceTo(objPos)
    local r = root()
    if r then
        local p = r.Position
        r.CFrame = CFrame.lookAt(p, Vector3.new(objPos.X, p.Y, objPos.Z))
    end
end

local function tweenTo(pos)
    local r = root()
    if not r then return false end
    local dist = (r.Position - pos).Magnitude
    local tw = TweenService:Create(r, TweenInfo.new(math.max(dist / cfg.flySpeed, 0.1), Enum.EasingStyle.Linear),
        { CFrame = CFrame.new(pos) })
    local hb = game:GetService("RunService").Heartbeat:Connect(function()
        if r.Parent then r.AssemblyLinearVelocity = Vector3.zero end
    end)
    tw:Play()
    tw.Completed:Wait()
    hb:Disconnect()
    return true
end

local function walkTo(pos)
    local hum, r = getHum(), root()
    if not (hum and r) then return false end
    local t = os.clock() + (r.Position - pos).Magnitude / math.max(hum.WalkSpeed, 8) + 2.5
    local lastPos, stuck = r.Position, 0
    hum:MoveTo(pos)
    while os.clock() < t and alive() do
        local flat = Vector3.new(r.Position.X - pos.X, 0, r.Position.Z - pos.Z).Magnitude
        if flat < 2.5 and math.abs(r.Position.Y - pos.Y) < 5 then return true end
        if (r.Position - lastPos).Magnitude < 0.3 then
            stuck += 1
            if stuck == 3 then hum.Jump = true end
        else
            stuck = 0
        end
        lastPos = r.Position
        hum:MoveTo(pos)
        task.wait(0.2)
    end
    return false
end

-- ไปยืนข้างของ
local function goNear(objPos)
    if not unseat() then return false end
    local r = root()
    if not r then return false end
    local spot = standSpot(objPos)
    if (r.Position - spot).Magnitude > 2.5 then
        r.AssemblyLinearVelocity = Vector3.zero
        if cfg.move == "เดิน" then
            if not walkTo(spot) then tweenTo(spot) end -- เดินไม่ถึง (บนหลังคา ฯลฯ) ลอยไปต่อ
        elseif cfg.move == "ลอย" then
            tweenTo(spot)
        else
            r.CFrame = CFrame.new(spot)
        end
    end
    faceTo(objPos)
    local hum = getHum()
    local rr = root()
    if hum and rr then hum:MoveTo(rr.Position) end -- หยุดเดิน
    task.wait(cfg.settle) -- รอเซิร์ฟเห็นว่าเรามายืนตรงนี้แล้ว
    return true
end

-- ทำให้ปุ่มนี้เป็น "ปุ่มที่โชว์อยู่" ปุ่มเดียว: ปิดปุ่มอื่นที่อยู่ใกล้ๆ ชั่วคราว (เฉพาะเครื่องเรา)
-- ไม่งั้นถ้ามีหลายปุ่มใกล้กัน (ของขวัญ+แคนดี้+ป้าย) ปุ่ม E จะไปกดอันอื่น
local function focusPrompt(pp)
    local restore = {}
    local r = root()
    pcall(function() pp.RequiresLineOfSight = false end)
    if r then
        for _, d in ipairs(workspace:GetDescendants()) do
            if d ~= pp and d:IsA("ProximityPrompt") and d.Enabled then
                local pos = posOf(d.Parent)
                if pos and (pos - r.Position).Magnitude < 25 then
                    d.Enabled = false
                    table.insert(restore, d)
                end
            end
        end
    end
    return function()
        for _, d in ipairs(restore) do if d.Parent then d.Enabled = true end end
    end
end

local function gone(item)
    local pp = item.prompt
    local obj = pp.Parent
    if obj and obj:GetAttribute("ClaimedBy") then return true end -- ของขวัญที่เปิดแล้ว
    return not (obj and pp.Enabled and pp:IsDescendantOf(workspace))
end

local function waitResult(item, before, secs)
    local t = os.clock() + secs
    while os.clock() < t do
        if gone(item) or candyCount() > before then return true end
        task.wait(0.05)
    end
    return gone(item) or candyCount() > before
end

-- กด E 3 วิธี ลองทีละวิธี เช็คผลจริงทุกครั้ง
local METHODS = {
    { name = "fire", fn = function(pp)
        if typeof(fireproximityprompt) ~= "function" then return false end
        return pcall(fireproximityprompt, pp, 1) or pcall(fireproximityprompt, pp)
    end },
    { name = "hold", fn = function(pp)
        return pcall(function()
            pp:InputHoldBegin()
            task.wait((pp.HoldDuration or 0) + 0.15)
            pp:InputHoldEnd()
        end)
    end },
    { name = "คีย์ E", fn = function(pp)
        local key = pp.KeyboardKeyCode or Enum.KeyCode.E
        return pcall(function()
            VIM:SendKeyEvent(true, key, false, game)
            task.wait((pp.HoldDuration or 0) + 0.15)
            VIM:SendKeyEvent(false, key, false, game)
        end)
    end },
}
local goodMethod -- วิธีที่เคยได้ผล ใช้ก่อนรอบหน้า

local function pressAll(item, before)
    local order = {}
    if goodMethod then table.insert(order, goodMethod) end
    for _, m in ipairs(METHODS) do if m ~= goodMethod then table.insert(order, m) end end
    local unfocus = focusPrompt(item.prompt)
    local ok = false
    for _, m in ipairs(order) do
        if gone(item) then ok = true break end
        if m.fn(item.prompt) and waitResult(item, before, 1.2) then
            goodMethod = m
            stat.method = m.name
            ok = true
            break
        end
    end
    unfocus()
    return ok
end

-- ใช้กับของขวัญรายวัน
local function pressE(pp)
    local fake = { prompt = pp }
    return pressAll(fake, candyCount())
end

local function collect(item)
    local before = candyCount()
    for attempt = 1, 2 do
        if gone(item) then break end
        local pos = posOf(item.obj) or item.pos -- เอลฟ์ขยับได้ เอาตำแหน่งล่าสุด
        local r = root()
        if attempt == 1 or not r or (r.Position - pos).Magnitude > item.prompt.MaxActivationDistance - 2 then
            if not goNear(pos) then return false end
        end
        if pressAll(item, before) then break end
    end
    local ok = gone(item) or candyCount() > before
    if ok then stat[item.kind] += 1 else stat.method = "กดไม่ติดทุกวิธี" end
    return ok
end

local busy = false
local function sweep()
    if busy then return end
    local want = { candy = cfg.candy, ornament = cfg.ornament, gift = cfg.gift, elf = cfg.elf }
    if not (want.candy or want.ornament or want.gift or want.elf) then return end
    busy = true
    local list = scan(want, cfg.allHouses)
    stat.found = #list
    if #list == 0 then
        stat.last = myHouse() and "ยังไม่มีของ (รอเกิดใหม่)" or "ไม่เจอบ้านของเรา เข้าบ้านก่อน"
        busy = false
        return
    end
    unseat()
    local r = root()
    local back = r and r.CFrame
    local ok = 0
    for _, item in ipairs(list) do
        if not alive() then break end
        if cfg[item.kind] then
            if collect(item) then ok += 1 end
            task.wait(cfg.delay)
        end
    end
    if cfg.goBack and back then
        local r2 = root()
        if r2 then
            unseat()
            if cfg.move == "เดิน" then
                if not walkTo(back.Position) then tweenTo(back.Position) end
            elseif cfg.move == "ลอย" then
                tweenTo(back.Position)
            else
                r2.AssemblyLinearVelocity = Vector3.zero; r2.CFrame = back
            end
        end
    end
    stat.last = ("รอบล่าสุด: ได้ %d/%d"):format(ok, #list)
    busy = false
end

task.spawn(function()
    while alive() do
        local okS, errS = pcall(sweep); if not okS then busy = false; stat.last = "ผิดพลาด: " .. tostring(errS) end
        local t = os.clock() + cfg.loopWait
        while alive() and os.clock() < t do task.wait(0.25) end
    end
end)

---------------------------------------------------------------- ปฏิทิน Advent
local adventClient
local function adventReady()
    local day = workspace:GetAttribute("AdventDay")
    local claims = LocalPlayer:GetAttribute("AdventClaims")
    if day == nil or claims == nil then return false, day end
    return not table.find(string.split(claims, ","), tostring(day)), day
end

local function claimAdvent()
    local ready, day = adventReady()
    if not ready then
        stat.advent = day and ("วันที่ %s รับแล้ว"):format(tostring(day)) or "ยังไม่มีปฏิทิน"
        return
    end
    if not adventClient then
        local ok, Jolt = pcall(require, ReplicatedStorage:WaitForChild("Modules"):WaitForChild("Jolt"))
        if ok and Jolt then
            local ok2, c = pcall(Jolt.Client, "AdventCalendar")
            if ok2 then adventClient = c end
        end
    end
    if not adventClient then stat.advent = "โหลด Jolt ไม่ได้"; return end
    pcall(function() adventClient:Fire() end)
    task.wait(2)
    stat.advent = adventReady() and "ส่งแล้ว รอเซิร์ฟ" or ("รับวันที่ %s แล้ว ✓"):format(tostring(day))
end

task.spawn(function()
    while alive() do
        if cfg.advent then pcall(claimAdvent) end
        local t = os.clock() + 30
        while alive() and os.clock() < t do task.wait(0.5) end
    end
end)

---------------------------------------------------------------- ของขวัญรายวัน (Collect Gift)
-- จุดรับติดแท็ก "ChristmasGiftCollectionPoint" ปุ่ม "Collect Gift" รับได้ทุก 24 ชม.
-- (LocalPlayer "LastChristmasPresent" = เวลาที่รับล่าสุด) ส่ง Network "GetChristmasPresent"
local CollectionService = game:GetService("CollectionService")
local function dailyReady()
    return os.time() - (tonumber(LocalPlayer:GetAttribute("LastChristmasPresent")) or 0) >= 86400
end
local function claimDaily()
    if not dailyReady() then stat.daily = "รับแล้ว รอ 24 ชม."; return end
    for _, point in ipairs(CollectionService:GetTagged("ChristmasGiftCollectionPoint")) do
        if point:IsDescendantOf(workspace) then
            local pp
            for _, d in ipairs(point:GetDescendants()) do
                if d:IsA("ProximityPrompt") and d.ActionText == "Collect Gift" then pp = d break end
            end
            local pos = posOf(point)
            if pp and pos then
                local r = root()
                local back = r and r.CFrame
                goNear(pos)
                pressE(pp)
                task.wait(0.5)
                stat.daily = dailyReady() and "กดแล้วแต่ยังไม่ได้" or "รับแล้ว ✓"
                if cfg.goBack and back and root() then tweenTo(back.Position) end
                return
            end
        end
    end
    stat.daily = "ไม่เจอจุดรับในแมพนี้"
end

task.spawn(function()
    while alive() do
        if cfg.daily then
            while busy do task.wait(0.2) end
            busy = true
            pcall(claimDaily)
            busy = false
        end
        local t = os.clock() + 60
        while alive() and os.clock() < t do task.wait(0.5) end
    end
end)

---------------------------------------------------------------- กันหลุด AFK
LocalPlayer.Idled:Connect(function()
    if not (alive() and cfg.antiAfk) then return end
    pcall(function()
        VirtualUser:CaptureController()
        VirtualUser:ClickButton2(Vector2.new())
    end)
end)

---------------------------------------------------------------- ESP
local guiParent = (typeof(gethui) == "function" and gethui()) or game:GetService("CoreGui")
local COLORS = {
    candy = Color3.fromRGB(255, 90, 90),
    ornament = Color3.fromRGB(255, 210, 70),
    gift = Color3.fromRGB(90, 200, 255),
    elf = Color3.fromRGB(90, 255, 120),
    snow = Color3.fromRGB(235, 245, 255),
}
local LABEL = { candy = "🍬 แคนดี้", ornament = "🎄 ของประดับ", gift = "🎁 ของขวัญ", elf = "🧝 เอลฟ์", snow = "❄️ กองหิมะ" }
local espFolder = Instance.new("Folder")
espFolder.Name = "XmasESP"
espFolder.Parent = guiParent
local espMap = {} -- prompt -> {hl, bb}

local function clearEsp()
    for pp, e in pairs(espMap) do
        e.hl:Destroy(); e.bb:Destroy(); espMap[pp] = nil
    end
end

-- กองหิมะ: ปุ่ม "Take Snowball" (กองติดแท็ก "Snowballs") อยู่ในป้อมหิมะ ไม่ได้อยู่ใน Places
-- สแกนทั้งแมพครั้งเดียว แล้วฟังของที่เกิดใหม่
local snowPrompts = {}
local function trackSnow(d)
    if d:IsA("ProximityPrompt") and (d.ActionText == "Take Snowball"
        or (d.Parent and d.Parent:HasTag("Snowballs"))) then
        snowPrompts[d] = true
    end
end
task.spawn(function()
    for _, d in ipairs(workspace:GetDescendants()) do trackSnow(d) end
    for _, inst in ipairs(CollectionService:GetTagged("Snowballs")) do
        local pp = inst:FindFirstChildWhichIsA("ProximityPrompt", true)
        if pp then snowPrompts[pp] = true end
    end
end)
local snowConn = workspace.DescendantAdded:Connect(function(d)
    if alive() then trackSnow(d) end
end)

local function snowList()
    local list = {}
    for pp in pairs(snowPrompts) do
        if not pp:IsDescendantOf(workspace) then
            snowPrompts[pp] = nil
        else
            local obj = pp.Parent
            local pos = posOf(obj)
            -- ข้ามต้นแบบที่ซ่อนไว้ใต้แมพ (y ต่ำมาก)
            if pos and pos.Y > -500 then
                table.insert(list, { prompt = pp, pos = pos, kind = "snow", obj = obj })
            end
        end
    end
    return list
end

local function updateEsp()
    if not (cfg.esp or cfg.espSnow) then clearEsp(); return end
    local list = cfg.esp and scan({ candy = true, ornament = true, gift = true, elf = true }, true) or {}
    if cfg.espSnow then
        for _, it in ipairs(snowList()) do table.insert(list, it) end
    end
    local seen = {}
    local r = root()
    for _, item in ipairs(list) do
        seen[item.prompt] = true
        local e = espMap[item.prompt]
        if not e then
            local hl = Instance.new("Highlight")
            hl.FillTransparency = 0.6
            hl.OutlineColor = COLORS[item.kind]
            hl.FillColor = COLORS[item.kind]
            hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
            hl.Adornee = item.obj
            hl.Parent = espFolder
            local bb = Instance.new("BillboardGui")
            bb.Size = UDim2.fromOffset(120, 30)
            bb.AlwaysOnTop = true
            bb.StudsOffset = Vector3.new(0, 3, 0)
            bb.Adornee = item.obj:IsA("Model") and (item.obj.PrimaryPart or item.obj:FindFirstChildWhichIsA("BasePart", true)) or item.obj
            bb.Parent = espFolder
            local t = Instance.new("TextLabel")
            t.Size = UDim2.fromScale(1, 1)
            t.BackgroundTransparency = 1
            t.Font = Enum.Font.GothamBold
            t.TextSize = 13
            t.TextStrokeTransparency = 0.3
            t.TextColor3 = COLORS[item.kind]
            t.Parent = bb
            e = { hl = hl, bb = bb, t = t }
            espMap[item.prompt] = e
        end
        local mineTxt = (not item.house or item.house == myHouse()) and "" or (" [" .. item.house.Name .. "]")
        local dist = r and math.floor((item.pos - r.Position).Magnitude) or 0
        e.t.Text = ("%s %dm%s"):format(LABEL[item.kind], dist, mineTxt)
    end
    for pp, e in pairs(espMap) do
        if not seen[pp] then e.hl:Destroy(); e.bb:Destroy(); espMap[pp] = nil end
    end
end

task.spawn(function()
    while alive() do
        pcall(updateEsp)
        task.wait(1)
    end
    clearEsp()
    snowConn:Disconnect()
    espFolder:Destroy()
end)


---------------------------------------------------------------- หน้าต่าง (Fluent แบบเดียวกับสคริปต์อื่น)
local FLUENT_URL = "https://github.com/dawid-scripts/Fluent/releases/latest/download/main.lua"
local FLUENT_CACHE = "AutoFish/fluent.lua" -- ใช้ไฟล์เดียวกับตัวอื่น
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
    warn("[Xmas] โหลดหน้าต่างไม่ได้: " .. tostring(Fluent))
    return
end
if env.XmasFluent then pcall(function() env.XmasFluent:Destroy() end) end
env.XmasFluent = Fluent

local Window = Fluent:CreateWindow({
    Title = "Neighbors คริสต์มาส",
    SubTitle = "เก็บแคนดี้ • ของประดับ • เอลฟ์",
    TabWidth = 150,
    Size = UDim2.fromOffset(560, 400),
    Acrylic = false,
    Theme = "Darker",
    MinimizeKey = Enum.KeyCode.H,
})
local Tabs = {
    farm = Window:AddTab({ Title = "เก็บของ", Icon = "gift" }),
    other = Window:AddTab({ Title = "อื่นๆ", Icon = "settings" }),
}

local function tog(sec, id, title, desc, key)
    sec:AddToggle(id, { Title = title, Description = desc, Default = cfg[key] }):OnChanged(function(v)
        cfg[key] = v
    end)
end

local s1 = Tabs.farm:AddSection("เก็บอัตโนมัติ (วาร์ปไปกด E ให้)")
tog(s1, "XCandy", "🍬 เก็บแคนดี้เคน", "วาร์ปไปเก็บแคนดี้รอบบ้าน วนเช็คทุก 5 วิ", "candy")
tog(s1, "XOrn", "🎄 เก็บของประดับ", "Ornament ที่ซ่อนอยู่รอบบ้าน", "ornament")
tog(s1, "XGift", "🎁 เปิดของขวัญ", "กล่อง Present (Open Gift)", "gift")
tog(s1, "XElf", "🧝 จับเอลฟ์ที่ซ่อน", "Hidden Elves (Catch the elf)", "elf")

local s2 = Tabs.farm:AddSection("ตั้งค่า")
tog(s2, "XAll", "รวมบ้านคนอื่นด้วย", "ปิด = เฉพาะบ้านเรา • เปิดแล้วเกมอาจดึงตัวกลับบ้าน", "allHouses")
tog(s2, "XBack", "เก็บเสร็จกลับจุดเดิม", "", "goBack")
s2:AddDropdown("XMove", {
    Title = "วิธีไป",
    Description = "เดิน = ปลอดภัยสุด (ไปไม่ถึงจะลอยต่อ) • ลอย = ค่อยๆ ลอยไป • วาร์ป = เร็วแต่เสี่ยงโดนดึงกลับ",
    Values = { "เดิน", "ลอย", "วาร์ป" },
    Multi = false,
    Default = 1,
}):OnChanged(function(v) cfg.move = v end)
s2:AddSlider("XStand", {
    Title = "ยืนห่างของ (studs)", Description = "ยืนข้างๆ ไม่ซ้อน ปุ่ม E กดได้ไม่เกิน ~13",
    Default = cfg.standDist, Min = 2, Max = 10, Rounding = 0,
}):OnChanged(function(v) cfg.standDist = v end)
s2:AddSlider("XSettle", {
    Title = "รอก่อนกด E (วิ)", Description = "ถ้ายังกดไม่ติด เพิ่มค่านี้ (เน็ตช้าต้องรอนานขึ้น)",
    Default = cfg.settle, Min = 0.2, Max = 2, Rounding = 1,
}):OnChanged(function(v) cfg.settle = v end)
s2:AddSlider("XDelay", {
    Title = "พักระหว่างแต่ละอัน (วิ)", Default = cfg.delay, Min = 0.1, Max = 2, Rounding = 2,
}):OnChanged(function(v) cfg.delay = v end)
s2:AddButton({
    Title = "เก็บรอบเดียวตอนนี้ (ทุกอย่าง)",
    Callback = function()
        task.spawn(function()
            local saved = { cfg.candy, cfg.ornament, cfg.gift, cfg.elf }
            cfg.candy, cfg.ornament, cfg.gift, cfg.elf = true, true, true, true
            while busy do task.wait(0.1) end
            local okS, errS = pcall(sweep); if not okS then busy = false; stat.last = "ผิดพลาด: " .. tostring(errS) end
            cfg.candy, cfg.ornament, cfg.gift, cfg.elf = saved[1], saved[2], saved[3], saved[4]
        end)
    end,
})
s2:AddButton({ Title = "ลุกจากเก้าอี้", Callback = function() task.spawn(unseat) end })
local statusPara = Tabs.farm:AddParagraph({ Title = "สถานะ", Content = "-" })

local s3 = Tabs.other:AddSection("ปฏิทิน / ตัวช่วย")
tog(s3, "XDaily", "🎁 รับของขวัญรายวัน", "จุด Collect Gift รับได้ทุก 24 ชม.", "daily")
s3:AddButton({ Title = "🎁 รับของขวัญรายวันตอนนี้", Callback = function()
    task.spawn(function() while busy do task.wait(0.2) end busy = true pcall(claimDaily) busy = false end)
end })
tog(s3, "XAdvent", "📅 รับรางวัลปฏิทินอัตโนมัติ", "รับวันละครั้งตามที่เกมให้", "advent")
s3:AddButton({ Title = "📅 รับปฏิทินตอนนี้", Callback = function() task.spawn(claimAdvent) end })
tog(s3, "XEsp", "👁 ESP โชว์ของทุกบ้าน", "กรอบสี + ระยะ ของแคนดี้/ของประดับ/ของขวัญ/เอลฟ์", "esp")
tog(s3, "XEspSnow", "❄️ ESP กองหิมะ", "โชว์กองหิมะ (Take Snowball) ทั้งแมพ สีขาว + ระยะ", "espSnow")
tog(s3, "XAfk", "💤 กันหลุด AFK", "", "antiAfk")
s3:AddButton({
    Title = "ปิดสคริปต์",
    Description = "หยุดทุกอย่างและปิดหน้าต่าง",
    Callback = function()
        env.XmasRun = (env.XmasRun or 0) + 1
        pcall(function() Fluent:Destroy() end)
    end,
})

Window:SelectTab(1)
Fluent:Notify({ Title = "Neighbors คริสต์มาส", Content = "โหลดแล้ว • กด H ซ่อน/โชว์หน้าต่าง", Duration = 5 })

task.spawn(function()
    while alive() and not Fluent.Unloaded do
        pcall(function()
            local h = myHouse()
            local hum = getHum()
            statusPara:SetDesc(("แคนดี้: %d  •  บ้าน: %s%s\nได้แล้ว 🍬%d 🎄%d 🎁%d 🧝%d  •  เจอ %d\n%s\nวิธีกด E: %s\nปฏิทิน: %s  •  รายวัน: %s"):format(
                candyCount(), h and h.Name or "-", (hum and hum.SeatPart) and "  •  (นั่งอยู่)" or "",
                stat.candy, stat.ornament, stat.gift, stat.elf, stat.found, stat.last, stat.method, stat.advent, stat.daily))
        end)
        task.wait(0.5)
    end
    if alive() then env.XmasRun += 1 end
end)
