local now=10
GetTime=function() return now end
GetInt=function(key) return tonumber(registry[key]) or 0 end
GetFloat=GetInt
SetInt=SetString
SetFloat=SetString
LoadSound=function() return 1 end
Vec=function(x,y,z) return {x,y,z} end
VecSub=function(a,b) return Vec(a[1]-b[1],a[2]-b[2],a[3]-b[3]) end
VecLength=function(a) return math.sqrt(a[1]^2+a[2]^2+a[3]^2) end
local locations={[1]=Vec(0,0,0),[2]=Vec(5,0,0),[3]=Vec(90,0,0)}
GetPlayerTransform=function(player) return {pos=locations[player]} end

local calls={}
ClientCall=function(player,rpc,name) calls[#calls+1]={player,rpc,name} end
local function idle() end
PC.serverTick=idle
PC.clientTick=idle
PC.apiCheckTick=idle
PC.babbleSay=idle
PC.bobSaid=idle
PC.trWant=idle

CrewComms.initServer()
assert(shared.crewCommsBundled and CrewComms.available())
CrewComms.serverTick(.016,players)
assert(#calls==0,"initial players must not announce on map entry")
players={1,2,3}
CrewComms.serverTick(.016,players)
assert(#calls==2 and calls[1][1]==1 and calls[2][1]==2)
assert(calls[1][2]=="client.crewJoined" and calls[1][3]=="Worker 3")
CrewComms.serverTick(.016,players)
assert(#calls==2,"do not repeat join toasts")
players={1,2}
CrewComms.serverTick(.016,players)
players={1,2,3}
CrewComms.serverTick(.016,players)
assert(#calls==4,"a reconnect is a new join")

UiWidth=function() return 1280 end
UiHeight=function() return 720 end
UiPush,UiPop,UiAlign,UiTranslate,UiColor=idle,idle,idle,idle,idle
UiTextDisableWildcards,UiMakeInteractive,UiClipRect=idle,idle,idle
UiRoundedRect,UiRect,UiFont,UiWordWrap=idle,idle,idle,idle
UiGetTextSize=function(value) return #value*8,23 end
local drawn={}
UiText=function(value) drawn[#drawn+1]=value end
local function saw(value)
    for _,line in ipairs(drawn) do if line==value then return true end end
    return false
end

CrewComms.initClient()
SetString(PC.cfg.save.."dock","br")
CrewComms.clientTick(.016,true)
assert(PC.layout().dock=="tl","use the Crew dock even if the standalone preference differs")
assert(PC.layout().y==PC.cfg.edge)
assert(PC.hooks.blockKeys(),"a Crew modal must keep its input")
pressed={["return"]=true}
PC.keys()
assert(not PC.isTyping())
CrewComms.clientTick(.016,false)
PC.keys()
assert(PC.isTyping() and PC.windowOpen() and GetBool("proxchat.typing.1"))
pressed={esc=true}
PC.keys()
assert(not PC.isTyping() and not GetBool("proxchat.typing.1"))
pressed={}

PC.receive({p=2,name="Worker 2",text="Staging is clear",ch="s",id=1})
PC.receive({p=3,name="Worker 3",text="Distant words",ch="w",id=2})
PC.C().muted[2]="Worker 2"
PC.receive({p=2,name="Worker 2",text="Muted line",ch="g",id=3})
PC.receive({p=3,name="Worker 3",text="Site is open",ch="g",id=4})
PC.drawFeed(PC.layout())
assert(saw("Worker 2: ") and saw("Staging is clear"))
assert(saw("Worker 3: ") and saw("Site is open"))
assert(not saw("Distant words") and not saw("Muted line"))
now=20
drawn={}
PC.drawFeed(PC.layout())
assert(#drawn==0,"message feed should expire")

SetBool("mods.available.steam-3812301496.active",true)
CrewComms.initServer()
CrewComms.initClient()
assert(not shared.crewCommsBundled and CrewComms.available(),"do not start two chat copies")
client.crewJoined("Worker 3")
CrewComms.draw()
assert(saw("PLAYER JOINED") and saw("Worker 3"))
now=27
drawn={}
CrewComms.draw()
assert(#drawn==0,"join notification should expire")

print("PASS: Crew chat opens at top left, renders permitted messages with sender names, and notifies once per join")
