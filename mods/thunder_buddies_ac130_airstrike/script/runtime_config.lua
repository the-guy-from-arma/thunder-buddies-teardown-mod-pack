server = server or {}

AC130_CLIENT_CONFIG_INITIALIZED_KEY = "savegame.mod.ac130.clientConfigInitialized"
AC130_CLIENT_SELF_DAMAGE_KEY = "savegame.mod.ac130.selfDamage"
AC130_CLIENT_FRIENDLY_FIRE_KEY = "savegame.mod.ac130.friendlyFire"
AC130_CLIENT_LOW_BUDGET_KEY = "savegame.mod.ac130.lowBudgetMode"
AC130_CLIENT_SHELL_KEY_PREFIX = "savegame.mod.ac130.shell."
AC130_CLIENT_SHELL_COUNT_KEY = "savegame.mod.ac130.shellCount"

function GetDefaultAirstrikeAllowedShells()
	local allowed = {}
	for i=1, SHELL_COUNT do
		allowed[i] = true
	end
	return allowed
end

function InitPersistentAirstrikeClientConfig()
	if GetBool(AC130_CLIENT_CONFIG_INITIALIZED_KEY) then
		return
	end
	SetBool(AC130_CLIENT_SELF_DAMAGE_KEY, false)
	SetBool(AC130_CLIENT_FRIENDLY_FIRE_KEY, false)
	SetBool(AC130_CLIENT_LOW_BUDGET_KEY, false)
	for i=1, SHELL_COUNT do
		SetBool(AC130_CLIENT_SHELL_KEY_PREFIX..tostring(i), true)
	end
	SetInt(AC130_CLIENT_SHELL_COUNT_KEY, SHELL_COUNT)
	SetBool(AC130_CLIENT_CONFIG_INITIALIZED_KEY, true)
end

function LoadPersistentAirstrikeAllowedShells()
	local allowed = {}
	local savedShellCount = GetInt(AC130_CLIENT_SHELL_COUNT_KEY)
	if savedShellCount <= 0 then
		savedShellCount = 7
	end
	if savedShellCount < SHELL_COUNT then
		for i=savedShellCount + 1, SHELL_COUNT do
			SetBool(AC130_CLIENT_SHELL_KEY_PREFIX..tostring(i), true)
		end
		SetInt(AC130_CLIENT_SHELL_COUNT_KEY, SHELL_COUNT)
	end
	for i=1, SHELL_COUNT do
		allowed[i] = GetBool(AC130_CLIENT_SHELL_KEY_PREFIX..tostring(i))
	end
	return allowed
end

function GetDefaultAirstrikeClientConfig()
	InitPersistentAirstrikeClientConfig()
	return {
		selfDamage = GetBool(AC130_CLIENT_SELF_DAMAGE_KEY),
		friendlyFire = GetBool(AC130_CLIENT_FRIENDLY_FIRE_KEY),
		noCooldown = GetBool("savegame.mod.nocd"),
		lowBudgetMode = GetBool(AC130_CLIENT_LOW_BUDGET_KEY),
		planeViewKeybind = AC130_KEY_BINDS ~= nil and AC130_KEY_BINDS.togglePlaneView or "grab",
		allowedShells = LoadPersistentAirstrikeAllowedShells()
	}
end

function GetDefaultAirstrikeHostConfig()
	return {
		allowedShells = GetDefaultAirstrikeAllowedShells(),
		cooldownMultiplier = AC130_DEFAULT_COOLDOWN_MULTIPLIER,
		unlimitedAmmo = true,
		damageMultiplier = AC130_DEFAULT_DAMAGE_MULTIPLIER,
		maxProjectilesPerPlayer = AC130_DEFAULT_MAX_PROJECTILES_PER_PLAYER
	}
end

function SanitizeAirstrikeHostConfig(config)
	local defaults = GetDefaultAirstrikeHostConfig()
	config = config or {}

	local sanitized = {}
	sanitized.allowedShells = {}
	local allowedShells = config.allowedShells or defaults.allowedShells
	for i=1, SHELL_COUNT do
		sanitized.allowedShells[i] = allowedShells[i] ~= false
	end

	sanitized.cooldownMultiplier = clamp(tonumber(config.cooldownMultiplier) or defaults.cooldownMultiplier, AC130_MIN_COOLDOWN_MULTIPLIER, AC130_MAX_COOLDOWN_MULTIPLIER)
	sanitized.unlimitedAmmo = config.unlimitedAmmo ~= false
	sanitized.damageMultiplier = clamp(tonumber(config.damageMultiplier) or defaults.damageMultiplier, AC130_MIN_DAMAGE_MULTIPLIER, AC130_MAX_DAMAGE_MULTIPLIER)
	sanitized.maxProjectilesPerPlayer = math.floor(clamp(tonumber(config.maxProjectilesPerPlayer) or defaults.maxProjectilesPerPlayer, AC130_MIN_MAX_PROJECTILES_PER_PLAYER, AC130_MAX_MAX_PROJECTILES_PER_PLAYER))
	return sanitized
end

function InitRuntimeConfig(isServer)
	if ac130LocalRuntimeConfig == nil then
		ac130LocalRuntimeConfig = GetDefaultAirstrikeClientConfig()
	end
	if ac130HostRuntimeConfig == nil then
		ac130HostRuntimeConfig = GetDefaultAirstrikeHostConfig()
	end
	if ac130OptionsOpen == nil then
		ac130OptionsOpen = false
	end

	if shared ~= nil then
		if shared.airstrikeHostConfig == nil or isServer then
			shared.airstrikeHostConfig = SanitizeAirstrikeHostConfig(shared.airstrikeHostConfig or ac130HostRuntimeConfig)
		end
		ac130HostRuntimeConfig = shared.airstrikeHostConfig
	end
end

function GetAirstrikeClientConfig()
	if ac130LocalRuntimeConfig == nil then
		ac130LocalRuntimeConfig = GetDefaultAirstrikeClientConfig()
	end
	return ac130LocalRuntimeConfig
end

function PersistAirstrikeClientConfig()
	local config = GetAirstrikeClientConfig()
	SetBool(AC130_CLIENT_SELF_DAMAGE_KEY, config.selfDamage == true)
	SetBool(AC130_CLIENT_FRIENDLY_FIRE_KEY, config.friendlyFire == true)
	SetBool("savegame.mod.nocd", config.noCooldown == true)
	SetBool(AC130_CLIENT_LOW_BUDGET_KEY, config.lowBudgetMode == true)
	if config.allowedShells ~= nil then
		for i=1, SHELL_COUNT do
			SetBool(AC130_CLIENT_SHELL_KEY_PREFIX..tostring(i), config.allowedShells[i] ~= false)
		end
	end
	SetBool(AC130_CLIENT_CONFIG_INITIALIZED_KEY, true)
	SetInt(AC130_CLIENT_SHELL_COUNT_KEY, SHELL_COUNT)
end

function GetAirstrikeHostConfig()
	if shared ~= nil and shared.airstrikeHostConfig ~= nil then
		return shared.airstrikeHostConfig
	end
	if ac130HostRuntimeConfig == nil then
		ac130HostRuntimeConfig = GetDefaultAirstrikeHostConfig()
	end
	return ac130HostRuntimeConfig
end

function SetAirstrikeHostConfig(config)
	ac130HostRuntimeConfig = SanitizeAirstrikeHostConfig(config)
	if shared ~= nil then
		shared.airstrikeHostConfig = ac130HostRuntimeConfig
	end
end

function IsAirstrikeHostPlayer(playerId)
	if IsSpRuntime ~= nil and IsSpRuntime() then
		return true
	end
	playerId = tonumber(playerId)
	if IsPlayerHost ~= nil then
		local ok, result = pcall(IsPlayerHost, playerId)
		if ok then
			return result == true
		end
	end
	if GetHostPlayer ~= nil then
		local ok, hostPlayer = pcall(GetHostPlayer)
		if ok then
			return tonumber(hostPlayer) == playerId
		end
	end
	if IsHost ~= nil then
		local ok, result = pcall(IsHost)
		if ok then
			return result == true
		end
	end
	return playerId == 0
end

function IsLocalAirstrikeHost()
	return IsAirstrikeHostPlayer(GetLocalAirstrikePlayer())
end

function IsAirstrikeShellAllowed(shellType)
	local config = IsSpRuntime() and GetAirstrikeClientConfig() or GetAirstrikeHostConfig()
	if config.allowedShells == nil then
		return true
	end
	return config.allowedShells[tonumber(shellType)] ~= false
end

function IsAirstrikeNoCooldown()
	return GetAirstrikeClientConfig().noCooldown == true
end

function GetAirstrikeCooldownMultiplier()
	return GetAirstrikeHostConfig().cooldownMultiplier or 1
end

function GetAirstrikeDamageMultiplier()
	return GetAirstrikeHostConfig().damageMultiplier or 1
end

function IsAirstrikeLowBudgetMode()
	local clientConfig = GetAirstrikeClientConfig()
	return clientConfig.lowBudgetMode == true
end

function server.setAirstrikeHostConfig(playerId, s1, s2, s3, s4, s5, s6, s7, s8, cooldownMultiplier, unlimitedAmmo, damageMultiplier, maxProjectilesPerPlayer)
	if not IsAirstrikeHostPlayer(playerId) then
		return
	end
	local config = s1
	if type(s1) ~= "table" then
		config = {
			allowedShells = {
				[1] = s1,
				[2] = s2,
				[3] = s3,
				[4] = s4,
				[5] = s5,
				[6] = s6,
				[7] = s7,
				[8] = s8
			},
			cooldownMultiplier = cooldownMultiplier,
			unlimitedAmmo = unlimitedAmmo,
			damageMultiplier = damageMultiplier,
			maxProjectilesPerPlayer = maxProjectilesPerPlayer
		}
	end
	SetAirstrikeHostConfig(config)
end
