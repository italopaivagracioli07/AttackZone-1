--- Gerenciador de cenas com transição em fade.
--- Cada cena é uma tabela com métodos opcionais:
---   enter(params), leave(), update(dt), draw(), keypressed(key),
---   mousepressed(x, y, button), mousemoved(x, y), focus(hasFocus)
local Config = require("src.core.config")

local Scenes = { registry = {}, current = nil, name = nil }

local FADE_OUT, FADE_IN = 0.16, 0.22
local pending = nil     -- { name, params }
local phase = nil       -- "out" | "in" | nil
local timer = 0

function Scenes.register(name, scene) Scenes.registry[name] = scene end

local function enterScene(name, params)
    local scene = assert(Scenes.registry[name], "cena desconhecida: " .. tostring(name))
    if Scenes.current and Scenes.current.leave then Scenes.current:leave() end
    Scenes.current, Scenes.name = scene, name
    if scene.enter then scene:enter(params or {}) end
end

--- Troca de cena. `instant` pula o fade.
function Scenes.switch(name, params, instant)
    if instant or not Scenes.current then
        enterScene(name, params)
        return
    end
    if pending then return end
    pending, phase, timer = { name = name, params = params }, "out", 0
end

function Scenes.update(dt)
    if phase == "out" then
        timer = timer + dt
        if timer >= FADE_OUT then
            enterScene(pending.name, pending.params)
            pending, phase, timer = nil, "in", 0
        end
    elseif phase == "in" then
        timer = timer + dt
        if timer >= FADE_IN then phase = nil end
    end
    local s = Scenes.current
    if s and s.update and phase ~= "out" then s:update(dt) end
end

function Scenes.draw()
    local s = Scenes.current
    if s and s.draw then s:draw() end
    local alpha = 0
    if phase == "out" then alpha = math.min(1, timer / FADE_OUT)
    elseif phase == "in" then alpha = 1 - math.min(1, timer / FADE_IN) end
    if alpha > 0 then
        love.graphics.setColor(0, 0, 0, alpha)
        love.graphics.rectangle("fill", -50, -50, Config.width + 100, Config.height + 100)
    end
end

local function forward(method, ...)
    local s = Scenes.current
    if phase == "out" or not s or not s[method] then return end
    s[method](s, ...)
end

function Scenes.keypressed(key) forward("keypressed", key) end
function Scenes.mousepressed(x, y, b) forward("mousepressed", x, y, b) end
function Scenes.mousemoved(x, y) forward("mousemoved", x, y) end
function Scenes.focus(f) forward("focus", f) end

return Scenes
