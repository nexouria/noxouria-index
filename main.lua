--// NOXOURIA INDEX LARP (v5)
--// Zero-Hook Safe Client Catalog + Native Inspect Menu Merger (Owned + Price + Total Robux)
--// Zero-Lag RAM Cache + People Card 3D Preview + Multiplayer Script-User Sync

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

--// ==========================================
--// HTTP & ROBLOX CATALOG API HELPERS
--// ==========================================
local HttpRequestFn = (type(request) == "function" and request)
    or (type(http_request) == "function" and http_request)
    or (type(syn) == "table" and type(syn.request) == "function" and syn.request)
    or (type(http) == "table" and type(http.request) == "function" and http.request)
    or (type(fluxus) == "table" and type(fluxus.request) == "function" and fluxus.request)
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
        if ok and type(res) == "table" and res.StatusCode and res.StatusCode >= 200 and res.StatusCode < 300 then
            return res.Body
        end
    end
    if (not options.Method or options.Method == "GET") then
        local ok2, body = pcall(function()
            return game:HttpGet(options.Url)
        end)
        if ok2 and body and body ~= "" then
            return body
        end
    end
    return nil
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
    if not body then
        local proxyUrl = string.gsub(url, "https://catalog%.roblox%.com", "https://catalog.roproxy.com")
        proxyUrl = string.gsub(proxyUrl, "https://economy%.roblox%.com", "https://economy.roproxy.com")
        body = HttpRequestRaw({Url = proxyUrl, Method = "GET"})
    end
    if body then
        local ok, data = pcall(function() return HttpService:JSONDecode(body) end)
        if ok and data then return data end
    end
    return nil
end

--// ==========================================
--// MAPPING KATEGORI & METADATA HARGA ROBUX
--// ==========================================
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
}

local CategoryApiParams = {
    POPULAR   = "Category=1&SortType=2&Limit=30",
    LIMITED   = "Category=2&SortType=2&Limit=30",
    HAIR      = "Category=11&Subcategory=20&SortType=2&Limit=30",
    ACCESSORY = "Category=11&Subcategory=19&SortType=2&Limit=30",
    SHIRT     = "Category=3&Subcategory=12&SortType=2&Limit=30",
    PANTS     = "Category=3&Subcategory=14&SortType=2&Limit=30",
    FACE      = "Category=4&Subcategory=10&SortType=2&Limit=30",
    BODY      = "Category=4&Subcategory=37&SortType=2&Limit=30",
}

--// Fallback Harga Estimasi untuk Item Limited / Bundle
local KnownPrices = {
    ["215718515"]  = 950000,    -- Fiery Horns of the Netherworld
    ["74891470"]   = 520000,    -- Frozen Horns of the Frigid Planes
    ["1744060292"] = 185000,    -- Black Iron Horns
    ["21070012"]   = 110000000, -- Dominus Empyreus
    ["48545806"]   = 45000000,  -- Dominus Frigidus
    ["138932314"]  = 32000000,  -- Dominus Aureus
    ["96103379"]   = 25000000,  -- Dominus Infernus
    ["1365767"]    = 2400000,   -- Valkyrie Helm
    ["1402432199"] = 50000,     -- Violet Valkyrie
    ["2830437685"] = 680000,    -- Emerald Valkyrie
    ["124730194"]  = 1150000,   -- Blackvalk
    ["1031429"]    = 14500000,  -- Domino Crown
    ["1285307"]    = 2900000,   -- Sparkle Time Fedora
    ["11748356"]   = 850000,    -- Clockwork's Shades
    ["494291269"]  = 145000,    -- Super Super Happy Face
    ["192"]        = 17000,     -- Korblox Deathspeaker Bundle
    ["139607718"]  = 17000,     -- Korblox Right Leg
    ["201"]        = 31000,     -- Headless Horseman Bundle
    ["134082579"]  = 31000,     -- Headless Head
}

local PresetCatalog = {
    {Id = 215718515,  Name = "Fiery Horns of the Netherworld",    Cat = "LIMITED", Kind = "Accessory", Tag = "HAT",    Price = 950000},
    {Id = 74891470,   Name = "Frozen Horns of the Frigid Planes", Cat = "LIMITED", Kind = "Accessory", Tag = "HAT",    Price = 520000},
    {Id = 1744060292, Name = "Black Iron Horns",                  Cat = "LIMITED", Kind = "Accessory", Tag = "HAT",    Price = 185000},
    {Id = 21070012,   Name = "Dominus Empyreus",                  Cat = "LIMITED", Kind = "Accessory", Tag = "HAT",    Price = 110000000},
    {Id = 48545806,   Name = "Dominus Frigidus",                  Cat = "LIMITED", Kind = "Accessory", Tag = "HAT",    Price = 45000000},
    {Id = 138932314,  Name = "Dominus Aureus",                    Cat = "LIMITED", Kind = "Accessory", Tag = "HAT",    Price = 32000000},
    {Id = 96103379,   Name = "Dominus Infernus",                  Cat = "LIMITED", Kind = "Accessory", Tag = "HAT",    Price = 25000000},
    {Id = 1365767,    Name = "Valkyrie Helm",                     Cat = "LIMITED", Kind = "Accessory", Tag = "HAT",    Price = 2400000},
    {Id = 1402432199, Name = "Violet Valkyrie",                   Cat = "LIMITED", Kind = "Accessory", Tag = "HAT",    Price = 50000},
    {Id = 2830437685, Name = "Emerald Valkyrie",                  Cat = "LIMITED", Kind = "Accessory", Tag = "HAT",    Price = 680000},
    {Id = 124730194,  Name = "Blackvalk",                         Cat = "LIMITED", Kind = "Accessory", Tag = "HAT",    Price = 1150000},
    {Id = 1031429,    Name = "Domino Crown",                      Cat = "LIMITED", Kind = "Accessory", Tag = "HAT",    Price = 14500000},
    {Id = 1285307,    Name = "Sparkle Time Fedora",               Cat = "LIMITED", Kind = "Accessory", Tag = "HAT",    Price = 2900000},
    {Id = 11748356,   Name = "Clockwork's Shades",                Cat = "LIMITED", Kind = "Accessory", Tag = "FACE ACC", Price = 850000},
    {Id = 494291269,  Name = "Super Super Happy Face",            Cat = "FACE",    Kind = "Face",      Tag = "FACE",   Price = 145000},
    {Id = 192,        Name = "Korblox Deathspeaker (Bundle)",     Cat = "BODY",    Kind = "Bundle",    Tag = "BUNDLE", IsBundle = true, Price = 17000},
    {Id = 201,        Name = "Headless Horseman (Bundle)",        Cat = "BODY",    Kind = "Bundle",    Tag = "BUNDLE", IsBundle = true, Price = 31000},
    {Id = 139607718,  Name = "Korblox Deathspeaker Right Leg",    Cat = "BODY",    Kind = "BodyPart",  Slot = "RightLeg", Tag = "R-LEG", Price = 17000},
    {Id = 134082579,  Name = "Headless Head",                     Cat = "BODY",    Kind = "BodyPart",  Slot = "Head",     Tag = "HEAD",  Price = 31000},
}

--// Cache Metadata & Harga Item (Nama, Creator, TypeLabel, Price)
local ItemMetaCache = {} -- ["Asset_123" / "Bundle_192"] = {Id, Name, Creator, TypeLabel, Price, IsBundle}
local MetaFetchLocks = {}

local function GetItemMarketDetailsAsync(id, isBundle)
    id = tonumber(id)
    if not id then return nil end
    local cacheKey = (isBundle and "Bundle_" or "Asset_") .. tostring(id)

    while MetaFetchLocks[cacheKey] do
        task.wait(0.03)
    end
    if ItemMetaCache[cacheKey] then
        return ItemMetaCache[cacheKey]
    end

    MetaFetchLocks[cacheKey] = true

    local meta = {
        Id = id,
        Name = (isBundle and "Bundle #" or "Item #") .. tostring(id),
        Creator = "Roblox",
        TypeLabel = isBundle and "Bundle" or "Accessory",
        Price = KnownPrices[tostring(id)] or 0,
        IsBundle = isBundle == true
    }

    if isBundle then
        local ok, bInfo = pcall(function()
            return AssetService:GetBundleDetailsAsync(id)
        end)
        if ok and bInfo then
            meta.Name = bInfo.Name or meta.Name
            if bInfo.Creator and bInfo.Creator.Name then
                meta.Creator = bInfo.Creator.Name
            end
        end
        local ok2, pInfo = pcall(function()
            return MarketplaceService:GetProductInfo(id, Enum.InfoType.Bundle)
        end)
        if ok2 and pInfo and pInfo.PriceInRobux and pInfo.PriceInRobux > 0 then
            meta.Price = pInfo.PriceInRobux
        end
    else
        local ok, info = pcall(function()
            return MarketplaceService:GetProductInfo(id, Enum.InfoType.Asset)
        end)
        if ok and info then
            meta.Name = info.Name or meta.Name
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
    end

    ItemMetaCache[cacheKey] = meta
    MetaFetchLocks[cacheKey] = nil
    return meta
end

--// Pre-warm metadata preset
task.spawn(function()
    for _, item in ipairs(PresetCatalog) do
        if ScriptUnloaded then break end
        local m = GetItemMarketDetailsAsync(item.Id, item.IsBundle)
        if m then
            item.Name = m.Name
            item.Creator = m.Creator
            item.TypeLabel = m.TypeLabel
            if m.Price > 0 then item.Price = m.Price end
        end
        task.wait(0.05)
    end
end)

local CurrentItems = {}
local NextPageCursor = nil
local IsFetching = false
local ActiveCategory = "POPULAR"

--// ==========================================
--// RAM ASSET CACHE (ANTI-LAG SPIKE)
--// ==========================================
local AssetCache = {}
local FetchingLocks = {}
local BundleCache = {}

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
--// STATE AVATAR (LOKAL & TEMAN SYNC)
--// ==========================================
local function CreateEmptyOutfitState()
    return {
        Accessories = {},
        Shirt = nil,
        Pants = nil,
        Face = nil,
        BodyParts = {},
        Bundles = {}
    }
end

local LocalOutfit = CreateEmptyOutfitState()
local RemoteOutfits = {}
local UserBackups = {}
local PendingTokens = {}

local SyncEnabled = true
local CoreGuiMirrorEnabled = true
local SyncTopic = "noxouria_index_v5_" .. tostring(game.PlaceId) .. "_" .. tostring(game.JobId)

local function CaptureUserBackup(userId, char)
    local uKey = tostring(userId)
    if not char or UserBackups[uKey] then return end
    local shirt = char:FindFirstChildOfClass("Shirt")
    local pants = char:FindFirstChildOfClass("Pants")
    local head = char:FindFirstChild("Head")
    local face = head and head:FindFirstChildOfClass("Decal")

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
--// ENGINE VISUAL CHARACTER (R6 & R15)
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

        local head = char:FindFirstChild("Head")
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

    local head = char:FindFirstChild("Head")
    if not head then return end
    local face = head:FindFirstChildOfClass("Decal") or Instance.new("Decal", head)
    face.Name = "face"
    face.Face = Enum.NormalId.Front

    if not assetId then
        if backup then face.Texture = backup.FaceTexture end
        return
    end

    task.spawn(function()
        local loaded = GetCachedAssetAsync(assetId)
        if not loaded or not IsOpValid(opKey, token) or not char.Parent then
            if loaded then loaded:Destroy() end
            return
        end
        local decal = loaded:IsA("Decal") and loaded or loaded:FindFirstChildOfClass("Decal")
        if decal then
            face.Texture = decal.Texture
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
                local meshPart = r15Folder:FindFirstChild(partName)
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
            for _, obj in ipairs(r6Folder:GetDescendants()) do
                if obj:IsA("CharacterMesh") then
                    obj:Clone().Parent = char
                elseif slot == "Head" and obj:IsA("SpecialMesh") then
                    local head = char:FindFirstChild("Head")
                    if head then
                        local oldMesh = head:FindFirstChildOfClass("SpecialMesh")
                        if oldMesh then oldMesh:Destroy() end
                        obj:Clone().Parent = head
                    end
                end
            end
        end
        container:Destroy()
    end)
end

local function ResolveBundleAssetsAsync(bundleId)
    local bKey = tostring(bundleId)
    if BundleCache[bKey] then return BundleCache[bKey] end

    if bundleId == 201 then
        BundleCache[bKey] = {{Id = 134082579, Kind = "BodyPart", Slot = "Head"}}
        return BundleCache[bKey]
    end

    local resolved = {}
    local ok, details = pcall(function()
        return AssetService:GetBundleDetailsAsync(bundleId)
    end)
    if ok and details and details.Items then
        for _, bItem in ipairs(details.Items) do
            if bItem.Type == "Asset" then
                local infoOk, info = pcall(function()
                    return MarketplaceService:GetProductInfo(bItem.Id, Enum.InfoType.Asset)
                end)
                if infoOk and info then
                    local mapped = AssetTypeMap[info.AssetTypeId]
                    if mapped then
                        table.insert(resolved, {
                            Id = bItem.Id,
                            Kind = mapped.Kind,
                            Slot = mapped.Slot
                        })
                    end
                end
            end
        end
    end
    BundleCache[bKey] = resolved
    return resolved
end

local function ApplyBundleAsync(userId, char, bundleId, equipState)
    if not char then return end
    task.spawn(function()
        local items = ResolveBundleAssetsAsync(bundleId)
        for _, sub in ipairs(items) do
            if ScriptUnloaded or not char.Parent then return end
            if sub.Kind == "BodyPart" and sub.Slot then
                ApplyBodyPartAsync(userId, char, sub.Slot, equipState and sub.Id or nil)
            elseif sub.Kind == "Face" then
                ApplyFaceAsync(userId, char, equipState and sub.Id or nil)
            elseif sub.Kind == "Accessory" then
                if equipState then
                    ApplyAccessoryAsync(userId, char, sub.Id)
                else
                    RemoveAccessoryFromChar(char, sub.Id)
                end
            end
        end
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
    for _, bun in pairs(outfitState.Bundles) do
        ApplyBundleAsync(userId, char, bun.Id, true)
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
    for _, v in pairs(outfit.Bundles) do table.insert(list, v) end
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

--// Helper: Buat Baris Item Gaya Asli Roblox Inspect Menu ("Owned • R$ Price")
local function CreateNativeInspectRow(parentContainer, layoutOrder, itemMeta)
    local row = Instance.new("Frame")
    row.Name = "NoxouriaInjectedInspectRow_" .. tostring(itemMeta.Id)
    row.LayoutOrder = layoutOrder
    row.Size = UDim2.new(1, 0, 0, 74)
    row.BackgroundTransparency = 1
    row.BorderSizePixel = 0
    row.Parent = parentContainer

    --// Kotak Thumbnail Kiri (70x70)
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
    if itemMeta.IsBundle then
        thumbImg.Image = string.format("rbxthumb://type=BundleThumbnail&id=%d&w=150&h=150", itemMeta.Id)
    else
        thumbImg.Image = string.format("rbxthumb://type=Asset&id=%d&w=150&h=150", itemMeta.Id)
    end
    thumbImg.Parent = thumbBox

    --// Teks Kanan (Nama, Kategori • Creator, Owned • Price Robux)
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

--// State Cache untuk Inspect Menu Merger
local LastInspectSignature = ""
local NativeOriginalCache = {} -- [inspectRoot] = {OrigCount, OrigRobux, NativeIds = {[id]=true}}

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

    -- 1. Deteksi Pemain yang Sedang Di-Inspect dari Judul "<Name>'s Avatar"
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
                -- Cari sibling TextLabel angka Robux di baris header Total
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

    -- 2. Sinkronkan Model 3D Avatar di ViewportFrame Inspect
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

    -- 3. Temukan Container Daftar Item Asli di Inspect Menu
    local listContainer = nil
    local nativeRows = {}

    for _, desc in ipairs(inspectRoot:GetDescendants()) do
        if desc:IsA("ImageLabel") and string.sub(desc.Parent and desc.Parent.Name or "", 1, 26) ~= "NoxouriaInjectedInspectRow" then
            local img = desc.Image or ""
            local assetIdStr = string.match(img, "rbxthumb://type=Asset&id=(%d+)")
            if assetIdStr and desc.AbsoluteSize.X >= 45 and desc.AbsoluteSize.X <= 110 then
                -- Naik ke ancestor baris item yang berada di dalam container list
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

    -- 4. Hitung Item Asli + Harga Asli & Gabungkan dengan Item Script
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
                local meta = GetItemMarketDetailsAsync(aid, false)
                local price = meta and meta.Price or 0
                origRobux += price

                -- Tampilkan juga harga Robux pada baris item asli ("Owned • R$ ...")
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
                local meta = GetItemMarketDetailsAsync(sItem.Id, sItem.IsBundle or sItem.Kind == "Bundle")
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

        -- Update Header "Total (X items) • R$ Y"
        if totalItemsLabel and totalItemsLabel.Parent then
            if totalRobuxLabel and totalRobuxLabel.Parent then
                totalItemsLabel.Text = string.format("Total (%d items)", combinedCount)
                totalRobuxLabel.Text = FormatNumber(combinedRobux)
            else
                totalItemsLabel.Text = string.format("Total (%d items)  •  R$ %s", combinedCount, FormatNumber(combinedRobux))
            end
        end

        -- Inject Baris Item Script ke Daftar Inspect (Tanpa Duplikat)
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

    -- 1. Kartu Pemain di Escape -> People -> In this server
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

    -- 2. Menu Inspect Avatar (Gabungan Original + Script Items + Owned + Harga & Total Robux)
    SyncInspectAvatarMenu(robloxGui)
end

task.spawn(function()
    while not ScriptUnloaded do
        pcall(RefreshCoreGuiVisuals)
        task.wait(1.2)
    end
end)

--// ==========================================
--// MULTIPLAYER SYNC SESAMA PENGGUNA SCRIPT
--// ==========================================
local SyncCounterLabel = nil
local LastBroadcastHash = ""

local function SerializeLocalOutfit()
    local accList = {}
    for _, acc in pairs(LocalOutfit.Accessories) do
        table.insert(accList, acc.Id)
    end
    local bodyMap = {}
    for slot, bp in pairs(LocalOutfit.BodyParts) do
        bodyMap[slot] = bp.Id
    end
    local bunList = {}
    for _, bun in pairs(LocalOutfit.Bundles) do
        table.insert(bunList, bun.Id)
    end

    return {
        uid = LocalPlayer.UserId,
        acc = accList,
        shirt = LocalOutfit.Shirt and LocalOutfit.Shirt.Id or nil,
        pants = LocalOutfit.Pants and LocalOutfit.Pants.Id or nil,
        face = LocalOutfit.Face and LocalOutfit.Face.Id or nil,
        body = bodyMap,
        bundles = bunList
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
    if type(payload.bundles) == "table" then
        for _, bId in ipairs(payload.bundles) do
            local id = tonumber(bId)
            if id then
                st.Bundles[tostring(id)] = {Id = id, Kind = "Bundle", IsBundle = true}
            end
        end
    end
    return st
end

local function BroadcastLocalOutfit(force)
    if ScriptUnloaded or not SyncEnabled then return end
    local payload = SerializeLocalOutfit()
    local encoded = HttpService:JSONEncode(payload)
    if not force and encoded == LastBroadcastHash then return end
    LastBroadcastHash = encoded

    task.spawn(function()
        HttpRequestRaw({
            Url = "https://ntfy.sh/" .. SyncTopic,
            Method = "POST",
            Headers = {
                ["Content-Type"] = "application/json",
                ["Title"] = "NoxouriaIndexSync"
            },
            Body = encoded
        })
    end)
end

local function UpdateSyncCounterUI()
    if not SyncCounterLabel then return end
    local count = 0
    for uidStr, entry in pairs(RemoteOutfits) do
        local plr = Players:GetPlayerByUserId(tonumber(uidStr))
        if plr and (os.clock() - entry.LastSeen) < 90 then
            count += 1
        end
    end
    SyncCounterLabel.Text = SyncEnabled and string.format("SYNC: ON (%d USERS)", count) or "SYNC: OFF"
end

local function PollRemoteOutfits()
    if ScriptUnloaded or not SyncEnabled then return end
    local body = HttpRequestRaw({
        Url = "https://ntfy.sh/" .. SyncTopic .. "/json?poll=1&since=45s",
        Method = "GET"
    })
    if not body or body == "" then return end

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

                        if (not prev or prev.Hash ~= newHash) and plr.Character then
                            ApplyFullOutfitToPlayer(uid, plr.Character, RemoteOutfits[uKey].Outfit)
                        end
                        if isNewUser then
                            BroadcastLocalOutfit(true)
                        end
                    end
                end
            end
        end
    end
    UpdateSyncCounterUI()
end

task.spawn(function()
    task.wait(1)
    BroadcastLocalOutfit(true)
    while not ScriptUnloaded do
        if SyncEnabled then
            pcall(PollRemoteOutfits)
        end
        task.wait(2.8)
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
--// UI KATALOG (NOXOURIA INDEX LARP)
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
MainFrame.Size = UDim2.fromOffset(700, 480)
MainFrame.Position = UDim2.new(0.5, -350, 0.5, -240)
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
TitleLbl.Size = UDim2.new(0, 245, 1, 0)
TitleLbl.Position = UDim2.fromOffset(14, 0)
TitleLbl.BackgroundTransparency = 1
TitleLbl.Font = Enum.Font.GothamBlack
TitleLbl.Text = "NOXOURIA INDEX LARP"
TitleLbl.TextColor3 = Color3.fromRGB(216, 180, 254)
TitleLbl.TextSize = 13
TitleLbl.TextXAlignment = Enum.TextXAlignment.Left
TitleLbl.Parent = Header

local SyncBtn = Instance.new("TextButton")
SyncBtn.Size = UDim2.fromOffset(122, 24)
SyncBtn.Position = UDim2.new(1, -384, 0, 7)
SyncBtn.BackgroundColor3 = Color3.fromRGB(76, 29, 149)
SyncBtn.Font = Enum.Font.GothamBold
SyncBtn.Text = "SYNC: ON (0 USERS)"
SyncBtn.TextColor3 = Color3.fromRGB(233, 213, 255)
SyncBtn.TextSize = 9
SyncBtn.Parent = Header
Instance.new("UICorner", SyncBtn).CornerRadius = UDim.new(0, 6)
SyncCounterLabel = SyncBtn

SyncBtn.MouseButton1Click:Connect(function()
    SyncEnabled = not SyncEnabled
    SyncBtn.BackgroundColor3 = SyncEnabled and Color3.fromRGB(76, 29, 149) or Color3.fromRGB(40, 34, 58)
    UpdateSyncCounterUI()
    if SyncEnabled then
        BroadcastLocalOutfit(true)
    end
end)

local MirrorBtn = Instance.new("TextButton")
MirrorBtn.Size = UDim2.fromOffset(92, 24)
MirrorBtn.Position = UDim2.new(1, -256, 0, 7)
MirrorBtn.BackgroundColor3 = Color3.fromRGB(107, 33, 168)
MirrorBtn.Font = Enum.Font.GothamBold
MirrorBtn.Text = "PEOPLE: ON"
MirrorBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
MirrorBtn.TextSize = 9
MirrorBtn.Parent = Header
Instance.new("UICorner", MirrorBtn).CornerRadius = UDim.new(0, 6)

MirrorBtn.MouseButton1Click:Connect(function()
    CoreGuiMirrorEnabled = not CoreGuiMirrorEnabled
    MirrorBtn.Text = CoreGuiMirrorEnabled and "PEOPLE: ON" or "PEOPLE: OFF"
    MirrorBtn.BackgroundColor3 = CoreGuiMirrorEnabled and Color3.fromRGB(107, 33, 168) or Color3.fromRGB(40, 34, 58)
    RefreshCoreGuiVisuals()
end)

local ResetBtn = Instance.new("TextButton")
ResetBtn.Size = UDim2.fromOffset(84, 24)
ResetBtn.Position = UDim2.new(1, -158, 0, 7)
ResetBtn.BackgroundColor3 = Color3.fromRGB(59, 30, 102)
ResetBtn.Font = Enum.Font.GothamBold
ResetBtn.Text = "RESET ALL"
ResetBtn.TextColor3 = Color3.fromRGB(243, 232, 255)
ResetBtn.TextSize = 9
ResetBtn.Parent = Header
Instance.new("UICorner", ResetBtn).CornerRadius = UDim.new(0, 6)

local UnloadBtn = Instance.new("TextButton")
UnloadBtn.Size = UDim2.fromOffset(62, 24)
UnloadBtn.Position = UDim2.new(1, -68, 0, 7)
UnloadBtn.BackgroundColor3 = Color3.fromRGB(153, 27, 27)
UnloadBtn.Font = Enum.Font.GothamBlack
UnloadBtn.Text = "UNLOAD"
UnloadBtn.TextColor3 = Color3.fromRGB(254, 202, 202)
UnloadBtn.TextSize = 9
UnloadBtn.Parent = Header
Instance.new("UICorner", UnloadBtn).CornerRadius = UDim.new(0, 6)

--// Search Bar
local SearchFrame = Instance.new("Frame")
SearchFrame.Size = UDim2.new(1, -24, 0, 32)
SearchFrame.Position = UDim2.fromOffset(12, 46)
SearchFrame.BackgroundColor3 = Color3.fromRGB(22, 17, 38)
SearchFrame.BorderSizePixel = 0
SearchFrame.Parent = MainFrame
Instance.new("UICorner", SearchFrame).CornerRadius = UDim.new(0, 7)
local sStroke = Instance.new("UIStroke", SearchFrame)
sStroke.Color = Color3.fromRGB(76, 45, 128)
sStroke.Thickness = 1

local SearchBox = Instance.new("TextBox")
SearchBox.Size = UDim2.new(1, -148, 1, 0)
SearchBox.Position = UDim2.fromOffset(10, 0)
SearchBox.BackgroundTransparency = 1
SearchBox.Font = Enum.Font.Gotham
SearchBox.PlaceholderText = "Cari semua item Roblox (cth: ice valkyrie, dominus, black hair, katana) atau Asset ID..."
SearchBox.PlaceholderColor3 = Color3.fromRGB(130, 118, 160)
SearchBox.Text = ""
SearchBox.TextColor3 = Color3.fromRGB(245, 240, 255)
SearchBox.TextSize = 11
SearchBox.ClearTextOnFocus = false
SearchBox.TextXAlignment = Enum.TextXAlignment.Left
SearchBox.Parent = SearchFrame

local SearchBtn = Instance.new("TextButton")
SearchBtn.Size = UDim2.fromOffset(66, 24)
SearchBtn.Position = UDim2.new(1, -134, 0, 4)
SearchBtn.BackgroundColor3 = Color3.fromRGB(147, 51, 234)
SearchBtn.Font = Enum.Font.GothamBold
SearchBtn.Text = "SEARCH"
SearchBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
SearchBtn.TextSize = 10
SearchBtn.Parent = SearchFrame
Instance.new("UICorner", SearchBtn).CornerRadius = UDim.new(0, 5)

local ClearBtn = Instance.new("TextButton")
ClearBtn.Size = UDim2.fromOffset(58, 24)
ClearBtn.Position = UDim2.new(1, -64, 0, 4)
ClearBtn.BackgroundColor3 = Color3.fromRGB(38, 31, 58)
ClearBtn.Font = Enum.Font.GothamBold
ClearBtn.Text = "CLEAR"
ClearBtn.TextColor3 = Color3.fromRGB(200, 190, 225)
ClearBtn.TextSize = 10
ClearBtn.Parent = SearchFrame
Instance.new("UICorner", ClearBtn).CornerRadius = UDim.new(0, 5)

--// Category Tabs
local TabBar = Instance.new("ScrollingFrame")
TabBar.Size = UDim2.new(1, -24, 0, 30)
TabBar.Position = UDim2.fromOffset(12, 84)
TabBar.BackgroundTransparency = 1
TabBar.ScrollBarThickness = 0
TabBar.CanvasSize = UDim2.new(0, 760, 0, 0)
TabBar.Parent = MainFrame

local TabLayout = Instance.new("UIListLayout", TabBar)
TabLayout.FillDirection = Enum.FillDirection.Horizontal
TabLayout.Padding = UDim.new(0, 6)

local Categories = {"POPULAR", "LIMITED", "HAIR", "ACCESSORY", "SHIRT", "PANTS", "FACE", "BODY", "EQUIPPED"}
local TabButtons = {}

--// Scrollable Grid
local ScrollGrid = Instance.new("ScrollingFrame")
ScrollGrid.Size = UDim2.new(1, -24, 1, -158)
ScrollGrid.Position = UDim2.fromOffset(12, 118)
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
GridLayout.CellSize = UDim2.fromOffset(156, 178)
GridLayout.CellPadding = UDim2.fromOffset(8, 8)
GridLayout.SortOrder = Enum.SortOrder.LayoutOrder

Bind(GridLayout:GetPropertyChangedSignal("AbsoluteContentSize"), function()
    ScrollGrid.CanvasSize = UDim2.fromOffset(0, GridLayout.AbsoluteContentSize.Y + 18)
end)

local LoadMoreBtn = Instance.new("TextButton")
LoadMoreBtn.Size = UDim2.new(1, -24, 0, 28)
LoadMoreBtn.Position = UDim2.new(0, 12, 1, -34)
LoadMoreBtn.BackgroundColor3 = Color3.fromRGB(36, 24, 64)
LoadMoreBtn.Font = Enum.Font.GothamBlack
LoadMoreBtn.Text = "LOAD MORE CATALOG ITEMS  |  [R-ALT] HIDE MENU"
LoadMoreBtn.TextColor3 = Color3.fromRGB(216, 180, 254)
LoadMoreBtn.TextSize = 10
LoadMoreBtn.Parent = MainFrame
Instance.new("UICorner", LoadMoreBtn).CornerRadius = UDim.new(0, 6)
local lmStroke = Instance.new("UIStroke", LoadMoreBtn)
lmStroke.Color = Color3.fromRGB(126, 34, 206)
lmStroke.Thickness = 1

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
    elseif item.Kind == "Bundle" then
        return LocalOutfit.Bundles[key] ~= nil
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
    for _ in pairs(LocalOutfit.Bundles) do total += 1 end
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
    elseif item.Kind == "Bundle" then
        if equipped then
            LocalOutfit.Bundles[key] = nil
            ApplyBundleAsync(uid, char, item.Id, false)
        else
            LocalOutfit.Bundles[key] = item
            ApplyBundleAsync(uid, char, item.Id, true)
        end
    end

    UpdateTabStyles()
    if ActiveCategory == "EQUIPPED" then
        RenderGrid()
    else
        RefreshAllCardStatesInPlace()
    end

    task.delay(0.35, function()
        if not ScriptUnloaded then
            BroadcastLocalOutfit(false)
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
        for _, v in pairs(LocalOutfit.Bundles) do table.insert(sourceList, v) end
    end

    for idx, item in ipairs(sourceList) do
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
        if item.IsBundle or item.Kind == "Bundle" then
            ThumbImg.Image = string.format("rbxthumb://type=BundleThumbnail&id=%d&w=150&h=150", item.Id)
        else
            ThumbImg.Image = string.format("rbxthumb://type=Asset&id=%d&w=150&h=150", item.Id)
        end
        ThumbImg.Parent = ThumbBg

        local TagBadge = Instance.new("TextLabel")
        TagBadge.Size = UDim2.fromOffset(52, 15)
        TagBadge.Position = UDim2.fromOffset(4, 4)
        TagBadge.BackgroundColor3 = Color3.fromRGB(46, 26, 78)
        TagBadge.Font = Enum.Font.GothamBlack
        TagBadge.Text = item.Tag or item.Kind:upper()
        TagBadge.TextColor3 = Color3.fromRGB(216, 180, 254)
        TagBadge.TextSize = 8
        TagBadge.Parent = ThumbBg
        Instance.new("UICorner", TagBadge).CornerRadius = UDim.new(0, 4)

        local ItemName = Instance.new("TextLabel")
        ItemName.Size = UDim2.new(1, -12, 0, 32)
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

--// Query Katalog Roblox Live
local function FetchCatalogItems(resetList)
    if ScriptUnloaded or IsFetching then return end
    if ActiveCategory == "EQUIPPED" then
        RenderGrid()
        return
    end

    IsFetching = true
    LoadMoreBtn.Text = "LOADING ROBLOX CATALOG..."

    if resetList then
        table.clear(CurrentItems)
        NextPageCursor = nil
        ScrollGrid.CanvasPosition = Vector2.zero
    end

    local query = string.gsub(SearchBox.Text, "^%s*(.-)%s*$", "%1")
    local numericId = tonumber(query)

    if numericId and resetList then
        task.spawn(function()
            local infoOk, info = pcall(function()
                return MarketplaceService:GetProductInfo(numericId, Enum.InfoType.Asset)
            end)
            if infoOk and info then
                local mapped = AssetTypeMap[info.AssetTypeId] or {Kind = "Accessory", Tag = "ASSET"}
                table.insert(CurrentItems, {
                    Id = numericId,
                    Name = info.Name or ("Asset #" .. numericId),
                    Kind = mapped.Kind,
                    Slot = mapped.Slot,
                    Tag = mapped.Tag,
                    Price = info.PriceInRobux or KnownPrices[tostring(numericId)] or 0
                })
            else
                local bOk, bInfo = pcall(function()
                    return AssetService:GetBundleDetailsAsync(numericId)
                end)
                if bOk and bInfo then
                    table.insert(CurrentItems, {
                        Id = numericId,
                        Name = bInfo.Name or ("Bundle #" .. numericId),
                        Kind = "Bundle",
                        Tag = "BUNDLE",
                        IsBundle = true,
                        Price = KnownPrices[tostring(numericId)] or 0
                    })
                end
            end
            IsFetching = false
            if not ScriptUnloaded then
                LoadMoreBtn.Text = "ASSET ID LOADED  |  [R-ALT] HIDE MENU"
                RenderGrid()
            end
        end)
        return
    end

    task.spawn(function()
        local baseParams = CategoryApiParams[ActiveCategory] or CategoryApiParams.POPULAR
        if query ~= "" then
            if ActiveCategory == "POPULAR" then
                baseParams = "Category=1&SortType=0&Limit=30"
            end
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
                if id then
                    local apiPrice = tonumber(raw.lowestResalePrice) or tonumber(raw.lowestPrice) or tonumber(raw.price) or KnownPrices[tostring(id)] or 0
                    if raw.itemType == "Bundle" then
                        table.insert(CurrentItems, {
                            Id = id,
                            Name = raw.name or ("Bundle #" .. id),
                            Kind = "Bundle",
                            Tag = "BUNDLE",
                            IsBundle = true,
                            Price = apiPrice
                        })
                    else
                        local mapped = AssetTypeMap[raw.assetType] or {Kind = "Accessory", Tag = "ITEM"}
                        table.insert(CurrentItems, {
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
        elseif resetList then
            local lowerQ = string.lower(query)
            for _, p in ipairs(PresetCatalog) do
                local matchCat = (ActiveCategory == "POPULAR" or p.Cat == ActiveCategory)
                local matchQ = (lowerQ == "" or string.find(string.lower(p.Name), lowerQ, 1, true) ~= nil)
                if matchCat and matchQ then
                    table.insert(CurrentItems, p)
                end
            end
            if AvatarEditorService then
                pcall(function()
                    local params = CatalogSearchParams.new()
                    params.SearchKeyword = (query ~= "" and query) or ActiveCategory:lower()
                    params.Limit = 30
                    local pages = AvatarEditorService:SearchCatalog(params)
                    for _, res in ipairs(pages:GetCurrentPage()) do
                        local mapped = AssetTypeMap[res.AssetType] or {Kind = "Accessory", Tag = "ITEM"}
                        table.insert(CurrentItems, {
                            Id = tonumber(res.Id),
                            Name = res.Name,
                            Kind = mapped.Kind,
                            Slot = mapped.Slot,
                            Tag = mapped.Tag,
                            Price = tonumber(res.Price) or 0
                        })
                    end
                end)
            end
        end

        IsFetching = false
        if not ScriptUnloaded then
            LoadMoreBtn.Text = NextPageCursor
                and string.format("LOAD MORE ITEMS (%d LOADED)  |  [R-ALT] HIDE", #CurrentItems)
                or string.format("ALL ITEMS LOADED (%d)  |  [R-ALT] HIDE", #CurrentItems)
            RenderGrid()
        end
    end)
end

Bind(ScrollGrid:GetPropertyChangedSignal("CanvasPosition"), function()
    if IsFetching or not NextPageCursor or ActiveCategory == "EQUIPPED" then return end
    local maxScroll = ScrollGrid.CanvasSize.Y.Offset - ScrollGrid.AbsoluteWindowSize.Y
    if maxScroll > 0 and ScrollGrid.CanvasPosition.Y >= (maxScroll - 120) then
        FetchCatalogItems(false)
    end
end)

LoadMoreBtn.MouseButton1Click:Connect(function()
    if NextPageCursor then
        FetchCatalogItems(false)
    else
        FetchCatalogItems(true)
    end
end)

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
    if ActiveCategory == "EQUIPPED" then
        ActiveCategory = "POPULAR"
        UpdateTabStyles()
    end
    FetchCatalogItems(true)
end)

SearchBox.FocusLost:Connect(function(enterPressed)
    if enterPressed and not ScriptUnloaded then
        if ActiveCategory == "EQUIPPED" then
            ActiveCategory = "POPULAR"
            UpdateTabStyles()
        end
        FetchCatalogItems(true)
    end
end)

ClearBtn.MouseButton1Click:Connect(function()
    SearchBox.Text = ""
    if ActiveCategory == "EQUIPPED" then
        ActiveCategory = "POPULAR"
        UpdateTabStyles()
    end
    FetchCatalogItems(true)
end)

--// Reset & Unload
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
        for _, bItem in pairs(LocalOutfit.Bundles) do
            ApplyBundleAsync(uid, char, bItem.Id, false)
        end
    end
    table.clear(LocalOutfit.Accessories)
    LocalOutfit.Shirt = nil
    LocalOutfit.Pants = nil
    LocalOutfit.Face = nil
    table.clear(LocalOutfit.BodyParts)
    table.clear(LocalOutfit.Bundles)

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
    end
end)

--// Inisialisasi Awal
UpdateTabStyles()
FetchCatalogItems(true)
