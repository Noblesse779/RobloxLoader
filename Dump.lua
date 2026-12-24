-- GameDump v6 • ดัมป์ทุกอย่างของเกมที่เครื่องเราเห็นได้ (อ่านอย่างเดียว ไม่ส่งคำสั่งอะไรไปเซิร์ฟเวอร์)
-- วิธีใช้: รัน -> เลือกแบบในหน้าต่าง -> กด "เริ่มดัมป์" -> เสร็จแล้วส่งโฟลเดอร์ที่ชื่อขึ้นในหน้าต่าง
--   ทั้งเกม              = ทุกไฟล์ด้านล่าง + เทียบกับครั้งก่อนว่าเกมอัปเดตอะไร
--   เฉพาะ Summon/Battle  = เฉพาะระบบสุ่ม / ระบบสู้ (เร็วกว่า ไฟล์เล็ก)
--   จับ Remote อย่างเดียว = ดูคำสั่งที่เกมส่ง-รับตอนเรากดปุ่ม
-- v4: หน้าต่างใหม่ • แบ่งงานทีละเฟรม เกมไม่ค้าง • ทุกไฟล์อยู่โฟลเดอร์เดียว • เสร็จแล้วปิดหน้าต่างเอง
-- v5: พิกัดของในแมพ • กดปุ่มไหนส่งคำสั่งไหน • ค่าที่ซ่อนในโค้ด + ข้อมูลของเรา • โค้ดถูกแก้บรรทัดไหน • สรุปหน้าเดียว + ตัดไลบรารี
-- v6: สรุปว่าเกมนี้ทำฟังก์ชันอะไรได้บ้าง + ชื่อเจ้าของ • เอาการทำ .zip ออก (บางตัวรันเซฟไม่ได้)
--
-- ไฟล์อยู่ในโฟลเดอร์ workspace ของตัวรัน: GameDump/<PlaceId>_<วันเวลา>/
--   00_functions.txt  = เกมนี้ทำฟังก์ชันอะไรได้บ้าง ใช้คำสั่งไหน ไปตรงไหน ขาดอะไร + ข้อความก๊อปไปสั่งได้เลย
--   00_summary.txt    = อ่านอันนี้ก่อน: เกมมีระบบอะไรบ้าง อยู่ไฟล์ไหนบรรทัดไหน
--   00_index.txt      = สรุป + รายชื่อ Remote / สคริปต์
--   01_storage.txt    = ของใน ReplicatedStorage / ReplicatedFirst / Lighting ทั้งต้นไม้ (ค่าตั้งเกม ไอเทม โมเดล ค่า Value และ attribute)
--   02_gui.txt        = หน้าเมนูทั้งหมด: ชื่อปุ่ม ข้อความบนจอ ช่องพิมพ์ รูป
--   03_map.txt        = แมพแบบละเอียด
--   04_data.txt       = ค่าข้างในโมดูล (รายชื่อตัว เรทกาชา ราคา ด่าน รางวัล) ใหญ่เกิน 2MB แบ่งเป็น _2, _3 ...
--   05_handlers.txt   = Remote ไหน สคริปต์ไหนรับ
--   06_tags.txt       = แท็ก CollectionService + ของที่ติดแท็ก
--   07_players.txt    = ผู้เล่นในเซิร์ฟ (เฉพาะที่เกมเปิดให้ทุกคนเห็น)
--   08_assets.txt     = ไอดีเสียง / ท่าทาง / รูป ที่ใช้ในเกม
--   09_script_gui.txt = หน้าต่างของสคริปต์ที่เรารันอยู่
--   11_remote_calls.txt = โค้ดบรรทัดไหนส่ง Remote ไหน
--   12_remote_trace.txt = คำสั่งที่ส่งไป / เซิร์ฟตอบกลับ / เซิร์ฟส่งมา ระหว่างที่จับ
--   13_changes.txt    = เทียบกับดัมป์ครั้งก่อน: อะไรเพิ่ม เปลี่ยน หาย + โค้ดถูกแก้บรรทัดไหน (เกมอัปเดต ส่งไฟล์นี้ไฟล์เดียวก็พอ)
--   14_positions.txt  = พิกัดของในแมพ: ปุ่ม E มอน NPC จุดเหยียบ ป้าย ประตู
--   15_hidden.txt     = ค่าที่ซ่อนอยู่ในตัวแปรของโค้ด (04 มองไม่เห็น)
--   16_mydata.txt     = ข้อมูลของเรา: เงิน กระเป๋า ทีม ของที่ใส่
--   17_actions.txt    = กดปุ่มไหน -> ส่งคำสั่งอะไร -> เงิน/ของเปลี่ยนเท่าไหร่
--   scripts_N.txt     = โค้ดสคริปต์ฝั่งเครื่องเรา (decompile) ไฟล์ละ ~1MB (ตัดไลบรารีของคนอื่นออก)
-- แคชโค้ดที่ถอดแล้ว + ข้อมูลไว้เทียบครั้งหน้า: GameDump/<PlaceId>/ (ไม่ต้องส่ง)
-- ที่ดัมป์ไม่ได้: โค้ดฝั่งเซิร์ฟเวอร์ (Roblox ไม่ส่งมา), แมพส่วนที่ยังไม่โหลด
--
-- ตั้งค่าก่อนรันได้ (ไม่ตั้ง = ค่าเริ่มต้นด้านล่าง) เช่น
--   getgenv().DumpConfig = { mode = "sb", autoStart = true, recordSeconds = 120 }

local VERSION = "v6.0"

local CONFIG = {
    owner = "Noblesse779", -- เจ้าของสคริปต์ดัมป์ (ขึ้นในหน้าต่างและหัวไฟล์สรุป)
    mode = "full",         -- แบบที่เลือกไว้ตอนเปิด: "full" ทั้งเกม / "sb" เฉพาะ Summon+Battle / "remote" จับ Remote อย่างเดียว
    autoStart = false,     -- true = เริ่มเลย ไม่ต้องกดปุ่ม
    autoClose = 20,        -- เสร็จแล้วปิดหน้าต่างเองในกี่วินาที (0 = ไม่ปิดเอง)
    frameBudget = 0.01,    -- ใช้เวลาได้กี่วินาทีต่อเฟรม (น้อย = เกมลื่นกว่า แต่ดัมป์ช้าลง)
    keywords = {           -- คำค้นของแบบ Summon/Battle (ไม่ใส่คำสั้นที่ไปตรงคำอื่นมั่ว เช่น roll=Scroll, hit=White)
        "summon", "banner", "gacha", "pity", "odds", "featured", "egg", "hatch",
        "battle", "combat", "fight", "damage", "attack", "skill", "ability", "wave", "enemy", "boss",
    },
    resume = true,         -- ใช้โค้ดที่ถอดไว้แล้วจากครั้งก่อน (สคริปต์ที่ไม่เปลี่ยน ไม่ต้องถอดใหม่)
    recordRemotes = true,
    recordSeconds = 45,    -- จับ Remote กี่วินาทีหลังดัมป์เสร็จ (0 = ไม่จับ) เลือกในหน้าต่างได้
    maxRemoteRecords = 2500,
    maxPerRemote = 40,     -- เก็บรายละเอียดต่อ Remote สูงสุดกี่ครั้ง (เกินนั้นนับจำนวนอย่างเดียว กัน Remote ที่ยิงรัวๆ กินที่หมด)
    maxRemoteBytes = 2000000,
    maxRemoteArguments = 24,
    argumentDepth = 4,
    argumentStringLimit = 1000,
    argumentTableLimit = 40,
    intercept = false,     -- บันทึกตัวอย่าง source/HTTP ที่เกิดหลังติดตั้งเท่านั้น
    decompileTimeout = 10,
    moduleTimeout = 3,
    chunkSize = 1000000,   -- ขนาดต่อไฟล์โค้ด
    skipRoblox = true,     -- ข้ามของมาตรฐานของ Roblox (กล้อง/ควบคุม/แชท/CoreGui) ไฟล์จะเล็กลงมาก
    workspaceDepth = 3,    -- ความลึกของต้นไม้แมพในไฟล์สรุป
    storageDepth = 10,     -- ความลึกของ 01_storage.txt
    mapDepth = 7,          -- ความลึกของ 03_map.txt
    guiDepth = 14,         -- ความลึกของ 02_gui.txt
    sameLimit = 25,        -- ของชื่อซ้ำกันเกินนี้ในโฟลเดอร์เดียว ย่อเป็น "xN"
    maxLines = 150000,     -- บรรทัดสูงสุดต่อไฟล์ (กันไฟล์ใหญ่เกิน)
    streamMap = true,      -- ขอให้เกมโหลดแมพรอบๆ ก่อนดัมป์ (เฉพาะเกมที่โหลดแมพทีละส่วน)
    streamRadius = 2048,   -- โหลดรอบตัวไกลกี่ studs
    streamStep = 512,      -- ระยะห่างแต่ละจุดที่ขอโหลด
    streamMaxPoints = 60,  -- ขอโหลดสูงสุดกี่จุด
    dataDepth = 7,         -- ความลึกของตารางใน 04_data.txt
    dataOnlyLoaded = true, -- อ่านเฉพาะโมดูลที่เกมโหลดไว้แล้ว (ไม่รันโมดูลใหม่ ปลอดภัยกว่า)
    dataChunk = 2000000,   -- 04_data ใหญ่เกินนี้ (ไบต์) แบ่งเป็น 04_data_2.txt, _3 ... (เปิดใน Notepad ไม่ค้าง)
    trimCode = true,       -- ตัดโค้ดไลบรารี / โค้ดซ้ำ / ข้อมูลดิบยาวๆ ออกจาก scripts_N (false = เอาครบทุกตัวอักษร)
    functions = true,      -- 00_functions.txt
    positions = true,      -- 14_positions.txt
    hidden = true,         -- 15_hidden.txt + 16_mydata.txt
    actions = true,        -- 17_actions.txt (จับคู่ปุ่มกับคำสั่งตอนจับ Remote)
    skipHubGui = true,     -- ข้ามหน้าต่างของสคริปต์/ฮับอื่นที่เปิดค้างอยู่ใน PlayerGui (ไม่ใช่ของเกม) -> ไปอยู่ 09 แทน
    scriptGui = true,      -- 09_script_gui.txt = หน้าต่างของสคริปต์ที่เรารันอยู่ (PlayerGui + gethui / CoreGui)
}

local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer
local shared = type(getgenv) == "function" and getgenv() or _G
if type(shared.DumpConfig) == "table" then
    for k, v in pairs(shared.DumpConfig) do
        if CONFIG[k] ~= nil and type(CONFIG[k]) == type(v) then CONFIG[k] = v end
    end
end
if CONFIG.mode ~= "sb" and CONFIG.mode ~= "remote" then CONFIG.mode = "full" end
-- รันซ้ำ = ปิดหน้าต่างเก่าให้หมดก่อน (ไม่ซ้อนกัน)
if type(shared.__GameDumpV4) == "table" and type(shared.__GameDumpV4.close) == "function" then
    pcall(shared.__GameDumpV4.close)
end

-- ==========================================
-- Interceptor: ดักจับ loadstring / HttpGet
-- ==========================================
-- Reuse one hook set across reruns: never hook a previously hooked closure again.
local hookKey = "__GameDumpCaptureV2"
local capture = shared[hookKey]
if type(capture) ~= "table" then
    capture = { records = {}, hooks = {}, statuses = {}, pending = false }
    shared[hookKey] = capture
end
capture.enabled = CONFIG.intercept
local placeId = tostring(game.PlaceId)
if capture.placeId ~= placeId then
    capture.records = {}
    capture.placeId = placeId
end
local intercepted = capture.records
local MAX_INTERCEPT = 200
local function ensureFolder(folder)
    if type(isfolder) == "function" and isfolder(folder) then return end
    if type(makefolder) ~= "function" then return end
    local ok, err = pcall(makefolder, folder)
    if not ok and not (type(isfolder) == "function" and isfolder(folder)) then
        error("Cannot create folder " .. folder .. ": " .. tostring(err))
    end
end
local function saveIntercepted()
    if type(writefile) ~= "function" then return false, "writefile unavailable" end
    local ok, err = pcall(function()
        ensureFolder("GameDump")
        local root = "GameDump/" .. tostring(game.PlaceId)
        ensureFolder(root)
        local lines = {"==== Intercepted source previews (up to 2000 bytes each)",
            "Only calls after this script was installed are visible.", ""}
        for name, status in pairs(capture.statuses) do
            lines[#lines+1] = name .. ": " .. tostring(status)
        end
        for _, item in ipairs(capture.records) do
            lines[#lines+1] = string.format("[%s] [%s] %s", item.time, item.kind, item.name)
            lines[#lines+1] = item.content
            lines[#lines+1] = ""
        end
        writefile(root .. "/10_intercepted.txt", table.concat(lines, "\n"))
    end)
    return ok, err
end
capture.save = saveIntercepted
capture.add = function(kind, name, content)
    if not capture.enabled or #capture.records >= MAX_INTERCEPT then return end
    -- A load(reader) callback is not executed by the observer.
    if type(content) ~= "string" then content = "<" .. type(content) .. ">" end
    if #content > 2000 then content = content:sub(1, 2000) .. "\n... (preview truncated)" end
    capture.records[#capture.records+1] = {
        time = os.date("%H:%M:%S"), kind = kind,
        name = tostring(name or "unknown"), content = content,
    }
    if capture.pending then return end
    capture.pending = true
    task.delay(3, function()
        capture.pending = false
        local ok, err = capture.save()
        if not ok then warn("[Dump] Capture save failed: " .. tostring(err)) end
    end)
end
local function installHook(name, target, isHttp)
    if capture.hooks[name] then return end
    if type(target) ~= "function" then capture.statuses[name] = "unavailable"; return end
    local installer = type(hookfunction) == "function" and hookfunction
        or type(replaceclosure) == "function" and replaceclosure
    if not installer then capture.statuses[name] = "hook API unavailable"; return end
    local original
    local wrapper = function(...)
        if not original then error("Hook API did not provide an original callable: " .. name) end
        if isHttp then
            local args = table.pack(...)
            local result = table.pack(original(...))
            pcall(capture.add, name, args[2], result[1])
            return table.unpack(result, 1, result.n)
        end
        local args = table.pack(...)
        pcall(capture.add, name, args[2], args[1])
        return original(...)
    end
    local ok, previous = pcall(installer, target, wrapper)
    if ok and type(previous) == "function" then
        original = previous -- MUST use the original returned by the hook API.
        capture.hooks[name] = {target = target, original = original}
        capture.statuses[name] = "installed"
    elseif ok then
        -- Do not silently report success for an unsupported hook API.
        if type(restorefunction) == "function" then pcall(restorefunction, target) end
        capture.statuses[name] = "unsupported hook API: no original returned"
        warn("[Dump] " .. name .. ": no original callable; hook may require a runner restart")
    else
        capture.statuses[name] = "failed: " .. tostring(previous)
    end
end
if CONFIG.intercept then
    installHook("loadstring", loadstring, false)
    installHook("load", load, false)
    for _, name in ipairs({"HttpGet", "HttpGetAsync"}) do
        local ok, fn = pcall(function() return game[name] end)
        installHook(name, ok and fn or nil, true)
    end
end

-- ==========================================


---------------------------------------------------------------- แกนกลาง: งาน + แบ่งเวลาต่อเฟรม
local Http = game:GetService("HttpService")
local BASE = "GameDump/" .. placeId              -- แคช + ข้อมูลไว้เทียบครั้งหน้า
local ROOT                                       -- โฟลเดอร์ผลลัพธ์ของรอบนี้
local STOP = "__GAMEDUMP_STOP"
local JOB = { files = 0, bytes = 0, stage = "เริ่ม" }
local UI = { conns = {} }

-- หัวใจของการไม่ค้าง: ทุกลูปเรียก breathe() ใช้เวลาครบโควตาต่อเฟรมเมื่อไหร่ คืนเฟรมให้เกมทันที
local sliceAt = os.clock()
local function breathe()
    if os.clock() - sliceAt < CONFIG.frameBudget then return end
    task.wait()
    sliceAt = os.clock()
    if JOB.stop then error(STOP, 0) end
end
local function pause(sec) -- รอแบบหยุดได้
    task.wait(sec)
    sliceAt = os.clock()
    if JOB.stop then error(STOP, 0) end
end

local getFullName = game.GetFullName -- เรียกแบบฟังก์ชัน ไม่ผ่าน __namecall (ใช้ในตัวจับ Remote ได้โดยไม่ทำชื่อคำสั่งของเกมเพี้ยน)
local function path(inst)
    local ok, name = pcall(getFullName, inst)
    return ok and name or tostring(inst)
end
-- ตัดข้อความยาวโดยไม่ตัดกลางตัวอักษร (ไทย/ญี่ปุ่น = หลายไบต์)
local function cut(s, limit)
    if #s <= limit then return s, false end
    while limit > 0 do
        local nextByte = string.byte(s, limit + 1)
        if nextByte < 0x80 or nextByte > 0xBF then break end
        limit = limit - 1
    end
    return string.sub(s, 1, limit), true
end
-- ข้อความที่ไม่ใช่ UTF-8 (บางเกมเก็บข้อมูลดิบไว้ใน attribute เช่น Size_Curve ของเอฟเฟกต์) -> แปลงเป็นรหัส
-- v3 เจอค่าแบบนี้แล้วเก็บข้อมูลไว้เทียบไม่ได้เลย (JSON ไม่รับ) 13_changes เลยขึ้น "ครั้งแรก" ตลอดในเกมนั้น
local function clean(s)
    if utf8.len(s) then return s end
    return (string.gsub(s, "[\128-\255]", function(c) return string.format("\\%d", string.byte(c)) end))
end
local function log(text) print("[Dump] " .. text) end
local function notify(text)
    log(text)
    pcall(function()
        game:GetService("StarterGui"):SetCore("SendNotification", { Title = "GameDump", Text = text, Duration = 6 })
    end)
end
local function put(name, data) -- เขียนไฟล์ผลลัพธ์ + นับจำนวน/ขนาด
    writefile(ROOT .. "/" .. name, data)
    JOB.files = JOB.files + 1
    JOB.bytes = JOB.bytes + #data
    if JOB.made then JOB.made[name] = true end
end
local function readJSON(name)
    if type(readfile) ~= "function" then return nil end
    if type(isfile) == "function" and not isfile(name) then return nil end
    local ok, result = pcall(function() return Http:JSONDecode(readfile(name)) end)
    return ok and type(result) == "table" and result or nil
end
local function writeJSON(name, value)
    local ok, err = pcall(function() writefile(name, Http:JSONEncode(value)) end)
    if not ok then log("เซฟ " .. name .. " ไม่ได้: " .. tostring(err)) end
    return ok
end
-- ลายนิ้วมือของโค้ด (สูตรเดียวกับ v3 เทียบกับดัมป์เก่าได้) • ไฟล์ยาวแบ่งคิดทีละเฟรม
local function digest(s)
    local a, b, n = 5381, 0, #s
    local buf, readu8 = nil, nil
    if type(buffer) == "table" then buf, readu8 = buffer.fromstring(s), buffer.readu8 end
    for i = 1, n do
        local c = buf and readu8(buf, i - 1) or string.byte(s, i)
        a = (a * 33 + c) % 4294967296
        b = (b * 65599 + c) % 4294967296
        if i % 8192 == 0 then breathe() end
    end
    return string.format("%08x%08x_%d", a, b, n)
end
local function hasWord(s) -- ตรงคำค้นของแบบ Summon/Battle ไหม
    s = string.lower(s)
    for _, w in ipairs(CONFIG.keywords) do
        if string.find(s, string.lower(w), 1, true) then return w end
    end
    return nil
end
-- ค่า -> ข้อความพร้อมชนิด (ใช้กับ attribute / ค่าที่ส่ง Remote)
local function repr(value, depth, seen)
    local kind = typeof(value)
    if kind == "Instance" then return "Instance(" .. path(value) .. ")" end
    if kind == "string" then
        local text, was = cut(value, CONFIG.argumentStringLimit)
        return string.format("%q", text) .. (was and "<truncated>" or "")
    end
    if kind ~= "table" then return kind .. "(" .. tostring(value) .. ")" end
    if seen[value] then return "<cycle>" end
    if depth <= 0 then return "<depth limit>" end
    seen[value] = true
    local keys, parts = {}, {}
    for k in pairs(value) do
        keys[#keys + 1] = k
        if #keys > CONFIG.argumentTableLimit then break end
    end
    table.sort(keys, function(a, b) return type(a) .. tostring(a) < type(b) .. tostring(b) end)
    for i, k in ipairs(keys) do
        if i > CONFIG.argumentTableLimit then parts[#parts + 1] = "<entry limit>"; break end
        parts[#parts + 1] = "[" .. repr(k, depth - 1, seen) .. "]=" .. repr(value[k], depth - 1, seen)
    end
    seen[value] = nil
    return "{" .. table.concat(parts, ",") .. "}"
end
local function fmt(value)
    if type(value) == "string" then return string.format("%q", (cut(value, 500))) end
    local ok, text = pcall(tostring, value)
    return ok and text or "<unreadable>"
end
local function attrs(inst)
    local ok, values = pcall(function() return inst:GetAttributes() end)
    if not ok or type(values) ~= "table" or next(values) == nil then return "" end
    local parts = {}
    for key, value in pairs(values) do parts[#parts + 1] = tostring(key) .. "=" .. fmt(value) end
    table.sort(parts)
    return " {" .. table.concat(parts, ", ") .. "}"
end

---------------------------------------------------------------- จับ Remote (คำสั่งที่ส่งไป / เซิร์ฟตอบกลับ / เซิร์ฟส่งมา)
-- ตัวดักตัวเดียวต่อการเปิดเกมหนึ่งครั้ง (ใช้ร่วมกับ v3) • นอกช่วงจับ = ส่งต่อทันที ไม่คิดอะไรเลย เกมไม่หน่วง
-- กติกาสำคัญ: ระหว่างอยู่ในตัวดัก ห้ามเรียกเมธอดแบบ a:b() เพราะจะไปทับชื่อคำสั่งของเกม (FireServer) แล้วเกมพัง
local REC = { recording = false }
local hookState = shared.__GameDumpRemoteV3
if type(hookState) ~= "table" then hookState = {}; shared.__GameDumpRemoteV3 = hookState end
local REMOTE_OUT = { RemoteEvent = true, RemoteFunction = true, UnreliableRemoteEvent = true }

function REC.install()
    if hookState.installed then return true end
    if type(hookmetamethod) ~= "function" or type(getnamecallmethod) ~= "function" then
        return false, "ตัวรันนี้จับขาส่งไม่ได้ (ไม่มี hookmetamethod) จับได้เฉพาะที่เซิร์ฟส่งมา"
    end
    local original
    local state, getMethod, setMethod = hookState, getnamecallmethod, setnamecallmethod
    local function hook(self, ...)
        local owner = state.owner
        if not (owner and owner.recording) and self ~= state.probe then return original(self, ...) end
        local method = getMethod()
        local probing = self == state.probe and method == "Invoke"
        if method == "FireServer" or method == "InvokeServer" or probing then
            local row
            if not probing then
                local ok, result = pcall(owner.observe, self, method, table.pack(...))
                row = ok and result or nil
            end
            if setMethod then setMethod(method) end
            if probing or (row and method == "InvokeServer" and state.canReturn) then
                local result = table.pack(original(self, ...))
                if row then pcall(owner.returned, row, result) end
                return table.unpack(result, 1, result.n)
            end
        end
        return original(self, ...)
    end
    -- ลองก่อนว่าห่อด้วย newcclosure แล้วยังรอค่า (yield) ได้ไหม: บางตัวรันรอไม่ได้ ถ้าห่อไป InvokeServer ของเกมจะพังหมด
    if type(newcclosure) == "function" then
        local fine
        task.spawn(function() local ok, word = pcall(newcclosure(function() task.wait(); return "ok" end)); fine = ok and word == "ok" end)
        local limit = os.clock() + 1
        while fine == nil and os.clock() < limit do task.wait() end
        if fine then hook = newcclosure(hook) end
    end
    local ok, old = pcall(hookmetamethod, game, "__namecall", hook)
    if not ok or type(old) ~= "function" then return false, "ติดตั้งตัวจับ Remote ไม่ได้: " .. tostring(old) end
    original = old
    hookState.installed = true
    -- ลองกับของตัวเองก่อน (BindableFunction ที่ต้องรอ) ว่าตัวรันนี้รอค่าตอบกลับในตัวดักได้ไหม ไม่ได้ = ไม่เก็บค่าตอบกลับ ส่งต่อเฉยๆ
    local passed = false
    local probe = Instance.new("BindableFunction")
    probe.OnInvoke = function(word) task.wait(); return word, "pong" end
    hookState.probe = probe
    task.spawn(function()
        local fine, a, b = pcall(function() return probe:Invoke("ping") end)
        passed = fine and a == "ping" and b == "pong"
    end)
    local limit = os.clock() + 1
    while not passed and os.clock() < limit do task.wait() end
    hookState.probe = nil
    hookState.canReturn = passed
    pcall(function() probe:Destroy() end)
    return true
end
function REC.add(dir, inst, method, args)
    if not REC.recording or os.clock() >= REC.untilT then return end
    local st = REC.stat[inst]
    if not st then
        st = { path = path(inst), sent = 0, got = 0, kept = 0, ats = {} }
        st.match = not REC.filter or hasWord(st.path) ~= nil
        REC.stat[inst] = st
    end
    if not st.match then -- บางเกมใช้ Remote ตัวเดียว ส่งชื่อระบบเป็นค่าแรกๆ
        local found = false
        for i = 1, math.min(args.n, 3) do
            if type(args[i]) == "string" and hasWord(args[i]) then found = true; break end
        end
        if not found then return end
    end
    if dir == "ส่ง" then st.sent = st.sent + 1; REC.sent = REC.sent + 1 else st.got = st.got + 1; REC.got = REC.got + 1 end
    REC.last = st.path
    local now = os.clock() - REC.t0
    if #st.ats < 200 then st.ats[#st.ats + 1] = now end
    if st.kept >= CONFIG.maxPerRemote or #REC.rows >= CONFIG.maxRemoteRecords or REC.bytes >= CONFIG.maxRemoteBytes then
        REC.dropped = REC.dropped + 1
        return
    end
    local parts = {}
    for i = 1, math.min(args.n, CONFIG.maxRemoteArguments) do parts[i] = i .. "=" .. repr(args[i], CONFIG.argumentDepth, {}) end
    if args.n > CONFIG.maxRemoteArguments then parts[#parts + 1] = "<remaining arguments truncated>" end
    local text = table.concat(parts, " | ")
    if method ~= "InvokeServer" and st.row and st.row.text == text and st.row.method == method then
        st.row.times = st.row.times + 1 -- ยิงซ้ำค่าเดิม: นับรวมบรรทัดเดียว
        if #st.row.ats < 30 then st.row.ats[#st.row.ats + 1] = now end
        return
    end
    local by
    if dir == "ส่ง" then
        if type(checkcaller) == "function" and checkcaller() then by = "สคริปต์ที่เรารัน"
        elseif type(getcallingscript) == "function" then
            local ok, s = pcall(getcallingscript)
            by = ok and s and path(s) or nil
        end
    end
    local row = { at = now, ats = { now }, dir = dir, path = st.path, method = method, argc = args.n, text = text, by = by, times = 1 }
    st.row, st.kept = row, st.kept + 1
    REC.rows[#REC.rows + 1] = row
    REC.bytes = REC.bytes + #text
    return row
end
function REC.observe(inst, method, args)
    if (method ~= "FireServer" and method ~= "InvokeServer") or not REMOTE_OUT[inst.ClassName] then return end
    return REC.add("ส่ง", inst, method, args)
end
function REC.returned(row, result)
    local parts = {}
    for i = 1, math.min(result.n, CONFIG.maxRemoteArguments) do parts[i] = i .. "=" .. repr(result[i], CONFIG.argumentDepth, {}) end
    row.reply = #parts > 0 and table.concat(parts, " | ") or "(ไม่มีค่า)"
    REC.bytes = REC.bytes + #row.reply
end
function REC.start(seconds, filter, pool)
    REC.rows, REC.stat, REC.conns = {}, {}, {}
    REC.bytes, REC.dropped, REC.sent, REC.got, REC.last = 0, 0, 0, 0, nil
    REC.filter = filter
    REC.t0 = os.clock()
    REC.untilT = REC.t0 + seconds
    local ok, why = REC.install()
    if not ok then REC.note = why; log(why) else REC.note = nil end
    REC.t0 = os.clock()
    REC.untilT = REC.t0 + seconds
    hookState.owner = REC
    REC.recording = true
    -- ฝั่งที่เซิร์ฟส่งมา: ฟังเฉพาะตัวที่เกมฟังอยู่แล้ว (ถ้าเราไปฟังก่อนเกม ข้อความที่ค้างรออยู่จะมาหาเราแทน เกมจะไม่ได้รับ)
    local canCheck = type(getconnections) == "function"
    for _, inst in ipairs(pool) do
        if inst.ClassName == "RemoteEvent" or inst.ClassName == "UnreliableRemoteEvent" then
            local listen = false
            if canCheck then
                local fine, cons = pcall(getconnections, inst.OnClientEvent)
                listen = fine and type(cons) == "table" and #cons > 0
            else
                listen = hasWord(path(inst)) ~= nil
            end
            if listen then
                pcall(function()
                    REC.conns[#REC.conns + 1] = inst.OnClientEvent:Connect(function(...)
                        pcall(REC.add, "รับ", inst, "OnClientEvent", table.pack(...))
                    end)
                end)
            end
        end
        if os.clock() - sliceAt > CONFIG.frameBudget then task.wait(); sliceAt = os.clock() end -- ไม่ใช้ breathe: กด "พอแล้ว" ตอนนี้ก็ยังต้องได้ไฟล์
    end
end
function REC.finish()
    REC.recording = false
    for _, c in ipairs(REC.conns or {}) do pcall(function() c:Disconnect() end) end
    REC.conns = {}
    if hookState.owner == REC then hookState.owner = nil end
end
REC.stopRecording = function() JOB.stop = true; REC.finish() end -- v3 เรียกชื่อนี้ ถ้ารันซ้อนกัน
function REC.text(status)
    local lines = {
        "Remote trace: " .. status,
        ("ส่งไปเซิร์ฟ %d ครั้ง • เซิร์ฟส่งมา %d ครั้ง • เก็บรายละเอียด %d บรรทัด • เกินที่เก็บ (นับอย่างเดียว) %d"):format(REC.sent, REC.got, #REC.rows, REC.dropped),
        "จับอย่างเดียว ไม่มีการส่งคำสั่งซ้ำ • เห็นเฉพาะคำสั่งที่เรียกแบบ remote:FireServer(...)",
    }
    if REC.note then lines[#lines + 1] = "* " .. REC.note end
    if hookState.installed and not hookState.canReturn then lines[#lines + 1] = "* ตัวรันนี้เก็บค่าที่เซิร์ฟตอบกลับ (InvokeServer) ไม่ได้" end
    lines[#lines + 1] = ""
    lines[#lines + 1] = "==== สรุปต่อ Remote"
    local list = {}
    for _, st in pairs(REC.stat) do if st.sent + st.got > 0 then list[#list + 1] = st end end
    table.sort(list, function(a, b) if a.sent + a.got ~= b.sent + b.got then return a.sent + a.got > b.sent + b.got end return a.path < b.path end)
    for _, st in ipairs(list) do lines[#lines + 1] = ("%s  ส่ง %d  รับ %d"):format(st.path, st.sent, st.got) end
    lines[#lines + 1] = ""
    lines[#lines + 1] = "==== เรียงตามเวลา"
    for _, r in ipairs(REC.rows) do
        lines[#lines + 1] = ("+%.3fs %s %s:%s argc=%d%s%s"):format(r.at, r.dir, r.path, r.method, r.argc,
            r.times > 1 and ("  x" .. r.times .. " ครั้ง") or "", r.by and ("  โดย " .. r.by) or "")
        if r.text ~= "" then lines[#lines + 1] = "  " .. r.text end
        if r.reply then lines[#lines + 1] = "  <- เซิร์ฟตอบ: " .. r.reply end
    end
    return table.concat(lines, "\n")
end

---------------------------------------------------------------- หน้าต่าง
local TweenService = game:GetService("TweenService")
local UserInput = game:GetService("UserInputService")
local COLOR = {
    bg = Color3.fromRGB(17, 18, 28), card = Color3.fromRGB(27, 29, 44), hover = Color3.fromRGB(36, 39, 59), line = Color3.fromRGB(50, 54, 80),
    text = Color3.fromRGB(241, 243, 252), sub = Color3.fromRGB(152, 159, 188), purple = Color3.fromRGB(132, 110, 255), blue = Color3.fromRGB(64, 180, 255),
    green = Color3.fromRGB(56, 211, 155), yellow = Color3.fromRGB(251, 191, 72), red = Color3.fromRGB(250, 112, 122), white = Color3.new(1, 1, 1),
}
local BOLD, MEDIUM, NORMAL = Enum.Font.GothamBold, Enum.Font.GothamMedium, Enum.Font.Gotham
local WIDTH, HEAD, PAD = 372, 58, 16

local function make(class, props, parent)
    local o = Instance.new(class)
    if o:IsA("GuiObject") then o.BorderSizePixel = 0 end
    for k, v in pairs(props) do o[k] = v end
    o.Parent = parent
    return o
end
local function round(o, r) return make("UICorner", { CornerRadius = UDim.new(0, r) }, o) end
local function stroke(o, color, thick, clear)
    return make("UIStroke", { Color = color, Thickness = thick or 1, Transparency = clear or 0, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, o)
end
local function shade(o, rot) return make("UIGradient", { Color = ColorSequence.new(COLOR.purple, COLOR.blue), Rotation = rot or 0 }, o) end
local function label(parent, text, size, font, color, pos, area, align)
    return make("TextLabel", {
        BackgroundTransparency = 1, Text = text, TextSize = size, Font = font, TextColor3 = color, Position = pos, Size = area,
        TextXAlignment = align or Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Center, TextTruncate = Enum.TextTruncate.AtEnd,
    }, parent)
end
local function tween(o, sec, goal)
    pcall(function() TweenService:Create(o, TweenInfo.new(sec, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), goal):Play() end)
end
local function on(signal, fn)
    local c = signal:Connect(fn)
    UI.conns[#UI.conns + 1] = c
    return c
end
local function button(parent, text, pos, area, fancy, fn) -- คืน ปุ่ม, ตัวที่ใส่ข้อความ
    local b = make("TextButton", {
        AutoButtonColor = false, Text = "", Position = pos, Size = area, BackgroundColor3 = fancy and COLOR.white or COLOR.card,
    }, parent)
    round(b, 10)
    if fancy then shade(b) else stroke(b, COLOR.line) end
    -- ข้อความแยกเป็นอีกชิ้น: UIGradient บนปุ่มจะย้อมสีตัวหนังสือของปุ่มด้วย
    local face = label(b, text, 14, BOLD, fancy and COLOR.white or COLOR.text, UDim2.new(), UDim2.fromScale(1, 1), Enum.TextXAlignment.Center)
    on(b.MouseEnter, function() tween(b, 0.15, fancy and { BackgroundTransparency = 0.12 } or { BackgroundColor3 = COLOR.hover }) end)
    on(b.MouseLeave, function() tween(b, 0.2, fancy and { BackgroundTransparency = 0 } or { BackgroundColor3 = COLOR.card }) end)
    on(b.Activated, function() UI.touched = true; fn(face) end)
    return b, face
end
local function clock(sec) sec = math.max(0, math.floor(sec + 0.5)); return ("%02d:%02d"):format(sec // 60, sec % 60) end
local function commas(n) local s = tostring(math.floor(n)); local k repeat s, k = s:gsub("^(%d+)(%d%d%d)", "%1,%2") until k == 0; return s end
local function sizeText(n) return n >= 1048576 and ("%.1f MB"):format(n / 1048576) or ("%d KB"):format(math.ceil(n / 1024)) end

local MODES = {
    { id = "full", name = "ทั้งเกม", desc = "โค้ด ข้อมูล แมพ เมนู + เทียบว่าเกมอัปเดตอะไร" },
    { id = "sb", name = "เฉพาะ Summon / Battle", desc = "ระบบสุ่มกับระบบสู้อย่างเดียว เร็วกว่า ไฟล์เล็ก" },
    { id = "remote", name = "จับ Remote อย่างเดียว", desc = "ดูคำสั่งที่เกมส่ง-รับ ตอนเรากดปุ่มในเกม" },
}
local STEPS = {
    { id = "prep", name = "เตรียมตัว + โหลดแมพ", full = 0.1, sb = 0.1, remote = 0.9 },
    { id = "world", name = "ของในเกม เมนู แมพ พิกัด", full = 0.18 },
    { id = "data", name = "ข้อมูล + ค่าที่ซ่อน", full = 0.14, sb = 0.2 },
    { id = "code", name = "ถอดโค้ดสคริปต์", full = 0.48, sb = 0.62 },
    { id = "diff", name = "สรุป + เทียบกับครั้งก่อน", full = 0.1, sb = 0.08, remote = 0.1 },
} -- ตัวเลข = ส่วนแบ่งบนแถบความคืบหน้าของแต่ละแบบ (ไม่มี = แบบนั้นไม่ทำขั้นนี้)
UI.runHeight = 295

function UI.sub(text)
    if not UI.gui or os.clock() - (UI.askedAt or -10) < 2.5 then return end -- กำลังถามว่าจะปิดไหม อย่าเพิ่งทับ
    UI.subtitle.Text = text
end
function UI.resize(height)
    UI.height = height
    if not UI.gui then return end
    local open = not UI.small
    UI.body.Visible = open
    tween(UI.win, 0.35, { Size = UDim2.fromOffset(WIDTH, open and HEAD + height or HEAD) })
end
function UI.fold(small) -- ย่อเหลือแถบหัว (ยังเห็นความคืบหน้า)
    UI.small = small
    UI.resize(UI.height)
end
function UI.show(name, height)
    UI.page = name
    if not UI.gui then return end
    for id, frame in pairs(UI.pages) do frame.Visible = id == name end
    UI.resize(height)
end
function UI.recording(isOn) -- แถบหัวตอนจับ Remote: มีปุ่ม "พอแล้ว" ข้อความต้องหลบให้
    if not UI.gui then return end
    UI.pill.Visible, UI.tag.Visible = isOn, not isOn
    UI.title.Text = isOn and "กำลังจับ Remote" or "GameDump"
    UI.title.Size = UDim2.fromOffset(isOn and 160 or 110, 20)
    UI.subtitle.Size = UDim2.new(1, isOn and -58 - 156 or -58 - 84, 0, 18)
end
function UI.bar(fraction)
    if not UI.gui then return end
    tween(UI.topFill, 0.25, { Size = UDim2.fromScale(math.clamp(fraction, 0, 1), 1) })
end
-- เริ่มงานใหม่: จัดรายการขั้นตามแบบที่เลือก
function UI.prepare(mode)
    local at, y = 0, 84
    for i, s in ipairs(STEPS) do
        local share = s[mode]
        s.used, s.from, s.to = share ~= nil, at, at + (share or 0)
        at = s.to
        local row = UI.gui and UI.rows[i]
        if row then
            row.state = nil
            row.dot.Visible, row.name.Visible, row.info.Visible = s.used, s.used, s.used
            row.dot.Position, row.name.Position, row.info.Position = UDim2.fromOffset(0, y + 3), UDim2.fromOffset(26, y), UDim2.new(0.62, 0, 0, y)
            row.info.Text = ""
            if s.used then y = y + 27 end
        end
    end
    UI.lastStep = nil
    if UI.gui then
        UI.stopButton.Position, UI.stopText.Text = UDim2.fromOffset(0, y + 11), "หยุด แล้วบันทึกเท่าที่ได้"
        UI.runHeight = y + 11 + 38
        UI.fill.Size, UI.topFill.Size = UDim2.fromScale(0, 1), UDim2.fromScale(0, 1)
        UI.percent.Text, UI.timer.Text = "0%", "00:00"
    end
end
-- ความคืบหน้าของขั้นหนึ่ง: frac 0-1 ในขั้นนั้น
function UI.step(id, frac, detail)
    for _, s in ipairs(STEPS) do
        if s.id == id then
            if not s.used then return end
            JOB.stage = s.name
            local total = s.from + (s.to - s.from) * math.clamp(frac, 0, 1)
            if not UI.gui then
                if UI.lastStep ~= id then UI.lastStep = id; log(s.name) end
                return
            end
            local now = os.clock()
            if UI.lastStep == id and frac < 1 and now - (UI.lastPaint or 0) < 0.1 then return end -- ไม่วาดถี่เกิน
            UI.lastStep, UI.lastPaint = id, now
            local percent = math.floor(total * 100)
            UI.percent.Text = percent .. "%"
            UI.stage.Text = s.name .. ((detail or "") ~= "" and (" • " .. detail) or "")
            UI.sub(s.name .. " • " .. percent .. "%")
            tween(UI.fill, 0.25, { Size = UDim2.fromScale(total, 1) })
            UI.bar(total)
            local reached = false
            for _, row in ipairs(UI.rows) do
                local state = row.id == id and (frac >= 1 and "done" or "now") or (reached and "wait" or "done")
                if row.id == id then reached = true; if detail then row.info.Text = detail end end
                if row.state ~= state then
                    row.state = state
                    row.dot.BackgroundColor3 = state == "done" and COLOR.green or state == "now" and COLOR.purple or COLOR.line
                    row.check.Visible = state == "done"
                    row.name.TextColor3 = state == "wait" and COLOR.sub or COLOR.text
                    if state ~= "now" and row.id ~= id then row.info.Text = "" end
                end
            end
            return
        end
    end
end

function UI.close() -- ปิดจริง: หยุดงาน ถอดทุกอย่างออกจากเกม ไม่เหลืออะไรค้าง
    if UI.closed then return end
    UI.closed, JOB.stop = true, true
    REC.finish()
    for _, c in ipairs(UI.conns) do pcall(function() c:Disconnect() end) end
    UI.conns = {}
    local gui = UI.gui
    UI.gui = nil
    if gui then pcall(function() gui:Destroy() end) end
    if shared.__GameDumpV4 == UI then shared.__GameDumpV4 = nil end
end

function UI.build(start)
    local gui = Instance.new("ScreenGui")
    gui.Name, gui.ResetOnSpawn, gui.IgnoreGuiInset, gui.DisplayOrder = "GameDumpV4", false, true, 100000
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    local placed = false
    if type(gethui) == "function" then placed = pcall(function() gui.Parent = gethui() end) and gui.Parent ~= nil end
    if not placed then placed = pcall(function() gui.Parent = game:GetService("CoreGui") end) and gui.Parent ~= nil end
    if not placed then gui.Parent = LocalPlayer:WaitForChild("PlayerGui", 10) end
    local old = LocalPlayer:FindFirstChildOfClass("PlayerGui")
    old = old and old:FindFirstChild("GameDumpProgress") -- หน้าต่างของ v3 ที่ค้างอยู่
    if old then pcall(function() old:Destroy() end) end

    local screen = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1280, 720)
    local zoom = math.clamp(math.min(screen.X / (WIDTH + 40), screen.Y / 470), 0.6, 1)
    local win = make("Frame", {
        Name = "Window", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, math.max(8, math.floor((screen.Y - 430 * zoom) / 2))),
        Size = UDim2.fromOffset(WIDTH, HEAD), BackgroundColor3 = COLOR.bg, ClipsDescendants = true, Active = true,
    }, gui)
    round(win, 16)
    shade(stroke(win, COLOR.white, 1.5, 0.25), 35)
    make("UIScale", { Scale = zoom }, win)

    -- หัว
    local head = make("Frame", { Name = "Head", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, HEAD), Active = true }, win)
    local logo = make("Frame", { Position = UDim2.fromOffset(14, 12), Size = UDim2.fromOffset(34, 34), BackgroundColor3 = COLOR.white }, head)
    round(logo, 10); shade(logo, 45)
    for i, w in ipairs({ 16, 16, 10 }) do round(make("Frame", { Position = UDim2.fromOffset(9, 5 + i * 6), Size = UDim2.fromOffset(w, 3), BackgroundColor3 = COLOR.white }, logo), 2) end
    UI.title = label(head, "GameDump", 16, BOLD, COLOR.text, UDim2.fromOffset(58, 9), UDim2.fromOffset(110, 20))
    local tag = label(head, VERSION, 11, MEDIUM, COLOR.sub, UDim2.fromOffset(160, 11), UDim2.fromOffset(38, 17), Enum.TextXAlignment.Center)
    tag.BackgroundTransparency, tag.BackgroundColor3 = 0, COLOR.card
    round(tag, 6)
    UI.tag = tag
    UI.subtitle = label(head, "พร้อมดัมป์ • โดย " .. CONFIG.owner, 12, NORMAL, COLOR.sub, UDim2.fromOffset(58, 30), UDim2.new(1, -58 - 84, 0, 18))
    local function iconButton(x, bars, fn)
        local b = make("TextButton", { AutoButtonColor = false, Text = "", BackgroundColor3 = COLOR.hover, BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, x, 0, 14), Size = UDim2.fromOffset(30, 30) }, head)
        round(b, 8)
        for _, rot in ipairs(bars) do
            round(make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(13, 2), Rotation = rot, BackgroundColor3 = COLOR.sub }, b), 1)
        end
        on(b.MouseEnter, function() tween(b, 0.15, { BackgroundTransparency = 0 }) end)
        on(b.MouseLeave, function() tween(b, 0.2, { BackgroundTransparency = 1 }) end)
        on(b.Activated, fn)
        return b
    end
    iconButton(-12, { 45, -45 }, function()
        if JOB.running and os.clock() - (UI.askedAt or -10) > 3 then
            UI.askedAt = os.clock()
            UI.subtitle.Text = "กดกากบาทอีกครั้ง = หยุดแล้วปิด"
            return
        end
        UI.close()
    end)
    iconButton(-44, { 0 }, function() UI.touched = true; UI.fold(not UI.small) end)
    -- ปุ่มหยุดจับ อยู่บนแถบหัวเลย (ตอนย่อก็กดได้)
    UI.pill = make("TextButton", { AutoButtonColor = false, Text = "พอแล้ว", TextSize = 13, Font = BOLD, TextColor3 = COLOR.white, BackgroundColor3 = COLOR.red, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -80, 0, 15), Size = UDim2.fromOffset(66, 28), Visible = false }, head)
    round(UI.pill, 9)
    on(UI.pill.Activated, function() JOB.stop = true end)
    local track = make("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 2), BackgroundColor3 = COLOR.line }, head)
    UI.topFill = make("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = COLOR.white }, track)
    shade(UI.topFill)

    -- ลากย้าย (เมาส์ / นิ้ว)
    local drag
    on(head.InputBegan, function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            drag = { from = input.Position, at = win.Position, input = input }
            UI.moved = true
        end
    end)
    on(UserInput.InputChanged, function(input)
        if drag and (input.UserInputType == Enum.UserInputType.MouseMovement or input == drag.input) then
            local d = input.Position - drag.from
            win.Position = UDim2.new(drag.at.X.Scale, drag.at.X.Offset + d.X, drag.at.Y.Scale, drag.at.Y.Offset + d.Y)
        end
    end)
    on(UserInput.InputEnded, function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then drag = nil end
    end)

    local body = make("Frame", { Name = "Body", BackgroundTransparency = 1, Position = UDim2.fromOffset(PAD, HEAD + 14), Size = UDim2.new(1, -PAD * 2, 1, -HEAD - 14) }, win)
    UI.gui, UI.win, UI.body, UI.pages, UI.home = gui, win, body, {}, win.Position
    local function page(id) local f = make("Frame", { Name = id, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false }, body); UI.pages[id] = f; return f end

    -- หน้าเริ่ม
    do
        local p = page("start")
        label(p, "จะดัมป์อะไร", 13, MEDIUM, COLOR.sub, UDim2.fromOffset(2, 0), UDim2.fromOffset(80, 18))
        local news = label(p, "", 12, MEDIUM, COLOR.sub, UDim2.fromOffset(84, 0), UDim2.new(1, -86, 0, 18), Enum.TextXAlignment.Right)
        function UI.paintNews() -- เกมอัปเดตหลังดัมป์ครั้งก่อนไหม
            local meta = readJSON("GameDump/" .. placeId .. "/snapshot_v4.json")
            if not meta or not meta.placeVersion then news.Text = ""; return end
            local updated = tostring(meta.placeVersion) ~= tostring(game.PlaceVersion)
            local when = string.gsub(tostring(meta.time or "?"), "^%d+%-", "")
            news.Text = updated and ("เกมอัปเดตแล้ว! (ดัมป์ก่อน " .. when .. ")") or ("ดัมป์แล้ว " .. when .. " เกมยังไม่อัปเดต")
            news.TextColor3 = updated and COLOR.yellow or COLOR.sub
        end
        pcall(UI.paintNews)
        local cards = {}
        local function choose(id)
            CONFIG.mode = id
            for _, c in pairs(cards) do
                local hit = c.id == id
                tween(c.line, 0.2, { Color = hit and COLOR.purple or COLOR.line, Thickness = hit and 1.6 or 1 })
                tween(c.box, 0.2, { BackgroundColor3 = hit and COLOR.hover or COLOR.card })
                c.dot.Visible = hit
                c.ring.Color = hit and COLOR.purple or COLOR.sub
            end
            UI.noRec = id == "remote"
            UI.paintTime()
        end
        for i, m in ipairs(MODES) do
            local box = make("TextButton", { AutoButtonColor = false, Text = "", BackgroundColor3 = COLOR.card, Position = UDim2.fromOffset(0, 24 + (i - 1) * 64), Size = UDim2.new(1, 0, 0, 56) }, p)
            round(box, 12)
            local c = { id = m.id, box = box, line = stroke(box, COLOR.line) }
            local ring = make("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 14, 0.5, 0), Size = UDim2.fromOffset(18, 18) }, box)
            round(ring, 9)
            c.ring = stroke(ring, COLOR.sub, 1.6)
            c.dot = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(10, 10), BackgroundColor3 = COLOR.purple, Visible = false }, ring)
            round(c.dot, 5)
            label(box, m.name, 14, BOLD, COLOR.text, UDim2.fromOffset(44, 8), UDim2.new(1, -54, 0, 20))
            label(box, m.desc, 12, NORMAL, COLOR.sub, UDim2.fromOffset(44, 29), UDim2.new(1, -54, 0, 18))
            on(box.Activated, function() choose(m.id) end)
            cards[i] = c
        end
        local title = label(p, "", 13, MEDIUM, COLOR.sub, UDim2.fromOffset(2, 220), UDim2.new(1, 0, 0, 18))
        local seg = make("Frame", { BackgroundColor3 = COLOR.card, Position = UDim2.fromOffset(0, 243), Size = UDim2.new(1, 0, 0, 34) }, p)
        round(seg, 10); stroke(seg, COLOR.line)
        local glow = make("Frame", { BackgroundColor3 = COLOR.white, Size = UDim2.new(0.25, -6, 1, -6), Position = UDim2.fromOffset(3, 3) }, seg)
        round(glow, 8); shade(glow)
        local times, texts = { 0, 45, 120, 300 }, {}
        function UI.paintTime()
            title.Text = UI.noRec and "จับนานแค่ไหน" or "เสร็จแล้วจับ Remote ต่อ (กดปุ่มในเกมให้มันจับ)"
            if UI.noRec and CONFIG.recordSeconds == 0 then CONFIG.recordSeconds = 120 end
            local best = 1
            for i, t in ipairs(times) do if math.abs(t - CONFIG.recordSeconds) < math.abs(times[best] - CONFIG.recordSeconds) then best = i end end
            for i, b in ipairs(texts) do
                b.TextColor3 = i == best and COLOR.white or COLOR.sub
                b.TextTransparency = (UI.noRec and i == 1) and 0.6 or 0
            end
            tween(glow, 0.25, { Position = UDim2.new((best - 1) * 0.25, 3, 0, 3) })
        end
        for i, t in ipairs(times) do
            texts[i] = make("TextButton", { AutoButtonColor = false, BackgroundTransparency = 1, Text = ({ "ไม่จับ", "45 วิ", "2 นาที", "5 นาที" })[i], TextSize = 13, Font = MEDIUM, TextColor3 = COLOR.sub, Position = UDim2.fromScale((i - 1) * 0.25, 0), Size = UDim2.fromScale(0.25, 1) }, seg)
            on(texts[i].Activated, function()
                if UI.noRec and t == 0 then return end
                CONFIG.recordSeconds = t
                UI.paintTime()
            end)
        end
        if not CONFIG.recordRemotes then CONFIG.recordSeconds = 0 end
        choose(CONFIG.mode)
        button(p, "เริ่มดัมป์", UDim2.fromOffset(0, 292), UDim2.new(1, 0, 0, 44), true, function() start() end)
    end

    -- หน้ากำลังดัมป์
    do
        local p = page("run")
        UI.percent = label(p, "0%", 30, BOLD, COLOR.text, UDim2.fromOffset(0, 0), UDim2.new(0.5, 0, 0, 34))
        UI.timer = label(p, "00:00", 14, MEDIUM, COLOR.sub, UDim2.new(0.5, 0, 0, 8), UDim2.new(0.5, 0, 0, 22), Enum.TextXAlignment.Right)
        UI.stage = label(p, "", 13, NORMAL, COLOR.sub, UDim2.fromOffset(0, 36), UDim2.new(1, 0, 0, 20))
        local back = make("Frame", { BackgroundColor3 = COLOR.card, Position = UDim2.fromOffset(0, 62), Size = UDim2.new(1, 0, 0, 8) }, p)
        round(back, 4)
        UI.fill = make("Frame", { BackgroundColor3 = COLOR.white, Size = UDim2.fromScale(0, 1) }, back)
        round(UI.fill, 4); shade(UI.fill)
        UI.rows = {}
        for i, s in ipairs(STEPS) do
            local y = 84 + (i - 1) * 27
            local dot = make("Frame", { BackgroundColor3 = COLOR.line, Position = UDim2.fromOffset(0, y + 3), Size = UDim2.fromOffset(16, 16) }, p)
            round(dot, 8)
            local check = make("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false }, dot)
            make("Frame", { BackgroundColor3 = COLOR.bg, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(6, 9), Size = UDim2.fromOffset(5, 2), Rotation = 45 }, check)
            make("Frame", { BackgroundColor3 = COLOR.bg, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(9, 8), Size = UDim2.fromOffset(8, 2), Rotation = -50 }, check)
            UI.rows[i] = { id = s.id, dot = dot, check = check, name = label(p, s.name, 13, MEDIUM, COLOR.sub, UDim2.fromOffset(26, y), UDim2.new(0.62, -26, 0, 22)),
                info = label(p, "", 12, NORMAL, COLOR.sub, UDim2.new(0.62, 0, 0, y), UDim2.new(0.38, 0, 0, 22), Enum.TextXAlignment.Right) }
        end
        UI.stopButton, UI.stopText = button(p, "", UDim2.fromOffset(0, 230), UDim2.new(1, 0, 0, 38), false, function(face) face.Text = "กำลังหยุด..."; JOB.stop = true end)
    end

    -- หน้าจับ Remote
    do
        local p = page("rec")
        label(p, "กดปุ่มที่อยากรู้ในเกมได้เลย เช่น สุ่ม เข้าสู้ ซื้อของ", 13, MEDIUM, COLOR.text, UDim2.fromOffset(0, 0), UDim2.new(1, 0, 0, 20))
        local function stat(x, title, color)
            local box = make("Frame", { BackgroundColor3 = COLOR.card, Position = UDim2.new(x, x > 0 and 5 or 0, 0, 30), Size = UDim2.new(0.5, -5, 0, 56) }, p)
            round(box, 12)
            label(box, title, 12, NORMAL, COLOR.sub, UDim2.fromOffset(14, 7), UDim2.new(1, -20, 0, 18))
            return label(box, "0", 20, BOLD, color, UDim2.fromOffset(14, 25), UDim2.new(1, -20, 0, 24))
        end
        UI.sent, UI.got = stat(0, "ส่งไปเซิร์ฟเวอร์", COLOR.blue), stat(0.5, "เซิร์ฟเวอร์ส่งมา", COLOR.green)
        UI.lastPress = label(p, "ยังไม่ได้กดปุ่ม", 12, MEDIUM, COLOR.text, UDim2.fromOffset(2, 94), UDim2.new(1, -4, 0, 18))
        UI.lastRemote = label(p, "ยังไม่มีคำสั่ง", 12, NORMAL, COLOR.sub, UDim2.fromOffset(2, 113), UDim2.new(1, -4, 0, 18))
    end

    -- หน้าเสร็จ
    do
        local p = page("done")
        local ring = make("Frame", { BackgroundColor3 = COLOR.green, Size = UDim2.fromOffset(38, 38) }, p)
        round(ring, 19)
        UI.doneRing = ring
        UI.doneTick = make("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, ring)
        make("Frame", { BackgroundColor3 = COLOR.bg, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(14, 22), Size = UDim2.fromOffset(10, 3), Rotation = 45 }, UI.doneTick)
        make("Frame", { BackgroundColor3 = COLOR.bg, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(22, 19), Size = UDim2.fromOffset(18, 3), Rotation = -50 }, UI.doneTick)
        UI.doneMark = label(ring, "!", 22, BOLD, COLOR.bg, UDim2.fromOffset(0, 0), UDim2.fromScale(1, 1), Enum.TextXAlignment.Center)
        UI.doneTitle = label(p, "", 17, BOLD, COLOR.text, UDim2.fromOffset(50, -1), UDim2.new(1, -50, 0, 22))
        UI.doneSub = label(p, "", 12, NORMAL, COLOR.sub, UDim2.fromOffset(50, 21), UDim2.new(1, -50, 0, 18))
        UI.doneStats = {}
        for i = 1, 3 do
            local box = make("Frame", { BackgroundColor3 = COLOR.card, Position = UDim2.new((i - 1) / 3, (i - 1) * 3, 0, 52), Size = UDim2.new(1 / 3, -6, 0, 54) }, p)
            round(box, 12)
            UI.doneStats[i] = { value = label(box, "-", 17, BOLD, COLOR.text, UDim2.fromOffset(0, 7), UDim2.new(1, 0, 0, 22), Enum.TextXAlignment.Center),
                box = box, title = label(box, "", 12, NORMAL, COLOR.sub, UDim2.fromOffset(0, 29), UDim2.new(1, 0, 0, 18), Enum.TextXAlignment.Center) }
        end
        -- พัง: โชว์ข้อความเต็มแทนตัวเลข (แคปส่งได้เลย)
        UI.doneError = label(p, "", 12, NORMAL, COLOR.red, UDim2.fromOffset(2, 50), UDim2.new(1, -4, 0, 58))
        UI.doneError.TextWrapped, UI.doneError.TextYAlignment = true, Enum.TextYAlignment.Top
        UI.doneHint = label(p, "", 12, NORMAL, COLOR.sub, UDim2.fromOffset(2, 116), UDim2.new(1, -100, 0, 18))
        local index = make("TextButton", { AutoButtonColor = false, BackgroundTransparency = 1, Text = "คัดลอกฟังก์ชัน", TextSize = 12, Font = MEDIUM, TextColor3 = COLOR.blue, TextXAlignment = Enum.TextXAlignment.Right, Position = UDim2.new(1, -92, 0, 114), Size = UDim2.fromOffset(90, 22) }, p)
        on(index.Activated, function()
            UI.touched = true
            index.Text = type(setclipboard) == "function" and pcall(setclipboard, JOB.able or JOB.brief or JOB.index or "") and "คัดลอกแล้ว" or "ตัวรันไม่รองรับ"
        end)
        local box = make("Frame", { BackgroundColor3 = COLOR.card, Position = UDim2.fromOffset(0, 138), Size = UDim2.new(1, 0, 0, 36) }, p)
        round(box, 10); stroke(box, COLOR.line)
        UI.donePath = label(box, "", 12, MEDIUM, COLOR.text, UDim2.fromOffset(12, 0), UDim2.new(1, -86, 1, 0))
        local _, copy = button(box, "คัดลอก", UDim2.new(1, -70, 0, 5), UDim2.fromOffset(64, 26), false, function(face)
            face.Text = type(setclipboard) == "function" and pcall(setclipboard, UI.sendPath) and "แล้ว" or "ไม่ได้"
        end)
        UI.copyText, copy.TextSize = copy, 12
        button(p, "ดัมป์อีกรอบ", UDim2.fromOffset(0, 186), UDim2.new(0.5, -5, 0, 42), false, function() if not JOB.running then pcall(UI.paintNews); UI.show("start", 14 + 336 + PAD) end end)
        local _, close = button(p, "ปิด", UDim2.new(0.5, 5, 0, 186), UDim2.new(0.5, -5, 0, 42), true, function() UI.close() end)
        UI.closeText = close
    end
    UI.show("start", 14 + 336 + PAD)
end

function UI.finish(info) -- หน้าเสร็จ + นับถอยหลังปิดเอง
    if not UI.gui then notify(info.title .. " • " .. info.sub .. " • " .. info.path); return end
    UI.small = false
    UI.recording(false)
    if not UI.moved then tween(UI.win, 0.4, { Position = UI.home }) end
    UI.doneTitle.Text, UI.doneSub.Text = info.title, info.sub
    UI.doneRing.BackgroundColor3 = info.bad and COLOR.red or info.warn and COLOR.yellow or COLOR.green
    UI.doneTick.Visible, UI.doneMark.Visible = not (info.bad or info.warn), (info.bad or info.warn) and true or false
    for i, v in ipairs(info.stats) do
        UI.doneStats[i].title.Text, UI.doneStats[i].value.Text = v[1], v[2]
        UI.doneStats[i].box.Visible = not info.bad
    end
    UI.doneError.Text = info.bad or ""
    UI.folder, UI.sendPath = info.folder or info.path, info.path
    UI.doneHint.Text = "ส่งโฟลเดอร์นี้พอ (อยู่ใน GameDump)"
    UI.donePath.Text, UI.copyText.Text = string.gsub(info.path, "^GameDump/", ""), "คัดลอก"
    UI.sub(info.title)
    UI.bar(1)
    UI.show("done", 14 + 228 + PAD)
    UI.touched = false
    local left = info.bad and 0 or CONFIG.autoClose
    task.spawn(function()
        while UI.gui and UI.page == "done" and left > 0 and not UI.touched do
            UI.closeText.Text = ("ปิด (%d)"):format(left)
            task.wait(1)
            left = left - 1
        end
        if UI.gui and UI.page == "done" then
            if left <= 0 and not UI.touched and not info.bad and CONFIG.autoClose > 0 then UI.close() else UI.closeText.Text = "ปิด" end
        end
    end)
end

---------------------------------------------------------------- ส่วนเสริม v5: พิกัด • ค่าที่ซ่อน • เทียบโค้ดทีละบรรทัด • ปุ่ม -> คำสั่ง • สรุปหน้าเดียว
local EX = {}
local function set(text) local r = {}; for w in string.gmatch(text, "%S+") do r[w] = true end; return r end
local function spot(p) return ("(%.1f, %.1f, %.1f)"):format(p.X, p.Y, p.Z) end
local function myRoot()
    local c = LocalPlayer.Character
    return c and c:FindFirstChild("HumanoidRootPart")
end
-- "BossRushUI" -> { boss, rush, ui } เทียบทีละคำ (ค้นแบบธรรมดา roll จะไปตรงกับ controller)
function EX.words(name)
    local r, before = {}, nil
    local spaced = string.gsub(string.gsub(name, "(%l)(%u)", "%1 %2"), "(%u)(%u%l)", "%1 %2")
    for w in string.gmatch(spaced, "%a+") do
        w = string.lower(w)
        r[w] = true
        if #w > 3 and string.sub(w, -1) == "s" then r[string.sub(w, 1, -2)] = true end
        if before then r[before .. w] = true end -- BattlePass -> battlepass
        before = w
    end
    return r
end

-- ค่า -> ข้อความ (รูปแบบเดิมของ 04_data ทุกตัวอักษร จะได้เทียบกับดัมป์เก่าได้)
-- opt.mark = จดว่าตารางไหนเก็บไปแล้ว • opt.short = แบบย่อสำหรับค่าที่ซ่อน (ไม่โชว์ฟังก์ชัน / ย่อแถวตัวเลขยาวๆ) • opt.left = เหลือที่กี่ตัวอักษร
function EX.text(v, depth, seen, pad, opt)
    local t = typeof(v)
    if t == "string" then local text, was = cut(v, 300); return string.format("%q", was and (text .. "…") or text) end
    if t == "number" or t == "boolean" or t == "nil" then return tostring(v) end
    if t == "Instance" then return path(v) end
    if t == "function" then return "<function>" end
    if t ~= "table" then return tostring(v) end
    if seen[v] then return "<ตารางเดิมซ้ำ>" end
    if opt.mark then opt.mark[v] = true end
    if depth <= 0 then return "{…}" end
    seen[v] = true
    local keys = {}
    for k in pairs(v) do keys[#keys + 1] = k end
    if #keys == 0 then seen[v] = nil; return "{}" end
    table.sort(keys, function(a, b)
        local ta, tb = type(a), type(b)
        if ta ~= tb then return ta < tb end
        if ta == "number" or ta == "string" then return a < b end
        return tostring(a) < tostring(b)
    end)
    if opt.short and #keys > 40 and #v == #keys then -- แถวตัวเลขล้วนยาวๆ (กราฟ/ท่าทาง) เอาแค่หัว
        local plain = true
        for i = 1, #v do local ty = typeof(v[i]); if ty == "table" or ty == "string" then plain = false; break end end
        if plain then
            local first = {}
            for i = 1, 6 do first[i] = tostring(v[i]) end
            seen[v] = nil
            return "{ " .. table.concat(first, ", ") .. ", … รวม " .. #v .. " ค่า }"
        end
    end
    local parts, onlyFuncs, funcs, limit = {}, true, 0, opt.limit or 400
    for i, k in ipairs(keys) do
        if i > limit then parts[#parts + 1] = pad .. "  … (อีก " .. (#keys - limit) .. " ค่า)"; break end
        local val = v[k]
        if type(val) ~= "function" then onlyFuncs = false end
        if opt.short and type(val) == "function" then
            funcs = funcs + 1
        else
            local key = type(k) == "string" and (string.match(k, "^[%a_][%w_]*$") and k or ("[" .. string.format("%q", k) .. "]")) or ("[" .. tostring(k) .. "]")
            local piece = pad .. "  " .. key .. " = " .. EX.text(val, depth - 1, seen, pad .. "  ", opt)
            parts[#parts + 1] = piece
            if opt.left then
                if type(val) ~= "table" then opt.left = opt.left - #piece end
                if opt.left <= 0 then parts[#parts + 1] = pad .. "  … (ยาวเกิน ตัดไว้แค่นี้)"; break end
            end
        end
        breathe()
    end
    seen[v] = nil
    if onlyFuncs then return "{ " .. #keys .. " ฟังก์ชัน }" end
    if funcs > 0 then parts[#parts + 1] = pad .. "  -- + ฟังก์ชัน " .. funcs end
    return "{\n" .. table.concat(parts, ",\n") .. "\n" .. pad .. "}"
end

---------------------------------------------------------------- ตัดโค้ดที่ไม่ใช้ (ตัวเต็มยังอยู่ในแคช GameDump/<PlaceId>/cache_v3)
local LIBRARY = set("_Index node_modules rbxts_include ThirdParty Cmdr CmdrClient Roact ReactRoblox TestEZ TopbarPlus Satchel ZonePlus FastCastRedux Analytics GameAnalytics GoodSignal ProfileService ProfileStore")
-- ไลบรารีของคนอื่น ไม่ใช่โค้ดเกม • ตัวที่ยิง Remote เก็บไว้เสมอ (ต้องใช้ดูว่าเกมส่งคำสั่งยังไง)
-- ไม่ใส่ชื่อที่เกมชอบใช้เป็นระบบของตัวเอง เช่น Fusion (หลอมตัว) Vendor (พ่อค้า) Warp (วาร์ป)
function EX.library(name, code)
    local hit = string.find(name, "^ReplicatedStorage%.Packages%.") ~= nil
    for segment in string.gmatch(name, "[^.]+") do if LIBRARY[segment] then hit = true; break end end
    return hit and not (string.find(code, "FireServer", 1, true) or string.find(code, "InvokeServer", 1, true) or string.find(code, "OnClientEvent", 1, true))
end
function EX.trim(code)
    code = string.gsub(code, "^%-%- Decompiled with[^\n]*\n+", "")
    local parts, from, pos = {}, 1, 1
    while pos do
        local nl = string.find(code, "\n", pos, true)
        local last = (nl or #code + 1) - 1
        if string.find(code, "^[ \t]*%-%- upvalues:", pos) then
            parts[#parts + 1] = string.sub(code, from, pos - 1)
            from = last + 2
        elseif last - pos >= 2000 then -- ข้อมูลดิบยาวเป็นหมื่นตัวอักษรในบรรทัดเดียว (ท่าทาง / เส้นกล้อง) เหลือไว้แค่หัว
            parts[#parts + 1] = string.sub(code, from, pos - 1) .. (cut(string.sub(code, pos, last), 300)) .. " …(ข้อมูลยาว ตัดออก " .. (last - pos + 1 - 300) .. " ตัวอักษร)"
            from = last + 1
        end
        pos = nl and nl + 1
        breathe()
    end
    if #parts == 0 then return code end
    return table.concat(parts) .. string.sub(code, from)
end
function EX.rows(text) -- นับบรรทัด (พักเฟรมได้ ไม่ต้องก๊อปข้อความทั้งก้อน)
    local n, pos = 0, 0
    while true do
        pos = string.find(text, "\n", pos + 1, true)
        if not pos then return n end
        n = n + 1
        breathe()
    end
end

---------------------------------------------------------------- เทียบโค้ดทีละบรรทัด
-- ตัวถอดโค้ดตั้งชื่อตัวแปรเป็นเลขเรียงกัน (u18, v5, p19) เกมแก้บรรทัดเดียวเลขเลื่อนทั้งไฟล์ -> ไม่นับชื่อพวกนี้เป็นความต่าง
local function codeLines(code)
    local raw, plain = {}, {}
    for line in string.gmatch(code, "[^\n]+") do
        if not string.find(line, "^%s*%-%- upvalues:") and not string.find(line, "^%-%- Decompiled with") and string.find(line, "%S") then
            local n = #raw + 1
            raw[n] = line
            line = string.gsub(line, " %-%- Line: %d+.*$", "")
            plain[n] = string.gsub(line, "%f[%w_][uvp]%d+%f[^%w_]", "_")
        end
        breathe()
    end
    return raw, plain
end
-- คืนช่วงที่ต่างกัน { a1, a2, b1, b2 } เรียงจากบนลงล่าง (a2 < a1 = เพิ่มอย่างเดียว)
local function compareLines(a, b)
    local out, stack = {}, { { 1, #a, 1, #b } }
    while #stack > 0 do
        local r = table.remove(stack)
        local a1, a2, b1, b2 = r[1], r[2], r[3], r[4]
        while a1 <= a2 and b1 <= b2 and a[a1] == b[b1] do a1, b1 = a1 + 1, b1 + 1 end
        while a2 >= a1 and b2 >= b1 and a[a2] == b[b2] do a2, b2 = a2 - 1, b2 - 1 end
        breathe()
        if a1 > a2 and b1 > b2 then
            -- เหมือนกันหมด
        elseif a1 > a2 or b1 > b2 then
            out[#out + 1] = { a1, a2, b1, b2 }
        else
            -- บรรทัดที่มีครั้งเดียวทั้งสองฝั่ง = หมุดยึด
            local inA, inB = {}, {}
            for i = a1, a2 do inA[a[i]] = inA[a[i]] and -1 or i; if i % 256 == 0 then breathe() end end
            for j = b1, b2 do inB[b[j]] = inB[b[j]] and -1 or j; if j % 256 == 0 then breathe() end end
            local tails, back, at = {}, {}, {} -- หาลำดับที่ยาวสุดที่ไม่ไขว้กัน
            for i = a1, a2 do
                local j = inA[a[i]] == i and inB[a[i]] or nil
                if j and j > 0 then
                    local lo, hi = 1, #tails + 1
                    while lo < hi do local mid = (lo + hi) // 2; if at[tails[mid]] < j then lo = mid + 1 else hi = mid end end
                    at[i], back[i] = j, tails[lo - 1]
                    tails[lo] = i
                end
                if i % 256 == 0 then breathe() end
            end
            if #tails > 0 then
                local pins, i = {}, tails[#tails]
                while i do pins[#pins + 1] = i; i = back[i] end -- ได้จากล่างขึ้นบน
                local lastA, lastB = a2, b2
                for _, p in ipairs(pins) do
                    stack[#stack + 1] = { p + 1, lastA, at[p] + 1, lastB }
                    lastA, lastB = p - 1, at[p] - 1
                end
                stack[#stack + 1] = { a1, lastA, b1, lastB }
            else
                local n, m = a2 - a1 + 1, b2 - b1 + 1
                if n * m > 160000 then
                    out[#out + 1] = { a1, a2, b1, b2 }
                else -- ก้อนเล็ก: หาส่วนที่ตรงกันแบบละเอียด
                    local w = m + 1
                    local grid = table.create((n + 1) * w, 0)
                    for x = n - 1, 0, -1 do
                        for y = m - 1, 0, -1 do
                            local same = a[a1 + x] == b[b1 + y]
                            grid[x * w + y + 1] = same and grid[(x + 1) * w + y + 2] + 1 or math.max(grid[(x + 1) * w + y + 1], grid[x * w + y + 2])
                        end
                        breathe()
                    end
                    local x, y, sx, sy = 0, 0, 0, 0
                    local function close()
                        if x > sx or y > sy then out[#out + 1] = { a1 + sx, a1 + x - 1, b1 + sy, b1 + y - 1 } end
                    end
                    while x < n and y < m do
                        if a[a1 + x] == b[b1 + y] then close(); x, y = x + 1, y + 1; sx, sy = x, y
                        elseif grid[(x + 1) * w + y + 1] >= grid[x * w + y + 2] then x = x + 1 else y = y + 1 end
                    end
                    x, y = n, m
                    close()
                end
            end
        end
    end
    return out
end
-- คืน ข้อความความต่าง, บรรทัดที่เพิ่ม, บรรทัดที่ลบ, บรรทัดทั้งหมดสองฝั่ง
function EX.codeDiff(old, new, limit)
    local rawA, a = codeLines(old)
    local rawB, b = codeLines(new)
    local blocks = compareLines(a, b)
    local lines, plus, minus, shown, lastHead = {}, 0, 0, 0, nil
    for _, r in ipairs(blocks) do
        plus, minus = plus + r[4] - r[3] + 1, minus + r[2] - r[1] + 1
        if shown < limit then
            local where = "ส่วนบนสุด"
            for i = math.min(r[3], #rawB), math.max(1, r[3] - 600), -1 do -- อยู่ในฟังก์ชันไหน
                local name = rawB[i] and (string.match(rawB[i], "function ([%w_.:]+)%s*%(") or string.match(rawB[i], "([%w_.]+)%s*=%s*function"))
                if name then where = name; break end
            end
            if where ~= lastHead then lines[#lines + 1] = "  @ " .. where; lastHead = where else lines[#lines + 1] = "    ·" end
            for i = r[1], r[2] do if shown < limit then lines[#lines + 1] = "    - " .. (cut(rawA[i], 300)); shown = shown + 1 end end
            for i = r[3], r[4] do if shown < limit then lines[#lines + 1] = "    + " .. (cut(rawB[i], 300)); shown = shown + 1 end end
        end
        breathe()
    end
    if plus + minus > shown then lines[#lines + 1] = "    ... อีก " .. (plus + minus - shown) .. " บรรทัด" end
    return table.concat(lines, "\n"), plus, minus, #a + #b
end

-- รูป/เอฟเฟกต์เพิ่มทีละหลายร้อยชิ้นใต้โฟลเดอร์เดียวกัน -> รวมเป็นบรรทัดเดียว (เกมจริงอัปเดตทีเดียว 5,000 ค่า กลบของสำคัญหมด)
function EX.bundle(list)
    local groups = {}
    for _, item in ipairs(list) do
        local kind, name = string.match(item.key, "^(%l+) | (.*) %[%w+%] #")
        if kind == "value" or kind == "attribute" then
            local parent, leaf = string.match(name, "^(.*)%.([^.]*)$")
            if parent then
                local id = item.kind .. kind .. "\0" .. parent
                local g = groups[id]
                if not g then g = { list = {}, names = {}, seen = {}, title = item.kind .. " " .. kind, parent = parent }; groups[id] = g end
                g.list[#g.list + 1] = item
                if not g.seen[leaf] then g.seen[leaf] = true; g.names[#g.names + 1] = leaf end
            end
        end
        breathe()
    end
    for _, g in pairs(groups) do
        if #g.list > 40 and #g.names > 10 then
            for _, item in ipairs(g.list) do item.bundle = "" end
            local shown = math.min(60, #g.names)
            g.list[1].bundle = ("%s %d ค่า ของ %d ชิ้น ใต้ %s: %s%s"):format(g.title, #g.list, #g.names, g.parent, table.concat(g.names, ", ", 1, shown), #g.names > shown and (" … อีก " .. (#g.names - shown)) or "")
        end
        breathe()
    end
end
-- เขียนส่วนโค้ดต่อท้าย 13_changes • โค้ดเก่าอ่านจากแคชที่ถอดไว้ครั้งก่อน
function EX.codeChanges(diff, changed, fresh, gone, cache, at, step)
    local files = {}
    for key, e in pairs(cache and cache.entries or {}) do
        if type(e) == "table" and type(e.file) == "string" and type(e.digest) == "string" then
            files[clean(string.split(key, "\0")[2] or "") .. "\0" .. e.digest] = e.file
        end
        breathe()
    end
    local function read(name, mark)
        local file = files[name .. "\0" .. mark]
        if not file or not string.match(file, "^[%w_]+%.lua$") then return nil end
        local ok, text = pcall(readfile, BASE .. "/cache_v3/" .. file)
        return ok and type(text) == "string" and #text == tonumber(string.match(mark, "_(%d+)$")) and text or nil
    end
    local function where(name) local w = at(name); return w and ("  (" .. w .. ")") or "" end
    -- ย้ายที่: ตัวที่หายไปกับตัวใหม่ โค้ดเดียวกัน หรือชื่อเดียวกัน
    local moved, brandNew, used = {}, {}, {}
    local function leaf(p) return string.match(p, "[^.]+$") or p end
    for _, n in ipairs(fresh) do
        local from
        for _, g in ipairs(gone) do if not used[g] and g.mark == n.mark then from = g; break end end
        if not from then for _, g in ipairs(gone) do if not used[g] and leaf(g.path) == leaf(n.path) then from = g; break end end end
        if from then used[from] = true; moved[#moved + 1] = { path = n.path, mark = n.mark, before = from.mark, from = from.path } else brandNew[#brandNew + 1] = n end
        breathe()
    end
    local work, done, left = #changed + #moved + #brandNew, 0, 900000
    local function tick() done = done + 1; step(done / work); breathe() end
    local function compare(item, title)
        local old, new = read(item.from or item.path, item.before), read(item.path, item.mark)
        if not old or not new then
            diff[#diff + 1] = title .. where(item.path) .. "\n  (ไม่มีโค้ดเก่าเก็บไว้ให้เทียบ)"
        elseif left <= 0 then
            diff[#diff + 1] = title .. where(item.path) .. "\n  (ไฟล์ยาวแล้ว ดูโค้ดเต็มใน scripts)"
        else
            local text, plus, minus, total = EX.codeDiff(old, new, 700)
            if plus + minus == 0 then
                diff[#diff + 1] = title .. where(item.path) .. "\n  (โค้ดเหมือนเดิม ต่างแค่เลขบรรทัด/ชื่อตัวแปร)"
            elseif plus + minus > 200 and plus + minus > total * 0.6 then
                diff[#diff + 1] = ("%s%s  +%d -%d บรรทัด\n  (เขียนใหม่เกือบทั้งหมด อ่านตัวเต็มใน scripts ง่ายกว่า)"):format(title, where(item.path), plus, minus)
            else
                diff[#diff + 1] = ("%s%s  +%d -%d บรรทัด\n%s"):format(title, where(item.path), plus, minus, text)
                left = left - #text
            end
        end
        tick()
    end
    if #changed > 0 then
        diff[#diff + 1] = "\n==== โค้ดที่ถูกแก้ " .. #changed .. " สคริปต์ (- ของเก่า  + ของใหม่ • @ อยู่ในฟังก์ชันไหน)"
        for _, item in ipairs(changed) do compare(item, "\n## " .. item.path) end
    end
    if #moved > 0 then
        diff[#diff + 1] = "\n==== สคริปต์ที่ย้ายที่ " .. #moved .. " ตัว"
        for _, item in ipairs(moved) do
            if item.before == item.mark then diff[#diff + 1] = "\n## " .. item.from .. "  ->  " .. item.path .. where(item.path) .. "\n  (โค้ดเหมือนเดิม)"; tick()
            else compare(item, "\n## " .. item.from .. "  ->  " .. item.path) end
        end
    end
    if #brandNew > 0 then
        diff[#diff + 1] = "\n==== สคริปต์ใหม่ " .. #brandNew .. " ตัว"
        for _, item in ipairs(brandNew) do
            local code = left > 0 and read(item.path, item.mark)
            local note
            if code and EX.library(item.path, code) then note = "  (ไลบรารี ไม่ใช่โค้ดเกม)"
            elseif code then
                code = EX.trim(code)
                if #code > 60000 then note = "  (ยาว " .. math.floor(#code / 1024) .. " KB ดูใน scripts)" else left = left - #code end
            else note = "  (ดูโค้ดใน scripts)" end
            diff[#diff + 1] = "\n## " .. item.path .. where(item.path) .. "\n" .. (note or code)
            tick()
        end
    end
end

---------------------------------------------------------------- 14: พิกัดของในแมพ
local PLACE_WORDS = set("spawn teleport teleporter portal warp zone area gate door shop store npc boss chest forge craft upgrade summon banner egg hatch quest sell trade station pad lobby base arena dungeon tower raid stage podium altar gift reward leaderboard ore mine fishing enemy mob")
local function placeOf(inst) -- อยู่ตรงไหนในแมพ (ไม่มีตำแหน่ง = nil)
    for _ = 1, 6 do
        if not inst or inst == workspace then return nil end
        if inst:IsA("BasePart") then return inst.Position, inst end
        if inst:IsA("Attachment") then return inst.WorldPosition, inst end
        if inst:IsA("Model") then return inst:GetPivot().Position, inst end
        inst = inst.Parent
    end
    return nil
end
function EX.positions(list, step)
    local root = myRoot()
    local me = root and root.Position
    local lines = { "==== พิกัดของในแมพ (X, Y, Z) • วาร์ปไปได้ด้วย CFrame.new(X, Y, Z)", "ตำแหน่ง ณ ตอนที่ดัมป์ • ของที่ยังไม่โหลดจะไม่มีในนี้ • มอนที่เดินได้ ให้สแกนหาตอนใช้จริง",
        me and ("ตัวเรายืนที่ " .. spot(me)) or "ยังไม่มีตัวละคร", "" }
    local groups, order, COUNT = {}, {}, { press = 0, touch = 0, mob = 0, sign = 0, place = 0 }
    local TITLE = { press = "จุดที่กดได้ (ปุ่ม E / คลิก)", mob = "มอน / NPC", touch = "จุดที่เหยียบหรือแตะแล้วทำงาน", sign = "ป้ายข้อความในแมพ", place = "จุดสำคัญ (ดูจากชื่อ)" }
    local function add(kind, key, inst, extra)
        local ok, p, holder = pcall(placeOf, inst)
        if not ok or not p then return end
        local g = groups[kind .. "\0" .. key]
        if not g then g = { kind = kind, key = key, n = 0, at = {} }; groups[kind .. "\0" .. key] = g; order[#order + 1] = g; COUNT[kind] = COUNT[kind] + 1 end
        g.n = g.n + 1
        if #g.at < 40 then g.at[#g.at + 1] = { p = p, far = me and (p - me).Magnitude or 0, extra = extra, inst = holder } end
    end
    local bodies, seen, placed, hits = {}, {}, {}, {}
    local facts = { press = {}, mobs = {}, places = {} } -- ไว้ทำ 00_functions
    local function note(kind, inst, row)
        local ok, p = pcall(placeOf, inst)
        if ok and p then row.p, row.far = p, me and (p - me).Magnitude or 0; table.insert(facts[kind], row) end
    end
    for _, pl in ipairs(Players:GetPlayers()) do if pl.Character then bodies[pl.Character] = true end end
    for i, inst in ipairs(list) do
        pcall(function()
            local class = inst.ClassName
            if class == "ProximityPrompt" then
                local text = inst.ObjectText ~= "" and (inst.ActionText .. " / " .. inst.ObjectText) or inst.ActionText
                note("press", inst.Parent, { path = path(inst), text = text })
                add("press", path(inst), inst.Parent, ("%q ระยะ %s%s%s"):format(text, tostring(inst.MaxActivationDistance), inst.HoldDuration > 0 and (" กดค้าง " .. tostring(inst.HoldDuration) .. " วิ") or "", inst.Enabled and "" or " (ปิดอยู่)"))
            elseif class == "ClickDetector" then
                note("press", inst.Parent, { path = path(inst), text = "คลิก" })
                add("press", path(inst), inst.Parent, "คลิก ระยะ " .. tostring(inst.MaxActivationDistance))
            elseif class == "TouchTransmitter" then
                local part = inst.Parent
                local model = part and part:FindFirstAncestorOfClass("Model")
                if part and not (model and bodies[model]) then add("touch", path(part), part, nil) end
            elseif class == "Humanoid" or class == "AnimationController" then
                local model = inst.Parent
                if model and model:IsA("Model") and not bodies[model] and not seen[model] then
                    seen[model] = true
                    local hp = class == "Humanoid" and inst.MaxHealth > 0 and ("เลือด %s/%s"):format(tostring(math.floor(inst.Health)), tostring(math.floor(inst.MaxHealth))) or nil
                    add("mob", model.Name .. "  อยู่ใน " .. (model.Parent and path(model.Parent) or "?"), model, (hp or "") .. attrs(model))
                    note("mobs", model, { name = model.Name, parent = model.Parent and path(model.Parent) or "?", hp = class == "Humanoid" and math.floor(inst.MaxHealth) or 0, attrs = model:GetAttributes(), talk = model:FindFirstChildWhichIsA("ProximityPrompt", true) ~= nil })
                end
            elseif class == "BillboardGui" or class == "SurfaceGui" then
                local texts = {}
                for _, d in ipairs(inst:GetDescendants()) do
                    if #texts >= 4 then break end
                    if (d:IsA("TextLabel") or d:IsA("TextButton")) and string.find(d.Text, "%S") then texts[#texts + 1] = (cut(string.gsub(d.Text, "%s+", " "), 60)) end
                end
                local holder = inst.Parent
                local model = holder and holder:FindFirstAncestorOfClass("Model")
                if #texts > 0 and not (model and bodies[model]) and not bodies[holder] then add("sign", table.concat(texts, " | "), holder, path(holder)) end
            elseif class == "SpawnLocation" then
                add("place", path(inst), inst, "จุดเกิด")
            elseif class == "Model" or class == "Part" or class == "MeshPart" or class == "Attachment" then
                local name = inst.Name
                local hit = hits[name]
                if hit == nil then
                    hit = false
                    for w in pairs(EX.words(name)) do if PLACE_WORDS[w] then hit = hit or {}; hit[w] = true end end
                    hits[name] = hit
                end
                if hit and not bodies[inst] and not seen[inst] then
                    placed[inst] = hit
                    local up, inside = inst.Parent, false -- ชิ้นส่วนข้างในของที่จดไปแล้ว (ForgeStation.forge_light) ไม่ต้องจดซ้ำ
                    for _ = 1, 6 do
                        if not up or up == workspace then break end
                        for w in pairs(placed[up] or {}) do if hit[w] then inside = true end end
                        up = up.Parent
                    end
                    if not inside then note("places", inst, { path = path(inst) }); add("place", path(inst), inst, nil) end
                end
            end
        end)
        if step and i % 2000 == 0 then step(i / #list) end
        breathe()
    end
    for _, kind in ipairs({ "press", "mob", "touch", "sign", "place" }) do
        lines[#lines + 1] = ("==== %s: %d"):format(TITLE[kind], COUNT[kind])
        local part, cap = {}, 1500
        for _, g in ipairs(order) do if g.kind == kind then part[#part + 1] = g end end
        table.sort(part, function(a, b) return a.key < b.key end)
        for i, g in ipairs(part) do
            if i > cap then lines[#lines + 1] = "… อีก " .. (#part - cap); break end
            if g.n == 1 then
                local e = g.at[1]
                lines[#lines + 1] = ("%s  %s%s%s"):format(spot(e.p), g.key, me and ("  ห่าง %d"):format(e.far) or "", (e.extra or "") ~= "" and ("  " .. e.extra) or "")
            else
                table.sort(g.at, function(a, b) return a.far < b.far end)
                lines[#lines + 1] = g.key .. "  x" .. g.n
                for _, e in ipairs(g.at) do lines[#lines + 1] = "    " .. spot(e.p) .. ((e.extra or "") ~= "" and ("  " .. e.extra) or "") end
                if g.n > #g.at then lines[#lines + 1] = "    … อีก " .. (g.n - #g.at) end
            end
            breathe()
        end
        lines[#lines + 1] = ""
    end
    return table.concat(lines, "\n"), COUNT, facts
end

---------------------------------------------------------------- 15-16: ค่าที่ซ่อนอยู่ในโค้ด + ข้อมูลของเรา
-- อ่านตัวแปรข้างในฟังก์ชันของสคริปต์เกม (upvalue) อ่านอย่างเดียว ไม่แก้ค่า • เอาเฉพาะของสคริปต์ในเกม ไม่ยุ่งกับสคริปต์ที่เรารัน (กันลิงก์/เว็บฮุคของเราหลุดไปในไฟล์)
local MONEY = set("cash gem gold coin money token diamond crystal currency ticket yen shard power")
local MINE = set("cash gem gold coin money token diamond crystal currency ticket yen shard power level lv exp xp rebirth prestige stage wave win kill playtime rank inventory backpack bag owned item unit hero roster team equipped equip gear weapon armor pet card relic potion aura title skin index loadout quest daily reward code setting opts option pass gift guild achievement medal stat boost tutorial created login slot world scroll ore evo")
function EX.mineScore(t) -- ตารางนี้เหมือน "ข้อมูลผู้เล่น" แค่ไหน (0 = ไม่ใช่)
    local score, money, n, funcs, hit = 0, 0, 0, 0, {}
    for k, v in next, t do
        n = n + 1
        if n > 400 then break end
        if type(v) == "function" then -- มีฟังก์ชันปน = โมดูลตั้งค่าของเกม ไม่ใช่ข้อมูลที่เซิร์ฟส่งมา
            funcs = funcs + 1
            if funcs >= 2 then return 0 end
        end
        if type(k) == "string" and #k < 40 then
            for w in pairs(EX.words(k)) do
                if MINE[w] and not hit[w] then hit[w] = true; score = score + 1 end
                if MONEY[w] and (type(v) == "number" or (type(v) == "string" and tonumber(v))) then money = money + 1 end
            end
        end
    end
    return (money > 0 and score >= 5 and n >= 6) and score + math.min(money, 5) or 0
end
local function worth(t) -- มีข้อมูลจริงไหม (ไม่ใช่กล่องเก็บปุ่ม/ฟังก์ชัน)
    local scalars, other, n = 0, 0, 0
    for _, v in next, t do
        n = n + 1
        local ty = typeof(v)
        if ty == "number" or ty == "string" or ty == "boolean" then scalars = scalars + 1
        elseif ty == "table" then
            local m = 0
            for _, x in next, v do
                m = m + 1
                local tx = type(x)
                if tx == "number" or tx == "string" or tx == "boolean" then scalars = scalars + 1 end
                if m >= 4 then break end
            end
        else other = other + 1 end
        if n >= 60 then break end
    end
    return scalars >= 2 and scalars >= other
end
-- known = ชื่อสคริปต์ของเกม -> true • dumped = ตารางที่อยู่ใน 04_data แล้ว
function EX.scan(known, dumped, step)
    local getUp = type(debug) == "table" and type(debug.getupvalues) == "function" and debug.getupvalues or getupvalues
    if type(getgc) ~= "function" or type(getUp) ~= "function" then return nil, "ตัวรันนี้อ่านตัวแปรข้างในโค้ดไม่ได้ (ไม่มี getgc / getupvalues)" end
    local ok, all = pcall(getgc)
    if not ok or type(all) ~= "table" then return nil, "อ่านตัวแปรข้างในโค้ดไม่ได้: " .. tostring(all) end
    breathe()
    local R = { tables = {}, scalars = {}, functions = 0, need = {} }
    local seen, perSpot = {}, {}
    local total = #all
    for i = 1, total do
        local fn = all[i]
        if type(fn) == "function" then
            local fine, src, line, name = pcall(debug.info, fn, "sln")
            if fine and known[src] then
                R.functions = R.functions + 1
                local okU, ups = pcall(getUp, fn)
                if okU and type(ups) == "table" then
                    for index, v in pairs(ups) do
                        local kind = type(v)
                        if kind == "table" then
                            if not dumped[v] and not seen[v] then
                                seen[v] = true
                                local key = src .. "\0" .. line .. "\0" .. index
                                perSpot[key] = (perSpot[key] or 0) + 1
                                if perSpot[key] <= 3 and worth(v) then
                                    R.tables[#R.tables + 1] = { t = v, src = src, line = line, name = name, index = index, fn = fn }
                                    R.need[src] = true
                                end
                            end
                        elseif kind == "number" or kind == "string" or kind == "boolean" then
                            local key = src .. "\0" .. line .. "\0" .. index
                            if not perSpot[key] then
                                perSpot[key] = 1
                                R.scalars[#R.scalars + 1] = { v = v, src = src, line = line, name = name, index = index }
                                R.need[src] = true
                            end
                        end
                    end
                end
            end
        end
        if i % 4000 == 0 and step then step(i / total) end
        breathe()
    end
    R.read = function(item) -- อ่านค่าปัจจุบัน (เกมอาจสลับตารางใหม่ทั้งก้อน)
        local okU, ups = pcall(getUp, item.fn)
        return okU and type(ups) == "table" and type(ups[item.index]) == "table" and ups[item.index] or item.t
    end
    return R
end
function EX.maybeMine(name) -- ชื่อโมดูลที่น่าจะเก็บข้อมูลผู้เล่น
    local w = EX.words(string.match(name, "[^.]+$") or name)
    return w.data or w.state or w.profile or w.player or w.replica or w.store or w.save or w.session or false
end
-- ชื่อตัวแปรจริงในโค้ดที่ถอดแล้ว: บรรทัด "-- Line: 78" ตามด้วย "-- upvalues: u2 (ref), u5 (copy)" เรียงลำดับเดียวกับในเครื่อง
function EX.names(code)
    local r = {}
    for line, list in string.gmatch(code, "%-%- Line: (%d+)[^\n]*\n%s*%-%- upvalues: ([^\n]*)") do
        local names = {}
        for name in string.gmatch(list, "([%w_]+) %(%a+%)") do names[#names + 1] = name end
        r[tonumber(line)] = r[tonumber(line)] or names
    end
    return r
end
-- เลือกตารางที่เป็นข้อมูลของเรา จากค่าที่ซ่อน + ค่าในโมดูล
local NOT_MINE = set("config shared constant catalog def product default template") -- ที่อยู่แบบนี้ = ค่าตั้งของเกม
function EX.findMine(found, modules)
    local list, seen = {}, {}
    local function try(t, label, get, src, up)
        if type(t) ~= "table" or seen[t] then return end
        seen[t] = true
        local ok, score = pcall(EX.mineScore, t)
        if ok and score > 0 then
            if EX.maybeMine(src) then score = score + 6 end
            for word in pairs(EX.words(src)) do if NOT_MINE[word] then score = score - 8; break end end
            if score > 0 then list[#list + 1] = { score = score, label = label, get = get, src = src, t = t, up = up } end
        end
    end
    local function deeper(t, label, get, src)
        try(t, label, get, src)
        for k, v in next, t do
            if type(v) == "table" and type(k) == "string" and not seen[v] then
                try(v, label .. "." .. k, function() local now = get(); return type(now) == "table" and type(rawget(now, k)) == "table" and rawget(now, k) or v end, src, t)
            end
        end
        breathe()
    end
    for _, item in ipairs(found and found.tables or {}) do deeper(item.t, item.src .. " (" .. (item.var or ("ตัวแปร #" .. item.index .. " บรรทัด " .. item.line)) .. ")", function() return found.read(item) end, item.src) end
    for _, m in ipairs(modules) do if type(m.val) == "table" then deeper(m.val, m.path, function() return m.val end, m.path) end end
    table.sort(list, function(a, b) if a.score ~= b.score then return a.score > b.score end return a.label < b.label end)
    local top, picked = {}, {}
    for i = 1, math.min(3, #list) do if list[i].score >= list[1].score * 0.5 then top[#top + 1] = list[i]; picked[list[i].t] = true end end
    for i = #top, 1, -1 do if top[i].up and picked[top[i].up] then table.remove(top, i) end end -- อยู่ข้างในอีกอันที่เลือกแล้ว
    for _, m in ipairs(top) do m.t, m.up = nil, nil end
    return top
end
function EX.hiddenText(found, names, at) -- at(src) = อยู่ไฟล์ไหนบรรทัดไหน
    local lines = { "==== ค่าที่ซ่อนอยู่ในโค้ด (ตัวแปรข้างในสคริปต์ที่ 04_data มองไม่เห็น)", "ชื่อ u5 / v12 ตรงกับชื่อในโค้ดที่ถอดได้ (scripts_N.txt) • ค่า ณ ตอนที่ดัมป์", "" }
    local bySrc, order = {}, {}
    local function box(src) if not bySrc[src] then bySrc[src] = { tables = {}, scalars = {} }; order[#order + 1] = src end return bySrc[src] end
    local function nameOf(item) local n = names[item.src] and names[item.src][item.line]; return n and n[item.index] end
    for _, item in ipairs(found.tables) do item.var = nameOf(item); table.insert(box(item.src).tables, item); breathe() end
    for _, item in ipairs(found.scalars) do
        local var = nameOf(item)
        if var then local b = box(item.src); if b.scalars[var] == nil then b.scalars[var] = item.v; b.any = true end end
        breathe()
    end
    table.sort(order)
    local total, shown, left = #found.tables, 0, 2000000
    for _, src in ipairs(order) do
        local b = bySrc[src]
        if left > 0 and (#b.tables > 0 or b.any) then
            local where = at(src)
            lines[#lines + 1] = "-- ==== " .. src .. (where and ("  (" .. where .. ")") or "")
            table.sort(b.tables, function(x, y) if x.line ~= y.line then return x.line < y.line end return x.index < y.index end)
            for i, item in ipairs(b.tables) do
                if i > 40 then lines[#lines + 1] = "… อีก " .. (#b.tables - 40) .. " ตาราง"; break end
                local opt = { short = true, limit = 300, left = 40000 }
                local ok, text = pcall(EX.text, item.t, 5, {}, "", opt)
                if not ok and text == STOP then error(STOP, 0) end
                if ok and text ~= "{}" then
                    lines[#lines + 1] = ("%s  [บรรทัด %d%s] = %s"):format(item.var or ("#" .. item.index), item.line, (item.name or "") ~= "" and (" " .. item.name) or "", text)
                    left, shown = left - #text, shown + 1
                end
                breathe()
            end
            if b.any then
                local list = {}
                for var, v in pairs(b.scalars) do list[#list + 1] = var .. " = " .. (type(v) == "string" and string.format("%q", (cut(v, 120))) or tostring(v)) end
                table.sort(list)
                lines[#lines + 1] = "ตัวแปรเดี่ยว: " .. table.concat(list, ", ", 1, math.min(60, #list)) .. (#list > 60 and (" … อีก " .. (#list - 60)) or "")
            end
            lines[#lines + 1] = ""
        end
    end
    if left <= 0 then lines[#lines + 1] = "… (ยาวเกิน ตัดไว้แค่นี้)" end
    breathe()
    table.insert(lines, 3, ("อ่านฟังก์ชันของเกม %s ตัว เจอตารางที่ซ่อนอยู่ %d ก้อน (แสดง %d)"):format(commas(found.functions), total, shown))
    return table.concat(lines, "\n"), shown
end
function EX.mineText(mine)
    local lines = { "==== ข้อมูลของเรา (เงิน กระเป๋า ทีม ของที่ใส่ เควส ฯลฯ) ตามที่เกมเก็บไว้ในเครื่อง", "หาเองจากชื่อค่าข้างใน อันแรก = มั่นใจสุด • อ่านในสคริปต์ได้จากที่อยู่ที่บอก", "" }
    for i, m in ipairs(mine) do
        local ok, text = pcall(function() return EX.text(m.get(), 8, {}, "", { short = true, limit = 1500, left = 700000 }) end)
        if not ok and text == STOP then error(STOP, 0) end
        lines[#lines + 1] = ("-- ==== %d) %s"):format(i, m.label)
        lines[#lines + 1] = ok and text or "(อ่านไม่ได้: " .. tostring(text) .. ")"
        lines[#lines + 1] = ""
    end
    return table.concat(lines, "\n")
end

---------------------------------------------------------------- 17: กดปุ่มไหน -> ส่งคำสั่งอะไร -> ค่าอะไรเปลี่ยน
local ACT = {}
local SKIP_KEY = set("W A S D Up Down Left Right Space LeftShift RightShift LeftControl RightControl LeftAlt RightAlt Tab Escape Return Backspace Unknown CapsLock LeftSuper RightSuper Slash")
local function faceOf(b) -- ข้อความบนปุ่ม (หลายเกมใช้ปุ่มรูป + ตัวหนังสือซ้อนข้างใน)
    if b:IsA("TextButton") and string.find(b.Text, "%S") then return b.Text end
    local best
    for i, d in ipairs(b:GetDescendants()) do
        if i > 60 then break end
        if d:IsA("TextLabel") and string.find(d.Text, "%S") then best = best and (best .. " " .. d.Text) or d.Text; if #best > 40 then break end end
    end
    return best or b.Name
end
function ACT.press(kind, text, where)
    if #ACT.list >= 600 then return end
    local root = myRoot()
    text = cut(string.gsub(text, "%s+", " "), 80)
    local a = { at = os.clock() - REC.t0, kind = kind, text = text, where = where, pos = root and root.Position, changes = {}, looks = 0 }
    ACT.list[#ACT.list + 1] = a
    local last = ACT.last
    ACT.last = a
    -- เก็บค่าก่อนปุ่มนี้มีผล: ที่เปลี่ยนไปแล้วเป็นของปุ่มก่อนหน้า (หรือเปลี่ยนเอง) ไม่ใช่ของปุ่มนี้
    task.spawn(ACT.check, last and a.at - last.at < 5 and last or nil, a.at - 0.01)
end
local function buttonAt(x, y) -- ปุ่มบนสุดตรงจุดที่กด
    local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
    if not pg then return end
    for _, dy in ipairs({ 0, ACT.inset, -ACT.inset }) do -- แถบบนของ Roblox เลื่อนแกน Y ได้ ลองทั้งสามแบบ แล้วเช็กว่าจุดอยู่ในปุ่มจริง
        local ok, list = pcall(function() return pg:GetGuiObjectsAtPosition(x, y + dy) end)
        for _, g in ipairs(ok and type(list) == "table" and list or {}) do
            if g:IsA("GuiButton") then
                local p, s = g.AbsolutePosition, g.AbsoluteSize
                if x >= p.X - 1 and x <= p.X + s.X + 1 and y >= p.Y - 1 and y <= p.Y + s.Y + 1 then return g end
            end
        end
    end
end
local function sliced() -- แบ่งเวลาของตัวเอง ใช้น้อยกว่าตอนดัมป์ เพราะผู้เล่นกำลังเล่นอยู่
    if os.clock() - ACT.slice > 0.004 then task.wait(); ACT.slice = os.clock() end
end
-- ค่าทุกตัวเก็บเป็น "ชื่อเต็ม -> ค่า" คั่นชั้นด้วย \1 (ชื่อของมีจุดอยู่ข้างในได้)
local function parentOf(name) return string.match(name, "^(.*)\1[^\1]*$") end
local function lastOf(name) return string.match(name, "[^\1]*$") end
local function quoted(v) return (string.gsub(string.format("%q", v), "\\\n", "\\n")) end -- ขึ้นบรรทัดใหม่ในข้อความ = \n อยู่บรรทัดเดียว
local function brief(t, depth) -- ของหนึ่งชิ้นเป็นข้อความบรรทัดเดียว (ยาวเกิน 300 = nil)
    local parts, size = {}, 0
    for k, v in next, t do
        local ty, text = type(v), nil
        if ty == "table" then
            text = depth > 0 and brief(v, depth - 1) or nil
            if not text then return nil end
        elseif ty == "string" then text = quoted(v)
        elseif ty == "number" or ty == "boolean" then text = tostring(v) end
        if text then
            text = (type(k) == "string" and k or "[" .. tostring(k) .. "]") .. " = " .. text
            size = size + #text + 2
            if size > 300 then return nil end
            parts[#parts + 1] = text
        end
    end
    table.sort(parts)
    return "{ " .. table.concat(parts, ", ") .. " }"
end
local function flatten(root, label, out, done, left) -- ไล่ชั้นตื้นก่อน: เงินอยู่ชั้นบน ของในกระเป๋าเยอะแค่ไหนก็ไม่หลุด
    local queue, at = { { root, label, 5 } }, 1
    while queue[at] do
        local t, name, depth = queue[at][1], queue[at][2], queue[at][3]
        queue[at] = false
        at = at + 1
        local copy, count, full = {}, {}, true
        for k, v in next, t do copy[k] = v end -- เกมแก้ตารางระหว่างที่เราพักเฟรมได้ เลยก๊อปก่อน
        for k, v in next, copy do
            left.n = left.n - 1
            if left.n <= 0 then full = false; break end
            local ty = type(v)
            if ty == "number" or ty == "string" or ty == "boolean" or ty == "table" then
                -- รายการเรียงลำดับ: ลบชิ้นหนึ่งแล้วเลขข้างหลังเลื่อนหมด เลยเรียกชิ้นด้วยเนื้อหาแทนเลข
                local body = type(k) == "number" and (ty == "table" and brief(v, 3) or ty == "string" and quoted((cut(v, 200)))) or nil
                if body then
                    count[body] = (count[body] or 0) + 1
                    out[name .. "\1" .. body .. "#" .. count[body]] = v
                else
                    local key = name .. "\1" .. tostring(k)
                    out[key] = v
                    if ty == "table" and depth > 0 then queue[#queue + 1] = { v, key, depth - 1 } end
                end
            end
            sliced()
        end
        if full then done[name] = true end -- อ่านครบทั้งตาราง: ชื่อไหนไม่มี = ไม่มีจริง ไม่ใช่อ่านไม่ถึง
        if left.n <= 0 then return end
    end
end
function ACT.read() -- ค่าทั้งหมดที่เฝ้าดู: ข้อมูลของเรา + ค่าบนตัวผู้เล่น + ตัวหนังสือบนจอ
    local now = { v = {}, done = {} }
    ACT.slice = os.clock()
    for i, m in ipairs(JOB.mine or {}) do
        pcall(function() flatten(m.get(), i == 1 and "ข้อมูลเรา" or "ข้อมูลเรา" .. i, now.v, now.done, { n = 40000 }) end)
    end
    for _, v in ipairs(ACT.values) do pcall(function() now.v[v.name] = v.inst.Value end); sliced() end
    for _, inst in ipairs(ACT.owners) do
        pcall(function() for k, v in pairs(inst:GetAttributes()) do now.v[path(inst) .. " {" .. k .. "}"] = (type(v) == "string" or type(v) == "number") and v or tostring(v) end end)
        sliced()
    end
    for i = 1, #ACT.labels do
        local label = ACT.labels[i]
        pcall(function() now.v[label] = label.Text end)
        sliced()
    end
    return now
end
local function amount(v, onScreen) -- ตัวเลขในค่า (บนจอ: "1,200 gems" = 1200)
    if type(v) == "number" then return v end
    if type(v) ~= "string" or #v > 40 then return nil end
    return tonumber(onScreen and string.match((string.gsub(v, ",", "")), "%-?%d+%.?%d*") or v)
end
-- เปลี่ยนเองเป็นประจำอยู่แล้ว (นาฬิกา / ตัวนับ) = ไม่ใช่ผลของปุ่ม • ยกเว้นเปลี่ยนสวนทางหรือเยอะกว่าปกติหลายเท่า
local function usual(key, gap, action, times)
    local e = ACT.noise[key]
    if not action then
        if not e then e = { n = 0, low = 0, high = 0 }; ACT.noise[key] = e end
        e.n = e.n + 1
        if gap then e.low, e.high = math.min(e.low, gap), math.max(e.high, gap) end
    end
    if not e or e.n < 3 then return false end
    if action and gap then
        if gap < 0 and e.low == 0 or gap > 0 and e.high == 0 or math.abs(gap) > (times or 3) * math.max(-e.low, e.high) then return false end
    end
    return true, e
end
function ACT.compare(action, at)
    at = at or os.clock() - REC.t0
    local before, now = ACT.base, ACT.read()
    if ACT.over then return end
    ACT.base = now
    if not before then return end
    local kept, lost, got = {}, {}, {}
    local function add(rank, key, c) c.rank, c.name = rank, key; kept[#kept + 1] = c end
    local function value(key, old, new)
        local isLabel = typeof(key) == "Instance"
        if isLabel and (string.find(new, "%d:%d%d") or string.find(new, "%d%s?s%f[%A]") or string.find(new, "%d%s?วิ")) then return end -- นับถอยหลังบนจอ
        local a, b = amount(old, isLabel), amount(new, isLabel)
        local gap = a and b and b - a or nil
        local money = false
        if not isLabel and type(gap) == "number" then for w in pairs(EX.words(lastOf(key))) do if MONEY[w] then money = true end end end
        local hide, e = usual(key, gap, action)
        if hide and not (action and money) then return end
        local note = hide and (" • ปกติเปลี่ยนเองอยู่แล้ว (%+.10g ถึง %+.10g ต่อรอบ)"):format(e.low, e.high) or nil
        add(isLabel and (gap and 6 or 7) or gap and 1 or 5, isLabel and path(key) or key, { label = isLabel, old = old, new = new, gap = gap, note = note })
    end
    for key, v in pairs(now.v) do
        local old = before.v[key]
        if old ~= v and not (type(old) == "table" and type(v) == "table") then
            if typeof(key) == "Instance" then
                if old ~= nil then value(key, old, v) end
            else
                local up = parentOf(key)
                if old ~= nil or not up or before.done[up] then
                    if old == nil and up and (type(v) == "table" or string.find(lastOf(key), '^"')) then got[#got + 1] = { key = key, up = up, v = v } else value(key, old, v) end
                end
            end
        end
        sliced()
    end
    for key, v in pairs(before.v) do
        if now.v[key] == nil and typeof(key) ~= "Instance" then
            local up = parentOf(key)
            if not up or now.done[up] then
                if up and (type(v) == "table" or string.find(lastOf(key), '^"')) then lost[#lost + 1] = { key = key, up = up, v = v } else value(key, v, nil) end
            end
        end
        sliced()
    end
    -- ของเพิ่ม / หายทั้งชิ้น = บรรทัดเดียว
    local function describe(e)
        local last = lastOf(e.key)
        local body = string.match(last, "^([{\"].*)#%d+$")
        if body then e.name, e.body = e.up, body; return end
        e.name = e.key
        if type(e.v) == "table" then
            local ok, text = pcall(function() return brief(e.v, 3) or (string.gsub(EX.text(e.v, 2, {}, "", { short = true, limit = 200, left = 1200 }), "%s+", " ")) end)
            e.body = ok and text or "{ … }"
        else e.body = tostring(e.v) end
    end
    local bones = {}
    local function bone(e) return e.up .. "\1" .. (string.gsub(e.body, "%-?%d[%d%.]*", "0")) end -- เหมือนกันหมดต่างแค่ตัวเลข = ชิ้นเดิมที่ค่าเปลี่ยน (เลเวลอัป / เวลาบัฟ)
    for _, e in ipairs(lost) do
        describe(e)
        if e.name == e.up then local b = bone(e); bones[b] = bones[b] or {}; table.insert(bones[b], e) end
        sliced()
    end
    for _, e in ipairs(got) do
        describe(e)
        local b = e.name == e.up and bone(e)
        local was = b and bones[b] and table.remove(bones[b], 1)
        if was then
            was.paired, e.paired = true, true
            if not usual(b, nil, action) then add(4, e.name, { from = was.body, body = e.body }) end
        end
        sliced()
    end
    local function items(list, rank, sign, mark) -- เกมที่ของดรอปเองตลอด: ตอนไม่ได้กดไม่จด ตอนกดยังบอก แต่หมายเหตุไว้ถ้าได้เท่าที่ได้เองอยู่แล้ว
        local n, flow = {}, {}
        for _, e in ipairs(list) do if not e.paired then n[e.up] = (n[e.up] or 0) + 1 end end
        for up, count in pairs(n) do flow[up] = usual(up .. mark, count, action, 1.5) end
        for _, e in ipairs(list) do
            if not e.paired and (action or not flow[e.up]) then add(rank, e.name, { body = e.body, sign = sign, note = flow[e.up] and " • ปกติเปลี่ยนเองอยู่แล้ว" or nil }) end
            sliced()
        end
    end
    items(got, 2, "ได้มา", "\1+")
    items(lost, 3, "หายไป", "\1-")
    for _, c in ipairs(kept) do local _, deep = string.gsub(c.name, "\1", ""); c.deep = deep end
    table.sort(kept, function(a, b)
        if a.rank ~= b.rank then return a.rank < b.rank end
        if a.deep ~= b.deep then return a.deep < b.deep end
        if a.name ~= b.name then return a.name < b.name end
        return tostring(a.body or a.old) < tostring(b.body or b.old)
    end)
    local target = action
    if not target and #kept > 0 and #ACT.list < 600 then
        local root = myRoot()
        target = { at = at, kind = "เปลี่ยนเอง", text = "ไม่ได้กดอะไร", pos = root and root.Position, changes = {} }
        ACT.list[#ACT.list + 1] = target
    end
    for _, c in ipairs(kept) do
        c.short = lastOf(c.name)
        if tonumber(c.short) and parentOf(c.name) then c.short = lastOf(parentOf(c.name)) .. "." .. c.short end -- stats.2
        c.name = (string.gsub(c.name, "\1", "."))
        if #target.changes < 400 then target.changes[#target.changes + 1] = c else target.more = (target.more or 0) + 1 end
    end
end
function ACT.check(action, at) -- เทียบหนึ่งรอบ ไม่ให้ซ้อนกัน
    if ACT.busy then return false end
    ACT.busy = true
    pcall(ACT.compare, action, at)
    ACT.busy = false
    return true
end
function ACT.start()
    ACT.list, ACT.noise, ACT.values, ACT.owners, ACT.labels = {}, {}, {}, { LocalPlayer }, {}
    ACT.last, ACT.base, ACT.slice, ACT.inset, ACT.busy, ACT.over = nil, nil, os.clock(), 36, false, false
    pcall(function() local a = game:GetService("GuiService"):GetGuiInset(); if a.Y > 0 then ACT.inset = a.Y end end)
    local function keep(signal, fn) pcall(function() REC.conns[#REC.conns + 1] = signal:Connect(fn) end) end -- REC.finish ถอดให้หมด
    keep(UserInput.InputBegan, function(input)
        if not REC.recording then return end
        local kind = input.UserInputType
        if kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Touch then
            local x, y = input.Position.X, input.Position.Y
            if UI.gui then -- กดในหน้าต่างเราเอง ไม่นับ
                local p, s = UI.win.AbsolutePosition, UI.win.AbsoluteSize
                if x >= p.X and x <= p.X + s.X and y >= p.Y and y <= p.Y + s.Y then return end
            end
            local b = buttonAt(x, y)
            if b then ACT.press("กดปุ่ม", faceOf(b), path(b)); return end
            pcall(function()
                local at = LocalPlayer:GetMouse().Target
                for _ = 1, 5 do
                    if not at or at == workspace then return end
                    if at:FindFirstChildOfClass("ClickDetector") then ACT.press("คลิกของในแมพ", at.Name, path(at)); return end
                    at = at.Parent
                end
            end)
        elseif kind == Enum.UserInputType.Keyboard and not SKIP_KEY[input.KeyCode.Name] then
            local ok, typing = pcall(function() return UserInput:GetFocusedTextBox() end)
            if not (ok and typing) then ACT.press("กดคีย์", input.KeyCode.Name, nil) end
        end
    end)
    pcall(function()
        keep(game:GetService("ProximityPromptService").PromptTriggered, function(prompt, who)
            if REC.recording and (who == nil or who == LocalPlayer) then
                ACT.press("กดปุ่มในแมพ", prompt.ActionText .. (prompt.ObjectText ~= "" and (" / " .. prompt.ObjectText) or ""), path(prompt))
            end
        end)
    end)
    task.spawn(function() -- เก็บค่าตั้งต้น แล้วเทียบหลังกดปุ่มแต่ละครั้ง
        pcall(function()
            local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
            local function label(d) if #ACT.labels < 4000 and (d.ClassName == "TextLabel" or d.ClassName == "TextButton") then ACT.labels[#ACT.labels + 1] = d end end
            for _, c in ipairs(LocalPlayer:GetChildren()) do
                if c ~= pg and c.ClassName ~= "PlayerScripts" and c.ClassName ~= "Backpack" then
                    ACT.owners[#ACT.owners + 1] = c
                    for _, d in ipairs(c:GetDescendants()) do
                        if #ACT.values < 1500 and d:IsA("ValueBase") then ACT.values[#ACT.values + 1] = { inst = d, name = path(d) } end
                        sliced()
                    end
                end
            end
            if pg then
                keep(pg.DescendantAdded, label)
                for _, d in ipairs(pg:GetDescendants()) do label(d); sliced() end
            end
        end)
        ACT.check(nil)
        local idle = os.clock()
        while REC.recording do
            local a = ACT.last
            local since = a and os.clock() - REC.t0 - a.at or math.huge
            if a and a.looks < 2 then -- ดูผลสองรอบ: ทันที กับหลังเซิร์ฟตอบช้า / รอท่าสุ่มจบ
                if since >= (a.looks == 0 and 1.2 or 3.5) and ACT.check(a) then a.looks = a.looks + 1; idle = os.clock() end
            elseif os.clock() - idle >= 5 then
                ACT.check(nil)
                idle = os.clock()
            end
            task.wait(0.2)
        end
    end)
end
function ACT.finish() -- เรียกก่อนหยุดจับ: เก็บผลของปุ่มสุดท้าย
    local limit = os.clock() + 2
    while ACT.busy and os.clock() < limit do task.wait() end
    local a = ACT.last
    if a and a.looks < 2 and ACT.base and not UI.closed then a.looks = 2; ACT.check(a) end
    ACT.over, ACT.base, ACT.noise, ACT.labels, ACT.values, ACT.owners = true, nil, {}, {}, {}, {}
end
function ACT.text()
    local lines = { "==== กดปุ่มไหน -> ส่งคำสั่งอะไร -> ค่าอะไรเปลี่ยน", "จับคู่จากเวลา: คำสั่งที่ออกหลังกดปุ่มไม่เกิน 6 วินาที (ก่อนกดปุ่มถัดไป) • รายละเอียดคำสั่งทั้งหมดอยู่ใน 12_remote_trace.txt" }
    for i, m in ipairs(JOB.mine or {}) do lines[#lines + 1] = (i == 1 and "ข้อมูลเรา" or "ข้อมูลเรา" .. i) .. " = " .. m.label end
    lines[#lines + 1] = "ค่าที่เฝ้าดู: " .. (#(JOB.mine or {}) > 0 and "ข้อมูลเรา + " or "") .. "ค่าบนตัวผู้เล่น + ตัวหนังสือบนจอ" .. (#(JOB.mine or {}) == 0 and " (หาตารางข้อมูลของเราไม่เจอ)" or "")
    lines[#lines + 1] = ""
    if #ACT.list == 0 then lines[#lines + 1] = "ไม่มีการกดปุ่มระหว่างที่จับ"; return table.concat(lines, "\n"), 0 end
    table.sort(ACT.list, function(a, b) return a.at < b.at end)
    -- คำสั่งที่ยิงเองตลอด (ส่งตำแหน่ง / ปิง) ไม่ใช่ผลของปุ่ม
    local function owner(at)
        local hit
        for _, a in ipairs(ACT.list) do if a.kind ~= "เปลี่ยนเอง" then if a.at <= at + 0.05 then hit = a else break end end end
        return hit and at - hit.at <= 6 and hit or nil
    end
    local auto, autoNames = {}, {}
    for _, st in pairs(REC.stat) do
        if #st.ats >= 8 then
            local alone = 0
            for _, at in ipairs(st.ats) do local a = owner(at); if not a or at - a.at > 2.5 then alone = alone + 1 end end
            if alone / #st.ats > 0.4 then auto[st.path] = true; autoNames[#autoNames + 1] = st.path end
        end
        breathe()
    end
    for _, r in ipairs(REC.rows) do
        if not auto[r.path] then
            for i, at in ipairs(r.ats) do
                local a = owner(at)
                if a then a.rows = a.rows or {}; table.insert(a.rows, { r = r, late = at - a.at, again = i > 1 }) end
            end
        end
        breathe()
    end
    lines[#lines + 1] = "==== สรุป: ปุ่ม -> คำสั่ง"
    local done, pairsFound = {}, 0
    for _, a in ipairs(ACT.list) do
        for _, e in ipairs(a.rows or {}) do
            if e.r.dir == "ส่ง" and e.r.by ~= "สคริปต์ที่เรารัน" then
                local key = a.kind .. a.text .. (a.where or "") .. e.r.path .. e.r.method
                if not done[key] then
                    done[key] = true
                    pairsFound = pairsFound + 1
                    lines[#lines + 1] = ("%s %q%s\n    -> %s:%s(%s)"):format(a.kind, a.text, a.where and ("  " .. a.where) or "", e.r.path, e.r.method, (cut(e.r.text, 400)))
                    local sum, result, gain, loss, changed = {}, {}, 0, 0, 0 -- ผลรวมของสองรอบที่ดู ไม่นับที่เปลี่ยนเองอยู่แล้ว
                    for _, c in ipairs(a.changes) do
                        if c.note or c.label then
                        elseif c.sign then if c.sign == "ได้มา" then gain = gain + 1 else loss = loss + 1 end
                        elseif c.from then changed = changed + 1
                        elseif c.gap then
                            if not sum[c.name] and #result < 4 then result[#result + 1] = c end
                            sum[c.name] = (sum[c.name] or 0) + c.gap
                        end
                    end
                    for i, c in ipairs(result) do result[i] = ("%s %+.10g"):format(c.short, sum[c.name]) end
                    if gain > 0 then result[#result + 1] = "ได้มา " .. gain .. " ชิ้น" end
                    if loss > 0 then result[#result + 1] = "หายไป " .. loss .. " ชิ้น" end
                    if changed > 0 then result[#result + 1] = "ค่าในของเปลี่ยน " .. changed .. " ชิ้น" end
                    if #result > 0 then lines[#lines + 1] = "    ผล: " .. table.concat(result, " • ") end
                end
                break
            end
        end
    end
    if pairsFound == 0 then lines[#lines + 1] = "(ไม่มีปุ่มไหนส่งคำสั่งระหว่างที่จับ)" end
    if #autoNames > 0 then table.sort(autoNames); lines[#lines + 1] = "ยิงเองตลอด ไม่เกี่ยวกับปุ่ม: " .. table.concat(autoNames, ", ") end
    lines[#lines + 1] = ""
    lines[#lines + 1] = "==== เรียงตามเวลา"
    local function show(v) if v == nil then return "ไม่มี" elseif type(v) == "table" then return "{…}" end return type(v) == "string" and quoted((cut(v, 120))) or tostring(v) end
    for _, a in ipairs(ACT.list) do
        lines[#lines + 1] = ("+%.1fs %s %s%s%s"):format(a.at, a.kind, a.kind == "เปลี่ยนเอง" and "(ไม่ได้กดอะไร)" or string.format("%q", a.text), a.where and ("  " .. a.where) or "", a.pos and ("  ยืนที่ " .. spot(a.pos)) or "")
        for i, e in ipairs(a.rows or {}) do
            if i > 12 then lines[#lines + 1] = "    … อีก " .. (#a.rows - 12) .. " คำสั่ง"; break end
            lines[#lines + 1] = ("    %s +%.2fs %s:%s  %s%s"):format(e.r.dir, e.late, e.r.path, e.r.method, (cut(e.r.text, 400)), e.r.by == "สคริปต์ที่เรารัน" and "  (จากสคริปต์ที่เรารัน)" or "")
            if e.r.reply and not e.again then lines[#lines + 1] = "      <- เซิร์ฟตอบ: " .. (cut(e.r.reply, 600)) end
        end
        for i, c in ipairs(a.changes) do
            if i > 40 then lines[#lines + 1] = "    … อีก " .. (#a.changes - 40 + (a.more or 0)) .. " ค่า"; break end
            if c.body then
                lines[#lines + 1] = ("    %s %s: %s%s"):format(c.sign or "ค่าเปลี่ยน", c.name, (c.from and (c.from .. " -> ") or "") .. (cut(c.body, 600)), c.note or "")
            else
                local gap = c.gap and not c.label and (" (%+.10g)"):format(c.gap) or ""
                lines[#lines + 1] = ("    %s %s: %s -> %s%s%s"):format(c.label and "บนจอ" or "ค่าเปลี่ยน", c.name, show(c.old), show(c.new), gap, c.note or "")
            end
        end
        breathe()
    end
    return table.concat(lines, "\n"), pairsFound
end

---------------------------------------------------------------- ส่วนเสริมพัง = ข้ามเฉพาะส่วนนั้น ไม่ล้มทั้งดัมป์ (จดไว้ในสรุป)
function EX.try(name, fn)
    local ok, err = xpcall(fn, function(e) return e == STOP and STOP or tostring(e) .. "\n" .. debug.traceback() end)
    if ok then return true end
    if err == STOP then error(STOP, 0) end
    JOB.broken = JOB.broken or {}
    JOB.broken[#JOB.broken + 1] = name .. ": " .. err
    log(name .. " พัง (ข้ามไป ส่วนอื่นทำต่อ): " .. err)
    return false
end

---------------------------------------------------------------- 00_summary: สรุปหน้าเดียว ระบบไหนอยู่ไฟล์ไหนบรรทัดไหน
local SYSTEMS = {
    { "สุ่ม / กาชา", "summon banner gacha pity roll reroll spin hatch egg crate lucky odds" },
    { "แบทเทิลพาส / อีเวนต์ / ซีซั่น", "battlepass season event festival xmas christmas pixelmas halloween easter anniversary" },
    { "บอส / เรด", "boss raid rush worldboss" },
    { "ประมูล / แลกเปลี่ยน / ส่งของ", "auction trade market exchange bid listing gift stall" },
    { "ร้านค้า / ซื้อของ", "shop store buy purchase product merchant gamepass pass price sell robux" },
    { "ตีบวก / คราฟต์ / อัปเกรด", "forge craft reforge enchant upgrade enhance refine merge smelt ore trait fuse smith" },
    { "ของสวมใส่ / เกียร์", "gear equip equipped armor weapon relic artifact accessory rune loadout trinket" },
    { "แพท", "pet companion" },
    { "PvP / อันดับ", "arena pvp duel rank leaderboard" },
    { "กิลด์ / เพื่อน", "guild clan friend party" },
    { "เควส / ความสำเร็จ", "quest mission achievement objective milestone badge medal" },
    { "รายวัน / ของฟรี / โค้ด", "daily reward claim code redeem login free chest playtime afk offline idle streak wheel" },
    { "เกิดใหม่ / สเตตัส", "rebirth prestige ascend evolve evolution awaken awakening stat training train power" },
    { "ด่าน / สตอรี่ / หอคอย", "stage story wave dungeon tower chapter level challenge endless infinite floor" },
    { "ต่อสู้ / สกิล", "battle combat fight damage attack skill ability hit hitbox cast move buff heal weapon dodge enemy enemies mob" },
    { "ทีม / ตัวละคร", "team unit hero roster character squad stand card star" },
    { "วาร์ป / โซน", "teleport zone portal travel world gate map area warp" },
    { "ข้อมูลผู้เล่น / กระเป๋า", "data profile save inventory backpack currency state replica item potion" },
    { "ตั้งค่า / หน้าจอ", "setting settings menu hud loading tutorial notification" },
}
for _, s in ipairs(SYSTEMS) do s.words = set(s[2]) end
local function systemOf(name) -- ดูจากชื่อท้ายสุดก่อน แล้วค่อยดูชื่อโฟลเดอร์
    local parts = {}
    name = string.gsub(string.gsub(name, "RemoteEvent$", ""), "Event$", "") -- ชื่อชนิดของ Remote ไม่ใช่ระบบอีเวนต์
    for p in string.gmatch(name, "[^.]+") do table.insert(parts, 1, p) end
    for i = 1, math.min(3, #parts) do
        local w = EX.words(parts[i])
        for n, s in ipairs(SYSTEMS) do for word in pairs(w) do if s.words[word] then return n end end end
    end
    return nil
end
-- info: remotes {path, kind}, data {path, where, size}, code {path, where, size, on}, menus {path}, head {บรรทัดบนสุด}, files {name, note}
function EX.summary(info)
    local lines = {}
    for _, l in ipairs(info.head) do lines[#lines + 1] = l end
    local boxes, rest = {}, { remotes = {}, data = {}, code = {}, menus = {} }
    for i in ipairs(SYSTEMS) do boxes[i] = { remotes = {}, data = {}, code = {}, menus = {} } end
    for _, kind in ipairs({ "remotes", "data", "code", "menus" }) do
        for _, e in ipairs(info[kind]) do
            local n = systemOf(e.path)
            table.insert(n and boxes[n][kind] or rest[kind], e)
            breathe()
        end
    end
    local LIMIT, NAME = { remotes = 24, data = 10, code = 12, menus = 8 }, { remotes = "คำสั่ง", data = "ข้อมูล", code = "โค้ด", menus = "เมนู" }
    local function short(p) return (string.gsub(string.gsub(p, "^ReplicatedStorage%.", "RS."), "^Players%.[^.]+%.", "")) end
    local function write(title, b)
        if #b.remotes + #b.data + #b.code + #b.menus == 0 then return end
        lines[#lines + 1] = ""
        lines[#lines + 1] = "[" .. title .. "]"
        for _, kind in ipairs({ "remotes", "data", "code", "menus" }) do
            local list = b[kind]
            if #list > 0 then
                if kind == "data" or kind == "code" then table.sort(list, function(x, y) if x.size ~= y.size then return x.size > y.size end return x.path < y.path end) end
                local parts = {}
                for i, e in ipairs(list) do
                    if i > LIMIT[kind] then parts[#parts + 1] = "+อีก " .. (#list - LIMIT[kind]); break end
                    parts[#parts + 1] = short(e.path) .. (e.kind and (" [" .. e.kind .. "]") or "") .. (e.where and (" (" .. e.where .. (e.size and (", " .. math.max(1, math.floor(e.size / 1024)) .. " KB") or "") .. ")") or "")
                end
                local glue = (kind == "remotes" or kind == "menus") and ", " or "\n    "
                lines[#lines + 1] = "  " .. NAME[kind] .. ": " .. (glue == ", " and table.concat(parts, glue) or ("\n    " .. table.concat(parts, glue)))
            end
        end
    end
    lines[#lines + 1] = ""
    lines[#lines + 1] = "==== ระบบในเกม (RS = ReplicatedStorage • วงเล็บ = ไฟล์:บรรทัด)"
    for i, s in ipairs(SYSTEMS) do write(s[1], boxes[i]) end
    write("อื่นๆ", rest)
    lines[#lines + 1] = ""
    lines[#lines + 1] = "==== ไฟล์ทั้งหมด"
    for _, f in ipairs(info.files) do lines[#lines + 1] = f end
    return table.concat(lines, "\n")
end

---------------------------------------------------------------- 00_functions: เกมนี้ทำฟังก์ชันอะไรได้บ้าง (ใช้คำสั่งไหน ส่งค่าอะไร ไปตรงไหน ขาดอะไร)
local ABLE = {}
local SEND = set("FireServer InvokeServer Request Fire Invoke Send Call SendToServer CallServer FireAsync InvokeAsync RequestServer")
local GETTER = set("remote event request function net network network signal bridge channel invoke child get")
-- ชื่อที่โค้ดเกมใช้เรียก Remote: ชื่อเต็ม + ชื่อที่ตัดท้าย (Forge_RF -> Forge)
function ABLE.wires(remotes)
    local wire = {}
    local function add(name, p)
        if #name < 2 then return end
        wire[name] = wire[name] or {}
        if not table.find(wire[name], p) then table.insert(wire[name], p) end
    end
    for _, r in ipairs(remotes) do
        local name = string.match(r.path, "[^.]*$")
        add(name, r.path)
        for _, tail in ipairs({ "_RF$", "_RE$", "_URE$", "RemoteEvent$", "RemoteFunction$", "Remote$", "Event$" }) do
            local short, n = string.gsub(name, tail, "")
            if n > 0 and #short >= 3 then add(short, r.path) end
        end
    end
    return wire
end
local function tidy(s) -- ค่าที่ส่ง ให้เหลือบรรทัดเดียว
    s = string.gsub(s, "%-%-[^\n]*", "")
    s = string.gsub(string.gsub(s, "%s+", " "), "^%( ?(.-) ?%)$", "%1")
    s = string.gsub(s, ",? ?function ?%(.*$", "") -- ฟังก์ชันรับผลที่ต่อท้าย ไม่ใช่ค่าที่ส่ง
    local short, was = cut(s, 180)
    return short .. (was and " …" or "")
end
local function splitArgs(s) -- "a, { b, c }" -> { "a", "{ b, c }" }
    local out, deep, from, quote = {}, 0, 1, nil
    local i = 1
    while i <= #s do
        local c = string.sub(s, i, i)
        if quote then
            if c == "\\" then i = i + 1 elseif c == quote then quote = nil end
        elseif c == '"' or c == "'" or c == "`" then quote = c
        elseif c == "(" or c == "{" or c == "[" then deep = deep + 1
        elseif c == ")" or c == "}" or c == "]" then deep = deep - 1
        elseif c == "," and deep == 0 then out[#out + 1] = string.match(string.sub(s, from, i - 1), "^%s*(.-)%s*$"); from = i + 1 end
        i = i + 1
    end
    out[#out + 1] = string.match(string.sub(s, from), "^%s*(.-)%s*$")
    return out
end
local function fill(template, params, args) -- แทนชื่อพารามิเตอร์ด้วยค่าที่คนเรียกใส่มา
    if template == "..." then return args end
    local given, at = splitArgs(args), {}
    for i, p in ipairs(params) do at[p] = given[i] or "nil" end
    return (cut(string.gsub(template, "[%a_][%w_]*", at), 180))
end
local function argsAt(code, at) -- at = ตำแหน่งวงเล็บเปิด
    local piece = string.sub(code, at, at + 1600)
    return tidy(string.match(piece, "^%b()") or (string.match(piece, "^[^\n]*") .. " …"))
end
-- เก็บตัวอย่างการส่งจากโค้ดหนึ่งไฟล์ • calls[ทางไปRemote] = { list, seen }
-- late = การเรียก Module.Func({…}) ที่อาจเป็นตัวส่งต่อของไฟล์อื่น (Merchant.Send -> Merchant_RF) ค่อยจับคู่ตอนจบ
function ABLE.learn(script, code, wire, calls, late)
    local forward = {}
    local function keep(paths, method, args, pos)
        for _, p in ipairs(paths) do
            local box = calls[p]
            if not box then box = { list = {}, seen = {} }; calls[p] = box end
            local key = method .. args
            if not box.seen[key] and #box.list < 60 then
                box.seen[key] = true
                table.insert(box.list, { method = method, args = args, script = script, pos = pos, known = string.find(args, '"', 1, true) ~= nil or string.find(args, "%f[%w]true%f[%W]") ~= nil or string.find(args, "%f[%w_]%d") ~= nil or args == "" })
            end
        end
    end
    -- ตัวแปรไหนคือ Remote ไหน: local u2 = NetRay:RegisterRequestEvent("Forge", …) / local Roll = Remotes.Roll / X:WaitForChild("Roll")
    local bound = {}
    local function bind(var, pos, paths) bound[var] = bound[var] or {}; table.insert(bound[var], { pos, paths }) end
    local function lineHead(pos) -- ข้อความตั้งแต่ต้นบรรทัดถึง pos
        local s = string.sub(code, math.max(1, pos - 300), pos - 1)
        return string.match(s, "[^\n]*$")
    end
    local function setter(head) return string.match(head, "^%s*local%s+([%w_]+)%s*=%s*(.*)$") end
    for pos, word, after in string.gmatch(code, '()"([%w_/]+)"()') do
        local paths = wire[word]
        if paths then
            local head = lineHead(pos)
            local fn, dot = string.match(head, "[:.]?([%a_][%w_]*)%($")
            if fn and SEND[fn] then -- Net:Fire("Roll", …) ชื่อคำสั่งเป็นค่าแรก
                local rest = string.match(string.sub(code, after, after + 1600), "^%s*,?%s*(.*)$")
                local inner = string.match("(" .. (rest or ""), "^%b()")
                keep(paths, fn, tidy(inner or "…"), pos)
            elseif fn then
                local var, value = setter(head)
                if not var then var, value = string.match(head, "^%s*([%w_]+)%s*=%s*(.*)$") end
                if var then
                    local fine = false
                    for w in pairs(EX.words(value)) do if GETTER[w] then fine = true; break end end
                    if fine then bind(var, pos, paths) end
                end
            end
        end
        breathe()
    end
    for pos, var, value in string.gmatch(code, "()local ([%w_]+) = ([%w_%.]+%.[%w_]+)") do
        local paths = wire[string.match(value, "[%w_]+$")]
        if paths then bind(var, pos, paths) end
        breathe()
    end
    local function owner(var, pos) -- ตัวแปรชื่อซ้ำกันได้: เอาตัวที่ตั้งค่าใกล้สุดก่อนหน้า
        local best
        for _, b in ipairs(bound[var] or {}) do if b[1] < pos then best = b[2] end end
        return best or bound[var] and #bound[var] == 1 and bound[var][1][2] or nil -- บางไฟล์ตั้งค่าทีหลังฟังก์ชันที่ใช้
    end
    local function inside(pos, args) -- ค่าที่ส่งมาจากพารามิเตอร์ของฟังก์ชันที่ครอบอยู่ไหม: คืนชื่อฟังก์ชัน + พารามิเตอร์
        local before = string.sub(code, math.max(1, pos - 1500), pos - 1)
        local found, names
        if args == "" then return end
        for fn, params in string.gmatch(before, "function ([%w_%.:]+)(%b())") do -- เอาตัวใกล้สุดที่ใช้ค่านี้จริง (อาจมีฟังก์ชันย่อยคั่นอยู่)
            local list, used = {}, false
            for _, one in ipairs(splitArgs(string.sub(params, 2, -2))) do
                local name = string.match(one, "^[%w_]+") or string.match(one, "^%.%.%.")
                if name then
                    list[#list + 1] = name
                    if name == "..." and args == "..." or name ~= "..." and string.find(args, "%f[%w_]" .. name .. "%f[^%w_]") then used = true end
                end
            end
            if used then found, names = fn, list end
        end
        return found, names
    end
    local function callers(fn, use) -- ใครเรียกฟังก์ชันนี้ในไฟล์เดียวกัน พร้อมค่าที่รู้
        for pos, at in string.gmatch(code, "()%f[%w_]" .. string.gsub(fn, "%.", "%%.") .. "()%(") do
            if not string.find(lineHead(pos), "function%s*$") then
                local args = argsAt(code, at)
                if string.find(args, '["{]') then use(args, pos) end
            end
            breathe()
        end
    end
    local function passes(paths, method, args, pos) -- function ask(p5) return u2:Request(p5) end = ตัวส่งต่อ
        if string.find(args, '[Aa]ction = "') then return end -- รู้อยู่แล้วว่าสั่งอะไร
        local fn, params = inside(pos, args)
        if fn then forward[fn] = { paths, method, args, params } end
    end
    for pos, method, at in string.gmatch(code, "():(%a+)()%(") do
        if SEND[method] then
            local head = lineHead(pos)
            local name = string.match(head, "([%w_%.]+)$")
            local paths
            if name then
                local last = string.match(name, "[%w_]+$")
                paths = string.find(name, ".", 1, true) and wire[last] or owner(name, pos)
            else
                local word = string.match(head, '"([%w_/]+)"[^"]*%)$') or string.match(head, '%["([%w_/]+)"%]$')
                paths = word and wire[word]
            end
            if paths then
                local args = argsAt(code, at)
                keep(paths, method, args, pos)
                passes(paths, method, args, pos)
            end
        end
        breathe()
    end
    for at, var, method in string.gmatch(code, "pcall()%(([%w_%.]+)%.(%a+Server)") do -- pcall(Roll.InvokeServer, Roll, "x10")
        local paths = SEND[method] and (string.find(var, ".", 1, true) and wire[string.match(var, "[%w_]+$")] or owner(var, at))
        if paths then
            local args = argsAt(code, at)
            args = string.match(args, "^[^,]*,[^,]*,%s*(.*)$") or ""
            keep(paths, method, args, at)
            passes(paths, method, args, at)
        end
        breathe()
    end
    local module = string.match(script, "[^.]*$")
    for fn, to in pairs(forward) do
        callers(fn, function(args, pos) keep(to[1], to[2], fill(to[3], to[4], args), pos) end)
        local short = string.match(fn, "[.:]([%w_]+)$")
        if short then late.to[module .. "." .. short] = to end
    end
    if late.n < 20000 then
        local function later(key, args, pos)
            local box = late.from[key]
            if not box then box = {}; late.from[key] = box end
            if #box < 40 then late.n = late.n + 1; box[#box + 1] = { script, args, pos } end
        end
        for pos, key, at in string.gmatch(code, "()%f[%w_](%u[%w_]*%.%a[%w_]*)()%(%s*[{\"]") do
            later(key, argsAt(code, at), pos)
            breathe()
        end
        for pos, key, name, one in string.gmatch(code, "()%f[%w_]((%u[%w_]*)%.%a[%w_]*)%(([%a_][%w_]*)%)") do -- ส่งต่อสองชั้น: ask(p) -> Forge.Send(p)
            local verb = string.match(key, "[%w_]+$")
            if SEND[verb] or verb == "Ask" or verb == "Do" then
                local fn, params = inside(pos, one)
                if fn then callers(fn, function(args, at) later(key, fill(one, params, args), at) end) end
            end
            breathe()
        end
    end
end
function ABLE.link(late, calls)
    for key, to in pairs(late.to) do
        for _, c in ipairs(late.from[key] or {}) do
            local args = fill(to[3], to[4], c[2])
            for _, p in ipairs(to[1]) do
                local box = calls[p]
                if box and #box.list < 60 and not box.seen[to[2] .. args] then
                    box.seen[to[2] .. args] = true
                    table.insert(box.list, { method = to[2], args = args, script = c[1], pos = c[3], known = true })
                end
            end
            breathe()
        end
    end
end

-- ชื่อ, คำในชื่อคำสั่ง, คำในข้อมูล, คำของจุดในแมพ, วิธีทำ • ลำดับสำคัญ: คำสั่งหนึ่งตัวลงได้หลายช่อง
local JOBS = {
    { "รับ-ส่งเควสเอง", "quest mission objective", "quest mission", "questboard quest mission", "รับเควส -> ทำตามเป้า -> ส่ง วนไปเรื่อยๆ" },
    { "สุ่ม / กาชาอัตโนมัติ", "summon roll reroll spin gacha hatch egg crate banner", "summon banner gacha spin egg crate rarity race", "summon banner egg hatch crate gacha", "สุ่มไปเรื่อยๆ หยุดเมื่อได้ระดับที่ตั้งไว้ หรือเงิน/ตั๋วหมด" },
    { "ใส่โค้ดให้เอง", "code redeem promo promocode", "code promocode", "", "ใส่โค้ดที่มีให้ครบ ครั้งเดียวต่อโค้ด" },
    { "รับของฟรี / รายวัน / จดหมาย", "claim daily mail collect offline afk achievement reward", "daily reward achievement mail battlepass", "reward daily mail", "เช็กเป็นระยะ มีของให้รับก็กดรับ" },
    { "ซื้อของในร้าน", "buy purchase shop store merchant", "shop store merchant price", "shop store merchant", "เลือกของที่อยากได้ ของเข้าร้านและเงินพอก็ซื้อ (ไม่แตะของที่ใช้ Robux)" },
    { "ขายของ", "sell", "sell", "sell", "กระเป๋าใกล้เต็มก็ขาย เว้นของที่ล็อกหรือระดับสูง" },
    { "ตีบวก / คราฟต์ / อัปเกรด", "upgrade forge craft enchant enhance refine smelt fuse merge evolve reforge", "upgrade forge recipe craft enchant evolve", "forge craft upgrade enchant blacksmith", "ของและเงินพอก็อัปให้จนสุดหรือถึงระดับที่ตั้ง" },
    { "ใส่ของดีสุดให้เอง", "equip loadout wear", "weapon armor gear accessory", "", "เทียบค่าของในกระเป๋า แล้วใส่ชิ้นที่แรงสุด" },
    { "ใช้สกิลเอง", "skill cast ability ultimate", "skill ability", "", "คูลดาวน์หมดก็กดใช้ตามลำดับที่ตั้ง" },
    { "อัปสเตตัส / สกิลทรี", "stat allocate unlock tree mastery talent", "stat tree mastery talent", "", "มีแต้มก็ลงให้ตามที่เลือก" },
    { "เกิดใหม่ (Rebirth)", "rebirth prestige ascend", "rebirth prestige", "rebirth prestige", "ครบเงื่อนไขก็กดเกิดใหม่ แล้วฟาร์มต่อ" },
    { "ลงดันเจี้ยน / ด่าน / หอคอย", "dungeon stage tower raid story floor endless rush sanctuary", "dungeon stage tower raid story", "dungeon tower raid stage", "เข้า -> เคลียร์ -> รับของ -> เข้าใหม่" },
    { "วาร์ป / เดินทางเอง", "teleport travel portal beacon world zone warp ferry", "zone world beacon portal region", "teleport portal beacon gate", "กดเลือกที่แล้วไปให้" },
    { "เก็บของดรอป / เปิดหีบ", "chest loot drop pickup orb", "chest loot drop", "chest crate", "เจอของตกหรือหีบก็ไปเก็บ" },
    { "แพท", "pet companion", "pet companion", "pet", "ใส่แพทตัวแรงสุด / อัปแพท" },
    { "ตลาด / ประมูล / เทรด", "market auction trade exchange listing stall", "market auction trade", "trade market auction", "เฝ้าของราคาถูก หรือวางขายให้ (กดยืนยันเองปลอดภัยกว่า)" },
    { "ปาร์ตี้ / กิลด์", "party guild clan", "guild party", "guild", "รับคำเชิญ / บริจาค / รับของกิลด์" },
    { "คืนชีพ / เกิดใหม่เมื่อตาย", "revive respawn landing", "revive", "spawn", "ตายแล้วเกิดเอง กลับไปทำต่อ" },
    { "พาหนะ / วิ่ง / หลบ", "mount sprint dodge dash ride", "mount vehicle", "", "ขึ้นพาหนะเวลาเดินทาง หลบตอนโดนโจมตี" },
}
JOBS[1][6] = "chest"
JOBS[5][6] = "product pass gamepass robux gift" -- ซื้อด้วย Robux: ไม่เอา
assert(JOBS[5][1] == "ซื้อของในร้าน")
for _, j in ipairs(JOBS) do j.no = set(j[6] or ""); j.cmd, j.data, j.place = set(j[2]), set(j[3]), set(j[4]) end
local HIT = set("attack hit damage swing combat punch slash melee click tap weapon shoot")
local HITNO = set("drop take equip unlock buy sell pickup")
local ECHO = set("fx toast sound notify notice") -- เซิร์ฟส่งมาให้เราดูเฉยๆ ไม่ใช่คำสั่ง
local STAFF = set("admin tester debug dev cmdr") -- ของทีมงาน: ไม่เอามาทำฟังก์ชัน
local function staff(name)
    for w in pairs(EX.words(name)) do if STAFF[w] then return true end end
    return string.match(name, "^Give%u") ~= nil or string.match(name, "^Dupe%u") ~= nil or string.match(name, "^Add%u%l+$") ~= nil or string.match(name, "^UnlockAll") ~= nil or name == "SetLevel"
end
local function plain(name) return (string.gsub(name, "%-%x%x%x%x%x%x%x%x%-[%x%-]+$", "")) end -- Slime-ab12cd34-… -> Slime
local function matches(words, name) for w in pairs(EX.words(name)) do if words[w] then return true end end return false end
local function shortPath(p) return (string.gsub(string.gsub(p, "^ReplicatedStorage%.", "RS."), "^Players%.[^.]+%.", "")) end

-- มอนแต่ละชนิด: รวมตัวซ้ำ (Slime-ab12… / Slime 3) แยกบอสกับ NPC ออก
function ABLE.mobs(list)
    local kinds, order = {}, {}
    for _, m in ipairs(list or {}) do
        local a = m.attrs or {}
        local kind = type(a.MobType) == "string" and a.MobType or type(a.EnemyType) == "string" and a.EnemyType or m.name
        kind = string.gsub(string.gsub(kind, "%-%x%x%x%x%x%x%x%x%-[%x%-]+$", ""), "[%s_%-]*%d+$", "")
        if kind == "" then kind = m.name end
        local k = kinds[kind]
        if not k then k = { name = kind, n = 0, hp = 0, at = m.p, parent = m.parent, far = m.far }; kinds[kind] = k; order[#order + 1] = k end
        k.n = k.n + 1
        k.hp = math.max(k.hp, m.hp or 0)
        k.level = k.level or tonumber(a.Level) or tonumber(a.Lv) or tonumber(a.level)
        if m.far < k.far then k.at, k.far = m.p, m.far end
        local w = EX.words(m.parent .. "." .. kind)
        k.enemy = k.enemy or a.MobType ~= nil or a.EnemyType ~= nil or k.level ~= nil or w.mob or w.enemy or w.enemies or w.monster or w.zombie or w.boss or false
        k.talk = k.talk or m.talk or w.npc or w.shop or w.town or w.npcs or false
        if w.boss or a.Boss == true or a.IsBoss == true then k.boss = true end
        breathe()
    end
    local mobs, bosses, folk, hps = {}, {}, {}, {}
    for _, k in ipairs(order) do
        if k.enemy and not (k.talk and not k.level) then hps[#hps + 1] = k.hp end
    end
    table.sort(hps)
    local middle = hps[math.ceil(#hps / 2)] or 0
    for _, k in ipairs(order) do
        if not k.enemy or (k.talk and not k.level) then folk[#folk + 1] = k
        elseif k.boss or (#hps >= 3 and k.n <= 2 and middle > 0 and k.hp >= middle * 6) then bosses[#bosses + 1] = k
        else mobs[#mobs + 1] = k end
    end
    local function byLevel(a, b) if (a.level or 0) ~= (b.level or 0) then return (a.level or 0) < (b.level or 0) end if a.hp ~= b.hp then return a.hp < b.hp end return a.name < b.name end
    table.sort(mobs, byLevel); table.sort(bosses, byLevel); table.sort(folk, function(a, b) return a.name < b.name end)
    return mobs, bosses, folk
end

-- f: head, remotes{path}, data{path,where,size}, code{path,where}, calls, sent{path -> {method,text,reply,n}}, press{text,path,p}, places{path,p}, mobs{…}, mine
function ABLE.text(f)
    local lines, ready, almost, exists, missing = {}, {}, {}, {}, {}
    local whereOf = {}
    for _, c in ipairs(f.code) do whereOf[c.path] = whereOf[c.path] or c.where end
    local usable, banned = {}, {}
    for _, r in ipairs(f.remotes) do
        local name = string.match(r.path, "[^.]*$")
        if staff(name) or staff(string.match(r.path, "([^.]*)%.[^.]*$") or "") then banned[#banned + 1] = name else usable[#usable + 1] = { path = r.path, name = name, words = EX.words(string.gsub(name, "Event$", "")) } end
        breathe()
    end
    table.sort(usable, function(a, b) return a.path < b.path end)
    -- ตัวอย่างที่ตรงกับงานนี้: ค่าที่ส่งจริง > ค่าที่เห็นครบในโค้ด > รู้แค่ชื่อคำสั่ง
    local function samples(words, no)
        local out, sure, seen = {}, false, {}
        local function add(rank, r, text, note) local key = r.path .. text; if not seen[key] then seen[key] = true; out[#out + 1] = { rank, shortPath(r.path) .. text, note } end end
        for _, r in ipairs(usable) do
            local own, off = false, false
            for w in pairs(r.words) do if no and no[w] or ECHO[w] and not f.calls[r.path] then off = true end end
            for w in pairs(r.words) do if words[w] then own = true; break end end
            local got = not off and f.sent[r.path] or nil
            if got and (own or matches(words, got.text)) then add(1, r, ":" .. got.method .. "(" .. got.text .. ")", "จับได้จริงตอนเล่น" .. (got.reply and (" • เซิร์ฟตอบ " .. got.reply) or "")); sure = true end
            local any = false
            for _, c in ipairs(not off and f.calls[r.path] and f.calls[r.path].list or {}) do
                local action = string.match(c.args, '[Aa]ction = "([%w_ ]+)"') or string.match(c.args, '^"([%w_ ]+)"') or ""
                local hit = matches(words, action)
                if own or hit then
                    any = true
                    if c.known then sure = true end
                    add((c.known and 2 or 5) + (hit and 0 or 1), r, ":" .. c.method .. "(" .. c.args .. ")", "โค้ด " .. shortPath(c.script) .. (whereOf[c.script] and (" (" .. whereOf[c.script] .. ")") or ""))
                end
            end
            if own and not off and not any and not got then add(8, r, "", "ยังไม่รู้ว่าต้องส่งค่าอะไร") end
            breathe()
        end
        table.sort(out, function(a, b) if a[1] ~= b[1] then return a[1] < b[1] end return a[2] < b[2] end)
        return out, sure
    end
    local function dataOf(words)
        local list = {}
        for _, d in ipairs(f.data) do
            if string.find(d.path, "Cmdr", 1, true) or string.find(d.path, ".FX.", 1, true) then -- เครื่องมือทีมงาน / เอฟเฟกต์
            elseif matches(words, string.match(d.path, "[^.]*$")) or (string.find(d.path, ".Data.", 1, true) and matches(words, string.match(d.path, "([^.]*)%.[^.]*$") or "")) then list[#list + 1] = d end
            breathe()
        end
        table.sort(list, function(a, b)
            local x, y = string.find(a.path, ".Data.", 1, true) ~= nil, string.find(b.path, ".Data.", 1, true) ~= nil
            if x ~= y then return x end
            if a.size ~= b.size then return a.size > b.size end
            return a.path < b.path
        end)
        return list
    end
    local function spots(words)
        local list, press = {}, 0
        if next(words) == nil then return list, press end
        for _, p in ipairs(f.press) do if matches(words, p.text .. " " .. (string.match(p.path, "([^.]*%.[^.]*%.[^.]*)$") or p.path)) then press = press + 1; list[#list + 1] = spot(p.p) .. " กด \"" .. p.text .. "\" ที่ " .. (string.match(p.path, "([^.]*%.[^.]*)%.[^.]*$") or p.path) end; breathe() end
        for _, p in ipairs(f.places) do if #list >= 40 then break end; local name = plain(string.match(p.path, "[^.]*$")); if matches(words, name) and not f.isMob[name] then list[#list + 1] = spot(p.p) .. " " .. name end; breathe() end
        return list, press
    end
    local details = {}
    local function put2(title, level, how, parts, lack)
        local box = level == 1 and ready or level == 2 and almost or exists
        box[#box + 1] = title
        details[#details + 1] = { level, title, how, parts, lack }
    end
    local function block(parts, name, list, limit)
        if #list == 0 then return end
        parts[#parts + 1] = "   " .. name .. ":"
        for i, l in ipairs(list) do
            if i > limit then parts[#parts + 1] = "     +อีก " .. (#list - limit); break end
            parts[#parts + 1] = "     " .. l
        end
    end
    local function commands(list, limit)
        local r = {}
        for i, s in ipairs(list) do r[i] = s[2] .. "   <- " .. s[3] end
        return r, limit
    end
    f.isMob = {}
    for _, m in ipairs(f.mobs) do f.isMob[plain(m.name)] = true end
    local PRESS = "ตอนดัมป์เสร็จ ช่วงจับ Remote ให้กดปุ่มนี้ในเกม 1 ครั้ง จะได้รู้ค่าที่ต้องส่ง"

    -- ฟาร์มมอน / บอส
    local mobs, bosses, folk = ABLE.mobs(f.mobs)
    local hits, sure = samples(HIT, HITNO)
    local function mobLine(k) return ("%s%s x%d  เลือด %s  %s  ใน %s"):format(k.name, k.level and (" Lv." .. k.level) or "", k.n, commas(k.hp), spot(k.at), shortPath(k.parent)) end
    local function fight(title, list, how, none, data)
        local parts, rows = {}, {}
        for i, k in ipairs(list) do rows[i] = mobLine(k) end
        block(parts, "เจอในแมพ", rows, 25)
        block(parts, "คำสั่งตี", (commands(hits)), 5)
        local info = dataOf(data)
        local where = {}
        for i, d in ipairs(info) do where[i] = shortPath(d.path) .. " (" .. d.where .. ")" end
        block(parts, "ข้อมูล", where, 4)
        local lack = {}
        if #list == 0 then lack[#lack + 1] = none end
        if not sure then lack[#lack + 1] = #hits > 0 and "ยังไม่รู้ค่าที่ต้องส่งตอนตี ใช้ปุ่มโจมตีของเกมแทนได้ หรือตีมอน 1 ตัวตอนจับ Remote" or "ไม่เจอคำสั่งตี ต้องตีผ่านอาวุธ/ปุ่มโจมตีของเกม" end
        if #list > 0 then put2(title, sure and 1 or 2, how, parts, lack)
        elseif #info > 0 then put2(title, 3, how, parts, lack)
        else missing[#missing + 1] = title end
    end
    fight("ออโต้ฟาร์มมอน", mobs, "หามอนที่เลือกตัวใกล้สุด -> ไปหา -> ตีจนตาย -> ตัวต่อไป", "ตอนดัมป์ไม่มีมอนโหลดอยู่ ให้ไปยืนแถวมอนแล้วดัมป์ใหม่", set("mob enemy enemies monster"))
    fight("ออโต้ตีบอส", bosses, "เช็กว่าบอสเกิดหรือยัง -> ไปหา -> ตีจนตาย -> รอเกิดใหม่", "ตอนดัมป์ไม่มีบอสเกิดอยู่ ให้ไปยืนใกล้บอสแล้วดัมป์ใหม่ จะได้พิกัด", set("boss raid"))

    for _, j in ipairs(JOBS) do
        local list, known = samples(j.cmd, j.no)
        local at, press = spots(j.place)
        local info = dataOf(j.data)
        local parts, where, lack = {}, {}, {}
        block(parts, "คำสั่ง", (commands(list)), 6)
        block(parts, "ไปที่", at, 5)
        for i, d in ipairs(info) do where[i] = shortPath(d.path) .. " (" .. d.where .. ")" end
        block(parts, "ข้อมูล", where, 4)
        if #list == 0 and press == 0 and #info == 0 then missing[#missing + 1] = j[1]
        else
            if #list == 0 then lack[#lack + 1] = "ไม่เจอคำสั่ง (อาจใช้ชื่ออื่น) " .. PRESS elseif not known then lack[#lack + 1] = PRESS end
            put2(j[1], known and 1 or (#list > 0 or press > 0) and 2 or 3, j[5], parts, lack)
        end
        breathe()
    end

    -- ของที่ทำได้ทุกเกม ไม่ต้องรู้คำสั่ง
    do
        local parts = {}
        local names = {}
        for i, k in ipairs(folk) do names[i] = k.name .. "  " .. spot(k.at) end
        block(parts, "NPC / คนในเมือง", names, 20)
        put2("ESP มองทะลุ (มอน บอส ผู้เล่น ของ)", 1, "วาดกรอบ ชื่อ เลือด ระยะ", parts, {})
        parts = {}
        for _, m in ipairs(f.mine or {}) do parts[#parts + 1] = "   อยู่ที่: " .. m end
        if #parts > 0 then put2("โชว์เงิน เลเวล กระเป๋า + นับของที่ได้", 1, "อ่านข้อมูลของเราเอง (16_mydata.txt)", parts, {}) end
        put2("กันหลุดตอนไม่ได้เล่น / เข้าเซิร์ฟคนน้อย / เข้าใหม่เมื่อหลุด", 1, "ใช้ของ Roblox เอง ทำได้ทุกเกม", {}, {})
    end

    for _, l in ipairs(f.head) do lines[#lines + 1] = l end
    local function out(l) lines[#lines + 1] = l or "" end
    out(); out("==== สรุปสั้น")
    out(("ทำได้เลย (%d): %s"):format(#ready, #ready > 0 and table.concat(ready, ", ") or "-"))
    out(("ขาดนิดเดียว (%d): %s"):format(#almost, #almost > 0 and table.concat(almost, ", ") or "-"))
    out(("มีในเกม แต่ยังไม่เจอวิธีสั่ง (%d): %s"):format(#exists, #exists > 0 and table.concat(exists, ", ") or "-"))
    out(("ไม่เจอในเกมนี้ (%d): %s"):format(#missing, #missing > 0 and table.concat(missing, ", ") or "-"))
    f.short = { lines[#lines - 3], lines[#lines - 2] }
    out(); out("==== ก๊อปข้อความนี้ไปสั่งได้เลย (ลบอันที่ไม่เอาออก)")
    out(("ทำสคริปต์เกม %s (PlaceId %s) จากไฟล์ดัมป์นี้ ให้มีฟังก์ชัน: %s • มีหน้าเมนูเปิด-ปิดทีละอัน ทำงานเบื้องหลัง ไม่ใช้เมาส์"):format(f.name, tostring(game.PlaceId), table.concat(ready, ", ")))
    out(); out("==== รายละเอียดทีละฟังก์ชัน (RS = ReplicatedStorage • ค่าชื่อ u12 / v3 = ตัวแปรในโค้ด ต้องไปดูว่าคืออะไร)")
    local TAG = { "ทำได้เลย", "ขาดนิดเดียว", "มีในเกม แต่ยังไม่เจอวิธีสั่ง" }
    for i, d in ipairs(details) do d.n = i end
    table.sort(details, function(a, b) if a[1] ~= b[1] then return a[1] < b[1] end return a.n < b.n end)
    for i, d in ipairs(details) do
        out(); out(("%d) %s  [%s]"):format(i, d[2], TAG[d[1]]))
        out("   ทำยังไง: " .. d[3])
        for _, l in ipairs(d[4]) do out(l) end
        for _, l in ipairs(d[5]) do out("   ยังขาด: " .. l) end
    end
    f.copy = table.concat(lines, "\n") -- ปุ่มคัดลอก: ไม่รวมตารางยาวข้างล่าง
    out(); out("==== คำสั่งทั้งหมดที่เห็นวิธีส่งแล้ว")
    local shown = 0
    for _, r in ipairs(usable) do
        local box, got = f.calls[r.path], f.sent[r.path]
        if box or got then
            shown = shown + 1
            out(shortPath(r.path))
            if got then out("    ส่งจริง " .. got.n .. " ครั้ง :" .. got.method .. "(" .. got.text .. ")") end
            for i, c in ipairs(box and box.list or {}) do
                if i > 25 then out("    +อีก " .. (#box.list - 25)); break end
                out("    :" .. c.method .. "(" .. c.args .. ")   <- " .. shortPath(c.script))
            end
        end
        breathe()
    end
    if shown == 0 then out("ไม่เจอ (ตัวรันถอดโค้ดไม่ได้ หรือเกมส่งผ่านตัวช่วยที่อ่านไม่ออก) ให้กดปุ่มในเกมตอนจับ Remote") end
    out(); out("==== ทำไม่ได้ (เซิร์ฟเวอร์เป็นคนคิด แก้จากเครื่องเราไม่ได้)")
    out("เสกเงิน/ของ • เลือดไม่ลด • เพิ่มดาเมจ • ลบคูลดาวน์ที่เซิร์ฟคุม • บังคับให้สุ่มได้ของดี • เลเวลทันที")
    if #banned > 0 then
        table.sort(banned)
        out("คำสั่งของทีมงาน ไม่เอามาทำฟังก์ชัน (คนทั่วไปใช้ไม่ได้ กดแล้วเสี่ยงโดนแบน): " .. table.concat(banned, ", ", 1, math.min(#banned, 40)))
    end
    out(); out("หมายเหตุ: จัดกลุ่มจากชื่อและโค้ดในเครื่องเรา ยังไม่ได้ลองส่งจริงสักคำสั่ง • \"ทำได้เลย\" = รู้คำสั่งและเห็นค่าที่ต้องส่งแล้ว")
    return table.concat(lines, "\n"), #ready, #almost
end

---------------------------------------------------------------- ดัมป์
-- บริการของ Roblox เอง ไม่ใช่ของเกม (ข้ามเมื่อ skipRoblox)
local ROBLOX_SERVICE = { CoreGui = true, CorePackages = true, RobloxReplicatedStorage = true, RobloxPluginGuiService = true, PluginGuiService = true, PluginDebugService = true }
local ROBLOX_SKIP = {
    PlayerModule = true, RbxCharacterSounds = true, ChatScript = true, BubbleChat = true, PlayerScriptsLoader = true,
    ChatServiceRunner = true, ClientChatModules = true, ChatModules = true, CoreGui = true, CorePackages = true,
}
local REMOTE_CLASSES = { RemoteEvent = "RE", RemoteFunction = "RF", UnreliableRemoteEvent = "URE", BindableEvent = "BE", BindableFunction = "BF" }
local SCRIPT_CLASS = { Script = true, LocalScript = true, ModuleScript = true }
-- หน้าต่างของสคริปต์/ฮับอื่น (Fluent / Rayfield / NC HUB ฯลฯ) ที่ไปเปิดค้างใน PlayerGui
local HUB_NAMES = { "fluent", "rayfield", "orion", "kavo", "linoria", "obsidian", "wind", "hub", "remotespy", "apl_kaitun", "dex" }

local function skip(fullName)
    if not CONFIG.skipRoblox then return false end
    for segment in string.gmatch(fullName, "[^.]+") do
        if ROBLOX_SKIP[segment] then return true end
    end
    return false
end
local function svc(name) local ok, s = pcall(function() return game:GetService(name) end); return ok and s or nil end

-- เรียงลำดับแบบแบ่งเฟรม (เรียงทีละพันแล้วค่อยรวม)
local function sortBig(list, less)
    local n, size = #list, 1000
    for i = 1, n, size do
        local part = table.move(list, i, math.min(i + size - 1, n), 1, {})
        table.sort(part, less)
        table.move(part, 1, #part, i, list)
        breathe()
    end
    while size < n do
        local merged = {}
        for i = 1, n, size * 2 do
            local a, b = i, i + size
            local endA, endB = math.min(b - 1, n), math.min(b + size - 1, n)
            while a <= endA or b <= endB do
                if b > endB or (a <= endA and not less(list[b], list[a])) then
                    merged[#merged + 1] = list[a]
                    a = a + 1
                else
                    merged[#merged + 1] = list[b]
                    b = b + 1
                end
                breathe()
            end
        end
        table.move(merged, 1, n, 1, list)
        size = size * 2
    end
end

local FILE_NOTES = { -- ไฟล์ไหนคืออะไร (ลงใน 00_summary)
    { "00_functions.txt", "เกมนี้ทำฟังก์ชันอะไรได้บ้าง + คำสั่ง พิกัด และสิ่งที่ยังขาด" },
    { "00_index.txt", "ข้อมูลเกม รายชื่อ Remote / สคริปต์ ค่าบนตัวผู้เล่น ปุ่ม E" }, { "01_storage.txt", "ของใน ReplicatedStorage ฯลฯ ทั้งต้นไม้" }, { "02_gui.txt", "หน้าเมนู ปุ่ม ข้อความ" },
    { "03_map.txt", "แมพทั้งต้นไม้" }, { "04_data.txt", "ตัวเลขของเกมในโมดูล (เรท ราคา ด่าน รางวัล)" }, { "05_handlers.txt", "Remote ไหน สคริปต์ไหนรับ" }, { "06_tags.txt", "แท็ก" }, { "07_players.txt", "ผู้เล่นในเซิร์ฟ" },
    { "08_assets.txt", "ไอดีเสียง ท่าทาง รูป" }, { "11_remote_calls.txt", "โค้ดบรรทัดไหนส่ง Remote ไหน" }, { "12_remote_trace.txt", "คำสั่งจริงที่ส่ง-รับตอนกดเล่น" }, { "13_changes.txt", "เกมอัปเดตอะไรจากครั้งก่อน + โค้ดถูกแก้บรรทัดไหน" },
    { "14_positions.txt", "พิกัดของในแมพ" }, { "15_hidden.txt", "ค่าที่ซ่อนในตัวแปรของโค้ด" }, { "16_mydata.txt", "ข้อมูลของเรา เงิน กระเป๋า ทีม" }, { "17_actions.txt", "กดปุ่มไหน ส่งคำสั่งอะไร ค่าอะไรเปลี่ยน" },
}

local function ownerLine() return "เจ้าของสคริปต์ดัมป์: " .. CONFIG.owner .. " • ดัมป์โดย: " .. LocalPlayer.Name end
local function dump(mode)
    local sb = mode == "sb"       -- เฉพาะ Summon / Battle
    local only = mode == "remote" -- จับ Remote อย่างเดียว
    local index = {}
    local function out(line) index[#index + 1] = line end
    local function countLines(lines) -- นับบรรทัดจริง (บางช่องมีหลายบรรทัดในตัว เช่น ตารางใน 04_data)
        local n = 0
        for _, l in ipairs(lines) do
            local _, nl = string.gsub(l, "\n", "")
            n = n + nl + 1
            breathe()
        end
        return n
    end
    JOB.onEnd[#JOB.onEnd + 1] = function() JOB.index = table.concat(index, "\n"); put("00_index.txt", JOB.index) end
    -- เก็บไว้ทำ 00_summary.txt ตอนจบ
    local info = { remotes = {}, data = {}, code = {}, menus = {}, notes = {}, calls = {}, late = { to = {}, from = {}, n = 0 } }
    local wire
    if not only then
        JOB.onEnd[#JOB.onEnd + 1] = function()
            local files = {}
            info.notes["17_actions.txt"] = JOB.actionNote
            for _, f in ipairs(FILE_NOTES) do
                local note = info.notes[f[1]]
                if JOB.made[f[1]] then files[#files + 1] = f[1] .. " = " .. f[2] .. (type(note) == "string" and (" • " .. note) or "") end
            end
            files[#files + 1] = "scripts_1.txt ถึง scripts_N.txt = โค้ดสคริปต์" .. (info.cutNote and (" • " .. info.cutNote) or "")
            JOB.brief = EX.summary({ remotes = info.remotes, data = info.data, code = info.code, menus = info.menus, files = files, head = {
                "สรุปเกม: " .. (JOB.placeName or "?") .. " (PlaceId " .. game.PlaceId .. " • เวอร์ชัน " .. tostring(game.PlaceVersion) .. ")" .. (sb and " • เฉพาะ Summon / Battle" or ""),
                "ดัมป์เมื่อ " .. os.date("%Y-%m-%d %H:%M") .. " • GameDump " .. VERSION .. " • " .. ownerLine(),
                "เทียบกับครั้งก่อน: " .. (JOB.changes and (JOB.changes .. " -> 13_changes.txt") or "ยังไม่มีให้เทียบ"),
                "วิธีใช้: ดูหน้านี้ก่อน แล้วเปิดเฉพาะ ไฟล์:บรรทัด ที่เกี่ยว ไม่ต้องอ่านทุกไฟล์",
                table.unpack(info.short or {}),
            } })
            put("00_summary.txt", JOB.brief)
        end
        if CONFIG.functions then JOB.onEnd[#JOB.onEnd + 1] = function() EX.try("00_functions.txt", function() -- ทำก่อน 00_summary (ท้ายสุดได้ทำก่อน) หลังจับ Remote จบแล้ว
            local sent = {}
            for _, r in ipairs(REC.rows or {}) do
                if r.dir == "ส่ง" and r.by ~= "สคริปต์ที่เรารัน" then
                    local s = sent[r.path]
                    if s then s.n = s.n + r.times
                    else
                        local text = string.gsub(string.gsub(r.text, "%f[%w]%a+(%b())", function(v) return string.sub(v, 2, -2) end), "^1=", "")
                        text = string.gsub(text, " | %d+=", ", ")
                        sent[r.path] = { n = r.times, method = r.method, text = cut(text, 220), reply = r.reply and (cut(r.reply, 160)) }
                    end
                end
            end
            local mine = {}
            for i, m in ipairs(JOB.mine or {}) do mine[i] = m.label end
            local facts = info.facts or { press = {}, mobs = {}, places = {} }
            local f = { name = JOB.placeName or "?", remotes = info.remotes, data = info.data, code = info.code, calls = info.calls, sent = sent, press = facts.press, places = facts.places, mobs = facts.mobs, mine = mine, head = {
                "เกมนี้ทำฟังก์ชันอะไรได้บ้าง: " .. (JOB.placeName or "?") .. " (PlaceId " .. game.PlaceId .. ")" .. (sb and " • เฉพาะ Summon / Battle" or ""),
                ownerLine(),
                "ดัมป์เมื่อ " .. os.date("%Y-%m-%d %H:%M") .. " • GameDump " .. VERSION,
            } }
            ABLE.link(info.late, info.calls)
            local text, ready, almost = ABLE.text(f)
            info.short, JOB.able = f.short, f.copy
            info.notes["00_functions.txt"] = ("ทำได้เลย %d • ขาดนิดเดียว %d"):format(ready, almost)
            put("00_functions.txt", text)
        end) end end
    end

    ---------------------------------------------------------------- ข้อมูลเกม
    UI.step("prep", 0, "อ่านข้อมูลเกม")
    local waited = 0
    while not JOB.placeName and waited < 5 do pause(0.1); waited = waited + 0.1 end
    out("ชื่อ: " .. (JOB.placeName or "?"))
    out("PlaceId: " .. game.PlaceId .. "  GameId: " .. game.GameId .. "  JobId: " .. game.JobId)
    out("ผู้เล่นในเซิฟ: " .. #Players:GetPlayers())
    local canDecompile = type(decompile) == "function"
    pcall(function()
        local ex = type(identifyexecutor) == "function" and table.concat({ identifyexecutor() }, " ") or "?"
        out("ดัมป์เมื่อ: " .. os.date("%Y-%m-%d %H:%M:%S") .. "  ตัวรัน: " .. ex .. "  decompile: " .. (canDecompile and "ได้" or "ไม่ได้") .. "  GameDump " .. VERSION)
    end)
    if sb then out("แบบ: เฉพาะ Summon / Battle • คำค้น: " .. table.concat(CONFIG.keywords, ", ")) end
    if only then out("แบบ: จับ Remote อย่างเดียว") end
    out("")

    ---------------------------------------------------------------- โหลดแมพรอบๆ ก่อน (เกมที่ StreamingEnabled) ขอทีละ 6 จุดพร้อมกัน
    if mode == "full" then
        local pts = {}
        pcall(function()
            if not (CONFIG.streamMap and workspace.StreamingEnabled) then return end
            local root = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
            local center = root and root.Position or Vector3.zero
            pts[1] = center
            for _, d in ipairs(workspace:GetDescendants()) do -- จุดเกิดที่รู้อยู่แล้ว
                if d:IsA("SpawnLocation") then pts[#pts + 1] = d.Position end
            end
            local R, st, grid = CONFIG.streamRadius, CONFIG.streamStep, {}
            for x = -R, R, st do
                for z = -R, R, st do
                    if x ~= 0 or z ~= 0 then grid[#grid + 1] = center + Vector3.new(x, 0, z) end
                end
            end
            table.sort(grid, function(a, b) return (a - center).Magnitude < (b - center).Magnitude end)
            for _, g in ipairs(grid) do pts[#pts + 1] = g end
        end)
        local total, nextPoint, done, workers = math.min(#pts, CONFIG.streamMaxPoints), 1, 0, 0
        for _ = 1, math.min(6, total) do
            workers = workers + 1
            task.spawn(function()
                while nextPoint <= total and not JOB.stop do
                    local p = pts[nextPoint]
                    nextPoint = nextPoint + 1
                    pcall(function() LocalPlayer:RequestStreamAroundAsync(p, 5) end)
                    done = done + 1
                end
                workers = workers - 1
            end)
        end
        while workers > 0 do
            UI.step("prep", 0.1 + 0.6 * done / math.max(1, total), ("โหลดแมพ %d/%d"):format(done, total))
            pause(0.1)
        end
    end

    ---------------------------------------------------------------- กวาดของทั้งหมด + รายชื่อ Remote
    UI.step("prep", 0.7, "กวาดหาของในเกม")
    local everything, mapItems = {}, {}
    local okRoot, services = pcall(function() return game:GetChildren() end)
    for _, s in ipairs(okRoot and services or {}) do
        local okName, class = pcall(function() return s.ClassName end)
        if okName and not (CONFIG.skipRoblox and ROBLOX_SERVICE[class]) then
            everything[#everything + 1] = s
            local ok, list = pcall(function() return s:GetDescendants() end)
            if ok then
                table.move(list, 1, #list, #everything + 1, everything)
                if s == workspace then mapItems = list end
            end
            breathe()
        end
    end
    if UI.gui then -- ไม่นับหน้าต่างของตัวเอง
        local mine = {}
        for _, d in ipairs(UI.gui:GetDescendants()) do mine[d] = true end
        mine[UI.gui] = true
        local kept = {}
        for _, inst in ipairs(everything) do if not mine[inst] then kept[#kept + 1] = inst end; breathe() end
        everything = kept
    end
    local remotes = {}   -- Remote ของเกม (ใช้จับ + หาว่าโค้ดไหนส่ง)
    out("==== Remotes (รายชื่ออย่างเดียว ไม่ได้ส่งคำสั่ง)")
    for i, inst in ipairs(everything) do
        local kind = REMOTE_CLASSES[inst.ClassName]
        if kind then
            local name = path(inst)
            local wanted = not sb or hasWord(name) ~= nil
            if wanted then
                out("[" .. kind .. "] " .. name)
                if REMOTE_OUT[inst.ClassName] and not skip(name) then info.remotes[#info.remotes + 1] = { path = name, kind = kind } end
            end
            if REMOTE_OUT[inst.ClassName] then remotes[#remotes + 1] = { inst = inst, name = inst.Name, path = name, wanted = wanted } end
        end
        if i % 2000 == 0 then UI.step("prep", 0.7 + 0.1 * i / #everything) end
        breathe()
    end
    out("")
    JOB.pool = {}
    for i, r in ipairs(remotes) do JOB.pool[i] = r.inst end
    -- ค่าที่ซ่อน: รายชื่อสคริปต์ของเกม (อ่านเฉพาะของพวกนี้) + ตารางที่อยู่ใน 04_data แล้ว
    local known, dumped, modules, found, hiddenWhy = {}, {}, {}, nil, nil
    local function scanHidden(step)
        if not CONFIG.hidden then return end
        local function note(inst)
            if typeof(inst) == "Instance" and SCRIPT_CLASS[inst.ClassName] then local name = path(inst); if not skip(name) then known[name] = true end end
        end
        EX.try("15_hidden.txt (หาค่าที่ซ่อน)", function()
            for _, inst in ipairs(everything) do if SCRIPT_CLASS[inst.ClassName] then note(inst) end; breathe() end
            if type(getrunningscripts) == "function" then pcall(function() for _, s in ipairs(getrunningscripts()) do note(s) end end) end
            found, hiddenWhy = EX.scan(known, dumped, step)
        end)
    end
    if only then
        if CONFIG.actions then
            if type(getloadedmodules) == "function" then
                pcall(function()
                    for _, m in ipairs(getloadedmodules()) do
                        local name = path(m)
                        if not skip(name) and EX.maybeMine(name) then
                            local val, finished = nil, false
                            local thread = task.spawn(function() local ok, v = pcall(require, m); val = ok and v or nil; finished = true end)
                            local limit = os.clock() + 1
                            while not finished and os.clock() < limit do pause() end
                            if not finished then pcall(task.cancel, thread) end
                            if type(val) == "table" then modules[#modules + 1] = { path = name, val = val } end
                        end
                    end
                end)
            end
            scanHidden(function(f) UI.step("prep", 0.8 + 0.2 * f, "หาข้อมูลของเรา") end)
            EX.try("หาข้อมูลของเรา", function() JOB.mine = EX.findMine(found, modules) end)
        end
        UI.step("diff", 1)
        return
    end

    ---------------------------------------------------------------- ข้อมูลไว้เทียบกับครั้งก่อน (13_changes)
    local snapshot, counts = {}, {}
    if not sb then
        for i, inst in ipairs(everything) do
            pcall(function()
                local name = clean(path(inst))
                counts[name] = (counts[name] or 0) + 1
                local values = inst:GetAttributes()
                local isRemote, isValue = REMOTE_OUT[inst.ClassName], inst:IsA("ValueBase")
                if not isRemote and not isValue and next(values) == nil then return end
                local unique = name .. " [" .. inst.ClassName .. "] #" .. counts[name]
                if isRemote then snapshot["remote | " .. unique] = inst.ClassName end
                if isValue then snapshot["value | " .. unique] = repr(inst.Value, CONFIG.argumentDepth, {}) end
                for k, v in pairs(values) do snapshot["attribute | " .. unique .. "." .. k] = repr(v, CONFIG.argumentDepth, {}) end
            end)
            if i % 2000 == 0 then UI.step("prep", 0.8 + 0.2 * i / #everything) end
            breathe()
        end
    end
    UI.step("prep", 1, ("%s ชิ้น"):format(commas(#everything)))

    ---------------------------------------------------------------- ค่าผู้เล่น / ปุ่ม E / โครงแมพ (อยู่ในไฟล์สรุป)
    local hubSkipped = {}
    local function valueOf(inst)
        if inst:IsA("ValueBase") then
            local ok, v = pcall(function() return inst.Value end)
            if ok then return " = " .. fmt(v) end
        end
        return ""
    end
    if not sb then
        UI.step("world", 0, "ค่าผู้เล่น + ปุ่มในแมพ")
        local function dumpValues(root, depth, prefix)
            if not root or depth <= 0 or #index >= CONFIG.maxLines then return end
            local ok, children = pcall(function() return root:GetChildren() end)
            if not ok then return end
            for _, child in ipairs(children) do
                if #index >= CONFIG.maxLines then return end
                if child ~= UI.gui then
                    out(prefix .. child.Name .. " (" .. child.ClassName .. ")" .. attrs(child) .. valueOf(child))
                    if not child:IsA("LuaSourceContainer") then dumpValues(child, depth - 1, prefix .. "  ") end
                end
                breathe()
            end
        end
        out("==== Local player (replicated values only)")
        dumpValues(LocalPlayer, 3, "  ")
        out("")
        out("==== ProximityPrompts")
        for _, inst in ipairs(everything) do
            if inst.ClassName == "ProximityPrompt" then
                pcall(function()
                    out(path(inst) .. " Action=" .. fmt(inst.ActionText) .. " Object=" .. fmt(inst.ObjectText)
                        .. " Enabled=" .. tostring(inst.Enabled) .. " Distance=" .. tostring(inst.MaxActivationDistance)
                        .. " Hold=" .. tostring(inst.HoldDuration))
                end)
            end
            breathe()
        end
        out("")
        local function tree(root, depth, prefix)
            if depth <= 0 or #index >= CONFIG.maxLines then return end
            local ok, children = pcall(function() return root:GetChildren() end)
            if not ok then return end
            local total = {}
            for _, child in ipairs(children) do
                local key = child.Name .. "\0" .. child.ClassName
                total[key] = (total[key] or 0) + 1
                breathe()
            end
            local seen = {}
            for _, child in ipairs(children) do
                if #index >= CONFIG.maxLines then return end
                local key = child.Name .. "\0" .. child.ClassName
                seen[key] = (seen[key] or 0) + 1
                if (total[key] or 0) <= CONFIG.sameLimit or seen[key] == 1 then
                    out(prefix .. child.Name .. " (" .. child.ClassName .. ")"
                        .. ((total[key] or 0) > CONFIG.sameLimit and (" x" .. total[key]) or "") .. attrs(child))
                    tree(child, depth - 1, prefix .. "  ")
                end
                breathe()
            end
        end
        tree(workspace, CONFIG.workspaceDepth, "")
        out("")
    end

    ---------------------------------------------------------------- 01-03, 09: ต้นไม้แบบละเอียด
    local function guiText(inst)
        local bits = {}
        if inst:IsA("TextLabel") or inst:IsA("TextButton") or inst:IsA("TextBox") then
            local ok, t = pcall(function() return inst.Text end)
            if ok and t ~= "" then bits[#bits + 1] = "Text=" .. fmt((cut(t, 200))) end
            if inst:IsA("TextBox") then
                local ok2, ph = pcall(function() return inst.PlaceholderText end)
                if ok2 and ph ~= "" then bits[#bits + 1] = "Placeholder=" .. fmt(ph) end
            end
        end
        if inst:IsA("ImageLabel") or inst:IsA("ImageButton") then
            local ok, img = pcall(function() return inst.Image end)
            if ok and img ~= "" then bits[#bits + 1] = "Image=" .. img end
        end
        if inst:IsA("GuiObject") then
            local ok, vis = pcall(function() return inst.Visible end)
            if ok and not vis then bits[#bits + 1] = "ซ่อนอยู่" end
        end
        if inst:IsA("ScreenGui") then
            local ok, en = pcall(function() return inst.Enabled end)
            if ok and not en then bits[#bits + 1] = "ปิดอยู่" end
        end
        return #bits > 0 and ("  [" .. table.concat(bits, " | ") .. "]") or ""
    end
    local function isHubGui(gui)
        if not (CONFIG.skipHubGui and gui:IsA("ScreenGui")) then return false end
        local name = string.lower(gui.Name)
        for _, w in ipairs(HUB_NAMES) do if string.find(name, w, 1, true) then return true end end
        local okD, desc = pcall(function() return gui:GetDescendants() end)
        if not okD then return false end
        for i, d in ipairs(desc) do
            if i > 400 then break end
            local okA, a = pcall(function() return d:GetAttributes() end)
            if okA then
                for k in pairs(a) do
                    if string.find(k, "^NCLang") or string.find(k, "^Lowyx") then return true end
                end
            end
        end
        return false
    end
    -- เขียนต้นไม้ทั้งหมดลงตาราง lines; ของชื่อซ้ำเยอะๆ ย่อเป็น xN (เปิดดูตัวแรกให้)
    local function deepTree(lines, root, depth, prefix, opts)
        if #lines >= CONFIG.maxLines then return end
        local okC, children = pcall(function() return root:GetChildren() end)
        if not okC then return end
        local groups, order = {}, {}
        for _, child in ipairs(children) do
            local key = child.Name .. "\0" .. child.ClassName
            if not groups[key] then groups[key] = {}; order[#order + 1] = key end
            table.insert(groups[key], child)
            breathe()
        end
        local parts = 0
        for _, key in ipairs(order) do
            local list = groups[key]
            local first = list[1]
            if opts.collapseParts and first:IsA("BasePart") and #first:GetChildren() == 0 and not next(first:GetAttributes()) then
                parts = parts + #list
            else
                local n = #list
                local limit = opts.scriptGui and 400 or CONFIG.sameLimit -- หน้าต่างสคริปต์: ปุ่มชื่อซ้ำกันเยอะ โชว์ทุกอัน
                local show = (n > limit) and 1 or n
                for i = 1, show do
                    local c = list[i]
                    if c == UI.gui then
                        -- หน้าต่างของตัวดัมป์เอง ไม่ต้องเก็บ
                    elseif opts.gui and not opts.scriptGui and isHubGui(c) then
                        lines[#lines + 1] = prefix .. c.Name .. " (ScreenGui)  [หน้าต่างของสคริปต์อื่น ข้ามไว้]"
                        hubSkipped[#hubSkipped + 1] = c
                    else
                        local extra = (n > limit) and ("  x" .. n) or ""
                        local line = prefix .. c.Name .. " (" .. c.ClassName .. ")" .. extra .. valueOf(c) .. attrs(c)
                        if opts.gui then line = line .. guiText(c) end
                        if SCRIPT_CLASS[c.ClassName] then line = line .. "  -> โค้ดอยู่ใน scripts_N.txt" end
                        lines[#lines + 1] = line
                        if #lines >= CONFIG.maxLines then lines[#lines + 1] = "... (ยาวเกิน ตัดไว้แค่นี้)"; return end
                        if depth > 1 and not SCRIPT_CLASS[c.ClassName] then deepTree(lines, c, depth - 1, prefix .. "  ", opts) end
                    end
                    breathe()
                end
            end
        end
        if parts > 0 then lines[#lines + 1] = prefix .. "(ชิ้นส่วนเปล่า " .. parts .. ")" end
    end
    local function writeTree(file, title, roots, depth, opts)
        local lines = { "==== " .. title, "" }
        for _, r in pairs(roots) do
            lines[#lines + 1] = "## " .. path(r) .. " (" .. r.ClassName .. ")" .. attrs(r)
            deepTree(lines, r, depth, "  ", opts)
            lines[#lines + 1] = ""
            breathe()
        end
        if opts.note then table.insert(lines, 2, opts.note()) end
        local n = countLines(lines)
        put(file, table.concat(lines, "\n"))
        out(("%s = %d บรรทัด"):format(file, n))
        return n
    end
    if not sb then
        out("==== ไฟล์ละเอียด")
        UI.step("world", 0.15, "ของในเกม (storage)")
        local storage = {}
        for _, name in ipairs({ "ReplicatedStorage", "ReplicatedFirst", "Lighting", "StarterPack", "Teams", "SoundService" }) do storage[#storage + 1] = svc(name) end
        writeTree("01_storage.txt", "ของในเกมที่เครื่องเราเห็น (ค่าตั้งเกม / ไอเทม / โมเดล / ค่า Value)", storage, CONFIG.storageDepth, { collapseParts = true })
        UI.step("world", 0.5, "หน้าเมนู")
        local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
        local menus = {}
        menus[#menus + 1] = pg
        menus[#menus + 1] = svc("StarterGui")
        writeTree("02_gui.txt", "หน้าเมนู: ชื่อปุ่ม ข้อความ รูป (ซ่อนอยู่ = ยังไม่เปิด)", menus, CONFIG.guiDepth, { gui = true })
        if #hubSkipped > 0 then
            local names = {}
            for _, g in ipairs(hubSkipped) do names[#names + 1] = g.Name end
            out("  (หน้าต่างสคริปต์ที่รันอยู่ ย้ายไป 09_script_gui.txt: " .. table.concat(names, ", ") .. ")")
        end
        UI.step("world", 0.7, "แมพ")
        writeTree("03_map.txt", "แมพแบบละเอียด (ชิ้นส่วนเปล่ารวมเป็นจำนวน)", { workspace }, CONFIG.mapDepth, { collapseParts = true, note = function()
            local parts = 0
            for _, d in ipairs(workspace:GetDescendants()) do
                if d:IsA("BasePart") then parts = parts + 1 end
                breathe()
            end
            local guiCount = 0
            pcall(function() guiCount = #pg:GetDescendants() end)
            if parts <= 20 and guiCount > 500 then
                return ("* แมพมีแค่ %d ชิ้น แต่หน้าจอมี %d ชิ้น = เกมนี้ทำเป็นภาพ 2D บนหน้าจอ ไม่มีแมพ 3D (ไม่ใช่ดัมป์พัง) -> ดู 02_gui.txt แทน"):format(parts, guiCount)
            end
            return ("* ชิ้นส่วนในแมพทั้งหมด %d ชิ้น"):format(parts) .. (workspace.StreamingEnabled and " (เกมโหลดแมพทีละส่วน: ส่วนที่ไกลอาจยังไม่มา)" or "")
        end })
        if CONFIG.positions then EX.try("14_positions.txt", function()
            UI.step("world", 0.85, "พิกัดของในแมพ")
            local text, count, facts = EX.positions(mapItems, function(f) UI.step("world", 0.85 + 0.07 * f, "พิกัดของในแมพ") end)
            put("14_positions.txt", text)
            info.facts = facts
            info.notes["14_positions.txt"] = ("ปุ่มกด %d • มอน/NPC %d • จุดเหยียบ %d • ป้าย %d • จุดสำคัญ %d"):format(count.press, count.mob, count.touch, count.sign, count.place)
            out("14_positions.txt = " .. info.notes["14_positions.txt"])
        end) end
        if pg then -- รายชื่อหน้าเมนู ไว้ทำสรุป
            for _, g in ipairs(pg:GetChildren()) do
                if g:IsA("LayerCollector") and g ~= UI.gui and not table.find(hubSkipped, g) then
                    info.menus[#info.menus + 1] = { path = "PlayerGui." .. g.Name }
                    for i, f in ipairs(g:GetChildren()) do
                        if i > 60 then break end
                        if f:IsA("GuiObject") and #f:GetChildren() > 0 and f.Name ~= "Frame" then info.menus[#info.menus + 1] = { path = "PlayerGui." .. g.Name .. "." .. f.Name } end
                    end
                end
                breathe()
            end
        end
        -- 09: หน้าต่างของสคริปต์ที่รันอยู่ อยู่ได้ 3 ที่: PlayerGui (ที่ข้ามไว้ใน 02), gethui() และ CoreGui
        if CONFIG.scriptGui then
            UI.step("world", 0.92, "หน้าต่างสคริปต์")
            local ROBLOX_CORE = { RobloxGui = 1, TopBarApp = 1, TopBar = 1, PlayerList = 1, RobloxPromptGui = 1, RobloxLoadingGUI = 1,
                ThemeProvider = 1, PurchasePromptApp = 1, HeadsetDisconnectedDialog = 1, DevConsoleMaster = 1, InGameMenu = 1,
                ExperienceChat = 1, TeleportGui = 1, BubbleChat = 1, CoreScriptLocalization = 1, FoundationOverlay = 1 }
            local roots, seenGui = {}, {}
            local function addGui(g)
                if typeof(g) == "Instance" and g ~= UI.gui and g:IsA("LayerCollector") and not seenGui[g] and not ROBLOX_CORE[g.Name] then
                    seenGui[g] = true
                    roots[#roots + 1] = g
                end
            end
            for _, g in ipairs(hubSkipped) do addGui(g) end
            local hui
            pcall(function() if type(gethui) == "function" then hui = gethui() end end)
            if hui then pcall(function() for _, g in ipairs(hui:GetChildren()) do addGui(g) end end) end
            pcall(function()
                local cg = game:GetService("CoreGui")
                if cg ~= hui then for _, g in ipairs(cg:GetChildren()) do addGui(g) end end
            end)
            if #roots > 0 then
                writeTree("09_script_gui.txt", "หน้าต่างของสคริปต์ที่รันอยู่ (ฮับ / สคริปต์ของเรา): ปุ่ม แท็บ ข้อความ ช่องตั้งค่า",
                    roots, CONFIG.guiDepth + 4, { gui = true, scriptGui = true })
            else
                out("09_script_gui.txt = ไม่มี (ไม่มีหน้าต่างสคริปต์เปิดอยู่)")
            end
        end
        out("")
    end
    UI.step("world", 1, "")

    ---------------------------------------------------------------- 04-08: ข้อมูลเพิ่มเติม
    local function lineWriter(file, title)
        local lines = { "==== " .. title, "" }
        return lines, function()
            local base, ext = string.match(file, "^(.-)(%.txt)$")
            local parts, cur, size, heads, row = {}, {}, 0, {}, 1
            for i, l in ipairs(lines) do
                if size + #l > CONFIG.dataChunk and #cur > 0 then
                    parts[#parts + 1] = cur
                    cur, size, row = {}, 0, 1
                end
                cur[#cur + 1] = l
                size = size + #l + 1
                if string.sub(l, 1, 8) == "-- ==== " then heads[#heads + 1] = { path = string.sub(l, 9), part = #parts + 1, row = row, size = #(lines[i + 1] or "") } end
                local _, nl = string.gsub(l, "\n", "")
                row = row + nl + 1
                breathe()
            end
            parts[#parts + 1] = cur
            for _, h in ipairs(heads) do h.where = (h.part == 1 and file or (base .. "_" .. h.part .. ext)) .. ":" .. (h.row + (#parts > 1 and 1 or 0)) end
            for i, chunk in ipairs(parts) do
                if #parts > 1 then table.insert(chunk, 1, ("-- ส่วนที่ %d/%d"):format(i, #parts)) end
                put(i == 1 and file or (base .. "_" .. i .. ext), table.concat(chunk, "\n"))
                breathe()
            end
            out(("%s = %d บรรทัด%s"):format(file, countLines(lines), #parts > 1 and (" (แบ่งเป็น %d ไฟล์)"):format(#parts) or ""))
            return heads
        end
    end

    -- 04: ค่าข้างในโมดูล
    UI.step("data", 0, "อ่านข้อมูลในโมดูล")
    do
        local lines, save = lineWriter("04_data.txt", "ค่าข้างในโมดูล (ตาราง / ตัวเลข / ข้อความ) อ่านจากโมดูลที่เกมโหลดไว้")
        local mods = {}
        if type(getloadedmodules) == "function" then
            pcall(function() for _, m in ipairs(getloadedmodules()) do mods[#mods + 1] = m end end)
        end
        if not CONFIG.dataOnlyLoaded then
            for _, r in ipairs({ svc("ReplicatedStorage"), svc("ReplicatedFirst") }) do
                for _, d in ipairs(r:GetDescendants()) do if d:IsA("ModuleScript") then mods[#mods + 1] = d end end
            end
        end
        if CONFIG.dataOnlyLoaded and #mods == 0 then
            lines[#lines + 1] = "ตัวรันนี้บอกไม่ได้ว่าเกมโหลดโมดูลไหนไว้ (ไม่มี getloadedmodules) เลยไม่ได้อ่าน"
        end
        local seenMod, list = {}, {}
        for _, m in ipairs(mods) do
            if typeof(m) == "Instance" and not seenMod[m] then
                seenMod[m] = true
                local name = path(m)
                if not skip(name) and (not sb or hasWord(name)) then list[#list + 1] = { inst = m, path = name } end
            end
            breathe()
        end
        table.sort(list, function(a, b) return a.path < b.path end)
        local done = 0
        for i, m in ipairs(list) do
            local ok, val, finished = false, nil, false
            local thread = task.spawn(function() ok, val = pcall(require, m.inst); finished = true end)
            local limit = os.clock() + CONFIG.moduleTimeout
            while not finished and os.clock() < limit do pause() end
            if not finished then pcall(task.cancel, thread) end
            if finished and ok and val ~= nil then
                local text = EX.text(val, CONFIG.dataDepth, {}, "", { mark = dumped })
                modules[#modules + 1] = { path = m.path, val = val }
                if not sb then snapshot["module | " .. clean(m.path)] = text end
                if not string.match(text, "^{ %d+ ฟังก์ชัน }$") and text ~= "{}" then
                    lines[#lines + 1] = "-- ==== " .. m.path
                    lines[#lines + 1] = text
                    lines[#lines + 1] = ""
                    done = done + 1
                end
            end
            UI.step("data", 0.8 * i / #list, ("%d/%d โมดูล"):format(i, #list))
            breathe()
            if #lines > CONFIG.maxLines then lines[#lines + 1] = "... (ยาวเกิน ตัดไว้แค่นี้)"; break end
        end
        table.insert(lines, 2, ("โมดูลที่มีข้อมูล: %d จาก %d (ข้ามโมดูลที่มีแต่ฟังก์ชัน)"):format(done, #list))
        info.data = save()
        JOB.modules = done
    end

    -- 05: รีโมทไหน สคริปต์ไหนรับ
    UI.step("data", 0.82, "หาตัวรับ Remote")
    do
        local lines, save = lineWriter("05_handlers.txt", "รีโมท -> สคริปต์ที่รับ (OnClientEvent / OnClientInvoke)")
        local function srcOf(fn)
            local ok, s = pcall(function() return debug.info(fn, "s") end)
            local where = ok and s or nil
            local ok2, scr = pcall(function() return getfenv(fn).script end)
            if ok2 and typeof(scr) == "Instance" then where = path(scr) end
            local ok3, line = pcall(function() return debug.info(fn, "l") end)
            return (where or "?") .. ((ok3 and line) and (" บรรทัด " .. tostring(line)) or "")
        end
        local hasConn = type(getconnections) == "function"
        if not hasConn then lines[#lines + 1] = "* ตัวรันนี้ไม่มี getconnections ดูได้แค่ OnClientInvoke" end
        for _, r in ipairs(remotes) do
            local inst, cls = r.inst, r.inst.ClassName
            if not r.wanted then
                -- แบบ Summon/Battle: ข้ามตัวที่ไม่เกี่ยว
            elseif cls ~= "RemoteFunction" then
                if hasConn then
                    local ok, cons = pcall(getconnections, inst.OnClientEvent)
                    if ok and cons and #cons > 0 then
                        lines[#lines + 1] = "[RE] " .. r.path
                        for _, c in ipairs(cons) do
                            local f = nil
                            pcall(function() f = c.Function end)
                            lines[#lines + 1] = "    <- " .. (f and srcOf(f) or "(ฟังก์ชันของ Roblox/อ่านไม่ได้)")
                        end
                    end
                end
            elseif type(getcallbackvalue) == "function" then
                local ok, cb = pcall(getcallbackvalue, inst, "OnClientInvoke")
                if ok and cb then
                    lines[#lines + 1] = "[RF] " .. r.path
                    lines[#lines + 1] = "    <- " .. srcOf(cb)
                end
            end
            breathe()
        end
        save()
    end

    if not sb then
        -- 06: แท็ก
        UI.step("data", 0.86, "แท็ก + ผู้เล่น")
        do
            local lines, save = lineWriter("06_tags.txt", "แท็ก CollectionService (ชื่อแท็ก -> ของที่ติด)")
            local CS = game:GetService("CollectionService")
            local ok, tags = pcall(function() return CS:GetAllTags() end)
            if ok and tags then
                table.sort(tags)
                for _, tag in ipairs(tags) do
                    local okT, items = pcall(function() return CS:GetTagged(tag) end)
                    items = okT and items or {}
                    lines[#lines + 1] = ("[%s]  %d ชิ้น"):format(tag, #items)
                    for i, it in ipairs(items) do
                        if i > 15 then lines[#lines + 1] = "    … อีก " .. (#items - 15); break end
                        lines[#lines + 1] = "    " .. path(it) .. " (" .. it.ClassName .. ")" .. attrs(it)
                    end
                    breathe()
                end
            else
                lines[#lines + 1] = "อ่านแท็กไม่ได้"
            end
            save()
        end
        -- 07: ผู้เล่นทุกคน
        do
            local lines, save = lineWriter("07_players.txt", "ผู้เล่นในเซิร์ฟ (เฉพาะที่เกมเปิดให้ทุกคนเห็น)")
            for _, pl in ipairs(Players:GetPlayers()) do
                lines[#lines + 1] = ("%s (@%s) id=%d%s%s"):format(pl.DisplayName, pl.Name, pl.UserId, pl == LocalPlayer and "  <- เรา" or "", attrs(pl))
                local ls = pl:FindFirstChild("leaderstats")
                if ls then for _, v in ipairs(ls:GetChildren()) do lines[#lines + 1] = "    " .. v.Name .. valueOf(v) end end
                if pl.Character then lines[#lines + 1] = "    ตัวละคร" .. attrs(pl.Character) end
                breathe()
            end
            save()
        end
        -- 08: ไอดีเสียง / ท่าทาง / รูป
        UI.step("data", 0.9, "ไอดีเสียง / รูป")
        do
            local lines, save = lineWriter("08_assets.txt", "ไอดีไฟล์ที่ใช้ในเกม (ไอดี  xจำนวนที่ใช้  ตัวอย่างที่อยู่)")
            local groups = { Sound = {}, Animation = {}, Image = {} }
            local KIND = { Sound = { "Sound", "SoundId" }, Animation = { "Animation", "AnimationId" }, ImageLabel = { "Image", "Image" }, ImageButton = { "Image", "Image" }, Decal = { "Image", "Texture" }, Texture = { "Image", "Texture" } }
            for _, inst in ipairs(everything) do
                local k = KIND[inst.ClassName]
                if k then
                    local ok, id = pcall(function() return inst[k[2]] end)
                    if ok and type(id) == "string" and id ~= "" then
                        local e = groups[k[1]][id]
                        if e then e.n = e.n + 1 else groups[k[1]][id] = { id = id, n = 1, at = path(inst) } end
                    end
                end
                breathe()
            end
            for _, kind in ipairs({ "Sound", "Animation", "Image" }) do
                local arr = {}
                for _, e in pairs(groups[kind]) do arr[#arr + 1] = e end
                table.sort(arr, function(a, b) if a.n ~= b.n then return a.n > b.n end return a.id < b.id end)
                lines[#lines + 1] = ("## %s (%d)"):format(kind, #arr)
                for i, e in ipairs(arr) do
                    if i > 2000 then lines[#lines + 1] = "… ตัดไว้แค่นี้"; break end
                    lines[#lines + 1] = ("%s  x%d  %s"):format(e.id, e.n, e.at)
                end
                lines[#lines + 1] = ""
            end
            save()
        end
        out("")
    end
    UI.step("data", 0.93, "หาค่าที่ซ่อนในโค้ด")
    scanHidden(function(f) UI.step("data", 0.93 + 0.07 * f, "หาค่าที่ซ่อนในโค้ด") end)
    UI.step("data", 1, ("%d โมดูล"):format(JOB.modules))

    ---------------------------------------------------------------- สคริปต์
    UI.step("code", 0, "รวบรวมสคริปต์")
    local scripts, seenScript, running = {}, {}, {}
    local function add(inst)
        if typeof(inst) ~= "Instance" or seenScript[inst] or not SCRIPT_CLASS[inst.ClassName] then return end
        seenScript[inst] = true
        local name = path(inst)
        if not skip(name) and (not sb or hasWord(name)) then scripts[#scripts + 1] = { inst = inst, path = name } end
    end
    for _, inst in ipairs(everything) do add(inst); breathe() end
    if type(getnilinstances) == "function" then
        pcall(function() for _, s in ipairs(getnilinstances()) do add(s) end end)
    end
    if type(getrunningscripts) == "function" then -- ตัวที่กำลังทำงาน (รวมตัวที่ถูกย้ายไปซ่อน/ไม่มีพ่อ)
        pcall(function() for _, s in ipairs(getrunningscripts()) do if typeof(s) == "Instance" then running[s] = true; add(s) end end end)
    end
    table.sort(scripts, function(a, b) return a.path < b.path end)
    out("==== สคริปต์ (" .. #scripts .. ")" .. (canDecompile and "" or "  * ตัวรันนี้ decompile ไม่ได้ มีแค่รายชื่อ"))
    local nRun = 0
    for _, s in ipairs(scripts) do
        local isOn = running[s.inst]
        if isOn then nRun = nRun + 1 end
        out(s.inst.ClassName .. "  " .. s.path .. (isOn and "  [กำลังทำงาน]" or ""))
    end
    out(type(getrunningscripts) == "function" and ("(กำลังทำงานอยู่ %d ตัว)"):format(nRun) or "(ตัวรันนี้ไม่มี getrunningscripts ดูไม่ได้ว่าตัวไหนกำลังทำงาน)")
    JOB.scripts = #scripts

    -- โค้ดบรรทัดไหนส่ง Remote ไหน (หลักฐานจากโค้ดอย่างเดียว ไม่ได้ยืนยันว่ารันจริง)
    -- กวาดคำในโค้ดรอบเดียวแล้วเทียบกับรายชื่อ Remote (เดิมค้นทั้งไฟล์ซ้ำทุก Remote เกมที่มี Remote เยอะค้างยาว)
    local byName, calls = {}, {}
    for _, r in ipairs(remotes) do byName[r.name] = byName[r.name] or {}; table.insert(byName[r.name], r.path) end
    local function mentioned(text)
        local hit, list = {}, {}
        for _, pattern in ipairs({ "%.([%a_][%w_]*)", '"([^"\n]+)"', "'([^'\n]+)'" }) do
            for word in string.gmatch(text, pattern) do
                if byName[word] and not hit[word] then
                    hit[word] = true
                    for _, p in ipairs(byName[word]) do list[#list + 1] = p end
                end
                breathe()
            end
        end
        table.sort(list)
        return list
    end
    local function mapCalls(item, code)
        if not (string.find(code, "FireServer", 1, true) or string.find(code, "InvokeServer", 1, true)) then return end
        local lines, sets = {}, {}
        for line in string.gmatch(code .. "\n", "(.-)\n") do
            lines[#lines + 1] = line
            local name, value = string.match(line, "^%s*local%s+([%w_]+)%s*=%s*(.+)")
            if not name then name, value = string.match(line, "^%s*([%w_]+)%s*=%s*(.+)") end
            if name then sets[name] = sets[name] or {}; table.insert(sets[name], { #lines, value }) end -- ตัวแปรนี้ถูกตั้งค่าบรรทัดไหนบ้าง
            breathe()
        end
        local everywhere
        for n, line in ipairs(lines) do
            for _, method in ipairs({ "FireServer", "InvokeServer" }) do
                if string.find(line, method, 1, true) and not string.match(line, "^%s*%-%-") then
                    local context = {}
                    for j = math.max(1, n - 2), math.min(#lines, n + 4) do context[#context + 1] = j .. ": " .. lines[j] end
                    local receiver = string.match(line, "([%w_%.]+)%s*:%s*" .. method .. "%s*%(")
                    local evidence = line
                    local alias, bound = receiver and string.match(receiver, "^([%w_]+)$"), n - 1
                    for _ = 1, 8 do -- ไล่ตัวแปรย้อนขึ้นไปว่าเอามาจาก Remote ไหน
                        local found
                        for k = #(alias and sets[alias] or {}), 1, -1 do if sets[alias][k][1] <= bound then found = sets[alias][k]; break end end
                        if not found then break end
                        evidence = evidence .. "\n" .. found[2]
                        context[#context + 1] = "binding " .. found[1] .. ": " .. lines[found[1]]
                        alias, bound = string.match(found[2], "^%s*([%w_]+)%s*;?%s*$"), found[1] - 1
                    end
                    local near = mentioned(evidence)
                    if #near == 0 then everywhere = everywhere or mentioned(code) end
                    calls[#calls + 1] = { script = item.path, line = n, method = method, receiver = receiver or "dynamic",
                        evidence = #near > 0 and "call / simple alias evidence" or "same-source candidates only",
                        candidates = #near > 0 and near or everywhere, context = table.concat(context, "\n") }
                end
            end
            breathe()
        end
    end

    pcall(writefile, ROOT .. "/00_index.txt", table.concat(index, "\n")) -- เขียนไว้ก่อน เผื่อเกมหลุดตอนถอดโค้ด
    local codeAt, names, codeOf = {}, {}, {} -- โค้ดอยู่ไฟล์ไหนบรรทัดไหน / ชื่อตัวแปรที่ซ่อน / ไฟล์แคชของโค้ดรอบนี้
    local oldCache
    if canDecompile then
        -- แคชโค้ดที่ถอดแล้ว (ใช้ร่วมกับของ v3): สคริปต์ที่ไม่เปลี่ยน อ่านจากไฟล์ ไม่ต้องถอดใหม่
        ensureFolder(BASE)
        ensureFolder(BASE .. "/cache_v3")
        local cache = readJSON(BASE .. "/resume_v3.json") or readJSON(BASE .. "/resume_v3.previous.json")
        if not cache or cache.version ~= 3 or type(cache.entries) ~= "table" then cache = { version = 3, entries = {} } end
        breathe()
        oldCache = cache
        local fresh, fromCache, failed = 0, 0, 0
        local firstWith, cutNames, sameCount, cutBytes = {}, {}, 0, 0
        local function saveCache() if fresh > 0 then fresh = 0; writeJSON(BASE .. "/resume_v3.json", cache) end end
        JOB.onEnd[#JOB.onEnd + 1] = saveCache
        local fileNo, buf, size, row = 1, {}, 0, 1
        local function flush()
            if #buf == 0 then return end
            local name = "scripts_" .. fileNo .. ".txt"
            put(name, table.concat(buf))
            out(name .. " = " .. size .. " bytes")
            fileNo, buf, size, row = fileNo + 1, {}, 0, 1
        end
        JOB.onEnd[#JOB.onEnd + 1] = flush
        for i, item in ipairs(scripts) do
            local key
            if type(getscripthash) == "function" then
                local ok, h = pcall(getscripthash, item.inst)
                if ok and type(h) == "string" and h ~= "" then key = item.inst.ClassName .. "\0" .. item.path .. "\0" .. h end
            end
            local code, mark
            local e = CONFIG.resume and key and cache.entries[key]
            if type(e) == "table" and type(e.file) == "string" and string.match(e.file, "^[%w_]+%.lua$") and type(e.digest) == "string" then
                local ok, text = pcall(readfile, BASE .. "/cache_v3/" .. e.file)
                if ok and type(text) == "string" and #text == tonumber(string.match(e.digest, "_(%d+)$")) then -- ยาวตรงกับที่จดไว้ = ไฟล์ไม่เสีย
                    code, mark, fromCache = text, e.digest, fromCache + 1
                end
            end
            if not code then
                local ok, finished = false, false
                local result
                local thread = task.spawn(function() ok, result = pcall(decompile, item.inst); finished = true end)
                local limit = os.clock() + CONFIG.decompileTimeout
                while not finished and os.clock() < limit do pause() end
                if not finished then pcall(task.cancel, thread); result = "decompile timed out" end
                if finished and ok and type(result) == "string" then
                    code, mark = result, digest(result)
                    if key then
                        local name = digest(key) .. "_" .. mark .. ".lua"
                        if pcall(writefile, BASE .. "/cache_v3/" .. name, code) then
                            cache.entries[key] = { file = name, digest = mark }
                            fresh = fresh + 1
                            if fresh >= 60 then saveCache() end
                        end
                    end
                else
                    failed = failed + 1
                    result = "-- Could not decompile: " .. string.gsub(tostring(result), "[\r\n]", " ")
                end
                item.failed = not code and result
            end
            if not sb then snapshot["script | " .. clean(item.path)] = mark or "<unavailable>" end
            breathe()
            if code then mapCalls(item, code) end
            if code and CONFIG.functions then
                wire = wire or ABLE.wires(info.remotes)
                if not EX.library(item.path, code) then ABLE.learn(item.path, code, wire, info.calls, info.late) end
            end
            if code and found and found.need[item.path] and not names[item.path] then names[item.path] = EX.names(code) end
            breathe()
            local shown = code or item.failed
            if code and CONFIG.trimCode then
                if EX.library(item.path, code) then
                    cutNames[#cutNames + 1] = item.path
                    shown = nil
                elseif #code > 200 and firstWith[mark] then
                    shown = "-- โค้ดเหมือน " .. firstWith[mark] .. " ทุกตัวอักษร"
                    sameCount = sameCount + 1
                else
                    shown = EX.trim(code)
                    firstWith[mark] = item.path
                end
                cutBytes = cutBytes + #code - #(shown or "")
            end
            if code then codeOf[item.path] = { class = item.inst.ClassName, mark = mark } end
            if shown then
                local block = "\n-- ==== " .. item.path .. " (" .. item.inst.ClassName .. ")" .. (running[item.inst] and " [running]" or "") .. "\n" .. shown .. "\n"
                if size + #block > CONFIG.chunkSize then flush() end -- ไฟล์เดียวใหญ่เกินก็ไม่ตัดกลางสคริปต์
                local where = "scripts_" .. fileNo .. ".txt:" .. (row + 1)
                codeAt[item.path] = codeAt[item.path] or where
                info.code[#info.code + 1] = { path = item.path, where = where, size = #shown }
                row = row + EX.rows(block)
                buf[#buf + 1] = block
                size = size + #block
            end
            UI.step("code", i / (#scripts + 1), ("%d/%d%s"):format(i, #scripts, fromCache > 0 and (" • จำไว้แล้ว " .. fromCache) or ""))
            breathe()
        end
        flush()
        saveCache()
        if CONFIG.trimCode then
            info.cutNote = ("ตัดออก %s: ไลบรารี %d ตัว โค้ดซ้ำ %d ตัว ข้อมูลดิบยาวๆ"):format(sizeText(cutBytes), #cutNames, sameCount)
            out(info.cutNote .. " (อยากได้ครบ ตั้ง getgenv().DumpConfig = { trimCode = false } ก่อนรัน)")
            if #cutNames > 0 then out("  ไลบรารีที่ตัด: " .. table.concat(cutNames, ", ")) end
        end
        out("decompile failures: " .. failed)
        out("resumed from cache: " .. fromCache)
        JOB.failed = failed
    end
    UI.step("code", 1, ("%s สคริปต์"):format(commas(#scripts)))

    ---------------------------------------------------------------- 15-16: ค่าที่ซ่อน + ข้อมูลของเรา
    UI.step("diff", 0, "ค่าที่ซ่อนในโค้ด")
    if CONFIG.hidden then EX.try("15_hidden.txt / 16_mydata.txt", function()
        if found then
            local all = found.tables
            if sb then -- แบบ Summon/Battle: เขียนเฉพาะของสคริปต์ที่เกี่ยว (แต่ยังหาข้อมูลของเราจากทุกสคริปต์)
                local some, singles = {}, {}
                for _, t in ipairs(all) do if hasWord(t.src) then some[#some + 1] = t end; breathe() end
                for _, t in ipairs(found.scalars) do if hasWord(t.src) then singles[#singles + 1] = t end; breathe() end
                found.tables, found.scalars = some, singles
            end
            local text, count = EX.hiddenText(found, names, function(src) return codeAt[src] end)
            breathe()
            put("15_hidden.txt", text)
            breathe()
            info.notes["15_hidden.txt"] = ("เจอ %d ตาราง"):format(count)
            found.tables = all
        else
            info.notes["15_hidden.txt"] = false
            out("15_hidden.txt = ไม่มี (" .. tostring(hiddenWhy) .. ")")
        end
        JOB.mine = EX.findMine(found, modules)
        if #JOB.mine > 0 then
            put("16_mydata.txt", EX.mineText(JOB.mine))
            info.notes["16_mydata.txt"] = "อยู่ที่ " .. JOB.mine[1].label
        end
        out("15_hidden.txt / 16_mydata.txt = " .. (info.notes["15_hidden.txt"] or "ไม่มี") .. " • " .. (info.notes["16_mydata.txt"] or "หาข้อมูลของเราไม่เจอ"))
        breathe()
    end) end

    ---------------------------------------------------------------- สรุป
    UI.step("diff", 0.15, "หาว่าโค้ดไหนส่ง Remote")
    do
        local lines = { "โค้ดบรรทัดไหนส่ง Remote ไหน: เดาจากโค้ดอย่างเดียว (candidate) ไม่ได้ยืนยันว่ารันจริง",
            "ค่าที่ส่งจริงตอนเล่น ดูใน 12_remote_trace.txt", "" }
        local byRemote = {}
        for _, c in ipairs(calls) do
            lines[#lines + 1] = c.script .. ":" .. c.line .. " | " .. c.method
            lines[#lines + 1] = "Receiver: " .. c.receiver .. " | " .. c.evidence
            lines[#lines + 1] = "Candidates: " .. (#c.candidates > 0 and table.concat(c.candidates, ", ") or "UNRESOLVED / dynamic / alias")
            lines[#lines + 1] = c.context .. "\n"
            for _, r in ipairs(c.candidates) do byRemote[r] = byRemote[r] or {}; table.insert(byRemote[r], c.script .. ":" .. c.line) end
            breathe()
        end
        lines[#lines + 1] = "==== Remote -> จุดที่น่าจะส่ง"
        for _, r in ipairs(remotes) do
            if r.wanted then lines[#lines + 1] = r.path .. " -> " .. (byRemote[r.path] and table.concat(byRemote[r.path], ", ") or "ไม่เจอในโค้ด") end
            breathe()
        end
        put("11_remote_calls.txt", table.concat(lines, "\n"))
        out("11_remote_calls.txt = โค้ดที่ส่ง Remote " .. #calls .. " จุด")
    end

    ---------------------------------------------------------------- เทียบกับครั้งก่อน
    if not sb then
        UI.step("diff", 0.25, "อ่านดัมป์ครั้งก่อน")
        local meta = readJSON(BASE .. "/snapshot_v4.json")
        local old, oldTime
        if meta and type(meta.parts) == "number" then
            old, oldTime = {}, meta.time
            for i = 1, meta.parts do
                for k, v in pairs(readJSON(BASE .. "/snapshot_v4_" .. i .. ".json") or {}) do old[k] = v end
                breathe()
            end
        else -- ครั้งแรกหลังอัปเดต: ใช้ของ v3 ที่มีอยู่
            meta = readJSON(BASE .. "/snapshot_latest.json")
            if meta and type(meta.entries) == "table" then old, oldTime = meta.entries, meta.time end
        end
        breathe()
        local diff = { "เทียบกับดัมป์ครั้งก่อน" .. (oldTime and (" (" .. tostring(oldTime) .. ")") or "") .. " • เฉพาะของที่เครื่องเราเห็น",
            "\"หายไป\" อาจแค่ยังไม่โหลด / คนละเซิร์ฟ ไม่ได้แปลว่าเกมลบเสมอไป", "" }
        local added, changed, gone = 0, 0, 0
        if not old then
            diff[#diff + 1] = "ยังไม่มีดัมป์ครั้งก่อนให้เทียบ เก็บครั้งนี้ไว้แล้ว ครั้งหน้าจะบอกได้ว่าเกมเปลี่ยนอะไร"
        else
            UI.step("diff", 0.45, "เทียบกับครั้งก่อน")
            -- ตารางในโมดูล -> ที่อยู่ของแต่ละค่า (Rates.Common = 70) เทียบทีละค่า บอกเฉพาะที่เปลี่ยน
            local function flat(text)
                local map, order, stack = {}, {}, {}
                for line in string.gmatch(text, "[^\n]+") do
                    local pad, key, val = string.match(line, "^(%s*)(.-) = (.*)$")
                    if key then
                        local d = #pad // 2
                        stack[d] = key
                        if val ~= "{" then
                            local names = {}
                            for j = 1, d - 1 do names[j] = stack[j] or "?" end
                            names[#names + 1] = key
                            local p = table.concat(names, ".")
                            if map[p] == nil then order[#order + 1] = p end
                            map[p] = string.gsub(val, ",$", "")
                        end
                    end
                    breathe()
                end
                return map, order
            end
            -- ไม่ใช่การอัปเดตของเกม: ของ Roblox เอง (v3 เคยเก็บ) และผู้เล่นคนอื่นที่เข้าออกเซิร์ฟ
            local me = "Players." .. LocalPlayer.Name
            local function matters(k)
                local name = string.match(k, "^%w+ | (.*)$") or k
                if CONFIG.skipRoblox and ROBLOX_SERVICE[string.match(name, "^[^%. ]+") or ""] then return false end
                return string.sub(name, 1, 8) ~= "Players." or string.sub(name, 1, #me) == me
            end
            local ORDER = { remote = "1", module = "2", script = "3", value = "4", attribute = "5" } -- เรื่องสำคัญขึ้นก่อน
            -- หาเฉพาะที่ต่างก่อน แล้วค่อยเรียงเฉพาะพวกนั้น (เรียงทั้งหมดหลายหมื่นรายการทีเดียว เกมสะดุด)
            local list = {}
            local function note(kind, k)
                list[#list + 1] = { kind = kind, key = k, rank = (kind == "หายไป" and "9" or "0") .. (ORDER[string.match(k, "^%w+") or ""] or "9") .. k }
            end
            local codeChanged, codeNew, codeGone = {}, {}, {} -- โค้ดที่ต่าง เทียบทีละบรรทัดต่อท้ายไฟล์
            local seen, total = 0, #everything
            for k, v in pairs(snapshot) do
                local before = old[k]
                if before ~= clean(v) and matters(k) then note(before == nil and "เพิ่ม" or "เปลี่ยน", k) end
                seen = seen + 1
                if seen % 1000 == 0 then UI.step("diff", 0.45 + 0.15 * math.min(1, seen / total)) end
                breathe()
            end
            for k in pairs(old) do
                if snapshot[k] == nil and matters(k) then note("หายไป", k) end
                breathe()
            end
            sortBig(list, function(a, b) return a.rank < b.rank end)
            EX.try("รวมของที่เปลี่ยนเป็นกลุ่ม", function() EX.bundle(list) end)
            for _, item in ipairs(list) do
                local k = item.key
                if item.bundle then
                    if item.kind == "หายไป" then gone = gone + 1 elseif item.kind == "เพิ่ม" then added = added + 1 else changed = changed + 1 end
                    if item.bundle ~= "" then diff[#diff + 1] = item.bundle end
                elseif item.kind == "หายไป" then
                    gone = gone + 1
                    diff[#diff + 1] = "หายไป " .. k
                    if string.sub(k, 1, 9) == "script | " then codeGone[#codeGone + 1] = { path = string.sub(k, 10), mark = tostring(old[k]) } end
                elseif item.kind == "เพิ่ม" and string.sub(k, 1, 9) == "script | " then
                    added = added + 1
                    diff[#diff + 1] = "เพิ่ม " .. k
                    codeNew[#codeNew + 1] = { path = string.sub(k, 10), mark = snapshot[k] }
                elseif item.kind == "เพิ่ม" then
                    local v = clean(snapshot[k])
                    added = added + 1
                    diff[#diff + 1] = "เพิ่ม " .. k .. (#v <= 2000 and (" = " .. v) or (" (ยาว " .. #v .. " ตัวอักษร ดูใน 04_data)"))
                else
                    local v, before = clean(snapshot[k]), tostring(old[k])
                    changed = changed + 1
                    if string.sub(k, 1, 6) == "module" then
                        diff[#diff + 1] = "เปลี่ยน " .. k
                        local a, orderA = flat(before)
                        local b, orderB = flat(v)
                        local shown = 0
                        local function line(text) shown = shown + 1; if shown <= 400 then diff[#diff + 1] = text end end
                        for _, p in ipairs(orderB) do
                            if a[p] == nil then line("    + " .. p .. " = " .. b[p]) elseif a[p] ~= b[p] then line("    ~ " .. p .. ": " .. a[p] .. "  ->  " .. b[p]) end
                            breathe()
                        end
                        for _, p in ipairs(orderA) do if b[p] == nil then line("    - " .. p .. " = " .. a[p]) end; breathe() end
                        if shown > 400 then diff[#diff + 1] = "    ... อีก " .. (shown - 400) .. " ค่า" end
                        if shown == 0 then diff[#diff + 1] = #orderB == 0 and ("    เดิม " .. cut(before, 300) .. "\n    ใหม่ " .. cut(v, 300)) or "    (ลำดับ/รูปแบบเปลี่ยน ค่าเท่าเดิม)" end
                    elseif string.sub(k, 1, 6) == "script" then
                        diff[#diff + 1] = "เปลี่ยน " .. k .. "  (โค้ดถูกแก้)"
                        codeChanged[#codeChanged + 1] = { path = string.sub(k, 10), mark = v, before = before }
                    else
                        diff[#diff + 1] = "เปลี่ยน " .. k .. "\n    เดิม " .. before .. "\n    ใหม่ " .. v
                    end
                end
                breathe()
            end
            table.insert(diff, 3, ("เพิ่ม %d • เปลี่ยน %d • หายไป %d"):format(added, changed, gone))
            if #codeChanged + #codeNew > 0 then
                EX.try("เทียบโค้ดทีละบรรทัด", function()
                    EX.codeChanges(diff, codeChanged, codeNew, codeGone, oldCache, function(p) return codeAt[p] end, function(f) UI.step("diff", 0.6 + 0.15 * f, "เทียบโค้ดทีละบรรทัด") end)
                end)
            end
            JOB.changes = ("เพิ่ม %d เปลี่ยน %d หาย %d"):format(added, changed, gone)
        end
        put("13_changes.txt", table.concat(diff, "\n"))
        out("13_changes.txt = เทียบกับครั้งก่อน" .. (JOB.changes and (": " .. JOB.changes) or ": ยังไม่มีให้เทียบ"))
        breathe()
        -- เก็บครั้งนี้ไว้เทียบครั้งหน้า แบ่งเป็นไฟล์เล็กๆ (เดิมก้อนเดียวหลาย MB เขียนทีเกมค้าง)
        UI.step("diff", 0.75, "จำไว้เทียบครั้งหน้า")
        ensureFolder(BASE)
        local part, size, parts, okAll = {}, 0, 0, true
        local function flushPart()
            if next(part) == nil then return end
            parts = parts + 1
            okAll = writeJSON(BASE .. "/snapshot_v4_" .. parts .. ".json", part) and okAll
            part, size = {}, 0
            breathe()
        end
        for k, v in pairs(snapshot) do
            part[k] = clean(v)
            size = size + #k + #v
            if size > 300000 then flushPart() end
        end
        flushPart()
        if okAll then writeJSON(BASE .. "/snapshot_v4.json", { version = 4, parts = parts, placeVersion = tostring(game.PlaceVersion), time = os.date("%Y-%m-%d %H:%M") }) end
    end
    UI.step("diff", 1, JOB.changes or "")
end

---------------------------------------------------------------- จับ Remote หลังดัมป์
local function record(mode, seconds)
    JOB.stage = "จับ Remote"
    UI.show("rec", 14 + 131 + PAD)
    UI.fold(true) -- ย่อเหลือแถบเดียว จะได้เห็นเกมแล้วกดปุ่มได้
    if UI.gui and not UI.moved then tween(UI.win, 0.4, { Position = UDim2.new(0.5, 0, 0, 8) }) end
    REC.start(seconds, mode == "sb", JOB.pool)
    if CONFIG.actions then EX.try("17_actions.txt", ACT.start) end
    local savedAt = os.clock()
    local function text() return REC.text(("จับจริง %.0f วินาที"):format(math.min(seconds, os.clock() - REC.t0))) end
    while os.clock() < REC.untilT and not JOB.stop do
        local left = REC.untilT - os.clock()
        UI.sub(("เหลือ %s • ส่ง %s รับ %s"):format(clock(left), commas(REC.sent), commas(REC.got)))
        UI.bar(1 - left / seconds)
        if UI.gui then
            UI.sent.Text, UI.got.Text = commas(REC.sent), commas(REC.got)
            UI.lastRemote.Text = REC.note or (REC.last and ("คำสั่งล่าสุด: " .. REC.last)) or "ยังไม่มีคำสั่ง"
            local a = ACT.last
            UI.lastPress.Text = a and (a.kind .. " \"" .. a.text .. "\"") or "ยังไม่ได้กดปุ่ม"
        end
        if os.clock() - savedAt > 10 then -- เซฟเป็นระยะ เผื่อเกมหลุดกลางทาง
            savedAt = os.clock()
            pcall(writefile, ROOT .. "/12_remote_trace.txt", text())
        end
        task.wait(0.25)
    end
    if CONFIG.actions then EX.try("17_actions.txt", ACT.finish) end
    REC.finish()
    if not UI.closed then JOB.stop = nil end -- กด "พอแล้ว" = หยุดจับ ไม่ใช่หยุดเขียนไฟล์
    put("12_remote_trace.txt", text())
    if CONFIG.actions then
        EX.try("17_actions.txt", function()
            local actions, n = ACT.text()
            put("17_actions.txt", actions)
            JOB.actionNote = ("กด %d ครั้ง จับคู่กับคำสั่งได้ %d ปุ่ม"):format(#ACT.list, n)
        end)
    end
    JOB.trace = REC.sent + REC.got
end

---------------------------------------------------------------- ตัวคุมงาน
local function run()
    if JOB.running then return end
    local mode, seconds, name = CONFIG.mode, CONFIG.recordSeconds, JOB.placeName
    if mode == "remote" and seconds <= 0 then seconds = 120 end
    table.clear(JOB)
    JOB.running, JOB.placeName, JOB.files, JOB.bytes, JOB.stage = true, name, 0, 0, "เริ่ม"
    JOB.onEnd, JOB.modules, JOB.scripts, JOB.made, JOB.mine = {}, 0, 0, {}, {}
    local t0 = os.clock()
    sliceAt = t0
    UI.prepare(mode)
    UI.show(mode == "remote" and "rec" or "run", mode == "remote" and 14 + 131 + PAD or 14 + UI.runHeight + PAD)
    UI.recording(false)
    task.spawn(function()
        while JOB.running and UI.gui do UI.timer.Text = clock(os.clock() - t0); task.wait(0.5) end
    end)
    local function guard(fn)
        return xpcall(fn, function(e) return e == STOP and STOP or tostring(e) .. "\n" .. debug.traceback() end)
    end
    local ok, err = guard(function()
        ensureFolder("GameDump")
        local base = "GameDump/" .. placeId .. "_" .. os.date("%m%d_%H%M") .. (mode == "sb" and "_SB" or mode == "remote" and "_REMOTE" or "")
        local n = 1
        ROOT = base
        while type(isfolder) == "function" and isfolder(ROOT) do n = n + 1; ROOT = base .. "_" .. n end
        ensureFolder(ROOT)
        if CONFIG.intercept then saveIntercepted() end
        dump(mode)
    end)
    local stopped = not ok and err == STOP
    if (ok or stopped) and not UI.closed then JOB.stop = nil end
    if ok and seconds > 0 and CONFIG.recordRemotes and not JOB.stop then
        UI.recording(true)
        ok, err = guard(function() record(mode, seconds) end)
        if not ok and err == STOP then ok = true end -- กด "พอแล้ว" ตอนกำลังเริ่มจับ
        REC.finish()
        if not UI.closed then JOB.stop = nil end
    end
    for i = #JOB.onEnd, 1, -1 do pcall(JOB.onEnd[i]) end -- เขียนส่วนที่ค้าง + สรุป (หยุดกลางทางก็ยังได้ไฟล์)
    JOB.onEnd = nil
    if CONFIG.intercept then saveIntercepted() end
    local bad = not ok and not stopped and (string.match(tostring(err), "^[^\n]*")) or nil -- บรรทัดแรก = สาเหตุ
    local stage, broken = JOB.stage, JOB.broken
    if bad or broken then
        if bad then log("พังตอน " .. stage .. ": " .. tostring(err)) end
        local text = "GameDump " .. VERSION .. (bad and ("\nพังตอน " .. stage .. "\n" .. tostring(err)) or "") .. (broken and ("\nส่วนเสริมที่พัง (ข้ามไป):\n" .. table.concat(broken, "\n")) or "")
        if ROOT then pcall(put, "error.txt", text) else pcall(writefile, "GameDump/error.txt", text) end
    end
    local took = clock(os.clock() - t0)
    local info = { bad = bad, warn = stopped, path = ROOT or "GameDump", folder = ROOT }
    if bad then
        info.title, info.sub = "ดัมป์พังตอน " .. stage, "แคปหน้านี้ส่งมาได้เลย • ไฟล์ที่ได้ก่อนพังยังใช้ได้"
    elseif stopped then
        info.title, info.sub = "หยุดแล้ว", "บันทึกเท่าที่ได้ • " .. took
    else
        info.title = "ดัมป์เสร็จแล้ว"
        info.sub = "ใช้เวลา " .. took .. (JOB.changes and (" • เทียบครั้งก่อน: " .. JOB.changes) or "") .. ((JOB.failed or 0) > 0 and (" • ถอดไม่ได้ " .. JOB.failed) or "") .. (broken and (" • มี " .. #broken .. " ส่วนพัง") or "")
        info.warn = broken ~= nil
    end
    info.stats = mode == "remote" and { { "ส่งไป", commas(REC.sent or 0) }, { "ส่งมา", commas(REC.got or 0) }, { "ไฟล์", tostring(JOB.files) } }
        or { { "สคริปต์", commas(JOB.scripts) }, { "ไฟล์", tostring(JOB.files) }, { "ขนาดรวม", sizeText(JOB.bytes) } }
    log(info.title .. " • " .. info.sub .. " • " .. info.path)
    JOB.pool, JOB.mine, REC.rows, REC.stat, ACT.list = nil, nil, {}, {}, {}
    JOB.running = false
    if not UI.closed then UI.finish(info) end
end

---------------------------------------------------------------- เริ่ม
if type(writefile) ~= "function" or type(makefolder) ~= "function" then
    notify("ตัวรันนี้ไม่มี writefile / makefolder เซฟไฟล์ไม่ได้")
    return
end
assert(LocalPlayer, "ต้องรันฝั่งผู้เล่น หลังเข้าเกมแล้ว")
shared.__GameDumpV4 = UI
task.spawn(function() -- ชื่อเกม (ถามเบื้องหลัง ไม่ต้องรอ)
    local ok, info = pcall(function() return game:GetService("MarketplaceService"):GetProductInfo(game.PlaceId) end)
    JOB.placeName = ok and type(info) == "table" and info.Name or "?"
    if UI.gui and UI.page == "start" and JOB.placeName ~= "?" then UI.sub(JOB.placeName .. " • โดย " .. CONFIG.owner) end
end)
local built, why = pcall(UI.build, function() task.spawn(run) end)
if not built then -- เปิดหน้าต่างไม่ได้ ก็ยังดัมป์ได้
    log("เปิดหน้าต่างไม่ได้: " .. tostring(why))
    if UI.gui then pcall(function() UI.gui:Destroy() end); UI.gui = nil end
    notify("เปิดหน้าต่างไม่ได้ ดัมป์ให้เลยแบบไม่มีหน้าต่าง")
    task.spawn(run)
elseif CONFIG.autoStart then
    task.spawn(run)
end
