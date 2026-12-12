local SubUI = loadstring(game:HttpGet(
    "https://raw.githubusercontent.com/ruulovesyou/test04/main/dist/SubUI.lua"
))()

local Window = SubUI:CreateWindow({
    Name = "SubUI Dropdown Lab",
    Subtitle = "V20.0",
    Theme = "Original",
    Size = UDim2.fromOffset(980, 640),
    ConfigurationSaving = { Enabled = false },
})

local Category = Window:CreateCategory("General", "layout-grid")
local Main = Category:CreateTab("Dropdowns")
local DropdownGroup = Main:CreateGroup("Dropdown", "chevron-down")

DropdownGroup:CreateDropdown({
    Flag = "ex_dropdown",
    Title = "Dropdown",
    Options = { "Alpha", "Beta", "Gamma", "Delta" },
    Default = "Alpha",

    Multi = false,
    Search = true,
    Autocomplete = true,
    DragOrder = false,

    Callback = function(value)
        print("Selected:", value)
    end,

    OnReorder = function(order)
        print("Priority:", table.concat(order, ", "))
    end,
})

Window:Navigate(Main)