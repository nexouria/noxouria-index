--// NOXOURIA INDEX LARP (v10 - CUSTOM WHITELIST & KORLES R6/R15)
--// Strict 13-Item Whitelist + Username Whitelist Target + Integrated Headless & Korblox (R15 & R6)

if _G.NoxouriaIndexCleanup then pcall(_G.NoxouriaIndexCleanup) end
if _G.NexouriaCatalogCleanup then pcall(_G.NexouriaCatalogCleanup) end

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local CoreGui = game:GetService("CoreGui")
local AvatarEditorService = pcall(function() return game:GetService("AvatarEditorService") end) and game:GetService("AvatarEditorService") or nil

local LocalPlayer = Players.LocalPlayer
local ScriptUnloaded = false
local Connections = {}

--// Opsional: Tambahkan username teman di sini agar otomatis masuk Whitelist saat execute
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

--// ==========================================
--// DAFTAR ITEM WHITELIST (HANYA 13 ITEM INI)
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
    {Id = 18967867168, Name = "Stormbreak Horns of the Tempest Skies", Tag = "OFFSALE", Price = 850000},
    {Id = 10159600649, Name = "8-Bit Royal Crown",                     Tag = "LIMITED", Price = 24000},
    {Id = 1744060292,  Name = "Silver King of the Night",              Tag = "LIMITED", Price = 145000},
    {Id = 1744061547,  Name = "Black Iron King of the Night",          Tag = "LIMITED", Price = 95000},
    {Id = 244159356,   Name = "Snow Queen's Necklace",                 Tag = "NECK",    Price = 32000},
}

local RenderGrid

--// Auto-verifikasi Asset ID resmi Roblox agar thumbnail & mesh 100% akurat
task.spawn(function()
    if not AvatarEditorService then return end
    for _, item in ipairs(WhitelistCatalog) do
        if ScriptUnloaded then break end
        pcall(function()
            local params = CatalogSearchParams.new()
            params.SearchKeyword = item.Name
            params.CreatorName = "Roblox"
            params.Limit = 10
            local pages = AvatarEditorService:SearchCatalog(params)
            local targetLower = string.lower(item.Name)
            for _, res in ipairs(pages:GetCurrentPage()) do
                if res.Name and string.lower(res.Name) == targetLower and tonumber(res.Id) then
                    item.Id = tonumber(res.Id)
                    local livePrice = tonumber(res.LowestResalePrice) or tonumber(res.LowestPrice) or tonumber(res.Price)
                    if livePrice and livePrice > 0 then
                        item.Price = livePrice
                    end
                    break
                end
            end
        end)
        task.wait(0.05)
    end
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
        Korles = false
    }
end

local WhitelistedUsers = {}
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
--// KORLES ENGINE (HEADLESS + KORBLOX R15 & R6)
--// ==========================================
local HEADLESS_MESH_ID = "rbxassetid://1095708"
local KORBLOX_MESH_ID = "rbxassetid://101851696"
local KORBLOX_TEXTURE_ID = "rbxassetid://101851254"

local KorlesConnections = {} -- [userIdStr] = {conn1, conn2, ...}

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

    -- Mengunci Transparency agar tidak di-reset otomatis oleh R15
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

    -- Pasang SpecialMesh mikro agar kepala R15 (termasuk Dynamic Head) benar-benar hilang
    local mesh = Instance.new("SpecialMesh")
    mesh.Name = "NoxouriaHeadlessMesh"
    mesh.MeshType = Enum.MeshType.FileMesh
    mesh.MeshId = HEADLESS_MESH_ID
    mesh.Scale = Vector3.new(0.001, 0.001, 0.001)
    mesh.Parent = head

    -- Hapus wajah/decal jika dimuat terlambat oleh server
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

        -- Sembunyikan bagian kaki bawah R15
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
            mesh.Offset = Vector3.new(0, -0.35, 0) -- Menyesuaikan posisi paha R15
            mesh.Parent = upperLeg
        end
    else
        -- Fallback untuk game R6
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
--// ENGINE VISUAL AKSESORIS (R6 & R15)
--// ==========================================
local PendingTokens = {}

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

local function ApplyOutfitToCharacter(userId, char, outfitState)
    if not char or not outfitState then return end
    for _, item in pairs(outfitState.Accessories) do
        ApplyAccessoryAsync(userId, char, item.Id)
    end
    if outfitState.Korles then
        ApplyKorlesFull(userId, char)
    end
end

--// Auto-Reapply saat Player Whitelist Respawn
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
--// UI KATALOG (NOXOURIA INDEX LARP v10)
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
MainFrame.Size = UDim2.fromOffset(720, 490)
MainFrame.Position = UDim2.new(0.5, -360, 0.5, -245)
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
TitleLbl.Size = UDim2.new(0, 290, 1, 0)
TitleLbl.Position = UDim2.fromOffset(14, 0)
TitleLbl.BackgroundTransparency = 1
TitleLbl.Font = Enum.Font.GothamBlack
TitleLbl.Text = "NOXOURIA INDEX LARP  •  WHITELIST ONLY"
TitleLbl.TextColor3 = Color3.fromRGB(216, 180, 254)
TitleLbl.TextSize = 12
TitleLbl.TextXAlignment = Enum.TextXAlignment.Left
TitleLbl.Parent = Header

local KorlesBtn = Instance.new("TextButton")
KorlesBtn.Size = UDim2.fromOffset(118, 24)
KorlesBtn.Position = UDim2.new(1, -284, 0, 7)
KorlesBtn.BackgroundColor3 = Color3.fromRGB(46, 26, 78)
KorlesBtn.Font = Enum.Font.GothamBlack
KorlesBtn.Text = "KORLES: OFF"
KorlesBtn.TextColor3 = Color3.fromRGB(233, 213, 255)
KorlesBtn.TextSize = 10
KorlesBtn.Parent = Header
Instance.new("UICorner", KorlesBtn).CornerRadius = UDim.new(0, 6)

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

--// Scrollable Grid (Langsung 13 Item Whitelist)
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
GridLayout.CellSize = UDim2.fromOffset(162, 184)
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
StatusFooter.Text = "13 WHITELIST ITEMS READY  •  KORLES R15 & R6  •  [R-ALT] HIDE / SHOW"
StatusFooter.TextColor3 = Color3.fromRGB(190, 175, 225)
StatusFooter.TextSize = 9
StatusFooter.Parent = MainFrame
Instance.new("UICorner", StatusFooter).CornerRadius = UDim.new(0, 6)

--// ==========================================
--// LOGIKA EQUIP, KORLES & TARGET UPDATE
--// ==========================================
local function UpdateHeaderAndTargetUI()
    local key, entry = GetActiveTargetEntry()
    local outfit = entry.Outfit
    local isSelf = (key == string.lower(LocalPlayer.Name))
    local plr = ResolvePlayerByWhitelistKey(key)
    local statusTag = isSelf and " (YOU)" or (plr and " (IN SERVER)" or " (OFFLINE)")
    TargetDropdownBtn.Text = "TARGET: @" .. entry.Username .. statusTag .. " ▾"

    local kOn = outfit.Korles == true
    KorlesBtn.Text = kOn and "KORLES: ON" or "KORLES: OFF"
    KorlesBtn.BackgroundColor3 = kOn and Color3.fromRGB(219, 39, 119) or Color3.fromRGB(46, 26, 78)
end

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

    for idx, item in ipairs(WhitelistCatalog) do
        local equipped = outfit.Accessories[tostring(item.Id)] ~= nil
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
        TagBadge.Text = item.Tag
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
    end
    RestoreKorlesChar(uid, char)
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

UpdateHeaderAndTargetUI()
RenderGrid()
