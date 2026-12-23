-- SmallServer v1.0 : หาเซิร์ฟที่คนน้อยที่สุดของเกมที่เล่นอยู่ แล้วจอยให้ครั้งเดียว
local Http, TP, Players, Gui = game:GetService("HttpService"), game:GetService("TeleportService"), game:GetService("Players"), game:GetService("StarterGui")
local LP = Players.LocalPlayer

local function tell(text)
    print("[SmallServer] " .. text)
    pcall(function() Gui:SetCore("SendNotification", { Title = "หาเซิร์ฟคนน้อย", Text = text, Duration = 6 }) end)
end

-- รายชื่อเซิร์ฟสาธารณะจาก Roblox เรียงจากคนน้อยไปมาก
local function fetch()
    local url = ("https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=Asc&excludeFullGames=true&limit=100"):format(game.PlaceId)
    for try = 1, 3 do
        local ok, data = pcall(function() return Http:JSONDecode(game:HttpGet(url)) end)
        if ok and type(data) == "table" and type(data.data) == "table" then return data.data end
        if try < 3 then task.wait(3 * try) end
    end
end

tell("กำลังหาเซิร์ฟ...")
local servers = fetch()
if not servers then tell("ดึงรายชื่อเซิร์ฟไม่ได้ รอสักครู่แล้วรันใหม่"); return end

local list = {}
for _, s in ipairs(servers) do
    local n, max = tonumber(s.playing), tonumber(s.maxPlayers)
    if type(s.id) == "string" and s.id ~= game.JobId and n and max and n >= 1 and n < max then
        table.insert(list, { id = s.id, n = n, max = max })
    end
end
table.sort(list, function(a, b) return a.n < b.n end)

local here = #Players:GetPlayers()
if #list == 0 then tell("ไม่เจอเซิร์ฟอื่นที่ว่าง"); return end
if list[1].n + 1 >= here then tell(("เซิร์ฟนี้คนน้อยสุดแล้ว (%d คน)"):format(here)); return end

-- จอยอันที่คนน้อยสุด ถ้าเต็มหรือปิดไปแล้วลองอันถัดไป
local failed = false
local conn = TP.TeleportInitFailed:Connect(function(who) if who == LP then failed = true end end)
for i = 1, math.min(5, #list) do
    local s = list[i]
    if s.n + 1 >= here then break end
    failed = false
    tell(("กำลังไปเซิร์ฟที่มี %d/%d คน"):format(s.n, s.max))
    local ok = pcall(function() TP:TeleportToPlaceInstance(game.PlaceId, s.id, LP) end)
    local stop = os.clock() + 20
    while ok and not failed and os.clock() < stop do task.wait(0.2) end
    if ok and not failed then conn:Disconnect(); return end
    task.wait(1.5)
end
conn:Disconnect()
tell("จอยไม่สำเร็จ ลองรันใหม่อีกครั้ง")
