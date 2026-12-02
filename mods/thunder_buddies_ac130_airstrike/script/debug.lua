function IsAc130DebugEnabled()
	return AC130_DEBUG_ENABLED == true
end

function Ac130DebugPrint(message)
	if IsAc130DebugEnabled() and DebugPrint ~= nil then
		DebugPrint(message)
	end
end

function Ac130DebugWatch(label, value)
	if IsAc130DebugEnabled() and DebugWatch ~= nil then
		DebugWatch(label, value)
	end
end

function SetAc130ClientError(context, err)
	ac130LastClientError = tostring(context)..": "..tostring(err)
	SetString(HIT_REGISTRY_PREFIX.."clientError", ac130LastClientError)
	Ac130DebugPrint("AC130 client error - "..ac130LastClientError)
end

function SetAc130ServerError(context, err)
	ac130LastServerError = tostring(context)..": "..tostring(err)
	SetString(HIT_REGISTRY_PREFIX.."serverError", ac130LastServerError)
	Ac130DebugPrint("AC130 server error - "..ac130LastServerError)
end

function CountProjectilesForSource(source)
	local count = 0
	if airstrikeprojectileHandler == nil or airstrikeprojectileHandler.shells == nil then
		return count
	end
	for i, shell in ipairs(airstrikeprojectileHandler.shells) do
		if shell.active and (shell.source or "server") == source then
			count = count + 1
		end
	end
	return count
end

function FormatAc130Vec(v)
	if v == nil then
		return "nil"
	end
	return string.format("%.1f,%.1f,%.1f", tonumber(v[1]) or 0, tonumber(v[2]) or 0, tonumber(v[3]) or 0)
end

function DrawAc130DebugWatch()
	if not IsAc130DebugEnabled() then
		return
	end
	Ac130DebugWatch("AC130 mode", IsSpRuntime() and "SP" or "MP")
	Ac130DebugWatch("AC130 selected shell", tostring(selectedshell))
	Ac130DebugWatch("AC130 firing", tostring(firing))
	Ac130DebugWatch("AC130 local projectiles", tostring(CountProjectilesForSource("local")))
	Ac130DebugWatch("AC130 server projectiles", tostring(CountProjectilesForSource("server")))
	Ac130DebugWatch("AC130 queued SP hits", tostring(CountTableEntries(pendingSpHitRequests)))
	Ac130DebugWatch("AC130 last shot", tostring(ac130LastShot or "none"))
	Ac130DebugWatch("AC130 last hit", tostring(ac130LastHit or "none"))
	Ac130DebugWatch("AC130 client error", tostring(ac130LastClientError or ""))
	Ac130DebugWatch("AC130 server error", tostring(ac130LastServerError or ""))
	Ac130DebugWatch("AC130 tool shape count", tostring(ac130ToolShapeCount or "none"))
	Ac130DebugWatch("AC130 tool shapes", tostring(radioshape or "nil")..", "..tostring(antennashape or "nil")..", "..tostring(blinkshape or "nil"))
	Ac130DebugWatch("AC130 plane visuals", tostring(ac130PlaneVisualCount or 0))
	Ac130DebugWatch("AC130 plane visual error", tostring(ac130LastPlaneVisualError or ""))
end

function DrawAc130DebugWatchSafe()
	local ok, err = pcall(DrawAc130DebugWatch)
	if not ok then
		SetAc130ClientError("debug watch", err)
	end
end
