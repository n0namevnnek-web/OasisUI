local import = ...
local Services = import("Core/Services")
local Util = import("Core/Util")
local Theme = import("Core/Theme")
local Drag = import("Core/Drag")
local Keybinds = import("Core/Keybinds")
local Layer = import("Components/Layer")

-- hud panels of a window: keybind list, watermark, mobile menu button
local Overlays = {}
Overlays.__index = Overlays

Overlays.KeybindDefaults = {
    Show = "All",                     -- "All" | "Active"
    Sort = "Added",                   -- "Added" | "Name" | "Key" | "Mode" | "Active first"
    Group = false,                    -- one caption per mode
    Layout = "Name · Key · Mode",     -- column order, see LAYOUTS
    ModeText = "Full",                -- "Full" | "Short" | "Hidden"
    KeyStyle = "Pill",                -- "Pill" | "Brackets" | "Plain"
    Title = true,
    MenuKey = false,
    HideWithMenu = false,
    Scale = 100,
    Width = 210,
    Transparency = 12,
}
Overlays.WatermarkDefaults = {
    Title = true,
    Fps = true,
    Ping = true,
    Time = true,
    User = false,
    Text = "",
    Scale = 100,
}
Overlays.Layouts = { "Name · Key · Mode", "Name · Mode · Key", "Mode · Name · Key", "Key · Name · Mode" }
Overlays.Sorts = { "Added", "Name", "Key", "Mode", "Active first" }
local LAYOUTS = {
    ["Name · Key · Mode"] = { "Name", "Key", "Mode" },
    ["Name · Mode · Key"] = { "Name", "Mode", "Key" },
    ["Mode · Name · Key"] = { "Mode", "Name", "Key" },
    ["Key · Name · Mode"] = { "Key", "Name", "Mode" },
}
local MODE_ORDER = { Toggle = 1, Hold = 2, Always = 3 }

local function defaults(target, source)
    for key, value in source do
        if target[key] == nil then target[key] = value end
    end
    return target
end

function Overlays.new(window)
    local interface = window.Interface
    interface.KeybindStyle = defaults(type(interface.KeybindStyle) == "table" and interface.KeybindStyle or {}, Overlays.KeybindDefaults)
    interface.WatermarkStyle = defaults(type(interface.WatermarkStyle) == "table" and interface.WatermarkStyle or {}, Overlays.WatermarkDefaults)
    local self = setmetatable({ Window = window, _queued = false }, Overlays)
    window.Maid:Give(Keybinds.Activity:Connect(function() self:RefreshBinds() end))
    return self
end

-- keeps a hud frame fully on screen (resolution changes, old saves)
local function clamp(frame)
    local bounds, size = Layer.Bounds(), frame.AbsoluteSize
    local position = frame.AbsolutePosition
    local x = math.clamp(position.X, 0, math.max(0, bounds.X - size.X))
    local y = math.clamp(position.Y, 0, math.max(0, bounds.Y - size.Y))
    frame.Position = UDim2.fromOffset(x, y)
end

-- positions are stored as absolute pixels, so a scale part can never get lost
local function savePosition(window, key, frame)
    clamp(frame)
    window.Interface[key] = { math.floor(frame.AbsolutePosition.X), math.floor(frame.AbsolutePosition.Y) }
    window:SaveState()
end

-- fallback(bounds) -> Vector2 for the first placement
local function restore(window, key, frame, fallback)
    local saved = window.Interface[key]
    local point = type(saved) == "table" and Vector2.new(tonumber(saved[1]) or 0, tonumber(saved[2]) or 0) or fallback(Layer.Bounds())
    frame.Position = UDim2.fromOffset(point.X, point.Y)
    task.defer(function() if frame.Parent then clamp(frame) end end)
    window.Maid:Give(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
        task.defer(function() if frame.Parent then clamp(frame) end end)
    end))
end

local function keybindsHome(bounds) return Vector2.new(14, math.floor(bounds.Y * 0.4)) end
local function watermarkHome() return Vector2.new(14, 14) end
local function mobileHome(bounds) return Vector2.new(14, math.floor(bounds.Y * 0.5) - 23) end

-- keybind list ----------------------------------------------------------------

function Overlays:_buildBinds()
    local window = self.Window
    local style = window.Interface.KeybindStyle
    local frame = window.Maid:Give(Util.New("Frame", {
        Name = "Keybinds",
        Size = UDim2.fromOffset(style.Width, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        Active = true,
        Theme = {
            BackgroundColor3 = "Surface",
            BackgroundTransparency = function() return style.Transparency / 100 end,
        },
        Parent = Layer.Hud,
    }))
    Util.Corner(8, frame)
    Util.Stroke(frame)
    Util.Padding(frame, 8, 10, 9, 10)
    Util.List(frame, 4)
    local scale = Util.New("UIScale", { Scale = style.Scale / 100, Parent = frame })

    local head = Util.New("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 18), LayoutOrder = 0, Parent = frame })
    Util.Icon("keyboard", { Size = UDim2.fromOffset(13, 13), Position = UDim2.fromOffset(0, 2), Color = "Accent", Parent = head })
    Util.Label({ Text = "Keybinds", TextSize = 12, Weight = Enum.FontWeight.SemiBold, Position = UDim2.fromOffset(20, 0), Size = UDim2.new(1, -60, 1, 0), Parent = head })
    local counter = Util.Label({
        TextSize = 10,
        Color = "TextMuted",
        Weight = Enum.FontWeight.SemiBold,
        TextXAlignment = Enum.TextXAlignment.Right,
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.fromScale(1, 0),
        Size = UDim2.new(0, 40, 1, 0),
        Parent = head,
    })
    local rule = Util.New("Frame", { Size = UDim2.new(1, 0, 0, 1), LayoutOrder = 1, Theme = { BackgroundColor3 = "Divider" }, Parent = frame })
    Util.New("UIGradient", { Transparency = NumberSequence.new(0, 1), Parent = rule })

    restore(window, "KeybindListPos", frame, keybindsHome)
    window.Maid:Give(Drag.Attach(frame, frame, { OnEnd = function(moved) if moved then savePosition(window, "KeybindListPos", frame) end end }))
    self.Binds, self.BindScale, self.BindHead, self.BindRule, self.BindCounter = frame, scale, head, rule, counter
    self.BindRows, self.BindStates = {}, {}
end

function Overlays:SetKeybindList(on)
    local window = self.Window
    window.Interface.KeybindList = on and true or false
    if on and not self.Binds then self:_buildBinds() end
    self:UpdateVisibility()
    self:RefreshBinds()
end

function Overlays:SetKeybindStyle(key, value)
    local style = self.Window.Interface.KeybindStyle
    style[key] = value
    if self.Binds then
        self.Binds.Size = UDim2.fromOffset(style.Width, 0)
        self.BindScale.Scale = style.Scale / 100
        Theme.Refresh(self.Binds)
    end
    self:UpdateVisibility()
    self:RefreshBinds()
    self.Window:SaveState()
end

function Overlays:ResetPosition(which)
    local window = self.Window
    if which == "Keybinds" and self.Binds then
        window.Interface.KeybindListPos = nil
        local home = keybindsHome(Layer.Bounds())
        self.Binds.Position = UDim2.fromOffset(home.X, home.Y)
    elseif which == "Watermark" and self.Watermark then
        window.Interface.WatermarkPos = nil
        self.Watermark.Position = UDim2.fromOffset(14, 14)
    end
    window:SaveState()
end

function Overlays:UpdateVisibility()
    local window = self.Window
    if self.Binds then
        local style = window.Interface.KeybindStyle
        self.Binds.Visible = window.Interface.KeybindList and not (style.HideWithMenu and window.Visible)
    end
    if self.Watermark then self.Watermark.Visible = window.Interface.Watermark end
end

function Overlays:RefreshBinds()
    if not self.Binds or not self.Binds.Visible or self._queued then return end
    self._queued = true
    task.defer(function()
        self._queued = false
        self:_paintBinds()
    end)
end

-- every bound owner as { Title, Binding, Active, Order }
function Overlays:_entries()
    local window = self.Window
    local style = window.Interface.KeybindStyle
    local list = {}
    for order, owner in window._binds do
        local binding = owner.Binding
        if binding and binding.Key and owner.Visible ~= false then
            local title, active = owner:BindInfo()
            table.insert(list, { Title = title, Binding = binding, Active = active or binding.Held, Order = order })
        end
    end
    local menu = window.MenuBinding
    if style.MenuKey and menu and menu.Key then
        table.insert(list, { Title = "Menu", Binding = menu, Active = window.Visible, Order = 0 })
    end
    if style.Show == "Active" then
        for index = #list, 1, -1 do
            if not list[index].Active then table.remove(list, index) end
        end
    end
    local sort = style.Sort
    table.sort(list, function(a, b)
        if style.Group and a.Binding.Mode ~= b.Binding.Mode then
            return (MODE_ORDER[a.Binding.Mode] or 9) < (MODE_ORDER[b.Binding.Mode] or 9)
        end
        if sort == "Name" then return a.Title:lower() < b.Title:lower() end
        if sort == "Key" then return Util.KeyLabel(a.Binding.Key) < Util.KeyLabel(b.Binding.Key) end
        if sort == "Mode" and a.Binding.Mode ~= b.Binding.Mode then
            return (MODE_ORDER[a.Binding.Mode] or 9) < (MODE_ORDER[b.Binding.Mode] or 9)
        end
        if sort == "Active first" and a.Active ~= b.Active then return a.Active end
        return a.Order < b.Order
    end)
    return list
end

-- state.Active colours the cell; painted adds the themed instances for an in-place repaint
local function keyCell(parent, entry, style, order, state, painted)
    local label = Util.KeyLabel(entry.Binding.Key)
    if style.KeyStyle == "Brackets" then label = "[" .. label .. "]" end
    local function color(t) return state.Active and t.Accent or t.TextMuted end
    if style.KeyStyle == "Pill" then
        local pill = Util.New("Frame", {
            AutomaticSize = Enum.AutomaticSize.X,
            Size = UDim2.fromOffset(0, 15),
            LayoutOrder = order,
            Theme = {
                BackgroundColor3 = function(t) return state.Active and t.Accent or t.Elevated end,
                BackgroundTransparency = function() return state.Active and 0.75 or 0.2 end,
            },
            Parent = parent,
        })
        Util.Corner(4, pill)
        Util.Padding(pill, 0, 5, 0, 5)
        local text = Util.Label({ Text = label, TextSize = 10, Weight = Enum.FontWeight.Bold, Theme = { TextColor3 = color }, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromScale(0, 1), Parent = pill })
        table.insert(painted, pill)
        table.insert(painted, text)
        return pill
    end
    local text = Util.Label({ Text = label, TextSize = 10, Weight = Enum.FontWeight.Bold, Theme = { TextColor3 = color }, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromScale(0, 1), LayoutOrder = order, Parent = parent })
    table.insert(painted, text)
    return text
end

-- what the rows are built from; an on / off change alone repaints the rows in place
local function shape(style, entries)
    local parts = { style.Show, style.Sort, tostring(style.Group), style.Layout, style.ModeText, style.KeyStyle }
    -- these put active rows elsewhere or drop inactive ones
    local moves = style.Show == "Active" or style.Sort == "Active first"
    for _, entry in entries do
        table.insert(parts, tostring(entry.Title) .. "\0" .. tostring(entry.Binding.Key) .. "\0" .. tostring(entry.Binding.Mode)
            .. (moves and tostring(entry.Active) or ""))
    end
    return table.concat(parts, "\1")
end

function Overlays:_paintBinds()
    local frame = self.Binds
    if not frame then return end
    local window = self.Window
    local style = window.Interface.KeybindStyle
    self.BindHead.Visible = style.Title
    self.BindRule.Visible = style.Title

    local entries = self:_entries()
    local active = 0
    for _, entry in entries do
        if entry.Active then active += 1 end
    end
    self.BindCounter.Text = active .. "/" .. #entries

    -- a key press fires this; the rows stay unless what they show changed
    local layout = shape(style, entries)
    if layout == self._bindShape then
        for index, entry in entries do
            local row = self.BindStates[index]
            if row.State.Active ~= entry.Active then
                row.State.Active = entry.Active
                for _, inst in row.Painted do Theme.Refresh(inst) end
            end
        end
        return
    end
    self._bindShape = layout
    for _, row in self.BindRows do row:Destroy() end
    table.clear(self.BindRows)
    self.BindStates = {}

    local columns = LAYOUTS[style.Layout] or LAYOUTS[Overlays.KeybindDefaults.Layout]
    local order, group = 2, nil
    for _, entry in entries do
        local mode = entry.Binding.Mode
        if style.Group and mode ~= group then
            group = mode
            local caption = Util.Label({
                Text = string.upper(mode),
                TextSize = 9,
                Weight = Enum.FontWeight.Bold,
                Color = "TextMuted",
                Size = UDim2.new(1, 0, 0, 14),
                LayoutOrder = order,
                Parent = frame,
            })
            table.insert(self.BindRows, caption)
            order += 1
        end
        local row = Util.New("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 17), LayoutOrder = order, Parent = frame })
        Util.List(row, 6, Enum.FillDirection.Horizontal, nil, Enum.VerticalAlignment.Center)
        local state, painted = { Active = entry.Active }, {}
        table.insert(self.BindStates, { State = state, Painted = painted })
        for index, column in columns do
            if column == "Name" then
                local name = Util.Label({
                    Text = entry.Title,
                    TextSize = 11,
                    Weight = Enum.FontWeight.Medium,
                    Theme = { TextColor3 = function(t) return state.Active and t.Text or t.TextMuted end },
                    TextTruncate = Enum.TextTruncate.AtEnd,
                    Size = UDim2.new(0, 0, 1, 0),
                    LayoutOrder = index,
                    Parent = row,
                })
                Util.New("UIFlexItem", { FlexMode = Enum.UIFlexMode.Fill, Parent = name })
                table.insert(painted, name)
            elseif column == "Key" then
                keyCell(row, entry, style, index, state, painted)
            elseif column == "Mode" and style.ModeText ~= "Hidden" then
                Util.Label({
                    Text = style.ModeText == "Short" and mode:sub(1, 1) or mode,
                    TextSize = 10,
                    Color = "TextMuted",
                    AutomaticSize = Enum.AutomaticSize.X,
                    Size = UDim2.fromScale(0, 1),
                    LayoutOrder = index,
                    Parent = row,
                })
            end
        end
        table.insert(self.BindRows, row)
        order += 1
    end
    if #entries == 0 then
        table.insert(self.BindRows, Util.Label({
            Text = style.Show == "Active" and "Nothing active" or "No keys bound",
            TextSize = 11,
            Color = "TextMuted",
            Size = UDim2.new(1, 0, 0, 17),
            LayoutOrder = 2,
            Parent = frame,
        }))
    end
end

-- watermark -------------------------------------------------------------------

function Overlays:SetWatermark(on)
    local window = self.Window
    window.Interface.Watermark = on and true or false
    if on and not self.Watermark then
        local frame = window.Maid:Give(Util.New("Frame", {
            Name = "Watermark",
            AutomaticSize = Enum.AutomaticSize.X,
            Size = UDim2.fromOffset(0, 28),
            Active = true,
            Theme = { BackgroundColor3 = "Surface", BackgroundTransparency = function(t) return math.min(t.SurfaceTransparency, 0.12) end },
            Parent = Layer.Hud,
        }))
        Util.Corner(7, frame)
        Util.Stroke(frame)
        Util.Padding(frame, 0, 12, 0, 10)
        Util.List(frame, 8, Enum.FillDirection.Horizontal, nil, Enum.VerticalAlignment.Center)
        local logo = Util.Icon(window.Def.Icon or "sparkles", { Size = UDim2.fromOffset(14, 14), LayoutOrder = 1, Theme = { ImageColor3 = function() return Color3.new(1, 1, 1) end }, Parent = frame })
        Util.New("UIGradient", { Rotation = 45, Theme = { Color = function(t) return ColorSequence.new(t.Accent, t.AccentAlt) end }, Parent = logo })
        local text = Util.Label({ TextSize = 11, Weight = Enum.FontWeight.Medium, RichText = true, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromScale(0, 1), LayoutOrder = 2, Parent = frame })
        local scale = Util.New("UIScale", { Scale = window.Interface.WatermarkStyle.Scale / 100, Parent = frame })
        restore(window, "WatermarkPos", frame, watermarkHome)
        window.Maid:Give(Drag.Attach(frame, frame, { OnEnd = function(moved) if moved then savePosition(window, "WatermarkPos", frame) end end }))

        local frames, elapsed, fps = 0, 0, 0
        local function paint()
            local style = window.Interface.WatermarkStyle
            scale.Scale = style.Scale / 100
            local current = Theme.Current
            local accent = "#" .. current.Accent:ToHex()
            local muted = "#" .. current.TextMuted:ToHex()
            local parts = {}
            if style.Title then table.insert(parts, string.format('<font color="%s"><b>%s</b></font>', accent, window.TitleLabel.Text)) end
            local custom = self.WatermarkText
            if type(custom) == "function" then
                local ok, value = pcall(custom)
                custom = ok and value or nil
            end
            if custom and custom ~= "" then table.insert(parts, tostring(custom)) end
            if style.Text ~= "" then table.insert(parts, style.Text) end
            if style.User then table.insert(parts, Services.Players.LocalPlayer.DisplayName) end
            if style.Fps then table.insert(parts, fps .. " fps") end
            if style.Ping then
                local ping = 0
                pcall(function() ping = math.floor(Services.Players.LocalPlayer:GetNetworkPing() * 1000 + 0.5) end)
                table.insert(parts, ping .. " ms")
            end
            if style.Time then table.insert(parts, os.date("%H:%M")) end
            text.Text = table.concat(parts, string.format(' <font color="%s">|</font> ', muted))
        end
        window.Maid:Give(Services.RunService.RenderStepped:Connect(function(dt)
            frames += 1
            elapsed += dt
            if elapsed < 0.5 or not frame.Visible then return end
            fps = math.floor(frames / elapsed + 0.5)
            frames, elapsed = 0, 0
            paint()
        end))
        self.Watermark, self.PaintWatermark = frame, paint
        paint()
    end
    self:UpdateVisibility()
end

function Overlays:SetWatermarkStyle(key, value)
    self.Window.Interface.WatermarkStyle[key] = value
    if self.PaintWatermark then self.PaintWatermark() end
    self.Window:SaveState()
end

-- text or function shown after the title; set by scripts with Window:SetWatermark
function Overlays:SetWatermarkText(value)
    self.WatermarkText = value
    if self.PaintWatermark then self.PaintWatermark() end
end

-- mobile button ---------------------------------------------------------------

function Overlays:_buildLiquidOpenButton(config)
    local window = self.Window
    local compact = Util.Touch()
    local width, height = compact and 214 or 286, compact and 34 or 40
    local openWidth, openHeight = compact and 260 or 340, compact and 68 or 76
    local root = window.Maid:Give(Util.New("Frame", {
        Name = "MenuButton", Active = true, ClipsDescendants = true,
        Size = UDim2.fromOffset(width, height),
        Theme = { BackgroundColor3 = "Surface", BackgroundTransparency = function(t) return math.max(t.SurfaceTransparency or 0.18, 0.2) end },
        Parent = Layer.Overlay,
    }))
    local corner = Util.Corner(UDim.new(0, compact and 15 or 21), root)
    local hover = false
    local stroke = Util.Stroke(root, "Accent", function() return hover and 0.12 or 0.38 end, 1.25)
    Util.New("UIGradient", { Rotation = 18, Theme = { Color = function(t) return ColorSequence.new({ColorSequenceKeypoint.new(0,t.Surface),ColorSequenceKeypoint.new(.5,t.Background),ColorSequenceKeypoint.new(1,t.Surface)}) end }, Parent = root })
    local bar = Util.New("TextButton", {
        Name = "IslandBar", Size = UDim2.new(1, 0, 0, height), Text = "", AutoButtonColor = false,
        BackgroundTransparency = 1, Parent = root,
    })
    Util.Icon(config.Logo or window.Def.Icon or "sparkles", {
        Size = UDim2.fromOffset(compact and 15 or 20, compact and 15 or 20),
        Position = UDim2.new(0, compact and 8 or 14, 0.5, compact and -7 or -10),
        Color = Color3.new(1, 1, 1), Parent = bar,
    })
    local displayTitle = config.Title or tostring(window.Def.Title or "Menu"):gsub("%s+v%d+[%d%.]*$", "")
    local name = Util.New("TextLabel", {
        Position = UDim2.fromOffset(compact and 28 or 40, 0), Size = UDim2.fromOffset(compact and 82 or 112, height),
        BackgroundTransparency = 1, Text = displayTitle,
        TextSize = compact and 11 or 13, Font = Enum.Font.GothamSemibold,
        TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
        Theme = { TextColor3 = "Text" }, Parent = bar,
    })
    local status = Util.New("TextLabel", {
        Position = UDim2.fromOffset(compact and 112 or 154, 0), Size = UDim2.fromOffset(compact and 42 or 52, height),
        BackgroundTransparency = 1, Text = config.Status or "OPEN",
        TextSize = compact and 8 or 9, Font = Enum.Font.GothamMedium,
        TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
        Theme = { TextColor3 = "SubText" }, Parent = bar,
    })
    local stats = Util.New("TextLabel", {
        Position = UDim2.new(1, compact and -80 or -104, 0, 0), Size = UDim2.fromOffset(compact and 54 or 72, height),
        BackgroundTransparency = 1, Text = "-- fps · --ms", Font = Enum.Font.Code,
        TextSize = compact and 8 or 10, TextXAlignment = Enum.TextXAlignment.Right, Visible = not compact,
        Theme = { TextColor3 = "TextMuted" }, Parent = bar,
    })
    local caret = Util.Icon("chevron-down", {
        Size = UDim2.fromOffset(compact and 12 or 14, compact and 12 or 14),
        Position = UDim2.new(1, compact and -19 or -24, 0.5, compact and -6 or -7),
        Color = "TextMuted", Parent = bar,
    })
    local drawer = Util.New("Frame", {
        Position = UDim2.fromOffset(10, height + 3), Size = UDim2.new(1, -20, 0, openHeight - height - 12),
        BackgroundTransparency = 1, Visible = false, Parent = root,
    })
    local function drawerButton(title, x, w)
        local button = Util.New("TextButton", {
            Size = UDim2.new(w, -3, 1, 0), Position = UDim2.new(x, 0, 0, 0),
            Text = title, TextSize = compact and 10 or 12, Font = Enum.Font.GothamMedium,
            AutoButtonColor = false, Theme = { BackgroundColor3 = "Elevated", BackgroundTransparency = 0.12, TextColor3 = "Text" },
            Parent = drawer,
        })
        Util.Corner(compact and 7 or 9, button)
        Util.Stroke(button, "Stroke", 0.55, 1)
        return button
    end
    local hide = drawerButton("Hide UI", 0, 0.64)
    local center = drawerButton("Center", 0.66, 0.34)
    local expanded = false
    local function setExpanded(value)
        value = value and true or false
        if expanded == value then return end
        expanded = value
        root.Position += UDim2.fromOffset(expanded and -(openWidth - width) / 2 or (openWidth - width) / 2, 0)
        if expanded then drawer.Visible = true end
        Util.Tween(root, 0.4, { Size = UDim2.fromOffset(expanded and openWidth or width, expanded and openHeight or height) }, Enum.EasingStyle.Back)
        Util.Tween(corner, 0.28, { CornerRadius = UDim.new(0, expanded and (compact and 14 or 18) or (compact and 15 or 21)) })
        caret.Image = Util.IconId(expanded and "chevron-up" or "chevron-down")
        if not expanded then task.delay(0.3, function() if root.Parent and not expanded then drawer.Visible = false end end) end
    end
    local home = config.Position
    local function placeAt(point)
        local origin = Layer.Overlay.AbsolutePosition
        root.Position = UDim2.fromOffset(point.X - origin.X, point.Y - origin.Y)
    end
    local function clampIsland()
        local bounds, size, point = Layer.Bounds(), root.AbsoluteSize, root.AbsolutePosition
        local topInset = Services.GuiService:GetGuiInset().Y
        placeAt(Vector2.new(math.clamp(point.X, 0, math.max(0, bounds.X - size.X)),
            math.clamp(point.Y, topInset + 4, math.max(topInset + 4, bounds.Y - size.Y))))
    end
    local saved = window.Interface.IslandPos
    local initialPoint
    if type(saved) == "table" then
        initialPoint = Vector2.new(tonumber(saved[1]) or 0, tonumber(saved[2]) or 0)
    else
        local bounds = Layer.Bounds()
        if typeof(home) == "UDim2" then
            local x = bounds.X * home.X.Scale + home.X.Offset
            if home.X.Scale == 0.5 then x -= width / 2 end
            initialPoint = Vector2.new(x, bounds.Y * home.Y.Scale + home.Y.Offset)
        else
            local topInset = Services.GuiService:GetGuiInset().Y
            initialPoint = Vector2.new(math.floor((bounds.X - width) / 2), topInset + (compact and 6 or 12))
        end
    end
    placeAt(initialPoint)
    -- Roblox can shift the overlay's safe-area origin after its first layout.
    task.delay(0.15, function() if root.Parent then placeAt(initialPoint); clampIsland() end end)
    window.Maid:Give(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
        task.defer(function() if root.Parent then clampIsland() end end)
    end))
    bar.InputBegan:Connect(function(input)
        if not Util.IsPress(input) then return end
        local origin = root.Position
        Drag.Follow(input, function(_, delta)
            if delta.Magnitude <= 3 then return end
            local scale = Layer.Scale or 1
            root.Position = UDim2.fromOffset(origin.X.Offset + delta.X / scale, origin.Y.Offset + delta.Y / scale)
        end, function(moved)
            if moved then
                if expanded then setExpanded(false) end
                clampIsland()
                local point = root.AbsolutePosition
                window.Interface.IslandPos = { math.floor(point.X), math.floor(point.Y) }
                window:SaveState()
            else
                window:SetMinimized(false)
            end
        end, bar)
    end)
    hide.Activated:Connect(function()
        window:SetVisible(not window.Visible)
        setExpanded(false)
        Util.Tween(root, 0.12, { Size = UDim2.fromOffset(width + 9, height + 4) })
        task.delay(0.12, function() if root.Parent and not expanded then Util.Tween(root, 0.26, { Size = UDim2.fromOffset(width, height) }, Enum.EasingStyle.Back) end end)
    end)
    center.Activated:Connect(function()
        window.Interface.Position = { 0, 0 }
        window.Root.Position = UDim2.new(0.5, 0, 0.5, 0)
        window:SaveState()
        setExpanded(false)
    end)
    root.MouseEnter:Connect(function() hover = true; Theme.Refresh(stroke, 0.15) end)
    root.MouseLeave:Connect(function() hover = false; Theme.Refresh(stroke, 0.15) end)
    local frames, elapsed = 0, 0
    window.Maid:Give(Services.RunService.Heartbeat:Connect(function(dt)
        if not root.Parent then return end
        frames += 1; elapsed += dt
        if elapsed < 0.6 then return end
        local fps = math.floor(frames / elapsed + 0.5)
        local ping = 0
        pcall(function() ping = math.floor(Services.Players.LocalPlayer:GetNetworkPing() * 1000 + 0.5) end)
        stats.Text = string.format("%d fps · %dms", fps, ping)
        status.Text = self._OpenButtonStatus or config.Status or "Active"
        if not window.Minimized and expanded then setExpanded(false) end
        frames, elapsed = 0, 0
    end))
    self._OpenButtonStatusLabel = status
    root.Visible = window.Minimized
    return root
end

function Overlays:SetOpenButtonStatus(value)
    self._OpenButtonStatus = value and tostring(value) or nil
    local label = self._OpenButtonStatusLabel
    if label then label.Text = self._OpenButtonStatus or "Active" end
end

function Overlays:SetMinimizeButtonVisible(visible)
    if self.Mobile then self.Mobile.Visible = visible and true or false end
end

function Overlays:SetMobileButton(on)
    local window = self.Window
    if on and not self.Mobile then
        local config = type(window.Def.OpenButton) == "table" and window.Def.OpenButton or {}
        if config.Style ~= "Classic" then
            self.Mobile = self:_buildLiquidOpenButton(config)
            self.Mobile.Visible = window.Minimized
            return
        end
        local button = window.Maid:Give(Util.New("ImageButton", {
            Name = "MenuButton",
            Size = UDim2.fromOffset(38, 38),
            Theme = { BackgroundColor3 = "Surface", BackgroundTransparency = function(t) return math.min(t.SurfaceTransparency, 0.1) end },
            Parent = Layer.Hud,
        }))
        Util.Corner(UDim.new(1, 0), button)
        Util.Stroke(button, "Accent", function() return 0.22 end, 1.35)
        local glow = Util.New("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.new(1, 8, 1, 8), ZIndex = button.ZIndex - 1,
            Theme = { BackgroundColor3 = "Accent", BackgroundTransparency = function() return 0.78 end },
            Parent = button,
        })
        Util.Corner(UDim.new(1, 0), glow)
        local logoShadow = Util.Icon(window.Def.Icon or "sparkles", {
            Size = UDim2.fromOffset(25, 25), AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.new(0.5, 1, 0.5, 2), ImageColor3 = Color3.new(0, 0, 0), ImageTransparency = 0.42,
            Parent = button,
        })
        local logo = Util.Icon(window.Def.Icon or "sparkles", {
            Size = UDim2.fromOffset(24, 24),
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            Theme = { ImageColor3 = function() return Color3.new(1, 1, 1) end },
            Parent = button,
        })
        Util.New("UIGradient", { Rotation = 45, Theme = { Color = function(t) return ColorSequence.new(t.Accent, t.AccentAlt) end }, Parent = logo })
        local buttonScale = Util.New("UIScale", { Scale = 1, Parent = button })
        local hover = false
        button.MouseEnter:Connect(function() hover = true; Util.Tween(buttonScale, 0.12, { Scale = 1.08 }) end)
        button.MouseLeave:Connect(function() hover = false; Util.Tween(buttonScale, 0.12, { Scale = 1 }) end)
        local lastPulse = 0
        window.Maid:Give(Services.RunService.Heartbeat:Connect(function()
            if not button.Visible or hover then return end
            local now = os.clock()
            if now - lastPulse < 2.8 then return end
            lastPulse = now
            Util.Tween(buttonScale, 0.16, { Scale = 1.06 })
            task.delay(0.18, function() if buttonScale.Parent and not hover then Util.Tween(buttonScale, 0.22, { Scale = 1 }) end end)
        end))
        restore(window, "MobilePos", button, mobileHome)
        window.Maid:Give(Drag.Attach(button, button, {
            Margin = 10,
            Scale = function() return Layer.Scale end,
            OnEnd = function(moved)
                if moved then
                    savePosition(window, "MobilePos", button)
                else
                    window:Toggle()
                end
            end,
        }))
        self.Mobile = button
    end
    if self.Mobile then
        local classic = type(window.Def.OpenButton) == "table" and window.Def.OpenButton.Style == "Classic"
        self.Mobile.Visible = on and (window.Minimized or classic) or false
    end
end

return Overlays
