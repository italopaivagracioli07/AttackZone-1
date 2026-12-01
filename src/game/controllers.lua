--- Controladores: transformam entrada (teclado ou IA) em "intents" para o Fighter.
--- Intent = { move = -1|0|1, run, block, jump, punch, kick, special }
local Input = require("src.core.input")
local util = require("src.core.util")

local Controllers = {}

local NEUTRAL = { move = 0, run = false, block = false, jump = false, punch = false, kick = false, special = false }

-- ---------------------------------------------------------------------------
-- Jogador humano
-- ---------------------------------------------------------------------------
function Controllers.player(slot)
    local c = {}
    local intent = { move = 0, run = false, block = false, jump = false, punch = false, kick = false, special = false }

    function c.poll()
        local l, r = Input.isDown(slot, "left"), Input.isDown(slot, "right")
        intent.move = (r and 1 or 0) - (l and 1 or 0)
        intent.run = Input.isDown(slot, "run")
        intent.block = Input.isDown(slot, "block")
        intent.jump = Input.isDown(slot, "jump")
        intent.punch = Input.peek(slot, "punch")
        intent.kick = Input.peek(slot, "kick")
        intent.special = Input.peek(slot, "special")
        return intent
    end

    -- chamado pelo Fighter quando o golpe foi aceito: consome o buffer
    function c.accepted(action) Input.consume(slot, action) end

    return c
end

-- ---------------------------------------------------------------------------
-- Boneco de treino (não faz nada)
-- ---------------------------------------------------------------------------
function Controllers.dummy()
    return { poll = function() return NEUTRAL end }
end

-- ---------------------------------------------------------------------------
-- CPU
-- ---------------------------------------------------------------------------
local DIFFICULTY = {
    { react = { 0.50, 0.80 }, aggression = 0.30, block = 0.15, special = 0.10, jump = 0.04 }, -- fácil
    { react = { 0.28, 0.50 }, aggression = 0.50, block = 0.35, special = 0.22, jump = 0.07 }, -- normal
    { react = { 0.12, 0.26 }, aggression = 0.72, block = 0.60, special = 0.38, jump = 0.10 }, -- difícil
}

local CLOSE_RANGE = 150

function Controllers.cpu(level)
    local D = DIFFICULTY[util.clamp(level or 2, 1, #DIFFICULTY)]
    local c = { thinkT = util.rand(0.2, 0.5) }
    local intent = { move = 0, run = false, block = false, jump = false, punch = false, kick = false, special = false }

    local function think(f, opp, world)
        c.thinkT = util.rand(D.react[1], D.react[2])
        intent.move, intent.run, intent.block = 0, false, false

        local dx = opp.x - f.x
        local dist, dir = math.abs(dx), util.sign(dx)
        if dir == 0 then dir = f.facing end
        if f.state == "hurt" or opp:isKO() then return end

        -- 1) Defesa contra projétil
        local pr = world:incomingProjectile(f)
        if pr then
            local r = math.random()
            if r < D.block then
                intent.block = true
                return
            elseif r < D.block + D.jump * 3 and f.grounded then
                intent.jump = true
                intent.move = dir
                return
            end
        end

        -- 2) Defesa contra golpe corpo a corpo
        if opp.state == "attack" and dist < 210 and math.random() < D.block then
            intent.block = true
            return
        end

        -- 3) Ataque / aproximação
        if dist < CLOSE_RANGE then
            local r = math.random()
            if r < D.aggression then
                if math.random() < 0.6 then intent.punch = true else intent.kick = true end
            elseif r < D.aggression + 0.15 then
                intent.move = -dir -- recua
            elseif r < D.aggression + 0.30 then
                intent.block = true
            end
        else
            intent.move = dir
            intent.run = dist > 280
            if f.specialCd <= 0 and dist > 220 and math.random() < D.special then
                intent.special = true
                intent.move = 0
            elseif f.grounded and math.random() < D.jump then
                intent.jump = true
            end
        end
    end

    function c.poll(f, opp, dt, world)
        c.thinkT = c.thinkT - dt
        -- pulsos de um frame
        intent.punch, intent.kick, intent.special, intent.jump = false, false, false, false
        if c.thinkT <= 0 then think(f, opp, world) end
        -- não atravessa o oponente sem motivo
        local dist = math.abs(opp.x - f.x)
        if intent.move == util.sign(opp.x - f.x) and dist < 120 then intent.move = 0 end
        return intent
    end

    return c
end

return Controllers
