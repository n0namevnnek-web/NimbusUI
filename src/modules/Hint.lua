local Creator = require("./Creator")
local New = Creator.New
local Hint = {}
local popups = setmetatable({}, {__mode = "k"})

local function popupFor(gui)
    local popup = popups[gui]
    if popup and popup.Parent then return popup end
    popup = New("Frame", {Name = "ControlHint", Parent = gui, Size = UDim2.fromOffset(280, 0),
        AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = Color3.fromRGB(29, 30, 33),
        BorderSizePixel = 0, Visible = false, ZIndex = 100})
    New("UICorner", {Parent = popup, CornerRadius = UDim.new(0, 9)})
    New("UIStroke", {Parent = popup, Color = Color3.fromRGB(83, 85, 91), Transparency = .35})
    New("UIPadding", {Parent = popup, PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 10),
        PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12)})
    local label = New("TextLabel", {Name = "HintText", Parent = popup, Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
        FontFace = Font.new(Creator.Font, Enum.FontWeight.Medium), TextSize = 13,
        TextColor3 = Color3.fromRGB(234, 235, 239), ZIndex = 101})
    popups[gui] = popup
    return popup
end

function Hint.Attach(title, text, gui)
    if type(text) ~= "string" or text == "" or not gui then return end
    local icon = New("TextButton", {Name = "HintIcon", Parent = title, Size = UDim2.fromOffset(17, 17),
        AnchorPoint = Vector2.new(0, .5), BackgroundColor3 = Color3.fromRGB(53, 55, 61),
        Text = "!", TextColor3 = Color3.fromRGB(225, 227, 232), TextSize = 12,
        FontFace = Font.new(Creator.Font, Enum.FontWeight.Bold), BorderSizePixel = 0, AutoButtonColor = false})
    New("UICorner", {Parent = icon, CornerRadius = UDim.new(1, 0)})
    local function place()
        icon.Position = UDim2.new(0, math.max(0, math.min(title.TextBounds.X + 6, title.AbsoluteSize.X - 18)), .5, 0)
    end
    place()
    title:GetPropertyChangedSignal("TextBounds"):Connect(place)
    title:GetPropertyChangedSignal("AbsoluteSize"):Connect(place)
    local serial, current = 0, nil
    local function hide()
        serial += 1
        if current and current.Parent then current.Visible = false end
        current = nil
    end
    local function show()
        if not icon.Parent then return end
        current = popupFor(gui)
        current.HintText.Text = text
        local pos = icon.AbsolutePosition
        local camera = workspace.CurrentCamera
        local viewport = camera and camera.ViewportSize or Vector2.new(800, 600)
        local height = math.max(50, current.AbsoluteSize.Y)
        current.Position = UDim2.fromOffset(math.clamp(pos.X, 4, math.max(4, viewport.X - 284)),
            math.clamp(pos.Y + 23, 4, math.max(4, viewport.Y - height - 4)))
        current.Visible = true
    end
    icon.MouseEnter:Connect(function()
        serial += 1
        local id = serial
        task.delay(.25, function() if serial == id then show() end end)
    end)
    icon.MouseLeave:Connect(hide)
    icon.Activated:Connect(function() if current then hide() else show() end end)
    icon.Destroying:Connect(hide)
end
return Hint
