local Settings={}
LivingWorld.Settings=Settings
local unpack=table.unpack or unpack

Settings.skies={
    {"map","Map default"},{"extra","Extra clear"},{"clear","Clear"},{"partly","Partly cloudy"},
    {"cloudy","Cloudy"},{"overcast","Overcast"},{"rain","Rain"},{"foggy","Foggy"},{"winter","Winter storm"},
}
Settings.times={
    {-1,"Map time"},{360,"Dawn"},{540,"Morning"},{720,"Noon"},
    {900,"Afternoon"},{1110,"Dusk"},{0,"Night"},
}
Settings.fogs={
    {"auto","Auto"},{"off","Off"},{"low","Light"},{"medium","Medium"},{"high","Heavy"},{"map","Map fog"},
}
local skies={
    extra={box="day.dds",sun=1.15,fog="off"},clear={box="day.dds",sun=1,fog="low"},
    partly={box="cool_day.dds",sun=.84,fog="low"},cloudy={box="cloudy.dds",sun=.56,fog="low"},
    overcast={box="overcast_day.dds",sun=.31,fog="medium"},rain={box="cloudy.dds",sun=.23,fog="medium",rain=.55},
    foggy={box="overcast_day.dds",sun=.40,fog="high"},
    winter={box="cloudy.dds",sun=.36,fog="medium",snow=true},
}
local fogs={
    off={params={10000,20000,0,1},scale=0,sun=0},
    low={params={90,470,.38,3},scale=.50,sun=.12},
    medium={params={22,210,.61,3},scale=.80,sun=.24},
    high={params={0,95,.94,5},scale=1,sun=.32},
}
local keys={"skybox","skyboxrot","skyboxtint","skyboxbrightness","sunBrightness","sunColorTint","sunDir","sunGlare",
    "ambient","constant","exposure","nightlight","ambience","rain","wetness","snowamount","snowdir","wind",
    "fogColor","fogType","fogParams","fogHeightOffset","fogScale","sunFogScale",
    "ambientexponent","brightness","puddleamount","puddlesize","slippery","sunLength","sunSpread","waterhurt"}
local postKeys={"bloom","brightness","colorbalance","gamma","saturation"}

function Settings.capture()
    local state={sky="map",fog="auto",minute=-1,native={},post={}}
    for _,key in ipairs(keys) do state.native[key]={GetEnvironmentProperty(key)} end
    for _,key in ipairs(postKeys) do state.post[key]={GetPostProcessingProperty(key)} end
    return state
end

function Settings.clock(value)
    if type(value)~="string" then return end
    local hh,mm=value:match("^(%d%d?):([0-5]%d)$")
    if hh and tonumber(hh)<24 then return tonumber(hh)*60+tonumber(mm) end
end

function Settings.clockLabel(minute)
    if minute<0 then return "Map time" end
    return string.format("%02d:%02d",math.floor(minute/60),minute%60)
end

function Settings.restore(state)
    for _,key in ipairs(keys) do
        local native=state.native[key]
        if native[1]~=nil then SetEnvironmentProperty(key,unpack(native)) end
    end
    for _,key in ipairs(postKeys) do
        local native=state.post[key]
        if native[1]~=nil then SetPostProcessingProperty(key,unpack(native)) end
    end
end

function Settings.apply(state,group,value)
    if group=="sky" and (value=="map" or skies[value]) then state.sky=value
    elseif group=="fog" and (value=="auto" or value=="map" or fogs[value]) then state.fog=value
    elseif group=="time" and type(value)=="number" and value%1==0 and value>=-1 and value<1440 then state.minute=value
    elseif group=="reset" then state.sky,state.fog,state.minute="map","auto",-1
    else return false end
    Settings.restore(state)
    local sky,minute=skies[state.sky],state.minute
    local night
    if minute>=0 then night=minute<315 or minute>=1170
    else
        local box=tostring(state.native.skybox[1] or "")
        night=box:lower():find("night",1,true)~=nil or (state.native.skyboxbrightness[1] or 1)<.13
    end
    if sky or minute>=0 then
        local clouds=sky and sky.sun or 1
        local twilight=minute>=0 and not night and (minute<435 or minute>=1050)
        local daylight=minute>=0 and math.max(0,math.sin((minute-360)*math.pi/720)) or 1
        local box=sky and sky.box or "day.dds"
        if clouds>=.84 then
            if night then box="night_clear.dds"
            elseif twilight then box=minute<720 and "cool_clear_sunrise.dds" or "sunset.dds" end
        end
        SetEnvironmentProperty("skybox",box)
        SetEnvironmentProperty("skyboxtint",1,1,1)
        SetEnvironmentProperty("skyboxrot",minute>=0 and ((minute-720)*.25)%360 or 0)
        SetEnvironmentProperty("skyboxbrightness",night and .075 or (twilight and .67 or .61+.17*daylight))
        SetEnvironmentProperty("sunBrightness",clouds*(night and .08 or (twilight and .85 or .85+2.55*daylight)))
        SetEnvironmentProperty("sunDir","auto")
        if night then SetEnvironmentProperty("sunColorTint",.48,.64,1)
        elseif twilight then SetEnvironmentProperty("sunColorTint",1,.62,.39)
        else SetEnvironmentProperty("sunColorTint",1,.94,.85) end
        SetEnvironmentProperty("sunGlare",night and 0 or .24*clouds)
        SetEnvironmentProperty("ambient",night and .40 or 1)
        SetEnvironmentProperty("constant",.002,.002,.002)
        SetEnvironmentProperty("exposure",night and .35 or 1,5)
        SetEnvironmentProperty("nightlight",night)
    end
    if sky then
        SetEnvironmentProperty("rain",sky.rain or 0)
        SetEnvironmentProperty("wetness",sky.rain and .57 or 0)
        SetEnvironmentProperty("snowamount",sky.snow and .9 or 0,sky.snow and .13 or 0)
        if sky.snow then
            SetEnvironmentProperty("snowdir",.4,-1,.22,.4)
            SetEnvironmentProperty("wind",5,0,3)
        else SetEnvironmentProperty("wind",0,0,0) end
    end
    if sky and sky.rain then SetEnvironmentProperty("ambience","outdoor/rain_light.ogg")
    elseif minute>=0 and night then SetEnvironmentProperty("ambience","outdoor/night.ogg") end

    local fog=fogs[state.fog=="auto" and (sky and sky.fog or "map") or state.fog]
    if fog then
        SetEnvironmentProperty("fogType","linear")
        SetEnvironmentProperty("fogParams",unpack(fog.params))
        SetEnvironmentProperty("fogHeightOffset",0)
        SetEnvironmentProperty("fogScale",fog.scale)
        SetEnvironmentProperty("sunFogScale",fog.sun)
        if night then SetEnvironmentProperty("fogColor",.022,.031,.048)
        else SetEnvironmentProperty("fogColor",.64,.70,.77) end
    end
    return true
end
