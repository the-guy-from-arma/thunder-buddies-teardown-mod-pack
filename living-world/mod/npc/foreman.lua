local Foreman = {name="Malik Carter", shiftStart=360, shiftEnd=1080}
LivingWorld.Foreman = Foreman
local clearanceHeights = {.42,1.16,1.66}

function Foreman.onShift(minute)
    local localTime=minute%1440
    return localTime>=Foreman.shiftStart and localTime<Foreman.shiftEnd
end

local function safePoint(point, body)
    QueryRequire("physical")
    QueryRejectPlayer(0)
    if body then QueryRejectBody(body) end
    local origin=VecAdd(point,Vec(0,.6,0))
    local hit,depth,normal=QueryRaycast(origin,Vec(0,-1,0),.93)
    if not hit or normal[2]<.90 then return end
    local foot=VecAdd(origin,Vec(0,.03-depth,0))
    for _,height in ipairs(clearanceHeights) do
        QueryRequire("physical")
        QueryRejectPlayer(0)
        if body then QueryRejectBody(body) end
        if QueryClosestPoint(VecAdd(foot,Vec(0,height,0)),.39) then return end
    end
    return foot
end

function Foreman.spawn(site)
    local post=safePoint(site.foremanPost or VecAdd(site.origin,Vec(.95,0,2)),nil)
    local inspection=safePoint(site.inspection or VecAdd(site.origin,Vec(-3.3,0,1.65)),nil)
    if not post or not inspection then return end
    if VecLength(VecSub(GetPlayerTransform(0).pos,post))<1 then return end
    local entities=Spawn("MOD/npc/foreman.xml",Transform(post,QuatEuler(0,180,0)),true,false) or {}
    local npc={entities=entities,post=post,inspection=inspection,wait=8,leg={},step=0,status="At the staging area"}
    local name=site.definition and site.definition.worker or Foreman.name
    for _,entity in ipairs(entities) do
        if GetEntityType(entity)=="body" and HasTag(entity,"lw_foreman") then npc.body=entity end
        if GetEntityType(entity)=="shape" then
            if HasTag(entity,"lw_talk") then SetTag(entity,"interact","Talk to "..name) end
            if HasTag(entity,"lw_left_leg") or HasTag(entity,"lw_right_leg") then
                npc.leg[#npc.leg+1]={shape=entity,rest=GetShapeLocalTransform(entity),side=HasTag(entity,"lw_left_leg") and 1 or -1}
            end
        end
    end
    if npc.body then return npc end
    Foreman.remove(npc)
end

function Foreman.remove(npc)
    if not npc then return end
    for _,entity in ipairs(npc.entities) do
        if IsHandleValid(entity) then Delete(entity) end
    end
end

local function gait(npc,distance)
    npc.step=distance>0 and npc.step+distance*7 or 0
    for _,leg in ipairs(npc.leg) do
        if IsHandleValid(leg.shape) and GetShapeBody(leg.shape)==npc.body then
            local stride=leg.side*math.sin(npc.step)
            SetShapeLocalTransform(leg.shape,Transform(VecAdd(leg.rest.pos,Vec(0,math.max(0,stride)*.075,stride*.12)),leg.rest.rot))
        end
    end
end

function Foreman.inspect(npc)
    npc.destination=npc.inspection
    npc.status="Walking to the inspection point"
    npc.wait=0
end

function Foreman.tick(npc,dt)
    if not npc.destination then
        npc.wait=npc.wait-dt
        if npc.wait>0 then return end
        if npc.status=="Inspection point reached" then
            npc.destination=npc.post
            npc.status="Returning to the staging area"
        else
            Foreman.inspect(npc)
        end
    end

    local current=GetBodyTransform(npc.body)
    local offset=VecSub(npc.destination,current.pos)
    offset[2]=0
    local distance=VecLength(offset)
    if distance<.06 then
        local atInspection=npc.destination==npc.inspection
        npc.destination=nil
        npc.status=atInspection and "Inspection point reached" or "At the staging area"
        npc.wait=atInspection and 4 or 18
        gait(npc,0)
        return
    end
    local stride=math.min(distance,math.min(dt,.08)*1.3)
    local nextPoint=VecAdd(current.pos,VecScale(offset,stride/distance))
    local foot=safePoint(nextPoint,npc.body)
    local player=GetPlayerTransform(0).pos
    if not foot or VecLength(VecSub(player,foot))<.85 then
        if npc.status~="Waiting for a clear path" then gait(npc,0) end
        npc.status="Waiting for a clear path"
        return
    end
    npc.status=npc.destination==npc.inspection and "Walking to the inspection point" or "Returning to the staging area"
    SetBodyTransform(npc.body,Transform(foot,QuatLookAt(current.pos,VecAdd(current.pos,offset))))
    gait(npc,stride)
end

function Foreman.canTalk(npc)
    return npc and IsHandleValid(npc.body) and GetPlayerVehicle(0)==0
        and VecLength(VecSub(GetPlayerTransform(0).pos,GetBodyTransform(npc.body).pos))<=3.2
end
