-- Shared by integrated excavator scripts. Does not edit game input settings.
CrpActions = {
    {"armup","Arm up","t","vehicleraise"},
    {"armdown","Arm down","g","vehiclelower"},
    {"cableft","Cab left","f","handbrake+vehicleraise"},
    {"cabright","Cab right","h","handbrake+vehiclelower"},
    {"bucketopen","Bucket / claw open","r","extra6+vehicleraise"},
    {"bucketclose","Bucket / claw close","y","extra6+vehiclelower"},
    {"auxopen","Auxiliary open","z","extra4"},
    {"auxclose","Auxiliary close","x","extra5"}
}
local crpRawDown=InputDown
function CrpBinding(action,kind,default)
    local s=GetString("savegame.mod.bindings."..kind..action)
    return s~="" and s or default
end
local function chord(binding)
    if binding=="off" then return false end
    for token in string.gmatch(binding,"[^+]+") do if not crpRawDown(token) then return false end end
    return binding~=""
end
function CrpAction()
    if GetBool("level.crp.modal") then return nil end
    local pad = not GetBool("savegame.mod.bindings.padoff")
    -- Modified actions take precedence over the plain shoulder-button pair.
    for _, i in ipairs({5,6,3,4,7,8,1,2}) do
        local a=CrpActions[i]
        if chord(CrpBinding(a[1],"key",a[3])) or pad and chord(CrpBinding(a[1],"pad",a[4])) then return a[1] end
    end
end
function CrpExcavatorInput(key, bucketUsesZX)
    if GetBool("level.crp.motiontest.active") then return GetBool("level.crp.motiontest.input."..key) end
    if GetBool("level.crp.modal") then return false end
    local a=CrpAction()
    if not a then return crpRawDown(key) end
    local s={}
    if a=="armup" then s.lmb=true end
    if a=="armdown" then s.rmb=true end
    if a=="cableft" then s.shift=true s.lmb=true end
    if a=="cabright" then s.shift=true s.rmb=true end
    if a=="bucketopen" then if bucketUsesZX then s.z=true else s.ctrl=true s.lmb=true end end
    if a=="bucketclose" then if bucketUsesZX then s.x=true else s.ctrl=true s.rmb=true end end
    if a=="auxopen" then s.z=true end
    if a=="auxclose" then s.x=true end
    if key=="lmb" or key=="rmb" or key=="shift" or key=="ctrl" or key=="z" or key=="x" then return s[key] or false end
    return crpRawDown(key)
end
