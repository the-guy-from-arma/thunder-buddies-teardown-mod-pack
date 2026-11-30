local UI={}
LivingWorld.CareerUI=UI
local Navigation=LivingWorld.FieldbookNavigation

local page,slot,operator="Work log",1,""
local selectedJob,selectedContact
local fleetGroup,selectedMachine="Excavators",1
local settingsPage,voxelGroup,clockInput="City conditions",1,""
local toolPage=1
local mode,entryText,confirm="choices","",false
local editor,edited
local pad,navOffset,sidebar=false,0,false
local c={
    backdrop={.036,.052,.064}, panel={.067,.093,.110}, surface={.104,.135,.152},
    line={.202,.26,.280}, light={.95,.96,.97}, muted={.72,.77,.79},
    gold={1,.68,.24}, blue={.43,.77,.97}, green={.42,.84,.67}, red={1,.52,.49},
    ivory={.965,.939,.875}, paper={.919,.889,.815}, ink={.082,.110,.126},
    gray={.31,.36,.39}, seam={.76,.72,.63}, rust={.60,.26,.06}, greenInk={.18,.39,.31},
}

local function card(x,y,w,h,color,r,alpha)
    UiPush()
    UiTranslate(x,y)
    UiColor(color[1],color[2],color[3],alpha or 1)
    UiRoundedRect(w,h,r or 0)
    UiPop()
end

local function line(x,y,w,h,r,color)
    UiPush()
    UiTranslate(x,y)
    UiColor(color[1],color[2],color[3])
    UiRoundedRectOutline(w,h,r or 0,1)
    UiPop()
end

local function text(x,y,value,size,color,bold,wrap)
    UiPush()
    UiTranslate(x,y)
    UiColor(color[1],color[2],color[3])
    UiFont(bold and "bold.ttf" or "regular.ttf",size)
    if wrap then UiWordWrap(wrap) end
    UiText(tostring(value))
    UiPop()
end

local function beginScreen(name)
    UiMakeInteractive()
    UiPush()
    UiAlign("left top")
    UiWindow(UiWidth(),UiHeight())
    pad,navOffset,sidebar=LivingWorld.Survey.usingPad(),0,name=="fieldbook"
    if pad then
        UiSetCursorState(UI_CURSOR_HIDE_AND_LOCK)
        Navigation.begin(name)
    else
        Navigation.reset()
    end
end

local function control(x,y,w,h)
    if not pad then return false,UiBlankButton(w,h) end
    return Navigation.control(x+navOffset,y,w,h,sidebar)
end

local function button(x,y,w,h,value,kind,left)
    UiPush()
    UiTranslate(x,y)
    local focused,hit=control(x,y,w,h)
    local hover=focused or (not pad and UiIsMouseInRect(w,h))
    local bg=kind=="accent" and (hover and {1,.77,.42} or c.gold) or (hover and {.15,.20,.22} or c.surface)
    card(0,0,w,h,bg,3)
    if kind=="accent" then card(0,0,4,h,c.rust,1)
    else line(0,0,w,h,3,(focused or kind=="selected" or hover) and c.gold or c.line) end
    if focused then line(0,0,w,h,3,kind=="accent" and c.blue or c.gold) end
    UiAlign(left and "left middle" or "center middle")
    text(left and 14 or w/2,h/2,value,16,kind=="accent" and c.backdrop or (kind=="danger" and c.red or c.light),true)
    UiPop()
    return hit
end

local function field(x,y,w,h,value,limit,label,layout)
    if edited and edited.label==label then
        value=edited.value
        edited=nil
    end
    if pad then
        if button(x,y,w,h,value~="" and value or "Enter "..label:lower(),nil,true) then
            editor={value=value,limit=limit,label=label,layout=layout}
        end
        return value
    end
    card(x,y,w,h,c.backdrop,6)
    line(x,y,w,h,6,c.line)
    UiPush()
    UiTranslate(x+11,y+8)
    UiColor(c.light[1],c.light[2],c.light[3])
    UiFont("regular.ttf",18)
    local result=UiTextInput(value,w-22,h-12) or value
    UiPop()
    return result:sub(1,limit)
end

local function tab(x,y,w,h,label,active)
    UiPush()
    UiTranslate(x,y)
    local focused,clicked=control(x,y,w,h)
    local hover=focused or (not pad and UiIsMouseInRect(w,h))
    if hover or active then card(0,0,w,h,active and c.gold or c.surface,3) end
    if focused then line(0,0,w,h,3,active and c.blue or c.gold) end
    UiAlign("center middle")
    text(w/2,h/2,label,15,active and c.ink or c.light,true)
    UiAlign("left top")
    UiPop()
    return clicked
end

local function nav(x,y,w,h,label,active)
    UiPush()
    UiTranslate(x,y)
    local focused,clicked=control(x,y,w,h)
    if active or focused or (not pad and UiIsMouseInRect(w,h)) then card(0,0,w,h,c.surface,3) end
    if active or focused then card(0,0,4,h,c.gold,1) end
    if focused then line(0,0,w,h,3,c.blue) end
    UiAlign("left middle")
    text(16,h/2,label,17,active and c.gold or c.muted,true)
    UiAlign("left top")
    UiPop()
    return clicked
end

local keyboardRows={"1234567890","qwertyuiop","asdfghjkl","zxcvbnm", ".,?!'-"}

local function keyboard()
    local state=editor
    beginScreen("keyboard")
    card(0,0,UiWidth(),UiHeight(),c.backdrop,0,.74)
    UiTranslate(UiCenter(),UiMiddle())
    UiScale(math.min(1.12,UiWidth()/738,UiHeight()/495))
    UiTranslate(-332,-212)
    card(0,0,664,424,c.panel,6)
    card(0,0,664,3,c.gold)
    text(22,15,state.label,24,c.light,true)
    text(22,51,"D-pad move   ·   A select   ·   B cancel",14,c.muted)
    card(22,82,620,62,c.backdrop,4)
    text(34,93,state.value~="" and state.value or "Enter text",18,c.light,false,593)
    local rows=state.layout=="clock" and {"1234567890:"}
        or state.layout=="amount" and {"1234567890"} or keyboardRows
    for row,keys in ipairs(rows) do
        for col=1,#keys do
            local letter=keys:sub(col,col)
            if state.upper then letter=letter:upper() end
            if button(22+(col-1)*52,154+(row-1)*39,48,36,letter) and #state.value<state.limit then
                state.value=state.value..letter
            end
        end
    end
    local y=368
    if not state.layout then
        if button(22,y,84,37,state.upper and "Lowercase" or "Uppercase") then state.upper=not state.upper end
        if button(112,y,119,37,"Space") and #state.value<state.limit then state.value=state.value.." " end
    end
    if button(237,y,104,37,"Backspace") then state.value=state.value:gsub("[^\128-\191][\128-\191]*$","") end
    if button(347,y,78,37,"Clear") then state.value="" end
    if button(431,y,95,37,"Cancel") then editor=nil end
    if button(532,y,110,37,"Done","accent") then edited=state; editor=nil end
    UiPop()
end

function UI.close()
    editor,edited=nil,nil
    Navigation.reset()
end

function UI.togglePressed(view,open)
    if InputPressed("f6") then return true end
    if not view.localEdition or view.entry or not LivingWorld.Survey.usingPad() then return false end
    -- R3 is Scoreboard in gameplay and Extra 0 in the menu profile.
    if InputDown("grab") or (open and InputDown("rmb")) then return false end
    return InputPressed("scoreboard") or (open and InputPressed("extra0"))
end

function UI.cancel(conversation)
    if editor then editor=nil; return true end
    if conversation and mode~="choices" then mode,entryText="choices",""; return true end
    return false
end

local function logo(x,y,size)
    local path="MOD/gfx/thunder-buddies.png"
    local w,h=UiGetImageSize(path)
    if w<=0 or h<=0 then return end
    UiPush()
    UiTranslate(x,y)
    UiScale(size/math.max(w,h))
    UiColor(1,1,1)
    UiImage(path)
    UiPop()
end

local function money(value)
    return "$"..tostring(value):reverse():gsub("(%d%d%d)","%1,"):gsub(",$",""):reverse()
end

local function find(rows,id)
    for _,row in ipairs(rows or {}) do
        if row.id==id then return row end
    end
end

local function pageOf(rows,selected)
    for index,row in ipairs(rows) do
        if row.id==selected then return math.floor((index-1)/5)*5+1 end
    end
    return 1
end

local function listFooter(rows,first,y)
    if #rows<=5 then return end
    local previous=first>1 and button(32,y,98,32,"Previous")
    local nextPage=first+5<=#rows and button(244,y,98,32,"Next")
    text(142,y+9,math.ceil(first/5).." / "..math.ceil(#rows/5),14,c.muted)
    if previous then return rows[first-5].id end
    if nextPage then return rows[first+5].id end
end

local function dispatch(action,id,extra)
    ServerCall("server.command",action,id,extra)
end

local function title(main,sub)
    text(32,148,main,37,c.light,true)
    text(33,196,sub,17,c.muted,false,910)
end

local function meter(x,y,w,value,label,tint)
    text(x,y,label,15,c.light,true)
    text(x+w-41,y,math.floor(value*100+.5).."%",15,tint,true)
    card(x,y+27,w,6,c.line,3)
    if value>0 then card(x,y+27,w*math.min(value,1),6,tint,3) end
end

local photos={
    {"rotating-claw","George Socka · CC BY 2.0",.47},
    {"logging-claw","Wikideas1 · CC0",.60},
    {"high-reach","Alexandre Prevot · CC BY-SA 4.0",.46},
    {"standard-bucket","Kahvilokki · CC0",.57},
    {"demolition-bucket","Grendelkhan · CC BY-SA 4.0",.63},
    {"mini-claw","Cjp24 · CC BY-SA 4.0",.62},
    {"compact-dozer","Spielvogel · CC BY-SA 3.0",.62},
    {"armored-dozer","Jose Ferrufino · U.S. Army",.47},
    {"municipal-plow","Madelyn S. Yepez · U.S. Space Force",.73},
    {"pickup-plow","Sadenäyttely · CC BY-SA 4.0",.57},
    {"komatsu-d155a","Alf van Beem · CC0",.48},
}

local function photo(index,x,y,w,h,tint)
    local reference=photos[index]
    local image="MOD/gfx/fleet/"..reference[1]..".jpg"
    local pw,ph=UiGetImageSize(image)
    if pw<=0 or ph<=0 then return end
    local scale=math.max(w/pw,h/ph)
    UiPush()
    UiTranslate(x,y)
    UiAlign("left top")
    UiWindow(w,h,true)
    UiTranslate((w-pw*scale)/2,(h-ph*scale)*reference[3])
    UiScale(scale)
    UiColor(tint or 1,tint or 1,tint or 1)
    UiImage(image)
    UiPop()
end

local function workLog(view,rental)
    title("Work log",view.localEdition and "Take work, clear your site, and collect from the property." or "Open a Thunder Buddies city from Local files in Mod Manager.")
    if not view.career then
        photo(5,32,244,918,308,.86)
        card(32,356,918,196,c.backdrop,0,.88)
        card(32,356,5,196,c.gold)
        text(56,376,"Start your shift",39,c.light,true)
        text(58,433,"Open a career to price your first job and call in a machine.",18,c.muted,false,650)
        if button(57,482,211,46,"Choose a career","accent") then page="Careers" end
        return
    end
    if view.buildingOrders then
        local orders=view.buildingOrders
        card(32,567,918,58,c.panel,7)
        local propertyCount=orders.total==1 and "1 property" or orders.total.." properties"
        text(48,578,"Walk-up demolition  /  "..propertyCount,16,c.gold,true)
        text(49,602,"Walk up to a property and use Interact to view work orders.",14,c.muted)
        text(657,587,orders.active.." active   /   "..orders.ready.." ready to collect",15,c.light,true)
    end
    local jobs=view.jobs or {}
    if #jobs==0 then
        photo(5,32,247,546,276,.82)
        card(32,358,546,165,c.backdrop,0,.93)
        card(32,358,5,165,c.gold)
        text(55,379,view.hasContacts and "Find your first lead" or "Find a property",28,c.light,true)
        text(55,420,view.hint or "Walk the city and speak to people you come across.",17,c.muted,false,500)
        text(55,477,view.hasContacts and "Approach someone and use Interact." or "Use the key shown on the property prompt.",16,c.gold,true)
        card(596,247,354,276,c.panel,3)
        card(596,247,354,3,c.gold)
        text(621,273,"Company ledger",23,c.light,true)
        text(621,321,view.career.completed..(view.career.completed==1 and " job paid" or " jobs paid"),17,c.green,true)
        text(621,353,view.career.failed..(view.career.failed==1 and " job failed" or " jobs failed"),17,c.muted)
        return
    end
    local selected=find(jobs,selectedJob) or jobs[1]
    selectedJob=selected.id
    local first=pageOf(jobs,selectedJob)
    for index=first,math.min(first+4,#jobs) do
        local row=jobs[index]
        local y=244+(index-first)*55
        if button(32,y,312,48,row.title,row.id==selectedJob and "selected" or nil,true) then selectedJob=row.id end
    end
    selectedJob=listFooter(jobs,first,520) or selectedJob
    selected=find(jobs,selectedJob)
    card(363,244,587,300,c.panel,10)
    text(386,260,selected.address,15,c.gold,true)
    text(386,287,selected.title,28,c.light,true)
    text(386,331,selected.task,17,c.muted,false,540)
    local stage=selected.status==2 and "Paid" or selected.status==1 and "In progress" or (selected.ownerKnown and "Speak to "..selected.owner or "Find the property owner")
    text(386,385,stage,16,selected.status==2 and c.green or c.gold,true)
    if selected.fee then
        text(767,384,(selected.status==0 and "Offer  " or "Fee  ")..money(selected.fee),16,c.light,true)
    end
    if selected.status>0 then
        meter(387,418,248,selected.removed,"Scope removed",c.blue)
        text(665,418,"Inspection threshold  70%",15,c.muted,true)
    end
    if button(386,484,255,42,selected.tracked and "Clear site marker" or "Track on foot","accent") then dispatch("track",selected.id) end
    if selected.rental then
        if button(657,484,264,42,"Return excavator") then dispatch("return",selected.id) end
    elseif selected.status==1 and button(657,484,264,42,"Rent excavator  "..money(rental)) then dispatch("rent",selected.id) end
end

local function directory(view)
    title("People you’ve met","Find residents in person. Your contacts are filed by city.")
    local rows=view.contacts or {}
    if #rows==0 then
        card(32,244,918,145,c.panel,10)
        text(55,269,"Your address book is empty",26,c.light,true)
        text(55,320,"Press Interact while facing someone to introduce yourself.",17,c.muted)
        return
    end
    local selected=find(rows,selectedContact) or rows[1]
    selectedContact=selected.id
    local first=pageOf(rows,selectedContact)
    for index=first,math.min(first+4,#rows) do
        local row=rows[index]
        local y=244+(index-first)*50
        if button(32,y,310,42,row.name,row.id==selectedContact and "selected" or nil,true) then selectedContact=row.id end
    end
    selectedContact=listFooter(rows,first,510) or selectedContact
    selected=find(rows,selectedContact)
    card(360,244,590,298,c.panel,10)
    text(386,265,selected.name,30,c.light,true)
    text(387,307,selected.role.."   /   "..selected.address,16,c.gold,true)
    text(387,349,selected.status,17,c.muted)
    text(387,391,selected.reply or "Speak in person to ask about this site.",17,c.light,false,526)
    if button(386,482,240,42,"Open work lead","accent") then page,selectedJob="Work log",selected.job end
    if view.foremanOffDuty and button(640,482,285,42,"Wait until 07:00") then dispatch("wait") end
end

local function saves(view)
    title("Careers","Continue your company or start a separate career.")
    for i,row in ipairs(view.slots or {}) do
        local name=row.name or (row.status=="corrupt" and "Unreadable" or "Empty")
        if button(32,244+(i-1)*65,315,51,"Slot "..i.."   "..name,slot==i and "selected" or nil,true) then slot,operator=i,"" end
    end
    card(365,243,585,237,c.panel,10)
    local row=view.slots and view.slots[slot]
    if not row then return end
    if row.name then
        text(390,267,row.name,28,c.light,true)
        text(391,322,money(row.balance).." company balance",17,c.muted)
        if button(390,393,524,44,"Load career","accent") then dispatch("load",slot); page="Work log" end
    elseif row.status=="corrupt" then text(390,271,"Choose a different slot.",22,c.gold,true)
    else
        text(390,267,"Create an operator",26,c.light,true)
        text(391,311,"Name",15,c.muted)
        operator=field(390,341,524,41,operator,24,"Operator name")
        if button(390,397,524,44,"Start career","accent") then dispatch("new",slot,operator); page="Work log" end
    end
end

local function fleetPage(view)
    text(32,102,"Equipment dispatch",39,c.light,true)
    if not view.fleet then
        text(32,164,"Open a Thunder Buddies city to access the fleet.",18,c.muted)
        return
    end
    local models=LivingWorld.Fleet.models
    local assigned=view.fleet.vehicles
    for index,group in ipairs({"Excavators","Bulldozers","Plows"}) do
        if tab(32+(index-1)*108,167,102,36,group,group==fleetGroup) then
            fleetGroup=group
            for i,model in ipairs(models) do
                if model.group==group then selectedMachine=i; break end
            end
        end
    end
    text(788,124,#assigned.." / "..view.fleet.limit.." deployed",16,c.muted,true)
    local row=0
    for i,model in ipairs(models) do
        if model.group==fleetGroup then
            local y=220+row*55
            UiPush()
            UiTranslate(32,y)
            local active=i==selectedMachine
            local focused,clicked=control(32,y,318,49)
            if active or focused or (not pad and UiIsMouseInRect(318,49)) then card(0,0,318,49,c.surface,3) end
            if active then card(0,5,3,39,c.gold,1) end
            if focused then line(0,0,318,49,3,c.gold) end
            photo(i,9,4,66,41,active and 1 or .84)
            text(86,3,model.name,18,active and c.gold or c.light,true)
            text(86,27,model.detail,13,c.muted,false,225)
            card(8,49,304,1,c.line)
            if clicked then selectedMachine=i end
            UiPop()
            row=row+1
        end
    end
    local model=models[selectedMachine]
    card(370,167,580,381,c.panel,8)
    photo(selectedMachine,370,167,580,258)
    card(370,394,580,31,c.backdrop,0,.80)
    text(385,404,"Reference photo  ·  "..photos[selectedMachine][2],12,c.light)
    text(386,437,model.name,28,c.light,true)
    text(388,475,model.detail,16,c.muted)
    local keys=model.pack=="excavator" and "LMB / RMB arm · F / H cab · R / Y bucket"
        or model.pack=="plow" and "LMB raise · RMB lower · Z / X angle" or "LMB raise blade · RMB lower blade"
    if model.pack=="komatsu" then keys="LMB / RMB blade · controller Vehicle raise / lower" end
    if model.pack=="excavator" and (model.name:find("350%-[BC]") or selectedMachine==6) then
        keys=keys.." · Z / X claw"
    end
    text(388,510,keys,13,c.gold)
    if view.fleet.packs[model.pack] then
        if button(713,451,219,44,"Dispatch "..model.name,"accent") then dispatch("fleet-spawn",selectedMachine) end
    else
        text(713,446,model.missing or "Install the "..model.group.." pack.",16,c.red,false,208)
    end
    card(32,567,918,1,c.line)
    text(32,577,"Deployed equipment",15,c.muted,true)
    if #assigned==0 then text(33,603,"Request a machine from a clear road or lot.",15,c.light)
    else
        for i,machine in ipairs(assigned) do
            if button(32+(i-1)*229,602,219,29,"Return "..models[machine.model].name) then
                dispatch("fleet-return",machine.id)
            end
        end
    end
end

local function originalControls(view)
    local groups=LivingWorld.VoxelControls.groups
    local state=view.voxelControls
    for i,group in ipairs(groups) do
        if tab(32+(i-1)*154,206,148,36,group.name,i==voxelGroup) then voxelGroup=i end
    end
    local group=groups[voxelGroup]
    text(33,256,group.name,26,c.light,true)
    if state.tornado then text(807,269,"Tornado active",14,c.red,true) end
    text(34,294,group.description,15,c.muted,false,884)
    for i,control in ipairs(group) do
        local id,label=control[1],control[2]
        if id=="keys" then label=label..(state.keys and "  ·  On" or "  ·  Off") end
        local x=32+(i-1)%4*231
        local y=330+math.floor((i-1)/4)*46
        if button(x,y,221,38,label,id=="tornado_start" and "accent" or nil,true) then dispatch("voxel-control",id) end
    end
    if state.result~="" then
        card(32,610,918,29,c.panel,4)
        text(44,617,state.result,14,c.gold,false,893)
    end
end

local function conditions(view)
    local current=view.settings
    local Settings=LivingWorld.Settings
    local skies=Settings.skies
    text(32,212,"Sky & weather",21,c.light,true)
    for i,item in ipairs(skies) do
        if item[1]~="winter" or view.winter then
            local x=32+(i-1)%3*201
            local y=245+math.floor((i-1)/3)*40
            if tab(x,y,192,34,item[2],current.sky==item[1]) then dispatch("sky",item[1]) end
        end
    end
    card(32,373,594,1,c.line)
    text(32,383,"Time of day",21,c.light,true)
    text(492,390,Settings.clockLabel(current.minute),15,c.gold,true)
    for i,item in ipairs(Settings.times) do
        if tab(32+(i-1)*85,418,81,34,item[2],current.minute==item[1]) then
            dispatch("time",item[1])
            clockInput=""
        end
    end
    text(34,474,"Custom time (HH:MM)",15,c.muted)
    clockInput=field(206,462,113,38,clockInput,5,"Time","clock")
    local minute=Settings.clock(clockInput)
    if button(330,462,126,38,"Set time",minute and "accent" or nil) and minute then dispatch("time",minute) end

    card(32,519,594,1,c.line)
    text(32,530,"Atmospheric fog",21,c.light,true)
    for i,item in ipairs(Settings.fogs) do
        if tab(32+(i-1)*99,564,94,33,item[2],current.fog==item[1]) then dispatch("fog",item[1]) end
    end
    if button(32,606,165,32,"Reset to map") then dispatch("reset"); clockInput="" end
    if GetBool("level.thunderbuddies.weather.menu_ready") and button(207,606,163,32,"Weather events") then
        if view.voxelControls and view.voxelControls.active then dispatch("suspend-voxel") end
        SetBool("level.thunderbuddies.weather.open_menu",true)
        return "close"
    end
    if GetBool("level.thunderbuddies.fireoverhaul.menu_ready") and button(380,606,165,32,"Fire Overhaul") then
        SetBool("level.thunderbuddies.fireoverhaul.open_menu",true)
        return "close"
    end

    if view.winter then
        local snow=view.winter
        local active=current.sky=="winter" and not (view.voxelControls and view.voxelControls.active)
        photo(9,650,215,300,151)
        card(650,342,300,24,c.backdrop,0,.78)
        text(661,347,"Madelyn S. Yepez / U.S. Space Force",11,c.light)
        text(650,379,"Winter operations",24,c.light,true)
        text(651,417,active and "Storm active" or "Storm off",15,active and c.blue or c.muted,true)
        text(651,447,snow.depth.." cm  /  Peak depth",16,c.light)
        text(651,473,snow.area.." m²  /  Ground covered",16,c.light)
        text(651,499,snow.cleared.." m²  /  Cleared by plow",16,c.light)
        if button(650,535,300,38,"Clear accumulated snow") then dispatch("clear-snow") end
    end
    if GetBool("level.thunderbuddies.weather.fire_menu_ready") then
        if button(650,589,300,40,"Open wildfire settings") then
            if view.voxelControls and view.voxelControls.active then dispatch("suspend-voxel") end
            SetBool("level.thunderbuddies.weather.open_fire_menu",true)
            return "close"
        end
    end
end

local function settings(view)
    text(32,102,"City settings",39,c.light,true)
    if not view.settings then return end
    if settingsPage=="Original map controls" and not view.voxelControls then settingsPage="City conditions" end
    if settingsPage=="District travel" and not view.districts then settingsPage="City conditions" end
    if tab(32,160,170,34,"City conditions",settingsPage=="City conditions") then settingsPage="City conditions" end
    if view.districts and tab(212,160,170,34,"District travel",settingsPage=="District travel") then
        settingsPage="District travel"
    end
    if view.voxelControls and tab(212,160,201,34,"Original map controls",settingsPage=="Original map controls") then
        settingsPage="Original map controls"
    end
    if view.voxelControls and tab(424,160,181,34,"Tornado controls",false) then
        settingsPage,voxelGroup="Original map controls",4
    end
    if GetBool("level.thunderbuddies.weather.menu_ready") then text(648,169,"Weather events also open with F10",14,c.muted) end
    card(32,198,918,1,c.line)
    if settingsPage=="District travel" then
        text(32,212,"Travel to an original starting point",21,c.light,true)
        for index,district in ipairs(view.districts) do
            if button(32,254+(index-1)*52,258,42,district.name) then dispatch("district-travel",district.key) end
        end
    elseif settingsPage=="Original map controls" then originalControls(view)
    else return conditions(view) end
end

local toolModes={{"default","Default"},{"on","On"},{"off","Off"}}

local function toolsPage(view)
    text(32,106,"Tools & weapons",37,c.light,true)
    text(32,154,"Choose what you can carry and use on this worksite.",17,c.muted)
    local tools=view.tools
    if not tools then return end
    if tools.updateRequired then
        text(32,202,"Update the Ironridge map adapter to manage tools here.",18,c.gold,true)
        return
    end
    local note=tools.sledgeOnly and "Ironridge defaults to the sledgehammer. Overrides last for this run."
        or "Default follows the map's loadout. Overrides last for this run."
    text(32,182,note,15,c.muted)
    local rows=tools.rows
    if #rows==0 then
        text(32,219,"No tools are registered yet.",17,c.muted)
        return
    end
    local perPage=7
    local pages=math.ceil(#rows/perPage)
    toolPage=math.min(toolPage,pages)
    local first=(toolPage-1)*perPage+1
    for index=first,math.min(first+perPage-1,#rows) do
        local row=rows[index]
        local y=209+(index-first)*54
        card(32,y,918,48,c.panel,3)
        card(32,y,3,48,row.enabled and c.green or c.line,1)
        text(49,y+13,row.name,16,c.light,true,380)
        text(454,y+15,row.enabled and "Enabled" or "Disabled",14,row.enabled and c.green or c.muted,true)
        for option,mode in ipairs(toolModes) do
            if button(586+(option-1)*120,y+6,110,36,mode[2],row.mode==mode[1] and "accent" or nil) then
                dispatch("tool-mode",row.id,mode[1])
            end
        end
    end
    if pages>1 then
        if button(586,598,110,34,"Previous") and toolPage>1 then toolPage=toolPage-1 end
        if button(826,598,110,34,"Next") and toolPage<pages then toolPage=toolPage+1 end
        text(735,607,toolPage.." / "..pages,14,c.muted,true)
    end
end

function UI.panel(view)
    if editor then keyboard(); return end
    beginScreen("fieldbook")
    card(0,0,UiWidth(),UiHeight(),c.backdrop,0,.53)
    UiTranslate(UiCenter(),UiMiddle())
    UiScale(math.min(1.12,UiWidth()/1235,UiHeight()/744))
    UiTranslate(-599,-350)
    card(0,0,1198,700,c.backdrop,6)
    card(0,0,202,700,c.panel,6)
    card(0,0,1198,4,c.gold)
    card(190,0,12,700,c.panel)
    card(201,24,1,649,c.line)
    logo(24,10,113)
    text(29,118,"THUNDER BUDDIES",13,c.gold,true)
    text(29,138,"STUDIOS",13,c.muted,true)
    card(26,161,147,1,c.line)
    local pages={"Work log","People","Fleet","Careers","City settings"}
    if view.localEdition and not view.entry then pages[#pages+1]="Tools & weapons"
    elseif page=="Tools & weapons" then page="Work log" end
    for i,name in ipairs(pages) do
        if nav(16,180+(i-1)*42,170,38,name,page==name) then page=name end
    end
    text(29,444,"FIELD CONTROLS",12,c.muted,true)
    local survey=not view.entry and nav(16,465,170,41,"Survey camera",false)
    text(29,508,LivingWorld.Survey.usingPad() and "LT + R3 / Y" or "F8",13,c.muted)
    if view.career then
        text(29,541,money(view.career.balance),24,c.light,true)
        text(29,577,"Reputation "..view.career.reputation.." / 100",14,c.muted)
        if button(22,621,157,37,"Save career") then dispatch("save") end
    end

    UiTranslate(212,0)
    navOffset,sidebar=212,false
    photo(5,0,4,986,80,.57)
    card(0,4,986,80,c.backdrop,0,.79)
    text(32,17,"CONTRACTOR FIELDBOOK",14,c.gold,true)
    if pad then text(586,39,"D-pad move   ·   A select   ·   B back",14,c.muted) end
    local context=view.region
    if view.career then context=context.."   /   Day "..view.career.day.."   "..view.career.time end
    text(32,41,context,25,c.light,true)
    local close=button(842,27,108,36,pad and "B  Close" or "Close")
    card(32,84,918,1,c.line)
    local action
    if page=="People" then directory(view)
    elseif page=="Fleet" then fleetPage(view)
    elseif page=="Careers" then saves(view)
    elseif page=="City settings" then action=settings(view)
    elseif page=="Tools & weapons" then toolsPage(view)
    else workLog(view,LivingWorld.Site.rental) end
    card(32,653,918,1,c.line)
    if view.message and view.message~="" then text(32,668,view.message,14,c.muted,false,854) end
    UiPop()
    return close and "close" or survey and "survey" or action
end

function UI.openContact()
    mode,entryText,confirm="choices","",false
end

function UI.showCareers()
    page="Careers"
end

function UI.buildingPrompt(site)
    local action=site.stage==2 and "Collect payment" or (site.stage==3 and "View paid contract" or "Open property contract")
    local accent=site.stage>=2 and c.green or c.gold
    UiPush()
    UiAlign("left top")
    UiTranslate(UiCenter(),math.min(UiHeight()*.69,UiHeight()-112))
    UiScale(math.min(1.10,UiWidth()/530,UiHeight()/520))
    UiTranslate(-158,0)
    card(0,0,316,64,c.backdrop,3,.97)
    card(0,0,316,3,accent)
    local icon=GetString("game.input.interact.icon")
    local key=GetString("game.input.interact"):upper()
    if icon~="" then
        UiPush()
        UiTranslate(16,14)
        UiColor(1,1,1)
        UiImageBox(icon,36,36,0,0)
        UiPop()
    elseif key~="" then
        card(12,12,65,40,accent,2)
        UiPush()
        UiAlign("center middle")
        text(44,32,key,18,c.ink,true,62)
        UiPop()
    else
        text(16,19,"[[menu:interact;iconsize=31,31]]",18,c.light,true)
    end
    text(91,10,site.label,14,c.muted,true)
    text(91,29,action,19,c.light,true)
    UiPop()
end

function UI.buildingReturn(site)
    local point=site.point
    local origin=GetPlayerTransform().pos
    local distance=LivingWorld.Buildings.distance(point,origin)
    if distance<=5 then return end
    UiPush()
    UiAlign("left top")
    local x,y,ahead=UiWorldToPixel(Vec(point[1],origin[2]+1.8,point[3]))
    if ahead>0 and x>=155 and x<=UiWidth()-155 and y>60 and y<UiHeight()-140 then
        UiTranslate(x-136,y-17)
    else UiTranslate(UiCenter()-136,72) end
    card(0,0,272,36,c.backdrop,6,.96)
    text(12,10,"Collect at "..site.label.."    /    "..math.ceil(distance).." m",14,c.green,true)
    UiPop()
end

local function contractProgress(site,spec)
    local x,y,w=380,194,568
    local accent=site.stage>=2 and c.greenInk or c.rust
    local goal=math.floor(spec.fraction*100+.5)
    local percent=math.floor(site.progress*100+.5)
    text(x,y,"Structure cleared",16,c.ink,true)
    text(x,y+23,percent.."%",44,accent,true)
    UiPush()
    UiAlign("right top")
    text(x+w,y+38,goal.."% required",20,c.gray,true)
    UiPop()
    local segment=w/20
    for i=0,19 do
        local left=x+i*segment
        card(left,y+86,segment-3,10,c.seam,1)
        local fill=math.min(1,site.progress*20-i)
        if fill>0 then card(left,y+86,(segment-3)*fill,10,accent,1) end
    end
    local target=x+w*spec.fraction-2
    card(target,y+81,2,20,c.ink,1)
end

local function contractTimeline(stage)
    local steps={"Sign order","Clear structure","Collect payment"}
    local current=math.min(stage+1,3)
    for i,label in ipairs(steps) do
        local x=26+(i-1)*169
        local complete=i<current or stage==3
        local color=complete and c.green or (i==current and c.gold or c.muted)
        card(x,378,12,12,color,3)
        if complete then card(x+3,383,6,2,c.backdrop,1) end
        text(x+22,376,label,14,color,true)
        if i<#steps then card(x+137,383,19,1,c.line) end
    end
end

function UI.building(view,send)
    send=send or dispatch
    local site=view.buildingDesk
    if not site then return end
    local spec=LivingWorld.Buildings.scopes[site.scope]
    local stage=site.stage
    local hero=site.scope==2 and 3 or 5
    local accent=stage>=2 and c.green or c.gold
    beginScreen("work order")
    card(0,0,UiWidth(),UiHeight(),c.backdrop,0,.34)
    UiTranslate(UiCenter(),UiHeight()*.54)
    UiScale(math.min(1.13,UiWidth()/1030,UiHeight()/555))
    UiTranslate(-488,-218)
    card(0,0,976,436,c.backdrop,5)
    line(0,0,976,436,5,c.line)
    card(0,0,976,4,accent)
    logo(16,8,65)
    text(82,13,"THUNDER BUDDIES STUDIOS",12,c.gold,true)
    text(82,29,spec and spec.name or "Demolition work order",31,c.light,true)
    local close=button(825,20,123,36,LivingWorld.Survey.usingPad() and "B  Back" or "Esc  Back")
    card(24,72,924,1,c.line)

    photo(hero,24,87,330,264,.90)
    card(24,232,330,119,c.backdrop,0,.93)
    card(24,232,5,119,accent)
    text(40,248,view.region,16,accent,true)
    text(40,271,site.label,32,c.light,true)
    text(40,320,"Reference photo",13,c.muted)
    card(369,87,583,264,c.ivory,3)
    local paperAccent=stage>=2 and c.greenInk or c.rust

    local result
    if not site.onsite then
        text(386,110,"Return to the property",30,c.ink,true)
        text(386,163,"Open the work order again when you’re on site.",17,c.gray)
    elseif not view.career then
        text(386,110,"Open your career",30,c.ink,true)
        text(386,163,"Load or create a career before signing this work order.",17,c.gray)
        if button(386,217,243,44,"Choose a career","accent") then result="career" end
    elseif stage==0 then
        text(386,100,"Choose the scope of work",23,c.ink,true)
        for index,offer in ipairs(LivingWorld.Buildings.scopes) do
            local x=386+(index-1)*280
            card(x,140,266,177,c.paper,2)
            card(x,140,266,3,index==2 and c.rust or c.gray)
            text(x+11,154,offer.name,19,c.ink,true)
            text(x+11,185,math.floor(offer.fraction*100+.5).."% required",15,c.gray)
            text(x+11,214,money(site.offers[index]),31,paperAccent,true)
            if button(x+11,265,242,40,index==2 and "Sign full demolition" or "Sign partial demolition",index==2 and "accent" or nil) then
                send("building-accept",site.id,index)
            end
        end
        text(386,325,"Sign before you start. Each property pays once.",14,c.gray)
    else
        card(380,98,560,77,c.paper,3)
        card(380,98,4,77,paperAccent)
        text(396,105,stage==3 and "Payment collected" or "Contract payout",14,c.gray,true)
        text(395,127,money(site.fee),34,paperAccent,true)
        if stage==2 then
            if button(741,110,191,44,"Collect payment","accent") then send("building-claim",site.id) end
        else
            UiPush()
            UiAlign("right top")
            text(930,121,stage==3 and "Deposited" or "Work in progress",17,paperAccent,true)
            UiPop()
        end
        contractProgress(site,spec)
        local nextStep="Demolish this building, then collect at the signing location."
        if stage==2 then nextStep="The contract has cleared inspection. Collect your payment." end
        if stage==3 then nextStep="This work order is closed." end
        text(380,324,nextStep,15,c.gray,false,555)
    end
    card(24,363,924,1,c.line)
    contractTimeline(stage)
    if view.message and view.message~="" then text(26,407,view.message,14,accent,false,922) end
    UiPop()
    return close and "close" or result
end


function UI.conversation(view,id)
    if editor then keyboard(); return end
    local person=find(view.contacts,id)
    if not person then return end
    local job=find(view.jobs,person.job)
    local owner=person.role=="Property owner"
    beginScreen("conversation "..mode)
    UiTranslate(UiCenter(),UiHeight()-24)
    UiScale(math.min(1.05,UiWidth()/920,UiHeight()/530))
    UiTranslate(-432,-320)
    card(0,0,864,320,c.backdrop,4,.97)
    line(0,0,864,320,4,c.line)
    card(0,0,4,320,c.gold)
    logo(6,8,77)
    text(75,19,person.role.."   /   "..person.address,14,c.gold,true)
    text(75,42,person.name,30,c.light,true)
    local leave=button(740,24,102,39,"Leave")
    card(22,88,818,66,c.ivory,3)
    text(34,98,person.reply or "What can I do for you?",18,c.ink,false,789)
    if owner and job and job.fee then
        UiPush()
        UiAlign("right top")
        text(837,68,(job.status==0 and "Current offer  " or "Agreed fee  ")..money(job.fee),15,c.gold,true)
        UiPop()
    end
    card(22,161,818,1,c.line)
    if not person.near then
        text(23,194,"Move closer to continue the conversation.",18,c.muted)
    elseif mode=="offer" then
        text(23,177,"Your counteroffer",15,c.muted,true)
        entryText=field(23,205,294,43,entryText,5,"Counteroffer","amount")
        if button(330,205,238,43,"Make counteroffer","accent") and tonumber(entryText) then
            dispatch("counter",id,tonumber(entryText))
            mode,entryText="choices",""
        end
        if button(584,205,258,43,"Back to conversation") then mode="choices" end
    elseif mode=="ask" then
        text(23,177,"What would you like to ask?",15,c.muted,true)
        entryText=field(23,205,519,43,entryText,125,"Conversation line")
        if button(553,205,112,43,"Send","accent") and entryText:match("%S") then
            dispatch("ask",id,entryText)
            mode,entryText="choices",""
        end
        if button(682,205,160,43,"Back") then mode="choices" end
    else
        local choices=owner and {{"What needs doing?","work"},{"Where is the work?","location"},{"When do I get paid?","payment"}}
            or {{"Who has work here?","work"},{"Where is the job?","location"},{"How’s the job looking?","progress"}}
        for i,choice in ipairs(choices) do
            if button(22+(i-1)*275,179,260,45,choice[1]) then dispatch("line",id,choice[2]) end
        end
        if owner and job and job.status==0 then
            if button(22,239,260,44,"Sign for "..money(job.fee),"accent") then dispatch("accept",id) end
            if job.rounds<3 and button(297,239,260,44,"Negotiate the fee") then
                mode,entryText="offer",tostring(job.fee+25)
            end
        elseif not owner and job and job.status==1 and button(22,239,260,44,"Request inspection","accent") then
            dispatch("inspect",id)
        end
        if button(572,239,275,44,"Type your own line") then mode,entryText="ask","" end
        if owner and job and not job.robbed then
            if button(22,285,330,27,confirm and "Confirm robbery  /  −15 reputation" or "Rob this contact","danger",true) then
                if confirm then dispatch("rob",id) end
                confirm=not confirm
            end
        end
    end
    UiPop()
    return leave
end

function UI.hud(view,top)
    UiPush()
    UiAlign("left top")
    local y=top or UiHeight()-78
    card(17,y,313,57,c.backdrop,3,.96)
    card(17,y,4,57,c.gold)
    logo(19,y-2,53)
    text(69,y+7,view.region,15,c.light,true)
    local career=view.career
    if not career then
        local shortcut=LivingWorld.Survey.usingPad() and "R3  Fieldbook" or "F6"
        text(69,y+32,"Choose a career",14,c.muted)
        UiAlign("right top")
        text(317,y+32,shortcut,13,c.gold,true)
        UiPop()
        return
    end
    text(69,y+30,"Day "..career.day.."  ·  "..career.time,15,c.muted)
    UiPush()
    UiAlign("right top")
    if view.localEdition and not view.entry and LivingWorld.Survey.usingPad() then
        text(317,y+7,"R3",13,c.gold,true)
    end
    text(317,y+29,money(career.balance),17,c.gold,true)
    UiPop()
    if view.tracked then
        local point=view.tracked.point
        local distance=math.floor(VecLength(VecSub(point,GetPlayerTransform().pos)))
        local x,_,ahead=UiWorldToPixel(VecAdd(point,Vec(0,2,0)))
        local facing=TransformToLocalPoint(GetCameraTransform(),point)
        x=ahead>0 and math.max(160,math.min(UiWidth()-160,x)) or (facing[1]<0 and 160 or UiWidth()-160)
        card(x-141,22,282,44,c.backdrop,8,.94)
        UiPush()
        UiAlign("center top")
        text(x,33,view.tracked.title.."  ·  "..distance.." m",15,c.gold,true)
        UiPop()
    else
        for _,row in ipairs(view.interact or {}) do
            if not row.met and IsHandleValid(row.body) then
                local shapes=GetBodyShapes(row.body)
                if shapes[1] and IsShapeVisible(shapes[1],21) then
                    local x,yy,dist=UiWorldToPixel(VecAdd(GetBodyTransform(row.body).pos,Vec(0,2.25,0)))
                    if dist>2 and dist<21 then
                        card(x-43,yy-11,86,22,c.backdrop,5,.90)
                        text(x-32,yy-9,"Local contact",12,c.gold,true)
                    end
                end
            end
        end
    end
    UiPop()
end

function UI.survey()
    UiPush()
    UiAlign("left top")
    local x=UiCenter()-325
    card(x,19,650,65,c.backdrop,8,.96)
    logo(x-8,15,63)
    text(x+47,25,"Survey Camera",16,c.light,true)
    local controls=LivingWorld.Survey.usingPad()
        and "Left stick move  ·  Right stick look  ·  A/B height  ·  LT orbit  ·  RT boost  ·  LT+R3/Y exit"
        or "WASD move  ·  Mouse look  ·  Space/Ctrl height  ·  MMB orbit  ·  Shift boost  ·  F8 exit"
    text(x+47,49,controls,14,c.muted)
    UiPop()
end
