--- Cenários: a arena procedural (céu, piso em perspectiva, chamas) e mapas com imagem de fundo.
--- Use Stage.setTheme(id) para trocar de mapa; isso também ajusta Config.stage.floorY.
local Config = require("src.core.config")
local Assets = require("src.core.assets")
local Audio = require("src.core.audio")
local Stages = require("src.data.stages")
local util = require("src.core.util")

local Stage = { time = 0, theme = nil, ambient = {}, flash = 0, nextBolt = 5 }

local W, H = Config.width, Config.height
local ARENA_FLOOR_TOP = Stages.byId.arena.floorY - 46
local skyMesh, floorMesh, rampMesh

local function strip(rows)
    -- rows = { {y, {r,g,b}}, ... } -> malha de faixas verticais
    local v = {}
    for _, row in ipairs(rows) do
        local c = row[2]
        v[#v + 1] = { 0, row[1], 0, 0, c[1], c[2], c[3], 1 }
        v[#v + 1] = { W, row[1], 1, 0, c[1], c[2], c[3], 1 }
    end
    return love.graphics.newMesh(v, "strip", "static")
end

function Stage.init()
    skyMesh = strip({
        { 0, { 0.035, 0.0, 0.02 } },
        { ARENA_FLOOR_TOP * 0.55, { 0.20, 0.015, 0.04 } },
        { ARENA_FLOOR_TOP, { 0.42, 0.04, 0.05 } },
    })
    floorMesh = strip({
        { ARENA_FLOOR_TOP, { 0.26, 0.04, 0.05 } },
        { ARENA_FLOOR_TOP + 60, { 0.11, 0.015, 0.03 } },
        { H, { 0.03, 0.0, 0.01 } },
    })
    -- Rampa de alpha 0 -> 1 (de cima para baixo) em um retângulo unitário; a cor vem de setColor.
    rampMesh = love.graphics.newMesh({
        { 0, 0, 0, 0, 1, 1, 1, 0 }, { 1, 0, 1, 0, 1, 1, 1, 0 },
        { 0, 1, 0, 1, 1, 1, 1, 1 }, { 1, 1, 1, 1, 1, 1, 1, 1 },
    }, "strip", "static")
    Stage.setTheme("arena")
end

-- ---------------------------------------------------------------------------
-- Partículas de ambiente
-- ---------------------------------------------------------------------------

local ORANGE, YELLOW, RED = { 1, 0.35, 0.05 }, { 1, 0.85, 0.3 }, { 1, 0.08, 0.02 }

local function spawn(spec, anywhere)
    local p = { kind = spec.kind, color = spec.color, phase = math.random() * 6.28 }
    if spec.kind == "ember" then
        local life = util.rand(1.8, 4.2)
        p.x, p.y = math.random(0, W), anywhere and util.rand(H * 0.3, H) or H + 10
        p.vy, p.life, p.maxLife = -util.rand(35, 120), life, life
        p.size, p.hot = util.rand(5, 15), math.random() < 0.35
    elseif spec.kind == "petal" then
        p.x = anywhere and math.random(0, W) or W + 30
        p.y = anywhere and math.random(0, H) or util.rand(-40, H * 0.6)
        p.vx, p.vy = -util.rand(25, 70), util.rand(18, 55)
        p.size, p.rot, p.vr = util.rand(4, 8), math.random() * 6.28, util.rand(-2, 2)
    else -- firefly
        local life = util.rand(5, 11)
        p.x, p.y = math.random(0, W), util.rand(H * 0.2, H * 0.9)
        p.vx, p.vy = util.rand(-12, 12), util.rand(-10, 10)
        p.life, p.maxLife, p.size = life, life, util.rand(7, 15)
    end
    return p
end

local function respawn(list, i)
    local p = list[i]
    local spec = { kind = p.kind, color = p.color }
    list[i] = spawn(spec, false)
end

function Stage.setTheme(id)
    local t = Stages.resolve(id)
    Stage.theme = t
    Config.stage.floorY = t.floorY
    Stage.ambient = {}
    for _, spec in ipairs(t.ambient or {}) do
        for _ = 1, spec.count do Stage.ambient[#Stage.ambient + 1] = spawn(spec, true) end
    end
    Stage.flash = 0
    Stage.nextBolt = util.rand(2, 6)
end

function Stage.update(dt)
    Stage.time = Stage.time + dt
    local list = Stage.ambient
    for i = 1, #list do
        local p = list[i]
        if p.kind == "ember" then
            p.life = p.life - dt
            p.y = p.y + p.vy * dt
            p.x = p.x + math.sin(Stage.time * 2 + p.phase) * 18 * dt
            if p.life <= 0 then respawn(list, i) end
        elseif p.kind == "petal" then
            p.x = p.x + (p.vx + math.sin(Stage.time * 1.5 + p.phase) * 25) * dt
            p.y = p.y + p.vy * dt
            p.rot = p.rot + p.vr * dt
            if p.x < -40 or p.y > H + 40 then respawn(list, i) end
        else
            p.life = p.life - dt
            p.x = p.x + (p.vx + math.sin(Stage.time * 0.8 + p.phase) * 14) * dt
            p.y = p.y + (p.vy + math.cos(Stage.time * 0.7 + p.phase) * 12) * dt
            if p.life <= 0 then respawn(list, i) end
        end
    end
    local t = Stage.theme
    if t and t.lightning then
        Stage.nextBolt = Stage.nextBolt - dt
        if Stage.nextBolt <= 0 then
            Stage.flash = 1
            Stage.nextBolt = util.rand(4, 9)
            Audio.play("boom", 0.18, 0.4)
        end
        Stage.flash = math.max(0, Stage.flash - dt * 3.2)
    end
end

local function drawAmbient()
    local list = Stage.ambient
    -- pétalas/folhas (alpha normal)
    for i = 1, #list do
        local p = list[i]
        if p.kind == "petal" then
            local c = p.color or { 1, 1, 1 }
            love.graphics.push()
            love.graphics.translate(p.x, p.y)
            love.graphics.rotate(p.rot)
            love.graphics.setColor(c[1], c[2], c[3], 0.8)
            love.graphics.ellipse("fill", 0, 0, p.size, p.size * 0.45)
            love.graphics.pop()
        end
    end
    -- brasas e vaga-lumes (aditivo)
    love.graphics.setBlendMode("add")
    for i = 1, #list do
        local p = list[i]
        if p.kind == "ember" then
            local a = p.life / p.maxLife
            Assets.drawGlow(p.x, p.y, p.size * (0.5 + 0.5 * a), p.hot and YELLOW or (p.color or ORANGE), a * 0.85)
        elseif p.kind == "firefly" then
            local fade = math.min(1, p.life / 1.2, (p.maxLife - p.life) / 1.2)
            local blink = 0.55 + 0.45 * math.sin(Stage.time * 2.6 + p.phase * 3)
            Assets.drawGlow(p.x, p.y, p.size, p.color or YELLOW, 0.85 * blink * fade)
        end
    end
    love.graphics.setBlendMode("alpha")
end

-- ---------------------------------------------------------------------------
-- Arena procedural
-- ---------------------------------------------------------------------------

local function drawArenaBackdrop(t, noGlow)
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(skyMesh)

    -- Lua / sol rubro
    if not noGlow then
        love.graphics.setBlendMode("add")
        Assets.drawGlow(W / 2, 250, 460 + math.sin(t * 1.6) * 14, RED, 0.38)
        love.graphics.setBlendMode("alpha")
    end
    love.graphics.setColor(0.62, 0.035, 0.05, 0.9)
    love.graphics.circle("fill", W / 2, 250, 128)
    love.graphics.setColor(0.8, 0.09, 0.07, 0.35)
    love.graphics.circle("fill", W / 2 - 22, 232, 100)

    -- Montanhas distantes
    love.graphics.setColor(0.07, 0.0, 0.02, 1)
    love.graphics.polygon("fill", 0, ARENA_FLOOR_TOP, 0, 380, 120, 300, 230, 360, 360, 250, 470, 340,
        560, 400, 700, 330, 840, 270, 960, 350, 1080, 290, 1190, 360, 1280, 310, 1280, ARENA_FLOOR_TOP)

    -- Pilares do templo
    for _, px in ipairs({ 130, 1150 }) do
        love.graphics.setColor(0.05, 0.0, 0.015, 1)
        love.graphics.rectangle("fill", px - 38, 80, 76, ARENA_FLOOR_TOP - 80)
        love.graphics.rectangle("fill", px - 54, 70, 108, 28)
        love.graphics.rectangle("fill", px - 52, ARENA_FLOOR_TOP - 22, 104, 22)
        love.graphics.setBlendMode("add")
        love.graphics.setColor(1, 0.2, 0.05, 0.22)
        love.graphics.setLineWidth(2)
        love.graphics.line(px + 38, 98, px + 38, ARENA_FLOOR_TOP - 22)
        love.graphics.setBlendMode("alpha")
    end
end

local function drawArenaFloor(noGlow)
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(floorMesh)

    love.graphics.setBlendMode("add")
    love.graphics.setLineWidth(1)
    local vx, vy = W / 2, ARENA_FLOOR_TOP - 340
    for i = -12, 12 do
        local bx = W / 2 + i * 150
        -- na miniatura (noGlow) as linhas que saem da tela vazariam para fora do quadro
        if not noGlow or (bx >= 0 and bx <= W) then
            love.graphics.setColor(1, 0.25, 0.08, 0.09)
            love.graphics.line(vx + (bx - vx) * (ARENA_FLOOR_TOP - vy) / (H - vy), ARENA_FLOOR_TOP, bx, H)
        end
    end
    local y, step = ARENA_FLOOR_TOP, 10
    while y < H do
        love.graphics.setColor(1, 0.25, 0.08, 0.10)
        love.graphics.line(0, y, W, y)
        step = step * 1.35
        y = y + step
    end
    love.graphics.setColor(1, 0.3, 0.06, 0.8)
    love.graphics.setLineWidth(3)
    love.graphics.line(0, ARENA_FLOOR_TOP, W, ARENA_FLOOR_TOP)
    if not noGlow then Assets.drawGlow(W / 2, ARENA_FLOOR_TOP, 520, ORANGE, 0.16) end
    love.graphics.setBlendMode("alpha")
end

local function drawFlames(t, intensity)
    love.graphics.setBlendMode("add")
    local n = 30
    local step = W / n
    for i = 0, n do
        local x = i * step
        local h = (46 + 26 * math.sin(t * 3.1 + i * 1.7) + 18 * math.sin(t * 5.3 + i * 0.9)) * intensity
        love.graphics.setColor(ORANGE[1], ORANGE[2], ORANGE[3], 0.20)
        love.graphics.polygon("fill", x - 34, H, x + math.sin(t * 4 + i) * 10, H - h * 1.5, x + 34, H)
        love.graphics.setColor(YELLOW[1], YELLOW[2], YELLOW[3], 0.22)
        love.graphics.polygon("fill", x - 18, H, x + math.sin(t * 5 + i * 2) * 6, H - h, x + 18, H)
    end
    love.graphics.setColor(1, 0.1, 0.0, 0.16)
    love.graphics.rectangle("fill", 0, H - 110, W, 110)
    love.graphics.setBlendMode("alpha")
end

-- ---------------------------------------------------------------------------
-- Mapas com imagem
-- ---------------------------------------------------------------------------

--- Desenha a imagem cobrindo a tela, com leve deslocamento (parallax) conforme `focusX`.
local function drawImage(img, theme, focusX)
    local iw, ih = img:getDimensions()
    local s = math.max(W / iw, H / ih) * 1.06
    local pan = ((focusX or W / 2) - W / 2) * -(theme.parallax or 0)
    local sway = math.sin(Stage.time * 0.25) * 3
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(img, (W - iw * s) / 2 + pan + sway, (H - ih * s) / 2, 0, s, s)
end

local function drawRays(t)
    love.graphics.setBlendMode("add")
    for i = 0, 4 do
        local x = 330 + i * 160
        local a = 0.045 + 0.025 * math.sin(t * 0.6 + i * 1.7)
        for k = 1, 3 do
            local w = 120 - k * 28
            love.graphics.setColor(0.7, 1.0, 0.85, a * k * 0.5)
            love.graphics.polygon("fill", x - w * 0.3, -10, x + w * 0.3, -10, x + 150 + w * 0.8, 640, x + 150 - w * 0.8, 640)
        end
    end
    love.graphics.setBlendMode("alpha")
end

--- Escurece o chão sob os lutadores e as bordas (legibilidade do HUD e dos sprites).
local function drawShading(theme)
    local tint = theme.floorTint or { 0, 0, 0 }
    local fy = theme.floorY
    -- chão: rampa de transparente (acima dos pés) a escuro
    love.graphics.setColor(tint[1], tint[2], tint[3], 0.78)
    love.graphics.draw(rampMesh, 0, fy - 46, 0, W, H - (fy - 46))
    -- topo escurecido sob o HUD
    love.graphics.setColor(0, 0, 0, 0.55)
    love.graphics.draw(rampMesh, 0, 150, 0, W, -150)
end

--- Desenha o cenário atual. `intensity` controla a altura das chamas da arena;
--- `focusX` (ponto médio dos lutadores) move o fundo em parallax.
function Stage.draw(intensity, focusX)
    local theme = Stage.theme
    local img = Assets.stageImages[theme.id]
    if theme.image and img then
        drawImage(img, theme, focusX)
        if theme.rays then drawRays(Stage.time) end
        drawShading(theme)
        drawAmbient()
        if Stage.flash > 0 then
            love.graphics.setBlendMode("add")
            local a = Stage.flash * 0.32 * (0.65 + 0.35 * math.sin(Stage.time * 70))
            love.graphics.setColor(0.7, 0.6, 1.0, a)
            love.graphics.rectangle("fill", 0, 0, W, H)
            love.graphics.setBlendMode("alpha")
        end
    else
        drawArenaBackdrop(Stage.time)
        drawArenaFloor()
        drawAmbient()
        drawFlames(Stage.time, intensity or 1)
    end
end

--- Miniatura do cenário `id` no retângulo (x, y, w, h) para o seletor de mapas.
function Stage.drawThumbnail(id, x, y, w, h)
    local theme = Stages.byId[id]
    local img = theme and Assets.stageImages[id]
    love.graphics.setColor(1, 1, 1, 1)
    if img then
        local iw, ih = img:getDimensions()
        local s = math.max(w / iw, h / ih)
        love.graphics.draw(img, x + (w - iw * s) / 2, y + (h - ih * s) / 2, 0, s, s)
        return
    end
    -- arena procedural: versão reduzida (sem brilhos aditivos, que vazariam para fora do quadro)
    love.graphics.push()
    love.graphics.translate(x, y)
    love.graphics.scale(w / W, h / H)
    drawArenaBackdrop(0, true)
    drawArenaFloor(true)
    love.graphics.pop()
end

return Stage
