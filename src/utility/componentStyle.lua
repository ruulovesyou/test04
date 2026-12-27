--!strict
-- src/utility/componentStyle.lua
-- Backward-compatible component styling, precedence cascade, monochrome tonal helpers, and micro-interactions

local instance = if script and script.Parent then require(script.Parent.instance) else require("./instance")
local runtime = if script and script.Parent then require(script.Parent.runtime) else require("./runtime")

local componentStyle = {}

local globalDefaults: { [string]: any } = {
    duration = 0.24,
    easing = "expo",
    easingDirection = "out",
    radiusSoft = 6,
    radiusOverlay = 8,
    radiusSlight = 4,
    spacingCompact = 4,
    spacingTight = 2,
}

local componentDefaults: { [string]: { [string]: any } } = {
    toggle = {
        shape = "switch",
        surface = "flat",
        size = "standard",
        contrast = "subtle",
        typography = "regular",
        leadingIcon = "none",
        description = "expandable",
        descriptionSize = "tiny",
        descriptionContrast = "dim",
        spacing = "compact",
        alignment = "center",
        hoverFeedback = "surface",
        duration = "inherit",
        easing = "inherit",
    },
    slider = {
        layout = "stacked",
        surface = "none",
        radius = "soft",
        leading = "none",
        weight = "medium",
        spacing = "compact",
        track = "standard",
        thumb = "large",
        fill = "gray",
        trackRadius = "round",
        thumbColor = "light",
        trackWidth = "full",
        value = "input",
        valuePosition = "end",
        suffix = "none",
        limits = "hover",
        markers = "none",
        precision = "integer",
        desc = "hover",
        descSize = "tiny",
        descContrast = "muted",
        descIcon = "none",
        descAlign = "left",
        hover = "surface",
        press = "bright",
        animation = "inherit",
        reset = "hover",
        keyboard = "enabled",
        duration = "inherit",
        easing = "inherit",
    },
    dropdown = {
        layout = "inline",
        surface = "none",
        radius = "none",
        weight = "medium",
        leading = "none",
        spacing = "compact",
        width = "compact",
        fieldSurface = "subtle",
        fieldRadius = "soft",
        arrow = "chevron",
        alignment = "left",
        placeholder = "select",
        menuPosition = "auto",
        menuSurface = "match",
        menuRadius = "soft",
        menuWidth = "wide",
        menuHeight = "five",
        rowHeight = "compact",
        rowSurface = "selected",
        indicator = "radio",
        indicatorPosition = "right",
        optionIcons = "none",
        multiDisplay = "names",
        search = "auto",
        searchIcon = "enabled",
        clear = "hover",
        bulk = "both",
        footer = "none",
        close = "auto",
        desc = "tooltip",
        descSize = "tiny",
        descColor = "dim",
        descIcon = "plus",
        descAlign = "left",
        hover = "field",
        press = "dim",
        motion = "scale",
        duration = "inherit",
        easing = "sine",
        empty = "text",
        scrollbar = "none",
        keyboard = "enabled",
    },
    button = {
        layout = "inline",
        surface = "none",
        rowRadius = "soft",
        spacing = "tight",
        width = "compact",
        height = "standard",
        alignment = "right",
        variant = "subtle",
        radius = "round",
        contrast = "dark",
        label = "action",
        fontSize = "small",
        weight = "medium",
        textAlign = "center",
        leading = "none",
        icon = "none",
        iconPosition = "left",
        iconSize = "normal",
        iconSurface = "none",
        trailing = "none",
        desc = "none",
        descSize = "tiny",
        descContrast = "muted",
        descIcon = "info",
        descAlign = "left",
        hover = "brightness",
        press = "scale",
        focus = "surface",
        disabled = "dim",
        feedback = "none",
        confirmation = "destructive",
        dialogLayout = "floating",
        dialogIcon = "outline",
        dialogSurface = "contrast",
        dialogBackdrop = "dim",
        dialogButtons = "contrast",
        loading = "dots",
        loadingPosition = "replace",
        loadingLabel = "none",
        loadingLock = "enabled",
        motion = "scale",
        duration = "inherit",
        easing = "inherit",
    },
    textbox = {
        layout = "stacked",
        surface = "hover",
        rowRadius = "soft",
        spacing = "compact",
        width = "compact",
        height = "standard",
        leading = "none",
        nameWeight = "regular",
        variant = "subtle",
        radius = "soft",
        border = "none",
        padding = "compact",
        fontSize = "small",
        fontWeight = "medium",
        alignment = "left",
        textContrast = "light",
        placeholder = "name",
        placeholderContrast = "dim",
        placeholderStyle = "italic",
        prefix = "none",
        suffix = "none",
        inputIcon = "none",
        clear = "hover",
        passwordToggle = "enabled",
        multilineHeight = "compact",
        resize = "none",
        counter = "none",
        limit = "none",
        desc = "tooltip",
        descSize = "tiny",
        descContrast = "dim",
        descIcon = "info",
        descAlign = "left",
        hover = "field",
        focus = "surface",
        disabled = "dim",
        validation = "inline",
        errorIndicator = "icon",
        submit = "enterblur",
        submitButton = "none",
        afterSubmit = "keep",
        numeric = "clamp",
        motion = "fade",
        duration = "inherit",
        easing = "inherit",
    },
    keybind = {
        layout = "inline",
        surface = "hover",
        rowRadius = "soft",
        spacing = "tight",
        leading = "none",
        nameWeight = "regular",
        width = "compact",
        height = "standard",
        style = "text",
        keySurface = "subtle",
        keyRadius = "soft",
        keyBorder = "none",
        keySize = "small",
        keyWeight = "regular",
        keyContrast = "light",
        keySpacing = "compact",
        separator = "plus",
        keyNames = "short",
        unbound = "dash",
        recordText = "press",
        recordIndicator = "dots",
        recordSurface = "contrast",
        recordMotion = "pulse",
        recordTimeout = "none",
        modifiers = "enabled",
        mouse = "enabled",
        capture = "press",
        conflict = "allow",
        cancel = "escape",
        clear = "always",
        reset = "none",
        mode = "press",
        modeDisplay = "menu",
        activeIndicator = "none",
        activeSurface = "none",
        desc = "hover",
        descSize = "small",
        descContrast = "dim",
        descIcon = "info",
        descAlign = "left",
        hover = "field",
        press = "scale",
        focus = "surface",
        disabled = "dim",
        feedback = "none",
        motion = "fade",
        duration = "inherit",
        easing = "inherit",
    },
    colorpicker = {
        layout = "inline",
        surface = "none",
        rowRadius = "soft",
        spacing = "compact",
        leading = "none",
        weight = "medium",
        swatch = "rectangle",
        swatchSize = "standard",
        swatchRadius = "soft",
        swatchBorder = "none",
        swatchValue = "hex",
        swatchAlpha = "checker",
        arrow = "none",
        panel = "floating",
        position = "auto",
        panelWidth = "compact",
        panelSurface = "match",
        panelRadius = "soft",
        panelPadding = "compact",
        header = "none",
        picker = "square",
        pickerSize = "standard",
        pickerRadius = "soft",
        cursor = "ring",
        cursorSize = "standard",
        hue = "horizontal",
        hueThickness = "standard",
        hueThumb = "ring",
        opacity = "enabled",
        opacityPosition = "below",
        opacityStyle = "checker",
        format = "hex",
        formatControl = "menu",
        inputSurface = "subtle",
        inputRadius = "soft",
        inputLabels = "above",
        precision = "integer",
        presets = "none",
        recent = "enabled",
        recentCount = "eight",
        swatchShape = "square",
        swatchSpacing = "compact",
        preview = "both",
        reset = "hover",
        footer = "none",
        commit = "live",
        close = "outside",
        desc = "hover",
        descSize = "tiny",
        descContrast = "dim",
        descIcon = "none",
        descAlign = "left",
        hover = "field",
        press = "scale",
        focus = "surface",
        disabled = "dim",
        motion = "scale",
        duration = "inherit",
        easing = "inherit",
    },
    paragraph = {
        layout = "stacked",
        surface = "none",
        radius = "soft",
        spacing = "compact",
        width = "full",
        alignment = "left",
        padding = "compact",
        labelSize = "small",
        labelWeight = "medium",
        labelContrast = "bright",
        labelCase = "normal",
        labelStyle = "normal",
        labelWrap = "wrap",
        paragraphSize = "small",
        paragraphWeight = "regular",
        paragraphContrast = "dim",
        paragraphSpacing = "normal",
        paragraphAlign = "justify",
        paragraphStyle = "normal",
        paragraphOverflow = "expand",
        maxLines = "two",
        richText = "enabled",
        icon = "outline",
        iconPosition = "left",
        iconSize = "small",
        iconSurface = "none",
        iconContrast = "dim",
        badge = "filled",
        badgePosition = "inline",
        badgeShape = "pill",
        badgeContrast = "subtle",
        badgeSize = "tiny",
        badgeText = "new",
        divider = "space",
        dividerPosition = "below",
        dividerWidth = "full",
        copy = "none",
        copyPosition = "right",
        expandIndicator = "none",
        expandLabel = "text",
        selection = "enabled",
        desc = "none",
        descSize = "tiny",
        descContrast = "dim",
        descIcon = "info",
        descAlign = "left",
        hover = "surface",
        press = "none",
        focus = "outline",
        disabled = "dim",
        feedback = "none",
        motion = "expand",
        duration = "inherit",
        easing = "inherit",
    },
    contextmenu = {
        trigger = "button",
        placement = "below",
        offset = "none",
        boundary = "flip",
        dismiss = "outside",
        singleMenu = "enabled",
        width = "standard",
        surface = "dark",
        radius = "soft",
        border = "none",
        shadow = "none",
        padding = "tight",
        header = "none",
        headerIcon = "none",
        rowHeight = "compact",
        rowRadius = "slight",
        rowSpacing = "tight",
        rowSurface = "none",
        textSize = "small",
        textWeight = "medium",
        textContrast = "light",
        alignment = "left",
        icons = "outline",
        iconPosition = "left",
        iconSize = "small",
        iconContrast = "muted",
        iconSurface = "none",
        shortcut = "none",
        shortcutContrast = "dim",
        arrow = "chevron",
        separator = "none",
        separatorWidth = "full",
        groupLabels = "none",
        favorite = "toggle",
        copy = "enabled",
        reset = "enabled",
        disable = "none",
        details = "none",
        submenu = "none",
        submenuTrigger = "click",
        submenuPosition = "auto",
        submenuDelay = "short",
        submenuArrow = "chevron",
        disabled = "hide",
        destructive = "bright",
        confirmation = "enabled",
        feedback = "none",
        closeOnAction = "enabled",
        hover = "surface",
        press = "scale",
        focus = "surface",
        keyboard = "enabled",
        backdrop = "none",
        motion = "scale",
        duration = "inherit",
        easing = "inherit",
    },
    tooltip = {
        width = "auto",
        surface = "light",
        radius = "soft",
        border = "none",
        shadow = "subtle",
        padding = "tight",
        opacity = "medium",
        fontSize = "small",
        weight = "regular",
        contrast = "light",
        align = "left",
        lineHeight = "normal",
        wrap = "wrap",
        maxLines = "none",
        title = "none",
        titleSize = "normal",
        titleWeight = "medium",
        icon = "none",
        iconPosition = "left",
        iconSize = "small",
        iconContrast = "muted",
        shortcut = "text",
        separator = "none",
        anchor = "element",
        placement = "bottom",
        offset = "compact",
        boundary = "flip",
        arrow = "triangle",
        arrowSize = "small",
        follow = "none",
        trigger = "click",
        hoverTarget = "element",
        showDisabled = "enabled",
        truncated = "enabled",
        focus = "enabled",
        touch = "longpress",
        delay = "medium",
        hideDelay = "none",
        lifetime = "none",
        interactive = "none",
        switchDelay = "instant",
        dismiss = "both",
        motion = "scale",
        duration = "slow",
        easing = "inherit",
        exit = "scale",
        exitDuration = "slow",
    },
}

local globalOverrides: { [string]: any } = {}
local componentOverrides: { [string]: { [string]: any } } = {}
local namedStyles: { [string]: { [string]: any } } = {}

local function mergeInto(dest, src, depth: number?, path: any?)
    if typeof(src) ~= "table" then return end
    local level = depth or 0
    local seen = path or {}
    assert(level < 32 and not seen[src], "Style must be acyclic and at most 32 levels deep")
    seen[src] = true
    for k, v in pairs(src) do
        if typeof(v) == "table" then
            local nested = if typeof(dest[k]) == "table" then dest[k] else {}
            mergeInto(nested, v, level + 1, seen)
            dest[k] = nested
        else
            dest[k] = v
        end
    end
    seen[src] = nil
end

local function cloneTable(src: any): any
    if typeof(src) ~= "table" then return src end
    local copy = {}
    mergeInto(copy, src)
    return copy
end

local styleVersion = 0
local baseStyleCache: { [string]: { [string]: any } } = {}
local baseStyleHasTables: { [string]: boolean } = {}

local function invalidateStyleCache()
    styleVersion += 1
    table.clear(baseStyleCache)
    table.clear(baseStyleHasTables)
end

function componentStyle.setGlobal(tokens: { [string]: any }?)
    globalOverrides = if typeof(tokens) == "table" then cloneTable(tokens) else {}
    invalidateStyleCache()
end

function componentStyle.getGlobal(): { [string]: any }
    local out = cloneTable(globalDefaults)
    mergeInto(out, globalOverrides)
    return out
end

function componentStyle.setComponent(componentName: string, overrides: { [string]: any }?)
    local key = string.lower(tostring(componentName or ""))
    if key == "" then
        return
    end
    if typeof(overrides) == "table" then
        componentOverrides[key] = cloneTable(overrides)
    else
        componentOverrides[key] = nil
    end
    invalidateStyleCache()
end

function componentStyle.getComponent(componentName: string): { [string]: any }
    local key = string.lower(tostring(componentName or ""))
    local out = cloneTable(componentDefaults[key] or {})
    mergeInto(out, componentOverrides[key])
    return out
end

function componentStyle.registerStyle(name: string, def: { [string]: any }?)
    if typeof(name) ~= "string" or name == "" then
        return
    end
    if typeof(def) == "table" then
        namedStyles[name] = cloneTable(def)
    else
        namedStyles[name] = nil
    end
end

function componentStyle.getStyle(name: string): { [string]: any }?
    local def = namedStyles[name]
    return if def then cloneTable(def) else nil
end

function componentStyle.resetCustomizations()
    globalOverrides = {}
    componentOverrides = {}
    namedStyles = {}
    invalidateStyleCache()
end

function componentStyle.isNone(val: any): boolean
    return val == nil or val == false or val == "none"
end

-- Precedence: Theme -> Global style tokens -> Component default style -> Named custom style -> Per-element overrides
function componentStyle.resolve(window: any?, componentName: string, props: { [string]: any }?): { [string]: any }
    local key = string.lower(tostring(componentName or ""))
    local hasWinOverrides = window ~= nil and (typeof(window._globalStyle) == "table" or (typeof(window._componentStyles) == "table" and typeof(window._componentStyles[key]) == "table"))
    local resolved: { [string]: any }

    if not hasWinOverrides then
        local cached = baseStyleCache[key]
        if not cached then
            cached = cloneTable(globalDefaults)
            mergeInto(cached, globalOverrides)
            mergeInto(cached, componentDefaults[key])
            mergeInto(cached, componentOverrides[key])
            local effGlobalDur = if typeof(globalOverrides.duration) == "number" then globalOverrides.duration else globalDefaults.duration
            local effGlobalEase = if typeof(globalOverrides.easing) == "string" then globalOverrides.easing else globalDefaults.easing
            if cached.duration == "inherit" or cached.duration == nil then cached.duration = effGlobalDur end
            if cached.easing == "inherit" or cached.easing == nil then cached.easing = effGlobalEase end
            local hasTbl = false
            for _, v in pairs(cached) do
                if typeof(v) == "table" then hasTbl = true; break end
            end
            baseStyleCache[key] = cached
            baseStyleHasTables[key] = hasTbl
        end
        resolved = table.clone(cached)
        if baseStyleHasTables[key] then
            for k, v in pairs(cached) do
                if typeof(v) == "table" then resolved[k] = cloneTable(v) end
            end
        end
    else
        resolved = cloneTable(globalDefaults)
        mergeInto(resolved, globalOverrides)
        if window and typeof(window._globalStyle) == "table" then
            mergeInto(resolved, window._globalStyle)
        end
        mergeInto(resolved, componentDefaults[key])
        mergeInto(resolved, componentOverrides[key])
        if window and typeof(window._componentStyles) == "table" and typeof(window._componentStyles[key]) == "table" then
            mergeInto(resolved, window._componentStyles[key])
        end
    end

    if typeof(props) == "table" then
        local styleProp = props.Style or props.style
        local name = if typeof(styleProp) == "table" then styleProp.Name or styleProp.name else styleProp
        if typeof(name) == "string" then
            mergeInto(resolved, namedStyles[name])
            if window and typeof(window._namedStyles) == "table" then mergeInto(resolved, window._namedStyles[name]) end
        end
        if typeof(styleProp) == "table" then mergeInto(resolved, styleProp) end

        local overridesProp = props.StyleOverrides or props.styleOverrides
        if typeof(overridesProp) == "table" then
            mergeInto(resolved, overridesProp)
        end
    end

    -- Resolve inherited motion tokens from global layer
    local effGlobalDur = if window and typeof(window._globalStyle) == "table" and typeof(window._globalStyle.duration) == "number"
        then window._globalStyle.duration
        elseif typeof(globalOverrides.duration) == "number" then globalOverrides.duration
        else globalDefaults.duration
    local effGlobalEase = if window and typeof(window._globalStyle) == "table" and typeof(window._globalStyle.easing) == "string"
        then window._globalStyle.easing
        elseif typeof(globalOverrides.easing) == "string" then globalOverrides.easing
        else globalDefaults.easing
    if resolved.duration == "inherit" or resolved.duration == nil then
        resolved.duration = effGlobalDur
    end
    if resolved.easing == "inherit" or resolved.easing == nil then
        resolved.easing = effGlobalEase
    end

    return resolved
end

function componentStyle.isLightTheme(tb: any): boolean
    local pal = if tb and typeof(tb.palette) == "function" then tb:palette() else nil
    return pal ~= nil and pal.isLight == true
end

function componentStyle.lerpColor(a: any, b: any, t: number): any
    if (typeof(a) == "Color3" or typeof(a) == "table") and typeof(a.Lerp) == "function" then
        return a:Lerp(b, t)
    elseif a and b and typeof(a.R) == "number" and typeof(b.R) == "number" then
        if typeof(Color3) == "table" and (Color3 :: any).new then
            return (Color3 :: any).new(
                a.R + (b.R - a.R) * t,
                a.G + (b.G - a.G) * t,
                a.B + (b.B - a.B) * t
            )
        end
    end
    return a
end

function componentStyle.shiftColor(col: Color3, amount: number, isLight: boolean?): Color3
    if typeof(col) ~= "Color3" then
        return col
    end
    local delta = amount
    if isLight then
        delta = -delta
    end
    local target = if delta >= 0 then Color3.new(1, 1, 1) else Color3.new(0, 0, 0)
    return col:Lerp(target, math.clamp(math.abs(delta), 0, 1))
end

function componentStyle.resolveColor(tb: any, value: any, fallbackToken: string?, shift: number?): Color3
    if typeof(value) == "Color3" then
        return value
    end
    if typeof(value) == "string" and value:sub(1, 1) == "#" then
        return instance.hex(value)
    end
    local token = if typeof(value) == "string" and value ~= "" then value else (fallbackToken or "input")
    local base = tb:get(token)
    if shift and shift ~= 0 then
        return componentStyle.shiftColor(base, shift, componentStyle.isLightTheme(tb))
    end
    return base
end

function componentStyle.resolveFont(weight: any): Enum.Font
    local w = string.lower(tostring(weight or "regular"))
    if w == "bold" or w == "semibold" then
        return Enum.Font.GothamBold
    elseif w == "medium" then
        return Enum.Font.GothamMedium
    end
    return Enum.Font.Gotham
end

local function bounded(value, fallback, low, high)
    if typeof(value) ~= "number" or not (math.abs(value) < math.huge) then return fallback end
    return math.clamp(value, low, high)
end

function componentStyle.resolveRadius(val: any, defaultPx: number): UDim
    defaultPx = bounded(defaultPx, 0, 0, 4096)
    if typeof(val) == "number" then
        return UDim.new(0, bounded(val, defaultPx, 0, 4096))
    end
    local s = string.lower(tostring(val or ""))
    if s == "none" then
        return UDim.new(0, 0)
    elseif s == "slight" then
        return UDim.new(0, 4)
    elseif s == "soft" then
        return UDim.new(0, defaultPx)
    elseif s == "round" or s == "pill" then
        return UDim.new(0.5, 0)
    end
    return UDim.new(0, defaultPx)
end

function componentStyle.resolveTextSize(val: any, defaultPx: number): number
    defaultPx = bounded(defaultPx, 11, 8, 256)
    if typeof(val) == "number" then
        return bounded(val, defaultPx, 8, 256)
    end
    local s = string.lower(tostring(val or ""))
    if s == "description" or s == "meta" or s == "tiny" then
        return 10
    elseif s == "label" or s == "value" or s == "component" or s == "small" then
        return 11
    elseif s == "tab" then
        return 12
    elseif s == "group" or s == "popup" or s == "normal" or s == "standard" then
        return 13
    elseif s == "window" or s == "large" then
        return 15
    end
    return defaultPx
end

function componentStyle.resolveDuration(resolved: { [string]: any }, overrideVal: any?): number
    local raw = if overrideVal ~= nil and overrideVal ~= "inherit" then overrideVal else resolved.duration
    if typeof(raw) == "number" then
        return bounded(raw, 0.24, 0, 60)
    end
    local s = string.lower(tostring(raw or "inherit"))
    if s == "fast" then
        return 0.14
    elseif s == "slow" then
        return 0.44
    elseif s == "none" or s == "instant" then
        return 0
    end
    local gDur = resolved.globalDuration or globalOverrides.duration or globalDefaults.duration
    return bounded(gDur, 0.24, 0, 60)
end

function componentStyle.resolveEasing(resolved: { [string]: any }, overrideVal: any?): (string, string)
    local raw = if overrideVal ~= nil and overrideVal ~= "inherit" then overrideVal else resolved.easing
    local s = string.lower(tostring(raw or "inherit"))
    if s == "sine" then
        return "Sine", "InOut"
    elseif s == "quad" then
        return "Quad", "Out"
    elseif s == "linear" then
        return "Linear", "Out"
    elseif s == "quint" then
        return "Quint", "Out"
    elseif s == "expo" or s == "inherit" then
        local gStyle = tostring(globalOverrides.easing or globalDefaults.easing or "expo"):lower()
        if gStyle == "sine" then
            return "Sine", "InOut"
        end
        return "Exponential", "Out"
    end
    return "Exponential", "Out"
end

function componentStyle.makeTweenInfo(resolved: { [string]: any }, durationOverride: any?, easingOverride: any?): TweenInfo
    local dur = componentStyle.resolveDuration(resolved, durationOverride)
    local styleName, dirName = componentStyle.resolveEasing(resolved, easingOverride)
    return runtime.makeTweenInfo(dur, styleName, dirName)
end

function componentStyle.attachPressScale(
    target: GuiObject,
    scaleObj: UIScale?,
    animFn: (() -> boolean)?,
    downScale: number?
): () -> ()
    local sc = scaleObj or (target:FindFirstChildOfClass("UIScale") :: UIScale?)
    if not sc then
        sc = instance.create("UIScale", { Name = "PressScale", Scale = 1, Parent = target }) :: UIScale
    end
    local down = downScale or 0.95
    local pressed = false
    local info = runtime.Presets.Button

    local function setPressed(state: boolean)
        if pressed == state then
            return
        end
        pressed = state
        local anim = not animFn or animFn()
        runtime.tween(sc :: UIScale, info, { Scale = if anim and state then down else 1 }, anim)
    end

    instance.own(target, runtime._observeMotion(function(on)
        if not on and pressed then
            pressed = false
            runtime.tween(sc, info, { Scale = 1 }, false)
        end
    end, target))
    local c1 = target.InputBegan:Connect(function(inp)
        if not instance.isInteractive(target) then
            return
        end
        if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
            setPressed(true)
        end
    end)
    local c2 = target.InputEnded:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
            setPressed(false)
        end
    end)
    local c3 = target.MouseLeave:Connect(function()
        setPressed(false)
    end)

    local function cleanup()
        c1:Disconnect()
        c2:Disconnect()
        c3:Disconnect()
    end
    instance.own(target, cleanup)
    return cleanup
end

function componentStyle.attachFocusFeedback(
    target: GuiObject,
    onFocusChange: (focused: boolean) -> ()
)
    local function safeConnect(signalName: string, state: boolean)
        pcall(function()
            local sig = (target :: any)[signalName]
            if sig and typeof(sig.Connect) == "function" then
                instance.own(target, sig:Connect(function()
                    onFocusChange(state)
                end))
            end
        end)
    end
    safeConnect("SelectionGained", true)
    safeConnect("SelectionLost", false)
    if target:IsA("TextBox") then
        safeConnect("Focused", true)
        safeConnect("FocusLost", false)
    end
end

function componentStyle.createAnimatedDots(
    parent: Instance,
    tb: any,
    colorToken: string?,
    dotSize: number?
): { frame: Frame, start: () -> (), stop: () -> (), setVisible: (boolean) -> () }
    local sz = dotSize or 4
    local tok = colorToken or "text"
    local holder = instance.create("Frame", {
        Name = "LoadingDots",
        BackgroundTransparency = 1,
        Size = UDim2.fromOffset(sz * 3 + 8, sz + 4),
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Visible = false,
        Parent = parent,
    }) :: Frame
    instance.list(holder, {
        FillDirection = Enum.FillDirection.Horizontal,
        HorizontalAlignment = Enum.HorizontalAlignment.Center,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        Padding = UDim.new(0, 3),
    })

    local dots: { Frame } = {}
    for i = 1, 3 do
        local d = instance.create("Frame", {
            Name = "Dot_" .. tostring(i),
            Size = UDim2.fromOffset(sz, sz),
            BackgroundColor3 = tb:get(tok),
            BackgroundTransparency = 0.55,
            BorderSizePixel = 0,
            LayoutOrder = i,
            Parent = holder,
        }) :: Frame
        instance.corner(d, math.ceil(sz / 2))
        tb:bind(d, "BackgroundColor3", tok)
        dots[i] = d
    end

    local running = false
    local token = 0
    local visibilityConns: { RBXScriptConnection } = {}

    local function isEffectivelyVisible(): boolean
        local current: Instance? = holder
        while current do
            if current:IsA("GuiObject") and not current.Visible then return false end
            if current:IsA("ScreenGui") and not current.Enabled then return false end
            current = current.Parent
        end
        return holder.Parent ~= nil
    end

    local function clearVisibilityConnections()
        for _, connection in ipairs(visibilityConns) do
            pcall(function() connection:Disconnect() end)
        end
        table.clear(visibilityConns)
    end

    local step = 0
    local function scheduleTick(myToken: number)
        if not running or myToken ~= token or not holder.Parent then
            return
        end
        if not runtime._motionEnabled(holder) or not isEffectivelyVisible() then
            return
        end
        step = (step % 3) + 1
        for i, d in ipairs(dots) do
            d.BackgroundTransparency = if i == step then 0.05 else 0.65
        end
        task.delay(0.22, function()
            scheduleTick(myToken)
        end)
    end

    local function restartTick()
        if not running or not holder.Parent then return end
        token += 1
        local myToken = token
        scheduleTick(myToken)
    end

    local function bindVisibilityConnections()
        clearVisibilityConnections()
        local current: Instance? = holder
        while current do
            if current:IsA("GuiObject") then
                table.insert(visibilityConns, current:GetPropertyChangedSignal("Visible"):Connect(function()
                    if running and isEffectivelyVisible() then restartTick() end
                end))
            elseif current:IsA("ScreenGui") then
                table.insert(visibilityConns, current:GetPropertyChangedSignal("Enabled"):Connect(function()
                    if running and isEffectivelyVisible() then restartTick() end
                end))
            end
            current = current.Parent
        end
    end

    local function stop()
        running = false
        token += 1
        holder.Visible = false
        clearVisibilityConnections()
        for _, d in ipairs(dots) do
            d.BackgroundTransparency = 0.55
        end
    end

    local function start()
        if running then
            return
        end
        running = true
        step = 0
        holder.Visible = true
        bindVisibilityConnections()
        restartTick()
    end

    instance.own(holder, runtime._observeMotion(function(on)
        if not running or not holder.Parent then return end
        token += 1
        for _, dot in ipairs(dots) do dot.BackgroundTransparency = 0.35 end
        if on then restartTick() end
    end, holder))
    instance.own(holder, holder.AncestryChanged:Connect(function()
        if not running then return end
        bindVisibilityConnections()
        if isEffectivelyVisible() then restartTick() end
    end))
    instance.own(holder, stop)

    return {
        frame = holder,
        start = start,
        stop = stop,
        setVisible = function(vis: boolean)
            if vis then
                start()
            else
                stop()
            end
        end,
    }
end

function componentStyle.createCheckerboard(parent: Instance, cols: number?, rows: number?, zIndex: number?): Frame
    local c = cols or 6
    local r = rows or 4
    local z = zIndex or 1
    local bg = instance.create("Frame", {
        Name = "Checkerboard",
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Color3.fromRGB(215, 215, 215),
        BorderSizePixel = 0,
        ClipsDescendants = true,
        ZIndex = z,
        Parent = parent,
    }) :: Frame
    local cellW = 1 / c
    local cellH = 1 / r
    for rowIdx = 0, r - 1 do
        for colIdx = 0, c - 1 do
            if (rowIdx + colIdx) % 2 == 1 then
                instance.create("Frame", {
                    Name = "Tile",
                    Size = UDim2.fromScale(cellW, cellH),
                    Position = UDim2.fromScale(colIdx * cellW, rowIdx * cellH),
                    BackgroundColor3 = Color3.fromRGB(145, 145, 145),
                    BorderSizePixel = 0,
                    ZIndex = z,
                    Parent = bg,
                })
            end
        end
    end
    return bg
end

function componentStyle.copyToClipboard(text: string): boolean
    local str = tostring(text or "")
    local fn = runtime.getHostCapability("setclipboard") or runtime.getHostCapability("toclipboard")
    if typeof(fn) ~= "function" then
        return false
    end
    local ok = pcall(fn, str)
    return ok
end

return componentStyle
