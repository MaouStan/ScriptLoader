------------- Super Global ----------

-- Create global environment (GG)
GG = (getgenv and getgenv()) or _G or shared or false;

if not GG then
    return game:GetService("Players").LocalPlayer:Kick("GG not found. Please report this bug.");
end;

-- Check file system support
if not isfolder or not isfile or not makefolder or not writefile or not readfile then
    return game:GetService("Players").LocalPlayer:Kick("Your executor doesn't support file system.");
end;

GG.GG = GG;

-- Loader Settings - Customize these for your script
GG.LoaderSettings = (LoaderSettings and LoaderSettings.ExecutedByUser and LoaderSettings) or {
    BadNetwork = false;        -- Remove assets like logo for slower connections
    AllowCache = true;         -- Cache script files & assets
    AllowKickWithError = false;-- Kick on error instead of console log

    -- Feature toggles - Customize based on your script's features
    AllowPlayerTab = true;
    AllowAI = true;
    AllowAddOn = true;

    -- Private user commands
    AllowVULX_pvCMD = true;

    -- Server customization
    AllowServer_Customization = false;
};

-- Game-specific settings (example for The Mimic)
LoaderSettings.TheMimicLoader = LoaderSettings.TheMimicLoader or {
    Load_Sections = true;         -- Load all teleport locations
    Load_WithPlaceID_Checks = false;-- Check for chapter 1/2
};

-- Store game IDs
GG.GameId = game.GameId;
GG.PlaceId = game.PlaceId;
