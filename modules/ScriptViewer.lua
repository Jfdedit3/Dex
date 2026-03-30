--[[
    Dex Modernized - Script Viewer
]]

local Main, Lib, Apps, Settings
local env, service

local function initDeps(data)
    Main = data.Main
    Lib = data.Lib
    Apps = data.Apps
    Settings = data.Settings
    env = data.env
    service = data.service
end

local function initAfterMain()
end

local function main()
    local ScriptViewer = {}
    ScriptViewer.CurrentObject = nil

    local codeBox

    function ScriptViewer.ViewScript(scr)
        ScriptViewer.CurrentObject = scr
        local source = "-- Unable to read source for this script in the current environment."
        if env.decompile then
            local ok, result = pcall(env.decompile, scr)
            if ok and result and result ~= "" then
                source = result
            end
        end

        codeBox.Text = source
        ScriptViewer.Window:SetTitle("Script Viewer - " .. scr.Name)
        ScriptViewer.Window:Show()
    end

    function ScriptViewer.Init()
        local window = Lib.Window.new()
        window:SetTitle("Script Viewer")
        window:SetSize(520, 560)
        ScriptViewer.Window = window

        local toolbar = Instance.new("Frame")
        toolbar.Parent = window.Content
        toolbar.BackgroundTransparency = 1
        toolbar.Size = UDim2.new(1, 0, 0, 34)

        local copyButton = Lib.CreateButton(toolbar, "Copy", function()
            if env.setclipboard then
                pcall(env.setclipboard, codeBox.Text)
            end
        end)
        copyButton.Position = UDim2.fromOffset(0, 0)

        local saveButton = Lib.CreateButton(toolbar, "Save", function()
            if not env.writefile then
                return
            end
            local filename = ("dex/saved/script_%d.txt"):format(os.time())
            pcall(env.writefile, filename, codeBox.Text)
        end)
        saveButton.Position = UDim2.fromOffset(100, 0)

        local editorHolder = Instance.new("Frame")
        editorHolder.Parent = window.Content
        editorHolder.Position = UDim2.fromOffset(0, 42)
        editorHolder.Size = UDim2.new(1, 0, 1, -42)
        editorHolder.BackgroundColor3 = Settings.Theme.CodeBg
        editorHolder.BorderSizePixel = 0
        local corner = Instance.new("UICorner")
        corner.Parent = editorHolder
        corner.CornerRadius = UDim.new(0, 10)
        local stroke = Instance.new("UIStroke")
        stroke.Parent = editorHolder
        stroke.Color = Settings.Theme.Outline
        stroke.Thickness = 1

        codeBox = Instance.new("TextBox")
        codeBox.Parent = editorHolder
        codeBox.MultiLine = true
        codeBox.ClearTextOnFocus = false
        codeBox.TextEditable = false
        codeBox.TextWrapped = false
        codeBox.RichText = false
        codeBox.TextXAlignment = Enum.TextXAlignment.Left
        codeBox.TextYAlignment = Enum.TextYAlignment.Top
        codeBox.BackgroundTransparency = 1
        codeBox.Position = UDim2.fromOffset(12, 12)
        codeBox.Size = UDim2.new(1, -24, 1, -24)
        codeBox.Font = Enum.Font.Code
        codeBox.TextSize = 14
        codeBox.TextColor3 = Settings.Theme.Text
        codeBox.Text = "-- Select a script in Explorer, or right click one to open it."

        local scroll = Instance.new("ScrollingFrame")
        scroll.Parent = editorHolder
        scroll.BackgroundTransparency = 1
        scroll.Size = UDim2.new(1, 0, 1, 0)
        scroll.ScrollBarThickness = 6
        scroll.ScrollBarImageColor3 = Settings.Theme.Accent
        codeBox.Parent = scroll
        codeBox.AutomaticSize = Enum.AutomaticSize.Y
        codeBox:GetPropertyChangedSignal("TextBounds"):Connect(function()
            scroll.CanvasSize = UDim2.fromOffset(0, math.max(codeBox.TextBounds.Y + 30, scroll.AbsoluteSize.Y))
        end)
    end

    return ScriptViewer
end

if gethsfuncs then
    _G.moduleData = {InitDeps = initDeps, InitAfterMain = initAfterMain, Main = main}
else
    return {InitDeps = initDeps, InitAfterMain = initAfterMain, Main = main}
end
