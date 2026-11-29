local Contacts={}
LivingWorld.Contacts=Contacts

function Contacts.spawn(site)
    local target=Vec(site.origin[1],site.owner[2],site.origin[3])
    local entities=Spawn("MOD/npc/client.xml",Transform(site.owner,QuatLookAt(site.owner,target)),true,false) or {}
    local npc={entities=entities,status="At the property"}
    for _,entity in ipairs(entities) do
        if GetEntityType(entity)=="body" and HasTag(entity,"lw_client") then npc.body=entity end
        if HasTag(entity,"lw_talk") then SetTag(entity,"interact","Talk to "..site.definition.owner) end
    end
    if npc.body then return npc end
    LivingWorld.Foreman.remove(npc)
end

function Contacts.reply(id,text,definition,report)
    local question=" "..(text or ""):lower():gsub("[^a-z0-9 ]"," ").." "
    if question:find(" pay ",1,true) or question:find(" payment ",1,true) or question:find(" money ",1,true) then
        return id=="owner" and ("My current offer is $"..(report.offer or definition.payment)..". Payment follows inspection.")
            or "Dispatch releases payment after it verifies the requested removal."
    end
    if question:find(" job ",1,true) or question:find(" work ",1,true) or question:find(" remove ",1,true) then
        return id=="owner" and definition.task or "Use the blue outline to find the removal area."
    end
    if question:find(" progress ",1,true) or question:find(" damage ",1,true) then
        return id=="owner" and "The inspector checks the work stated on the order."
            or string.format("I have %d%% of the requested removal on the inspection sheet.", math.floor(report.removed*100))
    end
    if question:find(" name ",1,true) or question:find(" hello ",1,true) or question:find(" hi ",1,true) then
        return id=="owner" and ("I'm "..definition.owner..". I manage this property.")
            or ((definition.worker or "Malik Carter")..", site foreman. Tell me what you need to check.")
    end
    return id=="owner" and "I can tell you about this property, the scope of work, or payment."
        or "Ask me about the work zone, progress, or payment."
end

function Contacts.line(role,topic,definition,report)
    if topic=="hello" then return Contacts.reply(role,"hello",definition,report) end
    if topic=="work" then
        if role=="owner" then
            local intro=definition.style=="careful" and "I need this done without a mess. " or
                definition.style=="direct" and "Here's the scope. " or "I'm getting the property ready for the next crew. "
            return intro..definition.task
        end
        return "The owner is usually by the entrance. "..definition.task
    end
    if topic=="location" then return definition.hint end
    if topic=="progress" then return Contacts.reply(role,"progress",definition,report) end
    if topic=="payment" then return Contacts.reply(role,"pay",definition,report) end
end
