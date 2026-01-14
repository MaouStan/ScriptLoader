--!nolint
--[[
    ScriptLoader v2 - Movement Module
    ================================
    Character movement utilities:
    - Teleport to CFrame/Model/Player
    - Noclip (disable collision)
    - Float (anti-fall)
    - WalkSpeed/JumpPower control

    Usage:
        GG.Preload.Load("Movement")
        GG.Movement.Teleport(CFrame.new(0, 100, 0))
        GG.Movement.Noclip(true)
        GG.Movement.SetFloat(true)
]]

return {
    name = "Movement",
    version = "1.0.0",
    dependencies = {},

    init = function(GG)
        local Movement = {}
        local floatPart = nil
        local noclipConnection = nil
        local speedConnection = nil
        local savedHumanoid = nil

        ------------- Teleport -------------

        --- Teleport to CFrame, Model, BasePart, or Player
        function Movement.Teleport(target: any, waitTime: number?): boolean
            local hrp = GG.HumRSelf
            if not hrp then
                return false
            end

            local targetCFrame = nil

            -- Handle different target types
            if typeof(target) == "CFrame" then
                targetCFrame = target
            elseif typeof(target) == "Vector3" then
                targetCFrame = CFrame.new(target)
            elseif GG.Utils.IsA(target, "BasePart") then
                targetCFrame = target.CFrame
            elseif GG.Utils.IsA(target, "Model") then
                -- Get character root
                local char = target
                local root = char:FindFirstChild("HumanoidRootPart")
                    or char:FindFirstChild("RootPart")
                    or char:FindFirstChildWhichIsA("BasePart")
                if root then
                    targetCFrame = root.CFrame
                end
            elseif typeof(target) == "Instance" and target.ClassName == "Player" then
                -- Teleport to player's character
                local char = target.Character
                if char then
                    local root = char:FindFirstChild("HumanoidRootPart")
                        or char:FindFirstChild("RootPart")
                        or char:FindFirstChildWhichIsA("BasePart")
                    if root then
                        targetCFrame = root.CFrame
                    end
                end
            end

            if targetCFrame then
                hrp.CFrame = targetCFrame
                if waitTime then
                    task.wait(waitTime)
                end
                return true
            end

            return false
        end

        --- Teleport AND look at target direction
        function Movement.TeleportLook(target: any, waitTime: number?): boolean
            local hrp = GG.HumRSelf
            if not hrp then
                return false
            end

            local targetCFrame = nil

            if typeof(target) == "CFrame" then
                targetCFrame = target
            elseif GG.Utils.IsA(target, "BasePart") then
                targetCFrame = target.CFrame
            elseif GG.Utils.IsA(target, "Model") then
                local root = target:FindFirstChild("HumanoidRootPart")
                    or target:FindFirstChild("RootPart")
                    or target:FindFirstChildWhichIsA("BasePart")
                if root then
                    targetCFrame = CFrame.lookAt(root.Position, root.Position + root.CFrame.LookVector)
                end
            end

            if targetCFrame then
                hrp.CFrame = targetCFrame
                if waitTime then
                    task.wait(waitTime)
                end
                return true
            end

            return false
        end

        ------------- Noclip -------------

        --- Enable/disable noclip
        function Movement.Noclip(enabled: boolean)
            -- Remove existing connection
            if noclipConnection then
                noclipConnection:Disconnect()
                noclipConnection = nil
            end

            if not enabled then
                -- Re-enable collision
                if GG.selc then
                    for _, child in GG.selc:GetDescendants() do
                        if GG.Utils.IsA(child, "BasePart") then
                            child.CanCollide = true
                        end
                    end
                end
                return
            end

            -- Start noclip loop
            noclipConnection = game:GetService("RunService").Stepped:Connect(function()
                if GG.selc then
                    for _, child in GG.selc:GetDescendants() do
                        if GG.Utils.IsA(child, "BasePart") and child.Name ~= "bobber" then
                            child.CanCollide = false
                        end
                    end
                end
            end)
        end

        ------------- Float -------------

        local FLOAT_OFFSET = CFrame.new(0, -3.1, 0)
        local FLOAT_FAR = CFrame.new(0, -10000, 0)

        --- Create or get float part
        local function getFloatPart(): BasePart?
            local part = GG.W:FindFirstChild("ScriptLoader_FloatPart")

            if not part then
                part = Instance.new("Part")
                part.Name = "ScriptLoader_FloatPart"
                part.Size = Vector3.new(2, 0.2, 1.5)
                part.Material = Enum.Material.Grass
                part.Anchored = true
                part.Transparency = 1
                part.CanCollide = false
                part.Parent = GG.W
            end

            return part
        end

        --- Enable/disable float (anti-fall)
        function Movement.SetFloat(enabled: boolean)
            floatPart = getFloatPart()
            if not floatPart then
                return
            end

            if enabled then
                -- Float below player
                if GG.HumRSelf then
                    floatPart.CFrame = GG.HumRSelf.CFrame:ToWorldSpace(FLOAT_OFFSET)
                end
            else
                -- Move far away
                floatPart.CFrame = FLOAT_FAR
            end
        end

        --- Update float position (call in loop)
        function Movement.UpdateFloat()
            if floatPart and GG.HumRSelf then
                floatPart.CFrame = GG.HumRSelf.CFrame:ToWorldSpace(FLOAT_OFFSET)
            end
        end

        ------------- Speed/Jump -------------

        --- Set walk speed (with optional lock)
        function Movement.SetWalkSpeed(speed: number, lock: boolean)
            local humanoid = GG.Utils.GetHumanoid()
            if not humanoid then
                return
            end

            humanoid.WalkSpeed = speed

            if lock then
                savedHumanoid = humanoid

                if speedConnection then
                    speedConnection:Disconnect()
                end

                speedConnection = humanoid:GetPropertyChangedSignal("WalkSpeed"):Connect(function()
                    if humanoid.Parent then
                        humanoid.WalkSpeed = speed
                    else
                        -- Character changed
                        savedHumanoid = GG.Utils.GetHumanoid()
                        if savedHumanoid then
                            savedHumanoid.WalkSpeed = speed
                            -- Reconnect
                            speedConnection = savedHumanoid:GetPropertyChangedSignal("WalkSpeed"):Connect(function()
                                if savedHumanoid and savedHumanoid.Parent then
                                    savedHumanoid.WalkSpeed = speed
                                end
                            end)
                        end
                    end
                end)
            else
                if speedConnection then
                    speedConnection:Disconnect()
                    speedConnection = nil
                end
                savedHumanoid = nil
            end
        end

        --- Reset walk speed to default
        function Movement.ResetWalkSpeed()
            if speedConnection then
                speedConnection:Disconnect()
                speedConnection = nil
            end

            local humanoid = GG.Utils.GetHumanoid()
            if humanoid then
                humanoid.WalkSpeed = 16
            end
            savedHumanoid = nil
        end

        --- Set jump power
        function Movement.SetJumpPower(power: number)
            local humanoid = GG.Utils.GetHumanoid()
            if not humanoid then
                return
            end

            humanoid.JumpPower = power
            humanoid.UseJumpPower = true
        end

        --- Reset jump power to default
        function Movement.ResetJumpPower()
            local humanoid = GG.Utils.GetHumanoid()
            if humanoid then
                humanoid.JumpPower = 50
                humanoid.UseJumpPower = true
            end
        end

        ------------- Anchor -------------

        --- Anchor/unanchor HumanoidRootPart
        function Movement.SetAnchor(enabled: boolean)
            local hrp = GG.HumRSelf
            if not hrp then
                return
            end
            hrp.Anchored = enabled
        end

        ------------- Cleanup -------------

        function Movement.Cleanup()
            Movement.Noclip(false)
            Movement.SetFloat(false)
            Movement.ResetWalkSpeed()
            Movement.ResetJumpPower()
            Movement.SetAnchor(false)

            if floatPart and floatPart.Parent then
                floatPart:Destroy()
                floatPart = nil
            end
        end

        return Movement
    end,

    cleanup = function(Movement)
        Movement.Cleanup()
    end,
}
