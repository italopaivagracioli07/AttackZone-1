--- Efeitos sonoros gerados proceduralmente (nenhum arquivo de áudio necessário).
local Settings = require("src.core.settings")

local Audio = { sources = {}, enabled = false }

local RATE = 22050
local TAU = math.pi * 2
local function noise() return math.random() * 2 - 1 end

--- Seno com frequência variando linearmente de f0 a f1 ao longo de `dur`.
local function chirp(t, dur, f0, f1)
    return math.sin(TAU * (f0 * t + (f1 - f0) * t * t / (2 * dur)))
end

-- [nome] = { duração, função(t, k) -> amostra }, k = progresso 0..1
local recipes = {
    punch = { 0.11, function(t, k) return (noise() * 0.55 + chirp(t, 0.11, 190, 90) * 0.9) * (1 - k) ^ 2 end },
    kick = { 0.17, function(t, k) return (noise() * 0.5 + chirp(t, 0.17, 150, 60) * 1.0) * (1 - k) ^ 2 end },
    whoosh = { 0.15, function(t, k) return noise() * math.sin(k * math.pi) * 0.28 end },
    block = { 0.13, function(t, k) return (chirp(t, 0.13, 520, 380) * 0.5 + noise() * 0.3) * (1 - k) ^ 3 end },
    special = { 0.40, function(t, k)
        return (chirp(t, 0.4, 180, 700) * 0.45 + noise() * 0.2 * (1 - k)) * math.sin(k * math.pi) ^ 0.5
    end },
    boom = { 0.38, function(t, k) return (noise() * 0.7 + chirp(t, 0.38, 110, 40) * 0.9) * (1 - k) ^ 2 end },
    jump = { 0.13, function(t, k) return chirp(t, 0.13, 260, 620) * 0.3 * (1 - k) end },
    land = { 0.09, function(t, k) return (noise() * 0.4 + chirp(t, 0.09, 90, 50) * 0.6) * (1 - k) ^ 2 end },
    ko = { 0.85, function(t, k) return (chirp(t, 0.85, 320, 40) * 0.7 + noise() * 0.35 * (1 - k)) * (1 - k) end },
    bell = { 0.8, function(t, k)
        return (math.sin(TAU * 660 * t) * 0.5 + math.sin(TAU * 1320 * t) * 0.25 + math.sin(TAU * 1980 * t) * 0.1) * (1 - k) ^ 2
    end },
    fight = { 0.45, function(t, k)
        return (chirp(t, 0.45, 220, 440) * 0.5 + noise() * 0.15) * math.sin(math.min(1, k * 1.4) * math.pi * 0.5) * (1 - k * 0.7)
    end },
    blip = { 0.05, function(t, k) return (t * 880 % 1 < 0.5 and 0.18 or -0.18) * (1 - k) end },
    confirm = { 0.13, function(t, k)
        local f = k < 0.45 and 660 or 990
        return (t * f % 1 < 0.5 and 0.2 or -0.2) * (1 - k)
    end },
}

local function build(recipe)
    local dur, fn = recipe[1], recipe[2]
    local n = math.floor(RATE * dur)
    local data = love.sound.newSoundData(n, RATE, 16, 1)
    for i = 0, n - 1 do
        local s = fn(i / RATE, i / n)
        if s > 1 then s = 1 elseif s < -1 then s = -1 end
        data:setSample(i, s)
    end
    return love.audio.newSource(data, "static")
end

function Audio.init()
    local ok = pcall(function()
        for name, recipe in pairs(recipes) do
            Audio.sources[name] = build(recipe)
        end
    end)
    Audio.enabled = ok
    if not ok then print("[audio] áudio indisponível; seguindo sem som") end
end

function Audio.play(name, volume, pitch)
    if not Audio.enabled then return end
    local base = Audio.sources[name]
    local vol = Settings.data.volume
    if not base or vol <= 0 then return end
    local ok = pcall(function()
        local s = base:clone()
        s:setVolume(vol * (volume or 1))
        s:setPitch(pitch or (0.94 + math.random() * 0.12))
        s:play()
    end)
    if not ok then Audio.enabled = false end
end

return Audio
