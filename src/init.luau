--!nolint
--[[
    ScriptLoader V2 - Clean Modular Entry Point
    =============================================

    Usage:
        loadstring(game:HttpGet("PATH/TO/src/init.luau"))()
        -- Or local:
        local ScriptLoader = loadfile("Utils/ScriptLoader/src/init.luau")()

    Project Structure:
        src/
        ├── init.luau        # This file - entry point
        ├── core/            # Core systems (env, metatable, utils, preload)
        └── modules/         # Feature modules (Files, Http, Movement, etc.)
]]

------------- Version Info -------------

GG_v2_VERSION = "2.1.0"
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
GG.GG = GG
_G.GG = GG
_G.ScriptLoader = {
    Version = GG_v2_VERSION,
    Name = GG_v2_NAME,
}

------------- Inline Core Load -------------
-- For production, these would be loaded from separate files
-- For single-file distribution, they're inlined below

-- Include core/env.luau
do
    -- Service aliases
    local Services = {
        Players = "P",
        Workspace = "W",
        RunService = "H",
        Lighting = "L",
        ReplicatedStorage = "R",
        CoreGui = "C",
        HttpService = "HttpService",
        TweenService = "TweenService",
        UserInputService = "UserInputService",
        TeleportService = "TeleportService",
    }

    for serviceName, alias in Services do
        GG[alias] = game:GetService(serviceName)
    end

    -- Player references
    GG.selff = GG.P.LocalPlayer
    GG.PlayerGui = GG.selff:WaitForChild("PlayerGui", 30)
    GG.Backpack = GG.selff:WaitForChild("Backpack", 30)
    GG.Cam = GG.W.CurrentCamera
    GG.selc = GG.selff.Character

    -- Character tracking
    GG.selff.CharacterAdded:Connect(function(char)
        GG.selc = char
        repeat
            task.wait()
            GG.HumRSelf = char:FindFirstChild("HumanoidRootPart")
            GG.HumSelf = char:FindFirstChildOfClass("Humanoid")
        until GG.HumRSelf and GG.HumSelf
    end)

    GG.HumRSelf = GG.selc and GG.selc:FindFirstChild("HumanoidRootPart")
    GG.HumSelf = GG.selc and GG.selc:FindFirstChildOfClass("Humanoid")

    -- Device detection
    local UIS = GG.UserInputService
    if UIS.TouchEnabled and not UIS.KeyboardEnabled then
        GG.Device = "Mobile"
    elseif UIS.KeyboardEnabled and UIS.MouseEnabled then
        GG.Device = "PC"
    elseif UIS.GamepadEnabled then
        GG.Device = "Console"
    else
        GG.Device = "Unknown"
    end

    -- Capability detection
    GG.Capabilities = {
        getgc = getinfo and getinfo(getgc) and getgc or false,
        firetouchinterest = getinfo and getinfo(firetouchinterest) or false,
        clonefunction = getinfo and getinfo(clonefunction) or false,
        isfile = isfile and true or false,
        writefile = writefile and true or false,
        queue_on_teleport = queueonteleport or (syn and syn.queue_on_teleport) or false,
    }
end

-- Include core/utils.luau
do
    GG.Utils = {}

    function GG.Utils.Spawn(fn)
        return task.spawn(fn)
    end

    function GG.Utils.Safe(fn, ...)
        local success, result = pcall(fn, ...)
        if not success then
            local trace = debug.traceback("", 5)
            warn("[ScriptLoader V2] Error: " .. tostring(result) .. "\n" .. trace)
        end
        return success, result
    end

    function GG.Utils.Merge(...)
        local result = {}
        for i = 1, select("#", ...) do
            local tbl = select(i, ...)
            if type(tbl) == "table" then
                for k, v in tbl do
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
                ["Text"] = "[" .. title .. "] " .. message,
                ["Color"] = Color3.fromRGB(255, 255, 0),
            })
        end)
        warn("[" .. title .. "] " .. message)
    end

    GG.Notify = GG.Utils.Notify
end

-- Include core/preload.luau (inline)
do
    local registry = {}
    local loaded = {}
    local states = {}

    GG.Preload = {}

    function GG.Preload.Register(name, def)
        def.name = name
        def.version = def.version or "1.0.0"
        registry[name] = def
        states[name] = "unloaded"
        if GG.Debug then
            print("[ScriptLoader V2] Registered: " .. name)
        end
    end

    function GG.Preload.Load(name)
        if loaded[name] then return loaded[name] end

        local module = registry[name]
        if not module then
            error("Module not found: " .. name)
        end

        states[name] = "loading"

        -- Load dependencies
        for _, dep in module.dependencies or {} do
            GG.Preload.Load(dep)
        end

        local success, result = pcall(function()
            return module.init(GG)
        end)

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
        for _, name in names do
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
        for name in registry do
            table.insert(list, name)
        end
        return list
    end

    -- Metatable for lazy-loading modules
    setmetatable(GG.Preload, {
        __index = function(tbl, key)
            if registry[key] and not loaded[key] then
                return GG.Preload.Load(key)
            end
            return nil
        end
    })

    -- Auto-load configured modules
    if LoaderSettings.AutoLoadModules then
        GG.Preload.AutoLoad(LoaderSettings.AutoLoadModules)
    end
end

------------- Inline Modules Load -------------
-- For single-file distribution, modules are inlined from src/modules/

-- Files Module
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

-- Http Module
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

        return Http
    end,
})

-- Movement Module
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

            noclipConn = game:GetService("RunService").Stepped:Connect(function()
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

        return Movement
    end,
})

-- ToolSpawner Module
GG.Preload.Register("ToolSpawner", {
    version = "1.0.0",
    dependencies = {"Http"},
    init = function(GG)
        local ToolSpawner = {}

        local Tools = {
            iy = {
                name = "Infinite Yield",
                version = "6.3.6",
                url = "https://raw.githubusercontent.com/EdgeIY/infiniteyield/master/source",
                aliases = {"iy", "infiniteyield"},
            },
            cobalt = {
                name = "Cobalt",
                version = "1.9.9.2",
                url = "https://github.com/notpoiu/cobalt/releases/download/v1.9.9.2/Cobalt.luau",
                aliases = {"cobalt", "cob", "spy"},
            },
            dex = {
                name = "Dex++",
                version = "2.2",
                url = "https://github.com/AZYsGithub/DexPlusPlus/releases/latest/download/out.lua",
                aliases = {"dex", "dexpp", "explorer"},
            },
        }

        local LoadedTools = {}

        local function GetTool(identifier)
            identifier = string.lower(identifier)
            if Tools[identifier] then return Tools[identifier], identifier end
            for key, tool in Tools do
                for _, alias in ipairs(tool.aliases) do
                    if string.lower(alias) == identifier then
                        return tool, key
                    end
                end
            end
            return nil, nil
        end

        function ToolSpawner.Load(identifier, customUrl)
            local tool, key = GetTool(identifier)
            if not tool then return false, "Tool not found" end

            local url = customUrl or tool.url
            if not url then return false, "No URL" end

            pcall(function()
                local code = game:HttpGet(url, true)
                loadstring(code)()
                LoadedTools[key] = {name = tool.name, loadedAt = os.clock()}
            end)

            return true
        end

        function ToolSpawner.List()
            local list = {}
            for key, tool in Tools do
                table.insert(list, {key = key, name = tool.name})
            end
            return list
        end

        return ToolSpawner
    end,
})

------------- Loaded Notification -------------

if LoaderSettings.Debug then
    print("[ScriptLoader V2] Loaded successfully!")
    print("[ScriptLoader V2] Device: " .. GG.Device)
    print("[ScriptLoader V2] Modules: " .. table.concat(GG.Preload.List(), ", "))
end

------------- Return GG -------------

return GG
