local Creator = require("./Creator")
local Panel = {}
Panel.__index = Panel

local function make(class, props, parent)
    props.Parent = parent
    return Creator.New(class, props)
end
local function round(parent, radius)
    make("UICorner", { CornerRadius = UDim.new(0, radius) }, parent)
end
local function color(n) return Color3.fromRGB(n, n, n) end
local function themeColor(key, fallback)
    local value = Creator.GetThemeProperty(key, Creator.Theme)
    return typeof(value) == "Color3" and value or fallback
end
local function label(parent, value, size, pos, fontSize, bold)
    return make("TextLabel", {
        Text = value, Size = size, Position = pos, BackgroundTransparency = 1,
        FontFace = Font.new(Creator.Font, bold and Enum.FontWeight.SemiBold or Enum.FontWeight.Regular),
        TextSize = fontSize, TextColor3 = color(bold and 240 or 168),
        ThemeTag = { TextColor3 = bold and "ElementTitle" or "ElementDesc" },
        TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 1003,
    }, parent)
end
local function button(parent, value, size, pos, callback)
    local b = make("TextButton", {
        Text = value, Size = size, Position = pos, BackgroundColor3 = color(42), TextColor3 = color(235),
        FontFace = Font.new(Creator.Font, Enum.FontWeight.Medium), TextSize = 12, ZIndex = 1004,
        ThemeTag = { BackgroundColor3 = "ElementBackground", TextColor3 = "ElementTitle" },
    }, parent)
    round(b, 7)
    b.Activated:Connect(callback)
    return b
end

function Panel.new(window)
    local self = setmetatable({ Window = window, ShowAll = false }, Panel)
    local style = window.ActiveStyle or {}
    self.Style = style
    -- Share the normal content area and its window background, including
    -- the configured image/video and transparency.
    local main = window.UIElements.MainBar
    local page = make("Frame", {
        Name = "NimbusActivePage", Position = UDim2.fromOffset(6, 6),
        Size = UDim2.new(1, -12, 1, -12),
        BackgroundTransparency = 1,
        ZIndex = 1000, Visible = false, Active = true,
    }, main)
    self.Overlay = page
    self.Panel = page
    label(page, "Active functions", UDim2.new(1, -128, 0, 25), UDim2.fromOffset(16, 10), 16, true)
    self.Count = label(page, "0 running", UDim2.new(1, -128, 0, 17), UDim2.fromOffset(16, 36), 11)
    button(page, "Close", UDim2.fromOffset(60, 27), UDim2.new(1, -76, 0, 17), function() self:Hide() end)
    local search = make("TextBox", {
        Size = UDim2.new(1, -32, 0, 36), Position = UDim2.fromOffset(16, 62),
        BackgroundColor3 = style.FieldColor or color(34), TextColor3 = style.TextColor or color(240), PlaceholderColor3 = color(145),
        PlaceholderText = "Search functions or tabs...", Text = "", ClearTextOnFocus = false,
        FontFace = Font.new(Creator.Font), TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 1004,
        ThemeTag = { BackgroundColor3 = "WindowSearchBarBackground", TextColor3 = "Text", PlaceholderColor3 = "Placeholder" },
    }, page)
    round(search, 8)
    make("UIPadding", { PaddingLeft = UDim.new(0, 10) }, search)
    self.Search = search
    search:GetPropertyChangedSignal("Text"):Connect(function() if page.Visible then self:Render() end end)
    self.ActiveFilter = button(page, "Active", UDim2.fromOffset(68, 28), UDim2.fromOffset(16, 109), function()
        self.ShowAll = false; self:Render()
    end)
    self.AllFilter = button(page, "All", UDim2.fromOffset(48, 28), UDim2.fromOffset(90, 109), function()
        self.ShowAll = true; self:Render()
    end)
    button(page, "Disable all", UDim2.fromOffset(86, 28), UDim2.new(1, -102, 0, 109), function()
        window.Activity:DisableAll()
    end)
    self.List = make("ScrollingFrame", {
        Position = UDim2.fromOffset(16, 151), Size = UDim2.new(1, -32, 1, -163),
        BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3,
        ScrollBarImageColor3 = color(105), CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ZIndex = 1001,
    }, page)
    self.Unsubscribe = window.Activity:Subscribe(function()
        if not page.Visible or self.Pending then return end
        self.Pending = true
        task.defer(function()
            self.Pending = false
            if self.Overlay and self.Overlay.Visible then self:Render() end
        end)
    end)
    if typeof(style.TextColor) == "Color3" then
        for _, child in ipairs(page:GetDescendants()) do
            if child:IsA("TextLabel") then child.TextColor3 = style.TextColor end
        end
    end
    self.ResizeConnection = self.List:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
        if page.Visible then
        local columns = self.List.AbsoluteSize.X >= 560 and 2 or 1
            if self.Columns ~= columns then self:Render() end
        end
    end)
    return self
end

function Panel:Render()
    local entries = self.Window.Activity:List(self.ShowAll)
    local function translated(value)
        if self.Window.TextTranslator then
            local ok, result = pcall(self.Window.TextTranslator, value)
            if ok and type(result) == "string" then return result end
        end
        return value
    end
    local query = string.lower(self.Search.Text or "")
    local count = #self.Window.Activity:List()
    self.Count.Text = tostring(count) .. " " .. translated("running")
    local foreground = themeColor("Text", color(240))
    local surface = themeColor("ElementBackground", color(42))
    local selectedText = (foreground.R + foreground.G + foreground.B) / 3 > 0.5 and color(22) or color(245)
    self.ActiveFilter.BackgroundColor3 = self.ShowAll and surface or foreground
    self.ActiveFilter.TextColor3 = self.ShowAll and foreground or selectedText
    self.AllFilter.BackgroundColor3 = self.ShowAll and foreground or surface
    self.AllFilter.TextColor3 = self.ShowAll and selectedText or foreground
    self.List:ClearAllChildren()
    make("UIListLayout", { Padding = UDim.new(0, 14), SortOrder = Enum.SortOrder.LayoutOrder }, self.List)
    local groups, order = {}, {}
    for _, entry in ipairs(entries) do
        local path = tostring(entry.Path or "Main")
        local searchable = tostring(entry.Title) .. " " .. path .. " " .. translated(tostring(entry.Title)) .. " " .. translated(path)
        if query == "" or string.find(string.lower(searchable), query, 1, true) then
            if not groups[path] then groups[path] = {}; table.insert(order, path) end
            table.insert(groups[path], entry)
        end
    end
    local columns = self.List.AbsoluteSize.X >= 560 and 2 or 1
    self.Columns = columns
    for i, path in ipairs(order) do
        local group = make("Frame", { Size = UDim2.new(1, -5, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1, LayoutOrder = i, ZIndex = 1002 }, self.List)
        make("UIListLayout", { Padding = UDim.new(0, 7), SortOrder = Enum.SortOrder.LayoutOrder }, group)
        local heading = label(group, translated(path) .. "  ·  " .. #groups[path], UDim2.new(1, 0, 0, 23), UDim2.new(), 12, true)
        heading.LayoutOrder = 1
        local grid = make("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1, LayoutOrder = 2, ZIndex = 1002 }, group)
        make("UIGridLayout", { CellSize = UDim2.new(1 / columns, columns == 2 and -4 or 0, 0, 46),
            CellPadding = UDim2.fromOffset(8, 7), FillDirectionMaxCells = columns, SortOrder = Enum.SortOrder.LayoutOrder }, grid)
        for j, entry in ipairs(groups[path]) do
            local row = make("Frame", { BackgroundColor3 = self.Style.RowColor or color(33), LayoutOrder = j, ZIndex = 1003,
                ThemeTag = not self.Style.RowColor and { BackgroundColor3 = "ElementBackground", BackgroundTransparency = "ElementBackgroundTransparency" } or nil }, grid)
            round(row, 8)
            local go = button(row, translated(tostring(entry.Title)), UDim2.new(1, -57, 1, 0), UDim2.new(), function()
                self:Hide(); self.Window:Open()
                if entry.Tab then pcall(function()
                    if entry.Tab.Select then entry.Tab:Select() end
                    if entry.Tab.ScrollToTheElement then entry.Tab:ScrollToTheElement(entry.Index) end
                end) end
            end)
            go.BackgroundTransparency = 1
            go.TextXAlignment = Enum.TextXAlignment.Left
            go.TextSize = 12
            make("UIPadding", { PaddingLeft = UDim.new(0, 9) }, go)
            local toggle = make("TextButton", {
                Text = "", Size = UDim2.fromOffset(39, 22), Position = UDim2.new(1, -48, 0.5, -11),
                BackgroundColor3 = entry.Enabled and (self.Style.SwitchColor or color(225)) or color(70),
                ZIndex = 1004,
            }, row)
            toggle.Activated:Connect(function()
                entry.Object:Set(not entry.Enabled)
            end)
            round(toggle, 11)
            local knob = make("Frame", { Size = UDim2.fromOffset(16, 16), Position = UDim2.fromOffset(entry.Enabled and 20 or 3, 3),
                BackgroundColor3 = color(entry.Enabled and 35 or 170), ZIndex = 1005 }, toggle)
            round(knob, 8)
        end
    end
    if #order == 0 then label(self.List, query ~= "" and "No matching functions." or "No functions are enabled.",
        UDim2.new(1, 0, 0, 32), UDim2.new(), 12) end
    if typeof(self.Style.TextColor) == "Color3" then
        for _, child in ipairs(self.List:GetDescendants()) do
            if child:IsA("TextLabel") then child.TextColor3 = self.Style.TextColor end
        end
    end
end
function Panel:Show()
    local tabs = self.Window.TabModule
    local index = tabs and tabs.SelectedTab
    if index and tabs.Containers[index] then
        self.HiddenTab = index
        tabs.Containers[index].Visible = false
    end
    self.Overlay.Visible = true
    self:Render()
end
function Panel:Hide()
    self.Overlay.Visible = false
    local tabs = self.Window.TabModule
    if tabs and self.HiddenTab and tabs.SelectedTab == self.HiddenTab and tabs.Containers[self.HiddenTab] then
        tabs.Containers[self.HiddenTab].Visible = true
    end
    self.HiddenTab = nil
end
function Panel:Destroy()
    self:Hide()
    if self.Unsubscribe then self.Unsubscribe() end
    if self.ResizeConnection then self.ResizeConnection:Disconnect() end
    self.Overlay:Destroy(); self.Overlay = nil
end
return Panel
