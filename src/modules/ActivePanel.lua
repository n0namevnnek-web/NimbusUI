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
local function label(parent, value, size, pos, fontSize, bold)
    return make("TextLabel", {
        Text = value, Size = size, Position = pos, BackgroundTransparency = 1,
        FontFace = Font.new(Creator.Font, bold and Enum.FontWeight.SemiBold or Enum.FontWeight.Regular),
        TextSize = fontSize, TextColor3 = color(bold and 240 or 168),
        TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 1003,
    }, parent)
end
local function button(parent, value, size, pos, callback)
    local b = make("TextButton", {
        Text = value, Size = size, Position = pos, BackgroundColor3 = color(42), TextColor3 = color(235),
        FontFace = Font.new(Creator.Font, Enum.FontWeight.Medium), TextSize = 12, ZIndex = 1004,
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
        BackgroundColor3 = style.BackgroundColor or color(22),
        BackgroundTransparency = style.BackgroundTransparency == nil and (style.BackgroundColor and 0.35 or 1)
            or math.clamp(style.BackgroundTransparency, 0, 1),
        ZIndex = 1000, Visible = false, Active = true,
    }, main)
    self.Overlay = page
    self.Panel = page
    round(page, 10)
    label(page, "Active functions", UDim2.new(1, -150, 0, 23), UDim2.fromOffset(16, 10), 16, true)
    self.Count = label(page, "0 running", UDim2.new(1, -150, 0, 17), UDim2.fromOffset(16, 34), 11)
    button(page, "Close", UDim2.fromOffset(62, 28), UDim2.new(1, -78, 0, 15), function() self:Hide() end)
    local search = make("TextBox", {
        Size = UDim2.new(1, -32, 0, 38), Position = UDim2.fromOffset(16, 57),
        BackgroundColor3 = style.FieldColor or color(34), TextColor3 = style.TextColor or color(240), PlaceholderColor3 = color(145),
        PlaceholderText = "Search functions or tabs...", Text = "", ClearTextOnFocus = false,
        FontFace = Font.new(Creator.Font), TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 1004,
    }, page)
    round(search, 8)
    make("UIPadding", { PaddingLeft = UDim.new(0, 10) }, search)
    self.Search = search
    search:GetPropertyChangedSignal("Text"):Connect(function() if page.Visible then self:Render() end end)
    self.ActiveFilter = button(page, "Active", UDim2.fromOffset(68, 28), UDim2.fromOffset(16, 103), function()
        self.ShowAll = false; self:Render()
    end)
    self.AllFilter = button(page, "All", UDim2.fromOffset(48, 28), UDim2.fromOffset(90, 103), function()
        self.ShowAll = true; self:Render()
    end)
    button(page, "Disable all", UDim2.fromOffset(86, 28), UDim2.new(1, -102, 0, 103), function()
        window.Activity:DisableAll()
    end)
    self.List = make("ScrollingFrame", {
        Position = UDim2.fromOffset(16, 141), Size = UDim2.new(1, -32, 1, -153),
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
            local columns = self.List.AbsoluteSize.X >= 480 and 2 or 1
            if self.Columns ~= columns then self:Render() end
        end
    end)
    return self
end

function Panel:Render()
    local entries = self.Window.Activity:List(self.ShowAll)
    local query = string.lower(self.Search.Text or "")
    self.Count.Text = tostring(#self.Window.Activity:List()) .. " running"
    self.ActiveFilter.BackgroundColor3 = color(self.ShowAll and 42 or 215)
    self.ActiveFilter.TextColor3 = color(self.ShowAll and 235 or 22)
    self.AllFilter.BackgroundColor3 = color(self.ShowAll and 215 or 42)
    self.AllFilter.TextColor3 = color(self.ShowAll and 22 or 235)
    self.List:ClearAllChildren()
    make("UIListLayout", { Padding = UDim.new(0, 9), SortOrder = Enum.SortOrder.LayoutOrder }, self.List)
    local groups, order = {}, {}
    for _, entry in ipairs(entries) do
        local path = tostring(entry.Path or "Main")
        if query == "" or string.find(string.lower(tostring(entry.Title) .. " " .. path), query, 1, true) then
            if not groups[path] then groups[path] = {}; table.insert(order, path) end
            table.insert(groups[path], entry)
        end
    end
    local columns = self.List.AbsoluteSize.X >= 480 and 2 or 1
    self.Columns = columns
    for i, path in ipairs(order) do
        local group = make("Frame", { Size = UDim2.new(1, -5, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1, LayoutOrder = i, ZIndex = 1002 }, self.List)
        make("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }, group)
        local heading = label(group, path .. "  ·  " .. #groups[path], UDim2.new(1, 0, 0, 21), UDim2.new(), 12, true)
        heading.LayoutOrder = 1
        local grid = make("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1, LayoutOrder = 2, ZIndex = 1002 }, group)
        make("UIGridLayout", { CellSize = UDim2.new(1 / columns, columns == 2 and -4 or 0, 0, 42),
            CellPadding = UDim2.fromOffset(7, 5), FillDirectionMaxCells = columns, SortOrder = Enum.SortOrder.LayoutOrder }, grid)
        for j, entry in ipairs(groups[path]) do
            local row = make("Frame", { BackgroundColor3 = self.Style.RowColor or color(33), LayoutOrder = j, ZIndex = 1003 }, grid)
            round(row, 7)
            local go = button(row, tostring(entry.Title), UDim2.new(1, -57, 1, 0), UDim2.new(), function()
                self:Hide(); self.Window:Open()
                if entry.Tab then pcall(function()
                    if entry.Tab.Select then entry.Tab:Select() end
                    if entry.Tab.ScrollToTheElement then entry.Tab:ScrollToTheElement(entry.Index) end
                end) end
            end)
            go.BackgroundTransparency = 1
            go.TextXAlignment = Enum.TextXAlignment.Left
            make("UIPadding", { PaddingLeft = UDim.new(0, 9) }, go)
            local toggle = button(row, "", UDim2.fromOffset(37, 20), UDim2.new(1, -45, 0.5, -10), function()
                entry.Object:Set(not entry.Enabled)
            end)
            toggle.BackgroundColor3 = entry.Enabled and (self.Style.SwitchColor or color(205)) or color(65)
            round(toggle, 10)
            local knob = make("Frame", { Size = UDim2.fromOffset(14, 14), Position = UDim2.fromOffset(entry.Enabled and 20 or 3, 3),
                BackgroundColor3 = color(entry.Enabled and 35 or 170), ZIndex = 1005 }, toggle)
            round(knob, 7)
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
