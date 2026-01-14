------------- Game Load -------------

if not game:IsLoaded() then
    game.Loaded:Wait();
end;

-- Anti-reexecute checks - Customize these variables for your script
if loaded then
    return warn("[ScriptLoader] : Script already loaded. Close and re-execute.");
elseif loaded2 then
    return warn("[ScriptLoader] : This script can't be re-execute.");
end;

-- External loader checks - Remove if not needed
if LSecureLoad and LSecureUI and Functions then
    return LSecureLoad();
elseif InKey then
    return InKey();
end;

if ReplicatedFirst_lc and API_Only then
    return warn("[ScriptLoader] : Loaded via API only mode");
end;
