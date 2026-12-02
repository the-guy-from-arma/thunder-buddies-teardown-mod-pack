local Buildings={scopes={
    {name="Partial demolition",fraction=.40,rate=.45},
    {name="Full demolition",fraction=.90,rate=1},
}}
LivingWorld.Buildings=Buildings

local function validId(id)
    return #id==11 and id:match("^[abdfhikmopsuvy][0-9a-f]+$")
end

function Buildings.index(labels,districts)
    local lots={}
    for _,shape in ipairs(FindShapes("lw_building",true)) do
        local id=GetTagValue(shape,"lw_building")
        if validId(id) then
            local voxels=GetShapeVoxelCount(shape)
            if voxels>0 then
                local lot=lots[id]
                if not lot then
                    local number=tonumber(GetTagValue(shape,"lw_building_number")) or 0
                    local district=districts and districts[id:sub(1,1)]
                    local names=district and district.labels or labels
                    local label=names and names[number] or string.format("Lot %02d",number)
                    if id:sub(1,1)=="o" then label=number==0 and "Gas station" or number.." Oak St." end
                    lot={id=id,label=label,parts={},total=0,origin=district and district.origin}
                    lots[id]=lot
                end
                lot.total=lot.total+voxels
                lot.parts[#lot.parts+1]={shape=shape,voxels=voxels,position=GetShapeWorldTransform(shape).pos}
            end
        end
    end
    return lots
end

function Buildings.saveDesk(lot,point)
    return lot.origin and TransformToLocalPoint(lot.origin,point) or point
end

function Buildings.worldDesk(lot,point)
    return lot.origin and TransformToParentPoint(lot.origin,point) or point
end

function Buildings.aim(lots,player,byShape)
    player=player or 0
    if GetPlayerVehicle(player)~=0 then return end
    local eye=GetPlayerEyeTransform(player)
    local hit,_,_,_,_,_,shape=GetPlayerAimInfo(eye.pos,6,player)
    local function owner(handle)
        if byShape then return lots[byShape[handle]] end
        return lots[GetTagValue(handle,"lw_building")]
    end
    local aimed=hit and owner(shape)
    if aimed then return aimed end
    -- Railings, windows and open entrances can sit in front of the structure.
    -- Walk-up access remains available beside its geometry in either view.
    QueryRequire("physical")
    QueryRejectPlayer(player)
    local nearby=QueryAabbShapes(VecAdd(eye.pos,Vec(-6,-2.5,-6)),VecAdd(eye.pos,Vec(6,2.5,6)))
    local nearest,best=nil,6
    for _,candidate in ipairs(nearby) do
        local lot=owner(candidate)
        if lot then
            local found,point=GetShapeClosestPoint(candidate,eye.pos)
            if found then
                local offset=VecSub(point,eye.pos)
                local distance=VecLength(offset)
                if distance<best and math.abs(offset[2])<=2.5 then nearest,best=lot,distance end
            end
        end
    end
    return nearest
end

function Buildings.distance(point,origin)
    local dx,dz=point[1]-origin[1],point[3]-origin[3]
    return math.sqrt(dx*dx+dz*dz)
end

function Buildings.progress(lot)
    local standing=0
    for _,part in ipairs(lot.parts) do
        if IsHandleValid(part.shape) then
            local body=GetShapeBody(part.shape)
            local moved=IsBodyDynamic(body)
                and VecLength(VecSub(GetShapeWorldTransform(part.shape).pos,part.position))>2
            if not moved then standing=standing+math.min(part.voxels,GetShapeVoxelCount(part.shape)) end
        end
    end
    return math.max(0,1-standing/lot.total)
end

function Buildings.quote(state,lot,scope)
    local spec=Buildings.scopes[scope]
    local volume=math.min(12500,950+24*math.sqrt(lot.total))
    local standing=.9+(state and state.reputation or 45)/450
    return math.floor(volume*standing*spec.rate/10+.5)*10
end

function Buildings.accept(world,lot,scope,origin)
    local orders=world.state.buildings
    if not Buildings.scopes[scope] or orders[lot.id] or Buildings.progress(lot)>.15 then return false end
    orders[lot.id]={scope=scope,stage=1,fee=Buildings.quote(world.state,lot,scope),desk=Buildings.saveDesk(lot,origin)}
    world.changed=true
    return true
end

function Buildings.inspect(order,progress)
    if order.stage~=1 or progress<Buildings.scopes[order.scope].fraction then return false end
    order.stage=2
    return true
end

function Buildings.claim(world,id)
    local order=world.state.buildings[id]
    if not order or order.stage~=2 then return end
    if not world:recordPayment(order.fee,"building-demolition") then return end
    order.stage=3
    world.state.completed=world.state.completed+1
    world.state.reputation=math.min(100,world.state.reputation+4)
    return order.fee
end

function Buildings.summary(state,lot)
    local order=state and state.buildings[lot.id]
    return {id=lot.id,label=lot.label,stage=order and order.stage or 0,scope=order and order.scope,
        fee=order and order.fee,progress=order and order.stage>=2 and Buildings.scopes[order.scope].fraction
            or lot.progress or 0,
        offers={Buildings.quote(state,lot,1),Buildings.quote(state,lot,2)}}
end
