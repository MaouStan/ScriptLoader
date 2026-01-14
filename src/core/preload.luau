--!nolint
--[[
    ScriptLoader v2 - Universal Preload Service
    =============================================
    Module loading system with:
    - Dependency resolution
    - Load-on-demand
    - Circular dependency detection
    - Hot-reload support
    - Module status tracking

    API:
        GG.Preload.Register(name, moduleDef)
        GG.Preload.Load(name)
        GG.Preload.AutoLoad({names})
        GG.Preload.Get(name)
        GG.Preload.Unload(name)
        GG.Preload.Reload(name)
]]

------------- Module States -------------

local ModuleState = {
    Unloaded = "unloaded",
    Loading = "loading",
    Loaded = "loaded",
    Failed = "failed",
}

------------- Module Registry -------------

local registry = {}        -- { name: moduleDef }
local loaded = {}          -- { name: exports }
local states = {}          -- { name: ModuleState }
local loadingOrder = {}    -- { name: index } for circular detection

------------- Helper Functions -------------

--- Sort modules by dependencies (topological sort)
local function resolveDeps(names: { string }, visited: { [string]: boolean }, path: { string }): { string }
    local result = {}

    for _, name in names do
        if visited[name] then
            continue
        end

        -- Check for circular dependency
        for i, depName in path do
            if depName == name then
                local cycle = table.concat(path, " -> ", i) .. " -> " .. name
                error("[ScriptLoader v2] Circular dependency detected: " .. cycle)
            end
        end

        local module = registry[name]
        if not module then
            error("[ScriptLoader v2] Module not found: " .. tostring(name))
        end

        -- Resolve dependencies first
        local newPath = {}
        for _, v in path do
            table.insert(newPath, v)
        end
        table.insert(newPath, name)

        local deps = module.dependencies or {}
        local depResult = resolveDeps(deps, visited, newPath)
        for _, depName in depResult do
            table.insert(result, depName)
        end

        table.insert(result, name)
        visited[name] = true
    end

    return result
end

------------- Preload Service API -------------

GG.Preload = {}

--- Register a module definition
function GG.Preload.Register(name: string, moduleDef: {
    version: string?,
    dependencies: { string }?,
    init: (GG: table) -> any,
    cleanup: ((any) -> ())?,
})
    if registry[name] then
        warn("[ScriptLoader v2] Module already registered: " .. name .. " (overwriting)")
    end

    moduleDef.name = name
    moduleDef.version = moduleDef.version or "1.0.0"
    registry[name] = moduleDef
    states[name] = ModuleState.Unloaded

    if GG.Debug then
        print("[ScriptLoader v2] Registered module: " .. name .. " v" .. moduleDef.version)
    end
end

--- Load a single module
function GG.Preload.Load(name: string): any
    -- Already loaded
    if loaded[name] then
        return loaded[name]
    end

    -- Check if module exists
    local module = registry[name]
    if not module then
        error("[ScriptLoader v2] Module not found: " .. name)
    end

    -- Check for circular dependency (already loading)
    if states[name] == ModuleState.Loading then
        error("[ScriptLoader v2] Circular dependency detected: " .. name)
    end

    -- Mark as loading
    states[name] = ModuleState.Loading

    -- Load dependencies first
    local deps = module.dependencies or {}
    for _, depName in deps do
        if not loaded[depName] then
            GG.Preload.Load(depName)
        end
    end

    -- Initialize module
    local success, result = pcall(function()
        return module.init(GG)
    end)

    if success then
        loaded[name] = result
        states[name] = ModuleState.Loaded

        if GG.Debug then
            print("[ScriptLoader v2] Loaded module: " .. name)
        end

        return result
    else
        states[name] = ModuleState.Failed
        error("[ScriptLoader v2] Failed to load '" .. name .. "': " .. tostring(result))
    end
end

--- Auto-load multiple modules (resolves dependencies)
function GG.Preload.AutoLoad(names: { string }): { [string]: any }
    local sorted = resolveDeps(names, {}, {})

    local results = {}
    for _, name in sorted do
        results[name] = GG.Preload.Load(name)
    end

    return results
end

--- Get a loaded module's exports
function GG.Preload.Get(name: string): any?
    return loaded[name]
end

--- Check if module is loaded
function GG.Preload.IsLoaded(name: string): boolean
    return states[name] == ModuleState.Loaded
end

--- Get module state
function GG.Preload.GetState(name: string): string?
    return states[name]
end

--- Unload a module (cleanup)
function GG.Preload.Unload(name: string): boolean
    if not loaded[name] then
        return false
    end

    local module = registry[name]

    -- Call cleanup if exists
    if module and module.cleanup then
        pcall(function()
            module.cleanup(loaded[name])
        end)
    end

    loaded[name] = nil
    states[name] = ModuleState.Unloaded

    if GG.Debug then
        print("[ScriptLoader v2] Unloaded module: " .. name)
    end

    return true
end

--- Reload a module
function GG.Preload.Reload(name: string): any
    if states[name] == ModuleState.Loading then
        error("[ScriptLoader v2] Cannot reload module while loading: " .. name)
    end

    GG.Preload.Unload(name)
    return GG.Preload.Load(name)
end

--- List all registered modules
function GG.Preload.List(): { string }
    local list = {}
    for name in registry do
        table.insert(list, name)
    end
    return list
end

--- List loaded modules
function GG.Preload.ListLoaded(): { string }
    local list = {}
    for name, state in states do
        if state == ModuleState.Loaded then
            table.insert(list, name)
        end
    end
    return list
end

--- Get module info
function GG.Preload.Info(name: string): { name: string, version: string, state: string, dependencies: { string } }?
    local module = registry[name]
    if not module then
        return nil
    end

    return {
        name = name,
        version = module.version,
        state = states[name] or "unknown",
        dependencies = module.dependencies or {},
    }
end

------------- Built-in Module Loaders -------------

--- Load module from file (for development)
function GG.Preload.LoadFile(path: string): any
    if not isfile or not readfile then
        error("[ScriptLoader v2] Executor doesn't support file operations")
    end

    if not isfile(path) then
        error("[ScriptLoader v2] File not found: " .. path)
    end

    local source = readfile(path)
    local moduleFunc, err = loadstring(source)

    if not moduleFunc then
        error("[ScriptLoader v2] Failed to load file '" .. path .. "': " .. tostring(err))
    end

    return moduleFunc()
end

--- Register module from file
function GG.Preload.RegisterFile(name: string, path: string)
    local moduleDef = GG.Preload.LoadFile(path)

    if type(moduleDef) ~= "table" or not moduleDef.init then
        error("[ScriptLoader v2] Invalid module definition in: " .. path)
    end

    GG.Preload.Register(name, moduleDef)
end

------------- Return -------------

return GG.Preload
