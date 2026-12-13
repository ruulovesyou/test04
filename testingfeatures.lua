local SubUI = loadstring(game:HttpGet(
    "https://raw.githubusercontent.com/ruulovesyou/test04/main/dist/SubUI.lua"
))()

local Window = SubUI:CreateWindow({
    Name = "SubUI Dropdown Lab",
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

    Callback = function(value)
        print("Selected:", value)
    end,
})

DropdownGroup:CreatePriorityList({
    Flag = "ex_priority",
    Title = "Priority",
    Items = { "Alpha", "Beta", "Gamma", "Delta" },
    OnReorder = function(order)
        print("Priority:", table.concat(order, ", "))
    end,
})

Window:LoadConfiguration()
Window:Navigate(Main)
