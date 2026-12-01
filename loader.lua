do
 
local SCRIPT_ID = "1"

local BUILD_VERSION = "V3" -- version
local BUILD_DATE = "30.09.2026" -- date
local GAME_ICON = "link" -- link

local ROOT = "drain solutions"
local FOLDERS = { "Configs", "Themes", "Languages", "Cache", "Wallbang" }

--scheme
local Scheme = {
    Font = Enum.Font.Code,
    FontColor = Color3.fromRGB(255, 255, 255),
    MainColor = Color3.fromRGB(28, 28, 28),
    BackgroundColor = Color3.fromRGB(20, 20, 20),
    AccentColor = Color3.fromRGB(0, 85, 255),
    OutlineColor = Color3.fromRGB(50, 50, 50),
    RiskColor = Color3.fromRGB(255, 50, 50),
    WarnColor = Color3.fromRGB(255, 200, 0),
}

local Players = game:GetService("Players")
local UserInput = game:GetService("UserInputService")
local LP = Players.LocalPlayer

--lang
local EN = {
    ["loader.title"] = "drain.solutions",
    ["loader.main"] = "Main",
    ["loader.settings"] = "Settings",
    ["loader.info"] = "Info",
    ["loader.options"] = "Options",
    ["loader.welcome"] = "Welcome",
    ["loader.game"] = "Criminality",
    ["loader.version"] = "Ver",
    ["loader.updated"] = "Updated",
    ["loader.expires"] = "Expires",
    ["loader.status"] = "Status",
    ["loader.lifetime"] = "Lifetime",
    ["loader.days"] = "days",
    ["loader.load"] = "Load",
    ["loader.exit"] = "Exit",
    ["loader.key"] = "Key",
    ["loader.key.hint"] = "paste your key here",
    ["loader.language"] = "Language",
    ["loader.checking"] = "Checking the key...",
    ["loader.working"] = "Working",
    ["loader.outdated"] = "Outdated - use at own risk",
    ["loader.nokey"] = "Enter a key",
    ["loader.expired"] = "Key expired",
    ["loader.hwid"] = "Key locked to another HWID",
    ["loader.wrong"] = "Key is wrong or deleted",
    ["loader.badformat"] = "Key format is invalid",
    ["loader.banned"] = "Key is blacklisted",
    ["loader.offline"] = "Key check failed",
    ["loader.loading"] = "Loading...",
    ["loader.moved"] = "Moved old files into the new folders",
}

local Lang = { Current = "en", Strings = EN, Available = { "en" } }

local function T(key)
    return Lang.Strings[key] or EN[key] or key
end

local function has_fs()
    return type(isfolder) == "function" and type(makefolder) == "function"
        and type(writefile) == "function" and type(readfile) == "function"
end

local function ensure_folders()
    if not has_fs() then return end
    if not isfolder(ROOT) then makefolder(ROOT) end
    for _, name in ipairs(FOLDERS) do
        local path = ROOT .. "/" .. name
        if not isfolder(path) then makefolder(path) end
    end
end

local function migrate(oldPath, newPath)
    if not has_fs() or not isfolder(oldPath) or type(listfiles) ~= "function" then return 0, 0 end

    local moved, failed = 0, 0
    for _, file in ipairs(listfiles(oldPath)) do
        local name = string.match(file, "[^/\\]+$")
        if name then
            local ok, body = pcall(readfile, file)
            if ok then
                local target = newPath .. "/" .. name
                local written = pcall(writefile, target, body)
                local check = written and pcall(readfile, target)
                if written and check and readfile(target) == body then
                    moved += 1
                    if type(delfile) == "function" then pcall(delfile, file) end
                else
                    failed += 1
                end
            else
                failed += 1
            end
        end
    end
    return moved, failed
end

local function load_languages()
    if not has_fs() then return end

    local enPath = ROOT .. "/Languages/en.json"
    if not isfile(enPath) then
        local parts = {}
        for key, value in pairs(EN) do
            parts[#parts + 1] = string.format('  %q: %q', key, value)
        end
        table.sort(parts)
        pcall(writefile, enPath, "{\n" .. table.concat(parts, ",\n") .. "\n}")
    end

    if type(listfiles) ~= "function" then return end
    table.clear(Lang.Available)
    for _, file in ipairs(listfiles(ROOT .. "/Languages")) do
        local name = string.match(file, "([%w_%-]+)%.json$")
        if name then Lang.Available[#Lang.Available + 1] = name end
    end
    table.sort(Lang.Available)
end

local function apply_language(code)
    Lang.Current = code
    Lang.Strings = EN

    if code ~= "en" and has_fs() then
        local path = ROOT .. "/Languages/" .. code .. ".json"
        if isfile(path) then
            local ok, decoded = pcall(function()
                return game:GetService("HttpService"):JSONDecode(readfile(path))
            end)
            if ok and type(decoded) == "table" then Lang.Strings = decoded end
        end
    end

    if has_fs() then
        pcall(writefile, ROOT .. "/loader.json", '{"language":"' .. code .. '"}')
    end
end

local function saved_language()
    if not has_fs() then return "en" end
    local path = ROOT .. "/loader.json"
    if not isfile(path) then return "en" end
    local ok, code = pcall(function()
        return game:GetService("HttpService"):JSONDecode(readfile(path)).language
    end)
    return (ok and type(code) == "string") and code or "en"
end

local function game_version()
    local gui = LP:FindFirstChild("PlayerGui")
    local core = gui and gui:FindFirstChild("CoreGUI")
    local info = core and core:FindFirstChild("ServerInfo")
    if not info then return nil end

    local text = info:IsA("TextLabel") and info.Text or nil
    if not text then
        for _, item in ipairs(info:GetDescendants()) do
            if item:IsA("TextLabel") and string.find(item.Text, "|", 1, true) then
                text = item.Text
                break
            end
        end
    end
    if not text then return nil end

    local parts = {}
    for piece in string.gmatch(text, "[^|]+") do
        parts[#parts + 1] = string.match(piece, "^%s*(.-)%s*$")
    end
    return parts[2]
end

local function create(class, props)
    local instance = Instance.new(class)
    for key, value in pairs(props) do
        if key ~= "Parent" then instance[key] = value end
    end
    instance.Parent = props.Parent
    return instance
end

local ScreenGui = create("ScreenGui", {
    Name = "drain_loader",
    ResetOnSpawn = false,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
    Parent = (type(gethui) == "function" and gethui())
        or game:GetService("CoreGui"),
})

local Outer = create("CanvasGroup", {
    BackgroundColor3 = Color3.new(0, 0, 0),
    BorderSizePixel = 0,
    Position = UDim2.fromOffset(175, 50),
    Size = UDim2.fromOffset(430, 330),
    Parent = ScreenGui,
})

local Inner = create("Frame", {
    BackgroundColor3 = Scheme.MainColor,
    BorderColor3 = Scheme.AccentColor,
    BorderMode = Enum.BorderMode.Inset,
    Position = UDim2.new(0, 1, 0, 1),
    Size = UDim2.new(1, -2, 1, -2),
    Parent = Outer,
})

local GLOW = {
    { X = 0, Y = 0, Text = 0.42, Stroke = 0.22 },
    { X = -1, Y = 0, Text = 0.62, Stroke = 0.58 },
    { X = 1, Y = 0, Text = 0.62, Stroke = 0.58 },
    { X = 0, Y = -1, Text = 0.62, Stroke = 0.58 },
    { X = 0, Y = 1, Text = 0.62, Stroke = 0.58 },
}

for _, glow in ipairs(GLOW) do
    local label = create("TextLabel", {
        BackgroundTransparency = 1,
        Font = Scheme.Font,
        Position = UDim2.new(0, 8 + glow.X, 0, glow.Y),
        Size = UDim2.new(1, -16, 0, 25),
        Text = T("loader.title"),
        TextColor3 = Scheme.AccentColor,
        TextSize = 16,
        TextTransparency = glow.Text,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 1,
        Parent = Inner,
    })
    create("UIStroke", {
        Color = Scheme.AccentColor,
        Thickness = 1,
        Transparency = glow.Stroke,
        Parent = label,
    })
end

local Title = create("TextLabel", {
    BackgroundTransparency = 1,
    Font = Scheme.Font,
    Position = UDim2.new(0, 8, 0, 0),
    Size = UDim2.new(1, -16, 0, 25),
    Text = T("loader.title"),
    TextColor3 = Scheme.FontColor,
    TextSize = 16,
    TextXAlignment = Enum.TextXAlignment.Left,
    ZIndex = 2,
    Parent = Inner,
})

do
    local dragging, startInput, startPos
    Title.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            dragging, startInput, startPos = true, input.Position, Outer.Position
        end
    end)
    UserInput.InputChanged:Connect(function(input)
        if not dragging then return end
        if input.UserInputType ~= Enum.UserInputType.MouseMovement
            and input.UserInputType ~= Enum.UserInputType.Touch then return end
        local delta = input.Position - startInput
        Outer.Position = UDim2.new(
            startPos.X.Scale, startPos.X.Offset + delta.X,
            startPos.Y.Scale, startPos.Y.Offset + delta.Y
        )
    end)
    UserInput.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end)
end

local TabRow = create("Frame", {
    BackgroundTransparency = 1,
    Position = UDim2.new(0, 8, 0, 28),
    Size = UDim2.new(1, -16, 0, 24),
    Parent = Inner,
})

create("UIListLayout", {
    FillDirection = Enum.FillDirection.Horizontal,
    Padding = UDim.new(0, 4),
    Parent = TabRow,
})

local Body = create("Frame", {
    BackgroundTransparency = 1,
    Position = UDim2.new(0, 8, 0, 58),
    Size = UDim2.new(1, -16, 1, -66),
    Parent = Inner,
})

local Pages, TabButtons = {}, {}

local function select_tab(name)
    for tabName, page in pairs(Pages) do
        page.Visible = tabName == name
    end
    for tabName, button in pairs(TabButtons) do
        local active = tabName == name
        button.BackgroundColor3 = active and Scheme.MainColor or Scheme.BackgroundColor
        button.TextColor3 = active and Scheme.FontColor or Scheme.OutlineColor
    end
end

local function add_tab(key)
    local name = T(key)

    local button = create("TextButton", {
        AutoButtonColor = false,
        BackgroundColor3 = Scheme.BackgroundColor,
        BorderColor3 = Scheme.OutlineColor,
        BorderSizePixel = 1,
        Font = Scheme.Font,
        Size = UDim2.new(0.5, -2, 1, 0),
        Text = name,
        TextColor3 = Scheme.OutlineColor,
        TextSize = 14,
        Parent = TabRow,
    })

    local page = create("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 1),
        Visible = false,
        Parent = Body,
    })

    create("UIListLayout", { Padding = UDim.new(0, 8), Parent = page })

    Pages[name] = page
    TabButtons[name] = button
    button.MouseButton1Click:Connect(function() select_tab(name) end)
    return page
end

local function add_groupbox(parent, key, height)
    local holder = create("Frame", {
        BackgroundColor3 = Scheme.BackgroundColor,
        BorderColor3 = Scheme.OutlineColor,
        BorderSizePixel = 1,
        Size = UDim2.new(1, 0, 0, height),
        Parent = parent,
    })

    create("TextLabel", {
        BackgroundColor3 = Scheme.BackgroundColor,
        BorderSizePixel = 0,
        Font = Scheme.Font,
        Position = UDim2.new(0, 6, 0, -1),
        Size = UDim2.new(0, 0, 0, 16),
        AutomaticSize = Enum.AutomaticSize.X,
        Text = " " .. T(key) .. " ",
        TextColor3 = Scheme.FontColor,
        TextSize = 13,
        ZIndex = 2,
        Parent = holder,
    })

    return holder
end

local function add_label(parent, text, position, color)
    return create("TextLabel", {
        BackgroundTransparency = 1,
        Font = Scheme.Font,
        Position = position,
        Size = UDim2.new(1, -8, 0, 15),
        Text = text,
        TextColor3 = color or Scheme.FontColor,
        TextSize = 13,
        TextXAlignment = Enum.TextXAlignment.Left,
        Parent = parent,
    })
end

local function add_button(parent, key, position, size)
    local button = create("TextButton", {
        AutoButtonColor = false,
        BackgroundColor3 = Scheme.MainColor,
        BorderColor3 = Scheme.OutlineColor,
        BorderSizePixel = 1,
        Font = Scheme.Font,
        Position = position,
        Size = size,
        Text = T(key),
        TextColor3 = Scheme.FontColor,
        TextSize = 14,
        Parent = parent,
    })

    button.MouseEnter:Connect(function() button.BorderColor3 = Scheme.AccentColor end)
    button.MouseLeave:Connect(function() button.BorderColor3 = Scheme.OutlineColor end)
    return button
end

ensure_folders()
load_languages()
apply_language(saved_language())

local migrated = 0
do
    local configs, cfgFailed = migrate(ROOT .. "/settings", ROOT .. "/Configs")
    local themes, themeFailed = migrate(ROOT .. "/themes", ROOT .. "/Themes")
    migrated = configs + themes
    if cfgFailed + themeFailed > 0 then migrated = -1 end
end

local MainPage = add_tab("loader.main")
local SettingsPage = add_tab("loader.settings")

local InfoBox = add_groupbox(MainPage, "loader.info", 150)

create("ImageLabel", {
    BackgroundColor3 = Scheme.MainColor,
    BorderColor3 = Scheme.OutlineColor,
    BorderSizePixel = 1,
    Image = GAME_ICON,
    Position = UDim2.new(0, 8, 0, 22),
    Size = UDim2.fromOffset(118, 118),
    Parent = InfoBox,
})

local InfoHolder = create("Frame", {
    BackgroundTransparency = 1,
    Position = UDim2.new(0, 134, 0, 22),
    Size = UDim2.new(1, -142, 1, -30),
    Parent = InfoBox,
})

local nick = LP.DisplayName or LP.Name
if #nick > 16 then nick = string.sub(nick, 1, 13) .. "..." end

local liveVersion = game_version() or BUILD_VERSION
local outdated = false

add_label(InfoHolder, T("loader.welcome") .. ", " .. nick .. "!", UDim2.new(0, 0, 0, 0))
add_label(InfoHolder, T("loader.game"), UDim2.new(0, 0, 0, 16))
add_label(InfoHolder, T("loader.version") .. ": " .. (liveVersion or BUILD_VERSION),
    UDim2.new(0, 0, 0, 32), outdated and Scheme.WarnColor or Scheme.FontColor)
add_label(InfoHolder, T("loader.updated") .. ": " .. BUILD_DATE, UDim2.new(0, 0, 0, 48))

local ExpiresLabel = add_label(InfoHolder, T("loader.expires") .. ": " .. T("loader.lifetime"), UDim2.new(0, 0, 0, 64))
local StatusLabel = add_label(InfoHolder, T("loader.status") .. ": " .. T("loader.nokey"),
    UDim2.new(0, 0, 0, 80), Scheme.WarnColor)

local KeyBox = add_groupbox(MainPage, "loader.key", 52)

local KeyInput = create("TextBox", {
    BackgroundColor3 = Scheme.MainColor,
    BorderColor3 = Scheme.OutlineColor,
    BorderSizePixel = 1,
    ClearTextOnFocus = false,
    Font = Scheme.Font,
    PlaceholderText = T("loader.key.hint"),
    PlaceholderColor3 = Scheme.OutlineColor,
    Position = UDim2.new(0, 8, 0, 22),
    Size = UDim2.new(1, -16, 0, 22),
    Text = "",
    TextColor3 = Scheme.FontColor,
    TextSize = 13,
    Parent = KeyBox,
})

local OptionsBox = add_groupbox(MainPage, "loader.options", 52)
local LoadButton = add_button(OptionsBox, "loader.load", UDim2.new(0, 8, 0, 22), UDim2.new(0.5, -12, 0, 22))
local ExitButton = add_button(OptionsBox, "loader.exit", UDim2.new(0.5, 4, 0, 22), UDim2.new(0.5, -12, 0, 22))
local LangBox = add_groupbox(SettingsPage, "loader.language", 56)
local LangLabel = add_label(LangBox, T("loader.language") .. ": " .. Lang.Current, UDim2.new(0, 8, 0, 22))
local LangButton = add_button(LangBox, "loader.language", UDim2.new(0, 8, 0, 38), UDim2.new(1, -16, 0, 0))
LangButton.Size = UDim2.new(1, -16, 0, 18)
LangButton.Text = table.concat(Lang.Available, " / ")

LangButton.MouseButton1Click:Connect(function()
    local index = table.find(Lang.Available, Lang.Current) or 1
    local nextCode = Lang.Available[(index % #Lang.Available) + 1] or "en"
    apply_language(nextCode)
    LangLabel.Text = T("loader.language") .. ": " .. nextCode
end)

if migrated ~= 0 then
    add_label(SettingsPage, migrated > 0
        and (T("loader.moved") .. ": " .. migrated)
        or T("loader.moved") .. ": !", UDim2.new(0, 0, 0, 0),
        migrated > 0 and Scheme.FontColor or Scheme.RiskColor)
end

select_tab(T("loader.main"))

local CODE_TEXT = {
    KEY_VALID = "loader.working",
    KEY_EXPIRED = "loader.expired",
    KEY_HWID_LOCKED = "loader.hwid",
    KEY_INCORRECT = "loader.wrong",
    KEY_INVALID = "loader.badformat",
    KEY_BANNED = "loader.banned",
}

local function expires_text(authExpire)
    if type(authExpire) ~= "number" or authExpire <= 0 then return "???" end
    local left = authExpire - os.time()
    if left <= 0 then return T("loader.expired") end
    return math.floor(left / 86400) .. " " .. T("loader.days")
end

local completed = false

LoadButton.MouseButton1Click:Connect(function()
    local key = string.match(KeyInput.Text, "^%s*(.-)%s*$")
    if key == "" then
        StatusLabel.Text = T("loader.status") .. ": " .. T("loader.nokey")
        StatusLabel.TextColor3 = Scheme.WarnColor
        return
    end

    StatusLabel.Text = T("loader.status") .. ": " .. T("loader.checking")
    StatusLabel.TextColor3 = Scheme.FontColor

    task.wait(0.35)
    local status = {
        code = #key >= 8 and "KEY_VALID" or "KEY_INVALID",
        data = { auth_expire = os.time() + 30 * 86400 },
    }

    if status.code ~= "KEY_VALID" then
        StatusLabel.Text = T("loader.status") .. ": " .. T(CODE_TEXT[status.code] or "loader.offline")
        StatusLabel.TextColor3 = Scheme.RiskColor
        return
    end

    ExpiresLabel.Text = T("loader.expires") .. ": "
        .. (expires_text(status.data and status.data.auth_expire) or "???")

    StatusLabel.Text = T("loader.status") .. ": " .. T("loader.working")
    StatusLabel.TextColor3 = Scheme.FontColor

    task.wait(0.4)
    StatusLabel.Text = T("loader.status") .. ": " .. T("loader.loading")
    task.wait(0.6)
    StatusLabel.Text = T("loader.status") .. ": " .. T("loader.working")
    StatusLabel.TextColor3 = Scheme.FontColor
end)

ExitButton.MouseButton1Click:Connect(function()
    ScreenGui:Destroy()
    completed = true""
end)

end
