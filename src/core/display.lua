--- Resolução virtual com letterbox: o jogo sempre desenha em 1280x720.
local Config = require("src.core.config")

local Display = { w = Config.width, h = Config.height, scale = 1, ox = 0, oy = 0 }

function Display.resize(winW, winH)
    Display.scale = math.min(winW / Display.w, winH / Display.h)
    Display.ox = (winW - Display.w * Display.scale) / 2
    Display.oy = (winH - Display.h * Display.scale) / 2
end

function Display.begin()
    love.graphics.clear(0, 0, 0, 1)
    love.graphics.push()
    love.graphics.translate(Display.ox, Display.oy)
    love.graphics.scale(Display.scale)
    love.graphics.setScissor(
        math.floor(Display.ox), math.floor(Display.oy),
        math.ceil(Display.w * Display.scale), math.ceil(Display.h * Display.scale))
end

function Display.finish()
    love.graphics.setScissor()
    love.graphics.pop()
end

function Display.setFullscreen(flag)
    love.window.setFullscreen(flag, "desktop")
    Display.resize(love.graphics.getDimensions())
end

--- Converte coordenadas da janela (mouse) para coordenadas virtuais.
function Display.toVirtual(x, y)
    return (x - Display.ox) / Display.scale, (y - Display.oy) / Display.scale
end

return Display
