local PROJECTILE_CLUSTER_FRAGMENT_SHELL = CLUSTER_FRAGMENT_SHELL

function IsDrawableProjectileType(projectileType)
	projectileType = tonumber(projectileType)
	return projectileType ~= nil and projectileType >= 1 and projectileType <= PROJECTILE_CLUSTER_FRAGMENT_SHELL
end

function IsClusterFragmentProjectile(projectileType)
	return tonumber(projectileType) == PROJECTILE_CLUSTER_FRAGMENT_SHELL
end

function IsVoxProjectileType(projectileType)
	projectileType = tonumber(projectileType)
	return projectileType ~= nil and (projectileType >= 1 and projectileType <= 4 or projectileType == SMOKE_SHELL) and not IsAirstrikeLowBudgetMode()
end

function GetProjectileVoxXml(projectileType)
	projectileType = tonumber(projectileType)
	if projectileType == SMOKE_SHELL then
		local scale = PROJECTILE_SHELL_VOX_SCALES[projectileType] or 0.25
		return "<group prop='true' dynamic='false' tags='ac130_projectile_visual'><vox pos='0 0 0' file='"..PROJECTILE_SMOKE_VOX.."' scale='"..tostring(scale).."' tags='ac130_projectile_visual'/></group>"
	end
	if projectileType ~= nil and projectileType >= 1 and projectileType <= 4 then
		local scale = PROJECTILE_SHELL_VOX_SCALES[projectileType] or 0.2
		return "<group prop='true' dynamic='false' tags='ac130_projectile_visual'><vox pos='0 0 0' file='"..PROJECTILE_SHELL_VOX.."' scale='"..tostring(scale).."' tags='ac130_projectile_visual'/></group>"
	end
	return nil
end

function GetProjectileVisualTransform(projectile, point2)
	local dir = VecSub(point2, projectile.pos)
	if VecLength(dir) <= 0 then
		dir = Vec(0, 0, -1)
	else
		dir = VecNormalize(dir)
	end
	local pos = VecAdd(projectile.pos, VecScale(dir, -(PROJECTILE_SHELL_VOX_BACK_OFFSET or 1.0)))
	return Transform(pos, QuatLookAt(pos, VecAdd(pos, dir)))
end

function DeleteProjectileVisualBody(pool, key)
	if pool == nil then
		return
	end
	local body = pool[key]
	if body ~= nil and body ~= 0 then
		Delete(body)
	end
	pool[key] = nil
end

function DeleteUnseenProjectileVisualBodies(pool, seen)
	if pool == nil then
		return
	end
	for key, _ in pairs(pool) do
		if seen == nil or not seen[key] then
			DeleteProjectileVisualBody(pool, key)
		end
	end
end

function RejectProjectileVisualBody(pool, key)
	if pool == nil then
		return
	end
	local body = pool[key]
	if body ~= nil and body ~= 0 then
		QueryRejectBody(body)
		if GetBodyShapes ~= nil and QueryRejectShape ~= nil then
			local shapes = GetBodyShapes(body)
			for i=1, #shapes do
				QueryRejectShape(shapes[i])
			end
		end
	end
end

function RejectProjectileVisualBodies(shellIndex)
	RejectProjectileVisualBody(localProjectileVisualBodies, shellIndex)
	RejectProjectileVisualBody(sharedProjectileVisualBodies, shellIndex)
end

function EnsureProjectileVoxBody(pool, key, projectile, point2)
	if pool == nil or projectile == nil or ac130ProjectileVoxSpawnFailed then
		return false
	end
	if not IsVoxProjectileType(projectile.type) then
		DeleteProjectileVisualBody(pool, key)
		return false
	end

	local xml = GetProjectileVoxXml(projectile.type)
	if xml == nil then
		return false
	end

	local transform = GetProjectileVisualTransform(projectile, point2)
	local body = pool[key]
	if body == nil or body == 0 then
		local ok, spawned = pcall(Spawn, xml, transform)
		if not ok then
			ac130ProjectileVoxSpawnFailed = true
			return false
		end
		if spawned ~= nil and spawned[1] ~= nil then
			body = spawned[1]
			pool[key] = body
			if SetBodyDynamic ~= nil then
				SetBodyDynamic(body, false)
			end
		end
	end

	if body ~= nil and body ~= 0 then
		SetBodyTransform(body, transform)
		return true
	end
	return false
end

function InitProjectileState()
	for i=1, MAX_PROJECTILES do
		airstrikeprojectileHandler.shells[i] = deepcopy(airstrikeprojectileHandler.defaultShell)
	end
	InitSharedProjectileState()
end

function InitSharedProjectileState()
	shared.airstrikeProjectiles = {}
	for i=1, MAX_PROJECTILES do
		shared.airstrikeProjectiles[i] = {
			active = false,
			pos = Vec(0, 0, 0),
			velocity = Vec(0, 0, 0),
			type = 1
		}
	end

	InitSharedSmokeEmitterState()

	shared.airstrikeImpactSeq = 0
	shared.airstrikeImpactEvents = {}
	for i=1, MAX_IMPACT_EVENTS do
		shared.airstrikeImpactEvents[i] = {
			seq = 0,
			type = 1,
			pos = Vec(0, 0, 0),
			dir = Vec(0, 1, 0),
			hittype = "ground"
		}
	end
end

function InitSharedSmokeEmitterState()
	if shared == nil then
		return
	end
	shared.airstrikeSmokeEmitters = {}
	for i=1, MAX_SMOKE_EMITTERS do
		shared.airstrikeSmokeEmitters[i] = {
			active = false,
			pos = Vec(0, 0, 0),
			remaining = 0
		}
	end
end

function UpdateSharedProjectile(shellIndex, projectile, frameVelocity)
	if shared == nil or shared.airstrikeProjectiles == nil or shared.airstrikeProjectiles[shellIndex] == nil then
		return
	end

	local visual = shared.airstrikeProjectiles[shellIndex]
	visual.active = projectile.active and true or false
	visual.pos = projectile.pos
	visual.velocity = frameVelocity or Vec(0, 0, 0)
	visual.type = projectile.type or 1
end

function ClearSharedProjectile(shellIndex)
	if shared ~= nil and shared.airstrikeProjectiles ~= nil and shared.airstrikeProjectiles[shellIndex] ~= nil then
		shared.airstrikeProjectiles[shellIndex].active = false
	end
end

function EmitImpactEvent(shellType, pos, dir, hittype)
	if shared == nil or shared.airstrikeImpactEvents == nil then
		return
	end

	shared.airstrikeImpactSeq = (shared.airstrikeImpactSeq or 0) + 1
	local index = ((shared.airstrikeImpactSeq - 1) % MAX_IMPACT_EVENTS) + 1
	local event = shared.airstrikeImpactEvents[index]
	event.seq = shared.airstrikeImpactSeq
	event.type = shellType
	event.pos = pos
	event.dir = dir
	event.hittype = hittype or "ground"
end

function DrawProjectileSprite(projectile, point2)
	if projectile == nil or shellsprites == nil then
		return
	end

	local width = 0.35
	local length = 1

	if projectile.type == 4 then
		width = 0.5
		length = 0.5
	elseif IsClusterFragmentProjectile(projectile.type) then
		width = 0.25
		length = 0.25
	end

	local spriteIndex = projectile.type
	if projectile.type == 4 or IsClusterFragmentProjectile(projectile.type) then
		spriteIndex = 4
	end

	if shellsprites[spriteIndex] ~= nil then
		local rot = QuatLookAt(projectile.pos, point2)
		local spritepos = TransformToParentPoint(Transform(projectile.pos, rot), Vec(0, 0, -1))
		rot = QuatRotateQuat(rot, QuatEuler(-90, 0, 0))
		DrawSprite(shellsprites[spriteIndex], Transform(spritepos, rot), width, length, 1, 1, 1, 1, true, false)
	end
end

function DrawSharedProjectiles()
	if shared == nil or shared.airstrikeProjectiles == nil or shellsprites == nil then
		return
	end

	if sharedProjectileVisualBodies == nil then
		sharedProjectileVisualBodies = {}
	end
	local seenVoxBodies = {}

	for i, projectile in ipairs(shared.airstrikeProjectiles) do
		if projectile.active and IsDrawableProjectileType(projectile.type) then
			local point2 = VecAdd(projectile.pos, projectile.velocity or Vec(0, 0, 0))
			local dir = VecNormalize(VecSub(point2, projectile.pos))

			DrawProjectileTrail(projectile, dir)

			if IsVoxProjectileType(projectile.type) then
				if EnsureProjectileVoxBody(sharedProjectileVisualBodies, i, projectile, point2) then
					seenVoxBodies[i] = true
				else
					DrawProjectileSprite(projectile, point2)
				end
			else
				DrawProjectileSprite(projectile, point2)
			end
		end
	end
	DeleteUnseenProjectileVisualBodies(sharedProjectileVisualBodies, seenVoxBodies)
end

function DrawSharedProjectilesSafe()
	local ok, err = pcall(DrawSharedProjectiles)
	if not ok then
		SetAc130ClientError("shared draw", err)
	end
end

function DrawProjectileTrail(projectile, dir)
	if IsAirstrikeLowBudgetMode() and math.random(1, 3) ~= 1 then
		return
	end
	if projectile.type == 5 then
		SpawnFireVisualParticles(projectile.pos, dir, 3, 1, "air")
	elseif projectile.type == 6 then
		SpawnWaterParticles(projectile.pos, dir, 3, 1, "air")
	elseif projectile.type == 7 then
		SpawnAcidVisualParticles(projectile.pos, dir, 3, 1, "air")
	elseif projectile.type == SMOKE_SHELL then
		SpawnParticle("smoke", projectile.pos, Vec(0, 0, 0), 0.35, 0.2)
	elseif projectile.type == 4 or IsClusterFragmentProjectile(projectile.type) then
		SpawnParticle("smoke", projectile.pos, Vec(0, 0, 0), 0.5, 0.35)
	elseif projectile.type == 1 then
		SpawnParticle("smoke", projectile.pos, Vec(0, 0, 0), 0.25, 0.15)
	elseif projectile.type == 2 then
		SpawnParticle("smoke", projectile.pos, Vec(0, 0, 0), 0.5, 0.2)
	elseif projectile.type == 3 then
		SpawnParticle("smoke", projectile.pos, Vec(0, 0, 0), 0.75, 0.35)
	end
end

function DrawLocalProjectiles()
	if airstrikeprojectileHandler == nil or airstrikeprojectileHandler.shells == nil or shellsprites == nil then
		return
	end

	if localProjectileVisualBodies == nil then
		localProjectileVisualBodies = {}
	end
	local seenVoxBodies = {}

	for i, projectile in ipairs(airstrikeprojectileHandler.shells) do
		if projectile.active and IsProjectileSource(projectile, GetLocalProjectileOptions()) and IsDrawableProjectileType(projectile.type) then
			local frameVelocity = VecScale(projectile.predictedBulletVelocity or Vec(0, 0, 0), 1 / 60)
			local point2 = VecAdd(projectile.pos, frameVelocity)
			local dir = VecNormalize(VecSub(point2, projectile.pos))

			DrawProjectileTrail(projectile, dir)

			if IsVoxProjectileType(projectile.type) then
				if EnsureProjectileVoxBody(localProjectileVisualBodies, i, projectile, point2) then
					seenVoxBodies[i] = true
				else
					DrawProjectileSprite(projectile, point2)
				end
			else
				DrawProjectileSprite(projectile, point2)
			end
		end
	end
	DeleteUnseenProjectileVisualBodies(localProjectileVisualBodies, seenVoxBodies)
end

function DrawSmokeEmitters()
	if shared == nil or shared.airstrikeSmokeEmitters == nil then
		return
	end

	for i, emitter in ipairs(shared.airstrikeSmokeEmitters) do
		if emitter.active and emitter.remaining > 0 then
			if smokeemitloop ~= nil then
				PlayLoop(smokeemitloop, emitter.pos, SMOKE_EMIT_SOUND_VOLUME)
			end
			SpawnSmokeEmitterParticles(emitter.pos)
		end
	end
end

function DrawSmokeEmittersSafe()
	local ok, err = pcall(DrawSmokeEmitters)
	if not ok then
		SetAc130ClientError("smoke emitters", err)
	end
end

function SpawnSmokeEmitterParticles(pos)
	local lowBudget = IsAirstrikeLowBudgetMode()
	if lowBudget and math.random(1, 2) ~= 1 then
		return
	elseif not lowBudget and math.random(1, 2) ~= 1 then
		return
	end

	local amount = lowBudget and SMOKE_LOW_BUDGET_PARTICLE_AMOUNT or SMOKE_PARTICLE_AMOUNT
	local life = lowBudget and SMOKE_LOW_BUDGET_PARTICLE_LIFE or SMOKE_PARTICLE_LIFE

	ParticleReset()
	ParticleType("smoke")
	ParticleDrag(0.18)
	ParticleTile(0)
	for i=1, amount do
		local shade = rnd(0.14, 0.27)
		local endShade = rnd(0.09, 0.16)
		ParticleColor(shade, shade, shade, endShade, endShade, endShade)
		ParticleAlpha(rnd(0.95, 1.0), 0)
		ParticleRadius(rnd(0.85, 1.35), rnd(3.2, 5.2), "easeout")
		ParticleGravity(rnd(-1.75, -1.35), rnd(-0.25, 0.15), "easeout")

		local offset = Vec(rnd(-0.18, 0.18), rnd(0.0, 0.45), rnd(-0.18, 0.18))
		local vel = Vec(rnd(-0.32, 0.32), rnd(0.15, 0.75), rnd(-0.32, 0.32))
		SpawnParticle(VecAdd(pos, offset), vel, rnd(life * 0.75, life * 1.25))
	end
end

function TickLocalProjectiles(dt)
	local ok, err = pcall(TickProjectilePool, dt, GetLocalProjectileOptions())
	if not ok then
		SetAc130ClientError("local projectile tick", err)
		return
	end
end

function DrawLocalProjectilesSafe()
	local ok, err = pcall(DrawLocalProjectiles)
	if not ok then
		SetAc130ClientError("local projectile draw", err)
	end
end

function ClientProcessImpactEvents()
	if shared == nil or shared.airstrikeImpactEvents == nil then
		return
	end

	local currentSeq = shared.airstrikeImpactSeq or 0
	if currentSeq <= lastImpactEventSeq then
		return
	end

	local firstSeq = math.max(lastImpactEventSeq + 1, currentSeq - MAX_IMPACT_EVENTS + 1)
	for seq=firstSeq, currentSeq do
		local index = ((seq - 1) % MAX_IMPACT_EVENTS) + 1
		local event = shared.airstrikeImpactEvents[index]
		if event ~= nil and event.seq == seq then
			PlayImpactEvent(event)
		end
	end
	lastImpactEventSeq = currentSeq
end

function ClientProcessImpactEventsSafe()
	local ok, err = pcall(ClientProcessImpactEvents)
	if not ok then
		SetAc130ClientError("impact events", err)
	end
end

function PlayImpactEvent(event)
	local shellType = event.type or 1
	local pos = event.pos or Vec(0, 0, 0)
	local dir = event.dir or Vec(0, 1, 0)
	local hittype = event.hittype or "ground"
	local lowBudget = IsAirstrikeLowBudgetMode()

	if shellType == 1 then
		SpawnParticle("smoke", pos, Vec(0, 1.0 + math.random(1, 10) * 0.1, 0), lowBudget and 0.8 or 1.5, lowBudget and 0.8 or 1.5)
		PlaySound(explosionsounds[1], pos, 0.5)
	elseif shellType == 2 then
		PlaySound(explosionsounds[1], pos, 1.0)
	elseif shellType == 3 then
		PlaySound(explosionsounds[1], pos, 2.0)
	elseif shellType == 4 then
		PlaySound(explosionsounds[1], pos, 1.5)
	elseif shellType == 5 then
		SpawnFireVisualParticles(pos, dir, 40, 3, hittype)
		PlaySound(firesound, pos, 0.6)
	elseif shellType == 6 then
		SpawnWaterParticles(pos, dir, 75, 5, hittype)
		PlaySound(splashsound, pos, 0.7)
	elseif shellType == 7 then
		SpawnAcidVisualParticles(pos, dir, 50, 3, hittype)
		PlaySound(firesound, pos, 0.6)
	elseif shellType == SMOKE_SHELL then
		SpawnSmokeEmitterParticles(pos)
	end
end
