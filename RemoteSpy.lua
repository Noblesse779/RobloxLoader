-- Remote Spy: ดูว่าเกมส่งคำสั่งอะไรไปเซิร์ฟ (FireServer / InvokeServer) และได้อะไรกลับมา (OnClientEvent)
-- ใช้คู่กับ Dump.lua: Dump บอกว่ามีรีโมทอะไรบ้าง ตัวนี้บอกว่าตอนกดจริงเกมส่งค่าอะไร
-- ทำงานเฉพาะฝั่งเครื่องเรา ดูอย่างเดียว ไม่แก้/ไม่บล็อกคำสั่งของเกม
-- ปุ่ม:
--   คลิกรายการ = ดูโค้ด Lua ที่ส่งแบบเดียวกันได้  |  คัดลอก = ไปวางในสคริปต์ได้ทันที
--   ซ่อนตัวนี้ = ไม่แสดงรีโมทนั้นอีก (เช่นรีโมทที่ยิงรัวทุกเฟรม)
--   บันทึก = เซฟลงไฟล์ workspace/RemoteSpy/ ไว้ส่งให้ดู
-- ต้องใช้ตัวรันที่มี hookmetamethod (Volt / Potassium / Wave / Delta ฯลฯ ส่วนใหญ่มี)

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local LocalPlayer = Players.LocalPlayer

local env = (typeof(getgenv) == "function" and getgenv()) or _G
env.RSpyRun = (env.RSpyRun or 0) + 1
local RUN = env.RSpyRun
local function alive() return env.RSpyRun == RUN end

local cfg = {
    out = true,        -- ดักฝั่งส่ง (FireServer / InvokeServer)
    inc = false,       -- ดักฝั่งรับ (OnClientEvent) ปิดไว้ก่อน มักยิงเยอะ
    paused = false,
    filter = "",
    maxRows = 300,
}
local hidden = {}      -- [remote] = true
local logs = {}        -- { dir, remote, path, args(packed), code, time, count, key }
local selected = nil
local refreshList      -- forward

---------------------------------------------------------------- แปลงค่าเป็นโค้ด Lua
local SERVICES = {}
for _, s in ipairs(game:GetChildren()) do
    local ok, name = pcall(function() return s.ClassName end)
    if ok then SERVICES[s] = name end
end

local function isIdent(s)
    return type(s) == "string" and s:match("^[%a_][%w_]*$") ~= nil
end
local function pathOf(inst)
    if inst == game then return "game" end
    if inst == workspace then return "workspace" end
    local parts = {}
    local cur = inst
    while cur and cur ~= game do
        local parent = cur.Parent
        if parent == game then
            table.insert(parts, 1, ('game:GetService("%s")'):format(cur.ClassName))
            return table.concat(parts, "")
        end
        if cur == LocalPlayer then
            table.insert(parts, 1, 'game:GetService("Players").LocalPlayer')
            return table.concat(parts, "")
        end
        local n = cur.Name
        table.insert(parts, 1, isIdent(n) and ("." .. n) or ("[" .. ("%q"):format(n) .. "]"))
        cur = parent
    end
    return "nil --[[ " .. tostring(inst) .. " (ไม่มีพ่อ) ]]"
end

local function ser(v, depth, seen)
    depth = depth or 0
    local t = typeof(v)
    if t == "nil" then return "nil" end
    if t == "string" then return ("%q"):format(v) end
    if t == "number" then
        if v ~= v then return "0/0" end
        if v == math.huge then return "math.huge" end
        if v == -math.huge then return "-math.huge" end
        return tostring(v)
    end
    if t == "boolean" then return tostring(v) end
    if t == "Instance" then return pathOf(v) end
    if t == "Vector3" then return ("Vector3.new(%s, %s, %s)"):format(v.X, v.Y, v.Z) end
    if t == "Vector2" then return ("Vector2.new(%s, %s)"):format(v.X, v.Y) end
    if t == "CFrame" then return ("CFrame.new(%s)"):format(table.concat({ v:GetComponents() }, ", ")) end
    if t == "Color3" then return ("Color3.new(%s, %s, %s)"):format(v.R, v.G, v.B) end
    if t == "UDim2" then return ("UDim2.new(%s, %s, %s, %s)"):format(v.X.Scale, v.X.Offset, v.Y.Scale, v.Y.Offset) end
    if t == "UDim" then return ("UDim.new(%s, %s)"):format(v.Scale, v.Offset) end
    if t == "EnumItem" then return tostring(v) end
    if t == "BrickColor" then return ("BrickColor.new(%q)"):format(v.Name) end
    if t == "table" then
        seen = seen or {}
        if seen[v] then return "{ --[[ วนซ้ำ ]] }" end
        if depth > 6 then return "{ --[[ ลึกเกิน ]] }" end
        seen[v] = true
        local out, n = {}, 0
        local isArray = true
        for k in pairs(v) do
            n += 1
            if type(k) ~= "number" or k ~= math.floor(k) or k < 1 then isArray = false end
        end
        if isArray and n == #v then
            for i = 1, #v do out[i] = ser(v[i], depth + 1, seen) end
        else
            for k, val in pairs(v) do
                local key = isIdent(k) and k or ("[" .. ser(k, depth + 1, seen) .. "]")
                table.insert(out, key .. " = " .. ser(val, depth + 1, seen))
                if #out > 200 then table.insert(out, "--[[ ... ]]") break end
            end
        end
        seen[v] = nil
        if #out == 0 then return "{}" end
        local pad = string.rep("    ", depth + 1)
        return "{\n" .. pad .. table.concat(out, ",\n" .. pad) .. "\n" .. string.rep("    ", depth) .. "}"
    end
    return "nil --[[ " .. t .. ": " .. tostring(v) .. " ]]"
end

local function argsCode(args)
    local list = {}
    for i = 1, args.n do list[i] = ser(args[i], 0) end
    return table.concat(list, ", ")
end

local function makeCode(entry)
    local p = entry.path
    if entry.dir == "out" then
        local call = entry.method == "InvokeServer" and "InvokeServer" or "FireServer"
        local a = argsCode(entry.args)
        if call == "InvokeServer" then
            return ("local remote = %s\nlocal result = remote:InvokeServer(%s)\nprint(result)"):format(p, a)
        end
        return ("local remote = %s\nremote:FireServer(%s)"):format(p, a)
    end
    return ("-- ได้รับจากเซิร์ฟ\nlocal remote = %s\nremote.OnClientEvent:Connect(function(...)\n    print(...)\nend)\n-- ค่าที่ได้ครั้งนี้: %s"):format(p, argsCode(entry.args))
end

local function short(args)
    local s = {}
    for i = 1, math.min(args.n, 4) do
        local v = args[i]
        local t = typeof(v)
        if t == "string" then s[i] = ('"' .. (#v > 18 and v:sub(1, 18) .. "…" or v) .. '"')
        elseif t == "table" then s[i] = "{…}"
        elseif t == "Instance" then s[i] = v.Name
        else s[i] = tostring(v) end
    end
    if args.n > 4 then table.insert(s, "…") end
    return table.concat(s, ", ")
end

---------------------------------------------------------------- บันทึกรายการ
local function record(dir, remote, method, args)
    if not alive() or cfg.paused then return end
    if hidden[remote] then return end
    local ok, path = pcall(pathOf, remote)
    if not ok then path = tostring(remote) end
    local key = dir .. "|" .. path .. "|" .. short(args)
    local last = logs[1]
    if last and last.key == key and os.clock() - last.at < 3 then
        last.count += 1; last.at = os.clock()
        if refreshList then refreshList() end
        return
    end
    local entry = {
        dir = dir, remote = remote, method = method, path = path, args = args,
        time = os.date("%H:%M:%S"), at = os.clock(), count = 1, key = key,
    }
    table.insert(logs, 1, entry)
    while #logs > cfg.maxRows do table.remove(logs) end
    if refreshList then refreshList() end
end

---------------------------------------------------------------- ดักฝั่งส่ง (hook ครั้งเดียว รันซ้ำแค่เปลี่ยนตัวรับ)
env.RSpyRecord = function(dir, remote, method, args)
    if cfg.out then task.spawn(record, dir, remote, method, args) end
end
local hookOk, hookErr = true, nil
if not env.RSpyHooked then
    if typeof(hookmetamethod) ~= "function" or typeof(getnamecallmethod) ~= "function" then
        hookOk, hookErr = false, "ตัวรันนี้ไม่มี hookmetamethod ดักฝั่งส่งไม่ได้ (ดักฝั่งรับยังใช้ได้)"
    else
        local wrap = (typeof(newcclosure) == "function") and newcclosure or function(f) return f end
        local isCaller = (typeof(checkcaller) == "function") and checkcaller or function() return false end
        local old
        local ok, err = pcall(function()
            old = hookmetamethod(game, "__namecall", wrap(function(self, ...)
                local method = getnamecallmethod()
                if (method == "FireServer" or method == "InvokeServer" or method == "fireServer" or method == "invokeServer")
                    and not isCaller() and typeof(self) == "Instance" then
                    local cls = self.ClassName
                    if cls == "RemoteEvent" or cls == "RemoteFunction" or cls == "UnreliableRemoteEvent" then
                        local f = env.RSpyRecord
                        if f then pcall(f, "out", self, (method:gsub("^%l", string.upper)), table.pack(...)) end
                    end
                end
                return old(self, ...)
            end))
        end)
        if ok then env.RSpyHooked = true else hookOk, hookErr = false, "hook ไม่สำเร็จ: " .. tostring(err) end
    end
end

---------------------------------------------------------------- ดักฝั่งรับ (OnClientEvent)
local conns = {}
local function watch(r)
    if conns[r] then return end
    if not (r:IsA("RemoteEvent") or r:IsA("UnreliableRemoteEvent")) then return end
    conns[r] = r.OnClientEvent:Connect(function(...)
        if alive() and cfg.inc then record("in", r, "OnClientEvent", table.pack(...)) end
    end)
end
task.spawn(function()
    for _, d in ipairs(game:GetDescendants()) do
        pcall(watch, d)
    end
end)
local addConn = game.DescendantAdded:Connect(function(d) if alive() then pcall(watch, d) end end)

---------------------------------------------------------------- หน้าต่าง
local C = {
    bg = Color3.fromRGB(18, 18, 24), top = Color3.fromRGB(24, 24, 32), card = Color3.fromRGB(30, 30, 40),
    row = Color3.fromRGB(26, 26, 35), sel = Color3.fromRGB(52, 44, 92), line = Color3.fromRGB(52, 52, 68),
    fg = Color3.fromRGB(235, 235, 245), dim = Color3.fromRGB(150, 150, 168), accent = Color3.fromRGB(124, 92, 255),
    out = Color3.fromRGB(96, 165, 250), inc = Color3.fromRGB(52, 211, 153), red = Color3.fromRGB(229, 72, 77),
    on = Color3.fromRGB(70, 190, 120), off = Color3.fromRGB(60, 60, 76),
}
local F, FB, FC = Enum.Font.Gotham, Enum.Font.GothamBold, Enum.Font.Code

local function new(class, props, parent)
    local o = Instance.new(class)
    for k, v in pairs(props or {}) do o[k] = v end
    if parent then o.Parent = parent end
    return o
end
local function round(o, r) new("UICorner", { CornerRadius = UDim.new(0, r or 6) }, o); return o end

local guiParent = (typeof(gethui) == "function" and gethui()) or game:GetService("CoreGui")
pcall(function() local o = guiParent:FindFirstChild("RemoteSpyUI"); if o then o:Destroy() end end)
local gui = new("ScreenGui", { Name = "RemoteSpyUI", ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 60 })
if not pcall(function() gui.Parent = guiParent end) or not gui.Parent then gui.Parent = LocalPlayer:WaitForChild("PlayerGui") end

local W, H = 760, 460
local main = round(new("Frame", { Size = UDim2.fromOffset(W, H), Position = UDim2.new(0.5, -W / 2, 0.5, -H / 2), BackgroundColor3 = C.bg, BorderSizePixel = 0 }, gui), 10)
new("UIStroke", { Color = C.line }, main)
local scale = new("UIScale", {}, main)
pcall(function()
    local vp = workspace.CurrentCamera.ViewportSize
    scale.Scale = math.clamp(math.min(vp.X / (W + 30), vp.Y / (H + 30)), 0.5, 1)
end)

local top = round(new("Frame", { Size = UDim2.new(1, 0, 0, 36), BackgroundColor3 = C.top, BorderSizePixel = 0 }, main), 10)
new("Frame", { Size = UDim2.new(1, 0, 0, 10), Position = UDim2.new(0, 0, 1, -10), BackgroundColor3 = C.top, BorderSizePixel = 0 }, top)
new("TextLabel", { Text = "📡 Remote Spy", Font = FB, TextSize = 15, TextColor3 = C.fg, BackgroundTransparency = 1,
    TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(0, 200, 1, 0), Position = UDim2.fromOffset(12, 0) }, top)
local statusL = new("TextLabel", { Text = "", Font = F, TextSize = 12, TextColor3 = C.dim, BackgroundTransparency = 1,
    TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, -300, 1, 0), Position = UDim2.fromOffset(150, 0) }, top)
local function topBtn(x, txt, col)
    return round(new("TextButton", { Text = txt, Font = FB, TextSize = 13, TextColor3 = C.fg, BackgroundColor3 = col or C.card,
        Size = UDim2.fromOffset(26, 26), Position = UDim2.new(1, x, 0.5, -13), AutoButtonColor = true }, top), 6)
end
local bClose = topBtn(-32, "✕", C.red)
local bMin = topBtn(-62, "–")

-- ลาก
do
    local drag, st, sp
    top.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            drag, st, sp = true, i.Position, main.Position
            i.Changed:Connect(function() if i.UserInputState == Enum.UserInputState.End then drag = false end end)
        end
    end)
    UIS.InputChanged:Connect(function(i)
        if drag and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
            local d = i.Position - st
            main.Position = UDim2.new(sp.X.Scale, sp.X.Offset + d.X / scale.Scale, sp.Y.Scale, sp.Y.Offset + d.Y / scale.Scale)
        end
    end)
end

local body = new("Frame", { Size = UDim2.new(1, 0, 1, -36), Position = UDim2.fromOffset(0, 36), BackgroundTransparency = 1 }, main)

-- แถบเครื่องมือ
local bar = new("Frame", { Size = UDim2.new(1, -20, 0, 30), Position = UDim2.fromOffset(10, 8), BackgroundTransparency = 1 }, body)
new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, bar)
local order = 0
local function chip(text, w, getOn, onClick)
    order += 1
    local b = round(new("TextButton", { Text = text, Font = FB, TextSize = 12, TextColor3 = C.fg, Size = UDim2.fromOffset(w, 28),
        BackgroundColor3 = C.card, AutoButtonColor = true, LayoutOrder = order }, bar), 6)
    local function paint() if getOn then b.BackgroundColor3 = getOn() and C.on or C.off end end
    b.MouseButton1Click:Connect(function() onClick(b); paint() end)
    paint()
    return b, paint
end
chip("↑ ส่ง", 70, function() return cfg.out end, function() cfg.out = not cfg.out end)
chip("↓ รับ", 70, function() return cfg.inc end, function() cfg.inc = not cfg.inc end)
chip("⏸ หยุดชั่วคราว", 120, function() return not cfg.paused end, function(b)
    cfg.paused = not cfg.paused
    b.Text = cfg.paused and "▶ ดักต่อ" or "⏸ หยุดชั่วคราว"
end)
chip("ล้าง", 56, nil, function() table.clear(logs); selected = nil; refreshList() end)
chip("คืนที่ซ่อน", 86, nil, function() table.clear(hidden); refreshList() end)
order += 1
local filterBox = round(new("TextBox", { Text = "", PlaceholderText = "🔍 กรองชื่อรีโมท...", Font = F, TextSize = 12, TextColor3 = C.fg,
    PlaceholderColor3 = C.dim, BackgroundColor3 = C.card, ClearTextOnFocus = false, Size = UDim2.fromOffset(190, 28), LayoutOrder = order }, bar), 6)
new("UIPadding", { PaddingLeft = UDim.new(0, 8) }, filterBox)
filterBox:GetPropertyChangedSignal("Text"):Connect(function() cfg.filter = filterBox.Text:lower(); refreshList() end)
chip("💾 บันทึก", 82, nil, function()
    if typeof(writefile) ~= "function" then statusL.Text = "ตัวรันนี้บันทึกไฟล์ไม่ได้"; return end
    local lines = {}
    for i = #logs, 1, -1 do
        local e = logs[i]
        table.insert(lines, ("-- [%s] %s %s x%d\n%s\n"):format(e.time, e.dir == "out" and "ส่ง" or "รับ", e.path, e.count, makeCode(e)))
    end
    local ok = pcall(function()
        if typeof(isfolder) == "function" and not isfolder("RemoteSpy") then makefolder("RemoteSpy") end
        writefile(("RemoteSpy/%d_%s.lua"):format(game.PlaceId, os.date("%Y%m%d_%H%M%S")), table.concat(lines, "\n"))
    end)
    statusL.Text = ok and ("บันทึกแล้ว %d รายการ -> workspace/RemoteSpy/"):format(#logs) or "บันทึกไม่สำเร็จ"
end)

-- รายการ (ซ้าย)
local listF = round(new("ScrollingFrame", { Size = UDim2.new(0, 360, 1, -56), Position = UDim2.fromOffset(10, 46), BackgroundColor3 = C.card,
    BorderSizePixel = 0, ScrollBarThickness = 4, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y }, body), 8)
new("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder }, listF)
new("UIPadding", { PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 6), PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4) }, listF)

-- รายละเอียด (ขวา)
local det = round(new("Frame", { Size = UDim2.new(1, -390, 1, -56), Position = UDim2.fromOffset(380, 46), BackgroundColor3 = C.card, BorderSizePixel = 0 }, body), 8)
local detTitle = new("TextLabel", { Text = "เลือกรายการทางซ้ายเพื่อดูโค้ด", Font = FB, TextSize = 13, TextColor3 = C.fg, BackgroundTransparency = 1,
    TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Size = UDim2.new(1, -20, 0, 22), Position = UDim2.fromOffset(10, 6) }, det)
local detInfo = new("TextLabel", { Text = "", Font = F, TextSize = 11, TextColor3 = C.dim, BackgroundTransparency = 1,
    TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, -20, 0, 16), Position = UDim2.fromOffset(10, 28) }, det)
local codeScroll = round(new("ScrollingFrame", { Size = UDim2.new(1, -20, 1, -100), Position = UDim2.fromOffset(10, 48), BackgroundColor3 = C.bg,
    BorderSizePixel = 0, ScrollBarThickness = 4, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.XY }, det), 6)
local codeBox = new("TextBox", { Text = "", Font = FC, TextSize = 13, TextColor3 = C.fg, BackgroundTransparency = 1, ClearTextOnFocus = false,
    TextEditable = false, MultiLine = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
    Size = UDim2.new(1, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.XY }, codeScroll)
new("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingTop = UDim.new(0, 6), PaddingRight = UDim.new(0, 8), PaddingBottom = UDim.new(0, 6) }, codeBox)
local actions = new("Frame", { Size = UDim2.new(1, -20, 0, 32), Position = UDim2.new(0, 10, 1, -42), BackgroundTransparency = 1 }, det)
new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6) }, actions)
local function act(text, w, col, fn)
    local b = round(new("TextButton", { Text = text, Font = FB, TextSize = 12, TextColor3 = C.fg, BackgroundColor3 = col or C.off,
        Size = UDim2.fromOffset(w, 30), AutoButtonColor = true }, actions), 6)
    b.MouseButton1Click:Connect(function() if selected then fn(selected) end end)
end
act("📋 คัดลอกโค้ด", 110, C.accent, function(e)
    local f = (typeof(setclipboard) == "function" and setclipboard) or (typeof(toclipboard) == "function" and toclipboard)
    if f then pcall(f, makeCode(e)); statusL.Text = "คัดลอกโค้ดแล้ว" else statusL.Text = "ตัวรันนี้คัดลอกไม่ได้ (ลากคลุมข้อความในกล่องแทน)" end
end)
act("📋 คัดลอกที่อยู่", 110, nil, function(e)
    local f = (typeof(setclipboard) == "function" and setclipboard) or (typeof(toclipboard) == "function" and toclipboard)
    if f then pcall(f, e.path); statusL.Text = "คัดลอกที่อยู่รีโมทแล้ว" end
end)
act("🙈 ซ่อนตัวนี้", 96, nil, function(e)
    hidden[e.remote] = true
    for i = #logs, 1, -1 do if logs[i].remote == e.remote then table.remove(logs, i) end end
    selected = nil; refreshList()
end)

local function showDetail(e)
    selected = e
    if not e then
        detTitle.Text = "เลือกรายการทางซ้ายเพื่อดูโค้ด"; detInfo.Text = ""; codeBox.Text = ""
        return
    end
    detTitle.Text = (e.dir == "out" and "↑ ส่ง  " or "↓ รับ  ") .. e.path
    detInfo.Text = ("%s • %s • %d ค่า • x%d"):format(e.time, e.method, e.args.n, e.count)
    local ok, code = pcall(makeCode, e)
    codeBox.Text = ok and code or ("-- แปลงเป็นโค้ดไม่ได้: " .. tostring(code))
end

local rowPool = {}      -- แถวที่สร้างไว้แล้ว (ใช้ซ้ำ ไม่สร้างใหม่ทุกครั้ง)
local rowEntry = {}     -- [แถว] = รายการที่แถวนั้นแสดงอยู่
local pending = false
local function makeRow(i)
    local r = round(new("TextButton", { Text = "", AutoButtonColor = true, Size = UDim2.new(1, 0, 0, 38), BackgroundColor3 = C.row, LayoutOrder = i }, listF), 5)
    new("TextLabel", { Name = "A", Font = FB, TextSize = 12, BackgroundTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd, Size = UDim2.new(1, -60, 0, 18), Position = UDim2.fromOffset(8, 2) }, r)
    new("TextLabel", { Name = "B", Font = F, TextSize = 11, TextColor3 = C.dim, BackgroundTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd, Size = UDim2.new(1, -16, 0, 16), Position = UDim2.fromOffset(8, 19) }, r)
    new("TextLabel", { Name = "N", Font = FB, TextSize = 11, TextColor3 = C.dim, BackgroundTransparency = 1, TextXAlignment = Enum.TextXAlignment.Right,
        Size = UDim2.new(0, 52, 0, 18), Position = UDim2.new(1, -58, 0, 2) }, r)
    r.MouseButton1Click:Connect(function()
        showDetail(rowEntry[r])
        refreshList()
    end)
    return r
end
refreshList = function()
    if pending then return end
    pending = true
    task.delay(0.15, function()
        pending = false
        if not gui.Parent then return end
        local shown = 0
        for _, e in ipairs(logs) do
            if cfg.filter == "" or e.path:lower():find(cfg.filter, 1, true) then
                shown += 1
                local r = rowPool[shown]
                if not r then r = makeRow(shown); rowPool[shown] = r end
                rowEntry[r] = e
                r.Visible = true
                r.LayoutOrder = shown
                local ok, nm = pcall(function() return e.remote.Name end)
                r.A.Text = (e.dir == "out" and "↑ " or "↓ ") .. (ok and nm or "?") .. (e.method == "InvokeServer" and "  (Invoke)" or "")
                r.A.TextColor3 = e.dir == "out" and C.out or C.inc
                r.B.Text = e.time .. "  " .. short(e.args)
                r.N.Text = e.count > 1 and ("x" .. e.count) or ""
                r.BackgroundColor3 = (selected == e) and C.sel or C.row
            end
        end
        for i = shown + 1, #rowPool do rowPool[i].Visible = false; rowEntry[rowPool[i]] = nil end
        statusL.Text = (hookOk and "" or ("⚠ " .. tostring(hookErr) .. "  ")) .. ("แสดง %d / %d รายการ%s"):format(shown, #logs, cfg.paused and "  (หยุดชั่วคราว)" or "")
        if selected then
            -- อัปเดตจำนวนครั้งของรายการที่เปิดดูอยู่
            detInfo.Text = ("%s • %s • %d ค่า • x%d"):format(selected.time, selected.method, selected.args.n, selected.count)
        end
    end)
end

local minimized = false
bMin.MouseButton1Click:Connect(function()
    minimized = not minimized
    body.Visible = not minimized
    main.Size = UDim2.fromOffset(W, minimized and 36 or H)
end)
bClose.MouseButton1Click:Connect(function()
    env.RSpyRun += 1
    env.RSpyRecord = nil
    for _, c in pairs(conns) do pcall(function() c:Disconnect() end) end
    pcall(function() addConn:Disconnect() end)
    gui:Destroy()
end)
UIS.InputBegan:Connect(function(i, gp)
    if not gp and alive() and i.KeyCode == Enum.KeyCode.RightShift then main.Visible = not main.Visible end
end)

refreshList()
statusL.Text = hookOk and "กำลังดัก… ลองกดอะไรในเกมดู (RightShift = ซ่อน/โชว์)" or ("⚠ " .. tostring(hookErr))
