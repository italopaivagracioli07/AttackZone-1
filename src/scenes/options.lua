--- Tela de opções (salvas automaticamente).
local Config = require("src.core.config")
local Assets = require("src.core.assets")
local Scenes = require("src.core.scenes")
local Settings = require("src.core.settings")
local Display = require("src.core.display")
local Audio = require("src.core.audio")
local Stage = require("src.game.stage")
local Widgets = require("src.ui.widgets")
local util = require("src.core.util")

local Options = {}

local function onOff(v) return v and "LIGADO" or "DESLIGADO" end

--- Avança/retrocede dentro de uma lista de valores.
local function cycle(list, value, dir)
    local idx = 1
    for i, v in ipairs(list) do if v == value then idx = i end end
    return list[(idx - 1 + dir) % #list + 1]
end

local function toggle(key, after)
    return function()
        Settings.data[key] = not Settings.data[key]
        if after then after(Settings.data[key]) end
        Settings.save()
    end
end

local function stepper(key, list, dir)
    return function()
        Settings.data[key] = cycle(list, Settings.data[key], dir)
        Settings.save()
    end
end

function Options:enter()
    Stage.setTheme("arena")
    self.time = 0
    local d = Settings.data
    local fullscreen = toggle("fullscreen", function(v) Display.setFullscreen(v) end)
    local rounds = { 1, 2, 3 }
    local diffs = { 1, 2, 3 }

    self.menu = Widgets.menu({
        x = Config.width / 2, y = 150, w = 560, h = 48, gap = 10, font = "body",
        items = {
            { label = function() return "TELA CHEIA: " .. onOff(d.fullscreen) end, action = fullscreen, left = fullscreen, right = fullscreen },
            { label = function() return "TREMOR DE TELA: " .. onOff(d.screenShake) end,
                action = toggle("screenShake"), left = toggle("screenShake"), right = toggle("screenShake") },
            { label = function() return "VOLUME DOS EFEITOS: " .. math.floor(d.volume * 100 + 0.5) .. "%" end,
                left = function()
                    d.volume = util.clamp(d.volume - 0.1, 0, 1); Settings.save(); Audio.play("punch")
                end,
                right = function()
                    d.volume = util.clamp(d.volume + 0.1, 0, 1); Settings.save(); Audio.play("punch")
                end },
            { label = function() return "DIFICULDADE DA CPU: " .. Config.difficultyNames[d.difficulty] end,
                left = stepper("difficulty", diffs, -1), right = stepper("difficulty", diffs, 1) },
            { label = function() return "VITÓRIAS PARA GANHAR: " .. d.roundsToWin end,
                left = stepper("roundsToWin", rounds, -1), right = stepper("roundsToWin", rounds, 1) },
            { label = function()
                return "TEMPO DO ROUND: " .. (d.roundTime == 0 and "SEM LIMITE" or (d.roundTime .. "s"))
            end,
                left = stepper("roundTime", Config.roundTimes, -1), right = stepper("roundTime", Config.roundTimes, 1) },
            { label = function() return "MOSTRAR FPS: " .. onOff(d.showFps) end,
                action = toggle("showFps"), left = toggle("showFps"), right = toggle("showFps") },
            { label = "VOLTAR", action = function() Scenes.switch("menu") end },
        },
    })
end

function Options:update(dt)
    self.time = self.time + dt
    Stage.update(dt)
    self.menu:update(dt)
end

function Options:draw()
    Stage.draw(0.7)
    Widgets.title("OPÇÕES", 40, Assets.fonts.title, self.time)
    self.menu:draw()
    Widgets.text("ESQUERDA/DIREITA ajusta  |  ENTER alterna  |  ESC volta", 0, Config.height - 40,
        Config.width, Assets.fonts.small, { 1, 1, 1 }, "center", 0.7)
end

function Options:keypressed(key)
    if key == "escape" then Scenes.switch("menu"); return end
    self.menu:keypressed(key)
end

function Options:mousemoved(x, y) self.menu:mousemoved(x, y) end
function Options:mousepressed(x, y, b) self.menu:mousepressed(x, y, b) end

return Options
