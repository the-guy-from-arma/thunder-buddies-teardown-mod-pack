local Vehicles={}
AdminVehicles=Vehicles

local road="BUILT-IN/prefab/vehicle/land/"
local excavators="steam-3847424022"
local dozers="steam-3847671166"
local plows="steam-3847670477"
local crewControls="level.thunderbuddies.crew.vehicle_controls"
local bundledDozers="level.thunderbuddies.crew.bundled_dozers"
local handoff="level.thunderbuddies.admin.vehicles."

Vehicles.categories={"All vehicles","Cars","Utility","Commercial","Heavy plant","Crew fleet","Helicopters"}
Vehicles.limit=12

local builtIn={
    {"sedan","Red Sedan","Cars","generic_sedan_red",1,2.6,5.4},
    {"wagon","Blue Station Wagon","Cars","generic_stationwagon_blue_dark",1,2.6,5.6},
    {"muscle","Black Muscle Car","Cars","musclecar_black",4,2.8,5.8},
    {"sports","Green Sports Car","Cars","sportscar_green",4,2.7,5.7},
    {"race","Red Race Car","Cars","racingcar_red",4,2.7,5.6},
    {"taxi","Yellow Taxi","Utility","generic_taxi_yellow",1,2.6,5.5},
    {"pickup","Red Pickup","Utility","pickup_red",2,2.9,6},
    {"patrol","Police Cruiser","Utility","policecar",3,2.8,5.8},
    {"suv","Silver SUV","Utility","suv_silver",2,2.9,6.2},
    {"van","White Cargo Van","Utility","van_white",6,2.9,6.4},
    {"bus","City Bus","Commercial","bus_red_white",5,3.5,12},
    {"box","White Box Truck","Commercial","boxtruck_white",6,3.4,8.2},
    {"cement","Cement Mixer","Commercial","cementtruck_gray_light",6,3.5,9},
    {"semi","Red Semi Truck","Commercial","semitruck_us_red",6,3.5,8.5},
    {"dump","Yellow Dump Truck","Heavy plant","dumptruck_yellow",7,3.8,8},
    {"loader","Wheel Loader","Heavy plant","frontloader_yellow",8,3.6,8},
    {"forklift","Warehouse Forklift","Heavy plant","forklift_small_yellow_electric",8,2.5,4.8},
    {"excavator","Stock Excavator","Heavy plant","excavator_medium_yellow",8,4.2,8.5},
    {"snow","Stock Snowplow","Heavy plant","snowplow_yellow",7,4.1,8},
}
local fleet={
    {"claw","PC-350-B Rotating Claw",excavators,"rotateclaw",1,"rotating-claw",5.2,10.5},
    {"logging","PC-350-C Logging Claw",excavators,"loggingclaw",2,"logging-claw",5.2,10.5},
    {"reach","PC-450 High Reach",excavators,"excavatorbig",3,"high-reach",5.6,13.8},
    {"bucket","PC-350 Standard Bucket",excavators,"excavator",4,"standard-bucket",5,10.5},
    {"demolition","PC-375 Demolition Bucket",excavators,"excavatorbucket",5,"demolition-bucket",5.6,12},
    {"mini","PC-25-C Mini Claw",excavators,"excavatorsmallclaw",6,"mini-claw",3.2,5.8},
    {"dozer","Compact Dozer",dozers,"vehicles/compact-dozer",nil,"compact-dozer",4.5,6.8},
    {"armored","Armored Dozer",dozers,"vehicles/armored-dozer",nil,"armored-dozer",5.3,8.6},
    {"municipal","Municipal Plow",plows,"vehicles/municipal-plow",nil,"municipal-plow",5.3,9},
    {"plow","Pickup Plow",plows,"vehicles/pickup-plow",nil,"pickup-plow",3.8,6.7},
    {"d155a","Komatsu D155A","steam-3691177619","Bulldozer/Bulldozer",11,"komatsu-d155a",5.5,10.5},
}

local helicopters={
    {"uh60-black","UH-60 Black Hawk (Black)","steam-3817694163","uh60_black",18,20},
    {"uh60-olive","UH-60 Black Hawk (Olive)","steam-3817694163","uh60_olive",18,20},
    {"ch47-cargo","CH-47 (Unbreakable)","steam-3758994531","ch47_cargo",20,33},
    {"ch47-crash","CH-47 (Crashable)","steam-3758994531","ch47_cargo_crash",20,33},
}

Vehicles.catalog={}
local byId={}
local function add(item)
    Vehicles.catalog[#Vehicles.catalog+1]=item
    byId[item.id]=item
end
for _,v in ipairs(builtIn) do
    add({id=v[1],name=v[2],category=v[3],path=road..v[4]..".xml",
        image="MOD/vehicles/stock-"..v[5]..".jpg",width=v[6],length=v[7]})
end
for _,v in ipairs(fleet) do
    local path=(v[3]==excavators and "realistic/Spawnable/" or "")..v[4]..".xml"
    add({id=v[1],name=v[2],category="Crew fleet",pack=v[3],path=v[3]..":"..path,
        crewPrefab=v[3]==dozers and path or nil,
        crewKind=v[5],image="MOD/vehicles/"..v[6]..".jpg",width=v[7],length=v[8]})
end
for _,v in ipairs(helicopters) do
    add({id=v[1],name=v[2],category="Helicopters",pack=v[3],path=v[3]..":prefab/"..v[4]..".xml",
        image=v[3]..":preview.jpg",width=v[5],length=v[6]})
end

local function prefabFor(item)
    if not item.pack or HasKey("mods.available."..item.pack) then return item.path end
    if item.crewPrefab and GetBool(bundledDozers) then
        for _,id in ipairs({"steam-3847418870","local-oak-crew-online"}) do
            if HasKey("mods.available."..id) then return id..":"..item.crewPrefab end
        end
    end
end

function Vehicles.availability(item)
    local prefab=prefabFor(item)
    if not prefab then
        if item.category=="Helicopters" then return "Enable this aircraft's Workshop mod in the lobby." end
        if item.id=="d155a" then return "Teardown lists Trainman's Bulldozer Pack under Maps." end
        return "Enable the vehicle pack in the lobby."
    end
    if item.crewKind and not GetBool(crewControls) then return "Start the updated Demolition Crew game mode for machine controls." end
    return nil,prefab
end

local placements={}
local function valid(handle)
    return handle~=0 and IsHandleValid(handle)
end

local function clean(entities)
    for _,handle in ipairs(entities) do if valid(handle) then Delete(handle) end end
end

function Vehicles.count()
    for i=#placements,1,-1 do
        if not valid(placements[i].vehicle) then
            ClearKey(handoff..placements[i].vehicle)
            table.remove(placements,i)
        end
    end
    return #placements
end

function Vehicles.undo()
    local item=placements[Vehicles.count()]
    if not item then return false,"There are no Game Master vehicles to remove." end
    for _,player in ipairs(GetAllPlayers()) do
        if GetPlayerVehicle(player)==item.vehicle then return false,"Everyone must exit the last vehicle first." end
    end
    ClearKey(handoff..item.vehicle)
    clean(item.entities)
    table.remove(placements)
    return true,item.name.." removed."
end

local function coordinate(value,limit)
    return type(value)=="number" and value==value and math.abs(value)<=limit
end

function Vehicles.clearGround(point,halfX,halfZ,height)
    local low=VecAdd(point,Vec(-halfX,.16,-halfZ))
    local high=VecAdd(point,Vec(halfX,height,halfZ))
    QueryRequire("physical")
    if #QueryAabbShapes(low,high)>0 then
        -- Terrain and roads can span the footprint in their bounds while the
        -- occupied voxels sit entirely below it.
        local rows=math.max(1,math.ceil(halfZ*2))
        local columns=math.max(1,math.ceil(halfX*2))
        local down=Vec(0,-1,0)
        for row=0,rows do
            for column=0,columns do
                local x=point[1]+halfX*(2*column/columns-1)
                local z=point[3]+halfZ*(2*row/rows-1)
                QueryRequire("physical")
                if QueryRaycast(Vec(x,high[2],z),down,height-.54,.38) then return false end
            end
        end
    end
    for _,player in ipairs(GetAllPlayers()) do
        local delta=VecSub(GetPlayerTransform(player).pos,point)
        if math.abs(delta[1])<=halfX+.8 and math.abs(delta[3])<=halfZ+.8
            and delta[2]>=-1 and delta[2]<=height+1 then return false end
    end
    return true
end

function Vehicles.footprint(item,yaw)
    local angle=math.rad(yaw)
    local sin,cos=math.abs(math.sin(angle)),math.abs(math.cos(angle))
    return (item.width*cos+item.length*sin)/2,(item.width*sin+item.length*cos)/2
end

function Vehicles.place(id,x,y,z,yaw)
    local item=type(id)=="string" and byId[id]
    if not item or not coordinate(x,8192) or not coordinate(y,4096) or not coordinate(z,8192)
        or not coordinate(yaw,360) then return false,"Invalid vehicle or placement." end
    local unavailable,prefab=Vehicles.availability(item)
    if unavailable then return false,unavailable end
    if Vehicles.count()>=Vehicles.limit then return false,"Vehicle limit reached. Remove a placement before adding another." end

    QueryRequire("physical static")
    local hit,distance,normal=QueryRaycast(Vec(x,y+1.2,z),Vec(0,-1,0),2.4)
    if not hit or normal[2]<.89 then return false,"Aim at level ground." end
    local point=Vec(x,y+1.2-distance,z)
    local halfX,halfZ=Vehicles.footprint(item,yaw)
    if not Vehicles.clearGround(point,halfX,halfZ,5.8) then return false,"The marked area is occupied. Choose a clear space." end

    local rot=QuatEuler(0,yaw,0)
    local ok,entities=pcall(Spawn,prefab,Transform(VecAdd(point,Vec(0,48,0)),rot))
    if not ok or type(entities)~="table" then return false,"Teardown could not load this vehicle." end
    local vehicle,bodies,joints=nil,{},{}
    local lo,hi
    for _,handle in ipairs(entities) do
        local kind=GetEntityType(handle)
        if kind=="vehicle" and not vehicle then vehicle=handle
        elseif kind=="joint" then joints[#joints+1]=handle
        elseif kind=="body" then
            bodies[#bodies+1]=handle
            local a,b=GetBodyBounds(handle)
            lo=lo and Vec(math.min(lo[1],a[1]),math.min(lo[2],a[2]),math.min(lo[3],a[3])) or a
            hi=hi and Vec(math.max(hi[1],b[1]),math.max(hi[2],b[2]),math.max(hi[3],b[3])) or b
        end
    end
    if not vehicle or not lo then clean(entities); return false,"The prefab has no drivable vehicle." end
    if not Vehicles.clearGround(point,(hi[1]-lo[1])/2+.15,(hi[3]-lo[3])/2+.15,hi[2]-lo[2]+.55) then
        clean(entities)
        return false,"This vehicle needs more space."
    end
    local shift=VecSub(VecAdd(point,Vec(0,.16,0)),Vec((lo[1]+hi[1])/2,lo[2],(lo[3]+hi[3])/2))
    for _,body in ipairs(bodies) do
        local transform=GetBodyTransform(body)
        transform.pos=VecAdd(transform.pos,shift)
        SetBodyTransform(body,transform)
        SetBodyVelocity(body,Vec())
        SetBodyAngularVelocity(body,Vec())
    end
    if item.crewKind then
        SetString(handoff..vehicle,item.crewKind.." "..table.concat(joints," "))
    end
    placements[#placements+1]={vehicle=vehicle,entities=entities,name=item.name}
    return true,item.name.." placed."
end
