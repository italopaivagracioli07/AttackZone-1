--- Fontes, texturas e imagens dos personagens.
local Assets = { fonts = {}, images = {}, quads = {}, atlases = {}, stageImages = {}, glow = nil }

local function makeFont(size)
    local f = love.graphics.newFont(size)
    f:setFilter("linear", "linear")
    return f
end

--- Textura de brilho radial (branca, alpha decrescente) usada em auras e partículas.
local function makeGlow()
    local size = 128
    local data = love.image.newImageData(size, size)
    local half = (size - 1) / 2
    data:mapPixel(function(x, y)
        local dx, dy = (x - half) / (half + 1), (y - half) / (half + 1)
        local d = math.sqrt(dx * dx + dy * dy)
        local a = math.max(0, 1 - d)
        return 1, 1, 1, a * a
    end)
    local img = love.graphics.newImage(data)
    img:setFilter("linear", "linear")
    return img
end

--- Carrega um atlas de animação (PNG + tabela Lua gerada por tools/build_atlas.py).
--- Resultado: { image, anims = { nome = { fps, frames = { {quad,w,h,px,py} } } }, projectile = {quad,w,h} }
local function loadAtlas(path)
    if not love.filesystem.getInfo(path) then return nil end
    local ok, chunk = pcall(love.filesystem.load, path)
    if not ok or not chunk then return nil end
    local ran, data = pcall(chunk)
    if not ran or type(data) ~= "table" then return nil end
    local ok2, image = pcall(love.graphics.newImage, data.image)
    if not ok2 then return nil end
    image:setFilter("linear", "linear")
    local iw, ih = image:getDimensions()
    local function quad(fr)
        return { quad = love.graphics.newQuad(fr.x, fr.y, fr.w, fr.h, iw, ih), w = fr.w, h = fr.h, px = fr.px, py = fr.py }
    end
    local atlas = { image = image, anims = {} }
    for name, anim in pairs(data.anims) do
        local frames = {}
        for i, fr in ipairs(anim.frames) do frames[i] = quad(fr) end
        atlas.anims[name] = { fps = anim.fps, frames = frames }
    end
    if data.projectile then atlas.projectile = quad(data.projectile) end
    return atlas
end

function Assets.load(roster) -- carrega imagens e atlas de todos os personagens do Roster
    Assets.fonts = {
        huge = makeFont(110),
        title = makeFont(68),
        h1 = makeFont(40),
        h2 = makeFont(28),
        body = makeFont(22),
        small = makeFont(16),
        tiny = makeFont(13),
        hit = makeFont(34),
    }
    Assets.glow = makeGlow()

    for _, def in ipairs(roster.list) do
        local sp = def.sprite
        if sp and sp.file and love.filesystem.getInfo(sp.file) then
            local ok, img = pcall(love.graphics.newImage, sp.file, { mipmaps = true })
            if ok then
                img:setFilter("linear", "linear")
                pcall(img.setMipmapFilter, img, "linear", 0)
                Assets.images[def.id] = img
                local pr = sp.portrait
                if pr then
                    local iw, ih = img:getDimensions()
                    Assets.quads[def.id] = love.graphics.newQuad(pr.x * iw, pr.y * ih, pr.w * iw, pr.h * ih, iw, ih)
                end
            else
                print("[assets] falha ao carregar " .. sp.file)
            end
        else
            print("[assets] sprite não encontrado para " .. def.id .. " (usando silhueta)")
        end
        if sp and sp.atlas then
            Assets.atlases[def.id] = loadAtlas(sp.atlas)
            if not Assets.atlases[def.id] then
                print("[assets] atlas indisponível para " .. def.id .. " (usando arte estática)")
            end
        end
    end
end

--- Carrega as imagens de fundo dos cenários (os procedurais não têm imagem).
function Assets.loadStages(stages)
    for _, st in ipairs(stages.list) do
        if st.image and love.filesystem.getInfo(st.image) then
            local ok, img = pcall(love.graphics.newImage, st.image, { mipmaps = true })
            if ok then
                img:setFilter("linear", "linear")
                pcall(img.setMipmapFilter, img, "linear", 0)
                Assets.stageImages[st.id] = img
            else
                print("[assets] falha ao carregar " .. st.image)
            end
        elseif st.image then
            print("[assets] cenário não encontrado: " .. st.image)
        end
    end
end

--- Desenha um brilho radial aditivo. O blend mode precisa ser "add" no chamador.
function Assets.drawGlow(x, y, radius, color, alpha)
    local g = Assets.glow
    local s = radius * 2 / g:getWidth()
    love.graphics.setColor(color[1], color[2], color[3], alpha)
    love.graphics.draw(g, x, y, 0, s, s, g:getWidth() / 2, g:getHeight() / 2)
end

return Assets
