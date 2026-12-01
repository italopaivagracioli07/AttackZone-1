--- Tabela de golpes. Tempos em segundos; `damage` é multiplicador da força do lutador.
---
--- startup/active/recovery  fases do golpe (o hitbox só existe na fase active)
--- reach                    alcance a partir do centro do lutador (+ stats.reach)
--- top/bottom               faixa vertical do hitbox, em fração da altura do corpo
--- cancels                  golpes que podem cancelar este após acertar (combos)
--- pose                     keyframes visuais usados pelo FighterView
return {
    punch = {
        startup = 0.07, active = 0.09, recovery = 0.17,
        damage = 0.62, reach = 100, top = 0.86, bottom = 0.40,
        hitstun = 0.30, blockstun = 0.17, knockback = 230, pushOnBlock = 170,
        lunge = 420, shake = 4, hitstop = 0.05,
        sound = "whoosh", hitSound = "punch",
        cancels = { "kick", "special" },
        pose = {
            wind = { ox = -10, rot = -0.10, sy = 0.97 },
            hit = { ox = 30, rot = 0.16, sx = 1.04, sy = 0.98 },
        },
    },
    kick = {
        startup = 0.15, active = 0.11, recovery = 0.30,
        damage = 0.95, reach = 130, top = 0.68, bottom = 0.05,
        hitstun = 0.40, blockstun = 0.22, knockback = 420, pushOnBlock = 230, launch = -330,
        lunge = 560, shake = 8, hitstop = 0.08,
        sound = "whoosh", hitSound = "kick",
        cancels = { "special" },
        pose = {
            wind = { ox = -8, rot = -0.04, sy = 0.96 },
            hit = { ox = 26, rot = -0.26, oy = -10, sx = 1.03 },
        },
    },
    special = {
        projectile = true,
        startup = 0.20, active = 0.08, recovery = 0.26,
        lunge = 0, sound = "special",
        pose = {
            wind = { ox = -14, rot = -0.08, sy = 0.90 },
            hit = { ox = 18, rot = 0.12, sx = 1.06, sy = 1.02 },
        },
    },
}
