--!strict
-- src/components/display/console.lua
-- SubUI V19 Console / Code Viewer (monochrome borderless scrolling block, timestamps, log levels, maxLines ring buffer, Copy/Clear/Follow)

local utility = script.Parent.Parent.Parent.utility
local instance = require(utility.instance)
local runtime = require(utility.runtime)
local icons = require(utility.icons)
local style = require(utility.style)

local console = {}
console.__index = console

local function resolveClipboard(): ((string) -> ())?
    local fn = runtime.getHostCapability("setclipboard") or runtime.getHostCapability("toclipboard")
    return if typeof(fn) == "function" then fn else nil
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

    local rawLines: { string } = {}
    local readText: () -> string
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
        instance.setRole(row, "Label", titleLbl)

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
        local copyIcon = icons._render("Inline", "copy", {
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
                pcall(fn, readText())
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
        ScrollBarThickness = 2,
        ScrollBarImageTransparency = 0.65,
        ScrollBarImageColor3 = tb:get("muted"),
        TopImage = "",
        MidImage = "",
        BottomImage = "",
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        CanvasSize = UDim2.new(0, 0, 0, 0),
        Parent = panel,
    }) :: ScrollingFrame

    tb:bind(scroller, "ScrollBarImageColor3", "muted")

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
            TextSize = style.Text.Description,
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
        instance.setRole(row, "DescriptionText", descLbl)
    end

    local lines: { { raw: string, level: string, formatted: string? } } = {}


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
        local col = if level == "error"
            then (tb:get("statusError") or tb:get("text"))
            elseif level == "warn" then (tb:get("statusWarning") or tb:get("text"))
            elseif level == "success" then (tb:get("statusSuccess") or tb:get("accent"))
            else tb:get("muted")
        return string.format("#%02X%02X%02X", math.round(col.R * 255), math.round(col.G * 255), math.round(col.B * 255))
    end

    local ringCap = maxLines
    local ringHead = 1
    local ringCount = 0
    local retainedBytes = 0
    local MAX_LINE_BYTES, MAX_BYTES = 16384, 262144
    local snapshot: string? = ""
    -- Raw reads and view formatting never overlap. Reuse one scratch array.
    local formatted = rawLines

    local function at(i: number)
        return lines[((ringHead + i - 2) % ringCap) + 1]
    end

    readText = function()
        if snapshot == nil then
            for i = 1, ringCount do rawLines[i] = at(i).raw end
            snapshot = table.concat(rawLines, "\n", 1, ringCount)
            table.clear(rawLines)
        end
        return snapshot :: string
    end

    local function pushLine(lineStr: string, level: string, timestamp: boolean)
        local textOut = if timestamp then ("[" .. formatTimestamp() .. "] " .. lineStr) else lineStr
        if #textOut > MAX_LINE_BYTES then
            local cut = utf8.offset(textOut, 0, MAX_LINE_BYTES - 2) or MAX_LINE_BYTES - 2
            textOut = textOut:sub(1, cut - 1) .. "…"
        end
        while ringCount > 0 and retainedBytes + #textOut + ringCount > MAX_BYTES do
            retainedBytes -= #lines[ringHead].raw
            lines[ringHead] = nil
            ringHead = ringHead % ringCap + 1
            ringCount -= 1
        end
        local writeIdx
        if ringCount < ringCap then
            writeIdx = ((ringHead - 1 + ringCount) % ringCap) + 1
            ringCount += 1
        else
            writeIdx = ringHead
            ringHead = (ringHead % ringCap) + 1
        end
        local entry = lines[writeIdx]
        retainedBytes += #textOut - (if entry then #entry.raw else 0)
        if entry then
            entry.raw, entry.level, entry.formatted = textOut, level, nil
        else
            lines[writeIdx] = { raw = textOut, level = level }
        end
        snapshot = nil
    end

    -- Wait on the first hidden ancestor only while there is pending output.
    local waiting: RBXScriptConnection? = nil
    local detached = false
    local function stopWaiting()
        if waiting then waiting:Disconnect(); waiting = nil end
    end
    local function render()
        stopWaiting()
        detached = row.Parent == nil
        if detached then return end
        local ancestor: Instance? = row
        while ancestor do
            local property = if ancestor:IsA("GuiObject") and not ancestor.Visible then "Visible"
                elseif ancestor:IsA("ScreenGui") and ancestor.Enabled == false then "Enabled" else nil
            if property then
                waiting = ancestor:GetPropertyChangedSignal(property):Connect(render)
                return
            end
            ancestor = ancestor.Parent
        end
        for i = 1, ringCount do
            local entry = at(i)
            if not entry.formatted then
                local escaped = runtime.escapeRichText(entry.raw)
                local prefix = LEVEL_PREFIX[entry.level]
                entry.formatted = if prefix then
                    string.format('<font color="%s">%s</font> %s', colorHexForLevel(entry.level), prefix, escaped)
                    else escaped
            end
            formatted[i] = entry.formatted
        end
        local output = table.concat(formatted, "\n", 1, ringCount)
        table.clear(formatted)
        if bodyLbl.Text ~= output then bodyLbl.Text = output end
        if self._follow then
            pcall(function()
                scroller.CanvasPosition = Vector2.new(0, 1000000)
            end)
        end
    end

    local renderThrottled, renderCtrl = runtime.frameThrottle(render)
    instance.own(row, row.AncestryChanged:Connect(function()
        if waiting or detached then render() end
    end))
    instance.own(row, function()
        renderCtrl.cancel()
        stopWaiting()
    end)

    function self:Set(text: string)
        ringHead = 1
        ringCount, retainedBytes = 0, 0
        table.clear(lines)
        snapshot = ""
        local str = tostring(text or "")
        if str ~= "" then
            for seg in (str .. "\n"):gmatch("([^\n]*)\n") do
                pushLine(seg, "plain", false)
            end
        end
        renderCtrl.cancel()
        render()
    end

    function self:Append(text: string, level: string?)
        local lvl = string.lower(tostring(level or "plain"))
        local str = tostring(text or "")
        for seg in (str .. "\n"):gmatch("([^\n]*)\n") do
            pushLine(seg, lvl, self._timestamps)
        end
        if not waiting and not detached then renderThrottled() end
    end

    function self:Log(text: string) self:Append(text, "log") end
    function self:Info(text: string) self:Append(text, "info") end
    function self:Warn(text: string) self:Append(text, "warn") end
    function self:Error(text: string) self:Append(text, "error") end
    function self:Success(text: string) self:Append(text, "success") end

    function self:Clear()
        ringHead = 1
        ringCount = 0
        table.clear(lines)
        snapshot = ""
        renderCtrl.cancel()
        if not waiting then render() end
    end

    function self:Get(): string
        return readText()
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
        assert(tonumber(px) and math.abs(tonumber(px))<math.huge, "Invalid Height")
        local h = math.max(48, math.round(tonumber(px) or 120))
        panel.Size = UDim2.new(1, 0, 0, h)
    end

    function self:SetMaxLines(limit: number)
        assert(tonumber(limit) and math.abs(tonumber(limit))<math.huge, "Invalid MaxLines")
        local cap = math.max(10, math.floor(tonumber(limit) or 200))
        if cap == ringCap then return end
        local count = math.min(ringCount, cap)
        local kept = table.create(count)
        retainedBytes = 0
        for i = 1, count do
            kept[i] = at(ringCount - count + i)
            retainedBytes += #kept[i].raw
        end
        lines = kept
        self._lines, self._maxLines = lines, cap
        ringHead, ringCount, ringCap = 1, count, cap
        snapshot = nil
        renderCtrl.cancel()
        if not waiting then render() end
    end

    instance.own(row, tb:onChange(function()
        for i = 1, ringCount do
            local entry = at(i)
            if entry then entry.formatted = nil end
        end
        renderCtrl.cancel()
        if ringCount > 0 and not waiting then render() end
    end))
    if initialText ~= "" then
        self:Set(initialText)
    end

    return self
end

return console
