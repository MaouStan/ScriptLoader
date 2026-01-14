--!nolint
--[[
    Fluent UI + ScriptLoader Integration Example
    ===============================================

    This example shows how to use Fluent UI library with ScriptLoader template.

    Requirements:
    - Fluent: https://github.com/dawid-scripts/Fluent
    - ScriptLoader: Utils/ScriptLoader/init.luau

    Usage:
    1. Load this script in your executor
    2. UI will appear with tabs and controls
    3. Customize the elements below for your needs
]]

------------- CONFIG -------------

LoaderSettings = {
    ExecutedByUser = true;
    ScriptName = "FluentExample";
    ScriptVersion = "1.0.0";
    BadNetwork = false;
    AllowCache = true;
};

------------- ScriptLoader Setup -------------

-- Option 1: Load from local file (for development)
local ScriptLoader = loadstring(readfile("Utils/ScriptLoader/init.luau"))();

-- Option 2: Load from HTTP (for production)
-- local ScriptLoader = loadstring(game:HttpGet("YOUR_URL/ScriptLoader/init.luau"))();

-- Get GG environment
local GG = ScriptLoader or GG;

------------- Load Fluent UI -------------

local Fluent = loadstring(game:HttpGet("https://github.com/dawid-scripts/Fluent/releases/latest/download/main.lua"))();

------------- Create Window -------------

local Window = Fluent:CreateWindow({
    Title = LoaderSettings.ScriptName,
    SubTitle = "v" .. LoaderSettings.ScriptVersion,
    Size = UDim2.fromOffset(580, 460),
    Theme = "Dark",
    Acrylic = true,
    MinimizeKey = Enum.KeyCode.F6
});

------------- Create Tabs -------------

local Tabs = {
    Main = Window:AddTab({ Title = "Main", Icon = "home" }),
    Player = Window:AddTab({ Title = "Player", Icon = "user" }),
    Visual = Window:AddTab({ Title = "Visual", Icon = "eye" }),
    Settings = Window:AddTab({ Title = "Settings", Icon = "settings" })
};

------------- State Management -------------

-- Script state
local State = {
    AutoFarm = false;
    WalkSpeed = 16;
    JumpPower = 50;
    ESPEnabled = false;
    InfiniteJump = false;
    SelectedTheme = "Dark";
};

------------- MAIN TAB -------------

-- Auto Farm Toggle
Tabs.Main:AddToggle("AutoFarm", {
    Title = "Auto Farm",
    Description = "Automatically farm resources",
    Default = false,
    Callback = function(Value)
        State.AutoFarm = Value;
        GG.CommonF.Notify("Auto Farm", Value and "Enabled" or "Disabled", 2);
    end
}):OnChanged(function()
    -- Additional logic when value changes externally
end);

-- Walk Speed Slider
Tabs.Main:AddSlider("WalkSpeed", {
    Title = "Walk Speed",
    Description = "Adjust your movement speed",
    Min = 16,
    Max = 200,
    Default = 16,
    Rounding = 0,
    Callback = function(Value)
        State.WalkSpeed = Value;
        if GG.selc and GG.selc:FindFirstChild("Humanoid") then
            GG.selc.Humanoid.WalkSpeed = Value;
        end
    end
});

-- Jump Power Slider
Tabs.Main:AddSlider("JumpPower", {
    Title = "Jump Power",
    Description = "Adjust your jump height",
    Min = 50,
    Max = 300,
    Default = 50,
    Rounding = 0,
    Callback = function(Value)
        State.JumpPower = Value;
        if GG.selc and GG.selc:FindFirstChild("Humanoid") then
            GG.selc.Humanoid.JumpPower = Value;
            GG.selc.Humanoid.UseJumpPower = true;
        end
    end
});

-- Farm Mode Dropdown
Tabs.Main:AddDropdown("FarmMode", {
    Title = "Farm Mode",
    Description = "Select farming strategy",
    Values = {"Nearest", "Farthest", "Strongest", "Weakest", "Random"},
    Multi = false,
    Default = "Nearest",
    Callback = function(Value)
        print("[FluentExample] Farm mode:", Value);
    end
});

-- Section
Tabs.Main:AddSection({ Title = "Actions" });

-- Execute Button
Tabs.Main:AddButton({
    Title = "Teleport to Spawn",
    Description = "Return to spawn point",
    Callback = function()
        if GG.HumRSelf then
            GG.HumRSelf.CFrame = CFrame.new(0, 50, 0);
            GG.CommonF.Notify("Teleport", "Returned to spawn", 2);
        end
    end
});

------------- PLAYER TAB -------------

-- Player Selection (Dynamic)
local function UpdatePlayerList()
    local Players = GG.P:GetPlayers();
    local PlayerNames = {};
    for _, Player in ipairs(Players) do
        if Player ~= GG.selff then
            table.insert(PlayerNames, Player.Name);
        end;
    end;

    -- This would need to be cached to avoid recreating
    Tabs.Player:AddDropdown("TeleportToPlayer", {
        Title = "Teleport to Player",
        Values = PlayerNames,
        Callback = function(Name)
            local Target = GG.P:FindFirstChild(Name);
            if Target and Target.Character then
                local HRP = Target.Character:FindFirstChild("HumanoidRootPart");
                if HRP and GG.HumRSelf then
                    GG.HumRSelf.CFrame = HRP.CFrame;
                    GG.CommonF.Notify("Teleport", "Teleported to " .. Name, 2);
                end;
            end;
        end;
    });
end;

-- Initial player list
UpdatePlayerList();

-- Infinite Jump Toggle
Tabs.Player:AddToggle("InfiniteJump", {
    Title = "Infinite Jump",
    Description = "Jump mid-air infinitely",
    Default = false,
    Callback = function(Value)
        State.InfiniteJump = Value;
        if Value then
            -- Connect to input for infinite jump
            GG.InfiniteJumpConnection = GG.UserInputService.JumpRequest:Connect(function()
                if GG.selc and GG.selc:FindFirstChildOfClass("Humanoid") then
                    GG.selc.Humanoid:ChangeState("Jumping");
                end;
            end);
        else
            if GG.InfiniteJumpConnection then
                GG.InfiniteJumpConnection:Disconnect();
                GG.InfiniteJumpConnection = nil;
            end;
        end;
    end;
});

-- Keybind for Toggle
Tabs.Player:AddKeybind("ToggleKey", {
    Title = "Toggle UI Key",
    Description = "Press this key to show/hide the UI",
    Default = Enum.KeyCode.F6,
    Callback = function(Key)
        Window:Minimize();
    end;
});

------------- VISUAL TAB -------------

-- ESP Toggle
Tabs.Visual:AddToggle("ESP", {
    Title = "ESP",
    Description = "Show player highlights",
    Default = false,
    Callback = function(Value)
        State.ESPEnabled = Value;
        GG.CommonF.Notify("ESP", Value and "Enabled" or "Disabled", 2);
        -- ESP logic would go here
    end;
});

-- ESP Color
Tabs.Visual:AddColorPicker("ESPColor", {
    Title = "ESP Color",
    Description = "Choose highlight color",
    Default = Color3.fromRGB(255, 0, 0),
    Callback = function(Color)
        GG.ESPColor = Color;
        print("[FluentExample] ESP Color:", Color);
    end;
});

-- Night Mode
Tabs.Visual:AddToggle("NightMode", {
    Title = "Night Mode",
    Description = "Makes the world darker",
    Default = false,
    Callback = function(Value)
        if Value then
            GG.L.ClockTime = 0;
        else
            GG.L.ClockTime = 12;
        end;
    end;
});

------------- SETTINGS TAB -------------

-- Theme Selection
Tabs.Settings:AddDropdown("Theme", {
    Title = "UI Theme",
    Description = "Change the appearance",
    Values = {"Dark", "Darker", "Light", "Aqua", "Amethyst", "Rose"},
    Default = "Dark",
    Callback = function(Value)
        State.SelectedTheme = Value;
        Fluent:SetTheme(Value);
    end;
});

-- Acrylic Effect
Tabs.Settings:AddToggle("Acrylic", {
    Title = "Acrylic Blur",
    Description = "Enable blur background effect",
    Default = true,
    Callback = function(Value)
        Fluent:ToggleAc(Value);
    end;
});

-- Transparency
Tabs.Settings:AddToggle("Transparency", {
    Title = "Window Transparency",
    Description = "Make window semi-transparent",
    Default = false,
    Callback = function(Value)
        Fluent:ToggleTransparency(Value);
    end;
});

Tabs.Settings:AddSection({ Title = "Debug" });

-- Device Info
Tabs.Settings:AddParagraph({
    Title = "Device Information",
    Content = "Device: " .. GG.Device .. "\nExecutor: " .. GG.ExecName .. "\nGame ID: " .. tostring(GG.GameId)
});

-- Info Button
Tabs.Settings:AddButton({
    Title = "About Script",
    Callback = function()
        Window:Dialog({
            Title = "About",
            Content = LoaderSettings.ScriptName .. " v" .. LoaderSettings.ScriptVersion .. "\n\nMade with Fluent UI + ScriptLoader",
            Buttons = {
                {
                    Title = "Close",
                    Callback = function() end;
                }
            }
        });
    end;
});

------------- NOTIFICATIONS -------------

Fluent:Notify({
    Title = "Loaded!",
    Content = LoaderSettings.ScriptName .. " loaded on " .. GG.Device,
    Duration = 5
});

------------- CLEANUP -------------

-- Auto-cleanup when game closes
GG.P.LocalPlayer.AncestryChanged:Connect(function()
    if not GG.P.LocalPlayer.Parent then
        -- Player left, cleanup
    end;
end);

------------- DONE -------------

print("[" .. LoaderSettings.ScriptName .. "] Fluent UI + ScriptLoader loaded successfully!");
