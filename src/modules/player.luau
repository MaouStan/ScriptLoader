--!nolint
--[[
    ScriptLoader v2 - Player Module
    ==============================
    Player utilities for finding and interacting with players.

    Usage:
        GG.Preload.Load("Player")
        local nearest, dist = GG.Player.GetNearestPlayer(100)
        local allPlayers = GG.Player.GetAll()
        local targetChar = GG.Player.GetCharacter("PlayerName")
]]

return {
    name = "Player",
    version = "1.0.0",
    dependencies = {},

    init = function(GG)
        local Player = {}

        ------------- Get Players -------------

        --- Get all players
        function Player.GetAll(): {Player}
            return GG.P:GetPlayers()
        end

        --- Get player by name
        function Player.GetByName(name: string): Player?
            for _, player in GG.P:GetPlayers() do
                if player.Name == name or player.DisplayName:lower():find(name:lower()) then
                    return player
                end
            end
            return nil
        end

        --- Get player list (names only)
        function Player.GetPlayerNames(): {string}
            local list = {}
            for _, player in GG.P:GetPlayers() do
                table.insert(list, player.Name)
            end
            return list
        end

        ------------- Distance Utilities -------------

        --- Get distance to player
        function Player.DistanceTo(player: Player): number
            if not player.Character then
                return math.huge
            end
            local hrp = player.Character:FindFirstChild("HumanoidRootPart")
            if not hrp or not GG.HumRSelf then
                return math.huge
            end
            return (hrp.Position - GG.HumRSelf.Position).Magnitude
        end

        --- Get nearest player within max distance
        function Player.GetNearestPlayer(maxDist: number?): (Player?, number?)
            maxDist = maxDist or 100
            local nearest, dista = nil, math.huge

            for _, player in GG.P:GetPlayers() do
                if player ~= GG.selff then
                    local char = player.Character
                    if char then
                        local hrp = char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("RootPart")
                        if hrp and GG.HumRSelf then
                            local d = (hrp.Position - GG.HumRSelf.Position).Magnitude
                            if d < dista and d < maxDist then
                                dista = d
                                nearest = player
                            end
                        end
                    end
                end
            end

            return nearest, dista
        end

        --- Get all players within distance
        function Player.GetPlayersInRange(distance: number): {Player}
            local result = {}
            if not GG.HumRSelf then
                return result
            end

            for _, player in GG.P:GetPlayers() do
                if player ~= GG.selff and player.Character then
                    local hrp = player.Character:FindFirstChild("HumanoidRootPart")
                    if hrp then
                        local d = (hrp.Position - GG.HumRSelf.Position).Magnitude
                        if d <= distance then
                            table.insert(result, player)
                        end
                    end
                end
            end

            return result
        end

        --- Sort players by distance (nearest first)
        function Player.SortByDistance(): {Player}
            local players = {}

            for _, p in GG.P:GetPlayers() do
                if p ~= GG.selff then
                    table.insert(players, {
                        player = p,
                        distance = Player.DistanceTo(p)
                    })
                end
            end

            table.sort(players, function(a, b)
                return a.distance < b.distance
            end)

            local result = {}
            for _, item in players do
                table.insert(result, item.player)
            end

            return result
        end

        ------------- Character Utilities -------------

        --- Get player's character
        function Player.GetCharacter(player: Player): Model?
            return player.Character
        end

        --- Get player's HumanoidRootPart
        function Player.GetRoot(player: Player): BasePart?
            local char = player.Character
            if not char then
                return nil
            end
            return char:FindFirstChild("HumanoidRootPart")
                or char:FindFirstChild("RootPart")
                or char:FindFirstChildWhichIsA("BasePart")
        end

        --- Get player's humanoid
        function Player.GetHumanoid(player: Player): Humanoid?
            local char = player.Character
            if not char then
                return nil
            end
            return char:FindFirstChildOfClass("Humanoid")
        end

        --- Check if player is alive
        function Player.IsAlive(player: Player): boolean
            local humanoid = Player.GetHumanoid(player)
            return humanoid ~= nil
                and humanoid.Health > 0
                and humanoid.Parent ~= nil
        end

        --- Get player's team
        function Player.GetTeam(player: Player): Team?
            return player.Team
        end

        --- Check if same team
        function Player.SameTeam(player1: Player, player2: Player): boolean
            return player1.Team == player2.Team
        end

        ------------- Teleport Utilities -------------

        --- Teleport to player
        function Player.TeleportTo(player: Player): boolean
            local targetRoot = Player.GetRoot(player)
            if not targetRoot or not GG.HumRSelf then
                return false
            end
            GG.HumRSelf.CFrame = targetRoot.CFrame
            return true
        end

        --- Teleport player to position
        function Player.TeleportPlayer(player: Player, position: CFrame | Vector3): boolean
            local root = Player.GetRoot(player)
            if not root then
                return false
            end

            if typeof(position) == "Vector3" then
                root.CFrame = CFrame.new(position)
            else
                root.CFrame = position
            end
            return true
        end

        ------------- Status Utilities -------------

        --- Get player's ping (NetworkClient ping is not available, use distance approximation)
        function Player.GetApproximatePing(player: Player): number
            -- Roblox doesn't expose real ping, use distance as approximation
            local char = player.Character
            if char then
                local hrp = char:FindFirstChild("HumanoidRootPart")
                if hrp and GG.HumRSelf then
                    -- Distance / speed of light approximation (not real ping)
                    return (hrp.Position - GG.HumRSelf.Position).Magnitude / 1000
                end
            end
            return 0
        end

        --- Check if player is friend
        function Player.IsFriend(player: Player): boolean
            return GG.selff:IsFriendsWith(player.UserId)
        end

        --- Get player's rank in leaderstats (if exists)
        function Player.GetLeaderstatsValue(player: Player, statName: string): any?
            local leaderstats = player:FindFirstChild("leaderstats")
            if not leaderstats then
                return nil
            end
            local stat = leaderstats:FindFirstChild(statName)
            return stat and stat.Value or nil
        end

        ------------- Camera Utilities -------------

        --- Set camera to focus on player
        function Player.CameraFocusOn(player: Player)
            local root = Player.GetRoot(player)
            if not root then
                return
            end

            local camera = workspace.CurrentCamera
            camera.CameraSubject = root
        end

        --- Reset camera to self
        function Player.ResetCamera()
            local camera = workspace.CurrentCamera
            camera.CameraSubject = GG.selff.Character
        end

        return Player
    end,

    cleanup = function(Player)
        -- No cleanup needed
    end,
}
