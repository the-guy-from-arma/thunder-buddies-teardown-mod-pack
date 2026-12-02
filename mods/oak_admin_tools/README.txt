THUNDER BUDDIES - ADMIN TOOLS
Separate global version 2 mod, compatible with a running crew game mode.

F8 toggles the Game Master free camera; F9 opens the panel.
The host's Site Supervisor strip shows the active view and shortcuts in two lines.
It displays the default controller chords when the controller is in use. F7
lights up during an escort. The F9 panel contains the detailed admin controls.
Camera controls and incoming five-second assistance requests appear in separate
cards below the strip as needed. The HUD first appears after the map setup
finishes. It clears while a Demolition Crew panel is open.
Camera starts above/behind the character, angled down at the town.
WASD moves relative to the camera. Hold RMB to look; Q/E lower/raise.
Mouse wheel adjusts speed (2-120 m/s); Shift triples speed, Ctrl uses precise speed.
R resets the camera above the character. F8 exits back to the character.
The character stays at the entry position while the camera travels independently.
Camera movement pauses during admin UI, supported chat, and the native pause menu.

GAME MASTER VEHICLES
As host, pause on foot and select Spawn vehicles to open Game Master and browse
directly. You can also enter F8 Game Master and press P. Select a category or
search by name.
Choose a vehicle and press Aim placement. Hover over clear, level ground.
The footprint turns green when there is room. Rotate with the wheel and click
the spot to place the vehicle. Hold RMB to look around. P reopens the
browser. Remove last removes the latest placement after everyone exits it.
On Xbox, hold LT and click the right stick to enter Game Master. Tap View
(the two overlapping squares left of the Xbox button) to open or close the
vehicle browser. LB/RB change category, the D-pad moves selection, A starts
placement, and B closes the browser. In placement, D-pad Left/Right rotates,
X places, and View returns to the browser. LT + X also opens the browser on
controllers using the standard grab and interact bindings.
Look for View / Vehicle Browser in the on-screen Camera controls while the
controller is active. The shortcut is also listed in F9 > Controller settings.
Only the host can browse or place. Up to 12 placed vehicles per map. Stock road
vehicles work with Admin Tools alone. Crew fleet entries need their Workshop
packs. With Demolition Crew 36 running, the Compact and Armored Dozers can
also load from Crew. Excavators and the D155A use the active Crew mode for blade
and joint controls. The D155A requires Trainman's original pack to be mounted.
The Helicopters category includes the UH-60 Black Hawk and CH-47 Chinook when
their multiplayer Workshop items are enabled in the lobby. Leave space for the
rotors before placing them.
Stock photos are generated category references. See vehicles/PHOTO-CREDITS.txt.
Host is admin automatically and god mode starts enabled. Camera temporarily
overrides flight, god mode, movement, and interaction. F8 restores the values
that were active when you entered the camera and re-equips your previous tool
if the game mode still allows it. In Demolition Crew, accept the site rules
and request a machine in K Dispatch to unlock the sledgehammer.
Grant/revoke admin is host-only and lasts for this level/session. No name-based auto-admins.
Flight uses normal movement plus jump/crouch on foot. Shift boosts speed.
The Rise 5 m button provides a discrete ascent and checks ceiling clearance.
Freeze / release, nearby grab/escort, bring and go-to use the selected player.
Escort closes the panel so you can move. F7 releases; automatic release after
30 seconds, panel close, admin death, disconnect or vehicle entry.
Buttons affecting others require a second click. Host cannot be frozen or moved by another admin.
Original movement/god/flight settings restore when admin is revoked or mod stops.

PROPERTY SURVEYS
Aim at a house BEFORE opening F9. Capture a 28 m box around your aim point.
Up to four surveys. Captures 64 original static shapes per frame across all surveys.
Shows changed original shapes and original voxel loss after baseline capture.
Detached fragments are not tracked; this is not a percentage of structural safety,
repair cost, or proof of which player caused damage. Survey boxes can overlap.

KICK / BAN
The documented Teardown 2.2 mod API exposes no kick/ban or stable account-ID API.
The native-menu button opens Pause so the host can use the game's player controls.
Persistent bans are not implemented. Do not treat freeze as a real ban.

MULTIPLAYER INSTALL
Local mods are ignored in online sessions. This separate mod must be published
and subscribed as an unchanged Workshop item before use online.
Published Unlisted: https://steamcommunity.com/sharedfiles/filedetails/?id=3847478543
Enable alongside Crew Online and Machinery MP; do not select it as a game mode.
Use only one copy (local during offline testing, subscribed Workshop online).

TOOLS & WEAPONS
As host, open F9 or LT + Y and choose Tools & weapons. Use Allow, Block, or Default
next to each tool. The setting takes effect this session, including for players who
join later. Default restricts the hotbar to the sledgehammer. In Demolition Crew, players
still need to accept the rules. Allowing an empty Blowtorch for the first time
supplies the game's standard starter fuel. Switching Allow off and on preserves
the remaining fuel.
Tool overrides reset when the level ends.

References:
https://www.teardowngame.com/modding/api.html
https://teardowngame.com/modding-mp/index.html


GIMBAL: Hold MMB (or Alt+RMB) to orbit the aimed surface; sky uses a 60 m pivot.
Wheel adjusts orbit distance (3-300 m) while orbiting. Z/C rolls; R levels/resets.
Release orbit to resume free flying. The character is never teleported to the camera.

CONTROLLER (default layout): LT+R3 camera; LT+Y admin; left stick move; right stick look; A/B up/down; LT orbit; RT boost; D-pad left/right speed/distance; LT+LB/RB roll; X reset.
B descends while held. Input layers that only expose the crouch toggle use a short step per tap.
F9 > Controller settings saves enabled, look gain, movement deadzone and invert look locally.
F9 > Players / Kick: current members and latest 64 departures since level load.
Previous players cannot be kicked offline. History resets on level reload.
Host-only direct kick uses native session member IDs where NetSession functions are exposed; otherwise opens native host controls. A second click confirms; success waits for disappearance. No persistent bans.
