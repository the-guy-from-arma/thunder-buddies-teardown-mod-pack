function InitGameplayConfig()
	gravity = Vec(0, 0, 0)
	clustergravity = Vec(0, -35, 0)
	clusterAmount = 20
	clusterNormalPush = 1.8
	clusterTangentSpread = 4.8
	clusterUpwardBias = 1.0
	shotDelay = 0.05

	flyFogStart, flyFogEnd, flyFogAmount, flyFogExp = FLY_FOG_START_MAX_ZOOM, FLY_FOG_END_MAX_ZOOM, FLY_FOG_AMOUNT_MAX_ZOOM, FLY_FOG_EXP

	shockwave = {
		strength = 3,
		maxDist = 4,
		maxMass = 2000
	}
end

function InitLocalState()
	fogStart, fogEnd, fogAmount, fogExp = GetEnvironmentProperty("fogParams")

	fogChange = false
	lastFlyFogStart = nil
	lastFlyFogEnd = nil
	lastFlyFogAmount = nil
	lastFlyFogExp = nil
	flycamenabled = false
	airstrikeenabled = false
	ac130InputLockActive = false
	ac130MapLockActive = false
	firing = false
	leftHandPressAmount = 0
	radioactivated = false
	planeVisualBody = nil
	mpPlaneVisualBodies = {}
	mpPlaneVisualStates = {}
	localProjectileVisualBodies = {}
	sharedProjectileVisualBodies = {}
	ac130ProjectileVoxSpawnFailed = false
	pendingPlaneVisualRequest = nil
	planeVisualActive = false
	planeVisualSyncTimer = PLANE_VISUAL_SYNC_INTERVAL
	planeVisualLastPos = nil
	planeVisualLastFwd = nil
	ac130PlaneVisualCount = 0
	ac130LastPlaneVisualError = ""

	zoomlevel = 6
	maxzoom = 12
	minzoom = 0.5

	lightTimer = 0
	equipTimer = 0
	showControlsTimer = 0
	shellSelectionAlpha = 0
	ac130AimHit = false
	ac130AimDistance = 0
	ac130OptionsOpen = false

	selectedshell = 1
	shoottimers = {}
	for i=1, SHELL_COUNT do
		shoottimers[i] = 0
	end
	InitLocalProjectileState()
	pendingFireRequests = {}
	nextFireRequestId = 1
	pendingSpHitRequests = {}
	nextSpHitRequestId = 1
	pendingSpPlayerDamageRequests = {}
	nextSpPlayerDamageRequestId = 1
	pendingFogRequest = nil

	InitGameplayPlane()

	lastImpactEventSeq = shared ~= nil and (shared.airstrikeImpactSeq or 0) or 0
	ac130LastClientError = ""
	ac130LastServerError = ""
	ac130LastShot = "none"
	ac130LastHit = "none"
end

function InitLocalProjectileState()
	airstrikeprojectileHandler.shellNum = 1
	airstrikeprojectileHandler.shells = {}
	for i=1, MAX_PROJECTILES do
		airstrikeprojectileHandler.shells[i] = deepcopy(airstrikeprojectileHandler.defaultShell)
	end
end
