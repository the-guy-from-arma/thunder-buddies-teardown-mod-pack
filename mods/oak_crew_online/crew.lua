#version 2
#include "living-world/map-setup-state.lua"
do
#include "living-world/tool-inventory.lua"
end
local Inventory=ToolInventory
do
#include "proximity/chat_core.lua"
#include "proximity/voice.lua"
#include "proximity/devices.lua"
#include "proximity/heads.lua"
#include "proximity/apicheck.lua"
#include "proximity/padui.lua"
#include "proximity/ping.lua"
#include "proximity/agents.lua"
end
do
#include "crew-comms.lua"
end
local CrewComms=CrewComms
do
#include "living-world/world.lua"
end
do
#include "living-world/building.lua"
end
do
#include "living-world/slots.lua"
end
do
#include "living-world/camera-input.lua"
#include "living-world/survey.lua"
end
do
#include "living-world/navigation.lua"
end
do
#include "living-world/career.lua"
end
do
#include "crew-progress.lua"
end
#include "crew-career.lua"
local CrewCareer=LivingWorld.CrewCareer
local Navigation=LivingWorld.FieldbookNavigation
-- Thunder Buddies Demolition Crew global game mode.
local machines={
 {name='PC-350-B',role='ROTATING CLAW',file='rotateclaw.xml',desc='Grip and pull apart walls and framing.',radius=5,rotates=true},
 {name='PC-350-C',role='LOGGING CLAW',file='loggingclaw.xml',desc='Handle timber and loose demolition material.',radius=5},
 {name='PC-450',role='HIGH REACH',file='excavatorbig.xml',desc='Reach upper floors and roof structures.',radius=6,bucket=true,stickSpeed=.4},
 {name='PC-350',role='STANDARD EXCAVATOR',file='excavator.xml',desc='General demolition with a bucket.',radius=5,bucket=true},
 {name='PC-375',role='DEMOLITION BUCKET',file='excavatorbucket.xml',desc='Break down structures and shift rubble.',radius=5,bucket=true,stickSpeed=.55},
 {name='PC-25-C',role='MINI CLAW',file='excavatorsmallclaw.xml',desc='Compact machine for tight work areas.',radius=3,tilts=true},
 {name='Compact Dozer',role='COMPACT CRAWLER',pack='dozers',file='vehicles/compact-dozer.xml',desc='A compact crawler for tight sites and cleanup.',radius=4,blade=true,photo='MOD/gfx/compact-dozer-photo.jpg',credit='Spielvogel / CC BY-SA 3.0',photoFocus=.65},
 {name='Armored Dozer',role='HEAVY CRAWLER',pack='dozers',file='vehicles/armored-dozer.xml',desc='A heavy crawler with an enclosed cab and wide blade.',radius=6,blade=true,photo='MOD/gfx/armored-dozer-photo.jpg',credit='Jose Ferrufino / U.S. Army',photoFocus=.44},
 {name='Municipal Plow',role='HEAVY SNOWPLOW',pack='plows',file='vehicles/municipal-plow.xml',desc='Full-width blade for wide roads and winter work.',radius=5,blade=true,angle=true,photo='MOD/gfx/municipal-plow-photo.jpg',credit='Madelyn S. Yepez / U.S. Space Force',photoFocus=.73},
 {name='Pickup Plow',role='COMPACT SNOWPLOW',pack='plows',file='vehicles/pickup-plow.xml',desc='Steerable blade for smaller roads and driveways.',radius=4,blade=true,angle=true,photo='MOD/gfx/pickup-plow-photo.jpg',credit='Sadenäyttely / CC BY-SA 4.0',photoFocus=.54},
 {name='Komatsu D155A',role='TRACKED DOZER',file='Bulldozer/Bulldozer.xml',desc='Heavy tracked dozer with powered blade lift.',radius=5,blade=true,dependency='trainman',photo='MOD/gfx/fleet/komatsu-d155a.jpg',credit='Alf van Beem / CC0',photoFocus=.48}
}
local packs={
    excavators={name='Thunder Buddies - Excavators MP', workshop='steam-3847424022'},
    plows={name='Thunder Buddies Plows', workshop='steam-3847670477', localId='local-thunder-buddies-plows'},
    trainman={name='Bulldozer Pack', workshop='steam-3691177619'},
}
local pages={
    {name='Excavators', items={1,2,3,4,5,6}},
    {name='Bulldozers', items={7,8,11}},
    {name='Plows', items={9,10}},
}
local fleet={}; local unassigned={}; local cooldown={}; local tickTime=0; local publishTimer=0
local adminEquipment={}
local adminPlacements='level.thunderbuddies.admin.vehicles'
local crewVehicleControls='level.thunderbuddies.crew.vehicle_controls'
local bundledDozers='level.thunderbuddies.crew.bundled_dozers'
local menu='beta'; local selected=1; local fleetPage=1; local keybindPage=1; local notice=''; local noticeTime=0
local controllerNav,navRail=false,false
local property,careerPage,boardPage=nil,1,1
local accepted = {}
local crewCredentials={}
local crewCredential
local localAccepted, localChat = false, false
local chatModActive='mods.available.steam-3620875552.active'
local weatherFireMenuReady='level.thunderbuddies.weather.fire_menu_ready'
local weatherFireMenuRequest='level.thunderbuddies.weather.open_fire_menu'
local crewUIActive='level.thunderbuddies.crew.ui_active'
local adminCameraReady='level.thunderbuddies.admin.camera_ready'
local adminCameraRequest='level.thunderbuddies.admin.open_camera'
local voicePhase, voiceChangedAt
local nextVoiceCheck=0
local chatKey, controlsPaused
local confirm=false
local originalTools={}
local inventories={}
local worksiteUnavailable=false
local toolTimer=0
local toolPolicy='level.thunderbuddies.admin.tools.'
local crewToolReady='level.thunderbuddies.crew.tool_policy'
local function restrictTools(p,registered)
    originalTools[p]=originalTools[p] or {}
    local inventory=inventories[p] or Inventory.new()
    inventories[p]=inventory
    for _,id in ipairs(registered) do
        if id~='none' then
            if originalTools[p][id]==nil then originalTools[p][id]=IsToolEnabled(id,p) end
            local mode=GetString(toolPolicy..id)
            local enabled=accepted[p]==true and (mode=='on' or (mode~='off' and id=='sledge' and fleet[p]~=nil))
            Inventory.set(inventory,id,enabled,p,mode=='on')
        end
    end
    Inventory.select(inventory,registered,p)
end
local function valid(h) return h and h~=0 and IsHandleValid(h) end
local function playerExists(p) for _,id in ipairs(GetAllPlayers()) do if id==p then return true end end return false end
local function tell(p,s) ClientCall(p,'client.message',s) end
local function resolvePacks()
    local found={dozers='MOD'}
    for key,pack in pairs(packs) do
        if HasKey('mods.available.'..pack.workshop) then
            found[key]=pack.workshop
        elseif pack.localId and HasKey('mods.available.'..pack.localId) then
            found[key]=pack.localId
        end
    end
    return found
end
local function machinePack(machine)
    return machine.pack or machine.dependency or 'excavators'
end
local function missingPackMessage(machine,host)
    local pack=machinePack(machine)
    if pack=='trainman' then
        return 'Teardown loads this pack as a map. Choose a bundled dozer on this site.'
    end
    local name=packs[pack] and packs[pack].name or 'Thunder Buddies Bulldozers'
    if host then return 'Enable '..name..' under Global mods, then reload the map.' end
    return 'The host needs to enable '..name..' for this session.'
end
local function fleetCount()
    local count=0
    for _,f in pairs(fleet) do
        if valid(f.vehicle) then count=count+1 end
    end
    return count
end
local function refresh()
    shared.fleet={}; shared.count=fleetCount(); shared.limit=GetMaxPlayers()
    for p,f in pairs(fleet) do if valid(f.vehicle) then
        local machine=machines[f.kind]
        local item={vehicle=f.vehicle,name=machine.name,kind=f.kind,
            lift=f.groups and f.groups.lift[1],liftPosition=f.liftPosition}
        if machine.pack and machine.blade then
            local key='level.tb.blade.'..f.vehicle
            item.bladeLift=GetFloat(key..'.lift')
            item.bladeAngle=GetFloat(key..'.angle')
            item.liftPosition=GetFloat(key..'.targetLift')
            item.anglePosition=GetFloat(key..'.targetAngle')
            item.bladeDamaged=GetBool(key..'.damaged')
        end
        shared.fleet[tostring(p)]=item
    end end
end
local function publishCrew(players)
    local byVehicle={}
    for _,machine in pairs(fleet) do
        if valid(machine.vehicle) then byVehicle[machine.vehicle]=machine.kind end
    end
    for vehicle,machine in pairs(unassigned) do
        if valid(vehicle) then byVehicle[vehicle]=machine.kind end
    end
    for vehicle,machine in pairs(adminEquipment) do
        if valid(vehicle) then byVehicle[vehicle]=machine.kind end
    end
    local excavators={}
    for vehicle,kind in pairs(byVehicle) do
        if machinePack(machines[kind])=='excavators' then excavators[tostring(vehicle)]=kind end
    end
    shared.excavators=excavators
    local rows={}
    for _,player in ipairs(players) do
        local vehicle=GetPlayerVehicle(player)
        local machine=machines[byVehicle[vehicle]]
        local assignment,voxels=CrewCareer.worker(player)
        rows[#rows+1]={id=player,name=GetPlayerName(player),assignment=assignment,voxels=voxels,
            equipment=machine and machine.name or (vehicle~=0 and 'Map vehicle' or 'On foot')}
    end
    table.sort(rows,function(a,b)
        if a.voxels~=b.voxels then return a.voxels>b.voxels end
        return a.id<b.id
    end)
    shared.crewBoard=rows
end
local function machineGroups(entities,machine)
    local groups={arm={},stick={},cab={},bucket={},claw={},rotate={},lift={}}
    for _,j in ipairs(entities) do if IsHandleValid(j) and GetEntityType(j)=='joint' then
        if HasTag(j,'arm3') or HasTag(j,'arm4') then
            groups.stick[#groups.stick+1]=j
        elseif HasTag(j,'arm1') or HasTag(j,'arm2') or HasTag(j,'arm5') or HasTag(j,'arm6') then
            groups.arm[#groups.arm+1]=j
        end
        if HasTag(j,'shovel1') or HasTag(j,'shovel2') then groups.cab[#groups.cab+1]=j end
        if HasTag(j,'bucket') or HasTag(j,'bucket1') or HasTag(j,'bucket2') or HasTag(j,'clawangle') then
            groups.bucket[#groups.bucket+1]=j
        end
        if HasTag(j,'claw1') or HasTag(j,'claw2') then groups.claw[#groups.claw+1]=j end
        if HasTag(j,'clawjoint') then groups.rotate[#groups.rotate+1]=j end
        if machine and machine.dependency and GetJointType(j)=='prismatic' then
            local lo,hi=GetJointLimits(j)
            -- The D155A has guidance joints as well as one 1.5 m hydraulic joint per cylinder.
            if math.abs(lo)<.01 and math.abs(hi-1.5)<.01 then groups.lift[#groups.lift+1]=j end
        end
    end end
    return groups
end
local function refreshAdminEquipment()
    local mounted={}
    for _,key in ipairs(ListKeys(adminPlacements)) do
        local vehicle=tonumber(key)
        if vehicle and valid(vehicle) and GetEntityType(vehicle)=='vehicle' then
            local entry=adminEquipment[vehicle]
            if not entry then
                local descriptor=GetString(adminPlacements..'.'..key)
                local kind=tonumber(descriptor:match('^%d+'))
                local machine=machines[kind]
                if machine and not machine.pack then
                    local joints={}
                    for joint in descriptor:match('^%d+%s*(.*)$'):gmatch('%d+') do
                        joints[#joints+1]=tonumber(joint)
                    end
                    entry={vehicle=vehicle,kind=kind,groups=machineGroups(joints,machine)}
                end
            end
            mounted[vehicle]=entry
        end
    end
    adminEquipment=mounted
end
local function deleteMachine(f)
    for _,e in ipairs(f.entities) do if valid(e) then Delete(e) end end
    if machines[f.kind].pack then ClearKey('level.tb.blade.'..f.vehicle) end
end
local function motor(list,speed,speeds)
    for _,j in ipairs(list) do
        if valid(j) and not IsJointBroken(j) and speeds[j]~=speed then
            if speed==0 then SetJointMotorTarget(j,GetJointMovement(j),.5)
            else SetJointMotor(j,speed) end
            speeds[j]=speed
        end
    end
end
local function positionTrainmanBlade(f,driver)
    if f.bladeDriving and not driver and valid(f.groups.lift[1]) then
        f.liftPosition=GetJointMovement(f.groups.lift[1])
    end
    f.bladeDriving=driver~=nil and driver~=false
    if driver then
        local function pressed(a,b)
            return InputPressed(a,driver) or InputPressed(b,driver) or InputDown(a,driver) or InputDown(b,driver)
        end
        if pressed('lmb','vehicleraise') then f.liftPosition=.75
        elseif pressed('rmb','vehiclelower') then f.liftPosition=.14 end
    end
    for _,j in ipairs(f.groups.lift) do
        if valid(j) and not IsJointBroken(j) then SetJointMotorTarget(j,f.liftPosition or 0,.35,2500) end
    end
end
local function driveMachine(f)
    local machine=machines[f.kind]
    if machine.pack then return end -- The vehicle prefab owns its blade movement.
    local vehicle=f.vehicle; local groups=f.groups
    local driver=nil
    if valid(vehicle) then
        for _,p in ipairs(GetAllPlayers()) do
            if GetPlayerVehicle(p)==vehicle and IsPlayerVehicleDriver(vehicle,p) then driver=p; break end
        end
    end
    local active=driver and not GetBool('level.oak.modal.'..driver) and not GetBool('proxchat.typing.'..driver)
    if machine.dependency then
        positionTrainmanBlade(f,active and driver)
        return
    end
    if not active and not f.motorSpeeds then return end
    local arm,cab,bucket,claw,rotation=0,0,0,0,0
    if active then
        local function down(k) return InputDown(k,driver) end
        local function direction(left,right) return (left and -1 or 0)+(right and 1 or 0) end
        local mouse=direction(down('lmb'),down('rmb'))
        local pad=direction(down('vehicleraise') and not down('lmb'),down('vehiclelower') and not down('rmb'))
        -- T can reach the server before the client's chat pause does.
        arm=direction(down('t') and not GetBool(chatModActive),down('g'))
        cab=direction(down('f'),down('h'))
        bucket=direction(down('r'),down('y'))
        if mouse~=0 then
            if down('ctrl') then bucket=mouse
            elseif down('shift') then cab=mouse
            else arm=mouse end
        end
        if pad~=0 then
            if down('handbrake') then cab=pad
            elseif down('extra6') then bucket=pad
            else arm=pad end
        end
        rotation=direction(down('v'),down('c'))
        local rotatePad=#groups.rotate>0 and (down('scoreboard') or down('gamepad_button_r3'))
        local left,right=down('extra4'),down('extra5')
        local attachment=direction(down('z') or (left and not rotatePad),down('x') or (right and not rotatePad))
        if rotatePad and left~=right then rotation=-direction(left,right) end
        if machine.bucket then
            if attachment~=0 then bucket=attachment end
        elseif attachment~=0 then claw=attachment
        elseif #groups.bucket==0 then claw=bucket end
    end
    f.motorSpeeds=f.motorSpeeds or {}
    motor(groups.arm,arm*.2,f.motorSpeeds)
    motor(groups.stick,arm*(machine.stickSpeed or .2),f.motorSpeeds)
    motor(groups.cab,cab*.25,f.motorSpeeds)
    motor(groups.bucket,bucket*.8,f.motorSpeeds)
    motor(groups.claw,claw*.75,f.motorSpeeds)
    motor(groups.rotate,rotation*.9,f.motorSpeeds)
end

function server.init()
    worksiteUnavailable=not IsMultiplayer() or IsThunderBuddiesMapSetup()
    if worksiteUnavailable then return end
    CrewComms.initServer()
    SetBool(crewToolReady,true)
    SetBool(crewVehicleControls,true)
    SetBool(bundledDozers,true)
    shared.crewBoard={}
    local level=string.lower(GetString('game.levelid'))
    shared.title=string.find(level,'frustrum',1,true) and 'FRUSTRUM' or 'DEMOLITION DISTRICT'
    shared.packs=resolvePacks()
    refresh()
    for _,s in ipairs(FindShapes('',true)) do RemoveTag(s,'unbreakable') end
    for _,b in ipairs(FindBodies('',true)) do RemoveTag(b,'unbreakable') end
    CrewCareer.init()
    local registered=ListKeys('game.tool')
    for _,player in ipairs(GetAllPlayers()) do restrictTools(player,registered) end
    DebugPrint('[Thunder Buddies] Demolition Crew initialized')
end
function server.acceptRules(p)
    if not worksiteUnavailable and playerExists(p) then accepted[p]=true; ClientCall(p,'client.rulesAccepted') end
end
function server.modal(p,open)
    if playerExists(p) and type(open)=='boolean' then SetBool('level.oak.modal.'..p,open) end
end
function server.careerOrder(player,credential,action,id,scope)
    if not playerExists(player) or not accepted[player] or not crewCredentials[player] or crewCredentials[player]~=credential then return end
    local message=CrewCareer.order(player,action,id,scope)
    if message then tell(player,message) end
end
function server.request(p,kind)
    if not playerExists(p) or type(kind)~='number' or kind%1~=0 or not machines[kind] then return end
    if not accepted[p] then tell(p,'Read and accept the crew rules before requesting a machine.'); return end
    if tickTime<(cooldown[p] or 0) then tell(p,'Dispatch is processing your request. Try again shortly.'); return end
    cooldown[p]=tickTime+3
    if fleet[p] and valid(fleet[p].vehicle) then tell(p,'Return your current machine before requesting another.'); return end
    if fleetCount()>=GetMaxPlayers() then tell(p,'All fleet slots are assigned. Try again when a slot opens.'); return end
    if GetPlayerVehicle(p)~=0 then tell(p,'Exit your vehicle before requesting equipment.'); return end
    local tr=GetPlayerTransform(p)
    local view=GetPlayerCameraTransform(p)
    local forward=TransformToParentVec(view,Vec(0,0,-1)); forward[2]=0
    if VecLength(forward)<.05 then tell(p,'Look toward a clear road, rather than straight up or down.'); return end
    forward=VecNormalize(forward); tr.rot=QuatLookAt(Vec(),forward)
    local machine=machines[kind]
    local pack=machinePack(machine)
    local package=shared.packs[pack]
    if not package then
        tell(p,missingPackMessage(machine,IsPlayerHost(p)))
        return
    end
    local radius=machine.radius
    local pos=nil
    -- Prefer ahead, then find nearby clear level ground instead of forcing camera fiddling.
    for _,distance in ipairs({10,16,22}) do
        for _,angle in ipairs({0,45,-45,90,-90,135,-135,180}) do
            local rad=math.rad(angle)
            local direction=Vec(forward[1]*math.cos(rad)-forward[3]*math.sin(rad),0,forward[1]*math.sin(rad)+forward[3]*math.cos(rad))
            local candidate=VecAdd(tr.pos,VecScale(direction,distance))
            QueryRejectPlayer(p)
            local hit,dist,normal=QueryRaycast(VecAdd(candidate,Vec(0,12,0)),Vec(0,-1,0),30)
            if hit and normal[2]>=.85 and math.abs(12-dist)<2 then
                candidate=VecAdd(candidate,Vec(0,12-dist+.25,0))
                QueryRejectPlayer(p)
                local obstacles=QueryAabbShapes(VecAdd(candidate,Vec(-radius,.5,-radius)),VecAdd(candidate,Vec(radius,7,radius)))
                local clear=#obstacles==0
                for _,other in ipairs(GetAllPlayers()) do
                    if other~=p and VecLength(VecSub(GetPlayerTransform(other).pos,candidate))<radius+2 then clear=false end
                end
                if clear then pos=candidate; tr.rot=QuatLookAt(Vec(),direction); break end
            end
        end
        if pos then break end
    end
    if not pos then tell(p,'No clear delivery space within 22 m. Move to a wider road or choose a smaller machine.'); return end
    local authoredHere=machine.pack~=nil
    local delivery=authoredHere and VecAdd(pos,Vec(0,.4,0)) or pos
    local file=pack=='excavators' and 'realistic/Spawnable/'..machine.file or machine.file
    local prefab=package..(pack=='dozers' and '/' or ':')..file
    local entities=Spawn(prefab,Transform(delivery,tr.rot),true,false) or {}
    local v=0
    for _,e in ipairs(entities) do if GetEntityType(e)=='vehicle' then v=e end end
    if v==0 then for _,e in ipairs(entities) do if valid(e) then Delete(e) end end; tell(p,'Equipment delivery failed.'); return end
    -- Normalize the actual cab position, including any author prefab offsets.
    if not authoredHere then
        local shift=VecSub(pos,GetVehicleTransform(v).pos)
        for _,e in ipairs(entities) do
            if valid(e) and GetEntityType(e)=='body' then
                local bt=GetBodyTransform(e); bt.pos=VecAdd(bt.pos,shift); SetBodyTransform(e,bt)
            end
        end
    end
    local groups=machineGroups(entities,machine)
    local equipment={vehicle=v,entities=entities,kind=kind,groups=groups}
    local hasBlade=not machine.blade or (authoredHere and HasTag(v,'tb_blade_vehicle'))
        or (machine.dependency and #groups.lift>0)
    if not hasBlade then
        deleteMachine(equipment)
        tell(p,'Delivery cancelled because the blade assembly did not load.')
        return
    end
    fleet[p]=equipment
    refresh(); tell(p,machine.name..' delivered nearby. Select Enter cab, or walk to it and press E.')
end
function server.returnMachine(p)
    if not playerExists(p) then return end
    local f=fleet[p]; if not f or not valid(f.vehicle) then tell(p,'You have no assigned machine.'); return end
    for _,id in ipairs(GetAllPlayers()) do if GetPlayerVehicle(id)==f.vehicle then tell(p,'Machine occupied. Everyone must exit before it can be returned.'); return end end
    deleteMachine(f)
    fleet[p]=nil; refresh(); tell(p,'Machine returned to the depot.')
end
function server.enterMachine(p)
    if not playerExists(p) then return end
    local f=fleet[p]
    if not f or not valid(f.vehicle) then tell(p,'Request a machine first.'); return end
    for _,id in ipairs(GetAllPlayers()) do if GetPlayerVehicle(id)==f.vehicle then tell(p,'The machine is already occupied.'); return end end
    if VecLength(VecSub(GetPlayerTransform(p).pos,GetVehicleTransform(f.vehicle).pos))>25 then tell(p,'Walk within 25 metres of your assigned machine first.'); return end
    SetPlayerVehicle(f.vehicle,p)
    ClientCall(p,'client.entered')
end
function server.tick(dt)
    if worksiteUnavailable then return end
    tickTime=tickTime+dt; publishTimer=publishTimer+dt
    toolTimer=toolTimer-dt
    local players=GetAllPlayers()
    CrewComms.serverTick(dt,players)
    local registered=toolTimer<=0 and ListKeys('game.tool')
    for _,p in ipairs(players) do
        if not crewCredentials[p] then
            local value=tostring(math.random(1000000,9999999))..':'..tostring(math.random(1000000,9999999))
            crewCredentials[p]=value
            ClientCall(p,'client.crewAccess',value)
        end
        if registered or not originalTools[p] then restrictTools(p,registered or ListKeys('game.tool')) end
    end
    if toolTimer<=0 then toolTimer=.25 end
    local departed=GetRemovedPlayers()
    for _,p in ipairs(departed) do
        CrewCareer.depart(p)
        SetBool('level.oak.modal.'..p,false)
        accepted[p]=nil
        originalTools[p]=nil
        inventories[p]=nil
        crewCredentials[p]=nil
        cooldown[p]=nil
        if fleet[p] then
            unassigned[fleet[p].vehicle]=fleet[p]
            fleet[p]=nil
        end
    end
    for _,f in pairs(fleet) do driveMachine(f) end
    for _,f in pairs(adminEquipment) do driveMachine(f) end
    for vehicle,f in pairs(unassigned) do
        local occupied=false
        for _,id in ipairs(players) do if GetPlayerVehicle(id)==vehicle then occupied=true; break end end
        if occupied and valid(vehicle) then driveMachine(f)
        else
            deleteMachine(f)
            unassigned[vehicle]=nil
        end
    end
    CrewCareer.tick(dt,players,accepted)
    if shared.limit~=GetMaxPlayers() or #departed>0 or publishTimer>1 then
        refreshAdminEquipment()
        refresh(); publishCrew(players); publishTimer=0
    end
end
function server.destroy()
    if worksiteUnavailable then return end
    ClearKey(crewToolReady)
    ClearKey(crewVehicleControls)
    ClearKey(bundledDozers)
    CrewCareer.finish()
    for _,f in pairs(fleet) do deleteMachine(f) end
    for _,f in pairs(unassigned) do deleteMachine(f) end
    for _,p in ipairs(GetAllPlayers()) do
        for id,enabled in pairs(originalTools[p] or {}) do SetToolEnabled(id,enabled,p) end
    end
end
function client.init()
    worksiteUnavailable=not IsMultiplayer() or IsThunderBuddiesMapSetup()
    if worksiteUnavailable then
        menu=''
        SetBool(crewUIActive,false)
        return
    end
    CrewComms.initClient()
    menu='beta'; selected=1; fleetPage=1; keybindPage=1; noticeTime=0; localAccepted=false; localChat=false; controlsPaused=nil
    SetBool(crewUIActive,true)
    property,careerPage,boardPage,crewCredential=nil,1,1,nil
    voicePhase,voiceChangedAt,nextVoiceCheck=nil,nil,0
    local configuredKey=GetString('savegame.mod.steam-3620875552.open_chat')
    chatKey=configuredKey~='' and configuredKey or 't'
end
function client.destroy() ClearKey(crewUIActive) end
function client.rulesAccepted() localAccepted=true; menu='fleet' end
function client.message(s) notice=s; noticeTime=8 end
function client.crewAccess(value) crewCredential=value end
local function setMenu(value)
    if not localAccepted and value~='proximity' and value~='voice' and value~='beta' then value='rules' end
    menu=value; confirm=false
    if value=='property' or value=='' then LivingWorld.CareerUI.close() end
    if menu~='property' then property=nil end
end
local function openProperty(id)
    if CrewCareer.property(id) then
        setMenu('property')
        property=id
        noticeTime=0
    end
end
function client.entered() setMenu(''); notice='Cab ready. Controls are shown at the lower left.'; noticeTime=6 end
local function chatHasFocus(player,openingChat)
    if CrewComms.available() and GetBool('proxchat.typing.'..player) then return true end
    return localChat and (openingChat or GetBool('game.cursor.enabled'))
end
local function checkVoiceReady()
    local now=GetTime()
    if now<nextVoiceCheck then return end
    nextVoiceCheck=now+.4
    if not CrewComms.available() or GetBool(chatModActive) then
        voicePhase,voiceChangedAt=nil,nil
        return
    end
    local first=HasFile('MOD/../pcvx_tb-ready-0')
    local second=HasFile('MOD/../pcvx_tb-ready-1')
    if first and second then return end
    if not first and not second then
        voicePhase,voiceChangedAt=nil,nil
        return
    end
    if voicePhase~=nil and voicePhase~=first then voiceChangedAt=now end
    voicePhase=first
end
function client.tick(dt)
    if worksiteUnavailable then return end
    noticeTime=math.max(0,noticeTime-dt)
    CrewComms.clientTick(dt,menu~='')
    checkVoiceReady()
    local player=GetLocalPlayer()
    local chatEnabled=GetBool(chatModActive)
    local openingChat=chatEnabled and InputPressed(chatKey,player)
    if chatEnabled then
        if openingChat then localChat=true end
        if InputPressed('return',player) then localChat=false end
    else localChat=false end
    -- Chat owns its input on the client. Its close key may never reach the server.
    local chatFocused=chatHasFocus(player,openingChat)
    local pad=LivingWorld.Survey.usingPad()
    local padOpen=pad and GetPlayerVehicle()==0 and InputDown('grab',player)
        and (InputPressed('scroll_down',player) or InputPressed('scrolldown',player) or InputPressed('menu_down',player))
    if not chatFocused and menu~='beta' then
        if InputPressed('k',player) or (not pad and InputPressed('extra3',player)) or (menu=='' and padOpen) then
            localChat=false
            setMenu((menu=='fleet' or menu=='career' or menu=='leaderboard') and '' or 'fleet')
        elseif InputPressed('j',player) then setMenu(menu=='brief' and '' or 'brief')
        elseif menu~='' and (InputPressed('esc',player) or (pad and Navigation.backPressed())) then
            setMenu(menu=='property' and 'career' or '')
        elseif menu=='' and localAccepted and InputPressed('interact',player) and GetPlayerInteractBody()==0 then
            openProperty(shared.crewProperty and shared.crewProperty[tostring(player)])
        end
    end
    local paused=menu~='' or chatFocused
    if controlsPaused~=paused then
        SetBool(crewUIActive,paused)
        ServerCall('server.modal',player,paused)
        controlsPaused=paused
    end
end
function client.postUpdate()
    if not worksiteUnavailable then CrewComms.postUpdate() end
end
local amber={.17,.43,.59}; local white={.94,.96,.98}; local muted={.6,.67,.73}
local function color(c,a) UiColor(c[1],c[2],c[3],a or 1) end
local function rect(x,y,w,h,c,a) UiPush(); UiTranslate(x,y); color(c,a); UiRect(w,h); UiPop() end
local function text(x,y,s,size,c,bold)
    UiPush(); UiTranslate(x,y); UiFont(bold and 'bold.ttf' or 'regular.ttf',size); color(c or white); UiAlign('left top'); UiText(s); UiPop()
end
local function menuButton(x,y,w,h,label)
    if controllerNav then UiDisableInput() end
    local clicked=UiTextButton(label,w,h)
    if not controllerNav then return clicked end
    local focused,pressed=Navigation.control(x,y,w,h,navRail)
    if focused then
        UiColor(.41,.74,1,1)
        UiRoundedRectOutline(w,h,4,2)
    end
    return pressed
end
local function button(x,y,w,h,s,primary)
    UiPush(); UiTranslate(x,y); UiAlign('left top'); local bg=primary and amber or {.22,.24,.22}; UiButtonImageBox('ui/common/box-solid-6.png',6,6,bg[1],bg[2],bg[3])
    UiFont('bold.ttf',18); color(white)
    local hit=menuButton(x,y,w,h,s); UiPop(); return hit
end
local function label(x,y,key,s)
    rect(x,y,44,25,{.16,.20,.23}); text(x+7,y+3,key,16,amber,true); text(x+57,y+3,s,17,white)
end
local function studioLogo(x,y,size)
    UiPush(); UiTranslate(x,y); UiAlign('left top')
    UiScale(size/128); UiColor(1,1,1); UiImage('MOD/gfx/thunder-buddies-icon.png')
    UiPop()
end
-- Municipal notice: Arial body, monospaced file references, restrained document layout.
local function arrivalNotice(w,h)
    local x,y=(w-1000)/2,(h-700)/2
    local ink={.09,.15,.21}; local gray={.32,.37,.41}; local paper={.96,.955,.93}
    local navy={.055,.12,.19}; local line={.72,.74,.73}
    local function typeAt(dx,dy,s,size,font,c)
        UiPush(); UiTranslate(x+dx,y+dy); UiFont(font or 'arial.ttf',size)
        color(c or ink); UiText(s); UiPop()
    end
    rect(x,y,1000,700,paper)
    rect(x,y,1000,8,navy)
    rect(x+28,y+30,54,54,navy)
    studioLogo(x+32,y+34,46)
    typeAt(100,29,'MUNICIPAL WORKS AUTHORITY',23,'bold.ttf')
    typeAt(100,61,'DEMOLITION DISTRICT  /  SITE OPERATIONS DIVISION',14,'RobotoMono-Regular.ttf',gray)
    typeAt(756,31,'NOTICE 26-001',16,'RobotoMono-Regular.ttf')
    typeAt(756,58,'PUBLIC WORKSITE',13,'RobotoMono-Regular.ttf',gray)
    rect(x+30,y+103,940,2,navy)
    typeAt(30,124,'SITE ENTRY & CONDITIONS OF WORK',30,'bold.ttf')
    typeAt(30,166,'THUNDER BUDDIES  /  DEMOLITION CREW',14,'RobotoMono-Regular.ttf',gray)
    rect(x+30,y+198,940,55,{.88,.90,.89})
    typeAt(45,209,'PURPOSE OF THIS SESSION',13,'bold.ttf')
    typeAt(45,230,'Select a property. Plan the work. Demolish it your way using site machinery.',18)
    local function section(dx,dy,no,title,lines)
        typeAt(dx,dy,no,15,'RobotoMono-Regular.ttf',gray)
        typeAt(dx+36,dy,title,18,'bold.ttf')
        for i,s in ipairs(lines) do typeAt(dx+36,dy+29+(i-1)*23,s,17) end
    end
    rect(x+500,y+274,1,284,line)
    section(30,276,'01','SELECT YOUR PROPERTY',{
        'Choose a building or lot and tell nearby crews.',
        'Agree boundaries before demolition begins.',
        'Respect another crew\'s active work area.'})
    section(530,276,'02','PRESERVATION & ORDERS',{
        'You may choose to preserve a property.',
        'The host may issue a government clearance',
        'order as part of the fictional roleplay.'})
    section(30,382,'03','EQUIPMENT & METHOD',{
        'Press K to request your own assigned machine.',
        'Use equipment and the sledgehammer only.',
        'No bombs, firearms or flamethrowers.'})
    section(530,382,'04','WORKER CONDUCT',{
        'Keep people clear of machinery and collapse.',
        'Do not ram, trap or harass other players.',
        'Return idle equipment through the K menu.'})
    section(30,488,'05','SITE SUPERVISION',{
        'Follow host instructions and roleplay orders.',
        'Resolve property disputes with the host.'})
    section(530,488,'06','ENFORCEMENT',{
        'Breaking these rules may result in a kick.',
        'The host decides and carries out removal.'})
    rect(x+30,y+574,940,1,navy)
    typeAt(30,589,'ACKNOWLEDGEMENT',13,'bold.ttf')
    typeAt(30,610,'By accepting, you agree to follow these site rules and understand that violations may result in a kick.',17)
    UiPush(); UiTranslate(x+30,y+648); UiFont('bold.ttf',18); color(white)
    UiButtonImageBox('ui/common/box-solid-6.png',6,6,navy[1],navy[2],navy[3])
    if menuButton(x+30,y+648,560,34,localAccepted and 'Rules accepted · Open Fieldbook' or 'Accept rules and open Fieldbook') then
        ServerCall('server.acceptRules',GetLocalPlayer())
    end
    UiPop()
    if button(x+625,y+648,345,34,'Optional proximity voice setup',true) then setMenu('proximity') end
end
local invite = 'https://discord.gg/9Nq8yCPYhr'
local charcoal = {.055,.074,.09}
local steel = {.095,.124,.15}
local divider = {.19,.23,.27}
local safety = {1,.74,.35}
local signal = {.41,.74,1}
local discord = {.11,.32,.68}
local ink = {.09,.12,.16}

local function rounded(x,y,w,h,r,c,a)
    UiPush(); UiTranslate(x,y); color(c,a)
    UiRoundedRect(w,h,r)
    UiPop()
end

local function action(x,y,w,h,label,bg,fg,size)
    UiPush(); UiTranslate(x,y); UiAlign('left top')
    UiButtonImageBox('ui/common/box-solid-6.png',6,6,bg[1],bg[2],bg[3])
    UiButtonHoverColor(1.22,1.22,1.22,1)
    UiButtonPressColor(.86,.86,.86,1)
    UiFont('bold.ttf',size or 18); color(fg or white)
    local clicked = menuButton(x,y,w,h,label)
    UiPop()
    return clicked
end

local function voicePulse()
    return (.5+.5*math.sin(GetTime()*4))^2
end

local function pulseDot(x,y)
    local pulse = .45+.55*voicePulse()
    UiPush(); UiTranslate(x,y); UiAlign('center middle')
    color(signal,.34*pulse); UiCircle(10)
    color(signal,pulse); UiCircle(4)
    UiPop()
end

local photoRows = {0,341,682,1024}
local fleetSheet = 'MOD/gfx/fleet-photographs.png'

local function equipmentPhoto(x,y,w,h,index)
    local machine = machines[index]
    if machine.photo then
        local pw,ph = UiGetImageSize(machine.photo)
        if pw>0 and ph>0 then
            local scale = math.max(w/pw,h/ph)
            UiPush(); UiTranslate(x,y); UiAlign('left top'); UiWindow(w,h,true)
            UiTranslate((w-pw*scale)/2,(h-ph*scale)*machine.photoFocus)
            UiScale(scale); UiColor(1,1,1); UiImage(machine.photo); UiPop()
        end
        return
    end
    if index>6 then return end
    local row = math.floor((index-1)/2)
    local left = ((index-1)%2)*768
    local top, bottom = photoRows[row+1], photoRows[row+2]
    local photoWidth,photoHeight = 764,bottom-top-4
    local scale = math.max(w/photoWidth,h/photoHeight)
    UiPush(); UiTranslate(x,y); UiAlign('left top')
    UiWindow(w,h,true)
    UiTranslate((w-photoWidth*scale)/2,(h-photoHeight*scale)/2)
    UiScale(scale); UiColor(1,1,1)
    UiImage(fleetSheet,left+2,top+2,left+766,bottom-2)
    UiPop()
end

local function activeMod(id)
    return id and GetBool('mods.available.'..id..'.active')
end

local function briefingFeatures()
    local loaded=shared.packs or {}
    local fleetNames={}
    if activeMod(loaded.excavators) then fleetNames[#fleetNames+1]='claw, bucket and high-reach excavators' end
    fleetNames[#fleetNames+1]='compact and armored dozers'
    if activeMod(loaded.plows) then fleetNames[#fleetNames+1]='municipal and pickup plows' end
    if activeMod(loaded.trainman) then fleetNames[#fleetNames+1]='D155A dozer' end

    local assignment=#fleetNames>0 and table.concat(fleetNames,' · ') or 'Equipment depends on the packs enabled by the host.'
    local features={{'Equipment Dispatch',assignment,'Press K to request or return a machine and see its controls.'}}
    if activeMod('steam-3847478543') or activeMod('local-oak-admin-tools') then
        features[#features+1]={'Site supervision','The host can issue work orders and resolve site disputes.',
            'Press F4 to ping the host when you need help.'}
    end
    if activeMod('steam-3847658254') or activeMod('local-thunder-buddies-weather') then
        local fireHelp='The host can tune wildfire spread. Active events appear on screen.'
        if IsPlayerHost(GetLocalPlayer()) then
            fireHelp=GetBool(weatherFireMenuReady) and 'Press K and choose Wildfire settings to tune fire limits and spread.' or
                'Open F10 → Fire Settings to tune fire limits and spread.'
        end
        features[#features+1]={'Dynamic Weather','Host-run thunderstorms, windstorms, tornadoes, wildfires and hurricanes.',
            fireHelp}
    end
    if CrewComms.available() and not GetBool(chatModActive) then
        features[#features+1]={'Crew communications','Press Enter for text. For nearby voice, open K → Proximity voice.',
            'Voice requires Thunder Buddies Comms. Choose open mic or push-to-talk.'}
    elseif GetBool(chatModActive) then
        features[#features+1]={'Crew communications','Press '..chatKey:upper()..' to coordinate in the lobby’s text chat.',
            ''}
    end
    return features
end

local function betaNotice(w,h)
    local width,height=1184,744
    local x,y=(w-width)/2,(h-height)/2
    local paper={.965,.956,.929}
    local rulesInk={.098,.134,.165}
    local secondary={.30,.345,.36}
    local rule={.80,.795,.755}
    local warning={.53,.29,.13}
    local blue={.46,.74,1}
    local black={.018,.020,.022}
    rect(0,0,w,h,{.025,.037,.051},.72)
    rounded(x+5,y+11,width,height,8,{0,0,0},.52)
    rect(x,y,width,height,paper)
    rect(x,y,318,height,black)
    rect(x+318,y,1,height,{.10,.11,.12})
    rect(x,y,318,3,safety)

    local brand='MOD/gfx/thunder-buddies-studios.png'
    local brandWidth=UiGetImageSize(brand)
    if brandWidth>0 then
        UiPush(); UiTranslate(x+35,y+27); UiAlign('left top')
        UiScale(248/brandWidth); UiColor(1,1,1); UiImage(brand); UiPop()
    end
    equipmentPhoto(x,y+273,318,228,1)
    rect(x,y+273,318,228,black,.13)
    rect(x,y+500,318,1,divider)

    text(x+23,y+528,'Discord',26,white,true)
    text(x+23,y+567,'Updates and bug reports',15,muted)
    text(x+23,y+599,'Include your map and steps',13,muted)
    text(x+23,y+618,'to reproduce the issue.',13,muted)
    text(x+23,y+668,'[['..invite..';label=discord.gg/9Nq8yCPYhr;color=#9acbff;underline=true]]',14,blue,true)
    UiPush(); UiTranslate(x+202,y+560); UiAlign('left top')
    UiScale(90/296); UiColor(1,1,1); UiImage('MOD/gfx/discord-invite-qr.png'); UiPop()
    text(x+207,y+659,'Scan to join',13,muted)

    local left,right=x+356,x+1146
    text(left,y+32,'EARLY BETA',16,warning,true)
    text(left-3,y+58,'Demolition Crew',65,rulesInk,true)
    text(left,y+142,'Choose a property to demolish or preserve.',24,rulesInk,true)
    text(left,y+181,'Agree on work boundaries with nearby crews and follow any site orders.',19,secondary)

    rect(left,y+222,right-left,76,{.925,.869,.761})
    rect(left,y+222,4,76,{.74,.43,.21})
    text(left+15,y+233,'Expect testing and restarts',18,rulesInk,true)
    text(left+15,y+263,'A restart can reset the map and clear your equipment assignment.',17,rulesInk)

    text(left,y+321,'Included in this session',24,rulesInk,true)
    local features=briefingFeatures()
    for i,feature in ipairs(features) do
        local fy=y+365+(i-1)*64
        rect(left,fy,right-left,1,rule)
        text(left,fy+12,feature[1],17,rulesInk,true)
        local detailX=left+191
        UiPush(); UiTranslate(detailX,fy+10); UiAlign('left top')
        UiFont('regular.ttf',15); color(rulesInk)
        UiWordWrap(right-detailX)
        local _,descriptionHeight=UiText(feature[2])
        UiPop()
        text(detailX,fy+12+descriptionHeight,feature[3],15,secondary)
    end

    rect(left,y+648,right-left,1,rule)
    text(left,y+687,localAccepted and 'Site rules acknowledged' or 'Site rules come next',16,secondary)
    if action(right-253,y+670,253,45,localAccepted and 'Back to Dispatch' or 'Continue to site rules',rulesInk,white,18) then
        setMenu(localAccepted and 'fleet' or 'rules')
    end
end

local function voicePanel(w,h)
    local x,y=(w-700)/2,(h-358)/2
    rect(0,0,w,h,{0,0,0},.70)
    rounded(x,y,700,358,10,charcoal)
    rect(x+28,y+26,644,2,signal)
    pulseDot(x+38,y+58)
    text(x+57,y+48,'Voice chat here',16,signal,true)
    if action(x+532,y+42,140,34,'Dismiss QR',steel,white,16) then setMenu(''); return end
    studioLogo(x+28,y+78,39)
    text(x+76,y+79,'Thunder Buddies Discord',28,white,true)
    text(x+28,y+128,'1.  Scan the QR with your phone camera.',17,white)
    text(x+28,y+158,'2.  Tap the link and accept the invite.',17,white)
    text(x+28,y+190,'On PC, use Open Discord in Thunder Buddies',16,muted)
    text(x+28,y+212,'Comms or open this address in your browser:',16,muted)
    text(x+28,y+239,invite,17,signal,true)
    if action(x+28,y+280,186,40,localAccepted and 'Back to dispatch' or 'Back to site rules',steel,white) then
        setMenu(localAccepted and 'fleet' or 'rules')
    end
    UiPush(); UiTranslate(x+449,y+75); UiAlign('left top')
    UiScale(207/296); UiColor(1,1,1); UiImage('MOD/gfx/discord-invite-qr.png')
    UiPop()
    text(x+466,y+293,'SCAN THE DISCORD INVITE',13,signal,true)
end

local function voiceConnectionLine(x,y,w,lobby,bridge,ready)
    local labels={'Lobby','Companion','Voice room + mic'}
    local states={lobby,bridge,ready}
    local width=w/3
    local green={.46,.86,.69}
    rect(x+width/2,y+11,width*2,2,divider)
    for i=2,#labels do
        if states[i] and states[i-1] then rect(x+(i-1.5)*width,y+11,width,2,green) end
    end
    for i,label in ipairs(labels) do
        local cx=x+(i-.5)*width
        local good=states[i]
        local c=good and green or muted
        rounded(cx-13,y,26,26,8,good and {.10,.33,.25} or steel)
        if good then
            for j=0,4 do rect(cx-7+j,y+12+j,3,2,c) end
            for j=0,8 do rect(cx-3+j,y+16-j,3,2,c) end
        else
            rounded(cx-3,y+10,6,6,3,c)
        end
        UiPush(); UiTranslate(cx,y+31); UiAlign('center top'); UiFont('bold.ttf',15); color(c); UiText(label); UiPop()
        local word=good and (i==3 and 'Ready' or 'Connected') or (i==1 and 'Unavailable' or 'Waiting')
        UiPush(); UiTranslate(cx,y+49); UiAlign('center top'); UiFont('regular.ttf',13); color(muted); UiText(word); UiPop()
    end
end

local function proximityPanel(w,h)
    local enabled=CrewComms.available()
    local lobby=enabled and not GetBool(chatModActive)
    local ready=lobby and voiceChangedAt and GetTime()-voiceChangedAt<3
    local bridge=lobby and (ready or GetString('proxchat.key.talk')~='')
    if ready then
        local x,y=(w-670)/2,(h-364)/2
        rect(0,0,w,h,{0,0,0},.70)
        rounded(x,y,670,364,10,charcoal)
        rect(x+28,y+24,614,2,signal)
        studioLogo(x+28,y+42,48)
        text(x+88,y+45,'THUNDER BUDDIES STUDIOS',13,signal,true)
        text(x+88,y+64,'Proximity voice',30,white,true)
        voiceConnectionLine(x+28,y+116,614,lobby,bridge,ready)
        rounded(x+28,y+194,614,91,7,{.07,.23,.19})
        text(x+48,y+208,'Proximity voice is connected',25,{.55,.92,.73},true)
        text(x+48,y+246,"You're ready. No further setup is needed.",18,white)
        if action(x+28,y+306,152,38,'Back to game',steel,white,16) then setMenu('') end
        if action(x+450,y+306,192,38,'Discord invite',discord,white,16) then setMenu('voice') end
        return
    end
    local x,y=(w-1040)/2,(h-744)/2
    local chatStatus='Restart the session with Demolition Crew as the starting mode.'
    local statusColor=safety
    if enabled then
        if GetBool(chatModActive) then chatStatus='The host must turn off In-Game Chat to use Proximity Comms.'
        else chatStatus='Proximity Comms is active in this lobby.'; statusColor={.46,.86,.69} end
    end
    rect(0,0,w,h,{0,0,0},.70)
    rounded(x,y,1040,744,10,charcoal)
    rect(x+28,y+22,984,2,signal)
    studioLogo(x+28,y+37,48)
    text(x+88,y+38,'THUNDER BUDDIES STUDIOS',13,signal,true)
    text(x+88,y+57,'Set up proximity voice',31,white,true)
    if action(x+899,y+43,113,36,'Close',steel,white,16) then setMenu(''); return end
    text(x+28,y+107,chatStatus,18,statusColor,true)
    voiceConnectionLine(x+28,y+144,984,lobby,bridge,ready)
    text(x+28,y+217,'For text chat, press Enter. To talk to nearby players, follow these four steps.',17,muted)

    local function step(n,title,line1,line2)
        local sy=y+255+(n-1)*99
        rounded(x+28,sy,628,86,6,steel)
        rounded(x+42,sy+14,34,34,5,discord)
        text(x+54,sy+18,tostring(n),21,white,true)
        text(x+91,sy+10,title,20,white,true)
        text(x+91,sy+36,line1,16,white)
        text(x+91,sy+57,line2,16,muted)
        if n<4 then
            rect(x+57,sy+82,4,12,signal)
            for i=0,4 do rect(x+50+i*2,sy+91+i*2,18-i*4,2,signal) end
        end
    end
    step(1,'Download Thunder Buddies Comms','On your PC, open the GitHub release link on our Workshop page.',
        'Download the Windows ZIP. Extract all and open Thunder Buddies Comms.exe.')
    step(2,'Open the app and choose your audio','Open Koetama or Thunder Buddies Comms. Select Proximity Comms.',
        'Pick your microphone and headphones. Use the microphone test.')
    step(3,'Choose a talk mode and turn voice on','Pick Open mic for hands-free, or Push to talk if you prefer a key.',
        'Turn Voice chat on and wait for Ready to talk.')
    step(4,'Switch back to Teardown and speak','With Open mic, speak normally. Stand near another player.',
        'For push to talk, use Enter > Voice and hold B while speaking.')

    rounded(x+676,y+255,336,383,7,steel)
    text(x+695,y+272,'Thunder Buddies Comms',19,white,true)
    text(x+695,y+301,'Scan for the Windows download.',16,muted)
    UiPush(); UiTranslate(x+726,y+331); UiAlign('left top')
    UiScale(236/296); UiColor(1,1,1); UiImage('MOD/gfx/proximity-download-qr.png')
    UiPop()
    text(x+695,y+588,'Assets  >  Windows portable download',16,signal,true)
    text(x+695,y+611,'Extract the ZIP on the PC you play on.',15,muted)
    rect(x+28,y+664,984,1,divider)
    if action(x+28,y+686,181,38,localAccepted and 'Back to dispatch' or 'Back to site rules',steel,white,16) then
        setMenu(localAccepted and 'fleet' or 'rules')
    end
    text(x+513,y+696,'Want a regular voice channel?',16,muted)
    if action(x+795,y+686,217,38,'Easier option: Discord',discord,white,16) then setMenu('voice') end
end

local function worksiteHud(h,own,vehicle)
    if vehicle~=0 then
        if not IsPlayerVehicleDriver(vehicle,GetLocalPlayer()) then return end
        local kind=own and own.vehicle==vehicle and own.kind or (shared.excavators or {})[tostring(vehicle)]
        local machine=machines[kind]
        if machine and machine.blade then
            rounded(22,h-126,441,104,6,charcoal,.94)
            rect(22,h-126,441,2,safety)
            text(38,h-114,machine.name,19,white,true)
            text(38,h-89,'LMB / RMB  Raise / lower blade',16,white)
            if machine.angle then text(38,h-68,'Z / X  Angle blade left / right',16,white) end
            if own.bladeLift or valid(own.lift) then
                local slope=own.bladeLift or GetJointMovement(own.lift)
                local status=machine.dependency and string.format('Blade lift %.2f m',slope)
                    or string.format('Blade lift %.0f deg',slope)
                if own.liftPosition then
                    status=status..(machine.dependency and string.format(' → %.2f m',own.liftPosition)
                        or string.format(' → %.0f',own.liftPosition))
                end
                if machine.angle then
                    status=status..string.format('  /  Angle %.0f°',own.bladeAngle or 0)
                    if own.anglePosition then status=status..string.format(' → %.0f°',own.anglePosition) end
                end
                if own.bladeDamaged or (valid(own.lift) and IsJointBroken(own.lift)) then
                    status='Blade damaged. Return and request a replacement.'
                end
                text(38,h-47,status,15,signal,true)
            end
            return
        end
        if not machine then return end
        local pad=LivingWorld.Survey.usingPad()
        local attachment=machine.bucket and 'bucket' or 'claw'
        local extra=machine.rotates or machine.tilts
        local top=h-(extra and 148 or 126)
        rounded(22,top,441,h-top-22,6,charcoal,.94)
        rect(22,top,441,2,safety)
        text(38,top+11,machine.name..'  /  Excavator controls',18,white,true)
        text(38,top+37,pad and 'RB / LB  Arm    Hold A + RB / LB  Cab'
            or 'LMB / RMB  Arm    Shift + LMB / RMB  Cab',16,white)
        text(38,top+58,pad and ('D-pad Left / Right  Open / close '..attachment)
            or ('Z / X  Open / close '..attachment),16,white)
        if machine.rotates then
            text(38,top+79,pad and 'Hold R3 + D-pad Left / Right  Rotate claw'
                or 'C / V  Rotate claw left / right',16,white)
        elseif machine.tilts then
            text(38,top+79,pad and 'Hold B + RB / LB  Tilt claw'
                or 'Ctrl + LMB / RMB  Tilt claw',16,white)
        end
        text(38,h-47,pad and 'Fieldbook → Keybinds for all controls' or 'K → Keybinds for all controls',15,muted)
        return
    end
    rounded(22,h-108,336,86,6,charcoal,.94)
    rect(22,h-108,336,2,own and signal or safety)
    text(35,h-96,own and own.name..' assigned' or 'Equipment required',19,white,true)
    pulseDot(44,h-62)
    text(58,h-69,'Voice chat here',15,signal,true)
    text(35,h-47,LivingWorld.Survey.usingPad() and 'LT + D-pad Down   Fieldbook' or 'K   Fieldbook',15,muted,true)
end

local function photoShade(x,y,w,h)
    for band=0,23 do
        local ratio=band/23
        rect(x,y+band*h/24,w,h/24+1,{.018,.024,.032},.94*ratio^1.4)
    end
end

local guideTabs={'Worksite','Excavators','Bulldozers','Plows'}
local drivingRows={
    {'Enter / exit cab','E','X'},
    {'Accelerate / brake or reverse','W / S','RT / LT'},
    {'Steer left / right','A / D','Left stick'},
    {'Look around','Mouse','Right stick'},
    {'Handbrake','Space','A'},
}
local liftRow={'Raise / lower blade','LMB / RMB','RB / LB'}
local guideRows={
    {},
    {
        {'Raise / lower arm','LMB / RMB','RB / LB'},
        {'Swing cab left / right','Shift + LMB / RMB','Hold A + RB / LB'},
        {'Open / close bucket or claw','Z / X','D-pad Left / Right'},
        {'Open / close bucket or tilt mini claw','Ctrl + LMB / RMB','Hold B + RB / LB'},
        {'Rotate claw left / right (PC-350-B)','C / V','Hold R3 + D-pad Left / Right'},
    },
    {liftRow},
    {liftRow,{'Angle blade left / right','Z / X','D-pad Left / Right'}},
}

local function keybindPanel(w,h)
    local x,y=(w-1000)/2,(h-652)/2
    rounded(x,y,1000,652,9,charcoal)
    studioLogo(x+26,y+21,42)
    text(x+82,y+20,'EQUIPMENT DISPATCH',13,safety,true)
    text(x+82,y+38,'Keybinds',27,white,true)
    if action(x+798,y+22,176,42,'Back to dispatch',steel,white,16) then setMenu('fleet'); return end
    for i,name in ipairs(guideTabs) do
        if action(x+26+(i-1)*153,y+86,142,36,name,keybindPage==i and amber or steel,white,16) then keybindPage=i end
    end
    local proximity=CrewComms.available()
    local oldChat=GetBool(chatModActive)
    local talkKey=GetString('savegame.mod.pcvxkey')
    if talkKey=='' then talkKey='B' else talkKey=string.upper(talkKey) end
    local siteRows={
        {'Crew Fieldbook','K','Hold LT + D-pad Down on foot'},
        {'Site declaration','J','Open from Dispatch'},
        {'Close a Crew panel','Esc','B'},
        {'Enter / exit machinery','E','X'},
    }
    if proximity or oldChat then
        siteRows[#siteRows+1]={'Text chat',proximity and 'Enter' or string.upper(chatKey or 't'),proximity and 'Click left stick twice' or 'Keyboard only'}
    end
    if proximity then siteRows[#siteRows+1]={'Proximity push to talk','Hold '..talkKey,'Keyboard only'} end

    local rows={}
    if keybindPage==1 then rows=siteRows
    else
        for _,row in ipairs(guideRows[keybindPage]) do rows[#rows+1]=row end
        for _,row in ipairs(drivingRows) do rows[#rows+1]=row end
    end
    text(x+38,y+137,'ACTION',13,safety,true)
    text(x+410,y+137,'KEYBOARD / MOUSE',13,safety,true)
    text(x+701,y+137,'CONTROLLER DEFAULT',13,safety,true)
    for i,row in ipairs(rows) do
        local ry=y+160+(i-1)*39
        rect(x+26,ry,948,37,i%2==1 and steel or charcoal)
        text(x+38,ry+9,row[1],16,white,true)
        text(x+410,ry+9,row[2],16,white)
        text(x+701,ry+9,row[3],16,white)
    end
    if keybindPage==1 and proximity then
        text(x+36,y+577,'Open mic is hands-free. Change the talk key under Enter → Voice.',15,muted)
    elseif keybindPage==2 then
        text(x+36,y+566,'R3 is the right-stick click. Hold it while pressing the D-pad to rotate the PC-350-B claw.',15,muted)
        text(x+36,y+586,'Alternate keys  '..(oldChat and 'G lowers the arm' or 'T / G arm')..'  ·  F / H cab  ·  R / Y bucket or claw tilt',15,muted)
    end
    text(x+36,y+618,'Controller labels use Xbox defaults. Remapped Teardown controls follow your profile.',14,muted)
end

local function fieldText(x,y,w,h,value,size,shade,bold)
    UiPush(); UiTranslate(x,y); UiWindow(w,h,true); UiTextDisableWildcards(true)
    text(0,0,value,size,shade,bold)
    UiPop()
end

local function number(value)
    return (tostring(value):reverse():gsub('(%d%d%d)','%1,'):gsub(',$',''):reverse())
end

local function fleetPanel(x,y,own)
    local count=shared.count or 0
    local limit=shared.limit or GetMaxPlayers()
    text(x,y,'Equipment dispatch',32,white,true)
    text(x+755,y+10,count..' / '..limit..' assigned',15,muted,true)
    for i,page in ipairs(pages) do
        if action(x+(i-1)*140,y+52,132,35,page.name,fleetPage==i and amber or steel,white,15) and fleetPage~=i then
            fleetPage=i; selected=page.items[1]; confirm=false
        end
    end
    local items=pages[fleetPage].items
    local loaded=shared.packs or {}
    for position,i in ipairs(items) do
        local top=y+105+(position-1)*63
        local item=machines[i]
        if action(x,top,255,47,item.name,selected==i and amber or steel,loaded[machinePack(item)] and white or muted,18) then
            selected=i; confirm=false
        end
        if own and own.kind==i then rect(x+12,top+18,4,11,safety) end
    end
    local machine=machines[selected]
    local detail=x+275
    rounded(detail,y+105,635,470,6,steel)
    equipmentPhoto(detail,y+105,635,282,selected)
    photoShade(detail,y+218,635,169)
    text(detail+19,y+278,machine.role,13,safety,true)
    text(detail+18,y+299,machine.name,39,white,true)
    text(detail+20,y+350,machine.desc,17,white)
    if machine.credit then text(detail+20,y+399,machine.credit,12,muted) end
    local player=GetLocalPlayer()
    if own then
        text(detail+20,y+434,'Assigned to you  /  '..own.name,17,signal,true)
        if action(detail+20,y+478,225,44,confirm and 'Confirm return' or 'Return machine',divider,white,16) then
            if confirm then ServerCall('server.returnMachine',player) end
            confirm=not confirm
        end
        if action(detail+257,y+478,358,44,'Enter assigned cab',safety,ink,18) then
            ServerCall('server.enterMachine',player)
        end
    else
        if not loaded[machinePack(machine)] then
            text(detail+20,y+435,machine.dependency and 'D155A unavailable on this site' or 'Vehicle pack missing from this session',19,safety,true)
            text(detail+20,y+467,missingPackMessage(machine,IsPlayerHost(player)),16,muted)
        elseif count>=limit then
            text(detail+20,y+490,'Fleet is full',20,muted,true)
        else
            text(detail+20,y+434,'Delivery finds clear, level ground within 22 m.',16,muted)
            if action(detail+20,y+478,595,44,'Request '..machine.name,safety,ink,18) then
                ServerCall('server.request',player,selected)
            end
        end
    end
end

local function careerPanel(x,y,near)
    text(x,y,'Work log',32,white,true)
    local view=shared.crewCareer
    if not view then
        text(x,y+70,'This site has no surveyed properties. Fleet and freeform demolition are available.',18,muted)
        return
    end
    fieldText(x+501,y+8,409,40,'Crew wallet  $'..number(view.career.balance),20,safety,true)
    text(x,y+48,'Walk up to a property to sign. Return to the signing location to collect payment.',16,muted)
    text(x+12,y+100,'PROPERTY',13,muted,true)
    text(x+232,y+100,'WORK ORDER',13,muted,true)
    text(x+482,y+100,'ASSIGNEE',13,muted,true)
    local perPage=8
    local pageCount=math.max(1,math.ceil(#view.properties/perPage))
    careerPage=math.min(careerPage,pageCount)
    local stages={[0]='Available','In progress','Ready for payment','Paid'}
    local start=(careerPage-1)*perPage
    for i=1,perPage do
        local row=view.properties[start+i]
        if not row then break end
        local top=y+124+(i-1)*47
        rounded(x,top,910,42,4,steel)
        fieldText(x+12,top+10,208,25,row.label,16,white,true)
        local state=stages[row.stage]
        if row.stage==1 then state=state..'  ·  '..math.floor(row.progress*100+.5)..'%' end
        fieldText(x+232,top+11,238,25,state,16,row.stage>=2 and signal or white)
        fieldText(x+482,top+11,226,25,row.workerName or '—',16,muted)
        if action(x+735,top+4,165,34,near==row.id and 'Open contract' or 'View property',amber,white,15) then
            openProperty(row.id); return
        end
    end
    if view.readOnly then text(x,y+538,'The host save is read-only for this session.',15,safety) end
    if careerPage>1 and action(x+656,y+525,84,32,'Previous',steel,white,14) then careerPage=careerPage-1 end
    text(x+756,y+531,careerPage..' / '..pageCount,15,muted)
    if careerPage<pageCount and action(x+818,y+525,92,32,'Next',steel,white,14) then careerPage=careerPage+1 end
end

local function crewBoard(x,y,player)
    text(x,y,'Live crew board',32,white,true)
    text(x,y+51,'Voxels cleared are credited to the assigned worker. Shared work and collapse count.',16,muted)
    local rows=shared.crewBoard or {}
    local perPage=12
    local pageCount=math.max(1,math.ceil(#rows/perPage))
    boardPage=math.min(boardPage,pageCount)
    text(x+12,y+96,'RANK   WORKER',13,muted,true)
    text(x+281,y+96,'ASSIGNMENT',13,muted,true)
    text(x+525,y+96,'EQUIPMENT IN USE',13,muted,true)
    text(x+754,y+96,'VOXELS CLEARED',13,muted,true)
    if #rows==0 then text(x+12,y+137,'Waiting for the host to publish the crew roster.',16,muted) end
    for i=1,perPage do
        local rank=(boardPage-1)*perPage+i
        local row=rows[rank]
        if not row then break end
        local top=y+118+(i-1)*34
        local own=row.id==player
        rounded(x,top,910,31,3,own and {.12,.24,.30} or steel)
        if own then rect(x,top,3,31,signal) end
        text(x+12,top+5,string.format('%02d',rank),15,rank==1 and safety or muted,true)
        fieldText(x+61,top+5,207,22,row.name,16,white,true)
        fieldText(x+281,top+5,229,22,row.assignment~='' and row.assignment or 'Unassigned',16,row.assignment~='' and white or muted)
        fieldText(x+525,top+5,213,22,row.equipment,16,row.equipment=='On foot' and muted or white)
        fieldText(x+754,top+5,143,22,number(row.voxels),16,row.voxels>0 and safety or muted,true)
    end
    if boardPage>1 and action(x+656,y+532,84,32,'Previous',steel,white,14) then boardPage=boardPage-1 end
    if pageCount>1 then text(x+756,y+538,boardPage..' / '..pageCount,15,muted) end
    if boardPage<pageCount and action(x+818,y+532,92,32,'Next',steel,white,14) then boardPage=boardPage+1 end
end

local function fieldbookPanel(w,h,own,near,player)
    local x,y=(w-1168)/2,(h-746)/2
    rounded(x+4,y+8,1168,746,9,{0,0,0},.6)
    rounded(x,y,1168,746,9,charcoal)
    rect(x+208,y+23,1,699,divider)
    studioLogo(x+22,y+24,49)
    text(x+77,y+29,'THUNDER BUDDIES',10,safety,true)
    text(x+77,y+45,'STUDIOS',11,muted,true)
    text(x+22,y+86,'Crew Fieldbook',22,white,true)
    local view=shared.crewCareer
    fieldText(x+231,y+31,752,25,view and view.region..'    /    Day '..view.career.day..'  ·  '..view.career.time
        or shared.title or 'Demolition Crew',15,muted)
    rect(x+231,y+76,910,1,divider)
    navRail=true
    local entries={{'career','Work log'},{'fleet','Fleet'},{'leaderboard','Live crew board'},
        {'keybinds','Keybinds'},{'rules','Site rules'},{'brief','Site declaration'},
        {'proximity','Proximity voice'},{'voice','Discord invite'},{'beta','Beta notice'}}
    for i,entry in ipairs(entries) do
        local top=y+128+(i-1)*46
        local bg=menu==entry[1] and amber or steel
        if entry[1]=='voice' then
            local pulse=voicePulse()
            bg={.08+.04*pulse,.22+.16*pulse,.50+.26*pulse}
            rounded(x+16,top-2,178,43,5,signal,.12+.40*pulse)
        end
        if action(x+18,top,174,39,entry[2],bg,white,16) and menu~=entry[1] then
            if entry[1]=='keybinds' then keybindPage=fleetPage+1 end
            setMenu(entry[1]); navRail=false; return
        end
    end
    local host=IsPlayerHost(player)
    if host and GetBool(adminCameraReady) and action(x+18,y+559,174,39,'Survey camera',steel,white,16) then
        SetBool(adminCameraRequest,true); setMenu(''); navRail=false; return
    end
    if host and GetBool(weatherFireMenuReady) and action(x+18,y+605,174,39,'Wildfire settings',steel,white,16) then
        SetBool(weatherFireMenuRequest,true); setMenu(''); navRail=false; return
    end
    navRail=false
    if action(x+1034,y+23,107,40,'Close',steel,white,16) then setMenu(''); return end
    if menu=='fleet' then fleetPanel(x+231,y+98,own)
    elseif menu=='career' then careerPanel(x+231,y+98,near)
    else crewBoard(x+231,y+98,player) end
    rect(x+231,y+685,910,1,divider)
    local footer=noticeTime>0 and notice or (menu=='leaderboard' and 'Scores cover the current session.' or '')
    fieldText(x+231,y+703,727,25,footer,15,noticeTime>0 and safety or muted)
    text(x+984,y+703,controllerNav and 'D-pad  /  A select  /  B back' or 'K or Esc to close',14,muted)
end

function client.draw()
    if worksiteUnavailable then return end
    local player=GetLocalPlayer()
    local chatFocused=chatHasFocus(player)
    local near=shared.crewProperty and shared.crewProperty[tostring(player)]
    local fieldbook=menu=='fleet' or menu=='career' or menu=='leaderboard'
    controllerNav=menu~='' and not chatFocused and LivingWorld.Survey.usingPad()
    navRail=false
    if menu=='property' then
        local result=CrewCareer.drawOrder(property,near,noticeTime>0 and notice or '',function(action,id,scope)
            if crewCredential then ServerCall('server.careerOrder',player,crewCredential,action,id,scope) end
        end)
        if result=='close' then setMenu('career') end
        CrewComms.draw()
        return
    end
    if controllerNav then
        UiMakeInteractive()
        UiSetCursorState(UI_CURSOR_HIDE_AND_LOCK)
        Navigation.begin(fieldbook and 'crew-fieldbook' or menu)
    else
        Navigation.reset()
    end
    -- World anchored overhead names, clipped to visible nearby players.
    if menu=='' then
        local camera=GetCameraTransform()
        local roster={}
        for _,row in ipairs(shared.crewBoard or {}) do roster[row.id]=row end
        for _,p in ipairs(GetAllPlayers()) do if p~=GetLocalPlayer() then
            local head=VecAdd(GetPlayerPos(p),Vec(0,2.3,0))
            local delta=VecSub(head,camera.pos); local distance=VecLength(delta)
            if distance>.1 and distance<65 then
                QueryRejectPlayer(p); QueryRejectPlayer(GetLocalPlayer())
                local blocked=QueryRaycast(camera.pos,VecNormalize(delta),math.max(0,distance-.3))
                local sx,sy,depth=UiWorldToPixel(head)
                if not blocked and depth>0 and sx>0 and sx<UiWidth() and sy>0 and sy<UiHeight() then
                    local row=roster[p]
                    local detail=row and ((row.assignment~='' and row.assignment..'  /  ' or '')..row.equipment)
                    local left,top=sx-119,sy-(detail and 37 or 23)
                    rounded(left,top,238,detail and 44 or 26,4,charcoal,.86)
                    fieldText(left+9,top+4,220,21,row and row.name or GetPlayerName(p),16,white,true)
                    if detail then fieldText(left+9,top+23,220,18,detail,13,signal) end
                end
            end
        end end
    end
    UiPush()
    local scale=math.min(1,UiWidth()/1216,UiHeight()/806)
    local w,h=UiWidth()/scale,UiHeight()/scale
    UiScale(scale); UiAlign('left top')
    local own=shared.fleet and shared.fleet[tostring(player)]
    local vehicle=GetPlayerVehicle()
    if menu=='' then
        if not chatFocused then
            worksiteHud(h,own,vehicle)
            if localAccepted and vehicle==0 then CrewCareer.drawHud(near) end
        end
    elseif menu=='beta' then
        UiMakeInteractive()
        betaNotice(w,h)
    elseif menu=='rules' then
        UiMakeInteractive()
        rect(0,0,w,h,{0,0,0},.65)
        arrivalNotice(w,h)
    elseif menu=='voice' then
        UiMakeInteractive(); voicePanel(w,h)
    elseif menu=='proximity' then
        UiMakeInteractive(); proximityPanel(w,h)
    elseif fieldbook then
        UiMakeInteractive(); rect(0,0,w,h,{0,0,0},.48); fieldbookPanel(w,h,own,near,player)
    elseif menu=='keybinds' then
        UiMakeInteractive(); rect(0,0,w,h,{0,0,0},.58); keybindPanel(w,h)
    else
        UiMakeInteractive()
        rect(0,0,w,h,{0,0,0},.32)
        local x,y=(w-760)/2,(h-570)/2
        UiPush(); UiTranslate(x,y); UiColor(.10,.11,.10,.97)
        UiImageBox('ui/common/box-solid-6.png',760,570,6,6); UiPop()
        text(x+28,y+24,'THUNDER BUDDIES DEMOLITION CREW',28,white,true)
        text(x+28,y+64,'Municipal Works  /  Semi-roleplay demolition',17,muted)
        if localAccepted and button(x+616,y+24,116,36,'Close',false) then setMenu('') end
        if button(x+28,y+100,145,36,'Briefing',menu=='brief') then setMenu('brief') end
        if button(x+185,y+100,145,36,'Machinery',menu=='fleet') then setMenu('fleet') end
        if button(x+342,y+100,145,36,'Rules',menu=='rules') then setMenu('rules') end
        text(x+570,y+110,'Fleet '..(shared.count or 0)..' / '..(shared.limit or GetMaxPlayers()),17,muted)
        rect(x+28,y+151,704,1,{.32,.34,.32})
        local ink={.13,.15,.17}
        local faint={.36,.35,.31}
        rect(x+28,y+165,704,347,{.91,.89,.82},1)
        rect(x+40,y+177,680,323,{.78,.75,.66},1)
        rect(x+42,y+179,676,319,{.95,.93,.87},1)
        text(x+62,y+192,shared.title or 'DEMOLITION DISTRICT',22,ink,true)
        text(x+62,y+220,'OFFICE OF THE MUNICIPAL COMMISSIONER',14,faint)
        text(x+560,y+195,'ORDER NO. 26-001',14,ink,true)
        rect(x+62,y+244,636,1,faint)
        text(x+62,y+255,'WORKSITE DECLARATION AND ROLEPLAY ORDERS',19,ink,true)
        text(x+62,y+285,'Crews may select a property for demolition or preservation.',16,ink)
        text(x+62,y+307,'The host may issue fictional government orders requiring clearance.',16,ink)
        text(x+62,y+339,'1. Agree work areas with nearby crews; choose your demolition method.',15,ink)
        text(x+62,y+361,'2. Use sledgehammers and assigned machinery; maintain worker clearance.',15,ink)
        text(x+62,y+383,'3. Accept site rules. Violations may result in removal by the host.',15,ink)
        text(x+62,y+418,'/s/ Eleanor Ward',21,ink)
        text(x+390,y+418,'/s/ Thomas Hale',21,ink)
        rect(x+62,y+445,260,1,faint)
        rect(x+390,y+445,260,1,faint)
        text(x+62,y+452,'Eleanor Ward | Municipal Commissioner',13,ink)
        text(x+390,y+452,'Thomas Hale | Clerk, Office of Record',13,ink)
        text(x+62,y+478,'ISSUED 28 NOV 2026   |   EFFECTIVE UPON POSTING',12,faint)
        text(x+470,y+478,'FICTIONAL ROLEPLAY DOCUMENT',11,faint)
        if button(x+28,y+525,300,32,'Acknowledge & choose machinery',true) then setMenu('fleet') end
        text(x+460,y+533,'J  View order',16,muted)
    end
    if noticeTime>0 and not fieldbook and not chatFocused and menu~='voice' and menu~='proximity' and menu~='beta' then
        local nw=math.min(w-48,850)
        local nx=(w-nw)/2
        local ny=menu~='' and (h+570)/2+14 or 24
        rect(nx,ny,nw,54,{.12,.15,.12},.97)
        text(nx+16,ny+17,notice,16,white)
    end
    UiPop()
    CrewComms.draw()
end

