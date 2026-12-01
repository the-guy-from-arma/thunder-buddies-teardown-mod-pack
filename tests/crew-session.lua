local progress=LivingWorld.CrewProgress
lots={oak={id='oak',label='15 Oak St.'},acacia={id='acacia',label='Tower 1'}}
progress.reset()
assert(progress.claim(1,'oak',120))
assert(not progress.claim(2,'oak',125))
assert(progress.claim(2,'acacia',0))
progress.observe('oak',280)
progress.observe('oak',250)
progress.observe('acacia',210)
assert(progress.total(1)==160 and progress.total(2)==210)

fleet[1]={vehicle=93,kind=1}
vehicles[2]=93
publishCrew(players)
assert(shared.crewBoard[1].id==2 and shared.crewBoard[1].voxels==210)
assert(shared.crewBoard[1].assignment=='Tower 1' and shared.crewBoard[1].equipment=='PC-350-B')
assert(shared.crewBoard[2].assignment=='15 Oak St.' and shared.crewBoard[2].equipment=='On foot')

progress.release(1)
assert(progress.claim(2,'oak',300))
assert(progress.owner('acacia')==nil and progress.total(2)==210)
progress.observe('oak',340)
assert(progress.total(2)==250 and progress.total(1)==160)
progress.depart(2)
assert(progress.owner('oak')==nil and progress.total(2)==0)

local requests=0
CrewCareer.order=function() requests=requests+1 end
accepted[1]=true
crewCredentials[1]='private'
server.careerOrder(1,'other','building-assign','oak')
assert(requests==0)
server.careerOrder(1,'private','building-assign','oak')
assert(requests==1)

restrictTools(1,ListKeys('game.tool'))
assert(IsToolEnabled('sledge',1) and not IsToolEnabled('gun',1))
SetString('level.thunderbuddies.admin.tools.gun','on')
SetString('level.thunderbuddies.admin.tools.sledge','off')
restrictTools(1,ListKeys('game.tool'))
restrictTools(2,ListKeys('game.tool'))
assert(IsToolEnabled('gun',1) and GetPlayerTool(1)=='gun' and not IsToolEnabled('sledge',1))
assert(not IsToolEnabled('gun',2))
accepted[2]=true
restrictTools(2,ListKeys('game.tool'))
assert(IsToolEnabled('gun',2))
ClearKey('level.thunderbuddies.admin.tools')
restrictTools(1,ListKeys('game.tool'))
assert(GetPlayerTool(1)=='sledge')

SetString('game.tool.blowtorch.name','Blowtorch')
SetString('game.tool.none.name','No tool')
SetToolEnabled('none',true,1)
SetString('level.thunderbuddies.admin.tools.blowtorch','on')
restrictTools(1,ListKeys('game.tool'))
assert(IsToolEnabled('blowtorch',1) and GetToolAmmo('blowtorch',1)==20 and IsToolEnabled('none',1))
SetPlayerTool('blowtorch',1)
for _=1,12 do restrictTools(1,ListKeys('game.tool')) end
assert(GetPlayerTool(1)=='blowtorch')
SetToolAmmo('blowtorch',0,1)
SetPlayerTool('none',1)
for _=1,12 do restrictTools(1,ListKeys('game.tool')) end
assert(GetPlayerTool(1)=='none' and GetToolAmmo('blowtorch',1)==0)
ClearKey('level.thunderbuddies.admin.tools')
restrictTools(1,ListKeys('game.tool'))

-- A newly loaded multiplayer worksite locks the native inventory immediately.
local initCareer,initComms=CrewCareer.init,CrewComms.initServer
CrewCareer.init=function() end
CrewComms.initServer=function() end
function GetMaxPlayers() return 6 end
function FindShapes() return {} end
function FindBodies() return {} end
function DebugPrint() end
local previousAcceptance,previousFleet=accepted,fleet
accepted,fleet={},{}
SetToolEnabled('gun',true,1)
SetToolEnabled('sledge',true,1)
SetPlayerTool('gun',1)
server.init()
assert(not IsToolEnabled('gun',1) and not IsToolEnabled('sledge',1))
assert(GetPlayerTool(1)=='none')
accepted,fleet=previousAcceptance,previousFleet
CrewCareer.init,CrewComms.initServer=initCareer,initComms

for _,id in ipairs({'3681291029','2498343049','3380825756'}) do
    SetString('game.levelid','steam-'..id)
    SetString('game.levelpath','D:/SteamLibrary/steamapps/workshop/content/1167630/'..id..'/main.xml')
    server.init()
    client.init()
    assert(worksiteUnavailable and menu=='' and not GetBool(crewUIActive))
    pressed={k=true}
    client.tick(.016)
    client.draw() -- No game UI or interactive input functions are installed yet.
    assert(menu=='','setup must not open Crew UI')
end
SetString('game.levelid','steam-3714829395')
SetString('game.levelpath','MOD/main.xml')
assert(not IsThunderBuddiesMapSetup(),'The Soviet Yard multiplayer main.xml is a playable level')
SetString('game.levelid','steam-3380825756')
SetString('game.levelpath','MOD/BeforeLite.xml')
assert(not IsThunderBuddiesMapSetup(),'Moonrise activates as soon as the host starts a variant')
function IsMultiplayer() return false end
server.init()
client.init()
assert(worksiteUnavailable and menu=='','Crew stays inactive in single-player')
function IsMultiplayer() return true end
worksiteUnavailable=false

localAccepted,menu,device=true,'',2
pressed={scoreboard=true}
client.tick(.016)
assert(menu=='','ordinary R3 leaves the native scoreboard alone')
held={grab=true}
pressed={scroll_down=true}
client.tick(.016)
assert(menu=='fleet','LT and D-pad Down opens the Fieldbook')
pressed={menu_cancel=true}
client.tick(.016)
assert(menu=='','B closes')

local function drawFieldbook()
    Navigation.begin('crew-fieldbook')
    local work,workPressed=Navigation.control(18,128,174,39,true)
    local fleetFocused,fleetPressed=Navigation.control(18,174,174,39,true)
    local board,boardPressed=Navigation.control(18,220,174,39,true)
    local dispatch=Navigation.control(400,154,174,39,false)
    return {work,fleetFocused,board,dispatch,workPressed or fleetPressed or boardPressed}
end
Navigation.reset()
pressed={}
assert(drawFieldbook()[1])
pressed={menu_down=true}
assert(drawFieldbook()[2])
assert(drawFieldbook()[3])
pressed={menu_accept=true}
assert(drawFieldbook()[5])
pressed={menu_right=true}
assert(drawFieldbook()[4])

local labels,activate={},nil
local drawnText={}
function UiWidth() return 1280 end
function UiHeight() return 720 end
function UiTextButton(label)
    labels[label]=true
    return activate==label
end
for _,name in ipairs({'Push','Pop','Scale','Translate','Align','Color','RoundedRect','RoundedRectOutline',
    'Rect','Image','Font','TextDisableWildcards','Window','ButtonImageBox','ButtonHoverColor',
    'ButtonPressColor','MakeInteractive','SetCursorState','DisableInput'}) do
    _G['Ui'..name]=function() end
end
function UiText(label) drawnText[label]=true end
function UiGetImageSize() return 0,0 end
shared.limit=12
shared.title='Oak Street'
shared.packs={excavators='steam-excavators'}
SetBool(adminCameraReady,true)
menu,localPlayer,device,pressed='fleet',2,1,{}
client.draw()
assert(labels['Work log'] and labels['Live crew board'] and labels['Request PC-350-B'])
assert(not labels['Survey camera'])
activate='Live crew board'
client.draw()
activate=nil
assert(menu=='leaderboard')
client.draw()

shared.packs=resolvePacks()
assert(shared.packs.dozers=='MOD' and not shared.packs.trainman)
menu,fleetPage,selected='fleet',2,7
labels={}
client.draw()
assert(labels['Request Compact Dozer'] and labels['Armored Dozer'] and labels['Komatsu D155A'])
selected,labels=8,{}
client.draw()
assert(labels['Request Armored Dozer'])
selected,labels=11,{}
client.draw()
assert(drawnText['D155A unavailable on this site'] and not labels['Request Komatsu D155A'])
SetBool('mods.available.steam-3691177619.present',true)
shared.packs=resolvePacks()
assert(shared.packs.trainman=='steam-3691177619')
client.draw()
assert(labels['Request Komatsu D155A'])
ClearKey('mods.available.steam-3691177619')

localPlayer,activate=1,'Survey camera'
client.draw()
assert(labels['Survey camera'] and GetBool(adminCameraRequest) and menu=='')

function GetEntityType(handle) return handle==91 and 'vehicle' or 'joint' end
function HasTag(handle,tag) return handle==92 and tag=='arm1' end
function IsPlayerVehicleDriver() return true end
function IsJointBroken() return false end
local armMotor
function SetJointMotor(joint,velocity) if joint==92 then armMotor=velocity end end
SetString(adminPlacements..'.91','1 92')
refreshAdminEquipment()
vehicles[1]=91
held={lmb=true}
driveMachine(adminEquipment[91])
assert(armMotor==-.2,'admin-spawned excavators use Crew arm input')
publishCrew(players)
assert(shared.crewBoard[1].equipment=='PC-350-B' or shared.crewBoard[2].equipment=='PC-350-B')
ClearKey(adminPlacements..'.91')
refreshAdminEquipment()
assert(not adminEquipment[91],'removed placements are unregistered')
print('PASS: assignments, live ranking, occupied equipment, clearance credit, Crew tool policy, and Xbox menu focus')
print('PASS: guest Dispatch offers both bundled dozers and reports D155A mount availability')

local tags={[92]='arm5',[94]='arm3',[95]='bucket',[96]='arm7',[97]='bucket1',[98]='bucket2',
    [99]='claw2',[100]='clawjoint',[101]='shovel2'}
function HasTag(handle,tag) return tags[handle]==tag end
local speeds,targets={},{}
function SetJointMotor(joint,speed) speeds[joint]=speed end
function GetJointMovement(joint) return joint-90 end
function SetJointMotorTarget(joint,target) targets[joint]=target end
local highReach={kind=3,vehicle=91,groups=machineGroups({92,94,95,96,101},machines[3])}
vehicles[1],vehicles[2]=0,91
function InputDown(key,player) return player==2 and held[key] or false end
held={vehicleraise=true,extra4=true}
driveMachine(highReach)
assert(speeds[92]==-.2 and speeds[94]==-.4 and not speeds[96],'the PC-450 drives the boom and long stick only')
assert(speeds[95]==-.8,'the D-pad opens the PC-450 bucket')
held={x=true}
driveMachine(highReach)
assert(speeds[95]==.8 and targets[92]==2 and targets[94]==4,'close the bucket while holding the boom and stick angles')
held={extra6=true,vehicleraise=true}
driveMachine(highReach)
assert(speeds[95]==-.8,'controller bucket chord remains available')
SetBool('proxchat.typing.2',true)
driveMachine(highReach)
assert(targets[95]==5,'typing holds the bucket at its current angle')
targets={}
driveMachine(highReach)
assert(not targets[95],'a held angle is captured only once')
ClearKey('proxchat.typing.2')
held={y=true}
driveMachine(highReach)
vehicles[2]=0
driveMachine(highReach)
assert(targets[95]==5,'leaving the seat stops motion and holds the bucket')

vehicles[2]=91
local splitBucket={kind=5,vehicle=91,groups=machineGroups({92,94,97,98},machines[5])}
held={lmb=true,z=true}
driveMachine(splitBucket)
assert(speeds[94]==-.55 and speeds[97]==-.8 and speeds[98]==-.8,'both PC-375 hinges open under Guest input')
held={extra5=true}
driveMachine(splitBucket)
assert(speeds[97]==.8 and speeds[98]==.8,'both PC-375 hinges close')

local rotatingClaw={kind=1,vehicle=91,groups=machineGroups({99,100},machines[1])}
held={extra4=true}
driveMachine(rotatingClaw)
assert(speeds[99]==-.75 and not speeds[100],'plain D-pad opens the claw')
held={scoreboard=true,extra4=true}
driveMachine(rotatingClaw)
assert(speeds[100]==.9 and targets[99]==9,'R3 rotates and holds the jaws')
held={gamepad_button_r3=true,extra5=true}
driveMachine(rotatingClaw)
assert(speeds[100]==-.9,'physical R3 reverses the rotation with D-pad Right')
held={extra5=true}
driveMachine(rotatingClaw)
assert(speeds[99]==.75 and targets[100]==10,'releasing R3 restores the close command')

worksiteHud(806,{kind=3,vehicle=91},91)
assert(drawnText['Z / X  Open / close bucket'])
device=2
worksiteHud(806,{kind=1,vehicle=91},91)
assert(drawnText['D-pad Left / Right  Open / close claw']
    and drawnText['Hold R3 + D-pad Left / Right  Rotate claw'])
print('PASS: PC-450 hydraulics, both PC-375 bucket hinges, held angles, and Xbox R3 claw rotation')
