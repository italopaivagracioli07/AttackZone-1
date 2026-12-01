--- Lógica de um lutador: estados, física, golpes e recebimento de dano.
--- Não desenha nada (veja fighter_view.lua) e não lê o teclado: recebe um
--- "intent" de um controlador (jogador, CPU ou boneco de treino).
local Config = require("src.core.config")
local util = require("src.core.util")
local Audio = require("src.core.audio")
local Particles = require("src.game.particles")
local Moves = require("src.game.moves")

local Fighter = {}
Fighter.__index = Fighter

local NEUTRAL = { move = 0, run = false, block = false, jump = false, punch = false, kick = false, special = false }

--- @param def table definição do roster
--- @param slot number 1 ou 2
--- @param controller table { poll(f, opp, dt, world) -> intent, accepted(action) }
--- @param colors table { color, secondary }
function Fighter.new(def, slot, controller, colors)
    local s = def.stats
    local self = setmetatable({
        def = def, slot = slot, controller = controller, tag = "",
        color = colors.color, secondary = colors.secondary,
        maxHp = s.maxHp, power = s.power, speed = s.speed, runSpeed = s.runSpeed,
        wins = 0,
    }, Fighter)
    self:reset(0, 1)
    return self
end

--- Prepara o lutador para um novo round.
function Fighter:reset(x, facing)
    self.x, self.y = x, Config.stage.floorY
    self.vx, self.vy = 0, 0
    self.facing = facing
    self.grounded = true
    self.hp, self.hpLag, self.hpLagDelay = self.maxHp, self.maxHp, 0
    self.state, self.stateTime, self.animT = "idle", 0, math.random() * 4
    self.move, self.moveName, self.moveTime = nil, nil, 0
    self.moveHit, self.moveLunged = false, false
    self.hitstun, self.blockstun = 0, 0
    self.specialCd, self.hitFlash, self.blockFlash, self.landT = 0, 0, 0, 0
    self.blocking, self.running = false, false
    self.comboHits, self.comboPop, self.bounced = 0, 0, false
end

function Fighter:hurtW() return self.def.hurtW or Config.fighter.hurtW end
function Fighter:hurtH()
    local sp = self.def.sprite
    return sp.hitHeight or sp.height * 0.92
end
function Fighter:isKO() return self.state == "ko" end

function Fighter:hurtbox()
    local w, h = self:hurtW(), self:hurtH()
    return { x = self.x - w / 2, y = self.y - h, w = w, h = h }
end

--- Hitbox do golpe atual (só vale durante a fase ativa; veja isHitActive).
function Fighter:hitbox()
    local m = self.move
    local reach = m.reach + (self.def.stats.reach or 0)
    local x0, x1 = self.x + self.facing * 10, self.x + self.facing * reach
    local h = self:hurtH()
    local top, bottom = self.y - h * m.top, self.y - h * m.bottom
    return { x = math.min(x0, x1), y = top, w = math.abs(x1 - x0), h = bottom - top }
end

function Fighter:isHitActive()
    local m = self.move
    if not m or m.projectile or self.moveHit then return false end
    return self.moveTime >= m.startup and self.moveTime < m.startup + m.active
end

function Fighter:setState(s)
    if self.state ~= s then
        self.state = s
        self.stateTime = 0
    end
end

--- Pode iniciar ações (andar, atacar, bloquear)?
function Fighter:isActionable()
    return self.state ~= "ko" and self.state ~= "win" and self.hitstun <= 0 and self.blockstun <= 0 and not self.move
end

-- ---------------------------------------------------------------------------
-- Golpes
-- ---------------------------------------------------------------------------

function Fighter:startMove(name)
    local m = Moves[name]
    self.move, self.moveName, self.moveTime = m, name, 0
    self.moveHit, self.moveLunged = false, false
    self:setState("attack")
    if name == "special" then self.specialCd = self.def.special.cooldown end
    Audio.play(m.sound or "whoosh")
    if self.controller and self.controller.accepted then self.controller.accepted(name) end
end

function Fighter:endMove()
    self.move, self.moveName = nil, nil
    self.moveTime = 0
    self:setState("idle")
end

function Fighter:updateMove(dt, intent, world)
    local m = self.move
    local t = self.moveTime + dt
    self.moveTime = t
    self:setState("attack")
    if self.grounded then self.vx = util.approach(self.vx, 0, 3000 * dt) end

    if not self.moveLunged and t >= m.startup then
        self.moveLunged = true
        if m.lunge and m.lunge > 0 then self.vx = self.facing * m.lunge end
        if m.projectile then world:spawnProjectile(self) end
    end

    -- Cancelamento: depois de acertar, o golpe pode virar um golpe mais forte.
    if self.moveHit and m.cancels and t >= m.startup + m.active then
        for _, nxt in ipairs(m.cancels) do
            if intent[nxt] and (nxt ~= "special" or (self.specialCd <= 0 and self.grounded)) then
                self:startMove(nxt)
                return
            end
        end
    end

    if t >= m.startup + m.active + m.recovery then self:endMove() end
end

-- ---------------------------------------------------------------------------
-- Dano
-- ---------------------------------------------------------------------------

--- @param info table { damage, dir, hitstun, blockstun, knockback, pushOnBlock, launch }
--- @return string "block" | "hit" | "ko", number dano aplicado
function Fighter:receiveHit(info)
    local blocked = self.blocking and self.grounded and self.facing == -info.dir
    if blocked then
        local dmg = math.max(1, math.floor(info.damage * Config.combat.chip + 0.5))
        self.hp = math.max(1, self.hp - dmg)
        self.hpLagDelay = 0.4
        self.blockstun = info.blockstun
        self.blockFlash = 0.18
        self.vx = info.dir * info.pushOnBlock
        self:setState("block")
        return "block", dmg
    end

    local dmg = info.damage
    self.hp = math.max(0, self.hp - dmg)
    self.hpLagDelay = 0.5
    self.move, self.moveName = nil, nil
    self.blockstun, self.blocking = 0, false
    self.hitFlash = 0.14
    self.comboHits = self.comboHits + 1
    self.comboPop = 0.3
    self.vx = info.dir * info.knockback
    if info.launch then
        self.vy = info.launch
        self.grounded = false
    end

    if self.hp <= 0 then
        self:setState("ko")
        self.hitstun = 0
        self.vy = math.min(self.vy, -380)
        self.vx = info.dir * math.max(380, info.knockback)
        self.grounded = false
        return "ko", dmg
    end

    self.hitstun = info.hitstun
    self:setState("hurt")
    return "hit", dmg
end

--- Pose de vitória.
function Fighter:celebrate()
    if self.state == "ko" then return end
    self.move, self.moveName = nil, nil
    self.hitstun, self.blockstun, self.blocking = 0, 0, false
    self:setState("win")
end

-- ---------------------------------------------------------------------------
-- Atualização
-- ---------------------------------------------------------------------------

function Fighter:updateFree(dt, intent, opp)
    local P = Config.physics
    if self.grounded and opp then
        if opp.x > self.x then self.facing = 1 elseif opp.x < self.x then self.facing = -1 end
    end

    self.blocking = intent.block and self.grounded
    self.running = false

    if self.blocking then
        self:setState("block")
        self.vx = util.approach(self.vx, 0, P.friction * dt)
        return
    end

    local m = intent.move
    if m ~= 0 then
        self.running = intent.run and self.grounded
        local spd = self.running and self.runSpeed or self.speed
        if m ~= self.facing then spd = spd * Config.fighter.runBackPenalty end
        self.vx = util.approach(self.vx, m * spd, (self.grounded and P.accel or P.airAccel) * dt)
    elseif self.grounded then
        self.vx = util.approach(self.vx, 0, P.friction * dt)
    end

    if intent.jump and self.grounded then
        self.vy = -P.jump
        self.grounded = false
        Audio.play("jump", 0.8)
        Particles.dust(self.x, self.y, 4)
    end

    if not self.grounded then
        self:setState("jump")
    elseif math.abs(self.vx) > 40 then
        self:setState(self.running and "run" or "walk")
    else
        self:setState("idle")
    end

    if intent.special and self.specialCd <= 0 and self.grounded then
        self:startMove("special")
    elseif intent.kick then
        self:startMove("kick")
    elseif intent.punch then
        self:startMove("punch")
    end
end

function Fighter:onLand(impact)
    if self.state == "ko" and not self.bounced and impact > 350 then
        self.bounced = true
        self.vy = -impact * 0.28
        self.grounded = false
        Particles.dust(self.x, self.y, 8)
        return
    end
    if impact > 450 then
        self.landT = 0.12
        Particles.dust(self.x, self.y, 5)
        Audio.play("land", 0.6)
    end
end

function Fighter:applyPhysics(dt)
    local S = Config.stage
    if not self.grounded then self.vy = self.vy + Config.physics.gravity * dt end
    self.x = self.x + self.vx * dt
    self.y = self.y + self.vy * dt

    if self.y >= S.floorY then
        local impact = self.vy
        self.y, self.vy = S.floorY, 0
        if not self.grounded then
            self.grounded = true
            self:onLand(impact)
        end
    else
        self.grounded = false
    end

    local nx = util.clamp(self.x, S.left, S.right)
    if nx ~= self.x then
        self.x = nx
        if self.state == "hurt" or self.state == "ko" then self.vx = 0 end
    end
end

function Fighter:update(dt, opp, world)
    self.animT = self.animT + dt
    self.stateTime = self.stateTime + dt
    self.specialCd = math.max(0, self.specialCd - dt)
    self.hitFlash = math.max(0, self.hitFlash - dt)
    self.blockFlash = math.max(0, self.blockFlash - dt)
    self.landT = math.max(0, self.landT - dt)
    self.comboPop = math.max(0, self.comboPop - dt)

    if self.hpLagDelay > 0 then
        self.hpLagDelay = self.hpLagDelay - dt
    else
        self.hpLag = util.approach(self.hpLag, self.hp, self.maxHp * 0.6 * dt)
    end

    local intent = NEUTRAL
    if world.controlsEnabled and self.controller and self.state ~= "ko" and self.state ~= "win" then
        intent = self.controller.poll(self, opp, dt, world) or NEUTRAL
    end

    local P = Config.physics
    if self.state == "ko" or self.state == "win" then
        if self.grounded then self.vx = util.approach(self.vx, 0, P.friction * 0.5 * dt) end
    elseif self.hitstun > 0 then
        self.hitstun = self.hitstun - dt
        if self.grounded then self.vx = util.approach(self.vx, 0, 2200 * dt) end
        if self.hitstun <= 0 then
            self.hitstun, self.comboHits = 0, 0
            self:setState("idle")
        end
    elseif self.blockstun > 0 then
        self.blockstun = self.blockstun - dt
        self.blocking = true
        self.vx = util.approach(self.vx, 0, 2600 * dt)
        if self.blockstun <= 0 then self.blockstun = 0 end
    elseif self.move then
        self:updateMove(dt, intent, world)
    else
        self:updateFree(dt, intent, opp)
    end

    self:applyPhysics(dt)
end

return Fighter
