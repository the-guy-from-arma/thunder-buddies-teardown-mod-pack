#version 2
#include "living-world/world.lua"
#include "living-world/building.lua"
#include "living-world/slots.lua"
#include "living-world/survey.lua"
#include "living-world/career.lua"
#include "crew-career.lua"
local CrewCareer=LivingWorld.CrewCareer
-- Thunder Buddies Demolition Crew global game mode.
local machines={
 {name='PC-350-B',role='ROTATING CLAW',file='rotateclaw.xml',desc='Grip and pull apart walls and framing.',radius=5},
 {name='PC-350-C',role='LOGGING CLAW',file='loggingclaw.xml',desc='Handle timber and loose demolition material.',radius=5},
 {name='PC-450',role='HIGH REACH',file='excavatorbig.xml',desc='Reach upper floors and roof structures.',radius=6},
 {name='PC-350',role='STANDARD EXCAVATOR',file='excavator.xml',desc='General demolition with a bucket.',radius=5},
 {name='PC-375',role='DEMOLITION BUCKET',file='excavatorbucket.xml',desc='Break down structures and shift rubble.',radius=5},
 {name='PC-25-C',role='MINI CLAW',file='excavatorsmallclaw.xml',desc='Compact machine for tight work areas.',radius=3},
 {name='Compact Dozer',role='COMPACT CRAWLER',pack='dozers',file='vehicles/compact-dozer.xml',desc='A compact crawler for tight sites and cleanup.',radius=4,blade=true,photo='MOD/gfx/compact-dozer-photo.jpg',credit='Spielvogel / CC BY-SA 3.0',photoFocus=.65},
 {name='Armored Dozer',role='HEAVY CRAWLER',pack='dozers',file='vehicles/armored-dozer.xml',desc='A heavy crawler with an enclosed cab and wide blade.',radius=6,blade=true,photo='MOD/gfx/armored-dozer-photo.jpg',credit='Jose Ferrufino / U.S. Army',photoFocus=.44},
 {name='Municipal Plow',role='HEAVY SNOWPLOW',pack='plows',file='vehicles/municipal-plow.xml',desc='Full-width blade for wide roads and winter work.',radius=5,blade=true,angle=true,photo='MOD/gfx/municipal-plow-photo.jpg',credit='Madelyn S. Yepez / U.S. Space Force',photoFocus=.73},
 {name='Pickup Plow',role='COMPACT SNOWPLOW',pack='plows',file='vehicles/pickup-plow.xml',desc='Steerable blade for smaller roads and driveways.',radius=4,blade=true,angle=true,photo='MOD/gfx/pickup-plow-photo.jpg',credit='Sadenäyttely / CC BY-SA 4.0',photoFocus=.54},
 {name='D155A Dozer',role='TRAINMAN BULLDOZER',prefab='steam-3691177619:Bulldozer/Bulldozer.xml',desc='Trainman’s Komatsu-style dozer with hydraulic blade lift.',radius=5,blade=true,dependency='steam-3691177619'}
}
local packs={
    excavators={name='Thunder Buddies - Excavators MP', workshop='steam-3847424022'},
    dozers={name='Thunder Buddies Bulldozers', workshop='steam-3847671166', localId='local-thunder-buddies-bulldozers'},
    plows={name='Thunder Buddies Plows', workshop='steam-3847670477', localId='local-thunder-buddies-plows'},
}
local pages={
    {name='Excavators', items={1,2,3,4,5,6}},
    {name='Bulldozers', items={7,8}},
    {name='Plows', items={9,10}},
}
local fleet={}; local unassigned={}; local cooldown={}; local tickTime=0; local publishTimer=0
local menu='beta'; local selected=1; local fleetPage=1; local keybindPage=1; local notice=''; local noticeTime=0
local property,careerPage= nil,1
local accepted = {}
local localAccepted, localChat = false, false
local chatModActive='mods.available.steam-3620875552.active'
local proximityModActive='mods.available.steam-3812301496.active'
local weatherFireMenuReady='level.thunderbuddies.weather.fire_menu_ready'
local weatherFireMenuRequest='level.thunderbuddies.weather.open_fire_menu'
local crewUIActive='level.thunderbuddies.crew.ui_active'
local voicePhase, voiceChangedAt
local nextVoiceCheck=0
local chatKey, controlsPaused
local confirm=false
local originalTools={}
local toolTimer=0
local function restrictTools(p)
    originalTools[p]=originalTools[p] or {}
    for _,id in ipairs(ListKeys('game.tool')) do
        if originalTools[p][id]==nil then originalTools[p][id]=IsToolEnabled(id,p) end
        SetToolEnabled(id,id=='sledge' and accepted[p] and fleet[p]~=nil,p)
    end
    SetToolEnabled('sledge',accepted[p]==true and fleet[p]~=nil,p)
    SetPlayerSpawnTool('sledge',p)
    if (not accepted[p] or not fleet[p]) and GetPlayerVehicle(p)==0 then SetPlayerTool('',p) end
    if GetPlayerVehicle(p)==0 and accepted[p] and fleet[p] and GetPlayerTool(p)~='sledge' then SetPlayerTool('sledge',p) end
end
local function valid(h) return h and h~=0 and IsHandleValid(h) end
local function playerExists(p) for _,id in ipairs(GetAllPlayers()) do if id==p then return true end end return false end
local function tell(p,s) ClientCall(p,'client.message',s) end
local function resolvePacks()
    local found={}
    for key,pack in pairs(packs) do
        if HasKey('mods.available.'..pack.workshop) then
            found[key]=pack.workshop
        elseif pack.localId and HasKey('mods.available.'..pack.localId) then
            found[key]=pack.localId
        end
    end
    found.trainman=HasKey('mods.available.steam-3691177619')
    return found
end
local function machinePack(machine)
    return machine.pack or (not machine.dependency and 'excavators') or 'trainman'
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
local function machineGroups(entities,machine)
    local groups={arm={},cab={},bucket={},claw={},rotate={},angle={},lift={}}
    for _,j in ipairs(entities) do if IsHandleValid(j) and GetEntityType(j)=='joint' then
        for i=1,6 do if HasTag(j,'arm'..i) then groups.arm[#groups.arm+1]=j end end
        if HasTag(j,'shovel1') or HasTag(j,'shovel2') then groups.cab[#groups.cab+1]=j end
        if HasTag(j,'bucket') then groups.bucket[#groups.bucket+1]=j end
        if HasTag(j,'claw1') or HasTag(j,'claw2') then groups.claw[#groups.claw+1]=j end
        if HasTag(j,'clawjoint') then groups.rotate[#groups.rotate+1]=j end
        if HasTag(j,'clawangle') then groups.angle[#groups.angle+1]=j end
        if machine and machine.dependency and GetJointType(j)=='prismatic' then
            local lo,hi=GetJointLimits(j)
            -- The D155A has guidance joints as well as one 1.5 m hydraulic joint per cylinder.
            if math.abs(lo)<.01 and math.abs(hi-1.5)<.01 then groups.lift[#groups.lift+1]=j end
        end
    end end
    return groups
end
local function deleteMachine(f)
    for _,e in ipairs(f.entities) do if valid(e) then Delete(e) end end
    if machines[f.kind].pack then ClearKey('level.tb.blade.'..f.vehicle) end
end
local function motor(list,v)
    for _,j in ipairs(list) do if valid(j) then SetJointMotor(j,v) end end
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
    local a,c,b,z,r=0,0,0,0,0
    if active then
        local function down(k) return InputDown(k,driver) end
        local lmb,rmb=down('lmb'),down('rmb')
        local up=down('vehicleraise') and not lmb
        local dn=down('vehiclelower') and not rmb
        -- T can reach the server before the client's chat pause does.
        local raiseKey=down('t') and not GetBool(chatModActive)
        if raiseKey or (up and not down('handbrake') and not down('extra6')) or (lmb and not down('shift') and not down('ctrl')) then a=-.2 end
        if down('g') or (dn and not down('handbrake') and not down('extra6')) or (rmb and not down('shift') and not down('ctrl')) then a=.2 end
        if down('f') or (up and down('handbrake')) or (lmb and down('shift') and not down('ctrl')) then c=-.25 end
        if down('h') or (dn and down('handbrake')) or (rmb and down('shift') and not down('ctrl')) then c=.25 end
        if down('r') or (up and down('extra6') and not down('handbrake')) or (lmb and down('ctrl')) then b=-.8 end
        if down('y') or (dn and down('extra6') and not down('handbrake')) or (rmb and down('ctrl')) then b=.8 end
        if down('z') or down('extra4') then z=-.75 end
        if down('x') or down('extra5') then z=.75 end
        if down('c') then r=.9 end
        if down('v') then r=-.9 end
    end
    motor(groups.arm,a); motor(groups.cab,c); motor(groups.bucket,b)
    -- Claw-only variants use R/Y as an accessible alternative to Z/X.
    motor(groups.claw,z~=0 and z or (#groups.bucket==0 and b or 0))
    motor(groups.rotate,r); motor(groups.angle,b)
end

function server.init()
    local level=string.lower(GetString('game.levelid'))
    shared.title=string.find(level,'frustrum',1,true) and 'FRUSTRUM' or 'DEMOLITION DISTRICT'
    shared.packs=resolvePacks()
    refresh()
    for _,s in ipairs(FindShapes('',true)) do RemoveTag(s,'unbreakable') end
    for _,b in ipairs(FindBodies('',true)) do RemoveTag(b,'unbreakable') end
    CrewCareer.init()
    DebugPrint('[Thunder Buddies] Demolition Crew initialized')
end
function server.acceptRules(p)
    if playerExists(p) then accepted[p]=true; ClientCall(p,'client.rulesAccepted') end
end
function server.modal(p,open)
    if playerExists(p) and type(open)=='boolean' then SetBool('level.oak.modal.'..p,open) end
end
function server.careerOrder(player,action,id,scope)
    if not playerExists(player) or not accepted[player] then return end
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
        tell(p,'Enable '..(packs[pack] and packs[pack].name or 'Trainman’s Bulldozer Pack')..' in the lobby, then reload the map.')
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
    local prefab=machine.prefab or package..':'..(authoredHere and machine.file or 'realistic/Spawnable/'..machine.file)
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
    tickTime=tickTime+dt; publishTimer=publishTimer+dt
    toolTimer=toolTimer-dt
    local players=GetAllPlayers()
    for _,p in ipairs(players) do
        if toolTimer<=0 or not originalTools[p] then restrictTools(p) end
        if GetPlayerVehicle(p)==0 and accepted[p] and fleet[p] and GetPlayerTool(p)~='sledge' then SetPlayerTool('sledge',p) end
    end
    if toolTimer<=0 then toolTimer=.25 end
    local departed=GetRemovedPlayers()
    for _,p in ipairs(departed) do
        CrewCareer.depart(p)
        SetBool('level.oak.modal.'..p,false)
        accepted[p]=nil
        cooldown[p]=nil
        if fleet[p] then
            unassigned[fleet[p].vehicle]=fleet[p]
            fleet[p]=nil
        end
    end
    for _,f in pairs(fleet) do driveMachine(f) end
    for vehicle,f in pairs(unassigned) do
        local occupied=false
        for _,id in ipairs(players) do if GetPlayerVehicle(id)==vehicle then occupied=true; break end end
        if occupied and valid(vehicle) then driveMachine(f)
        else
            deleteMachine(f)
            unassigned[vehicle]=nil
        end
    end
    if shared.limit~=GetMaxPlayers() or #departed>0 or publishTimer>1 then refresh(); publishTimer=0 end
    CrewCareer.tick(dt,players,accepted)
end
function server.destroy()
    CrewCareer.finish()
    for _,f in pairs(fleet) do deleteMachine(f) end
    for _,f in pairs(unassigned) do deleteMachine(f) end
    for _,p in ipairs(GetAllPlayers()) do
        for id,enabled in pairs(originalTools[p] or {}) do SetToolEnabled(id,enabled,p) end
    end
end
function client.init()
    menu='beta'; selected=1; fleetPage=1; keybindPage=1; noticeTime=0; localAccepted=false; localChat=false; controlsPaused=nil
    SetBool(crewUIActive,true)
    property,careerPage=nil,1
    voicePhase,voiceChangedAt,nextVoiceCheck=nil,nil,0
    local configuredKey=GetString('savegame.mod.steam-3620875552.open_chat')
    chatKey=configuredKey~='' and configuredKey or 't'
end
function client.destroy() ClearKey(crewUIActive) end
function client.rulesAccepted() localAccepted=true; menu='fleet' end
function client.message(s) notice=s; noticeTime=8 end
local function setMenu(value)
    if not localAccepted and value~='proximity' and value~='voice' and value~='beta' then value='rules' end
    menu=value; confirm=false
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
    if GetBool(proximityModActive) and GetBool('proxchat.typing.'..player) then return true end
    return localChat and (openingChat or GetBool('game.cursor.enabled'))
end
local function checkVoiceReady()
    local now=GetTime()
    if now<nextVoiceCheck then return end
    nextVoiceCheck=now+.4
    if not GetBool(proximityModActive) or GetBool(chatModActive) then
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
    noticeTime=math.max(0,noticeTime-dt)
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
    if not chatFocused and menu~='beta' then
        if InputPressed('k',player) or InputPressed('extra3',player) then
            localChat=false
            setMenu(menu=='fleet' and '' or 'fleet')
        end
        if InputPressed('j',player) then setMenu(menu=='brief' and '' or 'brief') end
        if menu~='' and (InputPressed('esc',player) or InputPressed('menu_cancel',player)) then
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
local amber={.17,.43,.59}; local white={.94,.96,.98}; local muted={.6,.67,.73}
local function color(c,a) UiColor(c[1],c[2],c[3],a or 1) end
local function rect(x,y,w,h,c,a) UiPush(); UiTranslate(x,y); color(c,a); UiRect(w,h); UiPop() end
local function text(x,y,s,size,c,bold)
    UiPush(); UiTranslate(x,y); UiFont(bold and 'bold.ttf' or 'regular.ttf',size); color(c or white); UiAlign('left top'); UiText(s); UiPop()
end
local function button(x,y,w,h,s,primary)
    UiPush(); UiTranslate(x,y); UiAlign('left top'); local bg=primary and amber or {.22,.24,.22}; UiButtonImageBox('ui/common/box-solid-6.png',6,6,bg[1],bg[2],bg[3])
    UiFont('bold.ttf',18); color(white)
    local hit=UiTextButton(s,w,h); UiPop(); return hit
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
    if UiTextButton(localAccepted and 'RULES ACCEPTED  /  EQUIPMENT REGISTER' or 'ACCEPT RULES & OPEN EQUIPMENT REGISTER',560,34) then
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
    local clicked = UiTextButton(label,w,h)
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

local function discordInviteButton(x,y)
    local pulse = voicePulse()
    rounded(x-3,y-3,163,48,7,signal,.08+.26*pulse)
    rounded(x-1,y-1,159,44,6,signal,.32+.68*pulse)
    return action(x,y,157,42,'Discord invite',{.08+.04*pulse,.22+.16*pulse,.50+.26*pulse},white,17)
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
    if activeMod(loaded.dozers) then fleetNames[#fleetNames+1]='compact and armored dozers' end
    if activeMod(loaded.plows) then fleetNames[#fleetNames+1]='municipal and pickup plows' end
    if loaded.trainman and activeMod('steam-3691177619') then fleetNames[#fleetNames+1]='D155A dozer' end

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
    if GetBool(proximityModActive) and not GetBool(chatModActive) then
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
    text(left,y+32,'EARLY BETA  /  BUILD 30',16,warning,true)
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
    local enabled=GetBool(proximityModActive)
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
    local chatStatus='Ask the host to enable Proximity Comms in Global mods.'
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

local function keycap(x,y,key,label)
    rounded(x,y,24,21,3,divider)
    text(x+8,y+3,key,14,white,true)
    text(x+32,y+3,label,15,muted)
end

local function worksiteHud(h,own,vehicle)
    if vehicle~=0 then
        local machine=own and own.vehicle==vehicle and machines[own.kind]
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
        rounded(22,h-126,441,104,6,charcoal,.94)
        rect(22,h-126,441,2,safety)
        text(38,h-114,'Excavator controls',18,white,true)
        text(38,h-89,'LMB / RMB  Arm    Shift + LMB / RMB  Cab',16,white)
        text(38,h-68,'Z / X  Claw    C / V  Rotate claw',16,white)
        text(38,h-47,'Ctrl + LMB / RMB  Bucket    K  Dispatch',16,muted)
        return
    end
    rounded(22,h-108,336,86,6,charcoal,.94)
    rect(22,h-108,336,2,own and signal or safety)
    text(35,h-96,own and own.name..' assigned' or 'Equipment required',19,white,true)
    pulseDot(44,h-62)
    text(58,h-69,'Voice chat here',15,signal,true)
    keycap(177,h-73,'K','Dispatch & keybinds')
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
        {'Curl / uncurl bucket or tilt claw','Ctrl + LMB / RMB','Hold B + RB / LB'},
        {'Open / close claw','Z / X','D-pad Left / Right'},
        {'Rotate claw (rotating models)','C / V','Keyboard only'},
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
    local proximity=GetBool(proximityModActive)
    local oldChat=GetBool(chatModActive)
    local talkKey=GetString('savegame.mod.pcvxkey')
    if talkKey=='' then talkKey='B' else talkKey=string.upper(talkKey) end
    local siteRows={
        {'Equipment Dispatch','K','R3 + D-pad Down'},
        {'Site declaration','J','Open from Dispatch'},
        {'Close a Crew panel','Esc','Select Close in the panel'},
        {'Enter / exit machinery','E','X'},
    }
    if proximity or oldChat then
        siteRows[#siteRows+1]={'Text chat',proximity and 'Enter' or string.upper(chatKey or 't'),'Keyboard only'}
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
        text(x+36,y+566,'Claw rotation and tilt depend on the attachment. Hold A or B before pressing a bumper.',15,muted)
        text(x+36,y+586,'Alternate keys  '..(oldChat and 'G lowers the arm' or 'T / G arm')..'  ·  F / H cab  ·  R / Y bucket or claw tilt',15,muted)
    end
    text(x+36,y+618,'Controller labels use Xbox defaults. Remapped Teardown controls follow your profile.',14,muted)
end

local function fleetPanel(w,h,own)
    local x,y=(w-1168)/2,(h-746)/2
    local count=shared.count or 0
    local limit=shared.limit or GetMaxPlayers()
    rounded(x+4,y+8,1168,746,9,{0,0,0},.6)
    rounded(x,y,1168,746,9,charcoal)

    studioLogo(x+23,y+21,42)
    text(x+80,y+19,'THUNDER BUDDIES STUDIOS',12,safety,true)
    text(x+80,y+36,'Equipment Dispatch',28,white,true)
    if action(x+584,y+20,114,42,'Keybinds',steel,white,17) then keybindPage=fleetPage+1; setMenu('keybinds'); return end
    if action(x+710,y+20,158,42,'Proximity voice',steel,white,17) then setMenu('proximity') end
    if discordInviteButton(x+880,y+20) then setMenu('voice') end
    if action(x+1047,y+20,97,42,'Close',steel,white,17) then setMenu('') end

    local machine=machines[selected]
    if machine.photo then
        equipmentPhoto(x+24,y+80,1120,465,selected)
        photoShade(x+24,y+306,1120,239)
        rounded(x+752,y+103,364,108,6,charcoal,.92)
        text(x+766,y+116,'BLADE CONTROLS',14,safety,true)
        text(x+766,y+140,'LMB / RMB   Raise / lower',17,white)
        text(x+766,y+163,machine.angle and 'Z / X   Angle left / right' or 'RB / LB   Raise / lower',17,white)
        text(x+766,y+187,machine.credit,13,muted)
    elseif machine.blade then
        rounded(x+24,y+80,1120,465,6,steel)
        rect(x+48,y+108,44,3,safety)
        text(x+48,y+129,'Blade controls',23,white,true)
        text(x+48,y+175,'Left mouse raises the blade. Right mouse lowers it.',20,white)
        if machine.angle then text(x+48,y+210,'Z angles the blade left. X angles it right.',20,white) end
        text(x+48,y+255,'Controller uses your vehicle raise and lower bindings.',17,muted)
        if machine.angle then text(x+48,y+280,'Vehicle Extra 4 and Extra 5 angle the blade.',17,muted) end
        rect(x+48,y+375,1072,1,divider)
    else
        equipmentPhoto(x+24,y+80,1120,465,selected)
        photoShade(x+24,y+306,1120,239)
    end
    text(x+48,y+413,machine.role,17,safety,true)
    text(x+45,y+433,machine.name,54,white,true)
    text(x+48,y+498,machine.desc,machine.blade and 18 or 21,white,true)

    local player=GetLocalPlayer()
    if own then
        text(x+727,y+448,'YOUR ASSIGNMENT  /  '..own.name,14,signal,true)
        if action(x+725,y+478,196,45,confirm and 'Confirm return' or 'Return machine',steel,white,17) then
            if confirm then ServerCall('server.returnMachine',player) end
            confirm=not confirm
        end
        if action(x+931,y+478,188,45,'Enter cab',safety,ink,17) then
            ServerCall('server.enterMachine',player)
        end
    else
        text(x+776,y+451,'Delivery finds clear ground within 22 m',15,white)
        if count>=limit then
            rounded(x+776,y+478,343,45,4,steel)
            text(x+798,y+489,'Fleet is full',20,muted,true)
        elseif not (shared.packs and shared.packs[machinePack(machine)]) then
            rounded(x+776,y+478,343,45,4,steel)
            local pack=packs[machinePack(machine)]
            text(x+793,y+490,pack and 'Enable '..pack.name or 'Enable Trainman’s Bulldozer Pack',16,muted,true)
        elseif action(x+776,y+478,343,45,'Request '..machine.name,safety,ink,20) then
            ServerCall('server.request',player,selected)
        end
    end

    rect(x+24,y+545,1120,2,safety)
    for i,page in ipairs(pages) do
        if action(x+24+(i-1)*151,y+554,138,29,page.name,fleetPage==i and amber or steel,white,15) and fleetPage~=i then
            fleetPage=i; selected=page.items[1]; confirm=false
        end
    end
    text(x+997,y+564,count..' / '..limit..' assigned',14,muted,true)
    local items=pages[fleetPage].items
    local visibleCount=#items+(fleetPage==2 and shared.packs and shared.packs.trainman and 1 or 0)
    for slot=1,visibleCount do
        local i=items[slot] or 11
        local item=machines[i]
        local cardX=x+24+(slot-1)*188
        local cardY=y+590
        local isSelected=selected==i
        rect(cardX,cardY,180,95,isSelected and safety or divider)
        if item.blade and not item.photo then
            rect(cardX+2,cardY+2,176,63,steel)
            text(cardX+12,cardY+24,item.role,12,muted,true)
        else
            equipmentPhoto(cardX+2,cardY+2,176,63,i)
        end
        rect(cardX+2,cardY+65,176,28,isSelected and {.22,.19,.13} or steel)
        UiPush(); UiTranslate(cardX,cardY); UiAlign('left top')
        if UiIsMouseInRect(180,95) then
            color(white,.10); UiRect(180,95)
        end
        UiButtonImageBox('ui/common/box-solid-6.png',6,6,1,1,1,0)
        UiFont('bold.ttf',15); color(white,0)
        local clicked=UiTextButton(' ',180,95)
        UiPop()
        if clicked then
            selected=i
            confirm=false
        end
        text(cardX+10,cardY+69,item.name,15,isSelected and safety or white,true)
        if own and own.kind==i then rect(cardX+165,cardY+74,6,14,signal) end
    end

    rect(x+24,y+697,1120,1,divider)
    if action(x+24,y+707,154,28,'Site declaration',steel,white,14) then setMenu('brief') end
    if action(x+185,y+707,100,28,'Site rules',steel,white,14) then setMenu('rules') end
    if action(x+292,y+707,110,28,'Beta notice',steel,white,14) then setMenu('beta') end
    if shared.crewCareer and action(x+409,y+707,150,28,'Crew career',amber,white,14) then
        setMenu('career')
    end
    if IsPlayerHost(player) and GetBool(weatherFireMenuReady) and
        action(x+566,y+707,150,28,'Wildfire settings',amber,white,14) then
        SetBool(weatherFireMenuRequest,true)
        setMenu('')
    end
    text(x+1068,y+714,'ESC  Close',14,muted)
end

local function careerPanel(w,h,near)
    local view=shared.crewCareer
    if not view then setMenu('fleet'); return end
    UiMakeInteractive()
    local x,y=(w-948)/2,(h-655)/2
    rounded(x,y,948,655,8,charcoal)
    rect(x,y,948,3,safety)
    studioLogo(x+23,y+23,46)
    text(x+82,y+21,'THUNDER BUDDIES STUDIOS',13,safety,true)
    text(x+82,y+39,'Crew career',31,white,true)
    if action(x+795,y+24,130,38,'Dispatch',steel,white,16) then setMenu('fleet'); return end
    rect(x+24,y+87,900,1,divider)
    text(x+25,y+103,view.region..'  /  Day '..view.career.day..'  ·  '..view.career.time,17,white,true)
    local bank=tostring(view.career.balance):reverse():gsub('(%d%d%d)','%1,'):gsub(',$',''):reverse()
    text(x+550,y+101,'Crew wallet  $'..bank,19,safety,true)
    text(x+25,y+136,'Sign at a property, clear the agreed scope together, then collect at the signing spot.',16,muted)
    text(x+25,y+172,'PROPERTY',13,muted,true)
    text(x+448,y+172,'WORK ORDER',13,muted,true)
    local perPage=8
    local pages=math.max(1,math.ceil(#view.properties/perPage))
    careerPage=math.min(careerPage,pages)
    local stages={[0]='Available','In progress','Ready for payment','Paid'}
    local start=(careerPage-1)*perPage
    for i=1,perPage do
        local row=view.properties[start+i]
        if not row then break end
        local top=y+195+(i-1)*49
        rounded(x+24,top,900,43,3,steel)
        text(x+38,top+10,row.label,18,white,true)
        local state=stages[row.stage]
        if row.stage==1 then state=state..'  ·  '..math.floor(row.progress*100+.5)..'%' end
        text(x+448,top+12,state,16,row.stage>=2 and signal or white)
        if action(x+746,top+5,165,33,near==row.id and 'Open contract' or 'View property',amber,white,15) then
            openProperty(row.id)
        end
    end
    if view.readOnly then text(x+25,y+602,'The host save could not be read. This session will not overwrite it.',15,safety) end
    if careerPage>1 and action(x+747,y+600,36,29,'<',steel,white,16) then careerPage=careerPage-1 end
    text(x+790,y+605,careerPage..' / '..pages,15,muted)
    if careerPage<pages and action(x+884,y+600,36,29,'>',steel,white,16) then careerPage=careerPage+1 end
end

function client.draw()
    local player=GetLocalPlayer()
    local chatFocused=chatHasFocus(player)
    local near=shared.crewProperty and shared.crewProperty[tostring(player)]
    if menu=='property' then
        local result=CrewCareer.drawOrder(property,near,noticeTime>0 and notice or '',function(action,id,scope)
            ServerCall('server.careerOrder',player,action,id,scope)
        end)
        if result=='close' then setMenu('career') end
        return
    end
    -- World anchored overhead names, clipped to visible nearby players.
    if menu=='' then
        local camera=GetCameraTransform()
        for _,p in ipairs(GetAllPlayers()) do if p~=GetLocalPlayer() then
            local head=VecAdd(GetPlayerPos(p),Vec(0,2.3,0))
            local delta=VecSub(head,camera.pos); local distance=VecLength(delta)
            if distance>.1 and distance<65 then
                QueryRejectPlayer(p); QueryRejectPlayer(GetLocalPlayer())
                local blocked=QueryRaycast(camera.pos,VecNormalize(delta),math.max(0,distance-.3))
                local sx,sy,depth=UiWorldToPixel(head)
                if not blocked and depth>0 and sx>0 and sx<UiWidth() and sy>0 and sy<UiHeight() then
                    UiPush(); UiTranslate(sx,sy); UiAlign('center middle'); UiFont('bold.ttf',17)
                    UiColor(0,0,0,.72); UiRect(220,27); UiColor(1,1,1)
                    UiText(string.sub(GetPlayerName(p),1,26)); UiPop()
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
    elseif menu=='fleet' then
        UiMakeInteractive(); rect(0,0,w,h,{0,0,0},.48); fleetPanel(w,h,own)
    elseif menu=='career' then
        rect(0,0,w,h,{0,0,0},.40); careerPanel(w,h,near)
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
    if noticeTime>0 and not chatFocused and menu~='voice' and menu~='proximity' and menu~='beta' then
        local nw=math.min(w-48,850)
        local nx=(w-nw)/2
        local ny=menu=='fleet' and (h+746)/2+8 or (menu~='' and (h+570)/2+14 or 24)
        rect(nx,ny,nw,54,{.12,.15,.12},.97)
        text(nx+16,ny+17,notice,16,white)
    end
    UiPop()
end

