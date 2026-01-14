--!nolint
--[[
    ScriptLoader v2 - Files Module
    ==============================
    File system utilities:
    - List files in folder
    - Write/Read files
    - JSON encode/decode
    - Config management

    Usage:
        GG.Preload.Load("Files")
        GG.Files.Write("MyFolder", "config.json", data)
        local files = GG.Files.List("MyFolder")
]]

return {
    name = "Files",
    version = "1.0.0",
    dependencies = {},

    init = function(GG)
        -- Check executor support
        if not isfile or not writefile or not readfile or not makefolder then
            warn("[ScriptLoader v2] Files module: Executor doesn't support file operations")
            return nil
        end

        local Files = {}
        local basePath = "ScriptLoader/"  -- Default base path

        --- Append content to file
        function Files.Append(fileName: string, content: string): boolean
            if appendfile and isfile(fileName) then
                return appendfile(fileName, content)
            elseif writefile then
                local current = isfile(fileName) and readfile(fileName) or ""
                return writefile(fileName, current .. content)
            end
            return false
        end

        --- List files in folder
        function Files.List(folderName: string, fullPath: boolean?): { string }
            if not listfiles then
                return {}
            end

            local path = basePath .. folderName
            local ok, files = pcall(listfiles, path)

            if not ok then
                return {}
            end

            local result = {}
            for _, file in files do
                if fullPath then
                    table.insert(result, file)
                else
                    -- Extract just filename
                    local name = file:match("([^/\\]+)$") or file
                    table.insert(result, name)
                end
            end

            return result
        end

        --- Check if file exists
        function Files.Exists(fileName: string): boolean
            return isfile(fileName)
        end

        --- Check if folder exists
        function Files.FolderExists(folderName: string): boolean
            return isfolder(folderName)
        end

        --- Create folder if not exists
        function Files.EnsureFolder(folderName: string): boolean
            local path = basePath .. folderName
            if not isfolder(path) then
                return makefolder(path)
            end
            return true
        end

        --- Write content to file
        function Files.Write(folderName: string, fileName: string, content: any): boolean
            if not writefile then
                return false
            end

            -- Convert tables to JSON
            local data = content
            if type(content) == "table" then
                local HttpService = GG.HttpService
                if HttpService then
                    data = HttpService:JSONEncode(content)
                else
                    -- Fallback: simple table to string
                    data = GG.Utils and GG.Utils.TableToString and GG.Utils.TableToString(content)
                        or tostring(content)
                end
            end

            -- Ensure folder exists
            local path = basePath .. folderName
            if not isfolder(path) then
                makefolder(path)
            end

            return writefile(path .. "/" .. fileName, tostring(data))
        end

        --- Read file content
        function Files.Read(folderName: string, fileName: string): any
            if not readfile then
                return nil
            end

            local path = basePath .. "/" .. folderName .. "/" .. fileName
            if not isfile(path) then
                return nil
            end

            local content = readfile(path)

            -- Try to parse as JSON
            local success, result = pcall(function()
                local HttpService = GG.HttpService
                return HttpService:JSONDecode(content)
            end)

            if success then
                return result
            end

            return content
        end

        --- Delete file
        function Files.Delete(folderName: string, fileName: string): boolean
            if not delfile then
                return false
            end

            local path = basePath .. folderName .. "/" .. fileName
            if isfile(path) then
                return delfile(path)
            end
            return false
        end

        --- Encode table to JSON string
        function Files.EncodeJSON(tbl: table): string
            local HttpService = GG.HttpService
            if not HttpService then
                error("[Files] HttpService not available")
            end
            return HttpService:JSONEncode(tbl)
        end

        --- Decode JSON string to table
        function Files.DecodeJSON(jsonStr: string): table?
            local HttpService = GG.HttpService
            if not HttpService then
                error("[Files] HttpService not available")
            end

            local success, result = pcall(function()
                return HttpService:JSONDecode(jsonStr)
            end)

            return success and result or nil
        end

        --- Convert Lua table to code string
        function Files.TableToLua(tbl: table, name: string?): string
            name = name or "tbl"

            local function serialize(t, indent)
                indent = indent or ""
                local parts = {"{\n"}

                for k, v in pairs(t) do
                    local key = (type(k) == "string") and ("[" .. string.format("%q", k) .. "]") or ("[" .. tostring(k) .. "]")

                    local value
                    if type(v) == "table" then
                        value = serialize(v, indent .. "    ")
                    elseif type(v) == "string" then
                        value = string.format("%q", v)
                    else
                        value = tostring(v)
                    end

                    table.insert(parts, indent .. "    " .. key .. " = " .. value .. ",\n")
                end

                table.insert(parts, indent .. "}")
                return table.concat(parts)
            end

            return name .. " = " .. serialize(tbl) .. ";"
        end

        --- Set base path for file operations
        function Files.SetBasePath(path: string)
            basePath = path
            -- Ensure trailing slash
            if basePath:sub(-1) ~= "/" then
                basePath = basePath .. "/"
            end
        end

        --- Get base path
        function Files.GetBasePath(): string
            return basePath
        end

        return Files
    end,

    cleanup = function(Files)
        -- No cleanup needed for Files module
    end,
}
