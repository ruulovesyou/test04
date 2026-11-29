--!strict
-- src/utility/style.lua
-- Centralized Obsidian Glass dimensions, spacing, radii, glassmorphism translucency, and transition timings

local style = {
    -- Radii (consistent 6-10px geometric hierarchy)
    Radii = {
        Window = 10,
        Panel = 8,
        Overlay = 8,
        SidebarItem = 6,
        Control = 6,
        Input = 6,
        Pill = 6,
        Thumb = 4,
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
        ColumnGap = 12,
        RowHeight = 38,
        SliderRowHeight = 42,
        DisplayRowHeight = 46,
        ControlHeight = 28,
        ActiveIndicatorWidth = 3,
        ProfileHeight = 46,
    },

    -- Glassmorphism & Surface Opacities (prioritizing readability over transparency)
    Alpha = {
        Window = 0.05,
        Topbar = 0.06,
        Sidebar = 0.06,
        Panel = 0.07,
        Overlay = 0.05,
        OverlayBackdrop = 0.42,
        RowIdle = 1, -- Ordinary control rows rest transparent until hovered/focused/selected
        RowHover = 0.25,
        Input = 0.05,
        Border = 0.15,
        OverlayBorder = 0.1,
        Divider = 0.45,
        Disabled = 0.45,
        Shadow = 0.52,
        TooltipShadow = 0.48,
    },

    -- Standardized 120-180ms smooth transition durations
    Timing = {
        Hover = 0.12,
        Toggle = 0.14,
        Tab = 0.16,
        Expand = 0.16,
        Overlay = 0.15,
        Theme = 0.18,
    },
}

return style
