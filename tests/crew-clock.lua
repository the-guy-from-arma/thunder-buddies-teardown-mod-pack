local save=LivingWorld.Save
local store={read=GetString,write=SetString}
local existing=save.new("Thunder Buddies Crew")
existing.minute=15*1440+728
existing.balance=1380
existing.buildings.o000000000f={scope=1,stage=3,fee=880}
assert(save.write(store,1,existing))

local sessionId="first-lobby"
function NetSessionGetCurrent() return {id=sessionId} end
function LivingWorld.Buildings.index()
    return {o000000000f={id="o000000000f",label="15 Oak St.",total=1200,parts={{shape=1,position={0,0,0}}}}}
end

CrewCareer.init()
assert(shared.crewCareer.career.day==1 and shared.crewCareer.career.time=="07:00")
assert(shared.crewCareer.career.balance==1380 and shared.crewCareer.properties[1].stage==3)
CrewCareer.tick(1021,{},{})
assert(shared.crewCareer.career.day==2 and shared.crewCareer.career.time=="00:01")
CrewCareer.finish()
assert(save.inspect(store,1).minute==existing.minute,"only the lobby clock should have advanced")

CrewCareer.init()
assert(shared.crewCareer.career.day==2 and shared.crewCareer.career.time=="00:01",
    "a level reload in the same lobby should keep its clock")
CrewCareer.finish()

sessionId="new-lobby"
CrewCareer.init()
assert(shared.crewCareer.career.day==1 and shared.crewCareer.career.time=="07:00")
assert(shared.crewCareer.career.balance==1380 and shared.crewCareer.properties[1].stage==3)

NetSessionGetCurrent=nil
CrewCareer.init()
assert(shared.crewCareer.career.day==1 and shared.crewCareer.career.time=="07:00",
    "when the engine supplies no lobby ID, never resume a previous clock")
print("PASS: Day 1 for new lobbies, rollover, same-lobby clock restore, and durable career progress")
