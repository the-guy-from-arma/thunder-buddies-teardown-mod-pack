# Changelog

## 0.6.23-alpha

- Retired Siberian Village from the map installer. Sokol Village and Sosnowo Village remain available. Careers with older Siberian work orders still load.

## 0.6.22-alpha

- Added Thunder Buddies editions of Sokol Village, Sosnowo Village, and Siberian Village to the single-player installer. The three separate worksites offer 29 walk-up work orders, studio-branded startup screens, Fieldbook access, and the native Spawn browser.
- Preserved the voxel assets and source layouts. Sokol keeps Standard, Winter, Halloween, and the separate Hunted sandbox. Sosnowo and Siberian Village offer map lighting and daytime setup choices.
- Updated Sokol's original debris-cleanup callback for Teardown's server script context. Career saves keep the same Sokol property IDs across the seasonal layouts.

## 0.6.21-alpha

- Restores Teardown's native **Spawn** button after entering a single-player Living World worksite. The browser shows built-in vehicles and compatible Workshop spawnables, including single-player helicopter packs.

## Moonrise District launcher

- The single-player edition opens the quiet Thunder Buddies setup with **Worksite** and **Sky & sound** tabs in the lower-right corner. Both layouts offer Dark sunset and Snow alongside the four existing sky presets. Worksite music stays off until enabled.

## 0.6.20-alpha

- Start Living World worksites with the sledgehammer. Choose **On** in **Tools & weapons** to add any other item to the hotbar. Default restores the restricted loadout.

## 0.6.19-alpha

- Switching a tool On in the Fieldbook keeps the equipped tool if it is still usable. Disabling it selects an available tool once. The first explicit enable of an empty Blowtorch supplies standard starter fuel.
- The career HUD, Fieldbook, and tool rules start after map setup. The dedicated single-player runtime waits for the worksite before it initializes.

## 0.6.18-alpha

- Adds Thunder Buddies Moonrise District with a branded site setup, Full and Lite layouts, four stable property contracts, street-level entry, and starting sky, hotel furnishing, and soundtrack options.
- Uses built-in sound fallbacks where the original city package lacks a referenced audio file. Removes the legacy debris cleanup callback from the Living World edition.
- Removes the Steam rating banner from the Metro welcome props in both sandbox layouts.

## 0.6.17-alpha

- Added **Tools & weapons** to the single-player Fieldbook. Set individual tools to **On**, **Off**, or **Default** during play, using a mouse or the Xbox D-pad and A.
- If an equipped tool is disabled, the game switches to an available tool or leaves your hands empty. Overrides last for the current run.
- Ironridge keeps its sledgehammer-only loadout under **Default**. Update the Ironridge map adapter to use live overrides.

## 0.6.16-alpha

- Survey Camera stops descending when B is released, even if Teardown's crouch action is still toggled on. Input layers that only report the toggle move one short step per tap.

## 0.6.15-alpha

- The Fieldbook handles D-pad navigation directly. Up and Down move through the sidebar, A opens the highlighted page, and Left and Right move between the sidebar and page controls.
- Fieldbook controls accept the Xbox input actions exposed by Teardown’s menu, on-foot, and vehicle profiles.

## 0.6.14-alpha

- Moved the Xbox Fieldbook shortcut to a click of the right stick (**R3**). **View** opens Teardown’s map, and **LT + R3** opens the Survey camera.

## 0.6.13-alpha

- Press **View** on an Xbox controller to open or close the Contractor Fieldbook on Living World maps. Navigate with the **D-pad**, choose with **A**, and go back with **B**.
- Added an on-screen keyboard for operator names, custom time, counteroffers, and custom dialogue. **Done** applies the edit to the field. **B** cancels the edit.
- Added paging to the job and contact lists, visible controller focus, and controller access to conversation confirmations.

## 0.6.12-alpha

- Added Trainman’s Komatsu D155A to the Bulldozers tab with a real reference photo and keyboard and controller blade controls.
- Ran live Ironridge load tests for the PC-450, PC-375, and PC-350-B. Each held its raised position within four centimetres for eight seconds and cycled its attachment through its full joint range.

## 0.6.11-alpha

- Added Ironridge Correctional Center as a standalone Living World career. Take contracts on intake walls, the vehicle bay shell, or either of the two cell wing shells.
- Ironridge starts closed for work with actors, patrols, and parked vehicles off. Site setup retains the Workshop map's optional groups and facility lights.
- Rebuilt the Ironridge entrance nameplates and removed references to doors and scripts missing from the source map. Scanner geometry stays in place.
- Ironridge allows the sledgehammer and fleet machinery. Its sandbox spawn and Creative menus are disabled.
- Excavators now hold their joint positions when the controls are released. The PC-450 and PC-375 use their own stick speeds, and the PC-375 drives both halves of its demolition bucket.
- Renamed the playable scene files to `crosswind_expressway.xml` and `riverside_quarter.xml`. The installer upgrades earlier local editions and carries forward their work orders.

## 0.6.10-alpha

- Added Crosswind Expressway and Riverside Quarter with the shared Fieldbook, fleet, aerial setup, and career saves. Registered four roadside structures and six apartment buildings for walk-up demolition orders.
- Added clear daylight to both startup menus. Crosswind Expressway's two extra vehicle groups start Off.
- Added individual editable ZIP downloads for all nine map editions and a combined Windows ZIP.
- Retired the Connected Region builder after the local stutter comparison. Oak Street, Grandma's House & Property One, and Acacia Apartments remain available as standalone editions with saved property IDs preserved.

## 0.6.9-alpha

- Added an **AI traffic and pedestrians** setting to Connected Region site setup. It defaults to **Off** and excludes the street-life script for the next map load.

## 0.6.8-alpha

- Rewrote the Connected Region's Mod Manager listing and setup screen to introduce the town and its neighborhoods. Map credits are in `MAP-CREDITS.txt`.
- Verified the full drive through all three districts in both directions in Teardown. Recorded the traffic blockage and pavement checks in the development log.

## 0.6.7-alpha

- Connected Oak Street's main road to Acacia Apartments on the west and Grandma's House & Property One on the east in one single-player scene.
- Rotated and raised Acacia as one district to line up its original access road. Added tapered lanes, shoulders, and guardrails in the gaps between districts.

## 0.6.6-alpha

- Added a local merged-region pilot with Oak Street, Grandma's House & Property One, and Acacia Apartments as district groups in a single playable scene.
- Retained the source terrain, interiors, building IDs, and binary assets. Choose an original lighting preset for the shared scene and travel to each district's original entry point in the Fieldbook.
- Stored signing locations in original district coordinates so moving a district keeps existing property orders and payment markers aligned.

## 0.6.5-alpha

- Added Acacia Apartments and The Soviet Yard career editions with live flyovers, original interiors, and walk-up work orders for the existing buildings.
- Acacia lets you set furnishings and availability for each tower. The Soviet Yard offers the original Full, Full + extras, and Lite layouts and independent apartment block toggles.
- Corrected an Acacia elevator motor asset path. Made the original Soviet Yard parked vehicles optional.
- The houses launcher now calls out Grandma's House by name. Existing saves keep their lot IDs.

## 0.6.4-alpha

- Site setup now starts a live flyover on all five Living World editions. Pause or resume the camera, configure the site, then enter at street level.
- Demolition Crew uses the same Living World work-order panel for co-op contracts.

## 0.6.3-alpha

- Restored the day, time, and wallet to the bottom-left career HUD. Before loading a career, supported city editions show how to open Fieldbook and choose a save.

## 0.6.2-alpha

- Oak Street now opens Site setup over a live aerial sweep with moving traffic. Pause or resume the camera while choosing settings. Enter worksite takes you directly to street-level gameplay.
- Compact Fieldbook shortcut in the pause menu. With the updated optional mods installed, Weather events and Fire Overhaul open from City settings.

## 0.6.1-alpha

- Reduced the startup interface on all five maps to a compact site setup panel. Removed the header and footer bars, reduced the studio lockup, and made preset menus fit their contents.
- Added a 12-second, skippable live aerial intro and optional neighborhood traffic and pedestrians to the local Oak Street edition.

## 0.6.0-alpha

- Rebuilt startup as a full-screen Thunder Buddies worksite briefing across five maps, with original map imagery, on/off switches, direct preset selection, and native UI navigation.
- Redesigned the Contractor Fieldbook, work log, fleet controls, walk-up work orders, and conversations. Property proposals put the price and required clearance side by side. Active orders show clearance progress and the next action.
- Added Downtown Lite with the same 28 career lots as Full, plus the original weather and light presets. Added Fernway district and starting weather choices.
- Moved Oak Street's individual furnishing switches and the Destructible Houses physics, property, and gas-line options into the shared screen. Kept the original in-scene lighting and electrical scripts.

## 0.5.1-alpha

- Added the local Semi-Realistic Destructible Houses edition. Property One and Gram's House use the same career lot IDs in both of the original physics modes.
- Documented the shared runtime and map validation workflow. The city installer can rebuild any supported edition from the current Workshop copy with `-RefreshWorkshop`.

## 0.5.0-alpha

- Added a local single-player Oak Street career edition with 11 houses and a gas station. The original map launcher defaults to furnished homes and interior wiring.
- Restored the Voxel Plaza launch choice between furnished interiors and exterior-only buildings, with a daylight or night preset. Contracts and lot IDs are shared by both layouts.
- Moved the property prompt closer to the reticle. It shows the currently bound keyboard key or controller glyph. Native interactions retain priority at doors, switches and vehicles.

## 0.4.1-alpha

- Rebuilt the property contract screen with Thunder Buddies branding, credited demolition photography, comparable scope offers, a segmented clearance meter and a three-step contract status rail.
- Walk-up detection falls back to the nearest eligible structure within six metres if a railing, window or open doorway blocks the direct aim. Looking at an eligible structure takes priority.
- Saved the collection location with the career and made it accessible at ground level when the former signing floor is gone.

## 0.4.0-alpha

- Added controller controls to Survey Camera, including a trigger-and-button shortcut, analog movement, look, altitude, orbit and boost.
- Added a walk-up demolition panel to 86 existing buildings across Downtown, Voxel Plaza and Fernway City. View fees, sign partial or full demolition, track progress and return to the building to collect the signed fee.
- Added a building order ledger and one-time payment to career saves. Existing careers migrate with their balances, contacts and earlier work orders.
- Updated the city installer to register eligible map structures and generate the Downtown building instances required for per-lot progress.

## 0.3.1-alpha

- Rebuilt the Fieldbook with a persistent studio navigation rail and a photo-led Fleet catalog. All ten machines have credited real-world reference photos, a thumbnail, a control summary and a dispatch action.
- Added independent sky, 24-hour time and fog controls for all three local cities, including Extra clear, Overcast, Fog Off, Winter storm and map defaults.
- Restored Voxel Plaza’s original map controls inside City settings. The installer adapts the installed map’s own script on the user’s PC. The original B overlay is replaced by the Fieldbook.
- Added a Tornado controls shortcut with direct start and stop and the original size, damage, movement and player-effect settings. Added a Fire Settings shortcut where the installed Dynamic Weather mod exposes it.
- Preserved Voxel Plaza’s lighting, weather intensities, 24 sky presets, demolition, cleanup, graphics, music and sandbox tools. Retired two unlabeled shortcuts that deleted fixed runtime handles.

## 0.3.0-alpha

- Added nine existing-property worksites and 18 physical contacts across Downtown, Voxel Plaza and Fernway City.
- Added persistent in-person contact discovery, distance markers, dialogue choices and price negotiation. Signed rates now carry through to payment.
- Rebuilt F6 as the Contractor Fieldbook with dedicated Work log, People, Fleet, Careers and City settings pages.
- Added spawn and return for six excavators, two bulldozers and two plows using the installed Thunder Buddies vehicle packs.
- Added winter storms, bounded physical snow accumulation, a snow readout, manual clearing and clearing with lowered fleet plow blades.
- Removed protected-structure outlines and collateral penalties from work orders. The local map installer removes obsolete contract protection tags and disables Fernway's global unbreakable option.

## 0.2.0-alpha

- Added editable Thunder Buddies editions of Downtown and Fernway City and upgraded the existing local Voxel Plaza edition. All three open directly into the city, with original map credits in Mod Manager.
- Replaced Voxel Plaza’s legacy B-key overlay with a studio-branded City settings page for lighting, weather, and fog.
- Rebuilt Dispatch around owner-approved work orders targeting existing building components. Added a per-city ledger, live removal and damage meters, and one payment per work order.
- Added physical property owners, local typed conversations, and a confirmed roleplay robbery action with saved cash and reputation consequences.
- Added F8 Survey Camera for single-player and retained the field HUD with the Thunder Buddies logo.

## 0.1.2-alpha

- Added Malik Carter, a physical voxel foreman who works from 06:00 to 18:00 on the career clock. He patrols between the staging area and garage and waits if the route is blocked.
- Added a Site foreman tab with his current activity, the measured garage and shed damage, and a nearby inspection request.
- Moved the local Voxel Plaza dispatch arrival point beside the staging area.

## 0.1.1-alpha

- Added Fernway City by Murdoc to the shared single-player career and city directory.
- Added an independent local Voxel Plaza edition with its original map author credited.
- Rebuilt F6 as a branded operations screen with Dispatch, Career saves, and Cities views. Added contract progress bars and a compact HUD with the studio logo.

## 0.1.0-alpha

- Established an independent project and private GitHub repository from an audited baseline.
- Added the construction career, world clock, account balance, reputation, and alternating save banks for three slots.
- Added a physical garage contract, protected shed, voxel-based completion and optional excavator rental.
- Added Downtown as the primary city and Voxel Plaza as the second city. Downtown's lobby guide takes the player to the map's Default entrance.
- Fixed the Lua include paths used by Teardown's global mod loader.
- Added pre-surveyed worksites in both cities. Dispatch checks current ground and clearance before placing the contract.
- Fixed the prefab so the garage and protected shed spawn together.
