--!nolint
--[[
    ScriptLoader v2 - HTTP Module
    ==============================
    HTTP request and Discord webhook utilities:
    - GET/POST requests
    - Discord webhook with embeds
    - Config table to embed converter

    Usage:
        GG.Preload.Load("Http")
        GG.Http.Get("https://api.example.com/data")
        GG.Http.Discord("https://discord.com/api/webhooks/...", "Title", "Message")
]]

return {
    name = "Http",
    version = "1.0.0",
    dependencies = {},

    init = function(GG)
        local HttpService = GG.HttpService
        local requestFunc = http_request or request or syn.request

        if not HttpService or not requestFunc then
            warn("[ScriptLoader v2] Http module: Executor doesn't support HTTP")
            return nil
        end

        local Http = {}
        local lastWebhookTime = 0

        --- Encode table to JSON
        function Http.Encode(tbl: table): string
            return HttpService:JSONEncode(tbl)
        end

        --- Decode JSON to table
        function Http.Decode(jsonStr: string): table?
            local success, result = pcall(function()
                return HttpService:JSONDecode(jsonStr)
            end)
            return success and result or nil
        end

        --- Generate GUID
        function Http.GenerateGUID(): string
            return HttpService:GenerateGUID(false)
        end

        --- HTTP GET request
        function Http.Get(url: string, headers: { [string]: string }?): { success: boolean, body: string?, status: number? }
            local req = {
                Url = url,
                Method = "GET",
                Headers = headers or {},
            }

            local success, response = pcall(requestFunc, req)

            if success then
                return {
                    success = true,
                    body = response.Body,
                    status = response.StatusCode,
                }
            else
                return {
                    success = false,
                    body = nil,
                    status = nil,
                }
            end
        end

        --- HTTP POST request
        function Http.Post(url: string, data: any, headers: { [string]: string }?): { success: boolean, body: string?, status: number? }
            local body = data
            if type(data) == "table" then
                body = HttpService:JSONEncode(data)
            end

            local finalHeaders = headers or {}
            finalHeaders["Content-Type"] = finalHeaders["Content-Type"] or "application/json"

            local req = {
                Url = url,
                Method = "POST",
                Headers = finalHeaders,
                Body = body,
            }

            local success, response = pcall(requestFunc, req)

            if success then
                return {
                    success = true,
                    body = response.Body,
                    status = response.StatusCode,
                }
            else
                return {
                    success = false,
                    body = nil,
                    status = nil,
                }
            end
        end

        --- Truncate string to max length
        local function truncate(str: string, maxLen: number): string
            return #str <= maxLen and str or str:sub(1, maxLen - 3) .. "..."
        end

        --- Flatten table for embed description
        local function flattenTable(tbl: table, prefix: string?): { string }
            local out = {}
            prefix = prefix and prefix ~= "" and (prefix .. ".") or ""

            local function recurse(t, p)
                for k, v in pairs(t) do
                    local key = tostring(k)
                    if type(v) == "table" then
                        recurse(v, p .. key .. ".")
                    else
                        table.insert(out, p .. key .. ": " .. tostring(v))
                    end
                end
            end

            recurse(tbl, prefix)
            return out
        end

        --- Convert configs table to embeds
        function Http.ConfigsToEmbeds(configTbl: table): { { title: string, description: string, color: number } }
            local lines = flattenTable(configTbl or GG.Configs or {})
            local embeds = {}
            local currentLines = {}
            local currentLen = 0

            for _, line in lines do
                local fullLine = line .. "\n"
                if currentLen + #fullLine > 4000 and #currentLines > 0 then
                    table.insert(embeds, {
                        title = "Configs",
                        description = truncate(table.concat(currentLines), 4096),
                        color = 4325120,
                    })
                    currentLines = {}
                    currentLen = 0
                end
                table.insert(currentLines, fullLine)
                currentLen += #fullLine
            end

            if #currentLines > 0 then
                table.insert(embeds, {
                    title = "Configs",
                    description = truncate(table.concat(currentLines), 4096),
                    color = 4325120,
                })
            end

            -- Discord limit: 10 embeds
            while #embeds > 10 do
                table.remove(embeds, 1)
            end

            return embeds
        end

        --- Send Discord webhook
        function Http.Discord(webhookUrl: string, title: string, message: string, configs: boolean?): boolean
            -- Rate limit: 1 webhook per second
            local now = os.time()
            if now - lastWebhookTime < 1 then
                return false
            end
            lastWebhookTime = now

            local embeds = {}

            -- Add configs embed if requested
            if configs and GG.Configs then
                local configEmbeds = Http.ConfigsToEmbeds(GG.Configs)
                for _, embed in configEmbeds do
                    table.insert(embeds, embed)
                end
            end

            -- Add main message embed
            table.insert(embeds, {
                title = truncate(title, 256),
                description = truncate(message, 4096),
                color = 16711680,  -- Red
            })

            -- Limit to 10 embeds
            while #embeds > 10 do
                table.remove(embeds, 1)
            end

            local payload = {
                content = "",
                embeds = embeds,
            }

            local req = {
                Url = webhookUrl,
                Method = "POST",
                Headers = {
                    ["Content-Type"] = "application/json",
                },
                Body = HttpService:JSONEncode(payload),
            }

            local success, _ = pcall(requestFunc, req)
            return success
        end

        --- Send error to Discord webhook
        function Http.ErrorReport(webhookUrl: string, errorMsg: string, scriptName: string?): boolean
            local title = "Error Report"
            local message = string.format([[
**Script**: %s
**User**: %s
**Time**: %s

**Error**:
%s
]], scriptName or "Unknown", GG.selff and GG.selff.Name or "Unknown",
os.date("%Y-%m-%d %H:%M:%S"), tostring(errorMsg))

            return Http.Discord(webhookUrl, title, message, true)
        end

        return Http
    end,

    cleanup = function(Http)
        -- No cleanup needed
    end,
}
