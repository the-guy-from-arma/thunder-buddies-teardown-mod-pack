local Navigation={}
LivingWorld.FieldbookNavigation=Navigation

local screen,focus
local previous={}
local accept=false

local function direction()
    if InputPressed("menu_up") or InputPressed("scroll_up") or InputPressed("scrollup") then return 0,-1 end
    if InputPressed("menu_down") or InputPressed("scroll_down") or InputPressed("scrolldown") then return 0,1 end
    if InputPressed("menu_left") or InputPressed("tool_group_prev") then return -1,0 end
    if InputPressed("menu_right") or InputPressed("tool_group_next") then return 1,0 end
    return 0,0
end

local function move(from,dx,dy)
    local best,distance
    for id,item in pairs(previous) do
        local x,y=item.x-from.x,item.y-from.y
        local ahead=x*dx+y*dy
        if ahead>.5 and (dy==0 or item.sidebar==from.sidebar) then
            local across=math.abs(y*dx+x*dy)
            local size=dx~=0 and (from.h+item.h) or (from.w+item.w)
            local score=ahead+across*3+(across>=size/2 and 4096 or 0)
            if not distance or score<distance or (score==distance and id<best) then
                best,distance=id,score
            end
        end
    end
    return best
end

function Navigation.begin(name)
    local from=name==screen and previous[focus]
    if from then
        local dx,dy=direction()
        if dx~=0 or dy~=0 then focus=move(from,dx,dy) or focus end
    else
        focus=nil
    end
    screen=name
    previous={}
    accept=InputPressed("menu_accept") or InputPressed("jump") or InputPressed("handbrake")
end

function Navigation.control(x,y,w,h,sidebar)
    local id=x*1024+y
    previous[id]={x=x+w/2,y=y+h/2,w=w,h=h,sidebar=sidebar}
    focus=focus or id
    local focused=focus==id
    local pressed=focused and accept
    if pressed then accept=false end
    return focused,pressed
end

function Navigation.reset()
    screen,focus=nil,nil
    previous={}
end

function Navigation.backPressed()
    return InputPressed("menu_cancel") or InputPressed("crouch") or InputPressed("extra6")
end
