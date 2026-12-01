local Tools={
    ironridgeAdapter="level.thunderbuddies.livingworld.tools_adapter",
    ironridgeManaged="level.thunderbuddies.livingworld.tools_managed",
}
LivingWorld.Tools=Tools

function Tools.new(requiresAdapter)
    return {requiresAdapter=requiresAdapter,modes={},original={},inventory=ToolInventory.new()}
end

local function available(policy)
    return not policy.requiresAdapter or GetBool(Tools.ironridgeAdapter)
end

function Tools.apply(policy)
    if not available(policy) then return end
    local ids=ListKeys("game.tool")
    for _,id in ipairs(ids) do
        if id~="none" then
            if policy.original[id]==nil then policy.original[id]=IsToolEnabled(id,0) end
            local mode=policy.modes[id]
            local wanted=mode=="on" or (mode==nil and id=="sledge")
            ToolInventory.set(policy.inventory,id,wanted,0,mode=="on")
        end
    end
    ToolInventory.select(policy.inventory,ids,0)
end

function Tools.set(policy,id,mode)
    if not available(policy) or type(id)~="string" or id=="none" or not id:match("^[%w_-]+$")
        or not HasKey("game.tool."..id) then return false end
    if mode~="on" and mode~="off" and mode~="default" then return false end
    if mode=="default" and not policy.modes[id] then return true end
    if mode=="default" then policy.modes[id]=nil
    else policy.modes[id]=mode end
    Tools.apply(policy)
    return true
end

function Tools.list(policy)
    if not available(policy) then return {updateRequired=true} end
    local rows={}
    for _,id in ipairs(ListKeys("game.tool")) do
        if id~="none" and id:match("^[%w_-]+$") then
            local name=GetString("game.tool."..id..".name")
            if name:sub(1,4)=="loc@" then name=GetTranslatedStringByKey(name:sub(5)) end
            rows[#rows+1]={id=id,name=name~="" and name or id,enabled=IsToolEnabled(id,0),mode=policy.modes[id] or "default"}
        end
    end
    table.sort(rows,function(a,b)
        if a.name==b.name then return a.id<b.id end
        return a.name:lower()<b.name:lower()
    end)
    return {rows=rows}
end

function Tools.restore(policy)
    for id,enabled in pairs(policy.original) do
        if HasKey("game.tool."..id) and IsToolEnabled(id,0)~=enabled then SetToolEnabled(id,enabled,0) end
    end
end
