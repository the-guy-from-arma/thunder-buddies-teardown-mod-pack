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
