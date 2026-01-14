--!nolint
--[[
    ScriptLoader v2 - Queue Module
    ==============================
    Teleport queue management:
    - Register functions to run on teleport
    - Auto-queue script on teleport
    - State filtering (only run on specific states)

    Usage:
        GG.Preload.Load("Queue")
        GG.Queue.Register("MyFunc", function() print("Teleported!") end)
        GG.Queue.Connect({"teleport"}, false)
]]

return {
    name = "Queue",
    version = "1.0.0",
    dependencies = {},

    init = function(GG)
        local queueFuncsKeyed = {}  -- { key: fn }
        local queueFuncsNoKey = {}  -- { fn }
        local connection = nil
        local connection2 = nil

        local queue_on_teleport = GG.Caps.queue_on_teleport
            or queueonteleport
            or (syn and syn.queue_on_teleport)

        if not queue_on_teleport then
            warn("[ScriptLoader v2] Queue module: Executor doesn't support queue_on_teleport")
            return nil
        end

        local Queue = {}

        --- Register keyed function to run on teleport
        function Queue.Register(key: string, fn: () -> ())
            queueFuncsKeyed[key] = fn
        end

        --- Register unkeyed function to run on teleport
        function Queue.RegisterNoKey(fn: () -> ())
            table.insert(queueFuncsNoKey, fn)
        end

        --- Remove keyed function
        function Queue.Remove(key: string)
            queueFuncsKeyed[key] = nil
        end

        --- Clear all unkeyed functions
        function Queue.ClearNoKey()
            queueFuncsNoKey = {}
        end

        --- Connect to OnTeleport with state filtering
        --- @param states { string } - States that trigger: {"teleport", "rejoining", etc}
        --- @param isSecure boolean - Use pcall for each function
        --- @param queueStr string? - Optional string to pass to queue_on_teleport
        function Queue.Connect(states: { string }, isSecure: boolean, queueStr: string?)
            -- Disconnect existing
            if connection then
                connection:Disconnect()
                connection = nil
            end

            connection = GG.selff.OnTeleport:Connect(function(teleportState: string)
                -- Check if state matches
                local stateMatch = false
                for _, state in states do
                    if teleportState == state then
                        stateMatch = true
                        break
                    end
                end

                if not stateMatch then
                    return
                end

                -- Run keyed functions
                for key, fn in queueFuncsKeyed do
                    if isSecure then
                        pcall(fn)
                    else
                        fn()
                    end
                end

                -- Run unkeyed functions
                for _, fn in queueFuncsNoKey do
                    if isSecure then
                        pcall(fn)
                    else
                        fn()
                    end
                end

                -- Queue script if provided
                if queueStr then
                    queue_on_teleport(queueStr)
                end
            end)
        end

        --- Connect with dynamic queue string (from function)
        --- @param states { string } - States that trigger
        --- @param isSecure boolean - Use pcall for each function
        --- @param queueFn (() -> string)? - Function that returns queue string
        function Queue.ConnectFn(states: { string }, isSecure: boolean, queueFn: (() -> string)?)
            -- Disconnect existing
            if connection2 then
                connection2:Disconnect()
                connection2 = nil
            end

            connection2 = GG.selff.OnTeleport:Connect(function(teleportState: string)
                -- Check if state matches
                local stateMatch = false
                for _, state in states do
                    if teleportState == state then
                        stateMatch = true
                        break
                    end
                end

                if not stateMatch then
                    return
                end

                -- Run keyed functions
                for key, fn in queueFuncsKeyed do
                    if isSecure then
                        pcall(fn)
                    else
                        fn()
                    end
                end

                -- Run unkeyed functions
                for _, fn in queueFuncsNoKey do
                    if isSecure then
                        pcall(fn)
                    else
                        fn()
                    end
                end

                -- Queue script from function result
                if queueFn then
                    local qStr = queueFn()
                    if qStr then
                        queue_on_teleport(qStr)
                    end
                end
            end)
        end

        --- Disconnect all connections
        function Queue.Disconnect()
            if connection then
                connection:Disconnect()
                connection = nil
            end
            if connection2 then
                connection2:Disconnect()
                connection2 = nil
            end
        end

        --- Simple auto-teleport (queues current script)
        function Queue.AutoTeleport()
            queue_on_teleport([[
                if not GG then
                    loadstring(game:HttpGet("YOUR_SCRIPT_URL_HERE"))()
                end
            ]])
        end

        return Queue
    end,

    cleanup = function(Queue)
        Queue.Disconnect()
    end,
}
