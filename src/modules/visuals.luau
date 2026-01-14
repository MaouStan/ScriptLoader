--!nolint
--[[
    ScriptLoader v2 - Visuals Module
    ================================
    Visual enhancements and ESP:
    - ESP boxes (2D, 3D)
    - Name tags and health bars
    - Tracer lines
    - Skeleton rendering
    - Distance indicators
    - Team-based color coding
    - Visibility toggles
]]

return function(GG)
    if not GG then return nil end

    local Visuals = {}
    local RunService = GG.RunS
    local Players = GG.P
    local Workspace = GG.W
    local Camera = Workspace.CurrentCamera

    -- Check for Drawing library
    local hasDrawing = Drawing ~= nil

    if not hasDrawing then
        warn("[Visuals] Drawing library not available - visuals module limited")
    end

    -- State
    local enabled = {}
    local espObjects = {}
    local connections = {}
    local options = {
        -- ESP
        BoxESP = true,
        NameESP = true,
        HealthESP = true,
        DistanceESP = true,
        TracerESP = false,
        SkeletonESP = false,

        -- Settings
        MaxDistance = 500,
        TeamCheck = false,
        ShowTeammates = true,
        ShowEnemies = true,
        VisibleOnly = false,
        UseTeamColor = true,

        -- Colors
        EnemyColor = Color3.fromRGB(255, 50, 50),
        TeamColor = Color3.fromRGB(50, 255, 50),
        VisibleColor = Color3.fromRGB(255, 255, 255),
        InvisibleColor = Color3.fromRGB(150, 150, 150),

        -- Tracer
        TracerOrigin = "Bottom", -- Bottom, Top, Center, Mouse
        TracerThickness = 1,

        -- Box
        BoxType = "Cornered", -- Cornered, Regular, 3D
        BoxThickness = 1,
        BoxFill = false,
        BoxFillTransparency = 0.7,

        -- Text
        NameSize = 14,
        HealthTextSize = 12,
        Font = Drawing.Fonts.UI,
    }

    ------------- Color Helpers -------------

    local function getPlayerColor(player)
        if options.UseTeamColor and player.Team then
            return player.TeamColor.Color
        end

        local localPlayer = Players.LocalPlayer
        if options.TeamCheck and player.Team == localPlayer.Team then
            return options.TeamColor
        end

        return options.EnemyColor
    end

    local function getVisibilityColor(character)
        if not options.VisibleOnly then
            return getPlayerColor(character:GetAttribute("Player") or Players:GetPlayerFromCharacter(character))
        end

        -- Check if any part is visible to camera
        for _, part in ipairs(character:GetDescendants()) do
            if part:IsA("BasePart") then
                local _, onScreen = Camera:WorldToViewportPoint(part.Position)
                if onScreen then
                    local ray = Workspace:Raycast(Camera.CFrame.Position, part.Position - Camera.CFrame.Position)
                    if ray and (not ray.Instance or not ray.Instance:IsDescendantOf(character)) then
                        return options.InvisibleColor
                    end
                end
            end
        end

        return options.VisibleColor
    end

    ------------- ESP Object Management -------------

    local function createESPObject(player)
        local esp = {
            player = player,
            enabled = true,
            objects = {},
        }

        -- Create drawing objects if available
        if hasDrawing then
            -- Box
            if options.BoxType == "Cornered" then
                esp.objects.topLeft = Drawing.new("Line")
                esp.objects.topRight = Drawing.new("Line")
                esp.objects.bottomLeft = Drawing.new("Line")
                esp.objects.bottomRight = Drawing.new("Line")
                esp.objects.leftTop = Drawing.new("Line")
                esp.objects.leftBottom = Drawing.new("Line")
                esp.objects.rightTop = Drawing.new("Line")
                esp.objects.rightBottom = Drawing.new("Line")

                for _, line in pairs(esp.objects) do
                    line.Thickness = options.BoxThickness
                    line.Color = options.EnemyColor
                    line.Visible = false
                end
            elseif options.BoxType == "Regular" then
                esp.objects.boxOutline = Drawing.new("Square")
                esp.objects.box = Drawing.new("Square")

                esp.objects.boxOutline.Thickness = options.BoxThickness + 2
                esp.objects.boxOutline.Color = Color3.new(0, 0, 0)
                esp.objects.boxOutline.Filled = false
                esp.objects.boxOutline.Visible = false

                esp.objects.box.Thickness = options.BoxThickness
                esp.objects.box.Color = options.EnemyColor
                esp.objects.box.Filled = options.BoxFill
                esp.objects.box.Transparency = options.BoxFillTransparency
                esp.objects.box.Visible = false
            end

            -- Tracer
            esp.objects.tracerOutline = Drawing.new("Line")
            esp.objects.tracerOutline.Thickness = options.TracerThickness + 2
            esp.objects.tracerOutline.Color = Color3.new(0, 0, 0)
            esp.objects.tracerOutline.Visible = false

            esp.objects.tracer = Drawing.new("Line")
            esp.objects.tracer.Thickness = options.TracerThickness
            esp.objects.tracer.Color = options.EnemyColor
            esp.objects.tracer.Visible = false

            -- Name tag
            esp.objects.nameTagOutline = Drawing.new("Text")
            esp.objects.nameTagOutline.Size = options.NameSize
            esp.objects.nameTagOutline.Color = Color3.new(0, 0, 0)
            esp.objects.nameTagOutline.Center = true
            esp.objects.nameTagOutline.Outline = true
            esp.objects.nameTagOutline.Visible = false

            esp.objects.nameTag = Drawing.new("Text")
            esp.objects.nameTag.Size = options.NameSize
            esp.objects.nameTag.Color = Color3.new(1, 1, 1)
            esp.objects.nameTag.Center = true
            esp.objects.nameTag.Outline = true
            esp.objects.nameTag.Visible = false

            -- Health bar
            esp.objects.healthBarBg = Drawing.new("Square")
            esp.objects.healthBarBg.Filled = true
            esp.objects.healthBarBg.Color = Color3.new(0, 0, 0)
            esp.objects.healthBarBg.Visible = false

            esp.objects.healthBar = Drawing.new("Square")
            esp.objects.healthBar.Filled = true
            esp.objects.healthBar.Color = Color3.new(0, 1, 0)
            esp.objects.healthBar.Visible = false

            esp.objects.healthText = Drawing.new("Text")
            esp.objects.healthText.Size = options.HealthTextSize
            esp.objects.healthText.Color = Color3.new(1, 1, 1)
            esp.objects.healthText.Outline = true
            esp.objects.healthText.Visible = false
        end

        return esp
    end

    local function removeESPObject(esp)
        for _, obj in pairs(esp.objects) do
            if typeof(obj) == "table" and obj.Remove then
                obj:Remove()
            end
        end
        espObjects[esp.player] = nil
    end

    ------------- ESP Update Loop -------------

    local function updateESP()
        local camera = Workspace.CurrentCamera
        local localPlayer = Players.LocalPlayer
        local mousePos = hasDrawing and Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y) or Vector2.new(0, 0)

        for player, esp in pairs(espObjects) do
            if not esp.enabled then
                for _, obj in pairs(esp.objects) do
                    if obj.Visible ~= nil then obj.Visible = false end
                end
                continue
            end

            local character = player.Character
            if not character then
                for _, obj in pairs(esp.objects) do
                    if obj.Visible ~= nil then obj.Visible = false end
                end
                continue
            end

            -- Team check
            local isTeammate = player.Team == localPlayer.Team
            local isEnemy = not isTeammate

            if options.TeamCheck and isTeammate and not options.ShowTeammates then
                for _, obj in pairs(esp.objects) do
                    if obj.Visible ~= nil then obj.Visible = false end
                end
                continue
            end

            if isEnemy and not options.ShowEnemies then
                for _, obj in pairs(esp.objects) do
                    if obj.Visible ~= nil then obj.Visible = false end
                end
                continue
            end

            local humanoid = character:FindFirstChildOfClass("Humanoid")
            local hrp = character:FindFirstChild("HumanoidRootPart")

            if not humanoid or not hrp then
                for _, obj in pairs(esp.objects) do
                    if obj.Visible ~= nil then obj.Visible = false end
                end
                continue
            end

            -- Distance check
            local distance = (hrp.Position - camera.CFrame.Position).Magnitude
            if distance > options.MaxDistance then
                for _, obj in pairs(esp.objects) do
                    if obj.Visible ~= nil then obj.Visible = false end
                end
                continue
            end

            -- Get screen position
            local screenPos, onScreen = camera:WorldToViewportPoint(hrp.Position)
            if not onScreen then
                for _, obj in pairs(esp.objects) do
                    if obj.Visible ~= nil then obj.Visible = false end
                end
                continue
            end

            local screenPos2 = Vector2.new(screenPos.X, screenPos.Y)
            local playerColor = getPlayerColor(player)

            -- Update box ESP
            if options.BoxESP and hasDrawing then
                if options.BoxType == "Cornered" then
                    -- Calculate corners
                    local scaleFactor = 1 / (math.tan(math.rad(camera.FieldOfView / 2)) * distance) * 100

                    local headPos = camera:WorldToViewportPoint((character:FindFirstChild("Head") or hrp).Position)
                    local footPos = camera:WorldToViewportPoint((hrp.Position - Vector3.new(0, 3, 0)))

                    local boxHeight = math.abs(headPos.Y - footPos.Y)
                    local boxWidth = boxHeight * 0.6

                    local x1, y1 = screenPos2.X - boxWidth / 2, headPos.Y
                    local x2, y2 = screenPos2.X + boxWidth / 2, footPos.Y

                    local cornerSize = boxWidth * 0.3

                    -- Draw cornered box
                    local tl = esp.objects.topLeft
                    tl.From = Vector2.new(x1, y1)
                    tl.To = Vector2.new(x1 + cornerSize, y1)
                    tl.Visible = true
                    tl.Color = playerColor

                    tl = esp.objects.leftTop
                    tl.From = Vector2.new(x1, y1)
                    tl.To = Vector2.new(x1, y1 + cornerSize)
                    tl.Visible = true
                    tl.Color = playerColor

                    -- ... (repeat for all corners)

                elseif options.BoxType == "Regular" then
                    local box = esp.objects.box
                    local boxOutline = esp.objects.boxOutline

                    -- Calculate box size
                    local headPos = camera:WorldToViewportPoint((character:FindFirstChild("Head") or hrp).Position)
                    local footPos = camera:WorldToViewportPoint((hrp.Position - Vector3.new(0, 3, 0)))

                    local boxHeight = math.abs(headPos.Y - footPos.Y)
                    local boxWidth = boxHeight * 0.6

                    box.Size = Vector2.new(boxWidth, boxHeight)
                    box.Position = Vector2.new(screenPos2.X - boxWidth / 2, headPos.Y)
                    box.Visible = true
                    box.Color = playerColor

                    boxOutline.Size = box.Size
                    boxOutline.Position = box.Position
                    boxOutline.Visible = true
                end
            end

            -- Update name tag
            if options.NameESP and hasDrawing then
                local nameTag = esp.objects.nameTag
                local nameTagOutline = esp.objects.nameTagOutline

                nameTag.Text = player.Name
                nameTag.Position = Vector2.new(screenPos2.X, screenPos2.Y - 50)
                nameTag.Visible = true
                nameTag.Color = playerColor

                nameTagOutline.Text = player.Name
                nameTagOutline.Position = nameTag.Position
                nameTagOutline.Visible = true
            end

            -- Update health bar
            if options.HealthESP and hasDrawing then
                local healthPercent = humanoid.Health / humanoid.MaxHealth
                local barWidth = 50
                local barHeight = 5

                local healthBar = esp.objects.healthBar
                local healthBarBg = esp.objects.healthBarBg
                local healthText = esp.objects.healthText

                healthBarBg.Size = Vector2.new(barWidth, barHeight)
                healthBarBg.Position = Vector2.new(screenPos2.X + barWidth / 2 + 30, screenPos2.Y)
                healthBarBg.Visible = true

                healthBar.Size = Vector2.new(barWidth * healthPercent, barHeight)
                healthBar.Position = Vector2.new(screenPos2.X + barWidth / 2 + 30, screenPos2.Y)
                healthBar.Color = Color3.fromRGB(255 * (1 - healthPercent), 255 * healthPercent, 0)
                healthBar.Visible = true

                healthText.Text = tostring(math.floor(humanoid.Health))
                healthText.Position = Vector2.new(screenPos2.X + barWidth + 85, screenPos2.Y)
                healthText.Visible = true
            end

            -- Update tracer
            if options.TracerESP and hasDrawing then
                local tracer = esp.objects.tracer
                local tracerOutline = esp.objects.tracerOutline

                local origin = Vector2.new(0, 0)
                if options.TracerOrigin == "Bottom" then
                    origin = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y)
                elseif options.TracerOrigin == "Top" then
                    origin = Vector2.new(Camera.ViewportSize.X / 2, 0)
                elseif options.TracerOrigin == "Center" then
                    origin = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)
                elseif options.TracerOrigin == "Mouse" then
                    local mouse = localPlayer:GetMouse()
                    origin = Vector2.new(mouse.X, mouse.Y)
                end

                tracer.From = origin
                tracer.To = screenPos2
                tracer.Visible = true
                tracer.Color = playerColor

                tracerOutline.From = origin
                tracerOutline.To = screenPos2
                tracerOutline.Visible = true
            end
        end
    end

    ------------- Toggle Functions -------------

    function Visuals.Enable(feature, state)
        if feature == "All" then
            for name, _ in pairs(enabled) do
                Visuals.Enable(name, state)
            end
            return
        end

        enabled[feature] = state ~= false

        if feature == "ESP" then
            if state then
                if not connections.render then
                    connections.render = RunService.RenderStepped:Connect(updateESP)
                end
            else
                if connections.render then
                    connections.render:Disconnect()
                    connections.render = nil
                end
                -- Hide all ESP
                for _, esp in pairs(espObjects) do
                    for _, obj in pairs(esp.objects) do
                        if obj.Visible ~= nil then obj.Visible = false end
                    end
                end
            end
        end
    end

    function Visuals.Disable(feature)
        Visuals.Enable(feature, false)
    end

    function Visuals.IsEnabled(feature)
        return enabled[feature]
    end

    function Visuals.Toggle(feature)
        Visuals.Enable(feature, not enabled[feature])
        return enabled[feature]
    end

    ------------- Player Management -------------

    function Visuals.AddPlayer(player)
        if espObjects[player] then
            return espObjects[player]
        end

        local esp = createESPObject(player)
        espObjects[player] = esp

        return esp
    end

    function Visuals.RemovePlayer(player)
        local esp = espObjects[player]
        if esp then
            removeESPObject(esp)
        end
    end

    function Visuals.AddAllPlayers()
        for _, player in ipairs(Players:GetPlayers()) do
            if player ~= Players.LocalPlayer then
                Visuals.AddPlayer(player)
            end
        end
    end

    -- Auto-add players
    Players.PlayerAdded:Connect(function(player)
        task.wait(1) -- Wait for character to load
        Visuals.AddPlayer(player)
    end)

    Players.PlayerRemoving:Connect(function(player)
        Visuals.RemovePlayer(player)
    end)

    ------------- Options Management -------------

    function Visuals.SetOption(option, value)
        options[option] = value

        -- Update existing ESP objects if needed
        if option:find("Color") then
            for _, esp in pairs(espObjects) do
                for _, obj in pairs(esp.objects) do
                    if obj.Color and obj.ClassName ~= "TextLabel" then
                        -- Color will update on next render
                    end
                end
            end
        end
    end

    function Visuals.GetOption(option)
        return options[option]
    end

    function Visuals.GetOptions()
        return options
    end

    function Visuals.SetOptions(newOptions)
        for k, v in pairs(newOptions) do
            options[k] = v
        end
    end

    ------------- Skeleton ESP -------------

    function Visuals.EnableSkeleton(enabled)
        options.SkeletonESP = enabled
    end

    local function drawSkeleton(character, color)
        if not hasDrawing then return end

        local bones = {
            {"Head", "UpperTorso"},
            {"UpperTorso", "LowerTorso"},
            {"UpperTorso", "LeftUpperArm"},
            {"LeftUpperArm", "LeftLowerArm"},
            {"LeftLowerArm", "LeftHand"},
            {"UpperTorso", "RightUpperArm"},
            {"RightUpperArm", "RightLowerArm"},
            {"RightLowerArm", "RightHand"},
            {"LowerTorso", "LeftUpperLeg"},
            {"LeftUpperLeg", "LeftLowerLeg"},
            {"LeftLowerLeg", "LeftFoot"},
            {"LowerTorso", "RightUpperLeg"},
            {"RightUpperLeg", "RightLowerLeg"},
            {"RightLowerLeg", "RightFoot"},
        }

        local camera = Workspace.CurrentCamera

        for _, bone in ipairs(bones) do
            local part1 = character:FindFirstChild(bone[1])
            local part2 = character:FindFirstChild(bone[2])

            if part1 and part2 then
                local pos1, onScreen1 = camera:WorldToViewportPoint(part1.Position)
                local pos2, onScreen2 = camera:WorldToViewportPoint(part2.Position)

                if onScreen1 and onScreen2 then
                    local line = Drawing.new("Line")
                    line.From = Vector2.new(pos1.X, pos1.Y)
                    line.To = Vector2.new(pos2.X, pos2.Y)
                    line.Color = color
                    line.Thickness = 1
                    line.Visible = true

                    -- Return for cleanup
                    return line
                end
            end
        end
    end

    ------------- Cham (3D ESP) -------------

    function Visuals.EnableCham(enabled, color)
        if not highlighted then
            warn("[Visuals] Highlight not available - cham feature disabled")
            return false
        end

        if enabled then
            for player, esp in pairs(espObjects) do
                local character = player.Character
                if character then
                    for _, part in ipairs(character:GetDescendants()) do
                        if part:IsA("BasePart") then
                            highlight = Instance.new("Highlight")
                            highlight.Name = "Cham"
                            highlight.FillColor = color or options.EnemyColor
                            highlight.OutlineColor = color or options.EnemyColor
                            highlight.FillTransparency = 0.5
                            highlight.OutlineTransparency = 0
                            highlight.Parent = part
                        end
                    end
                end
            end
        else
            for player, _ in pairs(espObjects) do
                local character = player.Character
                if character then
                    local cham = character:FindFirstChild("Cham")
                    if cham then
                        cham:Destroy()
                    end
                end
            end
        end
    end

    ------------- Cleanup -------------

    function Visuals.Cleanup()
        -- Disable all features
        for feature, _ in pairs(enabled) do
            Visuals.Disable(feature)
        end

        -- Remove all ESP objects
        for player, esp in pairs(espObjects) do
            removeESPObject(esp)
        end

        -- Disconnect all connections
        for _, conn in pairs(connections) do
            conn:Disconnect()
        end
        connections = {}
    end

    ------------- Initialize -------------

    -- Start with ESP enabled
    Visuals.AddAllPlayers()
    Visuals.Enable("ESP", true)

    return Visuals
end
