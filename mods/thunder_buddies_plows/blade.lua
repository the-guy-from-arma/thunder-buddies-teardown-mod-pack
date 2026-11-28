#version 2
-- This prefab script also ships in Thunder Buddies Bulldozers so either pack can run independently.
local vehicle, body, liftPivot, anglePivot
local parts = {}
local lift, angle, targetLift, targetAngle = 0, 0, 0, 0
local workAngle, wasDriving, damaged

local function valid(handle)
    return handle and handle ~= 0 and IsHandleValid(handle)
end

local function localPivot(tag)
    local marker = FindLocation(tag)
    if valid(marker) then
        return TransformToLocalPoint(GetBodyTransform(body), GetLocationTransform(marker).pos)
    end
end

local function report()
    local key = 'level.tb.blade.' .. vehicle
    SetFloat(key .. '.lift', lift)
    SetFloat(key .. '.angle', angle)
    SetFloat(key .. '.targetLift', targetLift)
    SetFloat(key .. '.targetAngle', targetAngle)
    SetBool(key .. '.damaged', damaged == true)
end

function server.init()
    vehicle = FindVehicle('tb_blade_vehicle')
    if not valid(vehicle) then return end
    body = GetVehicleBody(vehicle)
    liftPivot = localPivot('tb_blade_lift_pivot')
    anglePivot = localPivot('tb_blade_angle_pivot')
    workAngle = GetFloatParam('workAngle', 5)
    for _, handle in ipairs(GetBodyShapes(body)) do
        local edge = HasTag(handle, 'tb_blade_edge')
        if edge or HasTag(handle, 'tb_blade_arm') then
            parts[#parts + 1] = {handle = handle, base = GetShapeLocalTransform(handle), edge = edge}
        end
    end
    if liftPivot and #parts > 0 then report() end
end

local function turnAt(pivot, rotation)
    return Transform(VecSub(pivot, QuatRotateVec(rotation, pivot)), rotation)
end

local function stepToward(current, target, step)
    return current + math.max(-step, math.min(step, target - current))
end

function server.tick(dt)
    if not liftPivot or #parts == 0 or not valid(vehicle) or not valid(body) then return end
    local driver
    for _, player in ipairs(GetAllPlayers()) do
        if GetPlayerVehicle(player) == vehicle and IsPlayerVehicleDriver(vehicle, player)
            and not GetBool('level.oak.modal.' .. player) and not GetBool('proxchat.typing.' .. player) then
            driver = player
            break
        end
    end
    if wasDriving and not driver then targetLift, targetAngle = lift, angle end
    wasDriving = driver ~= nil
    if driver then
        local function down(mouse, action)
            return InputDown(mouse, driver) or InputDown(action, driver)
                or InputPressed(mouse, driver) or InputPressed(action, driver)
        end
        if down('lmb', 'vehicleraise') then targetLift = -21
        elseif down('rmb', 'vehiclelower') then targetLift = workAngle end
        if anglePivot then
            if down('z', 'extra4') then targetAngle = -26
            elseif down('x', 'extra5') then targetAngle = 26 end
        end
    end
    local nextLift = stepToward(lift, targetLift, 30 * dt)
    local nextAngle = stepToward(angle, targetAngle, 38 * dt)
    if nextLift == lift and nextAngle == angle then return end

    -- Move the blade's collision shapes on the chassis to avoid a powered joint fighting the truck.
    local raised = turnAt(liftPivot, QuatEuler(-nextLift, 0, 0))
    local steered = anglePivot and TransformToParentTransform(raised, turnAt(anglePivot, QuatEuler(0, nextAngle, 0))) or raised
    for _, part in ipairs(parts) do
        if valid(part.handle) and GetShapeBody(part.handle) == body then
            SetShapeLocalTransform(part.handle, TransformToParentTransform(part.edge and steered or raised, part.base))
        elseif part.edge then
            damaged = true
        end
    end
    lift, angle = nextLift, nextAngle
    report()
end
