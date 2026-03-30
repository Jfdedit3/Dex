--[[
    Dex Modernized - UI / utility library
]]

local Main, Lib, Apps, Settings
local env, service, plr, create, createSimple

local function initDeps(data)
    Main = data.Main
    Lib = data.Lib
    Apps = data.Apps
    Settings = data.Settings
    env = data.env
    service = data.service
    plr = data.plr
    create = data.create
    createSimple = data.createSimple
end

local function initAfterMain()
end

local function main()
    local Lib = {}

    local function theme(name)
        return Settings.Theme[name]
    end

    function Lib.FastWait(seconds)
        if seconds and seconds > 0 then
            task.wait(seconds)
        else
            task.wait()
        end
    end

    function Lib.ShowGui(gui)
        Main.ShowGui(gui)
    end

    function Lib.RoundNumber(num, places)
        local pow = 10 ^ (places or 0)
        return math.floor(num * pow + 0.5) / pow
    end

    function Lib.FormatValue(value, places)
        local kind = typeof(value)
        if kind == "number" then
            return tostring(Lib.RoundNumber(value, places or 3))
        elseif kind == "Vector3" then
            return ("%.3f, %.3f, %.3f"):format(value.X, value.Y, value.Z)
        elseif kind == "Vector2" then
            return ("%.3f, %.3f"):format(value.X, value.Y)
        elseif kind == "Color3" then
            return ("%d, %d, %d"):format(math.floor(value.R * 255 + 0.5), math.floor(value.G * 255 + 0.5), math.floor(value.B * 255 + 0.5))
        elseif kind == "CFrame" then
            local p = value.Position
            return ("Position %.3f, %.3f, %.3f"):format(p.X, p.Y, p.Z)
        elseif kind == "EnumItem" then
            return value.Name
        end
        return tostring(value)
    end

    function Lib.IsCtrlDown()
        return service.UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) or service.UserInputService:IsKeyDown(Enum.KeyCode.RightControl)
    end

    function Lib.IsShiftDown()
        return service.UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) or service.UserInputService:IsKeyDown(Enum.KeyCode.RightShift)
    end

    function Lib.MakeDraggable(handle, target)
        local dragging = false
        local dragStart, startPos

        handle.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 then
                dragging = true
                dragStart = input.Position
                startPos = target.Position

                local conn
                conn = input.Changed:Connect(function()
                    if input.UserInputState == Enum.UserInputState.End then
                        dragging = false
                        conn:Disconnect()
                    end
                end)
            end
        end)

        service.UserInputService.InputChanged:Connect(function(input)
            if not dragging or input.UserInputType ~= Enum.UserInputType.MouseMovement then
                return
            end
            local delta = input.Position - dragStart
            target.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
        end)
    end

    function Lib.CreateButton(parent, text, onClick)
        local button = createSimple("TextButton", {
            Parent = parent,
            AutoButtonColor = false,
            BackgroundColor3 = theme("Surface"),
            BorderSizePixel = 0,
            Font = Enum.Font.GothamSemibold,
            Text = text,
            TextColor3 = theme("Text"),
            TextSize = 13,
            Size = UDim2.fromOffset(90, 28)
        })
        createSimple("UICorner", {Parent = button, CornerRadius = UDim.new(0, 8)})

        button.MouseEnter:Connect(function()
            button.BackgroundColor3 = theme("SurfaceHover")
        end)
        button.MouseLeave:Connect(function()
            button.BackgroundColor3 = theme("Surface")
        end)
        button.MouseButton1Click:Connect(function()
            if onClick then
                onClick()
            end
        end)

        return button
    end

    function Lib.CreateSearchBox(parent, placeholder)
        local holder = createSimple("Frame", {
            Parent = parent,
            BackgroundColor3 = theme("Surface"),
            BorderSizePixel = 0,
            Size = UDim2.fromOffset(220, 28)
        })
        createSimple("UICorner", {Parent = holder, CornerRadius = UDim.new(0, 8)})
        createSimple("UIStroke", {Parent = holder, Color = theme("Outline"), Thickness = 1})

        local box = createSimple("TextBox", {
            Parent = holder,
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(10, 0),
            Size = UDim2.new(1, -20, 1, 0),
            ClearTextOnFocus = false,
            PlaceholderText = placeholder or "Search",
            PlaceholderColor3 = theme("PlaceholderText"),
            Font = Enum.Font.Gotham,
            Text = "",
            TextColor3 = theme("Text"),
            TextSize = 13,
            TextXAlignment = Enum.TextXAlignment.Left
        })

        return holder, box
    end

    function Lib.CreateSectionLabel(parent, text)
        return createSimple("TextLabel", {
            Parent = parent,
            BackgroundTransparency = 1,
            Font = Enum.Font.GothamSemibold,
            Text = text,
            TextColor3 = theme("MutedText"),
            TextSize = 12,
            TextXAlignment = Enum.TextXAlignment.Left,
            Size = UDim2.new(1, 0, 0, 18)
        })
    end

    local Window = {}
    Window.__index = Window

    function Window.new()
        local self = setmetatable({}, Window)
        self.Visible = false
        self.OnVisibilityChanged = Instance.new("BindableEvent")

        local gui = create({
            {1, "ScreenGui", {Name = "DexWindow", IgnoreGuiInset = true, DisplayOrder = Main.DisplayOrders.Window}},
            {2, "Frame", {Parent = {1}, Size = UDim2.fromOffset(420, 520), BackgroundColor3 = theme("Main1"), BorderSizePixel = 0, Position = UDim2.fromOffset(80, 120)}},
            {3, "UICorner", {Parent = {2}, CornerRadius = UDim.new(0, 14)}},
            {4, "UIStroke", {Parent = {2}, Color = theme("Outline"), Thickness = 1}},
            {5, "Frame", {Parent = {2}, Size = UDim2.new(1, 0, 0, 44), BackgroundColor3 = theme("Main2"), BorderSizePixel = 0}},
            {6, "UICorner", {Parent = {5}, CornerRadius = UDim.new(0, 14)}},
            {7, "Frame", {Parent = {5}, Position = UDim2.new(0, 0, 1, -14), Size = UDim2.new(1, 0, 0, 14), BackgroundColor3 = theme("Main2"), BorderSizePixel = 0}},
            {8, "TextLabel", {Parent = {5}, BackgroundTransparency = 1, Position = UDim2.fromOffset(14, 0), Size = UDim2.new(1, -58, 1, 0), Font = Enum.Font.GothamBold, Text = "Window", TextColor3 = theme("Text"), TextSize = 16, TextXAlignment = Enum.TextXAlignment.Left}},
            {9, "TextButton", {Parent = {5}, Position = UDim2.new(1, -38, 0, 8), Size = UDim2.fromOffset(28, 28), Text = "×", Font = Enum.Font.GothamBold, TextSize = 18, TextColor3 = theme("MutedText"), BackgroundColor3 = theme("Surface"), BorderSizePixel = 0, AutoButtonColor = false}},
            {10, "UICorner", {Parent = {9}, CornerRadius = UDim.new(0, 8)}},
            {11, "Frame", {Parent = {2}, Position = UDim2.fromOffset(12, 56), Size = UDim2.new(1, -24, 1, -68), BackgroundTransparency = 1, Name = "Content"}},
        })

        self.Gui = gui
        self.Root = gui.Frame
        self.TitleLabel = gui.Frame.Frame.TextLabel
        self.Content = gui.Frame.Content
        self.CloseButton = gui.Frame.Frame.TextButton

        self.CloseButton.MouseButton1Click:Connect(function()
            self:Hide()
        end)
        self.CloseButton.MouseEnter:Connect(function()
            self.CloseButton.BackgroundColor3 = theme("SurfaceHover")
        end)
        self.CloseButton.MouseLeave:Connect(function()
            self.CloseButton.BackgroundColor3 = theme("Surface")
        end)

        Lib.MakeDraggable(gui.Frame.Frame, gui.Frame)
        Lib.ShowGui(gui)
        gui.Enabled = false

        return self
    end

    function Window:SetTitle(text)
        self.TitleLabel.Text = text
    end

    function Window:SetSize(width, height)
        self.Root.Size = UDim2.fromOffset(width, height)
    end

    function Window:SetPosition(position)
        self.Root.Position = position
    end

    function Window:IsVisible()
        return self.Visible
    end

    function Window:Show(options)
        options = options or {}
        if options.Position then
            self:SetPosition(options.Position)
        end
        self.Visible = true
        self.Gui.Enabled = true
        self.OnVisibilityChanged:Fire(true)
    end

    function Window:Hide()
        self.Visible = false
        self.Gui.Enabled = false
        self.OnVisibilityChanged:Fire(false)
    end

    Lib.Window = Window

    function Lib.CreateRow(parent, height)
        local row = createSimple("TextButton", {
            Parent = parent,
            AutoButtonColor = false,
            BackgroundColor3 = theme("Main2"),
            BorderSizePixel = 0,
            Text = "",
            Size = UDim2.new(1, -4, 0, height or 32)
        })
        createSimple("UICorner", {Parent = row, CornerRadius = UDim.new(0, 10)})
        createSimple("UIStroke", {Parent = row, Color = theme("Outline"), Thickness = 1})
        return row
    end

    return Lib
end

if gethsfuncs then
    _G.moduleData = {InitDeps = initDeps, InitAfterMain = initAfterMain, Main = main}
else
    return {InitDeps = initDeps, InitAfterMain = initAfterMain, Main = main}
end
