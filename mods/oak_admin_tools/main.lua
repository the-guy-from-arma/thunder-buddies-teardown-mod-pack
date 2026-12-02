#version 2
#include "map-setup-state.lua"
do
#include "tool-inventory.lua"
end
do
#include "tool-policy.lua"
end
#include "camera-input.lua"
do
#include "vehicle-placement.lua"
end
do
#include "vehicle-browser.lua"
end
-- Global overlay for the Thunder Buddies Demolition Crew game mode.
local ToolPolicy=AdminToolPolicy
local worksiteUnavailable=false
local Vehicles,Browser=AdminVehicles,AdminVehicleBrowser
local admins, sessions, frozen, dragged, originals = {}, {}, {}, {}, {}
local surveys, clock, refreshAt, surveyAt = {}, 0, 0, 0
local uiOpen, token, selected, message, messageUntil = false, nil, nil, '', 0
local confirmAction, confirmUntil = '', 0
local overview, camera, cameraPitch, cameraYaw = false, nil, -45, 0
local cameraSpeed, cameraVelocity, cameraChat = 16, nil, false
local cameraRoll, orbitPoint, orbitDistance = 0, nil, 60
local escortActive = false
local panelTab, rosterTab, rosterPage = 'admin', 'current', 1
local toolPage,toolRefresh=1,0
local roster, departed, rosterSelected, rosterRefresh = {}, {}, nil, 0
local rosterOwner, rosterAvailable, kickPending = false, false, nil
local padEnabled, padGain, padDeadzone, padInvert = true, 1, .15, false
local padChord = false
local vehicleChord = false
local padDescend
local history, knownPlayers = {}, {}
local params = {'godMode','flyMode','walkingSpeed','jumpSpeed','disableInteract'}
local function exists(p) return type(p)=='number' and IsPlayerValid(p) end
local function permitted(p) return exists(p) and IsPlayerHost(p) end
local cameraReady='level.thunderbuddies.admin.camera_ready'
local cameraRequest='level.thunderbuddies.admin.open_camera'
local function tell(p,s) ClientCall(p,'client.notice',s) end
local helpKeys, helpNext, helpActive = {}, {}, {}
local helpToken, helpName, helpUntil, helpPlayer = nil, '', 0, nil
function client.helpAccess(value) helpToken=value end
function client.helpAlert(player,name)
    helpPlayer=player; helpName=tostring(name); helpUntil=GetTime()+5
end
function server.requestHelp(player,credential)
    if not exists(player) or not helpKeys[player] or helpKeys[player]~=credential then return end
    if clock<(helpNext[player] or 0) then tell(player,'Admin request cooldown: wait 15 seconds between pings.'); return end
    helpNext[player]=clock+15; helpActive[player]=clock+5
    for _,host in ipairs(GetAllPlayers()) do
        if IsPlayerHost(host) then ClientCall(host,'client.helpAlert',player,GetPlayerName(player)) end
    end
    tell(player,'Admin notified. Your blue location marker lasts five seconds.')
end
local orderSerial, orderDeadline, orderNext = 0, 0, 0
local orderLocation, orderDraft = '', {'','',''}
local dismissedOrder = 0
local orderPresets = {
    {'Demolish property','Demolish the designated property using assigned equipment.'},
    {'Preserve property','Preserve the designated property. Stop demolition and keep machinery clear.'},
    {'Stop work','Stop all work in the designated area. Park equipment and await host instructions.'},
    {'Clear debris','Clear debris from the designated area using assigned machinery.'},
    {'Evacuate area','Leave the designated area immediately. Keep clear until the host authorizes return.'},
    {'Return equipment','Return idle machinery through the K menu and report for reassignment.'}
}
local function cleanOrder(s,limit)
    if type(s)~='string' then return '' end
    return string.sub((s:gsub('[%c]',' '):gsub('%s+',' '):match('^%s*(.-)%s*$')),1,limit)
end
function server.issueOrder(actor,credential,location,directive)
    local auth=sessions[actor]
    if not exists(actor) or not IsPlayerHost(actor) or not auth or auth.token~=credential then return end
    if clock<orderNext then tell(actor,'Wait five seconds between government orders.'); return end
    location=cleanOrder(location,72); directive=cleanOrder(directive,234)
    if location=='' or directive=='' then tell(actor,'Enter a property / location and an activity before issuing.'); return end
    orderSerial=orderSerial+1; orderDeadline=clock+60; orderNext=clock+5
    shared.governmentOrder={id=orderSerial,location=location,text=directive,issuer=GetPlayerName(actor)}
    shared.orderRemaining=60
    local log=shared.orderHistory or {}
    table.insert(log,1,shared.governmentOrder); if #log>5 then table.remove(log) end
    shared.orderHistory=log
    tell(actor,'Government order '..orderSerial..' issued to all workers for 60 seconds.')
end

local function save(p)
    if originals[p] then return end
    originals[p]={}
    for _,k in ipairs(params) do originals[p][k]=GetPlayerParam(k,p) end
end
local function key(p) return tostring(p) end
local function issue(p)
    -- Per-admin capability sent only to its recipient, never through shared state.
    local t=tostring(math.random(10000000,99999999))..':'..tostring(math.random(10000000,99999999))..':'..tostring(clock)
    sessions[p]={token=t,next=0}
    ClientCall(p,'client.access',t)
end
local function release(p)
    local f=frozen[p]
    frozen[p]=nil
    if f and exists(p) then
        SetPlayerParam('walkingSpeed',f.walk,p)
        SetPlayerParam('jumpSpeed',f.jump,p)
        SetPlayerParam('disableInteract',f.interact,p)
    end
end
local function freeze(p)
    save(p)
    frozen[p]={transform=GetPlayerTransform(p),walk=GetPlayerParam('walkingSpeed',p),jump=GetPlayerParam('jumpSpeed',p),interact=GetPlayerParam('disableInteract',p)}
    SetPlayerVehicle(0,p)
    SetPlayerParam('walkingSpeed',0,p); SetPlayerParam('jumpSpeed',0,p)
    SetPlayerParam('disableInteract',true,p)
end
local function stopDrag(owner)
    local d=dragged[owner]
    if not d then return end
    release(d.target)
    dragged[owner]=nil
    if permitted(owner) then ClientCall(owner,'client.escortEnded') end
end
local function restore(p)
    release(p)
    if exists(p) and originals[p] then
        for k,v in pairs(originals[p]) do SetPlayerParam(k,v,p) end
    end
    originals[p]=nil
end
local function publish()
    local list={}
    for _,p in ipairs(GetAllPlayers()) do
        list[#list+1]={id=p,name=GetPlayerName(p),host=IsPlayerHost(p),admin=permitted(p),frozen=frozen[p]~=nil,
            god=GetPlayerParam('godMode',p),fly=GetPlayerParam('flyMode',p)}
    end
    shared.players=list
    local rows={}
    for i,s in ipairs(surveys) do rows[i]={name=s.name,changed=s.changed,total=#s.shapes,loss=s.loss,ready=s.ready} end
    shared.surveys=rows
end
local function survey(p)
    if #surveys>=4 then tell(p,'Four surveys maximum. Clear surveys to start again.'); return end
    local tr=GetPlayerEyeTransform(p)
    local hit,_,pos=GetPlayerAimInfo(tr.pos,100,p)
    if not hit then tell(p,'Aim at a property within 100 metres.'); return end
    local r=Vec(14,14,14)
    local shapes=QueryAabbShapes(VecSub(pos,r),VecAdd(pos,r))
    local records={}
    for _,h in ipairs(shapes) do
        if not IsBodyDynamic(GetShapeBody(h)) then records[#records+1]={handle=h} end
    end
    if #records==0 then tell(p,'No static property shapes found here.'); return end
    if #records>12000 then tell(p,'Survey is too dense. Aim at a smaller property.'); return end
    surveys[#surveys+1]={name='Property '..(#surveys+1),shapes=records,cursor=1,ready=false,changed=0,loss=0,base=0,sum=0,broken=0,pos=pos}
    tell(p,'Property survey queued: 28 m box around your aim point. Baseline captures over several frames.')
end
local function sampleSurvey(s)
    local finish=math.min(#s.shapes,s.cursor+63)
    for i=s.cursor,finish do
        local r=s.shapes[i]
        local valid=IsHandleValid(r.handle)
        local n=valid and GetShapeVoxelCount(r.handle) or 0
        if not s.ready then r.base=n; r.wasBroken=valid and IsShapeBroken(r.handle); s.base=s.base+n end
        s.sum=s.sum+math.min(n,r.base or n)
        if not valid or (s.ready and (n<r.base or (IsShapeBroken(r.handle) and not r.wasBroken))) then s.broken=s.broken+1 end
    end
    s.cursor=finish+1
    if s.cursor>#s.shapes then
        s.loss=s.base>0 and math.floor(math.max(0,1-s.sum/s.base)*100+.5) or 0
        s.changed=s.broken; s.ready=true; s.cursor=1; s.sum=0; s.broken=0
    end
end
function server.init()
    worksiteUnavailable=not IsMultiplayer() or IsThunderBuddiesMapSetup()
    if worksiteUnavailable then return end
    shared.players={}; shared.surveys={}; shared.departed={}
    shared.governmentOrder=nil; shared.orderHistory={}; shared.orderRemaining=0
    shared.helpPings={}
    shared.tools=ToolPolicy.list()
    shared.vehicleCount=0
end
function server.setTool(actor,credential,id,mode)
    local auth=sessions[actor]
    if not permitted(actor) or not auth or credential~=auth.token or clock<auth.next then return end
    if ToolPolicy.set(id,mode) then
        auth.next=clock+.12
        shared.tools=ToolPolicy.list()
    end
end
function server.vehiclePlacement(actor,credential,action,id,x,y,z,yaw)
    local auth=sessions[actor]
    if not permitted(actor) or not auth or auth.token~=credential or not auth.overview then return end
    if clock<(auth.vehicleNext or 0) then return end
    auth.vehicleNext=clock+.75
    local _,result
    if action=='place' then _,result=Vehicles.place(id,x,y,z,yaw)
    elseif action=='undo' then _,result=Vehicles.undo()
    else return end
    shared.vehicleCount=Vehicles.count()
    tell(actor,result)
end
function server.command(actor,credential,action,target)
    -- Treat client arguments as untrusted. No client-supplied boolean can grant authority.
    local auth=sessions[actor]
    if not permitted(actor) or not auth or credential~=auth.token then return end
    if clock<auth.next and action~='releaseEscort' and action~='close' then return end
    local allowed={god=true,fly=true,freeze=true,drag=true,bring=true,gotoPlayer=true,grant=true,revoke=true,survey=true,clear=true,native=true,close=true,open=true,rise=true,releaseEscort=true,overview=true,browseVehicles=true}
    if type(action)~='string' or not allowed[action] then return end
    auth.next=clock+.2
    if action=='overview' or action=='browseVehicles' then
        local browse=action=='browseVehicles'
        if browse and auth.overview then
            auth.modal=false
            ClientCall(actor,'client.overview',true,true)
            return
        end
        if not auth.overview and GetPlayerVehicle(actor)~=0 then tell(actor,'Exit your machine before entering Game Master camera.'); return end
        auth.modal=false
        save(actor)
        if not auth.overview then
            auth.beforeOverview={}
            for _,field in ipairs(params) do auth.beforeOverview[field]=GetPlayerParam(field,actor) end
            auth.overviewTool=GetPlayerTool(actor)
            auth.anchor=GetPlayerTransform(actor)
            auth.overview=true; SetPlayerParam('flyMode',true,actor); SetPlayerParam('godMode',true,actor)
        else
            auth.overview=false; auth.anchor=nil
            for field,value in pairs(auth.beforeOverview) do SetPlayerParam(field,value,actor) end
            auth.beforeOverview=nil
            local tool=auth.overviewTool
            auth.overviewTool=nil
            if tool and tool~='' and IsToolEnabled(tool,actor) then SetPlayerTool(tool,actor) end
        end
        ClientCall(actor,'client.overview',auth.overview,browse)
        return
    end
    if action=='close' then auth.modal=false; stopDrag(actor); return end
    if action=='releaseEscort' then stopDrag(actor); return end
    if action=='open' then auth.modal=true; return end
    if action=='rise' then
        if not GetPlayerParam('flyMode',actor) or GetPlayerVehicle(actor)~=0 then tell(actor,'Enable flight while on foot first.'); return end
        local tr=GetPlayerTransform(actor)
        QueryRejectPlayer(actor)
        local hit,dist=QueryRaycast(VecAdd(tr.pos,Vec(0,1.5,0)),Vec(0,1,0),5)
        if hit then tell(actor,'Ceiling obstructs ascent.'); return end
        tr.pos=VecAdd(tr.pos,Vec(0,5,0)); SetPlayerTransform(tr,actor); return
    end
    if action=='survey' then survey(actor); return end
    if action=='clear' then surveys={}; tell(actor,'Property surveys cleared.'); return end
    if action=='native' then ClientCall(actor,'client.nativeMenu'); return end
    if action=='god' or action=='fly' then
        save(actor)
        if action=='fly' and GetPlayerVehicle(actor)~=0 then tell(actor,'Exit your machine before enabling flight.'); return end
        local field=action=='god' and 'godMode' or 'flyMode'
        SetPlayerParam(field,not GetPlayerParam(field,actor),actor)
        tell(actor,action=='god' and 'God mode toggled.' or 'Flight toggled. Use movement, jump and crouch.')
        return
    end
    if not exists(target) then tell(actor,'That player has left.'); return end
    if action=='grant' or action=='revoke' then tell(actor,'Admin controls are host-only.'); return end
    if target==actor or IsPlayerHost(target) then tell(actor,'Select another non-host player.'); return end
    if action=='freeze' then
        for owner,d in pairs(dragged) do if d.target==target then stopDrag(owner) end end
        if frozen[target] then release(target); tell(target,'Admin released you.')
        else freeze(target); tell(target,'Admin temporarily froze you.') end
    elseif action=='drag' then
        if dragged[actor] and dragged[actor].target==target then stopDrag(actor); return end
        if GetPlayerVehicle(actor)~=0 then tell(actor,'Exit your vehicle first.'); return end
        if VecLength(VecSub(GetPlayerPos(actor),GetPlayerPos(target)))>12 then tell(actor,'Move within 12 metres to escort this player.'); return end
        for owner,d in pairs(dragged) do if d.target==target then stopDrag(owner) end end
        stopDrag(actor); release(target); freeze(target)
        dragged[actor]={target=target,since=clock}; auth.modal=false
        ClientCall(actor,'client.escortStarted')
        tell(target,'Admin is moving you. Release is automatic within 30 seconds.')
    elseif action=='bring' or action=='gotoPlayer' then
        local mover=action=='bring' and target or actor
        local anchor=action=='bring' and actor or target
        if frozen[mover] then tell(actor,'Release the player before teleporting.'); return end
        local tr=GetPlayerTransform(anchor)
        local pos=TransformToParentPoint(tr,Vec(2,2,0))
        QueryRejectPlayer(anchor); QueryRejectPlayer(mover)
        local hit,dist,normal=QueryRaycast(pos,Vec(0,-1,0),12)
        if not hit or normal[2]<.65 then tell(actor,'No safe ground alongside that player.'); return end
        pos[2]=pos[2]-dist+.2
        -- Avoid teleporting into solid geometry; destination remains close to anchor.
        if QueryClosestPoint(VecAdd(pos,Vec(0,1,0)),.6) then tell(actor,'Destination obstructed. Move to open ground.'); return end
        SetPlayerVehicle(0,mover); SetPlayerTransform(Transform(pos,tr.rot),mover)
        tell(mover,'Admin teleported you.')
    end
end
function server.tick(dt)
    if worksiteUnavailable then return end
    if clock>=toolRefresh then
        ToolPolicy.apply(GetAllPlayers())
        shared.tools=ToolPolicy.list()
        toolRefresh=clock+.5
    end
    for _,player in ipairs(GetRemovedPlayers()) do ToolPolicy.depart(player) end
    clock=clock+dt
    shared.orderRemaining=math.max(0,math.ceil(orderDeadline-clock))
    local now={}
    for _,p in ipairs(GetAllPlayers()) do now[p]=GetPlayerName(p) end
    for p,name in pairs(knownPlayers) do
        if not now[p] then
            table.insert(history,1,{name=name,left=math.floor(clock)})
            if #history>64 then table.remove(history) end
            shared.departed=history
        end
    end
    knownPlayers=now
    for _,p in ipairs(GetAllPlayers()) do
        if not helpKeys[p] then
            helpKeys[p]=tostring(math.random(10000000,99999999))..':'..tostring(math.random(10000000,99999999))
            ClientCall(p,'client.helpAccess',helpKeys[p])
        end
        if IsPlayerHost(p) and not sessions[p] then
            save(p); SetPlayerParam('godMode',true,p); issue(p)
        end
    end
    local pings={}
    for p,deadline in pairs(helpActive) do
        if exists(p) and clock<deadline then pings[#pings+1]={player=p,remaining=deadline-clock}
        else helpActive[p]=nil end
    end
    shared.helpPings=pings
    for p in pairs(helpKeys) do if not exists(p) then helpKeys[p]=nil; helpNext[p]=nil; helpActive[p]=nil end end
    for p in pairs(sessions) do if not exists(p) then
        stopDrag(p); sessions[p]=nil; admins[p]=nil; frozen[p]=nil; originals[p]=nil
    end end
    for owner,d in pairs(dragged) do
        if not permitted(owner) or not exists(d.target) or clock-d.since>30 or GetPlayerVehicle(owner)~=0 or GetPlayerHealth(owner)<=0 then stopDrag(owner)
        else
            local tr=GetPlayerEyeTransform(owner)
            local desired=TransformToParentPoint(tr,Vec(0,-.8,-3))
            QueryRejectPlayer(owner); QueryRejectPlayer(d.target)
            local delta=VecSub(desired,GetPlayerPos(d.target)); local distance=VecLength(delta)
            if distance>10 then stopDrag(owner)
            elseif distance>.01 then
                local direction=VecNormalize(delta)
                local hit,dist=QueryRaycast(VecAdd(GetPlayerPos(d.target),Vec(0,1,0)),direction,distance+.6)
                local step=math.min(distance,dt*6)
                if hit then step=math.min(step,math.max(0,dist-.7)) end
                local nextpos=VecAdd(GetPlayerPos(d.target),VecScale(direction,step))
                frozen[d.target].transform=Transform(nextpos,GetPlayerTransform(d.target).rot)
            end
        end
    end
    for p,f in pairs(frozen) do
        if exists(p) then
            SetPlayerParam('walkingSpeed',0,p); SetPlayerParam('jumpSpeed',0,p); SetPlayerParam('disableInteract',true,p)
            SetPlayerVehicle(0,p); SetPlayerTransform(f.transform,p); SetPlayerVelocity(Vec(),p)
        else frozen[p]=nil end
    end
    for p,auth in pairs(sessions) do
        if HasKey('mods.available.steam-3620875552') then
            if InputPressed('t',p) then auth.chat=true end
            if InputPressed('return',p) then auth.chat=false end
        else auth.chat=false end
        if permitted(p) and auth.overview and auth.anchor then
            -- Spectator camera is client-only; the authoritative body stays at entry.
            if GetPlayerVehicle(p)~=0 then SetPlayerVehicle(0,p) end
            SetPlayerTransform(auth.anchor,p); SetPlayerVelocity(Vec(),p)
            SetPlayerParam('walkingSpeed',0,p); SetPlayerParam('jumpSpeed',0,p)
            SetPlayerParam('disableInteract',true,p)
        elseif permitted(p) and GetPlayerParam('flyMode',p) and not frozen[p] then
            if GetPlayerVehicle(p)~=0 then SetPlayerParam('flyMode',false,p)
            else
                local v=Vec()
                if not auth.modal and not auth.chat then
                    local function axis(a,b) return (InputDown(a,p) and 1 or 0)-(InputDown(b,p) and 1 or 0) end
                    local tr=GetPlayerEyeTransform(p)
                    local localMove=Vec(axis('right','left'),0,-axis('up','down'))
                    v=TransformToParentVec(tr,localMove)
                    v=VecAdd(v,Vec(0,axis('jump','crouch'),0))
                    if VecLength(v)>1 then v=VecNormalize(v) end
                    v=VecScale(v,InputDown('shift',p) and 18 or 7)
                end
                SetPlayerVelocity(v,p)
            end
        end
    end
    -- At most 64 shape samples per frame, across all surveys.
    if #surveys>0 then
        surveyAt=surveyAt+1
        sampleSurvey(surveys[(surveyAt-1)%#surveys+1])
    end
    if clock>=refreshAt then
        publish()
        shared.vehicleCount=Vehicles.count()
        refreshAt=clock+.5
    end
end
function server.destroy()
    if worksiteUnavailable then return end
    ToolPolicy.finish()
    for p in pairs(originals) do restore(p) end
end
function client.access(value)
    token=(value and IsPlayerHost(GetLocalPlayer())) and value or nil
    SetBool(cameraReady,token~=nil)
    if not token then
        uiOpen=false; overview=false; camera=nil; cameraVelocity=nil; padDescend=nil; cameraChat=false; escortActive=false
        Browser.cancel()
    end
end
function client.destroy()
    ClearKey(cameraReady)
    ClearKey(cameraRequest)
end
local function resetCamera()
    local eye=GetPlayerEyeTransform()
    local _,yaw=GetQuatEuler(eye.rot)
    cameraPitch=-45; cameraYaw=yaw; cameraRoll=0; orbitPoint=nil
    local offset=TransformToParentVec(Transform(Vec(),QuatEuler(0,yaw,0)),Vec(0,35,30))
    camera=Transform(VecAdd(eye.pos,offset),QuatEuler(cameraPitch,cameraYaw,0))
    cameraVelocity=Vec()
end
function client.overview(value,browse)
    local wasOverview=overview
    overview=value; uiOpen=false; cameraChat=false
    Browser.cancel()
    if overview then
        if not wasOverview then
            resetCamera()
            padDescend=NewCameraDescentInput()
        end
        if browse then
            Browser.open()
            SetPaused(false)
        end
    else
        camera=nil; cameraVelocity=nil; orbitPoint=nil; padDescend=nil
    end
end
function client.notice(s) message=s; messageUntil=GetTime()+7 end
function client.escortStarted()
    if not token then return end
    uiOpen=false; escortActive=true
    client.notice('Escort active: move normally. F7 releases the player; automatic release after 30 seconds.')
end
function client.escortEnded() escortActive=false end
function client.nativeMenu()
    uiOpen=false; SetPaused(true)
    client.notice('Use the native host player list / Multiplayer Menu. Kick/ban availability is controlled by Teardown.')
end
local function send(action,target)
    if token then ServerCall('server.command',GetLocalPlayer(),token,action,target) end
end
local function placeVehicle(id,x,y,z,yaw)
    ServerCall('server.vehiclePlacement',GetLocalPlayer(),token,'place',id,x,y,z,yaw)
end
local function undoVehicle()
    ServerCall('server.vehiclePlacement',GetLocalPlayer(),token,'undo')
end
local function refreshRoster()
    rosterAvailable=false; rosterOwner=false
    if type(NetSessionGetCurrent)~='function' then return end
    local ok,session=pcall(NetSessionGetCurrent)
    if not ok or type(session)~='table' or type(session.members)~='table' then return end
    rosterAvailable=true; rosterOwner=session.isOwner==true
    local present={}; local nextRows={}
    for _,m in ipairs(session.members) do
        if m.id~=nil then
            local r={id=m.id,name=tostring(m.name or 'Player'),host=m.isLeader==true,localUser=m.isLocalUser==true}
            nextRows[#nextRows+1]=r; present[tostring(m.id)]=true
        end
    end
    for _,m in ipairs(roster) do
        if not present[tostring(m.id)] then
            table.insert(departed,1,{id=m.id,name=m.name,left=GetTime()})
            if #departed>64 then table.remove(departed) end
        end
    end
    roster=nextRows
    if kickPending then
        if not present[tostring(kickPending.id)] then
            client.notice(kickPending.name..' is no longer connected.'); kickPending=nil
        elseif GetTime()>kickPending.untilTime then
            client.notice('Player is still connected. Use the native host player menu if kick is restricted.'); kickPending=nil
        end
    end
end
local function kickMember()
    refreshRoster()
    if not rosterOwner or rosterTab~='current' then client.notice('Only the host can kick a currently connected session member.'); return end
    local target=nil
    for _,m in ipairs(roster) do if tostring(m.id)==rosterSelected then target=m end end
    if not target or target.host or target.localUser then client.notice('Select a connected non-host player.'); return end
    local signature='kick:'..tostring(target.id)
    if confirmAction~=signature or GetTime()>=confirmUntil then
        confirmAction=signature; confirmUntil=GetTime()+4
        client.notice('Click Kick again within four seconds to remove '..target.name..'.'); return
    end
    confirmAction=''
    if type(NetSessionKickMember)~='function' then client.nativeMenu(); return end
    local ok=pcall(NetSessionKickMember,target.id)
    if not ok then client.notice('Direct kick unavailable to this mod. Opening native host controls.'); client.nativeMenu(); return end
    kickPending={id=target.id,name=target.name,untilTime=GetTime()+5}
    client.notice('Kick requested for '..target.name..'; checking connection status.')
end
local function worksiteMenuOpen()
    return worksiteUnavailable or GetBool('level.thunderbuddies.crew.ui_active')
end

function client.init()
    worksiteUnavailable=not IsMultiplayer() or IsThunderBuddiesMapSetup()
    if worksiteUnavailable then return end
    if HasKey('savegame.mod.padgain') then
        padGain=math.max(.25,math.min(3,GetFloat('savegame.mod.padgain')))
        padDeadzone=math.max(.05,math.min(.4,GetFloat('savegame.mod.paddeadzone')))
        padInvert=GetBool('savegame.mod.padinvert'); padEnabled=GetBool('savegame.mod.padenabled')
    end
end
local function savePad()
    SetFloat('savegame.mod.padgain',padGain); SetFloat('savegame.mod.paddeadzone',padDeadzone)
    SetBool('savegame.mod.padinvert',padInvert); SetBool('savegame.mod.padenabled',padEnabled)
end
local function padAxis(a,b)
    local v=InputValue(a)-InputValue(b)
    local n=math.abs(v)
    return n<=padDeadzone and 0 or (v<0 and -1 or 1)*math.min(1,(n-padDeadzone)/(1-padDeadzone))
end
function client.tick(dt)
    if worksiteUnavailable then return end
    local menuOpen=worksiteMenuOpen()
    if token and IsPlayerHost(GetLocalPlayer()) and not menuOpen
        and PauseMenuButton('Spawn vehicles','bottom_bar',GetPlayerVehicle()~=0) then
        send('browseVehicles')
        return
    end
    if token and IsPlayerHost(GetLocalPlayer()) and not menuOpen and GetBool(cameraRequest) then
        ClearKey(cameraRequest)
        if not overview then send('overview') end
    end
    if menuOpen then
        Browser.cancel()
        if uiOpen then uiOpen=false; send('close') end
    end
    if helpToken and InputPressed('f4') and not uiOpen and not cameraChat and not menuOpen and not GetBool('game.paused') then
        ServerCall('server.requestHelp',GetLocalPlayer(),helpToken)
    end
    if InputPressed('f6') and shared.governmentOrder then dismissedOrder=shared.governmentOrder.id end
    local pad=padEnabled and LastInputDevice()==2
    local modifier=pad and InputDown('grab')
    local viewPressed=padEnabled and (InputPressed('gamepad_button_back') or (pad and InputPressed('map')))
    local chord=modifier and (InputDown('scoreboard') or InputDown('flashlight'))
    if token and not (overview and viewPressed) and not cameraChat and not menuOpen
        and not GetBool('game.paused') and chord and not padChord then
        if InputDown('scoreboard') then send('overview')
        else Browser.cancel(); uiOpen=not uiOpen; send(uiOpen and 'open' or 'close') end
    end
    padChord=chord
    if token and GetTime()>=rosterRefresh then refreshRoster(); rosterRefresh=GetTime()+.5 end
    if token and InputPressed('f7') then send('releaseEscort') end
    if token and not menuOpen and InputPressed('f8') then send('overview') end
    if token and not menuOpen and InputPressed('f9') then
        Browser.cancel(); uiOpen=not uiOpen; send(uiOpen and 'open' or 'close')
    end
    if uiOpen and InputPressed('esc') then uiOpen=false; send('close') end
    if HasKey('mods.available.steam-3620875552') then
        if InputPressed('t') then cameraChat=true end
        if InputPressed('return') then cameraChat=false end
    else cameraChat=false end
    local openVehicleChord=modifier and InputDown('interact')
    local newVehicleChord=openVehicleChord and not vehicleChord
    vehicleChord=openVehicleChord
    if token and overview and not uiOpen and not menuOpen and not cameraChat and not GetBool('game.paused') then
        if viewPressed or newVehicleChord or (not Browser.isOpen() and InputPressed('p')) then
            Browser.toggle()
            if viewPressed then InputClear() end
            return
        end
        if Browser.isOpen() and (InputPressed('esc') or (pad and InputPressed('menu_cancel'))) then
            Browser.cancel()
            return
        end
    end
    if overview and camera then
        dt=math.max(0,math.min(dt or GetTimeStep(),.05))
        local descending=padDescend()
        if uiOpen or Browser.isOpen() or cameraChat or menuOpen or GetBool('game.paused') then cameraVelocity=Vec(); orbitPoint=nil; return end
        local placing=Browser.isPlacing()
        if InputPressed('r') or (pad and not placing and InputPressed('interact') and not modifier) then resetCamera() end
        if placing then Browser.track(camera,pad,modifier,placeVehicle) end
        local orbit=InputDown('mmb') or (InputDown('alt') and InputDown('rmb')) or (modifier and not chord and not openVehicleChord)
        if orbit and not orbitPoint then
            local forward=TransformToParentVec(camera,Vec(0,0,-1))
            QueryRejectPlayer(GetLocalPlayer())
            local hit,distance=QueryRaycast(camera.pos,forward,300)
            orbitDistance=hit and math.max(3,distance) or 60
            orbitPoint=VecAdd(camera.pos,VecScale(forward,orbitDistance))
        elseif not orbit then orbitPoint=nil end
        local wheel=placing and 0 or InputValue('mousewheel')
        if pad and not placing then wheel=wheel+(InputPressed('tool_group_next') and 1 or 0)-(InputPressed('tool_group_prev') and 1 or 0) end
        if orbit then orbitDistance=math.max(3,math.min(300,orbitDistance*.85^wheel))
        else cameraSpeed=math.max(2,math.min(120,cameraSpeed*1.25^wheel)) end
        if InputDown('rmb') or orbit or pad then
            local gain=pad and padGain or 1
            cameraYaw=(cameraYaw-InputValue('camerax')*180/math.pi*gain)%360
            cameraPitch=math.max(-89,math.min(89,cameraPitch-InputValue('cameray')*180/math.pi*gain*(pad and padInvert and -1 or 1)))
        end
        local function axis(a,b) return (InputDown(a) and 1 or 0)-(InputDown(b) and 1 or 0) end
        local roll=axis('c','z')
        if pad and modifier then roll=roll+axis('scroll_down','scroll_up') end
        cameraRoll=(cameraRoll+roll*35*dt)%360
        camera.rot=QuatEuler(cameraPitch,cameraYaw,cameraRoll)
        if orbit and orbitPoint then
            camera.pos=VecSub(orbitPoint,VecScale(TransformToParentVec(camera,Vec(0,0,-1)),orbitDistance))
            cameraVelocity=Vec(); return
        end
        local move=TransformToParentVec(camera,Vec(pad and padAxis('right','left') or axis('right','left'),0,-(pad and padAxis('up','down') or axis('up','down'))))
        local height=pad and ((InputDown('jump') and 1 or 0)-(descending and 1 or 0)) or axis('e','q')
        local speed=cameraSpeed*((InputDown('shift') or (pad and InputDown('usetool'))) and 3 or 1)*(InputDown('ctrl') and .2 or 1)
        local rate=speed/math.max(1,VecLength(VecAdd(move,Vec(0,height,0))))
        local target=VecScale(move,rate)
        -- Only stick motion is smoothed. Altitude buttons stop on release, even while strafing.
        if VecLength(move)==0 then cameraVelocity=Vec()
        else cameraVelocity=VecLerp(cameraVelocity or Vec(),target,1-math.exp(-12*dt)) end
        camera.pos=VecAdd(camera.pos,VecScale(VecAdd(cameraVelocity,Vec(0,height*rate,0)),dt))
    end
end
function client.render()
    if overview and token and camera then
        SetCameraTransform(camera,70)
        if not worksiteMenuOpen() and not GetBool('game.paused') then Browser.mark() end
    end
end
local white={.94,.96,.98}; local muted={.59,.66,.72}; local accent={.28,.50,.67}
local function txt(x,y,s,size,c,font,alignment)
    UiPush(); UiTranslate(x,y); UiAlign(alignment or 'left top'); UiFont(font or 'regular.ttf',size or 18)
    c=c or white; UiColor(c[1],c[2],c[3]); UiText(s); UiPop()
end
local function box(x,y,w,h,c,a)
    UiPush(); UiTranslate(x,y); UiAlign('left top'); UiColor(c[1],c[2],c[3],a or 1); UiRect(w,h); UiPop()
end
local function button(x,y,w,h,label,active)
    UiPush(); UiTranslate(x,y); UiAlign('left top'); UiFont('bold.ttf',17); UiColor(1,1,1)
    local c=active and accent or {.19,.23,.27}
    UiButtonImageBox('ui/common/box-solid-6.png',6,6,c[1],c[2],c[3])
    local clicked=UiTextButton(label,w,h); UiPop(); return clicked
end
local function sensitive(action)
    if confirmAction==action..':'..tostring(selected) and GetTime()<confirmUntil then
        send(action,selected); confirmAction=''
    else confirmAction=action..':'..tostring(selected); confirmUntil=GetTime()+4; client.notice('Click again within four seconds to confirm '..action..'.') end
end

local supervisorWidth,supervisorHeight = 324,68
local helpCardHeight,cameraCardHeight,cardGap = 55,134,8
local ink,edge,tile = {.047,.065,.085},{.18,.24,.31},{.084,.113,.147}
local blue,amber = {.39,.74,1},{1,.70,.32}
local keyFill,keyEdge = {.12,.18,.24},{.28,.36,.44}

local function rounded(x,y,w,h,c,a)
    UiPush(); UiTranslate(x,y); UiAlign('left top'); UiColor(c[1],c[2],c[3],a or 1)
    UiImageBox('ui/common/box-solid-6.png',w,h,6,6); UiPop()
end

local function studioMark(x,y,size)
    UiPush(); UiTranslate(x,y); UiAlign('left top'); UiScale(size/128)
    UiColor(1,1,1); UiImage('MOD/thunder-buddies-icon.png'); UiPop()
end

local function supervisorPanel(x,y,w,h)
    rounded(x+2,y+3,w,h,{0,0,0},.23)
    rounded(x,y,w,h,edge,.95)
    rounded(x+1,y+1,w-2,h-2,ink,.98)
end

local function shortcut(x,y,keyLabel,label,keyWidth,highlight,inactive)
    rounded(x,y-10,keyWidth,20,highlight or (inactive and edge or keyEdge))
    rounded(x+1,y-9,keyWidth-2,18,inactive and tile or keyFill)
    txt(x+keyWidth/2,y,keyLabel,13,inactive and muted or white,'bold.ttf','center middle')
    txt(x+keyWidth+6,y,label,14,highlight or (inactive and muted or white),nil,'left middle')
end

local function drawSupervisor(width,remaining)
    local x,y=width-supervisorWidth-20,20
    local pad=padEnabled and LastInputDevice()==2
    local state=orbitPoint and 'ORBIT' or overview and 'CAMERA' or 'FIELD'
    local color=orbitPoint and amber or blue
    supervisorPanel(x,y,supervisorWidth,supervisorHeight)
    box(x+11,y+1,39,2,color)
    studioMark(x+11,y+7,23)
    txt(x+42,y+19,'Site Supervisor',18,white,'bold.ttf','left middle')
    rounded(x+234,y+8,78,22,keyFill)
    txt(x+273,y+19,state,13,color,'bold.ttf','center middle')
    box(x+11,y+35,supervisorWidth-22,1,edge)
    local keyWidth=pad and 49 or 28
    shortcut(x+11,y+51,pad and 'LT + R3' or 'F8',overview and 'Exit' or 'Camera',keyWidth,overview and color or nil)
    shortcut(x+116,y+51,pad and 'LT + Y' or 'F9','Admin',keyWidth)
    shortcut(x+221,y+51,'F7','Release',28,escortActive and amber or nil,not escortActive)

    y=y+supervisorHeight+cardGap
    if remaining>0 then
        supervisorPanel(x,y,supervisorWidth,helpCardHeight)
        box(x+1,y+10,3,40,blue)
        txt(x+12,y+15,'Assistance requested',16,blue,'bold.ttf','left middle')
        txt(x+supervisorWidth-12,y+15,math.ceil(remaining)..'s',14,blue,'bold.ttf','right middle')
        UiPush(); UiTranslate(x+12,y+24); UiClipRect(supervisorWidth-24,22); UiTextDisableWildcards(true)
        txt(0,10,helpName,15,nil,nil,'left middle'); UiPop()
        box(x+12,y+48,(supervisorWidth-24)*math.min(1,remaining/5),2,blue)
        y=y+helpCardHeight+cardGap
    end

    if not overview then return end
    supervisorPanel(x,y,supervisorWidth,cameraCardHeight)
    txt(x+12,y+17,'Camera controls',16,white,'bold.ttf','left middle')
    local metric=orbitPoint and ('Orbit distance  %d m'):format(math.floor(orbitDistance))
        or ('Speed  %d m/s'):format(math.floor(cameraSpeed))
    txt(x+supervisorWidth-12,y+17,metric,14,color,'bold.ttf','right middle')
    box(x+12,y+31,supervisorWidth-24,1,edge)
    if pad then
        txt(x+12,y+46,'LS move  /  RS look',14,nil,nil,'left middle')
        txt(x+182,y+46,'A / B up / down',14,nil,nil,'left middle')
        txt(x+12,y+66,'LT orbit  /  RT boost',14,nil,nil,'left middle')
        txt(x+182,y+66,'LT + LB / RB roll',14,nil,nil,'left middle')
        txt(x+12,y+88,orbitPoint and 'D-pad L / R set distance  /  X reset' or 'D-pad L / R set speed  /  X reset',14,muted,nil,'left middle')
    else
        txt(x+12,y+46,'WASD move  /  RMB look',14,nil,nil,'left middle')
        txt(x+182,y+46,'Q / E down / up',14,nil,nil,'left middle')
        txt(x+12,y+66,'MMB or Alt + RMB orbit',14,nil,nil,'left middle')
        txt(x+182,y+66,'Z / C roll  /  R reset',14,nil,nil,'left middle')
        txt(x+12,y+88,orbitPoint and 'Wheel distance  /  Shift boost  /  Ctrl precise'
            or 'Wheel speed  /  Shift boost  /  Ctrl precise',14,muted,nil,'left middle')
    end
    box(x+12,y+103,supervisorWidth-24,1,edge)
    shortcut(x+12,y+119,pad and 'View' or 'P','Vehicle Browser',pad and 49 or 28,blue)
end

local function drawNotice(width,height)
    local x=width-420
    UiPush(); UiFont('regular.ttf',16); UiWordWrap(370); UiTextDisableWildcards(true)
    local _,textHeight=UiGetTextSize(message)
    local cardHeight=math.max(40,textHeight+24)
    local y=height-(token and 23 or 76)-cardHeight
    supervisorPanel(x,y,400,cardHeight)
    box(x+1,y+8,3,cardHeight-16,blue)
    UiTranslate(x+15,y+10); UiAlign('left top'); UiColor(white[1],white[2],white[3]); UiText(message)
    UiPop()
end

function client.draw()
    if worksiteMenuOpen() then return end
    local pad=padEnabled and LastInputDevice()==2
    if token and overview and Browser.isOpen() and not GetBool('game.paused') then
        UiPush()
        local scale=math.min(1,UiWidth()/1160,UiHeight()/650)
        local width,height=UiWidth()/scale,UiHeight()/scale
        UiScale(scale); UiAlign('left top')
        Browser.draw(width,height,cameraYaw,pad,undoVehicle)
        if message~='' and GetTime()<messageUntil then drawNotice(width,height) end
        UiPop()
        return
    end
    if token and overview and camera and not uiOpen and not cameraChat and not pad
        and Browser.isPlacing() and not GetBool('game.paused') then
        Browser.aimAtPointer(camera,placeVehicle)
    end
    -- World marker is host-only. Its position follows the requester for five seconds.
    if token then
        for _,ping in ipairs(shared.helpPings or {}) do
            if IsPlayerValid(ping.player) then
                local sx,sy,depth=UiWorldToPixel(VecAdd(GetPlayerPos(ping.player),Vec(0,2.7,0)))
                if depth>0 and sx>18 and sx<UiWidth()-18 and sy>28 and sy<UiHeight()-18 then
                    UiPush(); UiTranslate(sx,sy); UiAlign('center middle')
                    UiColor(.035,.13,.23,.95); UiRect(30,40)
                    UiColor(.18,.64,1,1); UiFont('bold.ttf',32); UiText('!'); UiPop()
                end
            end
        end
    end
    UiPush()
    local canvasWidth,canvasHeight=UiWidth(),UiHeight()
    local scale=math.min(1,canvasWidth/1060,canvasHeight/790)
    UiScale(scale); UiAlign('left top')
    local width,height=canvasWidth/scale,canvasHeight/scale
    local showSupervisor=token and not uiOpen
    local helpRemaining=helpName~='' and math.max(0,helpUntil-GetTime()) or 0
    if showSupervisor then drawSupervisor(width,helpRemaining) end
    if showSupervisor and overview and not cameraChat and not GetBool('game.paused') then Browser.drawDock(width,height,pad) end
    if not token and not uiOpen then
        box(width-240,height-65,220,42,{.04,.07,.10},.90)
        box(width-240,height-65,3,42,{.18,.64,1},1)
        txt(width-225,height-52,'F4  Request admin',16)
    end
    if uiOpen and token then
        UiMakeInteractive()
        box(0,0,width,height,{0,0,0},.48)
        local x,y=(width-1000)/2,(height-720)/2
        box(x,y,1000,720,{.055,.075,.095},.99)
        box(x+1,y+1,998,2,blue)
        rounded(x+24,y+21,50,50,tile); studioMark(x+23,y+20,52)
        txt(x+88,y+30,'Site Supervisor',26,white,'bold.ttf')
        txt(x+88,y+58,'Session administration',16,muted)
        if button(x+671,y+22,182,36,'Tools & weapons',panelTab=='tools') then panelTab='tools'; toolPage=1 end
        if button(x+866,y+22,110,36,'Close') then uiOpen=false; send('close') end
        if panelTab=='admin' then
        if button(x+24,y+97,215,40,'Toggle my flight') then send('fly') end
        if button(x+251,y+97,215,40,'Toggle my god mode') then send('god') end
        if button(x+478,y+97,230,40,'Players / Kick') then panelTab='roster'; refreshRoster() end
        if button(x+720,y+97,256,40,'Rise 5 m (flight only)') then send('rise') end
        txt(x+24,y+153,'PLAYERS',17,muted)
        local own,chosen=nil,nil
        local rows=shared.players or {}
        for _,p in ipairs(rows) do if p.id==GetLocalPlayer() then own=p end; if p.id==selected then chosen=p end end
        if not chosen and #rows>0 then selected=rows[1].id; chosen=rows[1] end
        for i,p in ipairs(rows) do
            if i<=12 and button(x+24,y+180+(i-1)*31,330,28,string.sub(p.name,1,26)..(p.host and ' [Host]' or p.admin and ' [Admin]' or ''),p.id==selected) then selected=p.id; confirmAction='' end
        end
        txt(x+382,y+154,chosen and ('Selected: '..string.sub(chosen.name,1,40)) or 'No player selected',18)
        txt(x+382,y+184,chosen and ((chosen.frozen and 'Frozen  ' or '')..(chosen.god and 'God mode  ' or '')..(chosen.fly and 'Flying' or '')) or '',16,muted)
        if button(x+382,y+220,270,38,'Freeze / release') then sensitive('freeze') end
        if button(x+666,y+220,310,38,'Grab / release escort') then sensitive('drag') end
        if button(x+382,y+270,270,38,'Bring player here') then sensitive('bring') end
        if button(x+666,y+270,310,38,'Go to player') then send('gotoPlayer',selected) end
        txt(x+382,y+375,'Escort: move normally; F7 releases. Maximum 30 seconds.',16,muted)
        txt(x+382,y+399,'Native kick/ban availability depends on the game; no scripted ban.',16,muted)
        if button(x+382,y+438,270,36,'Controller settings') then panelTab='settings' end
        if own and own.host and button(x+666,y+438,310,36,'Government Orders') then panelTab='orders' end
        if helpPlayer then
            txt(x+382,y+489,'Latest request: '..string.sub(helpName,1,32),16,muted)
            if button(x+666,y+482,310,36,'Go to requester') then send('gotoPlayer',helpPlayer) end
        end
        txt(x+24,y+573,'PROPERTY SURVEYS',17,muted)
        if button(x+24,y+603,235,36,'Survey aimed property') then send('survey') end
        if button(x+24,y+650,235,34,'Clear surveys') then sensitive('clear') end
        local summaries={}
        for _,s in ipairs(shared.surveys or {}) do summaries[#summaries+1]=s.name..': '..(s.ready and (s.changed..'/'..s.total..' changed; '..s.loss..'% original voxels missing') or 'capturing baseline') end
        txt(x+280,y+577,#summaries>0 and table.concat(summaries,'\n') or 'Aim at a house before opening this panel, then capture its baseline.',16)
        txt(x+280,y+682,'28 m box; shape changes only. Fragments are not tracked; no blame attribution.',15,muted)
        end
        if panelTab~='admin' then
            box(x+12,y+90,976,615,{.055,.075,.095},1)
            if button(x+24,y+100,160,35,'Back to Admin') then panelTab='admin' end
            if panelTab=='tools' then
                txt(x+215,y+105,'Tools & weapons',22,white,'bold.ttf')
                txt(x+24,y+153,'Session-wide inventory permissions. Changes apply to current and joining workers.',16,muted)
                txt(x+24,y+178,'Default follows the game mode. Crew rules still require acknowledgment.',15,muted)
                local rows=shared.tools or {}
                local pages=math.max(1,math.ceil(#rows/9))
                toolPage=math.min(toolPage,pages)
                if #rows==0 then txt(x+24,y+231,'No tools are registered on this map.',17,muted) end
                for i=1,9 do
                    local row=rows[(toolPage-1)*9+i]
                    if not row then break end
                    local top=y+212+(i-1)*46
                    rounded(x+24,top,952,42,tile)
                    UiPush(); UiTextDisableWildcards(true)
                    txt(x+40,top+9,row.name,17,white,'bold.ttf')
                    UiPop()
                    local state=row.mode=='on' and 'Allowed' or row.mode=='off' and 'Blocked' or 'Default'
                    txt(x+415,top+11,state,15,row.mode=='on' and blue or row.mode=='off' and amber or muted)
                    for j,option in ipairs({{'on','Allow'},{'off','Block'},{'default','Default'}}) do
                        local current=row.mode==option[1] or (row.mode=='' and option[1]=='default')
                        if button(x+596+(j-1)*122,top+4,113,34,option[2],current) then
                            ServerCall('server.setTool',GetLocalPlayer(),token,row.id,option[1])
                        end
                    end
                end
                if toolPage>1 and button(x+24,y+648,122,35,'Previous') then toolPage=toolPage-1 end
                txt(x+161,y+657,toolPage..' / '..pages,15,muted)
                if toolPage<pages and button(x+231,y+648,122,35,'Next') then toolPage=toolPage+1 end
            elseif panelTab=='orders' then
                txt(x+215,y+105,'MUNICIPAL WORKS / GOVERNMENT ORDERS',21)
                txt(x+24,y+151,'HOST ONLY  |  Broadcast a fictional work directive to all players for 60 seconds.',17,muted)
                for i,preset in ipairs(orderPresets) do
                    local col=(i-1)%3; local row=math.floor((i-1)/3)
                    if button(x+24+col*316,y+187+row*43,302,35,preset[1]) then orderDraft={preset[2],'',''} end
                end
                local function field(dx,dy,value,limit)
                    box(dx,dy,940,34,{.13,.18,.22},1)
                    UiPush(); UiTranslate(dx+8,dy+5); UiFont('arial.ttf',18); UiColor(1,1,1)
                    local edited=UiTextInput(value,924,26)
                    UiPop(); return string.sub(edited or value,1,limit)
                end
                txt(x+24,y+283,'PROPERTY / LOCATION  (required: street, house number or agreed work area)',16,muted)
                orderLocation=field(x+24,y+307,orderLocation,72)
                txt(x+24,y+355,'ACTIVITY / DIRECTION  (edit the preset or enter your own; up to three lines)',16,muted)
                for i=1,3 do orderDraft[i]=field(x+24,y+378+(i-1)*38,orderDraft[i],78) end
                if button(x+24,y+510,370,42,'Issue order to ALL workers',true) then
                    ServerCall('server.issueOrder',GetLocalPlayer(),token,orderLocation,table.concat(orderDraft,' '))
                end
                txt(x+420,y+518,'Players can dismiss with F6. This does not force actions.',16,muted)
                txt(x+24,y+572,'RECENT ORDERS / THIS LEVEL',16,muted)
                for i,o in ipairs(shared.orderHistory or {}) do
                    if i<=3 then txt(x+24,y+602+(i-1)*28,'#'..o.id..'  '..o.location..' / '..string.sub(o.text,1,60),15) end
                end
            elseif panelTab=='settings' then
                txt(x+215,y+105,'CONTROLLER CAMERA SETTINGS',22)
                if button(x+24,y+160,285,38,padEnabled and 'Controller: ON' or 'Controller: OFF') then padEnabled=not padEnabled; savePad() end
                txt(x+24,y+222,'Look sensitivity: '..string.format('%.2f',padGain),19)
                if button(x+360,y+214,70,36,'-') then padGain=math.max(.25,padGain-.25); savePad() end
                if button(x+445,y+214,70,36,'+') then padGain=math.min(3,padGain+.25); savePad() end
                txt(x+24,y+278,'Movement deadzone: '..math.floor(padDeadzone*100)..'%',19)
                if button(x+360,y+270,70,36,'-') then padDeadzone=math.max(.05,padDeadzone-.05); savePad() end
                if button(x+445,y+270,70,36,'+') then padDeadzone=math.min(.4,padDeadzone+.05); savePad() end
                if button(x+24,y+326,285,38,padInvert and 'Invert look: ON' or 'Invert look: OFF') then padInvert=not padInvert; savePad() end
                if button(x+330,y+326,185,38,'Reset camera') and overview then resetCamera() end
                txt(x+24,y+395,'DEFAULT XBOX / PLAYSTATION LAYOUT',18,muted)
                txt(x+24,y+431,'LT + Right-stick click: camera on/off   |   LT + Y / Triangle: admin panel',18)
                txt(x+24,y+470,'Left stick: move   |   Right stick: look   |   A / Cross: up   |   B / Circle: down',18)
                txt(x+24,y+509,'LT: orbit aimed point   |   RT: faster   |   D-pad left/right: speed or orbit distance',18)
                txt(x+24,y+548,'LT + LB / RB: roll   |   X / Square: reset camera',18)
                txt(x+24,y+586,'Xbox View (two overlapping squares): open or close the Vehicle Browser in Game Master',18)
                txt(x+24,y+621,'Menus: use the game controller cursor and confirm button. Settings save locally.',16,muted)
                txt(x+24,y+653,'Uses your mapped grab, scoreboard, flashlight and movement actions.',16,muted)
            elseif panelTab=='roster' then
                txt(x+215,y+105,'SESSION PLAYERS',22)
                if button(x+24,y+155,210,36,'Current',rosterTab=='current') then rosterTab='current'; rosterPage=1; confirmAction='' end
                if button(x+248,y+155,210,36,'Previous',rosterTab=='previous') then rosterTab='previous'; rosterPage=1; confirmAction='' end
                local list=rosterAvailable and (rosterTab=='current' and roster or departed) or (rosterTab=='current' and (shared.players or {}) or (shared.departed or {}))
                local pages=math.max(1,math.ceil(#list/8)); rosterPage=math.min(rosterPage,pages)
                local chosen=nil
                for i,m in ipairs(list) do
                    local identity=tostring(m.id or ('left:'..i))
                    if identity==rosterSelected then chosen=m end
                    if i>(rosterPage-1)*8 and i<=rosterPage*8 then
                        local label=string.sub(m.name,1,43)..(m.host and ' [Host]' or '')
                        if button(x+24,y+211+((i-1)%8)*40,530,35,label,identity==rosterSelected) then rosterSelected=identity; confirmAction=''; chosen=m end
                    end
                end
                txt(x+590,y+216,chosen and string.sub(chosen.name,1,30) or 'Select a player',20)
                if rosterTab=='current' then
                    if rosterAvailable and rosterOwner and chosen and not chosen.host and not chosen.localUser then
                        if button(x+590,y+266,340,42,'Kick selected player') then kickMember() end
                    elseif not rosterAvailable then
                        if button(x+590,y+266,340,42,'Kick via native host menu') then client.nativeMenu() end
                    else txt(x+590,y+270,'Host controls; select a non-host player.',16,muted) end
                    txt(x+590,y+333,'Kick removes a connected player.',16,muted)
                    txt(x+590,y+365,'No permanent ban is created.',16,muted)
                else
                    txt(x+590,y+270,'Disconnected / left this level.',18,muted)
                    txt(x+590,y+311,'Offline players cannot be kicked.',17,muted)
                end
                if #list==0 then txt(x+24,y+220,'No players in this list yet.',18,muted) end
                if button(x+24,y+551,120,34,'Previous page') then rosterPage=math.max(1,rosterPage-1) end
                if button(x+159,y+551,120,34,'Next page') then rosterPage=math.min(pages,rosterPage+1) end
                txt(x+301,y+560,'Page '..rosterPage..' / '..pages,16,muted)
                txt(x+24,y+612,'History: latest 64 departures since this level loaded; resets on reload.',16,muted)
                txt(x+24,y+644,rosterAvailable and 'Native member IDs available. Direct kick is host-only.' or 'Native member API is unavailable to mods here; use the game host kick menu.',16,muted)
            end
        end
    end
    local order=shared.governmentOrder
    if order and (shared.orderRemaining or 0)>0 and dismissedOrder~=order.id and not uiOpen then
        local ox=(width-820)/2; local oy=84
        if showSupervisor and ox+820>width-supervisorWidth-28 then
            oy=20+supervisorHeight+cardGap+(helpRemaining>0 and helpCardHeight+cardGap or 0)
                +(overview and cameraCardHeight+cardGap or 0)
        end
        box(ox,oy,820,188,{.95,.95,.92},1)
        box(ox,oy,820,5,{.08,.17,.25},1)
        txt(ox+18,oy+18,'MUNICIPAL WORKS  /  GOVERNMENT ORDER #'..order.id,19,{.08,.15,.22})
        txt(ox+18,oy+48,'LOCATION: '..order.location,17,{.15,.20,.24})
        local lines={}; local current=''
        for rawWord in order.text:gmatch('%S+') do
            local word=rawWord
            while #word>78 do
                if current~='' then lines[#lines+1]=current; current='' end
                lines[#lines+1]=word:sub(1,78); word=word:sub(79)
            end
            if #current+#word+1>78 then lines[#lines+1]=current; current=word
            else current=current=='' and word or current..' '..word end
        end
        if current~='' then lines[#lines+1]=current end
        for i,line in ipairs(lines) do if i<=4 then txt(ox+18,oy+78+(i-1)*21,line,17,{.08,.15,.22}) end end
        txt(ox+18,oy+167,'HOST-ISSUED ROLEPLAY DIRECTIVE  |  F6 dismiss  |  '..shared.orderRemaining..'s',13,{.32,.37,.41})
    end
    if message~='' and GetTime()<messageUntil then drawNotice(width,height) end
    UiPop()
end




