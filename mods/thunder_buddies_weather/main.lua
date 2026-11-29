#version 2

local profiles = {
    {name="Thunderstorm", summary="Heavy rain, lightning and delayed thunder.", rain=.76, wind=8, sky=.22, visibility=125, wet=.72, thunder=true},
    {name="Windstorm", summary="Dry gusts scatter light debris.", rain=0, wind=18, sky=.65, visibility=210, wet=.02},
    {name="Tornado", summary="A rotating funnel can tear into buildings and snap lines.", rain=.24, wind=15, sky=.25, visibility=145, wet=.36, thunder=true},
    {name="Wildfire", summary="Ignition favors combustible roofs and exterior walls.", rain=0, wind=9, sky=.37, visibility=104, wet=0},
    {name="Hurricane", summary="Driving rain and rotating gusts with a brief lull.", rain=1, wind=26, sky=.13, visibility=93, wet=1, thunder=true}
}
local alerts = {
    {file="thunderstorm", warning="Thunderstorm warning", guidance="Shelter in a sturdy building, away from windows."},
    {file="windstorm", warning="High wind warning", guidance="Shelter indoors, away from windows. Stay clear of trees and power lines."},
    {file="tornado", warning="Tornado warning", guidance="Take shelter now in an interior room on the lowest floor."},
    {file="wildfire", warning="Wildfire warning", guidance="Leave by a clear route away from the fire. Stay clear of smoke."},
    {file="hurricane", warning="Hurricane warning", guidance="Shelter in a sturdy building away from windows. Avoid flooded roads."},
}
local AUTO = {1,2,3,4,5}
local wildfireProfiles = {
    {fronts=1, searchRange=38, separation=5, radius=3, reaction=10, interval=1.4},
    {fronts=4, searchRange=68, separation=7, radius=8, reaction=6, interval=1.0},
    {fronts=8, searchRange=104, separation=9, radius=15, reaction=3, interval=.65},
}
-- EF ratings are presets for this simulation. Start at EF2 by default.
local tornadoProfiles = {
    {label="EF0", radius=6,  cuts=1, soft=.40, medium=.07, hard=0,   mass=250,  wires=0, height=19, width=4,  power=.55},
    {label="EF1", radius=9,  cuts=1, soft=.65, medium=.28, hard=.06, mass=850,  wires=1, height=23, width=6,  power=.65},
    {label="EF2", radius=13, cuts=2, soft=.95, medium=.58, hard=.15, mass=2300, wires=2, height=28, width=8,  power=.80},
    {label="EF3", radius=18, cuts=3, soft=1.45,medium=1.02,hard=.38, mass=4500, wires=3, height=33, width=11, power=1},
    {label="EF4", radius=23, cuts=4, soft=1.80,medium=1.28,hard=.65, mass=6500, wires=4, height=38, width=14, power=1.18},
    {label="EF5", radius=28, cuts=5, soft=2.10,medium=1.55,hard=.90, mass=8500, wires=5, height=43, width=18, power=1.35},
}
local structuralMaterials = {wood=true,plaster=true,plastic=true,glass=true,brick=true,
    concrete=true,masonry=true,hardmasonry=true,metal=true,weakmetal=true,hardmetal=true}
local strengths = {.60, .80, 1}
local levels = {"Light", "Moderate", "Severe"}
local durations = {60,180,300}
local durationLabels = {"1 min","3 min","5 min"}
local customMin,customMax = 30,3600
local saved, current, host, hostKey
local clock, nextCommand, serial = 0, 0, 0
local auto, nextFront, autoIndex = false, nil, 0
local autoStrength, autoDuration, autoWildfire = 2, durations[2], false
local tornadoLevel, autoTornadoLevel = 3,3
local open, clientKey, thunder, roar, lastFlash, thunderAt, dustAt, smokeAt
local funnelCenter, funnelEvent, lastLineSnap
local selected, strength, duration = 1, 2, 2
local wildfireStrength, wildfireDuration = 3, nil
local wildfirePreset, durationDraft, durationSaved
local lastAlertId, alertUntil = nil, 0
local fireMenu, fireSlider, fireSliderValue
local skyDraft
local menuReady = "level.thunderbuddies.weather.menu_ready"
local menuRequest = "level.thunderbuddies.weather.open_menu"
local fireMenuReady = "level.thunderbuddies.weather.fire_menu_ready"
local fireMenuRequest = "level.thunderbuddies.weather.open_fire_menu"
local environmentFields = {"rain","wetness","wind","skybox","skyboxbrightness","skyboxtint","skyboxrot",
    "fogColor","fogType","fogParams","fogHeightOffset","fogScale","sunFogScale","sunGlare","sunBrightness",
    "sunColorTint","ambient","constant","exposure","nightlight","ambience"}

local skies = {
    {name="Map default"},
    {name="Extra Clear", box="day.dds", clouds=1, fog=2},
    {name="Clear", box="day.dds", clouds=1, fog=3},
    {name="Partly Cloudy", box="cool_day.dds", clouds=.84, fog=3},
    {name="Cloudy", box="cloudy.dds", clouds=.59, fog=3},
    {name="Overcast", box="overcast_day.dds", clouds=.30, fog=4},
    {name="Rain", box="cloudy.dds", clouds=.21, fog=4, rain=.55},
    {name="Foggy", box="overcast_day.dds", clouds=.40, fog=5},
}
local fogs = {
    {name="Auto"},
    {name="Off", params={10000,20000,0,1},scale=0,sun=0},
    {name="Light", params={65,380,.38,3},scale=.65,sun=.12},
    {name="Medium", params={20,185,.68,3},scale=1,sun=.24},
    {name="Heavy", params={0,95,.94,5},scale=1,sun=.32},
    {name="Map fog"},
}
local times = {
    {name="Map default", minute=-1}, {name="Dawn", minute=360}, {name="Morning", minute=540},
    {name="Noon", minute=720}, {name="Afternoon", minute=900}, {name="Dusk", minute=1110},
    {name="Night", minute=0},
}
local ambient = {sky=1, minute=-1, fog=1}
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
    {key="radius", label="Max Fire Spread Distance", min=1, max=20, default=3, byIntensity=true,
        help="Farthest distance in metres from an active ignition to look for new fuel."},
    {key="reaction", label="Trigger Fire Reaction Time", min=1, max=100, default=25, byIntensity=true,
        help="Seconds a fire must burn before the mod looks for new fuel around it."},
    {key="spread", label="Spawn Fire", default=true,
        help="Add new native fires near burning fuel during an active Wildfire."},
}
local fireOptions = {}
local showDispatchShortcut = false
local highPreset = {maxTracked=200,radius=3,reaction=20}
local firePrefix = "savegame.mod.wildfire."
local dispatchShortcutKey = firePrefix.."showDispatchShortcut"
local durationKey = firePrefix.."durationSeconds"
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
    local migrated = GetBool(firePrefix.."intensityDefaults")
    local radiusKey,reactionKey = firePrefix.."radius",firePrefix.."reaction"
    local legacyDefaults = not migrated and (not HasKey(radiusKey) or GetInt(radiusKey)==3) and
        (not HasKey(reactionKey) or GetInt(reactionKey)==25)
    for _,field in ipairs(fireFields) do
        local key = firePrefix..field.key
        local value = field.default
        -- Older builds wrote the default distance and delay into the save.
        if field.byIntensity then
            if legacyDefaults and HasKey(key) then ClearKey(key) end
            value = nil
        end
        if HasKey(key) then
            if field.min then
                value = math.max(field.min,math.min(field.max,GetInt(key)))
            else
                value = GetBool(key)
            end
        end
        fireOptions[field.key] = value
    end
    SetBool(firePrefix.."intensityDefaults",true)
end

local function setFireOption(field,value)
    fireOptions[field.key] = value
    local key = firePrefix..field.key
    if value==nil then ClearKey(key)
    elseif field.min then SetInt(key,value)
    else SetBool(key,value) end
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
end

local function isNight(minute)
    if minute>=0 then return minute<315 or minute>=1170 end
    return saved and (saved.nightlight[1]==true or (saved.skyboxbrightness[1] or 1)<=.10)
end

local function applyAmbient()
    restoreEnvironment()
    if ambient.sky==1 and ambient.minute==-1 and not fogs[ambient.fog].params then
        saved = nil
        return
    end
    if not saved then captureEnvironment() end

    local sky = skies[ambient.sky]
    local minute = ambient.minute
    local night = isNight(minute)
    local twilight = not night and ((minute>=315 and minute<435) or (minute>=1050 and minute<1170))
    if sky.box or minute>=0 then
        local clouds = sky.clouds or 1
        local daylight = minute>=0 and math.max(0,math.sin((minute-360)*math.pi/720)) or 1
        local box = sky.box or "day.dds"
        if clouds>=.84 then
            if night then box="night_clear.dds"
            elseif twilight then box=minute<720 and "cool_clear_sunrise.dds" or "sunset.dds" end
        end
        SetEnvironmentProperty("skybox",box)
        SetEnvironmentProperty("skyboxtint",1,1,1)
        SetEnvironmentProperty("skyboxrot",minute>=0 and ((minute-720)*.25)%360 or 0)
        SetEnvironmentProperty("skyboxbrightness",night and .075 or (twilight and .67 or .72+.10*daylight))
        SetEnvironmentProperty("sunBrightness",clouds*(night and .08 or (twilight and .85 or .85+2.55*daylight)))
        if night then SetEnvironmentProperty("sunColorTint",.48,.64,1)
        elseif twilight then SetEnvironmentProperty("sunColorTint",1,.62,.39)
        else SetEnvironmentProperty("sunColorTint",1,.94,.85) end
        SetEnvironmentProperty("sunGlare",night and 0 or .24*clouds)
        SetEnvironmentProperty("ambient",night and .40 or 1)
        SetEnvironmentProperty("constant",.002,.002,.002)
        SetEnvironmentProperty("exposure",night and .35 or 1,5)
        SetEnvironmentProperty("nightlight",night)
    end
    if sky.box then
        SetEnvironmentProperty("rain",sky.rain or 0)
        SetEnvironmentProperty("wetness",sky.rain and .57 or 0)
        SetEnvironmentProperty("wind",0,0,0)
    end
    if sky.rain then SetEnvironmentProperty("ambience","outdoor/rain_light.ogg")
    elseif night then SetEnvironmentProperty("ambience","outdoor/night.ogg") end

    local fog = fogs[ambient.fog==1 and (sky.fog or 6) or ambient.fog]
    if fog.params then
        SetEnvironmentProperty("fogType","linear")
        SetEnvironmentProperty("fogParams",unpack(fog.params))
        SetEnvironmentProperty("fogHeightOffset",0)
        SetEnvironmentProperty("fogScale",fog.scale)
        SetEnvironmentProperty("sunFogScale",fog.sun)
        if night then SetEnvironmentProperty("fogColor",.022,.031,.048)
        else SetEnvironmentProperty("fogColor",.64,.70,.77) end
    end
end

local function publish()
    local state = {auto=auto,wait=nextFront and math.max(0,math.ceil(nextFront-clock)),
        fireOptions=fireOptions,fireConflict=otherFireController(),showDispatchShortcut=showDispatchShortcut,
        autoWildfire=autoWildfire,wildfireDuration=wildfireDuration,sky=ambient.sky,minute=ambient.minute,fog=ambient.fog}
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
        state.fireFronts = #current.startingPoints
        state.structureIgnitions = current.structureIgnitions
        state.tornadoCuts = current.tornadoCuts
        state.lineSnaps = current.lineSnaps
        state.lastSnap = current.lastSnap
        state.direction = current.direction
        state.plumes = current.plumes
    end
    shared.weather = state
end

local function endEvent()
    restoreNativeFireOptions()
    current = nil
    applyAmbient()
    nextFront = auto and clock + 35 or nil
    publish()
end

local function groundNear(point)
    local start = VecAdd(point,Vec(0,15,0))
    local hit,distance = QueryRaycast(start,Vec(0,-1,0),44)
    return hit and VecAdd(start,Vec(0,-distance,0)) or point
end

local function tornadoGround(point)
    local start = VecAdd(point,Vec(0,1.25,0))
    QueryRequire("static physical")
    local hit,distance = QueryRaycast(start,Vec(0,-1,0),8)
    return hit and VecAdd(start,Vec(0,-distance,0)) or point
end

local function burnableFace(shape,surface,normal)
    if IsPointInWater(surface) then return false end
    local inside = VecSub(surface,VecScale(normal,.025))
    local material = GetShapeMaterialAtPosition(shape,inside)
    if flammable[material] then return material end
    material = GetShapeMaterialAtPosition(shape,surface)
    if flammable[material] then return material end
end

local function structuralFuel(shape,material)
    if material=="foliage" or HasTag(shape,"tree") then return false end
    if HasTag(shape,"building") or HasTag(shape,"roof") or HasTag(shape,"wall") then return true end
    local low,high = GetShapeBounds(shape)
    local width,height,depth = high[1]-low[1],high[2]-low[2],high[3]-low[3]
    local long,short = math.max(width,depth),math.min(width,depth)
    return long>=3.5 and (short>=2 or (height>=2 and short>=.15))
end

local function fuelHit(start,direction,range,player)
    QueryRejectPlayer(player)
    local hit,distance,normal,shape = QueryRaycast(start,direction,range)
    if not hit or not shape or shape==0 then return end
    local surface = VecAdd(start,VecScale(direction,distance))
    local material = burnableFace(shape,surface,normal)
    if material then
        return {surface=surface,normal=normal,shape=shape,structure=structuralFuel(shape,material)}
    end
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
    local origin = pos
    if kind==3 then origin=tornadoGround(VecAdd(pos,VecScale(direction,16)))
    elseif kind~=4 then origin=groundNear(VecAdd(pos,VecScale(direction,36))) end
    current = {
        id=serial,kind=kind,level=level,power=kind==3 and tornadoProfiles[level].power or strengths[level],finish=clock+length,since=clock,
        night=isNight(ambient.minute),
        origin=origin,center=origin,direction=direction,heading=math.atan2(direction[3],direction[1]),
        update=clock,lightning=clock+3,flash=0,seeds=0,structureIgnitions=0,fireAt=clock,impulseAt=clock,
        player=player,search=0,fires={},nextSource=1,startingPoints={},plumes={},tornadoCuts=0,lineSnaps=0,
        searchAngle=kind==4 and math.random()*math.pi*2 or nil,fireStatus=kind==4 and "searching" or nil
    }
    nextFront = nil
    publish()
end

local function safeIndex(value,count)
    return type(value)=="number" and value%1==0 and value>=1 and value<=count
end

local function customSeconds(value)
    if type(value)=="number" and value%1==0 and value>=customMin and value<=customMax then return value end
end

local function formatTime(value)
    return string.format("%d:%02d",math.floor(value/60),value%60)
end

local function readDuration(value)
    local minutes,seconds = value:match("^(%d%d?):([0-5]%d)$")
    if minutes then return customSeconds(tonumber(minutes)*60+tonumber(seconds)) end
end

local function readClock(value)
    local hours,minutes = value:match("^(%d%d?):([0-5]%d)$")
    if hours and tonumber(hours)<24 then return tonumber(hours)*60+tonumber(minutes) end
end

function server.weatherCommand(key,action,kind,level,length,autoCategory)
    if not host or not IsPlayerHost(host) or key~=hostKey or clock<nextCommand then return end
    nextCommand = clock+.25
    local seconds = safeIndex(length,#durations) and durations[length] or customSeconds(length)
    if action=="clear" then
        auto = false
        endEvent()
    elseif action=="ambient" and safeIndex(kind,#skies) and safeIndex(length,#fogs)
        and (level==-1 or (type(level)=="number" and level%1==0 and level>=0 and level<1440)) then
        ambient = {sky=kind,minute=level,fog=length}
        if not current then applyAmbient() end
        publish()
    elseif action=="auto" and safeIndex(level,#levels) and seconds then
        auto = not auto
        autoStrength,autoDuration = level,seconds
        if safeIndex(autoCategory,#tornadoProfiles) then autoTornadoLevel=autoCategory end
        nextFront = auto and not current and clock+12 or nil
        publish()
    elseif action=="start" and safeIndex(kind,#profiles)
        and safeIndex(level,kind==3 and #tornadoProfiles or #levels) and seconds then
        startEvent(kind,level,seconds,host)
    elseif action=="tornadoLevel" and current and current.kind==3 and safeIndex(level,#tornadoProfiles) then
        current.level,current.power = level,tornadoProfiles[level].power
        publish()
    elseif action=="wildfireDuration" and (kind==false or customSeconds(kind)) then
        wildfireDuration = customSeconds(kind)
        if wildfireDuration then SetInt(durationKey,wildfireDuration) else ClearKey(durationKey) end
        publish()
    elseif action=="dispatchShortcut" and type(kind)=="boolean" then
        showDispatchShortcut = kind
        SetBool(dispatchShortcutKey,showDispatchShortcut)
        publish()
    elseif action=="autoWildfire" and type(kind)=="boolean" then
        autoWildfire = kind
        publish()
    elseif action=="resetFire" or action=="highFire" then
        for _,field in ipairs(fireFields) do
            local value = action=="highFire" and highPreset[field.key] or nil
            if value==nil and not field.byIntensity then value=field.default end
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
    local radius = vortex and (tornadoProfiles[event.level].radius+7) or 37
    local lower = Vec(radius,7,radius)
    local upper = Vec(radius,vortex and 30 or 14,radius)
    QueryRequire("dynamic physical")
    local bodies = QueryAabbBodies(VecSub(center,lower),VecAdd(center,upper))
    local affected = 0
    local maxMass = vortex and tornadoProfiles[event.level].mass or 1200
    for _,body in ipairs(bodies) do
        if affected>=24 then break end
        if IsBodyDynamic(body) and GetBodyVehicle(body)==0 and GetBodyPlayer(body)==0 then
            local mass = GetBodyMass(body)
            local point = TransformToParentPoint(GetBodyTransform(body),GetBodyCenterOfMass(body))
            local delta = VecSub(point,center)
            local distance = VecLength(Vec(delta[1],0,delta[3]))
            if mass>=1 and mass<maxMass and distance<radius and VecLength(GetBodyVelocity(body))<29 then
                local push = wind
                local falloff = 1-distance/radius
                if vortex then
                    local radial = VecNormalize(Vec(delta[1]+.01,0,delta[3]))
                    push = Vec(-radial[3]*15-radial[1]*4,18,radial[1]*15-radial[3]*4)
                    point = VecAdd(point,VecScale(radial,.35))
                end
                ApplyBodyImpulse(body,point,VecScale(push,mass*falloff*event.power*(vortex and .55 or .058)))
                affected = affected+1
            end
        end
    end
end

local function structuralPoint(shape,center,probe,radius)
    if not IsHandleValid(shape) or HasTag(shape,"unbreakable") then return end
    local low,high = GetShapeBounds(shape)
    local width,height,depth = high[1]-low[1],high[2]-low[2],high[3]-low[3]
    local long,short = math.max(width,depth),math.min(width,depth)
    local wall = long>=2 and height>=1.6 and short<=5
    local raisedPanel = long>=2.5 and short>=1.2 and low[2]>=center[2]+1.4
    if not (wall or raisedPanel) or high[2]<center[2]+1.6 then return end

    local body = GetShapeBody(shape)
    if GetBodyVehicle(body)~=0 or GetBodyPlayer(body)~=0 then return end
    local hit,surface,normal = GetShapeClosestPoint(shape,probe)
    if not hit then return end
    local offset = VecSub(surface,center)
    local distance = VecLength(Vec(offset[1],0,offset[3]))
    if distance>radius or offset[2]<1 then return end

    local point = VecSub(surface,VecScale(normal,.10))
    if structuralMaterials[GetShapeMaterialAtPosition(shape,point)] or
        structuralMaterials[GetShapeMaterialAtPosition(shape,surface)] then
        return point,distance
    end
end

local function tearStructures(event,power)
    local profile = tornadoProfiles[event.level]
    local center,radius = event.center,profile.radius
    local minimum,maximum = VecSub(center,Vec(radius,.4,radius)),VecAdd(center,Vec(radius,16,radius))
    QueryRequire("physical")
    local shapes = QueryAabbShapes(minimum,maximum)
    local cuts = 0
    for _=1,math.min(#shapes,64) do
        local shape = shapes[event.search%#shapes+1]
        event.search = event.search+1
        local phase = event.search*.76
        local probe = VecAdd(center,Vec(math.cos(phase)*radius*.45,4.1+1.9*math.sin(phase),math.sin(phase)*radius*.45))
        local point,distance = structuralPoint(shape,center,probe,radius)
        if point then
            local force = (.60+.40*power)*(1-.42*distance/radius)
            if MakeHole(point,profile.soft*force,profile.medium*force,profile.hard*force)>0 then
                cuts = cuts+1
                event.tornadoCuts = event.tornadoCuts+1
                if cuts>=profile.cuts then return end
            end
        end
    end
end

local function findPowerLines()
    -- Oak Street tags the crossarms, while the ropes themselves are untagged.
    local poles,lines = {},{}
    for _,shape in ipairs(FindShapes("elec",true)) do
        local low,high = GetShapeBounds(shape)
        if high[1]-low[1]<6 and high[3]-low[3]<6 then
            poles[#poles+1] = {low=low,high=high}
        end
    end
    local function nearPole(point)
        for _,pole in ipairs(poles) do
            local low,high = pole.low,pole.high
            if point[1]>=low[1]-1.5 and point[1]<=high[1]+1.5 and
                point[2]>=low[2]-1.5 and point[2]<=high[2]+1.5 and
                point[3]>=low[3]-1.5 and point[3]<=high[3]+1.5 then return true end
        end
        return false
    end
    for _,joint in ipairs(FindJoints("",true)) do
        if GetJointType(joint)=="rope" and not IsJointBroken(joint) and not HasTag(joint,"unbreakable") then
            local points = GetRopeNumberOfPoints(joint)
            if points>1 then
                local first,last = GetRopePointPosition(joint,1),GetRopePointPosition(joint,points)
                if first and last then
                    local span = VecSub(last,first)
                    local overhead = span[1]^2+span[3]^2>=81 and math.abs(span[2])<4
                    if HasTag(joint,"powerline") or (overhead and nearPole(first) and nearPole(last)) then
                        lines[#lines+1] = joint
                    end
                end
            end
        end
    end
    return lines
end

local function closestWirePoint(joint,count,center,radius)
    local nearest,closest = nil,radius^2
    local a = GetRopePointPosition(joint,1)
    for i=2,count do
        local b = GetRopePointPosition(joint,i)
        if not a or not b then return nearest end
        local d,c = VecSub(b,a),VecSub(center,a)
        local t = math.max(0,math.min(1,(c[1]*d[1]+c[3]*d[3])/math.max(.001,d[1]^2+d[3]^2)))
        local onRope = VecAdd(a,VecScale(d,t))
        local x,y,z = onRope[1]-center[1],onRope[2]-center[2],onRope[3]-center[3]
        local distance = x*x+z*z
        if y>=3 and y<=21 and distance<closest then nearest,closest=onRope,distance end
        a = b
    end
    return nearest
end

local function snapPowerLines(event,envelope)
    local profile = tornadoProfiles[event.level]
    if profile.wires==0 or envelope<.48 then return end
    event.powerLines = event.powerLines or findPowerLines()
    local center = event.center
    local radius = profile.radius*(.34+.66*envelope)
    local budget = profile.wires
    for i=#event.powerLines,1,-1 do
        local joint = event.powerLines[i]
        if not IsHandleValid(joint) or IsJointBroken(joint) then
            table.remove(event.powerLines,i)
        else
            local low,high = GetRopeBounds(joint)
            if low and high and low[1]<center[1]+radius and high[1]>center[1]-radius and
                low[3]<center[3]+radius and high[3]>center[3]-radius then
                local count = GetRopeNumberOfPoints(joint)
                local point = closestWirePoint(joint,count,center,radius)
                if point then
                    BreakRope(joint,point)
                    table.remove(event.powerLines,i)
                    event.lineSnaps = event.lineSnaps+1
                    event.lastSnap = point
                    budget = budget-1
                    if budget==0 then break end
                end
            end
        end
    end
end

local function findFuel(event,center,radius,spacing,source,heading)
    local scan = source or event
    local fallback
    for _=1,24 do
        local sample = scan.search%96
        scan.search = scan.search+1
        local angle = heading+sample*2.399963
        if source and sample%3~=0 then angle = heading+math.sin(sample*2.399963)*1.3 end
        local distance = radius*math.sqrt(((sample*37)%96+.5)/96)
        local offset = Vec(math.cos(angle)*distance,0,math.sin(angle)*distance)
        local probe = VecAdd(center,offset)
        local fuel
        if sample%3==2 then
            -- Side probes can reach walls and trunks under a canopy or overhang.
            local across = VecAdd(probe,Vec(0,source and .5 or 2,0))
            fuel = fuelHit(across,Vec(-math.cos(angle),0,-math.sin(angle)),math.min(6,distance),event.player)
        else
            local height = source and math.min(12,radius+1) or 32
            fuel = fuelHit(VecAdd(probe,Vec(0,height,0)),Vec(0,-1,0),height+(source and radius or 20),event.player)
        end
        if fuel and (not source or VecLength(VecSub(fuel.surface,center))<=radius) and not QueryClosestFire(fuel.surface,spacing) then
            local separated = true
            if not source then
                for _,point in ipairs(event.startingPoints) do
                    if VecLength(VecSub(fuel.surface,point))<spacing then separated=false; break end
                end
            end
            if separated then
                if fuel.structure then return fuel end
                fallback = fallback or fuel
            end
        end
    end
    return fallback
end

local retryOffsets = {{depth=-.025,side=0},{depth=.04,side=.12},{depth=.04,side=-.12}}

local function retryIgnition(event,pending)
    local fuel = pending.fuel
    if GetFireCount()>=fireOptions.maxNative or #event.fires>=fireOptions.maxTracked or
        not IsHandleValid(fuel.shape) then return false end

    local tangent = Vec(-fuel.normal[3],0,fuel.normal[1])
    tangent = VecLength(tangent)>.05 and VecNormalize(tangent) or Vec(1,0,0)
    for index=pending.retries+1,#retryOffsets do
        local offset = retryOffsets[index]
        local surface = VecAdd(fuel.surface,VecScale(tangent,offset.side))
        if burnableFace(fuel.shape,surface,fuel.normal) then
            local point = VecAdd(surface,VecScale(fuel.normal,offset.depth))
            if not IsPointInWater(point) then
                SpawnFire(point)
                pending.retries,pending.expires = index,clock+.72
                if event.seeds==0 then event.fireStatus = "relighting" end
                return true
            end
        end
    end
    return false
end

local function confirmIgnition(event)
    local pending = event.pending
    if not pending then return true end
    local caught,position = QueryClosestFire(pending.fuel.surface,.8)
    if not caught and clock<pending.expires then return false end
    if not caught and retryIgnition(event,pending) then return false end
    event.pending = nil
    if not caught then return true end

    event.seeds = event.seeds+1
    if pending.fuel.structure then event.structureIgnitions = event.structureIgnitions+1 end
    if not pending.source then table.insert(event.startingPoints,position) end
    event.fires[#event.fires+1] = {point=position,lastAttempt=clock,search=0}
    event.plumes[(event.seeds-1)%6+1] = position
    if event.seeds==1 then event.center = position end
    event.fireStatus = "burning"

    if pending.source and fireOptions.despawn and not otherFireController() and
        VecLength(VecSub(position,pending.source))>1.25 then
        local span = Vec(.6,.6,.6)
        local low,high = VecSub(pending.source,span),VecAdd(pending.source,span)
        if QueryAabbFireCount(low,high)>10 then RemoveAabbFires(low,high) end
    end
    return true
end

local function tryIgnition(event,fuel,source)
    SpawnFire(VecAdd(fuel.surface,VecScale(fuel.normal,.025)))
    event.pending = {fuel=fuel,source=source,retries=0,expires=clock+.72}
    if event.seeds==0 then event.fireStatus = "igniting" end
end

local function nextSpreadSource(event,reaction)
    local fires = event.fires
    for _=1,math.min(#fires,12) do
        if #fires==0 then return end
        local index = (event.nextSource-1)%#fires+1
        local source = fires[index]
        local burning = QueryClosestFire(source.point,1.5)
        if not burning then
            table.remove(fires,index)
        else
            event.nextSource = index+1
            if #fires<fireOptions.maxTracked and clock-source.lastAttempt>=reaction then
                return source
            end
        end
    end
end

local function seedWildfire(event,bearing)
    if not confirmIgnition(event) or clock<event.fireAt then return end
    local profile = wildfireProfiles[event.level]
    local elapsed = clock-event.since
    event.fireAt = clock+profile.interval
    if GetFireCount()>=fireOptions.maxNative then
        event.fireStatus = "atLimit"
        return
    end
    local reaction = fireOptions.reaction or profile.reaction
    local source = nextSpreadSource(event,reaction)
    local targets = fireOptions.spread and math.min(profile.fronts,fireOptions.maxTracked) or 1
    local opening = #event.startingPoints<targets and (elapsed<24 or event.seeds==0)
    if opening and #event.fires<fireOptions.maxTracked then
        local range = math.min(profile.searchRange*1.45,profile.searchRange+math.floor(event.search/96)*10)
        local angle = event.searchAngle+math.floor(event.search/96)*.74
        local fuel = findFuel(event,event.origin,range,profile.separation,nil,angle)
        if fuel then
            tryIgnition(event,fuel)
            return
        elseif event.seeds==0 then
            event.fireStatus = elapsed>=12 and "noFuel" or "searching"
            return
        end
    end
    if #event.fires==0 then
        event.fireStatus = "out"
        return
    end
    event.fireStatus = "burning"
    if not fireOptions.spread or not source then return end
    source.lastAttempt = clock
    local fuel = findFuel(event,source.point,fireOptions.radius or profile.radius,1,source,bearing)
    if fuel then tryIgnition(event,fuel,source.point) end
end

local function updateFront(event)
    local profile = profiles[event.kind]
    local elapsed = clock-event.since
    local envelope = math.min(1,.18+elapsed/7,math.max(.18,(event.finish-clock)/9))
    local gust = .66+.22*math.sin(elapsed*.83)+.12*math.sin(elapsed*2.3)
    local bearing = event.heading+math.sin(elapsed*.18)*(event.kind==5 and 2 or .28)
    event.eye = event.kind==5 and (elapsed%82)>32 and (elapsed%82)<46
    local power = event.power*envelope*(event.eye and .18 or 1)
    local smoky = event.kind==4
    local windSpeed = smoky and 9+8*event.power or profile.wind
    local wind = Vec(math.cos(bearing)*windSpeed*gust*power,0,math.sin(bearing)*windSpeed*gust*power)
    local rain = profile.rain*power
    if event.kind==3 then
        local direction = event.direction
        local drift = VecScale(Vec(-direction[3],0,direction[1]),5*math.sin(elapsed*.20))
        local nextPoint = VecAdd(VecAdd(event.origin,VecScale(direction,elapsed*2.3)),drift)
        nextPoint[2] = event.center[2]
        event.center = tornadoGround(nextPoint)
    end
    SetEnvironmentProperty("rain",rain)
    SetEnvironmentProperty("wind",wind[1],wind[2],wind[3])
    SetEnvironmentProperty("wetness",profile.wet)
    SetEnvironmentProperty("skybox",event.kind==3 and "tornado.dds" or "cloudy.dds")
    local smoke = smoky and math.min(1,event.seeds/8)*power or 0
    local light = event.night and .20 or 1
    SetEnvironmentProperty("skyboxbrightness",profile.sky*(1-.24*smoke)*light)
    SetEnvironmentProperty("sunBrightness",profile.sky*(1-.38*smoke)*light)
    SetEnvironmentProperty("fogColor",smoky and .38+.10*smoke or .21,smoky and .24-.025*smoke or .23,smoky and .13 or .27)
    local visibility = event.eye and 220 or profile.visibility*(1-.53*smoke)
    SetEnvironmentProperty("fogType","linear")
    SetEnvironmentProperty("fogParams",4,visibility,0.9,1.3)
    SetEnvironmentProperty("fogHeightOffset",0)
    SetEnvironmentProperty("fogScale",1)
    SetEnvironmentProperty("sunFogScale",.24)
    SetEnvironmentProperty("ambience",rain>.52 and "outdoor/rain_heavy.ogg"
        or (rain>.10 and "outdoor/rain_light.ogg" or "outdoor/wind.ogg"))
    if profile.thunder and not event.eye and clock>=event.lightning then
        event.flash = event.flash+1
        event.lightning = clock+math.random(7,16)/event.power
    end
    if (event.kind==2 or event.kind==3 or event.kind==5) and clock>=event.impulseAt then
        if event.kind==3 then
            snapPowerLines(event,envelope)
            tearStructures(event,envelope)
        end
        pushDebris(event,wind)
        event.impulseAt = clock+.40
    end
    if smoky then seedWildfire(event,bearing) end
    publish()
end

function server.init()
    loadFireOptions()
    showDispatchShortcut = GetBool(dispatchShortcutKey)
    wildfireDuration = customSeconds(GetInt(durationKey))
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
        repeat autoIndex = autoIndex%#AUTO+1 until AUTO[autoIndex]~=4 or autoWildfire
        local kind = AUTO[autoIndex]
        local level = (kind==3 and autoTornadoLevel) or (kind==4 and 3) or autoStrength
        startEvent(kind,level,(kind==4 and wildfireDuration) or autoDuration,host)
    elseif not current and auto and math.floor(clock)~=math.floor(clock-dt) then
        publish()
    end
end

function server.destroy()
    restoreEnvironment()
    saved = nil
    restoreNativeFireOptions()
end

function client.weatherKey(key)
    if IsPlayerHost(GetLocalPlayer()) then clientKey = key end
end

function client.init()
    thunder,roar = LoadSound("thunder0.ogg"),LoadLoop("tornado.ogg")
    dustAt,smokeAt,open,fireMenu = 0,0,false,false
end

local function wildfireSmoke(plumes,camera)
    ParticleReset()
    ParticleType("smoke")
    ParticleColor(.23,.17,.13,.39,.34,.30)
    ParticleAlpha(.72,0,"smooth",.12,.44)
    ParticleRadius(1.1,5.4,"smooth")
    ParticleDrag(.13)
    for _,point in ipairs(plumes) do
        if VecLength(VecSub(point,camera))<180 and QueryClosestFire(point,1.5) then
            local pos = VecAdd(point,Vec(0,1.2,0))
            SpawnParticle(pos,Vec(1.1,4,.6),5.2)
        end
    end
end

local function funnel(center,direction,category,now,distant)
    local profile = tornadoProfiles[category]
    local height,width = profile.height,profile.width
    local rings = distant and 13 or 17+category*2
    local spin = now*(2.7+.22*category)
    ParticleReset()
    ParticleType("smoke")
    ParticleColor(.36,.36,.39,.19,.21,.26)
    ParticleAlpha(.80,0,"smooth",.04,.45)
    ParticleDrag(.65)
    for i=1,rings do
        local t = (i-.5)/rings
        local y = t*height
        local bend = -.34*width*t*t
        local base = VecAdd(center,Vec(direction[1]*bend+width*.10*math.sin(t*5+now*.8)*t,
            y,direction[3]*bend+width*.08*math.cos(t*5+now*.8)*t))
        local radius = width*(.16+.67*t^1.4+.17*t^6)
        local angle = spin-t*8
        ParticleRadius(1+radius*.31,1.8+radius*.43,"linear")
        for j=0,1 do
            local x,z = math.cos(angle+j*math.pi),math.sin(angle+j*math.pi)
            SpawnParticle(VecAdd(base,Vec(x*radius,0,z*radius)),Vec(-z*2.6,1.8,x*2.6),1.42)
        end
        if i%4==0 then SpawnParticle(base,Vec(0,2.2,0),1.70) end
    end

    -- Broad low cloud at the top and a separate skirt where the funnel touches down.
    ParticleColor(.30,.32,.37,.23,.25,.30)
    ParticleAlpha(.58,0,"smooth",.07,.42)
    ParticleRadius(2.1+width*.28,3.2+width*.36,"linear")
    for i=1,(distant and 5 or 9) do
        local angle = spin*.32+i*2.39996
        local x,z = math.cos(angle),math.sin(angle)
        local radius = width*(.85+.11*(i%5))
        local base = VecAdd(center,Vec(x*radius-direction[1]*width*.34,height+i%3,z*radius-direction[3]*width*.34))
        SpawnParticle(base,Vec(-z*2.1,.6,x*2.1),2.35)
    end
    ParticleColor(.36,.26,.19,.27,.23,.21)
    ParticleAlpha(.68,0,"smooth",.03,.35)
    ParticleRadius(1.1+width*.12,2.1+width*.18,"linear")
    for i=1,(distant and 6 or 10) do
        local angle = spin*1.5+i*2.39996
        local x,z = math.cos(angle),math.sin(angle)
        local radius = width*(.23+.09*(i%5))
        SpawnParticle(VecAdd(center,Vec(x*radius,.75+(i%3)*.65,z*radius)),Vec(-z*5,1.1+i%3,x*5),1.3)
    end
end

local function lineFlash(point)
    PointLight(point,.47,.72,1,1.8)
    ParticleReset()
    ParticleColor(.56,.81,1,1,.67,.25)
    ParticleRadius(.05,.015)
    ParticleEmissive(8,2)
    ParticleGravity(-9)
    ParticleStretch(2)
    for i=1,12 do
        local angle = i*2.39996
        SpawnParticle(point,Vec(math.cos(angle)*3.5,1+i%3,math.sin(angle)*3.5),.30+i%3*.08)
    end
end

function client.tick(dt)
    local player = GetLocalPlayer()
    local state = shared.weather
    if IsPlayerHost(player) and clientKey then
        if not GetBool(menuReady) then SetBool(menuReady,true) end
        local shortcutVisible = state and state.showDispatchShortcut==true or false
        if GetBool(fireMenuReady)~=shortcutVisible then SetBool(fireMenuReady,shortcutVisible) end
        if GetBool(fireMenuRequest) then
            ClearKey(fireMenuRequest)
            if shortcutVisible then open,fireMenu,fireSlider,selected,skyDraft = true,true,nil,4,nil end
        elseif GetBool(menuRequest) then
            ClearKey(menuRequest)
            open,fireMenu,fireSlider,skyDraft = true,false,nil,nil
        elseif InputPressed("f10") and not GetBool("proxchat.typing."..player) then
            open=not open
            fireMenu,fireSlider,skyDraft = false,nil,nil
        end
        if not GetBool("level.thunderbuddies.livingworld.fieldbook") and PauseMenuButton("Weather","bottom_bar") then
            open,fireMenu,skyDraft = true,false,nil
            SetPaused(false)
        end
        if open and InputPressed("esc") then
            if fireMenu or skyDraft then fireMenu,fireSlider,skyDraft=false,nil,nil else open=false end
        end
    else
        open,skyDraft = false,nil
        if GetBool(menuReady) then ClearKey(menuReady) end
        if GetBool(menuRequest) then ClearKey(menuRequest) end
        if GetBool(fireMenuReady) then ClearKey(fireMenuReady) end
        if GetBool(fireMenuRequest) then ClearKey(fireMenuRequest) end
    end
    if not state or not state.kind then thunderAt,funnelEvent=nil,nil; return end
    local now = GetTime()
    local center, camera = state.center, GetCameraTransform().pos
    local distance = VecLength(VecSub(center,camera))
    if state.kind==4 and state.level==3 and state.plumes and now>=smokeAt then
        wildfireSmoke(state.plumes,camera)
        smokeAt=now+.55
    end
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
    if state.kind==3 then
        if funnelEvent~=state.id then
            funnelEvent,funnelCenter,lastLineSnap,dustAt = state.id,center,state.lineSnaps,now
        end
        funnelCenter = VecAdd(funnelCenter,VecScale(VecSub(center,funnelCenter),math.min(1,(dt or .016)*10)))
        if distance<170 and now>=dustAt then
            local distant = distance>86
            funnel(funnelCenter,state.direction,state.level,now,distant)
            dustAt = now+(distant and .20 or .14)
        end
        if distance<125 then PlayLoop(roar,funnelCenter,.38) end
        if state.lineSnaps~=lastLineSnap then
            lastLineSnap = state.lineSnaps
            if state.lastSnap and VecLength(VecSub(state.lastSnap,camera))<100 then lineFlash(state.lastSnap) end
        end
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

local function skyButton(x,y,w,h,label,active)
    UiPush(); UiTranslate(x,y); UiFont("bold.ttf",16); UiColor(1,1,1)
    local clicked = button(label,w,h,active)
    UiPop()
    return clicked
end

local function clockText(minute)
    return string.format("%02d:%02d",math.floor(minute/60),minute%60)
end

local function drawSkyAndTime(state)
    local draft = skyDraft
    local w,h = 720,480
    UiPush(); UiAlign("left top")
    UiTranslate(UiCenter(),UiMiddle()); UiScale(math.min(1,UiWidth()/780,UiHeight()/535))
    UiTranslate(-w/2,-h/2)
    UiColor(.045,.075,.112,.98); UiRect(w,h)
    UiColor(.26,.62,.90); UiRect(w,3)
    at(24,17,"THUNDER BUDDIES STUDIOS",13,true)
    at(24,36,"Sky & Time",32)
    if skyButton(539,23,96,33,"Events",false) then skyDraft=nil end
    if skyButton(643,23,53,33,"Close",false) then open,skyDraft=false,nil end
    at(24,78,(state.kind and "After event" or "Live").."  ·  "..skies[state.sky].name.."  /  "..
        (state.minute<0 and "Map time" or clockText(state.minute)).."  /  "..
        (state.fog==6 and "Map fog" or "Fog "..fogs[state.fog].name:lower()),15,true)
    UiPush(); UiTranslate(24,104); UiColor(.23,.33,.42); UiRect(672,1); UiPop()

    at(24,121,"Sky & weather",19)
    for i,sky in ipairs(skies) do
        if skyButton(24+(i-1)%4*170,150+math.floor((i-1)/4)*39,162,33,sky.name,draft.sky==i) then
            draft.sky=i
        end
    end

    at(24,238,"Time of day",19)
    at(506,240,"24-hour clock",15,true)
    UiPush(); UiTranslate(608,232); UiColor(.16,.21,.27); UiRect(88,29)
    UiTranslate(9,4); UiColor(1,1,1); UiFont("regular.ttf",17)
    local typed = string.sub(UiTextInput(draft.time,70,23) or draft.time,1,5)
    UiPop()
    if typed~=draft.time then draft.time,draft.useMap=typed,false end
    local minute = draft.useMap and -1 or readClock(draft.time)
    for i,time in ipairs(times) do
        if skyButton(24+(i-1)*97,270,90,33,time.name,minute==time.minute) then
            draft.useMap=time.minute<0
            draft.time=clockText(draft.useMap and 720 or time.minute)
            minute=time.minute
        end
    end

    at(24,320,"Atmospheric fog",19)
    at(392,323,"Auto follows the selected weather preset.",14,true)
    for i,fog in ipairs(fogs) do
        if skyButton(24+(i-1)*113,350,107,33,fog.name,draft.fog==i) then draft.fog=i end
    end

    UiPush(); UiTranslate(24,398); UiColor(.23,.33,.42); UiRect(672,1); UiPop()
    local dirty=minute~=state.minute or draft.sky~=state.sky or draft.fog~=state.fog
    local hint=not minute and "Enter a time from 00:00 to 23:59."
        or (state.kind and "Conditions apply after the current event ends.")
        or (dirty and "Apply to update the whole lobby." or "Conditions are applied for this session.")
    at(24,432,hint,15,true)
    if skyButton(411,416,122,36,"Reset to map",false) then
        draft.sky,draft.useMap,draft.time,draft.fog=1,true,"12:00",1
        ServerCall("server.weatherCommand",clientKey,"ambient",1,-1,1)
    end
    if skyButton(545,416,151,36,"Apply conditions",minute~=nil and dirty) and minute and dirty then
        ServerCall("server.weatherCommand",clientKey,"ambient",draft.sky,minute,draft.fog)
    end
    UiPop()
end

local fireStatusText = {
    searching="Searching for burnable material",
    noFuel="Still searching for burnable material",
    igniting="Checking native ignition",
    relighting="Retrying on a burnable surface",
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

local function fireControl(x,y,index,field,value,automatic)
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
        UiAlign("center middle"); UiText((automatic and fireSlider~=index and "Auto · " or "")..tostring(value))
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
    UiTranslate(0,88)
    if legacyButton(state.autoWildfire and "Auto Wildfire on" or "Auto Wildfire off",state.autoWildfire) then
        ServerCall("server.weatherCommand",clientKey,"autoWildfire",not state.autoWildfire)
    end
    if GetBool("mods.available.steam-3847418870.active") or GetBool("mods.available.local-oak-crew-online.active") then
        UiTranslate(0,44)
        local visible = state.showDispatchShortcut==true
        if legacyButton(visible and "Hide Dispatch shortcut" or "Show Dispatch shortcut",false) then
            ServerCall("server.weatherCommand",clientKey,"dispatchShortcut",not visible)
        end
    end
    UiPop()
    UiPush(); UiTranslate(576,216)
    legacyButton("Fire Spread",true)
    UiPop()
    if durationDraft==nil or durationSaved~=state.wildfireDuration then
        durationSaved = state.wildfireDuration
        durationDraft = formatTime(durationSaved or durations[wildfirePreset or duration])
    end
    at(576,292,"Wildfire duration",23)
    at(576,323,"Enter minutes and seconds (0:30 to 60:00).",16,true)
    UiPush(); UiTranslate(576,348)
    UiColor(.10,.13,.17); UiRect(136,34)
    UiTranslate(9,4); UiColor(1,1,1); UiFont("regular.ttf",20)
    durationDraft = string.sub(UiTextInput(durationDraft,118,26) or durationDraft,1,5)
    UiPop()
    local seconds = readDuration(durationDraft)
    UiPush(); UiTranslate(724,348); UiColor(1,1,1); UiFont("bold.ttf",15)
    if button("Save duration",153,34,seconds~=nil) and seconds then
        ServerCall("server.weatherCommand",clientKey,"wildfireDuration",seconds)
        wildfirePreset = nil
    end
    UiPop()
    at(576,397,not seconds and "Enter a duration such as 2:45." or (durationSaved and
        ("Saved for manual and automatic Wildfire: "..formatTime(durationSaved)) or "Using the Weather Control presets."),14,true)
    if durationSaved then
        UiPush(); UiTranslate(576,426); UiColor(1,1,1); UiFont("regular.ttf",15)
        if button("Use Weather Control presets",245,33,false) then
            ServerCall("server.weatherCommand",clientKey,"wildfireDuration",false)
        end
        UiPop()
    end
    local values = state.fireOptions or {}
    local level = state.kind==4 and state.level or wildfireStrength
    local fireProfile = wildfireProfiles[level]
    for i,field in ipairs(fireFields) do
        local value = values[field.key]
        local automatic = field.byIntensity and value==nil
        if value==nil then value=automatic and fireProfile[field.key] or field.default end
        fireControl(976,216+(i-1)*55,i,field,value,automatic)
    end
    UiPush(); UiTranslate(976,656)
    if legacyButton("Set Default",false) then ServerCall("server.weatherCommand",clientKey,"resetFire") end
    UiTranslate(258,0)
    if legacyButton("Apply High preset",false) then ServerCall("server.weatherCommand",clientKey,"highFire") end
    UiPop()
    at(976,718,"Auto uses the "..levels[level]:lower().." wildfire intensity.",20)
    at(976,752,state.fireConflict and "Another fire mod is active. Native controls are suspended." or
        "The High preset uses the original ThiccSmoke & ThiccFire spread values.",16,true)
    UiPop()
end

local function drawBroadcast(state)
    local alert = alerts[state.kind]
    if not alert then return end
    local now = GetTime()
    if lastAlertId~=state.id then
        lastAlertId,alertUntil = state.id,now+15
        UiSound("MOD/audio/"..alert.file..".ogg",1)
    end
    if open or now>=alertUntil then return end
    local width = math.min(UiWidth()-24,600)
    UiPush(); UiTranslate(UiCenter()-width/2,116); UiAlign("left top")
    UiColor(.055,.075,.10,.97); UiRect(width,92)
    UiColor(1,.69,.29); UiRect(3,92)
    at(15,10,"THUNDER BUDDIES NATIONAL WEATHER BROADCAST",13,true)
    at(15,29,alert.warning,22)
    UiTranslate(15,58); UiFont("regular.ttf",16); UiColor(.93,.96,.99); UiWordWrap(width-30)
    UiText(alert.guidance); UiPop()
end

local function eventName(kind,level)
    return kind==3 and (tornadoProfiles[level].label.." Tornado") or profiles[kind].name
end

function client.draw()
    local state = shared.weather or {}
    drawBroadcast(state)
    if not open then
        if not state.kind then return end
        local label = eventName(state.kind,state.level) .. "   " .. formatTime(state.left)
        if state.eye then label = label .. "   ·   Eye passing" end
        if state.kind==3 and state.tornadoCuts and state.tornadoCuts>0 then
            label = label .. "   ·   " .. state.tornadoCuts .. (state.tornadoCuts==1 and " structural break" or " structural breaks")
        end
        if state.kind==3 and state.lineSnaps>0 then
            label = label .. "   ·   " .. state.lineSnaps .. (state.lineSnaps==1 and " line snapped" or " lines snapped")
        end
        if state.kind==4 then
            local status = fireStatusText[state.fireStatus]
            if state.fireStatus=="burning" then
                status = state.seeds.." confirmed " .. (state.seeds==1 and "ignition" or "ignitions") .. " · " ..
                    state.fireFronts .. (state.fireFronts==1 and " starting area" or " starting areas")
                if state.structureIgnitions>0 then status=status.." · "..state.structureIgnitions.." on structures" end
            end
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
    if skyDraft then drawSkyAndTime(state); return end
    UiPush()
    local scale=math.min(1,UiWidth()/790,UiHeight()/570)
    UiTranslate(UiCenter(),UiMiddle()); UiScale(scale); UiTranslate(-360,-258)
    UiAlign("left top"); UiColor(.045,.075,.112,.98); UiRect(720,516)
    UiColor(.26,.62,.90); UiRect(720,3)
    at(24,19,"THUNDER BUDDIES STUDIOS",14,true)
    at(24,43,"Weather Control",31)
    at(24,91,state.kind and ("Active · "..eventName(state.kind,state.level).." · "..state.left.."s left") or
        (state.auto and ("Next front in "..(state.wait or 0).."s") or "No active weather event"),17,true)
    if state.sky and skyButton(541,30,155,36,"Sky & Time",false) then
        skyDraft={sky=state.sky,fog=state.fog,useMap=state.minute<0,time=clockText(state.minute<0 and 720 or state.minute)}
    end
    for i,profile in ipairs(profiles) do
        UiPush(); UiTranslate(24,124+(i-1)*49); UiFont("bold.ttf",17); UiColor(1,1,1)
        if button(profile.name,202,39,i==selected) then selected=i end
        UiPop()
    end
    at(254,127,profiles[selected].name,25)
    at(254,168,profiles[selected].summary,17,true)
    if selected==4 then
        at(254,193,"Finds its own fuel. Severe starts up to eight fire fronts.",16,true)
    elseif selected==3 then
        at(254,193,"Face the street or building you want it to cross.",16,true)
    end
    local tornadoSelected = selected==3
    at(254,231,tornadoSelected and "Tornado category" or "Intensity",16,true)
    at(254,309,"Duration",16,true)
    local length = (selected==4 and (wildfirePreset or state.wildfireDuration)) or duration
    if tornadoSelected then
        for i,profile in ipairs(tornadoProfiles) do
            UiPush(); UiTranslate(254+(i-1)*66,252); UiFont("bold.ttf",17); UiColor(1,1,1)
            if button(profile.label,56,35,tornadoLevel==i) then tornadoLevel=i end
            UiPop()
        end
    end
    for i=1,3 do
        UiPush(); UiTranslate(254+(i-1)*133,252); UiFont("bold.ttf",17); UiColor(1,1,1)
        if not tornadoSelected and button(levels[i],122,35,(selected==4 and wildfireStrength or strength)==i) then
            if selected==4 then wildfireStrength=i else strength=i end
        end
        UiTranslate(0,77)
        if button(durationLabels[i],122,35,length==i) then
            if selected==4 then wildfirePreset=i else duration=i end
            length=i
        end
        UiPop()
    end
    if selected==4 then
        at(254,369,state.wildfireDuration and ("Saved Wildfire duration: "..formatTime(state.wildfireDuration)) or
            "Set a custom Wildfire duration in Fire Settings.",14,true)
        if state.wildfireDuration and wildfirePreset then
            UiPush(); UiTranslate(534,365); UiColor(1,1,1); UiFont("regular.ttf",13)
            if button("Use saved",108,20,false) then wildfirePreset=nil; length=state.wildfireDuration end
            UiPop()
        end
    end
    UiPush(); UiTranslate(254,388); UiFont("bold.ttf",17); UiColor(1,1,1)
    local level = (tornadoSelected and tornadoLevel) or (selected==4 and wildfireStrength) or strength
    local liveTornado = tornadoSelected and state.kind==3
    local startLabel = liveTornado and ("Restart "..tornadoProfiles[level].label) or ("Start "..eventName(selected,level))
    if button(startLabel.."  ·  "..formatTime(durations[length] or length),liveTornado and 228 or 388,44,true) then
        ServerCall("server.weatherCommand",clientKey,"start",selected,level,length)
        open=false
        wildfirePreset=nil
    end
    if liveTornado then
        UiTranslate(240,0)
        local changing = state.level~=tornadoLevel
        local label = (changing and "Apply " or "Running ")..tornadoProfiles[tornadoLevel].label
        if button(label,148,44,changing) and changing then
            ServerCall("server.weatherCommand",clientKey,"tornadoLevel",0,tornadoLevel)
            open=false
        end
    end
    UiPop()
    UiPush(); UiTranslate(24,462); UiFont("bold.ttf",16); UiColor(1,1,1)
    if button(state.auto and "Auto cycle on" or "Auto cycle off",158,33,state.auto) then
        ServerCall("server.weatherCommand",clientKey,"auto",0,strength,duration,tornadoLevel)
    end
    UiTranslate(172,0)
    if button("End event",152,33,false) then ServerCall("server.weatherCommand",clientKey,"clear") end
    UiTranslate(165,0)
    if button("Fire Settings",156,33,false) then fireMenu=true end
    UiTranslate(213,0)
    if button("Close",118,33,false) then open=false end
    UiPop(); UiPop()
end
