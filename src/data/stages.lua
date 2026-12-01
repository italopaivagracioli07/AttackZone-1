--- Cenários jogáveis. Para adicionar um mapa, coloque a imagem (16:9) em assets/stages/ e
--- acrescente uma entrada aqui.
---
--- floorY     Y dos pés dos lutadores neste mapa (alinha o chão da imagem com a luta)
--- image      imagem de fundo; sem ela o cenário é procedural (ver stage.lua)
--- parallax   quanto o fundo desliza com a câmera (px por px de deslocamento dos lutadores)
--- floorTint  cor do "chão" escuro desenhado sob os lutadores nos mapas com imagem
--- rays       feixes de luz animados;  lightning  relâmpagos esporádicos
--- ambient    partículas de ambiente: kind = ember | petal | firefly
local Stages = {}

Stages.list = {
    {
        id = "arena",
        name = "ARENA DAS CHAMAS",
        description = "Um coliseu em brasa sob uma lua rubra.",
        floorY = 590,
        ambient = { { kind = "ember", count = 70 } },
    },
    {
        id = "ruinas",
        name = "SANTUÁRIO EM RUÍNAS",
        description = "Runas azuis, tempestade e pétalas ao luar.",
        image = "assets/stages/ruinas.jpg",
        floorY = 612,
        parallax = 0.035,
        floorTint = { 0.05, 0.03, 0.14 },
        lightning = true,
        ambient = {
            { kind = "petal", count = 34, color = { 0.78, 0.55, 1.0 } },
            { kind = "firefly", count = 18, color = { 0.55, 0.65, 1.0 } },
        },
    },
    {
        id = "floresta",
        name = "FLORESTA ANTIGA",
        description = "Raízes milenares e ruínas cobertas de musgo.",
        image = "assets/stages/floresta.jpg",
        floorY = 598,
        parallax = 0.03,
        floorTint = { 0.02, 0.07, 0.05 },
        rays = true,
        ambient = {
            { kind = "firefly", count = 36, color = { 0.75, 1.0, 0.6 } },
            { kind = "petal", count = 12, color = { 0.95, 0.55, 0.2 } },
        },
    },
}

Stages.byId = {}
for i, s in ipairs(Stages.list) do
    s.index = i
    Stages.byId[s.id] = s
end

Stages.RANDOM = "random"

--- Resolve um id (aceita "random") para uma definição de cenário.
function Stages.resolve(id)
    if id == Stages.RANDOM then return Stages.list[math.random(#Stages.list)] end
    return Stages.byId[id] or Stages.list[1]
end

return Stages
