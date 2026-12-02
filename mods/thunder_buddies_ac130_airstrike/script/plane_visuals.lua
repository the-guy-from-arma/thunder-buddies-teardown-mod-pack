function InitSharedPlaneVisualState()
	if shared ~= nil then
		shared.airstrikePlaneVisualSeq = 0
		shared.airstrikePlaneVisuals = {}
	end
end

function ClearSharedPlaneVisual(playerId)
	if shared ~= nil and shared.airstrikePlaneVisuals ~= nil and playerId ~= nil then
		shared.airstrikePlaneVisuals[playerId] = { active = false, playerId = playerId }
	end
end

function ClearMissingSharedPlaneVisuals(activePlayers)
	if shared == nil or shared.airstrikePlaneVisuals == nil or activePlayers == nil then
		return
	end
	for playerId, _ in pairs(shared.airstrikePlaneVisuals) do
		if not activePlayers[playerId] then
			ClearSharedPlaneVisual(playerId)
		end
	end
end

function SetPlaneVisualError(context, err)
	ac130LastPlaneVisualError = tostring(context)..": "..tostring(err)
	Ac130DebugPrint("AC130 plane visual error - "..ac130LastPlaneVisualError)
end

function GetGameplayPlaneVisualTransform()
	local base = Transform(plane.pos, plane.rot)
	local pos = TransformToParentPoint(base, PLANE_VISUAL_LOCAL_OFFSET)
	local rot = QuatRotateQuat(plane.rot, QuatEuler(PLANE_VISUAL_MESH_ANGLE[1], PLANE_VISUAL_MESH_ANGLE[2], PLANE_VISUAL_MESH_ANGLE[3]))
	return Transform(pos, rot)
end

function DeleteLocalPlaneVisual()
	if planeVisualBody ~= nil and planeVisualBody ~= 0 then
		Delete(planeVisualBody)
	end
	planeVisualBody = nil
	ac130PlaneVisualCount = 0
end

function SyncLocalPlaneVisual()
	if not IsSpRuntime() or not airstrikeenabled or plane == nil or plane.pos == nil then
		DeleteLocalPlaneVisual()
		return
	end

	local transform = GetGameplayPlaneVisualTransform()
	if planeVisualBody == nil or planeVisualBody == 0 then
		local spawned = Spawn(PLANE_VISUAL_VOX_XML, transform)
		if spawned ~= nil and spawned[1] ~= nil then
			planeVisualBody = spawned[1]
			if SetBodyDynamic ~= nil then
				SetBodyDynamic(planeVisualBody, false)
			end
		end
	end

	if planeVisualBody ~= nil and planeVisualBody ~= 0 then
		SetBodyTransform(planeVisualBody, transform)
		ac130PlaneVisualCount = 1
	else
		ac130PlaneVisualCount = 0
	end
end

function SyncLocalPlaneVisualSafe()
	local ok, err = pcall(SyncLocalPlaneVisual)
	if not ok then
		SetPlaneVisualError("local visual", err)
	end
end

function DeleteMpPlaneVisualBody(key)
	if mpPlaneVisualBodies == nil then
		return
	end
	local body = mpPlaneVisualBodies[key]
	if body ~= nil and body ~= 0 then
		Delete(body)
	end
	mpPlaneVisualBodies[key] = nil
	if mpPlaneVisualStates ~= nil then
		mpPlaneVisualStates[key] = nil
	end
end

function DeleteAllMpPlaneVisualBodies()
	if mpPlaneVisualBodies == nil then
		mpPlaneVisualBodies = {}
		return
	end
	for key, body in pairs(mpPlaneVisualBodies) do
		if body ~= nil and body ~= 0 then
			Delete(body)
		end
		mpPlaneVisualBodies[key] = nil
	end
	mpPlaneVisualStates = {}
end

function EnsureMpPlaneVisualBody(key, transform)
	if mpPlaneVisualBodies == nil then
		mpPlaneVisualBodies = {}
	end

	local body = mpPlaneVisualBodies[key]
	if body == nil or body == 0 then
		local spawned = Spawn(PLANE_VISUAL_VOX_XML, transform)
		if spawned ~= nil and spawned[1] ~= nil then
			body = spawned[1]
			mpPlaneVisualBodies[key] = body
			if SetBodyDynamic ~= nil then
				SetBodyDynamic(body, false)
			end
		end
	end

	if body ~= nil and body ~= 0 then
		SetBodyTransform(body, transform)
	end
end

function SyncPredictedMpPlaneVisualBody(key, visual, now)
	if mpPlaneVisualStates == nil then
		mpPlaneVisualStates = {}
	end

	local state = mpPlaneVisualStates[key]
	local seq = visual.seq or 0
	if state == nil then
		state = {
			seq = seq,
			pos = Vec(visual.pos[1], visual.pos[2], visual.pos[3]),
			rot = visual.rot or Quat(),
			velocity = Vec(0, 0, 0),
			targetPos = Vec(visual.pos[1], visual.pos[2], visual.pos[3]),
			snapshotTime = now,
			drawTime = now
		}
		mpPlaneVisualStates[key] = state
	elseif state.seq ~= seq then
		local elapsed = math.max(now - (state.snapshotTime or now), 0.001)
		local newTarget = Vec(visual.pos[1], visual.pos[2], visual.pos[3])
		state.velocity = VecScale(VecSub(newTarget, state.targetPos or state.pos), 1 / elapsed)
		if VecLength(VecSub(newTarget, state.pos)) > 12 then
			state.pos = Vec(newTarget[1], newTarget[2], newTarget[3])
		else
			state.pos = VecLerp(state.pos, newTarget, 0.35)
		end
		state.rot = visual.rot or state.rot or Quat()
		state.targetPos = newTarget
		state.snapshotTime = now
		state.seq = seq
	end

	local dt = math.max(now - (state.drawTime or now), 0)
	state.drawTime = now
	state.pos = VecAdd(state.pos, VecScale(state.velocity or Vec(0, 0, 0), dt))
	EnsureMpPlaneVisualBody(key, Transform(state.pos, state.rot or Quat()))
end

function SyncMpPlaneVisuals()
	if IsSpRuntime() then
		DeleteAllMpPlaneVisualBodies()
		return
	end
	if mpPlaneVisualBodies == nil then
		mpPlaneVisualBodies = {}
	end

	local seen = {}
	local count = 0
	local now = GetTime()
	local localPlayerId = GetLocalAirstrikePlayer()
	if shared ~= nil and shared.airstrikePlaneVisuals ~= nil then
		for playerId, visual in pairs(shared.airstrikePlaneVisuals) do
			if visual ~= nil and visual.active and visual.pos ~= nil then
				seen[playerId] = true
				count = count + 1
				if playerId == localPlayerId then
					EnsureMpPlaneVisualBody(playerId, GetGameplayPlaneVisualTransform())
				else
					SyncPredictedMpPlaneVisualBody(playerId, visual, now)
				end
			end
		end
	end

	for key, _ in pairs(mpPlaneVisualBodies) do
		if not seen[key] then
			DeleteMpPlaneVisualBody(key)
		end
	end
	ac130PlaneVisualCount = count
end

function SyncMpPlaneVisualsSafe()
	local ok, err = pcall(SyncMpPlaneVisuals)
	if not ok then
		SetPlaneVisualError("mp visuals", err)
	end
end

function QueuePlaneVisualUpdate(playerId, dt)
	if IsSpRuntime() or ServerCall == nil or not airstrikeenabled or plane == nil or plane.pos == nil then
		return
	end

	if not planeVisualActive then
		planeVisualActive = true
		planeVisualSyncTimer = PLANE_VISUAL_SYNC_INTERVAL
		planeVisualLastPos = nil
		planeVisualLastFwd = nil
	end

	planeVisualSyncTimer = planeVisualSyncTimer + dt
	if planeVisualSyncTimer < PLANE_VISUAL_SYNC_INTERVAL then
		return
	end
	planeVisualSyncTimer = 0

	local transform = GetGameplayPlaneVisualTransform()
	local posNow = transform.pos
	local fwdNow = TransformToParentVec(Transform(Vec(0, 0, 0), transform.rot), Vec(0, 0, -1))
	local shouldSend = false
	if planeVisualLastPos == nil or planeVisualLastFwd == nil then
		shouldSend = true
	elseif VecLength(VecSub(posNow, planeVisualLastPos)) > PLANE_VISUAL_POS_EPS then
		shouldSend = true
	elseif VecLength(VecSub(fwdNow, planeVisualLastFwd)) > PLANE_VISUAL_DIR_EPS then
		shouldSend = true
	end

	if shouldSend then
		pendingPlaneVisualRequest = {
			active = true,
			playerId = playerId,
			pos = Vec(posNow[1], posNow[2], posNow[3]),
			rot = transform.rot
		}
		planeVisualLastPos = Vec(posNow[1], posNow[2], posNow[3])
		planeVisualLastFwd = Vec(fwdNow[1], fwdNow[2], fwdNow[3])
	end
end

function QueuePlaneVisualRemoval(playerId)
	if IsSpRuntime() or ServerCall == nil or not planeVisualActive then
		return
	end

	pendingPlaneVisualRequest = {
		active = false,
		playerId = playerId
	}
	planeVisualActive = false
	planeVisualSyncTimer = PLANE_VISUAL_SYNC_INTERVAL
	planeVisualLastPos = nil
	planeVisualLastFwd = nil
end

function FlushPlaneVisualRequest()
	if ServerCall == nil or pendingPlaneVisualRequest == nil then
		return
	end

	local request = pendingPlaneVisualRequest
	pendingPlaneVisualRequest = nil
	if request.active then
		ServerCall("server.updatePlaneVisual", request.playerId, request.pos, request.rot)
	else
		ServerCall("server.removePlaneVisual", request.playerId)
	end
end
