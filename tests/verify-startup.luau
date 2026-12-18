-- Client fixture. Invoke the returned function with the text of dist/SubUI.lua.
-- Use the same scene, graphics settings and frame cap for comparisons.
return function(source: string)
    local render = game:GetService("RunService").RenderStepped
    local report = {}
    local ui
    local function stage(name, fn)
        print("[SubUI startup] begin " .. name)
        local start = os.clock()
        local result = fn()
        local elapsed = (os.clock() - start) * 1000
        report[name .. "Ms"] = elapsed
        print(string.format("[SubUI startup] end %s %.1f ms", name, elapsed))
        return result
    end
    local function sample(name)
        task.wait(0.35)
        local frames, elapsed = {}, 0
        repeat
            local dt = render:Wait()
            elapsed += dt
            table.insert(frames, dt)
        until elapsed >= 2 or #frames >= 600
        table.sort(frames)
        report[name .. "FPS"] = #frames / elapsed
        report[name .. "P95ms"] = frames[math.ceil(#frames * 0.95)] * 1000
        print(string.format("[SubUI startup] %s %.1f FPS, %.2f ms p95",
            name, report[name .. "FPS"], report[name .. "P95ms"]))
    end
    sample("baseline")
    local ok, err = pcall(function()
        local chunk = stage("compile", function()
            return assert(loadstring(source, "@SubUI"))
        end)
        ui = stage("initialize", chunk)
        local win = stage("window", function()
            return ui:CreateWindow({Title="SubUI startup check", Persist=false, AllowMultiple=true})
        end)
        sample("empty")
        stage("controls", function()
            local group = win:CreateTab("Home"):CreateGroup("Options")
            for i=1,24 do
                group:CreateToggle({Title="Option "..i, Flag="test"..i})
            end
        end)
        sample("visible")
        win:SetVisible(false)
        sample("hidden")
        win:SetVisible(true)
        sample("reopened")
    end)
    local cleaned = true
    if ui then cleaned = stage("destroy", function() return ui:Destroy() end) end
    if not ok then error(err, 0) end
    assert(cleaned, "Window cleanup failed")
    sample("unloaded")
    return report
end
