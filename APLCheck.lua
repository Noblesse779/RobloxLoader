-- APLCheck: เช็คหลังเกม Anime Pixel Legends อัปเดต ว่าของที่สคริปต์ไก่ตันใช้ยังอยู่ครบไหม (อ่านอย่างเดียว ไม่แก้อะไรในเกม)
--   1) โมดูล + ฟังก์ชัน/ค่าที่สคริปต์เรียก   2) รีโมตที่สคริปต์ส่งคำสั่ง   3) ช่องข้อมูลผู้เล่น
--   4) ค่าสำคัญ (ระดับ Raid, ตัวเด่นตู้ปกติ ฯลฯ)   5) เทียบกับครั้งก่อน: เกมเพิ่ม/ลบอะไรในโมดูลพวกนี้บ้าง
--   ผลอยู่ที่ workspace/APL/check_last.txt (+ แจ้งเตือนบนจอ + print ใน console)
local RS = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local canFile = typeof(writefile) == "function" and typeof(readfile) == "function" and typeof(isfile) == "function"
local lines, bad = {}, 0
local function out(s) table.insert(lines, s); print("[APLCheck] " .. s) end
local function req(parentName, name)
    local parent = RS:FindFirstChild(parentName)
    local m = parent and parent:FindFirstChild(name)
    if not m then return nil, "ไม่เจอไฟล์" end
    local ok, r = pcall(require, m)
    if not ok then return nil, "require ไม่ได้: " .. tostring(r) end
    return r
end

local NEED = {
    { "Net", "Shared", { "Event", "Func" } },
    { "Story", "Shared", { "Chapters", "Continue", "Count", "Diffs", "Prog", "Stage", "Unlocked" } },
    { "Defs", "Shared", { "AwakenReq", "BannerLive", "Banners", "CanAwaken", "CharTradeable", "Chars", "FeaturedPool", "Form", "LevelOf", "MaxSpeed", "MaxStars", "MedalCraftCost", "Speeds", "SummonCost", "SummonGap", "TeamSize" } },
    { "ServerClock", "Shared", { "Now" } },
    { "BossRush", "Shared", { "RestLeft", "Rushes" } },
    { "Raid", "Shared", { "Bosses", "Diffs", "List", "MedalBoss" } },
    { "ElemRush", "Shared", { "Bosses", "List" } },
    { "Tavern", "Shared", { "Board", "Count", "Fits", "IsAway", "Met", "Now", "Runs", "SlotCount", "Today" } },
    { "Crests", "Shared", { "Defs", "Of", "Rarities", "RollCost" } },
    { "Ramen", "Shared", { "Duration", "Food", "MaxCook", "MaxTime", "Meal", "MealById", "Meals" } },
    { "Pets", "Shared", { "Def", "Defs", "Eggs", "Fodder", "Grade", "HatchMany", "MaxStars", "Quality", "Rarities", "Room", "Stacks" } },
    { "Equip", "Shared", { "Grades", "Quality" } },
    { "TokenShop", "Shared", { "Coins", "Left", "Shops" } },
    { "Guild", "Shared", { "Week" } },
    { "Meta", "Shared", { "BreakDupes", "BreakStep", "Day", "FighterStats", "GearMaxLevel", "GearName", "GearSlots", "GearTradeable", "Power", "TeamPower", "Wearer" } },
    { "Balance", "Shared", { "AwakenedMaxLevel", "MaxGrade", "MaxLevel" } },
    { "UI", "Client", { "AutoSkipOn", "AutoSummon", "Data", "DoRoll", "RebuildCards", "StopAutoSummon", "ToggleAutoSkip", "ToggleAutoSummon" } },
    { "StoryUI", "Client", { "InStory" } },
    { "RaidUI", "Client", { "InRaid", "OnEnd" } },
    { "BossRushUI", "Client", { "InRush" } },
    { "SecretUI", "Client", { "InFight" } },
    { "DungeonUI", "Client", { "InFight" } },
    { "ElemRushUI", "Client", { "InFight" } },
    { "BannerUI", "Client", { "FeaturedNow", "TierId" } },
}
local REMOTES = { "Claim", "Code", "Crest", "Elem", "Evolve", "Gear", "Guild", "Level", "Pet", "Raid", "Ramen", "Revive", "Roll", "Rush", "Secret", "Story", "Tavern", "TokenShop", "Trade", "WorldBoss" }
local EVENTS = { "SetTeam", "Setting" }
local FIELDS = { "auto", "crestTokens", "day", "dupes", "equip", "evo", "gear", "gems", "level", "medals", "name", "opts", "ore", "owned", "petBag", "petId", "raidAuto", "rushClearAt", "scrolls", "smithPending", "storyAuto", "team", "xp" }

out("== APLCheck " .. os.date("%d/%m %H:%M") .. " • PlaceVersion " .. tostring(game.PlaceVersion))
local snap, loaded = {}, {}
out("-- 1) โมดูล / ฟังก์ชัน")
for _, row in ipairs(NEED) do
    local name, parent, keys = row[1], row[2], row[3]
    local m, err = req(parent, name)
    if not m then
        bad += 1; out("❌ " .. parent .. "." .. name .. ": " .. tostring(err))
    else
        loaded[name] = m
        local miss = {}
        for _, k in ipairs(keys) do
            local ok, v = pcall(function() return m[k] end)
            if not ok or v == nil then table.insert(miss, k) end
        end
        if #miss > 0 then bad += #miss; out("❌ " .. name .. " ไม่มี: " .. table.concat(miss, ", "))
        else out("✅ " .. name .. " (" .. #keys .. " อย่าง)") end
        if type(m) == "table" then
            local ks = {}
            for k in pairs(m) do if type(k) == "string" then table.insert(ks, k) end end
            table.sort(ks); snap[name] = ks
        end
    end
end

out("-- 2) รีโมต")
local found = {}
for _, o in ipairs(RS:GetDescendants()) do
    if o:IsA("RemoteFunction") or o:IsA("RemoteEvent") then found[o.Name] = true end
end
local missR = {}
for _, n in ipairs(REMOTES) do if not found[n] then table.insert(missR, n) end end
for _, n in ipairs(EVENTS) do if not found[n] then table.insert(missR, n .. " (event)") end end
if #missR > 0 then out("⚠ ไม่เจอชื่อรีโมต (อาจสร้างตอนใช้ครั้งแรก ไม่ได้แปลว่าพังเสมอ): " .. table.concat(missR, ", "))
else out("✅ รีโมตครบ " .. (#REMOTES + #EVENTS) .. " ตัว") end

out("-- 3) ข้อมูลผู้เล่น")
local d
pcall(function() d = loaded.UI and loaded.UI.Data() end)
if type(d) ~= "table" then bad += 1; out("❌ อ่าน UI.Data() ไม่ได้")
else
    local missF = {}
    for _, f in ipairs(FIELDS) do if d[f] == nil then table.insert(missF, f) end end
    out(#missF > 0 and ("⚠ ช่องที่ว่าง/ไม่มี (บางช่องว่างได้ถ้ายังไม่เคยใช้): " .. table.concat(missF, ", ")) or ("✅ ช่องข้อมูลครบ " .. #FIELDS .. " ช่อง"))
end

out("-- 4) ค่าสำคัญ")
pcall(function()
    local t = {}
    for i, df in ipairs(loaded.Raid.Diffs) do table.insert(t, ("%d:%s rec %s"):format(i, tostring(df.name), tostring(df.rec))) end
    out("Raid ระดับ: " .. table.concat(t, " • ") .. " • บอส: " .. table.concat(loaded.Raid.List, ", "))
end)
pcall(function() out("ตัวเด่นตู้ปกติ: " .. table.concat(loaded.Defs.FeaturedPool.keys, ", ")) end)
pcall(function()
    local t = {}
    for _, b in ipairs(loaded.Defs.Banners) do table.insert(t, tostring(b.id) .. "=" .. table.concat(b.featured or {}, "/")) end
    out("ตู้พิเศษ: " .. table.concat(t, " • "))
end)
pcall(function() out(("ความเร็ว: ฟรี x%s • สูงสุด x%s • ทีม %s ตัว • เกียร์ %s ช่อง • ตีบวกแร่ถึง +%s"):format(
    tostring(loaded.Defs.FreeSpeed), tostring(loaded.Defs.Speeds), tostring(loaded.Defs.TeamSize), tostring(loaded.Meta.GearSlots), tostring(loaded.Meta.GearMaxLevel))) end)
pcall(function()
    local n = 0
    for _ in pairs(loaded.Defs.Chars) do n += 1 end
    out("ตัวละครในเกม: " .. n .. " • Story " .. tostring(loaded.Story.Count) .. " ด่าน")
end)

out("-- 5) เทียบกับครั้งก่อน")
local PREV = "APL/check_prev.json"
if canFile then
    local prev
    pcall(function() if isfile(PREV) then prev = HttpService:JSONDecode(readfile(PREV)) end end)
    if type(prev) == "table" then
        local any = false
        for name, ks in pairs(snap) do
            local old = {}
            for _, k in ipairs(prev[name] or {}) do old[k] = true end
            local now, add, rem = {}, {}, {}
            for _, k in ipairs(ks) do now[k] = true; if prev[name] and not old[k] then table.insert(add, k) end end
            for _, k in ipairs(prev[name] or {}) do if not now[k] then table.insert(rem, k) end end
            if #add > 0 then any = true; out("➕ " .. name .. " เพิ่ม: " .. table.concat(add, ", ")) end
            if #rem > 0 then any = true; out("➖ " .. name .. " หายไป: " .. table.concat(rem, ", ")) end
        end
        if not any then out("ไม่มีอะไรเปลี่ยนในโมดูลที่สคริปต์ใช้") end
    else
        out("ยังไม่มีข้อมูลครั้งก่อน (ครั้งแรก) • รันอีกทีหลังเกมอัปเดตจะเห็นความต่าง")
    end
    pcall(function()
        if typeof(makefolder) == "function" and not (typeof(isfolder) == "function" and isfolder("APL")) then makefolder("APL") end
        writefile(PREV, HttpService:JSONEncode(snap))
    end)
end

out(bad == 0 and "== สรุป: ✅ ของที่สคริปต์ใช้อยู่ครบ" or ("== สรุป: ❌ มีปัญหา " .. bad .. " จุด (ส่งไฟล์ APL/check_last.txt มาให้ดู)"))
if canFile then pcall(function() writefile("APL/check_last.txt", table.concat(lines, "\n")) end) end
pcall(function()
    game:GetService("StarterGui"):SetCore("SendNotification", { Title = "APLCheck",
        Text = bad == 0 and "ครบ ✅ ดูละเอียดที่ APL/check_last.txt" or ("มีปัญหา " .. bad .. " จุด • APL/check_last.txt"), Duration = 10 })
end)
