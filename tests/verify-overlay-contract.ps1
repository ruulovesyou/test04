$ErrorActionPreference = 'Stop'

function Assert-Contains([string]$path, [string]$needle) {
    $text = Get-Content -LiteralPath $path -Raw
    if ($text.IndexOf($needle, [System.StringComparison]::Ordinal) -lt 0) {
        throw "Expected '$needle' in $path"
    }
}

function Assert-NotContains([string]$path, [string]$needle) {
    $text = Get-Content -LiteralPath $path -Raw
    if ($text.IndexOf($needle, [System.StringComparison]::Ordinal) -ge 0) {
        throw "Did not expect '$needle' in $path"
    }
}

$root = Split-Path -Parent $PSScriptRoot
$themes = @(
    'original.lua', 'obsidian.lua', 'graphite.lua',
    'midnight.lua', 'titanium.lua', 'porcelain.lua'
)

foreach ($theme in $themes) {
    $path = Join-Path $root "src\themes\$theme"
    Assert-Contains $path 'filledSection'
    Assert-Contains $path 'overlayTrack'
    Assert-Contains $path 'selectionChip'
    Assert-Contains $path 'hairline'
}

$position = Join-Path $root 'src\utility\positionEngine.lua'
$motion = Join-Path $root 'src\utility\motionEngine.lua'
$runtime = Join-Path $root 'src\utility\runtime.lua'
$themeBinder = Join-Path $root 'src\utility\themeBinder.lua'
Assert-Contains $position 'adaptive_right'
Assert-Contains $position 'adaptive_below'
Assert-Contains $position 'right_aligned'
Assert-Contains $position 'below_left'
Assert-Contains $position 'bindAnchorLifecycle'
Assert-Contains $position 'watchRoot'
Assert-Contains $position 'availableHeight'
Assert-Contains $motion 'expectedToken'
Assert-Contains $motion 'BackgroundTransparency'
Assert-Contains $runtime 'activeTweens'
Assert-Contains $runtime 'function runtime.cancelTweens'
Assert-Contains $runtime 'tween:Cancel()'
Assert-Contains $runtime 'tw.Completed'
Assert-Contains $motion 'runtime.cancelTweens(panel'
Assert-Contains $themeBinder 'runtime.cancelTweens'

$popover = Join-Path $root 'src\components\feedback\popover.lua'
$toggle = Join-Path $root 'src\components\selection\toggle.lua'
$dropdown = Join-Path $root 'src\components\selection\dropdown.lua'
$window = Join-Path $root 'src\components\navigation\window.lua'
$searchPortal = Join-Path $root 'src\components\navigation\searchPortal.lua'
$instance = Join-Path $root 'src\utility\instance.lua'

Assert-Contains $popover 'SetExternalDimming'
Assert-Contains $popover 'OpenOptions'
Assert-Contains $popover 'function popover:_closeDialog'
Assert-Contains $popover 'dialogMask.MouseButton1Click'
Assert-Contains $popover 'self._dialogMask.Visible'
Assert-Contains $popover 'self._zCursor'
Assert-Contains $popover 'self._boundsConns'
Assert-Contains $popover 'syncWindowBounds(target'
Assert-Contains $popover 'function popover:Reflow'
Assert-Contains $popover 'entry.reflow'
Assert-Contains $popover 'self._menuAnchor'
Assert-Contains $instance 'function instance.shadow(_parent: GuiObject'
Assert-NotContains $instance 'rbxassetid://6014261993'
$componentSettings = Join-Path $root 'src\components\settings\componentSettings.lua'
Assert-Contains $toggle 'componentSettings.open'
Assert-Contains $componentSettings 'dimTransparency = 0.65'
Assert-Contains $componentSettings 'duration = 0.44'
Assert-Contains $componentSettings 'placement = "right_aligned"'
Assert-Contains $componentSettings 'cornerRadius = style.Radii.SettingsPopup'
Assert-Contains $dropdown 'gap = 16'
Assert-Contains $dropdown 'gap = 0'
Assert-Contains $dropdown 'cornerRadius = 14'
Assert-Contains $window 'Size = UDim2.fromOffset(380'
Assert-Contains $searchPortal 'RichText = true'
Assert-Contains $searchPortal 'Size = UDim2.new(1, 0, 0, 38)'
Assert-Contains $window 'self._popover:Reflow()'
Assert-NotContains $window 'UI Framework V18'
Assert-NotContains $window 'MATCHING CONTROLS'
Assert-NotContains $window 'SelectionBar'

$tooltip = Join-Path $root 'src\components\feedback\tooltip.lua'
Assert-Contains $tooltip 'positionEngine.compute'
Assert-Contains $tooltip 'target.Parent'
Assert-Contains $tooltip 'function tooltip:Destroy()'

$drag = Join-Path $root 'src\utility\drag.lua'
$colorpicker = Join-Path $root 'src\components\inputs\colorpicker.lua'
$keybind = Join-Path $root 'src\components\inputs\keybind.lua'
$notification = Join-Path $root 'src\components\feedback\notification.lua'
Assert-Contains $drag 'return function()'
Assert-Contains $drag 'conn:Disconnect()'
Assert-Contains $colorpicker 'clearDrags'
Assert-Contains $keybind 'stopCapture'
Assert-Contains $notification 'function notification:Destroy()'
Assert-Contains $window 'function window:Destroy()'
Assert-Contains $popover 'function popover:Destroy()'

$dist = Join-Path $root 'dist\SubUI.lua'
Assert-Contains $dist 'src/utility/positionEngine'
Assert-Contains $dist 'src/utility/motionEngine'
Assert-Contains $dist 'OutsideCatcher'
Assert-Contains $dist 'function runtime.cancelTweens'
Assert-Contains $dist 'function popover:Reflow'
Assert-Contains $dist 'watchRoot'
Assert-NotContains $dist 'FrameworkV18'
Assert-NotContains $dist 'UI Framework V18'
Assert-NotContains $dist 'rbxassetid://6014261993'

Assert-Contains $popover 'function popover:CreateModal'
Assert-Contains $popover 'function popover:CloseContextMenu'
Assert-Contains $motion 'MODAL_DURATION = 0.44'
Assert-Contains $motion 'openScaleFade'
Assert-Contains $motion 'closeScaleFade'
Assert-Contains $runtime 'Modal = makeTweenInfo(0.44, "Sine", "InOut")'

$settings = Join-Path $root 'src\components\settings\settingsModal.lua'
Assert-Contains $settings '"Configs"'
Assert-Contains $settings 'No saved configs'
Assert-Contains $settings 'AutoloadSection'
Assert-NotContains $settings 'Name = "Divider"'
Assert-NotContains $settings 'DEFAULT_PROFILES'

Write-Output 'Overlay contract passed.'
