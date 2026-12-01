--- Mapeamento de teclas por jogador, buffer de golpes e navegação de menus.
local Input = {}

--- Esquemas de controle. "solo" une WASD + setas para o jogador 1.
local schemes = {
    solo = {
        [1] = {
            left = { "a", "left" }, right = { "d", "right" },
            jump = { "w", "up", "space" }, block = { "i", "s" },
            run = { "lshift", "rshift", "f" },
            punch = { "y" }, kick = { "u" }, special = {"x", "c" },
        },
    },
    versus = {
        [1] = {
            left = { "a" }, right = { "d" }, jump = { "w" }, block = { "s" },
            run = { "lshift" },
            punch = { "f" }, kick = { "g" }, special = { "h" },
        },
        [2] = {
            left = { "left" }, right = { "right" }, jump = { "up" }, block = { "down" },
            run = { "rshift" },
            punch = { "," , "kp1" }, kick = { ".", "kp2" }, special = { "/", "kp3" },
        },
    },
}

local hints = {
    solo = "A/D ou SETAS mover  |  W pular  |  S bloquear  |  F correr  |  Y soco  |  U chute  |  X especial",
    versus = {
        "P1:  A/D mover  |  W pular  |  S bloquear  |  L-SHIFT correr  |  F soco  |  G chute  |  H especial",
        "P2:  SETAS mover/pular/bloquear  |  R-SHIFT correr  |  , soco  |  . chute  |  / especial",
    },
}

local PRESS_ACTIONS = { "punch", "kick", "special" }
local BUFFER_WINDOW = 0.14

local scheme = "solo"
local now = 0
local buffer = {}

function Input.setScheme(name)
    scheme = schemes[name] and name or "solo"
    buffer = {}
end

function Input.getScheme() return scheme end

function Input.update(dt) now = now + dt end

function Input.isDown(slot, action)
    local map = schemes[scheme][slot]
    if not map then return false end
    for _, key in ipairs(map[action]) do
        if love.keyboard.isDown(key) then return true end
    end
    return false
end

--- Deve ser chamado em love.keypressed: registra golpes no buffer.
function Input.keypressed(key)
    for slot, map in pairs(schemes[scheme]) do
        for _, action in ipairs(PRESS_ACTIONS) do
            for _, k in ipairs(map[action]) do
                if k == key then
                    buffer[slot] = buffer[slot] or {}
                    buffer[slot][action] = now
                end
            end
        end
    end
end

function Input.peek(slot, action)
    local t = buffer[slot] and buffer[slot][action]
    return t ~= nil and (now - t) <= BUFFER_WINDOW
end

function Input.consume(slot, action)
    if Input.peek(slot, action) then
        buffer[slot][action] = nil
        return true
    end
    return false
end

--- Linhas de ajuda de controles para o esquema atual.
function Input.hints()
    local h = hints[scheme]
    if type(h) == "string" then return { h } end
    return h
end

local NAV = {
    up = "up", w = "up", down = "down", s = "down", left = "left", a = "left", right = "right", d = "right",
    ["return"] = "confirm", kpenter = "confirm", space = "confirm",
    escape = "back", backspace = "back",
}

--- Traduz uma tecla em ação de menu: up/down/left/right/confirm/back.
function Input.nav(key) return NAV[key] end

return Input
