-- SmallServer v2.2 : คนในเซิร์ฟเกินที่ตั้ง (ปกติ 3) -> ย้ายไปเซิร์ฟที่มีคนน้อยกว่านั้นให้เอง
-- รันครั้งแรก = เปิด, รันซ้ำอีกครั้ง = ปิด
-- เปลี่ยนจำนวน: ใส่ getgenv().SmallServerMax = 5 ไว้บรรทัดก่อนรัน (นับรวมตัวเราด้วย)

local Http, TP, Players, Gui = game:GetService("HttpService"), game:GetService("TeleportService"), game:GetService("Players"), game:GetService("StarterGui")
local LP = Players.LocalPlayer
local SELF = "https://raw.githubusercontent.com/Noblesse779/RobloxLoader/claude/laughing-dirac-lxunj4/SmallServer.lua"
local env = (getgenv and getgenv()) or _G
local LIMIT = math.max(2, math.floor(tonumber(env.SmallServerMax) or 3))

local function tell(text)
    print("[SmallServer] " .. text)
    pcall(function() Gui:SetCore("SendNotification", { Title = "หาเซิร์ฟคนน้อย", Text = text, Duration = 6 }) end)
end

if env.__SmallServer then
    env.__SmallServer.on = false; env.__SmallServer = nil
    tell("ปิดแล้ว ไม่ย้ายเซิร์ฟให้อีก"); return
end
local me = { on = true }
env.__SmallServer = me

-- รายชื่อเซิร์ฟสาธารณะจาก Roblox เรียงจากคนน้อยไปมาก
local function fetch()
    local url = ("https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=Asc&excludeFullGames=true&limit=100"):format(game.PlaceId)
    for try = 1, 3 do
        local ok, data = pcall(function() return Http:JSONDecode(game:HttpGet(url)) end)
        if ok and type(data) == "table" and type(data.data) == "table" then return data.data end
        if try < 3 then task.wait(3 * try) end
    end
end

local function again() -- ให้สคริปต์นี้ทำงานต่อในเซิร์ฟใหม่
    local q = queue_on_teleport or queueonteleport or (syn and syn.queue_on_teleport)
    if q and not me.queued then me.queued = pcall(q, 'task.wait(4); ((getgenv and getgenv()) or _G).SmallServerMax = ' .. LIMIT .. '; loadstring(game:HttpGet("' .. SELF .. '"))()') end
end

local function move() -- คืน true = กำลังย้าย | false, เหตุผล
    local servers = fetch()
    if not servers then return false, "ดึงรายชื่อเซิร์ฟไม่ได้" end
    local list = {}
    for _, s in ipairs(servers) do
        local n, max = tonumber(s.playing), tonumber(s.maxPlayers)
        if type(s.id) == "string" and s.id ~= game.JobId and n and max and n >= 1 and n < LIMIT and n < max then
            table.insert(list, { id = s.id, n = n, max = max })
        end
    end
    if #list == 0 then return false, "ตอนนี้ไม่มีเซิร์ฟที่คนน้อยกว่า " .. LIMIT end
    table.sort(list, function(a, b) return a.n < b.n end)
    local failed = false
    local conn = TP.TeleportInitFailed:Connect(function(who) if who == LP then failed = true end end)
    for i = 1, math.min(5, #list) do -- อันแรกเต็มหรือปิดไปแล้ว ลองอันถัดไป
        if not me.on then break end
        local s = list[i]; failed = false
        tell(("กำลังไปเซิร์ฟที่มี %d/%d คน"):format(s.n, s.max)); again()
        local ok = pcall(function() TP:TeleportToPlaceInstance(game.PlaceId, s.id, LP) end)
        local stop = os.clock() + 20
        while ok and not failed and os.clock() < stop do task.wait(0.2) end
        if ok and not failed then conn:Disconnect(); return true end
        task.wait(1.5)
    end
    conn:Disconnect()
    return false, "จอยไม่สำเร็จ"
end

tell(("เปิดแล้ว • ตอนนี้ %d คน เกิน %d คนจะย้ายให้"):format(#Players:GetPlayers(), LIMIT))
task.spawn(function()
    local over, said = 0, nil
    while me.on do
        over = #Players:GetPlayers() > LIMIT and over + 1 or 0
        if over >= 2 then -- เกินติดกัน 2 รอบ ไม่ใช่คนแวะเข้ามาแล้วออก
            local ok, why = move(); over = 0
            if not ok and me.on and said ~= why then said = why; tell(why .. " เดี๋ยวลองใหม่ให้ทุก 1 นาที") end
            task.wait(60)
        else
            task.wait(5)
        end
    end
end)
