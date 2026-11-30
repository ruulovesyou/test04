--!strict
-- src/utility/style.lua
-- Centralized Obsidian Glass dimensions, spacing, radii, typography, hit targets, and transition timings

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

    -- Typography Hierarchy (18 / 14 / 13 / 11)
    Text = {
        PageTitle = 18,
        CardTitle = 14,
        Label = 13,
        Meta = 11,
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
        CompactRowHeight = 36, -- Minimum 36px row height floor
        SliderRowHeight = 42,
        DisplayRowHeight = 46,
        ControlHeight = 28,
        ToggleHitW = 42, -- Padded hitbox around 34x18 visual switch
        ToggleHitH = 28,
        GearHit = 26, -- >= 24px gear hitbox
        FavStarGutter = 34, -- Reserved right padding for hover star button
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
