local WindUI = loadstring(game:HttpGet(
    "https://raw.githubusercontent.com/n0namevnnek-web/NimbusUI/refs/heads/main/NimbusUI.lua"
))()

-- 0 is opaque; higher values reveal more of the game.
WindUI.TransparencyValue = 0.25

local Window = WindUI:CreateWindow({
    Title = "WindUI Demo",
    Icon = "rbxassetid://138952058031836",
    Author = "UI Example",
    Folder = "WindUIDemo",
    Size = UDim2.fromOffset(650, 430),
    MinSize = Vector2.new(450, 250),
    MaxSize = Vector2.new(850, 560),
    Transparent = true,
    Theme = "Dark",
    Background = "", -- Or "rbxassetid://YOUR_IMAGE_ID"
    Resizable = true,
    SideBarWidth = 200,
    BackgroundImageTransparency = 0.4,
    HideSearchBar = false,
    ScrollBarEnabled = false,
    User = { Enabled = true, Anonymous = true },
})

Window:EditOpenButton({
    Title = "Open Menu",
    Icon = "rbxassetid://138952058031836",
    CornerRadius = UDim.new(0, 10),
    StrokeThickness = 1.5,
    Color = ColorSequence.new(Color3.fromHex("0A1128"), Color3.fromHex("1E90FF")),
    OnlyMobile = false,
    Enabled = true,
    Draggable = true,
})

local Main = Window:Tab({ Title = "Main", Icon = "house" })
Main:Toggle({
    Title = "Example feature",
    Flag = "ExampleFeature",
    ActivityPath = "Main / Example feature",
    Value = false,
    Callback = function(enabled)
        print("Example feature:", enabled)
    end,
})
Main:Slider({
    Title = "Example value",
    Flag = "ExampleValue",
    Value = { Min = 0, Max = 100, Default = 50 },
    Callback = function(value) print("Example value:", value) end,
})

Window:CreateControlCenter({
    Title = "Control Center",
    Discord = {
        Name = "NNVN Hub | Support 70+ Games",
        Icon = "rbxassetid://116357861827177",
        Invite = "https://discord.gg/GXxVru4mP",
        Game = "ROBLOX",
        Tag = "Roblox Script",
        FetchStats = true,
    },
    EditDiscordInvite = false,
    Topbar = true,
})
