# Multiplayer verification

## Admin Tools 27 · Single-player Spawn rollout

- In a fresh private Frustrum lobby with Demolition Crew active in Teardown 2.2.0, the host's pause bar showed **Active mods** and **Weather**. The added **Spawn vehicles** shortcut was gone. **F8 → P** still opened the stock and Crew vehicle browser.
- Steam accepted the Unlisted Admin Tools update. All 32 files in the subscribed payload matched the publishing source.
- In single-player Moonrise District Lite, the native **Pause → Spawn** menu opened and placed the UH-60 Black Hawk. Both **Living World 0.6.21-alpha** and the retained game-mode selection were active for this check. [Single-player verification](../living-world/DEVELOPMENT_STATUS.md)

## Host vehicle spawning · Admin Tools 26

- Hosted a private six-slot Oak Street [MP] lobby in Teardown 2.2.0 with **Thunder Buddies Demolition Crew** as the starting mode. After the map settings and Crew briefing, **Spawn vehicles** appeared between **Active mods** and **Weather** in the host's pause menu. Clicking it opened the Game Master vehicle browser and unpaused the game.
- Placed a stock Red Sedan on the road, confirmed the count rose to 1, removed it with **Remove last**, and returned to the player with **F8**.
- All four aircraft variants appeared with the CH-47 and UH-60 Workshop mods enabled. The aircraft tiles loaded without thumbnails. The placement guide rejected the Black Hawk at the tested roadside spots. Aircraft placement and flight through the new browser still need an open-area check.
- Scripted checks covered host-only access, the setup and occupied-vehicle gates, vehicle placement, and both aircraft packs' mounted prefab paths. The live session used the host alone. Steam accepted the Unlisted update and all 32 subscribed payload files matched the upload files.

## Optional CH-47 Chinook

- Teardown 2.2.0 loaded Wake's Workshop mod alongside the Thunder Buddies global mods in a private Oak Street [MP] lobby. With **No Game Mode** active, **Spawn → Helicopters** listed both CH-47 variants. The unbreakable model spawned, detected the host in the pilot seat, and reached **Ready** at 100% rotor speed.
- The host lifted off and climbed above the rooftops. The Chinook HUD went from 7 m to 32 m with altitude hold on. Takeoff was observed in **No Game Mode** with the Crew mod loaded. Landing, passenger sync, Xbox flight controls, and flight with the Crew mode active still need a live check. [CH-47 Workshop listing](https://steamcommunity.com/sharedfiles/filedetails/?id=3758994531)

## Opt-in loadout · Demolition Crew 41 and Admin Tools 25

- Hosted Frustrum in a private six-slot session using the normal game window in Teardown 2.2.0. After accepting the Crew rules and requesting a PC-350-B, the host's hotbar contained only the sledgehammer. Trying slot 3 left the sledgehammer selected.
- The host selected **Allow** for the Blowtorch in **F9 → Tools & weapons**. The Blowtorch became selectable in slot 2 and was the only extra item. Selecting **Default** removed it and switched back to the sledgehammer.
- The same map with **No Game Mode** exposed the stock weapons. Teardown's built-in sandbox script grants all registered tools each tick in that mode. The restricted lobby setup uses **Thunder Buddies Demolition Crew**.
- Scripted checks covered restrictions at startup and on late joins. The live session used the host alone. Steam accepted both Unlisted updates, and all 111 Crew files and 32 Admin Tools files in the subscribed copies matched the upload files.

## Tool selection and setup · Demolition Crew 40 and Admin Tools 24

- Teardown 2.2.0 hosted Moonrise District in a private six-slot lobby in the normal game window. The original settings and spawn selection remained clear. K and F9 did not open Crew or Admin UI there.
- After choosing Before(Lite) and Metro Station, the Crew briefing opened. Accepting the rules opened Fleet, and closing Fleet showed the career HUD and Supervisor controls. F9 then opened the host tool policy.
- The host allowed the Blowtorch and Sledgehammer, selected slot 1 and slot 2, and kept the chosen tool equipped. The Blowtorch displayed the lobby's existing 60.0 fuel. Scripted checks covered starter fuel when empty, stable fallback selection, and permissions for late joiners. The live check used the host alone.
- Steam accepted both Unlisted updates. The 111 Crew files and 32 Admin Tools files in the subscribed payloads matched the publishing files.

## Moonrise District · Demolition Crew 38

- Teardown 2.2.0 hosted a private six-slot lobby with the original Steam map, Demolition Crew, Excavators MP, Bulldozers, Plows, Admin Tools, and Dynamic Weather. The native **Before(Lite) → Metro Station** route loaded in the normal Teardown window.
- The Fieldbook showed Moonrise District on Day 1, a $500 crew wallet, all four property entries, and three fleet categories. Opening the Metro entrance work order away from its signing area showed the on-site requirement.
- Script tests check Full and Lite map detection, exclusion of story layouts, the four site surveys, and the work-order save format. The host test covered Lite and stopped before contract completion. Remote guest sync still needs a live test.
- Steam accepted the Unlisted update and delivered all 109 files with matching hashes. The original map logs missing sound files and a legacy debris-cleanup script error during multiplayer load. The host reached the worksite and opened the Fieldbook.

## Moonrise Metro banner · Demolition Crew 39

- In a new private lobby, the Metro Station spawn in **Before(Lite)** showed the normal career HUD without the Steam rating banner seen at the same viewpoint in Crew 38. Steam delivered 109 matching payload files. The session used one standard Teardown window.
- Scripted checks cover banner removal in both crew sandbox layouts, preservation of other descriptions, and exclusion of story and unrelated maps. The single-player installer removed exactly three descriptions from each layout and preserved the voxel elements. The multiplayer retest used the host only.

## Oak Street canopy collapse · Mass Based Collateral

The mod installed and appeared in the general Mod Manager. Its downloaded metadata lacks the multiplayer declaration, and the item was absent from the private Oak Street lobby's mod picker. [Steam Workshop item](https://steamcommunity.com/sharedfiles/filedetails/?id=2962034085) · [Teardown multiplayer modding guide](https://teardowngame.com/modding-mp/)

I tested a furnished Oak Street [MP] developer copy with a local host and a second local client. The test used the Thunder Buddies PC-450 prefab and the original Workshop script with telemetry around its damage calls. The comparison used the same scene with the Workshop script removed. The gas-station canopy started each run with all six columns intact. The PC-450 opened gaps in two columns in each run. Controlled cuts then opened gaps in all six columns without cutting the roof itself.

| Physics | Roof sections that dropped more than 1 m | Extra voxels removed by the mod |
| --- | --- | --- |
| Workshop script loaded | 16 of 17 | 0 |
| Built-in physics | 11 of 17 | — |

The canopy visibly buckled in both runs. The PC-450 also moved the canopy before the controlled cuts, so the final positions by themselves do not establish an improvement. The Workshop code checks break events and moving debris for secondary damage, with no check for loss of roof support. This test covered one canopy and one excavator in local multiplayer. It did not validate house roofs or Internet guests.

On November 30, 2026, we unsubscribed from Mass Based Collateral and removed the local House Physics Test from Teardown. The separate Realistic Bldg Physics prototype was retired after the Oak Street house test and never shipped with the mod pack.

## Demolition Crew 37 · Excavator hydraulics and controls

- The multiplayer Lua checks exercise PC-450 boom and stick speed independently, neutral position hold at the current angle, PC-375's two bucket hinges, and the PC-350-B rotation chord. They also cover driver changes, joining as a guest in the script harness, and pausing hydraulic inputs while chat or the Fieldbook is open.
- Steam confirmed the Unlisted upload. All 109 files in the subscribed Workshop copy matched the publishing source.
- The public Oak Street [MP] host opened the Fieldbook with 12 fleet slots and verified the Excavators keybinds for bucket and claw open and close and PC-350-B rotation.
- In the furnished round, Dispatch delivered the PC-450. Enter assigned cab worked and the in-cab HUD showed **Z / X** for bucket open and close. A full bucket cycle, load-holding test, and Xbox rotation check with a remote player still need a live pass.

## Demolition Crew 36 and Admin Tools 23 · Bundled bulldozers

- The existing Host preset included Thunder Buddies Bulldozers. Teardown 2.2.0 listed Trainman's **Bulldozer Pack** in the subscribed map picker, so a host could not select it as a global mod on Oak Street.
- The Lua tests cover both bundled dozers in a guest's Dispatch without either bulldozer item mounted, the D155A's unavailable and mounted states, and Game Master's fallback to the bundled prefab. The standalone pack still works with Game Master.
- Steam accepted both Unlisted updates. All 109 Crew files and all 30 Admin Tools files in the subscribed copies matched the publishing sources.
- The subscribed builds launched a public 12-slot Oak Street session. The welcome screen still carries the static Build 35 label. A second client was not used for the join test.

## Admin Tools 22 · Vehicle Browser controls

- The Game Master Camera controls card displays **View → Vehicle Browser** when the controller is active and **P → Vehicle Browser** when using keyboard and mouse. **F9 → Controller settings** also lists the Xbox shortcut.
- The multiplayer Lua suite passed. Steam completed the Unlisted upload, and all 30 payload files in the subscribed build matched the source.
- In a fresh private Frustrum lobby using build 22, the Camera controls card showed **P → Vehicle Browser** with keyboard input. The Controller settings panel displayed the Xbox View instructions in full.

## Admin Tools 21 · Xbox View

- Xbox **View** toggles the vehicle browser from the host's Game Master camera. It also returns to the browser from vehicle placement. The controller prompts show **View**.
- The Lua input test covers both the physical View button and Teardown's mapped map action. It checks that receiving both signals toggles only once, holding the button does not toggle again, and View retains its normal behavior on foot and while the Fieldbook or pause menu is open.
- Steam confirmed the Unlisted upload. The 30 files in the subscribed download matched the publishing copy.
- A fresh private Frustrum lobby loaded the subscribed build with Demolition Crew 35. F8 opened the camera and P opened the vehicle browser. The host confirmed that pressing View on a physical Xbox controller opened the Vehicle Browser from the aerial camera.

## Game Master vehicle browser · Admin Tools 18–20 and Demolition Crew 35

- In a private Frustrum lobby on Teardown 2.2.0, **F8 → P** opened the Workshop browser with the stock cards and previews. The first build rejected placement beside the road sign. Build 19 added mouse placement and a color-coded footprint. Two red sedans were placed and settled at separate spots on the road.
- Steam confirmed the Unlisted uploads for Admin Tools 19 and Demolition Crew 35. All 30 Admin Tools files and all 106 Crew files matched the subscribed downloads.
- On that map, large terrain shapes also caused some open pavement to appear blocked. Build 20 checks solid geometry inside overlapping bounds. The Lua tests cover this case, blocked and missing ground, host authorization, prefab alignment, removal refusal while occupied, and the Demolition Crew joint-control handoff. The road clearance fix and Game Master excavator placement still need an in-game pass. Live Xbox and remote guest tests remain open.
- The stock category photos were created with built-in ImageGen from a four-column, two-row photo sheet of road and worksite vehicles inside an industrial bay. They are reference images. The verified in-game assets are Teardown's built-in prefabs. [Preview images and credits](../mods/oak_admin_tools/vehicles)

[Admin Tools on Steam Workshop](https://steamcommunity.com/sharedfiles/filedetails/?id=3847478543) · [Demolition Crew on Steam Workshop](https://steamcommunity.com/sharedfiles/filedetails/?id=3847418870)

## Demolition Crew 34 · New lobby clock

- Published as Unlisted and verified all 106 files in the subscribed Workshop copy.
- Ended a private Oak Street [MP] session on Day 16. Created a new private 12-slot lobby in Teardown 2.2.0 and loaded the furnished layout. The Fieldbook and gameplay HUD showed Day 1, the clock advanced past 07:00, and the host still had $500.
- A Lua regression test starts from a Day 16 career save with an existing wallet and paid work order. It verifies Day 1 at 07:00, midnight rollover, a repeat reset for a different lobby, and preservation of the saved wallet and work order.
- The scripted test resumes the clock on reload when the engine provides the same lobby ID. In the live test, Teardown's mod script did not get a usable lobby ID, so using **Restart** in the same lobby also restarted the clock at 07:00.

[Unlisted Demolition Crew Workshop item](https://steamcommunity.com/sharedfiles/filedetails/?id=3847418870)

## Admin Tools 17 · Host shortcuts

Admin Tools 16 stopped its server startup and update callbacks when Teardown could not see the included tool policy table. The host never received admin access, so the Site Supervisor shortcuts stopped responding even in gameplay.

The Lua tests start a fresh server, deliver the host access message, and exercise F8 entering and exiting the camera, F9 opening the panel, and F7 clearing an active escort. They also verify that guests cannot obtain host controls and that tool policy and controller descent still pass.

- Steam confirmed the Unlisted upload. All eight distributed files in the subscribed copy matched the published files.
- In a private 12-slot Oak Street [MP] lobby on Teardown 2.2.0 with Demolition Crew 33, the host saw the Site Supervisor shortcuts. F8 entered and exited the Game Master camera. F9 opened and closed the admin panel, and the Tools & weapons tab loaded. The session log showed zero occurrences of the Admin Tools startup warning.
- The live test used one host. A second player is needed to verify F7 with a live escort and confirm guest visibility in-game.

[Unlisted Admin Tools Workshop item](https://steamcommunity.com/sharedfiles/filedetails/?id=3847478543)

## Demolition Crew 33 · Proximity chat

- A private Frustrum run exposed a Lua include scope error in build 32. Build 33 exports the chat module across the include boundary. The corrected build was published as Unlisted. All 106 distributed files matched the subscribed Steam download.
- In a private Frustrum lobby on Teardown 2.2.0, the subscribed build opened the site rules and Equipment Dispatch. Enter opened the upper-left composer. Sending a test message closed the composer and displayed the channel, sender name, and text in the upper-left feed. The running companion app reported that it was connected.
- In Oak Street [MP], the host ran build 33 with standalone Proximity Comms unchecked and Thunder Buddies Comms 0.5.24 minimized. The in-game setup showed all three green checks for Lobby, Companion, and Voice room + mic. The game's voice feed confirmed a shared room and push-to-talk mode.
- Lua tests verified that eligible proximity and Global messages appear, distant whispers and muted messages stay hidden, and the feed expires. The simulated roster delivered one on-screen join notification to each existing player, including when a player reconnected.
- The live tests used one client. Guest-to-guest delivery, join notices on a remote screen, and live voice range still require a second client.

[Unlisted Demolition Crew Workshop item](https://steamcommunity.com/sharedfiles/filedetails/?id=3847418870)

## Demolition Crew 30 · Mod pack v41

Steam confirmed the Unlisted upload. The subscribed scripts and metadata matched the release. Both original maps appeared in **Multiplayer → Create → Custom Game → Subscribed**. The following checks used a private lobby with one host in Teardown 2.2.0.

| Worksite | Result |
| --- | --- |
| Acacia Apartments | Entered with all three towers furnished. Crew career listed Wood, Cladding, and Brick. The Wood tower work-order panel opened from the ledger. K reopened Equipment Dispatch. Requested and returned the PC-350-B, taking fleet capacity from 0 / 6 to 1 / 6 and back. |
| The Soviet Yard [MP] | Loaded into the station interior. The ledger listed both apartment blocks. The furnished block's work-order panel required going to the site before signing. The game logs show that Teardown skips some of the original single-player interior scripts online. |

A Lua simulation verified the three Acacia towers, a disabled tower, both Soviet Yard blocks, the shared wallet across districts, and rejection of unrelated maps. The Oak Street simulation still passed shared signing, proximity, clearance, single payout, and saving. A guest and an end-to-end live demolition payout remain unverified. [Unlisted Demolition Crew Workshop item](https://steamcommunity.com/sharedfiles/filedetails/?id=3847418870)

## Demolition Crew v29 · November 29, 2026

- In Teardown 2.2.0, the local game mode on Oak Street [MP] opened the site rules and Equipment Dispatch. K reopened Dispatch, and Crew career listed all 12 properties over two pages. The shared work-order panel opened for 28 Oak St. and required the player to be on site. The crew day, clock, and $500 starting balance appeared in both the ledger and field HUD.
- The native test found an included module scope error. The corrected build initializes in Teardown without the repeated Lua error. A separate two-player Lua simulation passed quote acceptance, the clearance threshold, proximity, the single payout rule, and save reload.
- A private Oak Street lobby exposed the subscribed Workshop build. The local v29 build was tested through Pause → Game Modes. Guest synchronization and a live two-player payout still need a Workshop deployment and a second player. [Teardown multiplayer FAQ](https://teardowngame.com/faq.html)

## Demolition Crew 28 · Mod pack v38

The existing Steam Workshop item updated with Unlisted visibility. The subscribed script, metadata, hosting guide, and both previews matched the release files. On Teardown 2.2.0, Equipment Dispatch displayed **0 / 6 assigned** in a private Oak Street [MP] lobby configured for six and **0 / 12 assigned** in a second lobby configured for twelve. After loading the second worksite, requesting the Armored Dozer delivered it nearby and updated the counter to **1 / 12 assigned**. Each live test had one connected host.

The Lua harness accepted twelve separate machine requests, rejected a thirteenth and a duplicate from an assigned worker, cleared assignments when players left or returned their machines, and exercised a six-slot limit change and the one-slot single-player case. Full-lobby performance was not measured.

## Dynamic Weather 11 · Mod pack v37

Steam completed the update with Unlisted visibility. The subscribed script, metadata, readme, and both previews matched the release files. The test used the subscribed build with Demolition Crew in a private Oak Street [MP] session on Teardown 2.2.0 at 1920 × 1080.

| In-game check | Result |
| --- | --- |
| Extra Clear and Noon | Replaced the map's yellow haze and warm lighting with a brighter, neutral daytime view. |
| Cloudy, Heavy fog, and Night | Cloudy at noon rendered a clouded sky with haze. Night darkened the same scene, with fog independently set to Off. |
| Custom time and Rain | Typed and applied `17:45`. The status showed the exact time and the scene switched to late-day lighting. The Rain preset showed precipitation and wet surfaces. |
| Reset to map and independent fog | Reset restored the original warm sunset. Selecting Off by itself kept the map sky and lighting while reducing haze. |
| Timed event | Starting a Light Windstorm over Extra Clear changed the sky and displayed the warning and countdown. **End event** restored Extra Clear at Noon. |

The Lua suite checked invalid and unauthorized settings, independent fog in rain, queued conditions at event expiry, and exact map restoration. The live session had one host. Guest rendering was not checked with a second client.

## Admin Tools 14 · Mod pack v36

The Unlisted Workshop download matched the release files. In a private Oak Street session on Teardown 2.2.0 at 1920 × 1080, the two-line 324 × 68 strip showed all three keyboard shortcuts with clear spacing. The property setup and Crew briefing stayed clear. F4 and F8 displayed the assistance countdown and camera guide in separate cards. F9 opened and closed the detailed Admin panel, and the host returned to Field with the sledgehammer equipped. The 1280 × 720 layout and controller labels were checked in simulation.

## Admin Tools 13 and Demolition Crew 27 · Mod pack v35

Both Workshop updates completed with Unlisted visibility. The downloaded Admin Tools files and the Demolition Crew scripts, metadata, and previews matched the release files. The host-only Oak Street test ran on Teardown 2.2.0 at 1920 × 1080. The Supervisor HUD stayed hidden while the host chose the property options.

On the worksite, the HUD stayed hidden during the build 27 briefing and Equipment Dispatch. K opened Dispatch again after onboarding and closing it restored the Field HUD. An F4 self-request showed the blue world marker and the five-second assistance card while the F8 camera guide was on screen. The two cards had separate bounds and the shortcut keycaps stayed centered. F8 restored the sledgehammer on exit and F9 opened the Admin panel.

Lua checks covered shortcut spacing at 1920 × 1080 and 1280 × 720, controller labels, escort status, camera and orbit transitions, assistance expiry, guest visibility, and the Crew menu signal. The controller and guest checks used simulated input.

## Admin Tools 12 · Mod pack v34

Steam completed the Unlisted upload. The subscribed Admin Tools script, metadata, readme, studio icon, and both previews matched the release files. Lua checks covered the Field and Camera display, keyboard and controller labels, the five-second assistance countdown and expiry, escort release, and hiding host controls from a simulated guest.

In a private Oak Street lobby on Teardown 2.2.0, F8 opened the overhead camera and returned the host to Field with the sledgehammer equipped. The mouse wheel updated the camera speed from 16 to 20 m/s. F9 opened and closed the branded Admin panel. An F4 request from the host showed the user name, blue world marker, and five-second countdown. The acknowledgement appeared in the lower-right corner while Equipment Dispatch stayed readable on the left. The marker and countdown cleared when the request expired. Controller labels and guest visibility were exercised with simulated input only.

## Dynamic Weather 10 · Mod pack v33

With Oak Street's **Utility Poles** option enabled, the overhead wires stayed intact when the one-minute event started at EF0. Selecting EF5 and **Apply EF5** during the event kept its countdown and path. At 0:43 remaining, the HUD showed 88 structural breaks and 18 lines snapped. Several severed ends hung from the first crossarm and dropped into the street while the expanded funnel moved into the neighborhood. The Lua suite also checked category bounds, host permission, and that unrelated and out-of-range ropes stayed intact.

Steam accepted the update as Unlisted. The subscribed script, metadata, readme, and both preview images matched the release files. In a private Oak Street lobby with Demolition Crew on Teardown 2.2.0, a fresh EF5 start showed 14 line snaps and 60 structural breaks at 0:55 remaining. The wire ends visibly swung down past the crossarm and remained down after **Clear weather**. The test used one host. Guest synchronization remains unverified.

## Dynamic Weather 9 and Admin Tools 11 · Mod pack v32

Tested the downloaded Unlisted Workshop builds in a private, host-only Oak Street lobby in Teardown 2.2.0. The downloaded scripts and metadata for both mods and all five weather audio files matched the release files.

| Check | Result |
| --- | --- |
| Tornado | Started a one-minute Severe Tornado facing into the neighborhood from the entrance. The funnel traveled down the side street. The HUD showed 40 structural breaks after 21 game seconds and 70 after 37 seconds. Missing sections of roof edge and exterior wall were visible on the house to the right of the funnel path. Scripted checks also verified the damage budget and lift on heavy detached debris. |
| Emergency radio | The shelter caption appeared. Teardown's audio output matched the radio cue and the spoken warning at the same start time, with playback gain within 0.1 dB of the asset. All five Ogg Vorbis alerts decoded and measured −14.4 to −14.0 LUFS with true peaks between −1.6 and −1.3 dBTP. |
| Sledgehammer after F8 | With a PC-350-B assigned, the sledgehammer returned to the player's hand when exiting the camera, without selecting slot `1`. The test also observed the player holding it after leaving the camera during the tornado. A left click animated the sledgehammer. The scripted check verified that a tool disabled by the game mode while the camera is open stays disabled. |

Guest damage synchronization and guest audio playback were outside this test.

## Dynamic Weather 8 · Mod pack v31

All five revised Ogg Vorbis clips decoded and measured between −14.3 and −13.8 LUFS. True peaks ranged from −1.7 to −1.4 dBTP. Wildfire measured −14.3 LUFS compared with −22.2 LUFS in v30. The Lua test confirmed that each event requests the corresponding clip once at full UI volume. These are file and script checks.

The Unlisted Workshop upload completed, and the downloaded script and all five clips matched the release files. In a fresh private Oak Street lobby, starting a Light Wildfire showed the warning caption. A capture of Teardown's audio output matched the published chime and narration at the same start time. Both played at the mastered level within 0.1 dB. The test event was cleared and the lobby was left open.

## Dynamic Weather 7 and Admin Tools 10 · Mod pack v30

Tested the subscribed Workshop builds in a private, host-only Oak Street lobby in Teardown 2.2.0.

| Check | Result |
| --- | --- |
| Custom duration | Entered and saved `2:45` in Fire Settings. The Start Wildfire button and live countdown showed `2:45`. Lua checks covered persistence, invalid values, expiry, and Auto Wildfire. |
| Wildfire ignition | Started Severe from the paved spawn. Within 21 game seconds, the HUD reported eight starting areas and 25 confirmed ignitions on structure-shaped surfaces. The event reached the native fire cap shortly afterward. Smoke rose from a nearby roof, and clearing the event restored the map's lighting. These counts measure ignition points. |
| Disaster broadcasts | The Wildfire evacuation caption and Tornado shelter caption appeared in game. All five shipped chime and voice clips decoded, and Lua checks triggered the correct clip once per event on a simulated guest. Speaker output and a second client remain unverified. |
| F8 exit and sledgehammer | Accepted the rules and requested the PC-350-B through Dispatch. Entered and exited the F8 camera during Wildfire, selected the sledgehammer with `1`, then swung with LMB and broke road voxels. The Lua regression also verified restoration of pre-camera walking speed, jump speed, interaction, flight, and god mode. |
| Workshop | Both updates completed as Unlisted. Their subscribed copies matched the updated scripts. |

## Dynamic Weather 6 · Mod pack v29

The Lua tests force the first ignition attempts to fail, verify that the fallback tries points inside and beside the original burnable face, and confirm that only an engine-reported fire counts. Tests also cover the surface turning nonburnable and the fire cap being reached while an ignition is pending. The broader wildfire and weather regression suite passed.

Steam accepted the update as Unlisted. The downloaded Workshop script, version metadata, and both preview images match this release.

In a private Oak Street lobby, the host started a three-minute Severe Wildfire from the paved road without aiming at fuel. The HUD displayed **Retrying on a burnable surface** after the initial attempts. It showed two confirmed ignitions at 16 seconds, four starting areas by about 24 seconds, and 11 confirmed ignitions at about 32 seconds. Flames and smoke were visible on the roof of a nearby house. Guest synchronization was outside this host-only test.

## Dynamic Weather 5 · Mod pack v28

The Lua suite exercises a host starting Severe Wildfire from a paved area, two failed engine ignitions followed by a delayed confirmation, eight separate starting areas and follow-on spread, a fuel-free map, and the native and tracked fire caps. It also checks host permissions, saved fire configuration, and that Auto cycle includes Severe Wildfire only after the host enables it.

## Dynamic Weather 4 · Mod pack v27

The Unlisted Workshop download matched the release script, metadata, and previews. In a private Oak Street lobby, Equipment Dispatch opened with the Wildfire settings button hidden by default. Script checks passed for host opt-in, saved visibility, hiding the shortcut, and rejecting guest requests.

On the playable map, **Show Dispatch shortcut** revealed the button in the host's Dispatch menu. Clicking the button opened Fire Settings. **Hide Dispatch shortcut** removed it again. The host's shortcut was left hidden. A Dispatch rendering check confirmed that the guest's menu omits the button even when the host has opted in. No guest client joined this test.

## Demolition Crew v26 and Dynamic Weather 3

Steam accepted both updates as Unlisted. The installed Workshop scripts, package metadata, and branding assets matched their release files. The v26 briefing in a private Oak Street lobby showed the **K → Wildfire settings** path under **Included in this session**.

On the playable map, the host opened Fire Spread from Dispatch. The High preset changed the tracking limit from 100 to 200 and the reaction time from 25 to 20 seconds. The host restored Default and returned to Weather Control with Wildfire selected. A test aimed down the road reported that ignition failed. A second test aimed at the trees showed one confirmed native ignition and visible flames in the canopy.

With the spread distance set to 8 m and reaction time to 3 seconds, a repeat test aimed at the same trees reached five confirmed ignitions in about 19 seconds. **Clear weather** ended the event. **Set Default** restored 3 m and 25 seconds after the test.

The Lua checks confirmed that the shortcut opens the Fire Spread controls with Wildfire selected, guests cannot use it, and the briefing falls back to the F10 path with an older Weather version. The wildfire checks passed for confirmed ignition, nearby fuel selection, spread delay, fire limits, and restoration of the map's original fire settings after the event.

Guest visibility and synchronization remain unverified in a two-player lobby.

## Demolition Crew v25

Tested the Unlisted Steam Workshop update in a private Oak Street lobby in Teardown 2.2.0. The redesigned briefing displayed the full Thunder Buddies Studios logo, the early-beta restart notice, the Discord invite and QR, and the equipment, site supervision, weather, and communications available in the lobby.

| Check | Result |
| --- | --- |
| Onboarding | **Continue to site rules** opened the rules. Accepting them opened Equipment Dispatch. **Beta notice** reopened the briefing, and **Back to Dispatch** returned to the equipment screen. |
| Lobby configuration | Script checks passed for active and inactive equipment packs, Admin Tools, Dynamic Weather, and the two supported chat configurations. Fire Overhaul is excluded from the multiplayer briefing. |
| Branding | The bundled studio logo matches the supplied PNG byte for byte. The layout was inspected in the game at 1920 × 1080. |

This was a host-only test. Discord browser launch and first-join behavior on a guest client remain unverified.

## Demolition Crew v24, Dynamic Weather, and Fire Overhaul

Scripted checks passed for ignition on an aimed wood face, fallback from concrete to nearby wood, no fuel, failure to ignite, the native fire cap, delayed follow-on spread, restoring previous native settings, fire-mod conflicts, and saved High and Default settings. The existing tests for all five events, Dispatch equipment, and voice readiness also passed.

| Live check | Result |
| --- | --- |
| Fire Overhaul menu | Mod Manager Options and the U key in Frustrum opened the branded menu. The full set of categories was present. Changing Despawn Teardown Fire switched the value to No. Set Default restored Yes. |
| Fire Overhaul and Weather on Frustrum | Weather's High preset changed Max Fires Detected to 200 and the reaction time to 20 seconds. Weather detected the other fire controller. A one-minute Wildfire ignited an evergreen and showed one confirmed ignition with visible flames. Clear Weather restored the original environment. |
| Oak Street onboarding | A private host loaded the Steam Workshop builds in Teardown 2.2.0. The beta notice appeared before the site rules and reopened from Equipment Dispatch. The Discord URL and QR were visible. The test click did not produce an observable browser launch. |
| Oak Street Wildfire | A one-minute event aimed at trees reached one confirmed ignition within six seconds. Flames and smoke were visible from the host camera. Clear Weather removed the event and restored map lighting while the native fire continued burning. |
| Workshop and payload | Teardown completed the three uploads as Unlisted. The mounted Crew and Weather scripts matched the working release files. The standalone release includes the studio cover, the complete settings package and dependency notices. |

The Oak Street test had one host. Guest ignition visibility and sync remain unverified.

## Demolition Crew v23 · November 28, 2026

One host tested a private Oak Street lobby in Teardown 2.2.0. The session used the downloaded Unlisted Plows and Bulldozers, Demolition Crew v23, and Thunder Buddies Comms 0.5.24 for the final voice check.

| Check | Result |
| --- | --- |
| Workshop install | Both equipment packs appeared under Subscribed → Global and loaded with the crew game mode. Downloaded blade scripts, vehicle prefabs, and the final Crew script matched the release files. |
| Equipment Dispatch | Excavators, Bulldozers, and Plows appeared in separate tabs. The Keybinds button opened the keyboard, mouse, and default controller guide. |
| Plows | The Municipal Plow and Pickup Plow each spawned from Dispatch with Winter enabled. In each cab, left and right mouse buttons moved the blade vertically, and Z/X changed its angle. The blades and their on-screen readings moved together. |
| Bulldozers | The Compact Dozer and Armored Dozer each spawned from Dispatch, and both blades raised and lowered in-game. |
| Controls in code | Script checks passed for blade directions and limits, default controller actions, and suspending blade input while typing. |
| Voice verification | The connected line showed green checks for Lobby, Companion, and Voice room + mic. Waiting indicators appeared before the voice connection was ready. The green checks and readiness updates continued with Comms 0.5.24 minimized. |
| Voice checks in code | Checks passed for readiness and expiry when the companion stops refreshing its status, including blocked readiness when another chat mod conflicts. |

A guest and physical controller were unavailable for this pass. Two-player voice range, audible push-to-talk tone, and guest vehicle sync remain unverified. The snow test covered blade operation on the winter map. Snow removal itself remains unverified.

[Thunder Buddies Plows](https://steamcommunity.com/sharedfiles/filedetails/?id=3847670477) · [Thunder Buddies Bulldozers](https://steamcommunity.com/sharedfiles/filedetails/?id=3847671166) · [Thunder Buddies Comms 0.5.24](https://github.com/the-guy-from-arma/thunder-buddies-comms/releases/tag/v0.5.24)

## Demolition Crew v22 · November 28, 2026

Tested in a private Oak Street lobby in Teardown 2.2.0 with one host. The lobby used the downloaded Dynamic Weather Workshop build, Demolition Crew v22, Proximity Comms, Admin Tools, and Excavators MP. The host ran Thunder Buddies Comms 0.5.23.

| Check | Result |
| --- | --- |
| Workshop install | Steam listed Dynamic Weather under Subscribed → Global. The downloaded script and cover matched the published build. |
| Weather controls | F10 opened the host menu. Thunderstorm, Windstorm, Tornado, Wildfire, and Hurricane each started a one-minute countdown. Thunderstorm and Hurricane showed rain. Tornado drew a moving funnel. Windstorm and Wildfire applied their environmental presets and HUD status. |
| Weather reset | **Clear weather** removed the countdown and restored Oak Street’s original daylight. |
| Voice setup | Open mic and Push to talk both showed the green connected state in the in-game setup panel. Turning voice off brought back the setup steps. Re-enabling voice brought back the green confirmation. |
| Voice checks in code | Tests passed for the readiness signal, stale-state expiry, Open mic transmission gating, Push to talk key gating, and the short local radio cue. |
| Branding | The supplied studio logo was applied to the Steam covers and in-game previews for Dynamic Weather, Demolition Crew, Admin Tools, and Excavators MP. The weather preview uses an in-game Frustrum tornado screenshot. |

Guest weather sync, guest permissions, and audible proximity range require a second player. The host checks covered weather visuals and controls. Physical wildfire spread and wind-driven debris remain unverified. The local radio cue passed its automated check. Audibility through the host’s headphones is unconfirmed.

## Demolition Crew 31 and Admin Tools 15

Run `node tools/test-multiplayer.cjs PATH_TO_FENGARI_WEB_JS` from the repository root.
The Lua checks expand the mod includes and exercise the compiled scripts with engine mocks.

| Check | Result |
| --- | --- |
| Crew board | Two simulated workers published independent assignments, score order, and the occupied machine. A worker on foot showed On foot. |
| Voxel credit | Shared clearance counted only once. Reassignment credited subsequent changes to the new assignee. A departing player released the property. |
| Xbox Fieldbook | LT plus D-pad Down opened Fleet. Up and Down moved through the sidebar, Right moved into the page, A accepted focus, and B closed. Native R3 was left available. |
| Host-only controls | A guest view had no Survey camera button. Guest camera and tool requests were rejected by the server handlers. |
| Tool policy | Allow and Block applied per tool, including for a simulated late joiner. Default restored each player's original policy. Crew rules stayed in effect. |
| Local install | Crew and Admin files were backed up. The 14 installed files matched the source hashes. |

The checks above use simulated game inputs and players. A Teardown session with a physical Xbox controller and a second client is still required to verify real input and guest synchronization.

## Admin Tools 16 · Game Master descent

The Lua regression test keeps the crouch action latched after B release while the stick keeps strafing. The camera holds its altitude for the next 20 frames and continues strafing. The local Admin Tools files matched the source after installation. In Teardown single-player, Ironridge loaded and F8 entered and exited Survey Camera. Physical Xbox verification remains pending.

## Workshop release verification

Teardown confirmed all eight uploads with Unlisted visibility. The revised Workshop descriptions cover each mod's features and setup. Required attribution is included in the distributed notices.

| Workshop item | Update |
| --- | --- |
| [Demolition Crew](https://steamcommunity.com/sharedfiles/filedetails/?id=3847418870) | Version 31 and revised description |
| [Admin Tools](https://steamcommunity.com/sharedfiles/filedetails/?id=3847478543) | Version 16 and revised description |
| [Living World](https://steamcommunity.com/sharedfiles/filedetails/?id=3848442434) | First upload of the 0.6.16 Alpha runtime |
| [Dynamic Weather](https://steamcommunity.com/sharedfiles/filedetails/?id=3847658254) | Version 12 and revised description. The downloaded script and metadata matched the release. |
| [Fire Overhaul](https://steamcommunity.com/sharedfiles/filedetails/?id=3847695083) | Revised description |
| [Excavators MP](https://steamcommunity.com/sharedfiles/filedetails/?id=3847424022) | Revised description and bundled notice |
| [Bulldozers](https://steamcommunity.com/sharedfiles/filedetails/?id=3847671166) | Revised description |
| [Plows](https://steamcommunity.com/sharedfiles/filedetails/?id=3847670477) | Revised description |

The ten map installers and a combined ZIP are available in the [Living World GitHub release](https://github.com/the-guy-from-arma/thunder-buddies-teardown-mod-pack/releases/tag/living-world-v0.6.16-alpha).

## Two-player retest

1. Host a private Oak Street lobby and invite one player. Both players open Thunder Buddies Comms 0.5.24 or later, turn on voice, and verify **K → Proximity voice** shows all three green checks.
2. With both players in **Open mic** and the in-game voice preset on **Speak**, talk without using B. Compare audibility at 5 m, 20 m, 30 m, and 40 m along a clear road. Record the in-game range setting and leave the game’s voice settings unchanged during the walk. The default Speak settings target 25 m for intelligible speech with a falloff beyond it. Treat that as a reference for the test.
3. With one speaker set to **Push to talk**, enable **Radio tone** and hold B twice with a release in between. Confirm the speaker hears one chirp per press, the guest hears speech only during each hold, and the guest hears only the speaker’s voice. Turn **Radio tone** off and repeat to check the setting.
4. Start a storm from the host menu. Verify both players see the same event and timer, then clear the weather and confirm both clients return to the map conditions. Ask the guest to try F10 to confirm weather controls stay with the host.

[Dynamic Weather Workshop item](https://steamcommunity.com/sharedfiles/filedetails/?id=3847658254) · [Thunder Buddies Comms releases](https://github.com/the-guy-from-arma/thunder-buddies-comms/releases)
