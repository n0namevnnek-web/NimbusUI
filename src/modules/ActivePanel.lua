local Creator = require("./Creator")
local ActivePanel = {}
ActivePanel.__index = ActivePanel

local function new(class, props, parent)
    props.Parent = parent
    return Creator.New(class, props)
end
local function round(parent, radius)
    new("UICorner", { CornerRadius = UDim.new(0, radius) }, parent)
end
local function label(parent, value, size, position, fontSize, weight, color)
    return new("TextLabel", {
        Text = value, Size = size, Position = position, BackgroundTransparency = 1,
        FontFace = Font.new(Creator.Font, weight or Enum.FontWeight.Regular),
        TextSize = fontSize, TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center, TextTruncate = Enum.TextTruncate.AtEnd,
        ZIndex = 1004, ThemeTag = { TextColor3 = color or "Text" },
    }, parent)
end
local function button(parent, value, size, position, callback, color)
    local result = new("TextButton", {
        Text = value, Size = size, Position = position,
        FontFace = Font.new(Creator.Font, Enum.FontWeight.SemiBold), TextSize = 12,
        ZIndex = 1004, AutoButtonColor = true,
        ThemeTag = { BackgroundColor3 = color or "ElementBackground", TextColor3 = "Text" },
    }, parent)
    round(result, 8)
    result.Activated:Connect(callback)
    return result
end

function ActivePanel.new(window)
    local self = setmetatable({ Window = window, Pending = false, ShowAll = false }, ActivePanel)
    local overlay = new("TextButton", {
        Name = "NimbusActiveOverlay", Text = "", Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Color3.fromRGB(3, 6, 12), BackgroundTransparency = 0.48,
        AutoButtonColor = false, ZIndex = 1000, Visible = false,
    }, window.Parent)
    self.Overlay = overlay
    overlay.Activated:Connect(function() self:Hide() end)
    local panel = new("Frame", {
        Name = "ActiveFunctionsPanel", Size = UDim2.new(0.9, 0, 0.72, 0),
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
        Active = true, ZIndex = 1001, ThemeTag = { BackgroundColor3 = "Background" },
    }, overlay)
    self.Panel = panel
    round(panel, 14)
    new("UISizeConstraint", { MaxSize = Vector2.new(440, 470) }, panel)
    new("UIStroke", { Thickness = 1, Transparency = 0.42, ThemeTag = { Color = "Outline" } }, panel)
    local heading = new("Frame", { Size = UDim2.new(1, 0, 0, 54), BackgroundTransparency = 1, ZIndex = 1002 }, panel)
    label(heading, "ACTIVE FUNCTIONS", UDim2.new(1, -106, 0, 19), UDim2.fromOffset(18, 9), 13, Enum.FontWeight.Bold)
    self.Count = label(heading, "0 running", UDim2.new(1, -106, 0, 16), UDim2.fromOffset(18, 29), 11, Enum.FontWeight.Medium, "Placeholder")
    button(heading, "Close", UDim2.fromOffset(66, 28), UDim2.new(1, -82, 0, 13), function() self:Hide() end)
    new("Frame", {
        Size = UDim2.new(1, -28, 0, 1), Position = UDim2.fromOffset(14, 53),
        BackgroundTransparency = 0.65, ZIndex = 1003, ThemeTag = { BackgroundColor3 = "Outline" },
    }, panel)
    local searchWrap = new("Frame", {
        Size = UDim2.new(1, -28, 0, 36), Position = UDim2.fromOffset(14, 66),
        ZIndex = 1002, ThemeTag = { BackgroundColor3 = "ElementBackground" },
    }, panel)
    round(searchWrap, 9)
    new("UIStroke", { Thickness = 1, Transparency = 0.7, ThemeTag = { Color = "Outline" } }, searchWrap)
    label(searchWrap, "⌕", UDim2.fromOffset(20, 32), UDim2.fromOffset(12, 2), 19, Enum.FontWeight.Regular, "Placeholder")
    self.Search = new("TextBox", {
        Size = UDim2.new(1, -46, 1, 0), Position = UDim2.fromOffset(38, 0),
        BackgroundTransparency = 1, Text = "", PlaceholderText = "Search functions or tabs...",
        FontFace = Font.new(Creator.Font, Enum.FontWeight.Regular), TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 1004,
        ThemeTag = { TextColor3 = "Text", PlaceholderColor3 = "Placeholder" },
    }, searchWrap)
    self.Search:GetPropertyChangedSignal("Text"):Connect(function()
        if overlay.Visible then self:Render() end
    end)
    self.ActiveFilter = button(panel, "Active", UDim2.fromOffset(79, 28), UDim2.fromOffset(14, 112), function()
        self.ShowAll = false
        self:Render()
    end, "Primary")
    self.AllFilter = button(panel, "All", UDim2.fromOffset(62, 28), UDim2.fromOffset(99, 112), function()
        self.ShowAll = true
        self:Render()
    end)
    self.List = new("ScrollingFrame", {
        Size = UDim2.new(1, -28, 1, -202), Position = UDim2.fromOffset(14, 151),
        BackgroundTransparency = 1, ScrollBarThickness = 3,
        CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ZIndex = 1002, ThemeTag = { ScrollBarImageColor3 = "Outline" },
    }, panel)
    new("Frame", {
        Size = UDim2.new(1, -28, 0, 1), Position = UDim2.new(0, 14, 1, -47),
        BackgroundTransparency = 0.65, ZIndex = 1003, ThemeTag = { BackgroundColor3 = "Outline" },
    }, panel)
    button(panel, "Disable all", UDim2.fromOffset(100, 30), UDim2.new(1, -114, 1, -39), function()
        window.Activity:DisableAll()
    end)
    label(panel, "Select a switch to turn it off", UDim2.new(1, -128, 0, 30), UDim2.new(0, 17, 1, -39), 11, Enum.FontWeight.Regular, "Placeholder")
    self.Unsubscribe = window.Activity:Subscribe(function()
        if not overlay.Visible or self.Pending then return end
        self.Pending = true
        task.defer(function()
            self.Pending = false
            if self.Overlay and self.Overlay.Visible then self:Render() end
        end)
    end)
    return self
end

function ActivePanel:Render()
    local entries = self.Window.Activity:List(self.ShowAll)
    local query = string.lower(self.Search.Text or "")
    self.Count.Text = tostring(#self.Window.Activity:List()) .. " running"
    self.ActiveFilter.BackgroundTransparency = self.ShowAll and 0.5 or 0
    self.AllFilter.BackgroundTransparency = self.ShowAll and 0 or 0.5
    self.List:ClearAllChildren()
    new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, self.List)
    local matches = 0
    for _, entry in ipairs(entries) do
        local haystack = string.lower(tostring(entry.Title) .. " " .. tostring(entry.Path))
        if query == "" or string.find(haystack, query, 1, true) then
            matches += 1
            local row = new("Frame", {
                Size = UDim2.new(1, -5, 0, 53), LayoutOrder = matches, ZIndex = 1003,
                ThemeTag = { BackgroundColor3 = "ElementBackground" },
            }, self.List)
            round(row, 9)
            new("UIStroke", { Thickness = 1, Transparency = 0.86, ThemeTag = { Color = "Outline" } }, row)
            label(row, tostring(entry.Title), UDim2.new(1, -129, 0, 20), UDim2.fromOffset(11, 6), 12, Enum.FontWeight.SemiBold)
            label(row, tostring(entry.Path), UDim2.new(1, -129, 0, 16), UDim2.fromOffset(11, 28), 10, Enum.FontWeight.Regular, "Placeholder")
            button(row, "Go", UDim2.fromOffset(38, 27), UDim2.new(1, -102, 0.5, -14), function()
                self:Hide()
                self.Window:Open()
                if entry.Tab then
                    pcall(function()
                        if entry.Tab.Select then entry.Tab:Select() end
                        if entry.Tab.ScrollToTheElement then entry.Tab:ScrollToTheElement(entry.Index) end
                    end)
                end
            end)
            local toggle = button(row, "", UDim2.fromOffset(45, 24), UDim2.new(1, -55, 0.5, -12), function()
                entry.Object:Set(not entry.Enabled)
            end, entry.Enabled and "Primary" or "Outline")
            round(toggle, 12)
            local knob = new("Frame", {
                Size = UDim2.fromOffset(18, 18), Position = entry.Enabled and UDim2.fromOffset(24, 3) or UDim2.fromOffset(3, 3),
                BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 1005,
            }, toggle)
            round(knob, 9)
        end
    end
    if matches == 0 then
        local message = query ~= "" and "No functions match your search." or (self.ShowAll and "No functions found." or "No functions are enabled.")
        label(self.List, message, UDim2.new(1, -10, 0, 42), UDim2.fromOffset(6, 0), 12, Enum.FontWeight.Regular, "Placeholder")
    end
end

function ActivePanel:Show()
    self.Overlay.Visible = true
    self:Render()
end
function ActivePanel:Hide() self.Overlay.Visible = false end
function ActivePanel:Destroy()
    if self.Unsubscribe then self.Unsubscribe() end
    self.Overlay:Destroy()
    self.Overlay = nil
end
return ActivePanel
