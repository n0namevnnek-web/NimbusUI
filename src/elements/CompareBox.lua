local Creator = require("../modules/Creator")
local New = Creator.New
local Element = {}

function Element:New(config)
    local rows = config.Rows or {}
    local columns = config.Columns or {"Free", "Premium"}
    local root = New("Frame", {
        Name = "CompareBox", Parent = config.Parent, LayoutOrder = config.Index,
        Size = UDim2.new(1, 0, 0, 42 + (#rows + 1) * 30),
        BackgroundColor3 = Color3.fromRGB(30, 30, 32), BackgroundTransparency = 0.16,
        BorderSizePixel = 0, ClipsDescendants = true,
    })
    New("UICorner", {Parent = root, CornerRadius = UDim.new(0, 10)})
    New("UIStroke", {Parent = root, Color = Color3.fromRGB(90, 90, 94), Transparency = 0.65})
    local function label(text, x, width, y, height, bold, left, muted)
        return New("TextLabel", {
            Parent = root, BackgroundTransparency = 1, Text = tostring(text or ""),
            Position = UDim2.new(x, 0, 0, y), Size = UDim2.new(width, 0, 0, height),
            FontFace = Font.new(Creator.Font, bold and Enum.FontWeight.SemiBold or Enum.FontWeight.Regular),
            TextSize = bold and 13 or 12, TextColor3 = muted and Color3.fromRGB(165, 165, 171) or Color3.fromRGB(239, 239, 242),
            TextXAlignment = left and Enum.TextXAlignment.Left or Enum.TextXAlignment.Center,
            TextTruncate = Enum.TextTruncate.AtEnd,
        })
    end
    local title = label(config.Title or "Compare benefits", 0, 1, 3, 35, true, true, false)
    title.Position = UDim2.fromOffset(12, 3)
    title.Size = UDim2.new(1, -24, 0, 35)
    local function line(y)
        New("Frame", {Parent = root, Position = UDim2.new(0, 12, 0, y), Size = UDim2.new(1, -24, 0, 1),
            BorderSizePixel = 0, BackgroundColor3 = Color3.fromRGB(75, 75, 80), BackgroundTransparency = 0.55})
    end
    local function row(values, y, header)
        local a = label(values[1], 0, .50, y, 30, header, true, header)
        a.Position = UDim2.new(0, 12, 0, y); a.Size = UDim2.new(.50, -14, 0, 30)
        a.TextWrapped = true
        a.TextTruncate = Enum.TextTruncate.None
        label(values[2], .50, .25, y, 30, header, false, header or values[2] == "No")
        label(values[3], .75, .25, y, 30, header, false, header or values[3] == "No")
    end
    line(38)
    row({config.FeatureTitle or "Feature", columns[1], columns[2]}, 39, true)
    for i, values in ipairs(rows) do
        local y = 39 + i * 30
        line(y); row(values, y, false)
    end
    return "CompareBox", {__type = "CompareBox", Title = config.Title, ElementFrame = root,
        SetVisible = function(_, visible) root.Visible = visible == true end,
        Destroy = function() root:Destroy() end}
end

return Element
