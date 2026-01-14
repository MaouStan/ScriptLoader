--!nolint
--[[
    ScriptLoader v2 - Math Module
    =============================
    Math, Vector3, and CFrame utilities for common calculations.

    Usage:
        GG.Preload.Load("Math")
        local newColor = GG.Math.Lerp(color1, color2, 0.5)
        local dist = GG.Math.Vector.Distance(pos1, pos2)
        local targetPos = GG.Math.Vector.MoveTowards(current, target, speed)
]]

return {
    name = "Math",
    version = "1.0.0",
    dependencies = {},

    init = function(GG)
        local Math = {}

        ------------- Number Utilities -------------

        --- Lerp between two numbers
        function Math.Lerp(a: number, b: number, t: number): number
            return a + (b - a) * t
        end

        --- Clamp number between min and max
        function Math.Clamp(n: number, min: number, max: number): number
            if n < min then
                return min
            elseif n > max then
                return max
            end
            return n
        end

        --- Map value from one range to another
        function Math.Map(value: number, inMin: number, inMax: number, outMin: number, outMax: number): number
            return (value - inMin) / (inMax - inMin) * (outMax - outMin) + outMin
        end

        --- Round to decimal places
        function Math.Round(n: number, decimals: number): number
            local mult = 10 ^ decimals
            return math.floor(n * mult + 0.5) / mult
        end

        --- Random between min and max
        function Math.Random(min: number, max: number): number
            return math.random() * (max - min) + min
        end

        --- Random boolean with probability
        function Math.RandomBool(chance: number?): boolean
            chance = chance or 0.5
            return math.random() <= chance
        end

        --- Random choice from table
        function Math.RandomChoice<T>(tbl: {[number]: T}): T?
            if #tbl == 0 then
                return nil
            end
            return tbl[math.random(1, #tbl)]
        end

        --- Percentage to decimal (50% -> 0.5)
        function Math.PercentToDecimal(percent: number): number
            return percent / 100
        end

        --- Decimal to percentage (0.5 -> 50%)
        function Math.DecimalToPercent(decimal: number): number
            return decimal * 100
        end

        ------------- Vector3 Utilities -------------

        Math.Vector3 = {}

        --- From table {x=0, y=0, z=0}
        function Math.Vector3.FromTable(tbl: {[string]: number}): Vector3
            return Vector3.new(tbl.x or tbl.X or 0, tbl.y or tbl.Y or 0, tbl.z or tbl.Z or 0)
        end

        --- Lerp between two Vector3s
        function Math.Vector3.Lerp(a: Vector3, b: Vector3, t: number): Vector3
            return a:Lerp(b, t)
        end

        --- Distance between two Vector3s
        function Math.Vector3.Distance(a: Vector3, b: Vector3): number
            return (a - b).Magnitude
        end

        --- Squared distance (faster, use for comparisons)
        function Math.Vector3.DistanceSquared(a: Vector3, b: Vector3): number
            local diff = a - b
            return diff.X * diff.X + diff.Y * diff.Y + diff.Z * diff.Z
        end

        --- Direction from a to b (normalized)
        function Math.Vector3.Direction(a: Vector3, b: Vector3): Vector3
            return (b - a).Unit
        end

        --- Check if two Vector3s are close
        function Math.Vector3.IsClose(a: Vector3, b: Vector3, tolerance: number?): boolean
            tolerance = tolerance or 0.001
            return (a - b).Magnitude < tolerance
        end

        --- Move towards target by max distance
        function Math.Vector3.MoveTowards(current: Vector3, target: Vector3, maxDistance: number): Vector3
            local diff = target - current
            local dist = diff.Magnitude
            if dist <= maxDistance or dist == 0 then
                return target
            end
            return current + diff.Unit * maxDistance
        end

        --- Rotate Vector3 around axis
        function Math.Vector3.RotateAround(v: Vector3, axis: Vector3, angle: number): Vector3
            return CFrame.fromAxisAngle(axis, angle):PointToObjectSpace(v)
        end

        ------------- CFrame Utilities -------------

        Math.CFrame = {}

        --- Look at position from current
        function Math.CFrame.LookAt(from: Vector3, to: Vector3, up: Vector3?): CFrame
            up = up or Vector3.new(0, 1, 0)
            return CFrame.lookAt(from, to, up)
        end

        --- Angle between two CFrames (in degrees)
        function Math.CFrame.AngleBetween(a: CFrame, b: CFrame): number
            local axis, theta = a:ToObjectSpace(b):ToAxisAngle()
            return math.deg(theta)
        end

        --- Smooth damping (Unity-style for cameras)
        function Math.CFrame.SmoothDamp(current: CFrame, target: CFrame, velocity: CFrame, smoothTime: number, deltaTime: number): (CFrame, CFrame)
            local maxSpeed = math.huge
            local omega = 2 / smoothTime
            local x = omega * deltaTime
            local exp = 1 / (1 + x + 0.48 * x * x + 0.235 * x * x * x)
            local change = current:ToObjectSpace(target)
            local temp = (velocity * (1 - exp) + change * omega * exp) * deltaTime
            velocity = (velocity - change * omega * exp) * exp
            local newPos = current + temp
            return newPos, velocity
        end

        --- Interpolate position while maintaining look direction
        function Math.CFrame.LerpPosition(current: CFrame, targetPos: Vector3, t: number): CFrame
            return CFrame.new(
                current.Position:Lerp(targetPos, t),
                current.LookVector,
                current.UpVector
            )
        end

        ------------- Color Utilities -------------

        Math.Color = {}

        --- Lerp between two Color3s
        function Math.Color.Lerp(a: Color3, b: Color3, t: number): Color3
            return Color3.new(
                Math.Lerp(a.R, b.R, t),
                Math.Lerp(a.G, b.G, t),
                Math.Lerp(a.B, b.B, t)
            )
        end

        --- From RGB (0-255)
        function Math.Color.FromRGB(r: number, g: number, b: number): Color3
            return Color3.fromRGB(r, g, b)
        end

        --- From hex string (#RRGGBB)
        function Math.Color.FromHex(hex: string): Color3
            hex = hex:gsub("#", "")
            return Color3.fromHex(hex)
        end

        --- To hex string
        function Math.Color.ToHex(color: Color3): string
            return string.format("#%02X%02X%02X",
                math.floor(color.R * 255),
                math.floor(color.G * 255),
                math.floor(color.B * 255)
            )
        end

        --- Get complementary color
        function Math.Color.Complementary(color: Color3): Color3
            return Color3.new(1 - color.R, 1 - color.G, 1 - color.B)
        end

        ------------- UDim2 Utilities -------------

        Math.UDim2 = {}

        --- Create from scale
        function Math.UDim2.fromScale(xScale: number, yScale: number): UDim2
            return UDim2.fromScale(xScale, yScale)
        end

        --- Create from offset
        function Math.UDim2.fromOffset(xOffset: number, yOffset: number): UDim2
            return UDim2.fromOffset(xOffset, yOffset)
        end

        --- Scale UDim2 by factor
        function Math.UDim2.Scale(udim2: UDim2, scale: number): UDim2
            return UDim2.new(
                udim2.X.Scale * scale,
                udim2.X.Offset * scale,
                udim2.Y.Scale * scale,
                udim2.Y.Offset * scale
            )
        end

        return Math
    end,

    cleanup = function(Math)
        -- No cleanup needed
    end,
}
