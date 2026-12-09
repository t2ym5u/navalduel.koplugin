-- The grid repaints through the screen. UIManager repaints top-level widgets
-- only: marking the grid itself dirty refreshes its old pixels, and the
-- change showed only because updateStatus repaints the whole screen.
local DIR = debug.getinfo(1, "S").source:sub(2):match("(.*[/\\])") or "./"

describe("naval grid refresh", function()
    local saved = {}
    local dirty

    local function stub()
        return setmetatable({}, {
            __index = function(t, k) local s = stub(); rawset(t, k, s); return s end,
            __call  = function(_, a, b) if b ~= nil then return b end return a end,
        })
    end
    local function stubSearcher(name) return function() return stub() end, name end

    setup(function()
        saved.path = package.path
        package.path = DIR .. "common/?.lua;" .. DIR .. "?.lua;" .. package.path
        saved.loaded = {}
        for k, v in pairs(package.loaded) do saved.loaded[k] = v end
        package.loaded["ui/widget/container/inputcontainer"] = {
            extend = function(base, t) return setmetatable(t or {}, { __index = base }) end,
        }
        package.loaded["ui/uimanager"] = setmetatable({
            setDirty = function(_, w) dirty[#dirty + 1] = w end,
        }, { __index = function() return function() end end })
        local searchers = package.searchers or package.loaders
        searchers[#searchers + 1] = stubSearcher
    end)

    teardown(function()
        local searchers = package.searchers or package.loaders
        for i = #searchers, 1, -1 do
            if searchers[i] == stubSearcher then table.remove(searchers, i) end
        end
        for k in pairs(package.loaded) do
            if saved.loaded[k] == nil then package.loaded[k] = nil end
        end
        for k, v in pairs(saved.loaded) do package.loaded[k] = v end
        package.path = saved.path
    end)

    it("marks the screen it is given, not itself", function()
        dirty = {}
        local NavalGrid = dofile(DIR .. "board_widget.lua")
        local grid = setmetatable({ dimen = { x = 0, y = 0, w = 10, h = 10 } }, { __index = NavalGrid })
        local screen = {}
        grid:refresh(screen)
        assert.are.equal(screen, dirty[1])
    end)
end)
