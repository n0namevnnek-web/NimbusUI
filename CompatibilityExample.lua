-- NimbusUI native, OasisUI and MacLib style controls in one window.
local UI = loadstring(game:HttpGet(
    "https://raw.githubusercontent.com/n0namevnnek-web/NimbusUI/refs/heads/main/NimbusUI.lua"
))()

local window = UI:CreateWindow({
    Title = "NNVN Hub", Author = "Compatibility example", Theme = "Obsidian",
    Icon = "rbxassetid://116357861827177", Folder = "NimbusCompatibilityExample",
    Size = UDim2.fromOffset(760, 500), Transparent = true,
    BackgroundImage = "", BackgroundImageTransparency = 0.7,
    User = { Enabled = true, Anonymous = true }, OpenButton = false,
})

local native = window:Tab({ Title = "WindUI", Icon = "house" })
native:Section({ Title = "Native controls", Opened = true })
native:Toggle({ Title = "Example toggle", Flag = "NativeToggle", Value = false, Callback = print })
native:Dropdown({ Title = "Selection", Values = { "A", "B" }, Value = "A", Callback = print })
native:Slider({ Title = "Value", Value = { Min = 0, Max = 100, Default = 50 }, Callback = print })
native:Input({ Title = "Text", Placeholder = "Type here", Callback = print })
native:Button({ Title = "Notify", Callback = function() UI:Notify({ Title = "Example", Content = "Hello", Duration = 3 }) end })
native:Paragraph({ Title = "Information", Desc = "Native WindUI style controls" })
native:Keybind({ Title = "Keybind", Value = Enum.KeyCode.F, Callback = print })
native:Colorpicker({ Title = "Color", Default = Color3.fromRGB(120, 160, 220), Callback = print })

local tab = window:AddTab({ Title = "MacLib / OasisUI", Icon = "sliders-horizontal" })
local module = tab:Module({ Title = "Example module", Flag = "DemoModule", Default = false, Callback = print })
module:Dropdown({ Title = "Mode", Values = { "A", "B" }, Value = "A", Callback = print })
local section = tab:AddSection({ Title = "Compatible controls" })
local toggle = section:AddToggle("DemoToggle", { Title = "Toggle", Default = false, Callback = print })
local conditional = section:AddInput("ConditionalInput", {
    Title = "Visible when enabled", Placeholder = "Enter text", Callback = print,
})
conditional:DependsOn(toggle)
local conditionalChoice = section:AddDropdown("ConditionalChoice", {
    Title = "Conditional choice", Values = { "Fast", "Medium", "Slow" }, Default = "Fast", Callback = print,
})
conditionalChoice:DependsOn(toggle)
local gameImage = "rbxthumb://type=GameIcon&id=" .. tostring(game.GameId) .. "&w=150&h=150"
section:AddDropdown("Images", {
    Title = "Image options", Default = "NNVN", Search = true, Callback = print,
    Values = {
        { Title = "NNVN", Icon = "rbxassetid://116357861827177" },
        { Title = "Current game", Image = gameImage },
    },
})
local dropdown = section:AddDropdown("DemoDropdown", {
    Title = "Multiple selection", Values = { "Hand", "Defense", "Skill" },
    Default = { "Hand" }, Multi = true, Search = true, Callback = print,
})
section:AddSlider("DemoSlider", { Title = "Speed", Min = 1, Max = 100, Default = 30, Callback = print })
section:AddInput("DemoInput", { Title = "Input", Placeholder = "Enter text", Callback = print })
section:AddColorpicker("DemoColor", { Title = "Color", Default = Color3.new(1, 1, 1), Callback = print })
local paragraph = section:AddParagraph({ Title = "Status", Content = "Ready" })
section:AddButton({ Title = "Update controls", Callback = function()
    toggle:SetValue(true)
    dropdown:SetValues({ "Hand", "Defense", "Skill", "Support" })
    paragraph:SetContent("Updated")
end })
section:AddDiscordBox("Community", {
    Title = "NNVN Hub", Icon = "rbxassetid://116357861827177",
    Invite = "https://discord.gg/GXxVru4mP", ButtonText = "Copy Invite",
})

window:CreateControlCenter({
    Title = "Control Center", Topbar = true,
    ActiveStyle = { BackgroundColor = Color3.fromRGB(22, 22, 22), RowColor = Color3.fromRGB(33, 33, 33),
        SwitchColor = Color3.fromRGB(205, 205, 205) },
    Discord = { Name = "NNVN Hub", Invite = "https://discord.gg/GXxVru4mP", Icon = "rbxassetid://116357861827177",
        BannerColor = Color3.fromRGB(55, 55, 55), BackgroundColor = Color3.fromRGB(29, 29, 29),
        TextColor = Color3.fromRGB(245, 245, 245), ButtonColor = Color3.fromRGB(48, 48, 48) },
})
tab:Select()
