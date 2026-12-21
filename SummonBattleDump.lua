-- SummonBattleDump v1.0 • 21/12
-- ดัมป์เฉพาะระบบ Summon (สุ่ม) และ Battle (สู้) ฝั่งที่เครื่องเราเห็นได้ ใช้ได้ทุกเกม
--   1) สคริปต์/โมดูลที่ชื่อหรือที่อยู่เกี่ยวกับ Summon/Battle (ReplicatedStorage, ReplicatedFirst, StarterPlayer, PlayerScripts, PlayerGui)
--      -> โค้ด (ถ้าตัวรันมี decompile) + ค่าข้างในโมดูล (ตาราง/ตัวเลข เช่น เรตสุ่ม pity สูตรดาเมจ)
--   2) คำสั่งที่ส่งไป-กลับกับเซิร์ฟเวอร์ (Remote) ระหว่างที่คุณกดสุ่ม / เข้าสู้ ตามเวลาที่ตั้ง
-- หมายเหตุ: ServerScriptService อยู่บนเซิร์ฟเวอร์ ไม่ถูกส่งมาที่เครื่อง ดัมป์ไม่ได้ทุกตัวรัน
-- ไฟล์ออกที่: SBDump/<PlaceId>_<วันเวลา>/ (00_index.txt, scripts_N.txt, modules.txt, remotes.txt)
--
-- ตั้งค่าได้ก่อนรัน (ไม่ตั้ง = ค่าเริ่มต้น):
--   getgenv().SBDumpConfig = { seconds = 120, keywords = { "summon", "battle" } }

local env = (getgenv and getgenv()) or _G
local C = env.SBDumpConfig or {}
local SECONDS = tonumber(C.seconds) or 120
local KEYWORDS = C.keywords or {
    -- ไม่ใส่คำสั้นที่ไปตรงคำอื่นมั่ว (roll=Scroll, hit=White, stat=State, rate=Generate)
    "summon", "banner", "gacha", "pity", "odds", "featured", "egg", "hatch",
    "battle", "combat", "fight", "damage", "attack", "skill", "ability", "wave", "enemy", "boss",
}
local CHUNK = 3500000 -- ขนาดไฟล์ scripts_N.txt ต่อไฟล์ (ตัวอักษร)

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local LP = Players.LocalPlayer
local HttpService = game:GetService("HttpService")

local canWrite = typeof(writefile) == "function" and typeof(makefolder) == "function"
local stamp = os.date("%m%d_%H%M%S")
local PLACE = string.format("%.0f", tonumber(game.PlaceId) or 0)
local DIR = ("SBDump/%s_%s"):format(PLACE, stamp)

local function note(msg)
    print("[SBDump] " .. msg)
    pcall(function()
        game:GetService("StarterGui"):SetCore("SendNotification", { Title = "SBDump", Text = msg, Duration = 6 })
    end)
end

if not canWrite then note("ตัวรันนี้ไม่มี writefile/makefolder เขียนไฟล์ไม่ได้"); return end
pcall(makefolder, "SBDump")
pcall(makefolder, DIR)

-- ตรงกับคำค้นไหม (ไม่สนตัวพิมพ์เล็ก/ใหญ่)
local function match(s)
    s = string.lower(tostring(s))
    for _, k in ipairs(KEYWORDS) do
        if string.find(s, string.lower(k), 1, true) then return k end
    end
    return nil
end

---------------------------------------------------------------- แปลงค่าเป็นข้อความ (จำกัดความลึก/จำนวน กันไฟล์ใหญ่เกิน)
local function fmtValue(v, depth, seen)
    depth = depth or 0
    seen = seen or {}
    local t = typeof(v)
    if t == "string" then
        if #v > 300 then v = v:sub(1, 300) .. "...(" .. #v .. ")" end
        return string.format("%q", v)
    elseif t == "number" or t == "boolean" or t == "nil" then
        return tostring(v)
    elseif t == "Instance" then
        local ok, full = pcall(function() return v:GetFullName() end)
        return "<" .. v.ClassName .. " " .. (ok and full or v.Name) .. ">"
    elseif t == "function" then
        return "<function>"
    elseif t == "table" then
        if seen[v] then return "<วนซ้ำ>" end
        if depth >= 4 then return "{...}" end
        seen[v] = true
        local pad = string.rep("  ", depth + 1)
        local parts, n = {}, 0
        local keys = {}
        for k in pairs(v) do table.insert(keys, k) end
        table.sort(keys, function(a, b)
            local ta, tb = type(a), type(b)
            if ta ~= tb then return ta < tb end
            if ta == "number" or ta == "string" then return a < b end
            return tostring(a) < tostring(b)
        end)
        for _, k in ipairs(keys) do
            n += 1
            if n > 300 then table.insert(parts, pad .. ("...อีก %d ค่า"):format(#keys - 300)); break end
            local ks = type(k) == "string" and k or ("[" .. fmtValue(k, depth + 1, seen) .. "]")
            table.insert(parts, pad .. ks .. " = " .. fmtValue(v[k], depth + 1, seen))
        end
        seen[v] = nil
        if #parts == 0 then return "{}" end
        return "{\n" .. table.concat(parts, ",\n") .. "\n" .. string.rep("  ", depth) .. "}"
    else
        return "<" .. t .. " " .. tostring(v) .. ">"
    end
end

---------------------------------------------------------------- 1) หาสคริปต์/โมดูล
local roots = { RS, game:GetService("ReplicatedFirst"), game:GetService("StarterPlayer") }
pcall(function() table.insert(roots, LP:WaitForChild("PlayerScripts", 5)) end)
pcall(function() table.insert(roots, LP:FindFirstChildOfClass("PlayerGui")) end)

local found, seenScript = {}, {}
local function consider(s)
    if seenScript[s] then return end
    if not (s:IsA("ModuleScript") or s:IsA("LocalScript")) then return end
    local ok, full = pcall(function() return s:GetFullName() end)
    full = ok and full or s.Name
    local hit = match(full)
    if hit then
        seenScript[s] = true
        table.insert(found, { inst = s, path = full, why = hit })
    end
end
for _, r in ipairs(roots) do
    if r then for _, d in ipairs(r:GetDescendants()) do consider(d) end end
end
-- โมดูลที่โหลดอยู่แต่ไม่อยู่ในโฟลเดอร์ที่สแกน (ถ้าตัวรันมี getloadedmodules)
if typeof(getloadedmodules) == "function" then
    pcall(function() for _, m in ipairs(getloadedmodules()) do consider(m) end end)
end
table.sort(found, function(a, b) return a.path < b.path end)
note(("เจอสคริปต์/โมดูลที่เกี่ยวข้อง %d ตัว • กำลังดึงโค้ด..."):format(#found))

-- โค้ด (decompile) แบ่งไฟล์
local canDecomp = typeof(decompile) == "function"
local chunkIdx, chunkBuf, chunkLen = 1, {}, 0
local function flushChunk()
    if #chunkBuf == 0 then return end
    pcall(writefile, ("%s/scripts_%d.txt"):format(DIR, chunkIdx), table.concat(chunkBuf))
    chunkIdx += 1
    chunkBuf, chunkLen = {}, 0
end
local index = { ("SummonBattleDump • PlaceId %s • %s"):format(PLACE, os.date("%Y-%m-%d %H:%M:%S")),
    ("คำค้น: %s"):format(table.concat(KEYWORDS, ", ")),
    ("decompile: %s • getloadedmodules: %s • hookmetamethod: %s"):format(tostring(canDecomp), tostring(typeof(getloadedmodules) == "function"), tostring(typeof(hookmetamethod) == "function")),
    "", "สคริปต์/โมดูล (ที่อยู่ • คำที่ตรง • ไฟล์):" }
for i, f in ipairs(found) do
    local src
    if canDecomp then
        local ok, r = pcall(decompile, f.inst)
        src = ok and type(r) == "string" and r or ("-- decompile ไม่ได้: " .. tostring(r))
    else
        src = "-- ตัวรันนี้ไม่มี decompile (ดูค่าข้างในโมดูลใน modules.txt แทน)"
    end
    local block = ("-- ==== %s (%s) [ตรงคำ: %s]\n%s\n\n"):format(f.path, f.inst.ClassName, f.why, src)
    if chunkLen + #block > CHUNK then flushChunk() end
    table.insert(chunkBuf, block)
    chunkLen += #block
    table.insert(index, ("  %s • %s • scripts_%d.txt"):format(f.path, f.why, chunkIdx))
    if i % 25 == 0 then task.wait() end
end
flushChunk()

-- ค่าข้างในโมดูล (require แล้วเขียนเป็นข้อความ: ตารางเรต / pity / สูตร / ค่าสถิติ)
local modOut = {}
for i, f in ipairs(found) do
    if f.inst:IsA("ModuleScript") then
        local ok, m = pcall(require, f.inst)
        table.insert(modOut, ("-- ==== %s\n%s\n"):format(f.path, ok and fmtValue(m) or ("require ไม่ได้: " .. tostring(m))))
    end
    if i % 25 == 0 then task.wait() end
end
pcall(writefile, DIR .. "/modules.txt", table.concat(modOut, "\n"))

---------------------------------------------------------------- 2) ดักคำสั่ง Remote ระหว่างกดสุ่ม / สู้
local rlog, rcount, RMAX = {}, 0, 3000
local t0 = os.clock()
local function addLog(dir, remote, method, args, ret)
    if rcount >= RMAX then return end
    rcount += 1
    local ok, full = pcall(function() return remote:GetFullName() end)
    local line = ("[%6.2f] %s %s:%s(%s)"):format(os.clock() - t0, dir, ok and full or tostring(remote), method,
        (function()
            local o = {}
            for i = 1, args.n or #args do table.insert(o, fmtValue(args[i], 1)) end
            return table.concat(o, ", ")
        end)())
    if ret then line = line .. "\n    -> ตอบกลับ: " .. fmtValue(ret, 1) end
    table.insert(rlog, line)
end
-- ตรงคำค้นที่ชื่อ Remote หรือที่ค่าที่ส่ง (เกมส่วนใหญ่ส่งชื่อระบบเป็นค่าแรก เช่น Func("Net"):InvokeServer("summon", ...))
local function relevant(remote, args)
    if match(remote.Name) then return true end
    for i = 1, math.min(args.n or #args, 3) do
        if type(args[i]) == "string" and match(args[i]) then return true end
    end
    return false
end

local hooked, oldNamecall = false, nil
if typeof(hookmetamethod) == "function" and typeof(getnamecallmethod) == "function" then
    local old
    old = hookmetamethod(game, "__namecall", function(self, ...)
        local method = getnamecallmethod()
        if (method == "FireServer" or method == "InvokeServer") and typeof(self) == "Instance"
            and (self:IsA("RemoteEvent") or self:IsA("RemoteFunction") or self:IsA("UnreliableRemoteEvent"))
            and not (typeof(checkcaller) == "function" and checkcaller()) and os.clock() - t0 < SECONDS then
            local args = table.pack(...)
            if relevant(self, args) then
                if method == "InvokeServer" then
                    local res = table.pack(old(self, ...))
                    pcall(addLog, "ส่ง", self, method, args, res.n > 0 and res[1] or nil)
                    return table.unpack(res, 1, res.n)
                end
                pcall(addLog, "ส่ง", self, method, args, nil)
            end
        end
        return old(self, ...)
    end)
    oldNamecall = old
    hooked = true
end
-- ฝั่งเซิร์ฟส่งมาหาเรา (OnClientEvent) ของ Remote ที่ชื่อตรงคำค้น
local cons = {}
for _, r in ipairs(RS:GetDescendants()) do
    if (r:IsA("RemoteEvent") or r:IsA("UnreliableRemoteEvent")) and match(r.Name) then
        table.insert(cons, r.OnClientEvent:Connect(function(...)
            if os.clock() - t0 < SECONDS then addLog("รับ", r, "OnClientEvent", table.pack(...), nil) end
        end))
    end
end

note(("ดึงโค้ดเสร็จ (%d ตัว) • กำลังดัก Remote %d วิ: กดสุ่ม / เข้าสู้ ตอนนี้เลย%s"):format(#found, SECONDS,
    hooked and "" or " (ตัวรันไม่มี hookmetamethod ดักได้แค่ฝั่งรับ)"))
task.wait(SECONDS)
for _, c in ipairs(cons) do pcall(function() c:Disconnect() end) end
-- คืนตัวดักกลับเป็นของเดิม (ไม่ทิ้งค้างไว้ในเกม)
if hooked and oldNamecall then pcall(hookmetamethod, game, "__namecall", oldNamecall) end

pcall(writefile, DIR .. "/remotes.txt", ("ดักไว้ %d วิ • %d รายการ%s\n\n%s"):format(SECONDS, rcount,
    rcount >= RMAX and " (เต็มที่ " .. RMAX .. ")" or "", table.concat(rlog, "\n")))
table.insert(index, "")
table.insert(index, ("modules.txt = ค่าข้างในโมดูล • remotes.txt = คำสั่ง Remote %d รายการ"):format(rcount))
pcall(writefile, DIR .. "/00_index.txt", table.concat(index, "\n"))
note(("เสร็จ! ไฟล์อยู่ที่ %s (Remote %d รายการ)"):format(DIR, rcount))
