--- Funções utilitárias puras, sem dependência do resto do jogo.
local util = {}

util.unpack = table.unpack or unpack

function util.clamp(v, lo, hi) -- retorna v limitado a [lo, hi] 
    if v < lo then return lo elseif v > hi then return hi end
    return v
end

function util.lerp(a, b, t) return a + (b - a) * t end

function util.sign(v)
    if v > 0 then return 1 elseif v < 0 then return -1 end
    return 0
end

--- Move `v` em direção a `target` no máximo `delta` (delta >= 0).
function util.approach(v, target, delta)
    if v < target then return math.min(v + delta, target) end
    return math.max(v - delta, target)
end

function util.round(v) return math.floor(v + 0.5) end
function util.rand(a, b) return a + math.random() * (b - a) end
function util.pick(list) return list[math.random(#list)] end

function util.pointInRect(px, py, x, y, w, h)
    return px >= x and px <= x + w and py >= y and py <= y + h
end

function util.overlap(a, b)
    return a.x < b.x + b.w and b.x < a.x + a.w and a.y < b.y + b.h and b.y < a.y + a.h
end

function util.circleRect(cx, cy, r, rect)
    local nx = util.clamp(cx, rect.x, rect.x + rect.w)
    local ny = util.clamp(cy, rect.y, rect.y + rect.h)
    local dx, dy = cx - nx, cy - ny
    return dx * dx + dy * dy <= r * r
end

-- Curvas de easing (t em 0..1)
function util.easeOutCubic(t) local u = 1 - t; return 1 - u * u * u end
function util.easeInOut(t) return t * t * (3 - 2 * t) end
function util.easeOutBack(t)
    local c1 = 1.70158
    local c3 = c1 + 1
    local u = t - 1
    return 1 + c3 * u * u * u + c1 * u * u
end

function util.copyColor(c) return { c[1], c[2], c[3], c[4] } end

function util.mixColor(a, b, t)
    return { util.lerp(a[1], b[1], t), util.lerp(a[2], b[2], t), util.lerp(a[3], b[3], t) }
end

function util.deepCopy(v)
    if type(v) ~= "table" then return v end
    local out = {}
    for k, x in pairs(v) do out[k] = util.deepCopy(x) end
    return out
end

--- love.graphics.setColor aceitando uma tabela de cor e alpha opcional.
function util.setColor(c, a)
    love.graphics.setColor(c[1], c[2], c[3], a or c[4] or 1)
end

return util
