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
local fireMenu, fireSlider, fireSliderValue
local fireMenuReady = "level.thunderbuddies.weather.fire_menu_ready"
local fireMenuRequest = "level.thunderbuddies.weather.open_fire_menu"
local environmentFields = {"rain","wetness","wind","skybox","skyboxbrightness","fogColor","fogParams","sunBrightness","ambience"}
-- ThiccSmoke & ThiccFire v9, Fire Settings / Fire Spread, in its original order.
local fireFields = {
    {key="maxNative", label="Teardown Max Fire", min=1, max=10000, default=200,
        help="Maximum native Teardown fires allowed in the level."},
    {key="nativeSpread", label="Teardown Fire Spread", min=1, max=10, default=1,
        help="Spread setting used by Teardown's own fires."},
    {key="despawn", label="Despawn Teardown Fire", default=true,
        help="Thin dense native fires after a replacement fire has caught."},
    {key="maxTracked", label="Max Fires Detected", min=1, max=1000, default=100,
        help="Maximum wildfire ignition points tracked by the weather mod."},
    {key="radius", label="Max Fire Spread Distance", min=1, max=20, default=3,
        help="Farthest distance in metres from an active ignition to look for new fuel."},
    {key="reaction", label="Trigger Fire Reaction Time", min=1, max=100, default=25,
        help="Seconds a fire must burn before the mod looks for new fuel around it."},
    {key="spread", label="Spawn Fire", default=true,
        help="Add new native fires near burning fuel during an active Wildfire."},
}
local fireOptions = {}
local showDispatchShortcut = false
local highPreset = {maxTracked=200,reaction=20}
local firePrefix = "savegame.mod.wildfire."
local dispatchShortcutKey = firePrefix.."showDispatchShortcut"
local fireRegistry = {maxNative="game.fire.maxcount", nativeSpread="game.fire.spread"}
local externalFireMods = {"2593750226","2632228837","2621950566","2622040244","2616643931"}
local originalFire
local flammable = {wood=true,foliage=true,plastic=true}

local function otherFireController()
    if GetBool("level.thunderbuddies.fireoverhaul.active") then return true end
    for _,id in ipairs(externalFireMods) do
        if GetBool("mods.available.steam-"..id..".active") then return true end
    end
    return false
end

local function loadFireOptions()
    for _,field in ipairs(fireFields) do
        local key = firePrefix..field.key
        local value = field.default
        if HasKey(key) then
            if field.min then
                value = math.max(field.min,math.min(field.max,GetInt(key)))
            else
                value = GetBool(key)
            end
        end
        fireOptions[field.key] = value
    end
end

local function setFireOption(field,value)
    fireOptions[field.key] = value
    local key = firePrefix..field.key
    if field.min then SetInt(key,value) else SetBool(key,value) end
    if originalFire and fireRegistry[field.key] then SetInt(fireRegistry[field.key],value) end
end

local function applyNativeFireOptions()
    if originalFire or otherFireController() then return end
    originalFire = {}
    for field,key in pairs(fireRegistry) do
        originalFire[key] = {exists=HasKey(key),value=GetInt(key)}
        SetInt(key,fireOptions[field])
    end
end

local function restoreNativeFireOptions()
    if not originalFire then return end
    for key,original in pairs(originalFire) do
        if original.exists then SetInt(key,original.value) else ClearKey(key) end
    end
    originalFire = nil
end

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
    local state = {auto=auto,wait=nextFront and math.max(0,math.ceil(nextFront-clock)),
        fireOptions=fireOptions,fireConflict=otherFireController(),showDispatchShortcut=showDispatchShortcut}
    if current then
        state.id = current.id
        state.kind = current.kind
        state.level = current.level
        state.left = math.max(0,math.ceil(current.finish-clock-1e-6))
        state.center = current.center
        state.flash = current.flash
        state.eye = current.eye
        state.seeds = current.seeds
        state.fireStatus = current.fireStatus
    end
    shared.weather = state
end

local function endEvent()
    restoreEnvironment()
    restoreNativeFireOptions()
    current = nil
    nextFront = auto and clock + 35 or nil
    publish()
end

local function groundNear(point)
    local start = VecAdd(point,Vec(0,15,0))
    local hit,distance = QueryRaycast(start,Vec(0,-1,0),44)
    return hit and VecAdd(start,Vec(0,-distance,0)) or point
end

local function fuelHit(start,direction,range,player)
    QueryRejectPlayer(player)
    local hit,distance,normal,shape = QueryRaycast(start,direction,range)
    if not hit then return nil,nil end
    local surface = VecAdd(start,VecScale(direction,distance))
    if shape and shape~=0 then
        -- Check just inside the voxel along the face normal. This also works on
        -- walls and thin foliage struck from the side.
        local inside = VecSub(surface,VecScale(normal,.025))
        local material = GetShapeMaterialAtPosition(shape,inside)
        if not flammable[material] then material = GetShapeMaterialAtPosition(shape,surface) end
        if flammable[material] and not IsPointInWater(surface) then
            return VecAdd(surface,VecScale(normal,.025)),surface
        end
    end
    return nil,surface
end

local function startEvent(kind,level,length,player)
    if not saved then captureEnvironment() end
    if kind==4 then applyNativeFireOptions() else restoreNativeFireOptions() end
    serial = serial + 1
    local pos = GetPlayerPos(player)
    local view = GetPlayerCameraTransform(player)
    local forward = TransformToParentVec(view,Vec(0,0,-1))
    local direction = VecNormalize(Vec(forward[1],0,forward[3]))
    if VecLength(direction) < .1 then direction = Vec(0,0,-1) end
    local origin, aimedFuel
    if kind==4 then
        local surface
        aimedFuel,surface = fuelHit(view.pos,forward,75,player)
        origin = surface or groundNear(VecAdd(pos,VecScale(direction,15)))
    else
        origin = groundNear(VecAdd(pos,VecScale(direction,36)))
    end
    current = {
        id=serial,kind=kind,level=level,power=strengths[level],finish=clock+durations[length],since=clock,
        origin=origin,center=origin,heading=math.atan2(direction[3],direction[1]),
        update=clock,lightning=clock+3,flash=0,seeds=0,fireAt=clock,impulseAt=clock,
        fuel=aimedFuel,player=player,search=0,fires={},fireStatus=kind==4 and "searching" or nil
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
    elseif action=="dispatchShortcut" and type(kind)=="boolean" then
        showDispatchShortcut = kind
        SetBool(dispatchShortcutKey,showDispatchShortcut)
        publish()
    elseif action=="resetFire" or action=="highFire" then
        for _,field in ipairs(fireFields) do
            local value = field.default
            if action=="highFire" and highPreset[field.key] then value = highPreset[field.key] end
            setFireOption(field,value)
        end
        publish()
    elseif action=="fire" and safeIndex(kind,#fireFields) then
        local field = fireFields[kind]
        if (field.min and type(level)=="number" and level%1==0 and level>=field.min and level<=field.max)
            or (not field.min and type(level)=="boolean") then
            setFireOption(field,level)
            publish()
        end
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

local function findFuel(event,center,radius,spacing)
    for _=1,16 do
        -- Sweep a disk in small batches so a roof or road does not starve
        -- ignition and a dry map can fail without blocking the server.
        local sample = event.search%96
        local angle = sample*2.399963
        local distance = radius*math.sqrt(sample/95)
        local offset = Vec(math.cos(angle)*distance,0,math.sin(angle)*distance)
        local start = VecAdd(center,VecAdd(offset,Vec(0,8,0)))
        local fuel = fuelHit(start,Vec(0,-1,0),21,event.player)
        event.search = event.search+1
        if fuel and not QueryClosestFire(fuel,spacing) then return fuel end
    end
end

local function seedWildfire(event)
    local pending = event.pending
    if pending then
        local caught,position = QueryClosestFire(pending.point,.8)
        event.pending = nil
        if caught then
            event.seeds = event.seeds+1
            event.fires[#event.fires+1] = {point=position,readyAt=clock+fireOptions.reaction}
            event.fireStatus = "burning"
            if pending.source and fireOptions.despawn and not otherFireController() then
                local span = Vec(.6,.6,.6)
                local low,high = VecSub(pending.source,span),VecAdd(pending.source,span)
                if VecLength(VecSub(position,pending.source))>1.25 and QueryAabbFireCount(low,high)>10 then
                    RemoveAabbFires(low,high)
                end
            end
        else
            event.fireStatus = event.seeds==0 and "noIgnition" or "burning"
        end
    end
    if clock<event.fireAt then return end
    event.fireAt = clock+2/event.power
    if GetFireCount()>=fireOptions.maxNative then
        event.fireStatus = "atLimit"
        return
    end
    if event.seeds==0 then
        local fuel = event.fuel
        event.fuel = nil
        if not fuel or QueryClosestFire(fuel,.8) then
            local radius = 28*event.power
            fuel = findFuel(event,event.origin,radius,.8)
            if not fuel and VecLength(VecSub(event.origin,GetPlayerPos(event.player)))>radius then
                fuel = findFuel(event,GetPlayerPos(event.player),radius,.8)
            end
        end
        if fuel then
            SpawnFire(fuel)
            event.pending = {point=fuel}
            event.fireStatus = "igniting"
        else
            event.fireStatus = "noFuel"
        end
        return
    end
    -- Drop extinguished sources before enforcing the tracked-fire limit.
    for i=#event.fires,1,-1 do
        if not QueryClosestFire(event.fires[i].point,.8) then table.remove(event.fires,i) end
    end
    if #event.fires==0 then
        event.fireStatus = "out"
        return
    end
    event.fireStatus = "burning"
    if not fireOptions.spread or #event.fires>=fireOptions.maxTracked then return end
    for _,source in ipairs(event.fires) do
        if clock>=source.readyAt then
            source.readyAt = clock+fireOptions.reaction
            local fuel = findFuel(event,source.point,fireOptions.radius,1)
            if fuel then
                SpawnFire(fuel)
                event.pending = {point=fuel,source=source.point}
            end
            return
        end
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
    if event.kind==4 then seedWildfire(event) end
    publish()
end

function server.init()
    loadFireOptions()
    showDispatchShortcut = GetBool(dispatchShortcutKey)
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
    restoreNativeFireOptions()
end

function client.weatherKey(key)
    if IsPlayerHost(GetLocalPlayer()) then clientKey = key end
end

function client.init()
    thunder,roar = LoadSound("thunder0.ogg"),LoadLoop("tornado.ogg")
    dustAt,open,fireMenu = 0,false,false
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
        local shortcutVisible = state and state.showDispatchShortcut==true or false
        if GetBool(fireMenuReady)~=shortcutVisible then SetBool(fireMenuReady,shortcutVisible) end
        if GetBool(fireMenuRequest) then
            ClearKey(fireMenuRequest)
            if shortcutVisible then open,fireMenu,fireSlider,selected = true,true,nil,4 end
        elseif InputPressed("f10") and not GetBool("proxchat.typing."..player) then
            open=not open
            fireMenu,fireSlider = false,nil
        end
        if PauseMenuButton("Thunder Buddies Weather","bottom_bar") then open=true; fireMenu=false; SetPaused(false) end
        if open and InputPressed("esc") then
            if fireMenu then fireMenu,fireSlider=false,nil else open=false end
        end
    else
        open = false
        if GetBool(fireMenuReady) then ClearKey(fireMenuReady) end
        if GetBool(fireMenuRequest) then ClearKey(fireMenuRequest) end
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

local fireStatusText = {
    searching="Searching for burnable material",
    noFuel="No fuel found nearby. Aim at wood or trees and restart Wildfire.",
    igniting="Checking native ignition",
    noIgnition="Fire did not catch. Looking for new fuel.",
    burning="Fire confirmed",
    atLimit="Native fire limit reached",
    out="Tracked fires are out",
}

local function legacyButton(label,active)
    local shade = active and {.2,.8,.2} or {.5,.5,.5}
    local pressed = UiIsMouseInRect(240,33) and InputDown("lmb")
    local darken = pressed and .1 or 0
    UiColor(shade[1]-darken,shade[2]-darken,shade[3]-darken,1)
    UiRect(240,33)
    UiPush(); UiTranslate(120,16.5); UiAlign("center middle")
    UiColor(1,1,1); UiFont(active and "bold.ttf" or "regular.ttf",22); UiText(label); UiPop()
    return UiIsMouseInRect(240,33) and InputPressed("lmb")
end

local function fireControl(x,y,index,field,value)
    at(x,y,field.help,11)
    at(x,y+19,field.label,22)
    UiPush(); UiTranslate(x+500,y+3)
    if field.min then
        local width = 300
        if UiIsMouseInRect(width,22) and InputPressed("lmb") then
            fireSlider,fireSliderValue = index,value
        end
        if fireSlider==index then
            if InputDown("lmb") then
                local mx = UiGetMousePos()
                fireSliderValue = math.floor(field.min+(field.max-field.min)*math.max(0,math.min(1,mx/width))+.5)
            else
                if fireSliderValue~=value then ServerCall("server.weatherCommand",clientKey,"fire",index,fireSliderValue) end
                fireSlider = nil
            end
            value = fireSliderValue
        end
        local progress = width*(value-field.min)/(field.max-field.min)
        UiColor(.5,.5,.5); UiRect(width,22)
        UiColor(0,1,0,.8); UiRect(progress,22)
        UiPush(); UiTranslate(math.max(0,progress-8),0)
        UiColor(.1,1,.1,.8); UiRect(16,22); UiPop()
        UiColor(1,1,1); UiFont("bold.ttf",18); UiTranslate(width/2,11)
        UiAlign("center middle"); UiText(tostring(value))
    else
        if legacyButton(value and "YES" or "NO",false) then
            ServerCall("server.weatherCommand",clientKey,"fire",index,not value)
        end
    end
    UiPop()
end

local function drawFireOptions(state)
    UiPush(); UiAlign("left top")
    UiColor(.2,.2,.2,.8); UiRect(UiWidth(),UiHeight())
    local scale = math.min(1,UiWidth()/1840,UiHeight()/870)
    UiTranslate((UiWidth()-1840*scale)/2,(UiHeight()-870*scale)/2); UiScale(scale)
    at(88,40,"Thunder Buddies - Dynamic Weather",44)
    at(576,128,"Fire Settings",44)
    at(976,128,"Fire Spread",44)
    UiPush(); UiTranslate(176,216)
    if legacyButton("Weather Control",false) then fireMenu,fireSlider=false,nil end
    UiTranslate(0,44); legacyButton("Fire Settings",true)
    if GetBool("mods.available.steam-3847418870.active") or GetBool("mods.available.local-oak-crew-online.active") then
        UiTranslate(0,88)
        local visible = state.showDispatchShortcut==true
        if legacyButton(visible and "Hide Dispatch shortcut" or "Show Dispatch shortcut",false) then
            ServerCall("server.weatherCommand",clientKey,"dispatchShortcut",not visible)
        end
    end
    UiPop()
    UiPush(); UiTranslate(576,216)
    legacyButton("Fire Spread",true)
    UiPop()
    local values = state.fireOptions or {}
    for i,field in ipairs(fireFields) do
        local value = values[field.key]
        if value==nil then value=field.default end
        fireControl(976,216+(i-1)*55,i,field,value)
    end
    UiPush(); UiTranslate(976,656)
    if legacyButton("Set Default",false) then ServerCall("server.weatherCommand",clientKey,"resetFire") end
    UiTranslate(258,0)
    if legacyButton("Apply High preset",false) then ServerCall("server.weatherCommand",clientKey,"highFire") end
    UiPop()
    at(976,718,"Settings apply to the host's Wildfire event.",20)
    at(976,752,state.fireConflict and "Another fire mod is active. Native controls are suspended." or
        "Defaults and High values restored from ThiccSmoke & ThiccFire v9.",16,true)
    UiPop()
end

function client.draw()
    local state = shared.weather or {}
    if not open then
        if not state.kind then return end
        local profile = profiles[state.kind]
        local label = profile.name .. "   " .. string.format("%d:%02d",math.floor(state.left/60),state.left%60)
        if state.eye then label = label .. "   ·   Eye passing" end
        if state.kind==4 then
            local status = fireStatusText[state.fireStatus]
            if state.fireStatus=="burning" then status = state.seeds.." confirmed " .. (state.seeds==1 and "ignition" or "ignitions") end
            if status then label = label .. "   ·   " .. status end
        end
        UiPush(); UiAlign("center top"); UiTranslate(UiCenter(),72)
        UiFont("bold.ttf",18); local w=UiGetTextSize(label)+38
        UiColor(.04,.08,.13,.93); UiRect(w,36)
        UiColor(.74,.86,1); UiTranslate(0,8); UiText(label); UiPop()
        return
    end
    UiMakeInteractive()
    if fireMenu then drawFireOptions(state); return end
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
    if selected==4 then
        at(254,193,"Aim at trees or wood before opening this menu.",16,true)
    end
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
    UiTranslate(165,0)
    if button("Fire Settings",156,33,false) then fireMenu=true end
    UiTranslate(213,0)
    if button("Close",118,33,false) then open=false end
    UiPop(); UiPop()
end
