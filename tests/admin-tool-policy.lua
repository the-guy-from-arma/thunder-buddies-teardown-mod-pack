SetToolEnabled('sledge',true,1)
SetToolEnabled('sledge',true,2)
SetToolEnabled('gun',true,1)
SetPlayerTool('gun',1)
sessions[1]={token='host-private',next=0}
sessions[2]={token='guest-private',next=0}
server.setTool(2,'guest-private','gun','off')
server.setTool(1,'bad-token','gun','off')
server.setTool(1,'host-private','unregistered','off')
assert(GetString('level.thunderbuddies.admin.tools.gun')=='')
assert(IsToolEnabled('gun',1))

ToolPolicy.apply(players)
assert(not IsToolEnabled('gun',1) and GetPlayerTool(1)=='sledge')
assert(IsToolEnabled('sledge',1) and IsToolEnabled('sledge',2))

server.setTool(1,'host-private','gun','off')
assert(not IsToolEnabled('gun',1) and GetPlayerTool(1)=='sledge')
assert(shared.tools[1].id=='gun' and shared.tools[1].mode=='off')
clock=1
server.setTool(1,'host-private','gun','on')
assert(IsToolEnabled('gun',1) and IsToolEnabled('gun',2))
players[3]=3
SetToolEnabled('sledge',false,3)
ToolPolicy.apply(players)
assert(IsToolEnabled('gun',3) and IsToolEnabled('sledge',3))
clock=2
server.setTool(1,'host-private','gun','default')
assert(not IsToolEnabled('gun',1) and not IsToolEnabled('gun',2) and not IsToolEnabled('gun',3))
server.command(2,'guest-private','overview')
assert(not sessions[2].overview)
localPlayer=2
client.access('guest-private')
assert(not GetBool(cameraReady))

SetBool('level.thunderbuddies.crew.tool_policy',true)
clock=3
server.setTool(1,'host-private','gun','on')
assert(GetString('level.thunderbuddies.admin.tools.gun')=='on' and not IsToolEnabled('gun',2))
ToolPolicy.finish()
assert(GetString('level.thunderbuddies.admin.tools.gun')=='')
ClearKey('level.thunderbuddies.crew.tool_policy')
SetString('game.tool.blowtorch.name','Blowtorch')
SetString('game.tool.none.name','No tool')
assert(not ToolPolicy.set('none','off') and ToolPolicy.set('blowtorch','on'))
assert(GetToolAmmo('blowtorch',1)==20 and GetToolAmmo('blowtorch',2)==20)
SetPlayerTool('blowtorch',1)
ToolPolicy.apply(players)
assert(GetPlayerTool(1)=='blowtorch')
SetToolAmmo('blowtorch',0,1)
SetPlayerTool('none',1)
ToolPolicy.apply(players)
assert(GetPlayerTool(1)=='none' and GetToolAmmo('blowtorch',1)==0)
ToolPolicy.finish()
assert(not IsToolEnabled('blowtorch',1))
print('PASS: host-only tools and camera, tool fallback, late joiners, default restore, and Crew policy handoff')

function Vec(x,y,z) return {x or 0,y or 0,z or 0} end
function VecAdd(a,b) return Vec(a[1]+b[1],a[2]+b[2],a[3]+b[3]) end
function VecScale(a,n) return Vec(a[1]*n,a[2]*n,a[3]*n) end
function VecLength(a) return math.sqrt(a[1]^2+a[2]^2+a[3]^2) end
function VecLerp(a,b,t) return VecAdd(VecScale(a,1-t),VecScale(b,t)) end
function QuatEuler(...) return {...} end
function GetQuatEuler(q) return table.unpack(q) end
function Transform(pos,rot) return {pos=pos,rot=rot} end
function GetPlayerEyeTransform() return Transform(Vec(),QuatEuler(0,0,0)) end
function TransformToParentVec(_,v) return v end
function InputValue(key) return key=='right' and 1 or 0 end
function InputResetOnTransition() end

localPlayer,device=1,2
client.overview(true)
local height=camera.pos[2]
held.gamepad_button_b,held.crouch=true,true
for _=1,6 do client.tick(.05) end
assert(camera.pos[2]<height,'B lowers the Game Master camera')
local stoppedHeight,oldX=camera.pos[2],camera.pos[1]
held.gamepad_button_b=false
for _=1,20 do
    client.tick(.05)
    assert(camera.pos[2]==stoppedHeight,'B release stops descent even while strafing with latched crouch')
end
assert(camera.pos[1]>oldX,'release leaves stick movement enabled')
print('PASS: Game Master B release during stick movement with latched crouch')

-- Start a fresh session and use the same host handshake as the game.
client.overview(false)
sessions,originals={},{}
held,pressed={},{}
localPlayer,device=1,1
local playerParams={}
function GetPlayerParam(name,player) return (playerParams[player] or {})[name] end
function SetPlayerParam(name,value,player)
    playerParams[player]=playerParams[player] or {}
    playerParams[player][name]=value
end
function GetRemovedPlayers() return {} end
GetPlayerTransform=GetPlayerEyeTransform
function ClientCall(player,method,...)
    if player==localPlayer then client[method:sub(8)](...) end
end
function ServerCall(method,...)
    server[method:sub(8)](...)
end

SetString('game.levelid','steam-3380825756')
SetString('game.levelpath','MOD/main.xml')
server.init()
client.init()
server.tick(.016)
client.tick(.016)
client.draw()
assert(not next(sessions) and worksiteMenuOpen(),'map setup owns the screen and input')
SetString('game.levelpath','MOD/BeforeLite.xml')
client.init()
server.init()
server.tick(.016)
assert(sessions[1] and not sessions[2],'the server grants access only to the host')
assert(GetBool(cameraReady) and token==sessions[1].token)

pressed.f8=true
client.tick(.016)
assert(overview and sessions[1].overview,'F8 enters Game Master after startup')
clock=clock+1
client.tick(.016)
assert(not overview and not sessions[1].overview,'F8 exits Game Master')

local cleared=0
function InputClear() cleared=cleared+1 end
device=2
pressed={gamepad_button_back=true,map=true}
client.tick(.016)
assert(not Browser.isOpen() and cleared==0,'View keeps its normal action on foot')

clock=clock+1
pressed={f8=true}
client.tick(.016)
assert(overview)
pressed={gamepad_button_back=true,map=true}
client.tick(.016)
assert(Browser.isOpen() and overview and cleared==1,'View opens the browser once without exiting Game Master')
pressed={}
held.gamepad_button_back=true
client.tick(.016)
assert(Browser.isOpen() and cleared==1,'holding View does not toggle again')
held={}
pressed={map=true}
client.tick(.016)
assert(not Browser.isOpen() and overview and cleared==2,'the mapped Xbox View action also closes the browser')

SetBool('level.thunderbuddies.crew.ui_active',true)
pressed={gamepad_button_back=true}
client.tick(.016)
assert(not Browser.isOpen() and cleared==2,'View does not take input from the Fieldbook')
SetBool('level.thunderbuddies.crew.ui_active',false)
SetBool('game.paused',true)
client.tick(.016)
assert(not Browser.isOpen() and cleared==2,'View does not take input from the pause menu')
SetBool('game.paused',false)

clock=clock+1
pressed={f8=true}
client.tick(.016)
assert(not overview)
device=1
print('PASS: Xbox View toggles the vehicle browser only in active host Game Master')

clock=clock+1
pressed={f9=true}
client.tick(.016)
assert(uiOpen and sessions[1].modal,'F9 opens the admin panel')

dragged[1]={target=2}
escortActive=true
pressed={f7=true}
client.tick(.016)
assert(not escortActive and not dragged[1],'F7 releases an active escort')
print('PASS: host startup restores F8 camera, F9 panel, and F7 escort release')

local pauseRequested,pauseButton,pauseDisabled=false,false,false
function PauseMenuButton(label,location,disabled)
    assert(label=='Spawn vehicles' and location=='bottom_bar')
    pauseButton,pauseDisabled=true,disabled
    return pauseRequested and not disabled and GetBool('game.paused')
end
function SetPaused(value) SetBool('game.paused',value) end

pressed={}
clock=clock+1
SetBool('game.paused',true)
pauseRequested=true
localPlayer=2
client.tick(.016)
server.command(2,sessions[1].token,'browseVehicles')
assert(not pauseButton and not Browser.isOpen() and not overview and not sessions[2],
    'guests cannot see the pause action or invoke the vehicle browser')
localPlayer=1
SetBool('level.thunderbuddies.crew.ui_active',true)
client.tick(.016)
assert(not pauseButton and not Browser.isOpen(),'the Crew panel owns the input')
SetBool('level.thunderbuddies.crew.ui_active',false)
vehicles[1]=24
client.tick(.016)
assert(pauseButton and pauseDisabled and not overview,'the pause action is disabled while seated')
vehicles[1]=0
clock=clock+1
client.tick(.016)
assert(overview and sessions[1].overview and Browser.isOpen() and not GetBool('game.paused'),
    'the host pause action unpauses and opens the aerial vehicle browser directly')
local originalCamera=camera
SetBool('game.paused',true)
clock=clock+1
client.tick(.016)
assert(camera==originalCamera and Browser.isOpen() and not GetBool('game.paused'),
    'the pause action keeps the current camera and leaves the browser open')
clock=clock+1
pauseRequested=false
server.command(1,sessions[1].token,'overview')
assert(not overview and not Browser.isOpen(),'the normal exit clears the browser')
print('PASS: host-only pause shortcut, overlay and vehicle gates, browser opening and exit')

function VecSub(a,b) return Vec(a[1]-b[1],a[2]-b[2],a[3]-b[3]) end
function GetPlayerTransform() return Transform(Vec(100,0,100),QuatEuler()) end
local ground,obstacles,solidObstruction=true,{},false
function QueryRequire() end
function QueryRaycast(_,_,_,radius)
    if radius then return solidObstruction end
    return ground,1.2,Vec(0,1,0)
end
function QueryAabbShapes() return obstacles end
local spawned,removed,position,prefab=0,{},nil,nil
function Spawn(path)
    spawned=spawned+1
    prefab=path
    assert(path=='BUILT-IN/prefab/vehicle/land/pickup_red.xml'
        or path=='steam-3847424022:realistic/Spawnable/rotateclaw.xml'
        or path=='steam-3847418870:vehicles/compact-dozer.xml'
        or path=='steam-3847671166:vehicles/armored-dozer.xml'
        or path=='steam-3817694163:prefab/uh60_black.xml'
        or path=='steam-3758994531:prefab/ch47_cargo_crash.xml')
    return {99,100,101}
end
function IsHandleValid(handle) return handle>0 and not removed[handle] end
function GetEntityType(handle) return ({[99]='vehicle',[100]='body',[101]='joint'})[handle] end
function GetBodyBounds() return Vec(24,48,-10),Vec(27,51,-4) end
function GetBodyTransform() return Transform(Vec(25.5,48,-7),QuatEuler()) end
function SetBodyTransform(_,transform) position=transform.pos end
function SetBodyVelocity() end
function SetBodyAngularVelocity() end
function Delete(handle) removed[handle]=true end

local credential=sessions[1].token
function tryPlace(player,token,id)
    clock=clock+1
    server.vehiclePlacement(player,token,'place',id,0,0,0,0)
end
tryPlace(1,credential,'pickup')
assert(spawned==0,'placement requires active Game Master')
sessions[1].overview=true
tryPlace(2,credential,'pickup')
tryPlace(1,'bad-token','pickup')
tryPlace(1,credential,'MOD/uncatalogued.xml')
tryPlace(1,credential,'claw')
assert(spawned==0,'guest, invalid token, invalid prefab, and unavailable pack cannot spawn')
ground=false
tryPlace(1,credential,'pickup')
ground=true
obstacles={400}
solidObstruction=true
tryPlace(1,credential,'pickup')
assert(spawned==0,'invalid or occupied ground must be rejected')
solidObstruction=false
tryPlace(1,credential,'pickup')
assert(spawned==1 and shared.vehicleCount==1 and position[1]==0 and position[3]==0,
    'bounds of a terrain shape alone must not block clear ground')
assert(math.abs(position[2]-.16)<.001,'all bodies must be moved out of the spawn staging position')
vehicles[2]=99
clock=clock+1
server.vehiclePlacement(1,credential,'undo')
assert(shared.vehicleCount==1 and not removed[99],'undo cannot remove an occupied vehicle')
vehicles[2]=0
clock=clock+1
server.vehiclePlacement(1,credential,'undo')
assert(shared.vehicleCount==0 and removed[99] and removed[100] and removed[101])

removed={}
SetBool('mods.available.steam-3847424022.present',true)
SetBool('level.thunderbuddies.crew.vehicle_controls',true)
tryPlace(1,credential,'claw')
assert(spawned==2 and GetString('level.thunderbuddies.admin.vehicles.99')=='1 101')
print('PASS: host vehicle authority, ground checks, prefab alignment, safe undo and Crew controls handoff')

SetBool('mods.available.steam-3847418870.present',true)
tryPlace(1,credential,'dozer')
assert(spawned==2,'old Crew without bundled dozers cannot provide the prefab')
SetBool('level.thunderbuddies.crew.bundled_dozers',true)
tryPlace(1,credential,'dozer')
assert(spawned==3 and prefab=='steam-3847418870:vehicles/compact-dozer.xml')
SetBool('mods.available.steam-3847671166.present',true)
tryPlace(1,credential,'armored')
assert(spawned==4 and prefab=='steam-3847671166:vehicles/armored-dozer.xml')
print('PASS: Game Master uses the bundled dozer when needed and supports the standalone pack')

tryPlace(1,credential,'uh60-black')
tryPlace(1,credential,'ch47-crash')
assert(spawned==4,'unmounted aircraft packs cannot spawn')
SetBool('mods.available.steam-3817694163.present',true)
SetBool('mods.available.steam-3758994531.present',true)
tryPlace(1,credential,'uh60-black')
assert(spawned==5 and prefab=='steam-3817694163:prefab/uh60_black.xml')
tryPlace(1,credential,'ch47-crash')
assert(spawned==6 and prefab=='steam-3758994531:prefab/ch47_cargo_crash.xml')
print('PASS: Game Master uses only the mounted Black Hawk and Chinook Workshop prefabs')
