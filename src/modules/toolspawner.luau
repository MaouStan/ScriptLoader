--!nolint
--[[
    ScriptLoader v2 - ToolSpawner Module
    =====================================
    Universal tool spawning system for Roblox admin tools.

    Supports:
    - Infinite Yield (command-based)
    - Cobalt (remote spy)
    - Dex++ (explorer)

    Pattern: Each tool has a "spawn config" that defines:
    - How to fetch (URL)
    - How to detect if loaded (global check)
    - How to unload (cleanup function)
    - Dependencies (other tools needed first)
    - Aliases (short names)

    Usage:
        GG.ToolSpawner.Load("iy")        -- Load Infinite Yield
        GG.ToolSpawner.Load("cobalt")    -- Load Cobalt
        GG.ToolSpawner.Load("dex")       -- Load Dex++
        GG.ToolSpawner.Unload("iy")      -- Unload tool
        GG.ToolSpawner.List()            -- List all tools
        GG.ToolSpawner.IsLoaded("iy")    -- Check if loaded
]]

local ToolSpawner = {}

-- Registry of all available tools
local Tools = {
    -- Infinite Yield
    iy = {
        name = "Infinite Yield",
        version = "6.3.6",
        url = "https://raw.githubusercontent.com/EdgeIY/infiniteyield/master/source",
        aliases = {"iy", "infiniteyield", "infinite_yield"},
        loadedCheck = function()
            return getgenv().IY_LOADED == true
        end,
        unload = function()
            -- IY doesn't have a proper unload, just hide UI
            local gui = game:GetService("CoreGui"):FindFirstChild("ScaledHolder")
            if gui then
                gui.Enabled = false
            end
            return true
        end,
        commands = {
            prefix = ";",
            examples = {";fly", ";speed 100", ";tp me target"},
        }
    },

    -- Cobalt
    cobalt = {
        name = "Cobalt",
        version = "1.9.9.2",
        url = "https://github.com/notpoiu/cobalt/releases/download/v1.9.9.2/Cobalt.luau",
        aliases = {"cobalt", "cob", "spy"},
        loadedCheck = function()
            return getgenv().CobaltInitialized == true
        end,
        unload = function()
            local success = pcall(function()
                if getgenv().CobaltAutoExecuted then
                    -- Cobalt has Unload function in wax.shared
                    local wax = getgenv().wax
                    if wax and wax.shared and wax.shared.Unload then
                        wax.shared.Unload()
                    end
                end
            end)
            return success
        end,
        features = {"Remote spy", "Network monitoring", "Log to file"}
    },

    -- Dex++
    dex = {
        name = "Dex++",
        version = "2.2",
        url = "https://github.com/AZYsGithub/DexPlusPlus/releases/latest/download/out.lua",
        aliases = {"dex", "dexpp", "dex++", "explorer"},
        loadedCheck = function()
            -- Dex doesn't set a global, check for UI
            local coreGui = game:GetService("CoreGui")
            for _, child in coreGui:GetChildren() do
                if child.Name:find("Dex") or child.Name:find("Explorer") then
                    return true
                end
            end
            return false
        end,
        unload = function()
            -- Dex doesn't have proper unload
            local coreGui = game:GetService("CoreGui")
            for _, child in coreGui:GetChildren() do
                if child.Name:find("Dex") or child.Name:find("Explorer") or child.Name:find("dex") then
                    child:Destroy()
                end
            end
            return true
        end,
        features = {"Explorer", "Properties", "Script viewer", "Console"}
    },

    -- Custom script placeholder
    custom = {
        name = "Custom Script",
        version = "1.0.0",
        url = nil,  -- Must be provided
        aliases = {"custom"},
        loadedCheck = function() return false end,
        unload = function() return true end,
    }
}

-- State tracking
local LoadedTools = {}
local LoadHistory = {}

-- Helper: Get tool by any alias
local function GetTool(identifier)
    identifier = string.lower(identifier)

    -- Direct match
    if Tools[identifier] then
        return Tools[identifier], identifier
    end

    -- Alias search
    for key, tool in Tools do
        for _, alias in ipairs(tool.aliases) do
            if string.lower(alias) == identifier then
                return tool, key
            end
        end
    end

    return nil, nil
end

-- Helper: Safe loadstring
local function SafeLoad(code)
    local success, result = pcall(function()
        return loadstring(code)()
    end)

    if not success then
        return nil, result
    end

    return result, nil
end

--- Load a tool by name or alias
-- @param identifier string - Tool name or alias (e.g., "iy", "cobalt", "dex")
-- @param customUrl string - Optional URL for "custom" tool
-- @return boolean success, string|tool result
function ToolSpawner.Load(identifier, customUrl)
    local tool, key = GetTool(identifier)

    if not tool then
        return false, "Tool not found: " .. tostring(identifier)
    end

    -- Check if already loaded
    if tool.loadedCheck and tool.loadedCheck() then
        return true, "Already loaded: " .. tool.name
    end

    -- Get URL
    local url = tool.url
    if identifier == "custom" then
        url = customUrl
        if not url then
            return false, "Custom tool requires URL"
        end
    end

    if not url then
        return false, "No URL configured for: " .. tool.name
    end

    -- Fetch and load
    local success = false
    local result = nil
    local errorMsg = nil

    -- Try HttpGet
    local HttpService = game:GetService("HttpService")
    pcall(function()
        local code = game:HttpGet(url, true)
        local fn = loadstring(code)
        if fn then
            success, result = pcall(fn)
            if not success then
                errorMsg = result
            end
        else
            errorMsg = "Failed to compile code"
        end
    end)

    if not success then
        table.insert(LoadHistory, {
            tool = tool.name,
            success = false,
            error = errorMsg,
            time = os.date("%H:%M:%S")
        })
        return false, "Load failed: " .. tostring(errorMsg or "unknown error")
    end

    -- Track loaded state
    LoadedTools[key] = {
        name = tool.name,
        loadedAt = os.clock(),
        result = result,
    }

    table.insert(LoadHistory, {
        tool = tool.name,
        success = true,
        time = os.date("%H:%M:%S")
    })

    return true, result
end

--- Unload a tool
-- @param identifier string - Tool name or alias
-- @return boolean success
function ToolSpawner.Unload(identifier)
    local tool, key = GetTool(identifier)

    if not tool then
        return false, "Tool not found: " .. tostring(identifier)
    end

    if not LoadedTools[key] then
        return false, "Tool not loaded: " .. tool.name
    end

    local success = false
    if tool.unload then
        success, _ = pcall(tool.unload)
    end

    if success then
        LoadedTools[key] = nil
    end

    return success
end

--- Check if a tool is loaded
-- @param identifier string - Tool name or alias
-- @return boolean
function ToolSpawner.IsLoaded(identifier)
    local tool, key = GetTool(identifier)

    if not tool then
        return false
    end

    -- Check both state tracking and tool's own check
    if LoadedTools[key] then
        return true
    end

    if tool.loadedCheck then
        return tool.loadedCheck()
    end

    return false
end

--- Get list of all available tools
-- @param loadedOnly boolean - Only return loaded tools
-- @return table
function ToolSpawner.List(loadedOnly)
    local list = {}

    for key, tool in Tools do
        if not loadedOnly or ToolSpawner.IsLoaded(key) then
            table.insert(list, {
                key = key,
                name = tool.name,
                version = tool.version,
                loaded = ToolSpawner.IsLoaded(key),
                aliases = tool.aliases
            })
        end
    end

    return list
end

--- Get load history
-- @param limit number - Max entries to return
-- @return table
function ToolSpawner.GetHistory(limit)
    limit = limit or #LoadHistory
    local result = {}
    for i = #LoadHistory, math.max(1, #LoadHistory - limit + 1), -1 do
        table.insert(result, LoadHistory[i])
    end
    return result
end

--- Clear load history
function ToolSpawner.ClearHistory()
    LoadHistory = {}
end

--- Add custom tool to registry
-- @param key string - Registry key
-- @param config table - Tool config (name, url, loadedCheck, unload)
function ToolSpawner.RegisterTool(key, config)
    key = string.lower(key)

    Tools[key] = {
        name = config.name or key,
        version = config.version or "1.0.0",
        url = config.url,
        aliases = config.aliases or {key},
        loadedCheck = config.loadedCheck or function() return false end,
        unload = config.unload or function() return true end,
        commands = config.commands,
        features = config.features
    }

    return true
end

--- Spawn multiple tools in sequence
-- @param identifiers table - List of tool names/aliases
-- @return table results
function ToolSpawner.LoadMultiple(identifiers)
    local results = {}

    for _, id in ipairs(identifiers) do
        local success, result = ToolSpawner.Load(id)
        table.insert(results, {
            tool = id,
            success = success,
            result = result
        })
    end

    return results
end

--- Get tool info
-- @param identifier string - Tool name or alias
-- @return table|nil
function ToolSpawner.GetInfo(identifier)
    local tool, key = GetTool(identifier)

    if not tool then
        return nil
    end

    return {
        key = key,
        name = tool.name,
        version = tool.version,
        url = tool.url,
        aliases = tool.aliases,
        loaded = ToolSpawner.IsLoaded(key),
        commands = tool.commands,
        features = tool.features
    }
end

return ToolSpawner
