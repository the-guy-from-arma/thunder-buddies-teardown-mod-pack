-- Run with Lua 5.1 from this folder, or use a Lua runtime and execute main.lua without the #version line first.
local function loadWeather()
    local file = assert(io.open("main.lua"))
    local source = file:read("*a")
    file:close()
    assert((loadstring or load)(source:gsub("^#version 2", "")))()
end

server,client,shared = {},{},{}
local issuedKey, writes, blasts, fires = nil, {}, 0, {}
local registry = {["game.fire.maxcount"]=100,["game.fire.spread"]=3}
local localPlayer = 1
local aimMaterial, otherMaterial = "wood", "wood"
local ignitionWorks, saturated = true, false
local spawnedAt
local baseline = {
    rain={.15}, wetness={.12}, wind={1,0,0}, skybox={"day.dds"}, skyboxbrightness={.65},
    fogColor={.35,.45,.55}, fogParams={4,240,1,1.2}, sunBrightness={2}, ambience={"outdoor/wind.ogg"}
}
unpack = unpack or table.unpack
math.atan2 = math.atan2 or math.atan
function GetEnvironmentProperty(key) return unpack(baseline[key]) end
function SetEnvironmentProperty(key,...) writes[key]={...} end
function IsPlayerValid(p) return p==1 or p==2 end
function IsPlayerHost(p) return p==1 end
function GetAllPlayers() return {1,2} end
function GetLocalPlayer() return localPlayer end
function InputPressed() return false end
function PauseMenuButton() return false end
function ClientCall(p,fn,key)
    assert(p==1 and fn=="client.weatherKey")
    issuedKey=key
end
function Vec(x,y,z) return {x or 0,y or 0,z or 0} end
function VecAdd(a,b) return Vec(a[1]+b[1],a[2]+b[2],a[3]+b[3]) end
function VecScale(a,b) return Vec(a[1]*b,a[2]*b,a[3]*b) end
function VecSub(a,b) return VecAdd(a,VecScale(b,-1)) end
function VecLength(a) return math.sqrt(a[1]^2+a[2]^2+a[3]^2) end
function VecNormalize(a) return VecLength(a)==0 and Vec() or VecScale(a,1/VecLength(a)) end
function GetPlayerPos() return Vec() end
function GetPlayerCameraTransform() return {pos=Vec(0,2,0)} end
function TransformToParentVec(_,a) return a end
function TransformToParentPoint(_,a) return VecAdd(a,shared.weather.center) end
function QueryRejectPlayer() end
function QueryRaycast(_,dir)
    if dir[2]==-1 then return true,8,Vec(0,1,0),12 end
    return true,15,Vec(0,0,1),11
end
function QueryRequire() end
function QueryAabbBodies() return {10,11,12} end
function IsBodyDynamic() return true end
function GetBodyPlayer(body) return body==10 and 1 or 0 end
function GetBodyVehicle(body) return body==11 and 1 or 0 end
function GetBodyMass() return 45 end
function GetBodyTransform() return {} end
function GetBodyCenterOfMass() return Vec(1,0,1) end
function GetBodyVelocity() return Vec() end
function ApplyBodyImpulse(body) assert(body==12); blasts=blasts+1 end
function GetFireCount() return saturated and 10000 or #fires end
function QueryClosestFire(point,radius)
    for _,fire in ipairs(fires) do
        if VecLength(VecSub(point,fire))<=radius then return true,fire end
    end
    return false
end
function GetShapeMaterialAtPosition(shape) return shape==11 and aimMaterial or otherMaterial end
function IsPointInWater() return false end
function SpawnFire(point)
    spawnedAt=point
    if ignitionWorks then fires[#fires+1]=point end
end
function QueryAabbFireCount() return 0 end
function HasKey(key) return registry[key]~=nil end
function ClearKey(key) registry[key]=nil end
function GetBool(key) return registry[key]==true end
function GetInt(key) return registry[key] or 0 end
function SetBool(key,value) registry[key]=value end
function SetInt(key,value) registry[key]=value end

loadWeather()
server.init()
server.tick(.3)
assert(issuedKey and not shared.weather.kind)
local ready = "level.thunderbuddies.weather.fire_menu_ready"
local request = "level.thunderbuddies.weather.open_fire_menu"
local preference = "savegame.mod.wildfire.showDispatchShortcut"
client.weatherKey(issuedKey)
SetBool(request,true)
client.tick()
assert(not GetBool(ready) and not HasKey(request))
server.weatherCommand("invalid","dispatchShortcut",true)
assert(not shared.weather.showDispatchShortcut)
server.weatherCommand(issuedKey,"dispatchShortcut",true)
assert(shared.weather.showDispatchShortcut and GetBool(preference))
client.tick()
assert(GetBool(ready))
localPlayer=2
SetBool(request,true)
client.tick()
assert(not GetBool(ready) and not HasKey(request))
localPlayer=1
server.tick(.3)
server.init()
assert(shared.weather.showDispatchShortcut)
server.weatherCommand(issuedKey,"dispatchShortcut",false)
client.tick()
assert(not GetBool(ready) and not GetBool(preference))
server.tick(.3)
server.weatherCommand("invalid","start",1,2,2)
assert(not shared.weather.kind and next(writes)==nil)
for kind=1,5 do
    server.weatherCommand(issuedKey,"start",kind,3,1)
    assert(shared.weather.kind==kind and shared.weather.left==60)
    local previous=shared.weather.center
    for _=1,16 do server.tick(.3) end
    assert(writes.skybox[1] and writes.wind[1])
    if kind==1 then assert(writes.rain[1]>0 and shared.weather.flash>0) end
    if kind==2 then assert(writes.rain[1]==0 and blasts>0) end
    if kind==3 then assert(VecLength(VecSub(shared.weather.center,previous))>0) end
    if kind==4 then
        assert(#fires==1 and shared.weather.seeds==1 and shared.weather.fireStatus=="burning" and writes.rain[1]==0)
        assert(spawnedAt[2]==2 and spawnedAt[3]>-15, "aimed wall ignites before searching from above")
        assert(registry["game.fire.maxcount"]==200 and registry["game.fire.spread"]==1)
    end
    if kind==5 then
        for _=1,103 do server.tick(.3) end
        assert(shared.weather.eye)
    end
    server.weatherCommand(issuedKey,"clear")
    assert(not shared.weather.kind)
    assert(registry["game.fire.maxcount"]==100 and registry["game.fire.spread"]==3)
    for key,values in pairs(baseline) do
        for i,value in ipairs(values) do assert(writes[key][i]==value) end
    end
    server.tick(.3)
end

local function startFire()
    fires,spawnedAt={},nil
    server.weatherCommand(issuedKey,"start",4,3,1)
    server.tick(.3)
    server.tick(.3)
end
local function clearFire()
    server.weatherCommand(issuedKey,"clear")
    server.tick(.3)
end
aimMaterial,otherMaterial="concrete","wood"
startFire()
assert(shared.weather.seeds==1 and spawnedAt[2]>2, "concrete target falls back to nearby wood")
clearFire()
otherMaterial="masonry"
startFire()
assert(shared.weather.fireStatus=="noFuel" and not spawnedAt)
clearFire()
aimMaterial,ignitionWorks="wood",false
startFire()
assert(shared.weather.seeds==0 and shared.weather.fireStatus=="noIgnition" and spawnedAt)
clearFire()
ignitionWorks,saturated=true,true
startFire()
assert(shared.weather.fireStatus=="atLimit" and not spawnedAt)
clearFire()
saturated=false
server.weatherCommand(issuedKey,"fire",6,1)
assert(shared.weather.fireOptions.reaction==1)
server.tick(.3)
server.weatherCommand(issuedKey,"fire",6,0)
assert(shared.weather.fireOptions.reaction==1)
server.tick(.3)
server.weatherCommand(issuedKey,"fire",7,false)
assert(shared.weather.fireOptions.spread==false)
server.tick(.3)
startFire()
for _=1,13 do server.tick(.3) end
assert(#fires==1 and shared.weather.seeds==1, "Spawn Fire governs spread while initial ignition stays available")
clearFire()
server.weatherCommand(issuedKey,"fire",7,true)
server.tick(.3)
otherMaterial="wood"
startFire()
for _=1,30 do server.tick(.3) end
assert(#fires>1 and shared.weather.seeds>1, "reaction time and radius feed follow-on ignition")
clearFire()
server.weatherCommand(issuedKey,"highFire")
assert(shared.weather.fireOptions.reaction==20 and shared.weather.fireOptions.maxTracked==200)
assert(registry["savegame.mod.wildfire.reaction"]==20)
server.tick(.3)
server.weatherCommand(issuedKey,"resetFire")
assert(shared.weather.fireOptions.reaction==25 and shared.weather.fireOptions.spread)
server.tick(.3)
registry["mods.available.steam-2593750226.active"]=true
startFire()
assert(shared.weather.fireConflict and registry["game.fire.spread"]==3)
clearFire()
registry["mods.available.steam-2593750226.active"]=nil

server.weatherCommand(issuedKey,"auto",0,2,1)
server.tick(12.5)
assert(shared.weather.kind==1 and shared.weather.auto)
server.tick(60.5)
assert(not shared.weather.kind and shared.weather.wait==35)
server.tick(35.5)
assert(shared.weather.kind==2)
server.destroy()
assert(writes.rain[1]==baseline.rain[1])
print("PASS: Five weather events, validated fire settings, confirmed ignition, missing fuel, native cap, fire spread, compatible mods, auto cycle, and map restoration")
