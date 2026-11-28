-- Run with Lua 5.1 from this folder, or use a Lua runtime and execute main.lua without the #version line first.
local function loadWeather()
    local file = assert(io.open("main.lua"))
    local source = file:read("*a")
    file:close()
    assert((loadstring or load)(source:gsub("^#version 2", "")))()
end

server,client,shared = {},{},{}
local issuedKey, writes, blasts, fires = nil, {}, 0, 0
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
function QueryRaycast() return true,15,Vec(0,1,0),11 end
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
function GetFireCount() return fires end
function QueryClosestFire() return false end
function GetShapeMaterialAtPosition() return "wood" end
function SpawnFire() fires=fires+1 end

loadWeather()
server.init()
server.tick(.3)
assert(issuedKey and not shared.weather.kind)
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
    if kind==4 then assert(fires>0 and fires<=18 and writes.rain[1]==0) end
    if kind==5 then
        for _=1,103 do server.tick(.3) end
        assert(shared.weather.eye)
    end
    server.weatherCommand(issuedKey,"clear")
    assert(not shared.weather.kind)
    for key,values in pairs(baseline) do
        for i,value in ipairs(values) do assert(writes[key][i]==value) end
    end
    server.tick(.3)
end
server.weatherCommand(issuedKey,"auto",0,2,1)
server.tick(12.5)
assert(shared.weather.kind==1 and shared.weather.auto)
server.tick(60.5)
assert(not shared.weather.kind and shared.weather.wait==35)
server.tick(35.5)
assert(shared.weather.kind==2)
server.destroy()
assert(writes.rain[1]==baseline.rain[1])
print("PASS: Five weather events, host authorization, debris filters, fire budget, auto cycle, and map restoration")
