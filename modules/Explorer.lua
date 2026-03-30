--[[
    Dex Modernized - Explorer
]]

local Main, Lib, Apps, Settings
local env, service, plr

local Properties, ScriptViewer

local function initDeps(data)
    Main = data.Main
    Lib = data.Lib
    Apps = data.Apps
    Settings = data.Settings
    env = data.env
    service = data.service
    plr = data.plr
end

local function initAfterMain(apps)
    Properties = apps.Properties
    ScriptViewer = apps.ScriptViewer
end

local function main()
    local Explorer = {}
    Explorer.GuiElems = {}
    Explorer.Nodes = {}
    Explorer.FlatNodes = {}
    Explorer.SearchText = ""
    Explorer.SelectedNode = nil
    Explorer.SelectedObject = nil
    Explorer.RefreshQueued = false

    local function isScriptLike(obj)
        return obj:IsA("LuaSourceContainer")
    end

    local function allowVisible(node, search)
        if search == "" then
            return true
        end
        local haystack = string.lower(node.Name .. " " .. node.ClassName)
        return string.find(haystack, search, 1, true) ~= nil
    end

    local function makeNode(obj, depth)
        return {
            Object = obj,
            Name = obj.Name,
            ClassName = obj.ClassName,
            Depth = depth,
        }
    end

    function Explorer.Rebuild()
        local nodes = {}
        local flat = {}
        local search = string.lower(Explorer.SearchText or "")

        local function scan(root, depth)
            local children = root:GetChildren()
            if Settings.Explorer.Sorting then
                table.sort(children, function(a, b)
                    if a.ClassName == b.ClassName then
                        return a.Name:lower() < b.Name:lower()
                    end
                    return a.ClassName < b.ClassName
                end)
            end

            for _, child in ipairs(children) do
                local node = makeNode(child, depth)
                nodes[child] = node
                if allowVisible(node, search) then
                    flat[#flat + 1] = node
                end
                scan(child, depth + 1)
            end
        end

        scan(game, 0)
        Explorer.Nodes = nodes
        Explorer.FlatNodes = flat
    end

    function Explorer.Render()
        Explorer.Rebuild()

        local list = Explorer.GuiElems.List
        list:ClearAllChildren()
        local layout = Instance.new("UIListLayout")
        layout.Padding = UDim.new(0, 6)
        layout.Parent = list

        for _, node in ipairs(Explorer.FlatNodes) do
            local row = Lib.CreateRow(list, 34)
            local selected = Explorer.SelectedObject == node.Object

            row.BackgroundColor3 = selected and Settings.Theme.AccentSoft or Settings.Theme.Main2

            local leftPad = 12 + node.Depth * 14

            local title = Instance.new("TextLabel")
            title.Parent = row
            title.BackgroundTransparency = 1
            title.Position = UDim2.fromOffset(leftPad, 4)
            title.Size = UDim2.new(1, -leftPad - 90, 1, -8)
            title.Font = Enum.Font.GothamMedium
            title.TextXAlignment = Enum.TextXAlignment.Left
            title.TextSize = 13
            title.TextColor3 = Settings.Theme.Text
            title.Text = Settings.Explorer.ShowClassName and (node.Name .. "  [" .. node.ClassName .. "]") or node.Name

            local badge = Instance.new("TextLabel")
            badge.Parent = row
            badge.BackgroundColor3 = Settings.Theme.Surface
            badge.BorderSizePixel = 0
            badge.Position = UDim2.new(1, -82, 0.5, -11)
            badge.Size = UDim2.fromOffset(70, 22)
            badge.Font = Enum.Font.Gotham
            badge.TextSize = 11
            badge.TextColor3 = Settings.Theme.MutedText
            badge.Text = node.ClassName
            local badgeCorner = Instance.new("UICorner")
            badgeCorner.Parent = badge
            badgeCorner.CornerRadius = UDim.new(1, 0)

            row.MouseEnter:Connect(function()
                if Explorer.SelectedObject ~= node.Object then
                    row.BackgroundColor3 = Settings.Theme.SurfaceHover
                end
            end)
            row.MouseLeave:Connect(function()
                row.BackgroundColor3 = Explorer.SelectedObject == node.Object and Settings.Theme.AccentSoft or Settings.Theme.Main2
            end)
            row.MouseButton1Click:Connect(function()
                Explorer.Select(node.Object)
            end)
            row.MouseButton2Click:Connect(function()
                Explorer.Select(node.Object)
                if isScriptLike(node.Object) and ScriptViewer then
                    ScriptViewer.ViewScript(node.Object)
                end
            end)
        end
    end

    function Explorer.Select(obj)
        local node = Explorer.Nodes[obj]
        if not node then
            Explorer.Rebuild()
            node = Explorer.Nodes[obj]
            if not node then
                return
            end
        end

        Explorer.SelectedObject = obj
        Explorer.SelectedNode = node
        Explorer.Render()

        if Properties then
            Properties.ShowObject(obj)
        end
    end

    function Explorer.BindProperties(props)
        Properties = props
    end

    function Explorer.BindScriptViewer(viewer)
        ScriptViewer = viewer
    end

    function Explorer.ViewObject(obj)
        if obj then
            Explorer.Select(obj)
        end
    end

    function Explorer.QueueRefresh()
        if Explorer.RefreshQueued then
            return
        end
        Explorer.RefreshQueued = true
        task.defer(function()
            Explorer.RefreshQueued = false
            if Explorer.Window:IsVisible() then
                Explorer.Render()
            end
        end)
    end

    function Explorer.Init()
        local window = Lib.Window.new()
        window:SetTitle("Explorer")
        window:SetSize(430, 560)
        Explorer.Window = window

        local toolbar = Instance.new("Frame")
        toolbar.Parent = window.Content
        toolbar.BackgroundTransparency = 1
        toolbar.Size = UDim2.new(1, 0, 0, 34)

        local _, searchBox = Lib.CreateSearchBox(toolbar, "Search instances")
        searchBox.Size = UDim2.new(1, -96, 0, 28)

        local refreshButton = Lib.CreateButton(toolbar, "Refresh", function()
            Explorer.Render()
        end)
        refreshButton.Position = UDim2.new(1, -90, 0, 0)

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
        layout.Padding = UDim.new(0, 6)
        layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
            list.CanvasSize = UDim2.fromOffset(0, layout.AbsoluteContentSize.Y + 12)
        end)

        Explorer.GuiElems.List = list
        Explorer.GuiElems.SearchBox = searchBox

        searchBox:GetPropertyChangedSignal("Text"):Connect(function()
            Explorer.SearchText = searchBox.Text
            if Settings.Explorer.SearchLive then
                Explorer.Render()
            end
        end)
        searchBox.FocusLost:Connect(function()
            Explorer.SearchText = searchBox.Text
            Explorer.Render()
        end)

        game.DescendantAdded:Connect(function()
            Explorer.QueueRefresh()
        end)
        game.DescendantRemoving:Connect(function()
            Explorer.QueueRefresh()
        end)

        window.OnVisibilityChanged.Event:Connect(function(visible)
            if visible then
                Explorer.Render()
            end
        end)

        Explorer.Render()
    end

    return Explorer
end

if gethsfuncs then
    _G.moduleData = {InitDeps = initDeps, InitAfterMain = initAfterMain, Main = main}
else
    return {InitDeps = initDeps, InitAfterMain = initAfterMain, Main = main}
end
