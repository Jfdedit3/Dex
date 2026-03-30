--[[
    Dex Modernized - Properties
]]

local Main, Lib, Apps, Settings
local env, service

local Explorer

local function initDeps(data)
    Main = data.Main
    Lib = data.Lib
    Apps = data.Apps
    Settings = data.Settings
    env = data.env
    service = data.service
end

local function initAfterMain(apps)
    Explorer = apps.Explorer
end

local function main()
    local Properties = {}
    Properties.CurrentObject = nil
    Properties.GuiElems = {}
    Properties.Rows = {}
    Properties.LiveConnections = {}

    local COMMON_PROPS = {
        {"Identity", {
            "Name",
            "ClassName",
            "Parent",
        }},
        {"Transform", {
            "Position",
            "Orientation",
            "Size",
            "CFrame",
            "Anchored",
            "CanCollide",
            "Transparency",
        }},
        {"Appearance", {
            "Color",
            "Material",
            "BrickColor",
            "Text",
            "TextColor3",
            "BackgroundColor3",
            "Image",
            "Texture",
        }},
        {"Data", {
            "Value",
            "Enabled",
            "Disabled",
            "WalkSpeed",
            "JumpPower",
            "Health",
            "MaxHealth",
            "SoundId",
            "Volume",
            "PlaybackSpeed",
        }}
    }

    local function clearConnections()
        for _, conn in ipairs(Properties.LiveConnections) do
            conn:Disconnect()
        end
        table.clear(Properties.LiveConnections)
    end

    local function safeGet(obj, prop)
        local ok, value = pcall(function()
            return obj[prop]
        end)
        if ok then
            return true, value
        end
        return false, nil
    end

    local function safeSet(obj, prop, value)
        return pcall(function()
            obj[prop] = value
        end)
    end

    local function parseLike(valueText, currentValue)
        local currentType = typeof(currentValue)
        if currentType == "string" then
            return valueText
        elseif currentType == "number" then
            return tonumber(valueText)
        elseif currentType == "boolean" then
            local lowered = string.lower(valueText)
            if lowered == "true" then
                return true
            elseif lowered == "false" then
                return false
            end
        elseif currentType == "Color3" then
            local r, g, b = string.match(valueText, "^%s*(%d+)%s*,%s*(%d+)%s*,%s*(%d+)%s*$")
            r, g, b = tonumber(r), tonumber(g), tonumber(b)
            if r and g and b then
                return Color3.fromRGB(r, g, b)
            end
        elseif currentType == "Vector3" then
            local x, y, z = string.match(valueText, "^%s*([%-%d%.]+)%s*,%s*([%-%d%.]+)%s*,%s*([%-%d%.]+)%s*$")
            x, y, z = tonumber(x), tonumber(y), tonumber(z)
            if x and y and z then
                return Vector3.new(x, y, z)
            end
        elseif currentType == "Vector2" then
            local x, y = string.match(valueText, "^%s*([%-%d%.]+)%s*,%s*([%-%d%.]+)%s*$")
            x, y = tonumber(x), tonumber(y)
            if x and y then
                return Vector2.new(x, y)
            end
        elseif currentType == "BrickColor" then
            local ok, result = pcall(function()
                return BrickColor.new(valueText)
            end)
            if ok then
                return result
            end
        end
        return nil
    end

    local function renderPropertyRow(parent, propName, value, readonly)
        local row = Lib.CreateRow(parent, 38)

        local nameLabel = Instance.new("TextLabel")
        nameLabel.Parent = row
        nameLabel.BackgroundTransparency = 1
        nameLabel.Position = UDim2.fromOffset(12, 0)
        nameLabel.Size = UDim2.new(0.36, 0, 1, 0)
        nameLabel.Font = Enum.Font.GothamMedium
        nameLabel.Text = propName
        nameLabel.TextXAlignment = Enum.TextXAlignment.Left
        nameLabel.TextColor3 = Settings.Theme.Text
        nameLabel.TextSize = 13

        local valueBox = Instance.new("TextBox")
        valueBox.Parent = row
        valueBox.BackgroundColor3 = Settings.Theme.Surface
        valueBox.BorderSizePixel = 0
        valueBox.Position = UDim2.new(0.36, 8, 0.5, -12)
        valueBox.Size = UDim2.new(0.64, -20, 0, 24)
        valueBox.Font = Enum.Font.Gotham
        valueBox.Text = Lib.FormatValue(value, Settings.Properties.NumberRounding)
        valueBox.TextColor3 = readonly and Settings.Theme.MutedText or Settings.Theme.Text
        valueBox.TextSize = 12
        valueBox.ClearTextOnFocus = false
        valueBox.TextXAlignment = Enum.TextXAlignment.Left
        valueBox.PlaceholderColor3 = Settings.Theme.PlaceholderText
        local corner = Instance.new("UICorner")
        corner.Parent = valueBox
        corner.CornerRadius = UDim.new(0, 8)

        if readonly then
            valueBox.Active = false
            valueBox.TextEditable = false
        else
            valueBox.FocusLost:Connect(function(enterPressed)
                if not enterPressed or not Properties.CurrentObject then
                    valueBox.Text = Lib.FormatValue(value, Settings.Properties.NumberRounding)
                    return
                end

                local parsed = parseLike(valueBox.Text, value)
                if parsed == nil then
                    valueBox.Text = Lib.FormatValue(value, Settings.Properties.NumberRounding)
                    return
                end

                local ok = safeSet(Properties.CurrentObject, propName, parsed)
                if ok then
                    Properties.ShowObject(Properties.CurrentObject)
                else
                    valueBox.Text = Lib.FormatValue(value, Settings.Properties.NumberRounding)
                end
            end)
        end
    end

    function Properties.BuildVisibleProps(obj)
        local sections = {}

        for _, group in ipairs(COMMON_PROPS) do
            local sectionName, propNames = group[1], group[2]
            local rows = {}
            for _, propName in ipairs(propNames) do
                local ok, value = safeGet(obj, propName)
                if ok then
                    rows[#rows + 1] = {Name = propName, Value = value}
                end
            end
            if #rows > 0 then
                sections[#sections + 1] = {Name = sectionName, Rows = rows}
            end
        end

        return sections
    end

    function Properties.ShowObject(obj)
        Properties.CurrentObject = obj
        clearConnections()

        local list = Properties.GuiElems.List
        list:ClearAllChildren()
        local layout = Instance.new("UIListLayout")
        layout.Parent = list
        layout.Padding = UDim.new(0, 8)

        if not obj then
            local label = Instance.new("TextLabel")
            label.Parent = list
            label.BackgroundTransparency = 1
            label.Size = UDim2.new(1, 0, 0, 30)
            label.Font = Enum.Font.Gotham
            label.Text = "Select an object in Explorer"
            label.TextColor3 = Settings.Theme.MutedText
            label.TextSize = 14
            return
        end

        local header = Instance.new("TextLabel")
        header.Parent = list
        header.BackgroundTransparency = 1
        header.Size = UDim2.new(1, 0, 0, 24)
        header.Font = Enum.Font.GothamBold
        header.Text = obj:GetFullName()
        header.TextColor3 = Settings.Theme.Text
        header.TextSize = 14
        header.TextXAlignment = Enum.TextXAlignment.Left

        local sections = Properties.BuildVisibleProps(obj)
        for _, section in ipairs(sections) do
            local sectionLabel = Lib.CreateSectionLabel(list, section.Name)
            sectionLabel.Size = UDim2.new(1, 0, 0, 18)

            for _, row in ipairs(section.Rows) do
                local readonly = row.Name == "ClassName" or row.Name == "Parent"
                renderPropertyRow(list, row.Name, row.Value, readonly)
            end
        end

        if Settings.Properties.LiveRefresh then
            local conn = obj.Changed:Connect(function()
                if Properties.CurrentObject == obj and Properties.Window:IsVisible() then
                    Properties.ShowObject(obj)
                end
            end)
            table.insert(Properties.LiveConnections, conn)
        end
    end

    function Properties.BindExplorer(explorer)
        Explorer = explorer
    end

    function Properties.Init()
        local window = Lib.Window.new()
        window:SetTitle("Properties")
        window:SetSize(430, 560)
        Properties.Window = window

        local toolbar = Instance.new("Frame")
        toolbar.Parent = window.Content
        toolbar.BackgroundTransparency = 1
        toolbar.Size = UDim2.new(1, 0, 0, 34)

        local _, searchBox = Lib.CreateSearchBox(toolbar, "Jump using Explorer selection")
        searchBox.TextEditable = false
        searchBox.Text = "Properties mirror the selected object"
        searchBox.Size = UDim2.new(1, 0, 0, 28)

        local listHolder = Instance.new("Frame")
        listHolder.Parent = window.Content
        listHolder.BackgroundTransparency = 1
        listHolder.Position = UDim2.fromOffset(0, 42)
        listHolder.Size = UDim2.new(1, 0, 1, -42)

        local list = Instance.new("ScrollingFrame")
        list.Parent = listHolder
        list.BackgroundTransparency = 1
        list.Size = UDim2.new(1, 0, 1, 0)
        list.ScrollBarThickness = 6
        list.ScrollBarImageColor3 = Settings.Theme.Accent
        list.CanvasSize = UDim2.fromOffset(0, 0)
        local layout = Instance.new("UIListLayout")
        layout.Parent = list
        layout.Padding = UDim.new(0, 8)
        layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
            list.CanvasSize = UDim2.fromOffset(0, layout.AbsoluteContentSize.Y + 12)
        end)

        Properties.GuiElems.List = list

        window.OnVisibilityChanged.Event:Connect(function(visible)
            if visible then
                Properties.ShowObject(Properties.CurrentObject)
            end
        end)

        Properties.ShowObject(nil)
    end

    return Properties
end

if gethsfuncs then
    _G.moduleData = {InitDeps = initDeps, InitAfterMain = initAfterMain, Main = main}
else
    return {InitDeps = initDeps, InitAfterMain = initAfterMain, Main = main}
end
