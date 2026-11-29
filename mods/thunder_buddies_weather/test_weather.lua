-- Run with Lua 5.1 from this folder, or use a Lua runtime and execute main.lua without the #version line first.
local function loadWeather()
    local file = assert(io.open("main.lua"))
    local source = file:read("*a")
    file:close()
    assert((loadstring or load)(source:gsub("^#version 2", "")))()
end

server,client,shared = {},{},{}
local issuedKey, writes, blasts, fires = nil, {}, 0, {}
local registry = {["game.fire.maxcount"]=100,["game.fire.spread"]=3,
    ["savegame.mod.wildfire.radius"]=3,["savegame.mod.wildfire.reaction"]=25}
local localPlayer = 1
local surfaceMaterial = "wood"
local mixedFuel, fuelRays = false, 0
local pavedRadius = 0
local ignitionDelay, failedAttempts, saturated = 0, 0, false
local spawnedAt, pendingFire
local spawnAttempts = {}
local tornadoShapes = {
    [21] = {low={-4,3,-20},high={4,4,-12},height=3,offset=2,material="wood"},
    [22] = {low={-8,-.1,-30},high={8,.1,-6},height=.1,offset=0,material="masonry"},
    [23] = {low={-4,2,-20},high={4,4,-12},height=3,offset=4,material="metal",vehicle=true},
    [24] = {low={-4,2,-20},high={4,4,-12},height=3,offset=6,material="wood",unbreakable=true},
    [25] = {low={-4,2,-20},high={4,4,-12},height=3,offset=30,material="wood"},
    [26] = {low={-4,2,-20},high={4,4,-12},height=3,offset=7,material="foliage"},
    [27] = {low={-5,0,-17},high={-4,4,-10},height=2,offset=-5,material="masonry"},
}
local structuralHits, liftedPanels = {}, 0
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
function QueryRaycast(start,dir,maxDistance)
    if dir[2]==-1 and start[2]>=0 and start[2]<=maxDistance then
        fuelRays=fuelRays+1
        return true,start[2],Vec(0,1,0),mixedFuel and fuelRays%2==1 and 13 or 12
    end
    return false
end
function QueryRequire() end
function QueryAabbBodies() return {10,11,12,13} end
function QueryAabbShapes() return {22,23,24,25,26,21,27} end
function IsBodyDynamic() return true end
function GetBodyPlayer(body) return body==10 and 1 or 0 end
function GetBodyVehicle(body) return (body==11 or body==23) and 1 or 0 end
function GetBodyMass(body) return body==13 and 1600 or 45 end
function GetBodyTransform() return {} end
function GetBodyCenterOfMass() return Vec(1,0,1) end
function GetBodyVelocity() return Vec() end
function ApplyBodyImpulse(body,_,impulse)
    if body==13 then
        assert(shared.weather.kind==3 and impulse[2]>0, "only a tornado lifts the heavier building panel")
        liftedPanels=liftedPanels+1
    else assert(body==12); blasts=blasts+1 end
end
function GetFireCount() return saturated and 10000 or #fires end
function QueryClosestFire(point,radius)
    if pendingFire then
        pendingFire.checks=pendingFire.checks-1
        if pendingFire.checks==0 then table.insert(fires,pendingFire.point); pendingFire=nil end
    end
    for _,fire in ipairs(fires) do
        if VecLength(VecSub(point,fire))<=radius then return true,fire end
    end
    return false
end
function GetShapeMaterialAtPosition(shape,point)
    if tornadoShapes[shape] then return tornadoShapes[shape].material end
    if VecLength(Vec(point[1],0,point[3]))<pavedRadius then return "masonry" end
    return shape==13 and "foliage" or surfaceMaterial
end
function HasTag(shape,tag) return tag=="unbreakable" and tornadoShapes[shape] and tornadoShapes[shape].unbreakable end
function GetShapeBounds(shape)
    local object=tornadoShapes[shape]
    if object then return object.low,object.high end
    assert(shape==12); return Vec(),Vec(7,1,5)
end
function GetShapeBody(shape) return shape end
function GetShapeClosestPoint(shape)
    local object=assert(tornadoShapes[shape])
    return true,VecAdd(shared.weather.center,Vec(object.offset,object.height,0)),Vec(0,1,0)
end
function MakeHole(point,soft,medium,hard)
    assert(shared.weather.kind==3 and soft>medium and medium>hard and hard>=0)
    assert(point[1]==shared.weather.center[1]+2 or point[1]==shared.weather.center[1]-5,
        "roads, vehicles, protected shapes, vegetation and distant shapes are outside structural damage")
    structuralHits[#structuralHits+1]=medium
    return 8
end
function IsHandleValid(shape) return shape==12 or shape==13 or tornadoShapes[shape]~=nil end
function IsPointInWater() return false end
function SpawnFire(point)
    spawnedAt=point
    table.insert(spawnAttempts,point)
    if failedAttempts>0 then failedAttempts=failedAttempts-1; return end
    if ignitionDelay>0 then pendingFire={point=point,checks=ignitionDelay}; return end
    fires[#fires+1]=point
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
assert(not HasKey("savegame.mod.wildfire.radius") and not HasKey("savegame.mod.wildfire.reaction"))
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
    if kind==3 then
        assert(shared.weather.center[3]<previous[3] and shared.weather.tornadoCuts==#structuralHits)
        assert(#structuralHits>=8 and #structuralHits<=24 and liftedPanels>0,
            "Severe Tornado follows the view, cuts the nearby roof and wall within budget, and lifts detached panels")
    end
    if kind==4 then
        assert(#fires>=4 and shared.weather.fireFronts>=4 and shared.weather.fireStatus=="burning" and writes.rain[1]==0,
            "severe wildfire finds multiple starting areas without a camera target")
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

local function startFire(level)
    fires,spawnedAt,pendingFire={},nil,nil
    spawnAttempts={}
    server.weatherCommand(issuedKey,"start",4,level or 3,1)
    server.tick(.3)
    server.tick(.3)
end
local function clearFire()
    server.weatherCommand(issuedKey,"clear")
    server.tick(.3)
end
failedAttempts,ignitionDelay=2,2
startFire()
assert(shared.weather.seeds==0 and spawnedAt)
for _=1,26 do server.tick(.3) end
assert(shared.weather.fireFronts>=4 and shared.weather.seeds>=4,
    "failed spawns are retried and delayed engine ignitions are confirmed")
assert(spawnAttempts[1][1]==spawnAttempts[2][1] and spawnAttempts[1][3]==spawnAttempts[2][3] and
    spawnAttempts[1][2]>0 and spawnAttempts[2][2]<0, "retry tries the same voxel just inside its face")
assert(math.abs(VecLength(VecSub(spawnAttempts[3],spawnAttempts[1]))-.121)<.01,
    "the next retry uses a nearby point on the same surface")
clearFire()
ignitionDelay=0
failedAttempts=1
startFire()
surfaceMaterial="masonry"
for _=1,9 do server.tick(.3) end
assert(#spawnAttempts==1 and shared.weather.seeds==0, "retry revalidates the surface before spawning")
clearFire()
surfaceMaterial="wood"
failedAttempts=1
startFire()
saturated=true
for _=1,9 do server.tick(.3) end
assert(#spawnAttempts==1 and shared.weather.fireStatus=="atLimit", "retry respects a fire cap reached mid-attempt")
clearFire()
saturated=false
pavedRadius=32
startFire()
for _=1,65 do server.tick(.3) end
assert(shared.weather.fireFronts==8 and shared.weather.seeds>8,
    "severe wildfire finds fuel beyond a paved spawn and spreads from its starting areas")
clearFire()
pavedRadius=0
mixedFuel,fuelRays=true,0
startFire()
assert(fuelRays>=2 and shared.weather.structureIgnitions==1,
    "wildfire prefers a combustible structure over the first foliage candidate")
clearFire()
mixedFuel=false
surfaceMaterial="masonry"
startFire()
for _=1,45 do server.tick(.3) end
assert(shared.weather.fireStatus=="noFuel" and not spawnedAt)
clearFire()
surfaceMaterial,saturated="wood",true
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
startFire(1)
for _=1,30 do server.tick(.3) end
assert(#fires>1 and shared.weather.seeds>1 and shared.weather.fireFronts==1,
    "follow-on spread adds native ignitions after a single starting area")
clearFire()
server.weatherCommand(issuedKey,"fire",1,2)
server.tick(.3)
startFire()
for _=1,25 do server.tick(.3) end
assert(#fires==2 and shared.weather.fireStatus=="atLimit", "multiple starting areas respect the native cap")
clearFire()
server.weatherCommand(issuedKey,"resetFire")
server.tick(.3)
server.weatherCommand(issuedKey,"fire",4,2)
server.tick(.3)
startFire()
for _=1,25 do server.tick(.3) end
assert(shared.weather.fireFronts==2 and shared.weather.seeds==2, "starting and spreading respect the tracking cap")
clearFire()
server.weatherCommand(issuedKey,"highFire")
assert(shared.weather.fireOptions.reaction==20 and shared.weather.fireOptions.maxTracked==200)
assert(registry["savegame.mod.wildfire.reaction"]==20)
server.tick(.3)
server.weatherCommand(issuedKey,"resetFire")
assert(not shared.weather.fireOptions.reaction and not shared.weather.fireOptions.radius and shared.weather.fireOptions.spread)
server.tick(.3)
registry["mods.available.steam-2593750226.active"]=true
startFire()
assert(shared.weather.fireConflict and registry["game.fire.spread"]==3)
clearFire()
registry["mods.available.steam-2593750226.active"]=nil

server.weatherCommand(issuedKey,"wildfireDuration",165)
assert(shared.weather.wildfireDuration==165)
server.tick(.3)
server.weatherCommand(issuedKey,"wildfireDuration",29)
assert(shared.weather.wildfireDuration==165, "custom durations are bounded by the host")
server.tick(.3)
server.init()
assert(shared.weather.wildfireDuration==165, "the custom duration is persisted")
server.weatherCommand(issuedKey,"start",4,3,165)
assert(shared.weather.left==165)
server.tick(164.5)
assert(shared.weather.kind==4 and shared.weather.left==1)
server.tick(.5)
assert(not shared.weather.kind)

server.weatherCommand(issuedKey,"auto",0,2,1)
server.tick(12.5)
assert(shared.weather.kind==1 and shared.weather.auto)
server.tick(60.5)
assert(not shared.weather.kind and shared.weather.wait==35)
server.tick(35.5)
assert(shared.weather.kind==2)
server.tick(60.5)
server.tick(35.5)
assert(shared.weather.kind==3)
server.tick(60.5)
server.tick(35.5)
assert(shared.weather.kind==5, "rotation skips wildfire by default")
server.weatherCommand(issuedKey,"autoWildfire",true)
for _,expected in ipairs({1,2,3,4}) do
    server.tick(60.5)
    server.tick(35.5)
    assert(shared.weather.kind==expected)
end
assert(shared.weather.level==3, "opt-in auto wildfire uses severe intensity")
assert(shared.weather.left==165, "the saved custom duration applies to Auto Wildfire")
server.tick(.3)
server.weatherCommand(issuedKey,"wildfireDuration",false)
assert(not shared.weather.wildfireDuration and not HasKey("savegame.mod.wildfire.durationSeconds"))
server.destroy()
assert(writes.rain[1]==baseline.rain[1])

local played = {}
function UiSound(path,volume)
    assert(volume==1, "broadcasts play at full UI volume")
    played[#played+1]=path
end
function GetTime() return 0 end
for _,name in ipairs({"UiPush","UiPop","UiTranslate","UiAlign","UiColor","UiRect","UiFont","UiText","UiWordWrap"}) do
    _G[name] = function() end
end
function UiCenter() return 640 end
function UiWidth() return 1280 end
function UiGetTextSize() return 50 end
localPlayer=2
for kind,file in ipairs({"thunderstorm","windstorm","tornado","wildfire","hurricane"}) do
    shared.weather={id=kind,kind=kind,left=50}
    client.draw()
    client.draw()
    assert(#played==kind and played[kind]=="MOD/audio/"..file..".ogg", "each warning plays once on guests")
end
print("PASS: Tornado damage path and debris lift, wildfire priority and spread, fire limits, custom duration, auto rotation, restoration, and guest alerts")
