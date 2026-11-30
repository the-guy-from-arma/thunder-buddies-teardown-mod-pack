local Fleet={limit=4}
LivingWorld.Fleet=Fleet

local packs={
    excavator={"steam-3847424022","local-oak-crew-machinery-mp"},
    dozer={"local-thunder-buddies-bulldozers","steam-3847671166"},
    komatsu={"steam-3691177619"},
    plow={"local-thunder-buddies-plows","steam-3847670477"},
}
Fleet.models={
    {name="PC-350-B",group="Excavators",pack="excavator",file="rotateclaw.xml",detail="Rotating demolition claw",half=3.1,length=5},
    {name="PC-350-C",group="Excavators",pack="excavator",file="loggingclaw.xml",detail="Logging claw",half=3.1,length=5},
    {name="PC-450",group="Excavators",pack="excavator",file="excavatorbig.xml",detail="High-reach demolition",half=3.3,length=6,stickSpeed=.4},
    {name="PC-350",group="Excavators",pack="excavator",file="excavator.xml",detail="Standard digging bucket",half=3.1,length=5},
    {name="PC-375",group="Excavators",pack="excavator",file="excavatorbucket.xml",detail="Heavy demolition bucket",half=3.1,length=5,stickSpeed=.55},
    {name="PC-25-C",group="Excavators",pack="excavator",file="excavatorsmallclaw.xml",detail="Compact claw excavator",half=1.8,length=3.2},
    {name="Compact Dozer",group="Bulldozers",pack="dozer",file="compact-dozer.xml",detail="Compact crawler and grading blade",half=2.2,length=3.5},
    {name="Armored Dozer",group="Bulldozers",pack="dozer",file="armored-dozer.xml",detail="Heavy crawler and wide blade",half=3,length=4.8},
    {name="Municipal Plow",group="Plows",pack="plow",file="municipal-plow.xml",detail="Steerable blade for main roads",half=2.5,length=4.7},
    {name="Pickup Plow",group="Plows",pack="plow",file="pickup-plow.xml",detail="Steerable blade for narrow streets",half=1.8,length=3.8},
    {name="Komatsu D155A",group="Bulldozers",pack="komatsu",file="Bulldozer/Bulldozer.xml",detail="Tracked dozer with powered blade lift",half=2.7,length=5,missing="Install Trainman’s Bulldozer Pack."},
}

function Fleet.resolve()
    local result={}
    for kind,ids in pairs(packs) do
        for _,id in ipairs(ids) do
            if HasKey("mods.available."..id) then result[kind]=id; break end
        end
    end
    return result
end

local function valid(handle)
    return handle and IsHandleValid(handle)
end

local function parking(model)
    local player=GetPlayerTransform(0).pos
    local forward=TransformToParentVec(GetPlayerCameraTransform(0),Vec(0,0,-1))
    forward[2]=0
    if VecLength(forward)<.05 then return end
    forward=VecNormalize(forward)
    for _,distance in ipairs({8,12,17,22}) do
        for _,angle in ipairs({0,45,-45,90,-90,135,-135,180}) do
            local dir=QuatRotateVec(QuatEuler(0,angle,0),forward)
            local center=VecAdd(player,VecScale(dir,distance))
            local yaw=math.abs(dir[1])>math.abs(dir[3]) and (dir[1]>0 and -90 or 90) or (dir[3]>0 and 180 or 0)
            local rot=QuatEuler(0,yaw,0)
            local top=VecAdd(center,Vec(0,2,0))
            QueryRequire("physical")
            local hit,drop,normal=QueryRaycast(top,Vec(0,-1,0),4.4)
            if hit and normal[2]>.88 then
                center=VecAdd(top,Vec(0,-drop,0))
                local wx,wz=model.half,model.length
                if yaw%180~=0 then wx,wz=wz,wx end
                QueryRequire("physical")
                local ok=true
                for _,shape in ipairs(QueryAabbShapes(VecAdd(center,Vec(-wx,.34,-wz)),VecAdd(center,Vec(wx,5,wz)))) do
                    if not HasTag(shape,"lw_snow") then ok=false; break end
                end
                if ok then
                    for _,point in ipairs({Vec(-wx,0,-wz),Vec(wx,0,-wz),Vec(-wx,0,wz),Vec(wx,0,wz)}) do
                        QueryRequire("physical")
                        local floor,d,up=QueryRaycast(VecAdd(VecAdd(center,point),Vec(0,1,0)),Vec(0,-1,0),1.65)
                        if not floor or up[2]<.86 or math.abs(d-1)>.45 then ok=false; break end
                    end
                    if ok then return Transform(VecAdd(center,Vec(0,.32,0)),rot) end
                end
            end
        end
    end
end

local function joints(entities,komatsu)
    local groups={arm={},stick={},cab={},bucket={},claw={},rotation={},blade={}}
    for _,joint in ipairs(entities) do
        if valid(joint) and GetEntityType(joint)=="joint" then
            if HasTag(joint,"arm3") or HasTag(joint,"arm4") then
                groups.stick[#groups.stick+1]=joint
            elseif HasTag(joint,"arm1") or HasTag(joint,"arm2") or HasTag(joint,"arm5") or HasTag(joint,"arm6") then
                groups.arm[#groups.arm+1]=joint
            end
            if HasTag(joint,"shovel1") or HasTag(joint,"shovel2") then groups.cab[#groups.cab+1]=joint end
            if HasTag(joint,"bucket") or HasTag(joint,"bucket1") or HasTag(joint,"bucket2") or HasTag(joint,"clawangle") then
                groups.bucket[#groups.bucket+1]=joint
            end
            if HasTag(joint,"claw1") or HasTag(joint,"claw2") then groups.claw[#groups.claw+1]=joint end
            if HasTag(joint,"clawjoint") then groups.rotation[#groups.rotation+1]=joint end
            if komatsu and GetJointType(joint)=="hinge" then
                local lo,hi=GetJointLimits(joint)
                -- The two -10° pivots move the blade. The cylinders follow their linkage.
                if math.abs(lo+10)<.05 and math.abs(hi)<.05 then groups.blade[#groups.blade+1]=joint end
            end
        end
    end
    return groups
end

function Fleet.remove(entry)
    if GetPlayerVehicle(0)==entry.vehicle then return false end
    for _,handle in ipairs(entry.entities) do if valid(handle) then Delete(handle) end end
    if entry.pack=="dozer" or entry.pack=="plow" then ClearKey("level.tb.blade."..entry.vehicle) end
    return true
end

function Fleet.spawn(index,installed,entries)
    local model=Fleet.models[index]
    if not model then return nil,"Pick a machine from the fleet." end
    if not installed[model.pack] then
        return nil,model.missing or "Install the Thunder Buddies "..model.group.." pack to request this machine."
    end
    if #entries>=Fleet.limit then return nil,"Return a machine before adding another." end
    if GetPlayerVehicle(0)~=0 then return nil,"Exit your current vehicle to request another." end
    local transform=parking(model)
    if not transform then return nil,"No clear delivery area within 22 m. Try a wide road or a smaller machine." end
    local excavator,komatsu=model.pack=="excavator",model.pack=="komatsu"
    local relative=excavator and "realistic/Spawnable/"..model.file or komatsu and model.file or "vehicles/"..model.file
    local result=Spawn(installed[model.pack]..":"..relative,transform,true,false) or {}
    local vehicle
    for _,entity in ipairs(result) do
        if valid(entity) and GetEntityType(entity)=="vehicle" then vehicle=entity; break end
    end
    if not vehicle then
        for _,entity in ipairs(result) do if valid(entity) then Delete(entity) end end
        return nil,"The installed fleet prefab did not load."
    end
    local entry={vehicle=vehicle,entities=result,model=index,pack=model.pack}
    if excavator or komatsu then
        local offset=VecSub(transform.pos,GetVehicleTransform(vehicle).pos)
        for _,entity in ipairs(result) do
            if valid(entity) and GetEntityType(entity)=="body" then
                local position=GetBodyTransform(entity)
                position.pos=VecAdd(position.pos,offset)
                SetBodyTransform(entity,position)
            end
        end
        entry.joints=joints(result,komatsu)
        if komatsu and #entry.joints.blade~=2 then
            Fleet.remove(entry)
            return nil,"The Komatsu blade pivots did not load."
        elseif excavator and #entry.joints.arm+#entry.joints.stick==0 then
            Fleet.remove(entry)
            return nil,"The excavator’s arm did not load."
        end
        if komatsu then RemoveTag(vehicle,"frontloader") end
        entry.motorSpeeds={}
    elseif not HasTag(vehicle,"tb_blade_vehicle") then
        Fleet.remove(entry)
        return nil,"The vehicle’s blade did not load."
    end
    if model.pack=="plow" then SetTag(vehicle,"lw_fleet_plow") end
    return entry,model.name.." delivered nearby."
end

function Fleet.drive(entry,menuOpen)
    if not entry.joints then return end
    local control=not menuOpen and GetPlayerVehicle(0)==entry.vehicle and IsPlayerVehicleDriver(entry.vehicle,0)
    local g=entry.joints
    local function down(key) return control and InputDown(key,0) end
    local lhs,rhs=down("lmb") or down("vehicleraise"),down("rmb") or down("vehiclelower")
    if entry.pack=="komatsu" then
        if lhs~=rhs then entry.bladeTarget=lhs and -9.5 or -.5 end
        if entry.bladeTarget then
            for _,joint in ipairs(g.blade) do
                if valid(joint) and not IsJointBroken(joint) then SetJointMotorTarget(joint,entry.bladeTarget,.35) end
            end
        end
        return
    end
    if not control and not entry.driven then return end
    local function direction(a,b) return (down(a) and -1 or 0)+(down(b) and 1 or 0) end
    local lever=(lhs and -1 or 0)+(rhs and 1 or 0)
    local shift=down("shift") or down("handbrake")
    local aim=down("ctrl") or down("extra6")
    local arm=not (shift or aim) and lever or 0
    local swing=shift and lever or direction("f","h")
    local bucket=aim and lever or direction("r","y")
    local open=down("z") or down("extra4")
    local shut=down("x") or down("extra5")
    local claw=(open and -1 or 0)+(shut and 1 or 0)
    if claw==0 and #g.bucket==0 then claw=bucket end
    local motors={arm=arm*.2,stick=arm*(Fleet.models[entry.model].stickSpeed or .2),
        cab=swing*.25,bucket=bucket*.8,claw=claw*.75,rotation=direction("v","c")*.9}
    for name,group in pairs(g) do
        local speed=motors[name]
        for _,joint in ipairs(group) do
            if valid(joint) and not IsJointBroken(joint) and entry.motorSpeeds[joint]~=speed then
                if speed~=0 then
                    SetJointMotor(joint,speed)
                else
                    -- Capture the angle once so neutral input holds the pose under load.
                    SetJointMotorTarget(joint,GetJointMovement(joint),.5)
                end
                entry.motorSpeeds[joint]=speed
            end
        end
    end
    entry.driven=control
end
