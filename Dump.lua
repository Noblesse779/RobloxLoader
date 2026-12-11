-- อ่านทั้งระบบของเซิฟ (ฝั่งที่เครื่องเราเห็นได้) แล้วเซฟเป็นไฟล์ไว้ส่งให้ดู
-- ได้: รีโมททั้งหมด, ค่าในตัวผู้เล่น (ของ/เงิน/สถานะ), ปุ่ม E (ProximityPrompt) ในแมพ,
--      โครงสร้างแมพ, โค้ดสคริปต์ฝั่งเครื่องเรา (decompile) ทั้งหมด
-- ไฟล์อยู่ที่โฟลเดอร์ workspace ของตัวรัน: GameDump/<PlaceId>/
--   00_index.txt      = สรุป (ส่งอันนี้ก่อน)
--   01_storage.txt    = ของใน ReplicatedStorage / ReplicatedFirst / Lighting ทั้งต้นไม้ (ค่าตั้งเกม รายชื่อไอเทม โมเดล ค่า Value และ attribute)
--   02_gui.txt        = หน้าเมนูทั้งหมด: ชื่อปุ่ม ข้อความบนจอ ช่องพิมพ์ รูป (ของเราตอนนี้ + StarterGui)
--   03_map.txt        = แมพแบบละเอียด (ลึกกว่าในไฟล์สรุป + ค่าในโมเดล)
--   04_data.txt       = ค่าข้างในโมดูลข้อมูล (รายชื่อตัว เรทกาชา ราคา ด่าน รางวัล) อ่านง่ายเป็นตาราง (ใหญ่เกิน 2MB แบ่งเป็น 04_data_2.txt, _3 ...)
--   05_handlers.txt   = รีโมทไหน สคริปต์ไหนรับ (เซิร์ฟส่งมาแล้วโค้ดตัวไหนทำงาน)
--   06_tags.txt       = แท็ก CollectionService + ของที่ติดแท็ก
--   07_players.txt    = ผู้เล่นทุกคนในเซิร์ฟ (leaderstats / attribute ที่เกมเปิดให้เห็น)
--   08_assets.txt     = ไอดีเสียง / ท่าทาง (Animation) / รูป ที่ใช้ในเกม
--   09_script_gui.txt = หน้าต่างของสคริปต์ที่เรารันอยู่ (ปุ่ม แท็บ ข้อความ) จาก PlayerGui / gethui / CoreGui
--   10_intercepted.txt = สคริปต์ที่ถูกดักจับผ่าน loadstring / HttpGet (Interceptor)
--   scripts_N.txt     = โค้ด แบ่งไฟล์ละ ~1MB
-- ที่ดัมป์ไม่ได้: โค้ดฝั่งเซิร์ฟ (Roblox ไม่ส่งมา), แมพส่วนที่ยังไม่โหลด (เดินไปใกล้ๆ ก่อนกด)

local CONFIG = {
    chunkSize = 1000000,   -- ขนาดต่อไฟล์โค้ด
    skipRoblox = true,     -- ข้ามสคริปต์มาตรฐานของ Roblox (กล้อง/ควบคุม/แชท) ไฟล์จะเล็กลงมาก
    workspaceDepth = 3,    -- ความลึกของต้นไม้แมพในไฟล์สรุป
    storageDepth = 10,     -- ความลึกของ 01_storage.txt
    mapDepth = 7,          -- ความลึกของ 03_map.txt
    guiDepth = 14,         -- ความลึกของ 02_gui.txt
    sameLimit = 25,        -- ของชื่อซ้ำกันเกินนี้ในโฟลเดอร์เดียว ย่อเป็น "xN"
    maxLines = 150000,     -- บรรทัดสูงสุดต่อไฟล์ (กันไฟล์ใหญ่เกิน)
    streamMap = true,      -- ขอให้เกมโหลดแมพรอบๆ ก่อนดัมป์ (เฉพาะเกมที่โหลดแมพทีละส่วน)
    streamRadius = 2048,   -- โหลดรอบตัวไกลกี่ studs
    streamStep = 512,      -- ระยะห่างแต่ละจุดที่ขอโหลด
    streamMaxPoints = 60,  -- ขอโหลดสูงสุดกี่จุด (จุดละ ~0.5-2 วิ)
    dataDepth = 7,         -- ความลึกของตารางใน 04_data.txt
    dataOnlyLoaded = true, -- อ่านเฉพาะโมดูลที่เกมโหลดไว้แล้ว (ไม่รันโมดูลใหม่ ปลอดภัยกว่า)
    dataChunk = 2000000,   -- 04_data ใหญ่เกินนี้ (ไบต์) แบ่งเป็น 04_data_2.txt, _3 ... (เปิดใน Notepad ไม่ค้าง)
    skipHubGui = true,     -- ข้ามหน้าต่างของสคริปต์/ฮับอื่นที่เปิดค้างอยู่ใน PlayerGui (ไม่ใช่ของเกม) -> ไปอยู่ 09 แทน
    scriptGui = true,      -- 09_script_gui.txt = หน้าต่างของสคริปต์ที่เรารันอยู่ (PlayerGui + gethui / CoreGui)
}

local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer

-- ==========================================
-- Interceptor: ดักจับ loadstring / HttpGet
-- ==========================================
local intercepted = {}
local MAX_INTERCEPT = 200

local function addIntercept(kind, name, content)
    if #intercepted >= MAX_INTERCEPT then return end
    content = tostring(content or "")
    if #content > 2000 then content = string.sub(content, 1, 2000) .. "\n... (ตัดไว้ 2000 ตัวอักษร)" end
    table.insert(intercepted, {
        time = os.date("%H:%M:%S"),
        kind = kind,
        name = name or "unknown",
        content = content
    })
    -- Save debounce (ไม่ให้เขียนไฟล์ถี่เกินไป)
    task.spawn(function()
        if os.clock() - (getgenv().__lastInterceptSave or 0) < 3 then return end
        getgenv().__lastInterceptSave = os.clock()
        task.wait(3)
        if typeof(writefile) == "function" then
            local root = "GameDump/" .. game.PlaceId
            pcall(function()
                if typeof(makefolder) == "function" then
                    if not (typeof(isfolder) == "function" and isfolder("GameDump")) then makefolder("GameDump") end
                    if not (typeof(isfolder) == "function" and isfolder(root)) then makefolder(root) end
                end
                local lines = {"==== ดักจับ loadstring / HttpGet (" .. #intercepted .. " รายการ)", ""}
                for i, item in ipairs(intercepted) do
                    table.insert(lines, string.format("[%s] [%s] %s", item.time, item.kind, item.name))
                    table.insert(lines, item.content)
                    table.insert(lines, "")
                end
                writefile(root .. "/10_intercepted.txt", table.concat(lines, "\n"))
            end)
        end
    end)
end

local function saveIntercepted()
    if #intercepted == 0 then return end
    local root = "GameDump/" .. game.PlaceId
    pcall(function()
        if typeof(makefolder) == "function" then
            if not (typeof(isfolder) == "function" and isfolder("GameDump")) then makefolder("GameDump") end
            if not (typeof(isfolder) == "function" and isfolder(root)) then makefolder(root) end
        end
        local lines = {"==== ดักจับ loadstring / HttpGet (" .. #intercepted .. " รายการ)", ""}
        for i, item in ipairs(intercepted) do
            table.insert(lines, string.format("[%s] [%s] %s", item.time, item.kind, item.name))
            table.insert(lines, item.content)
            table.insert(lines, "")
        end
        writefile(root .. "/10_intercepted.txt", table.concat(lines, "\n"))
    end)
end

local function setupHooks()
    -- Hook loadstring
    local oldLoadstring = loadstring
    if oldLoadstring then
        local success = pcall(function()
            hookfunction(loadstring, function(source, chunkname)
                addIntercept("loadstring", chunkname, source)
                return oldLoadstring(source, chunkname)
            end)
        end)
        if not success then
            pcall(function()
                replaceclosure(loadstring, function(source, chunkname)
                    addIntercept("loadstring", chunkname, source)
                    return oldLoadstring(source, chunkname)
                end)
            end)
        end
    end
    
    -- Hook load
    local oldLoad = load
    if oldLoad then
        pcall(function()
            hookfunction(load, function(script, chunkname, ...)
                addIntercept("load", chunkname, script)
                return oldLoad(script, chunkname, ...)
            end)
        end)
    end
    
    -- Hook game.HttpGet
    local oldHttpGet = game.HttpGet
    if oldHttpGet then
        local success = pcall(function()
            hookfunction(game.HttpGet, function(self, url, ...)
                local result = oldHttpGet(self, url, ...)
                addIntercept("HttpGet", url, result)
                return result
            end)
        end)
        if not success then
            pcall(function()
                replaceclosure(game.HttpGet, function(self, url, ...)
                    local result = oldHttpGet(self, url, ...)
                    addIntercept("HttpGet", url, result)
                    return result
                end)
            end)
        end
    end
    
    -- Hook game.HttpGetAsync
    if game.HttpGetAsync then
        local oldHttpGetAsync = game.HttpGetAsync
        pcall(function()
            hookfunction(game.HttpGetAsync, function(self, url, ...)
                local result = oldHttpGetAsync(self, url, ...)
                addIntercept("HttpGetAsync", url, result)
                return result
            end)
        end)
    end
    print("[Interceptor] ติดตั้ง Hook สำเร็จ")
end

setupHooks()

-- ==========================================

local function notify(text)
    print("[Dump] " .. text)
    pcall(function()
        game:GetService("StarterGui"):SetCore("SendNotification", { Title = "Dump", Text = text, Duration = 5 })
    end)
end

-- ทั้งหมดอยู่ใน main(): พังตรงไหนจะขึ้นแจ้งเตือนบอกบรรทัด ไม่เงียบหาย
local stage = "เริ่ม"
local function main()
if typeof(writefile) ~= "function" then
    notify("ตัวรันนี้ไม่มี writefile เซฟไฟล์ไม่ได้")
    return
end
local canDecompile = typeof(decompile) == "function"

local ROOT = "GameDump/" .. game.PlaceId
pcall(function()
    if typeof(makefolder) == "function" then
        if not (typeof(isfolder) == "function" and isfolder("GameDump")) then makefolder("GameDump") end
        if not (typeof(isfolder) == "function" and isfolder(ROOT)) then makefolder(ROOT) end
    end
end)

-- Save Intercepted ทันทีเมื่อเริ่ม Dump (เผื่อมีของค้างอยู่)
saveIntercepted()

local function path(inst)
    local ok, full = pcall(function() return inst:GetFullName() end)
    return ok and full or tostring(inst)
end

local function fmt(v)
    local t = typeof(v)
    if t == "string" then return string.format("%q", v) end
    if t == "Instance" then return path(v) end
    return tostring(v)
end

local function attrs(inst)
    local ok, a = pcall(function() return inst:GetAttributes() end)
    if not ok or not next(a) then return "" end
    local parts = {}
    for k, v in pairs(a) do parts[#parts + 1] = k .. "=" .. fmt(v) end
    table.sort(parts)
    return "  {" .. table.concat(parts, ", ") .. "}"
end

local index = {}
local function out(line) index[#index + 1] = line end
-- นับบรรทัดจริง (บางช่องมีหลายบรรทัดในตัว เช่น ตารางใน 04_data)
local function countLines(lines)
    local n = 0
    for _, l in ipairs(lines) do
        local _, nl = string.gsub(l, "\n", "")
        n += nl + 1
    end
    return n
end

---------------------------------------------------------------- ข้อมูลเกม
stage = "ข้อมูลเกม"
local placeName = "?"
pcall(function()
    placeName = game:GetService("MarketplaceService"):GetProductInfo(game.PlaceId).Name
end)
out("==== เกม")
out("ชื่อ: " .. placeName)
out("PlaceId: " .. game.PlaceId .. "  GameId: " .. game.GameId .. "  JobId: " .. game.JobId)
out("ผู้เล่นในเซิฟ: " .. #Players:GetPlayers())
pcall(function()
    local ex = typeof(identifyexecutor) == "function" and table.concat({ identifyexecutor() }, " ") or "?"
    out("ดัมป์เมื่อ: " .. os.date("%Y-%m-%d %H:%M:%S") .. "  ตัวรัน: " .. ex .. "  decompile: " .. (typeof(decompile) == "function" and "ได้" or "ไม่ได้"))
end)
out("")


---------------------------------------------------------------- โหลดแมพรอบๆ ก่อน (เกมที่ StreamingEnabled)
stage = "โหลดแมพ"
pcall(function()
    if not (CONFIG.streamMap and workspace.StreamingEnabled) then return end
    local root = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
    local center = root and root.Position or Vector3.zero
    local pts = { center }
    -- จุดสำคัญที่รู้อยู่แล้ว (จุดเกิด) + ตารางรอบตัว ไล่จากใกล้ไปไกล
    for _, d in ipairs(workspace:GetDescendants()) do
        if d:IsA("SpawnLocation") then pts[#pts + 1] = d.Position end
    end
    local R, st = CONFIG.streamRadius, CONFIG.streamStep
    local grid = {}
    for x = -R, R, st do
        for z = -R, R, st do
            if x ~= 0 or z ~= 0 then grid[#grid + 1] = center + Vector3.new(x, 0, z) end
        end
    end
    table.sort(grid, function(a, b) return (a - center).Magnitude < (b - center).Magnitude end)
    for _, g in ipairs(grid) do pts[#pts + 1] = g end
    local n = math.min(#pts, CONFIG.streamMaxPoints)
    notify("เกมนี้โหลดแมพทีละส่วน กำลังขอโหลดรอบๆ " .. n .. " จุด...")
    for i = 1, n do
        pcall(function() LocalPlayer:RequestStreamAroundAsync(pts[i], 5) end)
        if i % 10 == 0 then notify("โหลดแมพ " .. i .. "/" .. n) end
    end
end)

---------------------------------------------------------------- รีโมท
stage = "รีโมท"
local REMOTE_CLASSES = {
    RemoteEvent = "RE", RemoteFunction = "RF", UnreliableRemoteEvent = "URE",
    BindableEvent = "BE", BindableFunction = "BF",
}
local remotes = {}
local okAll, everything = pcall(function() return game:GetDescendants() end)
if not okAll then
    everything = {}
    for _, service in ipairs(game:GetChildren()) do
        pcall(function()
            for _, inst in ipairs(service:GetDescendants()) do everything[#everything + 1] = inst end
        end)
    end
end
for _, inst in ipairs(everything) do
    local tag = REMOTE_CLASSES[inst.ClassName]
    if tag then
        local ok = pcall(function() return inst.Parent end)
        if ok then remotes[#remotes + 1] = string.format("[%s] %s", tag, path(inst)) end
    end
end
table.sort(remotes)
out("==== รีโมท (" .. #remotes .. ")")
for _, r in ipairs(remotes) do out(r) end
out("")

---------------------------------------------------------------- ค่าในตัวผู้เล่น
stage = "ค่าผู้เล่น"
local function dumpValues(root, depth, prefix)
    for _, child in ipairs(root:GetChildren()) do
        local line = prefix .. child.Name .. " (" .. child.ClassName .. ")"
        if child:IsA("ValueBase") then
            local ok, v = pcall(function() return child.Value end)
            if ok then line = line .. " = " .. fmt(v) end
        end
        out(line .. attrs(child))
        if depth > 1 and not child:IsA("PlayerGui") and not child:IsA("PlayerScripts")
            and not child:IsA("Model") then
            dumpValues(child, depth - 1, prefix .. "  ")
        end
    end
end
out("==== ผู้เล่น: " .. LocalPlayer.Name .. attrs(LocalPlayer))
dumpValues(LocalPlayer, 4, "")
out("")
if LocalPlayer.Character then
    out("==== ตัวละคร" .. attrs(LocalPlayer.Character))
    for _, child in ipairs(LocalPlayer.Character:GetChildren()) do
        if not child:IsA("BasePart") and not child:IsA("Accessory") then
            out(child.Name .. " (" .. child.ClassName .. ")" .. attrs(child))
        end
    end
    out("")
end
out("==== กระเป๋า (Backpack)")
for _, tool in ipairs(LocalPlayer:WaitForChild("Backpack"):GetChildren()) do
    out(tool.Name .. " (" .. tool.ClassName .. ")" .. attrs(tool))
end
out("")

---------------------------------------------------------------- ปุ่ม E ในแมพ
stage = "ปุ่ม E"
local prompts = {}
for _, inst in ipairs(workspace:GetDescendants()) do
    if inst:IsA("ProximityPrompt") then
        prompts[#prompts + 1] = string.format("%s | Action=%q Object=%q Hold=%s Dist=%s%s",
            path(inst), inst.ActionText, inst.ObjectText, inst.HoldDuration, inst.MaxActivationDistance, attrs(inst))
    end
end
table.sort(prompts)
out("==== ปุ่ม E / ProximityPrompt (" .. #prompts .. ")")
for _, p in ipairs(prompts) do out(p) end
out("")

---------------------------------------------------------------- โครงสร้างแมพ
stage = "โครงสร้างแมพ"
local function tree(root, depth, prefix)
    local counts, order = {}, {}
    for _, child in ipairs(root:GetChildren()) do
        if child:IsA("BasePart") or child:IsA("Terrain") then
            counts[child.ClassName] = (counts[child.ClassName] or 0) + 1
        else
            local key = child.Name .. " (" .. child.ClassName .. ")"
            if not counts[key] then order[#order + 1] = { key = key, inst = child } end
            counts[key] = (counts[key] or 0) + 1
        end
    end
    for _, e in ipairs(order) do
        local n = counts[e.key]
        out(prefix .. e.key .. (n > 1 and (" x" .. n) or "") .. attrs(e.inst))
        if depth > 1 and n == 1 then tree(e.inst, depth - 1, prefix .. "  ") end
    end
    local parts = 0
    for k, n in pairs(counts) do
        if k == "Part" or k == "MeshPart" or k == "UnionOperation" or k == "WedgePart" then parts += n end
    end
    if parts > 0 then out(prefix .. "(ชิ้นส่วน " .. parts .. ")") end
end
out("==== แมพ (workspace)")
tree(workspace, CONFIG.workspaceDepth, "")
out("")


---------------------------------------------------------------- ไฟล์ละเอียด (storage / gui / map)
stage = "ไฟล์ละเอียด"
local SCRIPT_CLASS = { Script = true, LocalScript = true, ModuleScript = true }
local function valueOf(inst)
    if inst:IsA("ValueBase") then
        local ok, v = pcall(function() return inst.Value end)
        if ok then return " = " .. fmt(v) end
    end
    return ""
end
local function guiText(inst)
    local bits = {}
    if inst:IsA("TextLabel") or inst:IsA("TextButton") or inst:IsA("TextBox") then
        local ok, t = pcall(function() return inst.Text end)
        if ok and t ~= "" then bits[#bits + 1] = "Text=" .. fmt(t:sub(1, 200)) end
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

-- หน้าต่างของสคริปต์/ฮับอื่น (Fluent / Rayfield / NC HUB ฯลฯ) ที่ไปเปิดค้างใน PlayerGui
local HUB_NAMES = { "fluent", "rayfield", "orion", "kavo", "linoria", "obsidian", "wind", "hub", "remotespy", "apl_kaitun", "dex" }
local function isHubGui(gui)
    if not (CONFIG.skipHubGui and gui:IsA("ScreenGui")) then return false end
    local name = gui.Name:lower()
    for _, w in ipairs(HUB_NAMES) do if name:find(w, 1, true) then return true end end
    local okD, desc = pcall(function() return gui:GetDescendants() end)
    if not okD then return false end
    for i, d in ipairs(desc) do
        if i > 400 then break end
        local okA, a = pcall(function() return d:GetAttributes() end)
        if okA then
            for k in pairs(a) do
                if k:find("^NCLang") or k:find("^Lowyx") then return true end
            end
        end
    end
    return false
end
local hubSkipped = {}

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
    end
    local parts = 0
    for _, key in ipairs(order) do
        local list = groups[key]
        local first = list[1]
        if opts.collapseParts and first:IsA("BasePart") and #first:GetChildren() == 0 and not next(first:GetAttributes()) then
            parts += #list
        else
            local n = #list
            local limit = opts.scriptGui and 400 or CONFIG.sameLimit -- หน้าต่างสคริปต์: ปุ่มชื่อซ้ำกันเยอะ โชว์ทุกอัน
            local show = (n > limit) and 1 or n
            for i = 1, show do
                local c = list[i]
                if opts.gui and not opts.scriptGui and isHubGui(c) then
                    lines[#lines + 1] = prefix .. c.Name .. " (ScreenGui)  [หน้าต่างของสคริปต์อื่น ข้ามไว้]"
                    hubSkipped[#hubSkipped + 1] = c
                    continue
                end
                local extra = (n > limit) and ("  x" .. n) or ""
                local line = prefix .. c.Name .. " (" .. c.ClassName .. ")" .. extra .. valueOf(c) .. attrs(c)
                if opts.gui then line = line .. guiText(c) end
                if SCRIPT_CLASS[c.ClassName] then line = line .. "  -> โค้ดอยู่ใน scripts_N.txt" end
                lines[#lines + 1] = line
                if #lines >= CONFIG.maxLines then lines[#lines + 1] = "... (ยาวเกิน ตัดไว้แค่นี้)"; return end
                if depth > 1 and not SCRIPT_CLASS[c.ClassName] then deepTree(lines, c, depth - 1, prefix .. "  ", opts) end
            end
        end
    end
    if parts > 0 then lines[#lines + 1] = prefix .. "(ชิ้นส่วนเปล่า " .. parts .. ")" end
end

local function writeTree(file, title, roots, depth, opts)
    local lines = { "==== " .. title, "" }
    for _, r in ipairs(roots) do
        if r then
            lines[#lines + 1] = "## " .. path(r) .. " (" .. r.ClassName .. ")" .. attrs(r)
            deepTree(lines, r, depth, "  ", opts)
            lines[#lines + 1] = ""
        end
        task.wait()
    end
    if opts.note then
        local note = opts.note()
        if note then table.insert(lines, 2, note) end
    end
    writefile(ROOT .. "/" .. file, table.concat(lines, "\n"))
    out(("%s = %d บรรทัด"):format(file, countLines(lines)))
end

local function svc(name) local ok, s = pcall(function() return game:GetService(name) end); return ok and s or nil end
out("==== ไฟล์ละเอียด")
writeTree("01_storage.txt", "ของในเกมที่เครื่องเราเห็น (ค่าตั้งเกม / ไอเทม / โมเดล / ค่า Value)",
    { svc("ReplicatedStorage"), svc("ReplicatedFirst"), svc("Lighting"), svc("StarterPack"), svc("Teams"), svc("SoundService") },
    CONFIG.storageDepth, { collapseParts = true })
local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
writeTree("02_gui.txt", "หน้าเมนู: ชื่อปุ่ม ข้อความ รูป (ซ่อนอยู่ = ยังไม่เปิด)",
    { pg, svc("StarterGui") }, CONFIG.guiDepth, { gui = true })
if #hubSkipped > 0 then
    local names = {}
    for _, g in ipairs(hubSkipped) do names[#names + 1] = g.Name end
    out("  (หน้าต่างสคริปต์ที่รันอยู่ ย้ายไป 09_script_gui.txt: " .. table.concat(names, ", ") .. ")")
end
writeTree("03_map.txt", "แมพแบบละเอียด (ชิ้นส่วนเปล่ารวมเป็นจำนวน)",
    { workspace }, CONFIG.mapDepth, { collapseParts = true, note = function()
        local parts = 0
        for _, d in ipairs(workspace:GetDescendants()) do
            if d:IsA("BasePart") then parts += 1 end
        end
        local guiCount = 0
        pcall(function() guiCount = #pg:GetDescendants() end)
        if parts <= 20 and guiCount > 500 then
            return ("* แมพมีแค่ %d ชิ้น แต่หน้าจอมี %d ชิ้น = เกมนี้ทำเป็นภาพ 2D บนหน้าจอ ไม่มีแมพ 3D (ไม่ใช่ดัมป์พัง) -> ดู 02_gui.txt แทน"):format(parts, guiCount)
        end
        return ("* ชิ้นส่วนในแมพทั้งหมด %d ชิ้น"):format(parts) .. (workspace.StreamingEnabled and " (เกมโหลดแมพทีละส่วน: ส่วนที่ไกลอาจยังไม่มา)" or "")
    end })

-- 09: หน้าต่างของสคริปต์ที่รันอยู่ (ฮับ / สคริปต์ของเราเอง)
-- อยู่ได้ 3 ที่: PlayerGui (ที่ข้ามไว้ใน 02), gethui() และ CoreGui
if CONFIG.scriptGui then
    stage = "หน้าต่างสคริปต์"
    local ROBLOX_CORE = { RobloxGui = 1, TopBarApp = 1, TopBar = 1, PlayerList = 1, RobloxPromptGui = 1, RobloxLoadingGUI = 1,
        ThemeProvider = 1, PurchasePromptApp = 1, HeadsetDisconnectedDialog = 1, DevConsoleMaster = 1, InGameMenu = 1,
        ExperienceChat = 1, TeleportGui = 1, BubbleChat = 1, CoreScriptLocalization = 1, FoundationOverlay = 1 }
    local roots, seenG = {}, {}
    local function addGui(g)
        if typeof(g) == "Instance" and g:IsA("LayerCollector") and not seenG[g] and not ROBLOX_CORE[g.Name] then
            seenG[g] = true; roots[#roots + 1] = g
        end
    end
    for _, g in ipairs(hubSkipped) do addGui(g) end
    local hui
    pcall(function() if typeof(gethui) == "function" then hui = gethui() end end)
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

---------------------------------------------------------------- สคริปต์
stage = "รวบรวมสคริปต์"
local ROBLOX_SKIP = {
    "PlayerModule", "RbxCharacterSounds", "ChatScript", "BubbleChat", "PlayerScriptsLoader",
    "ChatServiceRunner", "ClientChatModules", "ChatModules", "CoreGui", "CorePackages",
    "TextChatService", "Animate",
}
local function skip(full)
    if not CONFIG.skipRoblox then return false end
    for _, word in ipairs(ROBLOX_SKIP) do
        if string.find(full, word, 1, true) then return true end
    end
    return false
end

local scripts, seen = {}, {}
local function add(s)
    if typeof(s) ~= "Instance" or seen[s] then return end
    if not (s:IsA("LocalScript") or s:IsA("ModuleScript")
        or (s:IsA("Script") and s.RunContext == Enum.RunContext.Client)) then return end
    seen[s] = true
    local full = path(s)
    if not skip(full) then scripts[#scripts + 1] = { inst = s, path = full } end
end
for _, root in ipairs({
    game:GetService("ReplicatedStorage"), game:GetService("ReplicatedFirst"),
    game:GetService("StarterPlayer"), game:GetService("StarterGui"), game:GetService("StarterPack"),
    LocalPlayer, workspace,
}) do
    for _, inst in ipairs(root:GetDescendants()) do add(inst) end
end
-- สคริปต์ที่ซ่อนอยู่ (ไม่มีพ่อ/โหลดอยู่ในหน่วยความจำ)
if typeof(getloadedmodules) == "function" then
    pcall(function() for _, m in ipairs(getloadedmodules()) do add(m) end end)
end
if typeof(getscripts) == "function" then
    pcall(function() for _, s in ipairs(getscripts()) do add(s) end end)
end
if typeof(getnilinstances) == "function" then
    pcall(function() for _, s in ipairs(getnilinstances()) do add(s) end end)
end
-- สคริปต์ที่กำลังทำงานอยู่ตอนนี้ (รวมตัวที่ถูกย้ายไปซ่อน/ไม่มีพ่อ)
local running = {}
if typeof(getrunningscripts) == "function" then
    pcall(function()
        for _, s in ipairs(getrunningscripts()) do
            if typeof(s) == "Instance" then running[s] = true; add(s) end
        end
    end)
end
table.sort(scripts, function(a, b) return a.path < b.path end)

---------------------------------------------------------------- ไฟล์ข้อมูลเพิ่มเติม (04-08)
local function lineWriter(file, title)
    local lines = { "==== " .. title, "" }
    return lines, function()
        local base, ext = file:match("^(.-)(%.txt)$")
        local parts, cur, size = {}, {}, 0
        for _, l in ipairs(lines) do
            if size + #l > CONFIG.dataChunk and #cur > 0 then
                parts[#parts + 1] = cur; cur, size = {}, 0
            end
            cur[#cur + 1] = l
            size += #l + 1
        end
        parts[#parts + 1] = cur
        for i, chunk in ipairs(parts) do
            local name = i == 1 and file or (base .. "_" .. i .. ext)
            if #parts > 1 then table.insert(chunk, 1, ("-- ส่วนที่ %d/%d"):format(i, #parts)) end
            writefile(ROOT .. "/" .. name, table.concat(chunk, "\n"))
        end
        out(("%s = %d บรรทัด%s"):format(file, countLines(lines), #parts > 1 and (" (แบ่งเป็น %d ไฟล์)"):format(#parts) or ""))
    end
end

-- 04: ค่าข้างในโมดูล
stage = "ข้อมูลโมดูล"
do
    local lines, save = lineWriter("04_data.txt", "ค่าข้างในโมดูล (ตาราง / ตัวเลข / ข้อความ) อ่านจากโมดูลที่เกมโหลดไว้")
    local function ser(v, depth, seen, pad)
        local t = typeof(v)
        if t == "string" then return ("%q"):format(#v > 300 and (v:sub(1, 300) .. "…") or v) end
        if t == "number" or t == "boolean" or t == "nil" then return tostring(v) end
        if t == "Instance" then return path(v) end
        if t == "function" then return "<function>" end
        if t ~= "table" then return tostring(v) end
        if seen[v] then return "<ตารางเดิมซ้ำ>" end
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
        local parts = {}
        local onlyFuncs = true
        for i, k in ipairs(keys) do
            if i > 400 then parts[#parts + 1] = pad .. "  … (อีก " .. (#keys - 400) .. " ค่า)"; break end
            local val = v[k]
            if type(val) ~= "function" then onlyFuncs = false end
            local key = type(k) == "string" and (k:match("^[%a_][%w_]*$") and k or ("[" .. ("%q"):format(k) .. "]")) or ("[" .. tostring(k) .. "]")
            parts[#parts + 1] = pad .. "  " .. key .. " = " .. ser(val, depth - 1, seen, pad .. "  ")
        end
        seen[v] = nil
        if onlyFuncs then return "{ " .. #keys .. " ฟังก์ชัน }" end
        return "{\n" .. table.concat(parts, ",\n") .. "\n" .. pad .. "}"
    end
    local mods = {}
    if typeof(getloadedmodules) == "function" then
        pcall(function() for _, m in ipairs(getloadedmodules()) do mods[#mods + 1] = m end end)
    end
    if not CONFIG.dataOnlyLoaded or #mods == 0 then
        for _, r in ipairs({ game:GetService("ReplicatedStorage"), game:GetService("ReplicatedFirst") }) do
            for _, d in ipairs(r:GetDescendants()) do if d:IsA("ModuleScript") then mods[#mods + 1] = d end end
        end
    end
    local seenMod, list = {}, {}
    for _, m in ipairs(mods) do
        if typeof(m) == "Instance" and not seenMod[m] then
            seenMod[m] = true
            local full = path(m)
            if not skip(full) then list[#list + 1] = { inst = m, path = full } end
        end
    end
    table.sort(list, function(a, b) return a.path < b.path end)
    local done = 0
    for i, m in ipairs(list) do
        local ok, val, finished = false, nil, false
        task.spawn(function() ok, val = pcall(require, m.inst); finished = true end)
        local t0 = os.clock()
        while not finished and os.clock() - t0 < 3 do task.wait() end
        if finished and ok and val ~= nil then
            local text = ser(val, CONFIG.dataDepth, {}, "")
            if not text:match("^{ %d+ ฟังก์ชัน }$") and text ~= "{}" then
                lines[#lines + 1] = "-- ==== " .. m.path
                lines[#lines + 1] = text
                lines[#lines + 1] = ""
                done += 1
            end
        end
        if i % 25 == 0 then task.wait() end
        if #lines > CONFIG.maxLines then lines[#lines + 1] = "... (ยาวเกิน ตัดไว้แค่นี้)"; break end
    end
    table.insert(lines, 2, ("โมดูลที่มีข้อมูล: %d จาก %d (ข้ามโมดูลที่มีแต่ฟังก์ชัน)"):format(done, #list))
    save()
end

-- 05: รีโมทไหน สคริปต์ไหนรับ
stage = "ตัวรับรีโมท"
do
    local lines, save = lineWriter("05_handlers.txt", "รีโมท -> สคริปต์ที่รับ (OnClientEvent / OnClientInvoke)")
    local function srcOf(fn)
        local ok, s = pcall(function()
            if debug and debug.info then return debug.info(fn, "s") end
        end)
        local where = ok and s or nil
        local ok2, scr = pcall(function() return getfenv(fn).script end)
        if ok2 and typeof(scr) == "Instance" then where = path(scr) end
        local ok3, line = pcall(function() return debug.info(fn, "l") end)
        return (where or "?") .. ((ok3 and line) and (" บรรทัด " .. tostring(line)) or "")
    end
    local hasConn = typeof(getconnections) == "function"
    if not hasConn then lines[#lines + 1] = "* ตัวรันนี้ไม่มี getconnections ดูได้แค่ OnClientInvoke" end
    for _, inst in ipairs(everything) do
        local cls = inst.ClassName
        if cls == "RemoteEvent" or cls == "UnreliableRemoteEvent" then
            if hasConn then
                local ok, cons = pcall(getconnections, inst.OnClientEvent)
                if ok and cons and #cons > 0 then
                    lines[#lines + 1] = "[RE] " .. path(inst)
                    for _, c in ipairs(cons) do
                        local f = nil
                        pcall(function() f = c.Function end)
                        lines[#lines + 1] = "    <- " .. (f and srcOf(f) or "(ฟังก์ชันของ Roblox/อ่านไม่ได้)")
                    end
                end
            end
        elseif cls == "RemoteFunction" and typeof(getcallbackvalue) == "function" then
            local ok, cb = pcall(getcallbackvalue, inst, "OnClientInvoke")
            if ok and cb then
                lines[#lines + 1] = "[RF] " .. path(inst)
                lines[#lines + 1] = "    <- " .. srcOf(cb)
            end
        end
    end
    save()
end

-- 06: แท็ก
stage = "แท็ก"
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
        end
    else
        lines[#lines + 1] = "อ่านแท็กไม่ได้"
    end
    save()
end

-- 07: ผู้เล่นทุกคน
stage = "ผู้เล่น"
do
    local lines, save = lineWriter("07_players.txt", "ผู้เล่นในเซิร์ฟ (เฉพาะที่เกมเปิดให้ทุกคนเห็น)")
    for _, pl in ipairs(Players:GetPlayers()) do
        lines[#lines + 1] = ("%s (@%s) id=%d%s%s"):format(pl.DisplayName, pl.Name, pl.UserId, pl == LocalPlayer and "  <- เรา" or "", attrs(pl))
        local ls = pl:FindFirstChild("leaderstats")
        if ls then
            for _, v in ipairs(ls:GetChildren()) do
                lines[#lines + 1] = "    " .. v.Name .. valueOf(v)
            end
        end
        if pl.Character then lines[#lines + 1] = "    ตัวละคร" .. attrs(pl.Character) end
    end
    save()
end

-- 08: ไอดีเสียง / ท่าทาง / รูป
stage = "ไอดีไฟล์"
do
    local lines, save = lineWriter("08_assets.txt", "ไอดีไฟล์ที่ใช้ในเกม (ไอดี  xจำนวนที่ใช้  ตัวอย่างที่อยู่)")
    local groups = { Sound = {}, Animation = {}, Image = {} }
    local function addId(kind, id, inst)
        if not id or id == "" then return end
        local g = groups[kind]
        local e = g[id]
        if not e then g[id] = { n = 1, at = path(inst) } else e.n += 1 end
    end
    local pool = everything
    pcall(function()
        local pg2 = LocalPlayer:FindFirstChildOfClass("PlayerGui")
        if pg2 then pool = table.clone(everything); for _, d in ipairs(pg2:GetDescendants()) do pool[#pool + 1] = d end end
    end)
    for _, inst in ipairs(pool) do
        pcall(function()
            if inst:IsA("Sound") then addId("Sound", inst.SoundId, inst)
            elseif inst:IsA("Animation") then addId("Animation", inst.AnimationId, inst)
            elseif inst:IsA("ImageLabel") or inst:IsA("ImageButton") then addId("Image", inst.Image, inst)
            elseif inst:IsA("Decal") then addId("Image", inst.Texture, inst) end
        end)
    end
    for _, kind in ipairs({ "Sound", "Animation", "Image" }) do
        local arr = {}
        for id, e in pairs(groups[kind]) do arr[#arr + 1] = { id = id, n = e.n, at = e.at } end
        table.sort(arr, function(a, b) return a.n > b.n end)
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

out("==== สคริปต์ (" .. #scripts .. ")" .. (canDecompile and "" or "  * ตัวรันนี้ decompile ไม่ได้ มีแค่รายชื่อ"))
local nRun = 0
for _, s in ipairs(scripts) do
    local on = running[s.inst]
    if on then nRun += 1 end
    out(s.inst.ClassName .. "  " .. s.path .. (on and "  [กำลังทำงาน]" or ""))
end
if typeof(getrunningscripts) == "function" then
    out(("(กำลังทำงานอยู่ %d ตัว)"):format(nRun))
else
    out("(ตัวรันนี้ไม่มี getrunningscripts ดูไม่ได้ว่าตัวไหนกำลังทำงาน)")
end

local indexText = table.concat(index, "\n")
writefile(ROOT .. "/00_index.txt", indexText)
notify("เซฟสรุปแล้ว กำลัง decompile " .. #scripts .. " สคริปต์...")

if not canDecompile then
    notify("เสร็จ (ไม่มี decompile) ไฟล์: " .. ROOT .. "/00_index.txt")
    return
end

stage = "decompile"
local fileNo, buf, size, failed = 1, {}, 0, 0
local function flush()
    if #buf == 0 then return end
    writefile(ROOT .. "/scripts_" .. fileNo .. ".txt", table.concat(buf))
    fileNo += 1
    buf, size = {}, 0
end
local hashes = {}
for i, s in ipairs(scripts) do
    local hash
    if typeof(getscripthash) == "function" then
        pcall(function() hash = getscripthash(s.inst) end)
    end
    local body
    if hash and hashes[hash] then
        body = "-- (โค้ดเหมือนกับ " .. hashes[hash] .. ")\n"
    else
        -- บาง decompile ค้างกับสคริปต์ใหญ่: รอไม่เกิน 10 วิ แล้วข้ามไปตัวถัดไป
        local ok, src, finished = false, "ค้างเกิน 10 วิ", false
        task.spawn(function()
            ok, src = pcall(decompile, s.inst)
            finished = true
        end)
        local waitUntil = os.clock() + 10
        while not finished and os.clock() < waitUntil do task.wait(0.05) end
        if not finished then ok, src = false, "ค้างเกิน 10 วิ (ข้าม)" end
        if ok and typeof(src) == "string" then
            body = src
        else
            failed += 1
            body = "-- decompile ไม่ได้: " .. tostring(src) .. "\n"
        end
        if hash then hashes[hash] = s.path end
    end
    local block = "\n-- ==== " .. s.path .. " (" .. s.inst.ClassName .. ")" .. (running[s.inst] and " [กำลังทำงาน]" or "") .. "\n" .. body .. "\n"
    if size + #block > CONFIG.chunkSize then flush() end
    buf[#buf + 1] = block
    size += #block
    if i % 10 == 0 then task.wait() end
    if i % 100 == 0 then notify("decompile " .. i .. "/" .. #scripts) end
end
flush()

-- Save Intercepted ครั้งสุดท้าย
saveIntercepted()

notify(string.format("เสร็จ! %d สคริปต์ (พลาด %d) %d ไฟล์โค้ด อยู่ใน %s", #scripts, failed, fileNo - 1, ROOT))
pcall(function()
    if typeof(setclipboard) == "function" then setclipboard(indexText) end
end)
end

local ok, err = xpcall(main, debug.traceback)
if not ok then
    notify("Dump พังตอน " .. stage .. ": " .. tostring(err):sub(1, 150))
    warn("[Dump] " .. tostring(err))
end
