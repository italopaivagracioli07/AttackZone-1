--- Seleção de lutadores (jogador 1, depois adversário/jogador 2).
local Config = require("src.core.config")
local Assets = require("src.core.assets")
local Scenes = require("src.core.scenes")
local Audio = require("src.core.audio")
local Input = require("src.core.input")
local Stage = require("src.game.stage")
local Roster = require("src.data.roster")
local FighterView = require("src.game.fighter_view")
local Widgets = require("src.ui.widgets")
local util = require("src.core.util")

local Select = {}
local last = { p1 = 1, p2 = 2 }

local TITLES = {
    cpu = { p1 = "ESCOLHA SEU LUTADOR", p2 = "ESCOLHA O ADVERSÁRIO (CPU)" },
    versus = { p1 = "JOGADOR 1: ESCOLHA", p2 = "JOGADOR 2: ESCOLHA" },
    training = { p1 = "ESCOLHA SEU LUTADOR", p2 = "ESCOLHA O ALVO DE TREINO" },
}

local function layout()
    local n = #Roster.list
    local cols = n <= 4 and 2 or 3
    local size = cols == 2 and 148 or 118
    local gap = 14
    local totalW = cols * size + (cols - 1) * gap
    return cols, size, gap, Config.width / 2 - totalW / 2, 140
end

local function cardRect(i)
    local cols, size, gap, x0, y0 = layout()
    local col, row = (i - 1) % cols, math.floor((i - 1) / cols)
    return x0 + col * (size + gap), y0 + row * (size + gap), size, size
end

function Select:enter(params)
    Stage.setTheme("arena")
    self.mode = params.mode or "cpu"
    self.phase = "p1"
    self.index = last.p1
    self.p1Pick = nil
    self.time, self.pop = 0, 0
    -- voltando do seletor de mapas: retoma na escolha do adversário
    if params.p1 and Roster.byId[params.p1] and Roster.byId[params.p2] then
        self.p1Pick = Roster.byId[params.p1].index
        self.phase = "p2"
        self.index = Roster.byId[params.p2].index
    end
end

function Select:setIndex(i)
    if i ~= self.index then
        self.index = i
        self.pop = 0
        Audio.play("blip", 0.6)
    end
end

function Select:update(dt)
    self.time = self.time + dt
    self.pop = math.min(1, self.pop + dt * 5)
    Stage.update(dt)
end

function Select:confirm()
    Audio.play("confirm")
    if self.phase == "p1" then
        self.p1Pick = self.index
        last.p1 = self.index
        self.phase = "p2"
        self.index = last.p2 ~= self.index and last.p2 or (self.index % #Roster.list) + 1
        self.pop = 0
    else
        last.p2 = self.index
        Scenes.switch("stageselect", {
            mode = self.mode, p1 = Roster.list[self.p1Pick].id, p2 = Roster.list[self.index].id,
        })
    end
end

function Select:back()
    if self.phase == "p2" then
        self.phase = "p1"
        self.index = self.p1Pick
        self.pop = 0
    else
        Scenes.switch("menu")
    end
end

function Select:keypressed(key)
    local nav = Input.nav(key)
    local n = #Roster.list
    local cols = layout()
    local i = self.index
    if nav == "left" then self:setIndex((i - 2) % n + 1)
    elseif nav == "right" then self:setIndex(i % n + 1)
    elseif nav == "up" then
        local j = i - cols
        if j < 1 then
            j = i + cols * (math.ceil(n / cols) - 1)
            while j > n do j = j - cols end
        end
        self:setIndex(j)
    elseif nav == "down" then
        local j = i + cols
        if j > n then j = (i - 1) % cols + 1 end
        self:setIndex(j)
    elseif nav == "confirm" then self:confirm()
    elseif nav == "back" then self:back()
    end
end

function Select:mousemoved(x, y)
    for i = 1, #Roster.list do
        if util.pointInRect(x, y, cardRect(i)) then self:setIndex(i) end
    end
end

function Select:mousepressed(x, y, b)
    if b ~= 1 then return end
    for i = 1, #Roster.list do
        if util.pointInRect(x, y, cardRect(i)) then
            self.index = i
            self:confirm()
            return
        end
    end
end

local function drawSide(def, cx, facing, time, alpha, label, labelColor)
    local colors = Roster.colors(def)
    FighterView.drawPreview(def, colors, cx, 470, facing, time, { alpha = alpha })
    Widgets.text(def.name, cx - 230, 488, 460, Assets.fonts.h1, colors.secondary)
    Widgets.text(def.title, cx - 230, 536, 460, Assets.fonts.small, { 1, 1, 1 })
    love.graphics.setFont(Assets.fonts.small)
    love.graphics.setColor(1, 1, 1, 0.65)
    love.graphics.printf(def.description, cx - 200, 562, 400, "center")
    Widgets.text(label, cx - 100, 118, 200, Assets.fonts.body, labelColor)
end

function Select:draw()
    Stage.draw(0.8)
    local W = Config.width
    local titles = TITLES[self.mode] or TITLES.cpu
    Widgets.title(titles[self.phase], 22, Assets.fonts.title, self.time)

    local hovered = Roster.list[self.index]
    local a = 0.35 + 0.65 * util.easeOutCubic(self.pop)

    local p1def = self.phase == "p1" and hovered or Roster.list[self.p1Pick]
    drawSide(p1def, 250, 1, self.time, self.phase == "p1" and a or 1, "JOGADOR 1", { 1, 0.82, 0.25 })

    local rightLabel = self.mode == "versus" and "JOGADOR 2" or (self.mode == "training" and "ALVO" or "CPU")
    local rightColor = self.mode == "versus" and { 0.4, 0.85, 1 } or { 1, 0.42, 0.32 }
    if self.phase == "p2" then
        drawSide(hovered, W - 250, -1, self.time, a, rightLabel, rightColor)
    else
        Widgets.text("?", W - 400, 230, 300, Assets.fonts.huge, { 1, 1, 1 }, "center", 0.18)
        Widgets.text(rightLabel, W - 350, 118, 200, Assets.fonts.body, rightColor)
    end

    -- Cartas
    for i, def in ipairs(Roster.list) do
        local x, y, w, h = cardRect(i)
        local sel = (i == self.index)
        local dim = not sel and not (self.p1Pick == i)
        Widgets.portrait(def, x, y, w, false, dim)
        local border = sel and Widgets.GOLD or { 0.5, 0.1, 0.05 }
        love.graphics.setColor(border[1], border[2], border[3], 1)
        love.graphics.setLineWidth(sel and 5 or 2)
        love.graphics.rectangle("line", x, y, w, h)
        love.graphics.setColor(0, 0, 0, 0.7)
        love.graphics.rectangle("fill", x, y + h - 26, w, 26)
        Widgets.text(def.name, x, y + h - 25, w, Assets.fonts.small, { 1, 1, 1 })
        if self.p1Pick == i then
            love.graphics.setColor(1, 0.82, 0.25, 1)
            love.graphics.rectangle("fill", x, y, 34, 20)
            love.graphics.setColor(0, 0, 0, 1)
            love.graphics.setFont(Assets.fonts.tiny)
            love.graphics.printf("P1", x, y + 2, 34, "center")
        end
    end

    -- Status do lutador sob o cursor
    local px, py, pw, ph = W / 2 - 190, 478, 380, 168
    Widgets.panel(px, py, pw, ph, 0.88)
    local st, mx = hovered.stats, Roster.maxStats
    local rows = {
        { "VIDA", st.maxHp / mx.maxHp }, { "FORÇA", st.power / mx.power }, { "VELOCIDADE", st.runSpeed / mx.runSpeed },
    }
    love.graphics.setFont(Assets.fonts.small)
    for i, r in ipairs(rows) do
        local yy = py + 16 + (i - 1) * 30
        love.graphics.setColor(1, 1, 1, 0.9)
        love.graphics.print(r[1], px + 16, yy)
        Widgets.bar(px + 130, yy + 2, 230, 14, r[2], hovered.secondary)
    end
    love.graphics.setColor(1, 0.78, 0.25, 1)
    love.graphics.print("ESPECIAL", px + 16, py + 112)
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.print(hovered.special.name, px + 130, py + 112)
    love.graphics.setColor(1, 1, 1, 0.6)
    love.graphics.printf("Recarga " .. string.format("%.1f", hovered.special.cooldown) .. "s", px + 130, py + 136, 230, "left")

    love.graphics.setFont(Assets.fonts.small)
    love.graphics.setColor(1, 1, 1, 0.7)
    love.graphics.printf("SETAS/WASD ESCOLHER  |  ENTER CONFIRMAR  |  ESC VOLTAR", 0, Config.height - 34, W, "center")
end

return Select
