--// NOXOURIA INDEX LARP (v9 - WHITELIST EDITION)
--// Username Whitelist System + Korles V1 & V2 (R6/R15) + Curated >20K Robux (Dec 2026)

if _G.NoxouriaIndexCleanup then pcall(_G.NoxouriaIndexCleanup) end
if _G.NexouriaCatalogCleanup then pcall(_G.NexouriaCatalogCleanup) end

local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local AssetService = game:GetService("AssetService")
local UserInputService = game:GetService("UserInputService")
local CoreGui = game:GetService("CoreGui")
local AvatarEditorService = pcall(function() return game:GetService("AvatarEditorService") end) and game:GetService("AvatarEditorService") or nil

local LocalPlayer = Players.LocalPlayer
local ScriptUnloaded = false
local Connections = {}

--// Opsional: Isi username teman di sini jika ingin otomatis masuk Whitelist saat script dijalankan
local AutoWhitelistUsernames = {
    -- "iadoreamorra",
}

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
    if n <= 0 then return "OFFSALE" end
    if n >= 1000000 then
        return string.format("R$ %.1fM", n / 1000000):gsub("%.0M", "M")
    elseif n >= 1000 then
        return string.format("R$ %.1fK", n / 1000):gsub("%.0K", "K")
    end
    return "R$ " .. tostring(n)
end

--// ==========================================
--// KATALOG WHITELIST KHUSUS LARP (DEC 2026 > 20K R$)
--// ==========================================
local KorlesAssets = {
    RightLeg        = {Id = 139607718, Name = "Korblox Deathspeaker Right Leg", Cat = "BODY", Kind = "BodyPart", Slot = "RightLeg", Tag = "R-LEG", Price = 17000},
    Headless        = {Id = 134082579, Name = "Headless Head",                  Cat = "BODY", Kind = "BodyPart", Slot = "Head",     Tag = "HEAD",  Price = 31000},
    DeathwalkerHead = {Id = 139607855, Name = "Korblox Deathwalker Head",       Cat = "BODY", Kind = "BodyPart", Slot = "Head",     Tag = "HEAD",  Price = 29000},
}

local WhitelistCatalog = {
    --// HORNS SERIES (Wajib dari foto + Stormbreak + Roblox Horns >20K)
    {Id = 215718515,  Name = "Fiery Horns of the Netherworld",        Cat = "HORNS",    Kind = "Accessory", Tag = "HORNS",  Price = 1150000},
    {Id = 74891470,   Name = "Frozen Horns of the Frigid Planes",     Cat = "HORNS",    Kind = "Accessory", Tag = "HORNS",  Price = 620000},
    {Id = 1744060292, Name = "Black Iron Horns",                      Cat = "HORNS",    Kind = "Accessory", Tag = "HORNS",  Price = 215000},
    {Id = 140239561,  Name = "Poisoned Horns of the Toxic Wasteland", Cat = "HORNS",    Kind = "Accessory", Tag = "HORNS",  Price = 1350000},
    {Id = 169674187,  Name = "Golden Horns of Pwnage",                Cat = "HORNS",    Kind = "Accessory", Tag = "OFFSALE",Price = 2500000},
    {Id = 18967867168,Name = "Stormbreak Horns of the Tempest Skies", Cat = "HORNS",    Kind = "Accessory", Tag = "OFFSALE",Price = 850000, SearchName = "Stormbreak Horns of the Tempest Skies"},

    --// ALL VALKYRIE ITEMS BUATAN ROBLOX (>20K R$ DEC 2026)
    {Id = 1125510,    Name = "Sparkle Time Valkyrie",                 Cat = "VALKYRIE", Kind = "Accessory", Tag = "VALK",   Price = 42000000},
    {Id = 1365767,    Name = "Valkyrie Helm",                         Cat = "VALKYRIE", Kind = "Accessory", Tag = "VALK",   Price = 2650000},
    {Id = 628771505,  Name = "Ice Valkyrie",                          Cat = "VALKYRIE", Kind = "Accessory", Tag = "VALK",   Price = 1950000},
    {Id = 124730194,  Name = "Blackvalk",                             Cat = "VALKYRIE", Kind = "Accessory", Tag = "VALK",   Price = 1350000},
    {Id = 2830437685, Name = "Emerald Valkyrie",                      Cat = "VALKYRIE", Kind = "Accessory", Tag = "VALK",   Price = 780000},
    {Id = 1402432199, Name = "Violet Valkyrie",                       Cat = "VALKYRIE", Kind = "Accessory", Tag = "VALK",   Price = 50000},

    --// ALL DOMINO ITEMS BUATAN ROBLOX (>20K R$ DEC 2026)
    {Id = 139610216,  Name = "Viridian Domino Crown",                 Cat = "DOMINO",   Kind = "Accessory", Tag = "DOMINO", Price = 19000000},
    {Id = 1031429,    Name = "Domino Crown",                          Cat = "DOMINO",   Kind = "Accessory", Tag = "DOMINO", Price = 16500000},
    {Id = 139610147,  Name = "Red Domino Crown",                      Cat = "DOMINO",   Kind = "Accessory", Tag = "DOMINO", Price = 12000000, SearchName = "Domino Crown"},

    --// DOMINUS & ICONIC ROBLOX LIMITEDS / OFFSALES (>20K R$ DEC 2026)
    {Id = 21070012,   Name = "Dominus Empyreus",                      Cat = "DOMINUS",  Kind = "Accessory", Tag = "DOMINUS",Price = 125000000},
    {Id = 48545806,   Name = "Dominus Frigidus",                      Cat = "DOMINUS",  Kind = "Accessory", Tag = "DOMINUS",Price = 52000000},
    {Id = 138932314,  Name = "Dominus Aureus",                        Cat = "DOMINUS",  Kind = "Accessory", Tag = "DOMINUS",Price = 36000000},
    {Id = 96103379,   Name = "Dominus Infernus",                      Cat = "DOMINUS",  Kind = "Accessory", Tag = "DOMINUS",Price = 28000000},
    {Id = 64444871,   Name = "Dominus Messor",                        Cat = "DOMINUS",  Kind = "Accessory", Tag = "DOMINUS",Price = 21000000},
    {Id = 162067148,  Name = "Dominus Astra",                         Cat = "DOMINUS",  Kind = "Accessory", Tag = "DOMINUS",Price = 18500000},
    {Id = 33070696,   Name = "Dominus Vespertilio",                   Cat = "DOMINUS",  Kind = "Accessory", Tag = "DOMINUS",Price = 14500000},
    {Id = 250395631,  Name = "Dominus Rex",                           Cat = "DOMINUS",  Kind = "Accessory", Tag = "DOMINUS",Price = 9800000},
    {Id = 527365852,  Name = "Dominus Praefectus",                    Cat = "DOMINUS",  Kind = "Accessory", Tag = "DOMINUS",Price = 4600000},
    {Id = 151789690,  Name = "Lord of the Federation",                Cat = "DOMINUS",  Kind = "Accessory", Tag = "RARE",   Price = 4800000},
    {Id = 1285307,    Name = "Sparkle Time Fedora",                   Cat = "DOMINUS",  Kind = "Accessory", Tag = "FEDORA", Price = 3400000},
    {Id = 1028606,    Name = "Red Baseball Cap",                      Cat = "DOMINUS",  Kind = "Accessory", Tag = "RARE",   Price = 2100000},
    {Id = 119916949,  Name = "Duke of the Federation",                Cat = "DOMINUS",  Kind = "Accessory", Tag = "RARE",   Price = 1450000},
    {Id = 11748356,   Name = "Clockwork's Shades",                    Cat = "DOMINUS",  Kind = "Accessory", Tag = "SHADES", Price = 980000},
    {Id = 1235488,    Name = "Clockwork's Headphones",                Cat = "DOMINUS",  Kind = "Accessory", Tag = "RARE",   Price = 890000},
    {Id = 108149175,  Name = "Countess of the Federation",            Cat = "DOMINUS",  Kind = "Accessory", Tag = "RARE",   Price = 650000},
    {Id = 26018945,   Name = "Red Tango",                             Cat = "DOMINUS",  Kind = "Accessory", Tag = "HAIR",   Price = 540000},
    {Id = 1029025,    Name = "The Classic ROBLOX Fedora",             Cat = "DOMINUS",  Kind = "Accessory", Tag = "FEDORA", Price = 480000},
    {Id = 494291269,  Name = "Super Super Happy Face",                Cat = "DOMINUS",  Kind = "Face",      Tag = "FACE",   Price = 165000},

    --// BODY / KORLES PECAHAN TUBUH (R6 & R15)
    KorlesAssets.Headless,
    KorlesAssets.RightLeg,
    KorlesAssets.DeathwalkerHead,
    {Id = 139607673,  Name = "Korblox Deathspeaker Left Leg",         Cat = "BODY",     Kind = "BodyPart",  Slot = "LeftLeg",  Tag = "L-LEG", Price = 17000},
    {Id = 139607770,  Name = "Korblox Deathspeaker Torso",            Cat = "BODY",     Kind = "BodyPart",  Slot = "Torso",    Tag = "TORSO", Price = 17000},
    {Id = 139607570,  Name = "Korblox Deathspeaker Left Arm",         Cat = "BODY",     Kind = "BodyPart",  Slot = "LeftArm",  Tag = "L-ARM", Price = 17000},
    {Id = 139607625,  Name = "Korblox Deathspeaker Right Arm",        Cat = "BODY",     Kind = "BodyPart",  Slot = "RightArm", Tag = "R-ARM", Price = 17000},
}

--// Verifikasi ID Otomatis untuk Stormbreak Horns, Domino, & Korblox Deathwalker Head via Engine API (Zero-Lag)
local RenderGrid

task.spawn(function()
    if not AvatarEditorService then return end

    local function ResolveOfficialAssetByName(searchTerm, exactMatchLower)
        local ok, pages = pcall(function()
            local params = CatalogSearchParams.new()
            params.SearchKeyword = searchTerm
            params.CreatorName = "Roblox"
            params.Limit = 15
            return AvatarEditorService:SearchCatalog(params)
        end)
        if ok and pages then
            for _, res in ipairs(pages:GetCurrentPage()) do
                if res.Name and string.lower(res.Name) == exactMatchLower then
                    return tonumber(res.Id)
                end
            end
        end
        return nil
    end

    -- 1. Pastikan Stormbreak Horns of the Tempest Skies memakai ID asli yang valid
    local sbId = ResolveOfficialAssetByName("Stormbreak Horns of the Tempest Skies", "stormbreak horns of the tempest skies")
    if sbId then
        for _, item in ipairs(WhitelistCatalog) do
            if item.Name == "Stormbreak Horns of the Tempest Skies" then
                item.Id = sbId
            end
        end
    end

    -- 2. Ambil semua Domino Crown resmi buatan Roblox
    pcall(function()
        local params = CatalogSearchParams.new()
        params.SearchKeyword = "Domino Crown"
        params.CreatorName = "Roblox"
        params.Limit = 20
        local pages = AvatarEditorService:SearchCatalog(params)
        for _, res in ipairs(pages:GetCurrentPage()) do
            local rId = tonumber(res.Id)
            if rId and res.Name and string.find(string.lower(res.Name), "domino", 1, true) then
                local exists = false
                for _, ex in ipairs(WhitelistCatalog) do
                    if ex.Id == rId then exists = true break end
                end
                if not exists then
                    table.insert(WhitelistCatalog, {
                        Id = rId,
                        Name = res.Name,
                        Cat = "DOMINO",
                        Kind = "Accessory",
                        Tag = "DOMINO",
                        Price = (tonumber(res.Price) and tonumber(res.Price) >= 20000) and tonumber(res.Price) or 8500000
                    })
                end
            end
        end
    end)

    -- 3. Ambil pecahan asli bundle Korblox Deathwalker (Head & Limbs) untuk Korles V2
    pcall(function()
        local params = CatalogSearchParams.new()
        params.SearchKeyword = "Korblox Deathwalker"
        params.CreatorName = "Roblox"
        params.Limit = 10
        local pages = AvatarEditorService:SearchCatalog(params)
        for _, res in ipairs(pages:GetCurrentPage()) do
            if res.ItemType == Enum.AvatarItemType.Bundle and string.find(string.lower(res.Name or ""), "deathwalker", 1, true) then
                local bOk, details = pcall(function()
                    return AssetService:GetBundleDetailsAsync(tonumber(res.Id))
                end)
                if bOk and details and details.Items then
                    for _, bItem in ipairs(details.Items) do
                        if bItem.Type == "Asset" then
                            local iOk, info = pcall(function()
                                return MarketplaceService:GetProductInfo(bItem.Id, Enum.InfoType.Asset)
                            end)
                            if iOk and info then
                                if info.AssetTypeId == 17 or info.AssetTypeId == 79 then
                                    KorlesAssets.DeathwalkerHead.Id = bItem.Id
                                    KorlesAssets.DeathwalkerHead.Name = info.Name or "Korblox Deathwalker Head"
                                elseif info.AssetTypeId == 31 then
                                    table.insert(WhitelistCatalog, {
                                        Id = bItem.Id,
                                        Name = info.Name or "Korblox Deathwalker Right Leg",
                                        Cat = "BODY",
                                        Kind = "BodyPart",
                                        Slot = "RightLeg",
                                        Tag = "R-LEG",
                                        Price = 29000
                                    })
                                end
                            end
                        end
                    end
                end
                break
            end
        end
    end)

    if RenderGrid and not ScriptUnloaded then
        RenderGrid()
    end
end)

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
--// WHITELIST TARGET MANAGER
--// ==========================================
local function CreateEmptyOutfitState()
    return {
        Accessories = {},
        Face = nil,
        BodyParts = {},
        KorlesMode = nil -- nil | "V1" | "V2"
    }
end

local WhitelistedUsers = {} -- [lowerUsername] = {Display = "Name", Outfit = OutfitState}
local ActiveTargetKey = string.lower(LocalPlayer.Name)

local function EnsureWhitelistEntry(username)
    local clean = string.gsub(tostring(username or ""), "^%s*(.-)%s*$", "%1")
    if clean == "" then return nil end
    local key = string.lower(clean)
    if not WhitelistedUsers[key] then
        WhitelistedUsers[key] = {
            Username = clean,
            Outfit = CreateEmptyOutfitState()
        }
    end
    return key, WhitelistedUsers[key]
end

EnsureWhitelistEntry(LocalPlayer.Name)
for _, presetUser in ipairs(AutoWhitelistUsernames) do
    EnsureWhitelistEntry(presetUser)
end

local function ResolvePlayerByWhitelistKey(key)
    for _, plr in ipairs(Players:GetPlayers()) do
        if string.lower(plr.Name) == key or string.lower(plr.DisplayName) == key then
            return plr
        end
    end
    return nil
end

local function GetActiveTargetEntry()
    local _, entry = EnsureWhitelistEntry(ActiveTargetKey)
    return ActiveTargetKey, entry
end

--// ==========================================
--// ENGINE VISUAL CHARACTER (R6 & R15 + KORLES V1/V2)
--// ==========================================
local UserBackups = {}
local PendingTokens = {}

local function CaptureUserBackup(userId, char)
    local uKey = tostring(userId)
    if not char or UserBackups[uKey] then return end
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

local function ApplyOutfitToCharacter(userId, char, outfitState)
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
    ApplyFaceAsync(userId, char, outfitState.Face and outfitState.Face.Id or nil)

    local allSlots = {"Head", "Torso", "LeftArm", "RightArm", "LeftLeg", "RightLeg"}
    for _, slot in ipairs(allSlots) do
        local bItem = outfitState.BodyParts[slot]
        ApplyBodyPartAsync(userId, char, slot, bItem and bItem.Id or nil)
    end
end

--// Auto-Reapply saat Player Whitelist Respawn
local function HookPlayerLifecycle(plr)
    Bind(plr.CharacterAdded, function(newChar)
        local keyName = string.lower(plr.Name)
        local keyDisp = string.lower(plr.DisplayName)
        local entry = WhitelistedUsers[keyName] or WhitelistedUsers[keyDisp]
        UserBackups[tostring(plr.UserId)] = nil
        if entry and entry.Outfit then
            task.wait(0.25)
            if not ScriptUnloaded and newChar.Parent then
                ApplyOutfitToCharacter(plr.UserId, newChar, entry.Outfit)
            end
        end
    end)
end

for _, p in ipairs(Players:GetPlayers()) do
    HookPlayerLifecycle(p)
end
Bind(Players.PlayerAdded, HookPlayerLifecycle)

--// ==========================================
--// UI KATALOG (NOXOURIA INDEX LARP v9)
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
MainFrame.Size = UDim2.fromOffset(730, 520)
MainFrame.Position = UDim2.new(0.5, -365, 0.5, -260)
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

--// Header
local Header = Instance.new("Frame")
Header.Size = UDim2.new(1, 0, 0, 38)
Header.BackgroundColor3 = Color3.fromRGB(24, 18, 42)
Header.BorderSizePixel = 0
Header.Parent = MainFrame
Instance.new("UICorner", Header).CornerRadius = UDim.new(0, 10)

local TitleLbl = Instance.new("TextLabel")
TitleLbl.Size = UDim2.new(0, 270, 1, 0)
TitleLbl.Position = UDim2.fromOffset(14, 0)
TitleLbl.BackgroundTransparency = 1
TitleLbl.Font = Enum.Font.GothamBlack
TitleLbl.Text = "NOXOURIA INDEX LARP  •  WHITELIST 2026"
TitleLbl.TextColor3 = Color3.fromRGB(216, 180, 254)
TitleLbl.TextSize = 12
TitleLbl.TextXAlignment = Enum.TextXAlignment.Left
TitleLbl.Parent = Header

local KorlesV1Btn = Instance.new("TextButton")
KorlesV1Btn.Size = UDim2.fromOffset(92, 24)
KorlesV1Btn.Position = UDim2.new(1, -356, 0, 7)
KorlesV1Btn.BackgroundColor3 = Color3.fromRGB(46, 26, 78)
KorlesV1Btn.Font = Enum.Font.GothamBlack
KorlesV1Btn.Text = "KORLES V1: OFF"
KorlesV1Btn.TextColor3 = Color3.fromRGB(233, 213, 255)
KorlesV1Btn.TextSize = 9
KorlesV1Btn.Parent = Header
Instance.new("UICorner", KorlesV1Btn).CornerRadius = UDim.new(0, 6)

local KorlesV2Btn = Instance.new("TextButton")
KorlesV2Btn.Size = UDim2.fromOffset(92, 24)
KorlesV2Btn.Position = UDim2.new(1, -258, 0, 7)
KorlesV2Btn.BackgroundColor3 = Color3.fromRGB(46, 26, 78)
KorlesV2Btn.Font = Enum.Font.GothamBlack
KorlesV2Btn.Text = "KORLES V2: OFF"
KorlesV2Btn.TextColor3 = Color3.fromRGB(233, 213, 255)
KorlesV2Btn.TextSize = 9
KorlesV2Btn.Parent = Header
Instance.new("UICorner", KorlesV2Btn).CornerRadius = UDim.new(0, 6)

local ResetTargetBtn = Instance.new("TextButton")
ResetTargetBtn.Size = UDim2.fromOffset(82, 24)
ResetTargetBtn.Position = UDim2.new(1, -160, 0, 7)
ResetTargetBtn.BackgroundColor3 = Color3.fromRGB(59, 30, 102)
ResetTargetBtn.Font = Enum.Font.GothamBold
ResetTargetBtn.Text = "RESET TARGET"
ResetTargetBtn.TextColor3 = Color3.fromRGB(243, 232, 255)
ResetTargetBtn.TextSize = 9
ResetTargetBtn.Parent = Header
Instance.new("UICorner", ResetTargetBtn).CornerRadius = UDim.new(0, 6)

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

--// Baris 2: Whitelist Username Controller
local WhitelistBar = Instance.new("Frame")
WhitelistBar.Size = UDim2.new(1, -24, 0, 34)
WhitelistBar.Position = UDim2.fromOffset(12, 44)
WhitelistBar.BackgroundColor3 = Color3.fromRGB(22, 16, 40)
WhitelistBar.BorderSizePixel = 0
WhitelistBar.ZIndex = 8
WhitelistBar.Parent = MainFrame
Instance.new("UICorner", WhitelistBar).CornerRadius = UDim.new(0, 7)
local wStroke = Instance.new("UIStroke", WhitelistBar)
wStroke.Color = Color3.fromRGB(126, 34, 206)
wStroke.Thickness = 1

local TargetDropdownBtn = Instance.new("TextButton")
TargetDropdownBtn.Size = UDim2.fromOffset(220, 24)
TargetDropdownBtn.Position = UDim2.fromOffset(6, 5)
TargetDropdownBtn.BackgroundColor3 = Color3.fromRGB(88, 28, 135)
TargetDropdownBtn.Font = Enum.Font.GothamBlack
TargetDropdownBtn.Text = "TARGET: @" .. LocalPlayer.Name .. " (YOU) ▾"
TargetDropdownBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
TargetDropdownBtn.TextSize = 9
TargetDropdownBtn.TextTruncate = Enum.TextTruncate.AtEnd
TargetDropdownBtn.ZIndex = 9
TargetDropdownBtn.Parent = WhitelistBar
Instance.new("UICorner", TargetDropdownBtn).CornerRadius = UDim.new(0, 5)

local WhitelistInput = Instance.new("TextBox")
WhitelistInput.Size = UDim2.new(1, -356, 1, 0)
WhitelistInput.Position = UDim2.fromOffset(234, 0)
WhitelistInput.BackgroundTransparency = 1
WhitelistInput.Font = Enum.Font.Gotham
WhitelistInput.PlaceholderText = "Ketik username teman untuk whitelist..."
WhitelistInput.PlaceholderColor3 = Color3.fromRGB(130, 118, 160)
WhitelistInput.Text = ""
WhitelistInput.TextColor3 = Color3.fromRGB(245, 240, 255)
WhitelistInput.TextSize = 11
WhitelistInput.ClearTextOnFocus = false
WhitelistInput.TextXAlignment = Enum.TextXAlignment.Left
WhitelistInput.ZIndex = 9
WhitelistInput.Parent = WhitelistBar

local AddWhitelistBtn = Instance.new("TextButton")
AddWhitelistBtn.Size = UDim2.fromOffset(58, 24)
AddWhitelistBtn.Position = UDim2.new(1, -118, 0, 5)
AddWhitelistBtn.BackgroundColor3 = Color3.fromRGB(22, 163, 74)
AddWhitelistBtn.Font = Enum.Font.GothamBlack
AddWhitelistBtn.Text = "+ ADD"
AddWhitelistBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
AddWhitelistBtn.TextSize = 9
AddWhitelistBtn.ZIndex = 9
AddWhitelistBtn.Parent = WhitelistBar
Instance.new("UICorner", AddWhitelistBtn).CornerRadius = UDim.new(0, 5)

local DelWhitelistBtn = Instance.new("TextButton")
DelWhitelistBtn.Size = UDim2.fromOffset(50, 24)
DelWhitelistBtn.Position = UDim2.new(1, -56, 0, 5)
DelWhitelistBtn.BackgroundColor3 = Color3.fromRGB(127, 29, 29)
DelWhitelistBtn.Font = Enum.Font.GothamBold
DelWhitelistBtn.Text = "DEL"
DelWhitelistBtn.TextColor3 = Color3.fromRGB(254, 202, 202)
DelWhitelistBtn.TextSize = 9
DelWhitelistBtn.ZIndex = 9
DelWhitelistBtn.Parent = WhitelistBar
Instance.new("UICorner", DelWhitelistBtn).CornerRadius = UDim.new(0, 5)

--// Dropdown Daftar Player Server & Whitelist
local TargetMenu = Instance.new("ScrollingFrame")
TargetMenu.Name = "TargetDropdownList"
TargetMenu.Size = UDim2.fromOffset(240, 160)
TargetMenu.Position = UDim2.fromOffset(12, 80)
TargetMenu.BackgroundColor3 = Color3.fromRGB(24, 18, 44)
TargetMenu.BorderSizePixel = 0
TargetMenu.ScrollBarThickness = 4
TargetMenu.Visible = false
TargetMenu.ZIndex = 25
TargetMenu.Parent = MainFrame
Instance.new("UICorner", TargetMenu).CornerRadius = UDim.new(0, 7)
local tmStroke = Instance.new("UIStroke", TargetMenu)
tmStroke.Color = Color3.fromRGB(147, 51, 234)
tmStroke.Thickness = 1.2

local tmPad = Instance.new("UIPadding", TargetMenu)
tmPad.PaddingTop = UDim.new(0, 4)
tmPad.PaddingLeft = UDim.new(0, 4)
tmPad.PaddingRight = UDim.new(0, 4)
local tmLayout = Instance.new("UIListLayout", TargetMenu)
tmLayout.Padding = UDim.new(0, 3)

--// Baris 3: Search & Sort Bar
local SearchFrame = Instance.new("Frame")
SearchFrame.Size = UDim2.new(1, -24, 0, 32)
SearchFrame.Position = UDim2.fromOffset(12, 84)
SearchFrame.BackgroundColor3 = Color3.fromRGB(22, 17, 38)
SearchFrame.BorderSizePixel = 0
SearchFrame.ZIndex = 5
SearchFrame.Parent = MainFrame
Instance.new("UICorner", SearchFrame).CornerRadius = UDim.new(0, 7)
local sStroke = Instance.new("UIStroke", SearchFrame)
sStroke.Color = Color3.fromRGB(76, 45, 128)
sStroke.Thickness = 1

local SearchBox = Instance.new("TextBox")
SearchBox.Size = UDim2.new(1, -230, 1, 0)
SearchBox.Position = UDim2.fromOffset(10, 0)
SearchBox.BackgroundTransparency = 1
SearchBox.Font = Enum.Font.Gotham
SearchBox.PlaceholderText = "Filter item whitelist (cth: stormbreak, valkyrie, domino, dominus, korblox)..."
SearchBox.PlaceholderColor3 = Color3.fromRGB(130, 118, 160)
SearchBox.Text = ""
SearchBox.TextColor3 = Color3.fromRGB(245, 240, 255)
SearchBox.TextSize = 11
SearchBox.ClearTextOnFocus = false
SearchBox.TextXAlignment = Enum.TextXAlignment.Left
SearchBox.ZIndex = 6
SearchBox.Parent = SearchFrame

local SortModes = {
    {Id = "PRICE_DESC", Label = "PRICE: HIGH -> LOW"},
    {Id = "PRICE_ASC",  Label = "PRICE: LOW -> HIGH"},
    {Id = "NAME_ASC",   Label = "NAME: A -> Z"},
    {Id = "NAME_DESC",  Label = "NAME: Z -> A"},
}
local ActiveSortMode = SortModes[1]

local SortBtn = Instance.new("TextButton")
SortBtn.Size = UDim2.fromOffset(154, 22)
SortBtn.Position = UDim2.new(1, -216, 0, 5)
SortBtn.BackgroundColor3 = Color3.fromRGB(46, 26, 78)
SortBtn.Font = Enum.Font.GothamBold
SortBtn.Text = "SORT: HIGH -> LOW ▾"
SortBtn.TextColor3 = Color3.fromRGB(233, 213, 255)
SortBtn.TextSize = 9
SortBtn.ZIndex = 6
SortBtn.Parent = SearchFrame
Instance.new("UICorner", SortBtn).CornerRadius = UDim.new(0, 5)

local ClearSearchBtn = Instance.new("TextButton")
ClearSearchBtn.Size = UDim2.fromOffset(52, 22)
ClearSearchBtn.Position = UDim2.new(1, -58, 0, 5)
ClearSearchBtn.BackgroundColor3 = Color3.fromRGB(38, 31, 58)
ClearSearchBtn.Font = Enum.Font.GothamBold
ClearSearchBtn.Text = "CLEAR"
ClearSearchBtn.TextColor3 = Color3.fromRGB(200, 190, 225)
ClearSearchBtn.TextSize = 9
ClearSearchBtn.ZIndex = 6
ClearSearchBtn.Parent = SearchFrame
Instance.new("UICorner", ClearSearchBtn).CornerRadius = UDim.new(0, 5)

local SortMenu = Instance.new("Frame")
SortMenu.Size = UDim2.fromOffset(162, #SortModes * 25 + 8)
SortMenu.Position = UDim2.new(1, -228, 0, 118)
SortMenu.BackgroundColor3 = Color3.fromRGB(24, 18, 44)
SortMenu.BorderSizePixel = 0
SortMenu.Visible = false
SortMenu.ZIndex = 25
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
    TargetMenu.Visible = false
end)

--// Category Tabs
local TabBar = Instance.new("ScrollingFrame")
TabBar.Size = UDim2.new(1, -24, 0, 28)
TabBar.Position = UDim2.fromOffset(12, 122)
TabBar.BackgroundTransparency = 1
TabBar.ScrollBarThickness = 0
TabBar.CanvasSize = UDim2.new(0, 710, 0, 0)
TabBar.Parent = MainFrame

local TabLayout = Instance.new("UIListLayout", TabBar)
TabLayout.FillDirection = Enum.FillDirection.Horizontal
TabLayout.Padding = UDim.new(0, 6)

local Categories = {"ALL ITEMS", "HORNS", "VALKYRIE", "DOMINO", "DOMINUS", "BODY", "EQUIPPED"}
local ActiveCategory = "ALL ITEMS"
local TabButtons = {}

--// Scrollable Grid
local ScrollGrid = Instance.new("ScrollingFrame")
ScrollGrid.Size = UDim2.new(1, -24, 1, -186)
ScrollGrid.Position = UDim2.fromOffset(12, 154)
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
GridLayout.CellSize = UDim2.fromOffset(164, 184)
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
StatusFooter.Text = "WHITELIST READY  •  DEC 2026 VALUES (>20K R$)  •  [R-ALT] HIDE / SHOW"
StatusFooter.TextColor3 = Color3.fromRGB(190, 175, 225)
StatusFooter.TextSize = 9
StatusFooter.Parent = MainFrame
Instance.new("UICorner", StatusFooter).CornerRadius = UDim.new(0, 6)

--// ==========================================
--// LOGIKA EQUIP, KORLES V1/V2 & TARGET UPDATE
--// ==========================================
local function IsItemEquippedOnTarget(outfit, item)
    local key = tostring(item.Id)
    if item.Kind == "Accessory" then
        return outfit.Accessories[key] ~= nil
    elseif item.Kind == "Face" then
        return outfit.Face ~= nil and tostring(outfit.Face.Id) == key
    elseif item.Kind == "BodyPart" then
        local slot = item.Slot or "Torso"
        return outfit.BodyParts[slot] ~= nil and tostring(outfit.BodyParts[slot].Id) == key
    end
    return false
end

local function CountEquippedOnTarget(outfit)
    local total = 0
    for _ in pairs(outfit.Accessories) do total += 1 end
    if outfit.Face then total += 1 end
    for _ in pairs(outfit.BodyParts) do total += 1 end
    return total
end

local function UpdateHeaderAndTargetUI()
    local key, entry = GetActiveTargetEntry()
    local outfit = entry.Outfit
    local isSelf = (key == string.lower(LocalPlayer.Name))
    local plr = ResolvePlayerByWhitelistKey(key)
    local statusTag = isSelf and " (YOU)" or (plr and " (IN SERVER)" or " (OFFLINE)")
    TargetDropdownBtn.Text = "TARGET: @" .. entry.Username .. statusTag .. " ▾"

    local v1On = (outfit.KorlesMode == "V1")
    KorlesV1Btn.Text = v1On and "KORLES V1: ON" or "KORLES V1: OFF"
    KorlesV1Btn.BackgroundColor3 = v1On and Color3.fromRGB(219, 39, 119) or Color3.fromRGB(46, 26, 78)

    local v2On = (outfit.KorlesMode == "V2")
    KorlesV2Btn.Text = v2On and "KORLES V2: ON" or "KORLES V2: OFF"
    KorlesV2Btn.BackgroundColor3 = v2On and Color3.fromRGB(219, 39, 119) or Color3.fromRGB(46, 26, 78)

    for cat, btn in pairs(TabButtons) do
        local isSelected = (cat == ActiveCategory)
        if cat == "EQUIPPED" then
            btn.Text = string.format("EQUIPPED (%d)", CountEquippedOnTarget(outfit))
        end
        btn.BackgroundColor3 = isSelected and Color3.fromRGB(147, 51, 234) or Color3.fromRGB(26, 20, 44)
        btn.TextColor3 = isSelected and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(190, 175, 225)
    end
end

local function ApplyKorlesMode(mode)
    local key, entry = GetActiveTargetEntry()
    local outfit = entry.Outfit
    local plr = ResolvePlayerByWhitelistKey(key)
    local char = plr and plr.Character
    local uid = plr and plr.UserId or 0

    if outfit.KorlesMode == mode then
        -- Matikan Korles
        outfit.KorlesMode = nil
        outfit.BodyParts["RightLeg"] = nil
        outfit.BodyParts["Head"] = nil
        if char then
            ApplyBodyPartAsync(uid, char, "RightLeg", nil)
            ApplyBodyPartAsync(uid, char, "Head", nil)
        end
        StatusFooter.Text = string.format("KORLES %s DIMATIKAN UNTUK @%s", mode, entry.Username)
    else
        outfit.KorlesMode = mode
        outfit.BodyParts["RightLeg"] = KorlesAssets.RightLeg
        if mode == "V1" then
            outfit.BodyParts["Head"] = KorlesAssets.Headless
            StatusFooter.Text = string.format("KORLES V1 (KORBLOX LEG + HEADLESS) AKTIF DI @%s", entry.Username)
        else
            outfit.BodyParts["Head"] = KorlesAssets.DeathwalkerHead
            StatusFooter.Text = string.format("KORLES V2 (KORBLOX LEG + DEATHWALKER HEAD) AKTIF DI @%s", entry.Username)
        end
        if char then
            ApplyBodyPartAsync(uid, char, "RightLeg", outfit.BodyParts["RightLeg"].Id)
            ApplyBodyPartAsync(uid, char, "Head", outfit.BodyParts["Head"].Id)
        end
    end

    UpdateHeaderAndTargetUI()
    if RenderGrid then RenderGrid() end
end

KorlesV1Btn.MouseButton1Click:Connect(function()
    ApplyKorlesMode("V1")
end)

KorlesV2Btn.MouseButton1Click:Connect(function()
    ApplyKorlesMode("V2")
end)

local function ToggleEquipItemOnTarget(item)
    local key, entry = GetActiveTargetEntry()
    local outfit = entry.Outfit
    local plr = ResolvePlayerByWhitelistKey(key)
    local char = plr and plr.Character
    local uid = plr and plr.UserId or 0
    local idKey = tostring(item.Id)
    local equipped = IsItemEquippedOnTarget(outfit, item)

    if item.Kind == "Accessory" then
        if equipped then
            outfit.Accessories[idKey] = nil
            if char then
                NextOpToken(uid, "acc_" .. idKey)
                RemoveAccessoryFromChar(char, item.Id)
            end
        else
            outfit.Accessories[idKey] = item
            if char then
                ApplyAccessoryAsync(uid, char, item.Id)
            end
        end
    elseif item.Kind == "Face" then
        if equipped then
            outfit.Face = nil
            if char then ApplyFaceAsync(uid, char, nil) end
        else
            outfit.Face = item
            if char then ApplyFaceAsync(uid, char, item.Id) end
        end
    elseif item.Kind == "BodyPart" then
        local slot = item.Slot or "Torso"
        outfit.KorlesMode = nil
        if equipped then
            outfit.BodyParts[slot] = nil
            if char then ApplyBodyPartAsync(uid, char, slot, nil) end
        else
            outfit.BodyParts[slot] = item
            if char then ApplyBodyPartAsync(uid, char, slot, item.Id) end
        end
    end

    UpdateHeaderAndTargetUI()
    if RenderGrid then RenderGrid() end
end

RenderGrid = function()
    if ScriptUnloaded then return end
    for _, child in ipairs(ScrollGrid:GetChildren()) do
        if child:IsA("Frame") then
            child:Destroy()
        end
    end

    local _, targetEntry = GetActiveTargetEntry()
    local outfit = targetEntry.Outfit
    local lowerQ = string.lower(string.gsub(SearchBox.Text, "^%s*(.-)%s*$", "%1"))

    local filtered = {}
    if ActiveCategory == "EQUIPPED" then
        for _, v in pairs(outfit.Accessories) do table.insert(filtered, v) end
        if outfit.Face then table.insert(filtered, outfit.Face) end
        for _, v in pairs(outfit.BodyParts) do table.insert(filtered, v) end
    else
        for _, item in ipairs(WhitelistCatalog) do
            local matchCat = (ActiveCategory == "ALL ITEMS" or item.Cat == ActiveCategory)
            local matchQ = (lowerQ == "" or string.find(string.lower(item.Name), lowerQ, 1, true) ~= nil)
            if matchCat and matchQ then
                table.insert(filtered, item)
            end
        end
    end

    table.sort(filtered, function(a, b)
        local pA = tonumber(a.Price) or 0
        local pB = tonumber(b.Price) or 0
        local nA = string.lower(a.Name or "")
        local nB = string.lower(b.Name or "")
        if ActiveSortMode.Id == "PRICE_DESC" then
            if pA ~= pB then return pA > pB end
            return nA < nB
        elseif ActiveSortMode.Id == "PRICE_ASC" then
            if pA ~= pB then return pA < pB end
            return nA < nB
        elseif ActiveSortMode.Id == "NAME_ASC" then
            return nA < nB
        elseif ActiveSortMode.Id == "NAME_DESC" then
            return nA > nB
        end
        return false
    end)

    for idx, item in ipairs(filtered) do
        local equipped = IsItemEquippedOnTarget(outfit, item)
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
        ThumbBg.Size = UDim2.new(1, -12, 0, 94)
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
        PriceBadge.Size = UDim2.fromOffset(66, 15)
        PriceBadge.Position = UDim2.new(1, -70, 0, 4)
        PriceBadge.BackgroundColor3 = Color3.fromRGB(28, 22, 48)
        PriceBadge.Font = Enum.Font.GothamBold
        PriceBadge.Text = FormatCompactRobux(item.Price)
        PriceBadge.TextColor3 = Color3.fromRGB(134, 239, 172)
        PriceBadge.TextSize = 8
        PriceBadge.Parent = ThumbBg
        Instance.new("UICorner", PriceBadge).CornerRadius = UDim.new(0, 4)

        local ItemName = Instance.new("TextLabel")
        ItemName.Size = UDim2.new(1, -12, 0, 34)
        ItemName.Position = UDim2.fromOffset(6, 104)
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

        ActionBtn.MouseButton1Click:Connect(function()
            if ScriptUnloaded then return end
            ToggleEquipItemOnTarget(item)
        end)
    end

    ScrollGrid.CanvasSize = UDim2.fromOffset(0, GridLayout.AbsoluteContentSize.Y + 18)
end

--// ==========================================
--// WHITELIST DROPDOWN & BUTTON EVENTS
--// ==========================================
local function RebuildTargetDropdown()
    for _, ch in ipairs(TargetMenu:GetChildren()) do
        if ch:IsA("TextButton") then ch:Destroy() end
    end

    local addedKeys = {}
    local order = 0

    local function AddDropdownRow(key, labelText, isWhitelisted)
        if addedKeys[key] then return end
        addedKeys[key] = true
        order += 1

        local btn = Instance.new("TextButton")
        btn.LayoutOrder = order
        btn.Size = UDim2.new(1, 0, 0, 24)
        btn.BackgroundColor3 = (key == ActiveTargetKey) and Color3.fromRGB(126, 34, 206) or Color3.fromRGB(34, 24, 58)
        btn.Font = Enum.Font.GothamBold
        btn.Text = labelText
        btn.TextColor3 = isWhitelisted and Color3.fromRGB(245, 240, 255) or Color3.fromRGB(175, 165, 205)
        btn.TextSize = 9
        btn.TextXAlignment = Enum.TextXAlignment.Left
        btn.ZIndex = 26
        btn.Parent = TargetMenu
        Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 5)

        local pad = Instance.new("UIPadding", btn)
        pad.PaddingLeft = UDim.new(0, 8)

        btn.MouseButton1Click:Connect(function()
            EnsureWhitelistEntry(key)
            ActiveTargetKey = key
            TargetMenu.Visible = false
            UpdateHeaderAndTargetUI()
            RenderGrid()
        end)
    end

    -- 1. Whitelisted users dulu
    for k, ent in pairs(WhitelistedUsers) do
        local plr = ResolvePlayerByWhitelistKey(k)
        local tag = (k == string.lower(LocalPlayer.Name)) and " [YOU]" or (plr and " [WL • ONLINE]" or " [WL]")
        AddDropdownRow(k, "@" .. ent.Username .. tag, true)
    end

    -- 2. Player lain di server (klik langsung auto-whitelist)
    for _, plr in ipairs(Players:GetPlayers()) do
        local k = string.lower(plr.Name)
        AddDropdownRow(k, "@" .. plr.Name .. " (+ Whitelist)", false)
    end

    TargetMenu.CanvasSize = UDim2.fromOffset(0, order * 27 + 8)
end

TargetDropdownBtn.MouseButton1Click:Connect(function()
    SortMenu.Visible = false
    TargetMenu.Visible = not TargetMenu.Visible
    if TargetMenu.Visible then
        RebuildTargetDropdown()
    end
end)

local function AddInputToWhitelist()
    local raw = string.gsub(WhitelistInput.Text, "^%s*(.-)%s*$", "%1")
    if raw == "" then return end

    -- Cocokkan dengan DisplayName/Username di server jika ada
    local matchedName = raw
    for _, plr in ipairs(Players:GetPlayers()) do
        if string.lower(plr.Name) == string.lower(raw) or string.lower(plr.DisplayName) == string.lower(raw) then
            matchedName = plr.Name
            break
        end
    end

    local key = EnsureWhitelistEntry(matchedName)
    ActiveTargetKey = key
    WhitelistInput.Text = ""
    TargetMenu.Visible = false
    UpdateHeaderAndTargetUI()
    RenderGrid()
    StatusFooter.Text = string.format("WHITELISTED & TARGETING @%s  •  [R-ALT] HIDE / SHOW", matchedName)
end

AddWhitelistBtn.MouseButton1Click:Connect(AddInputToWhitelist)
WhitelistInput.FocusLost:Connect(function(enter)
    if enter then AddInputToWhitelist() end
end)

local function ResetOutfitForKey(key)
    local entry = WhitelistedUsers[key]
    if not entry then return end
    local plr = ResolvePlayerByWhitelistKey(key)
    local char = plr and plr.Character
    local uid = plr and plr.UserId or 0

    if char then
        for _, item in pairs(entry.Outfit.Accessories) do
            NextOpToken(uid, "acc_" .. tostring(item.Id))
            RemoveAccessoryFromChar(char, item.Id)
        end
        ApplyFaceAsync(uid, char, nil)
        for slot in pairs(entry.Outfit.BodyParts) do
            ApplyBodyPartAsync(uid, char, slot, nil)
        end
    end
    entry.Outfit = CreateEmptyOutfitState()
end

DelWhitelistBtn.MouseButton1Click:Connect(function()
    local selfKey = string.lower(LocalPlayer.Name)
    if ActiveTargetKey == selfKey then
        ResetOutfitForKey(selfKey)
        UpdateHeaderAndTargetUI()
        RenderGrid()
        StatusFooter.Text = "AVATAR SENDIRI DI-RESET (TIDAK BISA HAPUS DIRI SENDIRI DARI WHITELIST)"
        return
    end
    local removedName = WhitelistedUsers[ActiveTargetKey] and WhitelistedUsers[ActiveTargetKey].Username or ActiveTargetKey
    ResetOutfitForKey(ActiveTargetKey)
    WhitelistedUsers[ActiveTargetKey] = nil
    ActiveTargetKey = selfKey
    UpdateHeaderAndTargetUI()
    RenderGrid()
    StatusFooter.Text = string.format("DIHAPUS DARI WHITELIST: @%s", removedName)
end)

ResetTargetBtn.MouseButton1Click:Connect(function()
    ResetOutfitForKey(ActiveTargetKey)
    UpdateHeaderAndTargetUI()
    RenderGrid()
    StatusFooter.Text = "TARGET AVATAR DIKEMBALIKAN KE SEMULA"
end)

--// Sort Dropdown Setup
for idx, mode in ipairs(SortModes) do
    local sItemBtn = Instance.new("TextButton")
    sItemBtn.LayoutOrder = idx
    sItemBtn.Size = UDim2.new(1, 0, 0, 23)
    sItemBtn.BackgroundColor3 = Color3.fromRGB(34, 24, 58)
    sItemBtn.Font = Enum.Font.GothamBold
    sItemBtn.Text = mode.Label
    sItemBtn.TextColor3 = Color3.fromRGB(235, 225, 255)
    sItemBtn.TextSize = 9
    sItemBtn.ZIndex = 26
    sItemBtn.Parent = SortMenu
    Instance.new("UICorner", sItemBtn).CornerRadius = UDim.new(0, 5)

    sItemBtn.MouseButton1Click:Connect(function()
        ActiveSortMode = mode
        SortBtn.Text = "SORT: " .. string.gsub(mode.Label, "PRICE: ", "") .. " ▾"
        SortMenu.Visible = false
        RenderGrid()
    end)
end

--// Category Tabs Setup
for _, cat in ipairs(Categories) do
    local tBtn = Instance.new("TextButton")
    tBtn.Size = UDim2.fromOffset(cat == "EQUIPPED" and 104 or 86, 25)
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
        TargetMenu.Visible = false
        ActiveCategory = cat
        UpdateHeaderAndTargetUI()
        RenderGrid()
    end)
    TabButtons[cat] = tBtn
end

Bind(SearchBox:GetPropertyChangedSignal("Text"), function()
    if ActiveCategory == "EQUIPPED" then
        ActiveCategory = "ALL ITEMS"
        UpdateHeaderAndTargetUI()
    end
    RenderGrid()
end)

ClearSearchBtn.MouseButton1Click:Connect(function()
    SearchBox.Text = ""
    RenderGrid()
end)

--// Unload & Keybind
local function UnloadScript()
    if ScriptUnloaded then return end
    for k in pairs(WhitelistedUsers) do
        ResetOutfitForKey(k)
    end
    table.clear(WhitelistedUsers)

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
        TargetMenu.Visible = false
    end
end)

--// Inisialisasi Awal
UpdateHeaderAndTargetUI()
RenderGrid()
