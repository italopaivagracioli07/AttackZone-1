--- Renderização dos lutadores. Cada personagem tem UMA pose (PNG); o movimento
--- vem de transformações procedurais (respiração, inclinação, esticar/achatar,
--- avanço nos golpes, queda no KO), sempre ancoradas nos pés.
local Assets = require("src.core.assets")
local Config = require("src.core.config")
local util = require("src.core.util")

local View = {}

local pose = { ox = 0, oy = 0, rot = 0, sx = 1, sy = 1 }
local NEUTRAL = { ox = 0, oy = 0, rot = 0, sx = 1, sy = 1 }
local clamp, lerp = util.clamp, util.lerp

local function reset(o)
    o.ox, o.oy, o.rot, o.sx, o.sy = 0, 0, 0, 1, 1
end

--- Interpola o pose `o` entre os keyframes a -> b (tabelas parciais).
local function blend(o, a, b, k)
    a, b = a or NEUTRAL, b or NEUTRAL
    o.ox = lerp(a.ox or 0, b.ox or 0, k)
    o.oy = lerp(a.oy or 0, b.oy or 0, k)
    o.rot = lerp(a.rot or 0, b.rot or 0, k)
    o.sx = lerp(a.sx or 1, b.sx or 1, k)
    o.sy = lerp(a.sy or 1, b.sy or 1, k)
end

local function attackPose(f, o)
    local m = f.move
    local p, t = m.pose, f.moveTime
    local su, ac = m.startup, math.max(m.active, 0.06)
    if t < su then
        blend(o, NEUTRAL, p.wind, util.easeOutCubic(clamp(t / su, 0, 1)))
    elseif t < su + ac then
        blend(o, p.wind, p.hit, util.easeOutCubic(clamp((t - su) / ac, 0, 1)))
    else
        local rec = math.max(m.recovery, 0.05)
        blend(o, p.hit, NEUTRAL, util.easeInOut(clamp((t - su - ac) / rec, 0, 1)))
    end
end

local function computePose(f, o)
    local t, st = f.animT, f.state
    reset(o)
    if st == "ko" then
        local k = util.easeOutCubic(clamp(f.stateTime / 0.5, 0, 1))
        o.rot = -k * 1.45
        o.oy = -k * (f.lieLift or 0)
        o.ox = -k * 10
    elseif st == "hurt" then
        local k = util.easeOutCubic(clamp(f.stateTime / 0.12, 0, 1))
        o.rot, o.ox, o.sy = -0.20 * k, -14 * k, 1 - 0.03 * k
    elseif st == "attack" and f.move then
        attackPose(f, o)
    elseif st == "block" then
        o.sy, o.sx, o.ox, o.rot = 0.91, 1.05, -8 - 6 * (f.blockFlash or 0) / 0.18, -0.05
    elseif st == "jump" then
        if f.vy < 0 then o.sy, o.sx = 1.05, 0.96 else o.sy, o.sx = 0.98, 1.02 end
        o.rot = clamp(f.vx * f.facing / 900, -0.15, 0.15)
    elseif st == "run" then
        local fwd, ph = util.sign(f.vx * f.facing), t * 15
        o.rot = 0.13 * fwd + math.sin(ph) * 0.02
        o.oy = -math.abs(math.sin(ph)) * 9
        o.sx, o.sy = 1.03, 1 + math.sin(ph * 2) * 0.015
    elseif st == "walk" then
        local fwd, ph = util.sign(f.vx * f.facing), t * 10
        o.rot = 0.04 * fwd + math.sin(ph) * 0.015
        o.oy = -math.abs(math.sin(ph)) * 5
        o.sx = 1 - math.sin(ph * 2) * 0.008
    elseif st == "win" then
        o.oy = -math.abs(math.sin(t * 5)) * 16
        o.rot = math.sin(t * 2.5) * 0.04
    else
        local b = math.sin(t * 3.0)
        o.sy, o.sx, o.rot = 1 + b * 0.012, 1 - b * 0.006, math.sin(t * 1.3) * 0.008
    end
    if f.landT and f.landT > 0 then
        local k = f.landT / 0.12
        o.sy, o.sx = o.sy * (1 - 0.10 * k), o.sx * (1 + 0.06 * k)
    end
    return o
end

function View.bodyHeight(def)
    return def.sprite.hitHeight or def.sprite.height * 0.92
end

-- ---------------------------------------------------------------------------
-- Escolha do quadro de animação (personagens com atlas)
-- ---------------------------------------------------------------------------

local function loopFrame(anim, t, speed)
    local n = #anim.frames
    return anim.frames[math.floor(t * anim.fps * (speed or 1)) % n + 1]
end

--- Quadro do golpe conforme a fase: preparação -> impacto -> recuperação.
local function attackFrame(f, anim)
    local frames = anim.frames
    local n = #frames
    if n == 1 then return frames[1] end
    local m, t = f.move, f.moveTime
    local su, ac, rc = m.startup, math.max(m.active, 0.06), m.recovery
    if t < su then return frames[1] end
    if n >= 3 then
        if t < su + ac then return frames[2] end
        return ((t - su - ac) / rc < 0.6) and frames[3] or frames[1]
    end
    return ((t - su) / (ac + rc) < 0.75) and frames[2] or frames[1]
end

--- Retorna o quadro (tabela do atlas), se a queda do KO deve ser girada proceduralmente e se a
--- animação procedural (balanço/inclinação) deve ser somada (animações de 1 quadro: andar, correr, parado).
local function pickFrame(f, atlas)
    local A, st = atlas.anims, f.state
    local idle = A.idle
    if st == "attack" and f.move and A[f.moveName] then
        return attackFrame(f, A[f.moveName])
    elseif st == "hurt" and A.hurt then
        local fr = A.hurt.frames
        if not f.grounded then return fr[#fr] end
        return (f.stateTime < 0.14) and fr[1] or fr[math.min(2, #fr)]
    elseif st == "ko" then
        if A.ko then
            local fr = A.ko.frames
            local n = #fr
            if f.grounded and f.stateTime > 0.2 then return fr[n] end
            if n >= 3 then return fr[(f.stateTime < 0.15) and 1 or 2] end
            if A.hurt then return A.hurt.frames[#A.hurt.frames] end
            return fr[1]
        end
        if A.hurt then return A.hurt.frames[#A.hurt.frames], true end
    elseif st == "block" then
        if f.blockFlash > 0 and A.blockhit then return A.blockhit.frames[1] end
        if A.block then
            local fr = A.block.frames
            return (f.stateTime < 0.1) and fr[1] or fr[math.min(2, #fr)]
        end
    elseif st == "jump" then
        local up, down = A.jump, A.fall
        if up then
            local fr = up.frames
            if f.vy < -200 then return fr[1] end
            if f.vy <= 200 then return fr[math.min(2, #fr)] end
            if down then return down.frames[math.min(2, #down.frames)] end
            return fr[math.min(3, #fr)]
        end
    elseif st == "run" and A.run then
        return loopFrame(A.run, f.animT), false, #A.run.frames == 1
    elseif st == "walk" and A.walk then
        return loopFrame(A.walk, f.animT), false, #A.walk.frames == 1
    elseif st == "win" and A.win then
        return A.win.frames[1]
    end
    return loopFrame(idle, f.animT), false, (st == "idle" or st == "block") and #idle.frames <= 2
end

-- ---------------------------------------------------------------------------
-- Silhueta de reserva (quando o PNG do personagem não existe)
-- ---------------------------------------------------------------------------
local function drawFallback(f, o)
    local c, s = f.color, f.secondary
    local k = f.def.sprite.height / 310
    love.graphics.push()
    love.graphics.translate(f.x + o.ox * f.facing, f.y + o.oy)
    love.graphics.rotate(o.rot * f.facing)
    love.graphics.scale(k * f.facing * o.sx, k * o.sy)
    love.graphics.translate(0, -157)
    love.graphics.setColor(c[1], c[2], c[3])
    love.graphics.polygon("fill", -35, 55, -75, 145, -35, 155, 0, 80)
    love.graphics.polygon("fill", 35, 55, 75, 145, 35, 155, 0, 80)
    love.graphics.polygon("fill", -45, -65, 45, -65, 55, 55, -55, 55)
    love.graphics.setColor(s[1], s[2], s[3])
    love.graphics.polygon("fill", -40, -55, 0, -30, 40, -55, 30, 10, -30, 10)
    local punch = (f.state == "attack") and 38 or 0
    love.graphics.setColor(c[1], c[2], c[3])
    love.graphics.polygon("fill", 45, -55, 75 + punch, -30, 95 + punch, 35, 65 + punch, 45, 35, -10)
    love.graphics.polygon("fill", -45, -55, -75, -30, -95, 35, -65, 45, -35, -10)
    love.graphics.circle("fill", 0, -95, 38)
    love.graphics.setColor(s[1], s[2], s[3])
    love.graphics.polygon("fill", -38, -105, -30, -135, 0, -150, 30, -135, 38, -105, 15, -115, -15, -115)
    love.graphics.setColor(1, 1, 1)
    love.graphics.rectangle("fill", -22, -100, 15, 5)
    love.graphics.rectangle("fill", 7, -100, 15, 5)
    love.graphics.pop()
end

-- ---------------------------------------------------------------------------
-- Efeitos ligados ao corpo
-- ---------------------------------------------------------------------------

local function drawSwoosh(f)
    local m = f.move
    if not m or m.projectile then return end
    local t, su, ac = f.moveTime, m.startup, m.active
    if t < su or t > su + ac + 0.08 then return end
    local k = (t - su) / (ac + 0.08)
    local H = f:hurtH()
    local reach = m.reach + (f.def.stats.reach or 0)
    local cy = f.y - H * (m.top + m.bottom) / 2
    local r = reach * 0.66
    local cx = f.x + f.facing * reach * 0.5
    local span = (f.moveName == "kick") and 1.15 or 0.85
    local sec = f.secondary
    local fade = Assets.atlases[f.def.id] and 0.55 or 1
    love.graphics.setBlendMode("add")
    love.graphics.setColor(sec[1], sec[2], sec[3], (1 - k) * 0.9 * fade)
    love.graphics.setLineWidth(12 * (1 - k) + 2)
    if f.facing > 0 then
        love.graphics.arc("line", "open", cx - r * 0.35, cy, r, -span, span)
    else
        love.graphics.arc("line", "open", cx + r * 0.35, cy, r, math.pi - span, math.pi + span)
    end
    love.graphics.setColor(1, 1, 1, (1 - k) * 0.6 * fade)
    love.graphics.setLineWidth(3)
    if f.facing > 0 then
        love.graphics.arc("line", "open", cx - r * 0.35, cy, r, -span * 0.9, span * 0.9)
    else
        love.graphics.arc("line", "open", cx + r * 0.35, cy, r, math.pi - span * 0.9, math.pi + span * 0.9)
    end
    love.graphics.setBlendMode("alpha")
end

local function drawBlockShield(f)
    if f.state ~= "block" then return end
    local H = f:hurtH()
    local flash = (f.blockFlash or 0) / 0.18
    local sec = f.secondary
    local cx, cy, r = f.x + f.facing * 22, f.y - H * 0.5, H * 0.62
    local a1, a2
    if f.facing > 0 then a1, a2 = -1.15, 1.15 else a1, a2 = math.pi - 1.15, math.pi + 1.15 end
    love.graphics.setBlendMode("add")
    love.graphics.setColor(sec[1], sec[2], sec[3], 0.16 + 0.35 * flash)
    love.graphics.arc("fill", "pie", cx, cy, r, a1, a2)
    love.graphics.setColor(1, 1, 1, 0.45 + 0.5 * flash)
    love.graphics.setLineWidth(3)
    love.graphics.arc("line", "open", cx, cy, r, a1, a2)
    love.graphics.setBlendMode("alpha")
end

local TAG_COLORS = {
    P1 = { 1.0, 0.82, 0.25 }, P2 = { 0.4, 0.85, 1.0 }, CPU = { 1.0, 0.42, 0.32 }, TREINO = { 0.6, 1.0, 0.6 },
}

local function drawTag(f)
    if not f.tag or f.tag == "" or f.state == "ko" then return end
    local c = TAG_COLORS[f.tag] or { 1, 1, 1 }
    local x = f.x
    local y = f.y - f:hurtH() - 30 + math.sin(f.animT * 4) * 3
    love.graphics.setColor(c[1], c[2], c[3], 0.95)
    love.graphics.polygon("fill", x - 9, y, x + 9, y, x, y + 11)
    love.graphics.setFont(Assets.fonts.small)
    love.graphics.printf(f.tag, x - 40, y - 20, 80, "center")
end

-- ---------------------------------------------------------------------------
-- API
-- ---------------------------------------------------------------------------

--- Desenha o lutador `f` (a mesma função serve para "bonecos" de pré-visualização).
--- @param opts table|nil { alpha = number, noTag = boolean, floorY = number, preview = boolean }
function View.draw(f, opts)
    opts = opts or {}
    local alpha = opts.alpha or 1
    local def = f.def
    local sp = def.sprite
    local img = Assets.images[def.id]
    local H = View.bodyHeight(def)
    local floorY = opts.floorY or Config.stage.floorY
    local lift = clamp((floorY - f.y) / 260, 0, 0.6)

    -- Sombra no chão
    love.graphics.setColor(0, 0, 0, 0.5 * alpha * (1 - lift))
    love.graphics.ellipse("fill", f.x, floorY + 4, (sp.height * 0.2) * (1 - lift * 0.5), 12 * (1 - lift * 0.5))

    -- Aura
    local c = f.color
    love.graphics.setBlendMode("add")
    local flash = f.hitFlash or 0
    Assets.drawGlow(f.x, f.y - H * 0.5, H * (0.75 + flash * 2), c, (0.26 + 0.06 * math.sin(f.animT * 3)) * alpha)
    love.graphics.setBlendMode("alpha")

    local o = computePose(f, pose)
    local atlas = (not opts.preview) and Assets.atlases[def.id] or nil

    if atlas then
        -- Sprite animado: o quadro já traz a pose; mantemos só squash de pouso, quique da vitória
        -- e a queda girada quando o personagem não tem quadro de KO próprio.
        local fr, spin, proc = pickFrame(f, atlas)
        if proc then
            o.ox = 0   -- quadro único: mantém balanço, inclinação e respiração procedurais
        elseif not (spin and f.state == "ko") and f.state ~= "win" then
            o.ox, o.oy, o.rot, o.sx, o.sy = 0, 0, 0, 1, 1
            if f.landT and f.landT > 0 then
                local k = f.landT / 0.12
                o.sy, o.sx = 1 - 0.10 * k, 1 + 0.06 * k
            end
        elseif f.state == "win" then
            o.ox, o.rot, o.sx, o.sy = 0, 0, 1, 1
        end
        f.lieLift = fr.w * 0.28
        local scale = sp.scale or 1
        local native = sp.facesRight and 1 or -1
        love.graphics.push()
        love.graphics.translate(f.x + o.ox * f.facing, f.y + o.oy)
        love.graphics.rotate(o.rot * f.facing)
        love.graphics.scale(o.sx * f.facing * native, o.sy)
        love.graphics.setColor(1, 1, 1, alpha)
        love.graphics.draw(atlas.image, fr.quad, 0, 0, 0, scale, scale, fr.px, fr.py)
        if flash > 0 then
            love.graphics.setBlendMode("add")
            love.graphics.setColor(1, 0.85, 0.8, math.min(1, flash / 0.14) * 0.8)
            love.graphics.draw(atlas.image, fr.quad, 0, 0, 0, scale, scale, fr.px, fr.py)
            love.graphics.setBlendMode("alpha")
        end
        love.graphics.pop()
    elseif not img then
        drawFallback(f, o)
    else
        local iw, ih = img:getDimensions()
        local scale = sp.height / ih
        f.lieLift = iw * scale * 0.28
        local native = sp.facesRight and 1 or -1
        love.graphics.push()
        love.graphics.translate(f.x + o.ox * f.facing, f.y + o.oy)
        love.graphics.rotate(o.rot * f.facing)
        love.graphics.scale(o.sx * f.facing * native, o.sy)
        love.graphics.setColor(1, 1, 1, alpha)
        love.graphics.draw(img, 0, 0, 0, scale, scale, iw * sp.pivotX, ih)
        if flash > 0 then
            love.graphics.setBlendMode("add")
            love.graphics.setColor(1, 0.85, 0.8, math.min(1, flash / 0.14) * 0.9)
            love.graphics.draw(img, 0, 0, 0, scale, scale, iw * sp.pivotX, ih)
            love.graphics.setBlendMode("alpha")
        end
        love.graphics.pop()
    end

    drawSwoosh(f)
    drawBlockShield(f)
    if not opts.noTag then drawTag(f) end
end

--- "Boneco" para telas de seleção/customização/menu (animação idle).
local puppet = { vx = 0, vy = 0, state = "idle", hitFlash = 0, blockFlash = 0, landT = 0, moveTime = 0,
    hurtH = function(self) return self.def.sprite.height * 0.92 end }

function View.drawPreview(def, colors, x, y, facing, t, opts)
    puppet.def, puppet.x, puppet.y, puppet.facing, puppet.animT = def, x, y, facing, t
    puppet.color, puppet.secondary = colors.color, colors.secondary
    puppet.tag = ""
    opts = opts or {}
    opts.floorY, opts.noTag, opts.preview = y, true, true
    View.draw(puppet, opts)
end

return View
