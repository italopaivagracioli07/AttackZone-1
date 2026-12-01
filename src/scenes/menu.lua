--- Menu principal.
local Config = require("src.core.config")
local Assets = require("src.core.assets")
local Scenes = require("src.core.scenes")
local Stage = require("src.game.stage")
local Roster = require("src.data.roster")
local FighterView = require("src.game.fighter_view")
local Widgets = require("src.ui.widgets")

local Menu = {}

function Menu:enter()
    Stage.setTheme("arena")
    self.time = 0
    -- dois lutadores aleatórios (diferentes) enfeitam as laterais
    local a = math.random(#Roster.list)
    local b = a
    while b == a and #Roster.list > 1 do b = math.random(#Roster.list) end
    self.left, self.right = Roster.list[a], Roster.list[b]

    local function go(mode)
        return function() Scenes.switch("select", { mode = mode }) end
    end
    self.menu = Widgets.menu({
        x = Config.width / 2, y = 262, w = 340, h = 52, gap = 11,
        items = {
            { label = "JOGAR VS CPU", action = go("cpu") },
            { label = "VERSUS 2 JOGADORES", action = go("versus") },
            { label = "TREINO", action = go("training") },
            { label = "OPÇÕES", action = function() Scenes.switch("options") end },
            { label = "CUSTOMIZAR", action = function() Scenes.switch("custom") end },
            { label = "SAIR", action = function() love.event.quit() end },
        },
    })
end

function Menu:update(dt)
    self.time = self.time + dt
    Stage.update(dt)
    self.menu:update(dt)
end

function Menu:draw()
    Stage.draw(1)
    local W = Config.width
    FighterView.drawPreview(self.left, Roster.colors(self.left), 200, 600, 1, self.time, { alpha = 0.95 })
    FighterView.drawPreview(self.right, Roster.colors(self.right), W - 200, 600, -1, self.time + 1.3, { alpha = 0.95 })

    Widgets.title("ATTACK ZONE", 62, Assets.fonts.title, self.time)
    love.graphics.setColor(1, 0.15, 0.02, 1)
    love.graphics.setLineWidth(3)
    local pulse = math.sin(self.time * 2.5) * 3
    love.graphics.line(W / 2 - 230, 160 + pulse, W / 2 + 230, 160 + pulse)
    Widgets.text("FIGHTING GAME", 0, 172, W, Assets.fonts.small, { 1, 0.7, 0.35 }, "center", 0.8)

    self.menu:draw()

    love.graphics.setFont(Assets.fonts.small)
    love.graphics.setColor(1, 1, 1, 0.5)
    love.graphics.print("ATTACK ZONE - ALPHA " .. Config.version, 15, Config.height - 26)
end

function Menu:keypressed(key)
    if key == "escape" then love.event.quit(); return end
    self.menu:keypressed(key)
end

function Menu:mousemoved(x, y) self.menu:mousemoved(x, y) end
function Menu:mousepressed(x, y, b) self.menu:mousepressed(x, y, b) end

return Menu
