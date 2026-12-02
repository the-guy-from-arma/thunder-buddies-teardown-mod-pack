#version 2
#include "core/world.lua"
#include "careers/construction.lua"
#include "careers/property.lua"
#include "careers/building.lua"
#include "persistence/slots.lua"
#include "maps/regions.lua"
#include "maps/map-setup-state.lua"
#include "maps/voxel-controls.lua"
#include "npc/foreman.lua"
#include "npc/contacts.lua"
#include "construction/site.lua"
#include "construction/fleet.lua"
#include "construction/tool-inventory.lua"
#include "construction/tools.lua"
#include "world/settings.lua"
#include "world/winter.lua"
#include "world/camera-input.lua"
#include "world/survey.lua"
#include "ui/navigation.lua"
#include "ui/career.lua"

local Save,Regions,Property=LivingWorld.Save,LivingWorld.Regions,LivingWorld.Property
local Foreman,Contacts,Equipment=LivingWorld.Foreman,LivingWorld.Contacts,LivingWorld.Site
local Fleet,Winter,Tools=LivingWorld.Fleet,LivingWorld.Winter,LivingWorld.Tools
local Buildings=LivingWorld.Buildings
local VoxelControls=LivingWorld.VoxelControls
local Settings,Survey,UI=LivingWorld.Settings,LivingWorld.Survey,LivingWorld.CareerUI
local store={read=GetString,write=SetString}
local region,entry,localEdition,world,slot,environment
local voxelEdition=false
local menu,surveying=false,false
local elapsed,nextSurvey,nextMeasure,nextSave,nextSync=0,0,0,0,0
local tracked,conversation,conversationUntil
local sites,people,offers={},{},{}
local fleet,installed={},{}
local winter=Winter.new()
local fieldbook,reportedMenu=false,false
local toolPolicy,nextToolScan=nil,0
local lots,buildingDesk,buildingEntry,buildingPrompt
local districtOrigins,districtEntries={},{}
local lotCount=0
local message=""

local function status(site)
    return Property.status(world.state,site.definition.position)
end

local function met(id)
    return Property.met(world.state,id)
end

local function contactId(position,role)
    return position*2-(role=="owner" and 1 or 0)
end

local function getOffer(site)
    local id=site.definition.position
    if not offers[id] then offers[id]=Property.quote(world.state,site.definition) end
    return offers[id]
end

local function report(site)
    local signed=world.state.rates[site.definition.position] or 0
    local legacy=({1200,900,780})[site.definition.position]
    local offer=status(site)==0 and getOffer(site).amount or (signed>0 and signed or legacy or getOffer(site).amount)
    return {removed=site.removed or 0,offer=offer}
end

local function nearbyBuilding()
    if not lots or GetPlayerVehicle(0)~=0 or surveying then return end
    local origin=GetPlayerTransform(0).pos
    if world then
        local best,nearest=5,nil
        for id,order in pairs(world.state.buildings) do
            local lot=lots[id]
            if lot and order.stage<3 and order.desk then
                local distance=Buildings.distance(Buildings.worldDesk(lot,order.desk),origin)
                if distance<=best then best,nearest=distance,lot end
            end
        end
        if nearest then return nearest end
    end
    return Buildings.aim(lots)
end

local function syncBuilding()
    local state=world and world.state
    local lot=buildingDesk and lots[buildingDesk]
    if lot then
        local desk=Buildings.summary(state,lot)
        desk.onsite=GetPlayerVehicle(0)==0 and VecLength(VecSub(GetPlayerTransform(0).pos,buildingEntry))<=6
        shared.buildingDesk=desk
    else shared.buildingDesk=nil end
    if not fieldbook then buildingPrompt=nearbyBuilding() end
    local prompt=buildingPrompt
    shared.buildingPrompt=prompt and Buildings.summary(state,prompt) or nil
    local active,ready=0,0
    local closest,distance
    local origin=GetPlayerTransform(0).pos
    if state then
        for id,order in pairs(state.buildings) do
            if lots[id] then
                if order.stage==1 then active=active+1
                elseif order.stage==2 then
                    ready=ready+1
                    if order.desk then
                        local point=Buildings.worldDesk(lots[id],order.desk)
                        local meters=Buildings.distance(point,origin)
                        if not distance or meters<distance then
                            closest,distance={label=lots[id].label,point=point},meters
                        end
                    end
                end
            end
        end
    end
    shared.buildingOrders={total=lotCount,active=active,ready=ready}
    shared.buildingReturn=closest
end

local function sync(full)
    if full then
        local saves={}
        for index=1,Save.slots do
            local state,reason=Save.inspect(store,index)
            saves[index]={status=reason,name=state and state.name,balance=state and state.balance}
        end
        shared.slots=saves
    end
    shared.message=message
    if environment then shared.settings={sky=environment.sky,fog=environment.fog,minute=environment.minute} end
    if voxelEdition then shared.voxelControls=VoxelControls.status() end
    if localEdition then
        if fieldbook and toolPolicy then shared.tools=Tools.list(toolPolicy) end
        local vehicles={}
        for _,machine in ipairs(fleet) do
            vehicles[#vehicles+1]={id=machine.vehicle,model=machine.model}
        end
        shared.fleet={packs=installed,vehicles=vehicles,limit=Fleet.limit}
        shared.winter=Winter.status(winter)
        if lots then syncBuilding() end
    end
    if not world then return end
    local state=world.state
    local day,time=world:clock()
    shared.career={slot=slot,name=state.name,day=day,time=time,balance=state.balance,
        reputation=state.reputation,completed=state.completed,failed=state.failed}
    shared.foremanOffDuty=not Foreman.onShift(state.minute)

    local visible,interact,jobs={},{},{}
    for id,contact in pairs(people) do
        local npc=contact.npc
        if IsHandleValid(npc.body) then
            interact[#interact+1]={id=id,body=npc.body,met=met(id)}
        end
    end
    for _,definition in ipairs(region.properties or {}) do
        local site=sites[definition.position]
        if site then
            local ownerId=contactId(definition.position,"owner")
            local workerId=contactId(definition.position,"worker")
            for _,id in ipairs({ownerId,workerId}) do
                local contact=people[id]
                if met(id) then
                    local npc=contact and contact.npc
                    local online=npc and IsHandleValid(npc.body)
                    visible[#visible+1]={id=id,name=id==ownerId and definition.owner or definition.worker,
                        role=id==ownerId and "Property owner" or "Site crew", job=definition.position,address=definition.address,
                        status=online and npc.status or "Off site",reply=contact and contact.reply,
                        near=online and Foreman.canTalk(npc) or false,position=online and GetBodyTransform(npc.body).pos or nil}
                end
            end
            if met(ownerId) or met(workerId) then
                local record=report(site)
                jobs[#jobs+1]={id=definition.position,title=definition.title,address=definition.address,
                    task=definition.task,status=status(site),ownerKnown=met(ownerId),owner=met(ownerId) and definition.owner or nil,
                    fee=met(ownerId) and record.offer or nil,removed=record.removed,origin=site.origin,
                    robbed=Property.robbed(state,definition.position),rounds=offers[definition.position] and offers[definition.position].rounds or 0,
                    rental=site.vehicle and IsHandleValid(site.vehicle) or false,tracked=tracked==definition.position}
            end
        end
    end
    shared.contacts,shared.interact,shared.jobs=visible,interact,jobs
    local selected=tracked and sites[tracked]
    shared.tracked=selected and {point=selected.origin,title=selected.definition.address,
        active=status(selected)==1,target=selected.target} or nil
end

local function persist()
    if not world then return false end
    nextSave=elapsed+20
    if Save.write(store,slot,world.state) then world.changed=false; return true end
    message="Save could not be verified. The previous backup is available."
    return false
end

local function openCareer(action,index,name)
    local existing,reason=Save.inspect(store,index)
    if not reason then return end
    if slot==index then
        if persist() then message="Career saved." end
        return
    end
    local state=existing
    if action=="new" then
        if reason~="empty" then return end
        state=Save.new(name)
        if not state then message="Use 1 to 24 characters for your name."; return end
    end
    if not state then return end
    if world then
        for _,site in pairs(sites) do
            if site.vehicle and GetPlayerVehicle(0)==site.vehicle then message="Exit the rental excavator first."; return end
        end
        for _,site in pairs(sites) do Equipment.returnEquipment(site) end
        persist()
    end
    offers={}
    for _,contact in pairs(people) do contact.reply=nil end
    tracked,conversation=nil,nil
    buildingDesk,buildingEntry=nil,nil
    slot,world=index,LivingWorld.newWorld(state)
    message=reason=="empty" and "Career started. Speak to someone in town to find work." or "Career loaded."
    persist()
end

function server.init()
    if IsMultiplayer() or IsThunderBuddiesMapSetup() then return end
    region,entry,localEdition=Regions.resolve(GetString("game.levelid"),GetString("game.levelpath"))
    if not region then return end
    shared.region,shared.entry,shared.localEdition=region.name,entry~=nil,localEdition==true
    shared.hint=region.hint
    shared.hasContacts=region.properties~=nil
    if region.districts then
        shared.districts={}
        for _,district in ipairs(region.districts) do
            local origin=FindLocation("lw_district_origin_"..district.lot,true)
            local arrival=FindLocation("lw_district_entry_"..district.key,true)
            if origin~=0 and arrival~=0 then
                districtOrigins[district.lot]={labels=district.labels,origin=GetLocationTransform(origin)}
                districtEntries[district.key]=GetLocationTransform(arrival)
                shared.districts[#shared.districts+1]={key=district.key,name=district.name}
            end
        end
    end
    voxelEdition=localEdition and region.id=="voxelplaza"
    if not entry then environment=Settings.capture() end
    if localEdition then installed=Fleet.resolve() end
    if localEdition and not entry then
        toolPolicy=Tools.new(region.id=="ironridge")
        if toolPolicy.requiresAdapter then SetBool(Tools.ironridgeManaged,true) end
        Tools.apply(toolPolicy)
    end
    sync(true)
end

function server.fieldbook(open)
    if not localEdition then return end
    fieldbook=open==true
    if fieldbook and toolPolicy then shared.tools=Tools.list(toolPolicy) end
    if voxelEdition then SetBool(VoxelControls.prefix.."block_keys",fieldbook or surveying) end
    for _,player in ipairs(GetAllPlayers()) do
        SetBool("level.oak.modal."..player,fieldbook)
    end
end

function server.survey(enabled)
    if region and not entry and GetPlayerVehicle(0)==0 then
        surveying=enabled==true
        if voxelEdition then SetBool(VoxelControls.prefix.."block_keys",fieldbook or surveying) end
    end
end

function server.openBuilding()
    if not localEdition or surveying or GetPlayerVehicle(0)~=0 then return end
    local lot=nearbyBuilding()
    if not lot then return end
    local id=lot.id
    buildingDesk,buildingEntry=id,GetPlayerTransform(0).pos
    local order=world and world.state.buildings[id]
    if order and order.stage<3 and not order.desk then
        order.desk=Buildings.saveDesk(lot,buildingEntry)
        world.changed=true
        persist()
    end
    message=""
    sync(false)
    ClientCall(0,"client.openBuilding")
end

function server.closeBuilding()
    buildingDesk,buildingEntry=nil,nil
end

function server.meet(id)
    if not world or surveying then return end
    local contact=people[id]
    if not contact or not Foreman.canTalk(contact.npc) or GetPlayerInteractBody(0)~=contact.npc.body then return end
    conversation,conversationUntil=id,elapsed+3
    if Property.meet(world.state,id) then
        local site=contact.site
        message=(contact.role=="owner" and site.definition.owner or site.definition.worker).." added to your fieldbook."
        contact.reply=Contacts.line(contact.role,"hello",site.definition,report(site))
        persist()
        sync(false)
    end
    ClientCall(0,"client.openContact",id)
end

function server.keepTalking(id)
    if conversation==id and people[id] and Foreman.canTalk(people[id].npc) then
        conversationUntil=elapsed+3
    end
end

function server.closeConversation(id)
    if conversation==id then conversation=nil end
end

local function talk(action,id,argument)
    local person=people[id]
    if not person or not met(id) or conversation~=id or not Foreman.canTalk(person.npc) then return end
    local site,role=person.site,person.role
    local definition=site.definition
    if action=="line" then
        person.reply=Contacts.line(role,argument,definition,report(site)) or person.reply
    elseif action=="ask" and type(argument)=="string" and #argument<=125 then
        person.reply=Contacts.reply(role,argument,definition,report(site))
    elseif action=="inspect" and role=="worker" and status(site)==1 then
        Foreman.inspect(person.npc)
        conversation=nil
        person.reply="I’ll check the work zone now."
    elseif action=="accept" and role=="owner" and status(site)==0 then
        local removed=Property.measure(site)
        if removed>.01 then
            person.reply="The requested work is already damaged. I can’t sign a fresh work order for it."
            return
        end
        local offer=getOffer(site)
        world.state.rates[definition.position]=offer.amount
        Property.setStatus(world.state,definition.position,1)
        tracked=definition.position
        person.reply="We have a deal at $"..offer.amount..". I’ll pay after inspection."
        message="Work order signed. Remove the blue section to earn the agreed fee."
        persist()
    elseif action=="counter" and role=="owner" and status(site)==0 then
        local offer=getOffer(site)
        local response=Property.counter(offer,argument)
        local texts={
            agreed="I can do $"..offer.amount..". Shall we sign?",
            counter="I can stretch to $"..offer.amount..". That’s my counteroffer.",
            firm="I can’t go higher. The offer stands at $"..offer.amount..".",
            lower="My current offer is already $"..offer.amount..".",
            invalid="Give me a whole dollar amount.",
        }
        person.reply=texts[response]
    elseif action=="rob" and role=="owner" and Property.rob(world,definition.position) then
        person.reply="I’ll remember this."
        message="Took $85. Contractor reputation fell by 15 points."
        persist()
    end
end

function server.command(action,argument,extra)
    if not region or entry or surveying then return end
    if action=="district-travel" and type(argument)=="string" and districtEntries[argument] then
        if GetPlayerVehicle(0)~=0 then message="Exit the vehicle before travelling."
        else
            SetPlayerTransform(districtEntries[argument],0)
            buildingDesk,buildingEntry,buildingPrompt=nil,nil,nil
            message="Arrived at the district's original starting point."
        end
    elseif action=="suspend-voxel" and voxelEdition and GetBool(VoxelControls.prefix.."active") then
        VoxelControls.request("pause")
        Settings.apply(environment,"sky",environment.sky)
    elseif action=="voxel-control" and voxelEdition then
        if VoxelControls.request(argument) then message="" end
    elseif action=="sky" or action=="fog" or action=="time" or action=="reset" then
        if argument=="winter" and not localEdition then return end
        if Settings.apply(environment,action,argument) then
            if voxelEdition and GetBool(VoxelControls.prefix.."active") then VoxelControls.request("pause") end
            message=argument=="winter" and "Winter storm started. Snow builds on nearby open roads and lots." or "City settings applied."
        end
    elseif action=="clear-snow" and localEdition then
        Winter.clear(winter)
        message="Accumulated snow cleared."
    elseif action=="tool-mode" and toolPolicy and fieldbook then
        if Tools.set(toolPolicy,argument,extra) then shared.tools=Tools.list(toolPolicy) end
        return
    elseif action=="fleet-spawn" and localEdition then
        local machine,result=Fleet.spawn(argument,installed,fleet)
        if machine then fleet[#fleet+1]=machine end
        message=result
    elseif action=="fleet-return" and localEdition then
        for index,machine in ipairs(fleet) do
            if machine.vehicle==argument then
                if Fleet.remove(machine) then
                    table.remove(fleet,index)
                    message="Machine returned."
                else message="Exit the machine before returning it." end
                break
            end
        end
    elseif action=="new" or action=="load" then
        openCareer(action,argument,extra)
    elseif not world then return
    elseif action=="building-accept" or action=="building-claim" then
        local lot=buildingDesk==argument and lots[argument]
        if not lot or GetPlayerVehicle(0)~=0 or VecLength(VecSub(GetPlayerTransform(0).pos,buildingEntry))>6 then return end
        if action=="building-accept" then
            if Buildings.accept(world,lot,extra,buildingEntry) then
                message="Work order signed. Collect at this location or at ground level beneath it."
                persist()
            else message="This offer requires an unsigned building with most of its structure intact." end
        else
            local fee=Buildings.claim(world,argument)
            if fee then
                message="Collected $"..fee.." for "..lot.label.."."
                persist()
            end
        end
    elseif action=="save" then
        if persist() then message="Career saved." end
    elseif action=="wait" and not Foreman.onShift(world.state.minute) then
        local minute=world.state.minute
        local morning=minute-minute%1440+420
        world.state.minute=morning>minute and morning or morning+1440
        message="Career clock advanced to 07:00."
        persist()
    elseif action=="track" or action=="rent" or action=="return" then
        local site=sites[argument]
        if not site or not (met(contactId(argument,"owner")) or met(contactId(argument,"worker"))) then return end
        if action=="track" then
            tracked=tracked~=argument and argument or nil
            message=tracked and "Site marked. Follow the distance marker on foot." or "Site marker cleared."
        elseif action=="return" then
            message=Equipment.returnEquipment(site) and "Rental returned." or "Exit the rental excavator first."
        elseif status(site)==1 and VecLength(VecSub(GetPlayerTransform(0).pos,site.origin))<=35 then
            if world.state.balance<Equipment.rental then message="Insufficient funds for the rental."
            else
                local vehicle,reason=Equipment.deliver(site,0)
                if vehicle then
                    world:recordPayment(-Equipment.rental,"rental")
                    persist()
                    message="Excavator delivered near the worksite."
                else message=reason end
            end
        else message="Rent equipment from within 35 metres of the active worksite." end
    else
        talk(action,argument,extra)
    end
    sync(true)
end

local function surveySites()
    for _,definition in ipairs(region.properties) do
        local key=definition.position
        if not sites[key] then sites[key]=Property.survey(definition) end
    end
end

local function updateBuildingOrders()
    if not lots then return end
    for id,order in pairs(world.state.buildings) do
        local lot=lots[id]
        if lot and order.stage==1 then
            lot.progress=Buildings.progress(lot)
            if Buildings.inspect(order,lot.progress) then
                world.changed=true
                message=lot.label.." is cleared. Return to the property to collect payment."
                persist()
            end
        end
    end
end

local function updateSites()
    local onShift=Foreman.onShift(world.state.minute)
    for key,site in pairs(sites) do
        for _,role in ipairs({"owner","worker"}) do
            local id=contactId(key,role)
            local person=people[id]
            if person and (not IsHandleValid(person.npc.body) or (role=="worker" and not onShift)) then
                Foreman.remove(person.npc)
                person=nil
                people[id]=nil
            end
            if not person and (role=="owner" or onShift) then
                local spawn=role=="owner" and Contacts.spawn or Foreman.spawn
                local npc=spawn(site)
                if npc then people[id]={npc=npc,role=role,site=site} end
            end
        end
        site.removed=Property.measure(site)
        if Property.settle(world,site.definition,site.removed) then
            message="Inspection approved. The agreed fee has been paid."
            persist()
        end
    end
end

function server.tick(dt)
    if not region or entry then return end
    if surveying then DisablePlayerInput(0) end
    elapsed=elapsed+dt
    if toolPolicy and elapsed>=nextToolScan then
        nextToolScan=elapsed+.2
        Tools.apply(toolPolicy)
    end
    if localEdition and region.properties and elapsed>=nextSurvey then
        nextSurvey=elapsed+5
        surveySites()
    end
    if localEdition then
        -- A retained global game mode can turn off the native Spawn browser.
        if not GetBool("level.spawn") then SetBool("level.spawn",true,true) end
        if not lots then
            lots=Buildings.index(region.buildingLabels,districtOrigins)
            for _ in pairs(lots) do lotCount=lotCount+1 end
        end
        for index=#fleet,1,-1 do
            local machine=fleet[index]
            if IsHandleValid(machine.vehicle) then Fleet.drive(machine,fieldbook or surveying)
            else Fleet.remove(machine); table.remove(fleet,index) end
        end
        local originalWeather=voxelEdition and GetBool(VoxelControls.prefix.."active")
        Winter.step(winter,environment.sky=="winter" and not originalWeather,elapsed,dt)
    end
    if not world then
        if localEdition and elapsed>=nextSync then nextSync=elapsed+.25; sync(false) end
        return
    end
    world:advance(dt)
    if conversation and elapsed>=conversationUntil then conversation=nil end
    for id,person in pairs(people) do
        if id~=conversation and person.role=="worker" and IsHandleValid(person.npc.body) then Foreman.tick(person.npc,dt) end
    end
    if elapsed>=nextMeasure then
        nextMeasure=elapsed+.5
        updateSites()
        updateBuildingOrders()
    end
    if elapsed>=nextSave and world.changed then persist() end
    if elapsed>=nextSync then nextSync=elapsed+.25; sync(false) end
end

function server.destroy()
    if world and world.changed then persist() end
    if fieldbook then server.fieldbook(false) end
    if toolPolicy then
        Tools.restore(toolPolicy)
        if toolPolicy.requiresAdapter then ClearKey(Tools.ironridgeManaged) end
    end
end

local function close()
    if type(menu)=="number" then ServerCall("server.closeConversation",menu)
    elseif menu=="building" then ServerCall("server.closeBuilding") end
    menu=false
    UI.close()
end

function client.openContact(id)
    UI.openContact()
    menu=id
end

function client.openBuilding()
    menu="building"
end

local nextKeep=0
function client.tick(dt)
    if not shared.region then return end
    if shared.localEdition and not GetBool("level.thunderbuddies.livingworld.fieldbook") then
        SetBool("level.thunderbuddies.livingworld.fieldbook",true)
    end
    if Survey.active then Survey.tick(dt); return end
    if not shared.entry and Survey.togglePressed() then
        if Survey.toggle() then
            close()
            reportedMenu=false
            ServerCall("server.fieldbook",false)
        end
        return
    end
    if InputPressed("f10") then
        if shared.voxelControls and shared.voxelControls.active then ServerCall("server.command","suspend-voxel") end
        if menu then close() end
    elseif PauseMenuButton("Fieldbook","bottom_bar") then
        close()
        menu=true
        SetPaused(false)
    elseif UI.togglePressed(shared,menu~=false) then
        if menu==true then close() else close(); menu=true end
    elseif menu and (InputPressed("esc") or (Survey.usingPad() and LivingWorld.FieldbookNavigation.backPressed())) then
        if not UI.cancel(type(menu)=="number") then close() end
    elseif not menu and InputPressed("interact") then
        local body=GetPlayerInteractBody()
        local contactId
        for _,contact in ipairs(shared.interact or {}) do
            if body==contact.body then contactId=contact.id; break end
        end
        if contactId then ServerCall("server.meet",contactId)
        elseif body==0 and shared.buildingOrders and shared.buildingOrders.total>0 then
            ServerCall("server.openBuilding")
        end
    end
    local open=menu~=false
    if shared.localEdition and open~=reportedMenu then
        reportedMenu=open
        ServerCall("server.fieldbook",open)
    end
    if type(menu)=="number" and GetTime()>=nextKeep then
        nextKeep=GetTime()+1
        ServerCall("server.keepTalking",menu)
    end
    if not menu and shared.tracked and shared.tracked.active then
        for _,shape in ipairs(shared.tracked.target or {}) do
            if IsHandleValid(shape) and IsShapeVisible(shape,45) then DrawShapeOutline(shape,.32,.75,1,.8) end
        end
    end
end

function client.draw()
    if not shared.region then return end
    if Survey.active then UI.survey()
    elseif type(menu)=="number" then
        if UI.conversation(shared,menu) then close() end
    elseif menu=="building" then
        local action=UI.building(shared)
        if action=="close" then close()
        elseif action=="career" then close(); UI.showCareers(); menu=true end
    elseif menu then
        local action=UI.panel(shared,Equipment.rental)
        if action=="close" then close()
        elseif action=="survey" and Survey.toggle() then close() end
    else
        if shared.career or (shared.localEdition and not shared.entry) then UI.hud(shared) end
        if shared.buildingPrompt and GetPlayerInteractBody()==0 then UI.buildingPrompt(shared.buildingPrompt) end
        if shared.buildingReturn then UI.buildingReturn(shared.buildingReturn) end
    end
end
