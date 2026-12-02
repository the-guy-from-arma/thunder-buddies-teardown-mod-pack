server,client,shared={},{},{}
local players={1,2}
local registry={['game.tool.sledge.name']='Sledgehammer',['game.tool.gun.name']='Gun'}
local inventory={}
local equipped={}
local ammo={}
local vehicles={}
local pressed,held={},{}
local host,localPlayer,device=1,1,1

function GetString(key) return registry[key] or '' end
function SetString(key,value) registry[key]=value end
function SetBool(key,value) registry[key]=value end
function GetBool(key) return registry[key]==true end
function HasFile() return false end
function ListKeys(key)
    local children={}
    for full in pairs(registry) do
        if full:sub(1,#key+1)==key..'.' then
            children[full:sub(#key+2):match('^[^.]+')]=true
        end
    end
    local result={}
    for child in pairs(children) do result[#result+1]=child end
    table.sort(result)
    return result
end
function HasKey(key) return registry[key]~=nil or #ListKeys(key)>0 end
function ClearKey(key)
    registry[key]=nil
    for _,child in ipairs(ListKeys(key)) do ClearKey(key..'.'..child) end
end
function GetAllPlayers() return players end
function IsPlayerValid(player)
    for _,id in ipairs(players) do if id==player then return true end end
    return false
end
function IsPlayerHost(player) return player==host end
function GetPlayerName(player) return 'Worker '..player end
function GetPlayerVehicle(player) return vehicles[player or localPlayer] or 0 end
function GetLocalPlayer() return localPlayer end
function GetTime() return 5 end
function IsMultiplayer() return true end
function LastInputDevice() return device end
function InputPressed(key) return pressed[key] or false end
function InputDown(key) return held[key] or false end
function PauseMenuButton() return false end
function IsHandleValid(handle) return handle>0 end
function IsToolEnabled(id,player)
    return inventory[player] and inventory[player][id]==true or false
end
function SetToolEnabled(id,enabled,player)
    inventory[player]=inventory[player] or {}
    inventory[player][id]=enabled
end
function GetPlayerTool(player) return equipped[player] or '' end
function SetPlayerTool(id,player) equipped[player]=id end
function GetToolAmmo(id,player) return (ammo[player] or {})[id] or 0 end
function SetToolAmmo(id,amount,player)
    ammo[player]=ammo[player] or {}
    ammo[player][id]=amount
end
function ServerCall() end
function ClientCall() end
