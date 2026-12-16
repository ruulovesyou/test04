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
    local props = if desc.normalize then desc.normalize(rawProps) else table.clone(rawProps or {})
    local onError = props.OnError or props.onError
    local lazy = props.Lazy == true or props.lazy == true
    local flag = nil :: string?

    local spec = if desc.flagSpec then desc.flagSpec(props) else nil
    local reg = nil :: any
    local placeholderCtx = ctxFactory(logicalScope)
    reg = placeholderCtx.registry

    if spec and reg and typeof(reg.register) == "function" then
        flag = spec.flag or props.Flag or props.flag
        spec.flag = flag
        reg:register(spec)
        logicalScope:add(function() reg:unregister(flag) end)
    end

    local state = "Unmounted" -- "Unmounted" | "Mounted" | "Recovering" | "Failed"
    local autoRecoveries = 0
    local currentViewScope: any = nil
    local currentView: MountedView? = nil
    local placeholderInst: GuiObject? = nil
    local destroyed = false

    local function reportError(source: "internal" | "callback", msg: string)
        if typeof(onError) == "function" then
            pcall(onError, { source = source, message = tostring(msg) })
        end
    end

    local function updateView(value)
        if currentView and currentView.update then
            local ok, err = pcall(currentView.update, value)
            if not ok then reportError("internal", tostring(err)) end
        end
    end
    if flag then logicalScope:add(reg:on(flag, updateView)) end

    local function clearPlaceholder()
        if placeholderInst then
            pcall(function() placeholderInst:Destroy() end)
            placeholderInst = nil
        end
    end

    local function unmountView()
        if currentView and typeof(currentView.destroy) == "function" then
            pcall(currentView.destroy)
        end
        currentView = nil
        if currentViewScope and typeof(currentViewScope.clean) == "function" then
            currentViewScope:clean()
        end
        currentViewScope = nil
    end

    local mountNow: () -> boolean

    local function showFailurePlaceholder(msg: string)
        clearPlaceholder()
        local ctx = ctxFactory(logicalScope)
        placeholderInst = buildErrorPlaceholder(
            ctx.parent,
            ctx.theme,
            "Component unavailable (" .. tostring(desc.kind) .. ")",
            true,
            function()
                if not destroyed then
                    mountNow()
                end
            end
        )
        if currentViewScope then
            currentViewScope:track("instance", placeholderInst)
        end
    end

    mountNow = function(): boolean
        if destroyed then
            return false
        end
        if state == "Mounted" and currentView ~= nil then
            return true
        end
        clearPlaceholder()
        unmountView()

        currentViewScope = logicalScope:child("view:" .. desc.kind)
        local ctx = ctxFactory(currentViewScope)
        local ok, viewOrErr = pcall(function()
            return desc.mount(ctx, props)
        end)

        if ok and typeof(viewOrErr) == "table" and (viewOrErr :: any).root then
            currentView = viewOrErr :: MountedView
            if currentView.root then
                currentViewScope:track("instance", currentView.root)
            end
            state = "Mounted"
            if flag then updateView(reg:get(flag)) end
            if ctx.focusNavigator and currentView.focusables and typeof(ctx.focusNavigator.RegisterGroup) == "function" then
                ctx.focusNavigator:RegisterGroup(currentViewScope, currentView.focusables)
            end
            return true
        end

        local errMsg = tostring(viewOrErr)
        reportError("internal", errMsg)
        unmountView()

        if autoRecoveries < 1 then
            autoRecoveries += 1
            state = "Recovering"
            currentViewScope = logicalScope:child("view:" .. desc.kind .. ":recover")
            local rCtx = ctxFactory(currentViewScope)
            local ok2, view2 = pcall(function()
                return desc.mount(rCtx, props)
            end)
            if ok2 and typeof(view2) == "table" and (view2 :: any).root then
                currentView = view2 :: MountedView
                if currentView.root then
                    currentViewScope:track("instance", currentView.root)
                end
                state = "Mounted"
                if flag then updateView(reg:get(flag)) end
                if rCtx.focusNavigator and currentView.focusables and typeof(rCtx.focusNavigator.RegisterGroup) == "function" then
                    rCtx.focusNavigator:RegisterGroup(currentViewScope, currentView.focusables)
                end
                return true
            end
            unmountView()
        end

        state = "Failed"
        currentViewScope = logicalScope:child("view:" .. desc.kind .. ":failed")
        showFailurePlaceholder(errMsg)
        return false
    end

    if not lazy then
        mountNow()
    end

    local handle: { [string]: any } = {
        _kind = desc.kind,
        _flag = flag,
        _props = props,
        _isLazy = lazy,
        _getState = function() return state end,
        _ensureMounted = mountNow,
        _reportCallbackError = function(msg: string)
            reportError("callback", msg)
        end,
    }

    function handle:Set(val: any)
        if flag and reg then
            reg:set(flag, val)
        elseif currentView and currentView.update then
            currentView.update(val)
        end
    end

    function handle:Get(): any
        if flag and reg then
            return reg:get(flag)
        end
        return nil
    end

    function handle:OnChanged(fn: (val: any, old: any, meta: any?) -> ())
        if flag and reg then
            return logicalScope:add(reg:on(flag, fn))
        end
        return function() end
    end

    function handle:SetVisible(vis: boolean)
        if not currentView and vis then
            mountNow()
        end
        if currentView and currentView.root then
            currentView.root.Visible = vis == true
        end
    end

    function handle:Destroy()
        if destroyed then
            return
        end
        destroyed = true
        clearPlaceholder()
        unmountView()
        if logicalScope and typeof(logicalScope.clean) == "function" then
            logicalScope:clean()
        end
    end

    if placeholderCtx.parent and placeholderCtx.parent.Destroying then
        logicalScope:add(placeholderCtx.parent.Destroying:Connect(function() handle:Destroy() end))
    end
    return handle
end

return componentDescriptor
