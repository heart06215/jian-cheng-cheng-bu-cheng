-- Dora SSR 宿主入口：用 GodotNode 加载同目录下的 Godot 4.7 工程。
local Dora = require("Dora")

local reason = Dora.GodotNode.getUnsupportedReason()
assert(reason == "", reason)

local VIEW_W, VIEW_H = 1600, 900

-- init.lua 与 project.godot 同级。优先用脚本自身目录，避免仓库被放到不同工作区路径后失效。
local script_dir = ""
if debug and debug.getinfo then
    local info = debug.getinfo(1, "S")
    if info and info.source then
        script_dir = info.source:match("^@(.*[/\\])") or ""
    end
end

-- game.pck 是随仓库分发的已导入资源包；优先加载它，避免 Dora 首次运行缺少 .godot 导入缓存。
local candidates = { "game.pck", script_dir, ".", "建城成不成" }
local game = nil
local used_path = ""
for _, path in ipairs(candidates) do
    if path ~= "" then
        game = Dora.GodotNode(path, "", VIEW_W, VIEW_H, 3)
        if game ~= nil then
            used_path = path
            break
        end
    end
end
assert(game ~= nil, "Could not create GodotNode. See the Dora log.")

game:addTo(Dora.Director.ui)

local ready = false
game:schedule(function()
    local size = Dora.View.size
    local scale = math.min(size.width / VIEW_W, size.height / VIEW_H)
    game.scaleX, game.scaleY = scale, scale

    if game.lastError ~= "" then
        print("Godot error: " .. game.lastError)
        game:removeFromParent()
        return true
    end
    if game.running and not ready then
        ready = true
        print("建城成不成 Godot project ready: " .. tostring(used_path))
    end
    return false
end)
