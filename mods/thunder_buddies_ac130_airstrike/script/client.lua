function ClientTick(dt)
	ClientProcessImpactEventsSafe()
	if IsSpRuntime() then
		TickLocalProjectiles(dt)
	end
	local playerId = GetLocalAirstrikePlayer()

	if IsAirstrikeSelected() then
		EnsureSelectedShellAllowed()
		SetAc130InputLocks(flycamenabled)
		if IsAc130OptionsTogglePressed() then
			ac130OptionsOpen = not ac130OptionsOpen
		end
		firing = not ac130OptionsOpen and InputDownAc130("shoot", playerId)
		airstrikeenabled = true
		if equipTimer < 1 then
			equipTimer = equipTimer + dt * 2
		end

		if showControlsTimer > 0 then
			showControlsTimer = showControlsTimer - dt
		end

		if shellSelectionAlpha > 0 then
			shellSelectionAlpha = shellSelectionAlpha - (dt/3)
		end

		if firing then
			ShootSafe()
			if selectedshell == 1 then PlayLoop(gunsounds[selectedshell], plane.barrel.pos, 0.4) end
			if selectedshell == 5 or selectedshell == 7 then PlayLoop(fireloop, plane.barrel.pos, 0.2) end
			if selectedshell == 6 then PlayLoop(waterloop, plane.barrel.pos, 0.8) end
		end

		if not ac130OptionsOpen and InputPressedAc130("nextShell", playerId) then
			PlaySound(switchsound, GetCameraTransform().pos, 0.4)
			AdvanceSelectedShell()
			shellSelectionAlpha = 1
		end
		if not ac130OptionsOpen and InputPressedAc130("previousShell", playerId) then
			PlaySound(switchsound, GetCameraTransform().pos, 0.4)
			RewindSelectedShell()
			shellSelectionAlpha = 1
		end

		if not ac130OptionsOpen and InputPressedAc130("togglePlaneView", playerId) then
			if flycamenabled then
				local exitAimPos = GetCamLookPos()
				RequestAirstrikePlayerAimAlignOnce(playerId, exitAimPos)
				flycamenabled = false
			else
				flycamenabled = true
			end
			showControlsTimer = 3
			if flycamenabled then
				fogChange = true
				lastFlyFogStart = nil
				UpdateFlyFogForZoom()
			end
		end
		if InputPressedAc130("pause", playerId) or InputPressedAc130("map", playerId) then
			flycamenabled = false
		end
		if flycamenabled then
			FlyCam(playerId)
			UpdateFlyFogForZoom()
		elseif fogChange then
			fogChange = false
			SetAirstrikeFog(false)
		end

		if flycamenabled then
			aimpos, ac130AimHit, ac130AimDistance = GetCamLookPos()
		else
			aimpos, ac130AimHit, ac130AimDistance = GetAimPos()
		end

		local b = GetToolBody()
		if b ~= 0 then
			toolTrans = GetBodyTransform(b)
			if lightTimer > 0 then
				PointLight(plane.barrel.pos, 1, 1, 1, 1)
				lightTimer = lightTimer - dt
			end

			if body ~= b then
				body = b
				local shapes = GetBodyShapes(b)
				ac130ToolShapeCount = #shapes
				radioshape = shapes[1]
				antennashape = shapes[2]
				blinkshape = shapes[3]
				radiotransformation = GetShapeLocalTransform(radioshape)
				antennatransformation = GetShapeLocalTransform(antennashape)
				blinktransformation = GetShapeLocalTransform(blinkshape)
			end

			if equipTimer > 1 and not radioactivated then
				PlaySound(beepsound, GetCameraTransform().pos, 0.4)
				radioactivated = true
			end

			if radioactivated then
				SetShapeEmissiveScale(radioshape, 0.5)
			else
				SetShapeEmissiveScale(radioshape, 0)
			end

			if firing then
				SetShapeEmissiveScale(blinkshape, 5)
			else
				SetShapeEmissiveScale(blinkshape, 0)
			end

			ApplyToolHoldTransform()
			ApplyRadioHandPoseTransform(dt, playerId, firing)

			at = TransformCopy(antennatransformation)
			at.pos = VecAdd(at.pos, VecScale(ANTENNA_EXTEND_OFFSET, equipTimer))
			SetShapeLocalTransform(antennashape, at)
		end

		AdvanceGameplayPlane()
		QueuePlaneVisualUpdate(playerId, dt)
	else
		QueuePlaneVisualRemoval(playerId)
		if airstrikeenabled or radioactivated or flycamenabled or ac130OptionsOpen or equipTimer > 0 or fogChange or ac130InputLockActive or ac130MapLockActive then
			ResetActiveAirstrikeState()
		end
	end

	for i=1, #shoottimers do
		if shoottimers[i] > 0 then
			shoottimers[i] = shoottimers[i] - dt
		else
			shoottimers[i] = 0
		end
	end
end

function ClientTickSafe(dt)
	local ok, err = pcall(ClientTick, dt)
	if not ok then
		SetAc130ClientError("client tick", err)
		pcall(ResetActiveAirstrikeState)
	end
end

function ClientWorldTick(dt)
	if IsSpRuntime() then
		DrawLocalProjectilesSafe()
	else
		FlushFireRequests()
	end
	FlushFogRequest()
	FlushPlaneVisualRequest()
	DrawSharedProjectilesSafe()
	DrawSmokeEmittersSafe()
	SyncLocalPlaneVisualSafe()
	SyncMpPlaneVisualsSafe()
end

function ClientWorldTickSafe(dt)
	local ok, err = pcall(ClientWorldTick, dt)
	if not ok then
		SetAc130ClientError("client world tick", err)
	end
end

function ClientPostUpdate(dt)
	if IsSpRuntime() then
		FlushSpHitRequestsSafe()
		FlushSpPlayerDamageRequestsSafe()
	end
end

function ClientPostUpdateSafe(dt)
	local ok, err = pcall(ClientPostUpdate, dt)
	if not ok then
		SetAc130ClientError("client post update", err)
	end
end

function ClientDrawUi()
	if airstrikeenabled and not IsLocalPlayerInVehicle() then
		DrawAc130Crosshair()
		DrawAc130ShellSelection()
		DrawAc130Controls()
		DrawAc130OptionsWindowSafe()
	end
end

function ClientDrawUiSafe()
	local ok, err = pcall(ClientDrawUi)
	if not ok then
		SetAc130ClientError("client draw ui", err)
	end
end
