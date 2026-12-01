--- Opções do jogador, com persistência em disco (love.filesystem).
local Config = require("src.core.config")
local util = require("src.core.util")

local Settings = { data = util.deepCopy(Config.defaults) }
local FILE = "settings.lua"

local function serialize(v, depth)
    local t = type(v)
    if t == "number" then
        if v ~= v or v == math.huge or v == -math.huge then return "0" end
        return string.format("%.6g", v)
    elseif t == "boolean" then
        return tostring(v)
    elseif t == "string" then
        return string.format("%q", v)
    elseif t == "table" then
        local keys = {}
        for k in pairs(v) do keys[#keys + 1] = k end
        table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
        local pad = string.rep("  ", depth + 1)
        local parts = {}
        for _, k in ipairs(keys) do
            local key
            if type(k) == "string" and k:match("^[%a_][%w_]*$") then
                key = k
            else
                key = "[" .. serialize(k, 0) .. "]"
            end
            parts[#parts + 1] = pad .. key .. " = " .. serialize(v[k], depth + 1) .. ","
        end
        if #parts == 0 then return "{}" end
        return "{\n" .. table.concat(parts, "\n") .. "\n" .. string.rep("  ", depth) .. "}"
    end
    return "nil"
end

local function isNumber(v) return type(v) == "number" and v == v end

--- Copia somente valores válidos (mesmo tipo do padrão) para `data`.
local function sanitize(data, loaded)
    for key, default in pairs(Config.defaults) do
        local value = loaded[key]
        if key == "colors" then
            if type(value) == "table" then
                for id, c in pairs(value) do
                    if type(id) == "string" and type(c) == "table"
                        and isNumber(c[1]) and isNumber(c[2]) and isNumber(c[3]) then
                        data.colors[id] = {
                            util.clamp(c[1], 0, 1), util.clamp(c[2], 0, 1), util.clamp(c[3], 0, 1),
                        }
                    end
                end
            end
        elseif type(value) == type(default) and (type(value) ~= "number" or isNumber(value)) then
            data[key] = value
        end
    end
    data.volume = util.clamp(data.volume, 0, 1)
    data.difficulty = util.clamp(math.floor(data.difficulty), 1, #Config.difficultyNames)
    data.roundsToWin = util.clamp(math.floor(data.roundsToWin), 1, 3)
end

function Settings.load()
    local data = util.deepCopy(Config.defaults)
    if love.filesystem.getInfo(FILE) then
        local ok, chunk = pcall(love.filesystem.load, FILE)
        if ok and chunk then
            local ran, loaded = pcall(chunk)
            if ran and type(loaded) == "table" then sanitize(data, loaded) end
        end
    end
    Settings.data = data
end

function Settings.save()
    local ok, err = pcall(love.filesystem.write, FILE, "return " .. serialize(Settings.data, 0) .. "\n")
    if not ok then print("[settings] falha ao salvar: " .. tostring(err)) end
end

return Settings
