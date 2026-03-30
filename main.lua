--[[
    Dex Modernized
    Refactored for maintainability and a cleaner interface.
]]

local Main, Explorer, Properties, ScriptViewer, Lib

local DefaultSettings = (function()
    local rgb = Color3.fromRGB
    return {
        Explorer = {
            _Recurse = true,
            Sorting = true,
            AutoExpandOnSelect = true,
            SearchLive = true,
            ShowClassName = true,
        },
        Properties = {
            _Recurse = true,
            LiveRefresh = true,
            NumberRounding = 3,
        },
        Theme = {
            _Recurse = true,
            Main1 = rgb(19, 21, 27),
            Main2 = rgb(24, 27, 34),
            Surface = rgb(30, 34, 42),
            SurfaceHover = rgb(38, 43, 52),
            Accent = rgb(0, 170, 255),
            AccentSoft = rgb(18, 81, 124),
            Outline = rgb(49, 58, 72),
            Text = rgb(235, 240, 248),
            MutedText = rgb(152, 165, 183),
            PlaceholderText = rgb(110, 122, 140),
            Success = rgb(95, 211, 141),
            Warning = rgb(255, 191, 87),
            Error = rgb(255, 102, 102),
            CodeBg = rgb(18, 20, 26),
        }
    }
end)()

local Settings = {}
local Apps = {}
local env = {}
local service = setmetatable({}, {
    __index = function(self, key)
        local result = game:GetService(key)
        rawset(self, key, result)
        return result
    end
})
local plr = service.Players.LocalPlayer or service.Players.PlayerAdded:Wait()

local function deepCopy(src, dst)
    dst = dst or {}
    for key, value in pairs(src) do
        if type(value) == "table" and value._Recurse then
            dst[key] = deepCopy(value, type(dst[key]) == "table" and dst[key] or {})
        else
            dst[key] = value
        end
    end
    return dst
end

local function create(desc)
    local refs = {}
    for _, item in ipairs(desc) do
        refs[item[1]] = Instance.new(item[2])
    end
    for _, item in ipairs(desc) do
        local inst = refs[item[1]]
        for prop, value in pairs(item[3]) do
            if type(value) == "table" then
                inst[prop] = refs[value[1]]
            else
                inst[prop] = value
            end
        end
    end
    return refs[1]
end

local function createSimple(className, props)
    local inst = Instance.new(className)
    for key, value in pairs(props) do
        inst[key] = value
    end
    return inst
end

Main = (function()
    local Main = {}

    Main.ModuleList = {"Explorer", "Properties", "ScriptViewer"}
    Main.Version = "Modern 2.0.0"
    Main.GitRepoName = "Jfdedit3/Dex"
    Main.AppControls = {}
    Main.Apps = Apps
    Main.DisplayOrders = {
        MainMenu = 20,
        Window = 50,
        Overlay = 100,
    }

    function Main.GetInitDeps()
        return {
            Main = Main,
            Lib = Lib,
            Apps = Apps,
            Settings = Settings,
            env = env,
            service = service,
            plr = plr,
            create = create,
            createSimple = createSimple,
        }
    end

    function Main.Error(message)
        warn("[Dex] " .. tostring(message))
        error(message, 0)
    end

    function Main.ResetSettings()
        deepCopy(DefaultSettings, Settings)
    end

    function Main.SaveSettings()
        if not env.writefile or not service.HttpService then
            return
        end
        local ok, encoded = pcall(function()
            return service.HttpService:JSONEncode(Settings)
        end)
        if ok and encoded then
            pcall(env.writefile, "DexSettings.json", encoded)
        end
    end

    function Main.LoadSettings()
        Main.ResetSettings()
        if not env.readfile or not service.HttpService then
            return
        end
        local ok, raw = pcall(env.readfile, "DexSettings.json")
        if not ok or not raw or raw == "" then
            return
        end
        local decodedOk, decoded = pcall(function()
            return service.HttpService:JSONDecode(raw)
        end)
        if not decodedOk or type(decoded) ~= "table" then
            return
        end

        local function merge(into, from)
            for key, value in pairs(from) do
                if type(value) == "table" and type(into[key]) == "table" then
                    merge(into[key], value)
                else
                    into[key] = value
                end
            end
        end

        merge(Settings, decoded)
    end

    function Main.SetupFilesystem()
        if env.makefolder then
            pcall(env.makefolder, "dex")
            pcall(env.makefolder, "dex/saved")
        end
    end

    function Main.InitEnv()
        env.readfile = readfile
        env.writefile = writefile
        env.makefolder = makefolder
        env.listfiles = listfiles
        env.decompile = decompile
        env.setclipboard = setclipboard
        env.getnilinstances = getnilinstances or get_nil_instances
        env.gethui = gethui
        env.protectgui = protect_gui or (syn and syn.protect_gui)
        env.isfolder = isfolder
        env.isfile = isfile

        Main.Elevated = pcall(function()
            return game:GetService("CoreGui"):GetFullName()
        end)

        Main.GuiHolder = Main.Elevated and service.CoreGui or (plr:FindFirstChildOfClass("PlayerGui") or plr:WaitForChild("PlayerGui"))
    end

    function Main.ShowGui(gui)
        if env.protectgui then
            pcall(env.protectgui, gui)
        end
        gui.Parent = Main.GuiHolder
    end

    function Main.LoadModule(name)
        local moduleControl

        if Main.Elevated then
            local ok, body = pcall(function()
                return game:HttpGet(("https://raw.githubusercontent.com/%s/master/modules/%s.lua"):format(Main.GitRepoName, name))
            end)
            if not ok or not body then
                Main.Error("Failed to download module: " .. name)
            end

            local loader, loadErr = loadstring(body)
            if not loader then
                Main.Error("Invalid module source for " .. name .. ": " .. tostring(loadErr))
            end

            moduleControl = loader()
        else
            local container = script:FindFirstChild("modules") or script:FindFirstChild("Modules")
            local moduleScript = container and container:FindFirstChild(name)
            if not moduleScript then
                Main.Error("Missing module in local environment: " .. name)
            end
            moduleControl = require(moduleScript)
        end

        if type(moduleControl) ~= "table" then
            Main.Error("Module did not return a table: " .. name)
        end

        Main.AppControls[name] = moduleControl
        if moduleControl.InitDeps then
            moduleControl.InitDeps(Main.GetInitDeps())
        end

        local app = moduleControl.Main()
        Apps[name] = app
        return app
    end

    function Main.LoadModules()
        for _, name in ipairs(Main.ModuleList) do
            local ok, err = pcall(Main.LoadModule, name)
            if not ok then
                Main.Error("FAILED LOADING " .. name .. " CAUSE " .. tostring(err))
            end
        end

        Explorer = Apps.Explorer
        Properties = Apps.Properties
        ScriptViewer = Apps.ScriptViewer

        local appTable = {
            Explorer = Explorer,
            Properties = Properties,
            ScriptViewer = ScriptViewer,
        }

        if Main.AppControls.Lib and Main.AppControls.Lib.InitAfterMain then
            Main.AppControls.Lib.InitAfterMain(appTable)
        end

        for _, name in ipairs(Main.ModuleList) do
            local control = Main.AppControls[name]
            if control and control.InitAfterMain then
                control.InitAfterMain(appTable)
            end
        end
    end

    function Main.CreateIntro()
        local gui = create({
            {1, "ScreenGui", {Name = "DexIntro", IgnoreGuiInset = true, DisplayOrder = Main.DisplayOrders.Overlay}},
            {2, "Frame", {Parent = {1}, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(430, 180), BackgroundColor3 = Settings.Theme.Main1, BorderSizePixel = 0}},
            {3, "UICorner", {Parent = {2}, CornerRadius = UDim.new(0, 12)}},
            {4, "UIStroke", {Parent = {2}, Color = Settings.Theme.Outline, Thickness = 1}},
            {5, "TextLabel", {Parent = {2}, BackgroundTransparency = 1, Position = UDim2.fromOffset(24, 20), Size = UDim2.fromOffset(220, 34), Font = Enum.Font.GothamBold, Text = "Dex", TextColor3 = Settings.Theme.Text, TextSize = 30, TextXAlignment = Enum.TextXAlignment.Left}},
            {6, "TextLabel", {Parent = {2}, BackgroundTransparency = 1, Position = UDim2.fromOffset(24, 56), Size = UDim2.fromOffset(260, 20), Font = Enum.Font.Gotham, Text = "Modernized interface and core", TextColor3 = Settings.Theme.MutedText, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left}},
            {7, "TextLabel", {Parent = {2}, BackgroundTransparency = 1, Position = UDim2.fromOffset(24, 110), Size = UDim2.fromOffset(300, 20), Font = Enum.Font.GothamMedium, Text = "Initializing", TextColor3 = Settings.Theme.Text, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left}},
            {8, "Frame", {Parent = {2}, Position = UDim2.fromOffset(24, 138), Size = UDim2.fromOffset(382, 10), BackgroundColor3 = Settings.Theme.Surface, BorderSizePixel = 0}},
            {9, "UICorner", {Parent = {8}, CornerRadius = UDim.new(1, 0)}},
            {10, "Frame", {Parent = {8}, Size = UDim2.fromScale(0, 1), BackgroundColor3 = Settings.Theme.Accent, BorderSizePixel = 0}},
            {11, "UICorner", {Parent = {10}, CornerRadius = UDim.new(1, 0)}},
            {12, "TextLabel", {Parent = {2}, BackgroundTransparency = 1, Position = UDim2.fromOffset(300, 20), Size = UDim2.fromOffset(106, 18), Font = Enum.Font.Gotham, Text = Main.Version, TextColor3 = Settings.Theme.MutedText, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Right}},
        })

        Main.ShowGui(gui)

        local bar = gui.Frame.Frame
        local statusLabel = gui.Frame.TextLabel
        local tweenService = service.TweenService

        local api = {}

        function api.SetProgress(text, ratio)
            statusLabel.Text = text
            tweenService:Create(bar, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                Size = UDim2.fromScale(math.clamp(ratio, 0, 1), 1)
            }):Play()
        end

        function api.Close()
            local tween = tweenService:Create(gui.Frame, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
                BackgroundTransparency = 1,
                Size = UDim2.fromOffset(430, 150)
            })
            tween:Play()
            tween.Completed:Wait()
            gui:Destroy()
        end

        return api
    end

    function Main.CreateMainGui()
        local gui = create({
            {1, "ScreenGui", {Name = "DexMenu", IgnoreGuiInset = true, DisplayOrder = Main.DisplayOrders.MainMenu}},
            {2, "Frame", {Parent = {1}, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 14), Size = UDim2.fromOffset(520, 86), BackgroundColor3 = Settings.Theme.Main1, BorderSizePixel = 0}},
            {3, "UICorner", {Parent = {2}, CornerRadius = UDim.new(0, 14)}},
            {4, "UIStroke", {Parent = {2}, Color = Settings.Theme.Outline, Thickness = 1}},
            {5, "TextLabel", {Parent = {2}, BackgroundTransparency = 1, Position = UDim2.fromOffset(18, 12), Size = UDim2.fromOffset(120, 24), Font = Enum.Font.GothamBold, Text = "Dex", TextColor3 = Settings.Theme.Text, TextSize = 22, TextXAlignment = Enum.TextXAlignment.Left}},
            {6, "TextLabel", {Parent = {2}, BackgroundTransparency = 1, Position = UDim2.fromOffset(18, 38), Size = UDim2.fromOffset(180, 18), Font = Enum.Font.Gotham, Text = "Modernized toolkit", TextColor3 = Settings.Theme.MutedText, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left}},
            {7, "Frame", {Parent = {2}, Position = UDim2.fromOffset(194, 14), Size = UDim2.fromOffset(1, 58), BackgroundColor3 = Settings.Theme.Outline, BorderSizePixel = 0}},
            {8, "TextButton", {Parent = {2}, Position = UDim2.fromOffset(214, 14), Size = UDim2.fromOffset(88, 58), Text = "Explorer", AutoButtonColor = false, Font = Enum.Font.GothamSemibold, TextSize = 14, TextColor3 = Settings.Theme.Text, BackgroundColor3 = Settings.Theme.Surface, BorderSizePixel = 0}},
            {9, "UICorner", {Parent = {8}, CornerRadius = UDim.new(0, 10)}},
            {10, "TextButton", {Parent = {2}, Position = UDim2.fromOffset(312, 14), Size = UDim2.fromOffset(88, 58), Text = "Props", AutoButtonColor = false, Font = Enum.Font.GothamSemibold, TextSize = 14, TextColor3 = Settings.Theme.Text, BackgroundColor3 = Settings.Theme.Surface, BorderSizePixel = 0}},
            {11, "UICorner", {Parent = {10}, CornerRadius = UDim.new(0, 10)}},
            {12, "TextButton", {Parent = {2}, Position = UDim2.fromOffset(410, 14), Size = UDim2.fromOffset(88, 58), Text = "Scripts", AutoButtonColor = false, Font = Enum.Font.GothamSemibold, TextSize = 14, TextColor3 = Settings.Theme.Text, BackgroundColor3 = Settings.Theme.Surface, BorderSizePixel = 0}},
            {13, "UICorner", {Parent = {12}, CornerRadius = UDim.new(0, 10)}},
        })
        Main.ShowGui(gui)
        Main.MainGui = gui

        local buttons = {
            Explorer = gui.Frame.TextButton,
            Properties = gui.Frame.TextButton1,
            ScriptViewer = gui.Frame.TextButton2,
        }

        local function applyButtonStyle(button, enabled)
            button.BackgroundColor3 = enabled and Settings.Theme.AccentSoft or Settings.Theme.Surface
            button.TextColor3 = Settings.Theme.Text
        end

        local function bindButton(button, app)
            button.MouseEnter:Connect(function()
                if not app.Window:IsVisible() then
                    button.BackgroundColor3 = Settings.Theme.SurfaceHover
                end
            end)
            button.MouseLeave:Connect(function()
                applyButtonStyle(button, app.Window:IsVisible())
            end)
            button.MouseButton1Click:Connect(function()
                if app.Window:IsVisible() then
                    app.Window:Hide()
                else
                    app.Window:Show()
                end
                applyButtonStyle(button, app.Window:IsVisible())
            end)
            app.Window.OnVisibilityChanged:Connect(function(visible)
                applyButtonStyle(button, visible)
            end)
            applyButtonStyle(button, app.Window:IsVisible())
        end

        bindButton(buttons.Explorer, Explorer)
        bindButton(buttons.Properties, Properties)
        bindButton(buttons.ScriptViewer, ScriptViewer)
    end

    function Main.Init()
        Main.InitEnv()
        Main.LoadSettings()
        Main.SetupFilesystem()

        local intro = Main.CreateIntro()
        intro.SetProgress("Loading library", 0.2)

        local ok, libOrErr = pcall(function()
            return Main.LoadModule("Lib")
        end)
        if not ok then
            Main.Error(libOrErr)
        end
        Lib = libOrErr

        intro.SetProgress("Loading applications", 0.55)
        Main.LoadModules()

        intro.SetProgress("Initializing windows", 0.8)
        Explorer.Init()
        Properties.Init()
        ScriptViewer.Init()

        Properties.BindExplorer(Explorer)
        Explorer.BindProperties(Properties)
        Explorer.BindScriptViewer(ScriptViewer)

        Main.CreateMainGui()

        Explorer.Window:Show({Position = UDim2.fromOffset(28, 112)})
        Properties.Window:Show({Position = UDim2.fromOffset(484, 112)})
        ScriptViewer.Window:SetPosition(UDim2.fromOffset(940, 112))

        intro.SetProgress("Complete", 1)
        task.delay(0.35, function()
            intro.Close()
        end)
    end

    return Main
end)()

Main.Init()
