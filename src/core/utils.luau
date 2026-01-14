--!nolint
--[[
    ScriptLoader v2 - Core Utilities
    ==================================
    Minimal essential utilities only.
    Game-specific functions go to modules.
]]

------------- Threading -------------

GG.Utils = GG.Utils or {}

--- Spawn a function in a new thread
function GG.Utils.Spawn(fn: () -> ()): thread
    return task.spawn(fn)
end

--- Defer a function to the next heartbeat
function GG.Utils.Defer(fn: () -> ()): ()
    return task.defer(fn)
end

--- Wait with default duration
function GG.Utils.Wait(duration: number?): number
    return task.wait(duration or 0.03)
end

------------- Safe Calls -------------

--- Safe call with pcall and detailed error logging
function GG.Utils.Safe(fn: () -> any, ...): boolean, any?
    local success, result = pcall(fn, ...)

    if not success then
        GG.Utils.LogError(result)
    end

    return success, result
end

--- Log error with traceback
function GG.Utils.LogError(err: any, context: string?): ()
    local trace = debug.traceback("", 8)
    local line = tostring(err):match(":(%d+):") or trace:match(":(%d+):") or "?"
    local time = os.date("%H:%M:%S")

    warn(string.format([[
[ScriptLoader v2] Error %s
------------------------
Time  : %s
Line  : %s
Error : %s
Trace :
%s
------------------------
]], context or "", time, line, tostring(err), trace:gsub("\n", "\n  | ")))
end

------------- Table Helpers -------------

--- Merge multiple tables into one (last wins on conflicts)
function GG.Utils.Merge(...): table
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

--- Deep clone a table
function GG.Utils.Clone(tbl: table): table
    local function clone(original)
        if type(original) ~= "table" then
            return original
        end

        local copy = {}
        for k, v in original do
            copy[clone(k)] = clone(v)
        end
        return copy
    end

    return clone(tbl)
end

--- Check if table is empty
function GG.Utils.IsEmpty(tbl: table): boolean
    return next(tbl) == nil
end

--- Get table length (works with sparse tables)
function GG.Utils.Count(tbl: table): number
    local count = 0
    for _ in tbl do
        count += 1
    end
    return count
end

------------- Distance Helpers -------------

--- Get distance from player to position
function GG.Utils.Distance(position: Vector3): number
    local hrp = GG.HumRSelf
    if not hrp then
        return math.huge
    end
    return (hrp.Position - position).Magnitude
end

--- Get distance between two positions
function GG.Utils.DistanceBetween(pos1: Vector3, pos2: Vector3): number
    return (pos1 - pos2).Magnitude
end

------------- Character Helpers -------------

--- Get HumanoidRootPart from character
function GG.Utils.GetRoot(char: Model?): BasePart?
    char = char or GG.selc
    if not char then
        return nil
    end
    return char:FindFirstChild("HumanoidRootPart")
        or char:FindFirstChild("RootPart")
        or char:FindFirstChildWhichIsA("BasePart")
end

--- Get Humanoid from character
function GG.Utils.GetHumanoid(char: Model?): Humanoid?
    char = char or GG.selc
    if not char then
        return nil
    end
    return char:FindFirstChildOfClass("Humanoid")
end

--- Check if humanoid is alive
function GG.Utils.IsAlive(humanoid: Humanoid?): boolean
    return humanoid
        and humanoid.Health > 0
        and humanoid.Parent ~= nil
end

------------- Notification (Overrideable) -------------

local defaultNotify = function(title: string, message: string, duration: number?)
    duration = duration or 3

    -- Try in-game notification
    pcall(function()
        local StarterGui = game:GetService("StarterGui")
        StarterGui:SetCore("ChatMakeSystemMessage", {
            ["Text"] = "[" .. title .. "] " .. message,
            ["Color"] = Color3.fromRGB(255, 255, 0),
            ["Font"] = Enum.Font.GothamBold,
        })
    end)

    -- Always log to console
    warn("[" .. title .. "] " .. message)
end

GG.Notify = defaultNotify

--- Override notification function
function GG.Utils.SetNotify(fn: (string, string, number?) -> ())
    GG.Notify = fn
end

------------- Type Checks -------------

--- Check if instance is of class
function GG.Utils.IsA(instance: any, className: string): boolean
    if typeof(instance) ~= "Instance" then
        return false
    end
    return instance:IsA(className)
end

--- Check if value is a valid instance
function GG.Utils.IsValid(instance: any?): boolean
    return typeof(instance) == "Instance" and instance.Parent ~= nil
end

------------- Thread Management -------------

GG.Threads = GG.Threads or {}

--- Create a named thread (replaces existing, with auto error logging)
function GG.Utils.Thread(name: string, fn: () -> ()): thread?
    -- Stop existing if running
    if GG.Threads[name] then
        local status = coroutine.status(GG.Threads[name])
        if status == "suspended" or status == "running" then
            coroutine.close(GG.Threads[name])
        end
    end

    -- Wrap function with error logging
    local wrappedFn = function()
        local success, err = pcall(fn)
        if not success then
            GG.Utils.LogError(err, "[Thread: " .. name .. "]")
            -- Clean up on error
            GG.Threads[name] = nil
        end
    end

    -- Create new thread
    local co = coroutine.create(wrappedFn)
    GG.Threads[name] = co
    coroutine.resume(co)
    return co
end

--- Stop a named thread
function GG.Utils.StopThread(name: string): boolean
    if GG.Threads[name] then
        local co = GG.Threads[name]
        local status = coroutine.status(co)
        if status == "suspended" or status == "running" then
            coroutine.close(co)
        end
        GG.Threads[name] = nil
        return true
    end
    return false
end

--- Check if thread is running
function GG.Utils.IsThreadRunning(name: string): boolean
    if GG.Threads[name] then
        local status = coroutine.status(GG.Threads[name])
        return status == "running" or status == "suspended"
    end
    return false
end

--- Get thread status
function GG.Utils.GetThreadStatus(name: string): string?
    if GG.Threads[name] then
        return coroutine.status(GG.Threads[name])
    end
    return nil
end

--- List all active thread names
function GG.Utils.ListThreads(): { string }
    local list = {}
    for name in GG.Threads do
        table.insert(list, name)
    end
    return list
end

--- Stop all threads
function GG.Utils.StopAllThreads(): number
    local count = 0
    for name, co in GG.Threads do
        if co then
            local status = coroutine.status(co)
            if status == "suspended" or status == "running" then
                coroutine.close(co)
                count += 1
            end
            GG.Threads[name] = nil
        end
    end
    return count
end

------------- Return -------------

return GG.Utils
