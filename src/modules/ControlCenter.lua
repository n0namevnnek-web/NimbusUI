local Creator = require("./Creator")
local ControlCenter = {}

function ControlCenter.new(window, wind, options)
    if options.ActiveStyle then window:SetActiveStyle(options.ActiveStyle) end
    local tab = window:Tab({ Title = options.Title or "Control Center", Icon = "sliders-horizontal" })
    local profiles = window.Profiles
    local function add(kind, config)
        config.TrackActive = false
        config.TrackProfile = false
        return tab[kind](tab, config)
    end
    local function notify(title, message)
        wind:Notify({ Title = title, Content = tostring(message), Duration = 3 })
    end
    local function result(title, ok, message)
        notify(ok and title or "Action failed", message)
    end

    add("Section", { Title = "Activity" })
    add("Button", {
        Title = "Active functions", Desc = "View enabled toggles, locate them or turn them off.",
        Icon = "activity", Callback = function() window:ShowActive() end,
    })
    add("Button", {
        Title = "Disable all functions", Icon = "power",
        Callback = function() window.Activity:DisableAll() end,
    })
    if options.Topbar ~= false then
        local activityButton = window:CreateTopbarButton("Activity", "activity", function() window:ToggleActive() end, 95, true, nil)
        local badge = Creator.New("TextLabel", {
            Parent = activityButton, Size = UDim2.fromOffset(18, 18),
            AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -1, 0, 1),
            TextSize = 10, FontFace = Font.new(Creator.Font, Enum.FontWeight.Bold),
            ZIndex = 10002, BackgroundColor3 = Color3.fromRGB(48, 48, 48), TextColor3 = Color3.fromRGB(245, 245, 245),
        })
        Creator.New("UICorner", { Parent = badge, CornerRadius = UDim.new(1, 0) })
        local function refreshBadge()
            local amount = #window.Activity:List()
            badge.Visible = amount > 0
            badge.Text = amount > 99 and "99+" or tostring(amount)
        end
        local unsubscribe = window.Activity:Subscribe(refreshBadge)
        activityButton.Destroying:Connect(unsubscribe)
        refreshBadge()
    end

    add("Section", { Title = "Setting profiles" })
    local name = "Default"
    add("Input", {
        Title = "Profile name", Value = name, Placeholder = "Profile name",
        Callback = function(value) name = value end,
    })
    local savedNames = profiles:Names()
    local selected = savedNames[1]
    local dropdown = add("Dropdown", {
        Title = "Saved profiles", Values = savedNames, Value = selected, AllowNone = true,
        Callback = function(value) selected = value end,
    })
    local function refresh(preferred)
        local names = profiles:Names()
        selected = preferred and table.find(names, preferred) and preferred or names[1]
        dropdown:Refresh(names)
        dropdown:Select(selected)
    end
    add("Button", {
        Title = "Save profile", Icon = "save",
        Callback = function()
            local ok, message = profiles:Save(name)
            if ok then refresh(name) end
            result("Profile saved", ok, message)
        end,
    })
    local syncing = false
    local transparency, transparent, theme
    local function syncAppearance()
        syncing = true
        if transparent then transparent:Set(window.Transparent, false) end
        if transparency then transparency:Set(math.floor(wind.TransparencyValue * 100 + 0.5)) end
        if theme and wind.Theme then theme:Select(wind.Theme.Name) end
        syncing = false
    end
    add("Button", {
        Title = "Load selected profile", Icon = "folder-open",
        Callback = function()
            local ok, message = profiles:Load(selected)
            if ok then syncAppearance() end
            result("Profile loaded", ok, message)
        end,
    })
    add("Button", {
        Title = "Delete selected profile", Icon = "trash-2",
        Callback = function()
            local ok, message = profiles:Delete(selected)
            if ok then refresh() end
            result("Profile deleted", ok, message)
        end,
    })

    add("Section", { Title = "Appearance" })
    local themes = {}
    for key in pairs(wind:GetThemes()) do table.insert(themes, key) end
    table.sort(themes)
    theme = add("Dropdown", {
        Title = "Theme", Values = themes, Value = wind.Theme.Name,
        Callback = function(value) if not syncing then wind:SetTheme(value) end end,
    })
    transparent = add("Toggle", {
        Title = "Transparent window", Value = window.Transparent,
        Callback = function(value) if not syncing then window:ToggleTransparency(value) end end,
    })
    transparency = add("Slider", {
        Title = "Window opacity effect", Desc = "Higher values reveal more of the game behind the window.",
        Value = { Min = 0, Max = 90, Default = math.floor(wind.TransparencyValue * 100 + 0.5) },
        Callback = function(value)
            if not syncing then
                window:SetBackgroundTransparency(tonumber(value) / 100)
                syncing = true
                transparent:Set(window.Transparent, false)
                syncing = false
            end
        end,
    })

    local discord = options.Discord or {}
    add("Section", { Title = "Community", Icon = "message-circle" })
    local card = add("DiscordBox", {
        Name = discord.Name,
        Description = discord.Description,
        Invite = discord.Invite or "",
        Icon = discord.Icon or window.Icon,
        Banner = discord.Banner,
        Accent = discord.Accent,
        BannerColor = discord.BannerColor,
        BackgroundColor = discord.BackgroundColor,
        TextColor = discord.TextColor,
        MutedColor = discord.MutedColor,
        ButtonColor = discord.ButtonColor,
        ButtonText = discord.ButtonText,
        ShowCopyButton = discord.ShowCopyButton,
        Game = discord.Game,
        Tag = discord.Tag,
        Online = discord.Online,
        Members = discord.Members,
        Founded = discord.Founded,
        FetchStats = discord.FetchStats,
    })
    if options.EditDiscordInvite then
        add("Input", {
            Title = "Discord invite URL", Value = discord.Invite or "", Placeholder = "https://discord.gg/...",
            Callback = function(value) card:SetInvite(value) end,
        })
    end
    return tab
end

return ControlCenter
