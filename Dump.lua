-- GameDump v3: call references, 45s remote trace, resumable decompile, snapshot diff, progress UI.
-- Source: repaired standalone dumper plus v3 extensions. No remote replay or server source access.
-- Read README_V3_TH.txt for executor support and observation limits.
-- ได้: รีโมททั้งหมด, ค่าในตัวผู้เล่น (ของ/เงิน/สถานะ), ปุ่ม E (ProximityPrompt) ในแมพ,
--      โครงสร้างแมพ, โค้ดสคริปต์ฝั่งเครื่องเรา (decompile) ทั้งหมด
-- ไฟล์อยู่ที่โฟลเดอร์ workspace ของตัวรัน: GameDump/<PlaceId>/
--   00_index.txt  = สรุป (ส่งอันนี้ก่อน)
--   scripts_N.txt = โค้ด แบ่งไฟล์ละ ~1MB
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
    resume = true,
    recordRemotes = true,
    recordSeconds = 45, -- 30-60 seconds, starts AFTER the snapshot completes
    maxRemoteRecords = 2500,
    maxRemoteBytes = 2000000,
    maxRemoteArguments = 24,
    argumentDepth = 4,
    argumentStringLimit = 1000,
    argumentTableLimit = 40,
    intercept = false,     -- บันทึกตัวอย่าง source/HTTP ที่เกิดหลังติดตั้งเท่านั้น
    decompileTimeout = 10,
    moduleTimeout = 3,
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
-- Reuse one hook set across reruns: never hook a previously hooked closure again.
local shared = type(getgenv) == "function" and getgenv() or _G
if shared.__GameDumpV3Running then
    warn("[Dump] A dump is already running; wait for it to finish.")
    return
end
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

-- GameDump v3 extensions. No remote is sent by this observer.
local V3 = {progress = 0, root = "GameDump/" .. tostring(game.PlaceId), calls = {}, cached = 0}
local Http = game:GetService("HttpService")
local function digest(s)
    local a, b = 5381, 0
    for i = 1, #s do a = (a * 33 + s:byte(i)) % 4294967296; b = (b * 65599 + s:byte(i)) % 4294967296 end
    return string.format("%08x%08x_%d", a, b, #s)
end
local function readJSON(name)
    if type(readfile) ~= "function" then return nil end
    local ok, result = pcall(function() return Http:JSONDecode(readfile(name)) end)
    return ok and type(result) == "table" and result or nil
end
local function writeJSON(name, value) pcall(function() writefile(name, Http:JSONEncode(value)) end) end
local function full(inst)
    local ok, result = pcall(function() return inst:GetFullName() end)
    return ok and result or tostring(inst)
end
-- Typed, bounded and deterministic argument/value representation, including nil slots.
local function repr(value, depth, seen)
    local kind = typeof(value)
    if kind == "Instance" then return "Instance(" .. full(value) .. ")" end
    if kind == "string" then return string.format("%q", value:sub(1, CONFIG.argumentStringLimit)) .. (#value > CONFIG.argumentStringLimit and "<truncated>" or "") end
    if kind ~= "table" then return kind .. "(" .. tostring(value) .. ")" end
    if seen[value] then return "<cycle>" end
    if depth <= 0 then return "<depth limit>" end
    seen[value] = true
    local keys, parts = {}, {}
    for k in pairs(value) do keys[#keys+1] = k; if #keys > CONFIG.argumentTableLimit then break end end
    table.sort(keys, function(a,b) return type(a)..tostring(a) < type(b)..tostring(b) end)
    for i,k in ipairs(keys) do
        if i > CONFIG.argumentTableLimit then parts[#parts+1] = "<entry limit>"; break end
        parts[#parts+1] = "[" .. repr(k,depth-1,seen) .. "]=" .. repr(value[k],depth-1,seen)
    end
    seen[value] = nil
    return "{" .. table.concat(parts,",") .. "}"
end
function V3.show(text, fraction)
    if fraction then V3.progress = math.max(V3.progress, math.min(1, fraction)) end
    if V3.label then pcall(function()
        V3.label.Text = text
        V3.fill.Size = UDim2.new(V3.progress,0,1,0)
    end) end
end
function V3.gui()
    local ok, err = pcall(function()
        local parent = LocalPlayer:FindFirstChildOfClass("PlayerGui")
        assert(parent, "PlayerGui unavailable")
        local old = parent:FindFirstChild("GameDumpProgress")
        if old then old:Destroy() end
        local gui = Instance.new("ScreenGui"); gui.Name="GameDumpProgress"; gui.ResetOnSpawn=false; gui.DisplayOrder=1000
        local box=Instance.new("Frame"); box.Size=UDim2.new(0,350,0,128); box.Position=UDim2.new(.5,-175,0,36)
        box.BackgroundColor3=Color3.fromRGB(23,26,35); box.Parent=gui
        local label=Instance.new("TextLabel"); label.Size=UDim2.new(1,-20,0,55); label.Position=UDim2.new(0,10,0,4)
        label.BackgroundTransparency=1; label.TextColor3=Color3.new(1,1,1); label.TextSize=15; label.TextWrapped=true; label.Parent=box
        local bar=Instance.new("Frame"); bar.Size=UDim2.new(1,-20,0,8); bar.Position=UDim2.new(0,10,0,62); bar.Parent=box
        local fill=Instance.new("Frame"); fill.Size=UDim2.new(0,0,1,0); fill.BackgroundColor3=Color3.fromRGB(77,183,255); fill.Parent=bar
        local button=Instance.new("TextButton"); button.Size=UDim2.new(0,155,0,32); button.Position=UDim2.new(0,10,0,82)
        button.Text="เริ่ม/หยุดจับรีโมท"; button.TextSize=14; button.Parent=box
        button.Activated:Connect(function()
            if V3.recording then V3.stopRecording("stopped by user") else V3.startRecording() end
        end)
        local close=Instance.new("TextButton"); close.Size=UDim2.new(0,155,0,32); close.Position=UDim2.new(0,185,0,82)
        close.Text="ซ่อนหน้าต่าง"; close.TextSize=14; close.Parent=box
        close.Activated:Connect(function() gui.Enabled=false end)
        gui.Parent=parent; V3.label=label; V3.fill=fill; V3.guiInstance=gui
    end)
    if not ok then warn("[Dump] Progress UI unavailable: " .. tostring(err)) end
end
function V3.init()
    ensureFolder(V3.root .. "/cache_v3")
    V3.cache = readJSON(V3.root .. "/resume_v3.json") or readJSON(V3.root .. "/resume_v3.previous.json") or {version=3, entries={}}
    if V3.cache.version ~= 3 or type(V3.cache.entries) ~= "table" then V3.cache={version=3,entries={}} end
    V3.previous = readJSON(V3.root .. "/snapshot_latest.json")
    V3.snapshot = {version=3, placeId=tostring(game.PlaceId), placeVersion=tostring(game.PlaceVersion), time=os.date("!%Y-%m-%dT%H:%M:%SZ"), entries={}}
    V3.gui()
end
function V3.fingerprint(item)
    if type(getscripthash) ~= "function" then return nil end
    local ok,h = pcall(getscripthash,item.inst)
    if not ok or type(h)~="string" or h=="" then return nil end
    return item.inst.ClassName .. "\0" .. item.path .. "\0" .. h
end
function V3.cachedSource(key)
    if not CONFIG.resume or not key or type(readfile)~="function" then return nil end
    local e=V3.cache.entries[key]
    if type(e)~="table" or type(e.file)~="string" or not e.file:match("^[%w_]+%.lua$") then return nil end
    local ok,body=pcall(readfile,V3.root .. "/cache_v3/" .. e.file)
    if ok and type(body)=="string" and digest(body)==e.digest then V3.cached=V3.cached+1; return body end
    return nil
end
function V3.saveSource(key, body)
    if not key then return end
    -- Content and identity both contribute; metadata verifies the content on every read.
    local name=digest(key).."_"..digest(body)..".lua"
    writefile(V3.root .. "/cache_v3/" .. name,body)
    writeJSON(V3.root .. "/resume_v3.previous.json",V3.cache)
    V3.cache.entries[key]={file=name,digest=digest(body)}
    writeJSON(V3.root .. "/resume_v3.json",V3.cache)
end
function V3.entry(kind, name, value)
    V3.snapshot.entries[kind .. " | " .. name] = value
end
function V3.scanInstances(pool)
    V3.remoteNames={}
    local counts={}
    for _,inst in ipairs(pool) do
        pcall(function()
            local name=full(inst); counts[name]=(counts[name] or 0)+1
            local unique=name .. " [" .. inst.ClassName .. "] #" .. counts[name]
            if inst:IsA("RemoteEvent") or inst:IsA("RemoteFunction") or inst.ClassName=="UnreliableRemoteEvent" then
                V3.entry("remote",unique,inst.ClassName)
                V3.remoteNames[#V3.remoteNames+1]={name=inst.Name,path=name}
            end
            if inst:IsA("ValueBase") then V3.entry("value",unique,repr(inst.Value,CONFIG.argumentDepth,{})) end
            for k,v in pairs(inst:GetAttributes()) do V3.entry("attribute",unique.."."..k,repr(v,CONFIG.argumentDepth,{})) end
        end)
    end
end
-- Static evidence only: candidates are never labelled as proven runtime receivers.
function V3.mapSource(item,body,ok)
    if not ok then V3.entry("script",item.path,"<unavailable>"); return end
    V3.entry("script",item.path,digest(body))
    local lines={}; for line in (body.."\n"):gmatch("(.-)\n") do lines[#lines+1]=line end
    local candidates={}
    for _,r in ipairs(V3.remoteNames or {}) do
        if body:find(r.path,1,true) or body:find('"'..r.name..'"',1,true) or body:find("'"..r.name.."'",1,true)
            or body:find("%."..r.name:gsub("(%W)","%%%1").."%f[^%w_]") then
            candidates[#candidates+1]=r.path
        end
    end
    table.sort(candidates)
    local function matches(text,r)
        return text:find(r.path,1,true) or text:find('"'..r.name..'"',1,true)
            or text:find("'"..r.name.."'",1,true)
            or text:find("%."..r.name:gsub("(%W)","%%%1").."%f[^%w_]")
    end
    local methods={"FireServer","InvokeServer"}
    for n,line in ipairs(lines) do
        for _,method in ipairs(methods) do
            if line:find(method,1,true) and not line:match("^%s*%-%-") then
                local context={}
                for j=math.max(1,n-2),math.min(#lines,n+4) do context[#context+1]=j..": "..lines[j] end
                local receiver=line:match("([%w_%.]+)%s*:%s*"..method.."%s*%(")
                local evidence=line
                local alias=receiver and receiver:match("^([%w_]+)$")
                local bound=n-1
                for _=1,8 do
                    if not alias then break end
                    local found=false
                    for j=bound,1,-1 do
                        local rhs=lines[j]:match("^%s*local%s+"..alias.."%s*=%s*(.+)") or lines[j]:match("^%s*"..alias.."%s*=%s*(.+)")
                        if rhs then
                            evidence=evidence.."\n"..rhs
                            context[#context+1]="binding "..j..": "..lines[j]
                            alias=rhs:match("^%s*([%w_]+)%s*$"); bound=j-1; found=true; break
                        end
                    end
                    if not found then break end
                end
                local localMatches={}
                for _,r in ipairs(V3.remoteNames or {}) do if matches(evidence,r) then localMatches[#localMatches+1]=r.path end end
                table.sort(localMatches)
                local scope=#localMatches>0 and "call / simple alias evidence" or "same-source candidates only"
                V3.calls[#V3.calls+1]={script=item.path,line=n,method=method,receiver=receiver or "dynamic",evidence=scope,
                    candidates=#localMatches>0 and localMatches or candidates,context=table.concat(context,"\n")}
            end
        end
    end
end
function V3.finishSnapshot()
    local lines={"Static remote call references: candidate matches, NOT proven receiver resolution.",
        "Arguments below are source expressions; runtime values are in 12_remote_trace_*.txt.",""}
    local byRemote={}
    for _,c in ipairs(V3.calls) do
        lines[#lines+1]=c.script..":"..c.line.." | "..c.method
        lines[#lines+1]="Receiver: "..c.receiver.." | "..c.evidence
        lines[#lines+1]="Candidates: "..(#c.candidates>0 and table.concat(c.candidates,", ") or "UNRESOLVED / dynamic / alias")
        lines[#lines+1]=c.context.."\n"
        for _,r in ipairs(c.candidates) do byRemote[r]=byRemote[r] or {}; table.insert(byRemote[r],c.script..":"..c.line) end
    end
    lines[#lines+1]="==== Remote -> candidate call locations"
    for _,r in ipairs(V3.remoteNames or {}) do
        lines[#lines+1]=r.path.." -> "..(byRemote[r.path] and table.concat(byRemote[r.path],", ") or "no static match")
    end
    writefile(V3.root.."/11_remote_calls.txt",table.concat(lines,"\n"))
    writeJSON(V3.root.."/11_remote_calls.json",V3.calls)
    local diff={"Snapshot comparison: client-visible observations only.",
        "Not observed may mean streaming, a different player/session or an unavailable decompiler, NOT deletion.",
        "Tables and strings are bounded; source digests are non-cryptographic.",""}
    local old=V3.previous and V3.previous.entries
    if type(old)~="table" then diff[#diff+1]="No previous snapshot: baseline created."
    else
        local keys={}; for k in pairs(V3.snapshot.entries) do keys[#keys+1]=k end; table.sort(keys)
        for _,k in ipairs(keys) do
            local v=V3.snapshot.entries[k]
            if old[k]==nil then diff[#diff+1]="ADDED "..k.." = "..v
            elseif old[k]~=v then diff[#diff+1]="CHANGED "..k.."\n  OLD "..tostring(old[k]).."\n  NEW "..v end
        end
        keys={}; for k in pairs(old) do if V3.snapshot.entries[k]==nil then keys[#keys+1]=k end end; table.sort(keys)
        for _,k in ipairs(keys) do diff[#diff+1]="NOT OBSERVED "..k end
        if #diff==4 then diff[#diff+1]="No observed changes." end
        writeJSON(V3.root.."/snapshot_previous.json",V3.previous)
    end
    writefile(V3.root.."/13_changes.txt",table.concat(diff,"\n"))
    writeJSON(V3.root.."/snapshot_latest.json",V3.snapshot)
    V3.show("ดัมป์เสร็จ · ใช้แคช "..V3.cached.." สคริปต์",1)
    if CONFIG.recordRemotes then V3.startRecording() end
end
-- One persistent __namecall hook across reruns; inert outside a recording window.
local remoteState=shared.__GameDumpRemoteV3
if type(remoteState)~="table" then remoteState={}; shared.__GameDumpRemoteV3=remoteState end
if remoteState.owner and remoteState.owner.recording then remoteState.owner.stopRecording("rerun") end
remoteState.owner=V3
function V3.flushTrace()
    if not V3.traceFile then return end
    local lines={"Remote trace: "..tostring(V3.traceStatus),
        "Outbound __namecall observations only; direct cached method calls may not be visible.",
        "Arguments captured before forwarding; this does NOT prove the server accepted the call.",
        "dropped="..tostring(V3.dropped).."; values are bounded; no automatic remote replay.",""}
    for _,r in ipairs(V3.trace or {}) do lines[#lines+1]=r end
    writefile(V3.traceFile,table.concat(lines,"\n"))
end
function V3.stopRecording(reason)
    V3.recording=false
    V3.traceStatus=reason or "complete"
    local ok,err=pcall(V3.flushTrace)
    V3.show(ok and ("บันทึกรีโมทเสร็จ "..#(V3.trace or {}).." ครั้ง") or "บันทึกรีโมทไม่สำเร็จ",1)
    if not ok then warn("[Dump] trace save failed: "..tostring(err)) end
end
function V3.observe(inst,method,args)
    if not V3.recording then return end
    if os.clock()>=V3.recordUntil then V3.stopRecording("duration complete"); return end
    if method~="FireServer" and method~="InvokeServer" then return end
    if typeof(inst)~="Instance" then return end
    if not (inst.ClassName=="RemoteEvent" or inst.ClassName=="RemoteFunction" or inst.ClassName=="UnreliableRemoteEvent") then return end
    if #V3.trace>=CONFIG.maxRemoteRecords then V3.dropped=V3.dropped+1; return end
    local parts={}
    for i=1,math.min(args.n,CONFIG.maxRemoteArguments) do parts[#parts+1]=i.."="..repr(args[i],CONFIG.argumentDepth,{}) end
    if args.n>CONFIG.maxRemoteArguments then parts[#parts+1]="<remaining arguments truncated>" end
    local caller="unknown"
    if type(getcallingscript)=="function" then local ok,s=pcall(getcallingscript); if ok and s then caller=full(s) end end
    local row=string.format("+%.3fs %s:%s argc=%d caller=%s\n  %s",os.clock()-V3.recordStart,full(inst),method,args.n,caller,table.concat(parts," | "))
    if V3.traceBytes+#row>CONFIG.maxRemoteBytes then V3.dropped=V3.dropped+1; return end
    V3.trace[#V3.trace+1]=row; V3.traceBytes=V3.traceBytes+#row
end
function V3.startRecording()
    if V3.recording then return end
    if not remoteState.installed then
        if type(hookmetamethod)~="function" or type(getnamecallmethod)~="function" or type(setnamecallmethod)~="function" then
            V3.show("ตัวรันไม่รองรับการจับรีโมท · ดัมป์ส่วนอื่นยังใช้ได้",1)
            writefile(V3.root.."/12_remote_trace_status.txt","UNSUPPORTED: hookmetamethod/getnamecallmethod/setnamecallmethod unavailable")
            return
        end
        local original
        local wrapper=function(inst,...)
            local method=getnamecallmethod()
            if remoteState.owner and remoteState.owner.recording then pcall(remoteState.owner.observe,inst,method,table.pack(...)) end
            setnamecallmethod(method)
            return original(inst,...)
        end
        if type(newcclosure)=="function" then wrapper=newcclosure(wrapper) end
        local ok,old=pcall(hookmetamethod,game,"__namecall",wrapper)
        if not ok or type(old)~="function" then
            V3.show("ติดตั้งตัวจับรีโมทไม่สำเร็จ",1)
            writefile(V3.root.."/12_remote_trace_status.txt","HOOK FAILED: "..tostring(old))
            return
        end
        original=old; remoteState.installed=true
    end
    V3.trace={}; V3.traceBytes=0; V3.dropped=0; V3.recordStart=os.clock()
    V3.recordUntil=V3.recordStart+math.clamp(CONFIG.recordSeconds,30,60)
    V3.recording=true; V3.traceStatus="recording"
    remoteState.sequence=(remoteState.sequence or 0)+1
    V3.traceFile=V3.root.."/12_remote_trace_"..os.date("%Y%m%d_%H%M%S").."_"..remoteState.sequence..".txt"
    V3.flushTrace()
    local token={}; V3.recordToken=token
    local function tick()
        if not V3.recording or V3.recordToken~=token then return end
        if os.clock()>=V3.recordUntil then V3.stopRecording("duration complete"); return end
        V3.show("เล่นทดสอบได้ · จับรีโมทอีก "..math.ceil(V3.recordUntil-os.clock()).." วินาที · "..#V3.trace.." ครั้ง",1)
        local ok,err=pcall(V3.flushTrace)
        if not ok then V3.stopRecording("write failed: "..tostring(err)); return end
        task.delay(1,tick)
    end
    tick()
end

local function notify(text)
    print("[Dump] " .. text)
    V3.show(text)
    pcall(function()
        game:GetService("StarterGui"):SetCore("SendNotification", { Title = "Dump", Text = text, Duration = 5 })
    end)
end
local stage = "เริ่ม"
local function main()
if typeof(writefile) ~= "function" then
    notify("ตัวรันนี้ไม่มี writefile เซฟไฟล์ไม่ได้")
    return
end
assert(LocalPlayer, "Run this on the client after the player has loaded")
ensureFolder("GameDump")
local ROOT = "GameDump/" .. tostring(game.PlaceId) .. "_" .. os.date("%m%d_%H%M")
ensureFolder(ROOT)
V3.init()

-- Save Intercepted ทันทีเมื่อเริ่ม Dump (เผื่อมีของค้างอยู่)
saveIntercepted()

local function path(inst)
    local ok, full = pcall(function() return inst:GetFullName() end)
    return ok and full or tostring(inst)
end

local index = {}
local function out(line) index[#index + 1] = line end
-- นับบรรทัดจริง (บางช่องมีหลายบรรทัดในตัว เช่น ตารางใน 04_data)
local function countLines(lines)
    local n = 0
    for _, l in ipairs(lines) do
        local _, nl = string.gsub(l, "\n", "")
        n = n + nl + 1
    end
    return n
end

---------------------------------------------------------------- ข้อมูลเกม
stage = "ข้อมูลเกม"
V3.show(stage, 0.030)
local placeName = "?"
pcall(function()
    placeName = game:GetService("MarketplaceService"):GetProductInfo(game.PlaceId).Name
end)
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
V3.show(stage, 0.055)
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
V3.show(stage, 0.080)
local REMOTE_CLASSES = {
    RemoteEvent = "RE", RemoteFunction = "RF", UnreliableRemoteEvent = "URE",
    BindableEvent = "BE", BindableFunction = "BF",
}
local function fmt(value)
    if type(value) == "string" then return string.format("%q", value:sub(1, 500)) end
    local ok, text = pcall(tostring, value)
    return ok and text or "<unreadable>"
end
local function attrs(inst)
    local ok, values = pcall(function() return inst:GetAttributes() end)
    if not ok or type(values) ~= "table" then return "" end
    local parts = {}
    for key, value in pairs(values) do parts[#parts+1] = tostring(key) .. "=" .. fmt(value) end
    table.sort(parts)
    return #parts > 0 and (" {" .. table.concat(parts, ", ") .. "}") or ""
end
local everything = {}
local okAll, all = pcall(function() return game:GetDescendants() end)
if okAll then everything = all end
out("==== Remotes (listing only; no calls are sent)")
for i, inst in ipairs(everything) do
    local kind = REMOTE_CLASSES[inst.ClassName]
    if kind then out("[" .. kind .. "] " .. path(inst)) end
    if i % 500 == 0 then task.wait() end
end
out("")

V3.scanInstances(everything)
stage = "ค่าผู้เล่น"

V3.show(stage, 0.105)
local function dumpValues(root, depth, prefix)
    if not root or depth <= 0 or #index >= CONFIG.maxLines then return end
    local ok, children = pcall(function() return root:GetChildren() end)
    if not ok then return end
    for _, child in ipairs(children) do
        if #index >= CONFIG.maxLines then return end
        local line = prefix .. child.Name .. " (" .. child.ClassName .. ")" .. attrs(child)
        if child:IsA("ValueBase") then
            local readable, value = pcall(function() return child.Value end)
            if readable then line = line .. " = " .. fmt(value) end
        end
        out(line)
        if not child:IsA("LuaSourceContainer") then dumpValues(child, depth-1, prefix .. "  ") end
    end
end
out("==== Local player (replicated values only)")
dumpValues(LocalPlayer, 3, "  ")
out("")

stage = "ปุ่ม E"

V3.show(stage, 0.130)
out("==== ProximityPrompts")
for _, inst in ipairs(everything) do
    if inst:IsA("ProximityPrompt") then
        pcall(function()
            out(path(inst) .. " Action=" .. fmt(inst.ActionText) .. " Object=" .. fmt(inst.ObjectText)
                .. " Enabled=" .. tostring(inst.Enabled) .. " Distance=" .. tostring(inst.MaxActivationDistance)
                .. " Hold=" .. tostring(inst.HoldDuration))
        end)
    end
end
out("")

stage = "โครงสร้างแมพ"

V3.show(stage, 0.155)
local function tree(root, depth, prefix)
    if depth <= 0 or #index >= CONFIG.maxLines then return end
    local ok, children = pcall(function() return root:GetChildren() end)
    if not ok then return end
    local counts = {}
    for _, child in ipairs(children) do
        local key = child.Name .. "\0" .. child.ClassName
        counts[key] = (counts[key] or 0) + 1
    end
    local seen = {}
    for _, child in ipairs(children) do
        if #index >= CONFIG.maxLines then return end
        local key = child.Name .. "\0" .. child.ClassName
        seen[key] = (seen[key] or 0) + 1
        if counts[key] <= CONFIG.sameLimit or seen[key] == 1 then
            out(prefix .. child.Name .. " (" .. child.ClassName .. ")"
                .. (counts[key] > CONFIG.sameLimit and (" x" .. counts[key]) or "") .. attrs(child))
            tree(child, depth-1, prefix .. "  ")
        end
    end
end
tree(workspace, CONFIG.workspaceDepth, "")
out("")

---------------------------------------------------------------- ไฟล์ละเอียด (storage / gui / map)
stage = "ไฟล์ละเอียด"
V3.show(stage, 0.180)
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
            parts = parts + #list
        else
            local n = #list
            local limit = opts.scriptGui and 400 or CONFIG.sameLimit -- หน้าต่างสคริปต์: ปุ่มชื่อซ้ำกันเยอะ โชว์ทุกอัน
            local show = (n > limit) and 1 or n
            for i = 1, show do
                local c = list[i]
                if opts.gui and not opts.scriptGui and isHubGui(c) then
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
            if d:IsA("BasePart") then parts = parts + 1 end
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
    V3.show(stage, 0.205)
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
        writefile(ROOT .. "/09_script_gui.txt", "No script GUI found in the current snapshot")
        out("09_script_gui.txt = ไม่มี (ไม่มีหน้าต่างสคริปต์เปิดอยู่)")
    end
end
out("")

---------------------------------------------------------------- สคริปต์
stage = "รวบรวมสคริปต์"
V3.show(stage, 0.230)
local ROBLOX_SKIP = {
    "PlayerModule", "RbxCharacterSounds", "ChatScript", "BubbleChat", "PlayerScriptsLoader",
    "ChatServiceRunner", "ClientChatModules", "ChatModules", "CoreGui", "CorePackages",
}
local function skip(full)
    if not CONFIG.skipRoblox then return false end
    for _, name in ipairs(ROBLOX_SKIP) do
        for segment in full:gmatch("[^.]+") do
            if segment == name then return true end
        end
    end
    return false
end
local scripts, seenScript = {}, {}
local canDecompile = type(decompile) == "function"
local function add(inst)
    if typeof(inst) ~= "Instance" or seenScript[inst] or not SCRIPT_CLASS[inst.ClassName] then return end
    seenScript[inst] = true
    local full = path(inst)
    if not skip(full) then scripts[#scripts+1] = {inst = inst, path = full} end
end
for _, inst in ipairs(everything) do add(inst) end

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
            size = size + #l + 1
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
V3.show(stage, 0.255)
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
    if not CONFIG.dataOnlyLoaded then
        for _, r in ipairs({ game:GetService("ReplicatedStorage"), game:GetService("ReplicatedFirst") }) do
            for _, d in ipairs(r:GetDescendants()) do if d:IsA("ModuleScript") then mods[#mods + 1] = d end end
        end
    end
    if CONFIG.dataOnlyLoaded and #mods == 0 then
        lines[#lines+1] = "No loaded modules available; new modules were NOT required."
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
        local thread = task.spawn(function() ok, val = pcall(require, m.inst); finished = true end)
        local t0 = os.clock()
        while not finished and os.clock() - t0 < CONFIG.moduleTimeout do task.wait() end
        if not finished and type(task.cancel) == "function" then pcall(task.cancel, thread) end
        if finished and ok and val ~= nil then
            local text = ser(val, CONFIG.dataDepth, {}, "")
            V3.entry("module", m.path, text)
            if not text:match("^{ %d+ ฟังก์ชัน }$") and text ~= "{}" then
                lines[#lines + 1] = "-- ==== " .. m.path
                lines[#lines + 1] = text
                lines[#lines + 1] = ""
                done = done + 1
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
V3.show(stage, 0.280)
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
V3.show(stage, 0.305)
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
V3.show(stage, 0.330)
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
V3.show(stage, 0.355)
do
    local lines, save = lineWriter("08_assets.txt", "ไอดีไฟล์ที่ใช้ในเกม (ไอดี  xจำนวนที่ใช้  ตัวอย่างที่อยู่)")
    local groups = { Sound = {}, Animation = {}, Image = {} }
    local function addId(kind, id, inst)
        if not id or id == "" then return end
        local g = groups[kind]
        local e = g[id]
        if not e then g[id] = { n = 1, at = path(inst) } else e.n = e.n + 1 end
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
    if on then nRun = nRun + 1 end
    out(s.inst.ClassName .. "  " .. s.path .. (on and "  [กำลังทำงาน]" or ""))
end
if typeof(getrunningscripts) == "function" then
    out(("(กำลังทำงานอยู่ %d ตัว)"):format(nRun))
else
    out("(ตัวรันนี้ไม่มี getrunningscripts ดูไม่ได้ว่าตัวไหนกำลังทำงาน)")
end

local indexText = table.concat(index, "\n")
writefile(ROOT .. "/00_index.txt", indexText)
if not canDecompile then
    saveIntercepted()
    V3.finishSnapshot()
    notify("บันทึกข้อมูลแล้ว แต่ตัวรันไม่มี decompile: " .. ROOT)
    return
end

stage = "decompile"

V3.show(stage, 0.380)
local fileNo, buf, size, failed = 1, {}, 0, 0
local function flush()
    if #buf == 0 then return end
    local name = "scripts_" .. fileNo .. ".txt"
    writefile(ROOT .. "/" .. name, table.concat(buf))
    out(name .. " = " .. size .. " bytes")
    fileNo = fileNo + 1
    buf, size = {}, 0
end
for i, item in ipairs(scripts) do
    V3.show("ถอดสคริปต์ " .. i .. "/" .. #scripts .. " · แคช " .. V3.cached, .5 + .45 * i / math.max(1,#scripts))
    local key = V3.fingerprint(item)
    local body = V3.cachedSource(key)
    local ok, finished = body ~= nil, body ~= nil
    if not finished then
        local thread = task.spawn(function()
            ok, body = pcall(decompile, item.inst)
            finished = true
        end)
        local deadline = os.clock() + CONFIG.decompileTimeout
        while not finished and os.clock() < deadline do task.wait(0.05) end
        if not finished then
            if type(task.cancel) == "function" then pcall(task.cancel, thread) end
            ok, body = false, "decompile timed out"
        end
        if ok and type(body) == "string" then V3.saveSource(key,body) end
    end
    ok = ok and type(body) == "string"
    V3.mapSource(item, body, ok)
    if not ok then
        failed = failed + 1
        body = "-- Could not decompile: " .. tostring(body):gsub("[\r\n]", " ")
    end
    local block = "\n-- ==== " .. item.path .. " (" .. item.inst.ClassName .. ")"
        .. (running[item.inst] and " [running]" or "") .. "\n" .. body .. "\n"
    -- A single large source stays intact; chunkSize is a target, not a hard limit.
    if size + #block > CONFIG.chunkSize then flush() end
    buf[#buf+1] = block
    size = size + #block
    if i % 10 == 0 then task.wait() end
end
flush()
out("decompile failures: " .. failed)
out("resumed from cache: " .. V3.cached)
out("11_remote_calls.txt = static call references and candidate remote index")
out("12_remote_trace_*.txt = timed outbound observations, if supported")
out("13_changes.txt = differences from previous completed snapshot")
V3.finishSnapshot()
indexText = table.concat(index, "\n")
writefile(ROOT .. "/00_index.txt", indexText)

-- Save Intercepted ครั้งสุดท้าย
saveIntercepted()

notify(string.format("เสร็จ! %d สคริปต์ (พลาด %d) %d ไฟล์โค้ด อยู่ใน %s", #scripts, failed, fileNo - 1, ROOT))
pcall(function()
    if typeof(setclipboard) == "function" then setclipboard(indexText) end
end)
end

local traceback = debug and debug.traceback or function(err) return tostring(err) end
if shared.__GameDumpV3Running then
    warn("[Dump] A dump is already running; wait for it to finish.")
    return
end
shared.__GameDumpV3Running = true
local ok, err = xpcall(main, traceback)
shared.__GameDumpV3Running = false
if not ok then
    notify("Dump พังตอน " .. stage .. ": " .. tostring(err):sub(1, 150))
    warn("[Dump] " .. tostring(err))
end
