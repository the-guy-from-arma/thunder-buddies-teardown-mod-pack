function SpawnFireParticles(pos, dir, amount, life, hittype)
	ParticleReset()
	ParticleType("plain")
	ParticleColor(1, 0.6, 0.4, 1, 0.3, 0.2)
	ParticleAlpha(1, 0)
	ParticleRadius(rnd(0.25, 0.35), rnd(0.35, 0.45))
	ParticleGravity(0, rnd(0, 3), "easeout")
	ParticleDrag(0.4)
	ParticleEmissive(rnd(2, 5), 0, "easeout")
	ParticleTile(5)
	for i=1, amount do
		if hittype == "ground" then
			dir = Vec(rnd(-1, 1), rnd(-1, 1), rnd(-1, 1))
			life = math.min(rnd(life - 1, life + 1), 5)

			ParticleCollide(0, 1)
			ParticleSticky(0.4)
			if i % 10 == 0 then
				local randpos = Vec(rnd(-0.5, 0.5), rnd(-0.5, 0.5), rnd(-0.5, 0.5))
				SpawnFire(VecAdd(pos, randpos))
			end
		elseif hittype == "air" then
			dir = VecAdd(dir, Vec(rnd(-0.3, 0.3), rnd(-0.3, 0.3), rnd(-0.3, 0.3)))
		end
		SpawnParticle(pos, VecScale(dir, 10), life)
	end
end

function SpawnFireVisualParticles(pos, dir, amount, life, hittype)
	if IsAirstrikeLowBudgetMode ~= nil and IsAirstrikeLowBudgetMode() then
		amount = math.max(1, math.floor(amount * 0.35))
		life = life * 0.65
	end
	ParticleReset()
	ParticleType("plain")
	ParticleColor(1, 0.6, 0.4, 1, 0.3, 0.2)
	ParticleAlpha(1, 0)
	ParticleRadius(rnd(0.25, 0.35), rnd(0.35, 0.45))
	ParticleGravity(0, rnd(0, 3), "easeout")
	ParticleDrag(0.4)
	ParticleEmissive(rnd(2, 5), 0, "easeout")
	ParticleTile(5)
	for i=1, amount do
		if hittype == "ground" then
			dir = Vec(rnd(-1, 1), rnd(-1, 1), rnd(-1, 1))
			life = math.min(rnd(life - 1, life + 1), 5)
			ParticleCollide(0, 1)
			ParticleSticky(0.4)
		elseif hittype == "air" then
			dir = VecAdd(dir, Vec(rnd(-0.3, 0.3), rnd(-0.3, 0.3), rnd(-0.3, 0.3)))
		end
		SpawnParticle(pos, VecScale(dir, 10), life)
	end
end

function SpawnAcidParticles(pos, dir, amount, life, hittype)
	ParticleReset()
	ParticleType("plain")
	ParticleColor(0.3, 1, 0.2, 0.5, 1, 0.4)
	ParticleAlpha(1, 0.5)
	ParticleRadius(rnd(0.15, 0.2), 0)
	ParticleGravity(-5, -rnd(10, 12.5), "easein")
	ParticleDrag(0.5)
	ParticleEmissive(rnd(1, 3), 0, "easeout")
	ParticleTile(1)
	for i=1, amount do
		if hittype == "ground" then
			dir = Vec(rnd(-1, 1), rnd(-1, 1), rnd(-1, 1))
			life = math.min(rnd(life - 1, life + 1), 5)

			ParticleCollide(0, 1)
			ParticleSticky(0.3)
			local randpos = Vec(rnd(-0.8, 0.8), rnd(-0.8, 0.8), rnd(-0.8, 0.8))
			MakeHole(VecAdd(pos, randpos), rnd(0.15, 0.25), rnd(0.15, 0.25), rnd(0.15, 0.25), true)
		elseif hittype == "air" then
			dir = VecAdd(dir, Vec(rnd(-0.2, 0.2), rnd(-0.2, 0.2), rnd(-0.2, 0.2)))
		end
		SpawnParticle(pos, VecScale(dir, 10), life)
	end
end

function SpawnAcidVisualParticles(pos, dir, amount, life, hittype)
	if IsAirstrikeLowBudgetMode ~= nil and IsAirstrikeLowBudgetMode() then
		amount = math.max(1, math.floor(amount * 0.35))
		life = life * 0.65
	end
	ParticleReset()
	ParticleType("plain")
	ParticleColor(0.3, 1, 0.2, 0.5, 1, 0.4)
	ParticleAlpha(1, 0.5)
	ParticleRadius(rnd(0.15, 0.2), 0)
	ParticleGravity(-5, -rnd(10, 12.5), "easein")
	ParticleDrag(0.5)
	ParticleEmissive(rnd(1, 3), 0, "easeout")
	ParticleTile(1)
	for i=1, amount do
		if hittype == "ground" then
			dir = Vec(rnd(-1, 1), rnd(-1, 1), rnd(-1, 1))
			life = math.min(rnd(life - 1, life + 1), 5)
			ParticleCollide(0, 1)
			ParticleSticky(0.3)
		elseif hittype == "air" then
			dir = VecAdd(dir, Vec(rnd(-0.2, 0.2), rnd(-0.2, 0.2), rnd(-0.2, 0.2)))
		end
		SpawnParticle(pos, VecScale(dir, 10), life)
	end
end

function SpawnWaterParticles(pos, dir, amount, life, hittype)
	if IsAirstrikeLowBudgetMode ~= nil and IsAirstrikeLowBudgetMode() then
		amount = math.max(1, math.floor(amount * 0.35))
		life = life * 0.65
	end
	ParticleReset()
	ParticleType("smoke")
	ParticleAlpha(1)
	ParticleDrag(0.2)
	ParticleGravity(-5, -rnd(10, 12.5), "easein")
	ParticleFlags(256)
	ParticleRadius(rnd(0.5, 0.75), 0, "easeout")
	ParticleEmissive(rnd(0.1, 0.3), 0, "easeout")
	ParticleTile(2)
	for i=1, amount do
		if i % 3 == 0 then
			ParticleColor(0.7, 0.75, 1)
		else
			ParticleColor(0.5, 0.6, 1)
		end
		if hittype == "ground" then
			dir = Vec(rnd(-1, 1), rnd(-1, 0), rnd(-1, 1))
			life = math.min(rnd(life - 1, life + 1), 7)
			ParticleCollide(0, 0.5)
			ParticleSticky(0.1)
		elseif hittype == "water" then
			dir = Vec(rnd(-1, 1), 0, rnd(-1, 1))
			ParticleGravity(rnd(3, 6), -rnd(5, 7), "easeout")
		end
		SpawnParticle(pos, VecScale(dir, 15), life)
	end
end

function Shockwave(pos, ownerId, selfDamage, friendlyFire)
	local mi = VecAdd(pos, Vec(-shockwave.maxDist / 2, -1, -shockwave.maxDist / 2))
	local ma = VecAdd(pos, Vec(shockwave.maxDist / 2, 2, shockwave.maxDist / 2))

	QueryRequire("physical dynamic")
	if body ~= nil and body ~= 0 then
		QueryRejectBody(body)
	end
	local bodies = QueryAabbBodies(mi, ma)
	for i=1, #bodies do
		local b = bodies[i]
		local bmi, bma = GetBodyBounds(b)
		local bc = VecLerp(bmi, bma, 0.5)
		local dir = VecSub(bc, pos)
		local dist = VecLength(dir)
		if dist > 0.01 then
			dir = VecScale(dir, 1.0 / dist)
			local mass = GetBodyMass(b)
			dir[2] = 0.5
			dir = VecNormalize(dir)
			local massScale = 1 - math.min(mass / shockwave.maxMass, 1.0)
			local distScale = 1 - math.min(dist / shockwave.maxDist, 1.0)
			local add = VecScale(dir, shockwave.strength * massScale * distScale)

			local vel = GetBodyVelocity(b)
			vel = VecAdd(vel, add)
			SetBodyVelocity(b, vel)
		end
	end

	ApplyShockwavePlayerPush(pos, ownerId, selfDamage, friendlyFire)
end

function ApplyShockwavePlayerPush(pos, ownerId, selfDamage, friendlyFire)
	if SetPlayerVelocity == nil or GetPlayerVelocity == nil or GetPlayerTransform == nil then
		return
	end

	local players = {}
	if GetAllPlayers ~= nil then
		players = GetAllPlayers()
	elseif Players ~= nil then
		for playerId in Players() do
			players[#players + 1] = playerId
		end
	end

	for i=1, #players do
		local playerId = players[i]
		if IsPlayerValid == nil or IsPlayerValid(playerId) then
			local okTransform, transform = pcall(GetPlayerTransform, playerId)
			if okTransform and transform ~= nil and transform.pos ~= nil then
				local dir = Vec(transform.pos[1] - pos[1], 0, transform.pos[3] - pos[3])
				local horizontalDist = VecLength(dir)
				if horizontalDist > 0.15 and horizontalDist < shockwave.maxDist then
					local projectile = { ownerId = ownerId, selfDamage = selfDamage, friendlyFire = friendlyFire, type = 6 }
					currentAirstrikeDamageProjectile = projectile
					local canPushPlayer = CanAirstrikeDamagePlayer(ownerId, playerId, 6)
					currentAirstrikeDamageProjectile = nil
					if canPushPlayer and CanApplyShockwavePlayerPush(playerId) then
						dir = VecNormalize(dir)
						dir[2] = AC130_WATER_PLAYER_UP_BIAS or 0.18
						dir = VecNormalize(dir)
						local distScale = 1 - math.min(horizontalDist / shockwave.maxDist, 1.0)
						local pushStrength = AC130_WATER_PLAYER_PUSH or 2.5
						local add = VecScale(dir, pushStrength * distScale)
						local okVelocity, velocity = pcall(GetPlayerVelocity, playerId)
						if okVelocity and velocity ~= nil then
							pcall(SetPlayerVelocity, VecAdd(velocity, add), playerId)
						end
					end
				end
			end
		end
	end
end

function CanApplyShockwavePlayerPush(playerId)
	if waterShockwavePlayerPushTimes == nil then
		waterShockwavePlayerPushTimes = {}
	end

	local now = 0
	if GetTime ~= nil then
		now = GetTime()
	end
	local lastTime = waterShockwavePlayerPushTimes[playerId]
	local interval = AC130_WATER_PLAYER_PUSH_INTERVAL or 0.12
	if lastTime ~= nil and now - lastTime < interval then
		return false
	end

	waterShockwavePlayerPushTimes[playerId] = now
	return true
end
