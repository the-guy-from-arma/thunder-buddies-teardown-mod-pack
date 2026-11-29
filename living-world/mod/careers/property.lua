local Property = {removal=.70}
LivingWorld.Property=Property
local statusWeight={1,3,9,27,81,243,729,2187,6561}

local function bit(position)
    return math.floor(2^(position-1))
end

function Property.met(state,index)
    return math.floor(state.met/bit(index))%2==1
end

function Property.meet(state,index)
    if Property.met(state,index) then return false end
    state.met=state.met+bit(index)
    return true
end

function Property.status(state, position)
    return math.floor(state.properties/statusWeight[position])%3
end

function Property.setStatus(state, position, value)
    state.properties=state.properties+(value-Property.status(state,position))*statusWeight[position]
end

function Property.robbed(state, position)
    return math.floor(state.robberies/bit(position))%2==1
end

function Property.rob(world, position)
    local state=world.state
    if Property.robbed(state, position) then return false end
    state.robberies=state.robberies+bit(position)
    state.reputation=math.max(0,state.reputation-15)
    world:recordPayment(85,"stolen-cash")
    return true
end

local function count(shapes)
    local total=0
    for _,shape in ipairs(shapes) do
        if IsHandleValid(shape) then total=total+GetShapeVoxelCount(shape) end
    end
    return total
end

local function clearGround(point)
    QueryRequire("physical")
    QueryRejectPlayer(0)
    local top=VecAdd(point,Vec(0,1.5,0))
    local hit,depth,normal=QueryRaycast(top,Vec(0,-1,0),6)
    if not hit or normal[2]<.90 then return end
    local foot=VecAdd(top,Vec(0,.06-depth,0))
    for _,height in ipairs({.48,1.25,1.8}) do
        QueryRequire("physical")
        QueryRejectPlayer(0)
        if QueryClosestPoint(VecAdd(foot,Vec(0,height,0)),.4) then return end
    end
    return foot
end

local function shapesFor(key,position)
    local result={}
    for _,shape in ipairs(FindShapes(key,true)) do
        local value=GetTagValue(shape,key)
        if tonumber(value)==position or (value=="" and position<=3) then result[#result+1]=shape end
    end
    return result
end

function Property.survey(definition)
    local target=shapesFor("lw_contract_target",definition.position)
    local baseline=count(target)
    if baseline<=0 then return end
    local min,max=GetShapeBounds(target[1])
    local center=VecLerp(min,max,.5)
    local staging,owner
    for _,radius in ipairs({5,7,9}) do
        for index=1,16 do
            local angle=index*math.pi/8
            local offset=Vec(math.sin(angle)*radius,min[2]-center[2],math.cos(angle)*radius)
            local candidate=clearGround(VecAdd(center,offset))
            if candidate then
                local eye=VecAdd(candidate,Vec(0,1.6,0))
                local line=VecSub(center,eye)
                local length=VecLength(line)
                QueryRequire("physical")
                local hit,distance,_,shape=QueryRaycast(eye,VecScale(line,1/length),length)
                if not hit or distance>=length-.3 or HasTag(shape,"lw_contract_target") then
                    local side=VecNormalize(Vec(-offset[3],0,offset[1]))
                    local ownerPoint=clearGround(VecAdd(candidate,VecScale(side,2.4)))
                    if ownerPoint and math.abs(ownerPoint[2]-candidate[2])<.55 then
                        staging,owner=candidate,ownerPoint
                        break
                    end
                end
            end
        end
        if staging then break end
    end
    if not staging then return end
    local flank=VecNormalize(VecSub(staging,owner))
    local foremanPost=clearGround(VecAdd(staging,VecScale(flank,2.8)))
    local inspection=foremanPost and clearGround(VecAdd(foremanPost,VecScale(flank,2.3)))
    if not foremanPost then
        foremanPost=clearGround(VecAdd(owner,VecScale(flank,-2.2))) or staging
    end
    inspection=inspection or staging
    return {definition=definition,target=target,baseline=baseline,
        center=center,origin=staging,owner=owner,foremanPost=foremanPost,inspection=inspection}
end

function Property.measure(site)
    return math.max(0,1-count(site.target)/site.baseline)
end

function Property.settle(world,definition,removed)
    local state=world.state
    if Property.status(state,definition.position)~=1 then return end
    if removed<Property.removal then return end
    Property.setStatus(state,definition.position,2)
    state.completed=state.completed+1
    state.reputation=math.min(100,state.reputation+8)
    local agreed=state.rates[definition.position] or 0
    local legacy={1200,900,780}
    world:recordPayment(agreed>0 and agreed or legacy[definition.position] or definition.base or definition.payment,"property")
    return "completed"
end

function Property.quote(state,definition)
    local rounding=math.floor
    local demand=((math.floor(state.minute/1440)+definition.position*7)%5-2)*.025
    local standing=(state.reputation-45)*.003
    local initial=rounding(definition.base*(.9+standing+demand)/5+.5)*5
    local room=definition.style=="careful" and .16 or definition.style=="direct" and .11 or .23
    return {amount=initial, ceiling=initial+rounding(initial*room/5)*5, rounds=0}
end

function Property.counter(offer,requested)
    if offer.rounds>=3 then return "firm" end
    if type(requested)~="number" or requested%1~=0 or requested<1 or requested>99999 then return "invalid" end
    if requested<=offer.amount then return "lower" end
    offer.rounds=offer.rounds+1
    if requested<=offer.ceiling then
        offer.amount=requested
        return "agreed"
    end
    if offer.rounds==3 then return "firm" end
    local move=math.max(5,math.floor((offer.ceiling-offer.amount)*.48/5)*5)
    offer.amount=math.min(offer.ceiling,offer.amount+move)
    return "counter"
end
