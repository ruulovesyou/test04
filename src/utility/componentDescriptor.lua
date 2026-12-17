--!strict
-- src/utility/componentDescriptor.lua
-- Internal component descriptor registry, error boundary, 1x recovery, lazy mounting, and view context

local instance = if script and script.Parent then require(script.Parent.instance) else require("./instance")

local componentDescriptor = {}

export type ViewRole = "primary" | "favorite" | "detached"

export type ViewContext = {
    window: any,
    group: any,
    parent: GuiObject,
    scope: any,
    theme: any,
    registry: any,
    role: ViewRole,
    inputModality: any,
    focusNavigator: any,
}

export type MountedView = {
    root: GuiObject,
    focusables: { GuiObject }?,
    update: ((value: any) -> ())?,
    destroy: (() -> ())?,
}

export type ComponentDescriptor = {
    kind: string,
    normalize: ((props: { [string]: any }) -> { [string]: any })?,
    flagSpec: ((props: { [string]: any }) -> any)?,
    mount: (ctx: ViewContext, props: { [string]: any }) -> MountedView,
    clone: (((ctx: ViewContext, props: { [string]: any }) -> MountedView) | "navigate")?,
    searchText: ((props: { [string]: any }) -> string)?,
    resettable: boolean?,
}

local _descriptors: { [string]: ComponentDescriptor } = {}

local function validateKind(kind: any): (boolean, string?)
    if typeof(kind) ~= "string" or kind == "" then
        return false, "empty_kind"
    end
    if #kind < 2 or #kind > 48 or not string.match(kind, "^[A-Za-z][A-Za-z0-9_%-]*$") then
        return false, "invalid_kind_format"
    end
    return true, nil
end

function componentDescriptor.register(desc: ComponentDescriptor): (boolean, string?)
    if typeof(desc) ~= "table" then
        error("invalid_descriptor:expected_table")
    end
    local okKind, kindErr = validateKind(desc.kind)
    if not okKind then
        error("invalid_descriptor:" .. tostring(kindErr))
    end
    if _descriptors[desc.kind] ~= nil then
        error("descriptor_exists:" .. desc.kind)
    end
    if typeof(desc.mount) ~= "function" then
        error("invalid_descriptor:missing_mount")
    end
    _descriptors[desc.kind] = desc
    return true, nil
end

function componentDescriptor.registerBuiltIn(desc: ComponentDescriptor)
    if typeof(desc) == "table" and typeof(desc.kind) == "string" and _descriptors[desc.kind] == nil then
        _descriptors[desc.kind] = desc
    end
end

function componentDescriptor.get(kind: string): ComponentDescriptor?
    return _descriptors[kind]
end

function componentDescriptor.has(kind: string): boolean
    return _descriptors[kind] ~= nil
end

function componentDescriptor.listKinds(): { string }
    local out: { string } = {}
    for k in pairs(_descriptors) do
        table.insert(out, k)
    end
    table.sort(out)
    return out
end

local function buildErrorPlaceholder(parent: GuiObject, theme: any, title: string, canRetry: boolean, onRetry: (() -> ())?): GuiObject
    local box = instance.create("Frame", {
        Name = "ComponentErrorPlaceholder",
        Size = UDim2.new(1, 0, 0, 36),
        BorderSizePixel = 0,
        Parent = parent,
    }) :: Frame
    instance.corner(box, 6)
    instance.padding(box, 6, 10, 6, 10)
    if theme and typeof(theme.bind) == "function" then
        theme:bind(box, "BackgroundColor3", "filledSection")
    end

    local lbl = instance.create("TextLabel", {
        Name = "ErrorText",
        Size = UDim2.new(1, if canRetry then -64 else 0, 1, 0),
        BackgroundTransparency = 1,
        Text = title,
        TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        Parent = box,
    }) :: TextLabel
    if theme and typeof(theme.bind) == "function" then
        theme:bind(lbl, "TextColor3", "muted")
    end

    if canRetry and onRetry then
        local retryBtn = instance.create("TextButton", {
            Name = "RetryButton",
            Size = UDim2.fromOffset(56, 24),
            Position = UDim2.new(1, -56, 0.5, -12),
            Text = "Retry",
            TextSize = 11,
            AutoButtonColor = false,
            BorderSizePixel = 0,
            Parent = box,
        }) :: TextButton
        instance.corner(retryBtn, 5)
        if theme and typeof(theme.bind) == "function" then
            theme:bind(retryBtn, "BackgroundColor3", "row")
            theme:bind(retryBtn, "TextColor3", "text")
        end
        retryBtn.MouseButton1Click:Connect(onRetry)
    end

    return box
end

-- Mounts a descriptor with error boundary, 1x automatic recovery, and optional lazy mounting.
function componentDescriptor.mountWithBoundary(
    desc: ComponentDescriptor,
    ctxFactory: (viewScope: any) -> ViewContext,
    rawProps: { [string]: any },
    logicalScope: any
): { [string]: any }
    local props = if desc.normalize then desc.normalize(rawProps) else table.clone(rawProps)
    assert(typeof(props) == "table", "invalid_custom_properties")
    local context = ctxFactory(logicalScope)
    local row, win, reg = context.parent, context.window, context.registry
    local onError = props.OnError or props.onError
    local function report(source, reason)
        if typeof(onError) == "function" then pcall(onError, {source=source, message=tostring(reason)}) end
    end
    local spec = if desc.flagSpec then desc.flagSpec(props) else nil
    local flag = nil
    local committed = false
    if spec then
        spec = table.clone(spec)
        flag = assert(spec.flag or props.Flag or props.flag, "custom_flag_required")
        spec.flag = flag
        local claims = reg:claim(win, {flag})
        logicalScope:add(function() reg:release(win, claims, not committed) end)
        reg:register(spec)
        reg:getSpec(flag).apiOwner = claims[flag]
        claims[flag].pending = nil
    end
    local state, retried, destroyed = "Unmounted", false, false
    local view, viewScope, watches
    local function unmount()
        local old, scope = view, viewScope
        view, viewScope = nil, nil
        if old and old.destroy then pcall(old.destroy) end
        if scope then scope:clean() end
    end
    local function update(value)
        if not destroyed and view and view.update then
            local ok, err = pcall(view.update, value)
            if not ok then report("internal", err) end
        end
    end
    if flag then logicalScope:add(reg:on(flag, update)) end

    local function mountNow(): boolean
        if destroyed or state == "Mounting" then return false end
        if state == "Mounted" then return true end
        state = "Mounting"
        if watches then watches:clean(); watches = nil end
        unmount()
        local scope = logicalScope:child("view:" .. desc.kind)
        viewScope = scope
        local ok, err = pcall(function()
            local ctx = ctxFactory(scope)
            local result = desc.mount(ctx, props)
            assert(typeof(result) == "table" and result.root and result.root:IsA("GuiObject")
                and result.root:IsDescendantOf(row), "invalid_custom_view")
            if destroyed then
                if result.destroy then pcall(result.destroy) end
                result.root:Destroy()
                return
            end
            view = result
            scope:track("instance", result.root)
            if ctx.focusNavigator and result.focusables and ctx.focusNavigator.RegisterGroup then
                ctx.focusNavigator:RegisterGroup(scope, result.focusables)
            end
        end)
        if destroyed then return false end
        if ok then
            state = "Mounted"
            if flag then update(reg:get(flag)) end
            return true
        end
        report("internal", err)
        unmount()
        if destroyed then return false end
        -- Only this descriptor renders under its row. Remove any nodes left by a throwing mount.
        for _, node in ipairs(row:GetChildren()) do node:Destroy() end
        if not retried then
            retried, state = true, "Recovering"
            return mountNow()
        end
        state = "Failed"
        viewScope = logicalScope:child("placeholder:" .. desc.kind)
        viewScope:track("instance", buildErrorPlaceholder(row, context.theme,
            "Component unavailable (" .. desc.kind .. ")", true, mountNow))
        return false
    end

    local lazy = props.Lazy == true or props.lazy == true
    local handle = {
        _kind = desc.kind, _row = row, _flag = flag, _props = props, _isLazy = lazy,
        _resettable = desc.resettable == true, _ensureMounted = mountNow,
        _getState = function() return state end,
        _reportCallbackError = function(msg) report("callback", msg) end,
    }
    function handle:GetType() return "Custom" end
    function handle:Set(value)
        assert(not destroyed, "Destroyed component")
        if flag then
            local ok, reason = pcall(reg.set, reg, flag, value)
            if not ok then report("internal", reason) end
        else
            update(value)
        end
    end
    function handle:Get()
        if flag and not destroyed then return reg:get(flag) end
        return nil
    end
    function handle:OnChanged(fn)
        if flag and not destroyed then return logicalScope:add(reg:on(flag, fn)) end
        return function() end
    end
    local function activate()
        if destroyed or state ~= "Unmounted" then return end
        local node = row
        while node do
            if node:IsA("GuiObject") and not node.Visible then return end
            if node:IsA("ScreenGui") and node.Enabled == false then return end
            node = node.Parent
        end
        mountNow()
    end
    function handle:SetVisible(visible)
        if destroyed then return end
        row.Visible = visible == true
        if visible then activate() end
    end
    local function dispose()
        if destroyed then return end
        destroyed, state = true, "Destroyed"
        unmount()
        logicalScope:clean()
    end
    function handle:Destroy()
        if destroyed then return end
        dispose()
        row:Destroy()
    end
    logicalScope:add(row.Destroying:Connect(dispose))
    logicalScope:add(dispose)
    row.Visible = props.Visible ~= false and props.visible ~= false
    if lazy then
        watches = logicalScope:child("visibility")
        local node = row
        while node do
            local key = if node:IsA("GuiObject") then "Visible" elseif node:IsA("ScreenGui") then "Enabled" else nil
            if key then watches:connect(node:GetPropertyChangedSignal(key), activate) end
            node = node.Parent
        end
        activate()
    else
        mountNow()
    end
    committed = true
    return handle
end

return componentDescriptor
