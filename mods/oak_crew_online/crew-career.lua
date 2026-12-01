local CrewCareer={}
LivingWorld.CrewCareer=CrewCareer
local Buildings=LivingWorld.Buildings
local Save=LivingWorld.Save
local UI=LivingWorld.CareerUI
local Progress=LivingWorld.CrewProgress
Save.prefix="savegame.mod.thunderbuddiescrewcareer."
local store={read=GetString,write=SetString}
local clockKey=Save.prefix.."sessionclock"

-- Each survey box follows one structure in the current Oak Street [MP] 2025 layout.
-- Large terrain shapes, vehicles, and loose furnishings are outside the baseline.
local oakProperties={
    {15,-76,-47,-32,-3}, {16,-75,-46,35,61}, {17,-42,-12,-21,-2},
    {18,-39,-11,38,63}, {20,-5,24,40,63}, {22,31,62,33,61},
    {24,63,90,-8,22}, {25,5,27,-33,0}, {26,64,89,-47,-17},
    {27,2,29,-68,-39}, {28,63,88,-83,-52}, {0,-82,-24,-91,-40},
}

local moonriseProperties={
    {1,-46,-32,-46,-18,"Metro entrance",top=28},
    {2,87,118,10,58,"Waterfront cafes",top=45},
    {3,79,114,-101,-54,"West office building"},
    {4,79,114,-159,-104,"East office building"},
}

local districts={
    {name="Oak Street", workshop="3681291029", scene="2025.xml", prefix="o", minimum=10, bottom=-3, top=21, standing=3, properties=oakProperties},
    {name="Acacia Apartments", workshop="2498343049", scene="map.xml", prefix="a", minimum=1, bottom=1, top=110, standing=3, properties={
        {1,-26,0,-21,5,"Tower 1 · Wood"},
        {2,14,44,-23,7,"Tower 2 · Cladding"},
        {3,-10,20,19,49,"Tower 3 · Brick"},
    }},
    {name="The Soviet Yard", workshop="3714829395", scene="main.xml", prefix="y", minimum=2, bottom=1, top=29, standing=4, properties={
        {1,5,73,15,38,"Furnished apartment block"},
        {2,74,100,-64,7,"Secondary apartment block"},
    }},
    {name="Moonrise District", workshop="3380825756", scene="before.xml", liteScene="beforelite.xml",
        localFolder="thunder_buddies_moonrise_district", prefix="m", minimum=4, bottom=14, top=83,
        standing=16.4, breakableOnly=true, properties=moonriseProperties,
        labels={"Metro entrance","Waterfront cafes","West office building","East office building"}},
}

local world,lots,byShape,ordered
local clock,sessionId
local readOnly,region
local sampleTime,cursor=0,1

local function currentSessionId()
    if type(NetSessionGetCurrent)~="function" then return end
    local ok,session=pcall(NetSessionGetCurrent)
    if ok and type(session)=="table" and type(session.id)=="string" and session.id~="" then
        return session.id
    end
end

local function startClock(minute)
    sessionId=currentSessionId()
    -- A level reload can resume this lobby's clock. Career saves never supply it.
    if sessionId then
        local id,savedMinute=GetString(clockKey):match("^(.*):(%d+)$")
        savedMinute=tonumber(savedMinute)
        if id==sessionId and savedMinute and savedMinute>=minute and savedMinute<=2000000000 then
            minute=savedMinute
        end
    end
    clock=LivingWorld.newWorld({minute=minute})
end

local function districtFor(path,id)
    local scene=path:match("([^/:]+)$")
    for _,district in ipairs(districts) do
        local localMatch=district.localFolder
            and (id=="local-"..district.localFolder:gsub("_","-") or path:find("/"..district.localFolder.."/",1,true))
        if (scene==district.scene or (district.liteScene and scene==district.liteScene))
            and (localMatch or id=="steam-"..district.workshop or path:find(district.workshop,1,true)
                or (district.prefix=="o" and HasKey("mods.available.steam-"..district.workshop))) then
            return district
        end
    end
end

local function clearMoonriseRatingPrompts()
    local prefix="Thank you for downloading the map!"
    for _,shape in ipairs(FindShapes("",true)) do
        if GetDescription(shape):sub(1,#prefix)==prefix then
            SetDescription(shape,"")
        end
    end
end

local function surveyedLots(district)
    local result={}
    local count=0
    for _,box in ipairs(district.properties) do
        local number,x0,x1,z0,z1,label=unpack(box)
        local id=string.format("%s%010x",district.prefix,number)
        label=label or (number==0 and "Gas station" or number.." Oak St.")
        local lot={id=id,label=label,total=0,parts={}}
        local top=box.top or district.top
        QueryRequire("physical")
        for _,shape in ipairs(QueryAabbShapes(Vec(x0,district.bottom,z0),Vec(x1,top,z1))) do
            local a,b=GetShapeBounds(shape)
            local inside=a[1]>=x0 and b[1]<=x1 and a[3]>=z0 and b[3]<=z1
            if inside and b[2]>district.standing and a[2]<top-1 and not IsBodyDynamic(GetShapeBody(shape))
                and (not district.breakableOnly or not HasTag(shape,"unbreakable")) then
                local voxels=GetShapeVoxelCount(shape)
                if voxels>0 then
                    lot.total=lot.total+voxels
                    lot.parts[#lot.parts+1]={shape=shape,voxels=voxels,position=GetShapeWorldTransform(shape).pos}
                end
            end
        end
        if #lot.parts>=8 and lot.total>=1000 then
            lot.point=Vec((x0+x1)*.5,math.max(5,district.bottom),(z0+z1)*.5)
            result[id]=lot
            count=count+1
        end
    end
    return count>=district.minimum and result or {}
end

local function save()
    if readOnly or not world or not world.changed then return end
    if Save.write(store,1,world.state) then world.changed=false end
end

local function publish()
    local rows={}
    for _,lot in ipairs(ordered) do
        local row=Buildings.summary(world.state,lot)
        row.point=lot.point
        local order=world.state.buildings[lot.id]
        row.desk=order and order.desk
        row.worker=Progress.owner(lot.id)
        if row.worker and IsPlayerValid(row.worker) then row.workerName=GetPlayerName(row.worker) end
        rows[#rows+1]=row
    end
    local day,time=clock:clock()
    shared.crewCareer={
        region=region, properties=rows, readOnly=readOnly,
        career={name=world.state.name,day=day,time=time,balance=world.state.balance,
            completed=world.state.completed,reputation=world.state.reputation},
    }
end

function CrewCareer.init()
    Progress.reset()
    world,clock,sessionId=nil,nil,nil
    sampleTime,cursor=0,1
    shared.crewCareer=nil
    local path=GetString("game.levelpath"):lower():gsub("\\","/")
    local id=GetString("game.levelid"):lower()
    local district=districtFor(path,id)
    if district and district.properties==moonriseProperties then clearMoonriseRatingPrompts() end
    lots=Buildings.index(district and district.labels)
    if district and not next(lots) then lots=surveyedLots(district) end
    if not next(lots) then return end
    region=district and district.name or "Demolition district"
    ordered,byShape={},{}
    for _,lot in pairs(lots) do
        ordered[#ordered+1]=lot
        lot.point=lot.point or lot.parts[1].position
        for _,part in ipairs(lot.parts) do byShape[part.shape]=lot.id end
    end
    table.sort(ordered,function(a,b) return a.id<b.id end)
    local state,status=Save.inspect(store,1)
    readOnly=status=="corrupt"
    local fresh=Save.new("Thunder Buddies Crew")
    startClock(fresh.minute)
    world=LivingWorld.newWorld(state or fresh)
    publish()
end

local function measure(lot)
    lot.progress=Buildings.progress(lot)
    return math.floor(lot.progress*lot.total+.5)
end

local function assign(player,lot)
    local owner=Progress.owner(lot.id)
    if owner==player then return "This is already your assignment." end
    if owner then return "This property is already assigned to another worker." end
    local previous=lots[Progress.assignment(player)]
    if previous then Progress.observe(previous.id,measure(previous)) end
    Progress.claim(player,lot.id,measure(lot))
    publish()
    return "Assignment selected: "..lot.label
end

function CrewCareer.worker(player)
    local lot=lots and lots[Progress.assignment(player)]
    return lot and lot.label or "",Progress.total(player)
end

local function nearDesk(order,origin)
    return order and order.desk and Buildings.distance(order.desk,origin)<=6
end

local function nearby(player)
    if GetPlayerVehicle(player)~=0 or GetPlayerHealth(player)<=0 then return end
    local origin=GetPlayerTransform(player).pos
    local lot=Buildings.aim(lots,player,byShape)
    if lot then return lot end
    local nearest,range=nil,6
    for id,order in pairs(world.state.buildings) do
        if lots[id] and nearDesk(order,origin) then
            local distance=Buildings.distance(order.desk,origin)
            if distance<=range then nearest,range=lots[id],distance end
        end
    end
    return nearest
end

function CrewCareer.tick(dt,players,accepted)
    if not world then return end
    clock:advance(dt)
    sampleTime=sampleTime+dt
    if sampleTime>=.35 then
        sampleTime=0
        for _,player in ipairs(players) do
            local row=accepted[player] and nearby(player)
            local id=row and row.id or ""
            if not shared.crewProperty or shared.crewProperty[tostring(player)]~=id then
                shared.crewProperty=shared.crewProperty or {}
                shared.crewProperty[tostring(player)]=id
            end
        end
        for _=1,#ordered do
            local lot=ordered[cursor]
            cursor=cursor%#ordered+1
            local order=world.state.buildings[lot.id]
            if order and (order.stage==1 or Progress.owner(lot.id)) then
                Progress.observe(lot.id,measure(lot))
                if Buildings.inspect(order,lot.progress) then
                    world.changed=true
                    save()
                end
                break
            end
        end
        publish()
    end
end

function CrewCareer.order(player,action,id,scope)
    if not world or type(id)~="string" or not lots[id] then return end
    if GetPlayerVehicle(player)~=0 or GetPlayerHealth(player)<=0 then return end
    local origin=GetPlayerTransform(player).pos
    if action=="building-accept" and type(scope)=="number" and Buildings.scopes[scope] then
        local lot=nearby(player)
        if not lot or lot.id~=id then return "Walk up to the property first." end
        if not Buildings.accept(world,lot,scope,origin) then
            return "The crew already has a work order here, or the property is damaged."
        end
        save()
        assign(player,lot)
        return "Work order signed. Your assignment is "..lot.label.."."
    elseif action=="building-assign" then
        local order=world.state.buildings[id]
        if not order or order.stage==3 then return "Select an active work order." end
        local lot=nearby(player)
        if not lot or lot.id~=id then return "Walk up to the property first." end
        return assign(player,lot)
    elseif action=="building-release" and Progress.owner(id)==player then
        Progress.observe(id,measure(lots[id]))
        Progress.release(player)
        publish()
        return "Assignment released. Another worker can take it."
    end
    if action=="building-claim" then
        local order=world.state.buildings[id]
        if not nearDesk(order,origin) then return "Return to the signing location to collect payment." end
        local fee=Buildings.claim(world,id)
        if not fee then return "Payment is unavailable or has already been collected." end
        local owner=Progress.owner(id)
        if owner then
            Progress.observe(id,measure(lots[id]))
            Progress.release(owner)
        end
        save()
        publish()
        return "Payment deposited in the crew wallet."
    end
end

function CrewCareer.depart(player)
    local id=Progress.assignment(player)
    if id then Progress.observe(id,measure(lots[id])) end
    Progress.depart(player)
    if shared.crewProperty then shared.crewProperty[tostring(player)]=nil end
end

function CrewCareer.finish()
    save()
    if clock and sessionId then
        SetString(clockKey,sessionId..":"..clock.state.minute)
    end
end

function CrewCareer.property(id)
    local view=shared.crewCareer
    if not view then return end
    for _,row in ipairs(view.properties) do
        if row.id==id then return row end
    end
end

function CrewCareer.drawOrder(id,near,notice,send)
    local row=CrewCareer.property(id)
    if not row then return "close" end
    local site={}
    for key,value in pairs(row) do site[key]=value end
    site.onsite=near==id or (row.desk and GetPlayerVehicle()==0
        and Buildings.distance(row.desk,GetPlayerTransform().pos)<=6)
    return UI.building({region=shared.crewCareer.region,career=shared.crewCareer.career,buildingDesk=site,message=notice,
        assignment=true},send)
end

function CrewCareer.drawHud(near)
    if shared.crewCareer then UI.hud(shared.crewCareer,UiHeight()-176) end
    local row=CrewCareer.property(near)
    if row and GetPlayerInteractBody()==0 then UI.buildingPrompt(row) end
end
