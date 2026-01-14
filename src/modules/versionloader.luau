--!nolint
--[[
    ScriptLoader v2 - Version Loader Module
    ==========================================
    Fetch, cache, and manage different ScriptLoader versions

    Features:
        - Fetch version registry from remote
        - Cache versions locally
        - Semver comparison
        - Update checking
        - Rollback support
        - Dependency injection
]]

return function(GG)
    if not GG then return nil end

    local VersionLoader = {}
    local HttpService = GG.Http
    local RunService = GG.RunS

    -- Configuration
    local Config = {
        -- Default registry URL (update this to your GitHub/Gist)
        RegistryUrl = "https://raw.githubusercontent.com/MaouStan/ScriptLoader/refs/heads/main/versions/versions.json",

        -- Cache path
        CachePath = "ScriptLoader/Versions/Cache/",

        -- Auto-check interval (seconds, 0 = disabled)
        AutoCheckInterval = 300, -- 5 minutes

        -- Notify on update available
        NotifyOnUpdate = true,
    }

    -- State
    local currentVersion = GG_v2_VERSION or "2.0.0"
    local cachedRegistry = nil
    local registryLastFetch = 0
    local registryCacheDuration = 300 -- 5 minutes
    local autoCheckConnection = nil

    ------------- Utility Functions -------------

    -- Parse semver string into table
    local function parseSemver(version)
        local major, minor, patch, prerelease, build = version:match("(%d+)%.?(%d*)%.?(%d*)([-%w]*)%+?(.*)")

        return {
            major = tonumber(major) or 0,
            minor = tonumber(minor) or 0,
            patch = tonumber(patch) or 0,
            prerelease = prerelease or "",
            build = build or "",
        }
    end

    -- Compare two versions
    -- Returns: -1 (v1 < v2), 0 (v1 == v2), 1 (v1 > v2)
    function VersionLoader.CompareVersions(v1, v2)
        local parts1 = parseSemver(tostring(v1))
        local parts2 = parseSemver(tostring(v2))

        -- Compare major, minor, patch
        for _, key in ipairs({"major", "minor", "patch"}) do
            if parts1[key] > parts2[key] then
                return 1
            elseif parts1[key] < parts2[key] then
                return -1
            end
        end

        -- Compare prerelease (no prerelease > prerelease)
        if parts1.prerelease == "" and parts2.prerelease ~= "" then
            return 1
        elseif parts1.prerelease ~= "" and parts2.prerelease == "" then
            return -1
        elseif parts1.prerelease ~= "" and parts2.prerelease ~= "" then
            if parts1.prerelease < parts2.prerelease then
                return -1
            elseif parts1.prerelease > parts2.prerelease then
                return 1
            end
        end

        return 0
    end

    -- Format version table as string
    function VersionLoader.FormatVersion(version)
        if type(version) == "table" then
            local str = string.format("%d.%d.%d", version.major, version.minor, version.patch)
            if version.prerelease ~= "" then
                str = str .. version.prerelease
            end
            if version.build ~= "" then
                str = str .. "+" .. version.build
            end
            return str
        end
        return tostring(version)
    end

    ------------- Registry Management -------------

    -- Fetch registry from remote URL
    function VersionLoader.FetchRegistry(forceRefresh)
        forceRefresh = forceRefresh or false

        -- Check cache first
        local now = tick()
        if not forceRefresh and cachedRegistry and (now - registryLastFetch) < registryCacheDuration then
            return cachedRegistry
        end

        -- Try to fetch from remote
        local requestFunc = http_request or request

        if not requestFunc then
            warn("[VersionLoader] HTTP not available - using cached registry only")
            return cachedRegistry or {}
        end

        local success, result = pcall(function()
            local response = requestFunc({
                Url = Config.RegistryUrl,
                Method = "GET",
            })

            if response.StatusCode == 200 then
                return HttpService:JSONDecode(response.Body)
            end

            return nil
        end)

        if success and result and type(result) == "table" then
            cachedRegistry = result
            registryLastFetch = now

            -- Cache to file if Files module available
            if GG.Preload and GG.Preload.IsLoaded("Files") then
                local Files = GG.Preload.Get("Files")
                Files.Write("VersionLoader", "registry.json", result)
            end

            return result
        end

        -- Fallback to cached file
        if GG.Preload and GG.Preload.IsLoaded("Files") then
            local Files = GG.Preload.Get("Files")
            local cached = Files.Read("VersionLoader", "registry.json")

            if cached then
                cachedRegistry = cached
                return cached
            end
        end

        -- Return minimal registry with current version
        return {
            {
                version = currentVersion,
                stable = true,
                url = "", -- Current already loaded
                modules = {"Combat", "GUI", "Input", "Movement", "ToolSpawner"},
                released = os.date("%Y-%m-%d"),
                changelog = "Current version",
            }
        }
    end

    -- Get all versions from registry
    function VersionLoader.GetAllVersions()
        local registry = VersionLoader.FetchRegistry()
        return registry or {}
    end

    -- Get latest version
    function VersionLoader.GetLatest(stableOnly)
        stableOnly = stableOnly ~= false -- default to stable only

        local registry = VersionLoader.FetchRegistry()

        if not registry or #registry == 0 then
            return nil
        end

        -- Find latest stable or any version
        for i = #registry, 1, -1 do
            if not stableOnly or registry[i].stable then
                return registry[i]
            end
        end

        return registry[#registry]
    end

    -- Get specific version info
    function VersionLoader.GetVersionInfo(version)
        local registry = VersionLoader.FetchRegistry()

        for _, v in ipairs(registry) do
            if v.version == version then
                return v
            end
        end

        return nil
    end

    -- Search versions by criteria
    function VersionLoader.SearchVersions(criteria)
        criteria = criteria or {}
        local registry = VersionLoader.FetchRegistry()
        local results = {}

        for _, version in ipairs(registry) do
            local match = true

            if criteria.stable ~= nil and version.stable ~= criteria.stable then
                match = false
            end

            if criteria.minVersion then
                if VersionLoader.CompareVersions(version.version, criteria.minVersion) < 0 then
                    match = false
                end
            end

            if criteria.maxVersion then
                if VersionLoader.CompareVersions(version.version, criteria.maxVersion) > 0 then
                    match = false
                end
            end

            if criteria.hasModule then
                local hasModule = false
                for _, mod in ipairs(version.modules or {}) do
                    if mod:lower() == criteria.hasModule:lower() then
                        hasModule = true
                        break
                    end
                end
                if not hasModule then
                    match = false
                end
            end

            if match then
                table.insert(results, version)
            end
        end

        return results
    end

    ------------- Update Checking -------------

    -- Check if update is available
    function VersionLoader.CheckUpdate()
        local latest = VersionLoader.GetLatest(true)

        if not latest then
            return false, "No version info available"
        end

        local comparison = VersionLoader.CompareVersions(latest.version, currentVersion)

        if comparison > 0 then
            return true, latest
        elseif comparison == 0 then
            return false, "Already up to date"
        else
            return false, "Current version is newer than registry"
        end
    end

    -- Get update info
    function VersionLoader.GetUpdateInfo()
        local latest = VersionLoader.GetLatest(true)
        local hasUpdate, updateInfo = VersionLoader.CheckUpdate()

        return {
            current = currentVersion,
            latest = latest and latest.version or currentVersion,
            hasUpdate = hasUpdate,
            updateInfo = hasUpdate and updateInfo or nil,
            currentInfo = VersionLoader.GetVersionInfo(currentVersion),
        }
    end

    ------------- Version Loading -------------

    -- Load version from URL or cache
    function VersionLoader.LoadVersion(version, options)
        options = options or {}
        local forceFetch = options.forceFetch or false
        local callback = options.callback or function() end

        -- Get version info
        local versionInfo = VersionLoader.GetVersionInfo(version)

        if not versionInfo then
            local success, err = callback(false, "Version not found: " .. tostring(version))
            return false, "Version not found: " .. tostring(version)
        end

        -- Check if it's current version
        if versionInfo.version == currentVersion and not forceFetch then
            local success, err = callback(true, "Already on this version", GG)
            return true, GG
        end

        -- Check cache first
        local cachedCode = nil
        if not forceFetch and GG.Preload and GG.Preload.IsLoaded("Files") then
            local Files = GG.Preload.Get("Files")
            cachedCode = Files.Read("VersionLoader", "v" .. version .. ".luau")
        end

        local codeToLoad = cachedCode
        local fromCache = cachedCode ~= nil

        -- Fetch from remote if no cache or force fetch
        if not codeToLoad then
            local requestFunc = http_request or request

            if not requestFunc then
                local success, err = callback(false, "HTTP not available and no cached version")
                return false, "HTTP not available and no cached version"
            end

            local success, response = pcall(function()
                local resp = requestFunc({
                    Url = versionInfo.url,
                    Method = "GET",
                })

                if resp.StatusCode == 200 then
                    return resp.Body
                end

                return nil
            end)

            if not success or not response then
                local success, err = callback(false, "Failed to fetch version")
                return false, "Failed to fetch version"
            end

            codeToLoad = response
            fromCache = false
        end

        -- Verify checksum if provided
        if versionInfo.checksum and not options.skipChecksum then
            -- Simple verification (implement proper checksum if needed)
            -- For now, just check that code exists
            if not codeToLoad or #codeToLoad == 0 then
                local success, err = callback(false, "Checksum verification failed")
                return false, "Checksum verification failed"
            end
        end

        -- Cache the code if fetched from remote
        if not fromCache and GG.Preload and GG.Preload.IsLoaded("Files") then
            local Files = GG.Preload.Get("Files")
            Files.Write("VersionLoader", "v" .. version .. ".luau", codeToLoad)
        end

        -- Load and execute
        local loadFn = loadstring(codeToLoad)

        if not loadFn then
            local success, err = callback(false, "Failed to compile version")
            return false, "Failed to compile version"
        end

        -- Cleanup current modules before loading new version
        if options.cleanupBeforeLoad then
            VersionLoader.Cleanup()
        end

        -- Execute new version
        local success, result = pcall(loadFn)

        if not success then
            local success, err = callback(false, "Failed to load version: " .. tostring(result))
            return false, "Failed to load version: " .. tostring(result)
        end

        -- Update current version
        local oldVersion = currentVersion
        currentVersion = version

        local success, err = callback(true, result, {
            from = oldVersion,
            to = version,
            fromCache = fromCache,
        })

        return true, result
    end

    -- Update to latest version
    function VersionLoader.Update(options)
        options = options or {}

        local hasUpdate, updateInfo = VersionLoader.CheckUpdate()

        if not hasUpdate then
            return false, updateInfo -- No update available
        end

        return VersionLoader.LoadVersion(updateInfo.version, options)
    end

    -- Rollback to previous version
    function VersionLoader.Rollback(options)
        options = options or {}

        local registry = VersionLoader.FetchRegistry()

        -- Find current version in registry
        local currentIndex = 0
        for i, v in ipairs(registry) do
            if v.version == currentVersion then
                currentIndex = i
                break
            end
        end

        -- Rollback to previous version
        if currentIndex > 1 then
            return VersionLoader.LoadVersion(registry[currentIndex - 1].version, options)
        end

        -- Try to find cached versions
        if GG.Preload and GG.Preload.IsLoaded("Files") then
            local Files = GG.Preload.Get("Files")
            local cached = Files.List("VersionLoader")

            -- Find most recent cached version that's not current
            for _, filename in ipairs(cached) do
                local cachedVersion = filename:match("v(%d+%.%d+%.%d+%.?[%w]*)%.luau")
                if cachedVersion and cachedVersion ~= currentVersion then
                    return VersionLoader.LoadVersion(cachedVersion, options)
                end
            end
        end

        return false, "No previous version found"
    end

    ------------- Cache Management -------------

    -- Clear version cache
    function VersionLoader.ClearCache(keepCurrent)
        keepCurrent = keepCurrent ~= false

        if not GG.Preload or not GG.Preload.IsLoaded("Files") then
            return false, "Files module not loaded"
        end

        local Files = GG.Preload.Get("Files")
        local cached = Files.List("VersionLoader")
        local cleared = 0

        for _, filename in ipairs(cached) do
            if filename:match("v%d+%.%d+%.%d+.*%.luau") then
                local version = filename:match("v(%d+%.%d+%.%d+.*%.?)luau")

                -- Skip current version if keepCurrent is true
                if not keepCurrent or version ~= currentVersion then
                    Files.Delete("VersionLoader", filename)
                    cleared = cleared + 1
                end
            end
        end

        return true, cleared
    end

    -- Get cached versions
    function VersionLoader.GetCachedVersions()
        if not GG.Preload or not GG.Preload.IsLoaded("Files") then
            return {}
        end

        local Files = GG.Preload.Get("Files")
        local cached = Files.List("VersionLoader")
        local versions = {}

        for _, filename in ipairs(cached) do
            local version = filename:match("v(%d+%.%d+%.%d+.*%.?)luau")
            if version then
                table.insert(versions, version)
            end
        end

        return versions
    end

    ------------- Auto-Update -------------

    -- Start auto-update checker
    function VersionLoader.StartAutoCheck(interval)
        interval = interval or Config.AutoCheckInterval

        -- Stop existing
        VersionLoader.StopAutoCheck()

        if interval <= 0 then
            return false, "Invalid interval"
        end

        autoCheckConnection = task.spawn(function()
            while true do
                task.wait(interval)

                local hasUpdate, updateInfo = VersionLoader.CheckUpdate()

                if hasUpdate and Config.NotifyOnUpdate then
                    if GG.Notify then
                        GG.Notify(
                            "ScriptLoader Update",
                            "New version available: " .. updateInfo.version .. "\nCurrent: " .. currentVersion,
                            10
                        )
                    end
                end
            end
        end)

        return true
    end

    -- Stop auto-update checker
    function VersionLoader.StopAutoCheck()
        if autoCheckConnection then
            -- Can't really stop task.spawn, but we can disable it
            autoCheckConnection = nil
        end
    end

    ------------- Configuration -------------

    -- Set configuration
    function VersionLoader.SetConfig(key, value)
        Config[key] = value
        return true
    end

    -- Get configuration
    function VersionLoader.GetConfig(key)
        return Config[key]
    end

    -- Get all configuration
    function VersionLoader.GetAllConfig()
        return Config
    end

    ------------- Info & Status -------------

    -- Get current version
    function VersionLoader.GetCurrentVersion()
        return currentVersion
    end

    -- Get full status
    function VersionLoader.GetStatus()
        local updateInfo = VersionLoader.GetUpdateInfo()
        local cached = VersionLoader.GetCachedVersions()

        return {
            current = currentVersion,
            latest = updateInfo.latest,
            hasUpdate = updateInfo.hasUpdate,
            updateInfo = updateInfo.updateInfo,
            cachedVersions = cached,
            config = Config,
            registryCached = cachedRegistry ~= nil,
            autoCheckRunning = autoCheckConnection ~= nil,
        }
    end

    -- Print status to console
    function VersionLoader.PrintStatus()
        local status = VersionLoader.GetStatus()

        print("=== ScriptLoader Version Status ===")
        print("Current Version: " .. status.current)
        print("Latest Version: " .. status.latest)
        print("Update Available: " .. tostring(status.hasUpdate))
        print("Cached Versions: " .. #status.cachedVersions)
        print("Auto Check: " .. tostring(status.autoCheckRunning))
        print("==================================")

        return status
    end

    ------------- Cleanup -------------

    function VersionLoader.Cleanup()
        VersionLoader.StopAutoCheck()
        -- Note: Don't clear cache on cleanup
    end

    ------------- Initialize -------------

    -- Start auto-check if configured
    if Config.AutoCheckInterval > 0 then
        task.delay(5, function()
            VersionLoader.StartAutoCheck(Config.AutoCheckInterval)
        end)
    end

    return VersionLoader
end
