#version 2

local menuPreview=GetStringParam("preview","")=="true"
local clock=0
local traffic={}
local residents={}
local outfits={
    {"0.42 0.25 0.14","0.28 0.42 0.33","0.16 0.20 0.27","0.10 0.07 0.04"},
    {"0.72 0.51 0.37","0.58 0.30 0.25","0.25 0.23 0.19","0.25 0.14 0.08"},
    {"0.56 0.35 0.23","0.19 0.38 0.47","0.21 0.23 0.31","0.12 0.10 0.07"},
    {"0.82 0.60 0.47","0.59 0.49 0.29","0.18 0.24 0.24","0.37 0.24 0.12"},
}
local walks={
    {13,32,-90.6},
    {48,69,-90.6},
    {19,37,-110.1},
    {51,76,-110.1},
}
local lanes={
    {model="sedan",first=13,start=-45,finish=120,z=-94.1,direction=1},
    {model="wagon",first=57,start=125,finish=-43,z=-106.2,direction=-1},
}

local function remove(entities)
    for index=#entities,1,-1 do
        if IsHandleValid(entities[index]) then Delete(entities[index]) end
    end
end

local function ground(x,y,z,body)
    QueryRequire("physical static")
    if body then QueryRejectBody(body) end
    local hit,depth,normal=QueryRaycast(Vec(x,y+1,z),Vec(0,-1,0),2.6)
    if hit and normal[2]>.87 then return Vec(x,y+1-depth,z) end
end

local function clear(point,radius,body)
    QueryRequire("physical")
    if body then QueryRejectBody(body) end
    return not QueryClosestPoint(VecAdd(point,Vec(0,1.1,0)),radius)
end

local function spawnResident(route,index)
    local x=route[1]+(route[2]-route[1])*(.2+index*.13)
    local foot=ground(x,6.5,route[3])
    if not foot or not clear(foot,.47) then return end
    local skin,shirt,pants,hair=unpack(outfits[index])
    local xml='<prefab version="2.0.0"><body dynamic="false" tags="lw_oak_resident">'..
        '<voxbox tags="lw_oak_leg=1" pos="-.21 0 -.15" size="2 7 3" material="wood" color="'..pants..'"/>'..
        '<voxbox tags="lw_oak_leg=-1" pos=".02 0 -.15" size="2 7 3" material="wood" color="'..pants..'"/>'..
        '<voxbox pos="-.25 .67 -.14" size="5 6 3" material="wood" color="'..shirt..'"/>'..
        '<voxbox pos="-.36 .78 -.10" size="1 4 2" material="wood" color="'..shirt..'"/>'..
        '<voxbox pos=".26 .78 -.10" size="1 4 2" material="wood" color="'..shirt..'"/>'..
        '<voxbox pos="-.36 .67 -.10" size="1 2 2" material="wood" color="'..skin..'"/>'..
        '<voxbox pos=".26 .67 -.10" size="1 2 2" material="wood" color="'..skin..'"/>'..
        '<voxbox pos="-.15 1.24 -.15" size="3 3 3" material="wood" color="'..skin..'"/>'..
        '<voxbox pos="-.15 1.52 -.12" size="3 1 3" material="wood" color="'..hair..'"/>'..
        '</body></prefab>'
    local heading=index%2==0 and -1 or 1
    local toward=VecAdd(foot,Vec(heading,0,0))
    local entities=Spawn(xml,Transform(VecAdd(foot,Vec(0,.02,0)),QuatLookAt(foot,toward)),true,false) or {}
    local person={body=nil,legs={},route=route,direction=heading,step=0,at=0,entities=entities}
    for _,entity in ipairs(entities) do
        if GetEntityType(entity)=="body" and HasTag(entity,"lw_oak_resident") then person.body=entity end
        if GetEntityType(entity)=="shape" and HasTag(entity,"lw_oak_leg") then
            person.legs[#person.legs+1]={shape=entity,side=tonumber(GetTagValue(entity,"lw_oak_leg")),rest=GetShapeLocalTransform(entity)}
        end
    end
    if not person.body then remove(entities) return end
    residents[#residents+1]=person
end

local function moveResident(person,dt,player)
    if not IsHandleValid(person.body) then return end
    local transform=GetBodyTransform(person.body)
    local p=transform.pos
    if clock<person.at or VecLength(VecSub(player,p))>110 then return end
    local dx=person.direction*math.min(dt,.08)*1.25
    local nextX=p[1]+dx
    local foot=ground(nextX,p[2],p[3],person.body)
    if VecLength(VecSub(player,p))<.95 then
        person.at=clock+.2
        return
    end
    if nextX<person.route[1] or nextX>person.route[2] or not foot
        or math.abs(foot[2]-p[2])>.20 or not clear(foot,.37,person.body) then
        person.direction=-person.direction
        person.at=clock+1.5
        return
    end
    SetBodyTransform(person.body,Transform(VecAdd(foot,Vec(0,.02,0)),QuatLookAt(foot,VecAdd(foot,Vec(dx,0,0)))))
    person.step=(person.step+math.abs(dx)*8)%(2*math.pi)
    for _,leg in ipairs(person.legs) do
        if IsHandleValid(leg.shape) and GetShapeBody(leg.shape)==person.body then
            local stride=math.sin(person.step)*leg.side
            SetShapeLocalTransform(leg.shape,Transform(VecAdd(leg.rest.pos,Vec(0,math.max(0,stride)*.065,stride*.14)),leg.rest.rot))
        end
    end
end

local function spawnCar(lane,player)
    local x=lane.first or lane.start
    local foot=ground(x,6.3,lane.z)
    if not foot or VecLength(VecSub(foot,player))<10 or not clear(foot,.90) then lane.retry=clock+4 return end
    local facing=QuatLookAt(foot,VecAdd(foot,Vec(lane.direction,0,0)))
    local entities=Spawn("MOD/living-world-oak-"..lane.model..".xml",Transform(VecAdd(foot,Vec(0,.20,0)),facing),true,false) or {}
    for _,entity in ipairs(entities) do
        if GetEntityType(entity)=="vehicle" then
            lane.car,lane.entities,lane.first=entity,entities,nil
            SetTag(entity,"lw_oak_driver")
            SetVehicleParam(entity,"topspeed",22)
            SetVehicleParam(entity,"acceleration",3)
            return
        end
    end
    remove(entities)
    lane.retry=clock+12
end

local function driveLane(lane,player)
    local car=lane.car
    if not car then
        if clock>=(lane.retry or 0) then spawnCar(lane,player) end
        return
    end
    if not IsHandleValid(car) then
        lane.car,lane.entities,lane.retry=nil,nil,clock+15
        return
    end
    if GetPlayerVehicle(0)==car then
        lane.claimed=true
        return
    end
    if lane.claimed then return end
    local t=GetVehicleTransform(car)
    local p=t.pos
    local remaining=(lane.finish-p[1])*lane.direction
    local body=GetVehicleBody(car)
    local forward=TransformToParentVec(t,Vec(0,0,-1))
    local speed=body~=0 and VecLength(GetBodyVelocity(body)) or 0
    if remaining<=1.6 then
        if VecLength(VecSub(player,p))>38 then
            remove(lane.entities)
            lane.car,lane.entities,lane.retry=nil,nil,clock+7
        else DriveVehicle(car,0,0,true) end
        return
    end
    local ahead=VecAdd(p,VecScale(forward,1.8))
    QueryRequire("physical")
    QueryRejectVehicle(car)
    local obstacle=QueryRaycast(Vec(ahead[1],p[2]+.72,ahead[3]),VecNormalize(Vec(forward[1],0,forward[3])),math.max(3,speed*1.2),.50)
    local playerAhead=(player[1]-p[1])*lane.direction
    local yield=playerAhead>=-1 and playerAhead<math.max(7,speed*1.7) and math.abs(player[3]-p[3])<2.15
    if obstacle or yield or math.abs(p[3]-lane.z)>4 or forward[1]*lane.direction<.30 then
        DriveVehicle(car,0,0,true)
        return
    end
    local desired=VecNormalize(Vec(lane.direction*math.min(9,remaining),0,lane.z-p[3]))
    local steering=math.max(-.45,math.min(.45,(forward[1]*desired[3]-forward[3]*desired[1])*2))
    local targetSpeed=math.min(5.4,math.max(1.5,remaining*.55))
    DriveVehicle(car,math.max(-.4,math.min(.70,(targetSpeed-speed)*.34)),steering,false)
end

function server.init()
    if GetMaxPlayers()~=1 or (not menuPreview and FindLocation("lw_oak_life")==0) then return end
    for i,route in ipairs(walks) do spawnResident(route,i) end
    traffic=lanes
end

function server.tick(dt)
    clock=clock+dt
    if #traffic==0 then return end
    local player=menuPreview and Vec(35,6.3,-98) or GetPlayerTransform(0).pos
    for _,lane in ipairs(traffic) do driveLane(lane,player) end
    for _,person in ipairs(residents) do moveResident(person,dt,player) end
end
