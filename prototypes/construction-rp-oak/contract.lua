-- BEGIN embedded shared controls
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
-- END embedded shared controls
-- Single-player v1 callbacks are intentional (supported by Teardown 2.2).
local state = "briefing"
local panel = true
local timer = 0
local baseline = {}
local house = {}
local originals = {}
local total = 0
local standing = 0
local debris = 0
local protectedLost = 0
local message = "Accept the contract to begin."
local noticeTime = 0
local cooldown = 0
local qa = false
local qaStep = 0
local qaClock = 0
local qaResults = {}
local prefix = "savegame.mod.career."
local jobId = 0
local reward = 2500
local qaStartingBalance = 0
local equipmentPanel = false
local mapMode = false
local oakMode = false
local jobMin = Vec(-28, 0.12, -28)
local jobMax = Vec(28, 18, 28)
local equipment = {
    {"PC-350 | realistic excavator", "realistic/Spawnable/excavator.xml", 5.5},
    {"PC-450 | high-reach excavator", "realistic/Spawnable/excavatorbig.xml", 7},
    {"PC-375 | demolition bucket", "realistic/Spawnable/excavatorbucket.xml", 6},
    {"PC-350-B | rotating claw", "realistic/Spawnable/rotateclaw.xml", 6},
    {"PC-350-C | logging claw", "realistic/Spawnable/loggingclaw.xml", 6},
    {"PC-25 | mini excavator", "realistic/Spawnable/smallexcavator.xml", 3},
    {"PC-25-B | mini with blade", "realistic/Spawnable/smallexcavatorcab.xml", 3},
    {"PC-25-C | mini claw", "realistic/Spawnable/excavatorsmallclaw.xml", 3},
    {"PC-450-D | wide-track excavator", "realistic/Spawnable/float.xml", 7},
    {"Excavator", "excavator", 3.5}, {"Large excavator", "excavator_big", 5},
    {"Tracked crane", "crane", 4}, {"Large crane", "crane2", 6},
    {"Dump truck", "dumptruck", 4.5}, {"Forklift", "forklift_small", 2.5},
    {"Front loader", "frontloader1", 4}, {"Telehandler", "telehandler", 4}
}
local equipmentPage = 1
local lastMachine = {}
local fleet = {}
local fleetKnown = {}
local fleetTimer = 0
local fleetPanel = false
local controlsPanel = false
local captureBinding = nil
local captureDelay = 0
local confirmRemoval = nil
local padChoices={"off","vehicleraise","vehiclelower","handbrake+vehicleraise","handbrake+vehiclelower","extra6+vehicleraise","extra6+vehiclelower","extra4","extra5"}
local motionTest = nil
local motionReport = "F9: test last spawned realistic excavator"
local function stopMotionInput()
    SetBool("level.crp.motiontest.active", false)
    for _, k in ipairs({"lmb", "rmb", "shift", "ctrl"}) do SetBool("level.crp.motiontest.input." .. k, false) end
end
local function startMotionTest()
    if not lastMachine.vehicle or not IsHandleValid(lastMachine.vehicle) then return end
    local joints = {cab={}, arm={}, bucket={}}
    for _, e in ipairs(lastMachine.entities) do
        if GetEntityType(e) == "joint" then
            if HasTag(e,"shovel1") or HasTag(e,"shovel2") then joints.cab[#joints.cab+1]=e end
            if HasTag(e,"arm3") or HasTag(e,"arm5") then joints.arm[#joints.arm+1]=e end
            if HasTag(e,"bucket") then joints.bucket[#joints.bucket+1]=e end
        end
    end
    stopMotionInput()
    SetPlayerVehicle(lastMachine.vehicle)
    motionTest = {elapsed=0, joints=joints, ranges={}, phase=0}
    for _, list in pairs(joints) do for _, j in ipairs(list) do
        local p=GetJointMovement(j) motionTest.ranges[j]={p,p}
    end end
    motionReport = "Testing actual joints: cab / arm / bucket..."
    panel=false equipmentPanel=false
end
local function updateMotionTest(dt)
    if not motionTest then return end
    motionTest.elapsed=motionTest.elapsed+dt
    local phase=math.floor(math.max(0,motionTest.elapsed-2)/2)+1
    stopMotionInput()
    SetBool("level.crp.motiontest.active", true)
    if motionTest.elapsed >= 2 and phase <= 6 then
        SetBool("level.crp.motiontest.input." .. (phase%2==1 and "lmb" or "rmb"), true)
        if phase <= 2 then SetBool("level.crp.motiontest.input.shift", true) end
        if phase >= 5 then SetBool("level.crp.motiontest.input.ctrl", true) end
    end
    for j, range in pairs(motionTest.ranges) do
        if IsHandleValid(j) then local p=GetJointMovement(j) range[1]=math.min(range[1],p) range[2]=math.max(range[2],p) end
    end
    if motionTest.elapsed > 14.5 then
        local results={}
        for _, name in ipairs({"cab","arm","bucket"}) do
            local movement=0
            for _, j in ipairs(motionTest.joints[name]) do local r=motionTest.ranges[j] movement=math.max(movement,r[2]-r[1]) end
            results[#results+1]=name .. ": " .. (movement>0.5 and "PASS " or "FAIL ") .. string.format("%.1f deg",movement)
        end
        motionReport=table.concat(results," | ")
        DebugPrint("[CRP Motion QA] " .. lastMachine.name .. " " .. motionReport)
        SetString("savegame.mod.lastmotiontest",lastMachine.name .. " " .. motionReport)
        stopMotionInput() motionTest=nil
    end
end

local function valid(h) return h ~= 0 and IsHandleValid(h) end
local function notify(s)
    message = s
    noticeTime = 6
    DebugPrint("[ConstructionRP] " .. s)
end
local function removeMachine(index)
    local item=fleet[index]
    if not item then return end
    stopMotionInput() motionTest=nil
    for _, e in ipairs(item.entities) do
        if valid(e) and GetEntityType(e)=="vehicle" and GetPlayerVehicle()==e then SetPlayerVehicle(0) end
    end
    -- Only exact handles returned by this machine's Spawn call are removed.
    -- No area deletion and no search by proximity to a building.
    for _, e in ipairs(item.entities) do if valid(e) then Delete(e) end end
    if lastMachine==item then lastMachine={} end
    table.remove(fleet,index) confirmRemoval=nil
    notify("Removed spawned "..item.name..".")
end
local function discoverFleet()
    for _,id in ipairs(ListKeys("level.crp.fleet")) do
        if not fleetKnown[id] then
            local encoded=GetString("level.crp.fleet."..id..".entities")
            if encoded~="" then
                local entry={name=GetString("level.crp.fleet."..id..".name"),entities={}}
                for n in string.gmatch(encoded,"%d+") do
                    local e=tonumber(n)
                    if valid(e) then
                        entry.entities[#entry.entities+1]=e
                        if GetEntityType(e)=="shape" then baseline[e]=true end
                    end
                end
                if #entry.entities>0 then fleet[#fleet+1]=entry end
                fleetKnown[id]=true
            end
        end
    end
end
local function volume(s)
    if not valid(s) then return 0 end
    return GetShapeVoxelCount(s)
end
local function jobShape(s)
    return not HasTag(s, "crp_keep") and (HasTag(s, "crp_garage") or originals[s] == true)
end
local function machineShape(s)
    return HasTag(s, "crp_equipment") or HasTag(GetShapeBody(s), "crp_equipment") or GetBodyVehicle(GetShapeBody(s)) ~= 0
end
local function candidate(s)
    return jobShape(s) or (not baseline[s] and not machineShape(s) and not HasTag(s, "unbreakable"))
end
local function scan()
    standing, debris, protectedLost = 0, 0, 0
    -- Full site includes the disposal bay. Debris cannot be hidden off the slab.
    local shapes = QueryAabbShapes(jobMin, jobMax)
    local seen = {}
    for _, s in ipairs(shapes) do seen[s] = true end
    -- Original panels count even if moved beyond the site scan volume.
    for s in pairs(originals) do
        if valid(s) and not seen[s] then shapes[#shapes + 1] = s end
    end
    for _, s in ipairs(shapes) do
        if valid(s) and candidate(s) then
            -- New untagged fragments are recognized because this authored site
            -- has no unrelated runtime spawns. House and ground remain baseline.
            local n = volume(s)
            if n > 0 then
                local b = GetShapeBody(s)
                if not IsBodyDynamic(b) then standing = standing + n
                else debris = debris + n end
            end
        end
    end
    for s, n in pairs(house) do
        protectedLost = protectedLost + math.max(0, n - volume(s))
    end
end
local function accept()
    if state ~= "briefing" then return end
    jobId = GetInt(prefix .. "nextjob") + 1
    SetInt(prefix .. "nextjob", jobId)
    state = "active"
    panel = false
    notify("Contract accepted. Demolish GREEN house at 16 Oak Street. Preserve neighbors and basement.")
end
local function inspect()
    scan()
    if state ~= "active" then return false end
    if total == 0 or next(house) == nil then
        notify("Site configuration invalid. Inspection blocked; no payment.")
        return false
    end
    if protectedLost > 0 then
        state = "failed"
        notify("Inspection failed: protected house damaged. Restart the site.")
        return false
    end
    if standing > total * 0.02 then
        notify("Inspection: contracted house still standing. Remove the green structure.")
        return false
    end
    if debris > 80 then
        notify("Inspection: loose rubble remains. Use site tool RMB to collect it.")
        return false
    end
    local paidKey = prefix .. "paid" .. tostring(jobId)
    if not GetBool(paidKey) then
        -- Store the credited job id as well as a ledger balance. Re-inspection
        -- and loading a quicksave cannot award the same job twice.
        SetInt(prefix .. "balance", GetInt(prefix .. "balance") + reward)
        SetInt(prefix .. "completed", GetInt(prefix .. "completed") + 1)
        SetBool(paidKey, true)
    end
    state = "complete"
    notify("Inspection PASSED. $7,500 paid. Neighbors intact; site clear.")
    return true
end
local function aim()
    local camera = GetCameraTransform()
    local dir = TransformToParentVec(camera, Vec(0, 0, -1))
    local hit, dist, normal, shape = QueryRaycast(camera.pos, dir, 20)
    local point = VecAdd(camera.pos, VecScale(dir, dist))
    -- Third-person camera sits behind the player. Reach is measured from the
    -- character, while aiming follows the actual crosshair.
    hit = hit and VecLength(VecSub(point, GetPlayerTransform().pos)) <= 7
    return hit, point, shape
end
local function cleanup(s)
    if not valid(s) or not candidate(s) or machineShape(s) then return false end
    local b = GetShapeBody(s)
    if not IsBodyDynamic(b) then return false end
    -- Delete one eligible shape, never its entire body (which could contain
    -- non-job objects). Collection is deliberately a prototype abstraction.
    Delete(s)
    return true
end
local function spawnMachine(item)
    local player = GetPlayerTransform()
    local forward = TransformToParentVec(player, Vec(0, 0, -1))
    local created = false
    -- Try several distances in front of the character. Never place inside a
    -- building or another vehicle; terrain is allowed below the clearance box.
    for _, yaw in ipairs({0, 45, 90, -45, -90, 135, -135, 180}) do
    local direction=TransformToParentVec(Transform(Vec(0,0,0),QuatEuler(0,yaw,0)),forward)
    for _, distance in ipairs({10, 16, 22, 28, 40, 55, 70}) do
        local at = VecAdd(player.pos, VecScale(direction, distance))
        QueryRequire("physical")
        local hit, d, normal = QueryRaycast(VecAdd(at, Vec(0, 25, 0)), Vec(0, -1, 0), 50)
        if hit and normal[2] > 0.85 and math.abs(25-d) < 2 then
            at[2] = at[2] + 25 - d
            local radius = item[3]
            QueryRequire("physical")
            local blockers = QueryAabbShapes(VecAdd(at, Vec(-radius, 0.8, -radius)), VecAdd(at, Vec(radius, 12, radius)))
            if #blockers == 0 then
                at[2] = at[2] + 0.35
                local path = string.find(item[2], "realistic/", 1, true) and ("MOD/" .. item[2]) or ("MOD/equipment/" .. item[2] .. ".xml")
                local entities = Spawn(path, Transform(at, player.rot))
                lastMachine={entities=entities,name=item[1]}
                fleet[#fleet+1]=lastMachine
                for _, entity in ipairs(entities) do
                    if GetEntityType(entity)=="vehicle" then fleetKnown[tostring(entity)]=true end
                    if GetEntityType(entity) == "vehicle" and HasTag(entity,"frontloader_realistic") then lastMachine.vehicle=entity end
                    if GetEntityType(entity) == "shape" then baseline[entity] = true SetTag(entity, "crp_equipment") end
                    if GetEntityType(entity) == "body" then SetTag(entity, "crp_equipment") end
                end
                created = #entities > 0
                break
            end
        end
    end
    if created then break end
    end
    notify(created and (item[1] .. " spawned ahead. Walk up and press E to operate.") or "No clear ground ahead. Face an open yard or road and try again.")
end
local function check(label, ok)
    qaResults[#qaResults + 1] = (ok and "PASS " or "FAIL ") .. label
    DebugPrint("[ConstructionRP QA] " .. qaResults[#qaResults])
end
local function runQa(dt)
    qaClock = qaClock + dt
    if qaClock < 1 then return end
    qaClock = 0
    qaStep = qaStep + 1
    if qaStep == 1 then
        check("scene has garage and house", total > 100 and next(house) ~= nil)
        check("cannot inspect before acceptance", not inspect())
        accept()
        check("standing garage rejected", not inspect() and state == "active")
    elseif qaStep == 2 then
        -- Real destruction API applied to a protected facade.
        MakeHole(Vec(7, 1.4, -2.65), 1.5, 1.5, 1.5)
        MakeHole(Vec(-7.95, 1.4, -5), 0.85, 0.85, 0.85)
    elseif qaStep == 3 then
        scan()
        check("house survives destructive impact", protectedLost == 0)
        local remaining = 0
        for s in pairs(originals) do remaining = remaining + volume(s) end
        check("hammer damage removes garage voxels", remaining < total)
        local anyHouse
        for s in pairs(house) do anyHouse = s break end
        check("cleanup refuses house", not cleanup(anyHouse))
        -- Detach all garage panels while retaining rubble for cleanup test.
        for s in pairs(originals) do
            if valid(s) then SetBodyDynamic(GetShapeBody(s), true) end
        end
    elseif qaStep == 4 then
        scan()
        check("rubble prevents payment", debris > 80 and not inspect())
        for _, s in ipairs(QueryAabbShapes(Vec(-28, 0.12, -28), Vec(28, 18, 28))) do
            if valid(s) and (jobShape(s) or not baseline[s]) then cleanup(s) end
        end
    elseif qaStep == 5 then
        check("clean site passes", inspect())
        local paid = GetInt(prefix .. "balance")
        inspect()
        check("repeat inspection never pays twice", GetInt(prefix .. "balance") == paid)
        check("exactly one payment recorded", paid == qaStartingBalance + reward)
        check("payment persisted in registry", GetBool(prefix .. "paid" .. tostring(jobId)))
        message = "QA FINISHED - see results. No career money changed."
        panel = true
    end
end

function init()
    stopMotionInput()
    SetBool("level.crp.modal",false)
    oakMode = GetStringParam("map", "") == "oak"
    mapMode = oakMode or GetStringParam("map", "") == "frustrum"
    if mapMode then
        jobMin = oakMode and Vec(-82,4,-0) or Vec(-44, 5.7, -7)
        jobMax = oakMode and Vec(-40,30,75) or Vec(-31, 17, 12)
        prefix = oakMode and "savegame.mod.oakcareer." or "savegame.mod.frustrumcareer."
        if oakMode then reward=7500 end
    end
    qa = GetBoolParam("qa", false)
    if qa then prefix = "savegame.mod.qa." end
    qaStartingBalance = GetInt(prefix .. "balance")
    for _, s in ipairs(FindShapes("", true)) do baseline[s] = true end
    for _, s in ipairs(FindShapes("crp_house", true)) do
        SetTag(s, "unbreakable")
        house[s] = volume(s)
    end
    for _, s in ipairs(FindShapes("crp_garage", true)) do
        if not HasTag(s, "crp_keep") then
        originals[s] = true
        total = total + volume(s)
        end
    end
    RegisterTool("crpsite", "Site hammer / rubble collection", "MOD/tool.vox", 6)
    SetBool("game.tool.crpsite.enabled", true)
    SetString("game.player.tool", "crpsite")
    if oakMode then
        local lo=Vec(10000,10000,10000) local hi=Vec(-10000,-10000,-10000)
        for shape in pairs(originals) do
            local a,b=GetShapeBounds(shape)
            for axis=1,3 do lo[axis]=math.min(lo[axis],a[axis]) hi[axis]=math.max(hi[axis],b[axis]) end
        end
        jobMin=Vec(lo[1]-15,lo[2]-2,lo[3]-15)
        jobMax=Vec(hi[1]+15,hi[2]+8,hi[3]+15)
        DebugPrint("[OakCRP] target bounds "..table.concat(lo,",").." / "..table.concat(hi,","))
    end
    scan()
    if oakMode then total=standing end
    DebugPrint("[ConstructionRP] initialized garage voxels=" .. total)
end
function tick(dt)
    fleetTimer=fleetTimer+dt
    if fleetTimer>0.5 then discoverFleet() fleetTimer=0 end
    captureDelay=math.max(0,captureDelay-dt)
    if captureBinding and captureDelay==0 then
        local key=InputLastPressedKey()
        if key=="esc" then captureBinding=nil
        elseif key~="" then
            local reserved={j=true,k=true,i=true,b=true,v=true,f9=true,esc=true,interact=true,w=true,a=true,s=true,d=true,e=true}
            if reserved[key] then notify("That key is reserved for movement or mod menus. Choose another.")
            else
                SetString("savegame.mod.bindings.key"..captureBinding,key)
                captureBinding=nil notify("Excavator key binding saved.")
            end
        end
    end
    if not captureBinding and InputPressed("b") then controlsPanel=not controlsPanel equipmentPanel=false fleetPanel=false panel=false end
    if not captureBinding and InputPressed("v") then fleetPanel=not fleetPanel equipmentPanel=false controlsPanel=false panel=false end
    if not captureBinding and InputPressed("f9") then
        if motionTest then stopMotionInput() motionTest=nil motionReport="Movement test cancelled." else startMotionTest() end
    end
    updateMotionTest(dt)
    cooldown = math.max(0, cooldown - dt)
    noticeTime = math.max(0, noticeTime - dt)
    if not captureBinding and InputPressed("j") then panel = not panel equipmentPanel=false fleetPanel=false controlsPanel=false end
    if not captureBinding and InputPressed("k") then equipmentPanel = not equipmentPanel panel=false fleetPanel=false controlsPanel=false end
    if not captureBinding and InputPressed("i") and not panel and not controlsPanel and not fleetPanel then inspect() end
    SetBool("level.crp.modal",panel or equipmentPanel or fleetPanel or controlsPanel)
    if qa then runQa(dt) end
    timer = timer + dt
    if timer > 0.4 then scan() timer = 0 end
    if mapMode then
        for s in pairs(originals) do
            if valid(s) then DrawShapeOutline(s, 0.15, 0.95, 0.3, 0.45) end
        end
    end
    if GetPlayerVehicle() == 0 and GetString("game.player.tool") == "crpsite" and not panel and not equipmentPanel and not fleetPanel and not controlsPanel and not qa then
        local hit, p, s = aim()
        if hit then
            if HasTag(s, "crp_house") then
                DrawShapeOutline(s, 1, 0.15, 0.1, 0.7)
                if InputPressed("lmb") or InputPressed("rmb") then notify("PROTECTED HOUSE - work is not authorized here.") end
            elseif state == "active" and candidate(s) and not machineShape(s) then
                DrawShapeOutline(s, 0.2, 1, 0.4, 0.7)
                if InputDown("lmb") and cooldown == 0 then
                    MakeHole(p, 0.85, 0.85, 0.85)
                    cooldown = 0.28
                elseif InputPressed("rmb") then
                    if cleanup(s) then notify("Loose rubble collected for disposal.")
                    else notify("Still attached. Break it free with LMB first.") end
                end
            elseif InputPressed("lmb") then notify("Accept the job first. Only contracted house materials are authorized.") end
        end
    end
end
local function text(s, y, size)
    UiPush() UiTranslate(0, y) UiFont("regular.ttf", size or 19) UiText(s) UiPop()
end
local function button(s, y)
    UiPush() UiTranslate(200, y + 18) UiAlign("center middle") UiColor(0.2, 0.36, 0.4, 1)
    UiButtonImageBox("ui/common/box-solid-6.png", 6, 6)
    UiFont("bold.ttf", 20)
    local clicked = UiTextButton(s, 400, 36)
    UiPop() return clicked
end
function draw()
    if lastMachine.vehicle then
        UiPush() UiTranslate(20,UiHeight()-65) UiFont("bold.ttf",19) UiColor(1,1,1,1) UiText(motionReport) UiPop()
    end
    UiPush()
    UiAlign("left top")
    UiTranslate(UiWidth() - 352, UiHeight() - 140)
    UiColor(0.055, 0.09, 0.11, 0.94) UiRect(332, 120)
    UiTranslate(14, 10) UiColor(1, 1, 1, 1)
    text("16 OAK STREET CONTRACT  |  " .. string.upper(state), 0, 19)
    local pct = total > 0 and math.floor(100 * (1 - standing / total)) or 0
    text("Structure removed: " .. math.max(0, pct) .. "%", 27, 18)
    text("Neighbor: " .. (protectedLost == 0 and "PROTECTED / INTACT" or "DAMAGED"), 49, 17)
    text("J: Job  K: Spawn  V: Fleet  B: Keys", 77, 17)
    UiPop()
    if noticeTime > 0 and not panel then
        UiPush() UiTranslate(30, 80) UiColor(0.04, 0.08, 0.1, 0.95) UiRect(850, 48)
        UiTranslate(14, 13) UiColor(1, 0.85, 0.4, 1) UiFont("regular.ttf", 20) UiText(message) UiPop()
    end
    if panel then
        UiMakeInteractive()
        UiPush() UiTranslate(UiCenter() - 290, UiMiddle() - 260)
        UiColor(0.045, 0.075, 0.095, 0.98) UiRect(580, qa and 620 or 520)
        UiTranslate(26, 24) UiColor(1, 1, 1, 1)
        text(qa and "CONSTRUCTION RP - SITE QA" or "CONSTRUCTION RP - OAK STREET 001", 0, 25)
        text(mapMode and "16 Oak Street / house demolition above basement" or "Garage demolition / protected neighboring house", 42, 20)
        text("Payment: $7,500   |   No time limit", 76)
        text("1. Accept. Equip Site hammer (6).", 112)
        text("2. LMB removes contracted house material within 7 meters.", 140)
        text("3. RMB collects detached rubble. Ground stays.", 168)
        text(mapMode and "4. Protect surrounding buildings. K spawns equipment." or "4. Preserve the red house; request inspection.", 196)
        text("Balance: $" .. GetInt(prefix .. "balance") .. "  |  Jobs: " .. GetInt(prefix .. "completed"), 234)
        text(message, 264, 16)
        if qa then
            for i, result in ipairs(qaResults) do text(result, 300 + (i-1)*20, 16) end
            if button("Return to fresh garage contract", 550) then StartLevel("crpgarage", "MOD/site.xml") end
        else
            if button(state == "briefing" and "Accept 16 Oak Street contract" or "Request inspection", 305) then
                if state == "briefing" then accept() else inspect() end
            end
            if button("Close tablet (J)", 351) then panel = false end
            if button("Restart job site", 397) then StartLevel("crpgarage", "MOD/site.xml") end
            if button(mapMode and "Spawn equipment (K)" or "Run isolated site QA", 443) then
                if mapMode then panel = false equipmentPanel = true else StartLevel("crpqa", "MOD/qa.xml") end
            end
        end
        UiPop()
    end
    if equipmentPanel then
        UiMakeInteractive()
        UiPush() UiTranslate(UiCenter() - 270, UiMiddle() - 255)
        UiColor(0.045, 0.075, 0.095, 0.98) UiRect(540, 630)
        UiTranslate(24, 20) UiColor(1, 1, 1, 1)
        text("SPAWN CONSTRUCTION EQUIPMENT", 0, 24)
        text("Face an open road or yard. Clear space is required.", 36, 17)
        local start=(equipmentPage-1)*8+1
        for i=start, math.min(start+7,#equipment) do
            local item=equipment[i]
            if button(item[1], 65 + (i-start)*44) then spawnMachine(item) equipmentPanel = false end
        end
        if button("Next equipment page (" .. equipmentPage .. "/3)", 424) then equipmentPage=equipmentPage%3+1 end
        if button("Close equipment (K)", 466) then equipmentPanel = false end
        if button("Manage spawned vehicles (V)",508) then fleetPanel=true equipmentPanel=false end
        if button("Excavator key bindings (B)",550) then controlsPanel=true equipmentPanel=false end
        UiPop()
    end
    if fleetPanel then
        UiMakeInteractive()
        UiPush() UiTranslate(UiCenter()-290,70) UiColor(0.045,0.075,0.095,0.98) UiRect(580,math.min(850,UiHeight()-100))
        UiTranslate(24,20) UiColor(1,1,1,1)
        text("SPAWNED MACHINERY - REMOVE VEHICLE",0,24)
        text("Tracks K menu and Construction Equipment spawn categories.",34,17)
        for index=#fleet,math.max(1,#fleet-9),-1 do
            local y=70+(#fleet-index)*55
            if button((confirmRemoval==index and "CONFIRM REMOVE: " or "Remove: ")..fleet[index].name,y) then
                if confirmRemoval==index then removeMachine(index) break else confirmRemoval=index end
            end
        end
        if #fleet==0 then text("No tracked machines. Use K to spawn equipment.",80) end
        if button("Close fleet (V)",660) then fleetPanel=false confirmRemoval=nil end
        UiPop()
    end
    if controlsPanel then
        UiMakeInteractive()
        UiPush() UiTranslate(UiCenter()-425,60) UiColor(0.045,0.075,0.095,0.98) UiRect(850,790)
        UiTranslate(24,20) UiColor(1,1,1,1)
        text("REALISTIC EXCAVATOR CONTROLS",0,25)
        text("Click a key to rebind. Controller cells cycle logical game actions.",36,17)
        text("RB/LB = arm up/down | A + shoulders = cab | B + shoulders = bucket",60,17)
        text("Triggers keep driving. Original mouse controls remain available.",84,17)
        for i,a in ipairs(CrpActions) do
            local y=122+(i-1)*58
            text(a[2],y,18)
            UiPush() UiTranslate(260,y+14) UiAlign("center middle") UiFont("bold.ttf",19)
            UiButtonImageBox("ui/common/box-solid-6.png",6,6) UiColor(0.12,0.23,0.26,1)
            if UiTextButton(CrpBinding(a[1],"key",a[3]),120,36) then captureBinding=a[1] captureDelay=0.3 end
            UiPop()
            UiPush() UiTranslate(565,y+14) UiAlign("center middle") UiFont("regular.ttf",16)
            UiButtonImageBox("ui/common/box-solid-6.png",6,6) UiColor(0.12,0.23,0.26,1)
            if UiTextButton("Pad: "..CrpBinding(a[1],"pad",a[4]),450,36) then
                local current=CrpBinding(a[1],"pad",a[4]) local idx=1
                for k,p in ipairs(padChoices) do if p==current then idx=k%#padChoices+1 break end end
                SetString("savegame.mod.bindings.pad"..a[1],padChoices[idx])
            end
            UiPop()
        end
        text(captureBinding and ("PRESS A KEY for "..captureBinding.." (Esc cancels)") or "Bindings apply only to the integrated realistic excavators.",605,18)
        if button("Reset excavator bindings",645) then
            for _,a in ipairs(CrpActions) do ClearKey("savegame.mod.bindings.key"..a[1]) ClearKey("savegame.mod.bindings.pad"..a[1]) end
        end
        if button("Close controls (B)",695) then controlsPanel=false captureBinding=nil end
        UiPop()
    end
end
