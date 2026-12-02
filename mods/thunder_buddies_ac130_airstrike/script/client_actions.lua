function SetAc130InputLocks(enabled)
	if enabled then
		SetBool("game.input.locktool", true)
		SetBool("game.disablemap", true)
		ac130InputLockActive = true
		ac130MapLockActive = true
		return
	end

	if ac130InputLockActive then
		SetBool("game.input.locktool", false)
		ac130InputLockActive = false
	end
	if ac130MapLockActive then
		SetBool("game.disablemap", false)
		ac130MapLockActive = false
	end
end

function ResetActiveAirstrikeState()
	airstrikeenabled = false
	radioactivated = false
	flycamenabled = false
	ac130OptionsOpen = false
	showControlsTimer = 5
	leftHandPressAmount = 0
	SetAc130InputLocks(false)
	equipTimer = 0
	if fogChange then
		fogChange = false
		SetAirstrikeFog(false)
	end
end

function GetFlyFogParams()
	local zoomRange = math.max(maxzoom - minzoom, 0.001)
	local zoomT = clamp((zoomlevel - minzoom) / zoomRange, 0, 1)
	local fogStartValue = FLY_FOG_START_MIN_ZOOM + (FLY_FOG_START_MAX_ZOOM - FLY_FOG_START_MIN_ZOOM) * zoomT
	local fogEndValue = FLY_FOG_END_MIN_ZOOM + (FLY_FOG_END_MAX_ZOOM - FLY_FOG_END_MIN_ZOOM) * zoomT
	local fogAmountValue = FLY_FOG_AMOUNT_MIN_ZOOM + (FLY_FOG_AMOUNT_MAX_ZOOM - FLY_FOG_AMOUNT_MIN_ZOOM) * zoomT
	return fogStartValue, fogEndValue, fogAmountValue, FLY_FOG_EXP
end

function ShouldUpdateFlyFog(fogStartValue, fogEndValue, fogAmountValue, fogExpValue)
	if lastFlyFogStart == nil then
		return true
	end
	local eps = FLY_FOG_UPDATE_EPS or 0.01
	return math.abs(fogStartValue - lastFlyFogStart) > eps
		or math.abs(fogEndValue - lastFlyFogEnd) > eps
		or math.abs(fogAmountValue - lastFlyFogAmount) > eps
		or math.abs(fogExpValue - lastFlyFogExp) > eps
end

function UpdateFlyFogForZoom()
	local fogStartValue, fogEndValue, fogAmountValue, fogExpValue = GetFlyFogParams()
	if ShouldUpdateFlyFog(fogStartValue, fogEndValue, fogAmountValue, fogExpValue) then
		lastFlyFogStart = fogStartValue
		lastFlyFogEnd = fogEndValue
		lastFlyFogAmount = fogAmountValue
		lastFlyFogExp = fogExpValue
		SetAirstrikeFog(true)
	end
end

function SetAirstrikeFog(enabled)
	if enabled then
		flyFogStart, flyFogEnd, flyFogAmount, flyFogExp = GetFlyFogParams()
	end
	if ServerCall ~= nil then
		pendingFogRequest = {
			enabled = enabled,
			restoreFogParams = Vec(fogStart, fogEnd, fogAmount),
			restoreFogExp = fogExp,
			flyFogParams = Vec(flyFogStart, flyFogEnd, flyFogAmount)
		}
	else
		if enabled then
			SetEnvironmentProperty("fogParams", flyFogStart, flyFogEnd, flyFogAmount, flyFogExp)
		else
			SetEnvironmentProperty("fogParams", fogStart, fogEnd, fogAmount, fogExp)
		end
	end
end

function FlushFogRequest()
	if ServerCall == nil or pendingFogRequest == nil then
		return
	end

	local request = pendingFogRequest
	pendingFogRequest = nil
	ServerCall("server.setAirstrikeFog", request.enabled, request.restoreFogParams, request.restoreFogExp, request.flyFogParams)
end

function RequestAirstrikePlayerAimAlignOnce(playerId, targetPos)
	if targetPos == nil or not IsValidVec3(targetPos) then
		return
	end
	if ServerCall ~= nil then
		ServerCall("server.alignAirstrikePlayerAimOnce", playerId, Vec(targetPos[1], targetPos[2], targetPos[3]))
	elseif server ~= nil and server.alignAirstrikePlayerAimOnce ~= nil then
		server.alignAirstrikePlayerAimOnce(playerId, targetPos)
	end
end

function Shoot()
	if shoottimers[selectedshell] > 0 then
		return false
	end
	if not IsAirstrikeShellAllowed(selectedshell) then
		return false
	end
	if aimpos == nil then
		aimpos = flycamenabled and GetCamLookPos() or GetAimPos()
	end
	if aimpos == nil or plane == nil or plane.barrel == nil or plane.barrel.pos == nil then
		return false
	end

	local barrelEnd = TransformToParentPoint(plane.barrel, Vec(0, -1, -2))
	local dir = VecSub(aimpos, barrelEnd)
	if VecLength(dir) <= 0 then
		return false
	end
	local spawnPos = VecAdd(barrelEnd, VecScale(VecNormalize(dir), PROJECTILE_SPAWN_OFFSET))

	-- SP owns projectile flight locally because server.tick is not reliable in this setup.
	-- MP sends a small fire request and lets the server own projectile simulation/destruction.
	if ServerCall ~= nil then
		if IsSpRuntime() then
			ac130LastShot = "local shell "..tostring(selectedshell)
			local clientConfig = GetAirstrikeClientConfig()
			LocalCreateProjectile(selectedshell, spawnPos, dir, nil, GetLocalAirstrikePlayer(), clientConfig.selfDamage == true, clientConfig.friendlyFire == true)
		else
			ac130LastShot = "server request shell "..tostring(selectedshell)
			QueueFireRequest(selectedshell, spawnPos, dir)
		end
	else
		ac130LastShot = "legacy local shell "..tostring(selectedshell)
		local clientConfig = GetAirstrikeClientConfig()
		LocalCreateProjectile(selectedshell, spawnPos, dir, nil, GetLocalAirstrikePlayer(), clientConfig.selfDamage == true, clientConfig.friendlyFire == true)
	end

	shoottimers[selectedshell] = GetShotCooldown(selectedshell)
	if selectedshell == 2 or selectedshell == 3 then
		PlaySound(gunsounds[selectedshell], plane.barrel.pos, 10)
	elseif selectedshell == 4 then
		PlaySound(gunsounds[2], plane.barrel.pos, 10)
	elseif selectedshell == SMOKE_SHELL then
		PlaySound(gunsounds[SMOKE_SHELL], plane.barrel.pos, SMOKE_SHOT_SOUND_VOLUME, true, SMOKE_SHOT_SOUND_PITCH)
	end
	lightTimer = 0.05
	return true
end

function ShootSafe()
	local ok, result = pcall(Shoot)
	if not ok then
		SetAc130ClientError("shoot", result)
		return false
	end
	return result == true
end

function QueueFireRequest(shellType, barrelEnd, dir)
	pendingFireRequests[nextFireRequestId] = {
		playerId = GetLocalAirstrikePlayer(),
		shellType = shellType,
		barrelEnd = Vec(barrelEnd[1], barrelEnd[2], barrelEnd[3]),
		dir = Vec(dir[1], dir[2], dir[3]),
		selfDamage = GetAirstrikeClientConfig().selfDamage == true,
		friendlyFire = GetAirstrikeClientConfig().friendlyFire == true
	}
	nextFireRequestId = nextFireRequestId + 1
end

function FlushFireRequests()
	if ServerCall == nil or pendingFireRequests == nil then
		return
	end

	for requestId, request in pairs(pendingFireRequests) do
		ServerCall("server.fireAirstrike", request.playerId, request.shellType, request.barrelEnd, request.dir, request.selfDamage, request.friendlyFire)
		pendingFireRequests[requestId] = nil
	end
end

function QueueSpHitRequest(shellType, pos, dir, normal, hittype, ownerId, selfDamage, friendlyFire)
	if pendingSpHitRequests == nil then
		pendingSpHitRequests = {}
	end
	pendingSpHitRequests[nextSpHitRequestId] = {
		shellType = shellType,
		pos = Vec(pos[1], pos[2], pos[3]),
		dir = Vec(dir[1], dir[2], dir[3]),
		normal = Vec(normal[1], normal[2], normal[3]),
		hittype = hittype or "ground",
		ownerId = ownerId,
		selfDamage = selfDamage,
		friendlyFire = friendlyFire
	}
	nextSpHitRequestId = nextSpHitRequestId + 1
end

function FlushSpHitRequests()
	if pendingSpHitRequests == nil then
		return
	end
	for requestId, request in pairs(pendingSpHitRequests) do
		-- Destructive calls from SP client.tick can stop the tool without a Lua error.
		-- Flush them from draw through a one-shot server function instead.
		if ServerCall ~= nil then
			ServerCall("server.applyAirstrikeHit", request.shellType, request.pos, request.dir, request.normal, request.hittype, request.ownerId, request.selfDamage, request.friendlyFire)
		else
			server.applyAirstrikeHit(request.shellType, request.pos, request.dir, request.normal, request.hittype, request.ownerId, request.selfDamage, request.friendlyFire)
		end
		pendingSpHitRequests[requestId] = nil
	end
end

function FlushSpHitRequestsSafe()
	local ok, err = pcall(FlushSpHitRequests)
	if not ok then
		pendingSpHitRequests = {}
		SetAc130ClientError("sp hit flush", err)
	end
end

function QueueSpPlayerDamageRequest(ownerId, targetPlayerId, shellType, hitFactor, selfDamage, friendlyFire)
	if pendingSpPlayerDamageRequests == nil then
		pendingSpPlayerDamageRequests = {}
	end
	if nextSpPlayerDamageRequestId == nil then
		nextSpPlayerDamageRequestId = 1
	end
	pendingSpPlayerDamageRequests[nextSpPlayerDamageRequestId] = {
		ownerId = ownerId,
		targetPlayerId = targetPlayerId,
		shellType = shellType,
		hitFactor = hitFactor or 1,
		selfDamage = selfDamage,
		friendlyFire = friendlyFire
	}
	nextSpPlayerDamageRequestId = nextSpPlayerDamageRequestId + 1
end

function FlushSpPlayerDamageRequests()
	if pendingSpPlayerDamageRequests == nil then
		return
	end
	for requestId, request in pairs(pendingSpPlayerDamageRequests) do
		if ServerCall ~= nil then
			ServerCall("server.applyAirstrikePlayerDamage", request.ownerId, request.targetPlayerId, request.shellType, request.hitFactor, request.selfDamage, request.friendlyFire)
		else
			server.applyAirstrikePlayerDamage(request.ownerId, request.targetPlayerId, request.shellType, request.hitFactor, request.selfDamage, request.friendlyFire)
		end
		pendingSpPlayerDamageRequests[requestId] = nil
	end
end

function FlushSpPlayerDamageRequestsSafe()
	local ok, err = pcall(FlushSpPlayerDamageRequests)
	if not ok then
		pendingSpPlayerDamageRequests = {}
		SetAc130ClientError("sp player damage flush", err)
	end
end
