local Tools={
    ironridgeAdapter="level.thunderbuddies.livingworld.tools_adapter",
    ironridgeManaged="level.thunderbuddies.livingworld.tools_managed",
}
LivingWorld.Tools=Tools

function Tools.new(sledgeOnly)
    return {sledgeOnly=sledgeOnly,modes={},original={}}
end

local function available(policy)
    return not policy.sledgeOnly or GetBool(Tools.ironridgeAdapter)
end

local function selectEnabled(ids)
    local selected=GetPlayerTool(0)
    if GetPlayerVehicle(0)~=0 or (selected~="" and IsToolEnabled(selected,0)) then return end
    if IsToolEnabled("sledge",0) then
        SetPlayerTool("sledge",0)
        return
    end
    for _,id in ipairs(ids) do
        if IsToolEnabled(id,0) then
            SetPlayerTool(id,0)
            return
        end
    end
    if selected~="" then SetPlayerTool("",0) end
end

function Tools.apply(policy)
    if not available(policy) or (not policy.sledgeOnly and next(policy.original)==nil) then return end
    local ids=ListKeys("game.tool")
    local selected=GetPlayerTool(0)
    local selectedBlocked=false
    for _,id in ipairs(ids) do
        local enabled=IsToolEnabled(id,0)
        local mode=policy.modes[id]
        if policy.sledgeOnly or mode or policy.original[id]~=nil then
            if policy.original[id]==nil then policy.original[id]=enabled end
            local wanted
            if mode then wanted=mode=="on"
            elseif policy.sledgeOnly then wanted=id=="sledge"
            else
                wanted=policy.original[id]
                policy.original[id]=nil
            end
            if enabled~=wanted then SetToolEnabled(id,wanted,0) end
            if id==selected then selectedBlocked=not wanted end
        end
    end
    if policy.sledgeOnly or selectedBlocked then selectEnabled(ids) end
end

function Tools.set(policy,id,mode)
    if not available(policy) or type(id)~="string" or not id:match("^[%w_-]+$")
        or not HasKey("game.tool."..id) then return false end
    if mode~="on" and mode~="off" and mode~="default" then return false end
    if mode=="default" and not policy.modes[id] then return true end
    if policy.original[id]==nil then policy.original[id]=IsToolEnabled(id,0) end
    if mode=="default" then policy.modes[id]=nil
    else policy.modes[id]=mode end
    Tools.apply(policy)
    return true
end

function Tools.list(policy)
    if not available(policy) then return {updateRequired=true} end
    local rows={}
    for _,id in ipairs(ListKeys("game.tool")) do
        if id:match("^[%w_-]+$") then
            local name=GetString("game.tool."..id..".name")
            if name:sub(1,4)=="loc@" then name=GetTranslatedStringByKey(name:sub(5)) end
            rows[#rows+1]={id=id,name=name~="" and name or id,enabled=IsToolEnabled(id,0),mode=policy.modes[id] or "default"}
        end
    end
    table.sort(rows,function(a,b)
        if a.name==b.name then return a.id<b.id end
        return a.name:lower()<b.name:lower()
    end)
    return {rows=rows,sledgeOnly=policy.sledgeOnly}
end

function Tools.restore(policy)
    for id,enabled in pairs(policy.original) do
        if HasKey("game.tool."..id) and IsToolEnabled(id,0)~=enabled then SetToolEnabled(id,enabled,0) end
    end
end
