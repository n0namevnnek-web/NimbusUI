local ActivePanel = {}
ActivePanel.__index = ActivePanel

local function make(class, properties, parent)
    local object = Instance.new(class)
    for key, value in pairs(properties) do object[key] = value end
    object.Parent = parent
    return object
end
local function round(parent, radius)
    make("UICorner", { CornerRadius = UDim.new(0, radius) }, parent)
end
local function label(parent, text, size, position, font, color)
    return make("TextLabel", {
        Text = text, Size = size, Position = position, BackgroundTransparency = 1,
        TextColor3 = color or Color3.fromRGB(232, 236, 243), TextSize = 14,
        Font = font or Enum.Font.Gotham, TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
    }, parent)
end
local function button(parent, text, size, position, callback, color)
    local b = make("TextButton", {
        Text = text, Size = size, Position = position, AutoButtonColor = true,
        BackgroundColor3 = color or Color3.fromRGB(46, 53, 65), TextColor3 = Color3.fromRGB(240, 243, 248),
        Font = Enum.Font.GothamMedium, TextSize = 12, BorderSizePixel = 0,
    }, parent)
    round(b, 8)
    b.Activated:Connect(callback)
    return b
end

function ActivePanel.new(window)
    local self = setmetatable({ Window = window, Pending = false, ShowAll = false }, ActivePanel)
    local overlay = make("TextButton", {
        Name = "NimbusActiveOverlay", Text = "", Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Color3.fromRGB(5, 8, 14), BackgroundTransparency = 0.4,
        BorderSizePixel = 0, AutoButtonColor = false, ZIndex = 1000, Visible = false,
    }, window.Parent)
    self.Overlay = overlay
    overlay.Activated:Connect(function() self:Hide() end)
    local panel = make("Frame", {
        Name = "Panel", Size = UDim2.fromScale(0.8, 0.7), AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = Color3.fromRGB(24, 29, 38),
        BorderSizePixel = 0, Active = true, ZIndex = 1001,
    }, overlay)
    round(panel, 16)
    make("UISizeConstraint", { MaxSize = Vector2.new(500, 520) }, panel)
    make("UIStroke", { Color = Color3.fromRGB(75, 86, 102), Transparency = 0.25, Thickness = 1 }, panel)
    self.Title = label(panel, "Active functions", UDim2.new(1, -100, 0, 28), UDim2.fromOffset(18, 13), Enum.Font.GothamBold)
    self.Title.TextSize = 17
    label(panel, "Manage enabled toggles", UDim2.new(1, -35, 0, 22), UDim2.fromOffset(18, 42), nil, Color3.fromRGB(151, 162, 179))
    button(panel, "Close", UDim2.fromOffset(62, 30), UDim2.new(1, -78, 0, 16), function() self:Hide() end)
    button(panel, "Disable all", UDim2.fromOffset(95, 30), UDim2.new(1, -111, 1, -40), function()
        window.Activity:DisableAll()
    end, Color3.fromRGB(103, 49, 55))
    self.Filter = button(panel, "Show all", UDim2.fromOffset(84, 30), UDim2.new(0, 16, 1, -40), function()
        self.ShowAll = not self.ShowAll
        self.Filter.Text = self.ShowAll and "Active only" or "Show all"
        self:Render()
    end)
    self.List = make("ScrollingFrame", {
        Size = UDim2.new(1, -32, 1, -112), Position = UDim2.fromOffset(16, 72),
        BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3,
        CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
    }, panel)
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
    self.List:ClearAllChildren()
    local entries = self.Window.Activity:List(self.ShowAll)
    self.Title.Text = "Active functions · " .. #self.Window.Activity:List()
    make("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, self.List)
    if #entries == 0 then
        label(self.List, "No functions are enabled.", UDim2.new(1, -8, 0, 40), UDim2.fromOffset(4, 0), nil, Color3.fromRGB(151, 162, 179))
    end
    for i, entry in ipairs(entries) do
        local row = make("Frame", {
            Size = UDim2.new(1, -5, 0, 52), BackgroundColor3 = Color3.fromRGB(34, 40, 51),
            BorderSizePixel = 0, LayoutOrder = i,
        }, self.List)
        round(row, 10)
        label(row, entry.Title, UDim2.new(1, -132, 0, 22), UDim2.fromOffset(10, 5), Enum.Font.GothamMedium)
        local path = label(row, entry.Path, UDim2.new(1, -132, 0, 19), UDim2.fromOffset(10, 27), nil, Color3.fromRGB(151, 162, 179))
        path.TextSize = 11
        button(row, "Go", UDim2.fromOffset(38, 28), UDim2.new(1, -112, 0.5, -14), function()
            self:Hide()
            self.Window:Open()
            if entry.Tab then
                pcall(function()
                    if entry.Tab.Select then entry.Tab:Select() end
                    if entry.Tab.ScrollToTheElement then entry.Tab:ScrollToTheElement(entry.Index) end
                end)
            end
        end)
        button(row, entry.Enabled and "Off" or "On", UDim2.fromOffset(43, 28), UDim2.new(1, -53, 0.5, -14), function()
            entry.Object:Set(not entry.Enabled)
        end, entry.Enabled and Color3.fromRGB(103, 49, 55) or Color3.fromRGB(38, 94, 76))
    end
end

function ActivePanel:Show()
    self:Render()
    self.Overlay.Visible = true
end
function ActivePanel:Hide() self.Overlay.Visible = false end
function ActivePanel:Destroy()
    if self.Unsubscribe then self.Unsubscribe() end
    self.Overlay:Destroy()
    self.Overlay = nil
end
return ActivePanel
