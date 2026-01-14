--!nolint
--[[
    ScriptLoader v2 - Input Module
    ===============================
    Enhanced input handling:
    - Keybind system with modifiers
    - Mouse position tracking
    - Touch gesture recognition
    - Input validation
    - Hotkey configuration persistence
    - Multi-key combinations
]]

return function(GG)
    if not GG then return nil end

    local Input = {}
    local UserInputService = GG.UIS

    -- State
    local keybinds = {}
    local keyStates = {}
    local mousePosition = Vector3.new(0, 0, 0)
    local mouseDelta = Vector3.new(0, 0, 0)
    local lastMousePosition = Vector3.new(0, 0, 0)
    local isMouseDown = {false, false} -- Left, Right

    -- Modifier keys
    local modifiers = {
        Shift = Enum.KeyCode.LeftShift,
        Control = Enum.KeyCode.LeftControl,
        Alt = Enum.KeyCode.LeftAlt,
        Meta = Enum.KeyCode.LeftMeta,
    }

    -- Check if modifier is pressed
    local function checkModifier(modifier)
        local key = modifiers[modifier]
        return key and UserInputService:IsKeyDown(key)
    end

    -- Check all modifiers in table
    local function checkModifiers(modList)
        if not modList or #modList == 0 then
            return true
        end

        for _, mod in ipairs(modList) do
            if not checkModifier(mod) then
                return false
            end
        end

        return true
    end

    ------------- Keybind System -------------

    -- Register keybind
    function Input.RegisterKeybind(keybind)
        -- Validate keybind
        if not keybind.Name or not keybind.Key then
            warn("[Input] Invalid keybind: missing Name or Key")
            return false
        end

        -- Convert key to KeyCode if string
        local key = keybind.Key
        if type(key) == "string" then
            key = Enum.KeyCode[key]
            if not key then
                warn("[Input] Invalid KeyCode: " .. tostring(keybind.Key))
                return false
            end
        end

        keybind.Key = key
        keybind.Modifiers = keybind.Modifiers or {}
        keybind.Hold = keybind.Hold or false
        keybind.Enabled = keybind.Enabled ~= false
        keybind.Callback = keybind.Callback or function() end
        keybind.OnHold = keybind.OnHold or function() end
        keybind.OnRelease = keybind.OnRelease or function() end

        -- Remove existing keybind with same name
        if keybinds[keybind.Name] then
            Input.UnregisterKeybind(keybind.Name)
        end

        keybinds[keybind.Name] = keybind

        return true
    end

    -- Unregister keybind
    function Input.UnregisterKeybind(name)
        keybinds[name] = nil
        return true
    end

    -- Get keybind
    function Input.GetKeybind(name)
        return keybinds[name]
    end

    -- List all keybinds
    function Input.ListKeybinds()
        local list = {}
        for name, keybind in pairs(keybinds) do
            table.insert(list, {
                name = name,
                key = keybind.Key.Name,
                modifiers = keybind.Modifiers,
                enabled = keybind.Enabled,
            })
        end
        return list
    end

    -- Enable/disable keybind
    function Input.SetKeybindEnabled(name, enabled)
        if keybinds[name] then
            keybinds[name].Enabled = enabled
            return true
        end
        return false
    end

    -- Fire keybind manually
    function Input.FireKeybind(name, ...)
        local keybind = keybinds[name]
        if keybind and keybind.Enabled then
            return keybind.Callback(...)
        end
        return nil
    end

    ------------- Input Processing -------------

    -- Input began handler
    UserInputService.InputBegan:Connect(function(input, gameProcessed)
        if gameProcessed then return end

        if input.UserInputType == Enum.UserInputType.Keyboard then
            local keyCode = input.KeyCode

            -- Track key state
            keyStates[keyCode.Value] = true

            -- Check all keybinds
            for name, keybind in pairs(keybinds) do
                if keybind.Enabled and keybind.Key == keyCode then
                    if checkModifiers(keybind.Modifiers) then
                        if keybind.Hold then
                            -- Start hold loop
                            task.spawn(function()
                                while keyStates[keyCode.Value] and checkModifiers(keybind.Modifiers) do
                                    keybind.OnHold()
                                    task.wait(0.03) -- ~30 CPS
                                end
                                keybind.OnRelease()
                            end)
                        else
                            keybind.Callback()
                        end
                    end
                end
            end

        elseif input.UserInputType == Enum.UserInputType.MouseButton1 then
            isMouseDown[1] = true
        elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
            isMouseDown[2] = true
        end
    end)

    -- Input ended handler
    UserInputService.InputEnded:Connect(function(input, gameProcessed)
        if input.UserInputType == Enum.UserInputType.Keyboard then
            keyStates[input.KeyCode.Value] = nil
        elseif input.UserInputType == Enum.UserInputType.MouseButton1 then
            isMouseDown[1] = false
        elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
            isMouseDown[2] = false
        end
    end)

    ------------- Mouse Tracking -------------

    -- Track mouse position
    RunService.Heartbeat:Connect(function()
        local mouse = GG.localPlayer:GetMouse()
        if mouse then
            lastMousePosition = mousePosition
            mousePosition = Vector3.new(mouse.X, mouse.Y, 0)
            mouseDelta = mousePosition - lastMousePosition
        end
    end)

    -- Get mouse position
    function Input.GetMousePosition()
        return mousePosition
    end

    -- Get mouse delta (movement since last frame)
    function Input.GetMouseDelta()
        return mouseDelta
    end

    -- Is mouse button down
    function Input.IsMouseDown(button)
        button = button or 1
        return isMouseDown[button] or false
    end

    -- Is key down
    function Input.IsKeyDown(key)
        if type(key) == "string" then
            key = Enum.KeyCode[key]
        end
        return UserInputService:IsKeyDown(key)
    end

    -- Is modifier down
    function Input.IsModifierDown(modifier)
        return checkModifier(modifier)
    end

    ------------- Key Combinations -------------

    -- Check if combination is pressed
    function Input.IsComboPressed(combo)
        if type(combo) == "string" then
            -- Parse combo string like "Ctrl+Shift+F"
            local keys = {}
            for keyStr in combo:gmatch("[^+]+") do
                local trimmed = keyStr:match("^%s*(.-)%s*$")
                local lower = trimmed:lower()

                if lower == "ctrl" or lower == "control" then
                    table.insert(keys, "Control")
                elseif lower == "shift" then
                    table.insert(keys, "Shift")
                elseif lower == "alt" then
                    table.insert(keys, "Alt")
                elseif lower == "meta" or lower == "cmd" then
                    table.insert(keys, "Meta")
                else
                    table.insert(keys, trimmed)
                end
            end

            -- Check modifiers
            for i = 1, #keys - 1 do
                if not checkModifier(keys[i]) then
                    return false
                end
            end

            -- Check main key
            local mainKey = Enum.KeyCode[keys[#keys]]
            return mainKey and UserInputService:IsKeyDown(mainKey)
        end

        return false
    end

    -- Wait for combo press
    function Input.WaitForCombo(combo, timeout)
        timeout = timeout or 30

        local start = tick()
        while tick() - start < timeout do
            if Input.IsComboPressed(combo) then
                return true
            end
            task.wait()
        end

        return false
    end

    ------------- Touch Gestures -------------

    local touchStartPos = nil
    local touchStartTime = 0

    UserInputService.TouchStarted:Connect(function(touch, gameProcessed)
        if not gameProcessed then
            touchStartPos = touch.Position
            touchStartTime = tick()
        end
    end)

    UserInputService.TouchEnded:Connect(function(touch, gameProcessed)
        if not gameProcessed and touchStartPos then
            local endPos = touch.Position
            local delta = endPos - touchStartPos
            local duration = tick() - touchStartTime

            -- Detect swipe
            if delta.Magnitude > 50 then
                local direction
                if math.abs(delta.X) > math.abs(delta.Y) then
                    direction = delta.X > 0 and "Right" or "Left"
                else
                    direction = delta.Y > 0 and "Down" or "Up"
                end

                -- Trigger swipe keybinds
                for name, keybind in pairs(keybinds) do
                    if keybind.Enabled and keybind.Gesture == "Swipe" and keybind.Direction == direction then
                        keybind.Callback()
                    end
                end
            end

            -- Detect tap
            if delta.Magnitude < 10 and duration < 0.3 then
                for name, keybind in pairs(keybinds) do
                    if keybind.Enabled and keybind.Gesture == "Tap" then
                        keybind.Callback()
                    end
                end
            end

            touchStartPos = nil
        end
    end)

    ------------- Hotkey Configuration -------------

    -- Create hotkey changer GUI
    function Input.CreateHotkeyChanger(keybindName, callback)
        local keybind = keybinds[keybindName]
        if not keybind then
            warn("[Input] Keybind not found: " .. tostring(keybindName))
            return nil
        end

        local listening = false
        local originalKey = keybind.Key
        local originalModifiers = {table.unpack(keybind.Modifiers)}

        -- This would integrate with the GUI module
        -- For now, return a simple interface

        return {
            StartListening = function()
                listening = true

                local connection
                connection = UserInputService.InputBegan:Connect(function(input, gameProcessed)
                    if not listening or gameProcessed then return end

                    if input.UserInputType == Enum.UserInputType.Keyboard then
                        -- Capture modifiers
                        local mods = {}
                        if checkModifier("Shift") then table.insert(mods, "Shift") end
                        if checkModifier("Control") then table.insert(mods, "Control") end
                        if checkModifier("Alt") then table.insert(mods, "Alt") end

                        keybind.Key = input.KeyCode
                        keybind.Modifiers = mods

                        listening = false
                        connection:Disconnect()

                        if callback then
                            callback(keybind)
                        end
                    elseif input.UserInputType == Enum.UserInputType.MouseButton1 then
                        -- Cancel
                        keybind.Key = originalKey
                        keybind.Modifiers = originalModifiers

                        listening = false
                        connection:Disconnect()

                        if callback then
                            callback(nil, "cancelled")
                        end
                    end
                end)
            end,
            StopListening = function()
                listening = false
            end,
            Reset = function()
                keybind.Key = originalKey
                keybind.Modifiers = originalModifiers
            end,
        }
    end

    ------------- Validation -------------

    -- Validate key combination string
    function Input.ValidateCombo(combo)
        if type(combo) ~= "string" then return false end

        local keys = {}
        for keyStr in combo:gmatch("[^+]+") do
            local trimmed = keyStr:match("^%s*(.-)%s*$")
            local lower = trimmed:lower()

            if lower == "ctrl" or lower == "control" or lower == "shift" or lower == "alt" or lower == "meta" or lower == "cmd" then
                -- Valid modifier
            else
                local key = Enum.KeyCode[trimmed]
                if not key then
                    return false, "Invalid key: " .. trimmed
                end
            end
        end

        return true
    end

    -- Format keybind for display
    function Input.FormatKeybind(keybind)
        if type(keybind) == "string" then
            keybind = keybinds[keybind]
        end

        if not keybind then
            return "Unknown"
        end

        local parts = {}

        for _, mod in ipairs(keybind.Modifiers) do
            local short = mod:sub(1, 1):upper()
            table.insert(parts, short)
        end

        table.insert(parts, keybind.Key.Name)

        return table.concat(parts, "+")
    end

    ------------- Persistence -------------

    -- Export keybinds to table
    function Input.ExportKeybinds()
        local exported = {}
        for name, keybind in pairs(keybinds) do
            exported[name] = {
                key = keybind.Key.Name,
                modifiers = keybind.Modifiers,
                hold = keybind.Hold,
                enabled = keybind.Enabled,
            }
        end
        return exported
    end

    -- Import keybinds from table
    function Input.ImportKeybinds(data)
        if not GG.Preload or not GG.Preload.IsLoaded("Files") then
            warn("[Input] Files module not loaded - cannot import")
            return false
        end

        local Files = GG.Preload.Get("Files")
        if not Files then return false end

        local saved = Files.Read("Input", "keybinds.json")
        if saved then
            for name, data in pairs(saved) do
                if keybinds[name] then
                    keybinds[name].Key = Enum.KeyCode[data.key]
                    keybinds[name].Modifiers = data.modifiers or {}
                    keybinds[name].Hold = data.hold or false
                    keybinds[name].Enabled = data.enabled ~= false
                end
            end
            return true
        end

        return false
    end

    -- Save keybinds
    function Input.SaveKeybinds()
        if not GG.Preload or not GG.Preload.IsLoaded("Files") then
            warn("[Input] Files module not loaded - cannot save")
            return false
        end

        local Files = GG.Preload.Get("Files")
        if not Files then return false end

        return Files.Write("Input", "keybinds.json", Input.ExportKeybinds())
    end

    -- Load keybinds on startup
    task.spawn(function()
        task.wait(1)
        Input.ImportKeybinds()
    end)

    ------------- Status -------------

    function Input.GetStatus()
        return {
            keybindCount = #Input.ListKeybinds(),
            mousePosition = mousePosition,
            mouseDelta = mouseDelta,
            leftMouseDown = isMouseDown[1],
            rightMouseDown = isMouseDown[2],
        }
    end

    return Input
end
