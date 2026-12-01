-- Configuração da janela e dos módulos do LÖVE.
function love.conf(t)
    t.identity = "attack_zone"          -- pasta de saves (settings.lua)
    t.version = "11.5"
    t.console = false

    t.window.title = "ATTACK ZONE"
    t.window.width = 1280
    t.window.height = 720
    t.window.minwidth = 960
    t.window.minheight = 540
    t.window.resizable = true
    t.window.vsync = 1
    t.window.msaa = 4

    t.modules.physics = false
    t.modules.video = false
    t.modules.touch = false
    t.modules.joystick = false
end
