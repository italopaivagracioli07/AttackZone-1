--- Cena de luta: fluxo de rounds, pausa, fim de partida e treino.
local Config = require("src.core.config")
local Assets = require("src.core.assets")
local Scenes = require("src.core.scenes")
local Settings = require("src.core.settings")
local Audio = require("src.core.audio")
local Camera = require("src.core.camera")
local Input = require("src.core.input")
local Stage = require("src.game.stage")
local Stages = require("src.data.stages")
local Particles = require("src.game.particles")
local Fighter = require("src.game.fighter")
local World = require("src.game.world")
local Controllers = require("src.game.controllers")
local Roster = require("src.data.roster")
local HUD = require("src.ui.hud")
local Widgets = require("src.ui.widgets")
local util = require("src.core.util")

local Fight = {}
local T = Config.timing
local GOLD, RED = { 1, 0.8, 0.25 }, { 1, 0.2, 0.1 }

-- ---------------------------------------------------------------------------
-- Montagem da partida
-- ---------------------------------------------------------------------------

function Fight:enter(params)
    self.params = params
    self.mode = params.mode or "cpu"
    Input.setScheme(self.mode == "versus" and "versus" or "solo")

    -- o cenário define o chão (Config.stage.floorY): precisa ser aplicado antes de criar os lutadores
    local stageDef = Stages.resolve(params.stage or Settings.data.stage)
    Stage.setTheme(stageDef.id)
    self.stageName = stageDef.name

    local d1, d2 = Roster.byId[params.p1], Roster.byId[params.p2]
    local c1, c2 = Roster.colors(d1), Roster.colors(d2)
    if d1 == d2 then -- partida espelhada: o jogador 2 inverte as cores
        c2 = { color = c2.secondary, secondary = c2.color }
    end

    local ctrl2
    if self.mode == "versus" then ctrl2 = Controllers.player(2)
    elseif self.mode == "training" then ctrl2 = Controllers.dummy()
    else ctrl2 = Controllers.cpu(Settings.data.difficulty) end

    local f1 = Fighter.new(d1, 1, Controllers.player(1), c1)
    local f2 = Fighter.new(d2, 2, ctrl2, c2)
    f1.tag = "P1"
    f2.tag = (self.mode == "versus" and "P2") or (self.mode == "training" and "TREINO") or "CPU"

    self.world = World.new(f1, f2)
    self.roundTime = (self.mode == "training") and 0 or Settings.data.roundTime
    self.winsNeeded = Settings.data.roundsToWin
    self.round = 1
    self.clock = 0
    self.matchWinner = nil
    self:setPaused(false)
    self.endMenu = nil
    Particles.clear()
    Camera.reset()
    self:startRound()
end

function Fight:restartMatch()
    self:enter(self.params)
end

function Fight:startRound()
    self.world:resetPositions()
    self.world.controlsEnabled = false
    self.phase, self.phaseT = "intro", 0
    self.fightCalled = false
    self.timer = self.roundTime
    self.roundWinner, self.endReason = nil, nil
    Audio.play("bell")
end

-- ---------------------------------------------------------------------------
-- Fluxo dos rounds
-- ---------------------------------------------------------------------------

function Fight:endRound(reason)
    local f1, f2 = self.world.fighters[1], self.world.fighters[2]
    local winner
    if f1.hp <= 0 and f2.hp <= 0 then winner = nil
    elseif f2.hp <= 0 then winner = f1
    elseif f1.hp <= 0 then winner = f2
    else
        local r1, r2 = f1.hp / f1.maxHp, f2.hp / f2.maxHp
        if r1 > r2 then winner = f1 elseif r2 > r1 then winner = f2 end
    end
    self.roundWinner, self.endReason = winner, reason
    self.phase, self.phaseT = "ko", 0
    self.world.controlsEnabled = false
    if reason == "time" then Audio.play("bell") end
end

function Fight:finishKo()
    local f1, f2 = self.world.fighters[1], self.world.fighters[2]
    if self.mode ~= "training" then
        if self.roundWinner then
            self.roundWinner.wins = self.roundWinner.wins + 1
        else
            f1.wins, f2.wins = f1.wins + 1, f2.wins + 1
        end
    end
    if self.roundWinner then self.roundWinner:celebrate() end
    self.phase, self.phaseT = "roundEnd", 0
end

function Fight:nextRound()
    local f1, f2 = self.world.fighters[1], self.world.fighters[2]
    if self.mode ~= "training" and (f1.wins >= self.winsNeeded or f2.wins >= self.winsNeeded) then
        self.phase, self.phaseT = "matchEnd", 0
        if f1.wins > f2.wins then self.matchWinner = f1
        elseif f2.wins > f1.wins then self.matchWinner = f2
        else self.matchWinner = nil end
        self:buildEndMenu()
    else
        if self.mode ~= "training" then self.round = self.round + 1 end
        self:startRound()
    end
end

function Fight:buildEndMenu()
    local mode = self.mode
    self.endMenu = Widgets.menu({
        x = Config.width / 2, y = Config.height / 2 + 40, w = 380, h = 48, gap = 10, font = "body",
        items = {
            { label = "REVANCHE", action = function() self:restartMatch() end },
            { label = "TROCAR LUTADORES", action = function() Scenes.switch("select", { mode = mode }) end },
            { label = "MENU PRINCIPAL", action = function() Scenes.switch("menu") end },
        },
    })
end

function Fight:setPaused(flag)
    self.paused = flag
    if flag then
        local mode = self.mode
        self.pauseMenu = Widgets.menu({
            x = Config.width / 2, y = 250, w = 380, h = 50, gap = 10, font = "body",
            items = {
                { label = "CONTINUAR", action = function() self:setPaused(false) end },
                { label = "REINICIAR LUTA", action = function() self:restartMatch() end },
                { label = "SELEÇÃO DE PERSONAGEM", action = function() Scenes.switch("select", { mode = mode }) end },
                { label = "MENU PRINCIPAL", action = function() Scenes.switch("menu") end },
            },
        })
    end
end

-- ---------------------------------------------------------------------------
-- Atualização
-- ---------------------------------------------------------------------------

function Fight:update(dt)
    self.clock = self.clock + dt
    if self.paused then
        self.pauseMenu:update(dt)
        return
    end
    if self.phase == "matchEnd" then self.endMenu:update(dt) end

    Camera.update(dt)
    Stage.update(dt)

    local scale = 1
    if self.phase == "ko" and self.endReason == "ko" then
        local k = util.clamp(self.phaseT / T.koSlowmo, 0, 1)
        scale = util.lerp(T.koScale, 1, util.easeInOut(k))
    end
    local sdt = dt * scale
    Particles.update(sdt)
    self.world:update(sdt)
    self.phaseT = self.phaseT + dt

    local phase = self.phase
    if phase == "intro" then
        if not self.fightCalled and self.phaseT >= T.introRound then
            self.fightCalled = true
            Audio.play("fight")
        end
        if self.phaseT >= T.introRound + T.introFight then
            self.phase, self.phaseT = "fight", 0
            self.world.controlsEnabled = true
        end
    elseif phase == "fight" then
        local f1, f2 = self.world.fighters[1], self.world.fighters[2]
        if self.roundTime > 0 then self.timer = math.max(0, self.timer - dt) end
        if f1.hp <= 0 or f2.hp <= 0 then
            self:endRound("ko")
        elseif self.roundTime > 0 and self.timer <= 0 then
            self:endRound("time")
        end
    elseif phase == "ko" then
        local dur = (self.endReason == "ko") and T.koSlowmo or T.timeoverDelay
        if self.phaseT >= dur then self:finishKo() end
    elseif phase == "roundEnd" then
        if self.phaseT >= T.roundEnd then self:nextRound() end
    end
end

-- ---------------------------------------------------------------------------
-- Desenho
-- ---------------------------------------------------------------------------

local function overlay(alpha)
    love.graphics.setColor(0, 0, 0, alpha)
    love.graphics.rectangle("fill", -50, -50, Config.width + 100, Config.height + 100)
end

function Fight:drawBanners()
    local phase, t = self.phase, self.phaseT
    if phase == "intro" then
        if t < T.introRound then
            HUD.banner(self.mode == "training" and "TREINO" or ("ROUND " .. self.round),
                self.round == 1 and self.stageName or nil, t, GOLD)
        else
            HUD.banner("LUTE!", nil, t - T.introRound, RED)
        end
    elseif phase == "ko" then
        HUD.banner(self.endReason == "ko" and "K.O.!" or "TEMPO!", nil, t, RED)
    elseif phase == "roundEnd" then
        if self.roundWinner then
            HUD.banner(self.roundWinner.def.name, "VENCEU O ROUND", t, self.roundWinner.secondary)
        else
            HUD.banner("EMPATE", nil, t, GOLD)
        end
    end
end

function Fight:draw()
    local f1, f2 = self.world.fighters[1], self.world.fighters[2]
    Stage.draw(0.85, (f1.x + f2.x) / 2)
    Camera.push()
    self.world:draw()
    Particles.draw()
    Camera.pop()
    HUD.draw(self)
    self:drawBanners()

    if self.phase == "matchEnd" then
        overlay(0.7)
        local W = Config.width
        local w = self.matchWinner
        local title = w and (w.def.name .. " VENCEU!") or "EMPATE!"
        Widgets.title(title, 130, Assets.fonts.title, self.clock)
        if w then
            local perfect = w.hp >= w.maxHp
            Widgets.text(perfect and "PERFECT!" or ("VITÓRIA POR " .. w.wins .. " ROUND(S)"), 0, 225, W,
                Assets.fonts.h2, perfect and GOLD or { 1, 1, 1 })
        end
        self.endMenu:draw()
    elseif self.paused then
        overlay(0.65)
        Widgets.title("PAUSADO", 120, Assets.fonts.title, self.clock)
        self.pauseMenu:draw()
    end
end

-- ---------------------------------------------------------------------------
-- Entrada
-- ---------------------------------------------------------------------------

function Fight:keypressed(key)
    if self.paused then
        if key == "escape" or key == "p" then self:setPaused(false)
        else self.pauseMenu:keypressed(key) end
        return
    end
    if self.phase == "matchEnd" then
        self.endMenu:keypressed(key)
        return
    end
    if key == "escape" or key == "p" then self:setPaused(true)
    elseif key == "r" then self:restartMatch() end
end

function Fight:mousemoved(x, y)
    local m = self.paused and self.pauseMenu or (self.phase == "matchEnd" and self.endMenu)
    if m then m:mousemoved(x, y) end
end

function Fight:mousepressed(x, y, b)
    local m = self.paused and self.pauseMenu or (self.phase == "matchEnd" and self.endMenu)
    if m then m:mousepressed(x, y, b) end
end

--- Pausa automática ao perder o foco da janela.
function Fight:focus(hasFocus)
    if not hasFocus and not self.paused and self.phase ~= "matchEnd" then self:setPaused(true) end
end

return Fight
