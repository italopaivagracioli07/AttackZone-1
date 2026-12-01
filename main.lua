-- ============================================================
--                       ATTACK ZONE
--                 Fighting game em LÖVE 11.x
-- ============================================================
-- Estrutura:
--   src/core   utilitários, configuração, entrada, áudio, cenas
--   src/data   dados (elenco de personagens)
--   src/game   lógica e renderização da luta
--   src/ui     componentes de interface e HUD
--   src/scenes menu, seleção, luta, opções, customização

local Settings = require("src.core.settings")
local Display = require("src.core.display")
local Input = require("src.core.input")
local Audio = require("src.core.audio")
local Assets = require("src.core.assets")
local Scenes = require("src.core.scenes")
local Roster = require("src.data.roster")
local Stages = require("src.data.stages")
local Stage = require("src.game.stage")

function love.load()
    love.graphics.setDefaultFilter("linear", "linear")
    math.randomseed(os.time())
    math.random(); math.random(); math.random()

    Settings.load()
    if Settings.data.fullscreen then love.window.setFullscreen(true, "desktop") end
    Display.resize(love.graphics.getDimensions())

    Assets.load(Roster)
    Assets.loadStages(Stages)
    Audio.init()
    Stage.init()

    Scenes.register("menu", require("src.scenes.menu"))
    Scenes.register("select", require("src.scenes.select"))
    Scenes.register("stageselect", require("src.scenes.stage_select"))
    Scenes.register("fight", require("src.scenes.fight"))
    Scenes.register("options", require("src.scenes.options"))
    Scenes.register("custom", require("src.scenes.custom"))
    Scenes.switch("menu")
end

function love.resize(w, h)
    Display.resize(w, h)
end

function love.update(dt)
    dt = math.min(dt, 1 / 30) -- evita saltos de física após travadas
    Input.update(dt)
    Scenes.update(dt)
end

function love.draw() -- renderiza a cena atual
    Display.begin()
    Scenes.draw()
    if Settings.data.showFps then
        love.graphics.setFont(Assets.fonts.small)
        love.graphics.setColor(0.4, 1, 0.4, 1)
        love.graphics.print("FPS: " .. love.timer.getFPS(), Display.w - 90, 8)
    end
    Display.finish()
end

function love.keypressed(key) -- atalho para fullscreen e delega o restante para a cena atual
    if key == "f11" then
        Settings.data.fullscreen = not Settings.data.fullscreen
        Display.setFullscreen(Settings.data.fullscreen)
        Settings.save()
        return
    end
    Input.keypressed(key)
    Scenes.keypressed(key)
end

function love.mousepressed(x, y, button) -- delega o clique para a cena atual
    local vx, vy = Display.toVirtual(x, y)
    Scenes.mousepressed(vx, vy, button)
end

function love.mousemoved(x, y) -- delega o movimento do mouse para a cena atual
    local vx, vy = Display.toVirtual(x, y)
    Scenes.mousemoved(vx, vy)
end

function love.focus(hasFocus) -- delega o foco da janela para a cena atual
    Scenes.focus(hasFocus)
end
