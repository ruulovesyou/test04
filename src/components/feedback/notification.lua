--!strict
-- Responsive, theme-bound notification stack.

local utility = script.Parent.Parent.Parent.utility
local instance = require(utility.instance)
local runtime = require(utility.runtime)
local security = require(utility.security)
local lifecycle = require(utility.lifecycle)
local icons = require(utility.icons)

local notification = {}
notification.__index = notification

export type NotifyInput = { [string]: any } | string
export type NotificationStack = {
	Notify: (self: NotificationStack, props: NotifyInput) -> any,
	ReflowViewport: (self: NotificationStack) -> (),
	Destroy: (self: NotificationStack) -> (),
}

local STATUS_TOKENS = {
	Info = "accent", Success = "statusActive",
	Warning = "statusWarning", Error = "statusError",
}
local ICONS = { Info = "info", Success = "circle-check", Warning = "triangle-alert", Error = "circle-x", Loading = "loader-circle" }

local function copyProps(source: any): { [string]: any }
	if typeof(source) == "string" then return { Content = source } end
	local result = {}
	if typeof(source) == "table" then for key, value in pairs(source) do result[key] = value end end
	return result
end

local function fraction(value)
    local n = tonumber(value) or 0
    return if n == n then math.clamp(n, 0, 1) else 0
end

local function progressValue(props)
    local max = tonumber(props.Max) or 1
    return fraction((tonumber(props.Progress or props.Value) or 0) / (if max > 0 then max else 1))
end

local function rounded(gui: Instance, radius: number)
	return instance.create("UICorner", {
		CornerRadius = UDim.new(0, radius),
		Parent = gui,
	})
end

function notification.new(parentGui: Instance, themeBinder: any, animatedFn: (() -> boolean)?): NotificationStack
	local secCtx = security.getContextFor(parentGui, nil)
	local holder = instance.create("ScrollingFrame", {
		Name = if secCtx and secCtx.randomizeNames then security.randomName(12) else "NotificationHolder",
		AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -20, 1, -20),
		Size = UDim2.fromOffset(math.min(300, math.max(1, runtime.getViewportSize().X - 40)), 0),
		BorderSizePixel = 0, CanvasSize = UDim2.fromOffset(0, 0), ScrollBarThickness = 2,
		ScrollingEnabled = false, ScrollingDirection = Enum.ScrollingDirection.Y,
		BackgroundTransparency = 1, ZIndex = 100, ClipsDescendants = false, Parent = parentGui,
	})
	local self = setmetatable({
		_holder = holder, _themeBinder = themeBinder, _animatedFn = animatedFn,
		_scope = lifecycle.new(secCtx), _destroyed = false, _records = {}, _queue = {}, _closing = 0,
	}, notification)
	return (self :: any) :: NotificationStack
end

function notification:ReflowViewport()
	if self._destroyed or not self._holder.Parent then return end
	local width = math.min(300, math.max(1, runtime.getViewportSize().X - 40))
	if self._holder.Size.X.Offset ~= width then
		self._holder.Size = UDim2.fromOffset(width, self._holder.Size.Y.Offset)
		for _, record in ipairs(self._records) do
			if record.remeasure then record.remeasure() end
		end
	end
	self:_reflow(false)
end

function notification:_animationsEnabled(props: any?): boolean
	if props and (props.Animation == false or props.Animated == false) then return false end
	return if self._animatedFn then self._animatedFn() else true
end

function notification:_reflow(animate: boolean?)
	local total = 0
	for _, record in ipairs(self._records) do total += record.height + 6 end
	total = math.max(0, total - 6)
	local visible = math.min(total, math.max(1, runtime.getViewportSize().Y - 40))
	local holder = self._holder
	local overflow = total > visible
	holder.Size = UDim2.fromOffset(holder.Size.X.Offset, visible)
	holder.ClipsDescendants, holder.ScrollingEnabled = overflow, overflow
	holder.CanvasSize = UDim2.fromOffset(0, total)
	holder.CanvasPosition = Vector2.new(0, total - visible)
	local bottom = 0
	for index = #self._records, 1, -1 do
		local record = self._records[index]
		if not record.closed and record.slot.Parent then
			local target = UDim2.fromOffset(0, total - bottom - record.height)
			if animate and self:_animationsEnabled() then
				runtime.tween(record.slot, runtime.makeTweenInfo(0.18, "Quad", "Out"), { Position = target }, true)
			else
				runtime.cancelTweens(record.slot)
				record.slot.Position = target
			end
			bottom += record.height + 6
		end
	end
end

function notification:_releaseSlot(record: any)
	if record.closed then return end
	record.closed = true
	if record.stopTimer then record.stopTimer(); record.stopTimer = nil end
	if record.spinnerTween then pcall(function() record.spinnerTween:Cancel() end); record.spinnerTween = nil end
	if record.contentScope then record.contentScope:clean(); record.contentScope = nil end
	local idx = table.find(self._records, record)
	if idx then table.remove(self._records, idx) end
end

function notification:_drain()
	while not self._destroyed and #self._records + self._closing < 4 and #self._queue > 0 do
		local ticket = table.remove(self._queue, 1)
		ticket.handle = self:_show(ticket.props)
	end
end

function notification:_makeToast(props: any)
	local holderWidth = self._holder.Size.X.Offset
	local isTouch = runtime.UserInputService and runtime.UserInputService.TouchEnabled == true
	local hitHeight = 28
	local actions = if typeof(props.Actions) == "table" then props.Actions else {}
	local titleValue = props.Title or props.title
	local contentValue = props.Content or props.content or props.Message or props.message or ""
	local title = if titleValue ~= nil then tostring(titleValue) else ""
	local content = tostring(contentValue)
	local messageWidth = math.max(1, holderWidth - 84)
	local positions = {}
	local x, y = 0, 0
	local available = math.max(1, holderWidth - 20)
	for i, action in ipairs(actions) do
		local value = tostring(action.Title or action.Text or action.Label or ("Action " .. i))
		local width = math.min(available, 20 + math.ceil(runtime.getTextSize(value, 10, Enum.Font.GothamMedium, Vector2.new(available, 30)).X))
		if x > 0 and x + width > available then
			x, y = 0, y + hitHeight
		end
		positions[i] = { x = x, y = y, width = width, text = value }
		x += width + 5
	end
	local actionHeight = if #actions > 0 then y + hitHeight else 0
	local titleBounds = if title ~= "" then runtime.getTextSize(title, 12, Enum.Font.GothamMedium, Vector2.new(messageWidth, 1000)) else Vector2.zero
	local bodyBounds = if content ~= "" then runtime.getTextSize(content, 11, Enum.Font.Gotham, Vector2.new(messageWidth, 1000)) else Vector2.zero
	local textHeight = math.ceil((if title ~= "" then math.max(15, titleBounds.Y) else 0) + (if content ~= "" then (if title ~= "" then 2 else 0) + math.max(14, bodyBounds.Y) else 0))
	local mainHeight = math.max(26, textHeight)
	local progress = props.ProgressBar == true or props.Progress ~= nil or tostring(props.Type or props.Variant):lower() == "progress"
	local height = 16 + mainHeight + (if #actions > 0 then 6 + actionHeight else 0) + (if progress then 6 else 0)
	local slot = instance.create("Frame", { Name = "ToastSlot", Size = UDim2.new(1, 0, 0, height), Position = UDim2.new(0, 0, 1, -height), BackgroundTransparency = 1, ZIndex = 100, Parent = self._holder })
	local toast = instance.create("Frame", { Name = "Toast", Size = UDim2.fromScale(1, 1), Position = UDim2.fromOffset(0, 0), BackgroundColor3 = self._themeBinder:get("panel"), BackgroundTransparency = 0, BorderSizePixel = 0, ClipsDescendants = false, ZIndex = 101, Parent = slot })
	rounded(toast, 6)
	self._themeBinder:bind(toast, "BackgroundColor3", "panel")
	local contentRoot = instance.create("Frame", { Name = "ToastContent", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 102, Parent = toast })
	local leftIcon = icons.create(props.Icon or props.icon or ICONS[tostring(props.Type or props.Variant or "Info"):gsub("^%l", string.upper)] or "info", {
		Name = "LeadIcon", Role = "notification", Position = UDim2.fromOffset(10, 8 + math.floor((mainHeight - 26) / 2)), Size = UDim2.fromOffset(26, 26), ZIndex = 103, Parent = contentRoot,
	})
	local kind = tostring(props.Type or props.Variant or "Info"):lower()
	local tintToken = STATUS_TOKENS[if kind == "success" then "Success" elseif kind == "warning" then "Warning" elseif kind == "error" then "Error" else "Info"]
	local tint = self._themeBinder:get(tintToken)
	if leftIcon and not icons.isCustomAsset(props.Icon or props.icon) then
		if leftIcon:IsA("TextLabel") then
			leftIcon.TextColor3 = tint
			self._themeBinder:bind(leftIcon, "TextColor3", tintToken)
		else
			leftIcon.ImageColor3 = tint
			self._themeBinder:bind(leftIcon, "ImageColor3", tintToken)
		end
	end
	local spinnerTween
	local function syncSpinner(degraded: boolean)
		if not leftIcon or kind ~= "loading" or not runtime.TweenService then return end
		if degraded or not self:_animationsEnabled(props) or not runtime.allowDecorative() then
			if spinnerTween then
				pcall(function() spinnerTween:Cancel() end)
				spinnerTween = nil
			end
			return
		end
		if not spinnerTween and leftIcon.Parent then
			spinnerTween = runtime.TweenService:Create(leftIcon, TweenInfo.new(1.1, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, -1), { Rotation = 360 })
			spinnerTween:Play()
		end
	end
	if leftIcon and kind == "loading" then
		syncSpinner(false)
		instance.own(slot, runtime._observePerformance(syncSpinner))
		instance.own(slot, function()
			if spinnerTween then
				pcall(function() spinnerTween:Cancel() end)
				spinnerTween = nil
			end
		end)
	end
	local textX = 46
	local titleLabel
	local contentY = 8
	if title ~= "" then
		titleLabel = instance.create("TextLabel", { Name = "Title", Text = title, TextColor3 = Color3.fromRGB(238, 238, 238), TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true, Font = Enum.Font.GothamMedium, TextSize = 12, BackgroundTransparency = 1, Position = UDim2.fromOffset(textX, 8), Size = UDim2.new(1, -(textX + 38), 0, math.max(15, math.ceil(titleBounds.Y))), ZIndex = 103, Parent = contentRoot })
		contentY += math.max(15, math.ceil(titleBounds.Y)) + (if content ~= "" then 2 else 0)
	end
	if titleLabel then self._themeBinder:bind(titleLabel, "TextColor3", "text") end
	local bodyLabel
	if content ~= "" then
		bodyLabel = instance.create("TextLabel", { Name = "Content", Text = content, TextColor3 = Color3.fromRGB(167, 167, 167), TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true, Font = Enum.Font.Gotham, TextSize = 11, BackgroundTransparency = 1, Position = UDim2.fromOffset(textX, contentY), Size = UDim2.new(1, -(textX + 38), 0, math.max(14, math.ceil(bodyBounds.Y))), ZIndex = 103, Parent = contentRoot })
		self._themeBinder:bind(bodyLabel, "TextColor3", "muted")
	end
	local close = instance.create("TextButton", { Name = "Close", Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Size = UDim2.fromOffset(26, 26), Position = UDim2.new(1, -34, 0, 4), Visible = props.Closable ~= false and props.ShowClose ~= false, ZIndex = 105, Parent = contentRoot })
	local closeIcon = icons.create("x", { Name = "CloseIcon", Position = UDim2.fromScale(0.25, 0.25), Size = UDim2.fromScale(0.5, 0.5), ZIndex = 106, Parent = close })
	if closeIcon then self._themeBinder:bind(closeIcon, "ImageColor3", "muted") end
	local actionRow
	local buttons = {}
	if #actions > 0 then
		actionRow = instance.create("Frame", { Name = "Actions", BackgroundTransparency = 1, Position = UDim2.new(0, 10, 0, 8 + mainHeight + 6), Size = UDim2.new(1, -20, 0, actionHeight), ZIndex = 104, Parent = contentRoot })
		for i, action in ipairs(actions) do
			local cell = positions[i]
			local textValue = cell.text
			local button = instance.create("TextButton", { Name = "Action" .. i, Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Position = UDim2.fromOffset(cell.x, cell.y), Size = UDim2.fromOffset(cell.width, hitHeight), ZIndex = 105, Parent = actionRow })
			local visual = instance.create("Frame", { Name = "Visual", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 0, 0.5, 0), Size = UDim2.new(1, 0, 0, 18), BackgroundColor3 = self._themeBinder:get(if action.Primary then "notificationActionPrimary" else "notificationAction"), BorderSizePixel = 0, ZIndex = 105, Parent = button })
			instance.setRole(visual, "Visual", visual)
			rounded(visual, 3)
			local labelToken = if action.Primary then "notificationActionPrimaryText" else "notificationActionText"
			local label = instance.create("TextLabel", { Name = "Label", Text = textValue, TextTruncate = Enum.TextTruncate.AtEnd, TextColor3 = self._themeBinder:get(labelToken), Font = Enum.Font.GothamMedium, TextSize = 10, BackgroundTransparency = 1, Size = UDim2.new(1, -20, 1, 0), Position = UDim2.fromOffset(10, 0), ZIndex = 106, Parent = visual })
			local baseToken = if action.Primary then "notificationActionPrimary" else "notificationAction"
			self._themeBinder:bind(visual, "BackgroundColor3", baseToken)
			self._themeBinder:bind(label, "TextColor3", labelToken)
			local scale = instance.create("UIScale", { Scale = 1, Parent = visual }) :: UIScale
			local hovering = false
			button.MouseEnter:Connect(function()
				hovering = true
				runtime.tween(visual, runtime.makeTweenInfo(0.12, "Quad", "Out"), { BackgroundColor3 = self._themeBinder:get("notificationActionHover") }, self:_animationsEnabled(props))
			end)
			button.MouseLeave:Connect(function()
				hovering = false
				runtime.tween(visual, runtime.makeTweenInfo(0.12, "Quad", "Out"), { BackgroundColor3 = self._themeBinder:get(baseToken) }, self:_animationsEnabled(props))
				runtime.tween(scale, runtime.makeTweenInfo(0.12, "Quad", "Out"), { Scale = 1 }, self:_animationsEnabled(props))
			end)
			button.MouseButton1Down:Connect(function() runtime.tween(scale, runtime.makeTweenInfo(0.12, "Quad", "Out"), { Scale = 0.95 }, self:_animationsEnabled(props)) end)
			button.MouseButton1Up:Connect(function() runtime.tween(scale, runtime.makeTweenInfo(0.12, "Quad", "Out"), { Scale = 1 }, self:_animationsEnabled(props)) end)
			table.insert(buttons, { button = button, action = action })
		end
	end
	local progressFill
	if progress then
		local track = instance.create("Frame", {
			Name="ProgressRail", Position=UDim2.new(0,10,1,-9), Size=UDim2.new(1,-20,0,3),
			BackgroundColor3=self._themeBinder:get("rail"), ZIndex=103, Parent=contentRoot,
		})
		progressFill = instance.create("Frame", {
			Name="ProgressFill", Size=UDim2.fromScale(progressValue(props),1),
			BackgroundColor3=self._themeBinder:get("accent"), ZIndex=104, Parent=track,
		})
		rounded(track,2)
		rounded(progressFill,2)
		self._themeBinder:bind(track, "BackgroundColor3", "rail")
		self._themeBinder:bind(progressFill, "BackgroundColor3", "accent")
		instance.setRole(contentRoot,"ProgressFill",progressFill)
	end
	return { progressFill = progressFill, slot = slot, toast = toast, root = contentRoot, icon = leftIcon, title = titleLabel, body = bodyLabel, close = close, actions = buttons, height = height, spinnerTween = spinnerTween, tint = tint }
end

function notification:_show(props: any)
	local rendered = self:_makeToast(props)
	local record: any = { props = props, slot = rendered.slot, toast = rendered.toast, root = rendered.root, height = rendered.height, closed = false, generation = 0 }
	local enabled = self:_animationsEnabled(props)
	local scale = instance.create("UIScale", { Scale = if enabled then 0.97 else 1, Parent = rendered.toast }) :: UIScale
	record.scale = scale
	table.insert(self._records, record)
	self:_reflow(true)
	if enabled then
		local fadeInfo = runtime.makeTweenInfo(0.22, "Quad", "Out")
		rendered.toast.Position = UDim2.fromOffset(20, 0)
		rendered.toast.BackgroundTransparency = 1
		runtime.tween(rendered.toast, fadeInfo, { Position = UDim2.fromOffset(0, 0), BackgroundTransparency = 0 }, true)
		runtime.tween(scale, fadeInfo, { Scale = 1 }, true)
		for _, child in ipairs(rendered.root:GetDescendants()) do
			if child:IsA("TextLabel") then
				child.TextTransparency = 1
				runtime.tween(child, fadeInfo, { TextTransparency = 0 }, true)
			elseif child:IsA("ImageLabel") or child:IsA("ImageButton") then
				child.ImageTransparency = 1
				runtime.tween(child, fadeInfo, { ImageTransparency = 0 }, true)
			elseif child:IsA("Frame") and (instance.getRole(child, "Visual") == child or child.Name == "Visual") then
				child.BackgroundTransparency = 1
				runtime.tween(child, fadeInfo, { BackgroundTransparency = 0 }, true)
			end
		end
	end
	local handle = {}
	record.handle = handle
	local function bindInteractions(rendering: any)
		if record.contentScope then record.contentScope:clean() end
		record.contentScope = self._scope:child("notification-content")
		record.contentScope:connect(rendering.close.MouseButton1Click, function() record.dismiss("close") end)
		for _, entry in ipairs(rendering.actions) do
			record.contentScope:connect(entry.button.Activated, function()
				if record.closed or self._destroyed then return end
				local generation = record.generation
				local callback = entry.action.Callback or entry.action.OnClick
				if typeof(callback) == "function" then pcall(callback) end
				if record.generation == generation and entry.action.DismissOnClick ~= false then record.dismiss("action") end
			end)
		end
	end
	local function dismiss(reason: string?)
		if record.closed then return end
		local animate = not self._destroyed and self:_animationsEnabled(record.props) and rendered.slot.Parent ~= nil
		self:_releaseSlot(record)
		if animate then self._closing += 1 end
		local function finish()
			if rendered.slot.Parent then rendered.slot:Destroy() end
			if animate then self._closing -= 1 end
			self:_drain()
		end
		if not self._destroyed then self:_reflow(true) end
		if animate then
			runtime.tween(rendered.toast, runtime.makeTweenInfo(0.15, "Quad", "In"), { Position = UDim2.fromOffset(20, 0), BackgroundTransparency = 1 }, true)
			runtime.tween(scale, runtime.makeTweenInfo(0.15, "Quad", "In"), { Scale = 0.97 }, true)
			self._scope:delay(0.16, finish)
		else finish() end
		if typeof(record.props.OnDismiss) == "function" then pcall(record.props.OnDismiss, reason or "programmatic") end
	end
	local function update(newProps: any, remeasure: boolean?)
		if record.closed or self._destroyed then return handle end
		local merged = copyProps(record.props)
		if newProps and newProps.Value ~= nil and newProps.Progress == nil then merged.Progress=nil end
		for key, value in pairs(newProps or {}) do merged[key] = value end
		local wasActions = typeof(record.props.Actions) == "table" and #record.props.Actions > 0
		local nextActions = typeof(merged.Actions) == "table" and #merged.Actions > 0
		if not wasActions and not nextActions and (merged.Title or merged.Content or merged.Message) then
			if merged.Content == nil and merged.Message == nil then merged.Content = (record.props.Content or record.props.Message or "") end
		end
		local body = record.rendering.body
		local simple = not remeasure and body and typeof(newProps) == "table" and typeof(newProps.Content) == "string" and newProps.Content ~= ""
		if simple then
			for key in pairs(newProps) do if key ~= "Content" then simple = false; break end end
		end
		if simple then
			local bounds = runtime.getTextSize(newProps.Content, 11, Enum.Font.Gotham, Vector2.new(math.max(1,self._holder.Size.X.Offset-84),1000))
			simple = math.max(14,math.ceil(bounds.Y)) == body.Size.Y.Offset
		end
		if simple then
			body.Text = newProps.Content
			record.props = merged
		else
			local oldRoot, oldToast = record.root, record.toast
			local replacement = self:_makeToast(merged)
			if not oldToast.Parent then replacement.slot:Destroy(); return handle end
			replacement.root.Parent = oldToast
			replacement.slot:Destroy()
			if oldRoot.Parent then oldRoot:Destroy() end
			record.root = replacement.root
			record.rendering = replacement
			record.height, record.props = replacement.height, merged
			record.generation += 1
			record.slot.Size = UDim2.new(1, 0, 0, record.height)
			bindInteractions(replacement)
			if not remeasure then self:_reflow(true) end
			local animate = not remeasure and self:_animationsEnabled(merged)
			if animate then
				for _, child in ipairs(record.root:GetDescendants()) do
					if child:IsA("TextLabel") then
						local target = child.TextTransparency
						child.TextTransparency = 1
						runtime.tween(child, runtime.makeTweenInfo(0.18, "Quad", "Out"), { TextTransparency = target }, true)
					elseif child:IsA("ImageLabel") or child:IsA("ImageButton") then
						local target = child.ImageTransparency
						child.ImageTransparency = 1
						runtime.tween(child, runtime.makeTweenInfo(0.18, "Quad", "Out"), { ImageTransparency = target }, true)
					elseif child:IsA("Frame") and (instance.getRole(child, "Visual") == child or child.Name == "Visual") then
						local target = child.BackgroundTransparency
						child.BackgroundTransparency = 1
						runtime.tween(child, runtime.makeTweenInfo(0.18, "Quad", "Out"), { BackgroundTransparency = target }, true)
					end
				end
			end
			if record.spinnerTween then pcall(function() record.spinnerTween:Cancel() end); record.spinnerTween = nil end
			if replacement.spinnerTween then record.spinnerTween = replacement.spinnerTween end
			if remeasure then return handle end
		end
		if record.stopTimer then record.stopTimer(); record.stopTimer = nil end
		local typ = tostring(merged.Type or merged.Variant or ""):lower()
		local interactive = typ == "loading" or (typeof(merged.Actions) == "table" and #merged.Actions > 0)
		local persistent = merged.Persistent == true or (merged.Persistent == nil and merged.Duration == nil and interactive)
		if not persistent then record.stopTimer = self._scope:delay(math.max(0.1, tonumber(merged.Duration) or 3.5), function() dismiss("timeout") end) end
		return handle
	end
	function handle.Update(_, newProps) return update(newProps) end
	function handle.Dismiss() dismiss("programmatic") end
	function handle.IsActive() return not record.closed and not self._destroyed end
	function handle.SetProgress(_, fraction)
		if record.closed or self._destroyed then return end
		local clamped = progressValue({Progress=fraction})
		if not record.rendering.progressFill then return update({ProgressBar=true,Progress=clamped,Max=1}) end
		record.props.Progress, record.props.Max = clamped, 1
		if record.rendering and record.rendering.progressFill then
			runtime.tween(record.rendering.progressFill, runtime.makeTweenInfo(0.14, "Quad", "Out"), {
				Size = UDim2.fromScale(clamped, 1),
			}, self:_animationsEnabled(record.props))
		end
	end
	function handle.Complete() dismiss("complete") end
	record.remeasure = function() update({}, true) end
	record.dismiss = dismiss
	record.spinnerTween = rendered.spinnerTween
	record.rendering = rendered
	bindInteractions(rendered)
	local kind = tostring(props.Type or props.Variant or ""):lower()
	local interactive = kind == "loading" or #rendered.actions > 0
	local persistent = props.Persistent == true or (props.Persistent == nil and props.Duration == nil and interactive)
	if not persistent then record.stopTimer = self._scope:delay(math.max(0.1, tonumber(props.Duration or props.duration) or 3.5), function() dismiss("timeout") end) end
	return handle
end

function notification:Notify(props: NotifyInput)
	if self._destroyed or props == nil then return nil end
	local normalized = copyProps(props)
	if #self._records + self._closing >= 4 or #self._queue > 0 then
		local ticket: any = { props = normalized }

		function ticket.Update(_,values)
			if ticket.handle then ticket.handle:Update(values)
			elseif table.find(self._queue,ticket) then
				if values and values.Value ~= nil and values.Progress == nil then ticket.props.Progress=nil end
				for k,v in pairs(values or {}) do ticket.props[k]=v end
			end
			return ticket
		end
		function ticket.SetProgress(_,value)
			if ticket.handle then ticket.handle:SetProgress(value)
			else ticket:Update({ProgressBar=true,Progress=fraction(value),Max=1}) end
		end
		local function remove(reason)
			if ticket.handle then
				if reason == "complete" then ticket.handle:Complete() else ticket.handle:Dismiss() end
				return
			end
			local i=table.find(self._queue,ticket)
			if not i then return end
			table.remove(self._queue,i)
			if typeof(ticket.props.OnDismiss)=="function" then pcall(ticket.props.OnDismiss,reason) end
		end
		ticket._remove=remove
		function ticket.Dismiss() remove("programmatic") end
		function ticket.Complete() remove("complete") end
		function ticket.IsActive() return table.find(self._queue,ticket) ~= nil or (ticket.handle and ticket.handle:IsActive()) or false end
		if #self._queue >= 64 then
			if typeof(normalized.OnDismiss) == "function" then pcall(normalized.OnDismiss, "queue_full") end
		else
			table.insert(self._queue, ticket)
			self:_drain()
		end
		return ticket
	end
	return self:_show(normalized)
end

function notification:Destroy()
	if self._destroyed then return end
	self._destroyed = true
	for _, record in ipairs(table.clone(self._records)) do
		record.dismiss("destroy")
	end
	for _, ticket in ipairs(table.clone(self._queue)) do
		ticket._remove("destroy")
	end
	self._scope:clean()
	if self._holder then runtime.cancelTweensRecursive(self._holder); if self._holder.Parent then pcall(function() self._holder:Destroy() end) end end
	table.clear(self._queue); table.clear(self._records)
end

return notification
