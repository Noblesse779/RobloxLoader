-- อ่านทั้งระบบของเซิฟ (ฝั่งที่เครื่องเราเห็นได้) แล้วเซฟเป็นไฟล์ไว้ส่งให้ดู
-- ได้: รีโมททั้งหมด, ค่าในตัวผู้เล่น (ของ/เงิน/สถานะ), ปุ่ม E (ProximityPrompt) ในแมพ,
--      โครงสร้างแมพ, โค้ดสคริปต์ฝั่งเครื่องเรา (decompile) ทั้งหมด
-- ไฟล์อยู่ที่โฟลเดอร์ workspace ของตัวรัน: GameDump/<PlaceId>/
--   00_index.txt      = สรุป (ส่งอันนี้ก่อน)
--   01_storage.txt    = ของใน ReplicatedStorage / ReplicatedFirst / Lighting ทั้งต้นไม้ (ค่าตั้งเกม รายชื่อไอเทม โมเดล ค่า Value และ attribute)
--   02_gui.txt        = หน้าเมนูทั้งหมด: ชื่อปุ่ม ข้อความบนจอ ช่องพิมพ์ รูป (ของเราตอนนี้ + StarterGui)
--   03_map.txt        = แมพแบบละเอียด (ลึกกว่าในไฟล์สรุป + ค่าในโมเดล)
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
}

local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer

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
out("")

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
            local show = (n > CONFIG.sameLimit) and 1 or n
            for i = 1, show do
                local c = list[i]
                local extra = (n > CONFIG.sameLimit) and ("  x" .. n) or ""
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
    writefile(ROOT .. "/" .. file, table.concat(lines, "\n"))
    out(("%s = %d บรรทัด"):format(file, #lines))
end

local function svc(name) local ok, s = pcall(function() return game:GetService(name) end); return ok and s or nil end
out("==== ไฟล์ละเอียด")
writeTree("01_storage.txt", "ของในเกมที่เครื่องเราเห็น (ค่าตั้งเกม / ไอเทม / โมเดล / ค่า Value)",
    { svc("ReplicatedStorage"), svc("ReplicatedFirst"), svc("Lighting"), svc("StarterPack"), svc("Teams"), svc("SoundService") },
    CONFIG.storageDepth, { collapseParts = true })
local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
writeTree("02_gui.txt", "หน้าเมนู: ชื่อปุ่ม ข้อความ รูป (ซ่อนอยู่ = ยังไม่เปิด)",
    { pg, svc("StarterGui") }, CONFIG.guiDepth, { gui = true })
writeTree("03_map.txt", "แมพแบบละเอียด (ชิ้นส่วนเปล่ารวมเป็นจำนวน)",
    { workspace }, CONFIG.mapDepth, { collapseParts = true })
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
table.sort(scripts, function(a, b) return a.path < b.path end)

out("==== สคริปต์ (" .. #scripts .. ")" .. (canDecompile and "" or "  * ตัวรันนี้ decompile ไม่ได้ มีแค่รายชื่อ"))
for _, s in ipairs(scripts) do out(s.inst.ClassName .. "  " .. s.path) end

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
    local block = "\n-- ==== " .. s.path .. " (" .. s.inst.ClassName .. ")\n" .. body .. "\n"
    if size + #block > CONFIG.chunkSize then flush() end
    buf[#buf + 1] = block
    size += #block
    if i % 10 == 0 then task.wait() end
    if i % 100 == 0 then notify("decompile " .. i .. "/" .. #scripts) end
end
flush()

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
