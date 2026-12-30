
-- Lua | Qvvb_Final.lua | Roblox LocalScript | Roblox client

--==================================================
-- QVVB | FINAL BUILD
-- Scrollable Config • Fixed Header • Movement Engine
--==================================================

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local random = Random.new()

--==================================================
-- CONFIGURATION
--==================================================

local CONFIG = {
    interval = 10,
    movement_duration = 1.2,

    accent = Color3.fromRGB(0, 255, 180),
    background = Color3.fromRGB(8, 11, 17),
    panel = Color3.fromRGB(15, 20, 29),
    panel2 = Color3.fromRGB(21, 28, 39),
    panel3 = Color3.fromRGB(32, 43, 56),
    text = Color3.fromRGB(238, 244, 248),
    muted = Color3.fromRGB(125, 141, 157),
    danger = Color3.fromRGB(255, 76, 101)
}

local ACTIONS = {
    W = true,
    A = true,
    S = true,
    D = true,
    Jump = true
}

local INTERVALS = {5, 10, 15, 20}

--==================================================
-- STATE
--==================================================

local enabled = false
local minimized = false
local gui_visible = true
local destroyed = false

local movement_count = 0
local started_at = os.clock()

local movement_thread
local movement_connection
local movement_humanoid
local player_controls

local interval_buttons = {}
local action_buttons = {}

--==================================================
-- REMOVE OLD GUI
--==================================================

local old = playerGui:FindFirstChild("QvvbControlCenter")
if old then
    old:Destroy()
end

--==================================================
-- UI HELPERS
--==================================================

local function create(class, properties, parent)
    local object = Instance.new(class)

    for key, value in pairs(properties) do
        object[key] = value
    end

    object.Parent = parent
    return object
end

local function corner(object, radius)
    create("UICorner", {
        CornerRadius = UDim.new(0, radius)
    }, object)
end

local function outline(object, color, transparency, thickness)
    return create("UIStroke", {
        Color = color or CONFIG.accent,
        Transparency = transparency or 0,
        Thickness = thickness or 1
    }, object)
end

local function tween(object, properties, duration, style)
    local animation = TweenService:Create(
        object,
        TweenInfo.new(
            duration or 0.2,
            style or Enum.EasingStyle.Quart,
            Enum.EasingDirection.Out
        ),
        properties
    )

    animation:Play()
    return animation
end

local function label(parent, text, size, position, color, font, text_size)
    return create("TextLabel", {
        BackgroundTransparency = 1,
        Size = size,
        Position = position,
        Text = text,
        TextColor3 = color or CONFIG.text,
        Font = font or Enum.Font.Gotham,
        TextSize = text_size or 12,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center
    }, parent)
end

local function card(parent, position, size)
    local object = create("Frame", {
        Position = position,
        Size = size,
        BackgroundColor3 = CONFIG.panel,
        BorderSizePixel = 0
    }, parent)

    corner(object, 13)
    outline(object, Color3.fromRGB(47, 61, 76), 0.65, 1)

    return object
end

local function button(parent, text, size, position, color)
    local object = create("TextButton", {
        Size = size,
        Position = position,
        BackgroundColor3 = color or CONFIG.panel2,
        BorderSizePixel = 0,
        Text = text,
        TextColor3 = CONFIG.text,
        TextSize = 11,
        Font = Enum.Font.GothamBold,
        AutoButtonColor = false
    }, parent)

    corner(object, 9)
    return object
end

--==================================================
-- SCREEN GUI
--==================================================

local gui = create("ScreenGui", {
    Name = "QvvbControlCenter",
    ResetOnSpawn = false,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling
}, playerGui)

local main = create("Frame", {
    Name = "Main",
    Size = UDim2.fromOffset(520, 470),
    Position = UDim2.new(0.5, -260, 0.5, -235),
    BackgroundColor3 = CONFIG.background,
    BorderSizePixel = 0,
    ClipsDescendants = true
}, gui)

corner(main, 17)
outline(main, CONFIG.accent, 0.48, 1.2)

--==================================================
-- HEADER
--==================================================

local header = create("Frame", {
    Size = UDim2.new(1, 0, 0, 65),
    BackgroundColor3 = CONFIG.panel,
    BorderSizePixel = 0,
    ZIndex = 5
}, main)

corner(header, 15)

label(
    header,
    "◆  QVVB",
    UDim2.fromOffset(130, 32),
    UDim2.fromOffset(19, 8),
    CONFIG.accent,
    Enum.Font.GothamBlack,
    21
)

label(
    header,
    "ANTI-AFK ENGINE",
    UDim2.fromOffset(130, 17),
    UDim2.fromOffset(21, 38),
    CONFIG.muted,
    Enum.Font.GothamBold,
    9
)

local control_tab = button(
    header,
    "CONTROL",
    UDim2.fromOffset(85, 32),
    UDim2.new(1, -248, 0, 16)
)

local config_tab = button(
    header,
    "CONFIG",
    UDim2.fromOffset(85, 32),
    UDim2.new(1, -156, 0, 16)
)

-- FIXED HEADER BUTTON POSITIONS
local minimize = button(
    header,
    "—",
    UDim2.fromOffset(32, 32),
    UDim2.new(1, -70, 0, 16)
)

local close = button(
    header,
    "×",
    UDim2.fromOffset(32, 32),
    UDim2.new(1, -32, 0, 16),
    Color3.fromRGB(83, 30, 43)
)

--==================================================
-- PAGE CONTAINER
--==================================================

local pages = create("Frame", {
    Size = UDim2.new(1, 0, 1, -65),
    Position = UDim2.fromOffset(0, 65),
    BackgroundTransparency = 1,
    ClipsDescendants = true
}, main)

local control_page = create("Frame", {
    Size = UDim2.fromScale(1, 1),
    BackgroundTransparency = 1,
    Visible = true
}, pages)

-- FIX: CONFIG IS NOW A SCROLLING FRAME
local config_page = create("ScrollingFrame", {
    Name = "ConfigPage",
    Size = UDim2.fromScale(1, 1),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    Visible = false,
    Active = true,
    ScrollingEnabled = true,
    ScrollingDirection = Enum.ScrollingDirection.Y,
    ScrollBarThickness = 5,
    ScrollBarImageColor3 = CONFIG.accent,
    ScrollBarImageTransparency = 0.2,
    CanvasSize = UDim2.new(0, 0, 0, 465),
    ElasticBehavior = Enum.ElasticBehavior.WhenScrollable
}, pages)

--==================================================
-- CONTROL PAGE
--==================================================

label(
    control_page,
    "ANTI-AFK PROTECTION",
    UDim2.fromOffset(450, 35),
    UDim2.fromOffset(23, 17),
    CONFIG.text,
    Enum.Font.GothamBold,
    21
)

label(
    control_page,
    "Automated character activity system",
    UDim2.fromOffset(450, 22),
    UDim2.fromOffset(23, 51),
    CONFIG.muted,
    Enum.Font.Gotham,
    12
)

local status_card = card(
    control_page,
    UDim2.fromOffset(23, 89),
    UDim2.new(1, -46, 0, 103)
)

local status_dot = create("Frame", {
    Size = UDim2.fromOffset(12, 12),
    Position = UDim2.fromOffset(19, 26),
    BackgroundColor3 = CONFIG.danger,
    BorderSizePixel = 0
}, status_card)

corner(status_dot, 20)

local status_title = label(
    status_card,
    "SYSTEM DISABLED",
    UDim2.fromOffset(300, 24),
    UDim2.fromOffset(43, 15),
    CONFIG.danger,
    Enum.Font.GothamBold,
    13
)

local status_description = label(
    status_card,
    "Waiting for activation",
    UDim2.fromOffset(350, 22),
    UDim2.fromOffset(43, 47),
    CONFIG.muted,
    Enum.Font.Gotham,
    11
)

local interval_card = card(
    control_page,
    UDim2.fromOffset(23, 204),
    UDim2.new(1, -46, 0, 57)
)

label(
    interval_card,
    "MOVEMENT INTERVAL",
    UDim2.fromOffset(230, 25),
    UDim2.fromOffset(16, 15),
    CONFIG.muted,
    Enum.Font.GothamBold,
    11
)

local interval_value = label(
    interval_card,
    "10 SECONDS",
    UDim2.fromOffset(150, 25),
    UDim2.new(1, -166, 0, 15),
    CONFIG.accent,
    Enum.Font.GothamBold,
    12
)

interval_value.TextXAlignment = Enum.TextXAlignment.Right

local toggle = button(
    control_page,
    "ENABLE PROTECTION",
    UDim2.new(1, -46, 0, 47),
    UDim2.fromOffset(23, 278),
    Color3.fromRGB(0, 75, 62)
)

toggle.TextColor3 = CONFIG.accent
toggle.TextSize = 13
outline(toggle, CONFIG.accent, 0.7, 1)

local stats_card = card(
    control_page,
    UDim2.fromOffset(23, 341),
    UDim2.new(1, -46, 0, 52)
)

local stats = label(
    stats_card,
    "MOVEMENTS: 0   |   SESSION: 00:00:00",
    UDim2.new(1, -30, 1, 0),
    UDim2.fromOffset(15, 0),
    CONFIG.muted,
    Enum.Font.GothamBold,
    11
)

label(
    control_page,
    "◆  CONFIGURE YOUR MOVEMENT ENGINE IN CONFIG",
    UDim2.new(1, -46, 0, 20),
    UDim2.fromOffset(23, 405),
    CONFIG.accent,
    Enum.Font.GothamBold,
    9
)

--==================================================
-- CONFIG PAGE HEADER
--==================================================

label(
    config_page,
    "CONFIGURATION",
    UDim2.fromOffset(450, 34),
    UDim2.fromOffset(23, 13),
    CONFIG.text,
    Enum.Font.GothamBold,
    21
)

label(
    config_page,
    "Customize when and how your character moves",
    UDim2.fromOffset(450, 21),
    UDim2.fromOffset(23, 47),
    CONFIG.muted,
    Enum.Font.Gotham,
    11
)

--==================================================
-- INTERVAL SETTINGS
--==================================================

local interval_settings = card(
    config_page,
    UDim2.fromOffset(23, 79),
    UDim2.new(1, -46, 0, 119)
)

label(
    interval_settings,
    "01  /  MOVEMENT INTERVAL",
    UDim2.fromOffset(350, 24),
    UDim2.fromOffset(16, 12),
    CONFIG.text,
    Enum.Font.GothamBold,
    12
)

label(
    interval_settings,
    "Choose the delay between movement cycles",
    UDim2.fromOffset(390, 19),
    UDim2.fromOffset(16, 37),
    CONFIG.muted,
    Enum.Font.Gotham,
    10
)

local function update_interval_buttons()
    for value, item in pairs(interval_buttons) do
        local selected = CONFIG.interval == value

        tween(item, {
            BackgroundColor3 = selected
                and Color3.fromRGB(0, 77, 62)
                or CONFIG.panel2
        }, 0.16)

        item.TextColor3 = selected and CONFIG.accent or CONFIG.muted

        local border = item:FindFirstChildOfClass("UIStroke")
        if border then
            border.Color = selected and CONFIG.accent or CONFIG.panel3
            border.Transparency = selected and 0.15 or 0.6
        end
    end

    interval_value.Text = tostring(CONFIG.interval) .. " SECONDS"
end

for index, value in ipairs(INTERVALS) do
    local item = button(
        interval_settings,
        tostring(value) .. " SEC",
        UDim2.fromOffset(94, 38),
        UDim2.fromOffset(16 + (index - 1) * 104, 68)
    )

    outline(item, CONFIG.panel3, 0.55, 1)
    interval_buttons[value] = item

    item.MouseButton1Click:Connect(function()
        if destroyed then return end
        CONFIG.interval = value
        update_interval_buttons()
    end)
end

--==================================================
-- MOVEMENT ACTION SETTINGS
--==================================================

local action_settings = card(
    config_page,
    UDim2.fromOffset(23, 211),
    UDim2.new(1, -46, 0, 187)
)

label(
    action_settings,
    "02  /  MOVEMENT ACTIONS",
    UDim2.fromOffset(350, 24),
    UDim2.fromOffset(16, 12),
    CONFIG.text,
    Enum.Font.GothamBold,
    12
)

label(
    action_settings,
    "Enable or disable each action individually",
    UDim2.fromOffset(390, 19),
    UDim2.fromOffset(16, 37),
    CONFIG.muted,
    Enum.Font.Gotham,
    10
)

local function update_action_button(name)
    local item = action_buttons[name]
    if not item then return end

    local active = ACTIONS[name]

    local indicator = item:FindFirstChild("Indicator")
    local action_label = item:FindFirstChild("ActionLabel")
    local state_label = item:FindFirstChild("StateLabel")
    local border = item:FindFirstChildOfClass("UIStroke")

    if active then
        tween(item, {
            BackgroundColor3 = Color3.fromRGB(0, 65, 54)
        }, 0.15)

        indicator.BackgroundColor3 = CONFIG.accent
        action_label.TextColor3 = CONFIG.text
        state_label.Text = "ON"
        state_label.TextColor3 = CONFIG.accent

        border.Color = CONFIG.accent
        border.Transparency = 0.55
    else
        tween(item, {
            BackgroundColor3 = CONFIG.panel2
        }, 0.15)

        indicator.BackgroundColor3 = CONFIG.muted
        action_label.TextColor3 = CONFIG.muted
        state_label.Text = "OFF"
        state_label.TextColor3 = CONFIG.muted

        border.Color = CONFIG.panel3
        border.Transparency = 0.55
    end
end

local action_layout = {
    {name = "W", title = "FORWARD", x = 16, y = 68},
    {name = "A", title = "LEFT", x = 222, y = 68},
    {name = "S", title = "BACKWARD", x = 16, y = 108},
    {name = "D", title = "RIGHT", x = 222, y = 108},
    {name = "Jump", title = "JUMP", x = 16, y = 148}
}

for _, data in ipairs(action_layout) do
    local item = create("TextButton", {
        Name = data.name .. "Option",
        Size = UDim2.fromOffset(194, 34),
        Position = UDim2.fromOffset(data.x, data.y),
        BackgroundColor3 = CONFIG.panel2,
        BorderSizePixel = 0,
        Text = "",
        AutoButtonColor = false
    }, action_settings)

    corner(item, 8)
    outline(item, CONFIG.panel3, 0.55, 1)

    local indicator = create("Frame", {
        Name = "Indicator",
        Size = UDim2.fromOffset(8, 8),
        Position = UDim2.fromOffset(11, 13),
        BackgroundColor3 = CONFIG.accent,
        BorderSizePixel = 0
    }, item)

    corner(indicator, 10)

    local action_label = label(
        item,
        data.title,
        UDim2.fromOffset(105, 25),
        UDim2.fromOffset(27, 4),
        CONFIG.text,
        Enum.Font.GothamBold,
        10
    )
    action_label.Name = "ActionLabel"

    local state_label = label(
        item,
        "ON",
        UDim2.fromOffset(35, 24),
        UDim2.new(1, -44, 0, 5),
        CONFIG.accent,
        Enum.Font.GothamBlack,
        10
    )
    state_label.Name = "StateLabel"
    state_label.TextXAlignment = Enum.TextXAlignment.Right

    action_buttons[data.name] = item

    item.MouseButton1Click:Connect(function()
        if destroyed then return end

        ACTIONS[data.name] = not ACTIONS[data.name]
        update_action_button(data.name)
    end)

    update_action_button(data.name)
end

--==================================================
-- CONFIG FOOTER
--==================================================

local config_footer = create("Frame", {
    Size = UDim2.new(1, -46, 0, 36),
    Position = UDim2.fromOffset(23, 414),
    BackgroundColor3 = Color3.fromRGB(0, 45, 39),
    BorderSizePixel = 0
}, config_page)

corner(config_footer, 9)
outline(config_footer, CONFIG.accent, 0.82, 1)

label(
    config_footer,
    "◆  CHANGES APPLY AUTOMATICALLY",
    UDim2.new(1, -25, 1, 0),
    UDim2.fromOffset(13, 0),
    CONFIG.accent,
    Enum.Font.GothamBold,
    9
)

--==================================================
-- PAGE SWITCHING
--==================================================

local function show_page(page)
    control_page.Visible = page == "control"
    config_page.Visible = page == "config"

    if page == "config" then
        config_page.CanvasPosition = Vector2.zero
    end

    tween(control_tab, {
        BackgroundColor3 = page == "control"
            and Color3.fromRGB(0, 75, 60)
            or CONFIG.panel2
    }, 0.15)

    tween(config_tab, {
        BackgroundColor3 = page == "config"
            and Color3.fromRGB(0, 75, 60)
            or CONFIG.panel2
    }, 0.15)

    control_tab.TextColor3 = page == "control"
        and CONFIG.accent or CONFIG.muted

    config_tab.TextColor3 = page == "config"
        and CONFIG.accent or CONFIG.muted
end

control_tab.MouseButton1Click:Connect(function()
    if not destroyed then
        show_page("control")
    end
end)

config_tab.MouseButton1Click:Connect(function()
    if not destroyed then
        show_page("config")
    end
end)

--==================================================
-- MOVEMENT ENGINE
--==================================================

local function get_player_controls()
    local success, result = pcall(function()
        local player_scripts = player:WaitForChild("PlayerScripts")
        local player_module = require(
            player_scripts:WaitForChild("PlayerModule")
        )

        return player_module:GetControls()
    end)

    return success and result or nil
end

local function get_humanoid()
    local character = player.Character
    if not character then return nil end

    local humanoid = character:FindFirstChildOfClass("Humanoid")

    if not humanoid or humanoid.Health <= 0 then
        return nil
    end

    return humanoid
end

local function stop_movement()
    if movement_connection then
        movement_connection:Disconnect()
        movement_connection = nil
    end

    if movement_humanoid then
        pcall(function()
            movement_humanoid:Move(Vector3.zero, false)
            movement_humanoid.Jump = false
        end)

        movement_humanoid = nil
    end
end

local function restore_controls()
    stop_movement()

    if player_controls then
        pcall(function()
            player_controls:Enable()
        end)
    end
end

local function get_enabled_directions()
    local choices = {}

    for _, key in ipairs({"W", "A", "S", "D"}) do
        if ACTIONS[key] then
            table.insert(choices, key)
        end
    end

    return choices
end

local function perform_random_movement()
    if not enabled or destroyed then return end

    local humanoid = get_humanoid()
    if not humanoid then return end

    local camera = workspace.CurrentCamera
    if not camera then return end

    local directions = get_enabled_directions()

    if #directions == 0 and not ACTIONS.Jump then
        status_description.Text = "No actions enabled in Config"
        return
    end

    stop_movement()
    movement_humanoid = humanoid

    local move_direction = Vector3.zero

    if #directions > 0 then
        local choice = directions[random:NextInteger(1, #directions)]

        local forward = Vector3.new(
            camera.CFrame.LookVector.X,
            0,
            camera.CFrame.LookVector.Z
        )

        local right = Vector3.new(
            camera.CFrame.RightVector.X,
            0,
            camera.CFrame.RightVector.Z
        )

        if forward.Magnitude > 0.001 and right.Magnitude > 0.001 then
            forward = forward.Unit
            right = right.Unit

            if choice == "W" then
                move_direction = forward
            elseif choice == "S" then
                move_direction = -forward
            elseif choice == "A" then
                move_direction = -right
            elseif choice == "D" then
                move_direction = right
            end
        end
    end

    -- FIX: JUMP IS ATTEMPTED EVERY CYCLE WHEN ENABLED.
    if ACTIONS.Jump then
        if humanoid.FloorMaterial ~= Enum.Material.Air then
            humanoid.Jump = true
            humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
        end
    end

    local start_time = os.clock()
    movement_count += 1

    status_description.Text = "Movement cycle running"

    movement_connection = RunService.RenderStepped:Connect(function()
        if not enabled or destroyed then
            stop_movement()
            return
        end

        if not humanoid.Parent or humanoid.Health <= 0 then
            stop_movement()
            return
        end

        if os.clock() - start_time >= CONFIG.movement_duration then
            stop_movement()
            return
        end

        if move_direction.Magnitude > 0 then
            humanoid:Move(move_direction, false)
        end
    end)

    task.wait(CONFIG.movement_duration)
    stop_movement()
end

local function start_engine()
    if movement_thread then return end

    player_controls = get_player_controls()

    if player_controls then
        pcall(function()
            player_controls:Disable()
        end)
    end

    movement_thread = task.spawn(function()
        while enabled and not destroyed do
            perform_random_movement()

            local elapsed = 0
            local wait_time = CONFIG.interval

            while elapsed < wait_time and enabled and not destroyed do
                task.wait(0.1)
                elapsed += 0.1
            end
        end

        restore_controls()
        movement_thread = nil
    end)
end

local function stop_engine()
    enabled = false
    restore_controls()
    status_description.Text = "Waiting for activation"
end

--==================================================
-- ENABLE / DISABLE
--==================================================

local function update_state()
    if enabled then
        status_title.Text = "SYSTEM ACTIVE"
        status_title.TextColor3 = CONFIG.accent
        status_dot.BackgroundColor3 = CONFIG.accent
        status_description.Text = "Movement automation running"
        toggle.Text = "DISABLE PROTECTION"

        tween(toggle, {
            BackgroundColor3 = Color3.fromRGB(90, 34, 47)
        }, 0.2)
    else
        status_title.Text = "SYSTEM DISABLED"
        status_title.TextColor3 = CONFIG.danger
        status_dot.BackgroundColor3 = CONFIG.danger
        status_description.Text = "Waiting for activation"
        toggle.Text = "ENABLE PROTECTION"

        tween(toggle, {
            BackgroundColor3 = Color3.fromRGB(0, 75, 62)
        }, 0.2)
    end
end

toggle.MouseButton1Click:Connect(function()
    if destroyed then return end

    if enabled then
        stop_engine()
    else
        enabled = true
        start_engine()
    end

    update_state()
end)

--==================================================
-- DRAGGING
--==================================================

local dragging = false
local drag_start
local window_start

header.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        dragging = true
        drag_start = input.Position
        window_start = main.Position
    end
end)

UIS.InputChanged:Connect(function(input)
    if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then
        local delta = input.Position - drag_start

        main.Position = UDim2.new(
            window_start.X.Scale,
            window_start.X.Offset + delta.X,
            window_start.Y.Scale,
            window_start.Y.Offset + delta.Y
        )
    end
end)

UIS.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        dragging = false
    end
end)

--==================================================
-- MINIMIZE
--==================================================

minimize.MouseButton1Click:Connect(function()
    if destroyed then return end

    minimized = not minimized

    if minimized then
        tween(main, {
            Size = UDim2.fromOffset(520, 65)
        }, 0.3)

        minimize.Text = "+"
    else
        tween(main, {
            Size = UDim2.fromOffset(520, 470)
        }, 0.3)

        minimize.Text = "—"
    end
end)

--==================================================
-- CLOSE
--==================================================

close.MouseButton1Click:Connect(function()
    if destroyed then return end

    destroyed = true
    stop_engine()
    gui:Destroy()
end)

--==================================================
-- INSERT SHOW / HIDE
--==================================================

UIS.InputBegan:Connect(function(input, processed)
    if processed or destroyed then return end

    if input.KeyCode == Enum.KeyCode.Insert then
        gui_visible = not gui_visible

        if gui_visible then
            main.Visible = true
            main.Size = UDim2.fromOffset(0, 0)

            tween(main, {
                Size = minimized
                    and UDim2.fromOffset(520, 65)
                    or UDim2.fromOffset(520, 470)
            }, 0.35, Enum.EasingStyle.Back)
        else
            tween(main, {
                Size = UDim2.fromOffset(0, 0)
            }, 0.2)

            task.delay(0.22, function()
                if not gui_visible and gui.Parent then
                    main.Visible = false
                end
            end)
        end
    end
end)

--==================================================
-- LIVE STATISTICS
--==================================================

task.spawn(function()
    while gui.Parent and not destroyed do
        local elapsed = math.floor(os.clock() - started_at)

        stats.Text = string.format(
            "MOVEMENTS: %d   |   SESSION: %02d:%02d:%02d",
            movement_count,
            math.floor(elapsed / 3600),
            math.floor((elapsed % 3600) / 60),
            elapsed % 60
        )

        task.wait(1)
    end
end)

--==================================================
-- RESPAWN HANDLING
--==================================================

player.CharacterAdded:Connect(function()
    stop_movement()

    if enabled and not destroyed then
        task.wait(0.75)

        if enabled and not destroyed then
            player_controls = get_player_controls()

            if player_controls then
                pcall(function()
                    player_controls:Disable()
                end)
            end
        end
    end
end)

--==================================================
-- INITIALIZE
--==================================================

show_page("control")
update_interval_buttons()

main.Size = UDim2.fromOffset(0, 0)

tween(
    main,
    {Size = UDim2.fromOffset(520, 470)},
    0.55,
    Enum.EasingStyle.Back
)

print("[QVVB] FINAL BUILD INITIALIZED")
print("[QVVB] CONFIG PAGE: SCROLL ENABLED")
print("[QVVB] HEADER: FIXED")
print("[QVVB] JUMP: ENABLED PER CYCLE")
print("[QVVB] INSERT: SHOW / HIDE")
