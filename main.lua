--// NOXOURIA INDEX LARP (v11 - TRANSFORM EDITOR, FAVORITES, AUTO-SAVE & KORLES R6/R15)
--// Toggle UI: Right Alt

if _G.NoxouriaIndexCleanup then pcall(_G.NoxouriaIndexCleanup) end
if _G.NexouriaCatalogCleanup then pcall(_G.NexouriaCatalogCleanup) end

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local CoreGui = game:GetService("CoreGui")
local AvatarEditorService = pcall(function() return game:GetService("AvatarEditorService") end) and game:GetService("AvatarEditorService") or nil

local LocalPlayer = Players.LocalPlayer
local ScriptUnloaded = false
local Connections = {}

--// Opsional: Tambahkan username teman di sini agar otomatis masuk Whitelist
local AutoWhitelistUsernames = {
    -- "username_teman",
}

local function Bind(signal, fn)
    local conn = signal:Connect(function(...)
        if ScriptUnloaded then return end
        fn(...)
    end)
    table.insert(Connections, conn)
    return conn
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

local function Round2(n)
    return math.floor((tonumber(n) or 0) * 100 + 0.5) / 100
end

local function DefaultTransform()
    return {
        Scale = 1.0,
        PosX = 0.0,
        PosY = 0.0,
        PosZ = 0.0,
        RotX = 0,
        RotY = 0,
        RotZ = 0,
    }
end

local function SanitizeTransform(t)
    local d = DefaultTransform()
    if type(t) ~= "table" then return d end
    d.Scale = math.clamp(Round2(t.Scale or 1.0), 0.30, 2.50)
    d.PosX = math.clamp(Round2(t.PosX or 0.0), -2.50, 2.50)
    d.PosY = math.clamp(Round2(t.PosY or 0.0), -2.50, 2.50)
    d.PosZ = math.clamp(Round2(t.PosZ or 0.0), -2.50, 2.50)
    d.RotX = math.clamp(math.floor((tonumber(t.RotX) or 0) + 0.5), -180, 180)
    d.RotY = math.clamp(math.floor((tonumber(t.RotY) or 0) + 0.5), -180, 180)
    d.RotZ = math.clamp(math.floor((tonumber(t.RotZ) or 0) + 0.5), -180, 180)
    return d
end

--// ==========================================
--// DAFTAR ITEM WHITELIST (13 ITEM)
--// ==========================================
local WhitelistCatalog = {
    {Id = 1125510,     Name = "Sparkle Time Valkyrie",                 Tag = "VALK",    Price = 42000000},
    {Id = 1365767,     Name = "Valkyrie Helm",                         Tag = "VALK",    Price = 2650000},
    {Id = 628771505,   Name = "Ice Valkyrie",                          Tag = "VALK",    Price = 1950000},
    {Id = 1031429,     Name = "Domino Crown",                          Tag = "DOMINO",  Price = 16500000},
    {Id = 139610216,   Name = "Bluesteel Domino Crown",                Tag = "DOMINO",  Price = 4800000},
    {Id = 215718515,   Name = "Fiery Horns of the Netherworld",        Tag = "HORNS",   Price = 1150000},
    {Id = 74891470,    Name = "Frozen Horns of the Frigid Planes",     Tag = "HORNS",   Price = 620000},
    {Id = 140239561,   Name = "Poisoned Horns of the Toxic Wasteland", Tag = "HORNS",   Price = 1350000},
    {Id = 17822749561, Name = "Stormbreak Horns of the Tempest Skies", SearchQuery = "Stormbreak Horns", Tag = "OFFSALE", Price = 850000},
    {Id = 10159600649, Name = "8-Bit Royal Crown",                     Tag = "LIMITED", Price = 24000},
    {Id = 1744060292,  Name = "Silver King of the Night",              Tag = "LIMITED", Price = 145000},
    {Id = 1744061547,  Name = "Black Iron King of the Night",          Tag = "LIMITED", Price = 95000},
    {Id = 244159356,   Name = "Snow Queen's Necklace",                 Tag = "NECK",    Price = 32000},
}

local CatalogByName = {}
for _, item in ipairs(WhitelistCatalog) do
    CatalogByName[string.lower(item.Name)] = item
end

local RenderGrid
local StatusFooter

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
--// STATE: WHITELIST, FAVORITES & AUTO-SAVE
--// ==========================================
local SaveFolder = "NoxouriaIndexLarp"
local SaveFilePath = SaveFolder .. "/autosave_v11.json"
local CanFileIO = (type(writefile) == "function") and (type(readfile) == "function") and (type(isfile) == "function")

local AutoSaveEnabled = true
local Favorites = {} -- [idStr] = true
local ShowFavoritesOnly = false
local WhitelistedUsers = {}
local ActiveTargetKey = string.lower(LocalPlayer.Name)
local SelectedEditItemId = nil -- string ID aksesori yang sedang diedit ukuran/posisinya

local function CreateEmptyOutfitState()
    return {
        Accessories = {}, -- [idStr] = {Id, Name, Tag, Price, Transform = {...}}
        Korles = false
    }
end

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

--// Auto-Save Writer (Debounced)
local SaveScheduled = false
local function WriteSaveNow()
    if not CanFileIO then return end
    pcall(function()
        if type(isfolder) == "function" and type(makefolder) == "function" then
            if not isfolder(SaveFolder) then
                makefolder(SaveFolder)
            end
        end

        local serializedUsers = {}
        for k, entry in pairs(WhitelistedUsers) do
            local accList = {}
            for idStr, accData in pairs(entry.Outfit.Accessories) do
                accList[idStr] = {
                    Id = tonumber(accData.Id),
                    Name = accData.Name,
                    Tag = accData.Tag,
                    Price = accData.Price,
                    Transform = SanitizeTransform(accData.Transform),
                }
            end
            serializedUsers[k] = {
                Username = entry.Username,
                Korles = entry.Outfit.Korles == true,
                Accessories = accList,
            }
        end

        local payload = {
            AutoSaveEnabled = AutoSaveEnabled,
            ActiveTargetKey = ActiveTargetKey,
            Favorites = Favorites,
            WhitelistedUsers = serializedUsers,
        }
        writefile(SaveFilePath, HttpService:JSONEncode(payload))
    end)
end

local function TriggerAutoSave(force)
    if not CanFileIO then return end
    if not AutoSaveEnabled and not force then return end
    if SaveScheduled then return end
    SaveScheduled = true
    task.delay(0.35, function()
        SaveScheduled = false
        if not ScriptUnloaded and (AutoSaveEnabled or force) then
            WriteSaveNow()
        end
    end)
end

local function LoadSavedConfig()
    if not CanFileIO then return false end
    local ok, raw = pcall(function()
        if isfile(SaveFilePath) then
            return readfile(SaveFilePath)
        end
        return nil
    end)
    if not ok or not raw or raw == "" then return false end

    local decOk, data = pcall(function()
        return HttpService:JSONDecode(raw)
    end)
    if not decOk or type(data) ~= "table" then return false end

    if data.AutoSaveEnabled ~= nil then
        AutoSaveEnabled = (data.AutoSaveEnabled == true)
    end
    if not AutoSaveEnabled then
        return false
    end

    if type(data.Favorites) == "table" then
        Favorites = {}
        for idStr, isFav in pairs(data.Favorites) do
            if isFav == true then
                Favorites[tostring(idStr)] = true
            end
        end
    end

    if type(data.WhitelistedUsers) == "table" then
        for k, savedUser in pairs(data.WhitelistedUsers) do
            if type(savedUser) == "table" and savedUser.Username then
                local wKey, entry = EnsureWhitelistEntry(savedUser.Username)
                if wKey and entry then
                    entry.Outfit.Korles = (savedUser.Korles == true)
                    entry.Outfit.Accessories = {}
                    if type(savedUser.Accessories) == "table" then
                        for idStr, acc in pairs(savedUser.Accessories) do
                            if type(acc) == "table" and tonumber(acc.Id) then
                                local catMatch = acc.Name and CatalogByName[string.lower(acc.Name)]
                                local finalId = catMatch and catMatch.Id or tonumber(acc.Id)
                                local finalKey = tostring(finalId)
                                entry.Outfit.Accessories[finalKey] = {
                                    Id = finalId,
                                    Name = acc.Name or (catMatch and catMatch.Name) or ("Item " .. finalKey),
                                    Tag = acc.Tag or (catMatch and catMatch.Tag) or "ACC",
                                    Price = tonumber(acc.Price) or (catMatch and catMatch.Price) or 0,
                                    Transform = SanitizeTransform(acc.Transform),
                                }
                            end
                        end
                    end
                end
            end
        end
    end

    if type(data.ActiveTargetKey) == "string" and WhitelistedUsers[data.ActiveTargetKey] then
        ActiveTargetKey = data.ActiveTargetKey
    end

    return true
end

local HasLoadedSave = LoadSavedConfig()

--// ==========================================
--// KORLES ENGINE (HEADLESS + KORBLOX R15 & R6)
--// ==========================================
local HEADLESS_MESH_ID = "rbxassetid://1095708"
local KORBLOX_MESH_ID = "rbxassetid://101851696"
local KORBLOX_TEXTURE_ID = "rbxassetid://101851254"

local KorlesConnections = {}

local function DisconnectKorlesLocks(userId)
    local uKey = tostring(userId)
    if KorlesConnections[uKey] then
        for _, c in ipairs(KorlesConnections[uKey]) do
            pcall(function() c:Disconnect() end)
        end
        KorlesConnections[uKey] = nil
    end
end

local function TrackKorlesConn(userId, conn)
    local uKey = tostring(userId)
    if not KorlesConnections[uKey] then
        KorlesConnections[uKey] = {}
    end
    table.insert(KorlesConnections[uKey], conn)
end

local function HidePartLocked(userId, part)
    if not part then return end
    part.Transparency = 1
    part.LocalTransparencyModifier = 1
    part.CanCollide = false

    for _, v in ipairs(part:GetChildren()) do
        if v:IsA("Decal") or v:IsA("Texture") or v:IsA("SurfaceAppearance") or v:IsA("SpecialMesh") or v:IsA("CharacterMesh") then
            v:Destroy()
        end
    end

    local conn = part:GetPropertyChangedSignal("Transparency"):Connect(function()
        if not ScriptUnloaded and part.Transparency ~= 1 then
            part.Transparency = 1
        end
    end)
    TrackKorlesConn(userId, conn)
end

local function ApplyHeadlessToChar(userId, character)
    local head = character:FindFirstChild("Head") or character:WaitForChild("Head", 10)
    if not head or ScriptUnloaded then return end

    HidePartLocked(userId, head)

    local mesh = Instance.new("SpecialMesh")
    mesh.Name = "NoxouriaHeadlessMesh"
    mesh.MeshType = Enum.MeshType.FileMesh
    mesh.MeshId = HEADLESS_MESH_ID
    mesh.Scale = Vector3.new(0.001, 0.001, 0.001)
    mesh.Parent = head

    local childConn = head.ChildAdded:Connect(function(child)
        if not ScriptUnloaded and (child:IsA("Decal") or child:IsA("SurfaceAppearance")) then
            task.wait()
            if child.Parent then child:Destroy() end
        end
    end)
    TrackKorlesConn(userId, childConn)
end

local function ApplyKorbloxLegToChar(character)
    local humanoid = character:FindFirstChildOfClass("Humanoid") or character:WaitForChild("Humanoid", 10)
    if not humanoid or ScriptUnloaded then return end

    if humanoid.RigType == Enum.HumanoidRigType.R15 then
        local upperLeg = character:FindFirstChild("RightUpperLeg") or character:WaitForChild("RightUpperLeg", 10)
        local lowerLeg = character:FindFirstChild("RightLowerLeg")
        local foot = character:FindFirstChild("RightFoot")

        local uid = 0
        local plr = Players:GetPlayerFromCharacter(character)
        if plr then uid = plr.UserId end

        HidePartLocked(uid, lowerLeg)
        HidePartLocked(uid, foot)

        if upperLeg then
            for _, v in ipairs(upperLeg:GetChildren()) do
                if v:IsA("SpecialMesh") or v:IsA("CharacterMesh") or v:IsA("SurfaceAppearance") then
                    v:Destroy()
                end
            end

            local mesh = Instance.new("SpecialMesh")
            mesh.Name = "NoxouriaKorbloxMesh"
            mesh.MeshType = Enum.MeshType.FileMesh
            mesh.MeshId = KORBLOX_MESH_ID
            mesh.TextureId = KORBLOX_TEXTURE_ID
            mesh.Scale = Vector3.new(1, 1, 1)
            mesh.Offset = Vector3.new(0, -0.35, 0)
            mesh.Parent = upperLeg
        end
    else
        local rightLeg = character:FindFirstChild("Right Leg")
        if not rightLeg then return end

        for _, v in ipairs(rightLeg:GetChildren()) do
            if v:IsA("SpecialMesh") or v:IsA("CharacterMesh") then
                v:Destroy()
            end
        end

        local mesh = Instance.new("SpecialMesh")
        mesh.Name = "NoxouriaKorbloxMesh"
        mesh.MeshType = Enum.MeshType.FileMesh
        mesh.MeshId = KORBLOX_MESH_ID
        mesh.TextureId = KORBLOX_TEXTURE_ID
        mesh.Scale = Vector3.new(1, 1, 1)
        mesh.Parent = rightLeg
    end
end

local function ApplyKorlesFull(userId, character)
    if not character then return end
    DisconnectKorlesLocks(userId)
    task.spawn(function()
        ApplyHeadlessToChar(userId, character)
        ApplyKorbloxLegToChar(character)
    end)
end

local function RestoreKorlesChar(userId, character)
    DisconnectKorlesLocks(userId)
    if not character then return end

    local head = character:FindFirstChild("Head")
    if head then
        head.Transparency = 0
        head.LocalTransparencyModifier = 0
        local hlMesh = head:FindFirstChild("NoxouriaHeadlessMesh")
        if hlMesh then hlMesh:Destroy() end
        local hum = character:FindFirstChildOfClass("Humanoid")
        if hum and hum.RigType == Enum.HumanoidRigType.R6 and not head:FindFirstChildOfClass("SpecialMesh") then
            local defHead = Instance.new("SpecialMesh")
            defHead.MeshType = Enum.MeshType.Head
            defHead.Scale = Vector3.new(1.25, 1.25, 1.25)
            defHead.Parent = head
        end
        if not head:FindFirstChildOfClass("Decal") then
            local face = Instance.new("Decal")
            face.Name = "face"
            face.Face = Enum.NormalId.Front
            face.Texture = "rbxasset://textures/face.png"
            face.Parent = head
        end
    end

    local partNames = {"RightUpperLeg", "RightLowerLeg", "RightFoot", "Right Leg"}
    for _, pName in ipairs(partNames) do
        local p = character:FindFirstChild(pName)
        if p and p:IsA("BasePart") then
            p.Transparency = 0
            p.LocalTransparencyModifier = 0
            local kbMesh = p:FindFirstChild("NoxouriaKorbloxMesh")
            if kbMesh then kbMesh:Destroy() end
        end
    end
end

--// ==========================================
--// ENGINE VISUAL AKSESORIS + LIVE TRANSFORM (SCALE, POS, ROT)
--// ==========================================
local PendingTokens = {}
local LiveAccData = setmetatable({}, {__mode = "k"}) -- [accessoryInstance] = {TargetPart, BaseRelCF, OrigHandleSize, OrigMeshScale, SubParts}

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
            LiveAccData[obj] = nil
            obj:Destroy()
        end
    end
end

local function ApplyTransformToLiveAccessory(inst, transform)
    local meta = LiveAccData[inst]
    if not meta or not inst or not inst.Parent then return end
    local handle = inst:FindFirstChild("Handle")
    local targetPart = meta.TargetPart
    if not handle or not targetPart or not targetPart.Parent then return end

    local t = SanitizeTransform(transform)
    local s = t.Scale

    -- 1. Terapkan Skala (Ukuran Kecil / Besar)
    handle.Size = meta.OrigHandleSize * s
    local specMesh = handle:FindFirstChildOfClass("SpecialMesh")
    if specMesh and meta.OrigMeshScale then
        specMesh.Scale = meta.OrigMeshScale * s
    end

    -- Skala part tambahan jika aksesori memiliki multi-part
    if meta.SubParts then
        for _, sub in ipairs(meta.SubParts) do
            if sub.Part and sub.Part.Parent then
                sub.Part.Size = sub.OrigSize * s
                local rx, ry, rz, r00, r01, r02, r10, r11, r12, r20, r21, r22 = sub.RelCF:GetComponents()
                sub.Part.CFrame = handle.CFrame * CFrame.new(rx * s, ry * s, rz * s, r00, r01, r02, r10, r11, r12, r20, r21, r22)
            end
        end
    end

    -- 2. Terapkan Posisi (Kiri/Kanan, Atas/Bawah, Depan/Belakang) & Rotasi (Arah)
    local weld = handle:FindFirstChild("NoxouriaAccWeld")
    if weld then weld.Enabled = false end

    local posOffset = CFrame.new(t.PosX, t.PosY, t.PosZ)
    local rotOffset = CFrame.Angles(math.rad(t.RotX), math.rad(t.RotY), math.rad(t.RotZ))
    local finalRelCF = posOffset * meta.BaseRelCF * rotOffset

    handle.CFrame = targetPart.CFrame * finalRelCF

    if weld then weld.Enabled = true end
end

local function UpdateAccessoryTransformOnChar(char, assetId, transform)
    if not char then return end
    local tag = "NoxouriaAcc_" .. tostring(assetId)
    local inst = char:FindFirstChild(tag)
    if inst then
        ApplyTransformToLiveAccessory(inst, transform)
    end
end

local function ApplyAccessoryAsync(userId, char, itemData)
    if not char or not itemData then return end
    local assetId = itemData.Id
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

        local subParts = {}
        for _, desc in ipairs(inst:GetDescendants()) do
            if desc:IsA("BasePart") and desc ~= handle then
                desc.Anchored = false
                desc.CanCollide = false
                desc.CanTouch = false
                desc.CanQuery = false
                desc.Massless = true
                table.insert(subParts, {
                    Part = desc,
                    OrigSize = desc.Size,
                    RelCF = handle.CFrame:ToObjectSpace(desc.CFrame)
                })
            end
        end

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

        local baseRelCF = targetPart and targetPart.CFrame:ToObjectSpace(targetCFrame) or CFrame.new(0, 0.5, 0)
        local specMesh = handle:FindFirstChildOfClass("SpecialMesh")

        if targetPart then
            local weld = Instance.new("WeldConstraint")
            weld.Name = "NoxouriaAccWeld"
            weld.Part0 = targetPart
            weld.Part1 = handle
            weld.Parent = handle
        end

        for _, sub in ipairs(subParts) do
            local subWeld = Instance.new("WeldConstraint")
            subWeld.Name = "NoxouriaSubWeld"
            subWeld.Part0 = handle
            subWeld.Part1 = sub.Part
            subWeld.Parent = sub.Part
        end

        LiveAccData[inst] = {
            TargetPart = targetPart,
            BaseRelCF = baseRelCF,
            OrigHandleSize = handle.Size,
            OrigMeshScale = specMesh and specMesh.Scale or nil,
            SubParts = subParts,
        }

        ApplyTransformToLiveAccessory(inst, itemData.Transform)
    end)
end

local function ApplyOutfitToCharacter(userId, char, outfitState)
    if not char or not outfitState then return end
    for _, item in pairs(outfitState.Accessories) do
        ApplyAccessoryAsync(userId, char, item)
    end
    if outfitState.Korles then
        ApplyKorlesFull(userId, char)
    end
end

--// ==========================================
--// AUTO-RESOLVER ID RESMI ROBLOX (FIX STORMBREAK HORNS)
--// ==========================================
local function MigrateResolvedItemId(oldId, newId, catalogItem)
    local oldKey = tostring(oldId)
    local newKey = tostring(newId)
    if oldKey == newKey then return end

    if Favorites[oldKey] then
        Favorites[oldKey] = nil
        Favorites[newKey] = true
    end

    for wKey, entry in pairs(WhitelistedUsers) do
        if entry.Outfit.Accessories[oldKey] then
            local savedAcc = entry.Outfit.Accessories[oldKey]
            entry.Outfit.Accessories[oldKey] = nil
            savedAcc.Id = newId
            savedAcc.Name = catalogItem.Name
            entry.Outfit.Accessories[newKey] = savedAcc

            local plr = ResolvePlayerByWhitelistKey(wKey)
            if plr and plr.Character then
                RemoveAccessoryFromChar(plr.Character, oldId)
                ApplyAccessoryAsync(plr.UserId, plr.Character, savedAcc)
            end
        end
    end
    TriggerAutoSave()
end

task.spawn(function()
    local anyUpdated = false

    for _, item in ipairs(WhitelistCatalog) do
        if ScriptUnloaded then break end
        local oldId = item.Id
        local targetLower = string.lower(item.Name)
        local keyword = item.SearchQuery or item.Name
        local resolvedId = nil
        local resolvedPrice = nil

        -- Metode 1: AvatarEditorService dengan IncludeOffSale = true
        if AvatarEditorService then
            pcall(function()
                local params = CatalogSearchParams.new()
                params.SearchKeyword = keyword
                params.Limit = 15
                pcall(function() params.IncludeOffSale = true end)

                local pages = AvatarEditorService:SearchCatalog(params)
                for _, res in ipairs(pages:GetCurrentPage()) do
                    local rName = res.Name and string.lower(res.Name) or ""
                    if rName == targetLower or string.find(rName, string.lower(keyword), 1, true) then
                        if tonumber(res.Id) then
                            resolvedId = tonumber(res.Id)
                            resolvedPrice = tonumber(res.LowestResalePrice) or tonumber(res.LowestPrice) or tonumber(res.Price)
                            break
                        end
                    end
                end
            end)
        end

        -- Metode 2: Fallback Roblox Catalog Web API (IncludeNotForSale=true)
        if not resolvedId and type(game.HttpGet) == "function" then
            pcall(function()
                local encoded = HttpService:UrlEncode(keyword)
                local url = "https://catalog.roblox.com/v1/search/items/details?Category=1&Keyword=" .. encoded .. "&IncludeNotForSale=true&Limit=10"
                local rawJson = game:HttpGet(url)
                local decoded = HttpService:JSONDecode(rawJson)
                if decoded and type(decoded.data) == "table" then
                    for _, res in ipairs(decoded.data) do
                        local rName = res.name and string.lower(res.name) or ""
                        if rName == targetLower or string.find(rName, string.lower(keyword), 1, true) then
                            if tonumber(res.id) then
                                resolvedId = tonumber(res.id)
                                resolvedPrice = tonumber(res.lowestResalePrice) or tonumber(res.lowestPrice) or tonumber(res.price)
                                break
                            end
                        end
                    end
                end
            end)
        end

        if resolvedId and resolvedId > 0 then
            if resolvedId ~= oldId then
                item.Id = resolvedId
                MigrateResolvedItemId(oldId, resolvedId, item)
                anyUpdated = true
            end
            if resolvedPrice and resolvedPrice > 0 and item.Price ~= resolvedPrice then
                item.Price = resolvedPrice
                anyUpdated = true
            end
        end

        task.wait(0.05)
    end

    if anyUpdated and RenderGrid and not ScriptUnloaded then
        RenderGrid()
    end
end)

--// Auto-Reapply saat Player Whitelist Respawn / Join
local function HookPlayerLifecycle(plr)
    Bind(plr.CharacterAdded, function(newChar)
        local keyName = string.lower(plr.Name)
        local keyDisp = string.lower(plr.DisplayName)
        local entry = WhitelistedUsers[keyName] or WhitelistedUsers[keyDisp]
        DisconnectKorlesLocks(plr.UserId)
        if entry and entry.Outfit then
            task.wait(0.5)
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
--// UI KATALOG (NOXOURIA INDEX LARP v11)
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
TitleLbl.Size = UDim2.new(0, 245, 1, 0)
TitleLbl.Position = UDim2.fromOffset(14, 0)
TitleLbl.BackgroundTransparency = 1
TitleLbl.Font = Enum.Font.GothamBlack
TitleLbl.Text = "NOXOURIA INDEX LARP"
TitleLbl.TextColor3 = Color3.fromRGB(216, 180, 254)
TitleLbl.TextSize = 12
TitleLbl.TextXAlignment = Enum.TextXAlignment.Left
TitleLbl.Parent = Header

local AutoSaveBtn = Instance.new("TextButton")
AutoSaveBtn.Size = UDim2.fromOffset(102, 24)
AutoSaveBtn.Position = UDim2.new(1, -392, 0, 7)
AutoSaveBtn.BackgroundColor3 = AutoSaveEnabled and Color3.fromRGB(22, 163, 74) or Color3.fromRGB(46, 26, 78)
AutoSaveBtn.Font = Enum.Font.GothamBlack
AutoSaveBtn.Text = AutoSaveEnabled and "SAVE: ON" or "SAVE: OFF"
AutoSaveBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
AutoSaveBtn.TextSize = 9
AutoSaveBtn.Parent = Header
Instance.new("UICorner", AutoSaveBtn).CornerRadius = UDim.new(0, 6)

local KorlesBtn = Instance.new("TextButton")
KorlesBtn.Size = UDim2.fromOffset(112, 24)
KorlesBtn.Position = UDim2.new(1, -284, 0, 7)
KorlesBtn.BackgroundColor3 = Color3.fromRGB(46, 26, 78)
KorlesBtn.Font = Enum.Font.GothamBlack
KorlesBtn.Text = "KORLES: OFF"
KorlesBtn.TextColor3 = Color3.fromRGB(233, 213, 255)
KorlesBtn.TextSize = 9
KorlesBtn.Parent = Header
Instance.new("UICorner", KorlesBtn).CornerRadius = UDim.new(0, 6)

local ResetTargetBtn = Instance.new("TextButton")
ResetTargetBtn.Size = UDim2.fromOffset(86, 24)
ResetTargetBtn.Position = UDim2.new(1, -166, 0, 7)
ResetTargetBtn.BackgroundColor3 = Color3.fromRGB(59, 30, 102)
ResetTargetBtn.Font = Enum.Font.GothamBold
ResetTargetBtn.Text = "RESET TARGET"
ResetTargetBtn.TextColor3 = Color3.fromRGB(243, 232, 255)
ResetTargetBtn.TextSize = 9
ResetTargetBtn.Parent = Header
Instance.new("UICorner", ResetTargetBtn).CornerRadius = UDim.new(0, 6)

local UnloadBtn = Instance.new("TextButton")
UnloadBtn.Size = UDim2.fromOffset(64, 24)
UnloadBtn.Position = UDim2.new(1, -74, 0, 7)
UnloadBtn.BackgroundColor3 = Color3.fromRGB(153, 27, 27)
UnloadBtn.Font = Enum.Font.GothamBlack
UnloadBtn.Text = "UNLOAD"
UnloadBtn.TextColor3 = Color3.fromRGB(254, 202, 202)
UnloadBtn.TextSize = 9
UnloadBtn.Parent = Header
Instance.new("UICorner", UnloadBtn).CornerRadius = UDim.new(0, 6)

--// Baris 2: Whitelist Username + Filter Favorit + Toggle Editor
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
TargetDropdownBtn.Size = UDim2.fromOffset(195, 24)
TargetDropdownBtn.Position = UDim2.fromOffset(6, 5)
TargetDropdownBtn.BackgroundColor3 = Color3.fromRGB(88, 28, 135)
TargetDropdownBtn.Font = Enum.Font.GothamBlack
TargetDropdownBtn.Text = "TARGET: @" .. LocalPlayer.Name .. " ▾"
TargetDropdownBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
TargetDropdownBtn.TextSize = 9
TargetDropdownBtn.TextTruncate = Enum.TextTruncate.AtEnd
TargetDropdownBtn.ZIndex = 9
TargetDropdownBtn.Parent = WhitelistBar
Instance.new("UICorner", TargetDropdownBtn).CornerRadius = UDim.new(0, 5)

local WhitelistInput = Instance.new("TextBox")
WhitelistInput.Size = UDim2.new(1, -478, 1, 0)
WhitelistInput.Position = UDim2.fromOffset(208, 0)
WhitelistInput.BackgroundTransparency = 1
WhitelistInput.Font = Enum.Font.Gotham
WhitelistInput.PlaceholderText = "Username teman..."
WhitelistInput.PlaceholderColor3 = Color3.fromRGB(130, 118, 160)
WhitelistInput.Text = ""
WhitelistInput.TextColor3 = Color3.fromRGB(245, 240, 255)
WhitelistInput.TextSize = 11
WhitelistInput.ClearTextOnFocus = false
WhitelistInput.TextXAlignment = Enum.TextXAlignment.Left
WhitelistInput.ZIndex = 9
WhitelistInput.Parent = WhitelistBar

local AddWhitelistBtn = Instance.new("TextButton")
AddWhitelistBtn.Size = UDim2.fromOffset(48, 24)
AddWhitelistBtn.Position = UDim2.new(1, -264, 0, 5)
AddWhitelistBtn.BackgroundColor3 = Color3.fromRGB(22, 163, 74)
AddWhitelistBtn.Font = Enum.Font.GothamBlack
AddWhitelistBtn.Text = "+ ADD"
AddWhitelistBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
AddWhitelistBtn.TextSize = 9
AddWhitelistBtn.ZIndex = 9
AddWhitelistBtn.Parent = WhitelistBar
Instance.new("UICorner", AddWhitelistBtn).CornerRadius = UDim.new(0, 5)

local DelWhitelistBtn = Instance.new("TextButton")
DelWhitelistBtn.Size = UDim2.fromOffset(42, 24)
DelWhitelistBtn.Position = UDim2.new(1, -212, 0, 5)
DelWhitelistBtn.BackgroundColor3 = Color3.fromRGB(127, 29, 29)
DelWhitelistBtn.Font = Enum.Font.GothamBold
DelWhitelistBtn.Text = "DEL"
DelWhitelistBtn.TextColor3 = Color3.fromRGB(254, 202, 202)
DelWhitelistBtn.TextSize = 9
DelWhitelistBtn.ZIndex = 9
DelWhitelistBtn.Parent = WhitelistBar
Instance.new("UICorner", DelWhitelistBtn).CornerRadius = UDim.new(0, 5)

local FavFilterBtn = Instance.new("TextButton")
FavFilterBtn.Size = UDim2.fromOffset(68, 24)
FavFilterBtn.Position = UDim2.new(1, -164, 0, 5)
FavFilterBtn.BackgroundColor3 = Color3.fromRGB(46, 26, 78)
FavFilterBtn.Font = Enum.Font.GothamBlack
FavFilterBtn.Text = "★ FAV: OFF"
FavFilterBtn.TextColor3 = Color3.fromRGB(253, 224, 71)
FavFilterBtn.TextSize = 9
FavFilterBtn.ZIndex = 9
FavFilterBtn.Parent = WhitelistBar
Instance.new("UICorner", FavFilterBtn).CornerRadius = UDim.new(0, 5)

local ToggleEditorBtn = Instance.new("TextButton")
ToggleEditorBtn.Size = UDim2.fromOffset(86, 24)
ToggleEditorBtn.Position = UDim2.new(1, -92, 0, 5)
ToggleEditorBtn.BackgroundColor3 = Color3.fromRGB(126, 34, 206)
ToggleEditorBtn.Font = Enum.Font.GothamBlack
ToggleEditorBtn.Text = "EDIT ACC ▾"
ToggleEditorBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
ToggleEditorBtn.TextSize = 9
ToggleEditorBtn.ZIndex = 9
ToggleEditorBtn.Parent = WhitelistBar
Instance.new("UICorner", ToggleEditorBtn).CornerRadius = UDim.new(0, 5)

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

--// ==========================================
--// PANEL ACCESSORY TRANSFORM EDITOR (UKURAN, POSISI & ARAH)
--// ==========================================
local EditorOpen = false

local TransformPanel = Instance.new("Frame")
TransformPanel.Name = "AccessoryTransformEditor"
TransformPanel.Size = UDim2.new(1, -24, 0, 126)
TransformPanel.Position = UDim2.fromOffset(12, 84)
TransformPanel.BackgroundColor3 = Color3.fromRGB(20, 15, 36)
TransformPanel.BorderSizePixel = 0
TransformPanel.Visible = false
TransformPanel.Parent = MainFrame
Instance.new("UICorner", TransformPanel).CornerRadius = UDim.new(0, 8)
local tpStroke = Instance.new("UIStroke", TransformPanel)
tpStroke.Color = Color3.fromRGB(168, 85, 247)
tpStroke.Thickness = 1.2

local EditorHeaderLbl = Instance.new("TextLabel")
EditorHeaderLbl.Size = UDim2.new(1, -130, 0, 22)
EditorHeaderLbl.Position = UDim2.fromOffset(10, 4)
EditorHeaderLbl.BackgroundTransparency = 1
EditorHeaderLbl.Font = Enum.Font.GothamBlack
EditorHeaderLbl.Text = "EDITOR AKSESORI: (Pilih item yang dipakai)"
EditorHeaderLbl.TextColor3 = Color3.fromRGB(233, 213, 255)
EditorHeaderLbl.TextSize = 10
EditorHeaderLbl.TextXAlignment = Enum.TextXAlignment.Left
EditorHeaderLbl.TextTruncate = Enum.TextTruncate.AtEnd
EditorHeaderLbl.Parent = TransformPanel

local ResetTransformBtn = Instance.new("TextButton")
ResetTransformBtn.Size = UDim2.fromOffset(108, 20)
ResetTransformBtn.Position = UDim2.new(1, -116, 0, 5)
ResetTransformBtn.BackgroundColor3 = Color3.fromRGB(190, 24, 93)
ResetTransformBtn.Font = Enum.Font.GothamBlack
ResetTransformBtn.Text = "RESET POS/SIZE"
ResetTransformBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
ResetTransformBtn.TextSize = 8
ResetTransformBtn.Parent = TransformPanel
Instance.new("UICorner", ResetTransformBtn).CornerRadius = UDim.new(0, 5)

local ControlsGrid = Instance.new("Frame")
ControlsGrid.Size = UDim2.new(1, -16, 1, -30)
ControlsGrid.Position = UDim2.fromOffset(8, 28)
ControlsGrid.BackgroundTransparency = 1
ControlsGrid.Parent = TransformPanel

local cgLayout = Instance.new("UIGridLayout", ControlsGrid)
cgLayout.CellSize = UDim2.new(0.5, -4, 0, 22)
cgLayout.CellPadding = UDim2.fromOffset(8, 3)
cgLayout.SortOrder = Enum.SortOrder.LayoutOrder

local TransformUpdaters = {}

local function GetSelectedAccessoryRecord()
    local key, entry = GetActiveTargetEntry()
    local outfit = entry.Outfit

    if SelectedEditItemId and outfit.Accessories[SelectedEditItemId] then
        return key, entry, outfit.Accessories[SelectedEditItemId]
    end

    -- Fallback ke aksesori pertama yang sedang dipakai target
    for idStr, acc in pairs(outfit.Accessories) do
        SelectedEditItemId = idStr
        return key, entry, acc
    end

    SelectedEditItemId = nil
    return key, entry, nil
end

local function ApplyEditedTransform(accRecord)
    if not accRecord then return end
    accRecord.Transform = SanitizeTransform(accRecord.Transform)
    local key = GetActiveTargetEntry()
    local plr = ResolvePlayerByWhitelistKey(key)
    if plr and plr.Character then
        UpdateAccessoryTransformOnChar(plr.Character, accRecord.Id, accRecord.Transform)
    end
    TriggerAutoSave()
end

local function RefreshTransformEditorUI()
    local _, _, acc = GetSelectedAccessoryRecord()
    if acc then
        acc.Transform = SanitizeTransform(acc.Transform)
        EditorHeaderLbl.Text = "EDITING: " .. string.upper(acc.Name)
    else
        EditorHeaderLbl.Text = "EDITOR AKSESORI: (Equip salah satu item dulu)"
    end
    for _, fn in pairs(TransformUpdaters) do
        fn(acc and acc.Transform or DefaultTransform(), acc ~= nil)
    end
end

local function CreateTransformControl(order, labelText, fieldKey, minVal, maxVal, stepVal, suffix)
    local row = Instance.new("Frame")
    row.LayoutOrder = order
    row.BackgroundColor3 = Color3.fromRGB(28, 21, 48)
    row.BorderSizePixel = 0
    row.Parent = ControlsGrid
    Instance.new("UICorner", row).CornerRadius = UDim.new(0, 5)

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.fromOffset(128, 22)
    lbl.Position = UDim2.fromOffset(6, 0)
    lbl.BackgroundTransparency = 1
    lbl.Font = Enum.Font.GothamBold
    lbl.TextColor3 = Color3.fromRGB(228, 220, 248)
    lbl.TextSize = 9
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Parent = row

    local minusBtn = Instance.new("TextButton")
    minusBtn.Size = UDim2.fromOffset(20, 16)
    minusBtn.Position = UDim2.fromOffset(136, 3)
    minusBtn.BackgroundColor3 = Color3.fromRGB(55, 35, 92)
    minusBtn.Font = Enum.Font.GothamBlack
    minusBtn.Text = "-"
    minusBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    minusBtn.TextSize = 11
    minusBtn.Parent = row
    Instance.new("UICorner", minusBtn).CornerRadius = UDim.new(0, 4)

    local bar = Instance.new("Frame")
    bar.Size = UDim2.new(1, -188, 0, 6)
    bar.Position = UDim2.new(0, 160, 0.5, -3)
    bar.BackgroundColor3 = Color3.fromRGB(14, 11, 24)
    bar.BorderSizePixel = 0
    bar.Parent = row
    Instance.new("UICorner", bar).CornerRadius = UDim.new(1, 0)

    local fill = Instance.new("Frame")
    fill.Size = UDim2.new(0.5, 0, 1, 0)
    fill.BackgroundColor3 = Color3.fromRGB(168, 85, 247)
    fill.BorderSizePixel = 0
    fill.Parent = bar
    Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)

    local plusBtn = Instance.new("TextButton")
    plusBtn.Size = UDim2.fromOffset(20, 16)
    plusBtn.Position = UDim2.new(1, -24, 0, 3)
    plusBtn.BackgroundColor3 = Color3.fromRGB(55, 35, 92)
    plusBtn.Font = Enum.Font.GothamBlack
    plusBtn.Text = "+"
    plusBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    plusBtn.TextSize = 11
    plusBtn.Parent = row
    Instance.new("UICorner", plusBtn).CornerRadius = UDim.new(0, 4)

    local function UpdateVisual(tData, hasAcc)
        local val = tData[fieldKey] or 0
        local alpha = math.clamp((val - minVal) / (maxVal - minVal), 0, 1)
        fill.Size = UDim2.new(alpha, 0, 1, 0)
        fill.BackgroundColor3 = hasAcc and Color3.fromRGB(168, 85, 247) or Color3.fromRGB(70, 60, 95)
        if suffix == "°" then
            lbl.Text = string.format("%s: %d°", labelText, math.floor(val))
        else
            lbl.Text = string.format("%s: %.2f%s", labelText, val, suffix or "")
        end
    end

    TransformUpdaters[fieldKey] = UpdateVisual

    local function SetFieldValue(newVal)
        local _, _, acc = GetSelectedAccessoryRecord()
        if not acc then return end
        acc.Transform = SanitizeTransform(acc.Transform)
        if suffix == "°" then
            acc.Transform[fieldKey] = math.clamp(math.floor(newVal + 0.5), minVal, maxVal)
        else
            acc.Transform[fieldKey] = math.clamp(Round2(newVal), minVal, maxVal)
        end
        UpdateVisual(acc.Transform, true)
        ApplyEditedTransform(acc)
    end

    minusBtn.MouseButton1Click:Connect(function()
        local _, _, acc = GetSelectedAccessoryRecord()
        if not acc then return end
        SetFieldValue((acc.Transform[fieldKey] or 0) - stepVal)
    end)

    plusBtn.MouseButton1Click:Connect(function()
        local _, _, acc = GetSelectedAccessoryRecord()
        if not acc then return end
        SetFieldValue((acc.Transform[fieldKey] or 0) + stepVal)
    end)

    local dragging = false
    bar.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = true
        end
    end)
    Bind(UserInputService.InputEnded, function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = false
        end
    end)
    Bind(UserInputService.InputChanged, function(input)
        if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then
            local rel = math.clamp((input.Position.X - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
            local raw = minVal + (maxVal - minVal) * rel
            if suffix == "°" then
                raw = math.floor(raw / stepVal + 0.5) * stepVal
            else
                raw = math.floor(raw / stepVal + 0.5) * stepVal
            end
            SetFieldValue(raw)
        end
    end)
end

CreateTransformControl(1, "Ukuran (Size)", "Scale", 0.30, 2.50, 0.05, "x")
CreateTransformControl(2, "Putar X (Pitch)", "RotX", -180, 180, 5, "°")
CreateTransformControl(3, "Kiri / Kanan (X)", "PosX", -2.50, 2.50, 0.05, "")
CreateTransformControl(4, "Arah Y (Yaw)", "RotY", -180, 180, 5, "°")
CreateTransformControl(5, "Bawah / Atas (Y)", "PosY", -2.50, 2.50, 0.05, "")
CreateTransformControl(6, "Miring Z (Roll)", "RotZ", -180, 180, 5, "°")
CreateTransformControl(7, "Depan / Blkg (Z)", "PosZ", -2.50, 2.50, 0.05, "")

ResetTransformBtn.MouseButton1Click:Connect(function()
    local _, _, acc = GetSelectedAccessoryRecord()
    if not acc then return end
    acc.Transform = DefaultTransform()
    RefreshTransformEditorUI()
    ApplyEditedTransform(acc)
    if StatusFooter then
        StatusFooter.Text = "POSISI & UKURAN DI-RESET: " .. string.upper(acc.Name)
    end
end)

--// Scrollable Grid
local ScrollGrid = Instance.new("ScrollingFrame")
ScrollGrid.Size = UDim2.new(1, -24, 1, -120)
ScrollGrid.Position = UDim2.fromOffset(12, 86)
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
GridLayout.CellSize = UDim2.fromOffset(165, 186)
GridLayout.CellPadding = UDim2.fromOffset(8, 8)
GridLayout.SortOrder = Enum.SortOrder.LayoutOrder

Bind(GridLayout:GetPropertyChangedSignal("AbsoluteContentSize"), function()
    ScrollGrid.CanvasSize = UDim2.fromOffset(0, GridLayout.AbsoluteContentSize.Y + 18)
end)

local function SetEditorVisibility(open)
    EditorOpen = open
    TransformPanel.Visible = open
    ToggleEditorBtn.Text = open and "EDIT ACC ▴" or "EDIT ACC ▾"
    ToggleEditorBtn.BackgroundColor3 = open and Color3.fromRGB(219, 39, 119) or Color3.fromRGB(126, 34, 206)

    if open then
        ScrollGrid.Position = UDim2.fromOffset(12, 216)
        ScrollGrid.Size = UDim2.new(1, -24, 1, -250)
        RefreshTransformEditorUI()
    else
        ScrollGrid.Position = UDim2.fromOffset(12, 86)
        ScrollGrid.Size = UDim2.new(1, -24, 1, -120)
    end
end

ToggleEditorBtn.MouseButton1Click:Connect(function()
    SetEditorVisibility(not EditorOpen)
end)

StatusFooter = Instance.new("TextLabel")
StatusFooter.Size = UDim2.new(1, -24, 0, 22)
StatusFooter.Position = UDim2.new(0, 12, 1, -28)
StatusFooter.BackgroundColor3 = Color3.fromRGB(24, 18, 42)
StatusFooter.Font = Enum.Font.GothamBold
StatusFooter.Text = HasLoadedSave
    and "AUTO-SAVE LOADED  •  FAVORITES & OUTFIT RESTORED  •  [R-ALT] HIDE / SHOW"
    or "13 WHITELIST ITEMS READY  •  TRANSFORM EDITOR + FAVORITES  •  [R-ALT] HIDE / SHOW"
StatusFooter.TextColor3 = Color3.fromRGB(190, 175, 225)
StatusFooter.TextSize = 9
StatusFooter.Parent = MainFrame
Instance.new("UICorner", StatusFooter).CornerRadius = UDim.new(0, 6)

--// ==========================================
--// LOGIKA EQUIP, FAVORIT, AUTO-SAVE & KORLES
--// ==========================================
local function UpdateHeaderAndTargetUI()
    local key, entry = GetActiveTargetEntry()
    local outfit = entry.Outfit
    local isSelf = (key == string.lower(LocalPlayer.Name))
    local plr = ResolvePlayerByWhitelistKey(key)
    local statusTag = isSelf and " (YOU)" or (plr and " (ONLINE)" or " (OFFLINE)")
    TargetDropdownBtn.Text = "TARGET: @" .. entry.Username .. statusTag .. " ▾"

    local kOn = outfit.Korles == true
    KorlesBtn.Text = kOn and "KORLES: ON" or "KORLES: OFF"
    KorlesBtn.BackgroundColor3 = kOn and Color3.fromRGB(219, 39, 119) or Color3.fromRGB(46, 26, 78)

    AutoSaveBtn.Text = AutoSaveEnabled and "SAVE: ON" or "SAVE: OFF"
    AutoSaveBtn.BackgroundColor3 = AutoSaveEnabled and Color3.fromRGB(22, 163, 74) or Color3.fromRGB(46, 26, 78)

    FavFilterBtn.Text = ShowFavoritesOnly and "★ FAV: ON" or "★ FAV: OFF"
    FavFilterBtn.BackgroundColor3 = ShowFavoritesOnly and Color3.fromRGB(161, 98, 7) or Color3.fromRGB(46, 26, 78)

    RefreshTransformEditorUI()
end

AutoSaveBtn.MouseButton1Click:Connect(function()
    AutoSaveEnabled = not AutoSaveEnabled
    WriteSaveNow()
    UpdateHeaderAndTargetUI()
    StatusFooter.Text = AutoSaveEnabled
        and "AUTO-SAVE DIAKTIFKAN (OUTFIT & FAVORIT TERSIMPAN OTOMATIS)"
        or "AUTO-SAVE DIMATIKAN"
end)

FavFilterBtn.MouseButton1Click:Connect(function()
    ShowFavoritesOnly = not ShowFavoritesOnly
    UpdateHeaderAndTargetUI()
    if RenderGrid then RenderGrid() end
end)

KorlesBtn.MouseButton1Click:Connect(function()
    local key, entry = GetActiveTargetEntry()
    local outfit = entry.Outfit
    local plr = ResolvePlayerByWhitelistKey(key)
    local char = plr and plr.Character
    local uid = plr and plr.UserId or 0

    outfit.Korles = not outfit.Korles
    if outfit.Korles then
        if char then
            ApplyKorlesFull(uid, char)
        end
        StatusFooter.Text = string.format("KORLES (HEADLESS + KORBLOX) AKTIF DI @%s", entry.Username)
    else
        RestoreKorlesChar(uid, char)
        StatusFooter.Text = string.format("KORLES DIMATIKAN UNTUK @%s", entry.Username)
    end
    TriggerAutoSave()
    UpdateHeaderAndTargetUI()
end)

local function ToggleEquipItemOnTarget(item)
    local key, entry = GetActiveTargetEntry()
    local outfit = entry.Outfit
    local plr = ResolvePlayerByWhitelistKey(key)
    local char = plr and plr.Character
    local uid = plr and plr.UserId or 0
    local idKey = tostring(item.Id)
    local equipped = outfit.Accessories[idKey] ~= nil

    if equipped then
        outfit.Accessories[idKey] = nil
        if SelectedEditItemId == idKey then
            SelectedEditItemId = nil
        end
        if char then
            NextOpToken(uid, "acc_" .. idKey)
            RemoveAccessoryFromChar(char, item.Id)
        end
    else
        local accRecord = {
            Id = item.Id,
            Name = item.Name,
            Tag = item.Tag,
            Price = item.Price,
            Transform = DefaultTransform(),
        }
        outfit.Accessories[idKey] = accRecord
        SelectedEditItemId = idKey
        if char then
            ApplyAccessoryAsync(uid, char, accRecord)
        end
    end

    TriggerAutoSave()
    RefreshTransformEditorUI()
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
    local renderedCount = 0

    for idx, item in ipairs(WhitelistCatalog) do
        local idKey = tostring(item.Id)
        local isFav = Favorites[idKey] == true

        if not ShowFavoritesOnly or isFav then
            renderedCount += 1
            local equipped = outfit.Accessories[idKey] ~= nil
            local isBeingEdited = equipped and (SelectedEditItemId == idKey)

            local Card = Instance.new("Frame")
            Card.LayoutOrder = isFav and idx or (idx + 100)
            Card.BackgroundColor3 = Color3.fromRGB(25, 20, 42)
            Card.BorderSizePixel = 0
            Card.Parent = ScrollGrid
            Instance.new("UICorner", Card).CornerRadius = UDim.new(0, 8)

            local cStroke = Instance.new("UIStroke", Card)
            cStroke.Thickness = equipped and 1.6 or 1
            cStroke.Color = isBeingEdited and Color3.fromRGB(244, 114, 182)
                or (equipped and Color3.fromRGB(219, 39, 119) or Color3.fromRGB(52, 40, 82))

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
            TagBadge.Size = UDim2.fromOffset(46, 15)
            TagBadge.Position = UDim2.fromOffset(4, 4)
            TagBadge.BackgroundColor3 = Color3.fromRGB(46, 26, 78)
            TagBadge.Font = Enum.Font.GothamBlack
            TagBadge.Text = item.Tag
            TagBadge.TextColor3 = Color3.fromRGB(216, 180, 254)
            TagBadge.TextSize = 8
            TagBadge.Parent = ThumbBg
            Instance.new("UICorner", TagBadge).CornerRadius = UDim.new(0, 4)

            local PriceBadge = Instance.new("TextLabel")
            PriceBadge.Size = UDim2.fromOffset(60, 15)
            PriceBadge.Position = UDim2.new(1, -86, 0, 4)
            PriceBadge.BackgroundColor3 = Color3.fromRGB(28, 22, 48)
            PriceBadge.Font = Enum.Font.GothamBold
            PriceBadge.Text = FormatCompactRobux(item.Price)
            PriceBadge.TextColor3 = Color3.fromRGB(134, 239, 172)
            PriceBadge.TextSize = 8
            PriceBadge.Parent = ThumbBg
            Instance.new("UICorner", PriceBadge).CornerRadius = UDim.new(0, 4)

            -- Tombol Favorit Bintang
            local FavBtn = Instance.new("TextButton")
            FavBtn.Size = UDim2.fromOffset(20, 16)
            FavBtn.Position = UDim2.new(1, -23, 0, 4)
            FavBtn.BackgroundColor3 = isFav and Color3.fromRGB(120, 53, 15) or Color3.fromRGB(32, 24, 54)
            FavBtn.Font = Enum.Font.GothamBlack
            FavBtn.Text = isFav and "★" or "☆"
            FavBtn.TextColor3 = isFav and Color3.fromRGB(253, 224, 71) or Color3.fromRGB(160, 150, 185)
            FavBtn.TextSize = 11
            FavBtn.Parent = ThumbBg
            Instance.new("UICorner", FavBtn).CornerRadius = UDim.new(0, 4)

            FavBtn.MouseButton1Click:Connect(function()
                if ScriptUnloaded then return end
                if Favorites[idKey] then
                    Favorites[idKey] = nil
                else
                    Favorites[idKey] = true
                end
                TriggerAutoSave()
                RenderGrid()
            end)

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

            if equipped then
                local ActionBtn = Instance.new("TextButton")
                ActionBtn.Size = UDim2.new(0.62, -8, 0, 26)
                ActionBtn.Position = UDim2.new(0, 6, 1, -32)
                ActionBtn.BackgroundColor3 = Color3.fromRGB(190, 24, 93)
                ActionBtn.Font = Enum.Font.GothamBlack
                ActionBtn.Text = "UNEQUIP"
                ActionBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
                ActionBtn.TextSize = 9
                ActionBtn.Parent = Card
                Instance.new("UICorner", ActionBtn).CornerRadius = UDim.new(0, 6)

                local EditBtn = Instance.new("TextButton")
                EditBtn.Size = UDim2.new(0.38, -8, 0, 26)
                EditBtn.Position = UDim2.new(0.62, 2, 1, -32)
                EditBtn.BackgroundColor3 = isBeingEdited and Color3.fromRGB(168, 85, 247) or Color3.fromRGB(59, 30, 102)
                EditBtn.Font = Enum.Font.GothamBlack
                EditBtn.Text = "EDIT"
                EditBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
                EditBtn.TextSize = 9
                EditBtn.Parent = Card
                Instance.new("UICorner", EditBtn).CornerRadius = UDim.new(0, 6)

                ActionBtn.MouseButton1Click:Connect(function()
                    if ScriptUnloaded then return end
                    ToggleEquipItemOnTarget(item)
                end)

                EditBtn.MouseButton1Click:Connect(function()
                    if ScriptUnloaded then return end
                    SelectedEditItemId = idKey
                    if not EditorOpen then
                        SetEditorVisibility(true)
                    else
                        RefreshTransformEditorUI()
                    end
                    RenderGrid()
                end)
            else
                local ActionBtn = Instance.new("TextButton")
                ActionBtn.Size = UDim2.new(1, -12, 0, 26)
                ActionBtn.Position = UDim2.new(0, 6, 1, -32)
                ActionBtn.BackgroundColor3 = Color3.fromRGB(126, 34, 206)
                ActionBtn.Font = Enum.Font.GothamBlack
                ActionBtn.Text = "EQUIP"
                ActionBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
                ActionBtn.TextSize = 10
                ActionBtn.Parent = Card
                Instance.new("UICorner", ActionBtn).CornerRadius = UDim.new(0, 6)

                ActionBtn.MouseButton1Click:Connect(function()
                    if ScriptUnloaded then return end
                    ToggleEquipItemOnTarget(item)
                end)
            end
        end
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
            SelectedEditItemId = nil
            TargetMenu.Visible = false
            TriggerAutoSave()
            UpdateHeaderAndTargetUI()
            RenderGrid()
        end)
    end

    for k, ent in pairs(WhitelistedUsers) do
        local plr = ResolvePlayerByWhitelistKey(k)
        local tag = (k == string.lower(LocalPlayer.Name)) and " [YOU]" or (plr and " [WL • ONLINE]" or " [WL]")
        AddDropdownRow(k, "@" .. ent.Username .. tag, true)
    end

    for _, plr in ipairs(Players:GetPlayers()) do
        local k = string.lower(plr.Name)
        AddDropdownRow(k, "@" .. plr.Name .. " (+ Whitelist)", false)
    end

    TargetMenu.CanvasSize = UDim2.fromOffset(0, order * 27 + 8)
end

TargetDropdownBtn.MouseButton1Click:Connect(function()
    TargetMenu.Visible = not TargetMenu.Visible
    if TargetMenu.Visible then
        RebuildTargetDropdown()
    end
end)

local function AddInputToWhitelist()
    local raw = string.gsub(WhitelistInput.Text, "^%s*(.-)%s*$", "%1")
    if raw == "" then return end

    local matchedName = raw
    for _, plr in ipairs(Players:GetPlayers()) do
        if string.lower(plr.Name) == string.lower(raw) or string.lower(plr.DisplayName) == string.lower(raw) then
            matchedName = plr.Name
            break
        end
    end

    local key = EnsureWhitelistEntry(matchedName)
    ActiveTargetKey = key
    SelectedEditItemId = nil
    WhitelistInput.Text = ""
    TargetMenu.Visible = false
    TriggerAutoSave()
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
    end
    RestoreKorlesChar(uid, char)
    entry.Outfit = CreateEmptyOutfitState()
end

DelWhitelistBtn.MouseButton1Click:Connect(function()
    local selfKey = string.lower(LocalPlayer.Name)
    if ActiveTargetKey == selfKey then
        ResetOutfitForKey(selfKey)
        SelectedEditItemId = nil
        TriggerAutoSave()
        UpdateHeaderAndTargetUI()
        RenderGrid()
        StatusFooter.Text = "AVATAR SENDIRI DI-RESET (TIDAK BISA HAPUS DIRI SENDIRI DARI WHITELIST)"
        return
    end
    local removedName = WhitelistedUsers[ActiveTargetKey] and WhitelistedUsers[ActiveTargetKey].Username or ActiveTargetKey
    ResetOutfitForKey(ActiveTargetKey)
    WhitelistedUsers[ActiveTargetKey] = nil
    ActiveTargetKey = selfKey
    SelectedEditItemId = nil
    TriggerAutoSave()
    UpdateHeaderAndTargetUI()
    RenderGrid()
    StatusFooter.Text = string.format("DIHAPUS DARI WHITELIST: @%s", removedName)
end)

ResetTargetBtn.MouseButton1Click:Connect(function()
    ResetOutfitForKey(ActiveTargetKey)
    SelectedEditItemId = nil
    TriggerAutoSave()
    UpdateHeaderAndTargetUI()
    RenderGrid()
    StatusFooter.Text = "TARGET AVATAR DIKEMBALIKAN KE SEMULA"
end)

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
        TargetMenu.Visible = false
    end
end)

--// Terapkan ulang outfit tersimpan saat script pertama kali dijalankan
if HasLoadedSave then
    for k, entry in pairs(WhitelistedUsers) do
        local plr = ResolvePlayerByWhitelistKey(k)
        if plr and plr.Character then
            ApplyOutfitToCharacter(plr.UserId, plr.Character, entry.Outfit)
        end
    end
end

UpdateHeaderAndTargetUI()
RenderGrid()
