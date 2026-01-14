--!nolint
--[[
    ScriptLoader v2 - Debug Module
    =============================
    Debug, benchmark, and profiling utilities.

    Usage:
        GG.Preload.Load("Debug")
        GG.Debug.Benchmark(function() end, 100)
        GG.Debug.Profile("MyFunction", function() end)
        GG.Debug.PrintTable(myTable)
]]

return {
    name = "Debug",
    version = "1.0.0",
    dependencies = {},

    init = function(GG)
        local Debug = {}

        ------------- Benchmarking -------------

        --- Benchmark function - returns ms per iteration
        function Debug.Benchmark(fn: () -> (), iterations: number?): number
            iterations = iterations or 100

            -- Warmup
            for _ = 1, math.min(5, iterations) do
                fn()
            end

            local startTime = os.clock()
            for _ = 1, iterations do
                fn()
            end
            local elapsed = os.clock() - startTime

            return elapsed / iterations * 1000 -- ms per iteration
        end

        --- Compare two functions
        function Debug.Compare(fn1: () -> (), fn2: () -> (), iterations: number?): (number, number)
            iterations = iterations or 100

            local time1 = Debug.Benchmark(fn1, iterations)
            local time2 = Debug.Benchmark(fn2, iterations)

            return time1, time2
        end

        ------------- Profiling -------------

        --- Profile function and print result
        function Debug.Profile(name: string, fn: () -> ())
            local startTime = os.clock()
            fn()
            local elapsed = os.clock() - startTime
            print(string.format("[Profile] %s: %.4f seconds", name, elapsed))
        end

        --- Profile with return value
        function Debug.ProfileResult<T>(name: string, fn: () -> T): T
            local startTime = os.clock()
            local result = fn()
            local elapsed = os.clock() - startTime
            print(string.format("[Profile] %s: %.4f seconds", name, elapsed))
            return result
        end

        ------------- Memory Utilities -------------

        --- Get approximate memory usage (if getgc available)
        function Debug.GetMemoryUsage(): number
            if getgc then
                local count = 0
                for _ in getgc() do
                    count += 1
                end
                return count
            end
            return 0
        end

        ------------- Print Utilities -------------

        --- Pretty print table
        function Debug.PrintTable(tbl: {[any]: any}, indent: number?, output: string?): string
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

        --- Print table to console
        function Debug.DumpTable(tbl: {[any]: any}, name: string?)
            name = name or "Table"
            print(string.format("--- %s ---", name))
            print(Debug.PrintTable(tbl))
            print(string.format("--- End %s ---", name))
        end

        ------------- Logging -------------

        --- Log levels
        Debug.LogLevel = {
            Debug = 0,
            Info = 1,
            Warn = 2,
            Error = 3,
        }

        Debug.CurrentLogLevel = Debug.LogLevel.Info

        --- Set log level
        function Debug.SetLogLevel(level: number)
            Debug.CurrentLogLevel = level
        end

        --- Log with level
        function Debug.Log(level: number, message: string, ...)
            if level < Debug.CurrentLogLevel then
                return
            end

            local levelNames = {"[DEBUG]", "[INFO]", "[WARN]", "[ERROR]"}
            local prefix = levelNames[level + 1] or "[LOG]"

            print(string.format("%s %s %s", os.date("%H:%M:%S"), prefix, string.format(message, ...)))
        end

        --- Convenience log functions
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

        ------------- Watch/Trace -------------

        --- Watch a property value
        function Debug.WatchProperty(instanceObj: Instance, property: string, callback: (any) -> ())
            return instanceObj:GetPropertyChangedSignal(property):Connect(function()
                callback(instanceObj[property])
            end)
        end

        --- Trace function calls (if hookfunction available)
        function Debug.TraceFunction(fn: () -> ()): () -> ()
            if not hookfunction then
                warn("[Debug] hookfunction not available")
                return function() end
            end

            local function wrapper(...)
                print(string.format("[Trace] Function called with %d args", select("#", ...)))
                return fn(...)
            end

            local original = hookfunction(fn, wrapper)
            return function()
                hookfunction(wrapper, original)
            end
        end

        ------------- Performance Monitoring -------------

        --- Start performance monitor
        Debug.Monitors = {}

        function Debug.StartMonitor(name: string)
            Debug.Monitors[name] = {
                startTime = os.clock(),
                startMemory = Debug.GetMemoryUsage(),
            }
        end

        --- Stop performance monitor and print results
        function Debug.StopMonitor(name: string): (number, number?)
            local monitor = Debug.Monitors[name]
            if not monitor then
                warn("[Debug] Monitor '" .. name .. "' not found")
                return 0, nil
            end

            local elapsed = os.clock() - monitor.startTime
            local memoryUsed = Debug.GetMemoryUsage() - monitor.startMemory

            print(string.format("[Monitor] %s: %.4f seconds, memory delta: %d",
                name, elapsed, memoryUsed))

            Debug.Monitors[name] = nil
            return elapsed, memoryUsed
        end

        ------------- Assert/Expect -------------

        --- Assert condition, error if false
        function Debug.Assert(condition: boolean, message: string?)
            if not condition then
                error("[Assert] " .. (message or "Assertion failed"))
            end
        end

        --- Expect value equals expected, warn if not
        function Debug.Expect(value: any, expected: any, message: string?): boolean
            if value ~= expected then
                warn(string.format("[Expect] %s (expected: %s, got: %s)",
                    message or "Value mismatch",
                    tostring(expected),
                    tostring(value)))
                return false
            end
            return true
        end

        return Debug
    end,

    cleanup = function(Debug)
        -- Clean up monitors
        for name in Debug.Monitors do
            Debug.StopMonitor(name)
        end
    end,
}
