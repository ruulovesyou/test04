--!strict
-- src/utility/inputModality.lua
-- Shared window-level input modality detection (MouseKeyboard, Touch, Gamepad)

local runtime = if script and script.Parent then require(script.Parent.runtime) else require("./runtime")
local signal = if script and script.Parent then require(script.Parent.signal) else require("./signal")

local inputModality = {}
inputModality.__index = inputModality

export type Modality = "MouseKeyboard" | "Touch" | "Gamepad"

local GAMEPAD_DEADZONE = 0.35
local MOUSE_JITTER_PX = 4

local function isGamepadType(inputType: any): boolean
    if typeof(inputType) ~= "EnumItem" and typeof(inputType) ~= "table" then
        return false
    end
    local name = (inputType :: any).Name
    return typeof(name) == "string" and string.sub(name, 1, 7) == "Gamepad"
end

local function isTouchType(inputType: any): boolean
    if not inputType then return false end
    return (inputType :: any).Name == "Touch"
end

local function isKeyboardOrMouseType(inputType: any): boolean
    if not inputType then return false end
    local name = (inputType :: any).Name
    return name == "Keyboard"
        or name == "MouseButton1"
        or name == "MouseButton2"
        or name == "MouseButton3"
        or name == "MouseWheel"
        or name == "MouseMovement"
end

function inputModality.new(window: any, scope: any, userInputService: any?)
    local uis = userInputService or runtime.UserInputService
    local initial: Modality = if window and window._touchMode == true then "Touch" else "MouseKeyboard"
    local self = setmetatable({
        _mode = initial :: Modality,
        _window = window,
        _changed = signal.new(),
        _lastMousePos = nil :: Vector2?,
    }, inputModality)

    if scope and typeof(scope.add) == "function" then
        scope:add(function()
            self._changed:Destroy()
        end)
    end

    local function setMode(nextMode: Modality)
        if self._mode == nextMode then
            return
        end
        self._mode = nextMode
        self._changed:Fire(nextMode)
    end

    local function processInput(inp: any, isMove: boolean)
        if not inp then return end
        local it = inp.UserInputType
        if isTouchType(it) then
            setMode("Touch")
            return
        end
        if isGamepadType(it) then
            local pos = inp.Position
            local kc = inp.KeyCode
            local kcName = if kc then kc.Name else ""
            if kcName == "Thumbstick1" or kcName == "Thumbstick2" then
                if pos and math.max(math.abs(pos.X or 0), math.abs(pos.Y or 0)) < GAMEPAD_DEADZONE then
                    return
                end
            end
            setMode("Gamepad")
            return
        end
        if isKeyboardOrMouseType(it) then
            if isMove and (it :: any).Name == "MouseMovement" then
                local pos = inp.Position
                if pos then
                    local v = Vector2.new(pos.X or 0, pos.Y or 0)
                    if self._lastMousePos then
                        local deltaVector = v - self._lastMousePos
                        local delta = deltaVector.Magnitude
                        if delta == nil then
                            delta = math.sqrt(deltaVector.X * deltaVector.X + deltaVector.Y * deltaVector.Y)
                        end
                        if delta < MOUSE_JITTER_PX then
                            return
                        end
                    end
                    self._lastMousePos = v
                end
            end
            setMode("MouseKeyboard")
        end
    end

    if uis and typeof(uis.InputBegan) ~= "nil" and scope then
        scope:connect(uis.InputBegan, function(inp)
            processInput(inp, false)
        end)
        if typeof(uis.InputChanged) ~= "nil" then
            scope:connect(uis.InputChanged, function(inp)
                processInput(inp, true)
            end)
        end
    end

    self._processInput = processInput
    self._setMode = setMode
    return self
end

function inputModality:Get(): Modality
    return self._mode
end

function inputModality:OnChanged(fn: (mode: Modality) -> ()): () -> ()
    local conn = self._changed:Connect(fn)
    return function()
        conn:Disconnect()
    end
end

-- Exposed for deterministic headless tests
function inputModality:SimulateInput(inp: { UserInputType: any, KeyCode: any?, Position: any? }, isMove: boolean?)
    self._processInput(inp, isMove == true)
end

return inputModality
