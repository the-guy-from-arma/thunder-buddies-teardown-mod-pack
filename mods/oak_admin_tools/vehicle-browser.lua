local Browser={}
AdminVehicleBrowser=Browser
local Vehicles=AdminVehicles

local navy={.04,.09,.12}
local surface={.07,.14,.18}
local edge={.20,.32,.37}
local paper={.93,.94,.90}
local mist={.65,.77,.79}
local amber={1,.71,.33}
local mint={.38,.86,.74}
local pageSize,columns=6,3
local category,focused,page=1,1,1
local search=""
local browserOpen,placementOpen=false,false
local selected,point
local yaw=0
local clear,nextClearance=false,0

function Browser.cancel()
    browserOpen,placementOpen=false,false
    point=nil
end

function Browser.isOpen() return browserOpen end
function Browser.isPlacing() return placementOpen end

function Browser.open()
    Browser.cancel()
    browserOpen=true
end

function Browser.toggle()
    if browserOpen then Browser.cancel() else Browser.open() end
end

local function filtered()
    local results={}
    local query=search:lower()
    for _,item in ipairs(Vehicles.catalog) do
        if (category==1 or item.category==Vehicles.categories[category]) and
            (item.name.." "..item.category):lower():find(query,1,true) then
            results[#results+1]=item
        end
    end
    return results
end

local function chooseCategory(index)
    category=index
    focused,page=1,1
end

local function aim(item,heading)
    if not item or Vehicles.availability(item) then return end
    selected,yaw=item,heading%360
    clear,nextClearance=false,0
    browserOpen,placementOpen=false,true
end
local function target(origin,direction,pressed,place)
    QueryRequire("physical static")
    local hit,distance,normal=QueryRaycast(origin,direction,400)
    point=hit and normal[2]>=.89 and VecAdd(origin,VecScale(direction,distance)) or nil
    if not point then clear,nextClearance=false,0; return end
    if pressed or GetTime()>=nextClearance then
        local halfX,halfZ=Vehicles.footprint(selected,yaw)
        clear=Vehicles.clearGround(point,halfX,halfZ,5.8)
        nextClearance=GetTime()+.08
    end
    if pressed and clear then place(selected.id,point[1],point[2],point[3],yaw) end
end

function Browser.track(camera,pad,modifier,place)
    if pad then
        if InputPressed("tool_group_prev") then yaw=(yaw-15)%360 end
        if InputPressed("tool_group_next") then yaw=(yaw+15)%360 end
        local forward=TransformToParentVec(camera,Vec(0,0,-1))
        target(camera.pos,forward,not modifier and InputPressed("interact"),place)
    else
        local wheel=InputValue("mousewheel")
        if wheel~=0 then yaw=(yaw+wheel*15)%360; nextClearance=0 end
    end
end

function Browser.aimAtPointer(camera,place)
    if InputDown("rmb") or InputDown("mmb") then
        point=nil
        return
    end
    UiMakeInteractive()
    local x,y=UiGetMousePos()
    local insideDock=y>=UiHeight()-68 and y<UiHeight()-20 and math.abs(x-UiWidth()/2)<233
    target(camera.pos,UiPixelToWorld(x,y),UiReceivesInput() and not insideDock and InputPressed("lmb"),place)
end

function Browser.mark()
    if not placementOpen or not point then return end
    local rotation=Transform(VecAdd(point,Vec(0,.09,0)),QuatEuler(0,yaw,0))
    local x,z=selected.width/2,selected.length/2
    local a=TransformToParentPoint(rotation,Vec(-x,0,-z))
    local b=TransformToParentPoint(rotation,Vec( x,0,-z))
    local c=TransformToParentPoint(rotation,Vec( x,0, z))
    local d=TransformToParentPoint(rotation,Vec(-x,0, z))
    local color=clear and mint or amber
    DrawLine(a,b,color[1],color[2],color[3])
    DrawLine(b,c,color[1],color[2],color[3])
    DrawLine(c,d,color[1],color[2],color[3])
    DrawLine(d,a,color[1],color[2],color[3])
    DrawLine(TransformToParentPoint(rotation,Vec(0,0,0)),TransformToParentPoint(rotation,Vec(0,0,-z-1)),color[1],color[2],color[3])
end

local function rect(x,y,w,h,color,alpha)
    UiPush(); UiTranslate(x,y); UiAlign("left top")
    UiColor(color[1],color[2],color[3],alpha or 1); UiRect(w,h); UiPop()
end

local function label(x,y,value,size,color,align,bold)
    UiPush(); UiTranslate(x,y); UiAlign(align or "left top")
    UiColor(color[1],color[2],color[3]); UiFont(bold and "bold.ttf" or "regular.ttf",size)
    UiTextDisableWildcards(true); UiText(value); UiPop()
end

local function action(x,y,w,h,name,highlight)
    UiPush(); UiTranslate(x,y); UiAlign("left top"); UiFont("bold.ttf",15)
    local bg=highlight and amber or surface
    UiColor(highlight and .08 or .94,highlight and .10 or .96,highlight and .11 or .96)
    UiButtonImageBox("ui/common/box-solid-6.png",6,6,bg[1],bg[2],bg[3])
    local pressed=UiTextButton(name,w,h)
    UiPop(); return pressed
end

local function photo(x,y,w,h,item)
    rect(x,y,w,h,surface)
    if not UiHasImage(item.image) then return end
    UiPush(); UiTranslate(x,y); UiAlign("left top"); UiClipRect(w,h)
    local iw,ih=UiGetImageSize(item.image)
    if iw>0 and ih>0 then
        local scale=math.max(w/iw,h/ih)
        UiTranslate((w-iw*scale)/2,(h-ih*scale)/2); UiScale(scale)
        UiColor(1,1,1); UiImage(item.image)
    end
    UiPop()
end

function Browser.drawDock(width,height,pad)
    local y=height-68
    local w=placementOpen and 466 or 308
    local x=(width-w)/2
    rect(x,y,w,48,navy,.96)
    rect(x,y,3,48,placementOpen and mint or amber)
    if placementOpen then
        label(x+14,y+6,selected.name,17,paper,nil,true)
        local hint=pad and "X Place  /  D-pad L/R Rotate  /  View Browse" or "Click to place  /  Wheel rotate  /  P browse"
        local status=not point and "Find level ground" or not clear and "Blocked. Find a clear spot." or hint
        label(x+14,y+28,status,14,clear and point and mist or amber)
        label(x+w-14,y+9,("%03d°"):format(math.floor(yaw)),16,mint,"right top",true)
        if pad then
            rect(width/2-9,height/2-1,18,2,point and clear and mint or amber)
            rect(width/2-1,height/2-9,2,18,point and clear and mint or amber)
        end
    else
        label(x+15,y+16,pad and "View" or "P",16,amber,nil,true)
        label(x+(pad and 62 or 44),y+15,"Vehicle browser",18,paper,nil,true)
        label(x+w-14,y+17,("%d / %d"):format(shared.vehicleCount or 0,Vehicles.limit),14,mist,"right top")
    end
end

function Browser.draw(width,height,heading,pad,undo)
    UiMakeInteractive()
    rect(0,0,width,height,{0,0,0},.52)
    local x,y=(width-1120)/2,(height-610)/2
    rect(x+4,y+6,1120,610,{0,0,0},.42)
    rect(x,y,1120,610,navy)
    rect(x,y,1120,3,amber)
    UiPush(); UiTranslate(x+20,y+19); UiAlign("left top"); UiScale(.36)
    UiColor(1,1,1); UiImage("MOD/thunder-buddies-icon.png"); UiPop()
    label(x+81,y+17,"Thunder Buddies Studios",14,mist,nil,true)
    label(x+81,y+36,"Game Master Vehicles",28,paper,nil,true)
    if action(x+995,y+23,101,37,"Close") then Browser.cancel(); return end
    rect(x+20,y+86,1076,1,edge)
    rect(x+186,y+103,1,438,edge)
    rect(x+857,y+103,1,438,edge)

    if pad and InputPressed("menu_prev") then chooseCategory((category-2)%#Vehicles.categories+1) end
    if pad and InputPressed("menu_next") then chooseCategory(category%#Vehicles.categories+1) end
    for index,name in ipairs(Vehicles.categories) do
        if action(x+20,y+111+(index-1)*44,148,36,name,index==category) then chooseCategory(index) end
    end
    label(x+20,y+407,("%d of %d placed"):format(shared.vehicleCount or 0,Vehicles.limit),15,mist)
    if action(x+20,y+435,148,36,"Remove last") then undo() end

    rect(x+205,y+107,408,34,surface)
    UiPush(); UiTranslate(x+215,y+110); UiAlign("left top"); UiColor(1,1,1); UiFont("regular.ttf",16)
    local query=UiTextInput(search,390,28)
    UiPop()
    if type(query)=="string" and query~=search then search=query:sub(1,64); page,focused=1,1 end
    label(x+628,y+115,"Search by name",15,mist)
    if search~="" and action(x+747,y+107,92,34,"Clear") then search=""; page,focused=1,1 end

    local results=filtered()
    local pages=math.max(1,math.ceil(#results/pageSize))
    if pad and #results>0 then
        local shift=(InputPressed("menu_right") and 1 or 0)-(InputPressed("menu_left") and 1 or 0)
        shift=shift+columns*((InputPressed("menu_down") and 1 or 0)-(InputPressed("menu_up") and 1 or 0))
        focused=math.max(1,math.min(#results,focused+shift))
        page=math.floor((focused-1)/pageSize)+1
    end
    if #results==0 then label(x+205,y+210,"No vehicles match your search.",19,paper) end
    for index=1,pageSize do
        local absolute=(page-1)*pageSize+index
        local item=results[absolute]
        if item then
            local tx,ty=x+205+(index-1)%columns*215,y+161+math.floor((index-1)/columns)*157
            rect(tx,ty,204,144,absolute==focused and amber or edge)
            photo(tx+1,ty+1,202,100,item)
            rect(tx+1,ty+101,202,42,surface)
            label(tx+9,ty+109,item.name,15,paper,nil,true)
            label(tx+9,ty+127,Vehicles.availability(item) and "Pack required" or item.category,12,mist)
            UiPush(); UiTranslate(tx,ty)
            local hovered=UiIsMouseInRect(204,144)
            UiPop()
            if hovered and InputPressed("lmb") then focused=absolute end
        end
    end
    if page>1 and action(x+205,y+481,102,36,"Previous") then page=page-1; focused=(page-1)*pageSize+1 end
    label(x+522,y+491,("%d / %d"):format(page,pages),15,mist,"center top")
    if page<pages and action(x+737,y+481,102,36,"Next") then page=page+1; focused=(page-1)*pageSize+1 end

    local item=results[focused]
    if item then
        local unavailable=Vehicles.availability(item)
        photo(x+876,y+107,220,124,item)
        UiPush(); UiTranslate(x+876,y+246); UiWordWrap(220)
        label(0,0,item.name,26,paper,nil,true)
        UiPop()
        label(x+876,y+314,item.category=="Helicopters" and "Workshop aircraft"
            or (item.pack and "Crew fleet" or "Teardown stock"),15,mint)
        label(x+876,y+344,("Approx. %.1f × %.1f m"):format(item.width,item.length),15,mist)
        if unavailable then
            UiPush(); UiTranslate(x+876,y+392); UiWordWrap(220)
            label(0,0,unavailable,16,amber); UiPop()
        else
            local clicked=action(x+876,y+391,220,43,"Aim placement",true)
            if clicked or (pad and InputPressed("menu_accept")) then aim(item,heading) end
        end
    end
    rect(x+20,y+543,1076,1,edge)
    local help=pad and "LB / RB  Categories     D-pad  Select     A  Aim     B  Close"
        or "Select a vehicle, then click a clear spot on the map."
    label(x+20,y+566,help,16,mist)
    label(x+1096,y+566,pad and "View  Close" or "P  Browser",16,amber,"right top",true)
end
