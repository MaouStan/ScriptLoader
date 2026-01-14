--!nolint
--[[
    ScriptLoader v2 - Instance Module
    ===================================
    Instance utilities for safe instance operations.

    Usage:
        GG.Preload.Load("Instance")
        local allHumanoids = GG.Instance.FindAllDescendants(workspace, "Humanoid")
        local path = GG.Instance.GetPath(somePart)
        local clone = GG.Instance.DeepClone(model)
]]

return {
    name = "Instance",
    version = "1.0.0",
    dependencies = {},

    init = function(GG)
        local Instance = {}

        ------------- Safe Wait Utilities -------------

        --- WaitForChild with timeout (returns nil on timeout)
        function Instance.WaitForChild(parent: Instance, childName: string, timeout: number?): Instance?
            local found = parent:FindFirstChild(childName)
            if found then
                return found
            end

            if timeout then
                local startTime = tick()
                while not parent:FindFirstChild(childName) do
                    if tick() - startTime >= timeout then
                        return nil
                    end
                    task.wait()
                end
            end

            return parent:WaitForChild(childName, timeout)
        end

        --- WaitForProperty - wait for property value change
        function Instance.WaitForProperty(instanceObj: Instance, property: string, timeout: number?): any
            local currentValue = instanceObj[property]

            if timeout then
                local startTime = tick()
                while instanceObj[property] == currentValue do
                    if tick() - startTime >= timeout then
                        return instanceObj[property]
                    end
                    task.wait()
                end
            else
                while instanceObj[property] == currentValue do
                    instanceObj:GetPropertyChangedSignal(property):Wait()
                end
            end

            return instanceObj[property]
        end

        --- WaitForChildren - wait for multiple children to exist
        function Instance.WaitForChildren(parent: Instance, childNames: {string}, timeout: number?): boolean
            local startTime = tick()
            for _, name in childNames do
                if not parent:FindFirstChild(name) then
                    if timeout then
                        local elapsed = tick() - startTime
                        local remaining = timeout - elapsed
                        if remaining <= 0 then
                            return false
                        end
                        if not parent:WaitForChild(name, remaining) then
                            return false
                        end
                    else
                        parent:WaitForChild(name)
                    end
                end
            end
            return true
        end

        ------------- Clone & Destroy -------------

        --- Deep clone maintaining structure
        function Instance.DeepClone(original: Instance): Instance
            local clone = original:Clone()
            for _, child in original:GetChildren() do
                Instance.DeepClone(child).Parent = clone
            end
            return clone
        end

        --- Destroy all children
        function Instance.DestroyChildren(parent: Instance)
            for _, child in parent:GetChildren() do
                child:Destroy()
            end
        end

        ------------- Find Utilities -------------

        --- Find all descendants by class name
        function Instance.FindAllDescendants(parent: Instance, className: string): {Instance}
            local results = {}
            for _, descendant in parent:GetDescendants() do
                if descendant.ClassName == className then
                    table.insert(results, descendant)
                end
            end
            return results
        end

        --- Find all descendants by name
        function Instance.FindAllByName(parent: Instance, name: string): {Instance}
            local results = {}
            for _, descendant in parent:GetDescendants() do
                if descendant.Name == name then
                    table.insert(results, descendant)
                end
            end
            return results
        end

        --- Find first descendant by path (a.b.c)
        function Instance.FindByPath(parent: Instance, path: string): Instance?
            local current = parent
            for _, part in string.split(path, ".") do
                current = current:FindFirstChild(part)
                if not current then
                    return nil
                end
            end
            return current
        end

        ------------- Path Utilities -------------

        --- Get path to instance (array of names)
        function Instance.GetPath(instanceObj: Instance): {string}
            local path = {}
            local current = instanceObj
            while current and current ~= game do
                table.insert(path, 1, current.Name)
                current = current.Parent
            end
            table.insert(path, 1, "game")
            return path
        end

        --- Get path as string (game.Workspace.Part)
        function Instance.GetPathString(instanceObj: Instance): string
            local path = Instance.GetPath(instanceObj)
            return table.concat(path, ".")
        end

        --- Path string to instance
        function Instance.FromPathString(path: string): Instance?
            local current = game
            -- Remove "game." prefix if present
            if path:sub(1, 5) == "game." then
                path = path:sub(6)
            end

            for _, part in string.split(path, ".") do
                current = current:FindFirstChild(part)
                if not current then
                    return nil
                end
            end
            return current
        end

        ------------- Attribute Utilities -------------

        --- Get attribute or default
        function Instance.GetAttributeOrDefault(instanceObj: Instance, attribute: string, default: any): any
            local success, value = pcall(function()
                return instanceObj:GetAttribute(attribute)
            end)
            return success and value or default
        end

        --- Set multiple attributes at once
        function Instance.SetAttributes(instanceObj: Instance, attributes: {[string]: any})
            for key, value in attributes do
                instanceObj:SetAttribute(key, value)
            end
        end

        ------------- Property Utilities -------------

        --- Get property safely (returns default if fails)
        function Instance.GetPropertySafe(instanceObj: Instance, property: string, default: any): any
            local success, value = pcall(function()
                return instanceObj[property]
            end)
            return success and value or default
        end

        --- Set property safely
        function Instance.SetPropertySafe(instanceObj: Instance, property: string, value: any): boolean
            local success = pcall(function()
                instanceObj[property] = value
            end)
            return success
        end

        ------------- Misc Utilities -------------

        --- Check if instance is valid (not nil and has parent)
        function Instance.IsValid(instanceObj: any?): boolean
            return typeof(instanceObj) == "Instance" and instanceObj.Parent ~= nil
        end

        --- Get full name with class
        function Instance.GetFullName(instanceObj: Instance): string
            return instanceObj.ClassName .. "." .. instanceObj.Name
        end

        --- Wait until instance is valid
        function Instance.WaitForInstance(instanceObj: Instance, timeout: number?): boolean
            if instanceObj.Parent then
                return true
            end

            local startTime = tick()
            while not instanceObj.Parent do
                if timeout and tick() - startTime >= timeout then
                    return false
                end
                task.wait()
            end
            return true
        end

        return Instance
    end,

    cleanup = function(Instance)
        -- No cleanup needed
    end,
}
