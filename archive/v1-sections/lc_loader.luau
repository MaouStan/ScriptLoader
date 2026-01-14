------------- LC Loader -------------

-- Load environments with retry logic
for i = 1, 3 do
    local GlobalOneRunCall, GlobalOneRunError = pcall(function()
        -- Load SecureEnv functions into GG
        table.foreach(GG.SecureEnv, GG.ScriptCache.userIdentify.secureEnv);
        table.foreach(GG.SecureEnvS, GG.ScriptCache.userIdentify.secureEnvS);

        -- Runtime environment (game methods)
        GG.SecureEnvR = {
            -- HTTP
            HttpGet = game.HttpGet;
            EnCodeJ = HttpService.JSONEncode;
            DeCodeJ = HttpService.JSONDecode;
            GenerateGUID = HttpService.GenerateGUID;

            -- Analytics
            GetClientId = RbxAnalyticsService.GetClientId;

            -- Workspace methods
            GetPivot = W.GetPivot;
            PivotTo = W.PivotTo;
            FindPartsInRegion3WithIgnoreList = W.FindPartsInRegion3WithIgnoreList;

            -- Instance methods
            IsA = game.IsA;
            Clone = game.Clone;
            GetFullName = game.GetFullName;
            IsDescendantOf = game.IsDescendantOf;
            PropChangeSignal = game.GetPropertyChangedSignal;
            AttChangeSignal = game.GetAttributeChangedSignal;

            -- Player methods
            GetPlayerFromCharacter = P.GetPlayerFromCharacter;
            GetNetworkPing = P.LocalPlayer.GetNetworkPing;
            GetPlayers = P.GetPlayers;

            -- TweenService
            TwCreate = TweenService.Create;

            -- Attributes
            GetAttribute = game.GetAttribute;
            SetAttribute = game.SetAttribute;

            -- Hierarchy
            WaitForChild = game.WaitForChild;
            FindFirstChild = game.FindFirstChild;
            FindFirstChildOfClass = game.FindFirstChildOfClass;
            FindFirstChildWhichIsA = game.FindFirstChildWhichIsA;
            FindFirstAncestor = game.FindFirstAncestor;
            FindFirstAncestorOfClass = game.FindFirstAncestorOfClass;
            FindFirstAncestorWhichIsA = game.FindFirstAncestorWhichIsA;

            GetChildren = game.GetChildren;
            GetDescendants = game.GetDescendants;

            -- Instance lifecycle
            Destroy = game.Destroy;
            Kick = P.LocalPlayer.Kick;

            -- Time
            GetServerTimeNow = W.GetServerTimeNow;
        };

        -- Load runtime methods into GG
        table.foreach(GG.SecureEnvR, GG.ScriptCache.userIdentify.secureEnv);

        -- Player references
        GG.selff = P.LocalPlayer;
        GG.Cam = W.CurrentCamera;
        GG.cmdm = selff:GetMouse();
        GG.PSG = WaitForChild(selff, "PlayerGui", 999);
        GG.PlayerScripts = WaitForChild(selff, "PlayerScripts", 999);

        GG.selc = selff.Character;
        GG.Backpack = WaitForChild(selff, "Backpack");

        GG.RNG = Random.new();

        GG.HumRSelf = selc and FindFirstChild(selc, "HumanoidRootPart");
    end);

    if GlobalOneRunCall then
        GG.ScriptCache.userIdentify.is_loaded_lc = true;
        break;
    else
        if i >= 3 then
            local errorMsg = "Please report this bug to discord server and provide your executor. : " .. tostring(GlobalOneRunError);
            return LoaderSettings.AllowKickWithError and warn(errorMsg) or game:GetService("Players").LocalPlayer:Kick(errorMsg);
        end;
    end;
end;

-- Closure wrappers
GG.newcclosure = newcclosure or function(...)
    return ...;
end;
GG.newlclosure = newlclosure or function(...)
    return ...;
end;

-- Device detection
if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then
    ScriptCache.userIdentify.device = "Mobile";
elseif UserInputService.KeyboardEnabled and UserInputService.MouseEnabled then
    ScriptCache.userIdentify.device = "PC";
elseif UserInputService.GamepadEnabled then
    ScriptCache.userIdentify.device = "Console";
else
    ScriptCache.userIdentify.device = "Unknown";
end;

-- Uncapped function detection
ScriptCache.userIdentify.unc_infos = {
    fireproximityprompt = (fireproximityprompt and getinfo(fireproximityprompt).what) or false;
    firetouchinterest = (firetouchinterest and getinfo(firetouchinterest).what) or false;
    isnetworkowner = (isnetworkowner and getinfo(isnetworkowner).what) or false;
    require = (require and getinfo(require).what) or false;
    request = (Request and getinfo(Request).what) or false;
    getgc = (getgc and getinfo(getgc).what) or false;
};

-- Load source with retry
GG.loadsource = function(source:string):any
    for attempt = 1, 3 do
        local suc, res = pcal(function()
            return loadstring(source)();
        end);
        if suc then
            return res;
        else
            warn(strformat("[ScriptLoader] : Attempt %d : %s", attempt, tos(res)));
            twait();
        end;
    end;
end;

------------- Common Utilities (CommonF) -------------

-- Distance calculator
GG.dist = function(position: Vector3): number
    return GG.selff:DistanceFromCharacter(position);
end;

-- Serialize table to string (for array-like tables)
GG.tableToString = function(tbl: {[any]: any}, name: string?): string
    name = name or "tbl";
    local function serialize(t: {[any]: any}, indent: number?): string
        indent = indent or 0;
        local str = "{ ";
        for k, v in ipir(t) do
            local key: string = nil;
            if type(k) == "string" then
                key = strformat("[%q]", k);
            else
                key = "[" .. tos(k) .. "]";
            end;

            local value: string;
            if type(v) == "table" then
                value = serialize(v, indent + 2);
            elseif type(v) == "string" then
                value = strformat("%q", v);
            else
                value = tos(v);
            end;
            str = str .. key .. " = " .. value .. ", ";
        end;
        str = str .. "}";
        return str;
    end;

    return name .. " = " .. serialize(tbl) .. ";";
end;

-- Serialize configs table to string (for all key types)
GG.configsToString = function(configs: {[any]: any}): string
    local function serialize(tbl: {[any]: any}, indent: string?): string
        indent = indent or "";
        local result = "{\n";
        for k, v in pir(tbl) do
            local key = (typeof(k) == "string") and strformat("[%q]", k) or "[" .. tos(k) .. "]";
            if typeof(v) == "table" then
                result ..= indent .. "    " .. key .. " = " .. serialize(v, indent .. "    ") .. ";\n";
            elseif typeof(v) == "string" then
                result ..= indent .. "    " .. key .. " = " .. strformat("%q", v) .. ";\n";
            else
                result ..= indent .. "    " .. key .. " = " .. tos(v) .. ";\n";
            end;
        end;
        result ..= indent .. "}";
        return result;
    end;
    local exported = "getgenv().Configs = " .. serialize(configs);
    return exported;
end;

-- AssetStorage for dynamic module loading (exclude: AI, Key, Wind)
GG.AssetStorage = {};

-- Common Functions module
if not CommonF then
    CommonF = {};
    GG.CommonF = CommonF;

    -- Convert table to index-based array
    function CommonF:TableToIndex(indexTable: {[any]: any}): {[any]: any}
        if not indexTable then return {}; end;
        local newTbl: {[any]: any} = {};
        for i, v in pir(indexTable) do
            tablein(newTbl, i);
        end;
        return newTbl;
    end

    -- Check if two tables have equal length
    function CommonF:tEqual(a: {[any]: any}, b: {[any]: any}): boolean
        local ca, cb = 0, 0;
        tEach(a, function() ca += 1 end);
        tEach(b, function() cb += 1 end);
        return ca == cb;
    end

    -- Convert color to nearest primary color
    function CommonF:ColortoPrimary(color: Color3): Color3
        local r, g, b = color.R, color.G, color.B;
        if r >= g and r >= b then
            return fromRGB(255, 0, 0);
        elseif g >= r and g >= b then
            return fromRGB(0, 255, 0);
        else
            return fromRGB(0, 0, 255);
        end;
    end

    -- Simulate key press
    function CommonF:SKey(key: Enum.KeyCode): nil
        return GG.VirtualInputManager:SendKeyEvent(true, key, false, game);
    end

    -- Simulate key release
    function CommonF:OffKey(key: Enum.KeyCode): nil
        return GG.VirtualInputManager:SendKeyEvent(false, key, false, game);
    end

    -- Simulate key press with duration
    function CommonF:CallKey(key: Enum.KeyCode, c: number?): nil
        return self:SKey(key), twait(c or 0), self:OffKey(key);
    end

    -- Get list of player names
    function CommonF:RefreshPlayer(): {string}
        local tbl: {string} = {};
        for _, v in pir(GG.P:GetPlayers()) do
            tablein(tbl, v.Name);
        end;
        return tbl;
    end

    -- Find nearest player
    function CommonF:GetNearestPlayer(maxDist: number?): (Player?, number?)
        local nearest, dista = nil, mhuge;
        local maxDistance = maxDist or 100;
        for _, p in pir(GG.P:GetPlayers()) do
            if p ~= GG.selff and p.Character and GG.FindFirstChild(p.Character, "HumanoidRootPart") then
                local d = GG.dist(p.Character.HumanoidRootPart.Position);
                if d < dista and d < maxDistance then
                    dista = d;
                    nearest = p;
                end;
            end;
        end;
        return nearest, dista;
    end

    -- Check if two parts are within distance
    function CommonF:isPartNearPart(part1: BasePart, part2: BasePart, distance: number): boolean
        if part1 and GG.IsA(part1, "BasePart") and part2 and GG.IsA(part2, "BasePart") then
            local partDistance = (part1.Position - part2.Position).Magnitude;
            return partDistance <= distance;
        else
            return false;
        end;
    end

    -- Get current time of day (Day/Night)
    function CommonF:GetTime(): string
        local currentTime: number = GG.L.ClockTime;
        if currentTime >= 6 and currentTime < 18 then
            return "Day";
        else
            return "Night";
        end;
    end

    -- Get current date/time string (GMT+7)
    function CommonF:ReadDate(): string
        return odate("%Y-%m-%d %H:%M:%S", otime()) .. " +07:00";
    end

    -- Set lighting technology
    function CommonF:LTech(tech: string): nil
        GG.L.Technology = Enum.Technology[tech];
    end

    -- Equip tool to humanoid
    function CommonF:HumanoidEquip(Tool: Tool): nil
        if not Tool or not GG.selc or not Tool.Parent or not Tool.Parent.Parent then return; end;
        local Humanoid: Humanoid = GG.FindFirstChildOfClass(GG.selc, "Humanoid");
        return Humanoid and Humanoid:EquipTool(Tool);
    end

    -- Teleport player
    function CommonF:Tp(cf: CFrame, t: number?): nil
        if not GG.HumRSelf or not cf then return; end;
        GG.HumRSelf.CFrame = cf;
        return true, twait(t);
    end

    -- Anchor/Unanchor HumanoidRootPart
    function CommonF:Anchored(bool: boolean): nil
        if not GG.HumRSelf then return; end;
        GG.HumRSelf.Anchored = bool;
    end

    -- Create/Get float part for anti-fall
    function CommonF:MakeFloatPart(): BasePart
        local selcRootX = GG.FindFirstChild(GG.W, "selcRootX");
        local UFPart: BasePart;
        if not selcRootX then
            UFPart = GG.Instancen("Part");
            UFPart.Size = Vec3(2, 0.2, 1.5);
            UFPart.Material = Enum.Material.Grass;
            UFPart.Anchored = true;
            UFPart.Transparency = 1;
            UFPart.Parent = GG.W;
            UFPart.Name = "selcRootX";
        else
            UFPart = selcRootX;
        end;
        return UFPart;
    end

    -- Update client state (Float, Noclip, WalkSpeed, JumpPower)
    function CommonF:UpdateClientState(which: string): (...any) -> ...any
        if which == "Float" then
            local FloatYeilding_Var = CF(0, -10000, 0);
            local FloatYeilding_Var_Use = CF(0, -3.1, 0);
            return function(ForceFloat: boolean | string, HumRSelf: BasePart, configValue: boolean?): any
                if not HumRSelf then return; end;
                local UFPart = CommonF:MakeFloatPart();
                if not UFPart then return; end;

                if configValue or ForceFloat then
                    if not ForceFloat then
                        UFPart.CFrame = FloatYeilding_Var;
                    elseif ForceFloat == "None" then
                        if configValue then
                            UFPart.CFrame = HumRSelf.CFrame * FloatYeilding_Var_Use;
                        else
                            UFPart.CFrame = HumRSelf.CFrame * FloatYeilding_Var;
                        end;
                    elseif ForceFloat == true then
                        UFPart.CFrame = HumRSelf.CFrame * FloatYeilding_Var_Use;
                    end;
                else
                    UFPart.CFrame = FloatYeilding_Var;
                end;
                return;
            end;
        elseif which == "Noclip" then
            return function(enable: boolean): nil
                if enable then
                    for _, child in pir(GG.selc and GG.GetDescendants(GG.selc) or {}) do
                        if GG.IsA(child, "BasePart") and child.Name ~= "bobber" then
                            child.CanCollide = false;
                        end;
                    end;
                end;
                return;
            end;
        end;

        if which == "WalkSpeed" then
            return function(speed: number, enable: boolean): nil
                if not enable or not GG.selc or not GG.FindFirstChildOfClass(GG.selc, "Humanoid") then return; end;
                GG.selc.Humanoid.WalkSpeed = speed;
            end;
        elseif which == "JumpPower" then
            return function(power: number, enable: boolean): nil
                if not enable or not GG.selc or not GG.FindFirstChildOfClass(GG.selc, "Humanoid") then return; end;
                GG.selc.Humanoid.JumpPower = power;
                GG.selc.Humanoid.UseJumpPower = true;
            end;
        end;

        if which == "WalkSpeedC" then
            return function(speed: number, enable: boolean, ConfigWalkSpeed: number?): nil
                if enable then
                    if not GG.WalkSpeedConnector then
                        GG.SecureSelcSaved = GG.FindFirstChild(GG.selc, "Humanoid");

                        if GG.SecureSelcSaved and GG.SecureSelcSaved.Parent then
                            GG.WalkSpeedConnector = GG.SecureSelcSaved:GetPropertyChangedSignal("WalkSpeed"):Connect(function()
                                GG.SecureSelcSaved.WalkSpeed = ConfigWalkSpeed or speed;
                            end);
                            GG.SecureSelcSaved.WalkSpeed = speed;
                        end;
                    else
                        if GG.SecureSelcSaved and GG.SecureSelcSaved.Parent then
                            GG.SecureSelcSaved.WalkSpeed = speed;
                        end;
                        if GG.SecureSelcSaved ~= GG.FindFirstChild(GG.selc, "Humanoid") then
                            if GG.WalkSpeedConnector then
                                GG.WalkSpeedConnector:Disconnect();
                                GG.WalkSpeedConnector = nil;
                            end;
                        end;
                    end;
                else
                    if GG.WalkSpeedConnector then
                        GG.WalkSpeedConnector:Disconnect();
                        GG.WalkSpeedConnector = nil;
                        if GG.SecureSelcSaved then
                            GG.SecureSelcSaved.WalkSpeed = 16;
                        end;
                    end;
                end;
            end;
        end;
    end

    -- Find proximity prompt in table matching condition
    function CommonF:findPrompt(tbl: {}, condition: (ProximityPrompt) -> boolean): ProximityPrompt?
        for _, v in pir(tbl) do
            if GG.IsA(v, "ProximityPrompt") and condition(v) then
                return v;
            end;
        end;
    end

    -- Rejoin same server
    function CommonF:Rejoin(): nil
        return GG.TeleportService:TeleportToPlaceInstance(GG.PlaceId, game.JobId, GG.selff);
    end
end;
