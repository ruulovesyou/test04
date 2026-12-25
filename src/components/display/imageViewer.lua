--!strict
local style = if script and script.Parent then require(script.Parent.Parent.Parent.utility.style) else require("../../utility/style")
-- src/components/display/imageViewer.lua
-- Display-only Image Viewer (radius 3, hover token / dark brightness 38, gap 5, ZeroAsset/asset guard)

local utility = script.Parent.Parent.Parent.utility
local instance = require(utility.instance)
local runtime = require(utility.runtime)
local componentRow = require(utility.componentRow)

local imageViewer = {}
imageViewer.__index = imageViewer

local ASSET_SCHEME = "rbx" .. "assetid://"

local function sanitizeAsset(raw: any, isZeroAsset: boolean): (boolean, string?)
    if runtime.Security and typeof(runtime.Security.resolveCustomAsset) == "function" then
        local localUri = runtime.Security.resolveCustomAsset(raw)
        if localUri then
            return true, localUri
        end
    end
    if isZeroAsset then
        return false, "zero_asset_mode"
    end
    if typeof(raw) == "number" and raw > 0 and raw == math.floor(raw) then
        return true, ASSET_SCHEME .. tostring(raw)
    end
    if typeof(raw) == "string" then
        local digits = string.match(raw, "^" .. ASSET_SCHEME .. "(%d+)$")
        if digits then
            return true, ASSET_SCHEME .. digits
        end
    end
    return false, "denied_asset"
end

function imageViewer.new(parentGroup: any, props: { [string]: any }?)
    local p = props or {}
    local win = parentGroup._window
    local tb = win._themeBinder
    local title = tostring(p.Title or p.title or "Image Preview")
    local height = if typeof(p.Height) == "number" then math.clamp(p.Height, 60, 420) else 160
    local minZoom = if typeof(p.MinZoom) == "number" then math.max(0.5, p.MinZoom) else 1
    local maxZoom = if typeof(p.MaxZoom) == "number" then math.max(minZoom, p.MaxZoom) else 4
    local zoom = minZoom

    local rowMeta = componentRow.create(win, parentGroup._container, p, { title = title, stacked = true })
    local card = instance.create("Frame", {
        Name = "ImageViewerCard",
        Size = UDim2.new(1, 0, 0, height),
        ClipsDescendants = true,
        BorderSizePixel = 0,
        Parent = rowMeta.controlSlot,
    }) :: Frame
    instance.corner(card, 3)
    tb:bind(card, "BackgroundColor3", "hover")

    local okAsset, resolvedAsset = sanitizeAsset(p.Asset or p.asset, runtime.isZeroAsset(win._zeroAsset))
    local img = instance.create("ImageLabel", {
        Name = "PreviewImage",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromScale(zoom, zoom),
        BackgroundTransparency = 1,
        Image = if okAsset and resolvedAsset then resolvedAsset else "",
        ScaleType = Enum.ScaleType.Fit,
        Visible = okAsset,
        Parent = card,
    }) :: ImageLabel

    local ph = instance.create("TextLabel", {
            Name = "Placeholder",
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            Text = "Image unavailable (" .. tostring(resolvedAsset) .. ")",
            TextSize = style.Text.ComponentName,
            Parent = card,
        }) :: TextLabel
        tb:bind(ph, "TextColor3", "muted")
    ph.Visible=not okAsset

    local self = setmetatable({
        _row = rowMeta.row,
        _window = win,
        _isPlaceholder = not okAsset,
    }, imageViewer)
    local zoomButton
    function self:SetZoom(z: number)
        assert(typeof(z)=="number" and math.abs(z)<math.huge, "Invalid Zoom")
        if zoom==math.clamp(z,minZoom,maxZoom) then return end
        zoom = math.clamp(z, minZoom, maxZoom)
        zoomButton.Text = if zoom >= maxZoom then "−" else "+"
        runtime.tween(img, runtime.Presets.Component, {Size = UDim2.fromScale(zoom, zoom)}, win._animations)
        if p.Callback then pcall(p.Callback, zoom) end
    end
    function self:GetZoom(): number return zoom end
    function self:IsPlaceholder(): boolean return self._isPlaceholder end
    function self:SetVisible(vis: boolean) rowMeta.row.Visible = vis == true end
    function self:Destroy() pcall(function() rowMeta.row:Destroy() end) end
    zoomButton = instance.create("TextButton", {
        Name = "Zoom", Text = if zoom >= maxZoom then "−" else "+", AutoButtonColor = false, TextSize = 16, BorderSizePixel = 0,
            Position = UDim2.new(1, -30, 0, 4), Size = UDim2.fromOffset(26, 26), Parent = card,
        })
        instance.corner(zoomButton, 6)
        tb:bind(zoomButton, "BackgroundColor3", "panel")
        tb:bind(zoomButton, "TextColor3", "text")
        zoomButton.MouseButton1Click:Connect(function()
            if not instance.isInteractive(rowMeta.row) or (win._popover and not win._popover:CanInteract(rowMeta.row)) then return end
            self:SetZoom(if zoom >= maxZoom then minZoom else zoom + 1)
        end)
    local loadRevision, loadConn, cancelTimeout = 0, nil, nil
    local function stopLoad()
        loadRevision += 1
        if loadConn then loadConn:Disconnect(); loadConn = nil end
        if cancelTimeout then cancelTimeout(); cancelTimeout = nil end
    end
    instance.own(rowMeta.row, stopLoad)
    local function showImage(visible)
        self._isPlaceholder = not visible
        img.Visible, ph.Visible, zoomButton.Visible = visible, not visible, visible
        if not visible then ph.Text = "Image unavailable" end
    end
    local function watchLoad()
        showImage(okAsset)
        if not okAsset then return end
        local supported, loaded = pcall(function() return img.IsLoaded end)
        if not supported or loaded ~= false then return end
        local ticket = loadRevision
        loadConn = img:GetPropertyChangedSignal("IsLoaded"):Connect(function()
            if loadRevision == ticket and img.IsLoaded then stopLoad() end
        end)
        cancelTimeout = win._scope:delay(8, function()
            if ticket ~= loadRevision or not img.Parent then return end
            cancelTimeout = nil
            showImage(img.IsLoaded)
            stopLoad()
        end)
    end
    function self:SetImage(asset)
        stopLoad()
        okAsset,resolvedAsset=sanitizeAsset(asset,runtime.isZeroAsset(win._zeroAsset))
        img.Image=if okAsset then resolvedAsset else ""
        watchLoad()
    end
    watchLoad()
    parentGroup:_registerElement(self, p.Flag, title, "ImageViewer", p)
    return self
end

return imageViewer
