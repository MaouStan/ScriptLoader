--!nolint
--[[
    ScriptLoader v2 - Combat Module
    ==================================
    Combat utilities for admin scripts:
    - Hit detection (raycast, proximity, touch)
    - Auto-click with CPS control
    - Target selection (nearest, lowest health, specific)
    - Attack patterns
    - Health tracking and healing
]]

return function(GG)
    if not GG then return nil end

    local Combat = {}
    local RunService = GG.RunS
    local Players = GG.P
    local Workspace = GG.W

    -- State
    local autoClicking = false
    local targetMethod = "nearest" -- nearest, lowest, random, specific
    local specificTarget = nil
    local attackRange = 50
    local clickDelay = 0.1
    local lastClick = 0

    ------------- Target Selection -------------

    -- Get all valid targets (excluding local player)
    function Combat.GetTargets(filterFunc)
        local targets = {}
        local localPlayer = Players.LocalPlayer

        for _, player in ipairs(Players:GetPlayers()) do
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
                            maxHealth = humanoid.MaxHealth,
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

    -- Select target based on method
    function Combat.SelectTarget(method, customFilter)
        method = method or targetMethod

        local targets = Combat.GetTargets(customFilter)
        if #targets == 0 then
            return nil
        end

        if method == "specific" then
            if specificTarget and specificTarget.Character then
                return specificTarget
            end
            return nil
        end

        if method == "nearest" then
            table.sort(targets, function(a, b)
                return a.distance < b.distance
            end)
            return targets[1]
        end

        if method == "lowest" then
            table.sort(targets, function(a, b)
                return a.health < b.health
            end)
            return targets[1]
        end

        if method == "highest" then
            table.sort(targets, function(a, b)
                return a.health > b.health
            end)
            return targets[1]
        end

        if method == "random" then
            return targets[math.random(1, #targets)]
        end

        -- Default: nearest
        return targets[1]
    end

    -- Set specific target
    function Combat.SetTarget(player)
        specificTarget = player
        targetMethod = "specific"
    end

    -- Clear target
    function Combat.ClearTarget()
        specificTarget = nil
        targetMethod = "nearest"
    end

    -- Set target selection method
    function Combat.SetTargetMethod(method)
        targetMethod = method
    end

    ------------- Hit Detection -------------

    -- Raycast hit detection
    function Combat.RaycastHit(targetPosition, origin)
        origin = origin or GG.HumRSelf.Position

        local direction = (targetPosition - origin).Unit
        local raycastParams = RaycastParams.new()
        raycastParams.FilterType = Enum.RaycastFilterType.Exclude
        raycastParams.FilterDescendantsInstances = {GG.selc}

        local result = Workspace:Raycast(origin, direction * attackRange, raycastParams)

        if result then
            return {
                instance = result.Instance,
                position = result.Position,
                material = result.Material,
                normal = result.Normal,
            }
        end

        return nil
    end

    -- Proximity detection (distance-based)
    function Combat.IsInRange(target, range)
        range = range or attackRange

        if type(target) == "table" and target.hrp then
            return target.distance <= range
        end

        if typeof(target) == "Instance" then
            local char = target.Character or target
            local hrp = char:FindFirstChild("HumanoidRootPart")
            if hrp then
                return (hrp.Position - GG.HumRSelf.Position).Magnitude <= range
            end
        end

        return false
    end

    -- Get all targets in range
    function Combat.GetTargetsInRange(range)
        range = range or attackRange
        return Combat.GetTargets(function(target)
            return target.distance <= range
        end)
    end

    -- Touch-based hit detection (for firetouchinterest)
    function Combat.TouchHit(target)
        if not GG.Caps.firetouchinterest then
            warn("[Combat] firetouchinterest not available")
            return false
        end

        local targetHRP = target.hrp or target:FindFirstChild("HumanoidRootPart")
        local myHRP = GG.HumRSelf

        if not targetHRP or not myHRP then
            return false
        end

        -- CFrame teleport for touch detection
        local originalCFrame = myHRP.CFrame
        myHRP.CFrame = targetHRP.CFrame

        task.wait()

        local success = pcall(function()
            firetouchinterest(myHRP, targetHRP, 0)
            firetouchinterest(myHRP, targetHRP, 1)
        end)

        myHRP.CFrame = originalCFrame

        return success
    end

    ------------- Auto-Click -------------

    -- Simulate mouse click at position
    function Combat.ClickAt(position, target)
        position = position or (target and target.hrp and target.hrp.Position)

        if not position then
            return false
        end

        -- Method 1: mouse1click (if available)
        if mouse1click then
            local mouse = GG.localPlayer:GetMouse()
            mouse.Target = target and target.character:FindFirstChildOfClass("BasePart")
            pcall(mouse1click)
            return true
        end

        -- Method 2: fireclickdetector (for ClickDetectors)
        if target and target.character then
            for _, obj in ipairs(target.character:GetDescendants()) do
                if obj:IsA("ClickDetector") then
                    pcall(function()
                        if fireclickdetector then
                            fireclickdetector(obj)
                        end
                    end)
                end
            end
        end

        -- Method 3: VirtualInput (most reliable)
        local VirtualInput = game:GetService("VirtualInputManager")
        if VirtualInput then
            pcall(function()
                VirtualInput:SendMouseButtonEvent(1, 1, 0, true)
                VirtualInput:SendMouseButtonEvent(1, 1, 0, false)
            end)
        end

        return true
    end

    -- Auto-click loop
    local autoClickThread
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

        autoClickThread = GG.Utils.Thread("AutoClick", function()
            while autoClicking do
                local target = Combat.SelectTarget(method)
                if target and Combat.IsInRange(target, range) then
                    Combat.ClickAt(target.hrp.Position, target)
                end

                task.wait(delay)
            end
        end)

        return autoClickThread
    end

    function Combat.StopAutoClick()
        autoClicking = false
        if autoClickThread then
            GG.Utils.StopThread("AutoClick")
            autoClickThread = nil
        end
    end

    function Combat.IsAutoClicking()
        return autoClicking
    end

    -- Set click rate
    function Combat.SetCPS(cps)
        clickDelay = 1 / (cps or 10)
    end

    -- Set attack range
    function Combat.SetRange(range)
        attackRange = range or 50
    end

    ------------- Attack Patterns -------------

    -- Attack all targets in range once
    function Combat.AttackAll(range)
        local targets = Combat.GetTargetsInRange(range)

        for _, target in targets do
            Combat.ClickAt(target.hrp.Position, target)
            task.wait(clickDelay)
        end

        return #targets
    end

    -- Attack specific target multiple times
    function Combat.AttackTarget(target, times)
        times = times or 1

        for i = 1, times do
            if target and target.Character then
                Combat.ClickAt(target.hrp.Position, target)
            end
            task.wait(clickDelay)
        end
    end

    -- Aim at target (returns CFrame)
    function Combat.AimAt(target)
        if not target or not target.hrp then
            return GG.HumRSelf and GG.HumRSelf.CFrame
        end

        local lookAt = CFrame.lookAt(GG.HumRSelf.Position, target.hrp.Position)
        return lookAt
    end

    -- Teleport to target (with offset)
    function Combat.TeleportTo(target, offset)
        offset = offset or Vector3.new(0, 0, 5)

        if not target or not target.hrp then
            return false
        end

        local targetCFrame = target.hrp.CFrame
        GG.HumRSelf.CFrame = targetCFrame + offset

        return true
    end

    ------------- Health Management -------------

    -- Get target health info
    function Combat.GetHealth(target)
        if not target or not target.humanoid then
            return nil
        end

        return {
            current = target.humanoid.Health,
            max = target.humanoid.MaxHealth,
            percentage = (target.humanoid.Health / target.humanoid.MaxHealth) * 100,
        }
    end

    -- Check if target is alive
    function Combat.IsAlive(target)
        if not target or not target.humanoid then
            return false
        end

        return target.humanoid.Health > 0
    end

    -- Wait for target death
    function Combat.WaitForDeath(target, timeout)
        timeout = timeout or 30

        if not target or not target.humanoid then
            return false
        end

        local start = tick()

        while tick() - start < timeout do
            if not Combat.IsAlive(target) then
                return true
            end
            task.wait(0.1)
        end

        return false
    end

    -- Heal self
    function Combat.Heal(amount)
        local hum = GG.HumSelf
        if not hum then
            return false
        end

        hum.Health = math.min(hum.Health + (amount or 100), hum.MaxHealth)
        return true
    end

    -- Set health (god mode when set high)
    function Combat.SetHealth(amount)
        local hum = GG.HumSelf
        if not hum then
            return false
        end

        hum.Health = amount or 100
        return true
    end

    -- Max health (god mode)
    function Combat.GodMode(enabled)
        local hum = GG.HumSelf
        if not hum then
            return false
        end

        if enabled then
            hum.MaxHealth = math.huge
            hum.Health = math.huge
        else
            hum.MaxHealth = 100
            hum.Health = 100
        end

        return true
    end

    ------------- Visualization -------------

    -- Draw ESP box around target
    function Combat.ESP(target, color)
        -- Requires Drawing library (executor-specific)
        -- Placeholder for ESP implementation
        if not Drawing then
            return false
        end

        -- ESP implementation would go here
        -- This is a placeholder for the Visuals module

        return true
    end

    ------------- Cleanup -------------

    function Combat.Cleanup()
        Combat.StopAutoClick()
        Combat.ClearTarget()
    end

    ------------- Status -------------

    function Combat.GetStatus()
        return {
            autoClicking = autoClicking,
            targetMethod = targetMethod,
            attackRange = attackRange,
            clickDelay = clickDelay,
            specificTarget = specificTarget and specificTarget.Name or nil,
        }
    end

    return Combat
end
