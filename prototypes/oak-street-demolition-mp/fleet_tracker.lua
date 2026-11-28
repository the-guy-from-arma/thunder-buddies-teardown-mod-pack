-- Prefab-scoped registration also covers machines spawned from Esc > Spawn.
function init()
    local vehicles=FindVehicles("",false)
    if #vehicles==0 then return end
    local id=tostring(vehicles[1])
    local entities=FindEntities("",false)
    local encoded={}
    for _,e in ipairs(entities) do
        encoded[#encoded+1]=tostring(e)
        local kind=GetEntityType(e)
        if kind=="shape" or kind=="body" then SetTag(e,"crp_equipment") end
    end
    SetString("level.crp.fleet."..id..".entities",table.concat(encoded,","))
    SetString("level.crp.fleet."..id..".name",GetStringParam("label","Construction machine"))
end
