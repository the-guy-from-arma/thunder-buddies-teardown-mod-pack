function GetServerProjectileOptions()
	-- Authoritative MP/server path: synchronize projectile visuals and emit impact events.
	return {
		source = "server",
		syncShared = true,
		emitImpact = true,
		playLocalImpact = false,
		spawnNapalmBody = true
	}
end

function GetLocalProjectileOptions()
	-- SP/client path: simulate flight locally, play local impact feedback, queue destruction safely.
	return {
		source = "local",
		syncShared = false,
		emitImpact = false,
		playLocalImpact = true,
		queueSpHit = true,
		applyDestruction = false,
		spawnNapalmBody = false
	}
end

function LocalCreateProjectile(shellType, barrelEnd, dir, absoluteVelocity, ownerId, selfDamage, friendlyFire)
	local clientConfig = GetAirstrikeClientConfig()
	if selfDamage == nil then
		selfDamage = clientConfig.selfDamage == true
	end
	if friendlyFire == nil then
		friendlyFire = clientConfig.friendlyFire == true
	end
	CreateProjectile(shellType, barrelEnd, dir, absoluteVelocity, GetLocalProjectileOptions(), ownerId, selfDamage, friendlyFire)
end

function CreateProjectile(shellType, barrelEnd, dir, absoluteVelocity, options, ownerId, selfDamage, friendlyFire)
	options = options or GetServerProjectileOptions()
	if #airstrikeprojectileHandler.shells == 0 then
		InitLocalProjectileState()
	end

	local shellIndex = airstrikeprojectileHandler.shellNum
	airstrikeprojectileHandler.shells[shellIndex] = deepcopy(airstrikeprojectileHandler.defaultShell)
	local loadedShell = airstrikeprojectileHandler.shells[shellIndex]
	loadedShell.active = true
	loadedShell.pos = barrelEnd
	loadedShell.type = shellType
	loadedShell.source = options.source or "server"
	loadedShell.ownerId = ownerId
	loadedShell.selfDamage = selfDamage
	loadedShell.friendlyFire = friendlyFire
	loadedShell.rejectBody = GetProjectileRejectBody()
	loadedShell.flightTimer = 0
	loadedShell.maxLifetime = GetProjectileMaxLifetime(shellType)
	local projectileDir = VecNormalize(dir)
	if shellType == 5 and options.spawnNapalmBody then
		local projectile = Spawn("<voxbox size='1 1 1' color='0.77 0.33 0.23' prop='true' material='wood'/>", Transform(barrelEnd, QuatLookAt(projectileDir)))
		SpawnFire(barrelEnd)
		loadedShell.voxBody = projectile[1]
		loadedShell.aliveTimer = 10
	elseif shellType == 5 then
		loadedShell.voxBody = nil
		loadedShell.aliveTimer = 0
	end
	loadedShell.predictedBulletVelocity = absoluteVelocity or VecScale(projectileDir, GetProjectileSpeed(shellType))
	if options.syncShared then
		UpdateSharedProjectile(shellIndex, loadedShell, VecScale(loadedShell.predictedBulletVelocity, 1 / 60))
	end
	airstrikeprojectileHandler.shellNum = (airstrikeprojectileHandler.shellNum%MAX_PROJECTILES) + 1
end

function GetProjectileMaxLifetime(shellType)
	if shellType == CLUSTER_FRAGMENT_SHELL then
		return AC130_CLUSTER_FRAGMENT_MAX_LIFETIME
	end
	return AC130_PROJECTILE_MAX_LIFETIME
end

function GetProjectileSpeed(shellType)
	if AC130_PROJECTILE_SPEEDS ~= nil and AC130_PROJECTILE_SPEEDS[shellType] ~= nil then
		return AC130_PROJECTILE_SPEEDS[shellType]
	end
	return AC130_PROJECTILE_SPEED
end

function GetProjectileRejectBody()
	if body ~= nil and body ~= 0 then
		return body
	end
	if GetToolBody ~= nil then
		local toolBody = GetToolBody()
		if toolBody ~= nil and toolBody ~= 0 then
			return toolBody
		end
	end
	return nil
end

function TickProjectilePool(dt, options)
	options = options or GetServerProjectileOptions()
	for key, shell in ipairs(airstrikeprojectileHandler.shells) do
		local matchingSource = IsProjectileSource(shell, options)
		if matchingSource and shell.type == 5 and shell.aliveTimer > 0 then
			shell.aliveTimer = shell.aliveTimer - dt
			if shell.aliveTimer < 0.1 then
				Delete(shell.voxBody)
				shell.aliveTimer = 0
			end
		end

		if shell.active and matchingSource then
			if ShouldCleanupProjectile(shell, dt) then
				DeactivateProjectile(shell, key, options)
			else
				ProjectileOperations(shell, dt, key, options)
			end
		else
			if options.syncShared and matchingSource then
				ClearSharedProjectile(key)
			end
		end
	end
end

function ShouldCleanupProjectile(projectile, dt)
	if projectile == nil then
		return true
	end
	if projectile.pos == nil or projectile.predictedBulletVelocity == nil then
		return true
	end
	projectile.flightTimer = (projectile.flightTimer or 0) + (dt or 0)
	local maxLifetime = projectile.maxLifetime or GetProjectileMaxLifetime(projectile.type)
	return projectile.flightTimer >= maxLifetime
end

function DeactivateProjectile(projectile, shellIndex, options)
	if projectile == nil then
		return
	end
	projectile.active = false
	if projectile.voxBody ~= nil and projectile.voxBody ~= 0 then
		Delete(projectile.voxBody)
		projectile.voxBody = nil
	end
	if options ~= nil and options.syncShared then
		ClearSharedProjectile(shellIndex)
	end
end

function IsProjectileSource(projectile, options)
	local projectileSource = projectile.source or "server"
	local optionSource = options.source or "server"
	return projectileSource == optionSource
end

function HasActiveProjectiles(options)
	for i, shell in ipairs(airstrikeprojectileHandler.shells) do
		if shell.active and (options == nil or IsProjectileSource(shell, options)) then
			return true
		end
	end
	return false
end

function CountActiveProjectilesForOwner(ownerId)
	local count = 0
	if airstrikeprojectileHandler == nil or airstrikeprojectileHandler.shells == nil then
		return count
	end
	for i, shell in ipairs(airstrikeprojectileHandler.shells) do
		if shell.active and shell.ownerId == ownerId then
			count = count + 1
		end
	end
	return count
end

function ProjectileOperations(projectile, dt, shellIndex, options)
	options = options or GetServerProjectileOptions()
	if projectile.type == CLUSTER_FRAGMENT_SHELL then
		projectile.predictedBulletVelocity = VecAdd(projectile.predictedBulletVelocity, VecScale(clustergravity, dt))
	else
		projectile.predictedBulletVelocity = VecAdd(projectile.predictedBulletVelocity, VecScale(gravity, dt))
	end

	local frameVelocity = VecScale(projectile.predictedBulletVelocity, dt)
	local point2 = VecAdd(projectile.pos, frameVelocity)
	local dir = VecNormalize(VecSub(point2, projectile.pos))
	if projectile.voxBody ~= nil and projectile.voxBody ~= 0 then
		QueryRejectBody(projectile.voxBody)
	end
	if projectile.rejectBody ~= nil and projectile.rejectBody ~= 0 then
		QueryRejectBody(projectile.rejectBody)
	end
	if RejectProjectileVisualBodies ~= nil then
		RejectProjectileVisualBodies(shellIndex)
	end
	local segmentLength = VecLength(VecSub(point2, projectile.pos))
	local hit, dist, normal, hitPlayer, hitFactor
	if (projectile.type == 1 or projectile.type == 7) and (options.source == "server" or ShouldLocalProjectileQueryPlayers(projectile)) then
		hit, dist, normal, hitPlayer, hitFactor = QueryPlayerProjectileHit(projectile, dir, segmentLength)
	else
		hit, dist, normal = QueryRaycast(projectile.pos, dir, segmentLength)
	end
	if hit then
		local hitPos = VecAdd(projectile.pos, VecScale(dir, dist))
		ac130LastHit = tostring(options.source or "server").." shell "..tostring(projectile.type)
		if hitPlayer ~= nil and options.source == "local" then
			if options.playLocalImpact then
				PlayImpactEvent({
					type = projectile.type,
					pos = hitPos,
					dir = dir,
					hittype = "ground"
				})
			end
			QueueSpPlayerDamageRequest(projectile.ownerId, hitPlayer, projectile.type, hitFactor, projectile.selfDamage, projectile.friendlyFire)
		elseif hitPlayer ~= nil and ApplyProjectilePlayerDamage(projectile, hitPlayer, hitFactor) then
			if options.emitImpact then
				EmitImpactEvent(projectile.type, hitPos, dir, "ground")
			end
		else
			ProjectileHit(projectile, hitPos, dir, normal, point2, options)
		end
		projectile.active = false
		if options.syncShared then
			ClearSharedProjectile(shellIndex)
		end
		return
	end

	if IsPointInWater(projectile.pos) and projectile.type == 6 then
		projectile.active = false
		ac130LastHit = tostring(options.source or "server").." water shell "..tostring(projectile.type)
		if options.emitImpact then
			EmitImpactEvent(projectile.type, projectile.pos, dir, "water")
		end
		if options.playLocalImpact then
			PlayImpactEvent({
				type = projectile.type,
				pos = projectile.pos,
				dir = dir,
				hittype = "water"
			})
		end
		if options.queueSpHit then
			QueueSpHitRequest(projectile.type, projectile.pos, dir, Vec(0, 1, 0), "water", projectile.ownerId, projectile.selfDamage, projectile.friendlyFire)
		end
		if options.applyDestruction ~= false then
			Shockwave(projectile.pos, projectile.ownerId, projectile.selfDamage, projectile.friendlyFire)
		end
		if options.syncShared then
			ClearSharedProjectile(shellIndex)
		end
		return
	end

	if projectile.type == 5 and projectile.voxBody ~= nil then
		SetBodyTransform(projectile.voxBody, Transform(projectile.pos, QuatLookAt(projectile.pos, point2)))
	end

	projectile.pos = point2
	if options.syncShared then
		UpdateSharedProjectile(shellIndex, projectile, frameVelocity)
	end
end

function ShouldLocalProjectileQueryPlayers(projectile)
	if projectile == nil or projectile.source ~= "local" then
		return false
	end
	local config = GetAirstrikeClientConfig()
	return config.selfDamage == true
end

function SpawnClusterFragments(hitPos, normal, options, ownerProjectile)
	normal = normal or Vec(0, 1, 0)
	if VecLength(normal) <= 0 then
		normal = Vec(0, 1, 0)
	else
		normal = VecNormalize(normal)
	end

	local reference = Vec(0, 1, 0)
	if math.abs(VecDotProduct(normal, reference)) > 0.85 then
		reference = Vec(1, 0, 0)
	end

	local tangentA = VecNormalize(VecCrossProduct(normal, reference))
	local tangentB = VecNormalize(VecCrossProduct(normal, tangentA))

	for i = 1, clusterAmount do
		local dir = VecScale(normal, rnd(clusterNormalPush * 0.55, clusterNormalPush * 1.35))
		dir = VecAdd(dir, VecScale(tangentA, rnd(-clusterTangentSpread, clusterTangentSpread)))
		dir = VecAdd(dir, VecScale(tangentB, rnd(-clusterTangentSpread, clusterTangentSpread)))
		dir[2] = dir[2] + rnd(0, clusterUpwardBias)
		local ownerId = ownerProjectile ~= nil and ownerProjectile.ownerId or nil
		local selfDamage = ownerProjectile ~= nil and ownerProjectile.selfDamage or nil
		local friendlyFire = ownerProjectile ~= nil and ownerProjectile.friendlyFire or nil
		CreateProjectile(CLUSTER_FRAGMENT_SHELL, hitPos, dir, VecScale(dir, rnd(2.0, 3.0)), options, ownerId, selfDamage, friendlyFire)
	end
end

function ProjectileHit(projectile, hitPos, dir, normal, point2, options)
	options = options or GetServerProjectileOptions()
	if options.emitImpact then
		EmitImpactEvent(projectile.type, hitPos, dir, "ground")
	end
	if options.playLocalImpact then
		PlayImpactEvent({
			type = projectile.type,
			pos = hitPos,
			dir = dir,
			hittype = "ground"
		})
	end
	if options.queueSpHit then
		QueueSpHitRequest(projectile.type, hitPos, dir, normal or Vec(0, 1, 0), "ground", projectile.ownerId, projectile.selfDamage, projectile.friendlyFire)
	end
	if projectile.type == 4 and options.source == "local" then
		SpawnClusterFragments(hitPos, normal, options, projectile)
	end
	if options.applyDestruction == false then
		return
	end

	if projectile.type == 1 then
		MakeHole(hitPos, 1, 0.85, 0.7)
	elseif projectile.type == 2 then
		Explosion(hitPos, 1.5, projectile.ownerId)
	elseif projectile.type == 3 then
		Explosion(hitPos, 8, projectile.ownerId)
	elseif projectile.type == CLUSTER_FRAGMENT_SHELL then
		Explosion(hitPos, 1, projectile.ownerId)
	elseif projectile.type == 4 then
		Explosion(hitPos, 2, projectile.ownerId)
		if options.source ~= "local" and options.spawnClusterFragments ~= false then
			SpawnClusterFragments(hitPos, normal, options, projectile)
		end
	elseif projectile.type == 5 then
		if projectile.voxBody ~= nil then
			SetBodyTransform(projectile.voxBody, Transform(projectile.pos, QuatLookAt(projectile.pos, point2)))
		end
		SpawnFire(hitPos)
	elseif projectile.type == 6 then
		Shockwave(hitPos, projectile.ownerId, projectile.selfDamage, projectile.friendlyFire)
	elseif projectile.type == 7 then
		for i=1, 12 do
			local randpos = Vec(rnd(-0.8, 0.8), rnd(-0.8, 0.8), rnd(-0.8, 0.8))
			MakeHole(VecAdd(hitPos, randpos), rnd(0.15, 0.25), rnd(0.15, 0.25), rnd(0.15, 0.25), true)
		end
	elseif projectile.type == SMOKE_SHELL then
		SpawnSmokeCanister(hitPos, dir, normal)
	end
end
