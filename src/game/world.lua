--- Mundo da luta: dois lutadores, projéteis, colisões e efeitos de impacto.
local Config = require("src.core.config")
local util = require("src.core.util")
local Audio = require("src.core.audio")
local Camera = require("src.core.camera")
local Moves = require("src.game.moves")
local Particles = require("src.game.particles")
local Projectiles = require("src.game.projectiles")
local FighterView = require("src.game.fighter_view")

local World = {}
World.__index = World

local WHITE = { 1, 1, 1 }

function World.new(f1, f2)
    local self = setmetatable({
        fighters = { f1, f2 },
        projectiles = {},
        hitstop = 0,
        controlsEnabled = false,
    }, World)
    self:resetPositions()
    return self
end

function World:resetPositions()
    local f1, f2 = self.fighters[1], self.fighters[2]
    f1:reset(Config.width * 0.36, 1)
    f2:reset(Config.width * 0.64, -1)
    self.projectiles = {}
    self.hitstop = 0
end

function World:other(f) return self.fighters[3 - f.slot] end

function World:spawnProjectile(f)
    self.projectiles[#self.projectiles + 1] = Projectiles.spawn(f)
    Particles.burst(f.x + f.facing * 70, f.y - f:hurtH() * f.def.special.height, f.secondary, 10, 220)
end

--- Projétil inimigo vindo na direção de `f` (usado pela IA).
function World:incomingProjectile(f)
    for _, pr in ipairs(self.projectiles) do
        if pr.owner ~= f then
            local dx = f.x - pr.x
            if util.sign(dx) == pr.dir and math.abs(dx) < 340 then return pr end
        end
    end
    return nil
end

-- ---------------------------------------------------------------------------
-- Colisões
-- ---------------------------------------------------------------------------

--- Impede que os lutadores se atravessem no chão (pular por cima é permitido).
function World:separate()
    local a, b = self.fighters[1], self.fighters[2]
    if a:isKO() or b:isKO() or math.abs(a.y - b.y) > 90 then return end
    local S = Config.stage
    local minDist = (a:hurtW() + b:hurtW()) * 0.5 * 0.85
    local dx = b.x - a.x
    if math.abs(dx) >= minDist then return end

    local dir = dx ~= 0 and util.sign(dx) or a.facing
    local push = (minDist - math.abs(dx)) * 0.5
    a.x = util.clamp(a.x - dir * push, S.left, S.right)
    b.x = util.clamp(b.x + dir * push, S.left, S.right)

    if math.abs(b.x - a.x) < minDist then -- encurralado na parede
        if b.x <= S.left or b.x >= S.right then
            a.x = util.clamp(b.x - dir * minDist, S.left, S.right)
        else
            b.x = util.clamp(a.x + dir * minDist, S.left, S.right)
        end
    end
end

--- Aplica um golpe (corpo a corpo ou projétil) e dispara todos os efeitos.
function World:applyHit(attacker, defender, info)
    local dmg = math.max(1, util.round(attacker.power * info.damage))
    local result, dealt = defender:receiveHit({
        damage = dmg, dir = info.dir, hitstun = info.hitstun, blockstun = info.blockstun,
        knockback = info.knockback, pushOnBlock = info.pushOnBlock, launch = info.launch,
    })

    local hx = defender.x - info.dir * defender:hurtW() * 0.3
    local hy = defender.y - defender:hurtH() * 0.6
    local sec = attacker.secondary

    if result == "block" then
        Particles.spark(hx, hy, { 0.8, 0.9, 1 }, 7, -info.dir)
        Particles.ring(hx, hy, { 0.7, 0.85, 1 }, 45)
        Particles.text(hx, hy - 50, "-" .. dealt, { 0.7, 0.85, 1 })
        Audio.play("block")
        Camera.shake(2, 0.08)
        self.hitstop = 0.03
    else
        Particles.spark(hx, hy, sec, 12, info.dir)
        Particles.spark(hx, hy, WHITE, 6, info.dir)
        Particles.burst(hx, hy, attacker.color, 10, 260)
        Particles.ring(hx, hy, sec, 80)
        Particles.text(hx, hy - 60, "-" .. dealt, result == "ko" and { 1, 0.9, 0.3 } or { 1, 1, 1 })
        Audio.play(info.hitSound or "punch")
        Camera.shake(info.shake or 6, 0.14)
        self.hitstop = info.hitstop or 0.05
        if result == "ko" then
            Camera.punch(0.04)
            Camera.shake(14, 0.3)
            self.hitstop = 0.16
            Audio.play("ko")
        end
    end
    return result
end

function World:resolveMelee()
    for i = 1, 2 do
        local a, d = self.fighters[i], self.fighters[3 - i]
        if a:isHitActive() and not d:isKO() then
            if util.overlap(a:hitbox(), d:hurtbox()) then
                a.moveHit = true
                local m = a.move
                self:applyHit(a, d, {
                    damage = m.damage, dir = a.facing, hitstun = m.hitstun, blockstun = m.blockstun,
                    knockback = m.knockback, pushOnBlock = m.pushOnBlock, launch = m.launch,
                    shake = m.shake, hitstop = m.hitstop, hitSound = m.hitSound,
                })
            end
        end
    end
end

function World:updateProjectiles(dt)
    local list = self.projectiles
    for _, pr in ipairs(list) do
        if not pr.dead then
            Projectiles.update(pr, dt)
            if pr.life <= 0 or Projectiles.offscreen(pr) then pr.dead = true end
        end

        if not pr.dead then
            local target = self:other(pr.owner)
            if not target:isKO() and util.circleRect(pr.x, pr.y, pr.radius, target:hurtbox()) then
                pr.owner.moveHit = true
                self:applyHit(pr.owner, target, {
                    damage = pr.damage, dir = pr.dir, hitstun = 0.38, blockstun = 0.22,
                    knockback = pr.knockback, pushOnBlock = 190, launch = pr.launch,
                    shake = 8, hitstop = 0.07, hitSound = "boom",
                })
                Particles.burst(pr.x, pr.y, pr.secondary, 16, 320)
                pr.dead = true
            end
        end

        -- choque entre projéteis: ambos se anulam
        if not pr.dead then
            for _, other in ipairs(list) do
                if other ~= pr and not other.dead and other.owner ~= pr.owner then
                    local dx, dy = other.x - pr.x, other.y - pr.y
                    local rr = other.radius + pr.radius
                    if dx * dx + dy * dy <= rr * rr then
                        local mx, my = (pr.x + other.x) / 2, (pr.y + other.y) / 2
                        Particles.burst(mx, my, WHITE, 18, 340)
                        Particles.ring(mx, my, pr.secondary, 90)
                        Audio.play("boom", 0.8)
                        Camera.shake(4, 0.1)
                        other.dead, pr.dead = true, true
                        break
                    end
                end
            end
        end
    end

    for i = #list, 1, -1 do
        if list[i].dead then table.remove(list, i) end
    end
end

function World:update(dt)
    if self.hitstop > 0 then
        self.hitstop = self.hitstop - dt
        return
    end
    local f1, f2 = self.fighters[1], self.fighters[2]
    f1:update(dt, f2, self)
    f2:update(dt, f1, self)
    self:separate()
    self:resolveMelee()
    self:updateProjectiles(dt)
end

function World:draw()
    local a, b = self.fighters[1], self.fighters[2]
    -- quem está atacando fica na frente
    if a.state == "attack" and b.state ~= "attack" then a, b = b, a end
    FighterView.draw(a)
    FighterView.draw(b)
    for _, pr in ipairs(self.projectiles) do Projectiles.draw(pr) end
end

return World
