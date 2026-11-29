local Winter={tile=3,limit=180}
LivingWorld.Winter=Winter

local offsets={}
for x=-6,6 do
    for z=-6,6 do
        local distance=x*x+z*z
        if distance<=37 then offsets[#offsets+1]={x=x,z=z,distance=distance} end
    end
end
table.sort(offsets,function(a,b) return a.distance<b.distance end)

function Winter.new()
    return {tiles={},order=1,nextSweep=0,stormTime=0,cleared=0}
end

function Winter.depth(time)
    if time<8 then return 0 end
    return math.min(3,1+math.floor((time-8)/28))
end

local function erase(tile)
    for _,entity in ipairs(tile.entities or {}) do
        if IsHandleValid(entity) then Delete(entity) end
    end
    tile.entities,tile.depth=nil,0
end

function Winter.clear(state)
    for _,tile in pairs(state.tiles) do erase(tile) end
    state.tiles,state.cleared,state.stormTime={},0,0
end

local function key(x,z)
    return x..":"..z
end

local function baseAt(tilePos)
    local hit,drop,normal=QueryRaycast(VecAdd(tilePos,Vec(0,1.15,0)),Vec(0,-1,0),2.2)
    if hit and normal[2]>=.94 then return tilePos[2]+1.15-drop end
end

local function snowGround(x,z,y)
    local center=Vec(x*Winter.tile,y,z*Winter.tile)
    QueryRequire("physical static")
    local height=baseAt(center)
    if not height then return end
    center[2]=height
    QueryRequire("physical static")
    if QueryRaycast(VecAdd(center,Vec(0,.23,0)),Vec(0,1,0),100) then return end
    for _,delta in ipairs({Vec(1.27,0,1.27),Vec(1.27,0,-1.27),Vec(-1.27,0,1.27),Vec(-1.27,0,-1.27)}) do
        QueryRequire("physical static")
        local corner=baseAt(VecAdd(center,delta))
        if not corner or math.abs(corner-height)>.15 then return end
    end
    QueryRequire("physical")
    if #QueryAabbShapes(VecAdd(center,Vec(-1.36,.24,-1.36)),VecAdd(center,Vec(1.36,.55,1.36)))>0 then return end
    return center
end

local function lay(tile,depth)
    local xml=string.format('<prefab version="2.0.0"><body dynamic="false"><voxbox tags="lw_snow" size="30 %d 30" pos="-1.5 -.025 -1.5" material="dirt" color=".91 .94 .98" strength=".1" density=".22"/></body></prefab>',depth)
    local entities=Spawn(xml,Transform(tile.point),true,false) or {}
    if #entities==0 then return end
    erase(tile)
    tile.entities,tile.depth=entities,depth
end

local function bladeBounds(vehicle)
    local body=GetVehicleBody(vehicle)
    local minimum,maximum
    for _,shape in ipairs(GetBodyShapes(body)) do
        if HasTag(shape,"tb_blade_edge") then
            local low,high=GetShapeBounds(shape)
            if not minimum then minimum,maximum=low,high else
                for axis=1,3 do
                    minimum[axis]=math.min(minimum[axis],low[axis])
                    maximum[axis]=math.max(maximum[axis],high[axis])
                end
            end
        end
    end
    return minimum,maximum
end

local function clearBlade(state,now)
    local vehicle=GetPlayerVehicle(0)
    if vehicle==0 or not HasTag(vehicle,"lw_fleet_plow") or not IsPlayerVehicleDriver(vehicle,0)
        or GetFloat("level.tb.blade."..vehicle..".lift")<3 or GetBool("level.tb.blade."..vehicle..".damaged") then return end
    local forward=TransformToParentVec(GetVehicleTransform(vehicle),Vec(0,0,-1))
    if VecDot(GetBodyVelocity(GetVehicleBody(vehicle)),forward)<.55 then return end
    local low,high=bladeBounds(vehicle)
    if not low then return end
    local radius=Winter.tile*.5
    for x=math.floor((low[1]-radius)/Winter.tile),math.ceil((high[1]+radius)/Winter.tile) do
        for z=math.floor((low[3]-radius)/Winter.tile),math.ceil((high[3]+radius)/Winter.tile) do
            local tile=state.tiles[key(x,z)]
            if tile and tile.depth>0 and math.abs(tile.point[2]-low[2])<.65
                and x*Winter.tile+radius>=low[1] and x*Winter.tile-radius<=high[1]
                and z*Winter.tile+radius>=low[3] and z*Winter.tile-radius<=high[3] then
                erase(tile)
                tile.untilTime=now+32
                state.cleared=state.cleared+1
            end
        end
    end
end

function Winter.step(state,active,elapsed,dt)
    state.stormTime=active and state.stormTime+dt or state.stormTime
    if elapsed<state.nextSweep then return end
    state.nextSweep=elapsed+.18
    clearBlade(state,elapsed)
    if not active or Winter.depth(state.stormTime)==0 then return end
    local position=GetPlayerTransform(0).pos
    local gx,gz=math.floor(position[1]/Winter.tile+.5),math.floor(position[3]/Winter.tile+.5)
    local count=0
    for id,tile in pairs(state.tiles) do
        if math.abs(tile.x-gx)>10 or math.abs(tile.z-gz)>10 then
            erase(tile)
            state.tiles[id]=nil
        else count=count+1 end
    end
    local desired=Winter.depth(state.stormTime)
    for _=1,3 do
        local offset=offsets[state.order]
        state.order=state.order%#offsets+1
        local x,z=gx+offset.x,gz+offset.z
        local id=key(x,z)
        local tile=state.tiles[id]
        if not tile and count<Winter.limit then
            local floor=snowGround(x,z,position[2])
            if floor then
                tile={point=floor,depth=0,x=x,z=z,untilTime=0}
                state.tiles[id]=tile
                count=count+1
            end
        end
        if tile and tile.depth<desired and elapsed>=tile.untilTime then
            lay(tile,tile.depth+1)
            tile.untilTime=elapsed+18
        end
    end
end

function Winter.status(state)
    local depths,largest=0,0
    for _,tile in pairs(state.tiles) do
        if tile.depth>0 then depths=depths+1; largest=math.max(largest,tile.depth) end
    end
    return {depth=largest*10,area=depths*Winter.tile*Winter.tile,cleared=state.cleared*Winter.tile*Winter.tile}
end
