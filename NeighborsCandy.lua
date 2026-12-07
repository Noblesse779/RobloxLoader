-- เก็บแคนดี้เคน (อีเวนต์คริสต์มาส) แบบวาร์ปไปเก็บ: เกม PlaceId 115914347060653 (Neighbors ไทย)
-- อ่านจากดั้มเกม:
--   แคนดี้อยู่ใน workspace.Places.<บ้าน>.Server.PresentLocations.<จุด>.CandyCane
--   และ .SantaPresentLocations.<เลข>.CandyCane  มีปุ่ม E "Pick up" (กดทันที ระยะ ~13.5 studs)
--   ตัวเลขแคนดี้ = LocalPlayer:GetAttribute("CandyCane")
--   ClientAntiCheat: ถ้าอยู่ในบ้าน (CurrentInternalMap) แล้วตัวออกนอกเขตบ้าน จะถูกดึงกลับ
--     จึงเก็บเฉพาะ "บ้านของเรา" เป็นค่าเริ่มต้น (อีเวนต์บอกให้เก็บแคนดี้รอบบ้านตัวเอง)
-- ทุกฟังก์ชันเริ่มที่ "ปิด"

local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer

local env = (typeof(getgenv) == "function" and getgenv()) or _G
env.CandyRun = (env.CandyRun or 0) + 1
local RUN = env.CandyRun -- รันซ้ำ = ตัวเก่าหยุดเอง
local function alive() return env.CandyRun == RUN end

local cfg = {
    on = false,        -- เก็บอัตโนมัติ
    allHouses = false, -- ลองเก็บบ้านคนอื่นด้วย (อาจถูกดึงกลับ / เซิร์ฟไม่ให้)
    goBack = true,     -- เก็บเสร็จกลับจุดเดิม
    delay = 0.35,      -- พักระหว่างแต่ละอัน (วินาที)
    loopWait = 5,      -- รอบละกี่วินาที
}
local stat = { got = 0, last = "-", found = 0 }

local function root()
    local c = LocalPlayer.Character
    return c and c:FindFirstChild("HumanoidRootPart")
end

local function candyCount()
    return tonumber(LocalPlayer:GetAttribute("CandyCane")) or 0
end

---------------------------------------------------------------- หาบ้านและแคนดี้
local Places = workspace:WaitForChild("Places")

local function myHouse()
    for _, p in ipairs(Places:GetChildren()) do
        if p:GetAttribute("OwnerId") == LocalPlayer.UserId then return p end
    end
    local cur = LocalPlayer:GetAttribute("CurrentInternalMap")
    return cur and Places:FindFirstChild(cur) or nil
end

local function posOf(inst)
    if inst:IsA("BasePart") then return inst.Position end
    if inst:IsA("Model") then return inst:GetPivot().Position end
    local bp = inst:FindFirstChildWhichIsA("BasePart", true)
    return bp and bp.Position
end

-- คืนรายการ { prompt, pos, house }
local function findCandies()
    local list = {}
    local mine = myHouse()
    for _, house in ipairs(Places:GetChildren()) do
        if cfg.allHouses or house == mine then
            local server = house:FindFirstChild("Server")
            if server then
                for _, folderName in ipairs({ "PresentLocations", "SantaPresentLocations" }) do
                    local folder = server:FindFirstChild(folderName)
                    if folder then
                        for _, spot in ipairs(folder:GetChildren()) do
                            local cc = spot:FindFirstChild("CandyCane")
                            local pp = cc and cc:FindFirstChildWhichIsA("ProximityPrompt", true)
                            local pos = cc and posOf(cc)
                            if pp and pp.Enabled and pos then
                                table.insert(list, { prompt = pp, pos = pos, house = house.Name, cc = cc })
                            end
                        end
                    end
                end
            end
        end
    end
    -- เรียงจากใกล้ไปไกล
    local r = root()
    if r then
        table.sort(list, function(a, b) return (a.pos - r.Position).Magnitude < (b.pos - r.Position).Magnitude end)
    end
    return list
end

---------------------------------------------------------------- กดปุ่ม E
local function press(pp)
    if typeof(fireproximityprompt) == "function" then
        local ok = pcall(fireproximityprompt, pp)
        if ok then return end
    end
    pcall(function()
        pp:InputHoldBegin()
        task.wait((pp.HoldDuration or 0) + 0.05)
        pp:InputHoldEnd()
    end)
end

local function collect(item)
    local r = root()
    if not r then return false end
    r.AssemblyLinearVelocity = Vector3.zero
    r.CFrame = CFrame.new(item.pos + Vector3.new(0, 3, 0))
    task.wait(0.15)
    local before = candyCount()
    for _ = 1, 3 do
        if not (item.prompt.Parent and item.prompt.Enabled) then break end
        press(item.prompt)
        local t = os.clock() + 0.8
        while os.clock() < t and item.prompt.Parent and item.prompt.Enabled and candyCount() == before do
            task.wait(0.05)
        end
        if candyCount() > before or not item.prompt.Parent or not item.prompt.Enabled then break end
    end
    local gained = candyCount() - before
    if gained > 0 then stat.got += gained end
    return gained > 0 or not item.prompt.Parent or not item.prompt.Enabled
end

local busy = false
local function sweep()
    if busy then return end
    busy = true
    local list = findCandies()
    stat.found = #list
    if #list == 0 then
        stat.last = myHouse() and "ไม่มีแคนดี้รอบบ้าน (รอเกิดใหม่)" or "ไม่เจอบ้านของเรา"
        busy = false
        return
    end
    local r = root()
    local back = r and r.CFrame
    local ok = 0
    for _, item in ipairs(list) do
        if not (alive() and cfg.on) then break end
        if collect(item) then ok += 1 end
        task.wait(cfg.delay)
    end
    if cfg.goBack and back then
        local r2 = root()
        if r2 then r2.AssemblyLinearVelocity = Vector3.zero; r2.CFrame = back end
    end
    stat.last = ("เก็บได้ %d/%d อัน"):format(ok, #list)
    busy = false
end

task.spawn(function()
    while alive() do
        if cfg.on then pcall(sweep) end
        local t = os.clock() + cfg.loopWait
        while alive() and os.clock() < t do task.wait(0.25) end
    end
end)

---------------------------------------------------------------- หน้าต่าง
local guiParent = (typeof(gethui) == "function" and gethui()) or game:GetService("CoreGui")
local old = guiParent:FindFirstChild("CandyCaneUI")
if old then old:Destroy() end

local gui = Instance.new("ScreenGui")
gui.Name = "CandyCaneUI"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = guiParent

local frame = Instance.new("Frame")
frame.Size = UDim2.fromOffset(250, 236)
frame.Position = UDim2.new(0, 20, 0.5, -118)
frame.BackgroundColor3 = Color3.fromRGB(24, 26, 32)
frame.BorderSizePixel = 0
frame.Active = true
frame.Draggable = true
frame.Parent = gui
Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 10)

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -40, 0, 30)
title.Position = UDim2.fromOffset(12, 4)
title.BackgroundTransparency = 1
title.Font = Enum.Font.GothamBold
title.TextSize = 15
title.TextXAlignment = Enum.TextXAlignment.Left
title.TextColor3 = Color3.fromRGB(255, 120, 120)
title.Text = "🍬 เก็บแคนดี้เคน"
title.Parent = frame

local close = Instance.new("TextButton")
close.Size = UDim2.fromOffset(26, 26)
close.Position = UDim2.new(1, -32, 0, 6)
close.BackgroundColor3 = Color3.fromRGB(45, 48, 58)
close.TextColor3 = Color3.new(1, 1, 1)
close.Font = Enum.Font.GothamBold
close.Text = "✕"
close.Parent = frame
Instance.new("UICorner", close).CornerRadius = UDim.new(0, 6)
close.MouseButton1Click:Connect(function()
    cfg.on = false
    env.CandyRun = (env.CandyRun or 0) + 1
    gui:Destroy()
end)

local function toggle(y, text, key)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(1, -24, 0, 30)
    b.Position = UDim2.fromOffset(12, y)
    b.Font = Enum.Font.Gotham
    b.TextSize = 13
    b.TextColor3 = Color3.new(1, 1, 1)
    b.AutoButtonColor = true
    b.Parent = frame
    Instance.new("UICorner", b).CornerRadius = UDim.new(0, 7)
    local function paint()
        b.Text = (cfg[key] and "✅ " or "⬜ ") .. text
        b.BackgroundColor3 = cfg[key] and Color3.fromRGB(40, 110, 70) or Color3.fromRGB(45, 48, 58)
    end
    b.MouseButton1Click:Connect(function() cfg[key] = not cfg[key]; paint() end)
    paint()
    return b
end

toggle(40, "เก็บแคนดี้อัตโนมัติ (วาร์ป)", "on")
toggle(76, "รวมบ้านคนอื่นด้วย (อาจไม่ได้)", "allHouses")
toggle(112, "เก็บเสร็จกลับจุดเดิม", "goBack")

local once = Instance.new("TextButton")
once.Size = UDim2.new(1, -24, 0, 30)
once.Position = UDim2.fromOffset(12, 148)
once.BackgroundColor3 = Color3.fromRGB(70, 90, 160)
once.TextColor3 = Color3.new(1, 1, 1)
once.Font = Enum.Font.GothamBold
once.TextSize = 13
once.Text = "เก็บรอบเดียวตอนนี้"
once.Parent = frame
Instance.new("UICorner", once).CornerRadius = UDim.new(0, 7)
once.MouseButton1Click:Connect(function()
    task.spawn(function()
        local was = cfg.on
        cfg.on = true
        pcall(sweep)
        cfg.on = was
    end)
end)

local info = Instance.new("TextLabel")
info.Size = UDim2.new(1, -24, 0, 46)
info.Position = UDim2.fromOffset(12, 184)
info.BackgroundTransparency = 1
info.Font = Enum.Font.Gotham
info.TextSize = 12
info.TextWrapped = true
info.TextXAlignment = Enum.TextXAlignment.Left
info.TextYAlignment = Enum.TextYAlignment.Top
info.TextColor3 = Color3.fromRGB(190, 196, 210)
info.Parent = frame

task.spawn(function()
    while alive() and gui.Parent do
        info.Text = ("แคนดี้: %d  (+%d)\nเจอ %d อัน • %s"):format(candyCount(), stat.got, stat.found, stat.last)
        task.wait(0.5)
    end
end)
