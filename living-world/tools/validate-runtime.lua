local prefix = "mod/"

local function source(path, active)
    assert(not active[path], "Circular include: " .. path)
    active[path] = true
    local lines = {}
    for line in io.lines(prefix .. path) do
        local include = line:match('^#include "([^\"]+)"%s*$')
        if include then
            assert(not include:match("^MOD/"), "Use a relative Lua include: " .. include)
            assert(not include:find("..",1,true), "Include outside the mod: " .. include)
            lines[#lines+1] = source(include,active)
        elseif not line:match("^#version %d+%s*$") then
            lines[#lines+1] = line
        end
    end
    active[path] = nil
    return table.concat(lines,"\n")
end

local runtime = assert((loadstring or load)(source("main.lua",{}), "@mod/main.lua"))
print("PASS: Teardown runtime and relative includes compile")

local function checkSpawn(level, path, multiplayer, expected)
    local flags, writes = {}, 0
    function GetString(key)
        if key == "game.levelid" then return level end
        if key == "game.levelpath" then return path end
        return ""
    end
    function GetBool(key) return flags[key] == true end
    function SetBool(key, value, sync)
        flags[key] = value
        if key == "level.spawn" then
            assert(sync == true)
            writes = writes + 1
        end
    end
    function IsMultiplayer() return multiplayer end
    function GetPlayerVehicle() return 0 end
    function GetPlayerTransform() return {pos={0,0,0}} end
    function HasKey() return false end
    function ListKeys() return {} end
    function FindBodies() return {} end
    function FindShapes() return {} end
    function GetEnvironmentProperty() end
    function GetPostProcessingProperty() end
    server, client, shared = {}, {}, {}
    runtime()
    LivingWorld.Buildings.index = function() return {} end
    LivingWorld.Buildings.aim = function() end
    LivingWorld.Tools.apply = function() end
    LivingWorld.Winter.step = function() end
    server.init()
    assert(not GetBool("level.spawn"))
    server.tick(.01)
    server.tick(.01)
    assert(GetBool("level.spawn") == expected and writes == (expected and 1 or 0),
        "Unexpected spawn access for " .. level .. " / " .. path)
end

checkSpawn("local-thunder-buddies-moonrise-district", "MOD/BeforeLite.xml", false, true)
checkSpawn("local-thunder-buddies-ironridge", "MOD/level.xml", false, true)
checkSpawn("local-thunder-buddies-moonrise-district", "MOD/main.xml", false, false)
checkSpawn("local-thunder-buddies-moonrise-district", "MOD/BeforeLite.xml", true, false)
checkSpawn("steam-2414398387", "MOD/city.xml", false, false)
checkSpawn("local-thunder-buddies-sokol-village", "MOD/map/christmas.xml", false, true)
checkSpawn("local-thunder-buddies-sokol-village", "MOD/map/hunted.xml", false, false)
checkSpawn("local-thunder-buddies-sosnowo-village", "MOD/sosnowo.xml", false, true)
checkSpawn("local-thunder-buddies-siberian-village", "MOD/siberian.xml", false, false)
print("PASS: native Spawn in Living World worksites, with setup, multiplayer and original maps excluded")
