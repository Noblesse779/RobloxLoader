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
    advent = false,    -- รับรางวัลปฏิทินอัตโนมัติ
    esp = false,       -- โชว์ตำแหน่งของทั้งหมด
    antiAfk = false,   -- กันหลุดเพราะไม่ขยับ
    delay = 0.35,
    loopWait = 5,
}
local stat = { candy = 0, ornament = 0, gift = 0, elf = 0, last = "-", found = 0, advent = "-" }

local function root()
    local c = LocalPlayer.Character
    return c and c:FindFirstChild("HumanoidRootPart")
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
    if act == "Catch the elf" or name == "HidingElf" then return "elf", obj end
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

---------------------------------------------------------------- กดปุ่ม E
local function press(pp)
    if typeof(fireproximityprompt) == "function" then
        if pcall(fireproximityprompt, pp) then return end
    end
    pcall(function()
        pp:InputHoldBegin()
        task.wait((pp.HoldDuration or 0) + 0.05)
        pp:InputHoldEnd()
    end)
end

local function gone(item)
    local pp = item.prompt
    return not (pp.Parent and pp.Enabled and pp:IsDescendantOf(workspace))
end

local function warpTo(pos)
    local r = root()
    if not r then return false end
    r.AssemblyLinearVelocity = Vector3.zero
    r.CFrame = CFrame.new(pos + Vector3.new(0, 3, 0))
    return true
end

local function collect(item)
    -- เอลฟ์ขยับได้ อัปเดตตำแหน่งล่าสุดก่อนวาร์ป
    local pos = posOf(item.obj) or item.pos
    if not warpTo(pos) then return false end
    task.wait(0.15)
    local before = candyCount()
    for _ = 1, 3 do
        if gone(item) then break end
        if item.kind == "elf" then warpTo(posOf(item.obj) or pos) end
        press(item.prompt)
        local t = os.clock() + 0.8
        while os.clock() < t and not gone(item) and candyCount() == before do task.wait(0.05) end
        if gone(item) or candyCount() > before then break end
    end
    local ok = gone(item) or candyCount() > before
    if ok then stat[item.kind] += 1 end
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
        if r2 then r2.AssemblyLinearVelocity = Vector3.zero; r2.CFrame = back end
    end
    stat.last = ("รอบล่าสุด: ได้ %d/%d"):format(ok, #list)
    busy = false
end

task.spawn(function()
    while alive() do
        pcall(sweep)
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
}
local LABEL = { candy = "🍬 แคนดี้", ornament = "🎄 ของประดับ", gift = "🎁 ของขวัญ", elf = "🧝 เอลฟ์" }
local espFolder = Instance.new("Folder")
espFolder.Name = "XmasESP"
espFolder.Parent = guiParent
local espMap = {} -- prompt -> {hl, bb}

local function clearEsp()
    for pp, e in pairs(espMap) do
        e.hl:Destroy(); e.bb:Destroy(); espMap[pp] = nil
    end
end

local function updateEsp()
    if not cfg.esp then clearEsp(); return end
    local list = scan({ candy = true, ornament = true, gift = true, elf = true }, true)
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
        local mineTxt = item.house == myHouse() and "" or (" [" .. item.house.Name .. "]")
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
    espFolder:Destroy()
end)

---------------------------------------------------------------- หน้าต่าง
local old = guiParent:FindFirstChild("XmasHubUI")
if old then old:Destroy() end

local gui = Instance.new("ScreenGui")
gui.Name = "XmasHubUI"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = guiParent

local W, ROW = 260, 32
local frame = Instance.new("Frame")
frame.Size = UDim2.fromOffset(W, 40)
frame.Position = UDim2.new(0, 20, 0.5, -230)
frame.BackgroundColor3 = Color3.fromRGB(24, 26, 32)
frame.BorderSizePixel = 0
frame.Active = true
frame.Draggable = true
frame.Parent = gui
Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 10)

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -76, 0, 30)
title.Position = UDim2.fromOffset(12, 4)
title.BackgroundTransparency = 1
title.Font = Enum.Font.GothamBold
title.TextSize = 15
title.TextXAlignment = Enum.TextXAlignment.Left
title.TextColor3 = Color3.fromRGB(255, 120, 120)
title.Text = "🎄 Neighbors คริสต์มาส"
title.Parent = frame

local function smallBtn(x, txt)
    local b = Instance.new("TextButton")
    b.Size = UDim2.fromOffset(26, 26)
    b.Position = UDim2.new(1, x, 0, 6)
    b.BackgroundColor3 = Color3.fromRGB(45, 48, 58)
    b.TextColor3 = Color3.new(1, 1, 1)
    b.Font = Enum.Font.GothamBold
    b.Text = txt
    b.Parent = frame
    Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
    return b
end
local close = smallBtn(-32, "✕")
local mini = smallBtn(-62, "–")

local body = Instance.new("Frame")
body.BackgroundTransparency = 1
body.Position = UDim2.fromOffset(0, 38)
body.Size = UDim2.new(1, 0, 0, 0)
body.Parent = frame

local y = 0
local function section(text)
    local l = Instance.new("TextLabel")
    l.Size = UDim2.new(1, -24, 0, 20)
    l.Position = UDim2.fromOffset(12, y)
    l.BackgroundTransparency = 1
    l.Font = Enum.Font.GothamBold
    l.TextSize = 12
    l.TextXAlignment = Enum.TextXAlignment.Left
    l.TextColor3 = Color3.fromRGB(140, 150, 170)
    l.Text = text
    l.Parent = body
    y += 22
end

local function toggle(text, key)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(1, -24, 0, ROW - 4)
    b.Position = UDim2.fromOffset(12, y)
    b.Font = Enum.Font.Gotham
    b.TextSize = 13
    b.TextXAlignment = Enum.TextXAlignment.Left
    b.TextColor3 = Color3.new(1, 1, 1)
    b.Parent = body
    Instance.new("UICorner", b).CornerRadius = UDim.new(0, 7)
    local pad = Instance.new("UIPadding", b); pad.PaddingLeft = UDim.new(0, 8)
    local function paint()
        b.Text = (cfg[key] and "✅ " or "⬜ ") .. text
        b.BackgroundColor3 = cfg[key] and Color3.fromRGB(40, 110, 70) or Color3.fromRGB(45, 48, 58)
    end
    b.MouseButton1Click:Connect(function() cfg[key] = not cfg[key]; paint() end)
    paint()
    y += ROW
end

local function button(text, color, fn)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(1, -24, 0, ROW - 4)
    b.Position = UDim2.fromOffset(12, y)
    b.BackgroundColor3 = color
    b.TextColor3 = Color3.new(1, 1, 1)
    b.Font = Enum.Font.GothamBold
    b.TextSize = 13
    b.Text = text
    b.Parent = body
    Instance.new("UICorner", b).CornerRadius = UDim.new(0, 7)
    b.MouseButton1Click:Connect(function() task.spawn(fn) end)
    y += ROW
end

section("เก็บอัตโนมัติ (วาร์ป)")
toggle("🍬 เก็บแคนดี้เคน", "candy")
toggle("🎄 เก็บของประดับ", "ornament")
toggle("🎁 เปิดของขวัญ", "gift")
toggle("🧝 จับเอลฟ์ที่ซ่อน", "elf")
toggle("รวมบ้านคนอื่นด้วย (อาจไม่ได้)", "allHouses")
toggle("เก็บเสร็จกลับจุดเดิม", "goBack")
button("เก็บรอบเดียวตอนนี้ (ทุกอย่าง)", Color3.fromRGB(70, 90, 160), function()
    local saved = { cfg.candy, cfg.ornament, cfg.gift, cfg.elf }
    cfg.candy, cfg.ornament, cfg.gift, cfg.elf = true, true, true, true
    while busy do task.wait(0.1) end
    pcall(sweep)
    cfg.candy, cfg.ornament, cfg.gift, cfg.elf = saved[1], saved[2], saved[3], saved[4]
end)
section("อื่นๆ")
toggle("📅 รับรางวัลปฏิทินอัตโนมัติ", "advent")
button("📅 รับปฏิทินตอนนี้", Color3.fromRGB(70, 90, 160), function() pcall(claimAdvent) end)
toggle("👁 ESP โชว์ของทุกบ้าน", "esp")
toggle("💤 กันหลุด AFK", "antiAfk")

local info = Instance.new("TextLabel")
info.Size = UDim2.new(1, -24, 0, 66)
info.Position = UDim2.fromOffset(12, y + 2)
info.BackgroundTransparency = 1
info.Font = Enum.Font.Gotham
info.TextSize = 12
info.TextWrapped = true
info.TextXAlignment = Enum.TextXAlignment.Left
info.TextYAlignment = Enum.TextYAlignment.Top
info.TextColor3 = Color3.fromRGB(190, 196, 210)
info.Parent = body
y += 70

body.Size = UDim2.new(1, 0, 0, y)
local FULL = 38 + y + 6
frame.Size = UDim2.fromOffset(W, FULL)

local minimized = false
mini.MouseButton1Click:Connect(function()
    minimized = not minimized
    body.Visible = not minimized
    frame.Size = UDim2.fromOffset(W, minimized and 40 or FULL)
end)
close.MouseButton1Click:Connect(function()
    env.XmasRun = (env.XmasRun or 0) + 1
    gui:Destroy()
end)

task.spawn(function()
    while alive() and gui.Parent do
        local h = myHouse()
        info.Text = ("แคนดี้: %d | บ้าน: %s\nได้: 🍬%d 🎄%d 🎁%d 🧝%d • เจอ %d\n%s\nปฏิทิน: %s"):format(
            candyCount(), h and h.Name or "-", stat.candy, stat.ornament, stat.gift, stat.elf,
            stat.found, stat.last, stat.advent)
        task.wait(0.5)
    end
    if gui.Parent then gui:Destroy() end
end)
