ToolInventory={}

-- Starter amounts for the limited tools in Teardown's standard loadout.
local starter={blowtorch=20,shotgun=12,plank=8,pipebomb=6,gun=6,bomb=6,
    wire=6,rocket=6,booster=6,turbo=6,explosive=4,rifle=6,steroid=2}

function ToolInventory.new()
    return {allowed={},supplied={}}
end

function ToolInventory.set(state,id,enabled,player,explicit)
    if state.allowed[id]~=enabled then
        state.allowed[id]=enabled
        state.pending=true
    end
    if IsToolEnabled(id,player)~=enabled then SetToolEnabled(id,enabled,player) end
    if enabled and explicit and starter[id] and not state.supplied[id] then
        state.supplied[id]=true
        if GetToolAmmo(id,player)==0 then SetToolAmmo(id,starter[id],player) end
    end
end

local function usable(id,player)
    return id~="" and id~="none" and IsToolEnabled(id,player)
        and (not starter[id] or GetToolAmmo(id,player)~=0)
end

function ToolInventory.select(state,ids,player)
    if not state.pending or GetPlayerVehicle(player)~=0 then return end
    state.pending=false
    local current=GetPlayerTool(player)
    if usable(current,player) then return end
    local target="none"
    if usable("sledge",player) then target="sledge"
    else
        for _,id in ipairs(ids) do
            if usable(id,player) then target=id; break end
        end
    end
    if target~=current and (target~="none" or current~="") then SetPlayerTool(target,player) end
end
