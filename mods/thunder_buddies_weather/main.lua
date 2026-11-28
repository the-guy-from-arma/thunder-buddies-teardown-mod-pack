#version 2

local profiles = {
    {name="Thunderstorm", summary="Heavy rain, lightning and delayed thunder.", rain=.76, wind=8, sky=.22, visibility=125, wet=.72, thunder=true},
    {name="Windstorm", summary="Dry gusts scatter light debris.", rain=0, wind=18, sky=.65, visibility=210, wet=.02},
    {name="Tornado", summary="A moving funnel picks up loose objects.", rain=.24, wind=15, sky=.25, visibility=130, wet=.36, thunder=true},
    {name="Wildfire", summary="Native fires spread from a selected ignition area.", rain=0, wind=9, sky=.37, visibility=104, wet=0},
    {name="Hurricane", summary="Driving rain and rotating gusts with a brief lull.", rain=1, wind=26, sky=.13, visibility=93, wet=1, thunder=true}
}
local AUTO = {1,2,3,5}
local strengths = {.60, .80, 1}
local levels = {"Light", "Moderate", "Severe"}
local durations = {60,180,300}
local durationLabels = {"1 min","3 min","5 min"}
local saved, current, host, hostKey
local clock, nextCommand, serial = 0, 0, 0
local auto, nextFront, autoIndex = false, nil, 0
local autoStrength, autoDuration = 2, 2
local open, clientKey, thunder, roar, lastFlash, thunderAt, dustAt
local selected, strength, duration = 1, 2, 2
local environmentFields = {"rain","wetness","wind","skybox","skyboxbrightness","fogColor","fogParams","sunBrightness","ambience"}

local function captureEnvironment()
    saved = {}
    for _,key in ipairs(environmentFields) do saved[key] = {GetEnvironmentProperty(key)} end
end

local function restoreEnvironment()
    if not saved then return end
    for _,key in ipairs(environmentFields) do
        if saved[key][1] ~= nil then SetEnvironmentProperty(key,unpack(saved[key])) end
    end
    saved = nil
end

local function publish()
    local state = {auto=auto,wait=nextFront and math.max(0,math.ceil(nextFront-clock))}
    if current then
        state.id = current.id
        state.kind = current.kind
        state.level = current.level
        state.left = math.max(0,math.ceil(current.finish-clock-1e-6))
        state.center = current.center
        state.flash = current.flash
        state.eye = current.eye
        state.seeds = current.seeds
    end
    shared.weather = state
end

local function endEvent()
    restoreEnvironment()
    current = nil
    nextFront = auto and clock + 35 or nil
    publish()
end

local function groundNear(point)
    local start = VecAdd(point,Vec(0,15,0))
    local hit,distance = QueryRaycast(start,Vec(0,-1,0),44)
    return hit and VecAdd(start,Vec(0,-distance,0)) or point
end

local function startEvent(kind,level,length,player)
    if not saved then captureEnvironment() end
    serial = serial + 1
    local pos = GetPlayerPos(player)
    local view = GetPlayerCameraTransform(player)
    local forward = TransformToParentVec(view,Vec(0,0,-1))
    local direction = VecNormalize(Vec(forward[1],0,forward[3]))
    if VecLength(direction) < .1 then direction = Vec(0,0,-1) end
    local distance = kind==4 and 27 or 36
    if kind==4 then
        QueryRejectPlayer(player)
        local hit,range = QueryRaycast(view.pos,forward,85)
        if hit then pos = VecAdd(view.pos,VecScale(forward,range)); distance = 0 end
    end
    local origin = groundNear(VecAdd(pos,VecScale(direction,distance)))
    current = {
        id=serial,kind=kind,level=level,power=strengths[level],finish=clock+durations[length],since=clock,
        origin=origin,center=origin,heading=math.atan2(direction[3],direction[1]),
        update=clock,lightning=clock+3,flash=0,seeds=0,fireAt=clock,impulseAt=clock
    }
    nextFront = nil
    publish()
end

local function safeIndex(value,count)
    return type(value)=="number" and value%1==0 and value>=1 and value<=count
end

function server.weatherCommand(key,action,kind,level,length)
    if not host or not IsPlayerHost(host) or key~=hostKey or clock<nextCommand then return end
    nextCommand = clock+.25
    if action=="clear" then
        auto = false
        endEvent()
    elseif action=="auto" and safeIndex(level,#levels) and safeIndex(length,#durations) then
        auto = not auto
        autoStrength,autoDuration = level,length
        nextFront = auto and not current and clock+12 or nil
        publish()
    elseif action=="start" and safeIndex(kind,#profiles) and safeIndex(level,#levels) and safeIndex(length,#durations) then
        startEvent(kind,level,length,host)
    end
end

local function ensureHost()
    if host and IsPlayerValid(host) and IsPlayerHost(host) then return end
    host,hostKey = nil,nil
    for _,player in ipairs(GetAllPlayers()) do
        if IsPlayerHost(player) then
            host = player
            hostKey = ("%d-%d-%d"):format(math.random(1,2^30),math.random(1,2^30),math.random(1,2^30))
            ClientCall(host,"client.weatherKey",hostKey)
            return
        end
    end
end

local function pushDebris(event,wind)
    local vortex = event.kind==3
    local center = event.center
    local radius = vortex and 25 or 37
    local lower = Vec(radius,7,radius)
    local upper = Vec(radius,vortex and 30 or 14,radius)
    QueryRequire("dynamic physical")
    local bodies = QueryAabbBodies(VecSub(center,lower),VecAdd(center,upper))
    local affected = 0
    for _,body in ipairs(bodies) do
        if affected>=24 then break end
        if IsBodyDynamic(body) and GetBodyVehicle(body)==0 and GetBodyPlayer(body)==0 then
            local mass = GetBodyMass(body)
            local point = TransformToParentPoint(GetBodyTransform(body),GetBodyCenterOfMass(body))
            local delta = VecSub(point,center)
            local distance = VecLength(Vec(delta[1],0,delta[3]))
            if mass>=1 and mass<1200 and distance<radius and VecLength(GetBodyVelocity(body))<29 then
                local push = wind
                local falloff = 1-distance/radius
                if vortex then
                    local radial = VecNormalize(Vec(delta[1]+.01,0,delta[3]))
                    push = Vec(-radial[3]*8-radial[1]*4,8,radial[1]*8-radial[3]*4)
                end
                ApplyBodyImpulse(body,point,VecScale(push,mass*falloff*event.power*(vortex and .38 or .058)))
                affected = affected+1
            end
        end
    end
end

local flammable = {wood=true,foliage=true,plastic=true}
local function seedWildfire(event)
    local x,z = event.center[1],event.center[3]
    if GetFireCount()>=45 or event.seeds>=18 then return end
    local attempts = 0
    while attempts<10 do
        local dx,dz = math.random(-19,19),math.random(-19,19)
        if attempts==0 and event.seeds==0 then dx,dz=0,0 end
        local start = Vec(x+dx,event.center[2]+14,z+dz)
        local hit,range,_,shape = QueryRaycast(start,Vec(0,-1,0),31)
        if hit and shape~=0 then
            local point = VecAdd(start,Vec(0,-range,0))
            local material = GetShapeMaterialAtPosition(shape,VecAdd(point,Vec(0,-.05,0)))
            if flammable[material] and not QueryClosestFire(point,3.0) then
                SpawnFire(point)
                event.seeds = event.seeds+1
                return
            end
        end
        attempts = attempts+1
    end
end

local function updateFront(event)
    local profile = profiles[event.kind]
    local elapsed = clock-event.since
    local envelope = math.min(1,.18+elapsed/7,math.max(.18,(event.finish-clock)/9))
    local gust = .66+.22*math.sin(elapsed*.83)+.12*math.sin(elapsed*2.3)
    local bearing = event.heading+math.sin(elapsed*.18)*(event.kind==5 and 2 or .28)
    event.eye = event.kind==5 and (elapsed%82)>32 and (elapsed%82)<46
    local power = event.power*envelope*(event.eye and .18 or 1)
    local wind = Vec(math.cos(bearing)*profile.wind*gust*power,0,math.sin(bearing)*profile.wind*gust*power)
    local rain = profile.rain*power
    if event.kind==3 then
        local phase = elapsed*.088
        event.center = groundNear(VecAdd(event.origin,Vec(math.sin(phase)*29,0,(1-math.cos(phase))*21)))
    end
    SetEnvironmentProperty("rain",rain)
    SetEnvironmentProperty("wind",wind[1],wind[2],wind[3])
    SetEnvironmentProperty("wetness",profile.wet)
    SetEnvironmentProperty("skybox",event.kind==3 and "tornado.dds" or "cloudy.dds")
    SetEnvironmentProperty("skyboxbrightness",profile.sky)
    SetEnvironmentProperty("sunBrightness",profile.sky)
    local smoky = event.kind==4
    SetEnvironmentProperty("fogColor",smoky and .38 or .21,smoky and .24 or .23,smoky and .13 or .27)
    SetEnvironmentProperty("fogParams",4,event.eye and 220 or profile.visibility,0.9,1.3)
    SetEnvironmentProperty("ambience",rain>.52 and "outdoor/rain_heavy.ogg"
        or (rain>.10 and "outdoor/rain_light.ogg" or "outdoor/wind.ogg"))
    if profile.thunder and not event.eye and clock>=event.lightning then
        event.flash = event.flash+1
        event.lightning = clock+math.random(7,16)/event.power
    end
    if (event.kind==2 or event.kind==3 or event.kind==5) and clock>=event.impulseAt then
        pushDebris(event,wind)
        event.impulseAt = clock+.40
    end
    if event.kind==4 and clock>=event.fireAt then
        seedWildfire(event)
        event.fireAt = clock+3/event.power
    end
    publish()
end

function server.init()
    publish()
end

function server.tick(dt)
    clock = clock+dt
    ensureHost()
    if current and clock>=current.finish then
        endEvent()
    elseif current and clock>=current.update then
        current.update = clock+.24
        updateFront(current)
    elseif not current and auto and nextFront and host and clock>=nextFront then
        autoIndex = autoIndex%#AUTO+1
        startEvent(AUTO[autoIndex],autoStrength,autoDuration,host)
    elseif not current and auto and math.floor(clock)~=math.floor(clock-dt) then
        publish()
    end
end

function server.destroy()
    restoreEnvironment()
end

function client.weatherKey(key)
    if IsPlayerHost(GetLocalPlayer()) then clientKey = key end
end

function client.init()
    thunder,roar = LoadSound("thunder0.ogg"),LoadLoop("tornado.ogg")
    dustAt,open = 0,false
end

local function funnel(center)
    ParticleReset()
    ParticleType("smoke")
    ParticleColor(.32,.30,.27,.18,.18,.19)
    ParticleAlpha(.60,0,"easein",.1,.35)
    ParticleRadius(1.7,4.6,"linear")
    ParticleDrag(.18)
    local now = GetTime()
    for i=1,23 do
        local height = i*.92
        local angle = now*6+i*.9
        local radius = 1.3+height*.22
        local x,z = math.cos(angle),math.sin(angle)
        local pos = VecAdd(center,Vec(x*radius,height,z*radius))
        SpawnParticle(pos,Vec(-z*5.6,2.7,x*5.6),1.40)
    end
end

function client.tick()
    local player = GetLocalPlayer()
    local state = shared.weather
    if IsPlayerHost(player) and clientKey then
        if InputPressed("f10") and not GetBool("proxchat.typing."..player) then open=not open end
        if PauseMenuButton("Thunder Buddies Weather","bottom_bar") then open=true; SetPaused(false) end
        if open and InputPressed("esc") then open=false end
    else
        open = false
    end
    if not state or not state.kind then thunderAt=nil; return end
    local now = GetTime()
    local center, camera = state.center, GetCameraTransform().pos
    local distance = VecLength(VecSub(center,camera))
    local flash = state.id*1000+state.flash
    if flash~=lastFlash then
        lastFlash = flash
        if state.flash>0 then
            thunderAt = now + math.min(2.7,.40+distance/160)
            PointLight(VecAdd(camera,Vec(0,8,0)),.66,.75,1,.7)
        end
    end
    if thunderAt and now>=thunderAt then
        PlaySound(thunder,camera,.36)
        thunderAt=nil
    end
    if state.kind==3 and distance<125 then
        if now>=dustAt then funnel(center); dustAt=now+.12 end
        PlayLoop(roar,center,.38)
    end
end

local function button(label,w,h,active)
    UiButtonImageBox("ui/common/box-solid-6.png",6,6,active and .11 or .16,active and .38 or .21,active and .60 or .27)
    return UiTextButton(label,w,h)
end

local function at(x,y,value,size,muted)
    UiPush(); UiTranslate(x,y); UiFont("regular.ttf",size)
    if muted then UiColor(.64,.73,.81) else UiColor(.95,.97,.99) end
    UiText(value); UiPop()
end

function client.draw()
    local state = shared.weather or {}
    if not open then
        if not state.kind then return end
        local profile = profiles[state.kind]
        local label = profile.name .. "   " .. string.format("%d:%02d",math.floor(state.left/60),state.left%60)
        if state.eye then label = label .. "   ·   Eye passing" end
        UiPush(); UiAlign("center top"); UiTranslate(UiCenter(),72)
        UiFont("bold.ttf",18); local w=UiGetTextSize(label)+38
        UiColor(.04,.08,.13,.93); UiRect(w,36)
        UiColor(.74,.86,1); UiTranslate(0,8); UiText(label); UiPop()
        return
    end
    UiMakeInteractive()
    UiPush()
    local scale=math.min(1,UiWidth()/790,UiHeight()/570)
    UiTranslate(UiCenter(),UiMiddle()); UiScale(scale); UiTranslate(-360,-258)
    UiAlign("left top"); UiColor(.045,.075,.112,.98); UiRect(720,516)
    UiColor(.26,.62,.90); UiRect(720,3)
    at(24,19,"THUNDER BUDDIES STUDIOS",14,true)
    at(24,43,"Weather Control",31)
    at(24,91,state.kind and ("Active · "..profiles[state.kind].name.." · "..state.left.."s left") or
        (state.auto and ("Next front in "..(state.wait or 0).."s") or "Weather follows the map"),17,true)
    for i,profile in ipairs(profiles) do
        UiPush(); UiTranslate(24,124+(i-1)*49); UiFont("bold.ttf",17); UiColor(1,1,1)
        if button(profile.name,202,39,i==selected) then selected=i end
        UiPop()
    end
    at(254,127,profiles[selected].name,25)
    at(254,168,profiles[selected].summary,17,true)
    if selected==4 then at(254,193,"Aim at trees or wood before opening this menu.",16,true) end
    at(254,231,"Intensity",16,true)
    at(254,309,"Duration",16,true)
    for i=1,3 do
        UiPush(); UiTranslate(254+(i-1)*133,252); UiFont("bold.ttf",17); UiColor(1,1,1)
        if button(levels[i],122,35,strength==i) then strength=i end
        UiTranslate(0,77)
        if button(durationLabels[i],122,35,duration==i) then duration=i end
        UiPop()
    end
    UiPush(); UiTranslate(254,388); UiFont("bold.ttf",17); UiColor(1,1,1)
    if button("Start selected event",388,44,true) then
        ServerCall("server.weatherCommand",clientKey,"start",selected,strength,duration)
        open=false
    end
    UiPop()
    UiPush(); UiTranslate(24,462); UiFont("bold.ttf",16); UiColor(1,1,1)
    if button(state.auto and "Auto cycle on" or "Auto cycle off",158,33,state.auto) then
        ServerCall("server.weatherCommand",clientKey,"auto",0,strength,duration)
    end
    UiTranslate(172,0)
    if button("Clear weather",152,33,false) then ServerCall("server.weatherCommand",clientKey,"clear") end
    UiTranslate(378,0)
    if button("Close",118,33,false) then open=false end
    UiPop(); UiPop()
end
