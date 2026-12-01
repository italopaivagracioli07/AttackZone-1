--- Componentes de interface reutilizáveis (menus, painéis, barras, retratos, títulos).
local Config = require("src.core.config")
local Assets = require("src.core.assets")
local Input = require("src.core.input")
local Audio = require("src.core.audio")
local util = require("src.core.util")

local Widgets = {}

local GOLD = { 1.0, 0.78, 0.25 }
Widgets.GOLD = GOLD

-- ---------------------------------------------------------------------------
-- Texto
-- ---------------------------------------------------------------------------

--- Texto centralizado com sombra.
function Widgets.text(str, x, y, limit, font, color, align, alpha)
    love.graphics.setFont(font)
    love.graphics.setColor(0, 0, 0, 0.7 * (alpha or 1))
    love.graphics.printf(str, x + 2, y + 2, limit, align or "center")
    love.graphics.setColor(color[1], color[2], color[3], alpha or 1)
    love.graphics.printf(str, x, y, limit, align or "center")
end

--- Título de tela no estilo do jogo (pulsação + brilho vermelho).
function Widgets.title(str, y, font, time)
    local pulse = math.sin(time * 2.5) * 3
    local glow = 0.5 + math.sin(time * 3) * 0.2
    love.graphics.setFont(font)
    local W = Config.width
    love.graphics.setColor(0, 0, 0, 0.8)
    love.graphics.printf(str, 0, y + pulse + 5, W, "center")
    love.graphics.setColor(1, 0.05, 0.01, glow)
    love.graphics.printf(str, 0, y + pulse - 3, W, "center")
    love.graphics.setColor(1, 0.75, 0.25, 1)
    love.graphics.printf(str, 0, y + pulse, W, "center")
end

-- ---------------------------------------------------------------------------
-- Formas
-- ---------------------------------------------------------------------------

function Widgets.panel(x, y, w, h, alpha, border)
    love.graphics.setColor(0.03, 0.004, 0.012, alpha or 0.85)
    love.graphics.rectangle("fill", x, y, w, h, 12, 12)
    local b = border or { 0.7, 0.12, 0.05 }
    love.graphics.setColor(b[1], b[2], b[3], 0.9)
    love.graphics.setLineWidth(2)
    love.graphics.rectangle("line", x, y, w, h, 12, 12)
end

--- Barra horizontal simples (ratio 0..1).
function Widgets.bar(x, y, w, h, ratio, color)
    love.graphics.setColor(0.08, 0.02, 0.03, 0.95)
    love.graphics.rectangle("fill", x, y, w, h, 4, 4)
    love.graphics.setColor(color[1], color[2], color[3], 1)
    love.graphics.rectangle("fill", x, y, math.max(0, w * util.clamp(ratio, 0, 1)), h, 4, 4)
    love.graphics.setColor(1, 1, 1, 0.25)
    love.graphics.setLineWidth(1)
    love.graphics.rectangle("line", x, y, w, h, 4, 4)
end

--- Retrato (rosto recortado do sprite) num quadrado `size`.
function Widgets.portrait(def, x, y, size, flip, dim)
    local img, quad = Assets.images[def.id], Assets.quads[def.id]
    love.graphics.setColor(0.05, 0.01, 0.02, 1)
    love.graphics.rectangle("fill", x, y, size, size)
    if img and quad then
        local _, _, qw, qh = quad:getViewport()
        local sx, sy = size / qw, size / qh
        local v = dim and 0.45 or 1
        love.graphics.setColor(v, v, v, 1)
        love.graphics.draw(img, quad, flip and (x + size) or x, y, 0, flip and -sx or sx, sy)
    else
        love.graphics.setColor(def.color[1], def.color[2], def.color[3], 1)
        love.graphics.circle("fill", x + size / 2, y + size / 2, size * 0.3)
    end
end

local function triangle(cx, cy, size, dir)
    love.graphics.polygon("fill", cx + dir * size, cy, cx - dir * size, cy - size, cx - dir * size, cy + size)
end
Widgets.triangle = triangle

-- ---------------------------------------------------------------------------
-- Menu vertical (teclado + mouse)
-- ---------------------------------------------------------------------------

local Menu = {}
Menu.__index = Menu

--- items: { { label = string | function, action = fn, left = fn, right = fn } }
--- Itens com left/right são "ajustáveis" (mostram setas quando selecionados).
function Widgets.menu(opts)
    local m = setmetatable({
        x = opts.x, y = opts.y, w = opts.w or 340, h = opts.h or 52, gap = opts.gap or 12,
        items = opts.items, index = opts.index or 1, fontName = opts.font or "h2", anim = {},
    }, Menu)
    for i = 1, #m.items do m.anim[i] = (i == m.index) and 1 or 0 end
    return m
end

function Menu:rect(i)
    return self.x - self.w / 2, self.y + (i - 1) * (self.h + self.gap), self.w, self.h
end

function Menu:label(i)
    local l = self.items[i].label
    if type(l) == "function" then return l() end
    return l
end

function Menu:setIndex(i)
    if i ~= self.index then
        self.index = i
        Audio.play("blip", 0.6)
    end
end

function Menu:move(dir)
    local n = #self.items
    self:setIndex(((self.index - 1 + dir) % n) + 1)
end

function Menu:activate(i)
    local it = self.items[i]
    if it.action then
        Audio.play("confirm", 0.7)
        it.action(it)
    elseif it.right then
        Audio.play("blip", 0.6)
        it.right(it)
    end
end

function Menu:update(dt)
    for i = 1, #self.items do
        self.anim[i] = util.approach(self.anim[i] or 0, i == self.index and 1 or 0, dt * 9)
    end
end

--- Retorna true se a tecla foi consumida.
function Menu:keypressed(key)
    local nav = Input.nav(key)
    local it = self.items[self.index]
    if nav == "up" then self:move(-1); return true
    elseif nav == "down" then self:move(1); return true
    elseif nav == "left" and it.left then Audio.play("blip", 0.6); it.left(it); return true
    elseif nav == "right" and it.right then Audio.play("blip", 0.6); it.right(it); return true
    elseif nav == "confirm" then self:activate(self.index); return true
    end
    return false
end

function Menu:mousemoved(mx, my)
    for i = 1, #self.items do
        if util.pointInRect(mx, my, self:rect(i)) then self:setIndex(i) end
    end
end

function Menu:mousepressed(mx, my, button)
    if button ~= 1 then return false end
    for i = 1, #self.items do
        if util.pointInRect(mx, my, self:rect(i)) then
            self.index = i
            self:activate(i)
            return true
        end
    end
    return false
end

function Menu:draw()
    love.graphics.setFont(Assets.fonts[self.fontName])
    local font = Assets.fonts[self.fontName]
    for i, it in ipairs(self.items) do
        local x, y, w, h = self:rect(i)
        local a = util.easeOutCubic(self.anim[i] or 0)
        local grow = a * 12
        x, y, w, h = x - grow / 2, y - a * 2, w + grow, h + a * 4

        love.graphics.setColor(0, 0, 0, 0.55)
        love.graphics.rectangle("fill", x + 4, y + 6, w, h, 10, 10)

        love.graphics.setColor(util.lerp(0.26, 0.86, a), util.lerp(0.02, 0.15, a), util.lerp(0.04, 0.03, a), 0.95)
        love.graphics.rectangle("fill", x, y, w, h, 10, 10)

        love.graphics.setColor(util.lerp(0.65, 1.0, a), util.lerp(0.12, 0.78, a), util.lerp(0.05, 0.25, a), 1)
        love.graphics.setLineWidth(2)
        love.graphics.rectangle("line", x, y, w, h, 10, 10)

        local tx = y + (h - font:getHeight()) / 2
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.printf(self:label(i), x, tx, w, "center")

        if a > 0.5 and (it.left or it.right) then
            love.graphics.setColor(1, 0.85, 0.3, a)
            if it.left then triangle(x + 20, y + h / 2, 7, -1) end
            if it.right then triangle(x + w - 20, y + h / 2, 7, 1) end
        end
    end
end

return Widgets
