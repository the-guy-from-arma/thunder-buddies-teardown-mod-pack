function ApplyToolHoldTransform()
	if not USE_TOOL_HOLD_TRANSFORM then
		return
	end
	SetToolTransform(Transform(RADIO_HOLD_OFFSET, QuatEuler(RADIO_HOLD_ANGLE[1], RADIO_HOLD_ANGLE[2], RADIO_HOLD_ANGLE[3])))
end

function GetRadioVisualLocalTransform()
	if radioshape ~= nil and radioshape ~= 0 and (IsHandleValid == nil or IsHandleValid(radioshape)) then
		return GetShapeLocalTransform(radioshape)
	end
	if radiotransformation ~= nil then
		return radiotransformation
	end
	return Transform()
end

function MakeRadioHandOffsetTransform(offset, angle)
	return Transform(offset, QuatEuler(angle[1], angle[2], angle[3]))
end

function OffsetRadioHandTransform(base, offset, angle)
	return TransformToParentTransform(base, MakeRadioHandOffsetTransform(offset, angle))
end

function LerpRadioHandTransform(a, b, t)
	return Transform(VecLerp(a.pos, b.pos, t), QuatSlerp(a.rot, b.rot, t))
end

function MoveRadioHandBlend(current, target, speed, dt)
	if current == nil then
		current = 0
	end
	local step = math.max(speed * dt, 0)
	if current < target then
		return math.min(current + step, target)
	end
	return math.max(current - step, target)
end

function GetRadioRightHandTransform(playerId)
	local location = GetToolLocationLocalTransform(RADIO_RIGHT_HAND_LOCATION, playerId)
	if location ~= nil then
		return location
	end
	return OffsetRadioHandTransform(GetRadioVisualLocalTransform(), RADIO_RIGHT_HAND_OFFSET, RADIO_RIGHT_HAND_ANGLE)
end

function GetRadioLeftHandRestTransform(playerId)
	local location = GetToolLocationLocalTransform(RADIO_LEFT_HAND_REST_LOCATION, playerId)
	if location ~= nil then
		return location
	end
	return OffsetRadioHandTransform(GetRadioVisualLocalTransform(), RADIO_LEFT_HAND_REST_OFFSET, RADIO_LEFT_HAND_REST_ANGLE)
end

function GetRadioLeftHandPressTransform(playerId)
	local location = GetToolLocationLocalTransform(RADIO_LEFT_HAND_PRESS_LOCATION, playerId)
	if location ~= nil then
		return location
	end
	return OffsetRadioHandTransform(GetRadioVisualLocalTransform(), RADIO_LEFT_HAND_PRESS_OFFSET, RADIO_LEFT_HAND_PRESS_ANGLE)
end

function IsRadioHandPressing(playerId, firingTool)
	if firingTool then
		return true
	end
	return InputDownAc130(RADIO_HAND_PRESS_ACTION, playerId)
end

function ApplyRadioHandPoseTransform(dt, playerId, firingTool)
	if not USE_TOOL_HAND_POSE_TRANSFORM then
		return
	end

	local pressing = IsRadioHandPressing(playerId, firingTool)
	local target = pressing and 1 or 0
	local speed = pressing and RADIO_HAND_PRESS_IN_SPEED or RADIO_HAND_PRESS_OUT_SPEED
	leftHandPressAmount = MoveRadioHandBlend(leftHandPressAmount, target, speed, dt)

	local right = GetRadioRightHandTransform(playerId)
	local left = nil
	if leftHandPressAmount > 0 then
		local leftRest = GetRadioLeftHandRestTransform(playerId)
		local leftPress = GetRadioLeftHandPressTransform(playerId)
		left = LerpRadioHandTransform(leftRest, leftPress, leftHandPressAmount)
	end
	SetToolHandPoseLocalTransform(right, left, playerId)
end
