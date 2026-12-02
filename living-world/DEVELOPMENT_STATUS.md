## 0.6.23-alpha · Village list

- Checked Teardown 2.2.0 Mod Manager after removing the local Siberian Village folder. Sokol Village and Sosnowo Village still appeared under Local files.
- The Lua runtime, launcher, and building checks passed, including a save round-trip with an older Siberian work order.

## 0.6.22-alpha · Village editions

- The installer built the three local editions from Steam Workshop downloads. SHA-256 hashes matched for all 1,630 copied voxel assets. The stock layouts and buildings were preserved.
- The Lua checks cover all launcher choices, work order indexing and save reload for the three village adapters, and native Spawn access in their career scenes.
- The first Sokol launch showed a legacy debris script error. The adapter now changes its callback to the supported server context.

## 0.6.21-alpha · Single-player Spawn

- Reproduced the missing **Spawn** button in the single-player Moonrise District Lite worksite with Teardown 2.2.0 carrying over the Demolition Crew game-mode selection.
- The installed update restored **Pause → Spawn** on the same worksite. With mouse and keyboard, the UH-60 Black Hawk, CH-47 and Spawnable Realistic Helicopters packs appeared. The Black Hawk was placed on the map. Flight was outside this check.
- The scripted runtime check covers the Moonrise and Ironridge worksites, the setup screen, an original Workshop map and multiplayer. The existing tests cover supported map and scene resolution, the Fieldbook and the opt-in tool controls.
- Steam accepted the Unlisted update. [Living World Workshop item](https://steamcommunity.com/sharedfiles/filedetails/?id=3848442434)

## Moonrise District launcher

- In Teardown 2.2.0, the local Moonrise edition opened with **Worksite** and **Sky & sound** in the lower-right setup panel. The setup scene uses only the branded launcher script and has no map music source.
- Switched tabs with the mouse, picked Snow, and entered the Lite worksite with furnishings on and music off. The city showed falling snow and the Living World career HUD. The game log recorded `BeforeLite.xml` with `rooms_lotus` and `A_SNOW`, and omitted `AB_SOUND`.
- All nine Lua suites passed. The launcher test covers Full and Lite with each starting sky and with and without the optional layers. The installer distributes the launcher with the local map edition.

## 0.6.20-alpha · Opt-in loadout

- On the installed Acacia Apartments map in Teardown 2.2.0, the hotbar started with only the sledgehammer. Turning on the Blowtorch added slot 2 and supplied 20 fuel. Returning it to Default removed it and equipped the sledgehammer.
- The Lua test covered starting loadouts, one-tool overrides, late tool registration, restoring the restriction, and preserving ammo across all eleven map adapters and their tested variants.

## 0.6.19-alpha · Tool selection and map setup

- On Teardown 2.2.0, Grandma's House & Property One displayed its site options during the aerial flyover without the career HUD or Fieldbook. F6 left the setup screen clear. After entering the worksite, F6 opened the Fieldbook and the Blowtorch appeared and stayed selected in slot 2 after switching Off and On.
- Scripted checks cover the eleven local launcher paths, direct-load layouts, first-time starter fuel, retaining spent fuel, fallback selection, vehicle deferral, and separating the single-player and multiplayer loadouts.
- Steam accepted the Unlisted runtime update. [Living World Workshop item](https://steamcommunity.com/sharedfiles/filedetails/?id=3848442434)

## 0.6.18-alpha · Moonrise District

- Steam Workshop map 3380825756 supplied the original Full and Lite sandbox scenes. Both builds retain the existing city geometry and share four property IDs for the metro entrance, waterfront cafes, and two office buildings.
- Teardown 2.2.0 opened the branded launcher and both sandbox layouts. The Lite Work log reported four properties and loaded the existing test career balance. The Full retest spawned on the street and showed one map-return control in Pause.
- Runtime, setup, save round-trip, and existing tool tests passed, including simulated Xbox input. Live testing used mouse and keyboard. No demolition or payout was performed against the existing test career.
- Both installed sandbox scenes were checked after removing the three rating-banner descriptions from each. Steam accepted the Unlisted Living World runtime update. The map adapter is supplied through the installer. [Living World Workshop item](https://steamcommunity.com/sharedfiles/filedetails/?id=3848442434)

## 0.6.17-alpha · Single-player tool controls

- The Lua checks exercise tool availability and restoration across all ten local map editions, including the normal loadout, Ironridge's sledgehammer default, and tools registered after loading.
- The Fieldbook test drives Xbox D-pad focus from the sidebar through the individual switches and uses A to disable the tool. It also checks paging, On, and Default through the UI.
- On a live Ironridge restart, the local build enabled the extinguisher, let the player equip it, disabled it while equipped, and returned to the sledgehammer. Default restored Ironridge's original setting. Xbox input for this page was tested in simulation.
- Teardown confirmed the update to the existing [Unlisted Workshop item](https://steamcommunity.com/sharedfiles/filedetails/?id=3848442434).

## 0.6.16-alpha · Survey Camera descent

- The installed Xbox player profile maps B to the latched crouch action. The camera now reads the mapped physical button when it is reported. A profile that exposes only the toggle makes one bounded step per tap.
- Automated checks covered B release with crouch latched for 40 further frames, the toggle-only fallback, a remapped button, and keyboard Ctrl release. The shared runtime and all ten launcher configurations passed. The local Survey Camera files matched the release source after installation. Physical Xbox verification is pending.

## 0.6.15-alpha · Fieldbook D-pad

- An Xbox controller opened the Fieldbook on Ironridge with R3 in 0.6.14-alpha. The player reported that D-pad focus did not move through the sidebar as intended.
- The navigation tests now draw the Fieldbook and drive the production focus logic through Work log, People, Fleet, Careers, and City settings. They verify that A opens Fleet and that highlighting alone leaves the current page open. The tests cover menu and gameplay input actions.
- The follow-up physical Xbox controller check on Ironridge confirmed that D-pad Down moved the blue outline from Work log through People to Fleet and A opened Equipment dispatch.

## 0.6.14-alpha · Fieldbook shortcut

- A physical Xbox controller check showed that **View** activated the native aerial map before the Fieldbook shortcut could handle it. The Fieldbook now uses **R3**, with separate checks for gameplay and menu input. **LT + R3** remains the Survey camera shortcut.
- The controller suite checks that the Fieldbook ignores View, preserves the Survey camera chord, and recognizes the installed Xbox profile’s right-stick actions. All ten map launchers passed.

## 0.6.13-alpha · Fieldbook controller

- Reloaded Ironridge in Teardown 2.2.0. F6 opened and closed the Fieldbook, and mouse selection reached Fleet and City settings.
- Checked the installed Xbox profile for the View button’s Map binding and the D-pad and A/B menu bindings. Simulated controller checks exercised opening, page selection, starting a career, dispatch and return, custom time, editor cancellation, contacts and jobs beyond the first page, counteroffers, dialogue, confirmation, and property orders.
- The launcher matrix passed for all ten maps. The physical check surfaced the View conflict fixed in 0.6.14-alpha.

## 0.6.12-alpha · Ironridge fleet

The three excavators were dispatched on Ironridge in Teardown 2.2.0, using the production fleet controller and scripted key states. The test applied a continuous downward load equal to half the measured weight of each moving attachment throughout lifting, holding, cycling the tool, and lowering. The player was seated in the driver's position for each cycle.

| Machine | Lift under load | Largest drop during eight-second hold | Attachment range in each direction |
| --- | ---: | ---: | ---: |
| PC-450 high-reach bucket | 3.736 m | 0.035 m | 100% |
| PC-375 demolition bucket | 2.646 m | 0.039 m | 100% on both joints |
| PC-350-B rotating claw | 6.787 m | 0.009 m | 100% |

The D155A prototype moved its cylinders without lifting the blade. The shipped controller moves the two blade pivots and leaves the cylinders to follow the linkage. On Ironridge the blade traveled 0.416 m between raised and lowered positions, with no measurable drop during the 2.25-second raised hold. Both pivots reached -9.5° raised and -0.5° lowered. The native test used scripted mouse raise and controller lower actions with the driver seated.

## 0.6.11-alpha · Ironridge Correctional Center

- Teardown 2.2.0 loaded the branded setup and the full complex with `building` and the default performance settings. F6 opened the Ironridge Fieldbook. Dispatch delivered and returned the PC-350-B excavator. The controller interact prompt appeared at the intake walls.
- Scene checks found four distinct work-order targets. The nameplate tool generated three Ironridge signs with the source placement, palette, and lower lettering. The adapter removes known missing source references and retains the scanner geometry.
- Reloaded Ironridge and confirmed the entrance sign in game. Pressing 3 and 6 left only Sledge in the tool selector. The pause menu retained Fieldbook and dropped Spawn and Creative.
- Automated fleet checks covered position hold after releasing the controls, the PC-450 and PC-375 stick speeds, both PC-375 bucket jaws, claw controls, and menu and vehicle exit handling. A sustained lift under load and a complete demolition and payout remain unverified in game.
- The installed Crosswind Expressway and Riverside Quarter editions upgraded from the older scene filenames. Automated checks covered all ten launchers, Ironridge lot persistence, and compatibility with both older scene names.

## 0.6.10-alpha · Standalone highway and town

- Connected Region was removed from the local Mod Manager after the driving comparison. The seven earlier standalone editions still have their original entry files. Legacy region lot coordinates remain readable in existing careers.
- Both new editions loaded from **Mod Manager → Local files → Play → No Game Mode** in Teardown. Both showed the live aerial setup and reached street level.
- Crosswind Expressway loaded with **Clear daylight** and **Extra vehicles** off. F6 opened the Fieldbook, and Equipment dispatch delivered a PC-350-B. Riverside Quarter loaded with the map's original lighting. The walk-up prompt for **East block · Corner** opened its work order with **E**. The live checks preceded the display-name update.
- Scene checks confirmed four distinct expressway lots, six Riverside Quarter lots, the three terrain generators in the town preview, and all directly referenced local assets in both playable scenes and launchers. Automated checks covered every launcher and saved orders on both new maps. A live demolition and payout, the controller prompts, and long driving performance remain unverified.

## Living World 0.6.9-alpha

Rebuilt the Connected Region and verified that the new setting is Off by default and adds the street-life layer only when On. The single layer group contains the Oak Street ambient traffic and pedestrian script. A canonical XML comparison confirmed that unwrapping the group restores the previous scene exactly. The six Lua suites passed, including the launcher selection matrix for all eight map configurations. The paused play session was preserved. Live performance with each option is pending.

## Living World 0.6.8-alpha

Rebuilt the Connected Region and checked the Mod Manager description and launcher copy against the generated files. All eight launcher configurations passed their map and layer checks. The assembled scene matched the installed 0.6.7-alpha scene after XML canonicalization, and the pavement script and map credits matched by SHA-256. The 0.6.7-alpha entry records the in-game road tests.

### Connected Region live retest

On November 29, 2026, opened the installed map from Teardown's Mod Manager with keyboard and mouse and confirmed the revised listing and site setup in game. Entered single-player at Oak Street with the default town lighting. Scripted sedans each drove about 577 m in one loaded scene, crossing both connectors and the main road through Oak Street.

| Drive | Result |
| --- | --- |
| Acacia Apartments through Oak Street to Grandma's House | Finished at 100% displayed vehicle health on the first run |
| Grandma's House through Oak Street to Acacia Apartments | Finished at 100% displayed vehicle health on a single-sedan rerun |

An ambient wagon blocked the first westbound test sedan. Ambient vehicles were also visible during the rerun. The four lane traces sampled 9,444 points at 25 cm intervals, including 1,712 on the Acacia connector and 2,720 on the Grandma's House connector. Both connectors passed their join and center-stripe checks. At four sample positions on the existing Oak Street pavement, a vertical ray reached the lower ground. Follow-up probes found pavement 2.5 cm to either side of each position. Both sedans crossed the Oak Street section successfully on the completed drives.

The installed scene was restored byte for byte after the test. Teardown returned to the Mod Manager with Connected Region selected.

## Living World 0.6.7-alpha

Verified the Connected Region in Teardown 2.2.0 at 1920 × 1080 with Oak Street lighting. The game loaded at Oak Street, and the live Fieldbook reached Acacia Apartments and Grandma's House using their original district-relative arrival points.

| Road | Length | Surface checks | Sedan crossings |
| --- | ---: | ---: | --- |
| Oak Street to Acacia Apartments | 97 m | 1,712 samples | Both directions at 100% vehicle health |
| Oak Street to Grandma's House | 160 m | 2,720 samples | Both directions at 100% vehicle health |

The in-game test sampled both lanes and both pavement joins every 25 cm and checked the center stripe's voxel material. The load trials took roughly 46–48 seconds. One gameplay memory sample was about 7.2 GiB resident. This was a short single-player driving trial with sedans.

All 523 copied binary assets matched the three installed source editions. The runtime compiled and the six Lua suites passed. The older Oak Street vehicle sound warnings still appeared.

## Living World 0.6.6-alpha

The merged-region pilot opened in Teardown 2.2.0 at 1920 × 1080. Tested the Oak Street starting point and original sky with the sledge selected. Travel placed the player at Acacia Apartments and Grandma's House in the same loaded scene. The initial scene load took about 45 seconds on the test PC.

- Compared 523 copied binary assets with the installed source editions by SHA-256. All matched. Checked all 222 distinct direct local asset references in the assembled scene.
- The six Lua suites passed, including the launcher selections and the property signing coordinate round trip between standalone and merged scenes.
- Three districts share one selected lighting preset. District travel crosses the original terrain boundaries. The pilot covers single-player. Interiors and original scripts are included. A full live test of elevators, destruction, and payouts in each district is pending.
- The engine repeated the original Oak Street vehicle sound warnings during loading.

## Living World 0.6.5-alpha

Tested in Teardown 2.2.0 at 1920 × 1080. Both new maps opened their flyover and site setup, loaded into gameplay, and showed their map names in F6 Fieldbook.

| Edition | Live check |
| --- | --- |
| Acacia Apartments | Closed the brick tower in setup and entered with the wood and cladding towers furnished. The original scene had one broken elevator motor path, which the installer now points to the supplied asset. Elevator operation still needs a dedicated play test. |
| The Soviet Yard | Chose Lite and entered the furnished station interior. Initial level load took about 42 seconds and the original vehicle scripts reported missing assets. Parked vehicles are now a separate setting, off by default. |
| Grandma's House & Property One | The local edition and in-menu name identify Grandma's House. Existing scene and lot IDs are unchanged. |

The runtime compiled, and all career, building, camera, and launcher checks passed. The installer tags three Acacia towers and two Soviet Yard apartment blocks. Full demolition and collection on the two new editions still need live play tests.

## Living World 0.6.4-alpha

Verified locally in Teardown 2.2.0 at 1920×1080.

| Edition | Launch settings flyover |
| --- | --- |
| Oak Street | The orbit starts on the settings screen, with moving street traffic. A saved career displayed the day, clock and wallet during play after a restart. The pause buttons fit in the in-game menu. |
| Downtown | The orbit shows the streets, courtyard and construction block. The preview includes the map's original terrain generator. |
| Fernway City | The orbit clears the towers and shows the roads and sidewalks from above. After entering the worksite, the player walked along the solid sidewalk by Lot 35 and traffic drove on the street. |
| Semi-Realistic Destructible Houses | The daylight preview shows both houses, the road and surrounding terrain. |
| Voxel Plaza | The orbit starts on the settings screen. Pausing it exposes the Resume flyover button. |

The local installers generate the previews from subscribed maps. The release contains the launcher, career scripts and installers.

# Development status

## 0.6.3-alpha

- Verified the client HUD with a saved career, including a day rollover and a wallet change. Checked the keyboard and controller prompts before selecting a career and verified that the HUD stays off the site-setup screen. The local runtime and Lua suites passed. Restarted Oak Street at 1920 × 1080 and loaded the existing career live. The compact HUD showed the day, ticking clock, and $2,725 wallet.

## 0.6.2-alpha

- Reopened Oak Street in single-player at 1920 × 1080. The aerial camera started automatically behind Site setup. Opened Furnishings while it moved, paused the view, changed 15 Oak St. to Unfurnished, reset it, and resumed the flyover. Traffic and pedestrians were visible in the preview. Enter worksite loaded at street level.
- After a fresh reload, Teardown's five built-in pause-bar buttons and Fieldbook all fit at 1920 × 1080 with full labels. Opened Fieldbook from the bar and verified that both Weather events and Fire Overhaul opened from City settings. F6 also returned to Fieldbook after closing Weather Control.
- The installed Oak Street career scene retains 12 tagged properties. Its preview contains only the setup and street-life scripts. The original menu script is preserved for historical variants. The Lua, launcher, installer syntax, and Dynamic Weather regression checks passed.

## 0.6.1-alpha

- Verified the compact launcher at 1920 × 1080 in Oak Street, Semi-Realistic Destructible Houses, Fernway City, Downtown, and Voxel Plaza. Tested the twelve Oak Street furnishing controls for fit, toggled 15 Oak St., and opened the ten-option Voxel Plaza preset grid and returned with Back.
- Verified the Oak Street flyover plays once per load, returns the player to the street automatically, and supports skipping with Space. Four pedestrians spawned, and the sedan and wagon passed in opposing directions during the in-game route check. Residents use short outdoor walking routes. Traffic stays on the main road and uses local obstacle checks.
- Installed the same launcher assets on all five editions. A fresh Oak Street staging build verified scene tags and both local traffic prefabs. Lua and map-layer tests passed, including both Oak Street options enabled and each option enabled independently. Physical controller input and long-running traffic after major demolition remain unverified.

## 0.6.0-alpha

- Started all five local career editions in Teardown 2.2.0 at 1920 × 1080. The first pass checked the shared startup layout, studio mark, previews, map settings, reset, entry and native return to Mod Manager.
- Fernway Full City loaded in rainy-night conditions with visible rain and wet streets. Downtown Lite loaded its winter scene with snowfall. Voxel Plaza's Reset restored Furnished, and the Night visit showed furnished rooms. The **E** prompt opened contracts at Fernway Lot 35, Downtown Lot 2, and Voxel Plaza Lot 9.
- Destructible Houses loaded the fully dynamic scene with Property One and the gas line disabled. The existing test career showed one available property. The Lighter variant launched with both properties enabled and the work log counted two. Oak Street showed wiring enabled by default and all 12 furnishing controls. After changing 15 Oak St. to Unfurnished, the district loaded and the career work log still showed all 12 properties. F8 entered and exited Survey Camera with the sledgehammer restored. The revised Oak Street and Destructible Houses preview images were checked in the launcher.
- Opened the final worksite briefing on all five maps, including the seven Downtown presets and ten Voxel Plaza presets. Both preset lists fit at 1920 × 1080. Oak Street's wiring and individual furnishing switches changed state, the season picker displayed Standard and Winter, Reset settings restored the furnishing default and Enter worksite loaded gameplay. The existing career loaded with 12 lots and all three equipment categories. A municipal plow was delivered in-world and returned. Extra clear and fog Off applied, and Reset to map restored Oak Street's lighting.
- Entered Fernway City in Clear day from the redesigned picker. Pressed E at Lot 35 and opened the work order, loaded the existing career through Choose a career, then reopened the form and compared both offers, prices and required clearance. In Voxel Plaza, the saved Lot 09 work order showed its payout, inspection threshold, and the clearance progress display.
- Automated launch-configuration and Lua checks passed. Installed Downtown Full and Lite scenes share all 28 lot IDs. Teardown reported no controller connected. The demolition and payment loop passed in the Lua suite and still needs a full in-game run. NPC conversations and every preset combination also remain unverified in the final UI.
- Acacia Apartments, The Soviet Yard, Volia City, Depressing Office, and Cedar Crossing still require original map files before their settings can be adapted.

## 0.5.1-alpha

- The installer builds both Semi-Realistic Destructible Houses scenes with matching lot IDs. The original physics launcher and electrical scripts are preserved. The two lots tag structural groups and exclude the top-level terrain, vehicle, furniture, and electrical-system groups.
- The automated map checks cover Downtown, Voxel Plaza, Fernway City, Oak Street, and both Destructible Houses scenes. The installed scenes contain 100 distinct properties. A single career save reloads work orders from Voxel Plaza, Oak Street, and Destructible Houses together.
- The two Destructible Houses scenes each contain 1,112 tagged shapes for Property One and 1,425 for Gram's House. The launcher and the electrical bus script match the Workshop source hashes.
- Live launch, native input, and equipment teardown and collection are pending for Destructible Houses. Acacia Apartments, The Soviet Yard, Volia City, Depressing Office and Cedar Crossing still require local source files for geometry inspection and adapter work. Valve's anonymous downloads failed for all five. The original Cedar Crossing Workshop ID also returned File Not Found from Valve's public metadata endpoint.

## 0.5.0-alpha

- Built the local Oak Street career edition from the installed Workshop copy. Checked 12 tagged properties, 11 in-wall wiring groups and the default wiring selection. The original map launcher XML and switch scripts match the source files by hash.
- Checked that both Voxel Plaza building layers share all 23 lot IDs and keep the three door contracts. The launcher passes the selected building layer and optional Night layer to the level.
- The property HUD uses the same input registry fields and interaction priority as Teardown's native HUD. The automated suite passed, including an Oak Street work order saved alongside an existing Voxel Plaza contract. A fresh map launch and physical controller check for this build remain open.

## 0.4.1-alpha

- Reloaded Voxel Plaza with the clean build after removing a temporary local fixture. The Lot 9 prompt appeared at spawn while looking through the open doorway.
- Opened the photo-led property screen, used **Choose a career**, and reopened the previously signed Lot 9 partial demolition. Teardown showed the saved $5,480 payout, 40% clearance target, and current progress. Checked the layout at 1920 × 1080.
- Automated checks cover direct aim taking precedence, proximity when a foreground prop blocks aim, height filtering, and a saved signing location reachable at ground level after reload. Hardware controller and full native collection checks remain open.
- The visual references were the [Gran Turismo 7 event details screen](https://www.gran-turismo.com/gb/gt7/manual/worldcircuit/02) for reward hierarchy, [Construction Simulator](https://www.construction-simulator.com/en/faq-cs2022.php) for scope selection, [RoadCraft’s mission previews](https://community.focus-entmt.com/focus-entertainment/roadcraft/blogs/159-roadcraft-demo-launches-february-24-for-steam-next-fest) for worksite imagery, and [Game Accessibility Guidelines](https://gameaccessibilityguidelines.com/provide-high-contrast-between-text-ui-and-background/) for readable text and progress indicators.

### Downtown and Fernway City playtest

- Both local editions loaded the same test career with its $2,725 balance. The Work log counted 28 Downtown properties and 35 Fernway City properties. The walk-up panels at Downtown Lot 2 and Fernway City Lot 35 displayed the partial and full scope offers.
- In Downtown, **F6 → City settings** applied Extra Clear, Noon, Night, the custom time 21:30, and the Heavy and Off fog settings. Winter storm reached 10 cm peak depth over 27 m² during the check. Resetting the map and clearing snow restored the map settings and zero accumulation.
- Fernway City applied Extra Clear, Noon, Night, the custom time 22:15, and the Heavy and Off fog settings. The same storm reached 10 cm peak depth over 90 m² before reset and clearing. The Fleet catalog and plow details opened during the storm. F8 entered and exited Survey Camera on both cities.
- **F10 → Sky & Time** applied Rain in Downtown and Overcast, Dusk and Fog Off in Fernway City. Fernway City started a light thunderstorm, showed its warning and countdown, and returned to the pre-event environment when ended. The tornado category selector and Fire Settings opened on both maps.
- F6 and F10 keep separate settings selections. In Fernway City, F6 switched the scene to Night while F10 still labeled its own prior Overcast, 18:30 and Fog Off preset as live. With Fire Overhaul active, Dynamic Weather reported that its native fire limits were suspended. Tornado damage, wildfire spread, and contract payout were outside this playtest.

## 0.4.0-alpha

- Reloaded local Voxel Plaza in Teardown. F6 opened the Fieldbook, the existing test career loaded, and F8 entered and exited Survey Camera with the sledgehammer available afterward.
- Verified 28 generated Downtown building prefabs, 23 Voxel Plaza lot IDs and 35 Fernway City lot IDs in the installed scenes.
- The Lua fixtures exercise the controller chords and camera axes, a nearby building and doorway, target-only damage and collapse, payout collection, and duplicate-payment prevention after save reload. A physical controller pass and a full in-game building demolition and collection remain open.

## 0.3.1-alpha

- Loaded the updated Fieldbook in single-player Voxel Plaza. The new navigation and Fleet thumbnails rendered, and the PC-350-B and Municipal Plow profiles displayed their full-size reference photos and controls.
- In the same session, the original tornado started and stopped via the new shortcut. The large-tornado toggle reported success. F10 opened Dynamic Weather with EF0–EF5 and event durations available.
- The local install contains ten credited Fleet photos. Source and installed files were compared by hash.
- The Voxel Plaza adapter was generated from the installed original script. Local checks found a backing branch or bridge command for all 78 menu actions. A Lua fixture exercised lazy initialization, building and street lighting, sequential wind levels, cinematic state, and pausing.
- Lua tests cover discovery and save migration, bargaining, target-only completion, one-time payment, fog-off behavior, custom time, reset, and capped snowfall. The three city scenes have all nine contract IDs and no obsolete protection tags.
- On the preceding local 0.3.0-alpha build, Fernway showed active snowfall and reached 30 cm peak accumulation with 279 m² covered. Compact excavator dispatch and return were checked there. A player-driven blade clearing pass remains unverified.

## 0.2.0-alpha verified in Teardown 2.2.0

- All three local Thunder Buddies city editions appeared in Mod Manager, launched into their playable scenes, and loaded the same test career. **Visit property** placed the player near the named property owner in each city.
- In Voxel Plaza, **B** stopped opening the old overlay. **F6** opened the new settings and Dispatch, the new Night and Heavy fog settings visibly took effect, and exiting **F8** restored the previous view with the sledgehammer equipped.
- The Voxel Plaza owner answered a typed question with the $900 work-order fee. Accepting the work order enabled both meters and the in-field outlines on existing map geometry.
- Downtown’s robbery confirmation added $85, reduced reputation by 15, and hid the one-time action. Fernway loaded the resulting test balance and reputation.
- In Fernway, **Wait for the 07:00 shift** advanced the career clock and brought Malik on duty. The Contacts panel showed separate conversations for Maya Chen and Malik and updated Malik’s route status.
- Automated property tests covered payment, failure for protected damage, robbery, save persistence, and both dialogue roles. A full destructive work-order payout remains to be checked live on the new city contracts.

## Historical alpha verification

## Verified in Teardown 2.2.0

- The independent local mod loads with the existing installed mod collection.
- Downtown's Workshop lobby recognizes Living World. F6 opens the guide, the guide takes the player to the Default door, and E loads the street scene.
- F6 in the street scene opens career management. A test operator created in slot 3 received the $500 starting balance. The deployment check rejected the obstructed starting courtyard.
- Voxel Plaza's Default v1.0 scene launched with building physics enabled. The career created in Downtown reloaded with its balance and clock in Voxel Plaza after a full Teardown restart.
- The Downtown dispatch button placed the operator at an open-air city worksite with the garage and protected shed in view. The built-in excavator was delivered and charged $120. The cab and individual controls were outside this verification.
- In Voxel Plaza the garage, protected shed, and optional excavator spawned. An engine-side fixture applied native voxel damage. The report recorded 81% garage removal, 0% shed damage, and one $2,500 payout. Downtown loaded the resulting $2,880 balance and reputation after the switch.

## Three-city build

- Fernway City launched from Steam Workshop. F6 loaded the existing career. Dispatch placed the garage and shed, and the excavator delivery charged $120.
- The separate local Voxel Plaza edition launched directly into the city. F6 loaded the same slot and the $2,640 balance from Fernway. Dispatch moved the player to the worksite and spawned both buildings. The compact HUD and both contract meters reflected the active site.
- The F6 interface uses the Thunder Buddies Studios logo on both the career panel and field HUD. The local map retains the original Voxel Plaza credit.

## Physical foreman prototype

- In the local Voxel Plaza edition, dispatch spawned Malik Carter at the staging area. The native **E** prompt opened his panel. **Request a site inspection** sent him to the garage, where he was visibly present when the panel reported arrival. He also returned to staging on patrol.
- The live test covered Voxel Plaza. Shift boundaries, clearance and ground rejection, range checks, and the return are also exercised by the Lua test.

## Automated checks

- `tests/foundation.lua` covers the career clock, state transitions, the one-time payout, slot isolation, backup recovery, corrupt data, and schema migration.
- `tests/foreman.lua` covers shift boundaries, ground and obstacle checks, arrival, return, and interaction distance.
- `tests/property.lua` covers discovery, the property ledger, negotiated payment, robbery, persistence, typed dialogue, and city conditions.
- The runtime Lua is syntax checked independently of engine behavior.
- The GitHub Actions run returned `startup_failure` before starting any jobs. Lua and XML validation and the release packaging were run locally.

## Current work

The crews have two-point patrols and a scripted inspection command. Natural conversation through the AI Bridge, emergency careers, and aviation remain on the roadmap. Map geometry, vehicles, and voxel damage are session-local in this alpha.

The private GitHub `main` branch receives validated increments. [Baseline and original repository fingerprint](BASELINE.md).
