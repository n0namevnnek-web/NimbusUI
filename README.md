# NimbusUI

Performance-oriented WindUI fork with an activity panel, named setting profiles and a Discord community card. Based on [WindUI](https://github.com/Footagesus/WindUI) by Footagesus under MIT. Icon packs come from [Footagesus/Icons](https://github.com/Footagesus/Icons), also MIT. Original licenses are included.

## Load

```lua
local WindUI = loadstring(game:HttpGet(
    "https://raw.githubusercontent.com/n0namevnnek-web/NimbusUI/refs/heads/main/NimbusUI.lua"
))()
```

The returned object retains the WindUI API. See [Example.lua](Example.lua) for the window setup, open button and Control Center. [CompatibilityExample.lua](CompatibilityExample.lua) demonstrates native controls and OasisUI and MacLib style calls.

## Compatibility

Windows accept `Tab` and `AddTab`. Tabs and sections support `Section`, `AddSection`, `Module` and the common `Toggle`, `Dropdown`, `Slider`, `Input`, `Button`, `Paragraph`, `Colorpicker` and `Keybind` methods. The `Add*` methods accept MacLib flag and options arguments. Controls expose common methods such as `SetValue`, `SetVisible`, `SetLocked`, `SetValues` for dropdowns and `SetContent` for paragraphs. Discord cards and window visibility controls are also supported.

Compatibility covers the listed calls. Specialized OasisUI panels, screen buttons, and library-specific configuration formats are not interchangeable. Media boxes currently display their title and description as a paragraph.

## Control Center

```lua
Window:CreateControlCenter({
    Discord = {
        Name = "Community",
        Description = "Updates and support.",
        Invite = "https://discord.gg/YOUR_INVITE",
    },
    EditDiscordInvite = false,
    Topbar = true,
})
```

The center provides an active-functions page in the window's content area with search, Active/All filters, grouped switches, Disable all, and navigation to the originating tab. It also includes named profiles, theme and transparency settings, and a Discord invite card. Click the topbar activity button again to close the page. Use `Window:ToggleActive()`, `Window:ShowActive()` or `Window:HideActive()` directly. No polling loop is used.

The active page shares the window background and its image/video by default. Set `ActiveStyle` in `CreateControlCenter`, or call `Window:SetActiveStyle({ BackgroundColor = color, BackgroundTransparency = 0.35, FieldColor = color, RowColor = color, SwitchColor = color, TextColor = color })` for a custom tint. Set `BackgroundTransparency = 1` to remove the tint.

Controls support conditional visibility and locking. For example, `input:DependsOn(toggle)` shows an input when the toggle is on. Pass a predicate as the second argument and `"Lock"` as the third to lock instead of hide. `OnChanged` returns a connection with `Disconnect`.

Dropdown options can be strings or tables with `Title` and `Icon`, `Image`, `ImageId` or `GameImage`. Asset IDs and Roblox thumbnail URIs appear in the menu and on the selected item. Use `rbxthumb://type=GameIcon&id=UNIVERSE_ID&w=150&h=150` for a game icon.

## Discord card

The compact card has a banner, rounded avatar, server name, online/member counts and an optional **Copy Invite** button. Counts are approximate and fetched once from Discord asynchronously. If the request fails, configured fallback values are shown when available.

```lua
Window:CreateControlCenter({
    Discord = {
        Name = "NNVN Hub | Support 70+ Games",
        Invite = "https://discord.gg/GXxVru4mP",
        Icon = "rbxassetid://116357861827177",
        -- Banner = "rbxassetid://123456789",
        BannerColor = Color3.fromRGB(55, 55, 55),
        BackgroundColor = Color3.fromRGB(29, 29, 29),
        TextColor = Color3.fromRGB(245, 245, 245),
        MutedColor = Color3.fromRGB(180, 180, 180),
        ButtonColor = Color3.fromRGB(48, 48, 48),
        ShowCopyButton = true,
        FetchStats = true,
        -- Online = 505, Members = 5716,
    },
})
```

For a standalone card, call `local card = Tab:DiscordBox({ Name = "Community", Invite = "https://discord.gg/YOUR_INVITE", Icon = "rbxassetid://123456789" })`. Use `card:SetInvite(url)` or `card:Refresh()` to update it. Set `FetchStats = false` to disable network requests. Copying requires the executor's clipboard API. If unavailable, the invite appears in a notification.

Toggles are tracked automatically. Set `ActivityPath` for a descriptive location or `TrackActive = false` to exclude a toggle. Set `TrackProfile = false` to exclude a control from profiles. Give settings stable `Flag` values so profiles remain compatible when titles change.

```lua
Window:ShowActive()
Window:HideActive()
Window.Activity:DisableAll()
Window.Profiles:Save("Default")
Window.Profiles:Load("Default")
```

Profiles include supported toggle, slider, input, dropdown, keybind and color settings plus theme and transparency. They persist under `NimbusUI/Profiles/` when file APIs are available. Otherwise they last for the current session. Loading is explicit and may invoke feature callbacks.

## Transparency and open button

Set `Transparent = true` in `CreateWindow` and adjust `WindUI.TransparencyValue` from 0 to 0.9. `BackgroundImageTransparency` controls the separate background image. Use `Window:SetBackgroundTransparency(0.4)` to change the window effect at runtime. Acrylic is optional and can cost GPU time.

Use `Window:EditOpenButton({ OnlyMobile = false, Enabled = true, Draggable = true, ... })` to show the built-in button when the window is closed on desktop and mobile. The complete configuration is in the example.

## Builds

- `NimbusUI.lua` includes the Lucide icon pack and is recommended for faster loading.
- `NimbusUI.full.lua` adds Solar, Craft, Geist, SF Symbols and Gravity. Packs initialize on demand.

Both builds avoid startup icon HTTP requests, avoid repeatedly updating all fonts, and reduce work during dragging, sliders and hover. Background URLs and optional assets can still require network access.

## Build from source

Install Node.js and Darklua 0.19.0, then run `node build-performance.cjs`. Set `DARKLUA` to the executable path if it is not on PATH.
