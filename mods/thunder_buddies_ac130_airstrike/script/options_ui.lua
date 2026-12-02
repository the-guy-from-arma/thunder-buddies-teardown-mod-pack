function IsAc130PointerInRect(x, y, w, h)
	if UiGetMousePos == nil then
		return false
	end
	local mx, my = UiGetMousePos()
	return mx >= x and mx <= x + w and my >= y and my <= y + h
end

function WasAc130PrimaryClicked()
	return InputPressed("lmb") or InputPressed("usetool")
end

function IsAc130OptionsTogglePressed()
	return InputPressed(AC130_OPTIONS_TOGGLE_KEY)
end

function IsAc130MouseInCurrentRect(w, h)
	return UiIsMouseInRect ~= nil and UiIsMouseInRect(w, h)
end

function DrawAc130SolidButton(label, w, h, r, g, b, enabled)
	enabled = enabled ~= false
	local clicked = false
	UiPush()
		UiAlign("center middle")
		UiColor(r, g, b, enabled and 1 or 0.45)
		UiRect(w, h)
		UiColor(1, 1, 1, enabled and 1 or 0.5)
		UiFont("bold.ttf", 18)
		UiText(label)
		clicked = enabled and IsAc130MouseInCurrentRect(w, h) and WasAc130PrimaryClicked()
	UiPop()
	return clicked
end

function DrawAc130OptionToggle(label, value, enabled, x, y, buttonX)
	enabled = enabled ~= false
	buttonX = buttonX or 205
	UiPush()
		UiTranslate(x, y)
		UiAlign("left middle")
		UiFont("regular.ttf", 18)
		UiColor(1, 1, 1, enabled and 1 or 0.35)
		UiText(label)
	UiPop()

	UiPush()
		UiTranslate(x + buttonX, y)
		local changed = DrawAc130SolidButton(value and "On" or "Off", 76, 26, value and 0.10 or 0.23, value and 0.55 or 0.23, value and 0.85 or 0.23, enabled)
	UiPop()
	return changed
end

function DrawAc130OptionStepper(label, value, step, minValue, maxValue, enabled, x, y, controlX)
	enabled = enabled ~= false
	controlX = controlX or 185
	UiPush()
		UiTranslate(x, y)
		UiAlign("left middle")
		UiFont("regular.ttf", 18)
		UiColor(1, 1, 1, enabled and 1 or 0.35)
		UiText(label)
	UiPop()

	local changed = false
	UiPush()
		UiTranslate(x + controlX, y)
		if DrawAc130SolidButton("-", 28, 26, 0.23, 0.23, 0.23, enabled) then
			value = math.max(minValue, value - step)
			changed = true
		end
		UiTranslate(44, 0)
		UiAlign("center middle")
		UiFont("regular.ttf", 18)
		UiColor(1, 1, 1, enabled and 1 or 0.35)
		UiText(tostring(value))
		UiTranslate(44, 0)
		if DrawAc130SolidButton("+", 28, 26, 0.23, 0.23, 0.23, enabled) then
			value = math.min(maxValue, value + step)
			changed = true
		end
	UiPop()
	return value, changed
end

function ApplyAirstrikeHostConfigChange()
	local config = GetAirstrikeHostConfig()
	if ServerCall ~= nil and not IsSpRuntime() then
		local allowedShells = config.allowedShells or {}
		ServerCall(
			"server.setAirstrikeHostConfig",
			GetLocalAirstrikePlayer(),
			allowedShells[1] ~= false,
			allowedShells[2] ~= false,
			allowedShells[3] ~= false,
			allowedShells[4] ~= false,
			allowedShells[5] ~= false,
			allowedShells[6] ~= false,
			allowedShells[7] ~= false,
			allowedShells[8] ~= false,
			config.cooldownMultiplier,
			config.unlimitedAmmo,
			config.damageMultiplier,
			config.maxProjectilesPerPlayer
		)
	else
		SetAirstrikeHostConfig(config)
	end
end

function DrawAc130ClientOptions(clientConfig, x, y)
	UiPush()
		UiTranslate(x, y)
		UiFont("bold.ttf", 20)
		UiColor(1, 1, 1)
		UiText("Client")
	UiPop()

	local rowY = y + 36
	if DrawAc130OptionToggle("Self damage", clientConfig.selfDamage, true, x, rowY) then
		clientConfig.selfDamage = not clientConfig.selfDamage
		PersistAirstrikeClientConfig()
	end
	rowY = rowY + 32
	if DrawAc130OptionToggle("Friendly fire", clientConfig.friendlyFire, true, x, rowY) then
		clientConfig.friendlyFire = not clientConfig.friendlyFire
		PersistAirstrikeClientConfig()
	end
	rowY = rowY + 32
	if DrawAc130OptionToggle("No cooldown", clientConfig.noCooldown, true, x, rowY) then
		clientConfig.noCooldown = not clientConfig.noCooldown
		PersistAirstrikeClientConfig()
	end
	rowY = rowY + 32
	if DrawAc130OptionToggle("Low budget mode", clientConfig.lowBudgetMode, true, x, rowY) then
		clientConfig.lowBudgetMode = not clientConfig.lowBudgetMode
		PersistAirstrikeClientConfig()
	end
	rowY = rowY + 36

	UiPush()
		UiTranslate(x, rowY)
		UiAlign("left middle")
		UiFont("regular.ttf", 18)
		UiColor(1, 1, 1, 0.75)
		UiText("Plane view key")
		UiTranslate(205, 0)
		UiAlign("center middle")
		UiColor(1, 1, 1)
		UiText(GetAc130ControlInfo(clientConfig.planeViewKeybind or AC130_KEY_BINDS.togglePlaneView))
	UiPop()
end

function DrawAc130ShellOptions(config, x, y, title, onChange)
	if config.allowedShells == nil then
		config.allowedShells = GetDefaultAirstrikeAllowedShells()
	end
	UiPush()
		UiTranslate(x, y)
		UiFont("bold.ttf", 20)
		UiColor(1, 1, 1)
		UiText(title or "Shells")
	UiPop()

	local rowY = y + 36
	for i=1, SHELL_COUNT do
		local label = "Allow "..(SHELL_NAMES[i] or tostring(i))
		if DrawAc130OptionToggle(label, config.allowedShells[i] ~= false, true, x, rowY, 165) then
			config.allowedShells[i] = not config.allowedShells[i]
			if onChange ~= nil then
				onChange()
			end
		end
		rowY = rowY + 32
	end
	return rowY
end

function DrawAc130HostOptions(hostConfig, x, y)
	local rowY = DrawAc130ShellOptions(hostConfig, x, y, "Host", ApplyAirstrikeHostConfigChange)

	local changed = false
	local cooldown = math.floor((hostConfig.cooldownMultiplier or 1) * 10 + 0.5) / 10
	cooldown, changed = DrawAc130OptionStepper("Cooldown mult", cooldown, 0.1, AC130_MIN_COOLDOWN_MULTIPLIER, AC130_MAX_COOLDOWN_MULTIPLIER, true, x, rowY, 121)
	if changed then
		hostConfig.cooldownMultiplier = cooldown
		ApplyAirstrikeHostConfigChange()
	end
	rowY = rowY + 32

	local damage = math.floor((hostConfig.damageMultiplier or 1) * 10 + 0.5) / 10
	damage, changed = DrawAc130OptionStepper("Damage mult", damage, 0.1, AC130_MIN_DAMAGE_MULTIPLIER, AC130_MAX_DAMAGE_MULTIPLIER, true, x, rowY, 121)
	if changed then
		hostConfig.damageMultiplier = damage
		ApplyAirstrikeHostConfigChange()
	end
	rowY = rowY + 32

	local limit = hostConfig.maxProjectilesPerPlayer or 0
	limit, changed = DrawAc130OptionStepper("Projectile limit", limit, 5, AC130_MIN_MAX_PROJECTILES_PER_PLAYER, AC130_MAX_MAX_PROJECTILES_PER_PLAYER, true, x, rowY, 121)
	if changed then
		hostConfig.maxProjectilesPerPlayer = limit
		ApplyAirstrikeHostConfigChange()
	end
end

function DrawAc130OptionsWindow()
	if not ac130OptionsOpen then
		return
	end

	local clientConfig = GetAirstrikeClientConfig()
	local hostConfig = GetAirstrikeHostConfig()
	local showHost = IsMpRuntime() and IsLocalAirstrikeHost()
	local showSpShells = IsSpRuntime()
	local x = 24
	local y = 70
	local w = (showHost or showSpShells) and 580 or 330
	local h = showHost and 520 or (showSpShells and 430 or 340)

	UiMakeInteractive()
	if WasAc130PrimaryClicked() and not IsAc130PointerInRect(x, y, w, h) then
		ac130OptionsOpen = false
		return
	end

	UiPush()
		UiAlign("top left")
		UiTranslate(x, y)
		UiColor(0, 0, 0, 0.78)
		UiRect(w, h)
		UiTranslate(22, 20)
		UiColor(1, 1, 1)
		UiImageBox("MOD/img/studio-mark.png", 30, 30, 0, 0)
		UiTranslate(42, 3)
		UiFont("bold.ttf", 22)
		UiText("AC130 Airstrike")
		UiTranslate(0, 25)
		UiFont("bold.ttf", 12)
		UiColor(1, .70, .32)
		UiText("THUNDER BUDDIES STUDIOS")
	UiPop()

	DrawAc130ClientOptions(clientConfig, x + 22, y + 78)
	if showHost then
		DrawAc130HostOptions(hostConfig, x + 315, y + 78)
	elseif showSpShells then
		DrawAc130ShellOptions(clientConfig, x + 315, y + 78, "Shells", PersistAirstrikeClientConfig)
	end

	UiPush()
		UiTranslate(x + w - 100, y + h - 32)
		if DrawAc130SolidButton("Close", 118, 34, 0.62, 0.12, 0.10, true) then
			ac130OptionsOpen = false
		end
	UiPop()
end

function DrawAc130OptionsWindowSafe()
	local ok, err = pcall(DrawAc130OptionsWindow)
	if not ok then
		SetAc130ClientError("options window", err)
	end
end
