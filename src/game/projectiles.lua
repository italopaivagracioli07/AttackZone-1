--- Projéteis dos golpes especiais: criação, rastro e desenho de cada tipo.
local Assets = require("src.core.assets")
local Particles = require("src.game.particles")
local Config = require("src.core.config")
local util = require("src.core.util")

local Projectiles = {}

local WHITE = { 1, 0.97, 0.85 }

function Projectiles.spawn(f)
    local sp = f.def.special
    local dir = f.facing
    return {
        kind = sp.kind, owner = f, dir = dir,
        x = f.x + dir * 70, y = f.y - f:hurtH() * sp.height,
        vx = dir * sp.speed, radius = sp.radius,
        damage = sp.damage, knockback = sp.knockback or 300, launch = sp.launch,
        color = f.color, secondary = f.secondary,
        life = 2.2, age = 0, trailT = 0,
    }
end

function Projectiles.update(pr, dt)
    pr.x = pr.x + pr.vx * dt
    pr.life = pr.life - dt
    pr.age = pr.age + dt
    pr.trailT = pr.trailT - dt
    if pr.trailT <= 0 then
        pr.trailT = 0.035
        Particles.burst(pr.x - pr.dir * pr.radius * 0.6, pr.y + util.rand(-8, 8), pr.secondary, 1, 90)
    end
end

function Projectiles.offscreen(pr)
    return pr.x < -120 or pr.x > Config.width + 120
end

-- ---------------------------------------------------------------------------
-- Desenho
-- ---------------------------------------------------------------------------

local function fireball(pr)
    local x, y, r, d = pr.x, pr.y, pr.radius, pr.dir
    Assets.drawGlow(x, y, r * 3.4, pr.color, 0.55)
    Assets.drawGlow(x, y, r * 2.1, pr.secondary, 0.8)
    for i = 1, 5 do
        local k = i / 5
        local wob = math.sin(pr.age * 30 + i * 2) * r * 0.35
        Assets.drawGlow(x - d * (r * 0.8 + k * r * 2.6), y + wob, r * (1.2 - k * 0.7), pr.secondary, 0.7 * (1 - k))
    end
    Assets.drawGlow(x, y, r * 1.0, WHITE, 0.95)
end

local function slash(pr)
    local x, y, R, d = pr.x, pr.y, pr.radius * 2.1, pr.dir
    Assets.drawGlow(x, y, R * 1.9, pr.color, 0.45)
    local n = 12
    local function outer(a) return x + d * R * math.cos(a), y + R * 1.3 * math.sin(a) end
    local function inner(a) return x + d * (R * 0.62 * math.cos(a) + R * 0.17), y + R * 1.3 * math.sin(a) end
    for pass = 1, 2 do
        local c = pass == 1 and pr.color or pr.secondary
        local shrink = pass == 1 and 1 or 0.55
        for i = 0, n - 1 do
            local a1, a2 = -1.1 + 2.2 * i / n, -1.1 + 2.2 * (i + 1) / n
            local ox1, oy1 = outer(a1)
            local ox2, oy2 = outer(a2)
            local ix1, iy1 = inner(a1)
            local ix2, iy2 = inner(a2)
            -- aproxima o interior da lâmina para o miolo mais claro
            ix1, ix2 = ox1 + (ix1 - ox1) * shrink, ox2 + (ix2 - ox2) * shrink
            love.graphics.setColor(c[1], c[2], c[3], pass == 1 and 0.85 or 1)
            love.graphics.polygon("fill", ox1, oy1, ox2, oy2, ix2, iy2, ix1, iy1)
        end
    end
end

local function spirit(pr)
    local x, y, r = pr.x, pr.y, pr.radius
    Assets.drawGlow(x, y, r * 3.6, pr.color, 0.55)
    for i = 1, 6 do
        local a = pr.age * 5 + i * 1.047
        local ox, oy = math.cos(a) * r * 0.55, math.sin(a * 1.3) * r * 0.65
        Assets.drawGlow(x + ox, y + oy, r * 1.25, i % 2 == 0 and pr.color or pr.secondary, 0.65)
    end
    for i = 1, 4 do
        local k = i / 4
        Assets.drawGlow(x - pr.dir * r * (0.9 + k * 2.2), y + math.sin(pr.age * 22 + i) * r * 0.4,
            r * (1.3 - k * 0.8), pr.color, 0.55 * (1 - k))
    end
    Assets.drawGlow(x, y, r * 0.95, WHITE, 0.95)
end

local function wave(pr)
    local x, y, r, d = pr.x, pr.y, pr.radius, pr.dir
    Assets.drawGlow(x, y - r * 0.4, r * 3.2, pr.color, 0.4)
    love.graphics.setColor(pr.color[1], pr.color[2], pr.color[3], 0.85)
    love.graphics.ellipse("fill", x, y + r * 0.1, r * 1.5, r * 1.15)
    love.graphics.setColor(0.6, 0.9, 1, 0.8)
    love.graphics.ellipse("fill", x + d * r * 0.15, y - r * 0.1, r * 1.0, r * 0.75)
    -- crista com espuma dourada
    love.graphics.setColor(pr.secondary[1], pr.secondary[2], pr.secondary[3], 0.95)
    love.graphics.setLineWidth(5)
    if d > 0 then
        love.graphics.arc("line", "open", x - r * 0.2, y + r * 0.2, r * 1.45, -1.9, 0.2)
    else
        love.graphics.arc("line", "open", x + r * 0.2, y + r * 0.2, r * 1.45, math.pi - 0.2, math.pi + 1.9)
    end
    for i = 1, 4 do
        local k = i / 4
        Assets.drawGlow(x - d * (r + k * r * 2.3), y + r * 0.35 - math.abs(math.sin(pr.age * 14 + i)) * r * 0.5,
            r * 0.6, { 0.8, 0.95, 1 }, 0.6 * (1 - k))
    end
end

local drawers = { fireball = fireball, slash = slash, spirit = spirit, wave = wave }

--- Projétil com sprite do atlas do personagem (a "cabeça" fica em pr.x, o rastro para trás).
local function sprite(pr)
    local atlas = Assets.atlases[pr.owner.def.id]
    local p = atlas and atlas.projectile
    if not p then return false end
    Assets.drawGlow(pr.x, pr.y, pr.radius * 3.2, pr.color, 0.30)
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(atlas.image, p.quad, pr.x, pr.y, 0, pr.dir, 1, p.w * 0.72, p.h / 2)
    return true
end

function Projectiles.draw(pr)
    love.graphics.setBlendMode("add")
    if not sprite(pr) then
        local fn = drawers[pr.kind] or fireball
        fn(pr)
    end
    love.graphics.setBlendMode("alpha")
end

return Projectiles
