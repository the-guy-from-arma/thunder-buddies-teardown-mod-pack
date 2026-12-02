function GetLocalAirstrikePlayer()
	if GetLocalPlayer ~= nil then
		return GetLocalPlayer()
	end
	return 0
end

function IsLocalPlayerInVehicle()
	local playerId = GetLocalAirstrikePlayer()
	if GetPlayerVehicle ~= nil then
		return GetPlayerVehicle(playerId) ~= 0
	end
	return false
end

function IsAirstrikeSelected()
	local playerId = GetLocalAirstrikePlayer()
	if GetPlayerTool ~= nil then
		return GetPlayerTool(playerId) == TOOL_ID and not IsLocalPlayerInVehicle()
	end
	return GetString("game.player.tool") == TOOL_ID and not IsLocalPlayerInVehicle()
end

function AdvanceSelectedShell()
	selectedshell = GetNextAllowedShell(selectedshell, 1)
end

function RewindSelectedShell()
	selectedshell = GetNextAllowedShell(selectedshell, -1)
end

function GetNextAllowedShell(shellType, offset)
	shellType = tonumber(shellType) or 1
	offset = tonumber(offset) or 1
	for i=1, SHELL_COUNT do
		local candidate = ((shellType - 1 + (offset * i)) % SHELL_COUNT) + 1
		if IsAirstrikeShellAllowed(candidate) then
			return candidate
		end
	end
	return shellType
end

function EnsureSelectedShellAllowed()
	if selectedshell == nil then
		selectedshell = 1
	end
	if not IsAirstrikeShellAllowed(selectedshell) then
		selectedshell = GetNextAllowedShell(selectedshell, 1)
	end
end

function IsValidShellType(shellType)
	shellType = tonumber(shellType)
	if shellType == nil then
		return false
	end
	return shellType >= 1 and shellType <= SHELL_COUNT
end

function GetShotCooldown(shellType)
	if IsAirstrikeNoCooldown() then
		if shellType == 2 or shellType == 3 then
			return shotDelay * shellType
		end
		return shotDelay
	end

	local multiplier = GetAirstrikeCooldownMultiplier()
	if multiplier <= 0 then
		return 0
	end
	local cooldown = shotDelay
	if shellType == SMOKE_SHELL then
		cooldown = SMOKE_SHELL_COOLDOWN
	elseif shellType == 5 or shellType == 6 or shellType == 7 or shellType == 1 then
		cooldown = shotDelay
	elseif shellType == 4 then
		cooldown = shotDelay * 3
	else
		cooldown = shotDelay * (shellType^(shellType*1.2))
	end
	return cooldown * multiplier
end

function IsSinglePlayerAirstrike()
	if GetPlayerCount ~= nil then
		return GetPlayerCount() <= 1
	end
	if Players ~= nil then
		local count = 0
		for playerId in Players() do
			count = count + 1
			if count > 1 then
				return false
			end
		end
	end
	if GetAllPlayers ~= nil then
		local players = GetAllPlayers()
		return #players <= 1
	end
	return true
end

function IsSpRuntime()
	return IsSinglePlayerAirstrike()
end

function IsMpRuntime()
	return not IsSpRuntime()
end
