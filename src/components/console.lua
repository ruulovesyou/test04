--!strict
-- src/components/console.lua
-- SubUI V19 Console / Code Viewer (monochrome borderless scrolling block, timestamps, log levels, maxLines ring buffer, Copy/Clear/Follow)

local utility = script.Parent.Parent.utility
local instance = require(utility.instance)
local runtime = require(utility.runtime)
local icons = require(utility.icons)
local style = require(utility.style)

local console = {}
console.__index = console

local function resolveClipboard(): ((string) -> ())?
    local ok, fn = pcall(function()
        local env = getfenv() :: any
        if typeof(env) == "table" and typeof(env["setclipboard"]) == "function" then
            return env["setclipboard"]
        end
        return nil
    end)
    return if ok and typeof(fn) == "function" then fn else nil
end

local function formatTimestamp(): string
    local sec = math.floor(os.clock())
    local mins = math.floor(sec / 60) % 60
    local hrs = math.floor(sec / 3600) % 24
    return string.format("%02d:%02d:%02d", hrs, mins, sec % 60)
end

local LEVEL_PREFIX: { [string]: string } = {
    info = "[INFO]",
    log = "[LOG]",
    warn = "[WARN]",
    error = "[ERR]",
    success = "[OK]",
}

function console.new(parentGroup: any, props: { [string]: any }?)
    props = props or {}
    local window = parentGroup._tab._window
    local tb = window._themeBinder
    local flag = props.Flag or props.flag or (props.Name or props.name or "Console")
    local titleText = props.Title or props.title or props.Name or props.name
    local descText = props.Description or props.description
    local hasTitle = typeof(titleText) == "string" and titleText ~= ""
    local hasDesc = typeof(descText) == "string" and descText ~= ""

    local panelHeight = math.max(48, tonumber(props.Height or props.height) or 120)
    local follow = props.Follow == true or props.follow == true
    local timestamps = props.Timestamps == true or props.timestamps == true
    local maxLines = math.max(10, math.floor(tonumber(props.MaxLines or props.maxLines) or 200))
    local initialText = tostring(props.Text or props.text or props.Code or props.code or "")

    local row = instance.create("Frame", {
        Name = flag .. "_Row",
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Parent = parentGroup._container,
    }) :: Frame
    instance.padding(row, 4, 8, 6, 8)
    instance.list(row, { Padding = UDim.new(0, 4) })

    if hasTitle then
        local hdr = instance.create("Frame", {
            Name = "Header",
            Size = UDim2.new(1, 0, 0, 18),
            BackgroundTransparency = 1,
            LayoutOrder = 1,
            Parent = row,
        })
        local titleLbl = instance.create("TextLabel", {
            Name = "Title",
            Text = titleText,
            Font = Enum.Font.GothamMedium,
            TextSize = style.Text.ComponentName,
            TextColor3 = tb:get("text"),
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            BackgroundTransparency = 1,
            Size = UDim2.new(1, -26, 1, 0),
            Parent = hdr,
        })
        tb:bind(titleLbl, "TextColor3", "text")

        local copyBtn = instance.create("TextButton", {
            Name = "CopyBtn",
            Text = "",
            AutoButtonColor = false,
            BackgroundColor3 = tb:get("hover"),
            BackgroundTransparency = 1,
            Size = UDim2.fromOffset(20, 18),
            Position = UDim2.new(1, -20, 0, 0),
            Parent = hdr,
        }) :: TextButton
        instance.corner(copyBtn, 4)
        local copyIcon = icons.create("copy", {
            Name = "Icon",
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(11, 11),
            ImageColor3 = tb:get("muted"),
            Parent = copyBtn,
        })
        if copyIcon then tb:bind(copyIcon, "ImageColor3", "muted") end
        instance.attachHover(copyBtn, tb, "transparent", "hover", nil, runtime, function() return window._animations end)
        copyBtn.MouseButton1Click:Connect(function()
            if not instance.isInteractive(row) or not window._popover:CanInteract(row) then return end
            local fn = resolveClipboard()
            if fn then
                pcall(fn, table.concat((row :: any)._lines or {}, "\n"))
            end
        end)
    end

    local panel = instance.create("Frame", {
        Name = "ConsolePanel",
        Size = UDim2.new(1, 0, 0, panelHeight),
        BackgroundColor3 = tb:get("input"),
        BorderSizePixel = 0,
        ClipsDescendants = true,
        LayoutOrder = 2,
        Parent = row,
    }) :: Frame
    instance.corner(panel, style.Radii.Control)
    instance.padding(panel, 8, 10, 8, 10)
    tb:bind(panel, "BackgroundColor3", "input")

    local scroller = instance.create("ScrollingFrame", {
        Name = "ConsoleScroll",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = 0,
        ScrollBarImageTransparency = 1,
        TopImage = "",
        MidImage = "",
        BottomImage = "",
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        CanvasSize = UDim2.new(0, 0, 0, 0),
        Parent = panel,
    }) :: ScrollingFrame

    local bodyLbl = instance.create("TextLabel", {
        Name = "Body",
        Text = "",
        RichText = true,
        Font = Enum.Font.Code,
        TextSize = 11,
        LineHeight = 1.35,
        TextColor3 = tb:get("text"),
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Top,
        TextWrapped = true,
        AutomaticSize = Enum.AutomaticSize.Y,
        Size = UDim2.new(1, 0, 0, 0),
        BackgroundTransparency = 1,
        Parent = scroller,
    }) :: TextLabel
    tb:bind(bodyLbl, "TextColor3", "text")

    if hasDesc then
        local descLbl = instance.create("TextLabel", {
            Name = "Description",
            Text = descText,
            Font = Enum.Font.Gotham,
            TextSize = 10,
            TextColor3 = tb:get("muted"),
            TextXAlignment = Enum.TextXAlignment.Left,
            TextWrapped = true,
            AutomaticSize = Enum.AutomaticSize.Y,
            Size = UDim2.new(1, 0, 0, 0),
            BackgroundTransparency = 1,
            LayoutOrder = 3,
            Parent = row,
        })
        tb:bind(descLbl, "TextColor3", "muted")
    end

    local lines: { { raw: string, level: string } } = {}
    local rawLines: { string } = {}
    (row :: any)._lines = rawLines

    local self = setmetatable({
        _window = window,
        _flag = flag,
        _row = row,
        _panel = panel,
        _scroller = scroller,
        _body = bodyLbl,
        _lines = lines,
        _rawLines = rawLines,
        _follow = follow,
        _timestamps = timestamps,
        _maxLines = maxLines,
        _props = props,
    }, console)

    local function colorHexForLevel(level: string): string
        local col = if level == "error" or level == "warn"
            then tb:get("text")
            elseif level == "success" then tb:get("accent")
            else tb:get("muted")
        return string.format("#%02X%02X%02X", math.round(col.R * 255), math.round(col.G * 255), math.round(col.B * 255))
    end

    local function render()
        local formatted = table.create(#lines)
        for i, entry in ipairs(lines) do
            local escaped = runtime.escapeRichText(entry.raw)
            if entry.level ~= "plain" and LEVEL_PREFIX[entry.level] then
                local hex = colorHexForLevel(entry.level)
                formatted[i] = string.format('<font color="%s">%s</font> %s', hex, LEVEL_PREFIX[entry.level], escaped)
            else
                formatted[i] = escaped
            end
        end
        bodyLbl.Text = table.concat(formatted, "\n")
        if self._follow then
            pcall(function()
                scroller.CanvasPosition = Vector2.new(0, 1000000)
            end)
        end
    end

    local function pushLine(lineStr: string, level: string)
        local textOut = if self._timestamps then ("[" .. formatTimestamp() .. "] " .. lineStr) else lineStr
        if #lines >= self._maxLines then
            table.remove(lines, 1)
            table.remove(rawLines, 1)
        end
        table.insert(lines, { raw = textOut, level = level })
        table.insert(rawLines, textOut)
    end

    function self:Set(text: string)
        table.clear(lines)
        table.clear(rawLines)
        local str = tostring(text or "")
        if str ~= "" then
            for seg in (str .. "\n"):gmatch("([^\n]*)\n") do
                if #lines >= self._maxLines then
                    table.remove(lines, 1)
                    table.remove(rawLines, 1)
                end
                table.insert(lines, { raw = seg, level = "plain" })
                table.insert(rawLines, seg)
            end
        end
        render()
    end

    function self:Append(text: string, level: string?)
        local lvl = string.lower(tostring(level or "plain"))
        local str = tostring(text or "")
        for seg in (str .. "\n"):gmatch("([^\n]*)\n") do
            pushLine(seg, lvl)
        end
        render()
    end

    function self:Log(text: string) self:Append(text, "log") end
    function self:Info(text: string) self:Append(text, "info") end
    function self:Warn(text: string) self:Append(text, "warn") end
    function self:Error(text: string) self:Append(text, "error") end
    function self:Success(text: string) self:Append(text, "success") end

    function self:Clear()
        table.clear(lines)
        table.clear(rawLines)
        bodyLbl.Text = ""
    end

    function self:Get(): string
        return table.concat(rawLines, "\n")
    end

    function self:Copy(): boolean
        local fn = resolveClipboard()
        if fn then
            local ok = pcall(fn, self:Get())
            return ok
        end
        return false
    end

    function self:SetHeight(px: number)
        local h = math.max(48, math.round(tonumber(px) or 120))
        panel.Size = UDim2.new(1, 0, 0, h)
    end

    function self:SetMaxLines(limit: number)
        self._maxLines = math.max(10, math.floor(tonumber(limit) or 200))
        while #lines > self._maxLines do
            table.remove(lines, 1)
            table.remove(rawLines, 1)
        end
        render()
    end

    instance.own(row, tb:onChange(render))
    if initialText ~= "" then
        self:Set(initialText)
    end

    return self
end

return console
