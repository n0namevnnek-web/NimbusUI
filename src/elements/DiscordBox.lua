local Creator = require("../modules/Creator")
local HttpService = game:GetService("HttpService")
local New = Creator.New
local Element = {}

local function inviteCode(value)
    if type(value) ~= "string" then return nil end
    return value:match("^https://discord%.gg/([%w%-]+)/?$")
        or value:match("^https://discord%.com/invite/([%w%-]+)/?$")
end

local function count(value)
    value = tonumber(value)
    if not value or value < 0 then return nil end
    local text = tostring(math.floor(value))
    return (text:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", ""))
end

local function founded(id)
    local snowflake = tonumber(id)
    if not snowflake then return nil end
    local ok, date = pcall(os.date, "!%b %Y", math.floor((snowflake / 4194304 + 1420070400000) / 1000))
    return ok and date or nil
end

function Element:New(config)
    local opts = config or {}
    local box = { __type = "DiscordBox", Title = opts.Name or "Discord Community" }
    local code = inviteCode(opts.Invite)
    local generation = 0
    local alive = true
    local function notify(message)
        config.WindUI:Notify({ Title = "Discord", Content = message, Duration = 3 })
    end
    local function corner(parent, radius)
        New("UICorner", { CornerRadius = UDim.new(0, radius), Parent = parent })
    end
    local function text(parent, value, size, weight, colorKey)
        return New("TextLabel", {
            Parent = parent, Text = value, TextSize = size, FontFace = Font.new(Creator.Font, weight),
            BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, size + 5),
            TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
            ThemeTag = { TextColor3 = colorKey or "Text" },
        })
    end
    local cardHeight = (opts.Description and opts.Description ~= "") and 364 or 338
    local root = New("Frame", {
        Name = "DiscordBox", Parent = config.Parent, Size = UDim2.new(1, 0, 0, cardHeight),
        BorderSizePixel = 0, ClipsDescendants = true,
        ThemeTag = { BackgroundColor3 = "ElementBackground" },
    })
    root.Destroying:Connect(function()
        alive = false
        generation += 1
    end)
    corner(root, 14)
    New("UIStroke", { Parent = root, Thickness = 1, Transparency = 0.8, ThemeTag = { Color = "Outline" } })
    New("UIListLayout", { Parent = root, SortOrder = Enum.SortOrder.LayoutOrder })

    local header = New("Frame", {
        Parent = root, Size = UDim2.new(1, 0, 0, 104), BackgroundTransparency = 1, LayoutOrder = 1,
    })
    local banner = New("Frame", {
        Parent = header, Size = UDim2.new(1, 0, 0, 70), BorderSizePixel = 0,
        BackgroundColor3 = Color3.new(1, 1, 1), ClipsDescendants = true,
    })
    local accent = typeof(opts.Accent) == "Color3" and opts.Accent or Color3.fromRGB(226, 183, 38)
    New("UIGradient", {
        Parent = banner, Rotation = 90,
        Color = ColorSequence.new(accent, accent:Lerp(Color3.new(1, 1, 1), 0.35)),
    })
    if type(opts.Banner) == "string" and opts.Banner:match("^rbxassetid://%d+$") then
        New("ImageLabel", {
            Parent = banner, Image = opts.Banner, Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Crop,
        })
    end
    local avatar = New("Frame", {
        Parent = header, Position = UDim2.fromOffset(16, 38), Size = UDim2.fromOffset(62, 62),
        BackgroundColor3 = Color3.fromRGB(25, 27, 31), BorderSizePixel = 0, ClipsDescendants = true,
    })
    corner(avatar, 16)
    New("UIStroke", { Parent = avatar, Color = Color3.fromRGB(58, 61, 68), Thickness = 2 })
    local icon = opts.Icon or config.Window.Icon
    if type(icon) == "number" then icon = "rbxassetid://" .. icon end
    if type(icon) == "string" and icon:match("^rbxassetid://%d+$") then
        New("ImageLabel", {
            Parent = avatar, Image = icon, Size = UDim2.new(1, -6, 1, -6),
            Position = UDim2.fromOffset(3, 3), BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit,
        })
    else
        local mark = text(avatar, "D", 26, Enum.FontWeight.Bold)
        mark.Size = UDim2.fromScale(1, 1)
        mark.TextXAlignment = Enum.TextXAlignment.Center
    end

    local body = New("Frame", {
        Parent = root, Size = UDim2.new(1, 0, 0, cardHeight - 104),
        BackgroundTransparency = 1, LayoutOrder = 2,
    })
    New("UIPadding", {
        Parent = body, PaddingLeft = UDim.new(0, 16), PaddingRight = UDim.new(0, 16),
        PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 16),
    })
    New("UIListLayout", { Parent = body, Padding = UDim.new(0, 7), SortOrder = Enum.SortOrder.LayoutOrder })
    local order = 0
    local function row(value, size, weight, colorKey)
        order += 1
        local item = text(body, value, size, weight, colorKey)
        item.LayoutOrder = order
        return item
    end
    local title = row(box.Title, 17, Enum.FontWeight.SemiBold)
    title.Size = UDim2.new(1, 0, 0, 25)
    if opts.Description and opts.Description ~= "" then
        row(tostring(opts.Description), 12, Enum.FontWeight.Regular, "Placeholder")
    end
    local stats = row("Server details unavailable", 13, Enum.FontWeight.Medium, "Placeholder")
    stats.RichText = true
    local date = row("", 13, Enum.FontWeight.Regular, "Placeholder")
    date.Visible = false
    local function updateStats(online, members, created)
        local o, m = count(online), count(members)
        local parts = {}
        if o then table.insert(parts, '<font color="#42C77A">●</font> ' .. o .. " Online") end
        if m then table.insert(parts, '<font color="#A1A1AA">●</font> ' .. m .. " Members") end
        stats.Text = #parts > 0 and table.concat(parts, "   ") or "Server details unavailable"
        date.Visible = type(created) == "string" and created ~= ""
        if date.Visible then date.Text = "Created " .. created end
    end
    updateStats(opts.Online, opts.Members, opts.Founded)
    row(opts.Game or "ROBLOX", 13, Enum.FontWeight.SemiBold)
    local tag = row("  " .. tostring(opts.Tag or "Roblox Script") .. "  ", 13, Enum.FontWeight.Medium, "Placeholder")
    tag.Size = UDim2.new(1, 0, 0, 27)
    tag.TextXAlignment = Enum.TextXAlignment.Center
    tag.AutomaticSize = Enum.AutomaticSize.None
    tag.Size = UDim2.fromOffset(math.min(180, math.max(78, #tag.Text * 7)), 27)
    corner(tag, 13)
    New("UIStroke", { Parent = tag, Thickness = 1, Transparency = 0.8, ThemeTag = { Color = "Outline" } })
    order += 1
    local copyButton = New("TextButton", {
        Parent = body, LayoutOrder = order, Size = UDim2.new(1, 0, 0, 38),
        BackgroundColor3 = Color3.fromRGB(24, 145, 79), BorderSizePixel = 0,
        Text = "Copy Invite", TextColor3 = Color3.new(1, 1, 1), TextSize = 14,
        FontFace = Font.new(Creator.Font, Enum.FontWeight.SemiBold), AutoButtonColor = true,
    })
    corner(copyButton, 9)
    local click = copyButton.Activated:Connect(function()
        if not code then notify("Set a valid Discord invite first."); return end
        local url = "https://discord.gg/" .. code
        local clipboard = setclipboard or toclipboard
        if type(clipboard) == "function" and pcall(clipboard, url) then
            notify("Invite copied.")
        else
            notify(url)
        end
    end)
    local function refresh()
        if not alive then return end
        generation += 1
        local current = generation
        if not code or opts.FetchStats == false then return end
        stats.Text = "Loading server details…"
        local requestedCode = code
        task.spawn(function()
            local url = "https://discord.com/api/v10/invites/" .. requestedCode .. "?with_counts=true"
            local ok, bodyText = pcall(function()
                if type(Creator.Request) == "function" then
                    local response = Creator.Request({ Url = url, Method = "GET" })
                    if response and (not response.StatusCode or response.StatusCode == 200) then return response.Body end
                end
                if game.HttpGet then return game:HttpGet(url) end
                return HttpService:GetAsync(url)
            end)
            if not ok or type(bodyText) ~= "string" then return end
            local decoded, data = pcall(HttpService.JSONDecode, HttpService, bodyText)
            if not decoded or type(data) ~= "table" or not alive or generation ~= current then return end
            local guild = data.guild or {}
            if not opts.Name and type(guild.name) == "string" then title.Text = guild.name; box.Title = guild.name end
            updateStats(data.approximate_presence_count or opts.Online, data.approximate_member_count or opts.Members,
                opts.Founded or founded(guild.id))
        end)
    end
    function box:SetInvite(invite)
        local nextCode = inviteCode(invite)
        if nextCode == code then return end
        code = nextCode
        generation += 1
        local current = generation
        updateStats(opts.Online, opts.Members, opts.Founded)
        if not opts.Name then
            box.Title = "Discord Community"
            title.Text = box.Title
        end
        if code then
            task.delay(0.6, function()
                if alive and generation == current then refresh() end
            end)
        end
    end
    function box:Refresh() refresh() end
    function box:SetTitle(value) box.Title = value; title.Text = value end
    local frame = { UIElements = { Main = root } }
    function frame:SetTitle(value) box:SetTitle(value) end
    function frame:Highlight()
        local stroke = root:FindFirstChildOfClass("UIStroke")
        if stroke then
            local tween = Creator.Tween(stroke, 0.2, { Transparency = 0.1 })
            tween:Play()
            task.delay(0.5, function() if stroke.Parent then Creator.Tween(stroke, 0.2, { Transparency = 0.8 }):Play() end end)
        end
    end
    function frame:Destroy()
        alive = false
        generation += 1
        click:Disconnect()
        root:Destroy()
    end
    box.DiscordFrame = frame
    refresh()
    return box.__type, box
end
return Element
