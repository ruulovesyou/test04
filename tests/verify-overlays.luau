-- Roblox client integration tests; invoke the returned function with bundle text.
return function(source)
    local SubUI = assert(loadstring(source, "@SubUI-overlay-tests"))()
    local results = {}
    local function test(name, run)
        local win = SubUI:CreateWindow({ Name = "SubUI audit", Scale = 1 })
        local anchor = Instance.new("TextButton")
        anchor.Size = UDim2.fromOffset(60, 24)
        anchor.Position = UDim2.fromOffset(230, 100)
        anchor.Parent = win._mainFrame
        task.wait()
        local ok, err = xpcall(function() run(win, anchor, win._popover) end, debug.traceback)
        win:Destroy()
        task.wait()
        table.insert(results, { name = name, passed = ok, error = if ok then nil else tostring(err) })
    end
    local function open(pm, anchor, kind, nested)
        pm:Open(kind, anchor, kind, 240, 160, function() end, nil, { nested = nested })
    end
    local function shadows(root)
        local n = 0
        for _, child in ipairs(root:GetChildren()) do
            if child.Name:find("_Shadow", 1, true) then n += 1 end
        end
        return n
    end
    local function withinViewport(panel)
        local vp = workspace.CurrentCamera.ViewportSize
        local inset = game:GetService("GuiService"):GetGuiInset()
        local p, s = panel.AbsolutePosition, panel.AbsoluteSize
        assert(p.X >= -1 and p.Y >= -1 and p.X + s.X <= vp.X + 1 and p.Y + s.Y <= vp.Y - inset.Y + 1,
            "Panel outside viewport: " .. tostring(p) .. " / " .. tostring(s) .. " / " .. tostring(vp))
    end
    test("shadow lifetime and callback cleanup", function(win, anchor, pm)
        local n, callbacks, bindings = shadows(win._overlayRoot), #win._themeBinder._callbacks, #win._themeBinder._bindings
        for i = 1, 8 do open(pm, anchor, "cycle", false); task.wait(); pm:Close(); task.wait() end
        assert(shadows(win._overlayRoot) == n, "Sibling shadows leaked")
        assert(#win._themeBinder._callbacks == callbacks, "Theme callbacks leaked")
        assert(#win._themeBinder._bindings == bindings, "Theme bindings leaked")
    end)
    test("rapid nested close releases every entry", function(win, anchor, pm)
        open(pm, anchor, "parent", false)
        open(pm, anchor, "child", true)
        pm:CloseTop(); pm:CloseTop(); task.wait(0.35)
        assert(#pm._closing == 0 and #pm._stack == 0, "Closing entries stranded")
        for _, child in ipairs(win._overlayRoot:GetChildren()) do
            assert(not child.Name:find("Popover_", 1, true), "Residual popup or shadow")
        end
    end)
    test("nested catcher is above parent and below child", function(_, anchor, pm)
        open(pm, anchor, "parent", false)
        local parent = pm._pop
        open(pm, anchor, "child", true)
        assert(pm._backdrop.ZIndex > parent.ZIndex and pm._backdrop.ZIndex < pm._pop.ZIndex, "Nested input leaks through catcher")
    end)
    test("reflow during opening keeps newest position", function(win, anchor, pm)
        open(pm, anchor, "moving", false)
        win._mainFrame.Position += UDim2.fromOffset(75, 30)
        pm:Reflow()
        local target = pm._pop.Position
        task.wait(0.35)
        assert(pm._pop.Position == target, "Opening animation restored old position")
    end)
    test("popup edges and scale", function(win, anchor, pm)
        for _, scale in ipairs({0.5, 1, 1.5}) do
            win:SetScale(scale)
            for _, point in ipairs({Vector2.new(0,0),Vector2.new(1000,0),Vector2.new(0,700),Vector2.new(1000,700)}) do
                anchor.Position = UDim2.fromOffset(point.X, point.Y)
                open(pm, anchor, "edge", false)
                task.wait(0.2)
                withinViewport(pm._pop)
                pm:Close()
            end
        end
    end)
    test("context menu follows anchor and scrolls overflow", function(win, anchor, pm)
        local items = {}
        for i=1,50 do items[i]={label="Item "..i, icon="check", onClick=function()end} end
        pm:OpenContextMenu(anchor, items)
        task.wait()
        withinViewport(pm._menu)
        assert(pm._menu:IsA("ScrollingFrame"), "Long context menu must scroll")
        pm:Close()
        pm:OpenContextMenu(anchor, {items[1]})
        task.wait()
        local old = pm._menu.Position
        anchor.Position += UDim2.fromOffset(80, 0)
        task.wait()
        assert(pm._menu.Position ~= old, "Context menu did not follow anchor")
    end)
    test("tooltip tracks anchor and hides with window", function(win, anchor)
        win._tooltip:Show(anchor, "Audit tooltip")
        task.wait()
        local old = win._tooltip._frame.Position
        anchor.Position += UDim2.fromOffset(60, 0)
        task.wait()
        assert(win._tooltip._frame.Position ~= old, "Tooltip did not follow anchor")
        win:SetVisible(false)
        assert(not win._tooltip._frame.Visible, "Tooltip remained after minimize")
    end)
    test("hidden anchor closes popup", function(win, anchor, pm)
        open(pm, anchor, "hidden", false)
        anchor.Visible = false
        task.wait()
        assert(#pm._stack == 0, "Hidden anchor retained popup")
    end)
    test("favorites do not accumulate observers", function(win)
        local g = win:CreateTab("Controls"):CreateGroup("Values")
        g:CreateToggle({Flag="fav", Title="Favorite", Default=false})
        local base = #win._registry._signals.fav._listeners
        win._pins.fav = true
        for i=1,6 do win:_renderFavorites(); task.wait() end
        assert(#win._registry._signals.fav._listeners == base + 1, "Destroyed clones still observe registry")
    end)
    test("depends notEquals survives rapid changes", function(win)
        local g = win:CreateTab("Controls"):CreateGroup("Values")
        g:CreateToggle({Flag="dep", Title="Dependency", Default=false})
        local t = g:CreateToggle({Flag="target", Title="Target", Default=false, Depends={flag="dep",notEquals=true}})
        win:Set("dep",true); win:Set("dep",false); task.wait(0.25)
        assert(t._row.Visible and t._row.Size.Y.Offset > 0, "Stale dependency hide won")
    end)
    test("settings updates minimize and restore", function(win, anchor, pm)
        for i=1,6 do pm:OpenSettings(anchor);pm:OpenUpdates(anchor,"19.0");pm:Close() end
        win:SetVisible(false);win:SetVisible(true);win:SetVisible(false);win:SetVisible(true)
        task.wait(0.4)
        assert(win._mainFrame.Visible and not win._reopenBtn.Visible, "Restore ended in wrong state")
        assert(#pm._stack==0 and #pm._closing==0 and not pm._backdrop.Visible, "Minimize retained modal state")
    end)
    test("logical list and grid measurements", function(win)
        local group = win:CreateTab("Geometry"):CreateGroup("Measured")
        local grid = group:CreateContainer({Mode="Grid", MinCellWidth=120, CellHeight=32, Gap=6, MaxColumns=3})
        for i=1,5 do grid:CreateToggle({Flag="measured"..i}) end
        local host = grid._container
        local layout = assert(host:FindFirstChildOfClass("UIGridLayout"))
        local sample = Instance.new("Frame")
        sample.Size = UDim2.fromOffset(140,120)
        sample.Parent = win._mainFrame
        local list = Instance.new("UIListLayout")
        list.Padding = UDim.new(0,6)
        list.Parent = sample
        for i=1,2 do
            local child = Instance.new("Frame")
            child.Size = UDim2.fromOffset(100,32)
            child.Parent = sample
        end
        local errors = {}
        for _,scale in ipairs({0.5,1,1.5}) do
            win:SetScale(scale)
            task.wait(0.4)
            local cols = math.clamp(math.floor((host.AbsoluteSize.X / scale + 6) / 126),1,3)
            local height = math.ceil(5 / cols) * 38 - 6
            local listLogical = list.AbsoluteContentSize.Y / scale
            local gridLogical = layout.AbsoluteContentSize.Y / scale
            local hostLogical = host.AbsoluteSize.Y / scale
            local observation = string.format("scale %.2f, list %.2f, grid %.2f, host %.2f, expected logical %d",scale,
                listLogical,gridLogical,hostLogical,height)
            print(observation)
            if math.abs(listLogical - 70) > 2 or math.abs(gridLogical - 70) > 2 or math.abs(hostLogical - height) > 2
                or layout.FillDirectionMaxCells ~= cols then table.insert(errors,observation) end
        end
        assert(#errors == 0, table.concat(errors," / "))
    end)
    local failed=0
    for _,r in ipairs(results) do if not r.passed then failed+=1 end end
    return {passed=#results-failed, failed=failed, results=results}
end
