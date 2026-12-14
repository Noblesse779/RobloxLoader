-- ถนนสู่พื้นที่ 51 (Road to Area 51) | PlaceId 115862955981341
-- อ่านจากดั้มเกม:
--   ล็อบบี้ = workspace.BootMode == "Lobby"   ข้อมูลเซฟ = require(ClientModules.ClientSavedData).Data
--   รายวัน    : Remotes.DailyStreakClaim:InvokeServer()  เมื่อ LocalPlayer.R51StreakReady == true
--   ดัชนีศัตรู : Remotes.EnemyIndexClaim:InvokeServer("All")
--   แบดจ์     : Remotes.BadgeClaim:InvokeServer("One", id)  เมื่อ Data.GameBadges[id] และยังไม่อยู่ใน Data.BadgeClaims
--   โค้ด      : Remotes.RedeemCode:InvokeServer(โค้ด)   โค้ดของเกม = CodesConfig.BUILTIN
--   กล่องฟรี  : Remotes.SalvageOpen:InvokeServer("bank", จำนวน<=10)  จำนวนที่รอเปิด = LocalPlayer.R51SalvageBank
--   คลาส / รถ : Remotes.ClassEquip:InvokeServer(id) / Remotes.TruckEquip:InvokeServer(id)
--   ปาร์ตี้    : เดินเข้าท้ายรถ (Lobby.SpawnTrucks.*.BackOfTruck) -> IsCreatingParty -> Remotes.CreateParty:FireServer({MaxPlayers, FriendsOnly})
--   ในด่าน   : Road51.Net  event("GrabReq")(ของ) -> event("PackStash")(ของ)   ของ = แท็ก R51Grab, ระยะ 12.5
--              event("SupplyUse")(Tool ที่มี R51Supply)   func("RepairRV")()   func("BuildUpgrade")(id)
--              รถ = workspace.R51Vehicles.RV (Health/HealthMax)  เศษเหล็ก = ReplicatedStorage.Road51.Scrap
--   จบรอบ    : workspace.RunTerminated / RunCompleted -> Remotes.GameOverToLobby:FireServer()
-- ไม่แตะ: เกมพาส / ของเติมเงิน / กล่อง Top Secret / ระบบยิง
-- ทุกฟังก์ชันเริ่มที่ "ปิด"

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local TeleportService = game:GetService("TeleportService")
local VirtualUser = game:GetService("VirtualUser")
local LocalPlayer = Players.LocalPlayer

local VERSION = "v9 • 14/12"
local env = (typeof(getgenv) == "function" and getgenv()) or _G
env.R51Run = (env.R51Run or 0) + 1
local RUN = env.R51Run
local function alive() return env.R51Run == RUN end

local logs = {}
local function log(s)
    table.insert(logs, 1, os.date("%H:%M:%S ") .. tostring(s))
    while #logs > 14 do table.remove(logs) end
end

local function req(inst)
    if not inst then return nil end
    local ok, m = pcall(require, inst)
    if ok then return m end
    log("โหลด " .. inst.Name .. " ไม่ได้")
    return nil
end
local function child(parent, ...)
    local cur = parent
    for _, n in ipairs({ ... }) do
        if not cur then return nil end
        cur = cur:WaitForChild(n, 10)
    end
    return cur
end

local Remotes = RS:WaitForChild("Remotes", 20)
local Road51 = RS:WaitForChild("Road51", 20)
local SavedData = req(child(RS, "ClientModules", "ClientSavedData"))
local CodesConfig = req(child(RS, "Shared", "CodesConfig"))
local BadgesConfig = req(child(RS, "Shared", "BadgesConfig"))
local ClassConfig = req(child(RS, "Shared", "ClassConfig"))
local TruckSkins = req(child(Road51, "TruckSkins"))
local Upgrades = req(child(Road51, "Upgrades"))
local Supplies = req(child(Road51, "Supplies"))
local Grab = req(child(Road51, "Grab"))

local function inLobby() return workspace:GetAttribute("BootMode") == "Lobby" end
local function saved()
    local d = SavedData and SavedData.Data
    return type(d) == "table" and d or {}
end
local function remote(name)
    return Remotes and Remotes:FindFirstChild(name)
end
local function invokeR(name, ...)
    local r = remote(name)
    if not (r and r:IsA("RemoteFunction")) then return nil, "ไม่มีรีโมท " .. name end
    local args = table.pack(...)
    local ok, res = pcall(function() return r:InvokeServer(table.unpack(args, 1, args.n)) end)
    if not ok then return nil, tostring(res) end
    return res
end
local function fireR(name, ...)
    local r = remote(name)
    if r and r:IsA("RemoteEvent") then
        local args = table.pack(...)
        pcall(function() r:FireServer(table.unpack(args, 1, args.n)) end)
    end
end
-- รีโมทในด่านอยู่ที่ ReplicatedStorage.Road51.Remotes
-- (ไม่ใช้ Road51.Net ของเกม เพราะมันรอรีโมทแบบไม่มีกำหนด ถ้ายังไม่มีสคริปต์จะค้างทั้งตัว)
local function netRemote(name)
    local folder = Road51 and Road51:FindFirstChild("Remotes")
    return folder and folder:FindFirstChild(name)
end
local function netEvent(name, ...)
    local r = netRemote(name)
    if not r then return end
    local args = table.pack(...)
    pcall(function() r:FireServer(table.unpack(args, 1, args.n)) end)
end
local function netFunc(name, ...)
    local r = netRemote(name)
    if not (r and r:IsA("RemoteFunction")) then return nil, "ไม่มีรีโมท " .. name end
    local args = table.pack(...)
    local ok, a, b = pcall(function() return r:InvokeServer(table.unpack(args, 1, args.n)) end)
    if ok then return a, b end
    return nil, tostring(a)
end
local function okOf(r) return r == true or (type(r) == "table" and r.ok == true) end
local function codeOf(r, err)
    if okOf(r) then return "สำเร็จ" end
    if type(r) == "table" then return tostring(r.code or r.msg or "ไม่สำเร็จ") end
    return err or "ไม่สำเร็จ"
end

local function hrp()
    local c = LocalPlayer.Character
    return c and c:FindFirstChild("HumanoidRootPart")
end
local function humanoid()
    local c = LocalPlayer.Character
    return c and c:FindFirstChildOfClass("Humanoid")
end

---------------------------------------------------------------- ค่าตั้ง
local cfg = {
    -- ล็อบบี้
    dailyAuto = false, indexAuto = false, badgeAuto = false, codesAuto = false, crateAuto = false,
    lobbyEvery = 120,
    partyAuto = false, partySize = 4, partyFriends = false,
    -- ในด่าน
    lootAuto = false, ammoAuto = false, scrapAuto = false, searchAuto = false, supplyAuto = false, sellAuto = false,
    healAuto = false, healAt = 40,
    repairAuto = false, repairAt = 50,
    upgradeAuto = false, upgradeKeep = 0, upgradeOrder = "ถูกสุดก่อน",
    lobbyReturn = false,
    -- มองเห็น
    espLoot = false, espEnemy = false, espDist = 250,
    -- อื่นๆ
    antiAfk = false,
}
local stat = {
    esp = "-", extra = "-", sell = "-", extraGot = 0, sold = 0, lobby = "-", party = "-", loot = "-", heal = "-", rv = "-", upgrade = "-", codes = "-", ammo = "-",
    looted = 0, healed = 0, repaired = 0, built = 0, ammoGot = 0,
}

---------------------------------------------------------------- ล็อบบี้: รับของ
local function claimDaily()
    if LocalPlayer:GetAttribute("R51StreakReady") ~= true then return "ยังไม่ถึงเวลา" end
    local r, e = invokeR("DailyStreakClaim")
    if okOf(r) then log("รับของรายวันแล้ว (วันที่ " .. tostring(type(r) == "table" and r.day or "?") .. ")") end
    return codeOf(r, e)
end
local function claimIndex()
    local r, e = invokeR("EnemyIndexClaim", "All")
    if okOf(r) then log("รับรางวัลดัชนีศัตรูแล้ว") end
    return codeOf(r, e)
end
local function claimBadges()
    local d = saved()
    local owned = type(d.GameBadges) == "table" and d.GameBadges or {}
    local claimed = type(d[BadgesConfig and BadgesConfig.CLAIMED_KEY or "BadgeClaims"]) == "table" and d[BadgesConfig and BadgesConfig.CLAIMED_KEY or "BadgeClaims"] or {}
    local got = 0
    for key, def in pairs(BadgesConfig and BadgesConfig.ById or {}) do
        local id = type(def) == "table" and def.Id or key
        if owned[id] == true and claimed[id] ~= true then
            if okOf(invokeR("BadgeClaim", "One", id)) then got += 1 end
            task.wait(0.4)
        end
    end
    if got > 0 then log(("รับรางวัลแบดจ์ %d อัน"):format(got)) end
    return got > 0 and ("ได้ " .. got .. " อัน") or "ไม่มีค้าง"
end
local triedCodes = {}
local function redeemCodes(list)
    local out = {}
    for _, code in ipairs(list) do
        if not triedCodes[code] then
            local r, e = invokeR("RedeemCode", code)
            local msg = codeOf(r, e)
            triedCodes[code] = true
            table.insert(out, code .. ": " .. msg)
            if okOf(r) then log("แลกโค้ด " .. code .. " สำเร็จ") end
            task.wait(0.8)
        end
    end
    stat.codes = #out > 0 and table.concat(out, "\n") or "ไม่มีโค้ดใหม่"
end
local function gameCodes()
    local list = {}
    local now = workspace:GetServerTimeNow()
    for code, info in pairs(CodesConfig and CodesConfig.BUILTIN or {}) do
        if type(info) ~= "table" or not info.expires or info.expires > now then table.insert(list, code) end
    end
    table.sort(list)
    return list
end
local function openCrates()
    local bank = tonumber(LocalPlayer:GetAttribute("R51SalvageBank")) or 0
    if bank <= 0 then return "ไม่มีกล่องรอเปิด" end
    local r, e = invokeR("SalvageOpen", "bank", math.min(bank, 10))
    if okOf(r) then log(("เปิดกล่องฟรี %d กล่อง"):format(math.min(bank, 10))) end
    return codeOf(r, e)
end
local function lobbyClaimAll(force)
    if not inLobby() then stat.lobby = "ไม่ได้อยู่ในล็อบบี้"; return end
    local out = {}
    if force or cfg.dailyAuto then table.insert(out, "รายวัน: " .. claimDaily()); task.wait(0.5) end
    if force or cfg.indexAuto then table.insert(out, "ดัชนีศัตรู: " .. claimIndex()); task.wait(0.5) end
    if force or cfg.badgeAuto then table.insert(out, "แบดจ์: " .. claimBadges()); task.wait(0.5) end
    if force or cfg.crateAuto then table.insert(out, "กล่องฟรี: " .. openCrates()); task.wait(0.5) end
    if force or cfg.codesAuto then redeemCodes(gameCodes()) end
    stat.lobby = os.date("%H:%M ") .. table.concat(out, " • ")
end

---------------------------------------------------------------- ล็อบบี้: ตั้งปาร์ตี้แล้วออกเดินทาง
local function partyState()
    if LocalPlayer:GetAttribute("Launching") == true then return "launching" end
    if LocalPlayer:GetAttribute("IsCreatingParty") == true then return "creating" end
    if LocalPlayer:GetAttribute("IsInParty") == true then return "in" end
    return nil
end
local function freeTruck()
    local lobby = workspace:FindFirstChild("Lobby")
    local trucks = lobby and lobby:FindFirstChild("SpawnTrucks")
    local root = hrp()
    if not (trucks and root) then return nil end
    local best, bestD
    for _, t in ipairs(trucks:GetChildren()) do
        local door = t:FindFirstChild("BackOfTruck", true)
        if door and door:IsA("BasePart") and t:GetAttribute("Boardable") ~= false and t:GetAttribute("Crew") == nil then
            local dist = math.floor((door.Position - root.Position).Magnitude)
            if not bestD or dist < bestD then best, bestD = door, dist end
        end
    end
    return best
end
local lastPartyTry = 0
local function partyStep()
    local st = partyState()
    if st == "creating" then
        fireR("CreateParty", { MaxPlayers = cfg.partySize, FriendsOnly = cfg.partyFriends })
        stat.party = ("สร้างปาร์ตี้ %d คน%s แล้ว รอออกเดินทาง"):format(cfg.partySize, cfg.partyFriends and " (เพื่อนเท่านั้น)" or "")
        log(stat.party)
        task.wait(3)
        return
    end
    if st then
        stat.party = st == "launching" and "กำลังออกเดินทาง..." or "อยู่ในปาร์ตี้แล้ว รอนับถอยหลัง"
        return
    end
    if os.clock() - lastPartyTry < 12 then return end
    lastPartyTry = os.clock()
    local door = freeTruck()
    local hum, root = humanoid(), hrp()
    if not (door and hum and root) then stat.party = "หารถว่างไม่เจอ"; return end
    stat.party = "เดินไปที่รถ..."
    hum:MoveTo(door.Position)
    local t0 = os.clock()
    while alive() and cfg.partyAuto and os.clock() - t0 < 8 and not partyState() do task.wait(0.25) end
    if not partyState() and alive() and cfg.partyAuto then
        root.CFrame = door.CFrame + Vector3.new(0, 3, 0)
        task.wait(1.5)
    end
end

---------------------------------------------------------------- ในด่าน: ปุ่ม E รอบตัว (ดั้มในด่าน)
--   Map.R51Loot.*  : Grab "$14" (เงิน) / Take "SHELLS  ×4" "PISTOL  ×7" (กระสุน)
local function promptKind(p)
    local a, o = p.ActionText or "", p.ObjectText or ""
    if a == "Grab" and o:find("%$") then return "cash" end
    if a == "Salvage" then return "scrap" end
    if a == "Search" then return "search" end
    if a == "Take" then
        if o:find("First Aid") or o:find("Bandage") then return "heal" end
        if o:find("Gas") then return "gas" end
        if o:find("×") or o:find("AMMO") or o:find("SHELLS") then return "ammo" end
    end
    return nil
end
local prompts = {}
local function watchPrompt(p)
    if p:IsA("ProximityPrompt") and promptKind(p) then prompts[p] = true end
end
task.spawn(function()
    for _, d in ipairs(workspace:GetDescendants()) do watchPrompt(d) end
end)
workspace.DescendantAdded:Connect(function(d)
    if alive() and d:IsA("ProximityPrompt") then task.defer(watchPrompt, d) end
end)
local function promptPos(p)
    local a = p.Parent
    if a and a:IsA("Attachment") then return a.WorldPosition end
    if a and a:IsA("BasePart") then return a.Position end
    if a and a:IsA("Model") and a.PrimaryPart then return a.PrimaryPart.Position end
    return nil
end
local function pressPrompt(p)
    if typeof(fireproximityprompt) == "function" then
        if pcall(fireproximityprompt, p) then return end
    end
    pcall(function()
        p:InputHoldBegin()
        task.wait((p.HoldDuration or 0) + 0.1)
        p:InputHoldEnd()
    end)
end
local pressedAt = {}
-- ปุ่ม E ชนิดที่ต้องการที่อยู่ในระยะกด
local function nearPrompts(kind, root)
    local out = {}
    for p in pairs(prompts) do
        if not p.Parent then
            prompts[p] = nil
        elseif p.Enabled and promptKind(p) == kind and os.clock() - (pressedAt[p] or 0) > 2 then
            local pos = promptPos(p)
            if pos and (pos - root.Position).Magnitude <= p.MaxActivationDistance - 0.5 then table.insert(out, p) end
        end
    end
    return out
end

---------------------------------------------------------------- ในด่าน: เก็บของอัตโนมัติ (แพงสุดก่อน + สลับของในกระเป๋า)
--   ราคา = require(Road51.Value).price(ของ)   กระเป๋า = LocalPlayer.R51Pack (Model)  ช่อง = LocalPlayer.PackMax
--   เก็บ = event("GrabReq")(ของ) -> event("PackStash")(ของ)   เอาออก = event("PackTake")(ตำแหน่งวาง, nil, ของ)
local ValueMod = req(Road51 and Road51:FindFirstChild("Value"))
local function priceOf(m)
    if not ValueMod then return 0 end
    local ok, p = pcall(ValueMod.price, m)
    return ok and math.floor(tonumber(p) or 0) or 0
end
local function packItems()
    local folder = LocalPlayer:FindFirstChild((Grab and Grab.PACK_FOLDER) or "R51Pack")
    local list = {}
    for _, c in ipairs(folder and folder:GetChildren() or {}) do
        if c:IsA("Model") then table.insert(list, c) end
    end
    return list
end
local function packFull()
    local max = LocalPlayer:GetAttribute("PackMax")
    local folder = LocalPlayer:FindFirstChild((Grab and Grab.PACK_FOLDER) or "R51Pack")
    local n = folder and #packItems() or (tonumber(LocalPlayer:GetAttribute("PackCount")) or 0)
    return type(max) == "number" and n >= max, n, max
end
local skipUntil = {}
local function lootable(item, root)
    if not (item:IsA("Model") and item:IsDescendantOf(workspace) and item.PrimaryPart) then return false end
    if item:GetAttribute("CarriedBy") then return false end
    if (skipUntil[item] or 0) > os.clock() then return false end
    if (item:GetAttribute("NoPickupUntil") or 0) > workspace:GetServerTimeNow() then return false end
    local vehicles = workspace:FindFirstChild("R51Vehicles")
    if vehicles and item:IsDescendantOf(vehicles) then return false end
    return (item.PrimaryPart.Position - root.Position).Magnitude <= ((Grab and Grab.RANGE) or 12.5) - 1
end
local function grabToPack(item)
    netEvent("GrabReq", item)
    task.wait(0.3)
    netEvent("PackStash", item)
    task.wait(0.5)
    -- ใส่กระเป๋าไม่ได้ (ของใหญ่) แล้วยังถือค้าง -> วางลง แล้วข้ามชิ้นนี้ไปสักพัก
    if item:IsDescendantOf(workspace) and item:GetAttribute("CarriedBy") ~= nil then
        netEvent("GrabDrop", item, "drop")
        skipUntil[item] = os.clock() + 60
        return false
    end
    return not item:IsDescendantOf(workspace)
end
local function lootStep()
    local root = hrp()
    if not root then return end
    -- เงินสดเข้ากระเป๋าตังทันที ไม่กินช่อง
    for _, p in ipairs(nearPrompts("cash", root)) do
        pressedAt[p] = os.clock()
        pressPrompt(p)
        stat.loot = "เก็บเงิน " .. tostring(p.ObjectText)
        return
    end
    local best, bestP = nil, 0
    for _, item in ipairs(CollectionService:GetTagged((Grab and Grab.TAG) or "R51Grab")) do
        if lootable(item, root) then
            local p = priceOf(item)
            if p > bestP then best, bestP = item, p end
        end
    end
    if not best then return end
    local full, n, max = packFull()
    if full then
        local cheap, cheapP
        for _, it in ipairs(packItems()) do
            local p = priceOf(it)
            if not cheapP or p < cheapP then cheap, cheapP = it, p end
        end
        if not cheap or cheapP >= bestP then
            stat.loot = ("กระเป๋าเต็ม %d/%d • ของแถวนี้ไม่แพงกว่าในกระเป๋า"):format(n, max or 0)
            return
        end
        netEvent("PackTake", root.CFrame * CFrame.new(0, 0, -4), nil, cheap)
        task.wait(0.6)
        log(("ทิ้ง %s ($%d) เก็บ %s ($%d) แทน"):format(tostring(cheap:GetAttribute("Kind") or cheap.Name), cheapP,
            tostring(best:GetAttribute("Kind") or best.Name), bestP))
    end
    if grabToPack(best) then
        stat.looted += 1
        stat.loot = ("เก็บแล้ว %d ชิ้น • ล่าสุด %s ($%d)"):format(stat.looted, tostring(best:GetAttribute("Kind") or best.Name), bestP)
    end
end

---------------------------------------------------------------- ในด่าน: เก็บกระสุนอัตโนมัติ
-- กดเก็บกระสุนทุกชนิดที่อยู่ในระยะ ถ้ากดแล้วยังอยู่ = ชนิดนั้นเต็มแล้ว พักชนิดนั้นไว้ 20 วิ
local ammoFullUntil = {}
local function ammoStep()
    local root = hrp()
    if not root then return end
    for _, p in ipairs(nearPrompts("ammo", root)) do
        local kind = (p.ObjectText or ""):match("^(%S+)") or "?"
        if (ammoFullUntil[kind] or 0) < os.clock() then
            pressedAt[p] = os.clock()
            pressPrompt(p)
            task.wait(0.8)
            if p.Parent and p.Enabled then
                ammoFullUntil[kind] = os.clock() + 20
                stat.ammo = kind .. " เต็มแล้ว"
            else
                stat.ammoGot += 1
                stat.ammo = ("เก็บแล้ว %d ครั้ง • ล่าสุด %s"):format(stat.ammoGot, tostring(p.ObjectText))
            end
            return
        end
    end
end

---------------------------------------------------------------- ในด่าน: ปุ่ม E อื่นๆ (เศษเหล็ก / ค้นของ / ยา / ถังน้ำมัน)
local PROMPT_NAME = { scrap = "เศษเหล็ก", search = "ค้นของ", heal = "ยา", gas = "ถังน้ำมัน" }
local function promptStep(kinds)
    local root = hrp()
    if not root then return end
    for _, kind in ipairs(kinds) do
        for _, p in ipairs(nearPrompts(kind, root)) do
            pressedAt[p] = os.clock()
            pressPrompt(p)
            stat.extraGot += 1
            stat.extra = ("กดแล้ว %d ครั้ง • ล่าสุด %s %s"):format(stat.extraGot, PROMPT_NAME[kind] or kind, tostring(p.ObjectText))
            return
        end
    end
end

---------------------------------------------------------------- ในด่าน: ขายของอัตโนมัติ
-- เดินไปคุยกับร้านรับซื้อ -> เซิร์ฟส่ง event("SellOpen")(ร้าน) -> func("SellPack")(ร้าน, "all") ขายทั้งกระเป๋า
task.spawn(function()
    local ev
    while alive() and not ev do
        ev = netRemote("SellOpen")
        if not ev then task.wait(2) end
    end
    if not ev then return end
    ev.OnClientEvent:Connect(function(counterId)
        if not (alive() and cfg.sellAuto) then return end
        task.wait(0.6)
        local before = #packItems()
        local r, why = netFunc("SellPack", counterId, "all")
        if r then
            stat.sold += before
            stat.sell = ("ขายแล้ว %d ชิ้น (รวม %d)"):format(before, stat.sold)
            log(stat.sell)
        else
            stat.sell = "ขายไม่ได้: " .. tostring(why)
        end
    end)
end)

---------------------------------------------------------------- ในด่าน: ใช้ยาเมื่อเลือดต่ำ
local HEAL_KINDS = { FirstAid = true, Bandage = true }
local function findHealTool()
    local places = { LocalPlayer.Character, LocalPlayer:FindFirstChildOfClass("Backpack") }
    for _, p in ipairs(places) do
        if p then
            for _, t in ipairs(p:GetChildren()) do
                if t:IsA("Tool") and HEAL_KINDS[t:GetAttribute((Supplies and Supplies.TOOL_ATTR) or "R51Supply") or ""] then return t end
            end
        end
    end
    return nil
end
local lastHeal = 0
local function healStep()
    local hum = humanoid()
    if not (hum and hum.Health > 0) then return end
    local pct = math.floor(hum.Health / math.max(hum.MaxHealth, 1) * 100)
    if pct > cfg.healAt or os.clock() - lastHeal < 4 then return end
    local tool = findHealTool()
    if not tool then stat.heal = ("เลือด %d%% แต่ไม่มียาในกระเป๋า"):format(pct); return end
    lastHeal = os.clock()
    local prev = LocalPlayer.Character:FindFirstChildOfClass("Tool")
    if tool.Parent ~= LocalPlayer.Character then hum:EquipTool(tool); task.wait(0.3) end
    netEvent("SupplyUse", tool)
    stat.healed += 1
    stat.heal = ("ใช้ %s ตอนเลือด %d%% (รวม %d ครั้ง)"):format(tostring(tool:GetAttribute("R51Supply")), pct, stat.healed)
    log(stat.heal)
    task.wait(1.5)
    if prev and prev ~= tool and prev.Parent then pcall(function() hum:EquipTool(prev) end) end
end

---------------------------------------------------------------- ในด่าน: ซ่อม / อัปเกรดรถ
local function findRV()
    local v = workspace:FindFirstChild("R51Vehicles")
    return v and v:FindFirstChild("RV")
end
local function scrap() return math.floor(tonumber(Road51 and Road51:GetAttribute("Scrap")) or 0) end
local lastRepair = 0
local function repairStep()
    local rv = findRV()
    if not rv then stat.rv = "ยังไม่เจอรถ"; return end
    local hp, max = rv:GetAttribute("Health") or 0, rv:GetAttribute("HealthMax") or 1000
    local pct = math.floor(hp / math.max(max, 1) * 100)
    local cost = Upgrades and Upgrades.REPAIR_SCRAP or 0
    stat.rv = ("รถ %d%% • เศษเหล็ก %d (ซ่อมใช้ %d)"):format(pct, scrap(), cost)
    if pct >= cfg.repairAt or scrap() < cost or os.clock() - lastRepair < 3 then return end
    lastRepair = os.clock()
    local r = netFunc("RepairRV")
    if r then
        stat.repaired += 1
        log(("ซ่อมรถตอน %d%%"):format(pct))
    end
end
local function upgradeStep()
    if not (Upgrades and Upgrades.list) then stat.upgrade = "อ่านรายการอัปเกรดไม่ได้"; return end
    local ok, built = pcall(Upgrades.parse, Road51:GetAttribute("Upgrades"))
    built = ok and type(built) == "table" and built or {}
    local have = scrap() - cfg.upgradeKeep
    local pick = {}
    for _, u in ipairs(Upgrades.list) do
        if not built[u.id] and (not u.requires or built[u.requires]) and (u.cost or 0) <= have then table.insert(pick, u) end
    end
    if #pick == 0 then stat.upgrade = ("ยังไม่มีอันที่ซื้อได้ (เศษเหล็ก %d)"):format(scrap()); return end
    if cfg.upgradeOrder == "ถูกสุดก่อน" then
        table.sort(pick, function(a, b) return (a.cost or 0) < (b.cost or 0) end)
    end
    for _, u in ipairs(pick) do
        local r, why = netFunc("BuildUpgrade", u.id)
        if r then
            stat.built += 1
            stat.upgrade = ("สร้าง %s แล้ว (%d เศษเหล็ก)"):format(u.id, u.cost or 0)
            log(stat.upgrade)
            return
        end
        stat.upgrade = ("%s: %s"):format(u.id, tostring(why or "ไม่ได้"))
        task.wait(0.4)
    end
end

---------------------------------------------------------------- จบรอบ -> กลับล็อบบี้
local returned = false
local function returnStep()
    local over = workspace:GetAttribute("RunTerminated") == true or workspace:GetAttribute("RunCompleted") == true
    if not over then returned = false; return end
    if returned then return end
    returned = true
    task.wait(5)
    fireR("GameOverToLobby")
    log("จบรอบ -> กลับล็อบบี้")
end

---------------------------------------------------------------- ลูปหลัก
task.spawn(function()
    local nextLobby = 0
    while alive() do
        pcall(function()
            if inLobby() then
                if (cfg.dailyAuto or cfg.indexAuto or cfg.badgeAuto or cfg.crateAuto or cfg.codesAuto) and os.clock() >= nextLobby then
                    nextLobby = os.clock() + cfg.lobbyEvery
                    lobbyClaimAll(false)
                end
                if cfg.partyAuto then partyStep() end
            else
                if cfg.healAuto then healStep() end
                if cfg.ammoAuto then ammoStep() end
                local kinds = {}
                if cfg.scrapAuto then table.insert(kinds, "scrap") end
                if cfg.searchAuto then table.insert(kinds, "search") end
                if cfg.supplyAuto then table.insert(kinds, "heal"); table.insert(kinds, "gas") end
                if #kinds > 0 then promptStep(kinds) end
                if cfg.lootAuto then lootStep() end
                if cfg.repairAuto then repairStep() end
                if cfg.upgradeAuto then upgradeStep() end
                if cfg.lobbyReturn then returnStep() end
            end
        end)
        task.wait(0.5)
    end
end)

---------------------------------------------------------------- มองเห็น (ESP)
local espFolder = Instance.new("Folder")
espFolder.Name = "R51_ESP"
-- ป้ายลอย (BillboardGui) ต้องอยู่ใต้ PlayerGui ตรงๆ ถ้าไปอยู่ในหน้าต่างอีกชั้น (เช่น gethui) จะไม่ถูกวาด
-- CoreGui: Potassium ไม่ให้สร้างของข้างใน (lacking capability Plugin) -> ใช้ PlayerGui ที่ทุกตัวรันเข้าถึงได้
espFolder.Parent = LocalPlayer:WaitForChild("PlayerGui")
local espTags = {}
local function espTag(target, text, color)
    local e = espTags[target]
    if not e then
        local bb = Instance.new("BillboardGui")
        bb.AlwaysOnTop = true
        bb.Size = UDim2.fromOffset(140, 34)
        bb.StudsOffset = Vector3.new(0, 2.5, 0)
        local lb = Instance.new("TextLabel")
        lb.BackgroundTransparency = 1
        lb.Size = UDim2.fromScale(1, 1)
        lb.Font = Enum.Font.GothamBold
        lb.TextSize = 13
        lb.TextStrokeTransparency = 0.4
        lb.Parent = bb
        bb.Parent = espFolder
        e = { bb = bb, lb = lb }
        -- เส้นไฮไลต์รอบของ (Roblox วาดพร้อมกันได้ ~31 อัน)
        local nHl = 0
        for _, x in pairs(espTags) do if x.hl then nHl += 1 end end
        if nHl < 28 then
            local hl = Instance.new("Highlight")
            hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
            hl.FillTransparency = 0.75
            hl.Adornee = (target.Parent and target.Parent:IsA("Model")) and target.Parent or target
            hl.Parent = espFolder
            e.hl = hl
        end
        espTags[target] = e
    end
    e.bb.Adornee = target
    e.lb.Text = text
    e.lb.TextColor3 = color
    if e.hl then e.hl.OutlineColor = color; e.hl.FillColor = color end
    e.seen = true
end
task.spawn(function()
    while alive() do
        local okEsp, errEsp = pcall(function()
            for _, e in pairs(espTags) do e.seen = false end
            local root = hrp()
            if root and not inLobby() then
                if cfg.espLoot then
                    for _, item in ipairs(CollectionService:GetTagged((Grab and Grab.TAG) or "R51Grab")) do
                        local p = item:IsA("Model") and item.PrimaryPart
                        if p and not item:GetAttribute("CarriedBy") then
                            local dist = math.floor((p.Position - root.Position).Magnitude)
                            if dist <= cfg.espDist then
                                local kind = item:GetAttribute("Kind") or item.Name
                                local def = Grab and Grab.KINDS and Grab.KINDS[kind]
                                local price = priceOf(item)
                                espTag(p, ("%s%s  %dm"):format(def and def.name or kind, price > 0 and ("  $" .. price) or "", dist), Color3.fromRGB(255, 210, 90))
                            end
                        end
                    end
                end
                if cfg.espLoot then
                    for p in pairs(prompts) do
                        local pos = p.Parent and p.Enabled and promptPos(p)
                        local part = p.Parent
                        if part and part:IsA("Attachment") then part = part.Parent end
                        if pos and part and part:IsA("BasePart") then
                            local dist = math.floor((pos - root.Position).Magnitude)
                            if dist <= cfg.espDist then
                                espTag(part, ("%s %s  %dm"):format(p.ActionText, p.ObjectText, dist), Color3.fromRGB(120, 230, 140))
                            end
                        end
                    end
                end
                if cfg.espEnemy then
                    -- ศัตรูอยู่ในโฟลเดอร์ที่ติดแท็ก EnemyFolder (Zombies / R51Enemies / R51Cows ...)
                    for _, folder in ipairs(CollectionService:GetTagged("EnemyFolder")) do
                        if folder.Name ~= "SupplyHit" and folder.Name ~= "MosquitoHitboxes" then
                            for _, m in ipairs(folder:GetChildren()) do
                                local p = m:IsA("Model") and (m.PrimaryPart or m:FindFirstChild("HumanoidRootPart") or m:FindFirstChildWhichIsA("BasePart"))
                                if p then
                                    local dist = math.floor((p.Position - root.Position).Magnitude)
                                    if dist <= cfg.espDist then
                                        local hum = m:FindFirstChildOfClass("Humanoid")
                                        local hp = (hum and hum.Health) or m:GetAttribute("Health")
                                        if not (hum and hum.Health <= 0) then
                                            espTag(p, ("%s  %dm%s"):format(m:GetAttribute("EnemyKind") or m.Name, dist, hp and ("  ♥" .. math.floor(hp)) or ""), Color3.fromRGB(255, 90, 90))
                                        end
                                    end
                                end
                            end
                        end
                    end
                end
            end
            for t, e in pairs(espTags) do
                if not e.seen or not t.Parent then
                    e.bb:Destroy()
                    if e.hl then e.hl:Destroy() end
                    espTags[t] = nil
                end
            end
            local nTags = 0
            for _ in pairs(espTags) do nTags += 1 end
            stat.esp = ("%d ป้าย • ของที่หยิบได้ทั้งแมพ %d ชิ้น • ปุ่ม E %d จุด"):format(nTags,
                #CollectionService:GetTagged((Grab and Grab.TAG) or "R51Grab"), (function() local n = 0 for _ in pairs(prompts) do n += 1 end return n end)())
        end)
        if not okEsp then
            if stat.espErr ~= tostring(errEsp) then log("ESP พัง: " .. tostring(errEsp)) end
            stat.espErr = tostring(errEsp)
            stat.esp = "พัง: " .. tostring(errEsp)
        end
        task.wait(0.4)
    end
    espFolder:Destroy()
end)

---------------------------------------------------------------- กันหลุด AFK / ย้ายเซิร์ฟ
LocalPlayer.Idled:Connect(function()
    if alive() and cfg.antiAfk then
        pcall(function() VirtualUser:CaptureController(); VirtualUser:ClickButton2(Vector2.new()) end)
    end
end)
local function serverHop()
    local HttpService = game:GetService("HttpService")
    local ok, body = pcall(function()
        return game:HttpGet(("https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=Asc&limit=100"):format(game.PlaceId))
    end)
    local pick = {}
    if ok then
        local okJ, j = pcall(function() return HttpService:JSONDecode(body) end)
        for _, s in ipairs(okJ and type(j) == "table" and j.data or {}) do
            if s.id ~= game.JobId and (tonumber(s.playing) or 0) < (tonumber(s.maxPlayers) or 0) then table.insert(pick, s.id) end
        end
    end
    if #pick == 0 then TeleportService:Teleport(game.PlaceId, LocalPlayer); return end
    TeleportService:TeleportToPlaceInstance(game.PlaceId, pick[math.random(1, #pick)], LocalPlayer)
end

---------------------------------------------------------------- หน้าต่าง (Fluent)
local FLUENT_URL = "https://github.com/dawid-scripts/Fluent/releases/latest/download/main.lua"
local FLUENT_CACHE = "AutoFish/fluent.lua"
local function loadFluent(useCache)
    local canCache = typeof(readfile) == "function" and typeof(writefile) == "function" and typeof(isfile) == "function"
    local source
    if useCache and canCache and isfile(FLUENT_CACHE) then
        source = readfile(FLUENT_CACHE)
    else
        source = game:HttpGet(FLUENT_URL)
        if canCache then
            pcall(function()
                if typeof(makefolder) == "function" and not (typeof(isfolder) == "function" and isfolder("AutoFish")) then makefolder("AutoFish") end
                writefile(FLUENT_CACHE, source)
            end)
        end
    end
    return loadstring(source)()
end
local okF, Fluent = pcall(loadFluent, true)
if not okF or typeof(Fluent) ~= "table" then okF, Fluent = pcall(loadFluent, false) end
if not okF or typeof(Fluent) ~= "table" then warn("[R51] โหลดหน้าต่างไม่ได้: " .. tostring(Fluent)); return end
if env.R51Fluent then pcall(function() env.R51Fluent:Destroy() end) end
env.R51Fluent = Fluent

local Window = Fluent:CreateWindow({
    Title = "Road to Area 51  " .. VERSION,
    SubTitle = "ล็อบบี้ • ในด่าน • ESP",
    TabWidth = 150,
    Size = UDim2.fromOffset(620, 480),
    Acrylic = false,
    Theme = "Amethyst",
    MinimizeKey = Enum.KeyCode.RightControl,
})

local uiErrors = 0
local function safe(what, fn)
    local ok, e = pcall(fn)
    if not ok then uiErrors += 1; log("สร้าง " .. what .. " ไม่ได้: " .. tostring(e)) end
end
local function tab(title, icon)
    local t
    if not pcall(function() t = Window:AddTab({ Title = title, Icon = icon }) end) or not t then t = Window:AddTab({ Title = title }) end
    return t
end
local function toggle(sec, id, title, desc, fn)
    safe(title, function()
        sec:AddToggle(id, { Title = title, Description = desc or "", Default = false }):OnChanged(function(v) fn(v) end)
    end)
end
local function slider(sec, id, title, desc, default, min, max, fn)
    safe(title, function()
        sec:AddSlider(id, { Title = title, Description = desc or "", Default = default, Min = min, Max = max, Rounding = 0 })
            :OnChanged(function(v) fn(v) end)
    end)
end
local function dropdown(sec, id, title, desc, values, default, fn)
    local dd
    safe(title, function()
        dd = sec:AddDropdown(id, { Title = title, Description = desc or "", Values = values, Multi = false, Default = default })
        dd:OnChanged(function(v) fn(v) end)
    end)
    return dd
end
local function button(sec, title, desc, fn)
    safe(title, function()
        sec:AddButton({ Title = title, Description = desc or "", Callback = function() task.spawn(function() pcall(fn) end) end })
    end)
end
local function para(t, title)
    local p
    safe(title, function() p = t:AddParagraph({ Title = title, Content = "-" }) end)
    return p
end

-- ล็อบบี้กับในด่านเป็นเซิร์ฟคนละแบบ: โชว์เฉพาะแท็บของที่ที่อยู่
-- workspace.BootMode = "Lobby" (ล็อบบี้) / "Game" (ในด่าน) เกมตั้งค่าหลังโหลดเสร็จ รอได้ไม่เกิน 10 วิ
do
    local t = os.clock() + 10
    while workspace:GetAttribute("BootMode") == nil and os.clock() < t do task.wait(0.2) end
end
local LOBBY = inLobby()
local Tabs = {}
if LOBBY then
    Tabs.lobby = tab("ล็อบบี้", "home")
else
    Tabs.run = tab("ในด่าน", "truck")
    Tabs.esp = tab("มองเห็น", "eye")
end
Tabs.misc = tab("อื่นๆ", "settings")
Tabs.status = tab("สถานะ", "list")

-- สร้างทีละแท็บแบบกันพัง: แท็บไหนพังเด้งแจ้งเตือนบอกสาเหตุ แท็บอื่นยังขึ้นครบ
local function buildTab(name, fn)
    local ok, e = xpcall(fn, function(err) return tostring(err) end)
    if not ok then
        uiErrors += 1
        log("แท็บ " .. name .. " สร้างไม่ครบ: " .. tostring(e))
        pcall(function() Fluent:Notify({ Title = "แท็บ " .. name .. " มีปัญหา", Content = tostring(e), Duration = 15 }) end)
    end
end

local lobbyPara, codePara, runPara
------------------------------------------------ ล็อบบี้
if LOBBY then buildTab("ล็อบบี้", function()
    lobbyPara = para(Tabs.lobby, "สถานะล็อบบี้")
    local s = Tabs.lobby:AddSection("รับของอัตโนมัติ")
    toggle(s, "R51Daily", "รับของล็อกอินรายวัน", "รับทันทีที่ถึงเวลา (Daily Streak)", function(v) cfg.dailyAuto = v end)
    toggle(s, "R51Index", "รับรางวัลดัชนีศัตรู", "Enemy Index: รับทั้งหมดที่ค้าง", function(v) cfg.indexAuto = v end)
    toggle(s, "R51Badge", "รับรางวัลแบดจ์", "แบดจ์ที่ได้แล้วแต่ยังไม่กดรับแสตมป์", function(v) cfg.badgeAuto = v end)
    toggle(s, "R51Crate", "เปิดกล่องฟรีที่สะสมไว้", "Covert Crate ที่รอเปิด (ไม่ใช้แสตมป์)", function(v) cfg.crateAuto = v end)
    toggle(s, "R51Codes", "แลกโค้ดของเกมทั้งหมด", "โค้ดที่ยังไม่หมดอายุในไฟล์ตั้งค่าของเกม", function(v) cfg.codesAuto = v end)
    slider(s, "R51LobbyEvery", "เช็คทุกกี่วินาที", "", 120, 30, 900, function(v) cfg.lobbyEvery = v end)
    button(s, "รับทุกอย่างตอนนี้", "ทำทุกข้อข้างบนครั้งเดียว", function() lobbyClaimAll(true) end)

    local sc = Tabs.lobby:AddSection("โค้ดเอง")
    local codeText = ""
    safe("ช่องโค้ด", function()
        sc:AddInput("R51CodeBox", { Title = "โค้ด", Description = "หลายโค้ดคั่นด้วย , หรือเว้นวรรค", Default = "", Finished = false })
            :OnChanged(function(v) codeText = v end)
    end)
    button(sc, "แลกโค้ด", nil, function()
        local list = {}
        for c in codeText:gmatch("[^,%s]+") do triedCodes[c] = nil; table.insert(list, c) end
        redeemCodes(list)
    end)

    local sp = Tabs.lobby:AddSection("ปาร์ตี้ / ออกเดินทาง")
    toggle(sp, "R51Party", "▶ ตั้งปาร์ตี้แล้วออกเดินทางอัตโนมัติ", "เดินเข้าท้ายรถว่าง แล้วสร้างปาร์ตี้ให้ (นับถอยหลัง 20 วิ)", function(v) cfg.partyAuto = v end)
    slider(sp, "R51PartySize", "จำนวนคนในปาร์ตี้", "1 = เล่นคนเดียว", 4, 1, 4, function(v) cfg.partySize = v end)
    toggle(sp, "R51PartyFriends", "เฉพาะเพื่อน", "", function(v) cfg.partyFriends = v end)

    local se = Tabs.lobby:AddSection("คลาส / รถ (เฉพาะที่มีแล้ว)")
    local classes, classIds = {}, {}
    local owned = saved()[ClassConfig and ClassConfig.OWNED_KEY or "Classes"]
    for id, c in pairs(ClassConfig and ClassConfig.Classes or {}) do
        if type(c) == "table" and (id == "None" or (type(owned) == "table" and owned[id])) then
            local label = ("%s (%s)"):format(c.name or id, c.tagline or "")
            table.insert(classes, label); classIds[label] = id
        end
    end
    table.sort(classes)
    if #classes == 0 then classes = { "-" } end
    local pickClass = classes[1]
    dropdown(se, "R51Class", "คลาส", nil, classes, classes[1], function(v) pickClass = v end)
    button(se, "ใส่คลาสนี้", nil, function()
        local r, e = invokeR("ClassEquip", classIds[pickClass])
        log("ใส่คลาส " .. tostring(pickClass) .. ": " .. codeOf(r, e))
    end)
    local trucks, truckIds = {}, {}
    pcall(function()
        for _, t in ipairs(TruckSkins.Sorted()) do
            if TruckSkins.Owns(saved(), t.id) or t.id == TruckSkins.DEFAULT then
                table.insert(trucks, t.name or t.id); truckIds[t.name or t.id] = t.id
            end
        end
    end)
    if #trucks == 0 then trucks = { "-" } end
    local pickTruck = trucks[1]
    dropdown(se, "R51Truck", "รถ", nil, trucks, trucks[1], function(v) pickTruck = v end)
    button(se, "ใช้รถคันนี้", nil, function()
        local r, e = invokeR("TruckEquip", truckIds[pickTruck])
        log("ใช้รถ " .. tostring(pickTruck) .. ": " .. codeOf(r, e))
    end)
    codePara = para(Tabs.lobby, "ผลการแลกโค้ด")
end) end

------------------------------------------------ ในด่าน
if not LOBBY then buildTab("ในด่าน", function()
    runPara = para(Tabs.run, "สถานะในด่าน")
    local sl = Tabs.run:AddSection("เก็บของ")
    toggle(sl, "R51Loot", "เก็บของอัตโนมัติ", "เก็บชิ้นที่แพงที่สุดก่อน • กระเป๋าเต็มแล้วเจอชิ้นแพงกว่า จะทิ้งชิ้นถูกสุดแล้วเก็บแทน • เงินสดเก็บทันที", function(v) cfg.lootAuto = v end)
    toggle(sl, "R51Ammo", "เก็บกระสุนอัตโนมัติ", "เก็บกระสุนทุกชนิดที่อยู่ใกล้ จนกว่าชนิดนั้นจะเต็ม", function(v) cfg.ammoAuto = v end)
    toggle(sl, "R51Scrap", "เก็บเศษเหล็กอัตโนมัติ", "กดเก็บกองเศษเหล็ก (Salvage) ที่อยู่ในระยะกด", function(v) cfg.scrapAuto = v end)
    toggle(sl, "R51Search", "ค้นของอัตโนมัติ", "กดค้นซากรถ / จุดค้นของที่อยู่ในระยะกด", function(v) cfg.searchAuto = v end)
    toggle(sl, "R51Supply", "เก็บยาและถังน้ำมันอัตโนมัติ", "First Aid / Gas Can ที่วางอยู่ในระยะกด", function(v) cfg.supplyAuto = v end)

    local sv = Tabs.run:AddSection("ขายของ")
    toggle(sv, "R51Sell", "ขายของทั้งกระเป๋าอัตโนมัติ", "พอเปิดร้านรับซื้อ (Trading Post) จะกดขายทั้งหมดให้ทันที", function(v) cfg.sellAuto = v end)

    local sh = Tabs.run:AddSection("เลือด")
    toggle(sh, "R51Heal", "ใช้ยาอัตโนมัติเมื่อเลือดต่ำ", "ใช้ First Aid / Bandage ที่มีในกระเป๋า", function(v) cfg.healAuto = v end)
    slider(sh, "R51HealAt", "ใช้ยาเมื่อเลือดต่ำกว่า (%)", "", 40, 10, 90, function(v) cfg.healAt = v end)

    local sr = Tabs.run:AddSection("รถ (ใช้เศษเหล็กของทีม)")
    toggle(sr, "R51Repair", "ซ่อมรถอัตโนมัติ", "⚠ เศษเหล็กเป็นของทั้งทีม", function(v) cfg.repairAuto = v end)
    slider(sr, "R51RepairAt", "ซ่อมเมื่อรถต่ำกว่า (%)", "", 50, 10, 95, function(v) cfg.repairAt = v end)
    toggle(sr, "R51Upgrade", "อัปเกรดรถอัตโนมัติ", "⚠ เศษเหล็กเป็นของทั้งทีม ตกลงกับเพื่อนก่อนเปิด", function(v) cfg.upgradeAuto = v end)
    dropdown(sr, "R51UpgradeOrder", "ลำดับการอัปเกรด", nil, { "ถูกสุดก่อน", "ตามลำดับของเกม" }, 1, function(v) cfg.upgradeOrder = v end)
    slider(sr, "R51UpgradeKeep", "เก็บเศษเหล็กไว้อย่างน้อย", "เผื่อไว้ซ่อม", 0, 0, 300, function(v) cfg.upgradeKeep = v end)

    local se = Tabs.run:AddSection("จบรอบ")
    toggle(se, "R51Return", "กลับล็อบบี้อัตโนมัติเมื่อจบรอบ", "รอดูหน้าสรุป 5 วิ แล้วกดกลับให้", function(v) cfg.lobbyReturn = v end)
end) end

------------------------------------------------ มองเห็น
if not LOBBY then buildTab("มองเห็น", function()
    local s = Tabs.esp:AddSection("ESP")
    toggle(s, "R51EspLoot", "มองเห็นของที่เก็บได้", "ของกด E (สีเขียว) • ของหยิบได้ (สีเหลือง)", function(v) cfg.espLoot = v end)
    toggle(s, "R51EspEnemy", "มองเห็นศัตรู", "ชื่อ + ระยะ + เลือด (สีแดง)", function(v) cfg.espEnemy = v end)
    slider(s, "R51EspDist", "ระยะที่แสดง", "", 250, 50, 1000, function(v) cfg.espDist = v end)
end) end

------------------------------------------------ อื่นๆ
buildTab("อื่นๆ", function()
    local s = Tabs.misc:AddSection("ตัวช่วย")
    toggle(s, "R51Afk", "กันหลุด AFK", "", function(v) cfg.antiAfk = v end)
    button(s, "เข้าเซิร์ฟใหม่ (Rejoin)", nil, function() TeleportService:Teleport(game.PlaceId, LocalPlayer) end)
    button(s, "ย้ายไปเซิร์ฟอื่น (Server Hop)", nil, serverHop)
    button(s, "คัดลอก Job ID", nil, function() if typeof(setclipboard) == "function" then setclipboard(game.JobId) end end)
    button(s, "หยุดทุกอย่าง", "ปิดทุกสวิตช์ (ไม่ปิดหน้าต่าง)", function()
        for id, o in pairs(Fluent.Options) do
            if id:sub(1, 3) == "R51" and not id:find("Kind_") and o.Type == "Toggle" then pcall(function() o:SetValue(false) end) end
        end
    end)
    button(s, "ปิดสคริปต์", nil, function()
        env.R51Run = (env.R51Run or 0) + 1
        pcall(function() Fluent:Destroy() end)
    end)
end)

local allPara = para(Tabs.status, "ภาพรวม")
local logPara = para(Tabs.status, "บันทึก")

pcall(function() Window:SelectTab(1) end)
pcall(function()
    Fluent:Notify({ Title = "Road to Area 51 " .. VERSION, Content = (LOBBY and "อยู่ในล็อบบี้" or "อยู่ในด่าน") .. " • RightCtrl ซ่อน/โชว์"
        .. (uiErrors > 0 and (" • สร้างไม่ได้ %d จุด ดูแท็บสถานะ"):format(uiErrors) or ""), Duration = 6 })
end)

local function setP(p, s) if p then pcall(function() p:SetDesc(s) end) end end
task.spawn(function()
    while alive() and not Fluent.Unloaded do
        local where = inLobby() and "ล็อบบี้" or "ในด่าน"
        local full, n, max = packFull()
        setP(lobbyPara, ("ตอนนี้: %s • แสตมป์ %s • สตรีค %s วัน\nกล่องฟรีรอเปิด: %s\n%s\nปาร์ตี้: %s"):format(
            where, tostring(LocalPlayer:GetAttribute("Commissary") or "-"), tostring(LocalPlayer:GetAttribute("R51StreakCount") or "-"),
            tostring(LocalPlayer:GetAttribute("R51SalvageBank") or 0), stat.lobby, stat.party))
        setP(codePara, stat.codes)
        setP(runPara, ("ตอนนี้: %s • กระเป๋า %d/%s%s\nเก็บของ: %s\nกระสุน: %s\nปุ่ม E อื่นๆ: %s\nขายของ: %s\nเลือด: %s\nรถ: %s\nอัปเกรด: %s"):format(
            where, n or 0, tostring(max or "-"), full and " (เต็ม)" or "", stat.loot, stat.ammo, stat.extra, stat.sell, stat.heal, stat.rv, stat.upgrade))
        setP(allPara, ("ตอนนี้: %s\nเก็บของ %d • กระสุน %d • ใช้ยา %d • ซ่อมรถ %d • อัปเกรด %d\nESP: %s\nปุ่มที่สร้างไม่ได้: %d"):format(
            where, stat.looted, stat.ammoGot, stat.healed, stat.repaired, stat.built, stat.esp, uiErrors))
        setP(logPara, #logs > 0 and table.concat(logs, "\n") or "-")
        task.wait(0.5)
    end
    if alive() then env.R51Run += 1 end
end)
