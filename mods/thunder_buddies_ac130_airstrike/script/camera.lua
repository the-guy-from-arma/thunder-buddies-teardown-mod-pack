function GetAimPos()
	local ct = GetCameraTransform()
	local forwardPos = TransformToParentPoint(ct, Vec(0, 0, -300))
	local direction = VecSub(forwardPos, ct.pos)
	local distance = VecLength(direction)
	local direction = VecNormalize(direction)
	local hit, hitDistance = QueryAimTarget(ct.pos, direction, distance)
	if hit then
		forwardPos = TransformToParentPoint(ct, Vec(0, 0, -hitDistance))
		distance = hitDistance
	end
	return forwardPos, hit, distance
end

function QueryAimTarget(origin, direction, distance)
	if QueryShot ~= nil then
		local playerId = GetLocalAirstrikePlayer()
		local ok, hit, hitDistance = pcall(QueryShot, origin, direction, distance, 0, playerId)
		if ok then
			return hit, hitDistance
		end
	end
	return QueryRaycast(origin, direction, distance)
end

function GetCamLookPos()
	local forwardPos = TransformToParentPoint(plane.barrel, Vec(0, 0, -300))
	local direction = VecSub(forwardPos, plane.barrel.pos)
	local distance = VecLength(direction)
	local direction = VecNormalize(direction)
	local hit, hitDistance = QueryAimTarget(plane.barrel.pos, direction, distance)
	if hit then
		forwardPos = TransformToParentPoint(plane.barrel, Vec(0, 0, -hitDistance))
		distance = hitDistance
	end
	return forwardPos, hit, distance
end

function FlyCam(playerId)
	local zoomInput = GetAc130ZoomInput(playerId)
	if zoomInput ~= 0 then
		zoomlevel = clamp(zoomlevel - zoomInput / 2, minzoom, maxzoom)
	end

	local mx = InputValueAc130("cameraX", playerId) * 400
	local my = -InputValueAc130("cameraY", playerId) * 400

	local rotdiv = 200/zoomlevel
	if planevox ~= 0 then rotdiv = rotdiv * 2 end

	local CameraRot = QuatLookAt(plane.barrel.pos, aimpos)
	CameraRot = QuatRotateQuat(CameraRot, QuatEuler(my / rotdiv, -mx / rotdiv, 0))
	plane.barrel.rot = CameraRot

	local newT = Transform(plane.barrel.pos, CameraRot)
	SetCameraTransform(newT, zoomlevel*10)
	PlayLoop(planesound, GetCameraTransform().pos, 0.5)
end
