#version 2

#include "script/constants.lua"
#include "script/utils.lua"
#include "script/debug.lua"
#include "script/runtime_config.lua"
#include "script/effects.lua"
#include "script/runtime.lua"
#include "script/state.lua"
#include "script/assets.lua"
#include "script/input.lua"

serverShootTimers = serverShootTimers or {}

server = server or {}
client = client or {}

airstrikeprojectileHandler = {
	shellNum = 1,
	shells = {},
	defaultShell = {
		active = false,
		aliveTimer = 0
	}
}

#include "script/projectile_visuals.lua"
#include "script/projectile_logic.lua"
#include "script/plane.lua"
#include "script/plane_visuals.lua"
#include "script/server.lua"
#include "script/client_actions.lua"
#include "script/tool_visuals.lua"
#include "script/camera.lua"
#include "script/hud.lua"
#include "script/options_ui.lua"
#include "script/client.lua"

function server.init()
	InitRuntimeConfig(true)
	InitServerTool()
	InitProjectileState()
	InitSharedPlaneVisualState()
	InitGameplayConfig()
	smokeEmitters = {}
end

function server.tick(dt)
	SyncAirstrikePlayers()
	ServerTickProjectilesSafe(dt)
	ServerTickCooldowns(dt)
end

function client.init()
	InitRuntimeConfig(false)
	InitGameplayConfig()
	InitLocalState()
	InitAc130Input()
	InitAssets()
end

function client.tick(dt)
	ClientTickSafe(dt)
	ClientWorldTickSafe(dt)
end

function client.postUpdate(dt)
	ClientPostUpdateSafe(dt)
end

function client.draw()
	DrawAc130DebugWatchSafe()
	ClientDrawUiSafe()
end
