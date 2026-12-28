--!strict
-- src/utility/style.lua
-- Centralized Obsidian Glass dimensions, spacing, radii, typography, hit targets, and transition timings

local fromHex = (if script and script.Parent then require(script.Parent.Parent.themes.color) else require("../themes/color")).fromHex
local style = {
    -- Radii (consistent 6-10px geometric hierarchy)
    Radii = {
        Window = 7,
        MainWindow = 16,
        Workspace = 12,
        Panel = 6,
        Overlay = 8,
        SettingsPopup = 12,
        ResetDialog = 10,
        SidebarItem = 6,
        Control = 6,
        Input = 6,
        Accessory = 5,
        Pill = 6,
        Thumb = 4,
        Keybind = 8,
        MaterialWindow = 7,
        MaterialInner = 5,
    },

    -- Typography Hierarchy
    Text = {
        PageTitle = 18,
        CardTitle = 14,
        PopupTitle = 13,
        Label = 13,
        ComponentName = 12,
        Meta = 11,
        WindowTitle = 15,
        TabTitle = 12,
        GroupTitle = 13,
        ComponentTitle = 11,
        Description = 11,
        ComponentValue = 11,
        NotificationTitle = 12,
        Tooltip = 11,
    },

    Material = {
        Neutral = {
            Window = fromHex("#151515"),
            Sidebar = fromHex("#101010"),
            Group = fromHex("#202020"),
            Control = fromHex("#323232"),
            Selected = fromHex("#3D3D3D"),
            PrimaryText = fromHex("#F4F4F4"),
        },
    },

    -- Dimensions & Layout Spacing
    Layout = {
        SidebarExpanded = 204,
        SidebarCollapsed = 56,
        TopbarHeight = 46,
        RightControlsWidth = 148,
        GroupPadding = 12,
        GroupHeaderHeight = 30,
        ControlGap = 4,
        PagePadding = 16,
        ColumnGap = 8,
        RowHeight = 36,
        CompactRowHeight = 36, -- Minimum 36px row height floor
        RowPadH = 8,
        RowPadV = 6,
        RowSpacing = 2,
        NameToControlGap = 10,
        FieldScale = 0.35,
        FieldMinWidth = 72,
        FieldMaxWidth = 140,
        ResponsiveBreakpoint = 280,
        AccessoryIcon = 14,
        FavoriteIcon = 12,
        AccessoryHit = 24,
        AccessoryGap = 6,
        FavoriteToNameGap = 6,
        AccessoryToControlGap = 8,
        SettingsPopupWidth = 280,
        SettingsPopupPadding = 12,
        SettingsPopupGap = 6,
        SettingsFieldScale = 0.48,
        SettingsFieldWidth = 48,
        SettingsRowHeight = 36,
        ResetDialogWidth = 240,
        ResetDialogPadding = 14,
        SliderRowHeight = 42,
        DisplayRowHeight = 46,
        ControlHeight = 28,
        KeybindHeight = 30,
        KeybindModeWidth = 66,
        ToggleWidth = 42,
        ToggleHeight = 24,
        ToggleThumb = 18,
        TogglePad = 3,
        FilterChipGap = 6,
        AccordionHeaderHeight = 34,
        AccordionPad = 8,
        ToggleHitW = 42, -- Padded hitbox around 34x19 visual switch
        ToggleHitH = 28,
        GearHit = 24,
        FavStarGutter = 34,
        ActiveIndicatorWidth = 3,
        ProfileHeight = 46,
    },

    -- Glassmorphism & Surface Opacities (prioritizing readability over transparency)
    Alpha = {
        Window = 0,
        Topbar = 0,
        Sidebar = 0,
        Panel = 0,
        Overlay = 0.05,
        OverlayBackdrop = 0.42,
        RowIdle = 1, -- Ordinary control rows rest transparent until hovered/focused/selected
        RowHover = 0.25,
        Input = 0,
        Border = 0.15,
        OverlayBorder = 0.1,
        Divider = 0.45,
        Disabled = 0.45,
        Shadow = 0.52,
        TooltipShadow = 0.48,
        MaterialSurface = 0,
    },

    -- Optional image assets (empty until configured with a published rbxassetid:// or local custom asset path)
    Assets = {
        MountainBackground = "",
    },

    -- Standardized 120-180ms smooth transition durations
    Timing = {
        Control = 0.16,
        Hover = 0.24,
        Toggle = 0.24,
        Tab = 0.24,
        Expand = 0.24,
        Overlay = 0.24,
        Theme = 0.24,
    },
}

-- Applies Gotham SemiBold when supported, falling back cleanly to GothamBold
function style.applySemiBold(label: TextLabel | TextButton)
    local ok = pcall(function()
        if typeof(Font) == "table" and (Font :: any).new and typeof(Enum) ~= "nil" then
            (label :: any).FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.SemiBold)
        else
            label.Font = Enum.Font.GothamBold
        end
    end)
    if not ok then
        label.Font = Enum.Font.GothamBold
    end
end

return style
