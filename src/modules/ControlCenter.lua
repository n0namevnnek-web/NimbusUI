local ControlCenter = {}

function ControlCenter.new(window, wind, options)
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
        window:CreateTopbarButton("Activity", "activity", function() window:ShowActive() end, 95, true, nil)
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
    local invite = discord.Invite or ""
    add("Section", { Title = "Community" })
    local card = add("Paragraph", {
        Title = discord.Name or "Discord Community",
        Desc = discord.Description or "Community updates, support and discussions.",
        Color = Color3.fromRGB(39, 43, 79),
        Buttons = {{
            Title = "Copy Discord invite", Icon = "copy",
            Callback = function()
                if not (invite:match("^https://discord%.gg/[%w%-]+") or invite:match("^https://discord%.com/invite/[%w%-]+")) then
                    notify("Discord", "Set a valid Discord invite first.")
                    return
                end
                local copy = setclipboard or toclipboard
                if type(copy) == "function" then
                    local ok = pcall(copy, invite)
                    notify("Discord", ok and "Invite copied." or invite)
                else
                    notify("Discord invite", invite)
                end
            end,
        }},
    })
    local stroke = Instance.new("UIStroke")
    stroke.Color = Color3.fromRGB(126, 135, 255)
    stroke.Transparency = 0.35
    stroke.Thickness = 1
    stroke.Parent = card.ParagraphFrame.UIElements.Main
    if options.EditDiscordInvite then
        add("Input", {
            Title = "Discord invite URL", Value = invite, Placeholder = "https://discord.gg/...",
            Callback = function(value) invite = value end,
        })
    end
    return tab
end

return ControlCenter
