--- Seletor de mapas: o cenário em foco aparece em tela cheia ao fundo.
local Config = require("src.core.config")
local Assets = require("src.core.assets")
local Scenes = require("src.core.scenes")
local Settings = require("src.core.settings")
local Audio = require("src.core.audio")
local Input = require("src.core.input")
local Stage = require("src.game.stage")
local Stages = require("src.data.stages")
local Widgets = require("src.ui.widgets")
local util = require("src.core.util")

local StageSelect = {}

local CARD_W, CARD_H, GAP = 240, 135, 28
local CARD_Y = 470

--- Itens do seletor: todos os mapas + "aleatório".
local function entries()
    local list = {}
    for _, st in ipairs(Stages.list) do list[#list + 1] = st end
    list[#list + 1] = { id = Stages.RANDOM, name = "ALEATÓRIO", description = "Um cenário sorteado a cada luta." }
    return list
end

local function cardRect(i, n)
    local total = n * CARD_W + (n - 1) * GAP
    return Config.width / 2 - total / 2 + (i - 1) * (CARD_W + GAP), CARD_Y, CARD_W, CARD_H
end

function StageSelect:enter(params)
    self.params = params
    self.list = entries()
    self.index = 1
    for i, e in ipairs(self.list) do
        if e.id == Settings.data.stage then self.index = i end
    end
    self.time = 0
    self.shuffleT = 0
    self:preview()
end

--- Mostra ao fundo o cenário sob o cursor (para "aleatório", alterna entre os mapas).
function StageSelect:preview()
    local e = self.list[self.index]
    if e.id == Stages.RANDOM then
        self.randomIdx = (self.randomIdx or 0) % #Stages.list + 1
        Stage.setTheme(Stages.list[self.randomIdx].id)
    else
        Stage.setTheme(e.id)
    end
end

function StageSelect:setIndex(i)
    if i ~= self.index then
        self.index = i
        Audio.play("blip", 0.6)
        self:preview()
    end
end

function StageSelect:confirm()
    local e = self.list[self.index]
    Settings.data.stage = e.id
    Settings.save()
    Audio.play("confirm")
    local p = self.params
    Scenes.switch("fight", { mode = p.mode, p1 = p.p1, p2 = p.p2, stage = e.id })
end

function StageSelect:back()
    local p = self.params
    Scenes.switch("select", { mode = p.mode, p1 = p.p1, p2 = p.p2 })
end

function StageSelect:update(dt)
    self.time = self.time + dt
    Stage.update(dt)
    -- no modo aleatório, o fundo passa pelos mapas a cada 2,5 s
    if self.list[self.index].id == Stages.RANDOM then
        self.shuffleT = self.shuffleT + dt
        if self.shuffleT > 2.5 then
            self.shuffleT = 0
            self:preview()
        end
    end
end

function StageSelect:keypressed(key)
    local nav = Input.nav(key)
    local n = #self.list
    if nav == "left" then self:setIndex((self.index - 2) % n + 1)
    elseif nav == "right" then self:setIndex(self.index % n + 1)
    elseif nav == "confirm" then self:confirm()
    elseif nav == "back" then self:back()
    end
end

function StageSelect:mousemoved(x, y)
    for i = 1, #self.list do
        if util.pointInRect(x, y, cardRect(i, #self.list)) then self:setIndex(i) end
    end
end

function StageSelect:mousepressed(x, y, b)
    if b ~= 1 then return end
    for i = 1, #self.list do
        if util.pointInRect(x, y, cardRect(i, #self.list)) then
            self.index = i
            self:confirm()
            return
        end
    end
end

function StageSelect:draw()
    local W, H = Config.width, Config.height
    Stage.draw(0.9, W / 2 + math.sin(self.time * 0.4) * 160)

    -- faixa escura sob as cartas e título
    love.graphics.setColor(0, 0, 0, 0.55)
    love.graphics.rectangle("fill", 0, CARD_Y - 30, W, H - CARD_Y + 30)
    Widgets.title("ESCOLHA O CENÁRIO", 22, Assets.fonts.title, self.time)

    local e = self.list[self.index]
    local real = (e.id == Stages.RANDOM) and "?" or e.name
    Widgets.text(real, 0, 240, W, Assets.fonts.title, { 1, 1, 1 }, "center", 0.95)
    Widgets.text(e.description, 0, 322, W, Assets.fonts.body, { 1, 0.85, 0.5 }, "center")

    local n = #self.list
    for i, it in ipairs(self.list) do
        local x, y, w, h = cardRect(i, n)
        local sel = (i == self.index)
        if it.id == Stages.RANDOM then
            love.graphics.setColor(0.08, 0.02, 0.06, 1)
            love.graphics.rectangle("fill", x, y, w, h)
            Widgets.text("?", x, y + 6, w, Assets.fonts.huge, { 1, 1, 1 }, "center", 0.5)
        else
            Stage.drawThumbnail(it.id, x, y, w, h)
        end
        if not sel then
            love.graphics.setColor(0, 0, 0, 0.45)
            love.graphics.rectangle("fill", x, y, w, h)
        end
        local border = sel and Widgets.GOLD or { 0.5, 0.1, 0.05 }
        love.graphics.setColor(border[1], border[2], border[3], 1)
        love.graphics.setLineWidth(sel and 5 or 2)
        love.graphics.rectangle("line", x, y, w, h)
        Widgets.text(it.name, x - 10, y + h + 8, w + 20, Assets.fonts.small, sel and Widgets.GOLD or { 1, 1, 1 }, "center")
    end

    Widgets.text("ESQUERDA/DIREITA ESCOLHER  |  ENTER CONFIRMAR  |  ESC VOLTAR", 0, H - 34, W,
        Assets.fonts.small, { 1, 1, 1 }, "center", 0.7)
end

return StageSelect
