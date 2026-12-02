function DrawAc130InputGlyph(value)
	if string.sub(value, 1, 4) ~= "RAW:" then
		UiText(value)
		return
	end

	local paths = {}
	while true do
		local idx = string.find(value, "RAW:", 5)
		local path = value
		if idx ~= nil then
			path = string.sub(value, 1, idx - 1)
			value = string.sub(value, idx)
		end
		paths[#paths+1] = TrimAc130InputText(path)
		if idx == nil then
			break
		end
	end

	UiPush()
		UiTranslate(0, -16)
		for k=#paths, 1, -1 do
			UiImageBox(paths[k], 20, 20, 0, 0)
			UiTranslate(-28, 0)
		end
	UiPop()
end

function DrawAc130Controls()
	if showControlsTimer <= 0 then
		return
	end
	local shoot = GetAc130ControlInfo(AC130_KEY_BINDS.shoot)
	local planeView = GetAc130ControlInfo(AC130_KEY_BINDS.togglePlaneView)
	local nextShell = GetAc130ControlInfo(AC130_KEY_BINDS.nextShell)
	local previousShell = GetAc130ControlInfo(AC130_KEY_BINDS.previousShell)
	local zoom = "SCROLL"
	if not IsAc130CurrentInputMouse() then
		zoom = GetAc130ControlInfo(AC130_KEY_BINDS.zoomInController).." "..GetAc130ControlInfo(AC130_KEY_BINDS.zoomOutController)
	end

	local info = {}
	info[#info+1] = {shoot, "Shoot"}
	info[#info+1] = {planeView, "Plane View"}
	info[#info+1] = {previousShell.." / "..nextShell, "Shell"}
	if flycamenabled then
		info[#info+1] = {zoom, "Zoom"}
	end

	UiPush()
		UiAlign("top left")
		UiFont("bold.ttf", 22)
		UiScale(UiScaleUpFactor or 1.0)

		local kw = 0
		local vw = 0
		for i=1, #info do
			local w0 = 50
			if string.sub(info[i][1], 1, 4) ~= "RAW:" then
				w0 = UiGetTextSize(info[i][1])
			end
			local w1 = UiGetTextSize(info[i][2])
			kw = math.max(kw, w0)
			vw = math.max(vw, w1)
		end

		local w = kw + vw + 50
		local h = #info * 22 + 30
		UiTranslate(UiWidth() / (UiScaleUpFactor or 1.0) - w - 20, UiHeight() / (UiScaleUpFactor or 1.0) - h - 20)
		UiColor(0, 0, 0, 0.5)
		UiImageBox("common/box-solid-6.png", w, h, 6, 6)
		UiTranslate(kw + 20, 32)
		UiColor(1, 1, 1)

		for i=1, #info do
			local key = info[i][1]
			local func = info[i][2]
			UiAlign("right")
			DrawAc130InputGlyph(key)
			UiTranslate(10, 0)
			UiAlign("left")
			UiText(func)
			UiTranslate(-10, 22)
		end
	UiPop()
end

function GetAc130ShellIndexOffset(offset)
	return GetNextAllowedShell(selectedshell, offset)
end

function GetAc130CurrentShellStatus()
	if (selectedshell ~= 3 and selectedshell ~= SMOKE_SHELL) or shoottimers[selectedshell] == 0 then
		return "Ready"
	end
	return tostring(math.ceil(shoottimers[selectedshell]))
end

function DrawAc130ShellSelection()
	local previousShell = GetAc130ShellIndexOffset(-1)
	local nextShell = GetAc130ShellIndexOffset(1)
	local currentName = SHELL_NAMES[selectedshell] or tostring(selectedshell)

	UiPush()
		UiTranslate(UiCenter(), UiHeight() - 58)
		UiAlign("center middle")
		UiFont("regular.ttf", 18)

		UiColor(1, 1, 1, shellSelectionAlpha)
		UiTranslate(-80, -5)
		UiText(SHELL_NAMES[previousShell] or tostring(previousShell))

		UiFont("bold.ttf", 24)
		UiColor(1, 1, 1)
		UiTranslate(80, -3)
		UiText(currentName)
		if selectedshell == 3 or selectedshell == SMOKE_SHELL then
			UiFont("regular.ttf", 18)
			UiTranslate(0, -21)
			UiText(GetAc130CurrentShellStatus())
			UiTranslate(0, 21)
		end
		UiColor(1, 1, 1, shellSelectionAlpha)
		UiFont("regular.ttf", 18)
		UiTranslate(80, 3)
		UiText(SHELL_NAMES[nextShell] or tostring(nextShell))
	UiPop()
end

function DrawAc130Crosshair()
	if not flycamenabled then
		return
	end

	UiPush()
		UiTranslate(UiCenter(), UiMiddle())
		UiColor(1, 1, 1, 0.5)
		UiAlign("center middle")
		local crosshairid = selectedshell > 3 and 2 or selectedshell
		UiImage("MOD/img/AC130crosshair"..crosshairid..".png")
	UiPop()

	DrawAc130TargetDistance()
	DrawAc130OwnPlayerMarker()
end

function DrawAc130TargetDistance()
	if not flycamenabled or ac130AimDistance == nil or ac130AimDistance <= 0 then
		return
	end

	UiPush()
		UiTranslate(UiCenter() + 50, UiMiddle() + 50)
		UiAlign("center middle")
		UiFont("regular.ttf", 18)
		UiColor(1, 1, 1, 0.72)
		UiText(tostring(math.floor(ac130AimDistance + 0.5)).."m")
	UiPop()
end

function DrawAc130OwnPlayerMarker()
	if not flycamenabled or UiWorldToPixel == nil or GetPlayerTransform == nil then
		return
	end
	local playerId = GetLocalAirstrikePlayer()
	local ok, transform = pcall(GetPlayerTransform, playerId)
	if not ok or transform == nil or transform.pos == nil then
		return
	end

	local markerPos = VecAdd(transform.pos, AC130_OWN_PLAYER_MARKER_OFFSET)
	local x, y, dist = UiWorldToPixel(markerPos)
	if x == nil or y == nil or dist == nil then
		return
	end
	if dist < 0 or dist > AC130_OWN_PLAYER_MARKER_MAX_DISTANCE then
		return
	end

	local size = AC130_OWN_PLAYER_MARKER_SIZE

	UiPush()
		UiTranslate(x, y)
		UiAlign("center middle")
		UiColor(1, 1, 1, 0.95)
		UiRect(size, 2)
		UiTranslate(0, 2)
		UiRect(size * 0.65, 2)
		UiTranslate(0, 2)
		UiRect(size * 0.3, 2)
	UiPop()
end
