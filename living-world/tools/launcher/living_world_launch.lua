#version 2
#include "living_world_launcher_data.lua"

local map=MapSetup.maps[GetStringParam("map","")]
local preview=GetStringParam("preview","")
local liveSetting=GetStringParam("live","")
local flyover=map and (liveSetting=="true" or liveSetting=="oak") and map.flyover
local cameraTime=0
local cameraPaused=false
local selection={}
local pageIndex=1
local picker=nil
local started=false
local surface={.071,.082,.084}
local raised={.113,.127,.127}
local hoverFill={.162,.172,.164}
local textColor={.961,.947,.906}
local muted={.706,.724,.696}
local edge={.224,.244,.234}
local amber={.946,.717,.348}
local amberHover={.991,.793,.46}
local green={.51,.73,.58}

local function reset()
    local index=0
    for _,page in ipairs(map.pages) do
        for _ in ipairs(page.options) do
            index=index+1
            selection[index]="1"
        end
    end
end

function client.init()
    if map then
        reset()
        SetBool("level.thunderbuddies.livingworld.fieldbook",true)
    end
end

function server.tick()
    if flyover and GetMaxPlayers()==1 then DisablePlayer(0) end
end

function client.tick(dt)
    if not flyover then return end
    if not cameraPaused then cameraTime=(cameraTime+dt)%24 end
    local blend=(1-math.cos(cameraTime*math.pi/12))*.5
    local angle=math.rad(flyover.angle+blend*flyover.sweep)
    local radius=flyover.radius-blend*flyover.approach
    local point=flyover.center
    local center=Vec(point[1],point[2],point[3]+blend*(flyover.drift or 0))
    local eye=VecAdd(center,Vec(math.cos(angle)*radius,flyover.height-blend*flyover.descent,math.sin(angle)*radius))
    SetCameraTransform(Transform(eye,QuatLookAt(eye,center)),68)
end

function server.enterSite(choices)
    if started or not map or GetMaxPlayers()~=1 or type(choices)~="string" then return end
    local path,layers=MapSetup.destination(map,choices)
    if not path then return end
    started=true
    StartLevel("living-world-city",path,layers)
end

function server.leaveSite()
    Menu()
end

function server.showCredits()
    if map==MapSetup.maps.oak and not started and GetMaxPlayers()==1 then
        started=true
        StartLevel("living-world-oak-credits","MOD/Credits.xml")
    end
end

local function color(rgb,alpha)
    UiColor(rgb[1],rgb[2],rgb[3],alpha or 1)
end

local function rect(x,y,w,h,tint,alpha,radius)
    UiPush()
    UiTranslate(x,y)
    color(tint,alpha)
    if radius then UiRoundedRect(w,h,radius) else UiRect(w,h) end
    UiPop()
end

local function text(x,y,value,size,tint,bold,wrap,align)
    UiPush()
    UiTranslate(x,y)
    UiAlign(align or "left top")
    color(tint)
    UiFont(bold and "bold.ttf" or "regular.ttf",size)
    if wrap then UiWordWrap(wrap) end
    UiText(value)
    UiPop()
end

local function image(path,x,y,w,h,cover)
    local width,height=UiGetImageSize(path)
    if width<=0 or height<=0 then return end
    local scale=(cover and math.max or math.min)(w/width,h/height)
    UiPush()
    UiTranslate(x,y)
    UiWindow(w,h,true)
    UiTranslate((w-width*scale)/2,(h-height*scale)/2)
    UiScale(scale)
    UiColor(1,1,1)
    UiImage(path)
    UiPop()
end

local function control(x,y,w,h,draw)
    UiPush()
    UiTranslate(x,y)
    local focused=UiIsComponentInFocus(UiNavComponent(w,h))
    draw(UiIsMouseInRect(w,h) or focused)
    local clicked=UiBlankButton(w,h) or (focused and InputPressed("menu_accept"))
    UiPop()
    return clicked
end

local function button(x,y,w,h,label,kind)
    return control(x,y,w,h,function(highlight)
        local primary=kind=="primary"
        local fill=primary and (highlight and amberHover or amber) or (highlight and hoverFill or raised)
        rect(0,0,w,h,fill,1,3)
        text(primary and 14 or w/2,h/2,label,15,primary and surface or textColor,true,nil,
            primary and "left middle" or "center middle")
        if primary then text(w-18,h/2,">",16,surface,true,nil,"center middle") end
        if highlight then
            color(primary and textColor or amber)
            UiRoundedRectOutline(w,h,3,1)
        end
    end)
end

local function field(x,y,w,h,item,index,compact)
    local selected=tonumber(selection[index],16)
    local isSwitch=item.choices[1][1]=="On" or compact
    local value=item.choices[selected][1]
    if control(x,y,w,h,function(highlight)
        if highlight then rect(0,0,w,h-2,hoverFill,1,3) end
        rect(0,h-1,w,1,edge,.7)
        if compact then
            text(6,h/2,item.label,13,textColor,true,nil,"left middle")
            rect(w-86,h/2-11,80,22,raised,1,3)
            text(w-11,h/2,value,12,selected==1 and textColor or muted,false,nil,"right middle")
            rect(w-81,h/2-2,4,4,selected==1 and green or muted,1,1)
        else
            text(7,item.hint and 6 or 15,item.label,15,textColor,true)
            if item.hint then text(7,26,item.hint,12,muted,false,246) end
            if isSwitch then
                rect(w-41,h/2-8,34,16,selected==1 and green or edge,1,8)
                rect(w-41+(selected==1 and 19 or 3),h/2-5,11,10,selected==1 and surface or textColor,1,5)
                text(w-49,h/2,value,13,muted,true,nil,"right middle")
            else
                rect(w-146,h/2-13,138,26,raised,1,3)
                text(w-30,h/2,value,13,textColor,true,nil,"right middle")
                text(w-21,h/2,"+",16,amber,true,nil,"left middle")
            end
        end
        if highlight then rect(0,4,2,h-9,amber) end
    end) then
        if isSwitch then selection[index]=selected==1 and "2" or "1"
        else picker={item=item,index=index} end
    end
end

local function choose(x,y,width)
    local shown=picker
    text(x,y+4,shown.item.label,23,textColor,true)
    if button(x+width-64,y,64,31,"Back") or InputPressed("menu_cancel") then picker=nil return end
    local half=(width-8)/2
    for i,choice in ipairs(shown.item.choices) do
        local left=x+(i-1)%2*(half+8)
        local top=y+44+math.floor((i-1)/2)*35
        local active=tonumber(selection[shown.index],16)==i
        if control(left,top,half,30,function(highlight)
            rect(0,0,half,30,highlight and hoverFill or raised,1,3)
            if active then rect(0,3,2,24,amber) end
            if highlight then
                color(amber)
                UiRoundedRectOutline(half,30,3,1)
            end
            text(10,15,choice[1],14,active and amber or textColor,true,nil,"left middle")
        end) then
            selection[shown.index]=string.format("%x",i)
            picker=nil
        end
    end
end

local function drawSetup(w,h)
    local pad=16
    local inner=w-2*pad
    rect(4,6,w,h,surface,.39,6)
    rect(0,0,w,h,surface,.97,6)
    rect(0,4,2,h-8,amber,.85)
    if picker then choose(pad,15,inner) return end

    text(pad,13,"Site setup",22,textColor,true)
    if flyover and button(w-pad-127,10,127,28,cameraPaused and "Resume flyover" or "Pause flyover") then
        cameraPaused=not cameraPaused
    end
    local hasTabs=#map.pages>1
    if hasTabs then
        for i,page in ipairs(map.pages) do
            local x=pad+(i-1)*108
            if control(x,44,102,29,function(highlight)
                if highlight then rect(0,0,102,27,hoverFill,1,3) end
                local active=i==pageIndex
                text(7,13,page.name,14,active and textColor or muted,true,nil,"left middle")
                if active then rect(7,26,88,2,amber) end
            end) then pageIndex=i end
        end
    end
    local page=map.pages[pageIndex]
    local first=0
    for i=1,pageIndex-1 do first=first+#map.pages[i].options end
    local columns=page.columns or 1
    local gap=10
    local fieldWidth=(inner-(columns-1)*gap)/columns
    local fieldHeight=columns==2 and 34 or 51
    local top=hasTabs and 78 or 46
    for i,item in ipairs(page.options) do
        local column=(i-1)%columns
        local row=math.floor((i-1)/columns)
        field(pad+column*(fieldWidth+gap),top+row*fieldHeight,fieldWidth,fieldHeight,item,first+i,columns==2)
    end

    if picker then return end
    local footer=h-51
    if button(pad,footer+4,104,34,"Main menu") then ServerCall("server.leaveSite") end
    if button(pad+112,footer+4,68,34,"Reset") then reset() end
    if GetMaxPlayers()==1 then
        if button(w-pad-179,footer,179,42,"Enter worksite","primary") then
            ServerCall("server.enterSite",table.concat(selection))
        end
    else text(w-pad,footer+21,"Single-player only",14,muted,true,nil,"right middle") end
end

function client.draw()
    if not map then return end
    UiMakeInteractive()
    UiPush()
    local width,height=UiWidth(),UiHeight()
    UiAlign("left top")
    UiWindow(width,height)
    if not flyover then
        rect(0,0,width,height,surface)
        image(preview,0,0,width,height,true)
    end
    rect(0,0,width,height,surface,.09)
    UiColor(1,1,1)
    UiImageBox("MOD/living_world_shade.png",width,height)
    if LastInputDevice()==UI_DEVICE_GAMEPAD then UiSetCursorState(UI_CURSOR_HIDE_AND_LOCK) end

    local scale=math.min(1.10,width/1180,height/710)
    UiScale(scale)
    local w,h=width/scale,height/scale
    local margin=36
    rect(margin,margin,38,38,surface,.82,5)
    image("MOD/living_world_studio.png",margin+1,margin+1,36,36)
    rect(margin+38,margin,187,38,surface,.82,4)
    text(margin+47,margin+4,"THUNDER BUDDIES STUDIOS",11,amber,true)
    text(margin+47,margin+17,"Living World",16,textColor,true)

    local panelWidth=442
    local maxTitleWidth=w-panelWidth-3*margin
    local long=#map.name>24
    text(margin,h-138,map.name,long and 34 or 54,textColor,true,maxTitleWidth,"left bottom")
    rect(margin,h-125,35,2,amber)
    text(margin,h-107,map.description,17,textColor,false,math.min(640,maxTitleWidth))
    if map==MapSetup.maps.oak then
        if button(margin,h-66,114,30,"Map credits") then ServerCall("server.showCredits") end
    else
        text(margin,h-45,"Approach a property to quote a demolition job.",14,muted,false,maxTitleWidth)
    end

    local rows=0
    for _,page in ipairs(map.pages) do
        local columns=page.columns or 1
        local rowHeight=columns==2 and 34 or 51
        rows=math.max(rows,math.ceil(#page.options/columns)*rowHeight)
    end
    local panelHeight=(#map.pages>1 and 78 or 46)+rows+64
    if picker then panelHeight=68+math.ceil(#picker.item.choices/2)*35 end
    UiTranslate(w-panelWidth-margin,h-panelHeight-margin)
    drawSetup(panelWidth,panelHeight)
    UiPop()
end
