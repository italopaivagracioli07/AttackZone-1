--- Elenco de lutadores. Para adicionar um personagem, copie uma entrada,
--- coloque o PNG em assets/characters/ e ajuste os campos abaixo.
---
--- sprite.height   altura do personagem na tela (px, em 1280x720)
--- sprite.pivotX   posição horizontal do "centro do corpo" na imagem (0..1)
--- sprite.facesRight  true se a arte original olha para a direita
--- sprite.atlas    (opcional) atlas animado gerado por tools/build_atlas.py; sem ele o
---                 lutador usa só a arte estática com animação procedural
--- sprite.hitHeight (opcional) altura da hurtbox em batalha (padrão: height * 0.92)
--- sprite.portrait recorte do rosto (frações da imagem) usado nos HUDs
--- special.kind    visual do projétil: fireball | slash | spirit | wave
local Settings = require("src.core.settings")
local util = require("src.core.util")

local Roster = {}

Roster.list = {
    {
        id = "reddeath",
        name = "REDDEATH",
        title = "O Maior Assasino Do Mundo",
        description = "Aquele Que mata. Golpes pesados e explosivos.",
        color = { 0.92, 0.08, 0.05 },
        secondary = { 1.00, 0.55, 0.05 },
        stats = { maxHp = 130, power = 20, speed = 320, runSpeed = 470, reach = 0 },
        special = { name = "BOLA DE FOGO", kind = "fireball", speed = 640, radius = 34,
            damage = 1.0, cooldown = 1.5, height = 0.55, knockback = 300 },
        sprite = { file = "assets/characters/reddeath.png", atlas = "assets/characters/reddeath_atlas.lua", height = 310, pivotX = 0.502, facesRight = true,
            portrait = { x = 0.1869, y = 0, w = 0.6747, h = 0.2991 } },
        hurtW = 80,
    },
    {
        id = "razer",
        name = "RAZER",
        title = "O MEIO DRAGÃO NEGRO",
        description = "Antigo Humano, Agora se tornou um meio dragão negro artificial",
        color = { 0.62, 0.28, 0.95 },
        secondary = { 0.25, 0.90, 0.45 },
        stats = { maxHp = 120, power = 15, speed = 370, runSpeed = 540, reach = 24 },
        special = { name = "LÂMINA SOMBRIA", kind = "slash", speed = 860, radius = 22,
            damage = 0.85, cooldown = 0.95, height = 0.50, knockback = 260 },
        sprite = { file = "assets/characters/razer.png", atlas = "assets/characters/razer_atlas.lua", height = 292, pivotX = 0.541, facesRight = true,
            portrait = { x = 0.3491, y = 0, w = 0.409, h = 0.2987 } },
        hurtW = 92,
    },
    {
        id = "takyon",
        name = "TAKYON",
        title = "O SAMURAI DA CHAMA AZUL",
        description = "Mestre das lâminas. Alcance longo e cortes relâmpago devastadores.",
        color = { 0.25, 0.45, 1.00 },
        secondary = { 0.92, 0.25, 0.68 },
        stats = { maxHp = 110, power = 14, speed = 330, runSpeed = 490, reach = 30 },
        special = { name = "CORTE RELÂMPAGO", kind = "spirit", speed = 480, radius = 36,
            damage = 1.3, cooldown = 2.0, height = 0.50, knockback = 380 },
        sprite = { file = "assets/characters/takyon.png", atlas = "assets/characters/takyon_atlas.lua", height = 300, pivotX = 0.526, facesRight = true,
            portrait = { x = 0.3127, y = 0, w = 0.5074, h = 0.2991 } },
        hurtW = 84,
    },
    {
        id = "oceanking",
        name = "OCEAN KING",
        title = "O REI DAS MARÉS",
        description = "Lanças de gelo rasteiras que lançam o inimigo ao ar.",
        color = { 0.10, 0.60, 1.00 },
        secondary = { 1.00, 0.78, 0.20 },
        stats = { maxHp = 112, power = 20, speed = 350, runSpeed = 510, reach = 12 },
        special = { name = "LANÇA DE GELO", kind = "wave", speed = 600, radius = 30,
            damage = 1.0, cooldown = 1.5, height = 0.20, knockback = 260, launch = -430 },
        sprite = { file = "assets/characters/oceanking.png", atlas = "assets/characters/oceanking_atlas.lua", height = 245, hitHeight = 262, pivotX = 0.498, facesRight = true,
            portrait = { x = 0.2924, y = 0, w = 0.4128, h = 0.3 } },
        hurtW = 84,
    },
}

Roster.byId = {} -- tabela de acesso rápido por id
for i, def in ipairs(Roster.list) do
    def.index = i
    Roster.byId[def.id] = def
end

--- Escala usada nas barras de status da seleção.
Roster.maxStats = { maxHp = 250, power = 20, runSpeed = 560 }

--- Cores efetivas de um personagem (aplica a customização salva).
function Roster.colors(def)
    local custom = Settings.data.colors[def.id]
    return {
        color = custom and { custom[1], custom[2], custom[3] } or util.copyColor(def.color),
        secondary = util.copyColor(def.secondary),
    }
end

return Roster
