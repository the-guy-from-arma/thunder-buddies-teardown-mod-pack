local Site = {}
LivingWorld.Site = Site

local function valid(handle)
    return handle and handle > 0 and IsHandleValid(handle)
end

local function ground(point)
    QueryRejectPlayer(0)
    local origin = VecAdd(point,Vec(0,6,0))
    local hit,distance,normal = QueryRaycast(origin,Vec(0,-1,0),12)
    if hit and normal[2] >= .90 then
        return Vec(origin[1],origin[2]-distance,origin[3])
    end
end

local function clear(origin, minX, maxX, minZ, maxZ, height)
    for _,x in ipairs({minX,maxX}) do
        for _,z in ipairs({minZ,maxZ}) do
            local point = ground(VecAdd(origin,Vec(x,0,z)))
            if not point or math.abs(point[2]-origin[2]) > .35 then return false end
        end
    end
    QueryRejectPlayer(0)
    return #QueryAabbShapes(VecAdd(origin,Vec(minX,.38,minZ)),VecAdd(origin,Vec(maxX,height,maxZ))) == 0
end

local function remove(entities)
    for _,entity in ipairs(entities or {}) do if valid(entity) then Delete(entity) end end
end

function Site.returnEquipment(site)
    if valid(site.vehicle) and GetPlayerVehicle(0) == site.vehicle then return false end
    remove(site.equipment)
    site.equipment,site.vehicle = nil,nil
    return true
end

Site.rental = 120

function Site.deliver(site, player)
    if valid(site.vehicle) then return nil,"You already have the site's excavator." end
    local position = GetPlayerTransform(player).pos
    local options = {Vec(0,0,6.5),Vec(-10.7,0,1.1),Vec(10.3,0,1.1),Vec(0,0,-10)}
    local origin
    for _,offset in ipairs(options) do
        local point = ground(VecAdd(site.origin,offset))
        if point and VecLength(VecSub(point,position))>3.5 and clear(point,-2.2,2.2,-3.5,3.5,5) then
            origin=point
            break
        end
    end
    if not origin then return nil,"Delivery needs an unoccupied spot beside the site. Move away from the parking area." end
    local prefab = "BUILT-IN/prefab/vehicle/land/excavator_medium_yellow.xml"
    local entities = Spawn(prefab,Transform(VecAdd(origin,Vec(0,.25,0))),false,false) or {}
    local vehicle
    for _,entity in ipairs(entities) do
        if valid(entity) and GetEntityType(entity)=="vehicle" then vehicle=entity; break end
    end
    if not vehicle then remove(entities); return nil,"The built-in excavator could not be delivered." end

    -- Built-in prefabs can carry a source-level offset. Place every body relative to the cab.
    local shift = VecSub(VecAdd(origin,Vec(0,.25,0)),GetVehicleTransform(vehicle).pos)
    for _,entity in ipairs(entities) do
        if valid(entity) and GetEntityType(entity)=="body" then
            local transform = GetBodyTransform(entity)
            transform.pos = VecAdd(transform.pos,shift)
            SetBodyTransform(entity,transform)
        end
    end
    site.equipment,site.vehicle = entities,vehicle
    return vehicle
end
