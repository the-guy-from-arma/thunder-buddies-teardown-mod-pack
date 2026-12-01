dofile("tests/multiplayer-engine.lua")
dofile("mods/oak_crew_online/living-world/world.lua")
dofile("mods/oak_crew_online/living-world/slots.lua")
dofile("mods/oak_crew_online/living-world/building.lua")
dofile("mods/oak_crew_online/crew-progress.lua")

local original=GetString
local scene,id,tagged
function GetString(key)
    if key=="game.levelpath" then return scene end
    if key=="game.levelid" then return id end
    return original(key)
end

dofile("mods/oak_crew_online/crew-career.lua")

local bounds={}
function Vec(x,y,z) return {x,y,z} end
function QueryRequire() end
function QueryAabbShapes(low,high)
    local handles={}
    for i=1,10 do
        local handle=#bounds+1
        bounds[handle]={{low[1]+1,17,low[3]+1},{high[1]-1,21,high[3]-1}}
        handles[i]=handle
    end
    return handles
end
function GetShapeBounds(shape) return table.unpack(bounds[shape]) end
function GetShapeBody(shape) return shape end
function IsBodyDynamic(body) return body%10==9 end
function HasTag(shape,key) return key=="unbreakable" and shape%10==0 end
function GetShapeVoxelCount() return 200 end
function GetShapeWorldTransform(shape) return {pos=bounds[shape][1]} end
local descriptions,promptClears
function FindShapes(tag)
    if tag=="" then return {101,102,103,104} end
    return tagged and {1} or {}
end
function GetDescription(shape) return descriptions[shape] or "" end
function SetDescription(shape,description)
    descriptions[shape]=description
    promptClears=promptClears+1
end
function GetTagValue(_,key) return key=="lw_building" and "m0000000001" or "1" end

local function resetPrompts()
    descriptions={
        [101]="Thank you for downloading the map! Rating request",
        [102]="Thank you for downloading the map!",
        [103]="Transit information",
    }
    promptClears=0
end

for _,variant in ipairs({"Before.xml","BeforeLite.xml"}) do
    scene="D:/SteamLibrary/steamapps/workshop/content/1167630/3380825756/"..variant
    id="steam-3380825756"
    bounds={}
    resetPrompts()
    LivingWorld.CrewCareer.init()
    local career=assert(shared.crewCareer)
    assert(career.region=="Moonrise District" and #career.properties==4)
    assert(career.properties[1].id=="m0000000001" and career.properties[1].label=="Metro entrance")
    assert(career.properties[4].id=="m0000000004" and career.properties[4].label=="East office building")
    local baseline=LivingWorld.Buildings.quote(LivingWorld.Save.new("Baseline"),{total=1600},1)
    assert(career.properties[1].offers[1]==baseline,"dynamic and unbreakable shapes must be excluded")
    assert(promptClears==2 and descriptions[101]=="" and descriptions[102]=="")
    assert(descriptions[103]=="Transit information")
end

scene,id="MOD/BeforeLite.xml","local-thunder-buddies-moonrise-district"
tagged=true
resetPrompts()
LivingWorld.CrewCareer.init()
assert(shared.crewCareer.properties[1].label=="Metro entrance","local editions use the map's tagged lots")

tagged=false
for _,path in ipairs({"main.xml","Apoc.xml","ApocLite.xml"}) do
    scene,id="MOD/"..path,"steam-3380825756"
    resetPrompts()
    LivingWorld.CrewCareer.init()
    assert(shared.crewCareer==nil and promptClears==0)
end

scene,id="MOD/Before.xml","steam-123"
resetPrompts()
LivingWorld.CrewCareer.init()
assert(shared.crewCareer==nil and promptClears==0)
local save=LivingWorld.Save
local store={read=GetString,write=SetString}
local career=save.new("Moonrise Crew")
career.buildings.m0000000001={scope=1,stage=1,fee=1000,desk={-35,0,-28}}
assert(save.write(store,1,career))
assert(save.inspect(store,1).buildings.m0000000001.fee==1000)
print("PASS: Moonrise work orders, rating banner removal, and exclusion of unrelated and story scenes")
