local Creator = require("../modules/Creator")
local HttpService = game:GetService("HttpService")
local Element = {}
local New = Creator.New

local function inviteCode(value)
    if type(value) ~= "string" then return nil end
    return value:match("^https://discord%.gg/([%w%-]+)/?$")
        or value:match("^https://discord%.com/invite/([%w%-]+)/?$")
end
local function count(value)
    value = tonumber(value)
    if not value or value < 0 then return nil end
    return tostring(math.floor(value)):reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
end
local function corner(parent, radius)
    New("UICorner", { Parent = parent, CornerRadius = UDim.new(0, radius) })
end
function Element:New(config)
    local opts = config or {}
    local box = { __type = "DiscordBox", Title = opts.Name or opts.Title or "Discord Community" }
    local code, generation, alive = inviteCode(opts.Invite), 0, true
    local copyVisible = opts.ShowCopyButton ~= false
    local background = typeof(opts.BackgroundColor) == "Color3" and opts.BackgroundColor or Color3.fromRGB(29, 29, 29)
    local accent = typeof(opts.BannerColor) == "Color3" and opts.BannerColor
        or typeof(opts.Accent) == "Color3" and opts.Accent or Color3.fromRGB(65, 65, 65)
    local foreground = typeof(opts.TextColor) == "Color3" and opts.TextColor or Color3.fromRGB(245, 245, 245)
    local muted = typeof(opts.MutedColor) == "Color3" and opts.MutedColor or Color3.fromRGB(180, 180, 180)
    local root = New("Frame", {
        Name = "DiscordBox", Parent = config.Parent, Size = UDim2.new(1, 0, 0, copyVisible and 126 or 90),
        BackgroundColor3 = background, ClipsDescendants = true, BorderSizePixel = 0,
    })
    corner(root, 12)
    root.Destroying:Connect(function() alive = false; generation += 1 end)
    local banner = New("Frame", {
        Parent = root, Size = UDim2.new(1, 0, 0, 52), BackgroundColor3 = accent,
    })
    if type(opts.Banner) == "number" then opts.Banner = "rbxassetid://" .. opts.Banner end
    if type(opts.Banner) == "string" and opts.Banner:match("^rbxassetid://%d+$") then
        New("ImageLabel", { Parent = banner, Image = opts.Banner, Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Crop })
    end
    local avatar = New("ImageLabel", {
        Parent = root, Position = UDim2.fromOffset(12, 10), Size = UDim2.fromOffset(46, 46),
        BackgroundColor3 = background, BorderSizePixel = 0, ScaleType = Enum.ScaleType.Crop, Image = "",
    })
    corner(avatar, 11)
    local icon = opts.Icon or (config.Window and config.Window.Icon)
    if type(icon) == "number" then icon = "rbxassetid://" .. icon end
    if type(icon) == "string" then avatar.Image = icon end
    local title = New("TextLabel", {
        Parent = root, Text = box.Title, Position = UDim2.fromOffset(69, 7), Size = UDim2.new(1, -80, 0, 38),
        BackgroundTransparency = 1, TextColor3 = foreground, TextSize = 15, TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd, FontFace = Font.new(Creator.Font, Enum.FontWeight.SemiBold),
    })
    local stats = New("TextLabel", {
        Parent = root, Text = "", Position = UDim2.fromOffset(12, 60), Size = UDim2.new(1, -24, 0, 23),
        BackgroundTransparency = 1, TextColor3 = muted, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd, FontFace = Font.new(Creator.Font, Enum.FontWeight.Medium),
    })
    local function updateStats(online, members)
        local parts = {}
        local o, m = count(online), count(members)
        if o then table.insert(parts, "🟢 " .. o .. " online") end
        if m then table.insert(parts, "👥 " .. m .. " members") end
        stats.Text = #parts > 0 and table.concat(parts, "   ·   ") or "Member count unavailable"
    end
    updateStats(opts.Online, opts.Members)
    local click
    local function notify(message)
        if config.WindUI then config.WindUI:Notify({ Title = "Discord", Content = message, Duration = 3 }) end
    end
    if copyVisible then
        local copy = New("TextButton", {
            Parent = root, Position = UDim2.fromOffset(12, 90), Size = UDim2.new(1, -24, 0, 26),
            BackgroundColor3 = typeof(opts.ButtonColor) == "Color3" and opts.ButtonColor or Color3.fromRGB(48, 48, 48),
            TextColor3 = foreground, Text = opts.ButtonText or "Copy Invite", TextSize = 12,
            FontFace = Font.new(Creator.Font, Enum.FontWeight.SemiBold),
        })
        corner(copy, 7)
        click = copy.Activated:Connect(function()
            if not code then notify("Invalid invite."); return end
            local url = "https://discord.gg/" .. code
            local clipboard = setclipboard or toclipboard
            if type(clipboard) == "function" and pcall(clipboard, url) then notify("Invite copied.") else notify(url) end
        end)
    end
    local function refresh()
        if not alive then return end
        generation += 1
        local current, requestedCode = generation, code
        if not requestedCode or opts.FetchStats == false then return end
        task.spawn(function()
            local url = "https://discord.com/api/v10/invites/" .. requestedCode .. "?with_counts=true"
            local ok, body = pcall(function()
                if type(Creator.Request) == "function" then
                    local response = Creator.Request({ Url = url, Method = "GET" })
                    if response and (not response.StatusCode or response.StatusCode == 200) then return response.Body end
                end
                if game.HttpGet then return game:HttpGet(url) end
                return HttpService:GetAsync(url)
            end)
            if not ok or type(body) ~= "string" then return end
            local decoded, data = pcall(HttpService.JSONDecode, HttpService, body)
            if not decoded or type(data) ~= "table" or not alive or current ~= generation then return end
            if not opts.Name and not opts.Title and data.guild and type(data.guild.name) == "string" then
                box.Title = data.guild.name; title.Text = box.Title
            end
            updateStats(data.approximate_presence_count or opts.Online, data.approximate_member_count or opts.Members)
        end)
    end
    function box:SetInvite(invite)
        local nextCode = inviteCode(invite)
        if code == nextCode then return end
        code = nextCode; generation += 1
        updateStats(opts.Online, opts.Members)
        if code then task.delay(0.6, refresh) end
    end
    function box:Refresh() refresh() end
    function box:SetTitle(value) box.Title = value; title.Text = value end
    local frame = { UIElements = { Main = root } }
    function frame:SetTitle(value) box:SetTitle(value) end
    function frame:Highlight() end
    function frame:Destroy()
        alive = false; generation += 1
        if click then click:Disconnect() end
        root:Destroy()
    end
    box.DiscordFrame = frame
    refresh()
    return box.__type, box
end
return Element
