local Activity = {}
Activity.__index = Activity

function Activity.new()
    return setmetatable({ Entries = {}, ByObject = {}, Listeners = {}, NextId = 0, EnabledCount = 0 }, Activity)
end

function Activity:GetCount()
    return self.EnabledCount
end

function Activity:Emit()
    for _, callback in ipairs(self.Listeners) do
        local ok, err = pcall(callback)
        if not ok then warn("[NimbusUI] " .. tostring(err)) end
    end
end

function Activity:Subscribe(callback)
    table.insert(self.Listeners, callback)
    return function()
        local index = table.find(self.Listeners, callback)
        if index then table.remove(self.Listeners, index) end
    end
end

function Activity:Register(object, config)
    if config.TrackActive == false then return end
    self.NextId += 1
    local tab = config.Tab
    local entry = {
        Object = object,
        Title = config.Title or "Toggle",
        Path = config.ActivityPath or (tab and tab.Title) or "Main",
        Tab = tab,
        Index = config.Index,
        Id = self.NextId,
        Enabled = object.Value == true,
    }
    self.ByObject[object] = entry
    table.insert(self.Entries, entry)
    if entry.Enabled then self.EnabledCount += 1 end
    self:Emit()
end

function Activity:Update(object, value)
    local entry = self.ByObject[object]
    if entry and entry.Enabled ~= (value == true) then
        entry.Enabled = value == true
        self.EnabledCount += entry.Enabled and 1 or -1
        self:Emit()
    end
end

function Activity:List(includeDisabled)
    local result = {}
    for _, entry in ipairs(self.Entries) do
        if entry.Enabled or includeDisabled then table.insert(result, entry) end
    end
    return result
end

function Activity:DisableAll()
    for _, entry in ipairs(self:List()) do
        entry.Object:Set(false, true)
    end
end

return Activity
