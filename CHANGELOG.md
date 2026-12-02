# Thunder Buddies Teardown release history

## Living World 0.6.23-alpha

- Removed Siberian Village from the current installer and map list. Existing career saves with Siberian Village orders continue to load.

## AC130 Airstrike and Living World villages

- Added the local **Thunder Buddies AC130 Airstrike** edition with studio branding in Mod Manager, the tool hotbar, and in-game options. The copy is independent of the Steam subscription. [Setup and credits](mods/thunder_buddies_ac130_airstrike/README.md)
- Verified in Teardown 2.2.0 single-player that the local radio appears in the hotbar, opens the overhead gun camera, and switches from 25 mm to 40 mm with the keyboard.
- Updated the pack's Living World installer to 0.6.22-alpha. **Sokol Village**, **Sosnowo Village**, and **Siberian Village** are standalone single-player worksites with 29 total work orders. The Sokol adapter also updates the debris cleanup callback. [Map setup and downloads](living-world/README.md#map-downloads)

## Living World 0.6.21-alpha and Admin Tools 27 · Pause menu

- Restored **Pause → Spawn** on single-player Living World worksites, with access to Teardown's native vehicle and Workshop catalog.
- Removed the added **Spawn vehicles** pause shortcut and aircraft category from Demolition Crew multiplayer. The host's existing Game Master browser still opens with **F8 → P** or **LT + R3 → View**.
- Published both updates as Unlisted. [Living World](https://steamcommunity.com/sharedfiles/filedetails/?id=3848442434) · [Admin Tools](https://steamcommunity.com/sharedfiles/filedetails/?id=3847478543)

## Admin Tools 26 · Spawn vehicles

- Added **Spawn vehicles** to the Demolition Crew host's pause menu. It opens the Game Master browser for stock vehicles and enabled Crew machinery after worksite setup.
- Added a **Helicopters** category for the two UH-60 Black Hawk and two CH-47 Chinook variants. Each aircraft pack appears when its Workshop mod is enabled in the lobby.
- Published the Admin Tools update as Unlisted. [Steam Workshop](https://steamcommunity.com/sharedfiles/filedetails/?id=3847478543)

## Optional Black Hawk and realistic helicopters

- Installed the original Workshop subscriptions and documented the Spawn paths and keyboard controls.
- Teardown 2.2.0 spawned the Black UH-60 in a private Oak Street multiplayer sandbox with the host only. The Global mods selector and Spawn browser both showed the Black Hawk. The older realistic helicopter pack was absent from those multiplayer controls.
- The older pack's MH-60 spawned in the built-in Basic single-player sandbox. Takeoff, landing, guest synchronization, and controller flight were not verified.

## Moonrise District launcher

- The single-player Living World edition opens quietly with **Worksite** and **Sky & sound** tabs in the lower right. Choose the city detail, hotel furnishings, or one of six skies. Worksite music is off by default.
- Verified the installed Lite layout in Teardown with Snow selected and the soundtrack layer off. The launcher tests also cover Full and the remaining options.

## Optional Chinook

- Documented the Workshop subscription, multiplayer setup, and keyboard flight controls for Wake's CH-47 on Oak Street.

## Opt-in tool loadouts

- Living World 0.6.20-alpha starts with the sledgehammer. Enable each extra tool individually.
- Demolition Crew 41 applies its tool restrictions at worksite startup. The sledgehammer still unlocks by default after rules acceptance and machine assignment. Other tools require the host's **Allow** setting.
- Admin Tools 25 uses the sledgehammer as its default when it controls the inventory. Teardown's **No Game Mode** sandbox restores the stock tools every frame. Select **Thunder Buddies Demolition Crew** for the multiplayer loadout.

## Tool selection and map setup

- Demolition Crew 40 and Admin Tools 24 keep the selected tool stable after a loadout change. Allowing an empty Blowtorch for the first time supplies its standard starter fuel.
- Crew briefing, Fleet, career HUD, and Supervisor controls start after the host enters the worksite. Standalone single-player loadouts belong to Living World.
- Living World 0.6.19-alpha uses the same one-time tool selection and starter fuel behavior in the single-player Fieldbook.

## Moonrise District

- Living World 0.6.18-alpha adds the branded Moonrise worksite and four contracts across the Full and Lite layouts.
- Demolition Crew recognizes both of the original Workshop sandbox scenes and gives them a shared four-property crew ledger.
- Demolition Crew 39 and the Living World map adapter remove the Steam rating banner from the Metro welcome props in both sandbox layouts.

## v62

- Demolition Crew 37 uses separate boom and stick speeds on the PC-450 and PC-375. Released controls hold joint position, and the PC-375 drives both bucket hinges.
- **Z / X** and **D-pad Left / Right** open and close buckets and claws. Hold **R3** with **D-pad Left / Right** to rotate the PC-350-B claw. The cab HUD and Fieldbook show the controls.

## v61

- Demolition Crew 36 includes the Compact and Armored Dozers in Dispatch. The Komatsu D155A keeps its own listing and shows when the site cannot load its original Workshop prefab.
- Admin Tools 23 can place both dozers from the active Demolition Crew mode when the standalone pack is absent.

## v60

- Admin Tools 22 lists the Vehicle Browser shortcut in the Game Master camera HUD and in Controller settings. The HUD shows View on Xbox and P on keyboard.
- A physical Xbox View press opened the Vehicle Browser during the host's multiplayer test in Frustrum. [Verification record](docs/oak-street-verification.md)

## v59

- Admin Tools 21 assigns the Xbox View button to the host's vehicle browser while the Game Master camera is active. View also brings the browser back from placement. The on-screen prompts show the new button.

## v58

- Admin Tools 20 adds a host-only vehicle browser to F8 Game Master with stock cars, trucks, heavy equipment, and enabled fleet packs. The host can click the placement location from the free camera, rotate a vehicle, or remove the latest unoccupied placement. The footprint changes color on obstructed ground and checks the actual geometry above the road.
- Demolition Crew 35 runs the usual excavator controls on eligible machinery placed by Game Master. Crew assignments and fleet reservations use the existing Fieldbook.

## v57

- Demolition Crew 34 starts the multiplayer clock at Day 1, 07:00 in every new lobby. The host's career save continues tracking the crew wallet and work orders.

## v56

- Admin Tools 17 restores host access on multiplayer startup. F8 toggles Game Master, F9 opens the Site Supervisor panel, and F7 releases an active escort.

## v55

- Demolition Crew 33 includes proximity chat. Enter opens the composer in the upper left. New messages show the sender's name and fade after nine seconds. This build corrects the Lua module scope error found in the first Workshop upload.
- Players see a six-second notification when another player joins. The bundled chat keeps the existing range, mute, and voice companion behavior. Leave the standalone chat mod unchecked in the Crew lobby to use the new layout.

## v54

- Living World 0.6.17-alpha adds individual On, Off, and Default switches under **Fieldbook → Tools & weapons**. Changes apply for the current single-player run.
- Ironridge's updated adapter hands tool control to the Fieldbook and keeps the sledgehammer-only default. [Verification record](living-world/DEVELOPMENT_STATUS.md)

## v53

- Living World 0.6.16-alpha and Admin Tools 16 fix the Xbox camera descent latch in Survey Camera and Game Master. Releasing B stops button-driven descent, including while moving the stick. Toggle-only input uses a short step per tap.
- Updated the Workshop descriptions to explain the Thunder Buddies gameplay and controls. The distributed notices and setup guides carry asset credits and dependencies.
- Added the Unlisted [Living World runtime](https://steamcommunity.com/sharedfiles/filedetails/?id=3848442434) to Steam Workshop. The [map ZIPs and installers](living-world/README.md#map-downloads) are available separately.

## v52

- Demolition Crew 31 adds the Xbox-navigable Crew Fieldbook, including Work log, Fleet, and a live crew leaderboard visible to every player. The board tracks assignments, equipment in use, and standing voxels cleared per assignee this session.
- The multiplayer Survey camera routes through the existing host-only Game Master controls in Admin Tools. Nearby worker labels show their assignment and machine.
- Admin Tools 15 adds session-wide Allow, Block, and Default controls for individual registered tools and weapons. Changes apply during play and to joining players.

## v51

- Living World 0.6.15-alpha fixes Xbox D-pad focus across Fieldbook pages. Up and Down highlight sidebar entries, and A opens the highlighted page.

## v50

- Living World 0.6.14-alpha moves the Fieldbook shortcut to a right-stick click (**R3**) to resolve the aerial map conflict.

## v49

- Living World 0.6.13-alpha adds the Xbox View shortcut, D-pad navigation, and controller text entry to the single-player Fieldbook. Jobs and contacts now support paging.

## v48

- Living World 0.6.12-alpha adds the Komatsu D155A to Equipment dispatch. The PC-450, PC-375, and PC-350-B passed an eight-second hold under load and full attachment cycles on Ironridge. [Test record](living-world/DEVELOPMENT_STATUS.md#0612-alpha--ironridge-fleet).

## v47

- Living World 0.6.11-alpha adds Ironridge Correctional Center with four demolition sites and its own editable ZIP. Inmate groups, traffic, and facility lights are configurable at startup.
- Ironridge limits tools to the sledgehammer and the Fieldbook fleet. The sandbox Spawn and Creative menus are off.
- Living World excavators hold their position when controls are released. The PC-450 and PC-375 use separate stick speeds, and both PC-375 bucket jaws respond to the controls. [Test record](living-world/DEVELOPMENT_STATUS.md#0611-alpha--ironridge-correctional-center).
- Crosswind Expressway and Riverside Quarter use their branded names in the mod listing, launcher, and playable scene files. Existing careers keep their signed orders.

## v46

- Living World 0.6.10-alpha adds Crosswind Expressway and Riverside Quarter as separate single-player maps. The installer registers four roadside work sites and six apartment blocks and uses the existing Fieldbook and fleet.
- Added editable ZIPs for all nine maps and a combined Windows pack. [Downloads and dependencies](living-world/README.md#map-downloads).
- Retired the Connected Region builder after the stutter comparison. The original standalone editions and career saves remain available.
- Both maps reached street level in Teardown. Crosswind Expressway delivered a PC-350-B, and Riverside Quarter opened the East block corner work order. [Test record](living-world/DEVELOPMENT_STATUS.md#0610-alpha--standalone-highway-and-town).

## v45

- Living World 0.6.9-alpha adds a Connected Region site setup switch for AI traffic and pedestrians. It defaults to Off for a performance baseline.

## v44

- Living World 0.6.8-alpha introduces the Connected Region as a small town in Mod Manager and site setup. The area includes tree-lined Oak Street, Grandma's quiet neighborhood, and the furnished Acacia towers.
- The single-player Connected Region passed full sedan drives in both directions through all three districts. See the [test record](living-world/DEVELOPMENT_STATUS.md#connected-region-live-retest).

## v43

- Living World 0.6.7-alpha connects Oak Street, Acacia Apartments, and Grandma's House & Property One by road in one single-player level. The local assembler uses the installed furnished editions and adds road surfaces and embankments between them.

## v42

- Living World 0.6.6-alpha adds a local single-player pilot that assembles Oak Street, Grandma's House & Property One, and Acacia Apartments into one level from their installed career editions.
- The original terrain, roads, furnishings, and binary assets stay intact. The setup screen applies one original lighting preset across the level, and Fieldbook district travel reaches each original spawn without a reload.

## v41

- Living World 0.6.5-alpha adds local career launchers for Acacia Apartments and The Soviet Yard. Both have live flyovers, map-specific settings, and work orders for existing structures. The houses launcher now identifies Grandma's House by name.
- Demolition Crew 30 adds Acacia Apartments and the original Soviet Yard [MP] Workshop edition to the shared career. The Oak Street [MP] work orders keep their existing IDs and save data.
- Published Demolition Crew 30 to the existing Unlisted Workshop item and verified the downloaded copy against the release files.

## v40

- Added Living World 0.6.4-alpha and five live map launchers to the GitHub pack. The local installer uses the original Workshop subscriptions, and Fernway City and Downtown keep their original terrain generators in setup.
- Demolition Crew 29 adds a shared career ledger and the Living World work-order UI to Oak Street [MP]. The host saves the company clock, wallet, reputation, and orders. Crew members can sign, demolish, and collect on the same contract.

## v39

- Dynamic Weather 12 and Fire Overhaul move their pause shortcuts into Fieldbook > City settings on Living World career maps. Other maps still offer the shortcuts in the native pause menu, and F10 and the Fire Overhaul key binding still open the mods.
- Opened both settings panels from Fieldbook in Oak Street single-player at 1920 × 1080. The Dynamic Weather Lua regression suite passed, and the Fire Overhaul menu compiled.

## v38

- Demolition Crew 28 uses the lobby's configured player limit for Dispatch and server-side vehicle requests. A 12-player lobby has 12 fleet slots and a 6-player lobby has 6, including when only the host is connected. Each worker can hold one machine.

## v37

- Dynamic Weather 11 adds a host-only **Sky & Time** page in F10 with eight weather choices, dawn through night presets, a custom 24-hour time, and independent atmospheric fog controls.
- **Extra Clear** removes distance fog and sun haze with Auto fog. **Fog Off** works independently of the sky. **Reset to map** restores the original environment.
- Timed storms and Wildfire take over while active and return to the host's selected conditions when they end. The host can prepare the next conditions while an event is running.

## v36

- Admin Tools 14 reduces the host's Site Supervisor HUD from 392 × 236 to 324 × 68. The active view and shortcuts fit on two lines. The camera guide and assistance card also take up less space.

## v35

- Admin Tools 13 gives each Site Supervisor shortcut its own row with a description and a centered keycap. The host can tell whether an escort is active at a glance. The camera guide and assistance countdown use separate cards with aligned text. The HUD hides on Oak Street's property setup screen.
- Demolition Crew 27 tells Admin Tools when a Crew panel is open so the Supervisor HUD clears the screen and returns when the panel closes.

## v34

- Admin Tools 12 gives the host a branded Site Supervisor HUD with keyboard and controller shortcut cards, Field, Camera, and Orbit status, and a cue when an escort can be released.
- The Game Master control guide shows live speed or orbit distance below the HUD. Assistance requests show the requester and a five-second countdown. The F9 admin panel uses the same studio mark, and admin notices sit in a compact card clear of Equipment Dispatch.

## v33

- Dynamic Weather 10 adds EF0–EF5 tornado presets and lets the host change the category while a tornado is running. Category affects funnel size, structural damage, debris lift, and the number of power lines that can snap.
- The tornado has two twisting cloud bands, a broad cloud cap, and a rotating dust skirt. It can sever Oak Street's overhead wires as it moves past them. The HUD shows the category and counts structural breaks and line snaps.

## v32

- Dynamic Weather 9 sends the tornado in the direction the host is facing. It tears through nearby roofs and walls, then lifts the detached debris. Intensity controls how wide and destructive the funnel is.
- All five weather bulletins now use an original radio cue with two distinct tones, a short squelch, and radio-filtered speech.
- Admin Tools 11 restores the equipped tool after F8 when the game mode still allows it. The camera only clears the vehicle state if the host actually enters a vehicle.

## v31

- Dynamic Weather 8 replaces all five weather bulletins with newly voiced Thunder Buddies recordings. Voice and chime are mastered together at roughly −14 LUFS, and game playback uses full UI volume.

## v30

- Dynamic Weather 7 prioritizes combustible building surfaces over foliage when it starts and spreads a Wildfire. The HUD counts confirmed ignitions on structure-shaped fuel separately.
- Each weather event plays a Thunder Buddies National Weather Broadcast with an original chime, spoken guidance, and a matching caption.
- **F10 → Fire Settings → Wildfire duration** saves a custom time from 0:30 to 60:00 for manual and automatic Wildfire.
- Admin Tools 10 restores walking, jumping, and interaction when the host exits the F8 camera, along with the previous flight and god-mode settings.

## v29

- Dynamic Weather 6 retries each failed ignition at validated points on the same burnable voxel face before moving to a different area. Retries honor the existing fire limit and skip fuel that has been removed or is underwater.

## v28

- Dynamic Weather 5 searches for fuel around the host, verifies native ignitions, and retries failed attempts across new surfaces. Severe Wildfire starts up to eight separate fire fronts, with wind-biased spread and smoke near active fires.
- Added **Auto Wildfire** to let the host include Severe Wildfire in **Auto cycle**. The setting starts off in each session.
- Spread distance and reaction time now default to Auto by intensity. Custom slider values, fire limits, and the original High preset remain available.

## v27

- Dynamic Weather 4 keeps **Wildfire settings** hidden in Dispatch until the host selects **Show Dispatch shortcut** in **F10 → Fire Settings**. The host can hide it again from the same screen. Guests have no Dispatch shortcut, even when the host shows it.

## v26

- Added a host-only **Wildfire settings** button to Equipment Dispatch when Dynamic Weather 3 is loaded. It opens the existing Fire Spread panel and selects Wildfire in Weather Control.
- Added the wildfire controls to the session briefing. The host sees the path to settings. Crew members see how wildfire spread is managed during the session.

## v25

- Rebuilt the first-join briefing as a split layout with the full Thunder Buddies Studios logo, excavation photography, and a high-contrast worksite briefing.
- Replaced the mode-style cards with **Included in this session**. Equipment, supervision, weather, and communications reflect the packages enabled in the lobby.
- Kept the early beta restart notice, site rules acknowledgement, and Discord invite for progress updates and bug reports.

## v24

- Added a first-join early beta notice ahead of site rules. It lists the studio's modes, equipment, admin tools, weather, and voice features, explains that sessions may restart for testing, and links to the Discord for updates and bug reports. Reopen it from Dispatch using **Beta notice**.
- Wildfire checks the surface the host aimed at first, then searches nearby terrain for fuel. The event HUD confirms an ignition only after finding a native Teardown fire at that location.
- Added **Fire Settings → Fire Spread**, with the seven controls, ranges, default values, and recovered High spread values from ThiccSmoke & ThiccFire v9. The server uses the settings for Wildfire and restores the level's native limits after the event.
- Packaged the complete fire, smoke, particle, wind, and material menus as **Thunder Buddies Fire Overhaul** for single-player. Added a branded cover and menu, separate saved presets, and native Teardown glass-break audio.
- Verified native Wildfire ignition in Frustrum and private Oak Street, and checked the beta notice and full Fire Overhaul menu in Teardown. [Test record](docs/oak-street-verification.md)

## v23

- Split the Municipal and Pickup Plows into Thunder Buddies Plows. Added the Compact Dozer and heavy Armored Dozer in Thunder Buddies Bulldozers. Each pack provides its own blade controls and Sandbox Spawn entries.
- Organized Equipment Dispatch into Excavators, Bulldozers, and Plows tabs. Added credited dozer reference photography and a Keybinds button with keyboard, mouse, and default controller controls.
- Added live lobby, companion, and voice room and microphone checks to the proximity voice page. The progress line updates when the companion becomes ready or voice is disabled.
- Fixed an excavator input overlap where a modified mouse click could move the arm and its attachment at the same time.
- Recorded the private Oak Street checks for all four vehicles and the connection line with Comms minimized. [Test record](docs/oak-street-verification.md)

## v22

- Published Thunder Buddies - Dynamic Weather as an independent Unlisted Workshop item and enabled its multiplayer package metadata.
- Applied the supplied Thunder Buddies Studios logo to the Steam and Teardown previews for Dynamic Weather, Demolition Crew, Admin Tools, and Excavators MP. Weather uses a screenshot captured in Frustrum.
- Added a confirmed connection screen under **K → Proximity voice** when Thunder Buddies Comms 0.5.23 reports a live voice room and microphone. The setup guide returns when the connection expires.
- Recorded the private Oak Street host checks and the remaining two-player checks. [Test record](docs/oak-street-verification.md)

## v21

- Added real, credited photographs to the Municipal Plow and Pickup Plow profiles and thumbnails in Equipment Dispatch.
- Updated the in-game proximity guide for the companion's Open mic and Push to talk settings.
- Added the separate Dynamic Weather mod. Hosts can start five weather events, set duration and intensity, rotate storms automatically, or restore the map's original weather.
- Added weather installation, control, and event documentation.

## v20

- Rebuilt the crawler, municipal, and pickup blades to move on the vehicle chassis.
- Added winter setup instructions for Oak Street.

## v19

- Changed blade motor strength and added requested-position and damage readouts.

## v18

- Added Crawler Dozer, Municipal Plow and Pickup Plow to Equipment Dispatch.
- Published the original Crew, admin, and construction scripts under Thunder Buddies Attribution License 1.0.
- Linked the separate Windows companion release from the in-game setup guide.
