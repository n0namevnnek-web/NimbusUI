local HttpService = game:GetService("HttpService")
local Parsers = require("../config/Init").Parser
local Profiles = {}
Profiles.__index = Profiles

local function validName(name)
    return type(name) == "string" and #name > 0 and #name <= 48
        and not name:find("^%s") and not name:find("%s$")
end

function Profiles.new(window, wind)
    local folder = tostring(window.Folder or window.Title or "Default"):gsub("[^%w_-]", "_"):sub(1, 80)
    local self = setmetatable({
        Window = window, Wind = wind, Elements = {}, Data = {}, Loaded = false,
        Path = "NimbusUI/Profiles/" .. folder .. ".json",
        Persistent = type(readfile) == "function" and type(writefile) == "function"
            and type(isfile) == "function" and type(makefolder) == "function" and type(isfolder) == "function",
    }, Profiles)
    return self
end

function Profiles:EnsureLoaded()
    if self.Loaded then return end
    self.Loaded = true
    if self.Persistent then
        local ok, data = pcall(function()
            if isfile(self.Path) then return HttpService:JSONDecode(readfile(self.Path)) end
            return {}
        end)
        if ok and type(data) == "table" then self.Data = data end
    end
end

function Profiles:Register(config, object)
    if config.TrackProfile == false or not Parsers[object.__type] then return end
    local base = tostring(config.Flag or ((config.Tab and config.Tab.Title or "Main") .. "/" .. tostring(config.Title or object.__type)))
    local key, suffix = base, 1
    while self.Elements[key] do suffix += 1; key = base .. "#" .. suffix end
    self.Elements[key] = object
end

function Profiles:Persist()
    if not self.Persistent then return true, "Session only" end
    local ok, err = pcall(function()
        if not isfolder("NimbusUI") then makefolder("NimbusUI") end
        if not isfolder("NimbusUI/Profiles") then makefolder("NimbusUI/Profiles") end
        writefile(self.Path, HttpService:JSONEncode(self.Data))
    end)
    return ok, ok and "Saved to disk" or tostring(err)
end

function Profiles:Save(name)
    self:EnsureLoaded()
    if not validName(name) then return false, "Use a name of 1–48 characters without outer spaces" end
    local data = { Elements = {}, UI = {
        Theme = self.Wind.Theme and self.Wind.Theme.Name,
        Transparent = self.Window.Transparent,
        Transparency = self.Wind.TransparencyValue,
        BackgroundTransparency = self.Window.BackgroundImageTransparency,
    } }
    for key, object in pairs(self.Elements) do
        local ok, value = pcall(Parsers[object.__type].Save, object)
        if ok then data.Elements[key] = value end
    end
    local previous = self.Data[name]
    self.Data[name] = data
    local ok, message = self:Persist()
    if not ok then self.Data[name] = previous end
    return ok, message
end

function Profiles:Load(name)
    self:EnsureLoaded()
    local data = self.Data[name]
    if type(data) ~= "table" or type(data.Elements) ~= "table" then return false, "Profile not found" end
    local ui = data.UI or {}
    if ui.Theme then self.Wind:SetTheme(ui.Theme) end
    if type(ui.Transparency) == "number" then self.Wind.TransparencyValue = math.clamp(ui.Transparency, 0, 0.9) end
    if type(ui.Transparent) == "boolean" then self.Window:ToggleTransparency(ui.Transparent) end
    if type(ui.BackgroundTransparency) == "number" then
        self.Window:SetBackgroundImageTransparency(math.clamp(ui.BackgroundTransparency, 0, 1))
    end
    local failed = 0
    for key, value in pairs(data.Elements) do
        local object = self.Elements[key]
        local parser = object and Parsers[object.__type]
        if parser and type(value) == "table" and value.__type == object.__type then
            if not pcall(parser.Load, object, value) then failed += 1 end
        end
    end
    return true, failed > 0 and ("Loaded with " .. failed .. " errors") or "Profile loaded"
end

function Profiles:Delete(name)
    self:EnsureLoaded()
    if not self.Data[name] then return false, "Profile not found" end
    local previous = self.Data[name]
    self.Data[name] = nil
    local ok, message = self:Persist()
    if not ok then self.Data[name] = previous end
    return ok, message
end

function Profiles:Names()
    self:EnsureLoaded()
    local names = {}
    for name in pairs(self.Data) do table.insert(names, name) end
    table.sort(names)
    return names
end

return Profiles
