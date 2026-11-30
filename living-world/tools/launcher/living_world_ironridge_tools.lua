#version 2

local allowedTool="sledge"
local priorTools={}
local scanIn=0
local scope="level.thunderbuddies.livingworld."

function server.init()
    SetBool(scope.."tools_adapter",true)
end

function server.tick(dt)
    if GetMaxPlayers()~=1 or GetBool(scope.."tools_managed") then return end
    scanIn=scanIn-dt
    if scanIn<=0 then
        scanIn=.2
        for _,tool in ipairs(ListKeys("game.tool")) do
            local enabled=IsToolEnabled(tool,0)
            if priorTools[tool]==nil then priorTools[tool]=enabled end
            local allowed=tool==allowedTool
            if enabled~=allowed then SetToolEnabled(tool,allowed,0) end
        end
    end
    if GetPlayerVehicle(0)==0 and GetPlayerTool(0)~=allowedTool then
        SetPlayerTool(allowedTool,0)
    end
end

function server.destroy()
    for tool,enabled in pairs(priorTools) do
        SetToolEnabled(tool,enabled,0)
    end
end
