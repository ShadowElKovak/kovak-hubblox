repeat task.wait() until game:IsLoaded() and game:GetService("Players").LocalPlayer
if shared.BFHub then pcall(shared.BFHub) end

local Players = game:GetService("Players")
local RS = game:GetService("RunService")
local WS = game:GetService("Workspace")
local UIS = game:GetService("UserInputService")
local VIM = game:GetService("VirtualInputManager")
local VU = game:GetService("VirtualUser")
local Http = game:GetService("HttpService")
local TS = game:GetService("TeleportService")
local RepS = game:GetService("ReplicatedStorage")
local LP = Players.LocalPlayer

-- ===================== config =====================
local FILE = "KovakBF4.json"
local CFG = {
    Lang = "pt", Mode = "off", Mob = "", Quest = "auto", Weapon = "Melee",
    Height = 25, LowHeight = 6, Reach = 40, FlySpeed = 300, Radius = 2500, Fast = true, FastGap = 0.1, Gather = true, GatherMax = 5, GatherRange = 250,
    Multi = true, Water = false, JumpOn = false, JumpPower = 100, Fly = false, Bright = false,
    ESPChests = false, ESPMobs = false,
    Z = false, X = false, C = false, V = false, F = false, SkillGap = 1.5, Buso = true, Ken = false,
    AutoStats = false, Melee = true, Defense = false, Sword = false, Gun = false, Fruit = false, StatStep = 3,
    Store = false, Collect = false, Chests = false, Retreat = 30, ESPPlayers = false, ESPFruit = true,
    SpeedOn = false, WalkSpeed = 60, InfJump = false, Noclip = false,
    AntiAFK = true, AntiKick = true, Staff = true, StaffHop = false, HUD = true,
    Boss = false, AutoRoll = false, RollMinutes = 10, Light = false,
    Event = false, EventName = "Present", EventSpot = {}, Points = {},
    GiveFruit = false, K_styles = true, K_sea2 = true, K_saber = true, K_bartilo = true,
    K_sea3 = true, K_keys = true, K_tushita = true, K_yama = true, K_cdk = true,
    K_materials = true, K_guitar = true, K_ecto = true, K_raid = true, K_racev2 = true, K_racev3 = true,
    K_racev4 = true, K_sea = true, K_event = true, FragTarget = 8000, Chip = "Flame", Awaken = false,
    Codes = false, Bounty = false, BountyRange = 300,
}
pcall(function()
    if isfile and isfile(FILE) then
        for k, v in pairs(Http:JSONDecode(readfile(FILE))) do
            if CFG[k] ~= nil and type(CFG[k]) == type(v) then CFG[k] = v end
        end
    end
end)
if CFG.Mode ~= "kaitun" then CFG.Mode = "off" end -- o Kaitun continua depois de trocar de mar
local function save() if writefile then pcall(writefile, FILE, Http:JSONEncode(CFG)) end end
local function T(pt, en) return CFG.Lang == "en" and en or pt end

-- ===================== base =====================
local alive, conns = true, {}
local function on(sig, fn) conns[#conns + 1] = sig:Connect(fn) end
local function char() return LP.Character end
local function root() local c = char() return c and c:FindFirstChild("HumanoidRootPart") end
local function hum() local c = char() return c and c:FindFirstChildOfClass("Humanoid") end
local function data(name)
    local d = LP:FindFirstChild("Data")
    local v = d and d:FindFirstChild(name)
    return v and v.Value or nil -- nil = desconhecido, diferente de 0
end
local function remote(name)
    local f = RepS:FindFirstChild("Remotes")
    return f and f:FindFirstChild(name)
end
local function commF(...)
    local r = remote("CommF_")
    if not r then return false end
    local args, done, ok, res = table.pack(...), false, false, nil
    task.spawn(function() ok, res = pcall(r.InvokeServer, r, table.unpack(args, 1, args.n)) done = true end)
    local t0 = os.clock()
    while not done and os.clock() - t0 < 6 do task.wait(0.05) end
    return ok, res
end
local function netRemote(name)
    local m = RepS:FindFirstChild("Modules")
    local n = m and m:FindFirstChild("Net")
    return n and n:FindFirstChild(name)
end

local function loadUI()
for _, url in ipairs({
    "https://github.com/Footagesus/WindUI/releases/latest/download/main.lua",
    "https://raw.githubusercontent.com/Footagesus/WindUI/main/dist/main.lua",
    "https://cdn.jsdelivr.net/gh/Footagesus/WindUI@main/dist/main.lua",
}) do
    local ok, lib = pcall(function() return loadstring(game:HttpGet(url))() end)
    if ok and type(lib) == "table" then return lib end
end
end
local WindUI = loadUI()
if not WindUI then warn("[BF] WindUI não carregou") return end
local function note(t, c) pcall(function() WindUI:Notify({Title = t, Content = c, Duration = 5}) end) end

-- ===================== inimigos =====================
local function cleanName(n) return (n:gsub("%s*%[.-%]", "")) end
local function mobInfo(m)
    local h, r = m:FindFirstChildOfClass("Humanoid"), m:FindFirstChild("HumanoidRootPart")
    if h and r and h.Health > 0 then return h, r end
end
local function enemies()
    local f = WS:FindFirstChild("Enemies")
    return f and f:GetChildren() or {}
end
local function mobNames()
    local set, out = {}, {}
    for _, m in ipairs(enemies()) do
        local n = cleanName(m.Name)
        if not set[n] then set[n] = true out[#out + 1] = n end
    end
    table.sort(out)
    return out
end
local seenAt = {} -- onde cada inimigo foi visto por último (aprende o spawn sozinho)
local function findMob(name)
    local r = root()
    if not r then return nil end
    local best, bd
    for _, m in ipairs(enemies()) do
        local _, mr = mobInfo(m)
        if mr then
            local n = cleanName(m.Name)
            seenAt[n] = mr.Position
            local d = (mr.Position - r.Position).Magnitude
            if (not name or n == name) and (name or d <= CFG.Radius) and (not bd or d < bd) then best, bd = m, d end
        end
    end
    return best
end

-- ===================== missão na tela e captura do hit =====================
local hitId, hitIdChar = nil, nil
local function questUI()
    local pg = LP:FindFirstChildOfClass("PlayerGui")
    local main = pg and pg:FindFirstChild("Main")
    return main and main:FindFirstChild("Quest")
end
shared.BF_OnCall = function(self, method, ...)
    if method == "FireServer" and self.Name == "RE/RegisterHit" then
        local id = select(4, ...)
        if type(id) == "string" then hitId, hitIdChar = id, LP.Character end
    end
end
shared.BF_AntiKick = CFG.AntiKick
if not shared.BF_Hooked and hookmetamethod and getnamecallmethod then
    shared.BF_Hooked = true
    local old
    old = hookmetamethod(game, "__namecall", function(self, ...)
        local method = getnamecallmethod() -- nada de ":" antes do old(), senão o método muda
        if not (checkcaller and checkcaller()) then
            if shared.BF_AntiKick and self == LP and (method == "Kick" or method == "kick") then return end
            if shared.BF_OnCall and (method == "InvokeServer" or method == "FireServer") then
                shared.BF_OnCall(self, method, ...)
            end
        end
        return old(self, ...)
    end)
end

-- ===================== combate =====================
local Kaitun = {}
local lastError
local function findTool(kind)
    for _, holder in ipairs({char(), LP:FindFirstChildOfClass("Backpack")}) do
        for _, t in ipairs(holder and holder:GetChildren() or {}) do
            if t:IsA("Tool") and t.ToolTip == kind then return t end
        end
    end
end
local function equip()
    local t, h = nil, hum()
    if CFG.Mode == "kaitun" then
        local c, b = char(), LP:FindFirstChildOfClass("Backpack")
        t = Kaitun.weapon and ((c and c:FindFirstChild(Kaitun.weapon)) or (b and b:FindFirstChild(Kaitun.weapon)))
            or findTool("Melee")
    else
        t = findTool(CFG.Weapon)
    end
    if t and h and t.Parent ~= char() then h:EquipTool(t) end
    return t
end
local combo, lastAttack, lastSkill, method, staleCaptures = 0, 0, 0, 1, 0
local watch = {hps = {}, bad = 0, last = 0}
local confirmed -- personagem em que o golpe já comprovou dano
local idRemote, idValue, idScan = nil, nil, -999
local function findIdRemote()
    if os.clock() - idScan < 10 then return end
    idScan = os.clock()
    for _, n in ipairs({"Util", "Common", "Remotes", "Assets", "FX"}) do
        local f = RepS:FindFirstChild(n)
        for _, c in ipairs(f and f:GetChildren() or {}) do
            if c:IsA("RemoteEvent") and c:GetAttribute("Id") then idRemote, idValue = c, c:GetAttribute("Id") end
        end
    end
end
local function usable(m)
    if m == 3 then return true end
    if not (netRemote("RE/RegisterAttack") and netRemote("RE/RegisterHit")) then return false end
    local tool = char() and char():FindFirstChildOfClass("Tool")
    if tool and tool.ToolTip ~= "Melee" and tool.ToolTip ~= "Sword" then return false end
    return m == 1 or (hitId ~= nil and hitIdChar == char() and staleCaptures < 2)
end
local function fastReady() return CFG.Fast and method ~= 3 and usable(method) end
local retryAt = 0
local function nextMethod()
    if method == 2 then staleCaptures = staleCaptures + 1 end
    for _ = 1, 3 do
        method = method % 3 + 1
        if method == 3 then retryAt = os.clock() end -- fica um tempo no toque antes de tentar o rápido de novo
        if usable(method) then return end
    end
end
local function basicHit(tool) -- golpe normal; também serve para capturar o hit do jogo
    if tool and tool.Parent == char() then tool:Activate() end
    local cam = WS.CurrentCamera
    local x, y = cam.ViewportSize.X * 0.6, cam.ViewportSize.Y * 0.4
    VU:CaptureController()
    VU:ClickButton1(Vector2.new(x, y))
    VIM:SendMouseButtonEvent(x, y, 0, true, game, 0)
    VIM:SendMouseButtonEvent(x, y, 0, false, game, 0)
end
local function fastHit(hits)
    local atk, hit = netRemote("RE/RegisterAttack"), netRemote("RE/RegisterHit")
    local head = hits[1][1]:FindFirstChild("Head") or hits[1][2]
    combo = combo % 4 + 1
    atk:FireServer(0.4, combo)
    if method == 2 then hit:FireServer(head, {table.unpack(hits, 2)}, nil, hitId) return end
    hit:FireServer(head, hits, {}, tostring(LP.UserId):sub(2, 4) .. tostring(coroutine.running()):sub(11, 15))
    findIdRemote()
    local seed = netRemote("seed")
    if idRemote and seed and bit32 then -- envio extra com a semente do jogo
        local key = math.floor(WS:GetServerTimeNow() / 10 % 10) + 1
        local name = ("RE/RegisterHit"):gsub(".", function(c) return string.char(bit32.bxor(c:byte(), key)) end)
        idRemote:FireServer(name, bit32.bxor(idValue + 909090, seed:InvokeServer() * 2), head, hits)
    end
end
local function attack(mob, mobRoot, others)
    local tool = equip()
    local now = os.clock()
    if now - lastAttack < CFG.FastGap then return end
    lastAttack = now
    local h = mob:FindFirstChildOfClass("Humanoid")
    -- conta só o tempo batendo sem tirar vida de ninguém; pausas e troca de alvo não zeram nem somam
    local dropped = false
    for m, before in pairs(watch.hps) do
        local mh = m:FindFirstChildOfClass("Humanoid")
        dropped = dropped or (mh ~= nil and mh.Health < before)
    end
    if dropped then watch.bad, confirmed = 0, char() end
    watch.hps = {[mob] = h.Health}
    for _, o in ipairs(others) do
        local mh = o[1]:FindFirstChildOfClass("Humanoid")
        if mh then watch.hps[o[1]] = mh.Health end
    end
    watch.bad = watch.bad + math.min(now - watch.last, 0.3)
    watch.last = now
    if watch.bad > 3.5 then watch.bad = 0 nextMethod() end
    if method == 3 and now - retryAt > 30 then retryAt, staleCaptures, method, watch.bad = now, 0, 1, 0 end
    if not usable(method) then nextMethod() end
    if method == 3 and usable(2) then method = 2 end
    if fastReady() then
        local hits = {{mob, mobRoot}}
        for _, o in ipairs(others) do hits[#hits + 1] = o end
        fastHit(hits)
    else
        basicHit(tool)
    end
    if now - lastSkill >= CFG.SkillGap and not UIS:GetFocusedTextBox() then
        for _, k in ipairs({"Z", "X", "C", "V", "F"}) do
            if CFG[k] then
                lastSkill = now
                VIM:SendKeyEvent(true, Enum.KeyCode[k], false, game)
                task.delay(0.1, function() VIM:SendKeyEvent(false, Enum.KeyCode[k], false, game) end)
            end
        end
    end
end

-- ===================== frutas e baús =====================
local function partOf(o) return o:IsA("BasePart") and o or o:FindFirstChild("Handle") or o:FindFirstChildWhichIsA("BasePart", true) end
local badFruit = setmetatable({}, {__mode = "k"})
local fruitSince = setmetatable({}, {__mode = "k"})
local function fruits()
    local out = {}
    for _, o in ipairs(WS:GetChildren()) do
        if (o:IsA("Tool") or o:IsA("Model")) and (o.Name:match("Fruit$") or o.Name == "Fruit ")
            and not badFruit[o] and not o:FindFirstChildOfClass("Humanoid") then
            local p = o:FindFirstChild("Handle")
            if p and p:IsA("BasePart") then out[#out + 1] = {obj = o, part = p} end
        end
    end
    return out
end
local chestList, chestScan, visited = {}, 0, setmetatable({}, {__mode = "k"})
local function nextChest()
    local r = root()
    if not r then return nil end
    if os.clock() - chestScan > 8 then
        chestScan, chestList = os.clock(), {}
        for _, o in ipairs(WS:GetDescendants()) do
            if (o.Name:match("^Chest%d+$") or o.Name == "SilverChest") and (o:IsA("Model") or o:IsA("BasePart")) then
                local p = partOf(o)
                if p then chestList[#chestList + 1] = p end
            end
        end
    end
    local best, bd
    for _, p in ipairs(chestList) do
        if p.Parent and os.clock() - (visited[p] or -999) > 60 then
            local d = (p.Position - r.Position).Magnitude
            if not bd or d < bd then best, bd = p, d end
        end
    end
    if best and bd < 5 then visited[best] = os.clock() end
    return best
end
local storeTried = {}
local function storeFruits()
    for _, holder in ipairs({char(), LP:FindFirstChildOfClass("Backpack")}) do
        for _, t in ipairs(holder and holder:GetChildren() or {}) do
            if t:IsA("Tool") and t.Name:find("Fruit$") and os.clock() - (storeTried[t] or -999) > 60 then
                storeTried[t] = os.clock()
                local base = t.Name:gsub("%s*Fruit$", "")
                commF("StoreFruit", t:GetAttribute("OriginalName") or (base .. "-" .. base), t)
            end
        end
    end
end

-- ===================== missões =====================
local BACKUP = [==[BanditQuest1|1|0|Bandit|5;JungleQuest|1|10|Monkey|6;JungleQuest|2|15|Gorilla|8;JungleQuest|3|20|The Gorilla King|1;BuggyQuest1|1|30|Pirate|8;BuggyQuest1|2|40|Brute|8;BuggyQuest1|3|55|Bobby|1;DesertQuest|1|60|Desert Bandit|8;DesertQuest|2|75|Desert Officer|6;SnowQuest|1|90|Snow Bandit|7;SnowQuest|2|100|Snowman|8;SnowQuest|3|105|Yeti|1;MarineQuest2|1|120|Chief Petty Officer|8;MarineQuest2|2|130|Vice Admiral|1;SkyQuest|1|150|Sky Bandit|7;SkyQuest|2|175|Dark Master|8;PrisonerQuest|1|190|Prisoner|8;PrisonerQuest|2|210|Dangerous Prisoner|8;ImpelQuest|1|220|Warden|1;ImpelQuest|2|230|Chief Warden|1;ImpelQuest|3|240|Swan|1;ColosseumQuest|1|250|Toga Warrior|7;ColosseumQuest|2|275|Gladiator|8;MagmaQuest|1|300|Military Soldier|7;MagmaQuest|2|325|Military Spy|8;MagmaQuest|3|350|Magma Admiral|1;FishmanQuest|1|375|Fishman Warrior|8;FishmanQuest|2|400|Fishman Commando|7;FishmanQuest|3|425|Fishman Lord|1;SkyExp1Quest|1|450|God's Guard|7;SkyExp1Quest|2|475|Shanda|9;SkyExp1Quest|3|500|Wysper|1;SkyExp2Quest|1|525|Royal Squad|8;SkyExp2Quest|2|550|Royal Soldier|8;SkyExp2Quest|3|575|Thunder God|1;FountainQuest|1|625|Galley Pirate|8;FountainQuest|2|650|Galley Captain|9;FountainQuest|3|675|Cyborg|1;Area1Quest|1|700|Raider|8;Area1Quest|2|725|Mercenary|8;Area1Quest|3|750|Diamond|1;Area2Quest|1|775|Swan Pirate|8;Area2Quest|2|800|Factory Staff|8;Area2Quest|3|850|Jeremy|1;MarineQuest3|1|875|Marine Lieutenant|8;MarineQuest3|2|900|Marine Captain|9;MarineQuest3|3|925|Fajita|1;ZombieQuest|1|950|Zombie|8;ZombieQuest|2|975|Vampire|8;SnowMountainQuest|1|1000|Snow Trooper|8;SnowMountainQuest|2|1050|Winter Warrior|9;IceSideQuest|1|1100|Lab Subordinate|8;IceSideQuest|2|1125|Horned Warrior|9;IceSideQuest|3|1150|Smoke Admiral|1;FireSideQuest|1|1175|Magma Ninja|8;FireSideQuest|2|1200|Lava Pirate|8;ShipQuest1|1|1250|Ship Deckhand|8;ShipQuest1|2|1275|Ship Engineer|8;ShipQuest2|1|1300|Ship Steward|8;ShipQuest2|2|1325|Ship Officer|8;FrostQuest|1|1350|Arctic Warrior|8;FrostQuest|2|1375|Snow Lurker|8;FrostQuest|3|1400|Awakened Ice Admiral|1;ForgottenQuest|1|1425|Sea Soldier|8;ForgottenQuest|2|1450|Water Fighter|8;ForgottenQuest|3|1475|Tide Keeper|1;PiratePortQuest|1|1500|Pirate Millionaire|8;PiratePortQuest|2|1525|Pistol Billionaire|8;PiratePortQuest|3|1550|Stone|1;DragonCrewQuest|1|1575|Dragon Crew Warrior|8;DragonCrewQuest|2|1600|Dragon Crew Archer|8;VenomCrewQuest|1|1625|Hydra Enforcer|8;VenomCrewQuest|2|1650|Venomous Assailant|8;VenomCrewQuest|3|1675|Hydra Leader|1;MarineTreeIsland|1|1700|Marine Commodore|8;MarineTreeIsland|2|1725|Marine Rear Admiral|8;MarineTreeIsland|3|1750|Kilo Admiral|1;DeepForestIsland3|1|1775|Fishman Raider|8;DeepForestIsland3|2|1800|Fishman Captain|8;DeepForestIsland|1|1825|Forest Pirate|8;DeepForestIsland|2|1850|Mythological Pirate|8;DeepForestIsland|3|1875|Captain Elephant|1;DeepForestIsland2|1|1900|Jungle Pirate|8;DeepForestIsland2|2|1925|Musketeer Pirate|8;DeepForestIsland2|3|1950|Beautiful Pirate|1;HauntedQuest1|1|1975|Reborn Skeleton|8;HauntedQuest1|2|2000|Living Zombie|8;HauntedQuest2|1|2025|Demonic Soul|8;HauntedQuest2|2|2050|Posessed Mummy|8;NutsIslandQuest|1|2075|Peanut Scout|8;NutsIslandQuest|2|2100|Peanut President|8;IceCreamIslandQuest|1|2125|Ice Cream Chef|8;IceCreamIslandQuest|2|2150|Ice Cream Commander|8;IceCreamIslandQuest|3|2175|Cake Queen|1;CakeQuest1|1|2200|Cookie Crafter|8;CakeQuest1|2|2225|Cake Guard|8;CakeQuest2|1|2250|Baking Staff|8;CakeQuest2|2|2275|Head Baker|8;ChocQuest1|1|2300|Cocoa Warrior|8;ChocQuest1|2|2325|Chocolate Bar Battler|8;ChocQuest2|1|2350|Sweet Thief|8;ChocQuest2|2|2375|Candy Rebel|8;CandyQuest1|1|2400|Candy Pirate|8;CandyQuest1|2|2425|Snow Demon|8;TikiQuest1|1|2450|Isle Outlaw|8;TikiQuest1|2|2475|Island Boy|8;TikiQuest2|1|2500|Sun-kissed Warrior|8;TikiQuest2|2|2525|Isle Champion|8;TikiQuest3|1|2550|Serpent Hunter|8;TikiQuest3|2|2575|Skull Slayer|8]==]
local BACKUP_NPCS = {BuggyQuest1 = "Pirate Adventurer", FountainQuest = "Freezeburg Quest Giver", ColosseumQuest = "Colosseum Quest Giver", SkyQuest = "Sky Adventurer", JungleQuest = "Adventurer", MagmaQuest = "The Mayor", PrisonerQuest = "Jail Keeper", SkyExp2Quest = "Sky Quest Giver 2", MarineQuest2 = "Marine", BanditQuest1 = "Bandit Quest Giver", FishmanQuest = "King Neptune", SkyExp1Quest = "Mole", DesertQuest = "Desert Adventurer", ImpelQuest = "Head Jailer", SnowQuest = "Villager", IceSideQuest = "Ice Quest Giver", ZombieQuest = "Graveyard Quest Giver", Area2Quest = "Area 2 Quest Giver", Area1Quest = "Area 1 Quest Giver", MarineQuest3 = "Marine Quest Giver", SnowMountainQuest = "Snow Quest Giver", ShipQuest1 = "Rear Crew Quest Giver", FireSideQuest = "Fire Quest Giver", ShipQuest2 = "Front Crew Quest Giver", ForgottenQuest = "Forgotten Quest Giver", FrostQuest = "Frost Quest Giver", IceCreamIslandQuest = "Ice Cream Quest Giver", VenomCrewQuest = "Hydra Town Quest Giver", ChocQuest1 = "Chocolate Quest Giver 1", DeepForestIsland = "Deep Forest Quest Giver", DragonCrewQuest = "Dragon Crew Quest Giver", DeepForestIsland2 = "Deep Forest Area 2 Quest Giver", NutsIslandQuest = "Peanut Quest Giver", PiratePortQuest = "Pirate Port Quest Giver", CandyQuest1 = "Candy Cane Quest Giver", MarineTreeIsland = "Marine Tree Quest Giver", HauntedQuest2 = "Haunted Castle Quest Giver 2", TikiQuest2 = "Tiki Quest Giver 2", TikiQuest1 = "Tiki Quest Giver 1", DeepForestIsland3 = "Turtle Adventure Quest Giver", CakeQuest2 = "Cake Quest Giver 2", TikiQuest3 = "Tiki Quest Giver 3", CakeQuest1 = "Cake Quest Giver 1", ChocQuest2 = "Chocolate Quest Giver 2", HauntedQuest1 = "Haunted Castle Quest Giver 1"}
local quests, questSource, npcNames = {}, "?", {}
local function loadQuests()
    quests, npcNames = {}, {}
    local function add(id, tier, level, mob, count)
        quests[#quests + 1] = {id = id, tier = tier, level = level, mob = mob, count = count}
    end
    local ok, mod = pcall(function() return require(RepS:FindFirstChild("Quests")) end)
    if ok and type(mod) == "table" then
        for id, list in pairs(mod) do
            for tier, q in pairs(type(list) == "table" and list or {}) do
                if type(q) == "table" and type(q.LevelReq) == "number" and type(q.Task) == "table" then
                    local mob, count = next(q.Task)
                    if type(mob) == "string" then add(id, tier, q.LevelReq, mob, count) end
                end
            end
        end
        questSource = T("ao vivo (do jogo)", "live (from game)")
    end
    if #quests == 0 then
        for id, tier, level, mob, count in BACKUP:gmatch("([^|;]+)|(%d+)|(%d+)|([^|;]+)|(%d+)") do
            add(id, tonumber(tier), tonumber(level), mob, tonumber(count))
        end
        questSource = T("reserva de 23/10", "Oct 23 backup")
    end
    for k, v in pairs(BACKUP_NPCS) do npcNames[k] = v end
    pcall(function()
        local d = require(RepS:FindFirstChild("GuideModule")).Data
        for k, v in pairs(d.NPCs or d.NPCList or {}) do
            if type(k) == "string" and type(v) == "string" then npcNames[k] = v end
        end
    end)
    table.sort(quests, function(a, b) return a.level < b.level end)
end
loadQuests()

local SIDE = {BartiloQuest = true, MarineQuest = true, CitizenQuest = true}
local function sea()
    return table.find({2753915549, 4442272183, 7449423635}, game.PlaceId)
        or table.find({85211729168715, 79091703265657, 100117331123089}, game.PlaceId)
end
local function pickQuest()
    local lv, s, best = data("Level"), sea(), nil
    if not lv then return nil end
    local range = ({{0, 700}, {700, 1500}, {1500, math.huge}})[s or 0] or {0, math.huge}
    for _, q in ipairs(quests) do
        if CFG.Quest == q.id .. "#" .. q.tier then return q end
        if q.level <= lv and q.level >= range[1] and q.level < range[2] and not SIDE[q.id]
            and (CFG.Boss or q.count > 1) and (not best or q.level >= best.level) then best = q end
    end
    return best
end

local function spawnParts()
    local o = WS:FindFirstChild("_WorldOrigin")
    local f = o and o:FindFirstChild("EnemySpawns")
    return f and f:GetChildren() or {}
end
local function spawnPos(mob)
    local list = {}
    for _, p in ipairs(spawnParts()) do
        if p:IsA("BasePart") and cleanName(p.Name) == mob then list[#list + 1] = p.Position end
    end
    if #list > 0 then return list[math.floor(os.clock() / 8) % #list + 1] end
    local f = RepS:FindFirstChild("FortBuilderReplicatedSpawnPositionsFolder")
    local m = (f and f:FindFirstChild(mob)) or RepS:FindFirstChild(mob)
    if not m then return nil end
    if m:IsA("BasePart") then return m.Position end
    local r = m:FindFirstChild("HumanoidRootPart")
    return r and r.Position or nil
end
local function npcPos(name)
    local folder = WS:FindFirstChild("NPCs")
    local npc = name and folder and folder:FindFirstChild(name)
    if not npc then return nil end
    local ok, cf = pcall(npc.GetPivot, npc)
    return ok and cf.Position or nil
end

-- ===================== cérebro =====================
local goal, target, retreating, status = nil, nil, false, "-"
local travel = nil -- viagem manual (aba Teleporte); o cérebro não pode apagar
local stat = {t = os.clock(), kills = 0, level = data("Level"), beli = data("Beli")}
local acted
local lastQuestTry, busoAt, questKey, tries, lastRoll = 0, -999, nil, 0, 0

-- ===================== juntar inimigos: chama a atenção de todos, puxa e mata junto =====================
local gatherFight, releaseMobs, noteKill
do
    local held = setmetatable({}, {__mode = "k"})
    local counted = setmetatable({}, {__mode = "k"})
    local pack = {members = {}}
    local radiusAt = -999
    function noteKill(m)
        local h = m:FindFirstChildOfClass("Humanoid")
        if h and h.Health <= 0 and not counted[m] then counted[m] = true stat.kills = stat.kills + 1 end
    end
    function releaseMobs(reset)
        if reset then pack = {members = {}} end
        for m, s in pairs(held) do
            local h, r = m:FindFirstChildOfClass("Humanoid"), m:FindFirstChild("HumanoidRootPart")
            if h and r and h.Health > 0 then h.WalkSpeed, h.JumpPower, r.CanCollide = s.ws, s.jp, true end
            local bv = r and r:FindFirstChild("KovakHold")
            if bv then bv:Destroy() end
            held[m] = nil
        end
    end
    local function owns(p)
        if isnetworkowner then return isnetworkowner(p) end
        local ok, mine = pcall(function() return p.ReceiveAge == 0 and not p.Anchored and p.AssemblyLinearVelocity.Magnitude > 0 end)
        return ok and mine
    end
    local function pull(e, point)
        if not owns(e.r) then return end -- mover sem ser dono só mudaria na sua tela
        held[e.m] = held[e.m] or {ws = e.h.WalkSpeed, jp = e.h.JumpPower}
        if not e.r:FindFirstChild("KovakHold") then
            local bv = Instance.new("BodyVelocity")
            bv.Name, bv.MaxForce, bv.Velocity, bv.Parent = "KovakHold", Vector3.new(1e9, 1e9, 1e9), Vector3.zero, e.r
        end
        e.r.CFrame = CFrame.new(point)
        e.r.CanCollide, e.h.WalkSpeed, e.h.JumpPower = false, 0, 0
    end
    local function group(name, center)
        local list = {}
        for _, m in ipairs(enemies()) do
            local h, r = mobInfo(m)
            if h and cleanName(m.Name) == name then
                local d = (r.Position - center).Magnitude
                if d <= CFG.GatherRange then list[#list + 1] = {m = m, h = h, r = r, d = d} end
            end
        end
        table.sort(list, function(a, b) return a.d < b.d end)
        while #list > CFG.GatherMax do table.remove(list) end
        return list
    end
    function gatherFight(name)
        local r, now = root(), os.clock()
        for m in pairs(pack.members) do
            local h = m:FindFirstChildOfClass("Humanoid")
            if not h or h.Health <= 0 or not m.Parent then noteKill(m) pack.members[m] = nil end
        end
        if not name then -- modo "mais perto": termina o grupo atual antes de escolher outro
            name = pack.name
            if not (name and next(pack.members)) then
                local m = findMob(nil)
                name = m and cleanName(m.Name)
            end
        end
        if not name then return false end
        if pack.name ~= name then releaseMobs() pack = {name = name, members = {}} end
        local list = pack.anchor and group(name, pack.anchor) or {}
        if #list == 0 then
            releaseMobs()
            local first = findMob(name)
            if not first then return false end
            local _, fr = mobInfo(first)
            pack.anchor, pack.called, pack.tagAt, pack.hp, pack.main, pack.started, pack.noPull = fr.Position, {}, {}, {}, nil, now, 0
            list = group(name, pack.anchor)
            if #list == 0 then return false end
        end
        for _, e in ipairs(list) do pack.members[e.m] = true end
        if sethiddenproperty and now - radiusAt > 1 then
            radiusAt = now
            pcall(sethiddenproperty, LP, "SimulationRadius", math.huge)
        end
        local height = Vector3.new(0, fastReady() and CFG.Height or CFG.LowHeight, 0)

        -- 1) um golpe em cada um para todos virem atrás
        local anyCalled = false
        for _, e in ipairs(list) do anyCalled = anyCalled or pack.called[e.m] end
        if not anyCalled then pack.started = now end -- leva nova
        if #list > 1 and now - pack.started < 12 then
            local nxt, nd
            for _, e in ipairs(list) do
                if not pack.called[e.m] then
                    if e.h.Health < e.h.MaxHealth then pack.called[e.m] = true
                    else
                        local d = (e.r.Position - r.Position).Magnitude
                        if not nd or d < nd then nxt, nd = e, d end
                    end
                end
            end
            if nxt then
                target, goal = nxt.m, nxt.r.Position + height
                status = T("chamando ", "pulling ") .. name .. " x" .. #list
                if nd <= CFG.Reach then
                    pack.tagAt[nxt.m] = pack.tagAt[nxt.m] or now
                    if now - pack.tagAt[nxt.m] > 1.5 then pack.called[nxt.m] = true end
                    local others = {}
                    for _, e in ipairs(list) do
                        if e ~= nxt and (e.r.Position - r.Position).Magnitude <= CFG.Reach then others[#others + 1] = {e.m, e.r} end
                    end
                    attack(nxt.m, nxt.r, others)
                end
                return true
            end
        end

        -- 2) junta no mesmo ponto e bate em todos
        if #list > 1 then
            for _, e in ipairs(list) do
                if pack.hp[e.m] and e.h.Health > pack.hp[e.m] + e.h.MaxHealth * 0.5 then
                    pack.noPull = now + 60 -- o jogo curou o inimigo: foi puxado longe demais
                    releaseMobs()
                end
                pack.hp[e.m] = e.h.Health
                if now >= pack.noPull then pull(e, pack.anchor) end
            end
        end
        local hover, main = pack.anchor + height, nil
        for _, e in ipairs(list) do
            if (e.r.Position - hover).Magnitude <= CFG.Reach then
                if e.m == pack.main then main = e break end
                main = main or e
            end
        end
        if not main then -- ninguém ao alcance: vai até quem ficou para trás
            main = list[1]
            pack.anchor = main.r.Position
            hover = pack.anchor + height
        end
        pack.main, target, goal = main.m, main.m, hover
        status = name .. " x" .. #list .. (fastReady() and " [FAST]" or "")
        if (r.Position - main.r.Position).Magnitude <= CFG.Reach then
            local others = {}
            for _, e in ipairs(list) do
                if e ~= main and (e.r.Position - r.Position).Magnitude <= CFG.Reach then others[#others + 1] = {e.m, e.r} end
            end
            attack(main.m, main.r, others)
        end
        return true
    end
end

local function fight(name, fallback)
    local r = root()
    if target and (not target.Parent or not mobInfo(target)) then
        noteKill(target)
        target = nil
    end
    -- só junta depois que o golpe comprovou dano; antes disso vai em um só
    if CFG.Gather and confirmed == char() and gatherFight(name) then return end
    if not target or (name and cleanName(target.Name) ~= name) then target = findMob(name) end
    if not target then
        goal = name and seenAt[name] and seenAt[name] + Vector3.new(0, 30, 0) or fallback
        status = T("esperando spawn", "waiting for spawn")
        return
    end
    local _, mr = mobInfo(target)
    -- perto até capturar o hit; depois lá em cima, fora do alcance dos inimigos
    goal = mr.Position + Vector3.new(0, fastReady() and CFG.Height or CFG.LowHeight, 0)
    local tags = {"direto", "capturado", "toque"}
    status = cleanName(target.Name) .. " [" .. (fastReady() and "FAST " or "") .. tags[method] .. "]"
    if (r.Position - mr.Position).Magnitude <= CFG.Reach then
        local others = {}
        if CFG.Multi then
            for _, m in ipairs(enemies()) do
                local _, o = mobInfo(m)
                if o and m ~= target and (o.Position - r.Position).Magnitude <= CFG.Reach then others[#others + 1] = {m, o} end
            end
        end
        attack(target, mr, others)
    end
end

local function questFarm()
    local r = root()
    local q = pickQuest()
    if not q then goal, status = nil, T("sem missão para o seu level", "no quest for your level") return end
    local key, ui = q.id .. "#" .. q.tier, questUI()
    local npc = npcPos(npcNames[q.id]) or spawnPos(q.mob)
    if questKey ~= key then -- subiu de faixa: larga a anterior e muda de ilha
        if ui and ui.Visible then commF("AbandonQuest") end
        questKey, target, tries = key, nil, 0
    end
    local need = ui and not ui.Visible and tries < 4
    if need or (not ui and os.clock() - lastQuestTry > 45) then
        if not npc then -- sem NPC à vista: pede a missão de onde está e luta mesmo assim
            if os.clock() - lastQuestTry > 10 then lastQuestTry = os.clock() commF("StartQuest", q.id, q.tier) end
            fight(q.mob) return
        end
        target, goal, status = nil, npc, T("pegando missão: ", "taking quest: ") .. q.mob
        if (r.Position - npc).Magnitude < 8 and os.clock() - lastQuestTry > 2 then
            lastQuestTry, tries = os.clock(), tries + 1
            commF("StartQuest", q.id, q.tier)
        end
    else
        if ui and ui.Visible then tries = 0
        elseif os.clock() - lastQuestTry > 60 then tries = 0 end
        fight(q.mob, spawnPos(q.mob) or npc)
    end
end

local hunting
local function think()
    local r, h = root(), hum()
    if not (r and h and h.Health > 0) then goal, target, travel = nil, nil, nil return end
    if CFG.Mode == "off" or not CFG.Gather then releaseMobs(true) end
    if travel and CFG.Mode == "off" then goal, status = travel, "TP" return end
    if h.Sit then h.Sit, h.Jump = false, true end
    if CFG.Buso and CFG.Mode ~= "off" and os.clock() - busoAt > 8 and not char():FindFirstChild("HasBuso") then
        busoAt = os.clock()
        commF("Buso")
    end
    local hp = h.Health / math.max(h.MaxHealth, 1) * 100
    local busy = CFG.Bounty or CFG.Mode ~= "off" or CFG.Chests or CFG.Collect or CFG.Event
    if busy and hp < CFG.Retreat and not retreating then retreating = r.Position + Vector3.new(0, 150, 0) end
    if retreating then
        if hp < 70 and busy then goal, status = retreating, T("recuperando vida", "healing") return end
        retreating = false
    end
    if CFG.Collect or CFG.Mode == "kaitun" then
        local f = fruits()[1]
        if f then
            goal, status = f.part.Position, f.obj.Name
            if (r.Position - f.part.Position).Magnitude < 6 then
                fruitSince[f.obj] = fruitSince[f.obj] or os.clock()
                if firetouchinterest then firetouchinterest(f.part, r, 0) firetouchinterest(f.part, r, 1) end
                if os.clock() - fruitSince[f.obj] > 5 then badFruit[f.obj] = true end -- não dá para pegar: ignora
            end
            return
        end
    end
    if CFG.Event then
        for _, o in ipairs(WS:GetChildren()) do
            local p = CFG.EventName ~= "" and o.Name:find(CFG.EventName, 1, true) and partOf(o)
            if p then goal, status = p.Position, o.Name return end
        end
        local e = CFG.EventSpot
        if e[4] == game.PlaceId then goal, status = Vector3.new(e[1], e[2], e[3]), T("ponto do evento", "event spot") return end
    end
    if CFG.Bounty and hunting then hunting() return end
    if CFG.Mode == "near" then
        fight(nil)
    elseif CFG.Mode == "mob" then
        if CFG.Mob == "" then goal, status = nil, T("escolha o inimigo", "pick an enemy") return end
        fight(CFG.Mob)
    elseif CFG.Mode == "quest" then
        questFarm()
    elseif CFG.Mode == "kaitun" then
        if not Kaitun.think() then questFarm() end
    elseif CFG.Chests then
        local c = nextChest()
        goal, status = c and c.Position, c and T("baú", "chest") or T("sem baús", "no chests")
    else
        goal, status = nil, "-"
    end
end

-- ===================== kaitun =====================
do
    local V = Vector3.new
    local cache, blocked, since, last, torch, boat, current = {}, {}, {}, {}, 1, 1, nil
    local function acting(sec, key) -- limita quantas vezes uma ação é repetida
        key = key or "act"
        if os.clock() - (last[key] or -999) < (sec or 1.5) then return true end
        last[key] = os.clock()
        return false
    end
    local function ask(key, ...)
        local c = cache[key]
        if not c or os.clock() - c.t > 3 then
            local ok, res = commF(...)
            c = {t = os.clock(), v = ok and res or nil}
            cache[key] = c
        end
        return c.v
    end
    local function say(t) status = "Kaitun: " .. t end
    local function path(...)
        local o = WS
        for _, n in ipairs({...}) do o = o and o:FindFirstChild(n) end
        return o
    end
    local function pos(o)
        if not o then return nil end
        if o:IsA("BasePart") then return o.Position end
        local ok, cf = pcall(o.GetPivot, o)
        return ok and cf.Position or nil
    end
    local function goTo(v, label)
        goal, target = v, nil
        say(label)
        return (root().Position - v).Magnitude
    end
    local function touch(parts, label)
        if firetouchinterest then
            goal = nil
            say(label)
            if not acting(1, "touch") then
                for _, p in ipairs(parts) do firetouchinterest(p, root(), 0) firetouchinterest(p, root(), 1) end
            end
        else
            goTo(parts[math.floor(os.clock() / 2) % #parts + 1].Position, label)
        end
    end
    local function hasTool(name)
        local c, b = char(), LP:FindFirstChildOfClass("Backpack")
        return (c and c:FindFirstChild(name)) or (b and b:FindFirstChild(name))
    end
    local function equipName(name)
        local t, h = hasTool(name), hum()
        if t and h and t.Parent ~= char() then h:EquipTool(t) end
        return t
    end
    local inv, invAt, invCount, skillKey
    local function inventory() -- serviço de itens do próprio jogo; nil = não deu para ler
        if invAt and os.clock() - invAt < 10 then return inv end
        invAt, inv = os.clock(), nil
        pcall(function()
            local keys = require(RepS.ItemReplicationService.KEYS)
            local irs = require(RepS.ItemReplicationService)
            local match = require(RepS.ItemConfig.Storage).match
            local out, counts = {}, {}
            for _, v in pairs(irs:GetItems(keys.QUANTITY)) do
                local item = match(v.ItemId)._ok
                if item then out[item.Index.StorageKey] = item counts[item.Index.StorageKey] = tonumber(v.Value) or 1 end
            end
            inv, invCount = out, counts
        end)
        return inv
    end
    local function owned(name)
        if hasTool(name) then return true end
        local i = inventory()
        return i ~= nil and i[name] ~= nil
    end
    local function anyLike(part)
        for _, f in ipairs({WS:FindFirstChild("Enemies") or RepS, RepS}) do
            for _, m in ipairs(f:GetChildren()) do
                if m.Name:find(part, 1, true) and m:FindFirstChildOfClass("Humanoid") then return cleanName(m.Name) end
            end
        end
    end
    local function hunt(name, label)
        if findMob(name) then fight(name) say(label .. " " .. name) return true end
        local p = spawnPos(name)
        if p then goTo(p + V(0, 30, 0), label .. " " .. name) return true end
        return false
    end
    local function boss(name, label) -- só assume o controle se o chefe estiver vivo
        if findMob(name) or RepS:FindFirstChild(name) then return hunt(name, label) end
        return false
    end

    local function haki()
        local c, beli = char(), data("Beli") or 0
        if not c or acting(60, "haki") then return end
        local tags = game:GetService("CollectionService")
        for _, h in ipairs({{"Buso", 25000}, {"Geppo", 10000}, {"Soru", 100000}}) do
            if beli >= h[2] and not tags:HasTag(c, h[1]) then commF("BuyHaki", h[1]) end
        end
    end

    -- {ferramenta, beli, fragments, vendedor por sea, chamadas de compra}
    local STYLES = {
        {"Black Leg", 150000, 0, {V(-985, 14, 3988), V(-4754, 35, -4849), V(-5045, 372, -3178)}, {{"BuyBlackLeg"}}},
        {"Electro", 500000, 0, {V(-5384, 14, -2149), V(-4864, 35, -4765), V(-4994, 315, -3201)}, {{"BuyElectro"}}},
        {"Fishman Karate", 750000, 0, {V(61585, 19, 987), V(-4957, 35, -4668), V(-5022, 372, -3187)}, {{"BuyFishmanKarate"}}},
        {"Superhuman", 0, 0, {nil, V(1379, 247, -5190), V(-5004, 372, -3194)}, {{"BuySuperhuman"}}},
        {"Death Step", 0, 0, {nil, V(6356, 296, -6763), V(-4997, 315, -3220)}, {{"BuyDeathStep"}}},
        {"Sharkman Karate", 0, 0, {nil, V(-2602, 239, -10317), V(-4974, 315, -3221)}, {{"BuySharkmanKarate", true}, {"BuySharkmanKarate"}}},
        {"Dragon Claw", 0, 1500, {nil, V(702, 187, 653), V(-4980, 372, -3205)}, {{"BlackbeardReward", "DragonClaw", "2"}}},
        {"Electric Claw", 0, 0, {nil, nil, V(-10371, 331, -10131)}, {{"BuyElectricClaw"}}},
        {"Dragon Talon", 0, 0, {nil, nil, V(5661, 1210, 863)}, {{"BuyDragonTalon", true}, {"BuyDragonTalon"}}},
        {"Godhuman", 0, 0, {nil, nil, V(-13774, 333, -9879)}, {{"BuyGodhuman", true}, {"BuyGodhuman"}}},
    }
    local steps = {}
    function steps.styles()
        local tool = findTool("Melee")
        if not tool then return false end
        local i = 0 -- só existe um estilo equipado por vez: ele diz em que passo a conta está
        for k, st in ipairs(STYLES) do if st[1] == tool.Name then i = k end end
        local lv = tool:FindFirstChild("Level")
        if i > 0 and (not lv or lv.Value < 400) then return false end
        i = i + 1
        local st = STYLES[i]
        local p = st and st[4][sea() or 1]
        if not p or (data("Beli") or 0) < st[2] or (data("Fragments") or 0) < st[3] or os.clock() < (last.style or 0) then return false end
        if goTo(p, T("comprando ", "buying ") .. st[1]) < 8 then
            for _, a in ipairs(st[5]) do commF(table.unpack(a)) end
            last.style = os.clock() + 900 -- se o jogo recusar (requisito), tenta de novo depois
        end
        return true
    end

    function steps.saber()
        if sea() ~= 1 or (data("Level") or 0) < 200 or owned("Saber") then return false end
        local d = ask("pro", "ProQuestProgress")
        if type(d) ~= "table" then return false end
        if d.UsedRelic then return boss("Saber Expert", "Saber:") end
        local plates = path("Map", "Jungle", "QuestPlates")
        if not plates then goTo(V(-1254, 18, 342), T("Saber: selva", "Saber: jungle")) return true end
        local door = plates:FindFirstChild("Door")
        if door and door.Transparency == 0 then
            local buttons = {}
            for _, m in ipairs(plates:GetChildren()) do
                local b = m:FindFirstChild("Button")
                if b then buttons[#buttons + 1] = b end
            end
            if #buttons == 0 then return false end
            touch(buttons, T("Saber: placas", "Saber: plates"))
            return true
        end
        if d.UsedTorch and d.UsedCup and d.TalkedSon and not d.KilledMob then return boss("Mob Leader", "Saber:") end
        goal = nil
        say("Saber")
        if acting() then return true end
        if not d.UsedTorch then
            commF("ProQuestProgress", hasTool("Torch") and "DestroyTorch" or "GetTorch")
        elseif not d.UsedCup then
            commF("ProQuestProgress", "GetCup")
            local cup = equipName("Cup")
            if cup then commF("ProQuestProgress", "FillCup", cup) end
            commF("ProQuestProgress", "SickMan")
        elseif not d.TalkedSon then
            commF("ProQuestProgress", "RichSon")
        else
            commF("ProQuestProgress", "RichSon")
            equipName("Relic")
            commF("ProQuestProgress", "PlaceRelic")
        end
        cache.pro = nil
        return true
    end

    function steps.sea2()
        if sea() ~= 1 or (data("Level") or 0) < 700 then return false end
        local d = ask("dr", "DressrosaQuestProgress")
        if type(d) ~= "table" then return false end
        if d.UsedKey and not d.KilledIceBoss then return boss("Ice Admiral", "Sea 2:") end
        goal = nil
        say("Sea 2")
        if acting(3) then return true end
        if not d.UsedKey then
            if not d.TalkedDetective then commF("DressrosaQuestProgress", "Detective") else equipName("Key") end
            commF("DressrosaQuestProgress", "UseKey")
        else
            commF("TravelDressrosa")
        end
        cache.dr = nil
        return true
    end

    function steps.bartilo()
        if sea() ~= 2 or (data("Level") or 0) < 850 or owned("Warrior Helmet") then return false end
        local d = ask("bart", "BartiloQuestProgress", "Bartilo")
        local all = ask("bartAll", "BartiloQuestProgress")
        if type(all) ~= "table" then return false end
        if all.KilledBandits == false then
            local ui = questUI()
            if ui and not ui.Visible and not acting(3) then commF("StartQuest", "BartiloQuest", 1) end
            return hunt("Swan Pirate", "Bartilo:")
        elseif d == 1 then
            return boss("Jeremy", "Bartilo:")
        elseif d == 2 then
            local plates = {}
            for i = 1, 8 do plates[#plates + 1] = path("Map", "Dressrosa", "BartiloPlates", "Plate" .. i) end
            if #plates == 0 then return false end
            touch(plates, "Bartilo")
            return true
        end
        return false
    end

    local function richFruit()
        for key, item in pairs(inventory() or {}) do
            local d, q = item.Display, item.Quality
            if d and q and d.Category == "Blox Fruit" and (q.MoneyPrice or 0) >= 1000000 then return key end
        end
    end
    function steps.sea3()
        if sea() ~= 2 or (data("Level") or 0) < 1500 then return false end
        local u = ask("unl", "GetUnlockables")
        if type(u) ~= "table" then return false end
        if not u.FlamingoAccess then
            local key = CFG.GiveFruit and richFruit()
            if not key then return false end
            goal = nil
            say("Sea 3: Trevor")
            if not acting(10) then
                commF("TalkTrevor", "1") commF("TalkTrevor", "2") commF("LoadFruit", key)
                local n = key:match("([^%-]+)$")
                if not equipName(n .. " Fruit") then equipName(n .. "Fruit") end
                commF("TalkTrevor", "1") commF("TalkTrevor", "2") commF("TalkTrevor", "3")
                cache.unl = nil
            end
            return true
        end
        local check = ask("z", "ZQuestProgress", "Check")
        if check == 0 or check == 1 then
            local indra = anyLike("rip_indra")
            if check == 0 and indra then return hunt(indra, "Sea 3:") end
            goal = nil
            say("Sea 3")
            if not acting(10) then
                commF("TravelZou")
                if check == 0 then commF("ZQuestProgress", "Begin") end
            end
            return true
        end
        if boss("Don Swan", "Sea 3:") then since.swan = true return true end
        if since.swan then since.swan = false commF("ZQuestProgress", "Begin") cache.z = nil end
        return false
    end

    function steps.keys()
        if sea() ~= 2 then return false end
        if hasTool("Library Key") and not acting(30, "lib") then commF("OpenLibrary") end
        if hasTool("Hidden Key") then
            equipName("Hidden Key")
            goTo(V(6571, 298, -6967), "Hidden Key")
            return true
        end
        return false
    end

    function steps.yama()
        if sea() ~= 3 or owned("Yama") then return false end
        local n = ask("elite", "EliteHunter", "Progress")
        if type(n) ~= "number" then return false end
        if n >= 30 then
            local hit = path("Map", "Waterfall", "SealedKatana", "Hitbox")
            if not hit then return false end
            if goTo(pos(hit), "Yama: katana") < 12 and not acting() then
                local cd = hit:FindFirstChild("ClickDetector")
                if cd and fireclickdetector then fireclickdetector(cd) end
            end
            return true
        end
        for _, name in ipairs({"Diablo", "Deandre", "Urban", "Tyrant of the Skies"}) do
            if findMob(name) or RepS:FindFirstChild(name) then
                if not acting(20, "elite") then commF("EliteHunter") end
                return hunt(name, "Elite " .. n .. "/30:")
            end
        end
        return false
    end

    function steps.tushita()
        if sea() ~= 3 or (data("Level") or 0) < 2200 or owned("Tushita") then return false end
        if not path("Map", "Turtle", "TushitaGate") then return boss("Longma", "Tushita:") end
        if not anyLike("rip_indra") then return false end
        if not hasTool("Holy Torch") then
            local door = path("Map", "Waterfall", "SecretRoom", "Room", "Door", "Door", "Hitbox")
            if not door then return false end
            goTo(pos(door), "Tushita: Holy Torch")
            return true
        end
        equipName("Holy Torch")
        local t = path("Map", "Turtle", "QuestTorches", "Torch" .. torch)
        if not t then return false end
        if goTo(pos(t), "Tushita: " .. torch .. "/5") < 8 and not acting(2) then torch = torch % 5 + 1 end
        return true
    end

    local function dimension(name, label)
        local d = path("Map", name)
        if not d then return false end
        local m = findMob(nil)
        local _, mr = nil, nil
        if m then _, mr = mobInfo(m) end
        if mr and (mr.Position - root().Position).Magnitude < 300 then fight(nil) say(label) return true end
        for i = 1, 3 do
            local t = d:FindFirstChild("Torch" .. i)
            local p = t and t:FindFirstChild("ProximityPrompt")
            if p and p.Enabled then
                if goTo(pos(t), label .. " " .. i .. "/3") < 8 and fireproximityprompt and not acting(1) then fireproximityprompt(p) end
                return true
            end
        end
        local exit = d:FindFirstChild("Exit")
        if exit then goTo(pos(exit), label) return true end
        return false
    end

    function steps.cdk()
        Kaitun.weapon = nil
        if sea() ~= 3 or (data("Level") or 0) < 2200 or owned("Cursed Dual Katana") or not (owned("Yama") and owned("Tushita")) then return false end
        for _, n in ipairs({"Yama", "Tushita"}) do
            local t = hasTool(n)
            local lv = t and t:FindFirstChild("Level")
            if not t and not acting(5, "load") then commF("LoadItem", n, {"Sword"}) end
            if not lv or lv.Value < 350 then Kaitun.weapon = n return false end -- o farm de level treina a espada
        end
        if not acting(10, "door") and ask("door", "CDKQuest", "OpenDoor") == "can" then commF("CDKQuest", "OpenDoor", true) end
        local q = ask("cdk", "CDKQuest", "Progress")
        if type(q) ~= "table" then return false end
        local e, g = q.Evil, q.Good
        local function trial(side) if not acting(10, side) then commF("CDKQuest", "StartTrial", side) end end
        if e == 0 or e == -3 then
            trial("Evil")
            local m = findMob("Mythological Pirate")
            local _, mr = nil, nil
            if m then _, mr = mobInfo(m) end
            goTo(mr and mr.Position + V(5, 0, 0) or V(-13239, 520, -6813), "CDK Yama 1")
            return true
        elseif e == 1 or e == -4 then
            trial("Evil")
            local haze = LP:FindFirstChild("QuestHaze")
            for _, v in ipairs(haze and haze:GetChildren() or {}) do
                if v.Value > 0 then return hunt(v.Name, "CDK Yama 2:") end
            end
            say("CDK Yama 2")
            return true
        elseif e == 2 or e == -5 then
            trial("Evil")
            if dimension("HellDimension", "CDK Yama 3") then return true end
            if findMob("Soul Reaper") then
                local _, mr = mobInfo(findMob("Soul Reaper"))
                goTo(mr.Position, "CDK Yama 3: Soul Reaper")
                return true
            end
            local summon = path("Map", "Haunted Castle", "Summoner", "Detection")
            if hasTool("Hallow Essence") and summon then
                equipName("Hallow Essence")
                if goTo(summon.Position, "CDK Yama 3") < 10 then touch({summon}, "CDK Yama 3") end
                return true
            end
            if not acting(15, "bones") then commF("Bones", "Buy", 1, 1) end
            for _, n in ipairs({"Reborn Skeleton", "Living Zombie", "Demonic Soul", "Posessed Mummy"}) do
                if findMob(n) then return hunt(n, "CDK Yama 3:") end
            end
            goTo(V(-9515, 164, 5786), "CDK Yama 3")
            return true
        elseif g == 0 or g == -3 then
            trial("Good")
            local spots = {V(-9550, 21, 4690), V(-6120, 16, -2250), V(-9530, 7, -8370)}
            if goTo(spots[boat], "CDK Tushita 1") < 10 and not acting(3, "boat") then
                local npcs = WS:FindFirstChild("NPCs")
                for _, n in ipairs(npcs and npcs:GetChildren() or {}) do
                    if n.Name:find("Boat") then commF("CDKQuest", "BoatQuest", n) end
                end
                boat = boat % #spots + 1
            end
            return true
        elseif g == 1 or g == -4 then
            trial("Good")
            local castle = V(6148, 294, -6741)
            if (root().Position - castle).Magnitude < 700 and findMob(nil) then fight(nil, castle) else goTo(castle, "CDK Tushita 2") end
            return true
        elseif g == 2 or g == -5 then
            trial("Good")
            if dimension("HeavenlyDimension", "CDK Tushita 3") then return true end
            return boss("Cake Queen", "CDK Tushita 3:")
        end
        if not acting(10, "cdkboss") then commF("CDKQuest", "StartTrial", "Boss") end
        Kaitun.weapon = "Yama"
        return boss("Cursed Skeleton Boss", "CDK final:")
    end

    -- ---------- materiais, raids e guitarra ----------
    local function amount(name)
        inventory()
        return (invCount and invCount[name]) or 0
    end
    local function skillsAt()
        if acting(0.6, "skill") or UIS:GetFocusedTextBox() then return end
        local keys = {"Z", "X", "C", "V"}
        skillKey = (skillKey or 0) % #keys + 1
        local k = Enum.KeyCode[keys[skillKey]]
        VIM:SendKeyEvent(true, k, false, game)
        task.delay(0.1, function() VIM:SendKeyEvent(false, k, false, game) end)
    end
    local function farmAny(names, label)
        for _, n in ipairs(names) do if findMob(n) then return hunt(n, label) end end
        local p = spawnPos(names[1])
        if p then goTo(p + V(0, 30, 0), label .. " " .. names[1]) return true end
        return false
    end
    local function travel(world, remoteName, label)
        if sea() == world then return false end
        goal = nil
        say(label)
        if not acting(12, "travel") then commF(remoteName) end
        return true
    end

    function steps.materials() -- materiais do Godhuman, quando o Dragon Talon chega a 400
        local tool = findTool("Melee")
        local lv = tool and tool:FindFirstChild("Level")
        if not tool or tool.Name ~= "Dragon Talon" or not lv or lv.Value < 400 or not inventory() then return false end
        for _, m in ipairs({
            {"Dragon Scale", 10, 3, {"Dragon Crew Warrior", "Dragon Crew Archer"}},
            {"Fish Tail", 20, 3, {"Fishman Raider", "Fishman Captain"}},
            {"Mystic Droplet", 10, 2, {"Water Fighter", "Sea Soldier"}},
            {"Magma Ore", 20, 2, {"Magma Ninja", "Lava Pirate"}},
        }) do
            if amount(m[1]) < m[2] then
                if travel(m[3], m[3] == 2 and "TravelDressrosa" or "TravelZou", m[1]) then return true end
                return farmAny(m[4], m[1] .. " " .. amount(m[1]) .. "/" .. m[2])
            end
        end
        return false
    end

    function steps.guitar()
        if sea() ~= 3 or (data("Level") or 0) < 2300 or owned("Skull Guitar") or owned("Soul Guitar") then return false end
        local c = ask("gp", "GuitarPuzzleProgress", "Check")
        if not c then
            local light = game:GetService("Lighting")
            local sky = light:FindFirstChildOfClass("Sky")
            local full = sky and tostring(sky.MoonTextureId):find("9709149431", 1, true)
            if not full or (light.ClockTime < 16 and light.ClockTime > 5) then return false end
            if goTo(V(-8654, 140, 6167), "Soul Guitar") < 30 and not acting(3) then
                commF("gravestoneEvent", 2) commF("gravestoneEvent", 2, true) cache.gp = nil
            end
            return true
        end
        if type(c) ~= "table" then return false end
        if c.Swamp == false then return farmAny({"Living Zombie"}, "Soul Guitar:") end
        for _, part in ipairs({"Gravestones", "Ghost", "Trophies", "Pipes"}) do
            if c[part] == false then
                goal = nil
                say("Soul Guitar: " .. part)
                if not acting(3) then commF("GuitarPuzzleProgress", part) cache.gp = nil end
                return true
            end
        end
        if c.CraftedOnce == false and inventory() then
            if amount("Bones") < 500 then return farmAny({"Reborn Skeleton", "Living Zombie", "Demonic Soul", "Posessed Mummy"}, "Bones " .. amount("Bones") .. "/500") end
            if (data("Fragments") or 0) >= 5000 and amount("Ectoplasm") >= 250 and not acting(30, "buyGuitar") then commF("soulGuitarBuy") cache.gp = nil end
        end
        return false
    end

    function steps.ecto() -- ectoplasma do Soul Guitar sai do navio do Sea 2
        if not CFG.K_guitar or (data("Level") or 0) < 2300 or owned("Skull Guitar") or owned("Soul Guitar") or not inventory() or amount("Ectoplasm") >= 250 then return false end
        if travel(2, "TravelDressrosa", "Ectoplasm") then return true end
        return farmAny({"Ship Deckhand", "Ship Engineer", "Ship Steward", "Ship Officer"}, "Ectoplasm " .. amount("Ectoplasm") .. "/250")
    end

    local function raidIsland()
        local o = WS:FindFirstChild("_WorldOrigin")
        local loc = o and o:FindFirstChild("Locations")
        local best, n = nil, 0
        for _, p in ipairs(loc and loc:GetChildren() or {}) do
            local i = tonumber(p.Name:match("^Island (%d)$"))
            if i and i > n and (p.Position - root().Position).Magnitude < 4500 then best, n = p, i end
        end
        return best, n
    end
    function steps.raid()
        local s = sea()
        if (s ~= 2 and s ~= 3) or (data("Level") or 0) < 1100 then return false end
        local isle, n = raidIsland()
        if isle then -- dentro da raid
            last.raided = os.clock()
            local m = findMob(nil)
            local mr
            if m then _, mr = mobInfo(m) end
            if mr and (mr.Position - isle.Position).Magnitude < 1200 then fight(nil) say("Raid " .. n .. "/5")
            else goTo(isle.Position + V(0, 40, 0), "Raid " .. n .. "/5") end
            return true
        end
        if (data("Fragments") or 0) >= CFG.FragTarget then return false end
        if CFG.Awaken and os.clock() - (last.raided or -999) < 120 and not acting(20, "awaken") then commF("Awakener", "Check") commF("Awakener", "Awaken") end
        if not hasTool("Special Microchip") then
            if (data("Beli") or 0) >= 100000 and not acting(300, "chip") then commF("RaidsNpc", "Select", CFG.Chip) end
            return false
        end
        local model = s == 2 and path("Map", "CircleIsland", "RaidSummon2") or path("Map", "Boat Castle", "RaidSummon2")
        local button = model and model:FindFirstChild("Button")
        local main = button and button:FindFirstChild("Main")
        if not main then
            goTo(s == 2 and V(-6438, 250, -4500) or V(-5018, 315, -2828), "Raid")
            return true
        end
        if goTo(main.Position, T("Raid: iniciando", "Raid: starting")) < 10 and not acting(8, "summon") then
            local p, c = main:FindFirstChild("ProximityPrompt"), main:FindFirstChild("ClickDetector")
            if p and fireproximityprompt then fireproximityprompt(p)
            elseif c and fireclickdetector then fireclickdetector(c) end
        end
        return true
    end

    -- ---------- raças ----------
    local function raceName()
        local d = LP:FindFirstChild("Data")
        local r = d and d:FindFirstChild("Race")
        return r and r.Value, r and r:FindFirstChild("Evolved") ~= nil
    end
    function steps.racev2()
        local _, evolved = raceName()
        if sea() == 1 or evolved ~= false or (data("Level") or 0) < 850 or not owned("Warrior Helmet") or (data("Beli") or 0) < 500000 then return false end
        if travel(2, "TravelDressrosa", "Race V2") then return true end
        local c = ask("alch", "Alchemist", "1")
        if c == 0 then
            if not acting(5) then commF("Alchemist", "2") cache.alch = nil end
            return true
        elseif c == 2 then
            if not acting(5) then commF("Alchemist", "3") cache.alch = nil end
            return true
        elseif c ~= 1 then return false end
        for i = 1, 2 do
            if not hasTool("Flower " .. i) then
                local f = WS:FindFirstChild("Flower" .. i)
                if f and f.Transparency ~= 1 then touch({f}, "Race V2: Flower " .. i) goal = pos(f) return true end
            end
        end
        if not hasTool("Flower 3") then return farmAny({"Zombie"}, "Race V2: Flower 3") end
        goal = nil
        say("Race V2: esperando a flor") -- há flor que só aparece de dia ou de noite
        return true
    end

    function steps.racev3()
        local race, evolved = raceName()
        if sea() == 1 or not evolved or not ({Human = 1, Mink = 1, Rabbit = 1, Fishman = 1})[race] or (data("Level") or 0) < 1000 or (data("Beli") or 0) < 2000000 then return false end
        local c = ask("wen", "Wenlocktoad", "1")
        if c == 0 then
            if not acting(5) then commF("Wenlocktoad", "2") cache.wen = nil end
            return false
        elseif c == 2 then
            if not acting(5) then commF("Wenlocktoad", "3") cache.wen = nil end
            return false
        elseif c ~= 1 then return false end
        if travel(2, "TravelDressrosa", "Race V3") then return true end
        if race == "Human" then
            for _, n in ipairs({"Jeremy", "Diamond", "Orbitus"}) do if boss(n, "Race V3:") then return true end end
        elseif race == "Mink" or race == "Rabbit" then
            local chest = nextChest()
            if chest then goTo(chest.Position, "Race V3: baús") return true end
        elseif race == "Fishman" then
            if steps.sea(true) then return true end
        end
        if not acting(20, "wen3") then commF("Wenlocktoad", "3") cache.wen = nil end
        return false
    end

    function steps.racev4() -- completa a prova quando você já está dentro do templo
        local race = raceName()
        local function trialPart(a, b, c) return path("Map", a, b, c) end
        if race == "Mink" or race == "Rabbit" then
            local p = trialPart("MinkTrial", "Ceiling")
            if p and (p.Position - root().Position).Magnitude < 1500 then goTo(p.Position - V(0, 20, 0), "V4: Mink") return true end
        elseif race == "Skypiea" then
            local p = trialPart("SkyTrial", "Model", "FinishPart")
            if p and (p.Position - root().Position).Magnitude < 1500 then goTo(p.Position, "V4: Skypiea") return true end
        elseif race == "Cyborg" then
            local p = trialPart("CyborgTrial", "Floor")
            if p and (p.Position - root().Position).Magnitude < 1500 then goTo(p.Position + V(0, 500, 0), "V4: Cyborg") return true end
        elseif race == "Human" or race == "Ghoul" then
            for _, n in ipairs({"Ancient Vampire", "Ancient Zombie"}) do if findMob(n) then return hunt(n, "V4:") end end
        end
        return false
    end

    -- ---------- mar e evento ----------
    local function seaTarget()
        local f = WS:FindFirstChild("SeaBeasts")
        for _, b in ipairs(f and f:GetChildren() or {}) do
            local hp = b:FindFirstChild("Health")
            local p = b:FindFirstChild("HumanoidRootPart")
            if p and (not hp or hp.Value > 0) and (p.Position - root().Position).Magnitude < 3000 then return b, p end
        end
    end
    function steps.sea(forRace)
        if sea() == 1 or (not forRace and not CFG.K_sea) then return false end
        for _, n in ipairs({"Terrorshark", "Piranha", "Shark", "Fish Crew Member"}) do
            if findMob(n) then skillsAt() return hunt(n, "Mar:") end
        end
        local beast, p = seaTarget()
        if beast then
            goTo(p.Position + V(0, 60, 0), "Mar: " .. beast.Name)
            equip()
            skillsAt()
            return true
        end
        return false
    end

    function steps.event()
        local k = anyLike("Krampus")
        if k then return hunt(k, "Natal:") end
        return false
    end

    local ORDER = {"racev4", "raid", "event", "styles", "materials", "sea2", "saber", "bartilo", "racev2", "racev3",
        "ecto", "sea3", "keys", "guitar", "tushita", "yama", "cdk", "sea"}
    local LIMIT = {materials = 1800, raid = 1200, cdk = 900, guitar = 900, ecto = 900}
    function Kaitun.think()
        if not LP.Team and not acting(5, "team") then commF("SetTeam", "Pirates") end
        haki()
        for _, name in ipairs(ORDER) do
            if CFG["K_" .. name] and os.clock() >= (blocked[name] or 0) then
                local ok, took = pcall(steps[name])
                if not ok then
                    lastError, blocked[name] = tostring(took), os.clock() + 60
                elseif took then
                    if current ~= name then current, since[name] = name, os.clock() end
                    if os.clock() - since[name] > (LIMIT[name] or 420) then blocked[name] = os.clock() + 600 end -- nunca trava num passo
                    return true
                end
            end
        end
        current = nil
        return false
    end
end

-- ===================== códigos e auto bounty =====================
local CODES = "EASTEREXP BANEXPLOIT NOMOREHACKS WildDares BossBuild GetPranked EARN_FRUITS Sub2UncleKizaru FIGHT4FRUIT kittgaming TRIPLEABUSE Sub2CaptainMaui Sub2Fer999 Enyu_is_Pro Magicbus JCWK Starcodeheo Bluxxy SUB2GAMERROBOT_EXP1 Sub2NoobMaster123 Sub2Daigrock Axiore TantaiGaming StrawHatMaine Sub2OfficialNoobie TheGreatAce SEATROLLIN 24NOADMIN ADMIN_TROLL NEWTROLL SECRET_ADMIN staffbattle NOEXPLOIT NOOB2ADMIN CODESLIDE fruitconcepts"
local redeeming = false
local function redeem()
    local r = remote("Redeem")
    if redeeming or not r then return end
    redeeming = true
    task.spawn(function()
        for code in CODES:gmatch("%S+") do
            if not alive then break end
            pcall(r.InvokeServer, r, code)
            task.wait(0.4)
        end
        redeeming = false
    end)
end

local prey, preyAt, preyHp, skipped = nil, 0, 0, setmetatable({}, {__mode = "k"})
local function pickPrey()
    local r, mine, best, bd = root(), data("Level") or 0, nil, nil
    for _, p in ipairs(Players:GetPlayers()) do
        local c = p.Character
        local h = c and c:FindFirstChildOfClass("Humanoid")
        local hr = c and c:FindFirstChild("HumanoidRootPart")
        local d = p:FindFirstChild("Data")
        local lv = d and d:FindFirstChild("Level")
        local mate = LP.Team and p.Team == LP.Team and LP.Team.Name ~= "Pirates"
        if p ~= LP and h and hr and h.Health > 0 and not mate and not skipped[p] and not p:GetAttribute("PvpDisabled")
            and lv and math.abs(lv.Value - mine) <= CFG.BountyRange then
            local dist = (hr.Position - r.Position).Magnitude
            if not bd or dist < bd then best, bd = p, dist end
        end
    end
    return best
end
hunting = function()
    local r = root()
    if not acted or os.clock() - acted > 20 then acted = os.clock() commF("EnablePvp") end
    local c = prey and prey.Character
    local h = c and c:FindFirstChildOfClass("Humanoid")
    local hr = c and c:FindFirstChild("HumanoidRootPart")
    if not (h and hr and h.Health > 0 and prey.Parent) then
        prey = pickPrey()
        preyAt, preyHp = os.clock(), math.huge
        if not prey then goal, status = nil, "Bounty: -" end
        return
    end
    if h.Health < preyHp then preyHp, preyAt = h.Health, os.clock()
    elseif os.clock() - preyAt > 25 then skipped[prey], prey = true, nil return end -- zona segura ou sem dano
    goal, status = hr.Position + Vector3.new(0, CFG.Height, 0), "Bounty: " .. prey.Name
    if (r.Position - hr.Position).Magnitude <= CFG.Reach then attack(c, hr, {}) end
end

-- voo suave até o objetivo + noclip
local noclipped = {}
local function setNoclip(want)
    if want then
        for _, p in ipairs(char() and char():GetDescendants() or {}) do
            if p:IsA("BasePart") and p.CanCollide then noclipped[p] = true p.CanCollide = false end
        end
    elseif next(noclipped) then
        for p in pairs(noclipped) do if p.Parent then p.CanCollide = true end end
        noclipped = {}
    end
end
on(RS.Stepped, function() setNoclip(CFG.Noclip or goal ~= nil) end)
local walk = setmetatable({}, {__mode = "k"})
local jumpSaved = setmetatable({}, {__mode = "k"})
local platform, waterY
local function waterSurface(r)
    local map = WS:FindFirstChild("Map")
    local plane = map and map:FindFirstChild("WaterBase-Plane")
    if plane then return plane.Position.Y + plane.Size.Y / 2 end
    return r.Position.Y - 3.5 -- sem a peça de água: mantém a altura em que você ligou
end
local function updateWater(r)
    if not CFG.Water or goal then
        if platform then platform:Destroy() platform, waterY = nil, nil end
        return
    end
    if not platform then
        platform = Instance.new("Part")
        platform.Size, platform.Anchored, platform.Transparency = Vector3.new(14, 1, 14), true, 1
        platform.Parent = WS.CurrentCamera
        waterY = waterSurface(r)
    end
    -- só existe quando você está acima da superfície
    local above = r.Position.Y > waterY
    platform.CanCollide = above
    platform.CFrame = CFrame.new(r.Position.X, waterY - 0.5, r.Position.Z)
end
local ENTRANCES = { -- {aonde chega, portal}
    [1] = {{Vector3.new(61163.85, 11.68, 1819.78), Vector3.new(4050.31, -1.69, -1814.12)},
        {Vector3.new(3864.85, 6.68, -1926.78), Vector3.new(61170.05, -2, 1952.83)},
        {Vector3.new(-4166.61, 1093.7, -347.16), Vector3.new(-6020.28, 5469.16, 2209.78)}},
    [3] = {{Vector3.new(-5027.03, 316.55, -3206.70), Vector3.new(5650.95, 1017.27, -350.38)},
        {Vector3.new(5650.95, 1017.27, -350.38), Vector3.new(-5027.03, 316.55, -3206.70)},
        {Vector3.new(-12463.60, 378.33, -7566.08), Vector3.new(-5060.41, 316.55, -3193.22)},
        {Vector3.new(-5060.41, 318.50, -3193.22), Vector3.new(-12463.60, 376.37, -7566.08)}},
}
local entranceAt, stuck, slowUntil = -999, {d = math.huge, t = 0}, 0
local function route(dest, from)
    local straight, best, cost = (dest - from).Magnitude, nil, math.huge
    if straight < 1500 then return dest end
    for _, e in ipairs(ENTRANCES[sea() or 0] or {}) do
        local c = (dest - e[1]).Magnitude + (from - e[2]).Magnitude
        if c + 300 < straight and c < cost then best, cost = e, c end
    end
    if not best then return dest end
    if (from - best[2]).Magnitude < 20 and os.clock() - entranceAt > 3 then
        entranceAt = os.clock()
        task.spawn(commF, "requestEntrance", best[1])
    end
    return best[2]
end
on(RS.Heartbeat, function(dt)
    local r, h = root(), hum()
    if not (r and h) then return end
    if goal then
        local dest = route(goal, r.Position)
        local d = dest - r.Position
        local now = os.clock()
        if d.Magnitude < stuck.d - 20 or d.Magnitude < 150 or d.Magnitude > stuck.d + 500 then stuck.d, stuck.t = d.Magnitude, now
        elseif now - stuck.t > 6 then slowUntil, stuck.d, stuck.t = now + 15, d.Magnitude, now end -- o servidor está puxando de volta
        local speed = CFG.FlySpeed * (now < slowUntil and 0.5 or 1)
        local step = d.Magnitude <= 150 and d.Magnitude or speed * dt
        local pos = d.Magnitude > 0.05 and r.Position + d.Unit * step or dest
        r.CFrame = r.CFrame.Rotation + pos
        r.AssemblyLinearVelocity = Vector3.zero
    end
    if CFG.SpeedOn then walk[h] = walk[h] or h.WalkSpeed h.WalkSpeed = CFG.WalkSpeed
    elseif walk[h] then h.WalkSpeed = walk[h] walk[h] = nil end
    if CFG.JumpOn then
        jumpSaved[h] = jumpSaved[h] or {h.UseJumpPower, h.JumpPower}
        h.UseJumpPower, h.JumpPower = true, CFG.JumpPower
    elseif jumpSaved[h] then h.UseJumpPower, h.JumpPower = jumpSaved[h][1], jumpSaved[h][2] jumpSaved[h] = nil end
    if CFG.Fly and not goal then -- voo: analógico anda; a câmera decide subir ou descer
        local look, move = WS.CurrentCamera.CFrame.LookVector, h.MoveDirection
        local y = move.Magnitude > 0 and look.Y * CFG.FlySpeed * 0.5 or 0
        r.AssemblyLinearVelocity = move * CFG.FlySpeed * 0.4 + Vector3.new(0, y, 0)
    end
    updateWater(r)
end)
local Lighting = game:GetService("Lighting")
local lightOrig
local function applyBright()
    if CFG.Bright then
        lightOrig = lightOrig or {Lighting.Brightness, Lighting.ClockTime, Lighting.GlobalShadows}
        Lighting.Brightness, Lighting.ClockTime, Lighting.GlobalShadows = 3, 14, false
    elseif lightOrig then
        Lighting.Brightness, Lighting.ClockTime, Lighting.GlobalShadows = lightOrig[1], lightOrig[2], lightOrig[3]
        lightOrig = nil
    end
end

-- ===================== stats, proteção, ESP =====================
local STATS = {{"Melee", "Melee"}, {"Defense", "Defense"}, {"Sword", "Sword"}, {"Gun", "Gun"}, {"Fruit", "Demon Fruit"}}
local statCursor = 0
local function autoStats()
    local pts = data("Points")
    if not pts or pts <= 0 then return end
    for _ = 1, #STATS do
        statCursor = statCursor % #STATS + 1
        local s = STATS[statCursor]
        if CFG[s[1]] then
            commF("AddPoint", s[2], math.min(pts, CFG.StatStep))
            -- as fontes divergem no nome da fruta: se não gastou ponto, tenta o outro
            if s[1] == "Fruit" and data("Points") == pts then commF("AddPoint", "Blox Fruit", math.min(pts, CFG.StatStep)) end
            return
        end
    end
end

local function hop()
    local ok, body = pcall(game.HttpGet, game, "https://games.roblox.com/v1/games/" .. game.PlaceId .. "/servers/Public?sortOrder=Asc&limit=100")
    local list = ok and Http:JSONDecode(body).data or {}
    for _, s in ipairs(list) do
        if s.id ~= game.JobId and s.playing < s.maxPlayers then return TS:TeleportToPlaceInstance(game.PlaceId, s.id, LP) end
    end
    note("Hop", T("Nenhum servidor encontrado.", "No server found."))
end
local function staffCheck(p)
    if not CFG.Staff or p == LP or game.CreatorType ~= Enum.CreatorType.Group then return end
    task.spawn(function()
        local ok, rank = pcall(p.GetRankInGroup, p, game.CreatorId)
        if ok and rank >= 100 and alive then
            note("STAFF", p.Name)
            if CFG.StaffHop then CFG.Mode = "off" hop() end
        end
    end)
end
on(Players.PlayerAdded, staffCheck)
for _, p in ipairs(Players:GetPlayers()) do staffCheck(p) end
on(LP.Idled, function()
    if CFG.AntiAFK then VU:CaptureController() VU:ClickButton2(Vector2.new()) end
end)
on(UIS.JumpRequest, function()
    local h = hum()
    if CFG.InfJump and h then h:ChangeState(Enum.HumanoidStateType.Jumping) end
end)

local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn = Http:GenerateGUID(false), false
gui.Parent = (gethui and gethui()) or game:GetService("CoreGui")
local hud = Instance.new("TextLabel")
hud.Position, hud.Size, hud.AutomaticSize = UDim2.new(0, 64, 0.18, 0), UDim2.fromOffset(180, 0), Enum.AutomaticSize.Y
hud.BackgroundColor3, hud.BackgroundTransparency = Color3.fromRGB(14, 10, 26), 0.15
hud.TextColor3, hud.Font, hud.TextSize = Color3.fromRGB(245, 242, 255), Enum.Font.GothamMedium, 11
hud.TextWrapped = true
hud.TextXAlignment, hud.Active, hud.Draggable, hud.Parent = Enum.TextXAlignment.Left, true, true, gui
Instance.new("UICorner", hud)
local pad = Instance.new("UIPadding", hud)
pad.PaddingLeft, pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 8), UDim.new(0, 8), UDim.new(0, 8)

local function gain(name, start)
    local v = data(name)
    if not v then return "?" end
    return start and string.format("%d (+%d)", v, v - start) or tostring(v)
end
local collapsed, pressAt = false, 0
on(hud.InputBegan, function(i) if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then pressAt = os.clock() end end)
on(hud.InputEnded, function(i)
    if (i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1)
        and os.clock() - pressAt < 0.25 then collapsed = not collapsed end
end)
local v4stage
task.spawn(function()
    while alive do
        local ok, a, b = pcall(commF, "RaceV4Progress", "Check")
        v4stage = ok and type(b) == "number" and b or nil
        task.wait(30)
    end
end)
local function drawHud()
    local t = math.floor(os.clock() - stat.t)
    stat.level, stat.beli = stat.level or data("Level"), stat.beli or data("Beli")
    local perHour = stat.beli and data("Beli") and math.floor((data("Beli") - stat.beli) / math.max(t, 60) * 3600) or 0
    hud.Visible = CFG.HUD
    if collapsed then hud.Text = "KOVAK ▸ " .. tostring(status) return end
    hud.Text = table.concat({
        "KOVAK • Blox Fruits",
        T("Agora: ", "Now: ") .. tostring(status),
        string.format(T("Tempo: ", "Time: ") .. "%02d:%02d:%02d", t // 3600, t // 60 % 60, t % 60),
        "Level: " .. gain("Level", stat.level),
        "Beli: " .. gain("Beli", stat.beli),
        "Beli/h: " .. perHour,
        "Fragments: " .. gain("Fragments"),
        T("Abates do farm: ", "Farm kills: ") .. stat.kills,
        T("Missões: ", "Quests: ") .. questSource,
        T("Raça: ", "Race: ") .. tostring(data("Race") or "?") .. (v4stage and (" • V4: " .. v4stage) or ""),
        lastError and (T("Último erro: ", "Last error: ") .. lastError:sub(-60)) or "",
        "Fast attack: " .. (not CFG.Fast and "off" or not hookmetamethod and T("executor sem suporte", "executor unsupported")
            or fastReady() and "ON"
            or T("capturando (se demorar, toque em atacar)", "capturing (tap attack if slow)")),
    }, "\n")
end

local marks, fruitSeen = {}, setmetatable({}, {__mode = "k"})
local function esp()
    local want, r = {}, root()
    local function add(obj, part, text, color)
        if obj and part then
            local d = r and math.floor((part.Position - r.Position).Magnitude) or 0
            want[obj] = {part = part, text = text .. " [" .. d .. "m]", color = color}
        end
    end
    if CFG.ESPPlayers then
        for _, p in ipairs(Players:GetPlayers()) do
            local c = p ~= LP and p.Character
            local h = c and c:FindFirstChildOfClass("Humanoid")
            if h then add(c, c:FindFirstChild("HumanoidRootPart"), p.Name .. " " .. math.floor(h.Health) .. "hp", Color3.fromRGB(255, 90, 90)) end
        end
    end
    for _, f in ipairs(fruits()) do
        if not fruitSeen[f.obj] then fruitSeen[f.obj] = true note(T("Fruta no mapa!", "Fruit spawned!"), f.obj.Name) end
        if CFG.ESPFruit then add(f.obj, f.part, f.obj.Name, Color3.fromRGB(255, 215, 0)) end
    end
    if CFG.ESPMobs then
        for _, m in ipairs(enemies()) do
            local h, mr = mobInfo(m)
            if h then add(m, mr, m.Name, Color3.fromRGB(180, 120, 255)) end
        end
    end
    if CFG.ESPChests then
        nextChest()
        for _, p in ipairs(chestList) do if p.Parent then add(p, p, T("Baú", "Chest"), Color3.fromRGB(80, 220, 140)) end end
    end
    for obj, m in pairs(marks) do if not want[obj] then m.gui:Destroy() marks[obj] = nil end end
    for obj, w in pairs(want) do
        local m = marks[obj]
        if not m then
            local b = Instance.new("BillboardGui")
            b.Size, b.AlwaysOnTop = UDim2.fromOffset(160, 22), true
            local l = Instance.new("TextLabel")
            l.Size, l.BackgroundTransparency, l.TextStrokeTransparency = UDim2.fromScale(1, 1), 1, 0
            l.Font, l.TextSize, l.Parent = Enum.Font.GothamBold, 12, b
            b.Parent = gui
            m = {gui = b, label = l}
            marks[obj] = m
        end
        m.gui.Adornee, m.label.Text, m.label.TextColor3 = w.part, w.text, w.color
    end
end

task.spawn(function()
    while alive do
        local ok, err = pcall(think)
        if not ok then lastError = tostring(err) warn("[BF]", err) end
        task.wait(0.05)
    end
end)
local lightSaved = {}
local function applyLight()
    if CFG.Light then
        for _, d in ipairs(WS:GetDescendants()) do
            if (d:IsA("ParticleEmitter") or d:IsA("Trail")) and d.Enabled then lightSaved[d] = true d.Enabled = false end
        end
    elseif next(lightSaved) then
        for d in pairs(lightSaved) do if d.Parent then d.Enabled = true end end
        lightSaved = {}
    end
end
task.spawn(function()
    while alive do
        pcall(applyLight)
        if CFG.AutoRoll and os.clock() - lastRoll > CFG.RollMinutes * 60 then
            lastRoll = os.clock() -- o servidor é quem controla o tempo de espera do giro
            commF("Cousin", "Buy")
        end
        task.wait(3)
    end
end)
task.spawn(function()
    while alive do
        pcall(drawHud)
        pcall(esp)
        if CFG.AutoStats then pcall(autoStats) end
        if CFG.Store then pcall(storeFruits) end
        task.wait(0.5)
    end
end)

-- ===================== UI (PT / EN) =====================
local Window, destroy

local opener = Instance.new("TextButton")
opener.Size, opener.Position = UDim2.fromOffset(46, 46), UDim2.new(0, 10, 0.18, 0)
opener.BackgroundColor3, opener.TextColor3 = Color3.fromRGB(139, 92, 246), Color3.new(1, 1, 1)
opener.Font, opener.TextSize, opener.Text = Enum.Font.GothamBlack, 20, "K"
opener.Active, opener.Draggable, opener.Parent = true, true, gui
Instance.new("UICorner", opener).CornerRadius = UDim.new(1, 0)
on(opener.Activated, function() if Window then pcall(function() Window:Toggle() end) end end)
local function buildUI()
    local vp = WS.CurrentCamera.ViewportSize
    local size = UDim2.fromOffset(math.clamp(vp.X - 120, 420, 580), math.clamp(vp.Y - 70, 270, 440))
    Window = WindUI:CreateWindow({Title = "Kovak HUB", Icon = "crown", Author = "Blox Fruits",
        Folder = "KovakBF", Size = size, MinSize = Vector2.new(420, 270), SideBarWidth = 150})
    pcall(function() Window:SetToggleKey(Enum.KeyCode.RightShift) end)
    local function tab(pt, en, icon) return Window:Tab({Title = T(pt, en), Icon = icon}) end
    local function toggle(s, pt, en, key)
        s:Toggle({Title = T(pt, en), Value = CFG[key], Callback = function(v) CFG[key] = v save() end})
    end
    local function slider(s, pt, en, key, min, max, step)
        s:Slider({Title = T(pt, en), Step = step, Value = {Min = min, Max = max, Default = CFG[key]},
            Callback = function(v) CFG[key] = tonumber(v) or CFG[key] save() end})
    end
    local function button(s, pt, en, fn) s:Button({Title = T(pt, en), Callback = fn}) end

    local farm = tab("Farm", "Farm", "swords")
    local names = {T("Desligado", "Off"), T("Inimigo mais perto", "Nearest enemy"), T("Inimigo escolhido", "Chosen enemy"), T("Por level (ilha em ilha)", "By level (island to island)"), "Kaitun"}
    local keys = {"off", "near", "mob", "quest", "kaitun"}
    farm:Dropdown({Title = "Auto Farm", Values = names, Value = names[table.find(keys, CFG.Mode) or 1], Callback = function(v)
        CFG.Mode, target = keys[table.find(names, v) or 1], nil
        if CFG.Mode == "kaitun" then CFG.AutoStats, CFG.Melee, CFG.Defense, CFG.Store = true, true, true, true end
        save()
    end})
    local mobs = farm:Dropdown({Title = T("Inimigo / Boss", "Enemy / Boss"), Values = mobNames(), Value = CFG.Mob ~= "" and CFG.Mob or nil,
        Callback = function(v) CFG.Mob, target = v or "", nil save() end})
    button(farm, "Atualizar lista de inimigos", "Refresh enemy list", function() mobs:Refresh(mobNames()) end)
    farm:Dropdown({Title = T("Arma", "Weapon"), Values = {"Melee", "Sword", "Blox Fruit", "Gun"}, Value = CFG.Weapon,
        Callback = function(v) CFG.Weapon = v save() end})
    toggle(farm, "Fast attack", "Fast attack", "Fast")
    toggle(farm, "Acertar vários (experimental)", "Hit several (experimental)", "Multi")
    slider(farm, "Intervalo de ataque", "Attack interval", "FastGap", 0.08, 0.6, 0.01)
    toggle(farm, "Juntar inimigos e matar todos", "Gather enemies and kill together", "Gather")
    slider(farm, "Quantos juntar", "How many to gather", "GatherMax", 2, 8, 1)
    slider(farm, "Raio para juntar", "Gather radius", "GatherRange", 100, 350, 25)
    slider(farm, "Altura com fast attack", "Height with fast attack", "Height", 5, 35, 1)
    slider(farm, "Altura ao capturar", "Height while capturing", "LowHeight", 3, 12, 1)
    slider(farm, "Alcance do ataque", "Attack reach", "Reach", 10, 40, 1)
    slider(farm, "Velocidade do voo", "Flight speed", "FlySpeed", 100, 400, 10)
    slider(farm, "Recuar com vida abaixo de %", "Retreat below HP %", "Retreat", 0, 80, 5)

    local kai = tab("Kaitun", "Kaitun", "rocket")
    kai:Toggle({Title = T("LIGAR KAITUN", "START KAITUN"), Value = CFG.Mode == "kaitun", Callback = function(v)
        if v then CFG.Mode, CFG.AutoStats, CFG.Melee, CFG.Defense, CFG.Store = "kaitun", true, true, true, true
        elseif CFG.Mode == "kaitun" then CFG.Mode = "off" end
        target = nil save()
    end})
    toggle(kai, "Estilos de luta", "Fighting styles", "K_styles")
    toggle(kai, "Saber", "Saber", "K_saber")
    toggle(kai, "Ir para o Sea 2", "Unlock Sea 2", "K_sea2")
    toggle(kai, "Missão do Bartilo", "Bartilo quest", "K_bartilo")
    toggle(kai, "Ir para o Sea 3", "Unlock Sea 3", "K_sea3")
    toggle(kai, "Entregar fruta de 1M+ ao Trevor (gasta a fruta)", "Give a 1M+ fruit to Trevor (spends it)", "GiveFruit")
    toggle(kai, "Chaves (Library / Hidden)", "Keys (Library / Hidden)", "K_keys")
    toggle(kai, "Yama (Elite Hunter)", "Yama (Elite Hunter)", "K_yama")
    toggle(kai, "Tushita", "Tushita", "K_tushita")
    toggle(kai, "Cursed Dual Katana (com chefe final)", "Cursed Dual Katana (with final boss)", "K_cdk")
    toggle(kai, "Materiais do Godhuman", "Godhuman materials", "K_materials")
    toggle(kai, "Soul Guitar", "Soul Guitar", "K_guitar")
    toggle(kai, "Ectoplasma do Soul Guitar", "Soul Guitar ectoplasm", "K_ecto")
    toggle(kai, "Raids (fragmentos)", "Raids (fragments)", "K_raid")
    slider(kai, "Parar raid com fragmentos", "Stop raiding at fragments", "FragTarget", 1000, 30000, 1000)
    kai:Dropdown({Title = T("Chip da raid", "Raid chip"), Values = {"Flame", "Ice", "Sand", "Dark", "Light", "Magma", "Quake", "Buddha", "Spider", "Phoenix", "Rumble", "Dough"},
        Value = CFG.Chip, Callback = function(v) CFG.Chip = v save() end})
    toggle(kai, "Despertar fruta depois da raid (gasta fragmentos)", "Awaken after raid (spends fragments)", "Awaken")
    toggle(kai, "Race V2", "Race V2", "K_racev2")
    toggle(kai, "Race V3 (Human, Mink, Fishman)", "Race V3 (Human, Mink, Fishman)", "K_racev3")
    toggle(kai, "Race V4: fazer a prova no templo", "Race V4: finish the temple trial", "K_racev4")
    button(kai, "V4: treinar no Ancient One", "V4: train at Ancient One", function() commF("UpgradeRace", "Buy") end)
    button(kai, "V4: ir para o templo", "V4: go to temple", function() commF("RaceV4Progress", "Begin") commF("RaceV4Progress", "Teleport") end)
    toggle(kai, "Eventos de mar", "Sea events", "K_sea")
    toggle(kai, "Krampus (Natal)", "Krampus (Christmas)", "K_event")
    toggle(kai, "Resgatar códigos ao ligar", "Redeem codes on start", "Codes")

    local pvp = tab("Bounty", "Bounty", "skull")
    pvp:Toggle({Title = "Auto Bounty", Value = CFG.Bounty, Callback = function(v)
        CFG.Bounty, goal = v, nil
        if v then CFG.Mode = "off" end
        save()
    end})
    slider(pvp, "Diferença máxima de level", "Max level difference", "BountyRange", 50, 1500, 50)

    local quest = tab("Missões", "Quests", "scroll")
    local qlist = {"auto"}
    for _, q in ipairs(quests) do qlist[#qlist + 1] = q.id .. "#" .. q.tier end
    quest:Dropdown({Title = T("Missão (auto = pelo level)", "Quest (auto = by level)"), Values = qlist, Value = CFG.Quest,
        Callback = function(v) CFG.Quest, target = v, nil save() end})
    toggle(quest, "Incluir missões de boss", "Include boss quests", "Boss")
    button(quest, "Reler missões do jogo", "Reload quests from game", function() loadQuests() note("Quests", #quests .. " - " .. questSource) end)

    local ev = tab("Evento", "Event", "gift")
    ev:Paragraph({Title = T("Natal 2026", "Christmas 2026"), Desc = T(
        "Update 31: 24/12 às 11:00 (Brasília). Fruta grátis de hora em hora em 25/12 na árvore da ilha de Natal. Vá até a árvore e salve o ponto.",
        "Update 31: Dec 24 14:00 UTC. Free fruit every hour on Dec 25 at the Christmas Island tree. Stand by the tree and save the spot.")})
    button(ev, "Salvar ponto do evento aqui", "Save event spot here", function()
        local r = root()
        if r then CFG.EventSpot = {r.Position.X, r.Position.Y, r.Position.Z, game.PlaceId} save() note("OK", T("Ponto salvo.", "Spot saved.")) end
    end)
    toggle(ev, "Ir ao evento (com Auto Farm desligado ou ligado)", "Go to event (overrides farm)", "Event")
    ev:Input({Title = T("Nome do objeto de presente (palpite)", "Present object name (a guess)"), Placeholder = CFG.EventName,
        Callback = function(v) CFG.EventName = tostring(v or "") save() end})

    local combat = tab("Combate", "Combat", "zap")
    for _, k in ipairs({"Z", "X", "C", "V", "F"}) do toggle(combat, "Auto skill " .. k, "Auto skill " .. k, k) end
    slider(combat, "Intervalo das skills", "Skill interval", "SkillGap", 0.3, 10, 0.1)
    toggle(combat, "Auto Haki (Buso) ao nascer", "Auto Buso Haki on spawn", "Buso")
    combat:Toggle({Title = "Ken Haki", Value = CFG.Ken, Callback = function(v)
        CFG.Ken = v
        local r = remote("CommE")
        if r then r:FireServer("Ken", v) end
    end})

    local st = tab("Status", "Stats", "chart-bar")
    toggle(st, "Distribuir status sozinho", "Auto assign stats", "AutoStats")
    for _, s in ipairs(STATS) do toggle(st, s[2], s[2], s[1]) end
    slider(st, "Pontos por vez", "Points per step", "StatStep", 1, 100, 1)

    local item = tab("Frutas e Baús", "Fruits & Chests", "apple")
    toggle(item, "ESP e aviso de fruta", "Fruit ESP and alert", "ESPFruit")
    toggle(item, "Voar até frutas no mapa", "Fly to spawned fruits", "Collect")
    toggle(item, "Guardar fruta sozinho", "Auto store fruit", "Store")
    toggle(item, "Farm de baús (com Auto Farm desligado)", "Chest farm (with Auto Farm off)", "Chests")
    toggle(item, "Girar fruta sozinho (gasta Beli)", "Auto roll fruit (costs Beli)", "AutoRoll")
    slider(item, "Tentar girar a cada (min)", "Try rolling every (min)", "RollMinutes", 5, 120, 5)
    button(item, "Girar fruta (gasta Beli)", "Roll fruit (costs Beli)", function() commF("Cousin", "Buy") end)

    local tp = tab("Teleporte", "Teleport", "map")
    local pname, pick = "", nil
    local function pointNames()
        local o = {}
        for n, p in pairs(CFG.Points) do if p[4] == game.PlaceId then o[#o + 1] = n end end
        table.sort(o)
        return o
    end
    local function fly(v) -- voa e solta ao chegar
        if CFG.Mode ~= "off" then return note("TP", T("Desligue o farm primeiro.", "Turn farm off first.")) end
        task.spawn(function()
            local t0 = os.clock()
            travel = v
            while alive and travel == v and root() and (root().Position - v).Magnitude > 4 and os.clock() - t0 < 120 do task.wait(0.1) end
            if travel == v then travel = nil end
        end)
    end
    local areas, seen = {}, {}
    for _, p in ipairs(spawnParts()) do
        local n = cleanName(p.Name)
        if p:IsA("BasePart") and not seen[n] then seen[n] = true areas[#areas + 1] = n end
    end
    table.sort(areas)
    tp:Dropdown({Title = T("Voar até área de inimigo (ilhas)", "Fly to enemy area (islands)"), Values = areas, Callback = function(v)
        local pos = spawnPos(v)
        if pos then fly(pos + Vector3.new(0, 30, 0)) end
    end})
    tp:Input({Title = T("Nome do ponto", "Point name"), Callback = function(v) pname = v end})
    local dd = tp:Dropdown({Title = T("Pontos salvos", "Saved points"), Values = pointNames(), Callback = function(v) pick = v end})
    button(tp, "Salvar onde estou", "Save current spot", function()
        local r = root()
        if r and pname ~= "" then CFG.Points[pname] = {r.Position.X, r.Position.Y, r.Position.Z, game.PlaceId} save() dd:Refresh(pointNames()) end
    end)
    button(tp, "Voar até o ponto", "Fly to point", function()
        local p = pick and CFG.Points[pick]
        if p then fly(Vector3.new(p[1], p[2], p[3])) end
    end)
    local players = {}
    for _, p in ipairs(Players:GetPlayers()) do if p ~= LP then players[#players + 1] = p.Name end end
    tp:Dropdown({Title = T("Voar até jogador", "Fly to player"), Values = players, Callback = function(v)
        local p = Players:FindFirstChild(v)
        local r = p and p.Character and p.Character:FindFirstChild("HumanoidRootPart")
        if r then fly(r.Position) end
    end})

    local misc = tab("Extras", "Misc", "settings")
    misc:Dropdown({Title = "Idioma / Language", Values = {"Português", "English"}, Value = CFG.Lang == "en" and "English" or "Português",
        Callback = function(v)
            local lang = v == "English" and "en" or "pt"
            if lang == CFG.Lang then return end
            CFG.Lang = lang save()
            task.defer(function()
                pcall(function() Window:Destroy() end)
                local fresh = loadUI()
                if fresh then WindUI = fresh else WindUI.Window = nil end
                buildUI()
            end)
        end})
    toggle(misc, "Modo leve (desliga partículas)", "Light mode (no particles)", "Light")
    toggle(misc, "Velocidade", "Walk speed", "SpeedOn")
    slider(misc, "Valor da velocidade", "Speed value", "WalkSpeed", 16, 200, 2)
    toggle(misc, "Força do pulo", "Jump power", "JumpOn")
    slider(misc, "Valor do pulo", "Jump value", "JumpPower", 50, 300, 10)
    toggle(misc, "Pulo infinito", "Infinite jump", "InfJump")
    toggle(misc, "Andar sobre a água", "Walk on water", "Water")
    toggle(misc, "Voar (analógico + câmera)", "Fly (stick + camera)", "Fly")
    misc:Toggle({Title = T("Tudo claro (fullbright)", "Fullbright"), Value = CFG.Bright, Callback = function(v) CFG.Bright = v save() applyBright() end})
    toggle(misc, "Noclip", "Noclip", "Noclip")
    toggle(misc, "ESP de jogadores", "Player ESP", "ESPPlayers")
    toggle(misc, "ESP de inimigos", "Enemy ESP", "ESPMobs")
    toggle(misc, "ESP de baús", "Chest ESP", "ESPChests")
    toggle(misc, "Painel na tela", "On-screen panel", "HUD")
    toggle(misc, "Anti-AFK", "Anti-AFK", "AntiAFK")
    misc:Toggle({Title = T("Anti-Kick (só kick do cliente)", "Anti-Kick (client kicks only)"), Value = CFG.AntiKick,
        Callback = function(v) CFG.AntiKick, shared.BF_AntiKick = v, v save() end})
    toggle(misc, "Alerta de staff", "Staff alert", "Staff")
    toggle(misc, "Trocar de servidor se entrar staff", "Server hop on staff", "StaffHop")
    button(misc, "Resgatar códigos", "Redeem codes", redeem)
    button(misc, "Trocar de servidor", "Server hop", hop)
    button(misc, "Reentrar", "Rejoin", function() TS:TeleportToPlaceInstance(game.PlaceId, game.JobId, LP) end)
    button(misc, "Fechar o hub", "Close hub", function() destroy() end)
end

destroy = function()
    if not alive then return end
    alive, goal = false, nil
    CFG.Mode, CFG.SpeedOn, shared.BF_AntiKick, shared.BF_OnCall = "off", false, false, nil
    for _, c in ipairs(conns) do c:Disconnect() end
    setNoclip(false)
    releaseMobs()
    CFG.Light, CFG.Bright, CFG.Water, CFG.Fly = false, false, false, false
    pcall(applyLight)
    pcall(applyBright)
    if platform then platform:Destroy() platform = nil end
    local h = hum()
    if h and walk[h] then h.WalkSpeed = walk[h] end
    if h and jumpSaved[h] then h.UseJumpPower, h.JumpPower = jumpSaved[h][1], jumpSaved[h][2] end
    gui:Destroy()
    pcall(function() Window:Destroy() end)
end
shared.BFHub = destroy
if LP.OnTeleport and queue_on_teleport then
    local queued = false
    on(LP.OnTeleport, function()
        if queued or CFG.Mode ~= "kaitun" then return end
        queued = true
        save()
        queue_on_teleport('task.wait(5) if isfile and isfile("blox_fruits_hub.lua") then loadstring(readfile("blox_fruits_hub.lua"))() end')
    end)
end

buildUI()
pcall(applyBright)
if CFG.Codes then redeem() end
CFG.Bounty = false
if game.GameId ~= 994732206 then
    note(T("Atenção", "Warning"), T("Este jogo não parece ser o Blox Fruits.", "This does not look like Blox Fruits."))
end
