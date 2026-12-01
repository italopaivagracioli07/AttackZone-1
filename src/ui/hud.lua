--- HUD da luta: barras de vida, retratos, cronômetro, rounds, combos e banners.
local Config = require("src.core.config")
local Assets = require("src.core.assets")
local Settings = require("src.core.settings")
local Widgets = require("src.ui.widgets")
local Input = require("src.core.input")
local util = require("src.core.util")

local HUD = {}

local W = Config.width
local BAR_W, BAR_H, SLANT = 440, 30, 14
local P1_X, P2_X = 140, W - 140 - BAR_W
local BAR_Y = 42

local function barPoly(x, y, w, h, ratio, right)
    local fw = math.max(0, w * ratio)
    local sl = math.min(SLANT, fw)
    if right then
        local x0 = x + w - fw
        return { x0 + sl, y, x + w, y, x + w, y + h, x0, y + h }
    end
    return { x, y, x + fw, y, x + fw - sl, y + h, x, y + h }
end

local function drawBar(f, x, right, time)
    local y = BAR_Y
    love.graphics.setColor(0.06, 0.01, 0.02, 0.92)
    love.graphics.polygon("fill", barPoly(x, y, BAR_W, BAR_H, 1, right))

    local lag = f.hpLag / f.maxHp
    local ratio = math.max(0, f.hp / f.maxHp)
    if lag > ratio then
        love.graphics.setColor(1, 0.92, 0.55, 0.9)
        love.graphics.polygon("fill", barPoly(x, y, BAR_W, BAR_H, lag, right))
    end

    local c = f.color
    if ratio < 0.25 then c = util.mixColor(c, { 1, 0.1, 0.1 }, 0.5 + 0.5 * math.sin(time * 10)) end
    love.graphics.setColor(c[1], c[2], c[3], 1)
    love.graphics.polygon("fill", barPoly(x, y, BAR_W, BAR_H, ratio, right))
    love.graphics.setColor(1, 1, 1, 0.18)
    love.graphics.polygon("fill", barPoly(x, y, BAR_W, BAR_H * 0.4, ratio, right))

    love.graphics.setColor(1, 0.78, 0.25, 1)
    love.graphics.setLineWidth(2)
    love.graphics.polygon("line", barPoly(x, y, BAR_W, BAR_H, 1, right))

    -- Nome
    love.graphics.setFont(Assets.fonts.body)
    local align = right and "right" or "left"
    Widgets.text(f.def.name, x, y - 31, BAR_W, Assets.fonts.body, { 1, 1, 1 }, align)

    -- Barra de especial (recarga)
    local cd = f.def.special.cooldown
    local ready = 1 - util.clamp(f.specialCd / cd, 0, 1)
    local sx, sw = right and (x + BAR_W - 170) or x, 170
    love.graphics.setColor(0.06, 0.01, 0.02, 0.9)
    love.graphics.rectangle("fill", sx, y + BAR_H + 8, sw, 7, 3, 3)
    local sc = f.secondary
    local pulse = ready >= 1 and (0.75 + 0.25 * math.sin(time * 8)) or 0.7
    love.graphics.setColor(sc[1], sc[2], sc[3], pulse)
    love.graphics.rectangle("fill", sx + (right and (sw - sw * ready) or 0), y + BAR_H + 8, sw * ready, 7, 3, 3)

    -- Pips de rounds vencidos
    local need = Settings.data.roundsToWin
    for i = 1, need do
        local px = right and (x + BAR_W - 12 - (i - 1) * 24) or (x + 12 + (i - 1) * 24)
        local py = y + BAR_H + 34
        love.graphics.setColor(0, 0, 0, 0.6)
        love.graphics.circle("fill", px, py, 9)
        if f.wins >= i then
            love.graphics.setColor(1, 0.8, 0.2, 1)
            love.graphics.circle("fill", px, py, 7)
        end
        love.graphics.setColor(1, 0.78, 0.25, 0.9)
        love.graphics.setLineWidth(2)
        love.graphics.circle("line", px, py, 9)
    end
end

local function drawPortrait(f, right)
    local size = 72
    local x = right and (W - 60 - size) or 60
    local y = 14
    Widgets.portrait(f.def, x, y, size, right)
    local c = f.color
    love.graphics.setColor(c[1], c[2], c[3], 1)
    love.graphics.setLineWidth(3)
    love.graphics.rectangle("line", x, y, size, size)
end

local function drawTimer(scene)
    local x, y, w, h = W / 2 - 52, 20, 104, 66
    Widgets.panel(x, y, w, h, 0.9, { 1, 0.78, 0.25 })
    local str, color = "", { 1, 0.85, 0.35 }
    if scene.roundTime > 0 then
        local t = math.ceil(scene.timer)
        str = tostring(t)
        if t <= 10 then color = { 1, 0.25, 0.15 } end
    end
    if scene.roundTime == 0 then
        -- a fonte padrão não tem o símbolo de infinito: desenha com duas elipses
        love.graphics.setColor(color[1], color[2], color[3], 1)
        love.graphics.setLineWidth(5)
        love.graphics.ellipse("line", W / 2 - 14, y + h / 2, 13, 10)
        love.graphics.ellipse("line", W / 2 + 14, y + h / 2, 13, 10)
    else
        Widgets.text(str, x, y + 10, w, Assets.fonts.h1, color)
    end
end

local function drawCombo(scene)
    for i = 1, 2 do
        local victim = scene.world.fighters[i]
        if victim.comboHits >= 2 then
            local right = (i == 1) -- vítima à esquerda => combo exibido à esquerda
            local s = 1 + victim.comboPop * 2.2
            local x = (i == 1) and 70 or (W - 70)
            local font = Assets.fonts.h1
            love.graphics.setFont(font)
            local str = victim.comboHits .. " HITS"
            local tw = font:getWidth(str)
            love.graphics.setColor(0, 0, 0, 0.8)
            love.graphics.print(str, x + 3, 180 + 3, 0, s, s, (i == 1) and 0 or tw, 20)
            love.graphics.setColor(1, 0.8, 0.25, 1)
            love.graphics.print(str, x, 180, 0, s, s, (i == 1) and 0 or tw, 20)
            love.graphics.setFont(Assets.fonts.small)
            love.graphics.setColor(1, 1, 1, 0.8)
            love.graphics.printf("COMBO", x - ((i == 1) and 0 or 160), 212, 160, (i == 1) and "left" or "right")
        end
    end
end

--- Banner central animado ("ROUND 1", "LUTE!", "K.O."...). t = tempo desde que apareceu.
function HUD.banner(text, sub, t, color)
    local k = util.clamp(t / 0.35, 0, 1)
    local s = 1 + (1 - util.easeOutBack(k)) * 1.2
    local alpha = util.clamp(k * 2, 0, 1)
    local font = Assets.fonts.huge
    love.graphics.setFont(font)
    local tw, th = font:getWidth(text), font:getHeight()
    local cx, cy = Config.width / 2, Config.height / 2 - 70
    love.graphics.setColor(0, 0, 0, 0.75 * alpha)
    love.graphics.print(text, cx + 5, cy + 5, 0, s, s, tw / 2, th / 2)
    love.graphics.setColor(color[1], color[2], color[3], alpha)
    love.graphics.print(text, cx, cy, 0, s, s, tw / 2, th / 2)
    if sub then
        Widgets.text(sub, 0, cy + th / 2 + 6, Config.width, Assets.fonts.h2, { 1, 1, 1 }, "center", alpha)
    end
end

function HUD.draw(scene)
    local f1, f2 = scene.world.fighters[1], scene.world.fighters[2]
    local time = scene.clock
    drawPortrait(f1, false)
    drawPortrait(f2, true)
    drawBar(f1, P1_X, false, time)
    drawBar(f2, P2_X, true, time)
    drawTimer(scene)
    drawCombo(scene)

    -- Ajuda de controles
    love.graphics.setFont(Assets.fonts.tiny)
    love.graphics.setColor(1, 1, 1, 0.55)
    local lines = Input.hints()
    for i, l in ipairs(lines) do
        love.graphics.printf(l, 0, Config.height - 18 * (#lines - i + 1) - 6, Config.width, "center")
    end
end

return HUD
