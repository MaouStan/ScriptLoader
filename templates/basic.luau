--!nolint
--[[
    SCRIPT TEMPLATE
    ===============

    Based on ScriptLoader from Utils/SSL-VulnX-main/APIs/M.lua

    This template provides:
    - Game load checks and anti-reexecution
    - Super global (GG) environment
    - Service aliasing (W, P, C, R, H, L)
    - Device detection (Mobile/PC/Console)
    - Function cloning for security
    - Player/Character references

    USAGE:
    1. Copy this entire file
    2. Rename to your script name
    3. Modify LoaderSettings below
    4. Add your game logic at "YOUR CODE HERE"
]]

------------- CREDITS -------------

--[[
     _      ___         ____  ______
    | | /| / (_)__  ___/ / / / /  _/
    | |/ |/ / / _ \/ _  / /_/ // /
    |__/|__/_/_//_/\_,_/\____/___/

    v1.6.62  |  WindUI Library
    Author: Footagesus

    ScriptLoader Template
    v1.0  |  2026-01-01
    Based on: SSL-VulnX M.lua
]]

------------- CONFIG -------------

-- Customize these settings for your script
LoaderSettings = {
	ExecutedByUser = true,
	BadNetwork = false, -- Remove assets for slow connections
	AllowCache = true, -- Cache files locally
	AllowKickWithError = false, -- Kick on error instead of log

	-- Your feature toggles
	AllowPlayerTab = true,
	AllowAI = false,
	AllowAddOn = true,

	-- Script name
	ScriptName = "MyScript",
	ScriptVersion = "1.0.0",
}

-- Anti-reexecute flags
loaded = false
loaded2 = false

------------- Game Load -------------

if not game:IsLoaded() then
	game.Loaded:Wait()
end

if loaded then
	return warn("[" .. LoaderSettings.ScriptName .. "] Already loaded!")
end
loaded = true

------------- Super Global (GG) -------------

GG = (getgenv and getgenv()) or _G or shared
if not GG then
	return game:GetService("Players").LocalPlayer:Kick("GG not found.")
end

-- File system check
if not isfolder or not isfile or not makefolder or not writefile or not readfile then
	warn("[" .. LoaderSettings.ScriptName .. "] Warning: No file system support")
end

GG.GG = GG
GG.GameId = game.GameId
GG.PlaceId = game.PlaceId
GG.LoaderSettings = LoaderSettings

------------- OBF Fixer -------------

GG.LPH_NO_VIRTUALIZE = function(...)
	return ...
end
GG.IB_NO_VIRTUALIZE = function(...)
	return ...
end

------------- Services Setup -------------

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CoreGui = game:GetService("CoreGui")
local HttpService = game:GetService("HttpService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local TeleportService = game:GetService("TeleportService")

-- Service aliases (short names)
GG.P = Players
GG.H = RunService
GG.W = Workspace
GG.L = Lighting
GG.R = ReplicatedStorage
GG.C = CoreGui
GG.HttpService = HttpService
GG.TweenService = TweenService
GG.UserInputService = UserInputService
GG.TeleportService = TeleportService

------------- Player References -------------

local LocalPlayer = Players.LocalPlayer
GG.selff = LocalPlayer
GG.PlayerGui = LocalPlayer:WaitForChild("PlayerGui")
GG.PlayerScripts = LocalPlayer:WaitForChild("PlayerScripts")

local function getCharacter()
	return LocalPlayer.Character
end

local function getHumanoidRootPart()
	local char = getCharacter()
	return char and char:FindFirstChild("HumanoidRootPart")
end

GG.selc = getCharacter()
GG.HumRSelf = getHumanoidRootPart()
GG.Backpack = LocalPlayer:WaitForChild("Backpack")
GG.Cam = Workspace.CurrentCamera

------------- Device Detection -------------

if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then
	GG.Device = "Mobile"
elseif UserInputService.KeyboardEnabled and UserInputService.MouseEnabled then
	GG.Device = "PC"
elseif UserInputService.GamepadEnabled then
	GG.Device = "Console"
else
	GG.Device = "Unknown"
end

------------- Utility Functions -------------

-- Safe execute with retry
GG.SafeExecute = function(source: string, retries: number?): any
	for i = 1, (retries or 3) do
		local success, result = pcall(function()
			return loadstring(source)()
		end)
		if success then
			return result
		end
		warn("[" .. LoaderSettings.ScriptName .. "] Execute attempt " .. i .. " failed: " .. tostring(result))
		task.wait()
	end
end

-- Clone function if available
local clonefunction = clonefunction or function(...)
	return ...
end
local getinfo = getinfo or debug.getinfo

------------- Common Functions -------------

GG.CommonF = {}

-- Get nearest player
function GG.CommonF.GetNearestPlayer(distance: number?): (Player?, number?)
	local nearest, dist = nil, math.huge
	local maxDist = distance or 100

	for _, player in pairs(Players:GetPlayers()) do
		if player ~= LocalPlayer and player.Character then
			local hrp = player.Character:FindFirstChild("HumanoidRootPart")
			local myHrp = getHumanoidRootPart()
			if hrp and myHrp then
				local d = (hrp.Position - myHrp.Position).Magnitude
				if d < dist and d < maxDist then
					dist = d
					nearest = player
				end
			end
		end
	end

	return nearest, dist
end

-- Teleport function
function GG.CommonF.Teleport(cframe: CFrame)
	local hrp = getHumanoidRootPart()
	if hrp then
		hrp.CFrame = cframe
	end
end

-- Notification helper
function GG.CommonF.Notify(title: string, message: string, duration: number?)
	-- Use StarterGui if available, otherwise use warn
	pcall(function()
		local StarterGui = game:GetService("StarterGui")
		StarterGui:SetCore("ChatMakeSystemMessage", {
			["Text"] = "[" .. title .. "] " .. message,
			["Color"] = Color3.fromRGB(255, 255, 0),
			["Font"] = Enum.Font.GothamBold,
		})
	end)
	warn("[" .. title .. "] " .. message)
end

------------- YOUR CODE HERE -------------

-- Example: Print loaded message
GG.CommonF.Notify(
	LoaderSettings.ScriptName,
	"Loaded on " .. GG.Device .. "! Version " .. LoaderSettings.ScriptVersion,
	5
)

-- Example: Your main script logic
local function main()
	-- Add your script logic here
	while task.wait(1) do
		-- Your loop code here
	end
end

-- Uncomment to run main function
-- spawn(main);

------------- END OF TEMPLATE -------------

warn("[" .. LoaderSettings.ScriptName .. "] Template loaded successfully!")
warn("[" .. LoaderSettings.ScriptName .. "] Device: " .. GG.Device)
warn("[" .. LoaderSettings.ScriptName .. "] GameID: " .. tostring(GG.GameId))
warn("[" .. LoaderSettings.ScriptName .. "] PlaceID: " .. tostring(GG.PlaceId))
