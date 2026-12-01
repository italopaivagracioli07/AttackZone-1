--- Constantes globais e valores padrão. Ajuste o balanceamento aqui.
local Config = {}

Config.title = "ATTACK ZONE"
Config.version = "0.5"

-- Resolução virtual: todo o jogo é desenhado em 1280x720 e escalado à janela.
Config.width = 1280
Config.height = 720

Config.stage = {
    floorY = 590,     -- Y dos pés dos lutadores (Stage.setTheme ajusta conforme o mapa)
    left = 80,        -- limites horizontais da arena
    right = 1200,
}

Config.physics = {
    gravity = 2300,
    jump = 860,
    accel = 5200,
    airAccel = 2200,
    friction = 4200,
}

Config.fighter = {
    hurtW = 84,
    runBackPenalty = 0.85,   -- andar de costas é mais lento
}

Config.combat = {
    chip = 0.20,             -- fração do dano que atravessa o bloqueio
    comboWindow = 0.0,
}

Config.timing = {
    introRound = 1.5,
    introFight = 0.9,
    koSlowmo = 1.7,
    koScale = 0.28,
    timeoverDelay = 1.3,
    roundEnd = 2.3,
}

Config.palette = {
    { 1.00, 0.12, 0.03 }, -- vermelho fogo
    { 0.10, 0.75, 0.35 }, -- verde esmeralda
    { 0.10, 0.55, 1.00 }, -- azul elétrico
    { 0.75, 0.25, 1.00 }, -- roxo sombrio
    { 1.00, 0.75, 0.15 }, -- dourado
    { 0.90, 0.90, 0.95 }, -- prata
    { 1.00, 0.30, 0.65 }, -- rosa neon
    { 0.10, 0.90, 0.90 }, -- ciano
}

Config.difficultyNames = { "FÁCIL", "NORMAL", "DIFÍCIL" }
Config.roundTimes = { 30, 60, 99, 0 } -- 0 = sem limite

--- Valores padrão salvos em settings.lua
Config.defaults = {
    fullscreen = false,
    screenShake = true,
    volume = 0.7,
    difficulty = 2,
    roundsToWin = 2,
    roundTime = 99,
    showFps = false,
    stage = "arena",       -- último cenário escolhido (id ou "random")
    colors = {},            -- cores personalizadas por personagem: colors[id] = {r,g,b}
}

return Config
