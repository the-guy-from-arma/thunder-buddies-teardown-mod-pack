function InitAssets()
	shellsprites = {}
	shellsprites[1] = LoadSprite("MOD/img/25mm.png")
	shellsprites[2] = LoadSprite("MOD/img/40mm.png")
	shellsprites[3] = LoadSprite("MOD/img/105mm.png")
	shellsprites[4] = LoadSprite("MOD/img/cluster.png")
	shellsprites[8] = shellsprites[4]

	gunsounds = {}
	gunsounds[1] = LoadLoop("MOD/snd/gun1.ogg")
	gunsounds[2] = LoadSound("MOD/snd/gun2.ogg")
	gunsounds[3] = LoadSound("MOD/snd/gun3.ogg")
	gunsounds[4] = gunsounds[2]
	gunsounds[8] = LoadSound("MOD/snd/smokeshot.ogg")
	planesound = LoadLoop("MOD/snd/planeloop.ogg")

	splashsound = LoadSound("MOD/snd/splash0.ogg")
	firesound = LoadSound("MOD/snd/fire0.ogg")

	fireloop = LoadLoop("MOD/snd/fireloop.ogg")
	waterloop = LoadLoop("MOD/snd/water.ogg")
	smokeemitloop = LoadLoop("MOD/snd/smokeemit.ogg")

	explosionsounds = {}
	explosionsounds[1] = LoadSound("explosion/s0.ogg")

	switchsound = LoadSound("MOD/snd/switch.ogg")
	beepsound = LoadSound("MOD/snd/radiobeep.ogg")
end
