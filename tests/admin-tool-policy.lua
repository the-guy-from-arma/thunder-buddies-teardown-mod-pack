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

server.setTool(1,'host-private','gun','off')
assert(not IsToolEnabled('gun',1) and GetPlayerTool(1)=='sledge')
assert(shared.tools[1].id=='gun' and shared.tools[1].mode=='off')
clock=1
server.setTool(1,'host-private','gun','on')
assert(IsToolEnabled('gun',1) and IsToolEnabled('gun',2))
players[3]=3
ToolPolicy.apply(players)
assert(IsToolEnabled('gun',3))
clock=2
server.setTool(1,'host-private','gun','default')
assert(IsToolEnabled('gun',1) and not IsToolEnabled('gun',2) and not IsToolEnabled('gun',3))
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
