--!nolint
--[[
    ScriptLoader V2 - Main Entry Point
    ====================================
    Universal Roblox Script Loader - All-in-One

    Usage:
        local GG = loadstring(game:HttpGet("https://raw.githubusercontent.com/MaouStan/Roblox/master/Utils/ScriptLoader/main.luau"))()

    Version: 2.0.0
    Author: MaouStan

    Features:
        - 60+ Roblox services with safe loading
        - Modular preload system with dependency resolution
        - 8 feature modules (Combat, GUI, Input, Movement, Http, Files, Queue, ToolSpawner)
        - Theme system, ESP, Keybinds, Auto-click, ToolSpawner
]]

------------- Version Info -------------

GG_v2_VERSION = "2.0.0"
GG_v2_NAME = "ScriptLoader"

------------- Anti-Reexecute -------------

if GG_v2_loaded then
    return warn("[" .. GG_v2_NAME .. " V2] Already loaded")
end
GG_v2_loaded = true

------------- Game Load Wait -------------

if not game:IsLoaded() then
    game.Loaded:Wait()
end

------------- Super Global Setup -------------

local GG = (getgenv and getgenv()) or _G or shared

if not GG then
    return game:GetService("Players").LocalPlayer:Kick("GG not found - executor not supported")
end

GG.GG = GG
_G.GG = GG
_G.ScriptLoader = {
    Version = GG_v2_VERSION,
    Name = GG_v2_NAME,
}

------------- Metatable System -------------
-- Set up metatable for GG with smart fallbacks
setmetatable(GG, {
    __index = function(tbl, key)
        -- 1. Try game:GetService() for service-like keys
        local service = pcall(function()
            return game:GetService(key)
        end)
        if service then
            local success, result = pcall(game.GetService, game, key)
            if success and result then
                tbl[key] = result  -- Cache for next access
                return result
            end
        end

        -- 2. Try _G fallback
        local gValue = rawget(_G, key)
        if gValue ~= nil then
            tbl[key] = gValue  -- Cache for next access
            return gValue
        end

        -- 3. Try getgenv() fallback
        local gev = getgenv and getgenv()[key]
        if gev ~= nil then
            tbl[key] = gev  -- Cache for next access
            return gev
        end

        -- 4. Return nil if not found
        return nil
    end,

    __newindex = function(tbl, key, value)
        -- Store in GG table FIRST (fast, no service calls)
        rawset(tbl, key, value)

        -- Optional: sync to _G/getgenv for global access
        rawset(_G, key, value)
        if getgenv then
            local genv = getgenv()
            if genv ~= tbl then
                genv[key] = value
            end
        end
    end,

    __call = function(tbl, ...)
        -- Allow GG() to return itself for chaining
        return tbl
    end,
})


------------- Settings -------------

LoaderSettings = (LoaderSettings and LoaderSettings.ExecutedByUser and LoaderSettings) or {
    AutoLoadModules = {"Files", "Http", "Movement", "Combat", "GUI", "Input", "Queue", "ToolSpawner", "Debug", "Instance", "Math", "Player"},
    Debug = false,
    AllowKickWithError = false,
}

GG.LoaderSettings = LoaderSettings

------------- CORE: ENVIRONMENT (env.luau) -------------

do
    -- Service Aliases Strategy
    local Services = {
        -- Core (short aliases)
        Players = "P", Workspace = "W", RunService = "H", Lighting = "L",
        ReplicatedStorage = "R", CoreGui = "C",
        -- UI/Input
        UserInputService = "UIS", GuiService = "GuiS", StarterGui = "StarterGui",
        TextService = "TextService", ContextActionService = "Context",
        StarterPlayer = "StarterPlayer", StarterPack = "StarterPack",
        -- Network/HTTP
        HttpService = "Http", TeleportService = "Teleport",
        -- Content
        InsertService = "Insert", AssetService = "Asset",
        -- Game data
        Teams = "Teams", MarketplaceService = "Marketplace",
        GroupService = "Group", BadgeService = "Badge",
        -- Physics
        PhysicsService = "Physics",
        -- Audio/Visual
        SoundService = "Sound", TweenService = "Tween",
        -- Chat
        Chat = "Chat",
        -- Detection
        CollectionService = "Collection", LocalizationService = "Localization",
        -- Debug
        LogService = "Log", TestService = "Test",
        -- System
        Debris = "Debris", Stats = "Stats", GamepadService = "Gamepad",
        HapticService = "Haptic", VRService = "VR",
        NotificationService = "Notification",
    }

    -- Safe service loading
    for serviceName, alias in pairs(Services) do
        local success, service = pcall(game.GetService, game, serviceName)
        if success then
            GG[alias] = service
            GG[serviceName] = service
        end
    end

    -- Player References (with metatable for auto-refresh)
    local P = GG.P
    local W = GG.W

    GG.selff = P.LocalPlayer
    GG.PlayerGui = GG.selff:WaitForChild("PlayerGui", 30)
    GG.Backpack = GG.selff:WaitForChild("Backpack", 30)
    GG.Cam = W.CurrentCamera

    -- Player reference proxy with metatable for auto-refresh
    -- Instead of storing actual values, store a proxy that always returns current values
    local PlayerRefs = {
        _char = GG.selff.Character,
        _hrp = GG.selff.Character and GG.selff.Character:FindFirstChild("HumanoidRootPart"),
        _hum = GG.selff.Character and GG.selff.Character:FindFirstChildOfClass("Humanoid"),
    }

    -- Update character refs
    local function updateCharRefs()
        PlayerRefs._char = GG.selff.Character
        PlayerRefs._hrp = PlayerRefs._char and PlayerRefs._char:FindFirstChild("HumanoidRootPart")
        PlayerRefs._hum = PlayerRefs._char and PlayerRefs._char:FindFirstChildOfClass("Humanoid")
    end

    -- Set up metatable for auto-refreshing player refs
    setmetatable(PlayerRefs, {
        __index = function(tbl, key)
            if key == "selc" then
                return tbl._char
            elseif key == "HumRSelf" then
                -- Refresh HRP reference every access
                tbl._hrp = tbl._char and tbl._char:FindFirstChild("HumanoidRootPart")
                return tbl._hrp
            elseif key == "HumSelf" then
                -- Refresh Humanoid reference every access
                tbl._hum = tbl._char and tbl._char:FindFirstChildOfClass("Humanoid")
                return tbl._hum
            end
            return rawget(tbl, key)
        end,
    })

    -- Assign proxy to GG
    GG.selc = PlayerRefs.selc
    GG.HumRSelf = PlayerRefs.HumRSelf
    GG.HumSelf = PlayerRefs.HumSelf

    -- Character tracking
    GG.selff.CharacterAdded:Connect(function(char)
        updateCharRefs()
    end)

    GG.selff.CharacterRemoving:Connect(function()
        PlayerRefs._char = nil
        PlayerRefs._hrp = nil
        PlayerRefs._hum = nil
    end)

    -- Device Detection
    local UIS = GG.UIS
    if UIS.TouchEnabled and not UIS.KeyboardEnabled then
        GG.Device = "Mobile"
    elseif UIS.KeyboardEnabled and UIS.MouseEnabled then
        GG.Device = "PC"
    elseif UIS.GamepadEnabled then
        GG.Device = "Console"
    else
        GG.Device = "Unknown"
    end

    -- Capability Detection
    local function checkCapability(fn)
        if fn then
            local info = getinfo and getinfo(fn)
            return info and info.what or true
        end
        return false
    end

    GG.Capabilities = {
        getgc = checkCapability(getgc),
        firetouchinterest = checkCapability(firetouchinterest),
        fireproximityprompt = checkCapability(fireproximityprompt),
        clonefunction = checkCapability(clonefunction),
        hookfunction = checkCapability(hookfunction) or checkCapability(hookfunc),
        isfile = checkCapability(isfile),
        writefile = checkCapability(writefile),
        readfile = checkCapability(readfile),
        http_request = checkCapability(http_request or request),
        queue_on_teleport = checkCapability(queueonteleport or queue_on_teleport),
    }
    GG.Caps = GG.Capabilities

    -- Service Helper
    function GG.GetService(serviceName)
        if GG[serviceName] then return GG[serviceName] end
        local service = game:GetService(serviceName)
        GG[serviceName] = service
        return service
    end

    function GG.ListServices()
        local list = {}
        for name, svc in pairs(Services) do
            if type(svc) == "string" and GG[svc] then
                list[name] = svc
            end
        end
        return list
    end

    -- Global Function Shortcuts (reduce service load)
    -- Task shortcuts
    wait = task.wait
    delay = task.delay
    spawn = task.spawn
    defer = task.defer

    -- Table shortcuts
    pir = pairs
    ipir = ipairs

    -- Pcall shortcuts
    pcal = pcall
    xpcal = xpcall

    -- Instance shortcuts
    Instancen = Instance.new

    -- Color3 shortcuts
    fromRGB = Color3.fromRGB
    fromHex = Color3.fromHex
    fromHSV = Color3.fromHSV
    toHSV = Color3.toHSV
    Col3new = Color3.new

    -- Font shortcuts
    FfromId = Font.fromId
    FfromEnum = Font.fromEnum
    FfromName = Font.fromName
    Fnew = Font.new

    -- Region3 shortcut
    Regnew = Region3.new

    -- TweenInfo, Rect, Vectors shortcuts
    TwInfo = TweenInfo.new
    Rectn = Rect.new
    Vec3 = Vector3.new
    Vec2 = Vector2.new

    -- UDim2 shortcut
    UDim2new = UDim2.new

    -- CFrame shortcuts (already defined above, keeping for consistency)
    -- GG.CF, GG.CFAg, GG.CFLook already exist

    -- String shortcuts
    strsub = string.sub
    strfind = string.find
    strmatch = string.match
    strgmatch = string.gmatch
    strrep = string.rep
    strbyte = string.byte
    strchar = string.char
    strlower = string.lower
    strupper = string.upper
    strformat = string.format
    strlen = string.len
    strsplit = string.split

    -- Math shortcuts
    mmin = math.min
    mmax = math.max
    mfloor = math.floor
    mceil = math.ceil
    mround = math.round
    mabs = math.abs
    mrandom = math.random
    mrad = math.rad
    mdeg = math.deg
    msin = math.sin
    mcos = math.cos
    mtan = math.tan
    masin = math.asin
    macos = math.acos
    matan = math.atan2
    mclamp = math.clamp
    mlerp = math.lerp

    -- Tick (time shortcuts)
    tick = tick
    time = os.time
    clock = os.clock
    date = os.date
end

------------- CORE: UTILS (utils.luau) -------------

do
    GG.Utils = {}
    GG.Threads = {}

    function GG.Utils.Spawn(fn)
        return task.spawn(fn)
    end

    function GG.Utils.Safe(fn, ...)
        local success, result = pcall(fn, ...)
        if not success then
            warn("[ScriptLoader V2] Error: " .. tostring(result))
        end
        return success, result
    end

    function GG.Utils.Merge(...)
        local result = {}
        for i = 1, select("#", ...) do
            local tbl = select(i, ...)
            if type(tbl) == "table" then
                for k, v in pairs(tbl) do
                    result[k] = v
                end
            end
        end
        return result
    end

    function GG.Utils.GetRoot(char)
        char = char or GG.selc
        if not char then return nil end
        return char:FindFirstChild("HumanoidRootPart")
    end

    function GG.Utils.GetHumanoid(char)
        char = char or GG.selc
        if not char then return nil end
        return char:FindFirstChildOfClass("Humanoid")
    end

    function GG.Utils.IsA(instance, className)
        return typeof(instance) == "Instance" and instance:IsA(className)
    end

    function GG.Utils.Notify(title, message, duration)
        duration = duration or 3
        pcall(function()
            game:GetService("StarterGui"):SetCore("ChatMakeSystemMessage", {
                Text = "[" .. title .. "] " .. message,
                Color = Color3.fromRGB(255, 255, 0),
            })
        end)
        warn("[" .. title .. "] " .. message)
    end
    GG.Notify = GG.Utils.Notify

    -- Thread Management
    function GG.Utils.Thread(name, fn)
        if GG.Threads[name] then
            local status = coroutine.status(GG.Threads[name])
            if status ~= "dead" then
                coroutine.close(GG.Threads[name])
            end
        end
        local wrapped = function()
            local success, err = pcall(fn)
            if not success then
                warn("[Thread:" .. name .. "] " .. tostring(err))
                GG.Threads[name] = nil
            end
        end
        local co = coroutine.create(wrapped)
        GG.Threads[name] = co
        coroutine.resume(co)
        return co
    end

    function GG.Utils.StopThread(name)
        if GG.Threads[name] then
            coroutine.close(GG.Threads[name])
            GG.Threads[name] = nil
            return true
        end
        return false
    end

    function GG.Utils.IsThreadRunning(name)
        if GG.Threads[name] then
            local status = coroutine.status(GG.Threads[name])
            return status == "running" or status == "suspended"
        end
        return false
    end

    function GG.Utils.StopAllThreads()
        local count = 0
        for name, co in pairs(GG.Threads) do
            if co then
                local status = coroutine.status(co)
                if status == "suspended" or status == "running" then
                    coroutine.close(co)
                    count = count + 1
                end
                GG.Threads[name] = nil
            end
        end
        return count
    end

    -- Metatable Utilities
    -- Create a read-only table (useful for constants)
    function GG.Utils.ReadOnly(tbl)
        return setmetatable({}, {
            __index = tbl,
            __newindex = function()
                error("Cannot modify read-only table", 2)
            end,
            __pairs = function()
                return pairs(tbl)
            end,
            __ipairs = function()
                return ipairs(tbl)
            end,
        })
    end

    -- Create a table with default values
    function GG.Utils.WithDefaults(defaults)
        return setmetatable({}, {
            __index = defaults,
        })
    end

    -- Create a computed property table
    function GG.Utils.Computed(getters, setters)
        local computed = {}
        return setmetatable(computed, {
            __index = function(_, key)
                local fn = getters[key]
                if fn then
                    return fn()
                end
                return rawget(computed, key)
            end,
            __newindex = function(_, key, value)
                local fn = setters and setters[key]
                if fn then
                    fn(value)
                else
                    rawset(computed, key, value)
                end
            end,
        })
    end

    -- Deep clone a table
    function GG.Utils.Clone(tbl)
        local function deepcopy(original)
            local copy
            if type(original) == "table" then
                copy = {}
                for key, value in next, original, nil do
                    copy[deepcopy(key)] = deepcopy(value)
                end
                setmetatable(copy, deepcopy(getmetatable(original)))
            else
                copy = original
            end
            return copy
        end
        return deepcopy(tbl)
    end

    function GG.Utils.ListThreads()
        local list = {}
        for name in pairs(GG.Threads) do
            table.insert(list, name)
        end
        return list
    end

    -- Table to list converter
    function GG.Utils.TableToList(tbl, keySelector)
        local result = {}
        for k, v in pairs(tbl) do
            table.insert(result, keySelector(k, v))
        end
        return result
    end

    -- Distance check helper
    function GG.Utils.InDistance(pos1, pos2, maxDist)
        return (pos1 - pos2).Magnitude <= maxDist
    end

    -- GetPcall helper for xpcall error handling
    function GG.GetPcall(err)
        return warn("[ScriptLoader V2] Error: " .. tostring(err))
    end

    -- CFrame shortcuts
    function GG.CF(x, y, z)
        if y then
            return CFrame.new(x, y, z)
        else
            return CFrame.new(x)
        end
    end

    function GG.CFAg(x, y, z)
        return CFrame.Angles(x or 0, y or 0, z or 0)
    end

    function GG.CFLook(pos, target, up)
        up = up or Vector3.new(0, 1, 0)
        return CFrame.lookAt(pos, target, up)
    end

    -- Get both RootPart and Humanoid from character
    function GG.rootHum(char)
        char = char or GG.selc
        if not char then return nil, nil end
        local hrp = char:FindFirstChild("HumanoidRootPart")
        local hum = char:FindFirstChildOfClass("Humanoid")
        return hrp, hum
    end
end

------------- CORE: COMMONF (common utilities) -------------

do
    GG.CommonF = {}
    local runningThreads = {}

    -- Thread management (compatible with old pattern)
    function GG.CommonF:Threads(name, enabled, fn)
        -- Stop existing thread
        if runningThreads[name] then
            GG.Utils.StopThread(name)
            runningThreads[name] = nil
        end

        -- Start new thread if enabled
        if enabled and fn then
            runningThreads[name] = true
            GG.Utils.Thread(name, function()
                fn()
                runningThreads[name] = nil
            end)
        end
    end

    -- Spawn a thread (fire and forget)
    function GG.CommonF:spawnThread(fn)
        task.spawn(fn)
    end

    -- Network ownership check
    function GG.CommonF:isnetworkowner(part)
        if not part then return false end
        pcall(function()
            return part:GetNetworkOwner() == GG.selff
        end)
        return false
    end

    -- Equip tool
    function GG.CommonF:EquipTool(tool)
        if tool and GG.selc and GG.selc:FindFirstChild("Humanoid") then
            if tool.Parent == GG.selff.Backpack then
                GG.selc.Humanoid:EquipTool(tool)
            end
        end
    end

    -- Teleport with animation load wait
    function GG.CommonF:TpAL(cframe, waitTime)
        waitTime = waitTime or 0.05
        if GG.HumRSelf then
            GG.HumRSelf.CFrame = cframe
            task.wait(waitTime)
        end
    end

    -- Simple teleport
    function GG.CommonF:Tp(cframe)
        if GG.HumRSelf then
            GG.HumRSelf.CFrame = cframe
            GG.HumRSelf.Velocity = Vector3.new(0, 0, 0)
            GG.HumRSelf.RotVelocity = Vector3.new(0, 0, 0)
        end
    end

    -- Find proximity prompt in descendants
    function GG.CommonF:findPrompt(descendants)
        for _, child in pairs(descendants) do
            if GG.Utils.IsA(child, "ProximityPrompt") then
                return child
            end
        end
        return nil
    end

    -- Table to list converter (alias)
    function GG.CommonF:tableToList(tbl, keySelector)
        return GG.Utils.TableToList(tbl, keySelector)
    end

    -- Set notify function
    function GG.CommonF:SetNotify(fn)
        GG.Notify = fn
    end

    -- Notify wrapper
    function GG.CommonF:Notify(title, message, duration)
        if GG.Notify then
            GG.Notify(title, message, duration)
        else
            warn("[" .. title .. "] " .. message)
        end
    end
end

------------- CORE: STATE (state.luau) -------------

do
    local states = {}

    -- Create a new state container with automatic merge on reload
    function GG.State.Create(name, schema)
        if states[name] then
            -- State exists - merge new schema into existing
            local existing = states[name]
            for key, value in pairs(schema) do
                if existing[key] == nil then
                    existing[key] = value
                end
            end
            return existing
        end

        -- Create new state with metatable for tracking
        local newState = schema or {}

        -- Set up metatable for state management
        setmetatable(newState, {
            __index = function(tbl, key)
                -- Allow accessing nested paths like "PlayerData.Level"
                if type(key) == "string" and key:match("%.%) then
                    local parts = {}
                    for part in key:gmatch("[^.]+") do
                        table.insert(parts, part)
                    end
                    local current = tbl
                    for _, part in ipairs(parts) do
                        if type(current) == "table" then
                            current = current[part]
                        else
                            return nil
                        end
                    end
                    return current
                end
                return rawget(tbl, key)
            end,

            __newindex = function(tbl, key, value)
                -- Track changes for debugging
                if GG.Debug then
                    print("[State] " .. tostring(name) .. "." .. tostring(key) .. " = " .. tostring(value))
                end
                rawset(tbl, key, value)
            end,
        })

        states[name] = newState
        return newState
    end

    -- Get a state container
    function GG.State.Get(name)
        return states[name]
    end

    -- List all state containers
    function GG.State.List()
        local list = {}
        for name in pairs(states) do
            table.insert(list, name)
        end
        return list
    end

    -- Clear all states (useful for full reload)
    function GG.State.ClearAll()
        for name in pairs(states) do
            states[name] = nil
        end
    end
end

------------- CORE: PRELOAD (preload.luau) -------------

do
    local registry = {}
    local loaded = {}
    local states = {}

    GG.Preload = {}

    function GG.Preload.Register(name, def)
        def.name = name
        def.version = def.version or "1.0.0"
        def.dependencies = def.dependencies or {}
        registry[name] = def
        states[name] = "unloaded"
    end

    function GG.Preload.Load(name)
        if loaded[name] then return loaded[name] end

        local module = registry[name]
        if not module then
            error("Module not found: " .. name)
        end

        states[name] = "loading"

        for _, dep in ipairs(module.dependencies) do
            if not loaded[dep] then
                GG.Preload.Load(dep)
            end
        end

        local success, result = pcall(module.init, GG)

        if success then
            loaded[name] = result
            states[name] = "loaded"
            return result
        else
            states[name] = "failed"
            error("Failed to load '" .. name .. "': " .. tostring(result))
        end
    end

    function GG.Preload.AutoLoad(names)
        for _, name in ipairs(names) do
            GG.Preload.Load(name)
        end
    end

    function GG.Preload.Get(name)
        return loaded[name]
    end

    function GG.Preload.IsLoaded(name)
        return states[name] == "loaded"
    end

    function GG.Preload.List()
        local list = {}
        for name in pairs(registry) do
            table.insert(list, name)
        end
        return list
    end

    function GG.Preload.Unload(name)
        if loaded[name] then
            if registry[name].cleanup then
                pcall(registry[name].cleanup, loaded[name])
            end
            loaded[name] = nil
            states[name] = "unloaded"
            return true
        end
        return false
    end

    function GG.Preload.Info(name)
        local module = registry[name]
        if not module then return nil end
        return {
            name = name,
            version = module.version,
            state = states[name] or "unknown",
            dependencies = module.dependencies or {},
        }
    end

    -- Metatable for lazy-loading modules
    -- Allows accessing modules like GG.Movement without calling Load first
    setmetatable(GG.Preload, {
        __index = function(tbl, key)
            -- Check if this is a registered module
            if registry[key] and not loaded[key] then
                return GG.Preload.Load(key)
            end
            -- Return nil for unknown keys
            return nil
        end,
    })

    -- Auto-load configured modules
    if LoaderSettings.AutoLoadModules then
        GG.Preload.AutoLoad(LoaderSettings.AutoLoadModules)
    end
end

------------- MODULE: FILES -------------

GG.Preload.Register("Files", {
    version = "1.0.0",
    dependencies = {},
    init = function(GG)
        if not isfile or not writefile then return nil end

        local Files = {}
        local basePath = "ScriptLoader/"

        function Files.Write(folder, fileName, content)
            local path = basePath .. folder
            if not isfolder(path) then makefolder(path) end
            local data = type(content) == "table" and GG.HttpService:JSONEncode(content) or content
            return writefile(path .. "/" .. fileName, tostring(data))
        end

        function Files.Read(folder, fileName)
            local path = basePath .. folder .. "/" .. fileName
            if not isfile(path) then return nil end
            local content = readfile(path)
            local success, result = pcall(GG.HttpService.JSONDecode, GG.HttpService, content)
            return success and result or content
        end

        function Files.List(folder)
            if not listfiles then return {} end
            local ok, files = pcall(listfiles, basePath .. folder)
            if not ok then return {} end
            local result = {}
            for _, file in files do
                table.insert(result, file:match("([^/\\]+)$") or file)
            end
            return result
        end

        return Files
    end,
})

------------- MODULE: HTTP -------------

GG.Preload.Register("Http", {
    version = "1.0.0",
    dependencies = {},
    init = function(GG)
        local requestFunc = http_request or request
        if not requestFunc then return nil end

        local Http = {}

        function Http.Get(url, headers)
            local req = {Url = url, Method = "GET", Headers = headers or {}}
            local success, response = pcall(requestFunc, req)
            if success then
                return {success = true, body = response.Body, status = response.StatusCode}
            end
            return {success = false}
        end

        function Http.Post(url, data, headers)
            local body = type(data) == "table" and GG.HttpService:JSONEncode(data) or data
            local h = headers or {}
            h["Content-Type"] = h["Content-Type"] or "application/json"
            local req = {Url = url, Method = "POST", Headers = h, Body = body}
            local success, response = pcall(requestFunc, req)
            if success then
                return {success = true, body = response.Body, status = response.StatusCode}
            end
            return {success = false}
        end

        function Http.Discord(url, title, message)
            local embeds = {{title = title, description = message, color = 16711680}}
            local payload = {content = "", embeds = embeds}
            local req = {
                Url = url,
                Method = "POST",
                Headers = {["Content-Type"] = "application/json"},
                Body = GG.HttpService:JSONEncode(payload)
            }
            return pcall(requestFunc, req)
        end

        return Http
    end,
})

------------- MODULE: MOVEMENT -------------

GG.Preload.Register("Movement", {
    version = "1.0.0",
    dependencies = {},
    init = function(GG)
        local Movement = {}
        local noclipConn = nil

        function Movement.Teleport(target)
            local hrp = GG.HumRSelf
            if not hrp then return false end

            local cf = target
            if typeof(target) == "Vector3" then
                cf = CFrame.new(target)
            elseif GG.Utils.IsA(target, "BasePart") then
                cf = target.CFrame
            elseif GG.Utils.IsA(target, "Model") then
                local root = target:FindFirstChild("HumanoidRootPart")
                cf = root and root.CFrame
            end

            if cf then
                hrp.CFrame = cf
                return true
            end
            return false
        end

        function Movement.Noclip(enabled)
            if noclipConn then
                noclipConn:Disconnect()
                noclipConn = nil
            end
            if not enabled then return end

            noclipConn = GG.RunS.Stepped:Connect(function()
                if GG.selc then
                    for _, child in GG.selc:GetDescendants() do
                        if GG.Utils.IsA(child, "BasePart") then
                            child.CanCollide = false
                        end
                    end
                end
            end)
        end

        function Movement.SetWalkSpeed(speed)
            local hum = GG.Utils.GetHumanoid()
            if hum then hum.WalkSpeed = speed end
        end

        function Movement.SetJumpPower(power)
            local hum = GG.Utils.GetHumanoid()
            if hum then
                hum.JumpPower = power
                hum.UseJumpPower = true
            end
        end

        function Movement.Cleanup()
            Movement.Noclip(false)
        end

        return Movement
    end,
    cleanup = function(m) m.Cleanup() end,
})

------------- MODULE: COMBAT -------------

GG.Preload.Register("Combat", {
    version = "1.0.0",
    dependencies = {},
    init = function(GG)
        local Combat = {}
        local autoClicking = false
        local targetMethod = "nearest"
        local attackRange = 50
        local clickDelay = 0.1

        function Combat.GetTargets(filterFunc)
            local targets = {}
            local localPlayer = GG.P.LocalPlayer

            for _, player in ipairs(GG.P:GetPlayers()) do
                if player ~= localPlayer then
                    local char = player.Character
                    if char then
                        local humanoid = char:FindFirstChildOfClass("Humanoid")
                        local hrp = char:FindFirstChild("HumanoidRootPart")
                        if humanoid and hrp and humanoid.Health > 0 then
                            local target = {
                                player = player,
                                character = char,
                                humanoid = humanoid,
                                hrp = hrp,
                                health = humanoid.Health,
                                distance = (hrp.Position - GG.HumRSelf.Position).Magnitude,
                            }
                            if not filterFunc or filterFunc(target) then
                                table.insert(targets, target)
                            end
                        end
                    end
                end
            end
            return targets
        end

        function Combat.SelectTarget(method)
            method = method or targetMethod
            local targets = Combat.GetTargets()
            if #targets == 0 then return nil end

            if method == "nearest" then
                table.sort(targets, function(a, b) return a.distance < b.distance end)
            elseif method == "lowest" then
                table.sort(targets, function(a, b) return a.health < b.health end)
            elseif method == "random" then
                return targets[math.random(1, #targets)]
            end
            return targets[1]
        end

        function Combat.SetTargetMethod(method)
            targetMethod = method
        end

        function Combat.SetRange(range)
            attackRange = range or 50
        end

        function Combat.IsInRange(target, range)
            range = range or attackRange
            if type(target) == "table" and target.hrp then
                return target.distance <= range
            end
            return false
        end

        function Combat.ClickAt(target)
            if not target or not target.hrp then return false end

            local VirtualInput = game:GetService("VirtualInputManager")
            if VirtualInput then
                pcall(function()
                    VirtualInput:SendMouseButtonEvent(1, 1, 0, true)
                    VirtualInput:SendMouseButtonEvent(1, 1, 0, false)
                end)
            end
            return true
        end

        function Combat.StartAutoClick(settings)
            settings = settings or {}
            local cps = settings.cps or 10
            local range = settings.range or attackRange
            local method = settings.method or targetMethod

            if autoClicking then
                Combat.StopAutoClick()
            end

            autoClicking = true
            local delay = 1 / cps

            GG.Utils.Thread("AutoClick", function()
                while autoClicking do
                    local target = Combat.SelectTarget(method)
                    if target and Combat.IsInRange(target, range) then
                        Combat.ClickAt(target)
                    end
                    task.wait(delay)
                end
            end)
        end

        function Combat.StopAutoClick()
            autoClicking = false
            GG.Utils.StopThread("AutoClick")
        end

        function Combat.GodMode(enabled)
            local hum = GG.HumSelf
            if not hum then return false end
            if enabled then
                hum.MaxHealth = math.huge
                hum.Health = math.huge
            else
                hum.MaxHealth = 100
                hum.Health = 100
            end
            return true
        end

        function Combat.TeleportTo(target, offset)
            offset = offset or Vector3.new(0, 0, 5)
            if not target or not target.hrp then return false end
            GG.HumRSelf.CFrame = target.hrp.CFrame + offset
            return true
        end

        function Combat.AimAt(target)
            if not target or not target.hrp then return nil end
            return CFrame.lookAt(GG.HumRSelf.Position, target.hrp.Position)
        end

        function Combat.GetHealth(target)
            if not target or not target.humanoid then return nil end
            return {
                current = target.humanoid.Health,
                max = target.humanoid.MaxHealth,
            }
        end

        function Combat.IsAlive(target)
            if not target or not target.humanoid then return false end
            return target.humanoid.Health > 0
        end

        function Combat.Cleanup()
            Combat.StopAutoClick()
        end

        return Combat
    end,
})

------------- MODULE: GUI -------------

GG.Preload.Register("GUI", {
    version = "1.0.0",
    dependencies = {},
    init = function(GG)
        local GUI = {}
        local notifications = {}

        GUI.Themes = {
            Dark = {
                Background = Color3.fromRGB(25, 25, 25),
                Secondary = Color3.fromRGB(40, 40, 40),
                Accent = Color3.fromRGB(0, 150, 255),
                Text = Color3.fromRGB(255, 255, 255),
                Border = Color3.fromRGB(60, 60, 60),
            },
            Neon = {
                Background = Color3.fromRGB(10, 10, 20),
                Secondary = Color3.fromRGB(20, 20, 40),
                Accent = Color3.fromRGB(0, 255, 255),
                Text = Color3.fromRGB(255, 255, 255),
                Border = Color3.fromRGB(0, 100, 150),
            },
        }

        local currentTheme = GUI.Themes.Dark

        function GUI.SetTheme(name)
            if GUI.Themes[name] then
                currentTheme = GUI.Themes[name]
                return true
            end
            return false
        end

        function GUI.GetTheme()
            return currentTheme
        end

        function GUI.GetContainer(name)
            name = name or "ScriptLoaderGUI"
            local existing = GG.C:FindFirstChild(name)
            if existing then existing:Destroy() end

            local container = Instance.new("ScreenGui")
            container.Name = name
            container.ResetOnSpawn = false
            container.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
            container.Parent = GG.C
            return container
        end

        function GUI.Notify(title, message, duration)
            duration = duration or 5
            local container = GUI.GetContainer("ScriptLoaderNotifications")

            local notification = Instance.new("Frame")
            notification.Name = "Notification_" .. tick()
            notification.Size = UDim2.new(0, 300, 0, 60)
            notification.Position = UDim2.new(1, 320, 0, 20 + #notifications * 70)
            notification.BackgroundColor3 = currentTheme.Secondary
            notification.BorderSizePixel = 2
            notification.BorderColor3 = currentTheme.Accent
            notification.Parent = container

            local corner = Instance.new("UICorner")
            corner.CornerRadius = UDim.new(0, 8)
            corner.Parent = notification

            local titleLbl = Instance.new("TextLabel")
            titleLbl.Size = UDim2.new(1, -20, 0, 25)
            titleLbl.Position = UDim2.new(0, 15, 0, 5)
            titleLbl.BackgroundTransparency = 1
            titleLbl.Text = tostring(title)
            titleLbl.TextColor3 = currentTheme.Text
            titleLbl.TextSize = 16
            titleLbl.Font = Enum.Font.GothamBold
            titleLbl.TextXAlignment = Enum.TextXAlignment.Left
            titleLbl.Parent = notification

            local msgLbl = Instance.new("TextLabel")
            msgLbl.Size = UDim2.new(1, -20, 1, -30)
            msgLbl.Position = UDim2.new(0, 15, 0, 30)
            msgLbl.BackgroundTransparency = 1
            msgLbl.Text = tostring(message)
            msgLbl.TextColor3 = currentTheme.Text
            msgLbl.TextSize = 14
            msgLbl.Font = Enum.Font.Gotham
            msgLbl.TextXAlignment = Enum.TextXAlignment.Left
            msgLbl.Parent = notification

            table.insert(notifications, notification)

            notification:TweenPosition(UDim2.new(1, -310, 0, 20 + #notifications * 70), "Out", "Quart", 0.3, true)

            if duration > 0 then
                task.delay(duration, function()
                    notification:TweenPosition(UDim2.new(1, 320, notification.Position.Y.Scale, notification.Position.Y.Offset), "In", "Quart", 0.3, true)
                    task.delay(0.35, function()
                        notification:Destroy()
                    end)
                end)
            end

            return notification
        end

        function GUI.CreateWindow(options)
            options = options or {}
            local name = options.Name or "Window"
            local size = options.Size or UDim2.new(0, 400, 0, 300)
            local title = options.Title or name

            local container = GUI.GetContainer("ScriptLoaderWindows")

            local window = Instance.new("Frame")
            window.Name = name
            window.Size = size
            window.Position = UDim2.new(0.5, -200, 0.5, -150)
            window.BackgroundColor3 = currentTheme.Background
            window.BorderSizePixel = 2
            window.BorderColor3 = currentTheme.Border
            window.Draggable = true
            window.Parent = container

            local corner = Instance.new("UICorner")
            corner.CornerRadius = UDim.new(0, 8)
            corner.Parent = window

            local titleBar = Instance.new("Frame")
            titleBar.Name = "TitleBar"
            titleBar.Size = UDim2.new(1, 0, 0, 30)
            titleBar.BackgroundColor3 = currentTheme.Secondary
            titleBar.BorderSizePixel = 0
            titleBar.Parent = window

            local titleLabel = Instance.new("TextLabel")
            titleLabel.Size = UDim2.new(1, -60, 1, 0)
            titleLabel.Position = UDim2.new(0, 10, 0, 0)
            titleLabel.BackgroundTransparency = 1
            titleLabel.Text = title
            titleLabel.TextColor3 = currentTheme.Text
            titleLabel.TextSize = 16
            titleLabel.Font = Enum.Font.GothamBold
            titleLabel.TextXAlignment = Enum.TextXAlignment.Left
            titleLabel.Parent = titleBar

            local closeBtn = Instance.new("TextButton")
            closeBtn.Size = UDim2.new(0, 30, 0, 30)
            closeBtn.Position = UDim2.new(1, -30, 0, 0)
            closeBtn.BackgroundTransparency = 1
            closeBtn.Text = "×"
            closeBtn.TextColor3 = Color3.fromRGB(244, 67, 54)
            closeBtn.TextSize = 20
            closeBtn.Font = Enum.Font.GothamBold
            closeBtn.Parent = titleBar

            closeBtn.MouseButton1Click:Connect(function()
                window:Destroy()
            end)

            return {
                instance = window,
                Close = function() window:Destroy() end,
            }
        end

        function GUI.Cleanup()
            for _, gui in ipairs(notifications) do
                if gui and gui.Parent then
                    gui:Destroy()
                end
            end
            notifications = {}
        end

        return GUI
    end,
})

------------- MODULE: INPUT -------------

GG.Preload.Register("Input", {
    version = "1.0.0",
    dependencies = {},
    init = function(GG)
        local Input = {}
        local keybinds = {}
        local keyStates = {}

        local modifiers = {
            Shift = Enum.KeyCode.LeftShift,
            Control = Enum.KeyCode.LeftControl,
            Alt = Enum.KeyCode.LeftAlt,
        }

        local function checkModifier(modifier)
            local key = modifiers[modifier]
            return key and GG.UIS:IsKeyDown(key)
        end

        local function checkModifiers(modList)
            if not modList or #modList == 0 then return true end
            for _, mod in ipairs(modList) do
                if not checkModifier(mod) then return false end
            end
            return true
        end

        function Input.RegisterKeybind(keybind)
            if not keybind.Name or not keybind.Key then
                return false
            end

            local key = keybind.Key
            if type(key) == "string" then
                key = Enum.KeyCode[key]
                if not key then return false end
            end

            keybind.Key = key
            keybind.Modifiers = keybind.Modifiers or {}
            keybind.Hold = keybind.Hold or false
            keybind.Enabled = keybind.Enabled ~= false
            keybind.Callback = keybind.Callback or function() end

            keybinds[keybind.Name] = keybind
            return true
        end

        function Input.FireKeybind(name, ...)
            local keybind = keybinds[name]
            if keybind and keybind.Enabled then
                return keybind.Callback(...)
            end
            return nil
        end

        function Input.GetKeybind(name)
            return keybinds[name]
        end

        function Input.ListKeybinds()
            local list = {}
            for name, keybind in pairs(keybinds) do
                table.insert(list, {
                    name = name,
                    key = keybind.Key.Name,
                    modifiers = keybind.Modifiers,
                    enabled = keybind.Enabled,
                })
            end
            return list
        end

        function Input.IsKeyDown(key)
            if type(key) == "string" then
                key = Enum.KeyCode[key]
            end
            return GG.UIS:IsKeyDown(key)
        end

        function Input.IsComboPressed(combo)
            if type(combo) == "string" then
                local keys = {}
                for keyStr in combo:gmatch("[^+]+") do
                    local trimmed = keyStr:match("^%s*(.-)%s*$")
                    local lower = trimmed:lower()
                    if lower == "ctrl" or lower == "control" then
                        table.insert(keys, "Control")
                    elseif lower == "shift" then
                        table.insert(keys, "Shift")
                    elseif lower == "alt" then
                        table.insert(keys, "Alt")
                    else
                        table.insert(keys, trimmed)
                    end
                end

                for i = 1, #keys - 1 do
                    if not checkModifier(keys[i]) then return false end
                end

                local mainKey = Enum.KeyCode[keys[#keys]]
                return mainKey and GG.UIS:IsKeyDown(mainKey)
            end
            return false
        end

        GG.UIS.InputBegan:Connect(function(input, gameProcessed)
            if gameProcessed then return end

            if input.UserInputType == Enum.UserInputType.Keyboard then
                keyStates[input.KeyCode.Value] = true

                for name, keybind in pairs(keybinds) do
                    if keybind.Enabled and keybind.Key == input.KeyCode then
                        if checkModifiers(keybind.Modifiers) then
                            keybind.Callback()
                        end
                    end
                end
            end
        end)

        GG.UIS.InputEnded:Connect(function(input, gameProcessed)
            if input.UserInputType == Enum.UserInputType.Keyboard then
                keyStates[input.KeyCode.Value] = nil
            end
        end)

        return Input
    end,
})

------------- MODULE: TOOLSPAWNER -------------

GG.Preload.Register("ToolSpawner", {
    version = "1.0.0",
    dependencies = {},
    init = function(GG)
        local ToolSpawner = {}

        local Tools = {
            iy = {
                name = "Infinite Yield",
                url = "https://raw.githubusercontent.com/EdgeIY/infiniteyield/master/source",
            },
            dex = {
                name = "Dex++",
                url = "https://github.com/AZYsGithub/DexPlusPlus/releases/latest/download/out.lua",
            },
        }

        local LoadedTools = {}

        function ToolSpawner.Load(identifier)
            local tool = Tools[identifier:lower()]
            if not tool then return false, "Tool not found" end

            local success, result = pcall(function()
                local code = game:HttpGet(tool.url, true)
                return loadstring(code)()
            end)

            if success then
                LoadedTools[identifier] = true
                return true, tool.name .. " loaded"
            else
                return false, "Load failed"
            end
        end

        function ToolSpawner.Unload(identifier)
            local tool = Tools[identifier:lower()]
            if not tool then return false, "Tool not found" end
            LoadedTools[identifier] = nil
            return true
        end

        function ToolSpawner.IsLoaded(identifier)
            return LoadedTools[identifier] or false
        end

        function ToolSpawner.List()
            local list = {}
            for key, tool in pairs(Tools) do
                table.insert(list, {key = key, name = tool.name})
            end
            return list
        end

        return ToolSpawner
    end,
})

------------- MODULE: QUEUE -------------

GG.Preload.Register("Queue", {
    version = "1.0.0",
    dependencies = {},
    init = function(GG)
        local Queue = {}
        local queueFuncsKeyed = {}
        local queueFuncsNoKey = {}

        function Queue.Register(key, fn)
            queueFuncsKeyed[key] = fn
        end

        function Queue.RegisterNoKey(fn)
            table.insert(queueFuncsNoKey, fn)
        end

        function Queue.Remove(key)
            queueFuncsKeyed[key] = nil
        end

        function Queue.ClearNoKey()
            queueFuncsNoKey = {}
        end

        function Queue.Connect(states, isSecure, queueStr)
            local queueFunc = queueonteleport or queue_on_teleport
            if not queueFunc then return false end

            return queueFunc(function()
                for key, fn in pairs(queueFuncsKeyed) do
                    if states[key] then
                        fn()
                    end
                end
                for _, fn in ipairs(queueFuncsNoKey) do
                    fn()
                end
            end)
        end

        return Queue
    end,
})

------------- MODULE: DEBUG -------------

GG.Preload.Register("Debug", {
    version = "1.0.0",
    dependencies = {},
    init = function(GG)
        local Debug = {}

        function Debug.Benchmark(fn, iterations)
            iterations = iterations or 100
            for _ = 1, math.min(5, iterations) do fn() end
            local startTime = os.clock()
            for _ = 1, iterations do fn() end
            return (os.clock() - startTime) / iterations * 1000
        end

        function Debug.Compare(fn1, fn2, iterations)
            iterations = iterations or 100
            return Debug.Benchmark(fn1, iterations), Debug.Benchmark(fn2, iterations)
        end

        function Debug.Profile(name, fn)
            local startTime = os.clock()
            fn()
            print(string.format("[Profile] %s: %.4f seconds", name, os.clock() - startTime))
        end

        function Debug.ProfileResult(name, fn)
            local startTime = os.clock()
            local result = fn()
            print(string.format("[Profile] %s: %.4f seconds", name, os.clock() - startTime))
            return result
        end

        function Debug.GetMemoryUsage()
            if getgc then
                local count = 0
                for _ in getgc() do count += 1 end
                return count
            end
            return 0
        end

        function Debug.PrintTable(tbl, indent, output)
            indent = indent or 0
            output = output or ""
            local indentStr = string.rep("  ", indent)
            for k, v in pairs(tbl) do
                if type(v) == "table" then
                    output = output .. string.format("%s%s:\n", indentStr, tostring(k))
                    output = Debug.PrintTable(v, indent + 1, output)
                else
                    output = output .. string.format("%s%s: %s\n", indentStr, tostring(k), tostring(v))
                end
            end
            return output
        end

        function Debug.DumpTable(tbl, name)
            name = name or "Table"
            print("--- " .. name .. " ---")
            print(Debug.PrintTable(tbl))
            print("--- End " .. name .. " ---")
        end

        Debug.LogLevel = {Debug = 0, Info = 1, Warn = 2, Error = 3}
        Debug.CurrentLogLevel = Debug.LogLevel.Info

        function Debug.SetLogLevel(level)
            Debug.CurrentLogLevel = level
        end

        function Debug.Log(level, message, ...)
            if level < Debug.CurrentLogLevel then return end
            local levelNames = {"[DEBUG]", "[INFO]", "[WARN]", "[ERROR]"}
            print(string.format("%s %s %s", os.date("%H:%M:%S"), levelNames[level + 1], string.format(message, ...)))
        end

        function Debug.Debug(message, ...)
            Debug.Log(Debug.LogLevel.Debug, message, ...)
        end

        function Debug.Info(message, ...)
            Debug.Log(Debug.LogLevel.Info, message, ...)
        end

        function Debug.Warn(message, ...)
            Debug.Log(Debug.LogLevel.Warn, message, ...)
        end

        function Debug.Error(message, ...)
            Debug.Log(Debug.LogLevel.Error, message, ...)
        end

        function Debug.WatchProperty(instanceObj, property, callback)
            return instanceObj:GetPropertyChangedSignal(property):Connect(function()
                callback(instanceObj[property])
            end)
        end

        Debug.Monitors = {}

        function Debug.StartMonitor(name)
            Debug.Monitors[name] = {startTime = os.clock(), startMemory = Debug.GetMemoryUsage()}
        end

        function Debug.StopMonitor(name)
            local monitor = Debug.Monitors[name]
            if not monitor then
                warn("[Debug] Monitor '" .. name .. "' not found")
                return 0
            end
            local elapsed = os.clock() - monitor.startTime
            local memoryUsed = Debug.GetMemoryUsage() - monitor.startMemory
            print(string.format("[Monitor] %s: %.4f seconds, memory delta: %d", name, elapsed, memoryUsed))
            Debug.Monitors[name] = nil
            return elapsed
        end

        function Debug.Assert(condition, message)
            if not condition then
                error("[Assert] " .. (message or "Assertion failed"))
            end
        end

        return Debug
    end,
})

------------- MODULE: INSTANCE -------------

GG.Preload.Register("Instance", {
    version = "1.0.0",
    dependencies = {},
    init = function(GG)
        local Instance = {}

        function Instance.WaitForChild(parent, childName, timeout)
            local found = parent:FindFirstChild(childName)
            if found then return found end
            if timeout then
                local startTime = tick()
                while not parent:FindFirstChild(childName) do
                    if tick() - startTime >= timeout then return nil end
                    task.wait()
                end
            end
            return parent:WaitForChild(childName, timeout)
        end

        function Instance.WaitForProperty(instanceObj, property, timeout)
            local currentValue = instanceObj[property]
            if timeout then
                local startTime = tick()
                while instanceObj[property] == currentValue do
                    if tick() - startTime >= timeout then return instanceObj[property] end
                    task.wait()
                end
            else
                while instanceObj[property] == currentValue do
                    instanceObj:GetPropertyChangedSignal(property):Wait()
                end
            end
            return instanceObj[property]
        end

        function Instance.WaitForChildren(parent, childNames, timeout)
            local startTime = tick()
            for _, name in childNames do
                if not parent:FindFirstChild(name) then
                    if timeout then
                        local elapsed = tick() - startTime
                        if not parent:WaitForChild(name, timeout - elapsed) then
                            return false
                        end
                    else
                        parent:WaitForChild(name)
                    end
                end
            end
            return true
        end

        function Instance.DeepClone(original)
            local clone = original:Clone()
            for _, child in original:GetChildren() do
                Instance.DeepClone(child).Parent = clone
            end
            return clone
        end

        function Instance.DestroyChildren(parent)
            for _, child in parent:GetChildren() do
                child:Destroy()
            end
        end

        function Instance.FindAllDescendants(parent, className)
            local results = {}
            for _, descendant in parent:GetDescendants() do
                if descendant.ClassName == className then
                    table.insert(results, descendant)
                end
            end
            return results
        end

        function Instance.FindAllByName(parent, name)
            local results = {}
            for _, descendant in parent:GetDescendants() do
                if descendant.Name == name then
                    table.insert(results, descendant)
                end
            end
            return results
        end

        function Instance.FindByPath(parent, path)
            local current = parent
            for _, part in string.split(path, ".") do
                current = current:FindFirstChild(part)
                if not current then return nil end
            end
            return current
        end

        function Instance.GetPath(instanceObj)
            local path = {}
            local current = instanceObj
            while current and current ~= game do
                table.insert(path, 1, current.Name)
                current = current.Parent
            end
            table.insert(path, 1, "game")
            return path
        end

        function Instance.GetPathString(instanceObj)
            local path = Instance.GetPath(instanceObj)
            return table.concat(path, ".")
        end

        function Instance.FromPathString(path)
            local current = game
            if path:sub(1, 5) == "game." then
                path = path:sub(6)
            end
            for _, part in string.split(path, ".") do
                current = current:FindFirstChild(part)
                if not current then return nil end
            end
            return current
        end

        function Instance.GetAttributeOrDefault(instanceObj, attribute, default)
            local success, value = pcall(function()
                return instanceObj:GetAttribute(attribute)
            end)
            return success and value or default
        end

        function Instance.SetAttributes(instanceObj, attributes)
            for key, value in pairs(attributes) do
                instanceObj:SetAttribute(key, value)
            end
        end

        function Instance.GetPropertySafe(instanceObj, property, default)
            local success, value = pcall(function()
                return instanceObj[property]
            end)
            return success and value or default
        end

        function Instance.SetPropertySafe(instanceObj, property, value)
            return pcall(function()
                instanceObj[property] = value
            end)
        end

        function Instance.IsValid(instanceObj)
            return typeof(instanceObj) == "Instance" and instanceObj.Parent ~= nil
        end

        function Instance.GetFullName(instanceObj)
            return instanceObj.ClassName .. "." .. instanceObj.Name
        end

        function Instance.WaitForInstance(instanceObj, timeout)
            if instanceObj.Parent then return true end
            local startTime = tick()
            while not instanceObj.Parent do
                if timeout and tick() - startTime >= timeout then return false end
                task.wait()
            end
            return true
        end

        return Instance
    end,
})

------------- MODULE: MATH -------------

GG.Preload.Register("Math", {
    version = "1.0.0",
    dependencies = {},
    init = function(GG)
        local Math = {}

        function Math.Lerp(a, b, t)
            return a + (b - a) * t
        end

        function Math.Clamp(n, min, max)
            if n < min then return min
            elseif n > max then return max end
            return n
        end

        function Math.Map(value, inMin, inMax, outMin, outMax)
            return (value - inMin) / (inMax - inMin) * (outMax - outMin) + outMin
        end

        function Math.Round(n, decimals)
            local mult = 10 ^ decimals
            return math.floor(n * mult + 0.5) / mult
        end

        function Math.Random(min, max)
            return math.random() * (max - min) + min
        end

        function Math.RandomBool(chance)
            chance = chance or 0.5
            return math.random() <= chance
        end

        function Math.RandomChoice(tbl)
            if #tbl == 0 then return nil end
            return tbl[math.random(1, #tbl)]
        end

        Math.Vector3 = {}
        function Math.Vector3.FromTable(tbl)
            return Vector3.new(tbl.x or tbl.X or 0, tbl.y or tbl.Y or 0, tbl.z or tbl.Z or 0)
        end
        function Math.Vector3.Distance(a, b)
            return (a - b).Magnitude
        end
        function Math.Vector3.MoveTowards(current, target, maxDistance)
            local diff = target - current
            local dist = diff.Magnitude
            if dist <= maxDistance or dist == 0 then return target end
            return current + diff.Unit * maxDistance
        end

        Math.CFrame = {}
        function Math.CFrame.LookAt(from, to, up)
            up = up or Vector3.new(0, 1, 0)
            return CFrame.lookAt(from, to, up)
        end

        Math.Color = {}
        function Math.Color.Lerp(a, b, t)
            return Color3.new(Math.Lerp(a.R, b.R, t), Math.Lerp(a.G, b.G, t), Math.Lerp(a.B, b.B, t))
        end
        function Math.Color.FromHex(hex)
            hex = hex:gsub("#", "")
            return Color3.fromHex(hex)
        end
        function Math.Color.ToHex(color)
            return string.format("#%02X%02X%02X", math.floor(color.R * 255), math.floor(color.G * 255), math.floor(color.B * 255))
        end

        Math.UDim2 = {}
        function Math.UDim2.fromScale(xScale, yScale)
            return UDim2.fromScale(xScale, yScale)
        end
        function Math.UDim2.fromOffset(xOffset, yOffset)
            return UDim2.fromOffset(xOffset, yOffset)
        end

        return Math
    end,
})

------------- MODULE: PLAYER -------------

GG.Preload.Register("Player", {
    version = "1.0.0",
    dependencies = {},
    init = function(GG)
        local Player = {}

        function Player.GetAll()
            return GG.P:GetPlayers()
        end

        function Player.GetByName(name)
            for _, player in GG.P:GetPlayers() do
                if player.Name == name or player.DisplayName:lower():find(name:lower()) then
                    return player
                end
            end
            return nil
        end

        function Player.GetPlayerNames()
            local list = {}
            for _, player in GG.P:GetPlayers() do
                table.insert(list, player.Name)
            end
            return list
        end

        function Player.DistanceTo(player)
            if not player.Character then return math.huge end
            local hrp = player.Character:FindFirstChild("HumanoidRootPart")
            if not hrp or not GG.HumRSelf then return math.huge end
            return (hrp.Position - GG.HumRSelf.Position).Magnitude
        end

        function Player.GetNearestPlayer(maxDist)
            maxDist = maxDist or 100
            local nearest, dista = nil, math.huge
            for _, player in GG.P:GetPlayers() do
                if player ~= GG.selff then
                    local char = player.Character
                    if char then
                        local hrp = char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("RootPart")
                        if hrp and GG.HumRSelf then
                            local d = (hrp.Position - GG.HumRSelf.Position).Magnitude
                            if d < dista and d < maxDist then
                                dista = d
                                nearest = player
                            end
                        end
                    end
                end
            end
            return nearest, dista
        end

        function Player.GetPlayersInRange(distance)
            local result = {}
            if not GG.HumRSelf then return result end
            for _, player in GG.P:GetPlayers() do
                if player ~= GG.selff and player.Character then
                    local hrp = player.Character:FindFirstChild("HumanoidRootPart")
                    if hrp and (hrp.Position - GG.HumRSelf.Position).Magnitude <= distance then
                        table.insert(result, player)
                    end
                end
            end
            return result
        end

        function Player.SortByDistance()
            local players = {}
            for _, p in GG.P:GetPlayers() do
                if p ~= GG.selff then
                    table.insert(players, {player = p, distance = Player.DistanceTo(p)})
                end
            end
            table.sort(players, function(a, b) return a.distance < b.distance end)
            local result = {}
            for _, item in players do
                table.insert(result, item.player)
            end
            return result
        end

        function Player.GetCharacter(player)
            return player.Character
        end

        function Player.GetRoot(player)
            local char = player.Character
            if not char then return nil end
            return char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("RootPart") or char:FindFirstChildWhichIsA("BasePart")
        end

        function Player.GetHumanoid(player)
            local char = player.Character
            if not char then return nil end
            return char:FindFirstChildOfClass("Humanoid")
        end

        function Player.IsAlive(player)
            local humanoid = Player.GetHumanoid(player)
            return humanoid ~= nil and humanoid.Health > 0 and humanoid.Parent ~= nil
        end

        function Player.GetTeam(player)
            return player.Team
        end

        function Player.SameTeam(player1, player2)
            return player1.Team == player2.Team
        end

        function Player.TeleportTo(player)
            local targetRoot = Player.GetRoot(player)
            if not targetRoot or not GG.HumRSelf then return false end
            GG.HumRSelf.CFrame = targetRoot.CFrame
            return true
        end

        function Player.TeleportPlayer(player, position)
            local root = Player.GetRoot(player)
            if not root then return false end
            if typeof(position) == "Vector3" then
                root.CFrame = CFrame.new(position)
            else
                root.CFrame = position
            end
            return true
        end

        function Player.GetApproximatePing(player)
            local char = player.Character
            if char then
                local hrp = char:FindFirstChild("HumanoidRootPart")
                if hrp and GG.HumRSelf then
                    return (hrp.Position - GG.HumRSelf.Position).Magnitude / 1000
                end
            end
            return 0
        end

        function Player.IsFriend(player)
            return GG.selff:IsFriendsWith(player.UserId)
        end

        function Player.GetLeaderstatsValue(player, statName)
            local leaderstats = player:FindFirstChild("leaderstats")
            if not leaderstats then return nil end
            local stat = leaderstats:FindFirstChild(statName)
            return stat and stat.Value or nil
        end

        function Player.CameraFocusOn(player)
            local root = Player.GetRoot(player)
            if not root then return end
            workspace.CurrentCamera.CameraSubject = root
        end

        function Player.ResetCamera()
            workspace.CurrentCamera.CameraSubject = GG.selff.Character
        end

        return Player
    end,
})

------------- Auto-Load Modules (ALL) -------------

if LoaderSettings.AutoLoadModules and #LoaderSettings.AutoLoadModules > 0 then
    task.spawn(function()
        task.wait(0.1)
        GG.Preload.AutoLoad(LoaderSettings.AutoLoadModules)
    end)
end

------------- Loaded Notification -------------

if LoaderSettings.Debug then
    print("[ScriptLoader V2] Loaded successfully!")
    print("[ScriptLoader V2] Version: " .. GG_v2_VERSION)
    print("[ScriptLoader V2] Device: " .. GG.Device)
    print("[ScriptLoader V2] Modules: " .. table.concat(GG.Preload.List(), ", "))
end

------------- Return GG -------------

return GG
