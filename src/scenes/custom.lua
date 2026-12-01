--- Customização da cor de destaque de cada lutador (aura, barra de vida e golpes).
local Config = require("src.core.config")
local Assets = require("src.core.assets")
local Scenes = require("src.core.scenes")
local Settings = require("src.core.settings")
local Audio = require("src.core.audio")
local Input = require("src.core.input")
local Stage = require("src.game.stage")
local Roster = require("src.data.roster")
local FighterView = require("src.game.fighter_view")
local Widgets = require("src.ui.widgets")
local util = require("src.core.util")

local Custom = {}
local last = 1

local SW, GAP = 90, 16
local GRID_X, GRID_Y, COLS = 700, 230, 4

local function swatchRect(i)
    local col, row = (i - 1) % COLS, math.floor((i - 1) / COLS)
    return GRID_X + col * (SW + GAP), GRID_Y + row * (SW + GAP), SW, SW
end

local ARROWS = { left = { 120, 330, 50, 70 }, right = { 490, 330, 50, 70 } }

function Custom:enter()
    Stage.setTheme("arena")
    self.time = 0
    self.index = last
    self.swatch = 1
    self.menu = Widgets.menu({
        x = GRID_X + (COLS * (SW + GAP) - GAP) / 2, y = 470, w = 340, h = 46, gap = 10, font = "body",
        items = {
            { label = "RESTAURAR COR ORIGINAL", action = function() self:restore() end },
            { label = "VOLTAR", action = function() Scenes.switch("menu") end },
        },
    })
end

function Custom:leave() last = self.index end

function Custom:def() return Roster.list[self.index] end

function Custom:applyColor(i)
    local c = Config.palette[i]
    Settings.data.colors[self:def().id] = { c[1], c[2], c[3] }
    Settings.save()
    Audio.play("confirm", 0.6)
end

function Custom:restore()
    Settings.data.colors[self:def().id] = nil
    Settings.save()
end

function Custom:changeFighter(dir)
    self.index = (self.index - 1 + dir) % #Roster.list + 1
    Audio.play("blip", 0.6)
end

function Custom:update(dt)
    self.time = self.time + dt
    Stage.update(dt)
    self.menu:update(dt)
end

function Custom:draw()
    Stage.draw(0.7)
    Widgets.title("CUSTOMIZAR LUTADOR", 30, Assets.fonts.title, self.time)

    local def = self:def()
    local colors = Roster.colors(def)
    FighterView.drawPreview(def, colors, 330, 520, 1, self.time, {})
    Widgets.text(def.name, 130, 545, 400, Assets.fonts.h1, colors.secondary)
    Widgets.text(def.title, 130, 592, 400, Assets.fonts.small, { 1, 1, 1 })

    love.graphics.setColor(1, 0.8, 0.3, 1)
    for name, r in pairs(ARROWS) do
        Widgets.triangle(r[1] + r[3] / 2, r[2] + r[4] / 2, 22, name == "left" and -1 or 1)
    end

    Widgets.text("COR DE DESTAQUE", GRID_X, 180, COLS * (SW + GAP) - GAP, Assets.fonts.body, { 1, 1, 1 })
    local current = Settings.data.colors[def.id]
    for i, col in ipairs(Config.palette) do
        local x, y, w, h = swatchRect(i)
        love.graphics.setColor(col[1], col[2], col[3], 1)
        love.graphics.rectangle("fill", x, y, w, h, 10, 10)
        local selected = current and math.abs(current[1] - col[1]) < 0.01 and math.abs(current[2] - col[2]) < 0.01
            and math.abs(current[3] - col[3]) < 0.01
        love.graphics.setColor(1, 1, 1, selected and 1 or 0.4)
        love.graphics.setLineWidth(selected and 5 or 2)
        love.graphics.rectangle("line", x, y, w, h, 10, 10)
        if i == self.swatch then
            love.graphics.setColor(1, 0.85, 0.3, 1)
            Widgets.triangle(x + w / 2, y + h + 10, 7, 1)
        end
    end
    Widgets.text("Altera a aura, a barra de vida e os golpes especiais.", GRID_X, 420,
        COLS * (SW + GAP) - GAP, Assets.fonts.small, { 1, 1, 1 }, "center", 0.65)

    self.menu:draw()
    Widgets.text("ESQ/DIR troca de lutador  |  CIMA/BAIXO escolhe cor  |  ENTER aplica  |  ESC volta", 0,
        Config.height - 34, Config.width, Assets.fonts.small, { 1, 1, 1 }, "center", 0.7)
end

function Custom:keypressed(key)
    local nav = Input.nav(key)
    if nav == "back" then Scenes.switch("menu"); return end
    if nav == "left" then self:changeFighter(-1)
    elseif nav == "right" then self:changeFighter(1)
    elseif nav == "up" then self.swatch = (self.swatch - 2) % #Config.palette + 1; self:applyColor(self.swatch)
    elseif nav == "down" then self.swatch = self.swatch % #Config.palette + 1; self:applyColor(self.swatch)
    elseif nav == "confirm" then self:applyColor(self.swatch)
    end
    -- o menu de botões responde só ao mouse; teclas 1..8 aplicam cores direto
    local n = tonumber(key)
    if n and n >= 1 and n <= #Config.palette then self.swatch = n; self:applyColor(n) end
end

function Custom:mousemoved(x, y) self.menu:mousemoved(x, y) end

function Custom:mousepressed(x, y, b)
    if b ~= 1 then return end
    if self.menu:mousepressed(x, y, b) then return end
    for i = 1, #Config.palette do
        if util.pointInRect(x, y, swatchRect(i)) then
            self.swatch = i
            self:applyColor(i)
            return
        end
    end
    for name, r in pairs(ARROWS) do
        if util.pointInRect(x, y, r[1], r[2], r[3], r[4]) then self:changeFighter(name == "left" and -1 or 1) end
    end
end

return Custom
