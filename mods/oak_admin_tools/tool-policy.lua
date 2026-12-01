AdminToolPolicy={}
local ToolPolicy=AdminToolPolicy
local Inventory=ToolInventory
local prefix='level.thunderbuddies.admin.tools.'
local crewReady='level.thunderbuddies.crew.tool_policy'
local originals={}
local inventories={}

local function modeKey(id)
    return prefix..id
end

function ToolPolicy.list()
    local rows={}
    for _,id in ipairs(ListKeys('game.tool')) do
        if id~='none' and id:match('^[%w_-]+$') then
            local name=GetString('game.tool.'..id..'.name')
            if name:sub(1,4)=='loc@' then name=GetTranslatedStringByKey(name:sub(5)) end
            rows[#rows+1]={id=id,name=name~='' and name or id,mode=GetString(modeKey(id))}
        end
    end
    table.sort(rows,function(a,b) return a.id<b.id end)
    return rows
end

function ToolPolicy.apply(players)
    if GetBool(crewReady) then return end
    local overrides=ListKeys(prefix:sub(1,-2))
    for _,player in ipairs(players) do
        local snapshot=originals[player]
        if not snapshot and #overrides>0 then
            snapshot={}
            originals[player]=snapshot
        end
        if snapshot then
            local inventory=inventories[player] or Inventory.new()
            inventories[player]=inventory
            for id,enabled in pairs(snapshot) do
                if not HasKey(modeKey(id)) then
                    Inventory.set(inventory,id,enabled,player,false)
                    snapshot[id]=nil
                end
            end
            for _,id in ipairs(overrides) do
                if snapshot[id]==nil then snapshot[id]=IsToolEnabled(id,player) end
                local enabled=GetString(modeKey(id))=='on'
                Inventory.set(inventory,id,enabled,player,enabled)
            end
            if inventory.pending then Inventory.select(inventory,ListKeys('game.tool'),player) end
        end
    end
end

function ToolPolicy.set(id,mode)
    if type(id)~='string' or id=='none' or not id:match('^[%w_-]+$') or not HasKey('game.tool.'..id) then return false end
    if mode=='default' then ClearKey(modeKey(id))
    elseif mode=='on' or mode=='off' then SetString(modeKey(id),mode)
    else return false end
    ToolPolicy.apply(GetAllPlayers())
    return true
end

function ToolPolicy.depart(player)
    originals[player]=nil
    inventories[player]=nil
end

function ToolPolicy.finish()
    ClearKey(prefix:sub(1,-2))
    ToolPolicy.apply(GetAllPlayers())
    originals={}
    inventories={}
end
