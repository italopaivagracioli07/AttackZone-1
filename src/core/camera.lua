--- Tremor de tela e "punch" de zoom, aplicados só ao mundo (não ao HUD).
local Config = require("src.core.config")
local Settings = require("src.core.settings")
local util = require("src.core.util")

local Camera = { time = 0, mag = 0, zoom = 0, sx = 0, sy = 0 }

function Camera.shake(magnitude, duration)
    if not Settings.data.screenShake then return end
    Camera.mag = math.max(Camera.mag, magnitude)
    Camera.time = math.max(Camera.time, duration)
end

function Camera.punch(amount)
    if not Settings.data.screenShake then return end
    Camera.zoom = math.max(Camera.zoom, amount)
end

function Camera.reset()
    Camera.time, Camera.mag, Camera.zoom, Camera.sx, Camera.sy = 0, 0, 0, 0, 0
end

function Camera.update(dt)
    if Camera.time > 0 then
        Camera.time = math.max(0, Camera.time - dt)
        local m = Camera.mag * math.min(1, Camera.time / 0.12)
        Camera.sx, Camera.sy = util.rand(-m, m), util.rand(-m, m)
        if Camera.time == 0 then Camera.mag = 0 end
    else
        Camera.sx, Camera.sy = 0, 0
    end
    Camera.zoom = util.approach(Camera.zoom, 0, dt * 0.22)
end

function Camera.push()
    local cx, cy = Config.width / 2, Config.height / 2
    love.graphics.push()
    love.graphics.translate(cx + Camera.sx, cy + Camera.sy)
    love.graphics.scale(1 + Camera.zoom)
    love.graphics.translate(-cx, -cy)
end

function Camera.pop() love.graphics.pop() end

return Camera
