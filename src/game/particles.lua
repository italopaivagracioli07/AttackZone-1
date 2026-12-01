--- Partículas de combate: faíscas, explosões, anéis de impacto, poeira e textos flutuantes.
local Assets = require("src.core.assets")
local util = require("src.core.util")

local Particles = {}

local list = {}
local MAX = 600

local function add(p)
    if #list < MAX then list[#list + 1] = p end
end

function Particles.clear() list = {} end
function Particles.count() return #list end

--- Explosão de brilhos (fogo/energia) irradiando do ponto.
function Particles.burst(x, y, color, count, speed)
    speed = speed or 280
    for _ = 1, count or 14 do
        local a = math.random() * math.pi * 2
        local s = util.rand(speed * 0.25, speed)
        local life = util.rand(0.22, 0.55)
        add({ kind = "glow", x = x, y = y, vx = math.cos(a) * s, vy = math.sin(a) * s,
            life = life, maxLife = life, size = util.rand(10, 24), color = color, drag = 3.2, grav = -60 })
    end
end

--- Faíscas em linha (impacto).
function Particles.spark(x, y, color, count, dir)
    for _ = 1, count or 10 do
        local a = (dir and (dir > 0 and 0 or math.pi) or math.random() * math.pi * 2) + util.rand(-1.1, 1.1)
        local s = util.rand(220, 640)
        local life = util.rand(0.15, 0.34)
        add({ kind = "line", x = x, y = y, vx = math.cos(a) * s, vy = math.sin(a) * s,
            life = life, maxLife = life, color = color, drag = 4.5, grav = 500 })
    end
end

function Particles.ring(x, y, color, radius)
    add({ kind = "ring", x = x, y = y, vx = 0, vy = 0, life = 0.28, maxLife = 0.28,
        size = radius or 70, color = color })
end

--- Poeira no chão (corrida, pouso).
function Particles.dust(x, y, count, dir)
    for _ = 1, count or 6 do
        local life = util.rand(0.3, 0.6)
        add({ kind = "smoke", x = x + util.rand(-14, 14), y = y + util.rand(-4, 2),
            vx = (dir or 0) * util.rand(20, 90) + util.rand(-50, 50), vy = util.rand(-60, -10),
            life = life, maxLife = life, size = util.rand(8, 16), color = { 0.75, 0.62, 0.55 }, drag = 2.5 })
    end
end

--- Texto flutuante (dano).
function Particles.text(x, y, str, color)
    add({ kind = "text", x = x, y = y, vx = util.rand(-20, 20), vy = -110, life = 0.8, maxLife = 0.8,
        str = str, color = color, drag = 1.6 })
end

function Particles.update(dt)
    for i = #list, 1, -1 do
        local p = list[i]
        p.life = p.life - dt
        if p.life <= 0 then
            list[i] = list[#list]
            list[#list] = nil
        else
            if p.grav then p.vy = p.vy + p.grav * dt end
            if p.drag then
                local d = math.max(0, 1 - p.drag * dt)
                p.vx, p.vy = p.vx * d, p.vy * d
            end
            p.x = p.x + p.vx * dt
            p.y = p.y + p.vy * dt
        end
    end
end

function Particles.draw()
    love.graphics.setBlendMode("add")
    for _, p in ipairs(list) do
        local a = p.life / p.maxLife
        local c = p.color
        if p.kind == "glow" then
            Assets.drawGlow(p.x, p.y, p.size * (0.4 + 0.6 * a), c, a)
        elseif p.kind == "line" then
            love.graphics.setColor(c[1], c[2], c[3], a)
            love.graphics.setLineWidth(1 + 2.5 * a)
            love.graphics.line(p.x, p.y, p.x - p.vx * 0.035, p.y - p.vy * 0.035)
        elseif p.kind == "ring" then
            local r = p.size * util.easeOutCubic(1 - a)
            love.graphics.setColor(c[1], c[2], c[3], a * 0.9)
            love.graphics.setLineWidth(1 + 5 * a)
            love.graphics.circle("line", p.x, p.y, r)
        end
    end
    love.graphics.setBlendMode("alpha")

    for _, p in ipairs(list) do
        local a = p.life / p.maxLife
        if p.kind == "smoke" then
            love.graphics.setColor(p.color[1], p.color[2], p.color[3], a * 0.35)
            love.graphics.circle("fill", p.x, p.y, p.size * (1.6 - a * 0.6))
        elseif p.kind == "text" then
            local font = Assets.fonts.hit
            local s = 1 + math.max(0, a - 0.7) * 1.8
            love.graphics.setFont(font)
            local w = font:getWidth(p.str)
            love.graphics.setColor(0, 0, 0, a)
            love.graphics.print(p.str, p.x + 2, p.y + 2, 0, s, s, w / 2, font:getHeight() / 2)
            love.graphics.setColor(p.color[1], p.color[2], p.color[3], math.min(1, a * 1.6))
            love.graphics.print(p.str, p.x, p.y, 0, s, s, w / 2, font:getHeight() / 2)
        end
    end
end

return Particles
