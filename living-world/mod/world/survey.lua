local Survey={active=false}
LivingWorld.Survey=Survey

local padChord=false
local padDescend

function Survey.usingPad()
    return LastInputDevice()==2
end

function Survey.togglePressed()
    local chord=Survey.usingPad() and InputDown("grab") and (InputDown("scoreboard") or InputDown("flashlight"))
    local pressed=chord and not padChord
    padChord=chord
    return InputPressed("f8") or pressed
end

function Survey.toggle()
    if Survey.active then
        Survey.active=false
        Survey.pivot=nil
        padDescend=nil
        InputResetOnTransition()
        ServerCall("server.survey",false)
        return false
    end
    if GetPlayerVehicle()~=0 then return false end
    local player=GetPlayerTransform()
    local offset=TransformToParentVec(Transform(Vec(0,0,0),player.rot),Vec(0,0,13))
    Survey.position=VecAdd(player.pos,VecAdd(offset,Vec(0,17,0)))
    local _,yaw=GetQuatEuler(player.rot)
    Survey.yaw,Survey.pitch=yaw,-55
    padDescend=NewCameraDescentInput()
    Survey.active=true
    ServerCall("server.survey",true)
    return true
end

local function digital(positive,negative)
    return (InputDown(positive) and 1 or 0)-(InputDown(negative) and 1 or 0)
end

local function analog(positive,negative)
    local value=InputValue(positive)-InputValue(negative)
    local magnitude=math.abs(value)
    if magnitude<=.16 then return 0 end
    return (value<0 and -1 or 1)*math.min(1,(magnitude-.16)/.84)
end

function Survey.tick(dt)
    if not Survey.active then return end
    if Survey.togglePressed() or InputPressed("esc") then Survey.toggle(); return end
    local pad=Survey.usingPad()
    local descending=padDescend()
    local orbit=InputDown("mmb") or (pad and InputDown("grab") and not InputDown("scoreboard"))
    if orbit and not Survey.pivot then
        local forward=QuatRotateVec(QuatEuler(Survey.pitch,Survey.yaw,0),Vec(0,0,-1))
        QueryRejectPlayer(GetLocalPlayer())
        local hit,distance=QueryRaycast(Survey.position,forward,180)
        Survey.radius=hit and math.max(3,distance) or 25
        Survey.pivot=VecAdd(Survey.position,VecScale(forward,Survey.radius))
    elseif not orbit then Survey.pivot=nil end
    Survey.yaw=(Survey.yaw-InputValue("camerax")*57.3)%360
    Survey.pitch=math.min(88,math.max(-89,Survey.pitch-InputValue("cameray")*57.3))
    local rotation=QuatEuler(Survey.pitch,Survey.yaw,0)
    if orbit then
        Survey.position=VecSub(Survey.pivot,QuatRotateVec(rotation,Vec(0,0,-Survey.radius)))
    else
        local x=pad and analog("right","left") or digital("d","a")
        local y=pad and ((InputDown("jump") and 1 or 0)-(descending and 1 or 0)) or digital("space","ctrl")
        local z=pad and analog("down","up") or digital("s","w")
        local move=QuatRotateVec(QuatEuler(0,Survey.yaw,0),Vec(x,y,z))
        if VecLength(move)>1 then move=VecNormalize(move) end
        local boost=pad and InputDown("usetool") or InputDown("shift")
        Survey.position=VecAdd(Survey.position,VecScale(move,(boost and 35 or 11)*math.min(dt,.1)))
    end
    SetCameraTransform(Transform(Survey.position,rotation))
end
