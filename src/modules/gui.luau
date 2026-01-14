--!nolint
--[[
    ScriptLoader v2 - GUI Module
    ==============================
    Advanced GUI creation and management:
    - Theme system with presets
    - Notification system with animations
    - Draggable windows
    - Collapsible sections
    - UI element builders (buttons, sliders, toggles, dropdowns)
    - Save/load GUI layouts
]]

return function(GG)
    if not GG then return nil end

    local GUI = {}
    local CoreGui = GG.C
    local TweenService = GG.Tween
    local UserInputService = GG.UIS

    -- Theme presets
    GUI.Themes = {
        Dark = {
            Background = Color3.fromRGB(25, 25, 25),
            Secondary = Color3.fromRGB(40, 40, 40),
            Accent = Color3.fromRGB(0, 150, 255),
            Text = Color3.fromRGB(255, 255, 255),
            TextSecondary = Color3.fromRGB(180, 180, 180),
            Border = Color3.fromRGB(60, 60, 60),
            Success = Color3.fromRGB(76, 175, 80),
            Warning = Color3.fromRGB(255, 152, 0),
            Error = Color3.fromRGB(244, 67, 54),
        },
        Light = {
            Background = Color3.fromRGB(240, 240, 240),
            Secondary = Color3.fromRGB(255, 255, 255),
            Accent = Color3.fromRGB(33, 150, 243),
            Text = Color3.fromRGB(30, 30, 30),
            TextSecondary = Color3.fromRGB(100, 100, 100),
            Border = Color3.fromRGB(200, 200, 200),
            Success = Color3.fromRGB(76, 175, 80),
            Warning = Color3.fromRGB(255, 152, 0),
            Error = Color3.fromRGB(244, 67, 54),
        },
        Neon = {
            Background = Color3.fromRGB(10, 10, 20),
            Secondary = Color3.fromRGB(20, 20, 40),
            Accent = Color3.fromRGB(0, 255, 255),
            Text = Color3.fromRGB(255, 255, 255),
            TextSecondary = Color3.fromRGB(150, 150, 255),
            Border = Color3.fromRGB(0, 100, 150),
            Success = Color3.fromRGB(0, 255, 100),
            Warning = Color3.fromRGB(255, 200, 0),
            Error = Color3.fromRGB(255, 50, 100),
        },
        Legacy = {
            Background = Color3.fromRGB(45, 45, 45),
            Secondary = Color3.fromRGB(65, 65, 65),
            Accent = Color3.fromRGB(218, 165, 32),
            Text = Color3.fromRGB(240, 240, 240),
            TextSecondary = Color3.fromRGB(180, 180, 180),
            Border = Color3.fromRGB(100, 100, 100),
            Success = Color3.fromRGB(100, 200, 100),
            Warning = Color3.fromRGB(200, 150, 50),
            Error = Color3.fromRGB(200, 80, 80),
        },
    }

    -- Current theme
    local currentTheme = GUI.Themes.Dark

    -- Track created elements
    local createdGUIs = {}
    local notificationList = {}

    ------------- Theme Management -------------

    function GUI.SetTheme(themeName)
        if GUI.Themes[themeName] then
            currentTheme = GUI.Themes[themeName]
            return true
        end

        -- Try to find partial match
        for name, theme in pairs(GUI.Themes) do
            if name:lower():find(themeName:lower()) then
                currentTheme = theme
                return true
            end
        end

        return false
    end

    function GUI.GetTheme()
        return currentTheme
    end

    function GUI.CreateTheme(customTheme)
        GUI.Themes[customTheme.Name or "Custom"] = customTheme
        return customTheme
    end

    ------------- Base GUI Creation -------------

    -- Create or get ScreenGui container
    function GUI.GetContainer(name)
        name = name or "ScriptLoaderGUI"

        -- Remove existing
        local existing = CoreGui:FindFirstChild(name)
        if existing then
            existing:Destroy()
        end

        local container = Instance.new("ScreenGui")
        container.Name = name
        container.ResetOnSpawn = false
        container.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
        container.Parent = CoreGui

        table.insert(createdGUIs, container)

        -- Try to enable (may fail on some executors)
        pcall(function()
            container:ClearAllChildren()
        end)

        return container
    end

    -- Apply theme to instance
    function GUI.ApplyTheme(instance, themeType)
        themeType = themeType or "Background"

        local color = currentTheme[themeType] or currentTheme.Background

        if instance:IsA("GuiObject") then
            instance.BackgroundColor3 = color
        elseif instance:IsA("TextLabel") or instance:IsA("TextBox") then
            instance.TextColor3 = currentTheme.Text
            instance.BackgroundColor3 = color
        elseif instance:IsA("TextButton") then
            instance.TextColor3 = currentTheme.Text
            instance.BackgroundColor3 = color
        end

        return instance
    end

    -- Apply theme recursively
    function GUI.ApplyThemeRecursively(parent, themeMap)
        themeMap = themeMap or {
            Frame = "Background",
            TextLabel = "Secondary",
            TextButton = "Secondary",
            TextBox = "Secondary",
            ScrollingFrame = "Background",
        }

        for _, child in ipairs(parent:GetDescendants()) do
            local themeType = themeMap[child.ClassName]
            if themeType then
                GUI.ApplyTheme(child, themeType)
            end

            -- Apply border color
            if child:IsA("GuiObject") then
                child.BorderColor3 = currentTheme.Border
            end
        end

        return parent
    end

    ------------- Notifications -------------

    -- Create notification
    function GUI.Notify(title, message, duration, type)
        duration = duration or 5
        type = type or "info" -- info, success, warning, error

        local container = GUI.GetContainer("ScriptLoaderNotifications")

        local notification = Instance.new("Frame")
        notification.Name = "Notification_" .. tick()
        notification.Size = UDim2.new(0, 300, 0, 60)
        notification.Position = UDim2.new(1, 320, 0, 20 + #notificationList * 70)
        notification.BackgroundColor3 = currentTheme.Secondary
        notification.BorderColor3 = currentTheme[type:sub(1,1):upper() .. type:sub(2)] or currentTheme.Accent
        notification.BorderSizePixel = 2
        notification.Parent = container

        local corner = Instance.new("UICorner")
        corner.CornerRadius = UDim.new(0, 8)
        corner.Parent = notification

        -- Accent bar
        local accentBar = Instance.new("Frame")
        accentBar.Name = "AccentBar"
        accentBar.Size = UDim2.new(0, 4, 1, 0)
        accentBar.Position = UDim2.new(0, 0, 0, 0)
        accentBar.BackgroundColor3 = notification.BorderColor3
        accentBar.BorderSizePixel = 0
        accentBar.Parent = notification

        local barCorner = Instance.new("UICorner")
        barCorner.CornerRadius = UDim.new(0, 8)
        barCorner.Parent = accentBar

        -- Title
        local titleLabel = Instance.new("TextLabel")
        titleLabel.Name = "Title"
        titleLabel.Size = UDim2.new(1, -20, 0, 25)
        titleLabel.Position = UDim2.new(0, 15, 0, 5)
        titleLabel.BackgroundTransparency = 1
        titleLabel.Text = tostring(title)
        titleLabel.TextColor3 = currentTheme.Text
        titleLabel.TextSize = 16
        titleLabel.Font = Enum.Font.GothamBold
        titleLabel.TextXAlignment = Enum.TextXAlignment.Left
        titleLabel.Parent = notification

        -- Message
        local msgLabel = Instance.new("TextLabel")
        msgLabel.Name = "Message"
        msgLabel.Size = UDim2.new(1, -20, 1, -30)
        msgLabel.Position = UDim2.new(0, 15, 0, 30)
        msgLabel.BackgroundTransparency = 1
        msgLabel.Text = tostring(message)
        msgLabel.TextColor3 = currentTheme.TextSecondary
        msgLabel.TextSize = 14
        msgLabel.Font = Enum.Font.Gotham
        msgLabel.TextXAlignment = Enum.TextXAlignment.Left
        msgLabel.TextYAlignment = Enum.TextYAlignment.Top
        msgLabel.Parent = notification

        -- Animate in
        notification:TweenPosition(UDim2.new(1, -310, 0, 20 + #notificationList * 70), Enum.EasingDirection.Out, Enum.EasingStyle.Quart, 0.3, true)

        table.insert(notificationList, notification)

        -- Auto dismiss
        if duration > 0 then
            task.delay(duration, function()
                GUI.DismissNotification(notification)
            end)
        end

        return notification
    end

    -- Dismiss notification
    function GUI.DismissNotification(notification)
        if not notification then return end

        -- Animate out
        notification:TweenPosition(UDim2.new(1, 320, notification.Position.Y.Scale, notification.Position.Y.Offset), Enum.EasingDirection.In, Enum.EasingStyle.Quart, 0.3, true)

        task.delay(0.35, function()
            if notification and notification.Parent then
                notification:Destroy()
            end
            -- Reposition remaining
            for i, notif in ipairs(notificationList) do
                if notif == notification then
                    table.remove(notificationList, i)
                    break
                end
            end
            for i, notif in ipairs(notificationList) do
                if notif.Parent then
                    notif:TweenPosition(UDim2.new(1, -310, 0, 20 + (i-1) * 70), Enum.EasingDirection.Out, Enum.EasingStyle.Quart, 0.3, true)
                end
            end
        end)
    end

    -- Dismiss all notifications
    function GUI.DismissAll()
        for _, notification in ipairs(notificationList) do
            if notification.Parent then
                notification:Destroy()
            end
        end
        notificationList = {}
    end

    ------------- Draggable Window -------------

    -- Create draggable window
    function GUI.CreateWindow(options)
        options = options or {}
        local name = options.Name or "Window"
        local size = options.Size or UDim2.new(0, 400, 0, 300)
        local position = options.Position or UDim2.new(0.5, -200, 0.5, -150)
        local title = options.Title or name
        local minSize = options.MinSize or UDim2.new(0, 200, 0, 100)

        local container = GUI.GetContainer("ScriptLoaderWindows")

        local window = Instance.new("Frame")
        window.Name = name
        window.Size = size
        window.Position = position
        window.BackgroundColor3 = currentTheme.Background
        window.BorderColor3 = currentTheme.Border
        window.BorderSizePixel = 2
        window.Parent = container

        local corner = Instance.new("UICorner")
        corner.CornerRadius = UDim.new(0, 8)
        corner.Parent = window

        -- Title bar (drag handle)
        local titleBar = Instance.new("Frame")
        titleBar.Name = "TitleBar"
        titleBar.Size = UDim2.new(1, 0, 0, 30)
        titleBar.Position = UDim2.new(0, 0, 0, 0)
        titleBar.BackgroundColor3 = currentTheme.Secondary
        titleBar.BorderSizePixel = 0
        titleBar.Parent = window

        local topCorner = Instance.new("UICorner")
        topCorner.CornerRadius = UDim.new(0, 8)
        topCorner.Parent = titleBar

        -- Cover bottom corners of title bar
        local titleBarCover = Instance.new("Frame")
        titleBarCover.Name = "Cover"
        titleBarCover.Size = UDim2.new(1, 0, 0, 8)
        titleBarCover.Position = UDim2.new(0, 0, 1, -8)
        titleBarCover.BackgroundColor3 = currentTheme.Secondary
        titleBarCover.BorderSizePixel = 0
        titleBarCover.Parent = titleBar

        local titleLabel = Instance.new("TextLabel")
        titleLabel.Name = "Title"
        titleLabel.Size = UDim2.new(1, -60, 1, 0)
        titleLabel.Position = UDim2.new(0, 10, 0, 0)
        titleLabel.BackgroundTransparency = 1
        titleLabel.Text = title
        titleLabel.TextColor3 = currentTheme.Text
        titleLabel.TextSize = 16
        titleLabel.Font = Enum.Font.GothamBold
        titleLabel.TextXAlignment = Enum.TextXAlignment.Left
        titleLabel.Parent = titleBar

        -- Close button
        local closeBtn = Instance.new("TextButton")
        closeBtn.Name = "Close"
        closeBtn.Size = UDim2.new(0, 30, 0, 30)
        closeBtn.Position = UDim2.new(1, -30, 0, 0)
        closeBtn.BackgroundTransparency = 1
        closeBtn.Text = "×"
        closeBtn.TextColor3 = currentTheme.Error
        closeBtn.TextSize = 20
        closeBtn.Font = Enum.Font.GothamBold
        closeBtn.Parent = titleBar

        -- Content container
        local content = Instance.new("Frame")
        content.Name = "Content"
        content.Size = UDim2.new(1, -4, 1, -34)
        content.Position = UDim2.new(0, 2, 0, 32)
        content.BackgroundTransparency = 1
        content.Parent = window

        -- Dragging logic
        local dragging = false
        local dragStart = nil
        local startPos = nil

        titleBar.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 then
                dragging = true
                dragStart = input.Position
                startPos = window.Position
            end
        end)

        titleBar.InputEnded:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 then
                dragging = false
            end
        end)

        UserInputService.InputChanged:Connect(function(input)
            if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then
                local delta = input.Position - dragStart
                window.Position = startPos + UDim2.new(0, delta.X, 0, delta.Y)
            end
        end)

        -- Close button
        closeBtn.MouseButton1Click:Connect(function()
            window:Destroy()
        end)

        -- Window methods
        local windowObj = {
            instance = window,
            content = content,
            titleBar = titleBar,
            Close = function()
                window:Destroy()
            end,
            SetTitle = function(newTitle)
                titleLabel.Text = newTitle
            end,
            AddElement = function(element)
                element.Parent = content
                return element
            end,
        }

        return windowObj
    end

    ------------- UI Element Builders -------------

    -- Create button
    function GUI.CreateButton(options)
        options = options or {}
        local text = options.Text or "Button"
        local size = options.Size or UDim2.new(1, -10, 0, 30)
        local position = options.Position or UDim2.new(0, 5, 0, 0)
        local callback = options.Callback or function() end

        local button = Instance.new("TextButton")
        button.Name = options.Name or "Button"
        button.Size = size
        button.Position = position
        button.BackgroundColor3 = currentTheme.Accent
        button.BorderColor3 = currentTheme.Border
        button.BorderSizePixel = 1
        button.Text = text
        button.TextColor3 = currentTheme.Text
        button.TextSize = 14
        button.Font = Enum.Font.Gotham
        button.AutoButtonColor = false

        local corner = Instance.new("UICorner")
        corner.CornerRadius = UDim.new(0, 4)
        corner.Parent = button

        -- Hover effect
        button.MouseEnter:Connect(function()
            TweenService:Create(button, TweenInfo.new(0.2), {BackgroundColor3 = currentTheme.Accent + Color3.new(0.1, 0.1, 0.1)}):Play()
        end)

        button.MouseLeave:Connect(function()
            TweenService:Create(button, TweenInfo.new(0.2), {BackgroundColor3 = currentTheme.Accent}):Play()
        end)

        button.MouseButton1Click:Connect(function()
            TweenService:Create(button, TweenInfo.new(0.1), {BackgroundTransparency = 0.5}):Play()
            task.delay(0.1, function()
                button.BackgroundTransparency = 0
            end)
            callback()
        end)

        return button
    end

    -- Create toggle
    function GUI.CreateToggle(options)
        options = options or {}
        local text = options.Text or "Toggle"
        local default = options.Default or false
        local callback = options.Callback or function() end

        local container = Instance.new("Frame")
        container.Name = options.Name or "Toggle"
        container.Size = UDim2.new(1, -10, 0, 25)
        container.Position = UDim2.new(0, 5, 0, 0)
        container.BackgroundTransparency = 1

        local label = Instance.new("TextLabel")
        label.Name = "Label"
        label.Size = UDim2.new(1, -40, 1, 0)
        label.Position = UDim2.new(0, 0, 0, 0)
        label.BackgroundTransparency = 1
        label.Text = text
        label.TextColor3 = currentTheme.Text
        label.TextSize = 14
        label.Font = Enum.Font.Gotham
        label.TextXAlignment = Enum.TextXAlignment.Left
        label.Parent = container

        local toggle = Instance.new("TextButton")
        toggle.Name = "Toggle"
        toggle.Size = UDim2.new(0, 35, 0, 18)
        toggle.Position = UDim2.new(1, -35, 0.5, -9)
        toggle.BackgroundColor3 = default and currentTheme.Success or currentTheme.Secondary
        toggle.BorderSizePixel = 0
        toggle.Text = ""
        toggle.Parent = container

        local toggleCorner = Instance.new("UICorner")
        toggleCorner.CornerRadius = UDim.new(0, 9)
        toggleCorner.Parent = toggle

        local knob = Instance.new("Frame")
        knob.Name = "Knob"
        knob.Size = UDim2.new(0, 14, 0, 14)
        knob.Position = default and UDim2.new(1, -16, 0.5, -7) or UDim2.new(0, 2, 0.5, -7)
        knob.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
        knob.BorderSizePixel = 0
        knob.Parent = toggle

        local knobCorner = Instance.new("UICorner")
        knobCorner.CornerRadius = UDim.new(0, 7)
        knobCorner.Parent = knob

        local state = default

        toggle.MouseButton1Click:Connect(function()
            state = not state

            TweenService:Create(toggle, TweenInfo.new(0.2), {
                BackgroundColor3 = state and currentTheme.Success or currentTheme.Secondary
            }):Play()

            TweenService:Create(knob, TweenInfo.new(0.2), {
                Position = state and UDim2.new(1, -16, 0.5, -7) or UDim2.new(0, 2, 0.5, -7)
            }):Play()

            callback(state)
        end)

        -- Return table with methods
        local toggleObj = {
            instance = container,
            SetState = function(s)
                state = s
                toggle.BackgroundColor3 = s and currentTheme.Success or currentTheme.Secondary
                knob.Position = s and UDim2.new(1, -16, 0.5, -7) or UDim2.new(0, 2, 0.5, -7)
            end,
            GetState = function()
                return state
            end,
        }

        return toggleObj
    end

    -- Create slider
    function GUI.CreateSlider(options)
        options = options or {}
        local text = options.Text or "Slider"
        local min = options.Min or 0
        local max = options.Max or 100
        local default = options.Default or 50
        local callback = options.Callback or function() end

        local container = Instance.new("Frame")
        container.Name = options.Name or "Slider"
        container.Size = UDim2.new(1, -10, 0, 45)
        container.Position = UDim2.new(0, 5, 0, 0)
        container.BackgroundTransparency = 1

        -- Label
        local label = Instance.new("TextLabel")
        label.Name = "Label"
        label.Size = UDim2.new(1, 0, 0, 20)
        label.Position = UDim2.new(0, 0, 0, 0)
        label.BackgroundTransparency = 1
        label.Text = text .. ": " .. tostring(default)
        label.TextColor3 = currentTheme.Text
        label.TextSize = 14
        label.Font = Enum.Font.Gotham
        label.TextXAlignment = Enum.TextXAlignment.Left
        label.Parent = container

        -- Slider background
        local sliderBg = Instance.new("Frame")
        sliderBg.Name = "SliderBg"
        sliderBg.Size = UDim2.new(1, 0, 0, 8)
        sliderBg.Position = UDim2.new(0, 0, 1, -12)
        sliderBg.BackgroundColor3 = currentTheme.Secondary
        sliderBg.BorderSizePixel = 0
        sliderBg.Parent = container

        local bgCorner = Instance.new("UICorner")
        bgCorner.CornerRadius = UDim.new(0, 4)
        bgCorner.Parent = sliderBg

        -- Slider fill
        local fill = Instance.new("Frame")
        fill.Name = "Fill"
        fill.Size = UDim2.new((default - min) / (max - min), 0, 1, 0)
        fill.BackgroundColor3 = currentTheme.Accent
        fill.BorderSizePixel = 0
        fill.Parent = sliderBg

        local fillCorner = Instance.new("UICorner")
        fillCorner.CornerRadius = UDim.new(0, 4)
        fillCorner.Parent = fill

        -- Slider knob
        local knob = Instance.new("Frame")
        knob.Name = "Knob"
        knob.Size = UDim2.new(0, 16, 1, 4)
        knob.Position = UDim2.new((default - min) / (max - min), -8, 0, -2)
        knob.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
        knob.BorderSizePixel = 0
        knob.Parent = sliderBg

        local knobCorner = Instance.new("UICorner")
        knobCorner.CornerRadius = UDim.new(0, 8)
        knobCorner.Parent = knob

        local value = default
        local dragging = false

        local function updateFromInput(input)
            local sliderPos = sliderBg.AbsolutePosition.X
            local sliderSize = sliderBg.AbsoluteSize.X
            local mousePos = input.Position.X
            local percent = math.clamp((mousePos - sliderPos) / sliderSize, 0, 1)
            value = math.floor(min + (percent * (max - min)))

            fill.Size = UDim2.new(percent, 0, 1, 0)
            knob.Position = UDim2.new(percent, -8, 0, -2)
            label.Text = text .. ": " .. tostring(value)

            callback(value)
        end

        sliderBg.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 then
                dragging = true
                updateFromInput(input)
            end
        end)

        sliderBg.InputEnded:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 then
                dragging = false
            end
        end)

        UserInputService.InputChanged:Connect(function(input)
            if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then
                updateFromInput(input)
            end
        end)

        local sliderObj = {
            instance = container,
            SetValue = function(v)
                value = math.clamp(v, min, max)
                local percent = (value - min) / (max - min)
                fill.Size = UDim2.new(percent, 0, 1, 0)
                knob.Position = UDim2.new(percent, -8, 0, -2)
                label.Text = text .. ": " .. tostring(value)
            end,
            GetValue = function()
                return value
            end,
        }

        return sliderObj
    end

    -- Create section (collapsible)
    function GUI.CreateSection(options)
        options = options or {}
        local title = options.Title or "Section"
        local defaultOpen = options.Default ~= false

        local container = Instance.new("Frame")
        container.Name = options.Name or "Section"
        container.Size = UDim2.new(1, -10, 0, 30)
        container.Position = UDim2.new(0, 5, 0, 0)
        container.BackgroundColor3 = currentTheme.Secondary
        container.BorderSizePixel = 0
        container.AutomaticSize = Enum.AutomaticSize.Y

        local containerCorner = Instance.new("UICorner")
        containerCorner.CornerRadius = UDim.new(0, 6)
        containerCorner.Parent = container

        -- Header
        local header = Instance.new("TextButton")
        header.Name = "Header"
        header.Size = UDim2.new(1, 0, 0, 30)
        header.BackgroundColor3 = currentTheme.Secondary
        header.BorderSizePixel = 0
        header.Text = "   " .. title .. (defaultOpen and " ▼" or " ▶")
        header.TextColor3 = currentTheme.Text
        header.TextSize = 14
        header.Font = Enum.Font.GothamBold
        header.TextXAlignment = Enum.TextXAlignment.Left
        header.Parent = container

        local headerCorner = Instance.new("UICorner")
        headerCorner.CornerRadius = UDim.new(0, 6)
        headerCorner.Parent = header

        -- Content container
        local content = Instance.new("Frame")
        content.Name = "Content"
        content.Size = UDim2.new(1, -4, 0, 0)
        content.Position = UDim2.new(0, 2, 0, 30)
        content.BackgroundTransparency = 1
        content.AutomaticSize = Enum.AutomaticSize.Y
        content.Parent = container

        local layout = Instance.new("UIListLayout")
        layout.Padding = UDim.new(0, 5)
        layout.Parent = content

        local isOpen = defaultOpen

        -- Toggle visibility
        local function updateSize()
            if isOpen then
                content.Visible = true
                container.Size = UDim2.new(1, -10, 0, 30 + content.AbsoluteContentSize.Y)
            else
                content.Visible = false
                container.Size = UDim2.new(1, -10, 0, 30)
            end
        end

        header.MouseButton1Click:Connect(function()
            isOpen = not isOpen
            header.Text = "   " .. title .. (isOpen and " ▼" or " ▶")
            updateSize()
        end)

        content:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(updateSize)

        local sectionObj = {
            instance = container,
            content = content,
            AddElement = function(element)
                element.Parent = content
                task.wait()
                updateSize()
            end,
            Open = function()
                isOpen = true
                header.Text = "   " .. title .. " ▼"
                updateSize()
            end,
            Close = function()
                isOpen = false
                header.Text = "   " .. title .. " ▶"
                updateSize()
            end,
            IsOpen = function()
                return isOpen
            end,
        }

        return sectionObj
    end

    ------------- Cleanup -------------

    function GUI.Cleanup()
        for _, gui in ipairs(createdGUIs) do
            if gui and gui.Parent then
                gui:Destroy()
            end
        end
        createdGUIs = {}
        notificationList = {}
    end

    return GUI
end
