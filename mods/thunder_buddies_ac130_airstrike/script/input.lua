AC130_KEY_BINDS = {
	shoot = "usetool",
	togglePlaneView = "grab",
	nextShell = "interact",
	previousShell = "q",
	runtimeOptions = "o",
	cameraX = "camerax",
	cameraY = "cameray",
	zoomCamera = "mousewheel",
	zoomInController = "scroll_up",
	zoomOutController = "scroll_down",
	pause = "pause",
	map = "map"
}

function InitAc130Input()
	local showLargeUI = GetBool("game.largeui")
	UiScaleUpFactor = showLargeUI and 1.3 or 1.0
end

function TrimAc130InputText(s)
	return (s:gsub("^%s*(.-)%s*$", "%1"))
end

function GetAc130ControlInfo(control)
	local icon = string.upper(GetString("game.input."..control..".icon"))
	if icon ~= "" then
		return icon
	end
	local text = string.upper(GetString("game.input."..control))
	if text ~= "" then
		return text
	end
	return string.upper(control or "")
end

function IsAc130CurrentInputMouse()
	return GetString("game.input.curdevice") == "mouse"
end

function ShouldReadAc130ToolInput()
	return IsAirstrikeSelected ~= nil and IsAirstrikeSelected()
end

function InputDownAc130(action, playerId)
	if not ShouldReadAc130ToolInput() then
		return false
	end
	return InputDown(AC130_KEY_BINDS[action], playerId)
end

function InputPressedAc130(action, playerId)
	if not ShouldReadAc130ToolInput() then
		return false
	end
	local control = AC130_KEY_BINDS[action]
	local ok, value = pcall(InputPressed, control, playerId)
	if ok then
		return value
	end
	return InputPressed(control)
end

function InputValueAc130(action, playerId)
	if not ShouldReadAc130ToolInput() then
		return 0
	end
	local control = AC130_KEY_BINDS[action]
	local ok, value = pcall(InputValue, control, playerId)
	if ok then
		return value
	end
	return InputValue(control)
end

function GetAc130ZoomInput(playerId)
	local zoom = InputValueAc130("zoomCamera", playerId)
	if InputPressedAc130("zoomInController", playerId) then
		zoom = zoom + 1
	end
	if InputPressedAc130("zoomOutController", playerId) then
		zoom = zoom - 1
	end
	return zoom
end
