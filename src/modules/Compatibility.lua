-- Compatibility for common OasisUI and MacLib window and control APIs.
local Compat = {}

local function options(flag, config)
    if type(flag) == "table" then return flag end
    return type(config) == "table" and config or {}
end

local function decorateControl(control)
    if not control or control.__NimbusCompat then return control end
    control.__NimbusCompat = true
    if not control.Get then
        function control:Get() return self.Value end
    end
    if not control.SetDescription then
        function control:SetDescription(value)
            if self.SetDesc then self:SetDesc(value) end
        end
    end
    function control:SetVisible(visible)
        local frame = self.ElementFrame
        if type(frame) == "table" and frame.UIElements then frame = frame.UIElements.Main end
        if typeof(frame) == "Instance" and frame:IsA("GuiObject") then frame.Visible = visible == true end
    end
    function control:SetLocked(locked, reason)
        self.LockedTitle = reason
        if locked and self.Lock then return self:Lock() end
        if not locked and self.Unlock then return self:Unlock() end
    end
    if not control.SetValue then
        function control:SetValue(value)
            if self.Set then return self:Set(value, true) end
            if self.Select then return self:Select(value) end
        end
    end
    if control.__type == "Dropdown" then
        function control:SetValues(values)
            self.Values = values or {}
            return self:Refresh(self.Values)
        end
    elseif control.__type == "Paragraph" then
        function control:SetContent(content)
            self.Desc = tostring(content or "")
            if self.SetDesc then self:SetDesc(self.Desc) end
        end
    end
    return control
end

local function decorateContainer(container)
    if not container or container.__NimbusContainer then return container end
    container.__NimbusContainer = true
    local section = container.Section
    if section then
        function container:Section(cfg)
            if type(cfg) == "string" then cfg = { Title = cfg } end
            cfg = cfg or {}
            local result = decorateControl(decorateContainer(section(self, cfg)))
            result.Tab = self.Tab or self
            result.Kind = "Section"
            return result
        end
        function container:AddSection(flag, config)
            local cfg = options(flag, config)
            if type(flag) == "string" and not config then cfg.Title = flag end
            if cfg.Opened == nil then cfg.Opened = true end
            return self:Section(cfg)
        end
    end
    local kinds = { Toggle = "Toggle", Dropdown = "Dropdown", Slider = "Slider", Input = "Input",
        Button = "Button", Paragraph = "Paragraph", Colorpicker = "Colorpicker", Keybind = "Keybind" }
    for name, method in pairs(kinds) do
        if type(container[method]) == "function" then
            local native = container[method]
            container[method] = function(self, cfg)
                return decorateControl(native(self, cfg or {}))
            end
            container["Add" .. name] = function(self, flag, config)
                local cfg = options(flag, config)
                cfg.Desc = cfg.Desc or cfg.Description or cfg.Content or cfg.Tooltip
                if name == "Button" and type(config) == "function" then cfg.Callback = config end
                if cfg.Value == nil then cfg.Value = cfg.Default end
                if name == "Slider" and (cfg.Min ~= nil or cfg.Max ~= nil) then
                    cfg.Value = { Min = cfg.Min or 0, Max = cfg.Max or 100, Default = cfg.Default or cfg.Min or 0 }
                    cfg.Step = cfg.Step or (cfg.Rounding and 10 ^ -cfg.Rounding) or 1
                end
                cfg.SearchBarEnabled = cfg.SearchBarEnabled or cfg.Search or false
                return decorateControl(native(self, cfg))
            end
        end
    end
    if section then
        function container:Module(cfg)
            cfg = cfg or {}
            local card = self:Section({ Title = cfg.Title or cfg.Name or "Module", Icon = cfg.Icon,
                Desc = cfg.Desc or cfg.Description, Opened = cfg.Opened ~= false })
            if cfg.Toggle == false then return card end
            local switch = card:Toggle({ Title = "Enabled", Value = cfg.Default == true,
                Flag = cfg.Flag, Callback = cfg.Callback })
            card.Switch = switch
            function card:Get() return self.Switch.Value end
            function card:SetEnabled(value, silent) return self.Switch:Set(value, not silent) end
            function card:Set(value, silent) return self:SetEnabled(value, silent) end
            function card:ToggleEnabled() return self:SetEnabled(not self:Get()) end
            return card
        end
        container.AddModule = container.Module
        container.Feature = container.Module
    end
    function container:AddDiscordBox(flag, config)
        local cfg = options(flag, config)
        cfg.Name = cfg.Name or cfg.Title
        cfg.Tag = cfg.Tag or "Roblox Script"
        local card = self:DiscordBox(cfg)
        return card
    end
    function container:AddMediaBox(flag, config)
        local cfg = options(flag, config)
        return decorateControl(self:Paragraph({ Title = cfg.Title or "Media", Desc = cfg.Description or cfg.Content or "" }))
    end
    return container
end

function Compat.Window(window, config)
    local nativeTab = window.Tab
    window.Def = window.Def or config
    function window:Tab(cfg)
        if type(cfg) == "string" then cfg = { Title = cfg } end
        local tab = decorateContainer(nativeTab(self, cfg))
        tab.Kind = "Tab"
        tab.Path = tab.Title
        return tab
    end
    function window:AddTab(cfg) return self:Tab(cfg) end
    function window:SetSubtitle(value) return self:SetAuthor(value) end
    function window:SetBackgroundImageOpacity(value) return self:SetBackgroundImageTransparency(value) end
    function window:SetOpenButtonStatus(value)
        self.IsOpenButtonEnabled = value == true
        if not value and self.OpenButtonMain then self.OpenButtonMain:Visible(false) end
    end
    local selectTab = window.SelectTab
    function window:SelectTab(tab, section)
        if type(tab) == "table" and tab.Select then
            tab:Select()
            if section and section.Open then section:Open() end
            return
        end
        return selectTab(self, tab)
    end
    function window:SetVisible(visible)
        if visible then return self:Open() end
        return self:Close()
    end
    function window:SetMinimized(minimized) return self:SetVisible(not minimized) end
    return window
end

function Compat.Install(ui)
    local setTheme = ui.SetTheme
    function ui:SetTheme(name)
        local theme = setTheme(self, name)
        if theme then
            theme.Palette = name
            theme.Presets = self.Themes
        end
        return theme
    end
    ui:SetTheme("Dark")
    local createWindow = ui.CreateWindow
    function ui:CreateWindow(config)
        config = config or {}
        config.Author = config.Author or config.Subtitle
        config.BackgroundImage = config.BackgroundImage or config.Background
        if config.Theme == "Obsidian" then config.Theme = "Obsidian" end
        local window = createWindow(self, config)
        if window then
            if config.OpenButton == false then
                window.IsOpenButtonEnabled = false
                if window.OpenButtonMain then window.OpenButtonMain:Visible(false) end
            end
            return Compat.Window(window, config)
        end
    end
    function ui:Unload()
        if self.Window then return self.Window:Destroy() end
    end
    return ui
end
return Compat
