function server.updatePlaneVisual(playerId, pos, rot)
	playerId = tonumber(playerId)
	if shared == nil or playerId == nil or not IsValidVec3(pos) then
		return
	end
	if shared.airstrikePlaneVisuals == nil then
		InitSharedPlaneVisualState()
	end

	shared.airstrikePlaneVisualSeq = (shared.airstrikePlaneVisualSeq or 0) + 1
	shared.airstrikePlaneVisuals[playerId] = {
		active = true,
		playerId = playerId,
		seq = shared.airstrikePlaneVisualSeq,
		pos = pos,
		rot = rot or Quat()
	}
end

function server.removePlaneVisual(playerId)
	playerId = tonumber(playerId)
	if playerId == nil then
		return
	end
	ClearSharedPlaneVisual(playerId)
end

function server.fireAirstrike(playerId, shellType, barrelEnd, dir, selfDamage, friendlyFire)
	playerId = tonumber(playerId)
	shellType = tonumber(shellType)
	if playerId == nil then
		return
	end
	if not IsValidShellType(shellType) then
		return
	end
	if not IsValidVec3(barrelEnd) or not IsValidVec3(dir) or VecLength(dir) <= 0 then
		return
	end
	if IsPlayerValid ~= nil and not IsPlayerValid(playerId) and playerId ~= 0 then
		return
	end
	if GetPlayerTool ~= nil then
		local playerTool = GetPlayerTool(playerId)
		if playerTool ~= nil and playerTool ~= "" and playerTool ~= TOOL_ID then
			return
		end
	end
	if GetPlayerVehicle ~= nil then
		local vehicle = GetPlayerVehicle(playerId)
		if vehicle ~= nil and vehicle ~= 0 then
			return
		end
	end
	if not CanServerShoot(playerId, shellType) then
		return
	end

	ServerCreateProjectile(shellType, barrelEnd, dir, nil, playerId, selfDamage == true, friendlyFire == true)
	ConsumeAirstrikeAmmo(playerId)
	serverShootTimers[playerId][shellType] = GetShotCooldown(shellType)
end

function server.setAirstrikeFog(enabled, restoreFogParams, restoreFogExp, flyFogParams)
	if enabled then
		local startValue = flyFogParams ~= nil and flyFogParams[1] or flyFogStart
		local endValue = flyFogParams ~= nil and flyFogParams[2] or flyFogEnd
		local amountValue = flyFogParams ~= nil and flyFogParams[3] or flyFogAmount
		SetEnvironmentProperty("fogParams", startValue, endValue, amountValue, FLY_FOG_EXP)
	else
		if restoreFogParams ~= nil then
			SetEnvironmentProperty("fogParams", restoreFogParams[1], restoreFogParams[2], restoreFogParams[3], restoreFogExp)
		end
	end
end

function server.alignAirstrikePlayerAimOnce(playerId, targetPos)
	playerId = tonumber(playerId)
	if playerId == nil or not IsValidVec3(targetPos) then
		return
	end
	if IsPlayerValid ~= nil and not IsPlayerValid(playerId) and playerId ~= 0 then
		return
	end
	if GetPlayerTransform == nil or SetPlayerTransform == nil then
		return
	end

	local ok, transform = pcall(GetPlayerTransform, playerId)
	if not ok or transform == nil or transform.pos == nil then
		return
	end
	local flatTarget = Vec(targetPos[1], transform.pos[2], targetPos[3])
	if VecLength(VecSub(flatTarget, transform.pos)) < AC130_PLAYER_AIM_ALIGN_MIN_DISTANCE then
		return
	end

	local velocity = nil
	if GetPlayerVelocity ~= nil then
		local okVelocity, result = pcall(GetPlayerVelocity, playerId)
		if okVelocity then
			velocity = result
		end
	end

	pcall(SetPlayerTransform, Transform(transform.pos, QuatLookAt(transform.pos, flatTarget)), playerId)

	if velocity ~= nil and SetPlayerVelocity ~= nil then
		pcall(SetPlayerVelocity, velocity, playerId)
	end
end

function server.applyAirstrikeHit(shellType, pos, dir, normal, hittype, ownerId, selfDamage, friendlyFire)
	shellType = tonumber(shellType)
	if not IsValidShellType(shellType) and shellType ~= CLUSTER_FRAGMENT_SHELL then
		return
	end
	if not IsValidVec3(pos) or not IsValidVec3(dir) then
		return
	end
	if normal == nil or not IsValidVec3(normal) then
		normal = Vec(0, 1, 0)
	end

	local projectile = {
		type = shellType,
		pos = pos,
		voxBody = nil,
		source = "server",
		ownerId = ownerId,
		selfDamage = selfDamage,
		friendlyFire = friendlyFire
	}

	if shellType == 6 and hittype == "water" then
		EmitImpactEvent(shellType, pos, dir, "water")
		Shockwave(pos, ownerId, selfDamage, friendlyFire)
		return
	end

	local options = GetServerProjectileOptions()
	options.spawnClusterFragments = false
	ProjectileHit(projectile, pos, dir, normal, pos, options)
end

function server.applyAirstrikePlayerDamage(ownerId, targetPlayerId, shellType, hitFactor, selfDamage, friendlyFire)
	local projectile = {
		type = tonumber(shellType),
		ownerId = ownerId,
		selfDamage = selfDamage,
		friendlyFire = friendlyFire,
		source = "server"
	}
	ApplyProjectilePlayerDamage(projectile, targetPlayerId, hitFactor)
end

function InitServerTool()
	RegisterTool(TOOL_ID, TOOL_NAME, TOOL_VOX)
	SetString("game.tool."..TOOL_ID..".ammo", "")
	SetString("game.tool."..TOOL_ID..".ammo.display", "")
	if GetInt("game.fire.maxcount") < MAX_FIRE_COUNT then
		SetInt("game.fire.maxcount", MAX_FIRE_COUNT)
	end
end

function SyncAirstrikePlayers()
	if PlayersRemoved ~= nil then
		for playerId in PlayersRemoved() do
			serverShootTimers[playerId] = nil
			ClearSharedPlaneVisual(playerId)
		end
	end

	if PlayersAdded ~= nil then
		for playerId in PlayersAdded() do
			EnableAirstrikeForPlayer(playerId)
		end
	end

	if Players ~= nil then
		local activePlayers = {}
		for playerId in Players() do
			activePlayers[playerId] = true
			EnableAirstrikeForPlayer(playerId)
		end
		ClearMissingSharedPlaneVisuals(activePlayers)
		return
	end

	if GetAllPlayers ~= nil then
		local players = GetAllPlayers()
		local activePlayers = {}
		for i=1, #players do
			activePlayers[players[i]] = true
			EnableAirstrikeForPlayer(players[i])
		end
		ClearMissingSharedPlaneVisuals(activePlayers)
	end

	if GetAddedPlayers ~= nil then
		local players = GetAddedPlayers()
		for i=1, #players do
			EnableAirstrikeForPlayer(players[i])
		end
	end

	if GetMaxPlayers ~= nil and IsPlayerValid ~= nil then
		local activePlayers = {}
		for i=0, GetMaxPlayers() do
			if IsPlayerValid(i) then
				activePlayers[i] = true
				EnableAirstrikeForPlayer(i)
			else
				ClearSharedPlaneVisual(i)
			end
		end
		ClearMissingSharedPlaneVisuals(activePlayers)
	end
end

function EnableAirstrikeForPlayer(playerId)
	if playerId == nil or SetToolEnabled == nil then
		return
	end

	SetToolEnabled(TOOL_ID, true, playerId)
end

function GetServerShootTimers(playerId)
	if serverShootTimers[playerId] == nil then
		serverShootTimers[playerId] = {}
		for i=1, SHELL_COUNT do
			serverShootTimers[playerId][i] = 0
		end
	end
	return serverShootTimers[playerId]
end

function CanServerShoot(playerId, shellType)
	if not IsAirstrikeShellAllowed(shellType) then
		return false
	end
	local timers = GetServerShootTimers(playerId)
	if timers[shellType] > 0 then
		return false
	end
	local maxProjectiles = GetAirstrikeHostConfig().maxProjectilesPerPlayer or 0
	if maxProjectiles > 0 and CountActiveProjectilesForOwner(playerId) >= maxProjectiles then
		return false
	end
	if not HasAirstrikeAmmo(playerId) then
		return false
	end
	return true
end

function GetAirstrikeAmmo(playerId)
	if GetToolAmmo == nil then
		return 0
	end
	local ok, ammo = pcall(GetToolAmmo, TOOL_ID, playerId)
	if ok and ammo ~= nil then
		return tonumber(ammo) or 0
	end
	ok, ammo = pcall(GetToolAmmo, TOOL_ID)
	if ok and ammo ~= nil then
		return tonumber(ammo) or 0
	end
	return 0
end

function HasAirstrikeAmmo(playerId)
	if GetAirstrikeHostConfig().unlimitedAmmo then
		return true
	end
	return GetAirstrikeAmmo(playerId) > 0
end

function ConsumeAirstrikeAmmo(playerId)
	if GetAirstrikeHostConfig().unlimitedAmmo or SetToolAmmo == nil then
		return
	end
	SetToolAmmo(TOOL_ID, math.max(GetAirstrikeAmmo(playerId) - 1, 0), playerId)
end

function ServerCreateProjectile(shellType, barrelEnd, dir, absoluteVelocity, ownerId, selfDamage, friendlyFire)
	CreateProjectile(shellType, barrelEnd, dir, absoluteVelocity, GetServerProjectileOptions(), ownerId, selfDamage, friendlyFire)
end

function ServerTickProjectiles(dt)
	TickProjectilePool(dt, GetServerProjectileOptions())
	TickSmokeEmitters(dt)
end

function ServerTickProjectilesSafe(dt)
	local ok, err = pcall(ServerTickProjectiles, dt)
	if not ok then
		SetAc130ServerError("server projectile tick", err)
	end
end

function ServerProjectileOperations(projectile, dt, shellIndex)
	ProjectileOperations(projectile, dt, shellIndex, GetServerProjectileOptions())
end

function ApplyProjectilePlayerDamage(projectile, hitPlayer, hitFactor)
	if ApplyPlayerDamage == nil or hitPlayer == nil then
		return false
	end
	currentAirstrikeDamageProjectile = projectile
	local canDamage = CanAirstrikeDamagePlayer(projectile.ownerId, hitPlayer, projectile.type)
	currentAirstrikeDamageProjectile = nil
	if not canDamage then
		return false
	end

	local damage = nil
	if projectile.type == 1 then
		damage = AC130_25MM_PLAYER_DAMAGE
	elseif projectile.type == 7 then
		damage = AC130_ACID_PLAYER_DAMAGE
	end
	if damage == nil then
		return false
	end

	local damageFactor = tonumber(hitFactor) or 1
	if damageFactor < 0 then
		damageFactor = 0
	end

	local amount = damage * damageFactor * GetAirstrikeDamageMultiplier()
	local ok = false
	if tonumber(hitPlayer) == 0 then
		ok = pcall(ApplyPlayerDamage, amount, "airstrike")
		if not ok then
			ok = pcall(ApplyPlayerDamage, hitPlayer, amount, "airstrike", projectile.ownerId)
		end
	else
		ok = pcall(ApplyPlayerDamage, hitPlayer, amount, "airstrike", projectile.ownerId)
	end
	return ok
end

function CanAirstrikeDamagePlayer(ownerId, targetPlayerId, shellType)
	ownerId = tonumber(ownerId)
	targetPlayerId = tonumber(targetPlayerId)
	if ownerId ~= nil and targetPlayerId ~= nil and ownerId == targetPlayerId then
		if currentAirstrikeDamageProjectile ~= nil and currentAirstrikeDamageProjectile.selfDamage ~= nil then
			return currentAirstrikeDamageProjectile.selfDamage == true
		end
		return GetAirstrikeClientConfig().selfDamage == true
	end
	if ownerId ~= nil and targetPlayerId ~= nil and AreAirstrikePlayersFriendly(ownerId, targetPlayerId) then
		if currentAirstrikeDamageProjectile ~= nil and currentAirstrikeDamageProjectile.friendlyFire ~= nil then
			return currentAirstrikeDamageProjectile.friendlyFire == true
		end
		return GetAirstrikeClientConfig().friendlyFire == true
	end
	return true
end

function AreAirstrikePlayersFriendly(ownerId, targetPlayerId)
	if ownerId == nil or targetPlayerId == nil or ownerId == targetPlayerId then
		return false
	end
	local ownerTeam = GetAirstrikePlayerTeam(ownerId)
	local targetTeam = GetAirstrikePlayerTeam(targetPlayerId)
	if ownerTeam ~= nil and targetTeam ~= nil and tonumber(ownerTeam) ~= 0 then
		return tonumber(ownerTeam) == tonumber(targetTeam)
	end
	return false
end

function GetAirstrikePlayerTeam(playerId)
	local teamFunctions = {
		teamsGetTeamId,
		GetPlayerTeam,
		GetPlayerTeamId,
		GetTeam
	}
	for i=1, #teamFunctions do
		local fn = teamFunctions[i]
		if fn ~= nil then
			local ok, team = pcall(fn, playerId)
			if ok and team ~= nil then
				return tonumber(team)
			end
		end
	end
	return nil
end

function QueryPlayerProjectileHit(projectile, dir, maxDist)
	if QueryShot == nil then
		return QueryRaycast(projectile.pos, dir, maxDist)
	end

	local ok, hit, dist, shape, hitPlayer, hitFactor, normal
	if projectile.ownerId ~= nil and ShouldProjectileAllowSelfDamage(projectile) then
		ok, hit, dist, shape, hitPlayer, hitFactor, normal = pcall(QueryShot, projectile.pos, dir, maxDist, 0)
	else
		ok, hit, dist, shape, hitPlayer, hitFactor, normal = pcall(QueryShot, projectile.pos, dir, maxDist, 0, projectile.ownerId)
	end
	if not ok then
		return QueryRaycast(projectile.pos, dir, maxDist)
	end
	if hit and hitPlayer ~= nil then
		if hitPlayer == 0 and shape ~= nil and shape ~= 0 then
			hitPlayer = nil
			hitFactor = nil
		end
		return hit, dist, normal, hitPlayer, hitFactor
	end
	return hit, dist, normal, nil, nil, shape
end

function ShouldProjectileAllowSelfDamage(projectile)
	if projectile ~= nil and projectile.selfDamage ~= nil then
		return projectile.selfDamage == true
	end
	return GetAirstrikeClientConfig().selfDamage == true
end

function ServerTickCooldowns(dt)
	for playerId, timers in pairs(serverShootTimers) do
		for i=1, #timers do
			if timers[i] > 0 then
				timers[i] = timers[i] - dt
			else
				timers[i] = 0
			end
		end
	end
end

function SpawnSmokeCanister(pos, dir, normal)
	if pos == nil then
		return
	end

	normal = normal or Vec(0, 1, 0)
	if VecLength(normal) <= 0 then
		normal = Vec(0, 1, 0)
	else
		normal = VecNormalize(normal)
	end
	dir = dir or normal
	if VecLength(dir) <= 0 then
		dir = normal
	else
		dir = VecNormalize(dir)
	end

	local spawnPos = VecAdd(pos, VecScale(normal, 0.25))
	local transform = Transform(spawnPos, QuatLookAt(spawnPos, VecAdd(spawnPos, dir)))
	local body = nil
	local shape = nil
	local ok, spawned = pcall(Spawn, SMOKE_CANISTER_XML, transform)
	if ok and spawned ~= nil and spawned[1] ~= nil then
		body = spawned[1]
		shape = GetSmokeCanisterShape(body)
		if SetBodyVelocity ~= nil and body ~= 0 then
			SetBodyVelocity(body, VecScale(dir, 2.0))
		end
	end

	RegisterSmokeEmitter(body, shape, spawnPos)
end

function GetSmokeCanisterShape(body)
	if body == nil or body == 0 or GetBodyShapes == nil then
		return nil
	end
	local ok, shapes = pcall(GetBodyShapes, body)
	if ok and shapes ~= nil and shapes[1] ~= nil then
		return shapes[1]
	end
	return nil
end

function RegisterSmokeEmitter(body, shape, fallbackPos)
	if smokeEmitters == nil then
		smokeEmitters = {}
	end
	if shared ~= nil and shared.airstrikeSmokeEmitters == nil then
		InitSharedSmokeEmitterState()
	end

	local slot = nil
	for i=1, MAX_SMOKE_EMITTERS do
		if smokeEmitters[i] == nil or not smokeEmitters[i].active then
			slot = i
			break
		end
	end
	if slot == nil then
		slot = 1
	end

	smokeEmitters[slot] = {
		active = true,
		body = body,
		shape = shape,
		pos = fallbackPos or Vec(0, 0, 0),
		timer = SMOKE_EMIT_DURATION
	}
	UpdateSharedSmokeEmitter(slot, smokeEmitters[slot])
end

function TickSmokeEmitters(dt)
	if smokeEmitters == nil then
		return
	end
	for i=1, MAX_SMOKE_EMITTERS do
		local emitter = smokeEmitters[i]
		if emitter ~= nil and emitter.active then
			emitter.timer = (emitter.timer or 0) - dt
			if emitter.timer <= 0 then
				emitter.active = false
				ClearSharedSmokeEmitter(i)
			else
				if not UpdateSharedSmokeEmitter(i, emitter) then
					emitter.active = false
					ClearSharedSmokeEmitter(i)
				end
			end
		end
	end
end

function IsSmokeCanisterIntact(emitter)
	if emitter == nil or emitter.body == nil or emitter.body == 0 then
		return false
	end
	if IsHandleValid ~= nil and not IsHandleValid(emitter.body) then
		return false
	end
	if emitter.shape ~= nil and emitter.shape ~= 0 then
		if IsHandleValid ~= nil and not IsHandleValid(emitter.shape) then
			return false
		end
		if IsShapeBroken ~= nil and IsShapeBroken(emitter.shape) then
			return false
		end
		return true
	end
	return true
end

function GetSmokeEmitterPos(emitter)
	if emitter == nil then
		return nil
	end
	if emitter.body ~= nil and emitter.body ~= 0 and GetBodyTransform ~= nil then
		if not IsSmokeCanisterIntact(emitter) then
			return nil
		end
		local ok, transform = pcall(GetBodyTransform, emitter.body)
		if ok and transform ~= nil and transform.pos ~= nil then
			return transform.pos
		end
		return nil
	end
	return emitter.pos or Vec(0, 0, 0)
end

function UpdateSharedSmokeEmitter(slot, emitter)
	if shared == nil then
		return false
	end
	if shared.airstrikeSmokeEmitters == nil then
		InitSharedSmokeEmitterState()
	end
	local sharedEmitter = shared.airstrikeSmokeEmitters[slot]
	if sharedEmitter == nil then
		return false
	end
	local pos = GetSmokeEmitterPos(emitter)
	if pos == nil then
		return false
	end
	emitter.pos = pos
	sharedEmitter.active = emitter.active == true
	sharedEmitter.pos = emitter.pos or Vec(0, 0, 0)
	sharedEmitter.remaining = emitter.timer or 0
	return true
end

function ClearSharedSmokeEmitter(slot)
	if shared ~= nil and shared.airstrikeSmokeEmitters ~= nil and shared.airstrikeSmokeEmitters[slot] ~= nil then
		shared.airstrikeSmokeEmitters[slot].active = false
		shared.airstrikeSmokeEmitters[slot].remaining = 0
	end
end
