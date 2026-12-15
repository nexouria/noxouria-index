--// NOXOURIA INDEX LARP (v8)
--// Verified POST/PUT Multiplayer Sync + StreamingEnabled Auto-Reattach + R6/R15 Body Split + Multi-Sort

if _G.NoxouriaIndexCleanup then pcall(_G.NoxouriaIndexCleanup) end
if _G.NexouriaCatalogCleanup then pcall(_G.NexouriaCatalogCleanup) end

local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local MarketplaceService = game:GetService("MarketplaceService")
local AssetService = game:GetService("AssetService")
local UserInputService = game:GetService("UserInputService")
local CoreGui = game:GetService("CoreGui")
local AvatarEditorService = pcall(function() return game:GetService("AvatarEditorService") end) and game:GetService("AvatarEditorService") or nil

local LocalPlayer = Players.LocalPlayer
local ScriptUnloaded = false
local Connections = {}

local function Bind(signal, fn)
    local conn = signal:Connect(function(...)
        if ScriptUnloaded then return end
        fn(...)
    end)
    table.insert(Connections, conn)
    return conn
end

local function FormatNumber(n)
    n = math.floor(tonumber(n) or 0)
    local str = tostring(n)
    local k
    while true do
        str, k = string.gsub(str, "^(-?%d+)(%d%d%d)", "%1,%2")
        if k == 0 then break end
    end
    return str
end

local function FormatCompactRobux(n)
    n = math.floor(tonumber(n) or 0)
    if n <= 0 then return "FREE" end
    if n >= 1000000 then
        return string.format("R$ %.1fM", n / 1000000):gsub("%.0M", "M")
    elseif n >= 1000 then
        return string.format("R$ %.1fK", n / 1000):gsub("%.0K", "K")
    end
    return "R$ " .. tostring(n)
end

--// ==========================================
--// HTTP & ROBLOX CATALOG API HELPERS (ALL EXECUTORS)
--// ==========================================
local genv = (pcall(function() return getgenv() end) and getgenv()) or _G

local HttpRequestFn = (type(request) == "function" and request)
    or (type(http_request) == "function" and http_request)
    or (type(genv.request) == "function" and genv.request)
    or (type(genv.http_request) == "function" and genv.http_request)
    or (type(syn) == "table" and type(syn.request) == "function" and syn.request)
    or (type(genv.syn) == "table" and type(genv.syn.request) == "function" and genv.syn.request)
    or (type(http) == "table" and type(http.request) == "function" and http.request)
    or (type(genv.http) == "table" and type(genv.http.request) == "function" and genv.http.request)
    or (type(fluxus) == "table" and type(fluxus.request) == "function" and fluxus.request)
    or (type(genv.fluxus) == "table" and type(genv.fluxus.request) == "function" and genv.fluxus.request)
    or nil

local function UrlEncode(str)
    str = tostring(str or "")
    str = string.gsub(str, "\n", "\r\n")
    str = string.gsub(str, "([^%w _%%%-%.~])", function(c)
        return string.format("%%%02X", string.byte(c))
    end)
    str = string.gsub(str, " ", "%%20")
    return str
end

local function HttpRequestRaw(options)
    if HttpRequestFn then
        local ok, res = pcall(function()
            return HttpRequestFn(options)
        end)
        if ok and type(res) == "table" then
            local code = tonumber(res.StatusCode)
            if (code and code >= 200 and code < 300) or (not code and res.Success == true) then
                return res.Body or "", true
            end
        end
    end
    if (not options.Method or options.Method == "GET") then
        local ok2, body = pcall(function()
            return game:HttpGet(options.Url, true)
        end)
        if ok2 and type(body) == "string" then
            return body, true
        end
    end
    return nil, false
end

local function FetchJsonFromUrl(url)
    local body = HttpRequestRaw({
        Url = url,
        Method = "GET",
        Headers = {
            ["Accept"] = "application/json",
            ["User-Agent"] = "Roblox/WinInet"
        }
    })
    if not body or body == "" then
        local proxyUrl = string.gsub(url, "https://catalog%.roblox%.com", "https://catalog.roproxy.com")
        proxyUrl = string.gsub(proxyUrl, "https://economy%.roblox%.com", "https://economy.roproxy.com")
        body = HttpRequestRaw({Url = proxyUrl, Method = "GET"})
    end
    if body and body ~= "" then
        local ok, data = pcall(function() return HttpService:JSONDecode(body) end)
        if ok and data then return data end
    end
    return nil
end

--// ==========================================
--// MAPPING KATEGORI & FILTER ANTI-EMOTE
--// ==========================================
local ExcludedAssetTypes = {
    [48] = true, [49] = true, [50] = true, [51] = true,
    [52] = true, [53] = true, [54] = true, [55] = true,
    [56] = true, [61] = true, [78] = true,
}

local AssetTypeMap = {
    [2]  = {Cat = "SHIRT",     Kind = "Shirt",     Tag = "T-SHIRT",  Label = "Classic T-Shirt"},
    [8]  = {Cat = "ACCESSORY", Kind = "Accessory", Tag = "HAT",      Label = "Hat"},
    [11] = {Cat = "SHIRT",     Kind = "Shirt",     Tag = "SHIRT",    Label = "Classic Shirt"},
    [12] = {Cat = "PANTS",     Kind = "Pants",     Tag = "PANTS",    Label = "Classic Pants"},
    [17] = {Cat = "BODY",      Kind = "BodyPart",  Slot = "Head",     Tag = "HEAD",     Label = "Head"},
    [18] = {Cat = "FACE",      Kind = "Face",      Tag = "FACE",     Label = "Face"},
    [27] = {Cat = "BODY",      Kind = "BodyPart",  Slot = "Torso",    Tag = "TORSO",    Label = "Torso"},
    [28] = {Cat = "BODY",      Kind = "BodyPart",  Slot = "RightArm", Tag = "R-ARM",    Label = "Right Arm"},
    [29] = {Cat = "BODY",      Kind = "BodyPart",  Slot = "LeftArm",  Tag = "L-ARM",    Label = "Left Arm"},
    [30] = {Cat = "BODY",      Kind = "BodyPart",  Slot = "LeftLeg",  Tag = "L-LEG",    Label = "Left Leg"},
    [31] = {Cat = "BODY",      Kind = "BodyPart",  Slot = "RightLeg", Tag = "R-LEG",    Label = "Right Leg"},
    [41] = {Cat = "HAIR",      Kind = "Accessory", Tag = "HAIR",     Label = "Hair"},
    [42] = {Cat = "ACCESSORY", Kind = "Accessory", Tag = "FACE ACC", Label = "Face Accessory"},
    [43] = {Cat = "ACCESSORY", Kind = "Accessory", Tag = "NECK",     Label = "Neck"},
    [44] = {Cat = "ACCESSORY", Kind = "Accessory", Tag = "SHOULDER", Label = "Shoulder"},
    [45] = {Cat = "ACCESSORY", Kind = "Accessory", Tag = "FRONT",    Label = "Front"},
    [46] = {Cat = "ACCESSORY", Kind = "Accessory", Tag = "BACK",     Label = "Back"},
    [47] = {Cat = "ACCESSORY", Kind = "Accessory", Tag = "WAIST",    Label = "Waist"},
    [79] = {Cat = "BODY",      Kind = "BodyPart",  Slot = "Head",     Tag = "HEAD",     Label = "Head"},
}

local CategoryApiParams = {
    ["ALL ITEMS"] = "Category=1&Limit=30",
    LIMITED       = "Category=2&Limit=30",
    HAIR          = "Category=11&Subcategory=20&Limit=30",
    ACCESSORY     = "Category=11&Subcategory=19&Limit=30",
    SHIRT         = "Category=3&Subcategory=12&Limit=30",
    PANTS         = "Category=3&Subcategory=14&Limit=30",
    FACE          = "Category=4&Subcategory=10&Limit=30",
    BODY          = "Category=4&Subcategory=37&Limit=30",
}

local SortModes = {
    {Id = "POPULAR",    Label = "POPULAR",            ApiSort = "2"},
    {Id = "ROBUX_DESC", Label = "ROBUX: HIGH -> LOW", ApiSort = "5"},
    {Id = "ROBUX_ASC",  Label = "ROBUX: LOW -> HIGH", ApiSort = "4"},
    {Id = "NAME_ASC",   Label = "NAME: A -> Z",       ApiSort = "2"},
    {Id = "NAME_DESC",  Label = "NAME: Z -> A",       ApiSort = "2"},
}
local ActiveSortMode = SortModes[1]

local KnownPrices = {
    ["21070012"]   = 110000000,
    ["48545806"]   = 45000000,
    ["138932314"]  = 32000000,
    ["96103379"]   = 25000000,
    ["64444871"]   = 18500000,
    ["162067148"]  = 16000000,
    ["1031429"]    = 14500000,
    ["250395631"]  = 8500000,
    ["527365852"]  = 4200000,
    ["1285307"]    = 2900000,
    ["1365767"]    = 2400000,
    ["124730194"]  = 1150000,
    ["215718515"]  = 950000,
    ["11748356"]   = 850000,
    ["1235488"]    = 790000,
    ["2830437685"] = 680000,
    ["74891470"]   = 520000,
    ["1744060292"] = 185000,
    ["494291269"]  = 145000,
    ["1402432199"] = 50000,
    ["134082579"]  = 31000,
    ["139607718"]  = 17000,
    ["139607673"]  = 17000,
    ["139607570"]  = 17000,
    ["139607625"]  = 17000,
    ["139607770"]  = 17000,
    ["139607855"]  = 17000,
}

local PresetCatalog = {
    {Id = 215718515,  Name = "Fiery Horns of the Netherworld",     Cat = "LIMITED", Kind = "Accessory", Tag = "HAT",      Price = 950000},
    {Id = 74891470,   Name = "Frozen Horns of the Frigid Planes",  Cat = "LIMITED", Kind = "Accessory", Tag = "HAT",      Price = 520000},
    {Id = 1744060292, Name = "Black Iron Horns",                   Cat = "LIMITED", Kind = "Accessory", Tag = "HAT",      Price = 185000},
    {Id = 21070012,   Name = "Dominus Empyreus",                   Cat = "LIMITED", Kind = "Accessory", Tag = "HAT",      Price = 110000000},
    {Id = 48545806,   Name = "Dominus Frigidus",                   Cat = "LIMITED", Kind = "Accessory", Tag = "HAT",      Price = 45000000},
    {Id = 138932314,  Name = "Dominus Aureus",                     Cat = "LIMITED", Kind = "Accessory", Tag = "HAT",      Price = 32000000},
    {Id = 96103379,   Name = "Dominus Infernus",                   Cat = "LIMITED", Kind = "Accessory", Tag = "HAT",      Price = 25000000},
    {Id = 64444871,   Name = "Dominus Messor",                     Cat = "LIMITED", Kind = "Accessory", Tag = "HAT",      Price = 18500000},
    {Id = 162067148,  Name = "Dominus Astra",                      Cat = "LIMITED", Kind = "Accessory", Tag = "HAT",      Price = 16000000},
    {Id = 1365767,    Name = "Valkyrie Helm",                      Cat = "LIMITED", Kind = "Accessory", Tag = "HAT",      Price = 2400000},
    {Id = 1402432199, Name = "Violet Valkyrie",                    Cat = "LIMITED", Kind = "Accessory", Tag = "HAT",      Price = 50000},
    {Id = 2830437685, Name = "Emerald Valkyrie",                   Cat = "LIMITED", Kind = "Accessory", Tag = "HAT",      Price = 680000},
    {Id = 124730194,  Name = "Blackvalk",                          Cat = "LIMITED", Kind = "Accessory", Tag = "HAT",      Price = 1150000},
    {Id = 1031429,    Name = "Domino Crown",                       Cat = "LIMITED", Kind = "Accessory", Tag = "HAT",      Price = 14500000},
    {Id = 1285307,    Name = "Sparkle Time Fedora",                Cat = "LIMITED", Kind = "Accessory", Tag = "HAT",      Price = 2900000},
    {Id = 11748356,   Name = "Clockwork's Shades",                 Cat = "LIMITED", Kind = "Accessory", Tag = "FACE ACC", Price = 850000},
    {Id = 1235488,    Name = "Clockwork's Headphones",             Cat = "LIMITED", Kind = "Accessory", Tag = "HAT",      Price = 790000},
    {Id = 494291269,  Name = "Super Super Happy Face",             Cat = "FACE",    Kind = "Face",      Tag = "FACE",     Price = 145000},
    {Id = 134082579,  Name = "Headless Head",                      Cat = "BODY",    Kind = "BodyPart",  Slot = "Head",     Tag = "HEAD",  Price = 31000},
    {Id = 139607718,  Name = "Korblox Deathspeaker Right Leg",     Cat = "BODY",    Kind = "BodyPart",  Slot = "RightLeg", Tag = "R-LEG", Price = 17000},
    {Id = 139607673,  Name = "Korblox Deathspeaker Left Leg",      Cat = "BODY",    Kind = "BodyPart",  Slot = "LeftLeg",  Tag = "L-LEG", Price = 17000},
    {Id = 139607570,  Name = "Korblox Deathspeaker Left Arm",      Cat = "BODY",    Kind = "BodyPart",  Slot = "LeftArm",  Tag = "L-ARM", Price = 17000},
    {Id = 139607625,  Name = "Korblox Deathspeaker Right Arm",     Cat = "BODY",    Kind = "BodyPart",  Slot = "RightArm", Tag = "R-ARM", Price = 17000},
    {Id = 139607770,  Name = "Korblox Deathspeaker Torso",         Cat = "BODY",    Kind = "BodyPart",  Slot = "Torso",    Tag = "TORSO", Price = 17000},
    {Id = 139607855,  Name = "Korblox Deathspeaker Head",          Cat = "BODY",    Kind = "BodyPart",  Slot = "Head",     Tag = "HEAD",  Price = 17000},
}

local ItemMetaCache = {}
local MetaFetchLocks = {}

local function GetItemMarketDetailsAsync(id)
    id = tonumber(id)
    if not id then return nil end
    local cacheKey = "Asset_" .. tostring(id)

    while MetaFetchLocks[cacheKey] do
        task.wait(0.03)
    end
    if ItemMetaCache[cacheKey] then
        return ItemMetaCache[cacheKey]
    end

    MetaFetchLocks[cacheKey] = true

    local meta = {
        Id = id,
        Name = "Item #" .. tostring(id),
        Creator = "Roblox",
        TypeLabel = "Accessory",
        Price = KnownPrices[tostring(id)] or 0,
        AssetTypeId = 8
    }

    local ok, info = pcall(function()
        return MarketplaceService:GetProductInfo(id, Enum.InfoType.Asset)
    end)
    if ok and info then
        meta.Name = info.Name or meta.Name
        meta.AssetTypeId = info.AssetTypeId or 8
        if info.Creator and info.Creator.Name then
            meta.Creator = info.Creator.Name
        end
        local mapped = AssetTypeMap[info.AssetTypeId]
        if mapped and mapped.Label then
            meta.TypeLabel = mapped.Label
        end
        if info.PriceInRobux and info.PriceInRobux > 0 then
            meta.Price = info.PriceInRobux
        elseif (info.IsLimited or info.IsLimitedUnique) and meta.Price == 0 then
            local resale = FetchJsonFromUrl("https://economy.roblox.com/v1/assets/" .. tostring(id) .. "/resale-data")
            if resale and resale.recentAveragePrice and resale.recentAveragePrice > 0 then
                meta.Price = resale.recentAveragePrice
            end
        end
    end

    ItemMetaCache[cacheKey] = meta
    MetaFetchLocks[cacheKey] = nil
    return meta
end

local UnpackedBundleCache = {}

local function UnpackBundleToPartsAsync(bundleId, bundlePrice)
    local bKey = tostring(bundleId)
    if UnpackedBundleCache[bKey] then
        return UnpackedBundleCache[bKey]
    end

    local pieces = {}
    if bundleId == 201 then
        table.insert(pieces, {
            Id = 134082579,
            Name = "Headless Head",
            Cat = "BODY",
            Kind = "BodyPart",
            Slot = "Head",
            Tag = "HEAD",
            Price = bundlePrice or 31000
        })
        UnpackedBundleCache[bKey] = pieces
        return pieces
    end

    local ok, details = pcall(function()
        return AssetService:GetBundleDetailsAsync(bundleId)
    end)
    if ok and details and details.Items then
        for _, bItem in ipairs(details.Items) do
            if bItem.Type == "Asset" then
                local m = GetItemMarketDetailsAsync(bItem.Id)
                if m and not ExcludedAssetTypes[m.AssetTypeId] then
                    local mapped = AssetTypeMap[m.AssetTypeId]
                    if mapped then
                        table.insert(pieces, {
                            Id = bItem.Id,
                            Name = m.Name,
                            Cat = mapped.Cat,
                            Kind = mapped.Kind,
                            Slot = mapped.Slot,
                            Tag = mapped.Tag,
                            Price = (m.Price and m.Price > 0) and m.Price or (bundlePrice or 0)
                        })
                    end
                end
            end
        end
    end

    UnpackedBundleCache[bKey] = pieces
    return pieces
end

task.spawn(function()
    local dwRes = FetchJsonFromUrl("https://catalog.roblox.com/v1/search/items/details?Category=4&Keyword=" .. UrlEncode("Korblox Deathwalker") .. "&Limit=10")
    if dwRes and type(dwRes.data) == "table" then
        for _, raw in ipairs(dwRes.data) do
            if raw.itemType == "Bundle" and raw.id then
                local parts = UnpackBundleToPartsAsync(tonumber(raw.id), tonumber(raw.price) or 29000)
                for _, p in ipairs(parts) do
                    KnownPrices[tostring(p.Id)] = p.Price
                    local exists = false
                    for _, ex in ipairs(PresetCatalog) do
                        if ex.Id == p.Id then exists = true break end
                    end
                    if not exists then
                        table.insert(PresetCatalog, p)
                    end
                end
            end
        end
    end

    for _, item in ipairs(PresetCatalog) do
        if ScriptUnloaded then break end
        local m = GetItemMarketDetailsAsync(item.Id)
        if m then
            item.Name = m.Name
            if m.Price > 0 then item.Price = m.Price end
        end
        task.wait(0.04)
    end
end)

local CurrentItems = {}
local NextPageCursor = nil
local IsFetching = false
local ActiveCategory = "ALL ITEMS"

--// ==========================================
--// RAM ASSET CACHE (ANTI-LAG SPIKE)
--// ==========================================
local AssetCache = {}
local FetchingLocks = {}

local function GetCachedAssetAsync(assetId)
    local key = tostring(assetId)
    while FetchingLocks[key] do
        task.wait(0.03)
    end
    if AssetCache[key] ~= nil then
        return AssetCache[key] and AssetCache[key]:Clone() or nil
    end

    FetchingLocks[key] = true
    local ok, objects = pcall(function()
        return game:GetObjects("rbxassetid://" .. key)
    end)
    if ok and objects and objects[1] then
        AssetCache[key] = objects[1]
    else
        AssetCache[key] = false
    end
    FetchingLocks[key] = nil

    return AssetCache[key] and AssetCache[key]:Clone() or nil
end

--// ==========================================
--// STATE AVATAR (LOKAL & MULTIPLAYER SYNC)
--// ==========================================
local function CreateEmptyOutfitState()
    return {
        Accessories = {},
        Shirt = nil,
        Pants = nil,
        Face = nil,
        BodyParts = {}
    }
end

local LocalOutfit = CreateEmptyOutfitState()
local RemoteOutfits = {}
local UserBackups = {}
local PendingTokens = {}

local SyncEnabled = true
local CoreGuiMirrorEnabled = true
local SafeJobId = (game.JobId and game.JobId ~= "") and game.JobId or "public"
local SyncTopic = "noxouria_larp_v8_" .. tostring(game.PlaceId) .. "_" .. SafeJobId

local function CaptureUserBackup(userId, char)
    local uKey = tostring(userId)
    if not char or UserBackups[uKey] then return end
    local shirt = char:FindFirstChildOfClass("Shirt")
    local pants = char:FindFirstChildOfClass("Pants")
    local head = char:FindFirstChild("Head")
    local face = head and head:FindFirstChildOfClass("Decal")
    local headMesh = head and head:FindFirstChildOfClass("SpecialMesh")

    local r6Meshes = {}
    for _, obj in ipairs(char:GetChildren()) do
        if obj:IsA("CharacterMesh") then
            table.insert(r6Meshes, obj:Clone())
        end
    end

    UserBackups[uKey] = {
        ShirtTemplate = shirt and shirt.ShirtTemplate or "",
        PantsTemplate = pants and pants.PantsTemplate or "",
        FaceTexture = face and face.Texture or "rbxasset://textures/face.png",
        HeadTransparency = head and head.Transparency or 0,
        HeadMesh = headMesh and headMesh:Clone() or nil,
        R6Meshes = r6Meshes
    }
end

local function NextOpToken(userId, tag)
    local k = tostring(userId) .. "_" .. tostring(tag)
    local nextVal = (PendingTokens[k] or 0) + 1
    PendingTokens[k] = nextVal
    return k, nextVal
end

local function IsOpValid(k, token)
    return (not ScriptUnloaded) and PendingTokens[k] == token
end

--// ==========================================
--// ENGINE VISUAL CHARACTER (R6 & R15 + HEADS + STREAMING SAFE)
--// ==========================================
local function RemoveAccessoryFromChar(char, assetId)
    if not char then return end
    local tag = "NoxouriaAcc_" .. tostring(assetId)
    for _, obj in ipairs(char:GetChildren()) do
        if obj.Name == tag then
            obj:Destroy()
        end
    end
end

local function ApplyAccessoryAsync(userId, char, assetId)
    if not char then return end
    local opKey, token = NextOpToken(userId, "acc_" .. tostring(assetId))
    RemoveAccessoryFromChar(char, assetId)

    task.spawn(function()
        local raw = GetCachedAssetAsync(assetId)
        if not raw or not IsOpValid(opKey, token) or not char.Parent then
            if raw then raw:Destroy() end
            return
        end

        local accessory = raw:IsA("Accessory") and raw or raw:FindFirstChildWhichIsA("Accessory", true)
        if not accessory then
            raw:Destroy()
            return
        end

        local inst = accessory:Clone()
        raw:Destroy()
        inst.Name = "NoxouriaAcc_" .. tostring(assetId)

        local handle = inst:FindFirstChild("Handle")
        if not handle or not handle:IsA("BasePart") then
            inst:Destroy()
            return
        end

        for _, child in ipairs(handle:GetChildren()) do
            if child:IsA("Weld") or child:IsA("WeldConstraint") or child:IsA("Motor6D") then
                child:Destroy()
            end
        end

        handle.Anchored = false
        handle.CanCollide = false
        handle.CanTouch = false
        handle.CanQuery = false
        handle.Massless = true

        --// Tunggu Head/Torso stream-in jika karakter teman berada di map StreamingEnabled
        local head = char:FindFirstChild("Head") or char:WaitForChild("Head", 5)
        if not IsOpValid(opKey, token) or not char.Parent then
            inst:Destroy()
            return
        end

        local torso = char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso")
        local targetPart = head or torso
        local targetCFrame = targetPart and (targetPart.CFrame * CFrame.new(0, 0.5, 0)) or char:GetPivot()

        local handleAtt = handle:FindFirstChildOfClass("Attachment")
        if handleAtt then
            local matchedCharAtt = nil
            for _, desc in ipairs(char:GetDescendants()) do
                if desc:IsA("Attachment") and desc.Name == handleAtt.Name and not desc:IsDescendantOf(inst) then
                    matchedCharAtt = desc
                    break
                end
            end
            if matchedCharAtt and matchedCharAtt.Parent and matchedCharAtt.Parent:IsA("BasePart") then
                targetPart = matchedCharAtt.Parent
                targetCFrame = matchedCharAtt.WorldCFrame * handleAtt.CFrame:Inverse()
            elseif targetPart then
                targetCFrame = targetPart.CFrame * CFrame.new(0, 0.5, 0) * handleAtt.CFrame:Inverse()
            end
        end

        RemoveAccessoryFromChar(char, assetId)
        inst.Parent = char
        handle.CFrame = targetCFrame

        if targetPart then
            local weld = Instance.new("WeldConstraint")
            weld.Name = "NoxouriaAccWeld"
            weld.Part0 = targetPart
            weld.Part1 = handle
            weld.Parent = handle
        end
    end)
end

local function ApplyClothingAsync(userId, char, kind, assetId)
    if not char then return end
    CaptureUserBackup(userId, char)
    local backup = UserBackups[tostring(userId)]
    local opKey, token = NextOpToken(userId, "cloth_" .. kind)

    if not assetId then
        if kind == "Shirt" then
            local s = char:FindFirstChildOfClass("Shirt")
            if s and backup then s.ShirtTemplate = backup.ShirtTemplate end
        elseif kind == "Pants" then
            local p = char:FindFirstChildOfClass("Pants")
            if p and backup then p.PantsTemplate = backup.PantsTemplate end
        end
        return
    end

    task.spawn(function()
        local loaded = GetCachedAssetAsync(assetId)
        if not loaded or not IsOpValid(opKey, token) or not char.Parent then
            if loaded then loaded:Destroy() end
            return
        end

        local shirtObj = loaded:IsA("Shirt") and loaded or loaded:FindFirstChildOfClass("Shirt")
        local pantsObj = loaded:IsA("Pants") and loaded or loaded:FindFirstChildOfClass("Pants")

        if kind == "Shirt" and shirtObj then
            local s = char:FindFirstChildOfClass("Shirt") or Instance.new("Shirt", char)
            s.ShirtTemplate = shirtObj.ShirtTemplate
        elseif kind == "Pants" and pantsObj then
            local p = char:FindFirstChildOfClass("Pants") or Instance.new("Pants", char)
            p.PantsTemplate = pantsObj.PantsTemplate
        end
        loaded:Destroy()
    end)
end

local function ApplyFaceAsync(userId, char, assetId)
    if not char then return end
    CaptureUserBackup(userId, char)
    local backup = UserBackups[tostring(userId)]
    local opKey, token = NextOpToken(userId, "face")

    task.spawn(function()
        local head = char:FindFirstChild("Head") or char:WaitForChild("Head", 5)
        if not head or not IsOpValid(opKey, token) or not char.Parent then return end

        local face = head:FindFirstChildOfClass("Decal") or Instance.new("Decal", head)
        face.Name = "face"
        face.Face = Enum.NormalId.Front

        if not assetId then
            if backup then face.Texture = backup.FaceTexture end
            return
        end

        local loaded = GetCachedAssetAsync(assetId)
        if not loaded or not IsOpValid(opKey, token) or not char.Parent then
            if loaded then loaded:Destroy() end
            return
        end
        local decal = loaded:IsA("Decal") and loaded or loaded:FindFirstChildOfClass("Decal")
        if decal then
            face.Texture = decal.Texture
            face.Transparency = 0
        end
        loaded:Destroy()
    end)
end

local SlotToR15Names = {
    Head     = {"Head"},
    Torso    = {"UpperTorso", "LowerTorso"},
    LeftArm  = {"LeftUpperArm", "LeftLowerArm", "LeftHand"},
    RightArm = {"RightUpperArm", "RightLowerArm", "RightHand"},
    LeftLeg  = {"LeftUpperLeg", "LeftLowerLeg", "LeftFoot"},
    RightLeg = {"RightUpperLeg", "RightLowerLeg", "RightFoot"}
}

local SlotToR6BodyPartEnum = {
    Torso    = Enum.BodyPart.Torso,
    LeftArm  = Enum.BodyPart.LeftArm,
    RightArm = Enum.BodyPart.RightArm,
    LeftLeg  = Enum.BodyPart.LeftLeg,
    RightLeg = Enum.BodyPart.RightLeg
}

local function ApplyBodyPartAsync(userId, char, slot, assetId)
    if not char then return end
    CaptureUserBackup(userId, char)
    local backup = UserBackups[tostring(userId)]
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not hum then return end
    local opKey, token = NextOpToken(userId, "body_" .. slot)

    if slot == "Head" then
        local head = char:FindFirstChild("Head")
        if head then
            if assetId == 134082579 then
                head.Transparency = 1
                for _, d in ipairs(head:GetChildren()) do
                    if d:IsA("Decal") then d.Transparency = 1 end
                end
                return
            elseif not assetId then
                head.Transparency = backup and backup.HeadTransparency or 0
                for _, d in ipairs(head:GetChildren()) do
                    if d:IsA("Decal") then d.Transparency = 0 end
                end
                if hum.RigType == Enum.HumanoidRigType.R6 then
                    local oldMesh = head:FindFirstChildOfClass("SpecialMesh")
                    if oldMesh then oldMesh:Destroy() end
                    if backup and backup.HeadMesh then
                        backup.HeadMesh:Clone().Parent = head
                    else
                        local defMesh = Instance.new("SpecialMesh", head)
                        defMesh.MeshType = Enum.MeshType.Head
                        defMesh.Scale = Vector3.new(1.25, 1.25, 1.25)
                    end
                end
                return
            end
        end
    end

    if not assetId then
        local bpEnum = SlotToR6BodyPartEnum[slot]
        if bpEnum then
            for _, cm in ipairs(char:GetChildren()) do
                if cm:IsA("CharacterMesh") and cm.BodyPart == bpEnum then
                    cm:Destroy()
                end
            end
            if backup then
                for _, origMesh in ipairs(backup.R6Meshes) do
                    if origMesh.BodyPart == bpEnum then
                        origMesh:Clone().Parent = char
                    end
                end
            end
        end
        return
    end

    task.spawn(function()
        local container = GetCachedAssetAsync(assetId)
        if not container or not IsOpValid(opKey, token) or not char.Parent then
            if container then container:Destroy() end
            return
        end

        if hum.RigType == Enum.HumanoidRigType.R15 then
            local r15Folder = container:FindFirstChild("R15ArtistIntent") or container:FindFirstChild("R15Fixed") or container
            local validNames = SlotToR15Names[slot] or {}
            for _, partName in ipairs(validNames) do
                local meshPart = r15Folder:FindFirstChild(partName) or r15Folder:FindFirstChildWhichIsA("MeshPart", true)
                local bodyEnum = Enum.BodyPartR15[partName]
                if meshPart and meshPart:IsA("MeshPart") and bodyEnum then
                    local clonePart = meshPart:Clone()
                    pcall(function() hum:ReplaceBodyPartR15(bodyEnum, clonePart) end)
                end
            end
            pcall(function() hum:BuildRigFromAttachments() end)
        else
            local r6Folder = container:FindFirstChild("R6") or container
            local bpEnum = SlotToR6BodyPartEnum[slot]
            if bpEnum then
                for _, cm in ipairs(char:GetChildren()) do
                    if cm:IsA("CharacterMesh") and cm.BodyPart == bpEnum then
                        cm:Destroy()
                    end
                end
            end

            local appliedR6Head = false
            for _, obj in ipairs(r6Folder:GetDescendants()) do
                if obj:IsA("CharacterMesh") then
                    obj:Clone().Parent = char
                elseif slot == "Head" and obj:IsA("SpecialMesh") then
                    local head = char:FindFirstChild("Head")
                    if head then
                        head.Transparency = 0
                        local oldMesh = head:FindFirstChildOfClass("SpecialMesh")
                        if oldMesh then oldMesh:Destroy() end
                        obj:Clone().Parent = head
                        appliedR6Head = true
                    end
                end
            end

            if slot == "Head" and not appliedR6Head then
                local meshPart = container:FindFirstChild("Head", true) or container:FindFirstChildWhichIsA("MeshPart", true)
                local head = char:FindFirstChild("Head")
                if meshPart and meshPart:IsA("MeshPart") and head then
                    head.Transparency = 0
                    local oldMesh = head:FindFirstChildOfClass("SpecialMesh")
                    if oldMesh then oldMesh:Destroy() end
                    local sm = Instance.new("SpecialMesh")
                    sm.MeshType = Enum.MeshType.FileMesh
                    sm.MeshId = meshPart.MeshId
                    sm.TextureId = meshPart.TextureID
                    sm.Scale = Vector3.new(1, 1, 1)
                    sm.Parent = head
                    for _, d in ipairs(head:GetChildren()) do
                        if d:IsA("Decal") then d.Transparency = 1 end
                    end
                end
            end
        end
        container:Destroy()
    end)
end

local function ApplyFullOutfitToPlayer(userId, char, outfitState)
    if not char or not outfitState then return end
    CaptureUserBackup(userId, char)

    for _, obj in ipairs(char:GetChildren()) do
        if string.sub(obj.Name, 1, 12) == "NoxouriaAcc_" then
            local idStr = string.sub(obj.Name, 13)
            if not outfitState.Accessories[idStr] then
                obj:Destroy()
            end
        end
    end

    for _, item in pairs(outfitState.Accessories) do
        ApplyAccessoryAsync(userId, char, item.Id)
    end
    ApplyClothingAsync(userId, char, "Shirt", outfitState.Shirt and outfitState.Shirt.Id or nil)
    ApplyClothingAsync(userId, char, "Pants", outfitState.Pants and outfitState.Pants.Id or nil)
    ApplyFaceAsync(userId, char, outfitState.Face and outfitState.Face.Id or nil)

    local allSlots = {"Head", "Torso", "LeftArm", "RightArm", "LeftLeg", "RightLeg"}
    for _, slot in ipairs(allSlots) do
        local bItem = outfitState.BodyParts[slot]
        ApplyBodyPartAsync(userId, char, slot, bItem and bItem.Id or nil)
    end
end

--// ==========================================
--// SAFE COREGUI INSPECT & PEOPLE MERGER (ZERO HOOKS)
--// ==========================================
local function GetOutfitForUserId(userId)
    if userId == LocalPlayer.UserId then
        return LocalOutfit
    end
    local remoteEntry = RemoteOutfits[tostring(userId)]
    if remoteEntry and remoteEntry.Outfit then
        return remoteEntry.Outfit
    end
    return nil
end

local function FlattenScriptOutfitList(outfit)
    local list = {}
    if not outfit then return list end
    for _, v in pairs(outfit.Accessories) do table.insert(list, v) end
    if outfit.Shirt then table.insert(list, outfit.Shirt) end
    if outfit.Pants then table.insert(list, outfit.Pants) end
    if outfit.Face then table.insert(list, outfit.Face) end
    for _, v in pairs(outfit.BodyParts) do table.insert(list, v) end
    return list
end

local PeopleCardViewports = {}

local function UpdatePeopleCardViewport(imgLabel, targetPlayer)
    if not imgLabel or not imgLabel.Parent or not targetPlayer or not targetPlayer.Character then return end
    local outfit = GetOutfitForUserId(targetPlayer.UserId)
    local flatList = FlattenScriptOutfitList(outfit)
    if #flatList == 0 or not CoreGuiMirrorEnabled then
        if PeopleCardViewports[imgLabel] then
            pcall(function() PeopleCardViewports[imgLabel]:Destroy() end)
            PeopleCardViewports[imgLabel] = nil
        end
        return
    end

    local vp = PeopleCardViewports[imgLabel]
    if not vp or not vp.Parent then
        vp = Instance.new("ViewportFrame")
        vp.Name = "NoxouriaPeopleCardVP"
        vp.Size = UDim2.new(1, 0, 1, 0)
        vp.BackgroundColor3 = Color3.fromRGB(27, 29, 31)
        vp.BorderSizePixel = 0
        vp.ZIndex = imgLabel.ZIndex + 1
        vp.Ambient = Color3.fromRGB(185, 185, 195)
        vp.LightColor = Color3.fromRGB(255, 255, 255)
        vp.Parent = imgLabel
        Instance.new("UICorner", vp).CornerRadius = UDim.new(0, 8)
        PeopleCardViewports[imgLabel] = vp
    end

    vp:ClearAllChildren()
    Instance.new("UICorner", vp).CornerRadius = UDim.new(0, 8)

    local worldModel = Instance.new("WorldModel", vp)
    local char = targetPlayer.Character
    local prevArchivable = char.Archivable
    char.Archivable = true
    local clone = char:Clone()
    char.Archivable = prevArchivable

    if clone then
        for _, d in ipairs(clone:GetDescendants()) do
            if d:IsA("Script") or d:IsA("LocalScript") or d:IsA("BillboardGui") or d:IsA("Sound") then
                d:Destroy()
            elseif d:IsA("BasePart") then
                d.Anchored = true
            end
        end
        clone.Parent = worldModel
        local cf, size = clone:GetBoundingBox()
        local cam = Instance.new("Camera", vp)
        vp.CurrentCamera = cam
        local dist = math.max(size.X, size.Y, size.Z) * 1.35
        cam.CFrame = CFrame.new(cf.Position + Vector3.new(0, 0.35, -dist), cf.Position + Vector3.new(0, 0.25, 0))
    end
end

local function CreateNativeInspectRow(parentContainer, layoutOrder, itemMeta)
    local row = Instance.new("Frame")
    row.Name = "NoxouriaInjectedInspectRow_" .. tostring(itemMeta.Id)
    row.LayoutOrder = layoutOrder
    row.Size = UDim2.new(1, 0, 0, 74)
    row.BackgroundTransparency = 1
    row.BorderSizePixel = 0
    row.Parent = parentContainer

    local thumbBox = Instance.new("Frame")
    thumbBox.Size = UDim2.fromOffset(70, 70)
    thumbBox.Position = UDim2.fromOffset(0, 2)
    thumbBox.BackgroundColor3 = Color3.fromRGB(36, 38, 42)
    thumbBox.BackgroundTransparency = 0.25
    thumbBox.BorderSizePixel = 0
    thumbBox.Parent = row
    Instance.new("UICorner", thumbBox).CornerRadius = UDim.new(0, 8)

    local thumbImg = Instance.new("ImageLabel")
    thumbImg.Size = UDim2.new(1, -6, 1, -6)
    thumbImg.Position = UDim2.fromOffset(3, 3)
    thumbImg.BackgroundTransparency = 1
    thumbImg.ScaleType = Enum.ScaleType.Fit
    thumbImg.Image = string.format("rbxthumb://type=Asset&id=%d&w=150&h=150", itemMeta.Id)
    thumbImg.Parent = thumbBox

    local infoHolder = Instance.new("Frame")
    infoHolder.Size = UDim2.new(1, -84, 1, 0)
    infoHolder.Position = UDim2.fromOffset(84, 0)
    infoHolder.BackgroundTransparency = 1
    infoHolder.Parent = row

    local nameLbl = Instance.new("TextLabel")
    nameLbl.Size = UDim2.new(1, 0, 0, 20)
    nameLbl.Position = UDim2.fromOffset(0, 4)
    nameLbl.BackgroundTransparency = 1
    nameLbl.Font = Enum.Font.GothamBold
    nameLbl.Text = itemMeta.Name or ("Item #" .. tostring(itemMeta.Id))
    nameLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
    nameLbl.TextSize = 14
    nameLbl.TextXAlignment = Enum.TextXAlignment.Left
    nameLbl.TextTruncate = Enum.TextTruncate.AtEnd
    nameLbl.Parent = infoHolder

    local subLbl = Instance.new("TextLabel")
    subLbl.Size = UDim2.new(1, 0, 0, 18)
    subLbl.Position = UDim2.fromOffset(0, 25)
    subLbl.BackgroundTransparency = 1
    subLbl.Font = Enum.Font.Gotham
    subLbl.Text = string.format("%s  •  %s", itemMeta.TypeLabel or "Accessory", itemMeta.Creator or "Roblox")
    subLbl.TextColor3 = Color3.fromRGB(185, 188, 194)
    subLbl.TextSize = 12
    subLbl.TextXAlignment = Enum.TextXAlignment.Left
    subLbl.TextTruncate = Enum.TextTruncate.AtEnd
    subLbl.Parent = infoHolder

    local priceText = (itemMeta.Price and itemMeta.Price > 0)
        and ("Owned  •  R$ " .. FormatNumber(itemMeta.Price))
        or "Owned  •  Free"

    local ownedLbl = Instance.new("TextLabel")
    ownedLbl.Size = UDim2.new(1, 0, 0, 18)
    ownedLbl.Position = UDim2.fromOffset(0, 50)
    ownedLbl.BackgroundTransparency = 1
    ownedLbl.Font = Enum.Font.GothamMedium
    ownedLbl.Text = priceText
    ownedLbl.TextColor3 = Color3.fromRGB(235, 237, 240)
    ownedLbl.TextSize = 12
    ownedLbl.TextXAlignment = Enum.TextXAlignment.Left
    ownedLbl.Parent = infoHolder

    return row
end

local LastInspectSignature = ""

local function CleanupInjectedInspectUI(inspectRoot)
    if not inspectRoot then return end
    for _, desc in ipairs(inspectRoot:GetDescendants()) do
        if string.sub(desc.Name, 1, 26) == "NoxouriaInjectedInspectRow" then
            pcall(function() desc:Destroy() end)
        end
    end
end

local function SyncInspectAvatarMenu(robloxGui)
    local inspectRoot = robloxGui:FindFirstChild("InspectAndBuy", true) or robloxGui:FindFirstChild("InspectMenu", true)
    if not inspectRoot then
        LastInspectSignature = ""
        return
    end

    local targetPlayer = nil
    local totalItemsLabel = nil
    local totalRobuxLabel = nil

    for _, desc in ipairs(inspectRoot:GetDescendants()) do
        if desc:IsA("TextLabel") and desc.Visible then
            local txt = desc.Text or ""
            local matchedUser = string.match(txt, "^(.+)'s Avatar$")
            if matchedUser and not targetPlayer then
                for _, plr in ipairs(Players:GetPlayers()) do
                    if plr.Name == matchedUser or plr.DisplayName == matchedUser then
                        targetPlayer = plr
                        break
                    end
                end
            end

            if string.find(txt, "Total (", 1, true) then
                totalItemsLabel = desc
                if desc.Parent then
                    for _, sib in ipairs(desc.Parent:GetChildren()) do
                        if sib ~= desc and sib:IsA("TextLabel") then
                            local cleanNum = string.gsub(sib.Text or "", "[,%s]", "")
                            if tonumber(cleanNum) ~= nil then
                                totalRobuxLabel = sib
                            end
                        end
                    end
                end
            end
        end
    end

    if not targetPlayer then
        targetPlayer = LocalPlayer
    end

    local outfit = GetOutfitForUserId(targetPlayer.UserId)
    local scriptItems = FlattenScriptOutfitList(outfit)

    if not CoreGuiMirrorEnabled or #scriptItems == 0 then
        if LastInspectSignature ~= "" then
            CleanupInjectedInspectUI(inspectRoot)
            LastInspectSignature = ""
        end
        return
    end

    for _, desc in ipairs(inspectRoot:GetDescendants()) do
        if desc:IsA("ViewportFrame") then
            desc.Ambient = Color3.fromRGB(190, 190, 200)
            desc.LightColor = Color3.fromRGB(255, 255, 255)
        elseif desc:IsA("Model") and desc:FindFirstChildOfClass("Humanoid") then
            local sigAttr = desc:GetAttribute("NoxouriaRigSig")
            local curSig = tostring(targetPlayer.UserId) .. "_" .. tostring(#scriptItems)
            if sigAttr ~= curSig then
                desc:SetAttribute("NoxouriaRigSig", curSig)
                ApplyFullOutfitToPlayer(targetPlayer.UserId, desc, outfit)
            end
        end
    end

    local listContainer = nil
    local nativeRows = {}

    for _, desc in ipairs(inspectRoot:GetDescendants()) do
        if desc:IsA("ImageLabel") and string.sub(desc.Parent and desc.Parent.Name or "", 1, 26) ~= "NoxouriaInjectedInspectRow" then
            local img = desc.Image or ""
            local assetIdStr = string.match(img, "rbxthumb://type=Asset&id=(%d+)")
            if assetIdStr and desc.AbsoluteSize.X >= 45 and desc.AbsoluteSize.X <= 110 then
                local rowCandidate = desc.Parent
                while rowCandidate and rowCandidate.Parent and rowCandidate.Parent ~= inspectRoot do
                    local parentLayout = rowCandidate.Parent:FindFirstChildOfClass("UIListLayout") or rowCandidate.Parent:FindFirstChildOfClass("UIGridLayout")
                    if parentLayout then
                        listContainer = rowCandidate.Parent
                        table.insert(nativeRows, {Row = rowCandidate, AssetId = tonumber(assetIdStr)})
                        break
                    end
                    rowCandidate = rowCandidate.Parent
                end
            end
        end
    end

    task.spawn(function()
        if ScriptUnloaded or not inspectRoot.Parent then return end

        local seenIds = {}
        local origCount = 0
        local origRobux = 0

        for _, nEntry in ipairs(nativeRows) do
            local aid = nEntry.AssetId
            if aid and not seenIds[aid] then
                seenIds[aid] = true
                origCount += 1
                local meta = GetItemMarketDetailsAsync(aid)
                local price = meta and meta.Price or 0
                origRobux += price

                for _, lbl in ipairs(nEntry.Row:GetDescendants()) do
                    if lbl:IsA("TextLabel") and (lbl.Text == "Owned" or string.sub(lbl.Text, 1, 8) == "Owned  •") then
                        lbl.Text = (price > 0) and ("Owned  •  R$ " .. FormatNumber(price)) or "Owned  •  Free"
                    end
                end
            end
        end

        local scriptCount = 0
        local scriptRobux = 0
        local resolvedScriptMetas = {}

        for _, sItem in ipairs(scriptItems) do
            if not seenIds[sItem.Id] then
                seenIds[sItem.Id] = true
                scriptCount += 1
                local meta = GetItemMarketDetailsAsync(sItem.Id)
                if meta then
                    if sItem.Price and sItem.Price > 0 and meta.Price == 0 then
                        meta.Price = sItem.Price
                    end
                    scriptRobux += (meta.Price or 0)
                    table.insert(resolvedScriptMetas, meta)
                end
            end
        end

        local combinedCount = origCount + scriptCount
        local combinedRobux = origRobux + scriptRobux

        if totalItemsLabel and totalItemsLabel.Parent then
            if totalRobuxLabel and totalRobuxLabel.Parent then
                totalItemsLabel.Text = string.format("Total (%d items)", combinedCount)
                totalRobuxLabel.Text = FormatNumber(combinedRobux)
            else
                totalItemsLabel.Text = string.format("Total (%d items)  •  R$ %s", combinedCount, FormatNumber(combinedRobux))
            end
        end

        if listContainer and listContainer.Parent then
            local wantedMap = {}
            for idx, meta in ipairs(resolvedScriptMetas) do
                wantedMap["NoxouriaInjectedInspectRow_" .. tostring(meta.Id)] = {Meta = meta, Order = -100 + idx}
            end

            for _, child in ipairs(listContainer:GetChildren()) do
                if string.sub(child.Name, 1, 26) == "NoxouriaInjectedInspectRow" and not wantedMap[child.Name] then
                    child:Destroy()
                end
            end

            for rowName, info in pairs(wantedMap) do
                if not listContainer:FindFirstChild(rowName) then
                    CreateNativeInspectRow(listContainer, info.Order, info.Meta)
                end
            end
        end

        LastInspectSignature = tostring(targetPlayer.UserId) .. "_" .. tostring(combinedCount) .. "_" .. tostring(combinedRobux)
    end)
end

local function RefreshCoreGuiVisuals()
    if ScriptUnloaded then return end
    local robloxGui = CoreGui:FindFirstChild("RobloxGui")
    if not robloxGui then return end

    for _, desc in ipairs(robloxGui:GetDescendants()) do
        if desc:IsA("ImageLabel") and desc.Visible and desc.AbsoluteSize.X >= 60 then
            local img = desc.Image or ""
            if string.find(img, "Avatar", 1, true) then
                local uidStr = string.match(img, "id=(%d+)") or string.match(img, "userId=(%d+)")
                local uid = tonumber(uidStr)
                if uid then
                    local plr = Players:GetPlayerByUserId(uid)
                    if plr and GetOutfitForUserId(uid) then
                        UpdatePeopleCardViewport(desc, plr)
                    end
                end
            end
        end
    end

    SyncInspectAvatarMenu(robloxGui)
end

task.spawn(function()
    while not ScriptUnloaded do
        pcall(RefreshCoreGuiVisuals)
        task.wait(1.2)
    end
end)

--// ==========================================
--// VERIFIED MULTIPLAYER SYNC (POST + PUT + STREAM REATTACH)
--// ==========================================
local SyncCounterLabel = nil
local StatusFooterRef = nil
local LastBroadcastHash = ""
local LastBroadcastTime = 0
local LastTxStatus = HttpRequestFn and "INIT" or "NO-POST"

local function SerializeLocalOutfit()
    local accList = {}
    for _, acc in pairs(LocalOutfit.Accessories) do
        table.insert(accList, acc.Id)
    end
    local bodyMap = {}
    for slot, bp in pairs(LocalOutfit.BodyParts) do
        bodyMap[slot] = bp.Id
    end

    return {
        uid = LocalPlayer.UserId,
        usr = LocalPlayer.Name,
        acc = accList,
        shirt = LocalOutfit.Shirt and LocalOutfit.Shirt.Id or nil,
        pants = LocalOutfit.Pants and LocalOutfit.Pants.Id or nil,
        face = LocalOutfit.Face and LocalOutfit.Face.Id or nil,
        body = bodyMap
    }
end

local function DeserializeRemoteOutfit(payload)
    local st = CreateEmptyOutfitState()
    if type(payload.acc) == "table" then
        for _, rawId in ipairs(payload.acc) do
            local id = tonumber(rawId)
            if id then
                st.Accessories[tostring(id)] = {Id = id, Kind = "Accessory"}
            end
        end
    end
    if payload.shirt then
        st.Shirt = {Id = tonumber(payload.shirt), Kind = "Shirt"}
    end
    if payload.pants then
        st.Pants = {Id = tonumber(payload.pants), Kind = "Pants"}
    end
    if payload.face then
        st.Face = {Id = tonumber(payload.face), Kind = "Face"}
    end
    if type(payload.body) == "table" then
        for slot, rawId in pairs(payload.body) do
            local id = tonumber(rawId)
            if id then
                st.BodyParts[slot] = {Id = id, Kind = "BodyPart", Slot = slot}
            end
        end
    end
    return st
end

local function UpdateSyncCounterUI()
    if not SyncCounterLabel then return end
    local count = 0
    for uidStr, entry in pairs(RemoteOutfits) do
        local plr = Players:GetPlayerByUserId(tonumber(uidStr))
        if plr and (os.clock() - entry.LastSeen) < 300 then
            count += 1
        end
    end
    if SyncEnabled then
        SyncCounterLabel.Text = string.format("SYNC: %d | %s", count, LastTxStatus)
        if count > 0 then
            SyncCounterLabel.BackgroundColor3 = Color3.fromRGB(22, 101, 52)
        elseif LastTxStatus == "READY" then
            SyncCounterLabel.BackgroundColor3 = Color3.fromRGB(91, 33, 182)
        else
            SyncCounterLabel.BackgroundColor3 = Color3.fromRGB(153, 27, 27)
        end
    else
        SyncCounterLabel.Text = "SYNC: OFF"
        SyncCounterLabel.BackgroundColor3 = Color3.fromRGB(40, 34, 58)
    end
end

local function VerifyRelayAck(body)
    if type(body) ~= "string" or body == "" then return false end
    local ok, parsed = pcall(function() return HttpService:JSONDecode(body) end)
    return ok and type(parsed) == "table" and parsed.event == "message"
end

local function BroadcastLocalOutfit(force)
    if ScriptUnloaded or not SyncEnabled then return end
    local payload = SerializeLocalOutfit()
    local encoded = HttpService:JSONEncode(payload)
    local now = os.clock()

    if not force and encoded == LastBroadcastHash and (now - LastBroadcastTime) < 12 then
        return
    end
    LastBroadcastHash = encoded
    LastBroadcastTime = now

    task.spawn(function()
        local targetUrl = "https://ntfy.sh/" .. SyncTopic
        local respBody, okPost = HttpRequestRaw({
            Url = targetUrl,
            Method = "POST",
            Headers = {
                ["Content-Type"] = "text/plain"
            },
            Body = encoded
        })

        if okPost and VerifyRelayAck(respBody) then
            LastTxStatus = "READY"
        else
            local respPut, okPut = HttpRequestRaw({
                Url = targetUrl,
                Method = "PUT",
                Headers = {
                    ["Content-Type"] = "text/plain"
                },
                Body = encoded
            })
            if okPut and VerifyRelayAck(respPut) then
                LastTxStatus = "READY"
            else
                LastTxStatus = HttpRequestFn and "TX-ERR" or "NO-POST"
            end
        end

        UpdateSyncCounterUI()
    end)
end

local function PollRemoteOutfits()
    if ScriptUnloaded or not SyncEnabled then return end
    local cb = tostring(os.time()) .. "_" .. tostring(math.random(1000, 9999))
    local body, okReq = HttpRequestRaw({
        Url = "https://ntfy.sh/" .. SyncTopic .. "/json?poll=1&since=10m&_cb=" .. cb,
        Method = "GET"
    })
    if not okReq or not body or body == "" then return end

    local newlySyncedName = nil

    for line in string.gmatch(body, "[^\r\n]+") do
        local ok, env = pcall(function() return HttpService:JSONDecode(line) end)
        if ok and type(env) == "table" and env.event == "message" and type(env.message) == "string" then
            local ok2, payload = pcall(function() return HttpService:JSONDecode(env.message) end)
            if ok2 and type(payload) == "table" and payload.uid then
                local uid = tonumber(payload.uid)
                if uid and uid ~= LocalPlayer.UserId then
                    local plr = Players:GetPlayerByUserId(uid)
                    if plr then
                        local uKey = tostring(uid)
                        local newHash = env.message
                        local prev = RemoteOutfits[uKey]
                        local isNewUser = (prev == nil)

                        RemoteOutfits[uKey] = {
                            UserId = uid,
                            LastSeen = os.clock(),
                            Hash = newHash,
                            Outfit = DeserializeRemoteOutfit(payload)
                        }

                        if (not prev or prev.Hash ~= newHash) then
                            newlySyncedName = plr.Name
                            if plr.Character then
                                ApplyFullOutfitToPlayer(uid, plr.Character, RemoteOutfits[uKey].Outfit)
                            end
                        end
                        if isNewUser then
                            task.delay(0.35, function()
                                BroadcastLocalOutfit(true)
                            end)
                        end
                    end
                end
            end
        end
    end

    --// Pastikan aksesoris teman tetap terpasang jika baru stream-in di map luas
    for uidStr, entry in pairs(RemoteOutfits) do
        local uid = tonumber(uidStr)
        local plr = uid and Players:GetPlayerByUserId(uid)
        if plr and plr.Character and entry.Outfit then
            local needsReapply = false
            for accIdStr in pairs(entry.Outfit.Accessories) do
                if not plr.Character:FindFirstChild("NoxouriaAcc_" .. accIdStr) then
                    needsReapply = true
                    break
                end
            end
            if needsReapply then
                ApplyFullOutfitToPlayer(uid, plr.Character, entry.Outfit)
            end
        end
    end

    if newlySyncedName and StatusFooterRef then
        StatusFooterRef.Text = string.format("SYNCED OUTFIT FROM @%s!  •  [R-ALT] HIDE / SHOW", newlySyncedName)
    end
    UpdateSyncCounterUI()
end

task.spawn(function()
    task.wait(0.5)
    BroadcastLocalOutfit(true)
    while not ScriptUnloaded do
        if SyncEnabled then
            pcall(PollRemoteOutfits)
            if (os.clock() - LastBroadcastTime) >= 12 then
                BroadcastLocalOutfit(true)
            end
        end
        task.wait(3.0)
    end
end)

Bind(LocalPlayer.CharacterAdded, function(newChar)
    UserBackups[tostring(LocalPlayer.UserId)] = nil
    task.wait(0.25)
    if not ScriptUnloaded and newChar.Parent then
        ApplyFullOutfitToPlayer(LocalPlayer.UserId, newChar, LocalOutfit)
    end
end)

local function HookRemotePlayerRespawn(plr)
    if plr == LocalPlayer then return end
    Bind(plr.CharacterAdded, function(newChar)
        local uKey = tostring(plr.UserId)
        UserBackups[uKey] = nil
        local entry = RemoteOutfits[uKey]
        if entry and entry.Outfit then
            task.wait(0.25)
            if not ScriptUnloaded and newChar.Parent then
                ApplyFullOutfitToPlayer(plr.UserId, newChar, entry.Outfit)
            end
        end
    end)
end

for _, p in ipairs(Players:GetPlayers()) do
    HookRemotePlayerRespawn(p)
end
Bind(Players.PlayerAdded, HookRemotePlayerRespawn)

--// ==========================================
--// UI KATALOG (NOXOURIA INDEX LARP v8)
--// ==========================================
local GuiParent = (gethui and gethui()) or CoreGui
local OldGui = GuiParent:FindFirstChild("NoxouriaIndexHUD")
if OldGui then OldGui:Destroy() end

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "NoxouriaIndexHUD"
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.Parent = GuiParent

local MainFrame = Instance.new("Frame")
MainFrame.Name = "CatalogWindow"
MainFrame.Size = UDim2.fromOffset(720, 500)
MainFrame.Position = UDim2.new(0.5, -360, 0.5, -250)
MainFrame.BackgroundColor3 = Color3.fromRGB(14, 11, 24)
MainFrame.BackgroundTransparency = 0.03
MainFrame.BorderSizePixel = 0
MainFrame.Active = true
MainFrame.Draggable = true
MainFrame.Parent = ScreenGui
Instance.new("UICorner", MainFrame).CornerRadius = UDim.new(0, 10)
local MainStroke = Instance.new("UIStroke", MainFrame)
MainStroke.Color = Color3.fromRGB(147, 51, 234)
MainStroke.Thickness = 1.5

local Header = Instance.new("Frame")
Header.Size = UDim2.new(1, 0, 0, 38)
Header.BackgroundColor3 = Color3.fromRGB(24, 18, 42)
Header.BorderSizePixel = 0
Header.Parent = MainFrame
Instance.new("UICorner", Header).CornerRadius = UDim.new(0, 10)

local TitleLbl = Instance.new("TextLabel")
TitleLbl.Size = UDim2.new(0, 235, 1, 0)
TitleLbl.Position = UDim2.fromOffset(14, 0)
TitleLbl.BackgroundTransparency = 1
TitleLbl.Font = Enum.Font.GothamBlack
TitleLbl.Text = "NOXOURIA INDEX LARP v8"
TitleLbl.TextColor3 = Color3.fromRGB(216, 180, 254)
TitleLbl.TextSize = 13
TitleLbl.TextXAlignment = Enum.TextXAlignment.Left
TitleLbl.Parent = Header

local SyncBtn = Instance.new("TextButton")
SyncBtn.Size = UDim2.fromOffset(112, 24)
SyncBtn.Position = UDim2.new(1, -408, 0, 7)
SyncBtn.BackgroundColor3 = Color3.fromRGB(76, 29, 149)
SyncBtn.Font = Enum.Font.GothamBold
SyncBtn.Text = "SYNC: 0 | " .. LastTxStatus
SyncBtn.TextColor3 = Color3.fromRGB(233, 213, 255)
SyncBtn.TextSize = 9
SyncBtn.Parent = Header
Instance.new("UICorner", SyncBtn).CornerRadius = UDim.new(0, 6)
SyncCounterLabel = SyncBtn

local ForceSyncBtn = Instance.new("TextButton")
ForceSyncBtn.Size = UDim2.fromOffset(26, 24)
ForceSyncBtn.Position = UDim2.new(1, -292, 0, 7)
ForceSyncBtn.BackgroundColor3 = Color3.fromRGB(91, 33, 182)
ForceSyncBtn.Font = Enum.Font.GothamBlack
ForceSyncBtn.Text = "↻"
ForceSyncBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
ForceSyncBtn.TextSize = 12
ForceSyncBtn.Parent = Header
Instance.new("UICorner", ForceSyncBtn).CornerRadius = UDim.new(0, 6)

SyncBtn.MouseButton1Click:Connect(function()
    SyncEnabled = not SyncEnabled
    UpdateSyncCounterUI()
    if SyncEnabled then
        BroadcastLocalOutfit(true)
        task.spawn(PollRemoteOutfits)
    end
end)

ForceSyncBtn.MouseButton1Click:Connect(function()
    if SyncEnabled then
        BroadcastLocalOutfit(true)
        task.spawn(PollRemoteOutfits)
    end
end)

local MirrorBtn = Instance.new("TextButton")
MirrorBtn.Size = UDim2.fromOffset(90, 24)
MirrorBtn.Position = UDim2.new(1, -260, 0, 7)
MirrorBtn.BackgroundColor3 = Color3.fromRGB(107, 33, 168)
MirrorBtn.Font = Enum.Font.GothamBold
MirrorBtn.Text = "INSPECT: ON"
MirrorBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
MirrorBtn.TextSize = 9
MirrorBtn.Parent = Header
Instance.new("UICorner", MirrorBtn).CornerRadius = UDim.new(0, 6)

MirrorBtn.MouseButton1Click:Connect(function()
    CoreGuiMirrorEnabled = not CoreGuiMirrorEnabled
    MirrorBtn.Text = CoreGuiMirrorEnabled and "INSPECT: ON" or "INSPECT: OFF"
    MirrorBtn.BackgroundColor3 = CoreGuiMirrorEnabled and Color3.fromRGB(107, 33, 168) or Color3.fromRGB(40, 34, 58)
    RefreshCoreGuiVisuals()
end)

local ResetBtn = Instance.new("TextButton")
ResetBtn.Size = UDim2.fromOffset(82, 24)
ResetBtn.Position = UDim2.new(1, -162, 0, 7)
ResetBtn.BackgroundColor3 = Color3.fromRGB(59, 30, 102)
ResetBtn.Font = Enum.Font.GothamBold
ResetBtn.Text = "RESET ALL"
ResetBtn.TextColor3 = Color3.fromRGB(243, 232, 255)
ResetBtn.TextSize = 9
ResetBtn.Parent = Header
Instance.new("UICorner", ResetBtn).CornerRadius = UDim.new(0, 6)

local UnloadBtn = Instance.new("TextButton")
UnloadBtn.Size = UDim2.fromOffset(64, 24)
UnloadBtn.Position = UDim2.new(1, -72, 0, 7)
UnloadBtn.BackgroundColor3 = Color3.fromRGB(153, 27, 27)
UnloadBtn.Font = Enum.Font.GothamBlack
UnloadBtn.Text = "UNLOAD"
UnloadBtn.TextColor3 = Color3.fromRGB(254, 202, 202)
UnloadBtn.TextSize = 9
UnloadBtn.Parent = Header
Instance.new("UICorner", UnloadBtn).CornerRadius = UDim.new(0, 6)

--// Search & Sort Bar
local SearchFrame = Instance.new("Frame")
SearchFrame.Size = UDim2.new(1, -24, 0, 34)
SearchFrame.Position = UDim2.fromOffset(12, 46)
SearchFrame.BackgroundColor3 = Color3.fromRGB(22, 17, 38)
SearchFrame.BorderSizePixel = 0
SearchFrame.ZIndex = 5
SearchFrame.Parent = MainFrame
Instance.new("UICorner", SearchFrame).CornerRadius = UDim.new(0, 7)
local sStroke = Instance.new("UIStroke", SearchFrame)
sStroke.Color = Color3.fromRGB(76, 45, 128)
sStroke.Thickness = 1

local SearchBox = Instance.new("TextBox")
SearchBox.Size = UDim2.new(1, -304, 1, 0)
SearchBox.Position = UDim2.fromOffset(10, 0)
SearchBox.BackgroundTransparency = 1
SearchBox.Font = Enum.Font.Gotham
SearchBox.PlaceholderText = "Cari item LARP / pecahan tubuh (cth: korblox deathwalker, frozen horns, dominus)..."
SearchBox.PlaceholderColor3 = Color3.fromRGB(130, 118, 160)
SearchBox.Text = ""
SearchBox.TextColor3 = Color3.fromRGB(245, 240, 255)
SearchBox.TextSize = 11
SearchBox.ClearTextOnFocus = false
SearchBox.TextXAlignment = Enum.TextXAlignment.Left
SearchBox.ZIndex = 6
SearchBox.Parent = SearchFrame

local SortBtn = Instance.new("TextButton")
SortBtn.Size = UDim2.fromOffset(152, 24)
SortBtn.Position = UDim2.new(1, -288, 0, 5)
SortBtn.BackgroundColor3 = Color3.fromRGB(46, 26, 78)
SortBtn.Font = Enum.Font.GothamBold
SortBtn.Text = "SORT: POPULAR ▾"
SortBtn.TextColor3 = Color3.fromRGB(233, 213, 255)
SortBtn.TextSize = 9
SortBtn.ZIndex = 6
SortBtn.Parent = SearchFrame
Instance.new("UICorner", SortBtn).CornerRadius = UDim.new(0, 5)

local SortMenu = Instance.new("Frame")
SortMenu.Name = "SortDropdown"
SortMenu.Size = UDim2.fromOffset(162, #SortModes * 26 + 8)
SortMenu.Position = UDim2.new(1, -300, 0, 82)
SortMenu.BackgroundColor3 = Color3.fromRGB(24, 18, 44)
SortMenu.BorderSizePixel = 0
SortMenu.Visible = false
SortMenu.ZIndex = 20
SortMenu.Parent = MainFrame
Instance.new("UICorner", SortMenu).CornerRadius = UDim.new(0, 7)
local smStroke = Instance.new("UIStroke", SortMenu)
smStroke.Color = Color3.fromRGB(147, 51, 234)
smStroke.Thickness = 1.2

local smPad = Instance.new("UIPadding", SortMenu)
smPad.PaddingTop = UDim.new(0, 4)
smPad.PaddingLeft = UDim.new(0, 4)
smPad.PaddingRight = UDim.new(0, 4)

local smLayout = Instance.new("UIListLayout", SortMenu)
smLayout.Padding = UDim.new(0, 2)

SortBtn.MouseButton1Click:Connect(function()
    SortMenu.Visible = not SortMenu.Visible
end)

local SearchBtn = Instance.new("TextButton")
SearchBtn.Size = UDim2.fromOffset(66, 24)
SearchBtn.Position = UDim2.new(1, -130, 0, 5)
SearchBtn.BackgroundColor3 = Color3.fromRGB(147, 51, 234)
SearchBtn.Font = Enum.Font.GothamBold
SearchBtn.Text = "SEARCH"
SearchBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
SearchBtn.TextSize = 10
SearchBtn.ZIndex = 6
SearchBtn.Parent = SearchFrame
Instance.new("UICorner", SearchBtn).CornerRadius = UDim.new(0, 5)

local ClearBtn = Instance.new("TextButton")
ClearBtn.Size = UDim2.fromOffset(54, 24)
ClearBtn.Position = UDim2.new(1, -60, 0, 5)
ClearBtn.BackgroundColor3 = Color3.fromRGB(38, 31, 58)
ClearBtn.Font = Enum.Font.GothamBold
ClearBtn.Text = "CLEAR"
ClearBtn.TextColor3 = Color3.fromRGB(200, 190, 225)
ClearBtn.TextSize = 10
ClearBtn.ZIndex = 6
ClearBtn.Parent = SearchFrame
Instance.new("UICorner", ClearBtn).CornerRadius = UDim.new(0, 5)

--// Category Tabs
local TabBar = Instance.new("ScrollingFrame")
TabBar.Size = UDim2.new(1, -24, 0, 30)
TabBar.Position = UDim2.fromOffset(12, 86)
TabBar.BackgroundTransparency = 1
TabBar.ScrollBarThickness = 0
TabBar.CanvasSize = UDim2.new(0, 770, 0, 0)
TabBar.Parent = MainFrame

local TabLayout = Instance.new("UIListLayout", TabBar)
TabLayout.FillDirection = Enum.FillDirection.Horizontal
TabLayout.Padding = UDim.new(0, 6)

local Categories = {"ALL ITEMS", "LIMITED", "HAIR", "ACCESSORY", "SHIRT", "PANTS", "FACE", "BODY", "EQUIPPED"}
local TabButtons = {}

--// Scrollable Grid
local ScrollGrid = Instance.new("ScrollingFrame")
ScrollGrid.Size = UDim2.new(1, -24, 1, -154)
ScrollGrid.Position = UDim2.fromOffset(12, 120)
ScrollGrid.BackgroundColor3 = Color3.fromRGB(18, 14, 30)
ScrollGrid.BorderSizePixel = 0
ScrollGrid.ScrollBarThickness = 6
ScrollGrid.ScrollBarImageColor3 = Color3.fromRGB(147, 51, 234)
ScrollGrid.CanvasSize = UDim2.new(0, 0, 0, 0)
ScrollGrid.Parent = MainFrame
Instance.new("UICorner", ScrollGrid).CornerRadius = UDim.new(0, 8)

local GridPadding = Instance.new("UIPadding", ScrollGrid)
GridPadding.PaddingTop = UDim.new(0, 8)
GridPadding.PaddingBottom = UDim.new(0, 8)
GridPadding.PaddingLeft = UDim.new(0, 8)
GridPadding.PaddingRight = UDim.new(0, 8)

local GridLayout = Instance.new("UIGridLayout", ScrollGrid)
GridLayout.CellSize = UDim2.fromOffset(161, 186)
GridLayout.CellPadding = UDim2.fromOffset(8, 8)
GridLayout.SortOrder = Enum.SortOrder.LayoutOrder

Bind(GridLayout:GetPropertyChangedSignal("AbsoluteContentSize"), function()
    ScrollGrid.CanvasSize = UDim2.fromOffset(0, GridLayout.AbsoluteContentSize.Y + 18)
end)

local StatusFooter = Instance.new("TextLabel")
StatusFooter.Size = UDim2.new(1, -24, 0, 22)
StatusFooter.Position = UDim2.new(0, 12, 1, -28)
StatusFooter.BackgroundColor3 = Color3.fromRGB(24, 18, 42)
StatusFooter.Font = Enum.Font.GothamBold
StatusFooter.Text = "SCROLL DOWN FOR MORE ITEMS  •  [R-ALT] HIDE / SHOW MENU"
StatusFooter.TextColor3 = Color3.fromRGB(190, 175, 225)
StatusFooter.TextSize = 9
StatusFooter.Parent = MainFrame
Instance.new("UICorner", StatusFooter).CornerRadius = UDim.new(0, 6)
StatusFooterRef = StatusFooter

local function ApplySortToList(list)
    local mode = ActiveSortMode.Id
    if mode == "POPULAR" then return list end

    local sorted = {}
    for i, v in ipairs(list) do sorted[i] = v end

    table.sort(sorted, function(a, b)
        local pA = tonumber(a.Price) or 0
        local pB = tonumber(b.Price) or 0
        local nA = string.lower(a.Name or "")
        local nB = string.lower(b.Name or "")

        if mode == "ROBUX_DESC" then
            if pA ~= pB then return pA > pB end
            return nA < nB
        elseif mode == "ROBUX_ASC" then
            if pA ~= pB then return pA < pB end
            return nA < nB
        elseif mode == "NAME_ASC" then
            return nA < nB
        elseif mode == "NAME_DESC" then
            return nA > nB
        end
        return false
    end)

    return sorted
end

local function IsLocalEquipped(item)
    local key = tostring(item.Id)
    if item.Kind == "Accessory" then
        return LocalOutfit.Accessories[key] ~= nil
    elseif item.Kind == "Shirt" then
        return LocalOutfit.Shirt ~= nil and tostring(LocalOutfit.Shirt.Id) == key
    elseif item.Kind == "Pants" then
        return LocalOutfit.Pants ~= nil and tostring(LocalOutfit.Pants.Id) == key
    elseif item.Kind == "Face" then
        return LocalOutfit.Face ~= nil and tostring(LocalOutfit.Face.Id) == key
    elseif item.Kind == "BodyPart" then
        local slot = item.Slot or "Torso"
        return LocalOutfit.BodyParts[slot] ~= nil and tostring(LocalOutfit.BodyParts[slot].Id) == key
    end
    return false
end

local function CountLocalEquipped()
    local total = 0
    for _ in pairs(LocalOutfit.Accessories) do total += 1 end
    if LocalOutfit.Shirt then total += 1 end
    if LocalOutfit.Pants then total += 1 end
    if LocalOutfit.Face then total += 1 end
    for _ in pairs(LocalOutfit.BodyParts) do total += 1 end
    return total
end

local function UpdateTabStyles()
    for cat, btn in pairs(TabButtons) do
        local isSelected = (cat == ActiveCategory)
        if cat == "EQUIPPED" then
            btn.Text = string.format("EQUIPPED (%d)", CountLocalEquipped())
        end
        btn.BackgroundColor3 = isSelected and Color3.fromRGB(147, 51, 234) or Color3.fromRGB(26, 20, 44)
        btn.TextColor3 = isSelected and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(190, 175, 225)
    end
end

local ActiveCardRefs = {}

local function RefreshAllCardStatesInPlace()
    for _, entry in ipairs(ActiveCardRefs) do
        if entry.Stroke and entry.Stroke.Parent and entry.Button and entry.Button.Parent then
            local eq = IsLocalEquipped(entry.Item)
            entry.Stroke.Thickness = eq and 1.6 or 1
            entry.Stroke.Color = eq and Color3.fromRGB(219, 39, 119) or Color3.fromRGB(52, 40, 82)
            entry.Button.BackgroundColor3 = eq and Color3.fromRGB(190, 24, 93) or Color3.fromRGB(126, 34, 206)
            entry.Button.Text = eq and "UNEQUIP" or "EQUIP"
        end
    end
end

local RenderGrid

local function ToggleEquipLocalItem(item)
    local char = LocalPlayer.Character
    if not char then return end
    local uid = LocalPlayer.UserId
    local key = tostring(item.Id)
    local equipped = IsLocalEquipped(item)

    if item.Kind == "Accessory" then
        if equipped then
            LocalOutfit.Accessories[key] = nil
            NextOpToken(uid, "acc_" .. key)
            RemoveAccessoryFromChar(char, item.Id)
        else
            LocalOutfit.Accessories[key] = item
            ApplyAccessoryAsync(uid, char, item.Id)
        end
    elseif item.Kind == "Shirt" then
        if equipped then
            LocalOutfit.Shirt = nil
            ApplyClothingAsync(uid, char, "Shirt", nil)
        else
            LocalOutfit.Shirt = item
            ApplyClothingAsync(uid, char, "Shirt", item.Id)
        end
    elseif item.Kind == "Pants" then
        if equipped then
            LocalOutfit.Pants = nil
            ApplyClothingAsync(uid, char, "Pants", nil)
        else
            LocalOutfit.Pants = item
            ApplyClothingAsync(uid, char, "Pants", item.Id)
        end
    elseif item.Kind == "Face" then
        if equipped then
            LocalOutfit.Face = nil
            ApplyFaceAsync(uid, char, nil)
        else
            LocalOutfit.Face = item
            ApplyFaceAsync(uid, char, item.Id)
        end
    elseif item.Kind == "BodyPart" then
        local slot = item.Slot or "Torso"
        if equipped then
            LocalOutfit.BodyParts[slot] = nil
            ApplyBodyPartAsync(uid, char, slot, nil)
        else
            LocalOutfit.BodyParts[slot] = item
            ApplyBodyPartAsync(uid, char, slot, item.Id)
        end
    end

    UpdateTabStyles()
    if ActiveCategory == "EQUIPPED" then
        RenderGrid()
    else
        RefreshAllCardStatesInPlace()
    end

    BroadcastLocalOutfit(true)
    task.delay(0.25, function()
        if not ScriptUnloaded then
            RefreshCoreGuiVisuals()
        end
    end)
end

RenderGrid = function()
    if ScriptUnloaded then return end
    table.clear(ActiveCardRefs)
    for _, child in ipairs(ScrollGrid:GetChildren()) do
        if child:IsA("Frame") then
            child:Destroy()
        end
    end

    local sourceList = CurrentItems
    if ActiveCategory == "EQUIPPED" then
        sourceList = {}
        for _, v in pairs(LocalOutfit.Accessories) do table.insert(sourceList, v) end
        if LocalOutfit.Shirt then table.insert(sourceList, LocalOutfit.Shirt) end
        if LocalOutfit.Pants then table.insert(sourceList, LocalOutfit.Pants) end
        if LocalOutfit.Face then table.insert(sourceList, LocalOutfit.Face) end
        for _, v in pairs(LocalOutfit.BodyParts) do table.insert(sourceList, v) end
    end

    local displayList = ApplySortToList(sourceList)

    for idx, item in ipairs(displayList) do
        local equipped = IsLocalEquipped(item)
        local Card = Instance.new("Frame")
        Card.LayoutOrder = idx
        Card.BackgroundColor3 = Color3.fromRGB(25, 20, 42)
        Card.BorderSizePixel = 0
        Card.Parent = ScrollGrid
        Instance.new("UICorner", Card).CornerRadius = UDim.new(0, 8)

        local cStroke = Instance.new("UIStroke", Card)
        cStroke.Thickness = equipped and 1.6 or 1
        cStroke.Color = equipped and Color3.fromRGB(219, 39, 119) or Color3.fromRGB(52, 40, 82)

        local ThumbBg = Instance.new("Frame")
        ThumbBg.Size = UDim2.new(1, -12, 0, 96)
        ThumbBg.Position = UDim2.fromOffset(6, 6)
        ThumbBg.BackgroundColor3 = Color3.fromRGB(16, 13, 28)
        ThumbBg.BorderSizePixel = 0
        ThumbBg.Parent = Card
        Instance.new("UICorner", ThumbBg).CornerRadius = UDim.new(0, 6)

        local ThumbImg = Instance.new("ImageLabel")
        ThumbImg.Size = UDim2.new(1, -8, 1, -8)
        ThumbImg.Position = UDim2.fromOffset(4, 4)
        ThumbImg.BackgroundTransparency = 1
        ThumbImg.ScaleType = Enum.ScaleType.Fit
        ThumbImg.Image = string.format("rbxthumb://type=Asset&id=%d&w=150&h=150", item.Id)
        ThumbImg.Parent = ThumbBg

        local TagBadge = Instance.new("TextLabel")
        TagBadge.Size = UDim2.fromOffset(50, 15)
        TagBadge.Position = UDim2.fromOffset(4, 4)
        TagBadge.BackgroundColor3 = Color3.fromRGB(46, 26, 78)
        TagBadge.Font = Enum.Font.GothamBlack
        TagBadge.Text = item.Tag or item.Kind:upper()
        TagBadge.TextColor3 = Color3.fromRGB(216, 180, 254)
        TagBadge.TextSize = 8
        TagBadge.Parent = ThumbBg
        Instance.new("UICorner", TagBadge).CornerRadius = UDim.new(0, 4)

        local PriceBadge = Instance.new("TextLabel")
        PriceBadge.Size = UDim2.fromOffset(62, 15)
        PriceBadge.Position = UDim2.new(1, -66, 0, 4)
        PriceBadge.BackgroundColor3 = Color3.fromRGB(28, 22, 48)
        PriceBadge.Font = Enum.Font.GothamBold
        PriceBadge.Text = FormatCompactRobux(item.Price)
        PriceBadge.TextColor3 = (item.Price and item.Price > 0) and Color3.fromRGB(134, 239, 172) or Color3.fromRGB(190, 180, 215)
        PriceBadge.TextSize = 8
        PriceBadge.Parent = ThumbBg
        Instance.new("UICorner", PriceBadge).CornerRadius = UDim.new(0, 4)

        local ItemName = Instance.new("TextLabel")
        ItemName.Size = UDim2.new(1, -12, 0, 34)
        ItemName.Position = UDim2.fromOffset(6, 106)
        ItemName.BackgroundTransparency = 1
        ItemName.Font = Enum.Font.GothamBold
        ItemName.Text = item.Name
        ItemName.TextColor3 = Color3.fromRGB(240, 234, 255)
        ItemName.TextSize = 10
        ItemName.TextWrapped = true
        ItemName.TextTruncate = Enum.TextTruncate.AtEnd
        ItemName.TextYAlignment = Enum.TextYAlignment.Top
        ItemName.Parent = Card

        local ActionBtn = Instance.new("TextButton")
        ActionBtn.Size = UDim2.new(1, -12, 0, 26)
        ActionBtn.Position = UDim2.new(0, 6, 1, -32)
        ActionBtn.BackgroundColor3 = equipped and Color3.fromRGB(190, 24, 93) or Color3.fromRGB(126, 34, 206)
        ActionBtn.Font = Enum.Font.GothamBlack
        ActionBtn.Text = equipped and "UNEQUIP" or "EQUIP"
        ActionBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
        ActionBtn.TextSize = 10
        ActionBtn.Parent = Card
        Instance.new("UICorner", ActionBtn).CornerRadius = UDim.new(0, 6)

        table.insert(ActiveCardRefs, {Item = item, Stroke = cStroke, Button = ActionBtn})

        ActionBtn.MouseButton1Click:Connect(function()
            if ScriptUnloaded then return end
            ToggleEquipLocalItem(item)
        end)
    end

    ScrollGrid.CanvasSize = UDim2.fromOffset(0, GridLayout.AbsoluteContentSize.Y + 18)
end

local SeenQueryIds = {}

local function AppendUniqueItem(item)
    if not item or not item.Id or SeenQueryIds[item.Id] then return end
    SeenQueryIds[item.Id] = true
    table.insert(CurrentItems, item)
end

local function FetchCatalogItems(resetList)
    if ScriptUnloaded or IsFetching then return end
    if ActiveCategory == "EQUIPPED" then
        RenderGrid()
        return
    end

    IsFetching = true
    StatusFooter.Text = "LOADING ROBLOX CATALOG..."

    if resetList then
        table.clear(CurrentItems)
        table.clear(SeenQueryIds)
        NextPageCursor = nil
        ScrollGrid.CanvasPosition = Vector2.zero
    end

    local query = string.gsub(SearchBox.Text, "^%s*(.-)%s*$", "%1")
    local numericId = tonumber(query)

    if numericId and resetList then
        task.spawn(function()
            local m = GetItemMarketDetailsAsync(numericId)
            if m and not ExcludedAssetTypes[m.AssetTypeId] then
                local mapped = AssetTypeMap[m.AssetTypeId] or {Kind = "Accessory", Tag = "ASSET"}
                AppendUniqueItem({
                    Id = numericId,
                    Name = m.Name,
                    Kind = mapped.Kind,
                    Slot = mapped.Slot,
                    Tag = mapped.Tag,
                    Price = m.Price
                })
            else
                local pieces = UnpackBundleToPartsAsync(numericId, KnownPrices[tostring(numericId)] or 0)
                for _, p in ipairs(pieces) do
                    AppendUniqueItem(p)
                end
            end
            IsFetching = false
            if not ScriptUnloaded then
                StatusFooter.Text = string.format("LOADED %d ITEMS  •  [R-ALT] HIDE / SHOW MENU", #CurrentItems)
                RenderGrid()
            end
        end)
        return
    end

    task.spawn(function()
        local lowerQ = string.lower(query)

        if resetList then
            for _, p in ipairs(PresetCatalog) do
                local matchCat = (ActiveCategory == "ALL ITEMS" or p.Cat == ActiveCategory)
                local matchQ = (lowerQ == "" or string.find(string.lower(p.Name), lowerQ, 1, true) ~= nil)
                if matchCat and matchQ then
                    AppendUniqueItem(p)
                end
            end
            RenderGrid()
        end

        local baseParams = CategoryApiParams[ActiveCategory] or CategoryApiParams["ALL ITEMS"]
        baseParams = baseParams .. "&SortType=" .. ActiveSortMode.ApiSort
        if query ~= "" then
            baseParams = baseParams .. "&Keyword=" .. UrlEncode(query)
        end
        if NextPageCursor and NextPageCursor ~= "" then
            baseParams = baseParams .. "&Cursor=" .. UrlEncode(NextPageCursor)
        end

        local url = "https://catalog.roblox.com/v1/search/items/details?" .. baseParams
        local response = FetchJsonFromUrl(url)

        if response and type(response.data) == "table" and #response.data > 0 then
            NextPageCursor = response.nextPageCursor
            for _, raw in ipairs(response.data) do
                local id = tonumber(raw.id)
                local rawNameLower = string.lower(raw.name or "")
                local isEmoteKeyword = string.find(rawNameLower, "emote", 1, true) ~= nil

                if id and not isEmoteKeyword then
                    local apiPrice = tonumber(raw.lowestResalePrice) or tonumber(raw.lowestPrice) or tonumber(raw.price) or KnownPrices[tostring(id)] or 0
                    if raw.itemType == "Bundle" then
                        local pieces = UnpackBundleToPartsAsync(id, apiPrice)
                        for _, piece in ipairs(pieces) do
                            AppendUniqueItem(piece)
                        end
                    else
                        local aType = tonumber(raw.assetType)
                        if not ExcludedAssetTypes[aType] then
                            local mapped = AssetTypeMap[aType] or {Kind = "Accessory", Tag = "ITEM"}
                            AppendUniqueItem({
                                Id = id,
                                Name = raw.name or ("Item #" .. id),
                                Kind = mapped.Kind,
                                Slot = mapped.Slot,
                                Tag = mapped.Tag,
                                Price = apiPrice
                            })
                        end
                    end
                end
            end
        elseif resetList and AvatarEditorService then
            pcall(function()
                local params = CatalogSearchParams.new()
                params.SearchKeyword = (query ~= "" and query) or "dominus"
                params.Limit = 30
                local pages = AvatarEditorService:SearchCatalog(params)
                for _, res in ipairs(pages:GetCurrentPage()) do
                    if not ExcludedAssetTypes[res.AssetType] then
                        local mapped = AssetTypeMap[res.AssetType] or {Kind = "Accessory", Tag = "ITEM"}
                        AppendUniqueItem({
                            Id = tonumber(res.Id),
                            Name = res.Name,
                            Kind = mapped.Kind,
                            Slot = mapped.Slot,
                            Tag = mapped.Tag,
                            Price = tonumber(res.Price) or 0
                        })
                    end
                end
            end)
        end

        IsFetching = false
        if not ScriptUnloaded then
            StatusFooter.Text = NextPageCursor
                and string.format("SHOWING %d ITEMS (SCROLL FOR MORE)  •  [R-ALT] HIDE MENU", #CurrentItems)
                or string.format("SHOWING ALL %d ITEMS  •  [R-ALT] HIDE MENU", #CurrentItems)
            RenderGrid()
        end
    end)
end

Bind(ScrollGrid:GetPropertyChangedSignal("CanvasPosition"), function()
    if IsFetching or not NextPageCursor or ActiveCategory == "EQUIPPED" then return end
    local maxScroll = ScrollGrid.CanvasSize.Y.Offset - ScrollGrid.AbsoluteWindowSize.Y
    if maxScroll > 0 and ScrollGrid.CanvasPosition.Y >= (maxScroll - 320) then
        FetchCatalogItems(false)
    end
end)

for idx, mode in ipairs(SortModes) do
    local sItemBtn = Instance.new("TextButton")
    sItemBtn.LayoutOrder = idx
    sItemBtn.Size = UDim2.new(1, 0, 0, 24)
    sItemBtn.BackgroundColor3 = Color3.fromRGB(34, 24, 58)
    sItemBtn.Font = Enum.Font.GothamBold
    sItemBtn.Text = mode.Label
    sItemBtn.TextColor3 = Color3.fromRGB(235, 225, 255)
    sItemBtn.TextSize = 9
    sItemBtn.ZIndex = 21
    sItemBtn.Parent = SortMenu
    Instance.new("UICorner", sItemBtn).CornerRadius = UDim.new(0, 5)

    sItemBtn.MouseButton1Click:Connect(function()
        ActiveSortMode = mode
        SortBtn.Text = "SORT: " .. mode.Label .. " ▾"
        SortMenu.Visible = false
        if ActiveCategory == "EQUIPPED" then
            RenderGrid()
        else
            FetchCatalogItems(true)
        end
    end)
end

for _, cat in ipairs(Categories) do
    local tBtn = Instance.new("TextButton")
    tBtn.Size = UDim2.fromOffset(cat == "EQUIPPED" and 104 or 80, 26)
    tBtn.BackgroundColor3 = Color3.fromRGB(26, 20, 44)
    tBtn.Font = Enum.Font.GothamBold
    tBtn.Text = cat
    tBtn.TextColor3 = Color3.fromRGB(190, 175, 225)
    tBtn.TextSize = 10
    tBtn.Parent = TabBar
    Instance.new("UICorner", tBtn).CornerRadius = UDim.new(0, 6)

    tBtn.MouseButton1Click:Connect(function()
        if ScriptUnloaded then return end
        SortMenu.Visible = false
        ActiveCategory = cat
        UpdateTabStyles()
        if cat == "EQUIPPED" then
            RenderGrid()
        else
            FetchCatalogItems(true)
        end
    end)
    TabButtons[cat] = tBtn
end

SearchBtn.MouseButton1Click:Connect(function()
    SortMenu.Visible = false
    if ActiveCategory == "EQUIPPED" then
        ActiveCategory = "ALL ITEMS"
        UpdateTabStyles()
    end
    FetchCatalogItems(true)
end)

SearchBox.FocusLost:Connect(function(enterPressed)
    if enterPressed and not ScriptUnloaded then
        SortMenu.Visible = false
        if ActiveCategory == "EQUIPPED" then
            ActiveCategory = "ALL ITEMS"
            UpdateTabStyles()
        end
        FetchCatalogItems(true)
    end
end)

ClearBtn.MouseButton1Click:Connect(function()
    SortMenu.Visible = false
    SearchBox.Text = ""
    if ActiveCategory == "EQUIPPED" then
        ActiveCategory = "ALL ITEMS"
        UpdateTabStyles()
    end
    FetchCatalogItems(true)
end)

local function ResetLocalAvatar()
    local char = LocalPlayer.Character
    local uid = LocalPlayer.UserId
    if char then
        for _, item in pairs(LocalOutfit.Accessories) do
            NextOpToken(uid, "acc_" .. tostring(item.Id))
            RemoveAccessoryFromChar(char, item.Id)
        end
        ApplyClothingAsync(uid, char, "Shirt", nil)
        ApplyClothingAsync(uid, char, "Pants", nil)
        ApplyFaceAsync(uid, char, nil)
        for slot in pairs(LocalOutfit.BodyParts) do
            ApplyBodyPartAsync(uid, char, slot, nil)
        end
    end
    table.clear(LocalOutfit.Accessories)
    LocalOutfit.Shirt = nil
    LocalOutfit.Pants = nil
    LocalOutfit.Face = nil
    table.clear(LocalOutfit.BodyParts)

    UpdateTabStyles()
    RenderGrid()
    BroadcastLocalOutfit(true)
    RefreshCoreGuiVisuals()
end

ResetBtn.MouseButton1Click:Connect(ResetLocalAvatar)

local function UnloadScript()
    if ScriptUnloaded then return end
    ResetLocalAvatar()

    for uidStr in pairs(RemoteOutfits) do
        local uid = tonumber(uidStr)
        local plr = uid and Players:GetPlayerByUserId(uid)
        if plr and plr.Character then
            ApplyFullOutfitToPlayer(uid, plr.Character, CreateEmptyOutfitState())
        end
    end
    table.clear(RemoteOutfits)

    for _, vp in pairs(PeopleCardViewports) do
        pcall(function() vp:Destroy() end)
    end
    table.clear(PeopleCardViewports)

    local robloxGui = CoreGui:FindFirstChild("RobloxGui")
    if robloxGui then
        local inspectRoot = robloxGui:FindFirstChild("InspectAndBuy", true) or robloxGui:FindFirstChild("InspectMenu", true)
        CleanupInjectedInspectUI(inspectRoot)
    end

    ScriptUnloaded = true
    for _, c in ipairs(Connections) do
        pcall(function() c:Disconnect() end)
    end
    table.clear(Connections)

    if ScreenGui then
        pcall(function() ScreenGui:Destroy() end)
    end
    _G.NoxouriaIndexCleanup = nil
end

_G.NoxouriaIndexCleanup = UnloadScript
UnloadBtn.MouseButton1Click:Connect(UnloadScript)

Bind(UserInputService.InputBegan, function(input, gp)
    if gp or ScriptUnloaded then return end
    if input.KeyCode == Enum.KeyCode.RightAlt then
        MainFrame.Visible = not MainFrame.Visible
        SortMenu.Visible = false
    end
end)

UpdateTabStyles()
FetchCatalogItems(true)
