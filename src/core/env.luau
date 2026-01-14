--!nolint
--[[
    ScriptLoader v2 - Core Environment
    =====================================
    Lightweight environment setup with:
    - GG super global
    - Comprehensive service aliasing
    - Device detection
    - Player references
    - Executor capability detection

    Service Aliases Strategy:
    - Short (1-2 char): Most used (P, W, H, L, R, C)
    - Medium: Common services
    - Full: Always available as GG[ServiceName]
]]

------------- Anti-Reexecute -------------

if GG_v2_env_loaded then
    return warn("[ScriptLoader v2] Environment already loaded")
end
GG_v2_env_loaded = true

------------- Super Global Setup -------------

local GG = (getgenv and getgenv()) or _G or shared

if not GG then
    return game:GetService("Players").LocalPlayer:Kick("GG not found - executor not supported")
end

-- Self-reference
GG.GG = GG

------------- Game Load Wait -------------

if not game:IsLoaded() then
    game.Loaded:Wait()
end

------------- Version Info -------------

GG.ScriptLoader = {
    Version = "2.0.0",
    Name = "ScriptLoader",
}

------------- Service Setup -------------

-- Comprehensive service registry
-- Format: ServiceName = Alias (or nil for full name only)
local Services = {
    -- Core (short aliases)
    Players = "P",
    Workspace = "W",
    RunService = "H",
    Lighting = "L",
    ReplicatedStorage = "R",
    CoreGui = "C",

    -- UI/Input (medium aliases)
    UserInputService = "UIS",
    GuiService = "GuiS",
    StarterGui = "StarterGui",
    TextService = "TextService",
    ContextActionService = "Context",
    StarterPlayer = "StarterPlayer",
    StarterPack = "StarterPack",

    -- Network/HTTP
    HttpService = "Http",
    HttpRbxApiService = "HttpApi",
    TeleportService = "Teleport",

    -- Script/Runtime
    ScriptContext = "ScriptCtx",
    ServerScriptService = "ServerScript",
    ServerStorage = "ServerStore",
    ReplicatedFirst = "RepFirst",
    RunService = "RunS",
    ScriptContext = "ScriptCtx",

    -- Content/Assets
    ContentProvider = "Content",
    InsertService = "Insert",
    AssetService = "Asset",
    MeshContentProvider = "MeshContent",
    SolidModelContentProvider = "SolidContent",

    -- Game/Player data
    Teams = "Teams",
    MarketplaceService = "Marketplace",
    GamePassService = "GamePass",
    PointsService = "Points",
    BadgeService = "Badge",
    GroupService = "Group",
    FriendService = "Friend",

    -- Physics
    PhysicsService = "Physics",
    CollisionService = "Collision",

    -- Audio/Visual
    SoundService = "Sound",
    TweenService = "Tween",
    Lighting = "Lighting",

    -- Chat/Communication
    Chat = "Chat",
    TextChatService = "TextChat",

    -- Detection/Analytics
    CollectionService = "Collection",
    LocalizationService = "Localization",
    PolicyService = "Policy",
    AnalyticsService = "Analytics",

    -- Debug/Dev
    LogService = "Log",
    DebuggerManager = "Debugger",
    TestService = "Test",
    ChangeHistoryService = "ChangeHistory",
    Selection = "Selection",
    StudioService = "Studio",

    -- System
    Debris = "Debris",
    Stats = "Stats",
    Visit = "Visit",
    GamepadService = "Gamepad",
    HapticService = "Haptic",
    VRService = "VR",
    TouchInputService = "TouchInput",
    NotificationService = "Notification",
    PermissionsService = "Permissions",

    -- Misc
    Geometry = "Geometry",
    LanguageService = "Language",
    AdService = "Ad",
    CookiesService = "Cookies",
    DraggerService = "Dragger",
    DraftsService = "Drafts",
    FilteredSelection = "Filtered",
    HSRDataContentProvider = "HSRData",
    MemStorageService = "MemStore",
    PluginDebugService = "PluginDebug",
    PluginGuiService = "PluginGui",
    ProcessInstancePhysicsService = "ProcessPhysics",
    VirtualInputManager = "VirtualInput",
}

-- Load and alias services
for serviceName, alias in Services do
    local success, service = pcall(game.GetService, game, serviceName)
    if success then
        -- Short alias
        if alias and alias ~= serviceName then
            GG[alias] = service
        end
        -- Full name always available
        GG[serviceName] = service
    elseif GG.Debug then
        warn("[ScriptLoader v2] Service not available: " .. serviceName)
    end
end

------------- Player References -------------

local P = GG.P
local W = GG.W

GG.selff = P.LocalPlayer
GG.PlayerGui = GG.selff:WaitForChild("PlayerGui", 30)
GG.PlayerScripts = GG.selff:WaitForChild("PlayerScripts", 30)
GG.Backpack = GG.selff:WaitForChild("Backpack", 30)
GG.Cam = W.CurrentCamera
GG.RNG = Random.new()

-- Character helpers
local function getCharacter()
    return GG.selff.Character
end

local function getRoot(char)
    char = char or getCharacter()
    if not char then
        return nil
    end
    return char:FindFirstChild("HumanoidRootPart")
        or char:FindFirstChild("RootPart")
        or char:FindFirstChildWhichIsA("BasePart")
end

local function getHumanoid(char)
    char = char or getCharacter()
    if not char then
        return nil
    end
    return char:FindFirstChildOfClass("Humanoid")
end

-- Current character references
GG.selc = getCharacter()
GG.HumRSelf = getRoot()
GG.HumSelf = getHumanoid()
GG.GravitySelf = W.Gravity

-- Character added handler
GG.selff.CharacterAdded:Connect(function(char)
    GG.selc = char
    repeat
        task.wait()
        GG.HumRSelf = getRoot(char)
        GG.HumSelf = getHumanoid(char)
    until GG.HumRSelf and GG.HumSelf
    if GG.Debug then
        print("[ScriptLoader v2] Character loaded")
    end
end)

------------- Device Detection -------------

local UserInputService = GG.UIS

if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then
    GG.Device = "Mobile"
elseif UserInputService.KeyboardEnabled and UserInputService.MouseEnabled then
    GG.Device = "PC"
elseif UserInputService.GamepadEnabled then
    GG.Device = "Console"
else
    GG.Device = "Unknown"
end

------------- Executor Capability Detection -------------

local function checkCapability(fn, name)
    if fn then
        local info = getinfo and getinfo(fn)
        return info and info.what or true
    end
    return false
end

GG.Capabilities = {
    getgc = checkCapability(getgc, "getgc"),
    firetouchinterest = checkCapability(firetouchinterest, "firetouchinterest"),
    fireproximityprompt = checkCapability(fireproximityprompt, "fireproximityprompt"),
    isnetworkowner = checkCapability(isnetworkowner, "isnetworkowner"),
    clonefunction = checkCapability(clonefunction, "clonefunction"),
    cloneref = checkCapability(cloneref, "cloneref"),
    hookfunction = checkCapability(hookfunction, "hookfunction") or checkCapability(hookfunc, "hookfunc"),
    hookmetamethod = checkCapability(hookmetamethod, "hookmetamethod"),
    newcclosure = checkCapability(newcclosure, "newcclosure"),
    newlclosure = checkCapability(newlclosure, "newlclosure"),
    -- File system
    isfile = checkCapability(isfile, "isfile"),
    writefile = checkCapability(writefile, "writefile"),
    readfile = checkCapability(readfile, "readfile"),
    makefolder = checkCapability(makefolder, "makefolder"),
    listfiles = checkCapability(listfiles, "listfiles"),
    appendfile = checkCapability(appendfile, "appendfile"),
    delfile = checkCapability(delfile, "delfile"),
    delfolder = checkCapability(delfolder, "delfolder"),
    -- HTTP
    http_request = checkCapability(http_request or request, "request"),
    queue_on_teleport = checkCapability(queueonteleport or queue_on_teleport
        or (syn and syn.queue_on_teleport)
        or (fluxus and fluxus.queue_on_teleport), "queue_on_teleport"),
}

-- Alias for convenience
GG.Caps = GG.Capabilities

------------- OBF Fixer (Legacy Compatibility) -------------

GG.LPH_NO_VIRTUALIZE = function(...)
    return ...
end

GG.IB_NO_VIRTUALIZE = function(...)
    return ...
end

------------- Core References (Clean) -------------

-- Standard library shortcuts
GG.task = task
GG.table = table
GG.string = string
GG.math = math
GG.coroutine = coroutine
GG.buffer = buffer
GG.utf8 = utf8
GG.bit32 = bit32
GG.cjson = cjson
GG.crypt = crypt
GG.debug = debug
GG.os = os
GG.io = io
GG.utf8 = utf8

-- Common shortcuts
GG.wait = task.wait
GG.delay = task.delay
GG.spawn = task.spawn
GG.defer = task.defer

------------- Service Helper -------------

-- Helper to get any service on demand
function GG.GetService(serviceName)
    if GG[serviceName] then
        return GG[serviceName]
    end
    local service = game:GetService(serviceName)
    GG[serviceName] = service
    return service
end

-- List all cached services
function GG.ListServices()
    local list = {}
    for name, svc in pairs(Services) do
        if type(svc) == "string" and GG[svc] then
            list[name] = svc
        end
    end
    return list
end

------------- Return GG -------------

return GG
