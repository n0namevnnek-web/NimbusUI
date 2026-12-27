-- Compatibility for common OasisUI and MacLib window and control APIs.
local Compat = {}
local flags = {}

local function options(flag, config)
    if type(flag) == "table" then return flag end
    return type(config) == "table" and config or {}
end

local function decorateControl(control)
    if not control or control.__NimbusCompat then return control end
    control.__NimbusCompat = true
    control.__Listeners = control.__Listeners or {}
    function control:OnChanged(callback)
        local listeners = self.__Listeners
        local item = { Callback = callback }
        table.insert(listeners, item)
        function item:Disconnect() item.Callback = nil end
        return item
    end
    function control:DependsOn(source, predicate, mode)
        local function apply(value)
            local enabled = type(predicate) == "function" and predicate(value) or
                (predicate == nil and value == true or predicate ~= nil and value == predicate)
            if mode == "Lock" then self:SetLocked(not enabled) else self:SetVisible(enabled) end
        end
        apply(source.Get and source:Get() or source.Value)
        return source:OnChanged(apply)
    end
    if not control.Get then
        function control:Get()
            if self.__type == "Slider" then return self.Value and self.Value.Default end
            if self.__type == "Colorpicker" then return self.Default end
            return self.Value
        end
    end
    if not control.SetDescription then
        function control:SetDescription(value)
            if self.SetDesc then self:SetDesc(value) end
        end
    end
    function control:SetVisible(visible)
        local frame = self.ElementFrame
        if not frame and self.__type then
            frame = self[self.__type .. "Frame"]
        end
        if type(frame) == "table" and frame.UIElements then frame = frame.UIElements.Main end
        if typeof(frame) == "Instance" and frame:IsA("GuiObject") then frame.Visible = visible == true end
    end
    function control:SetLocked(locked, reason)
        if reason ~= nil then self.LockedTitle = tostring(reason) end
        if locked and self.Lock then return self:Lock() end
        if not locked and self.Unlock then return self:Unlock() end
    end
    function control:SetLockedTitle(title)
        self.LockedTitle = tostring(title or "Locked")
        if self.Locked and self.Lock then self:Lock() end
        return self
    end
    function control:SetDisabled(disabled) return self:SetLocked(disabled == true) end
    if not control.SetValue then
        function control:SetValue(value)
            if self.__type == "Dropdown" and self.Select then
                self:Select(value)
                if self.Callback then task.spawn(self.Callback, value) end
                return
            end
            if self.__type == "Toggle" and self.Set then return self:Set(value, true) end
            if self.Set then return self:Set(value) end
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

local function createControl(native, self, cfg)
    -- Descriptions on interactive controls are shown on demand.
    if cfg.__Kind ~= "Paragraph" then
        cfg.Tooltip = cfg.Tooltip or cfg.Description or cfg.Desc
        cfg.Desc, cfg.Description = nil, nil
    end
    local listeners = {}
    local callback = cfg.Callback
    cfg.Callback = function(...)
        if callback then callback(...) end
        for _, item in ipairs(listeners) do
            if item.Callback then task.spawn(item.Callback, ...) end
        end
    end
    local control = native(self, cfg)
    if control then
        control.__Listeners = listeners
        if type(cfg.Flag) == "string" then flags[cfg.Flag] = control end
    end
    return decorateControl(control)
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
                cfg = cfg or {}
                cfg.__Kind = name
                return createControl(native, self, cfg)
            end
            container["Add" .. name] = function(self, flag, config)
                local cfg = options(flag, config)
                if type(flag) == "string" then cfg.Flag = cfg.Flag or flag end
                cfg.Desc = cfg.Desc or cfg.Description or cfg.Content or cfg.Tooltip
                if name == "Button" and type(config) == "function" then cfg.Callback = config end
                if cfg.Value == nil then cfg.Value = cfg.Default end
                if name == "Slider" and (cfg.Min ~= nil or cfg.Max ~= nil) then
                    cfg.Value = { Min = cfg.Min or 0, Max = cfg.Max or 100, Default = cfg.Default or cfg.Min or 0 }
                    cfg.Step = cfg.Step or (cfg.Rounding and 10 ^ -cfg.Rounding) or 1
                end
                cfg.SearchBarEnabled = cfg.SearchBarEnabled or cfg.Search or false
                cfg.__Kind = name
                return createControl(native, self, cfg)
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
    function ui:GetFlag(flag)
        local control = flags[flag]
        return control and control:Get()
    end
    function ui:SetFlag(flag, value)
        local control = flags[flag]
        if control then return control:SetValue(value) end
    end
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
