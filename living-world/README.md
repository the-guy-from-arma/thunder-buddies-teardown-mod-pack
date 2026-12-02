# Thunder Buddies Living World

Thunder Buddies Studios’ standalone single-player Teardown career. Meet property owners, negotiate work at existing properties, and earn payment by removing the agreed target.

## Map downloads

Every map ZIP includes the editable Living World runtime, the installer, and a quick-start guide for that map. Subscribe to the linked Workshop dependency so the installer can build the playable edition on your PC.

[Download the combined Windows pack](https://github.com/the-guy-from-arma/thunder-buddies-teardown-mod-pack/releases/download/living-world-v0.6.17-alpha/Thunder-Buddies-Living-World-0.6.17-alpha.zip)

| Living World edition | Worksite | Editable ZIP | Workshop dependency |
| --- | --- | --- | --- |
| **Moonrise District** | Four coastal-city worksites, with Full and Lite layouts | [Source ZIP](https://github.com/the-guy-from-arma/thunder-buddies-teardown-mod-pack/archive/refs/heads/main.zip) | [Subscribe](https://steamcommunity.com/sharedfiles/filedetails/?id=3380825756) |
| **Sokol Village** | Nine homes, a gas station, and a salvage yard in three seasonal layouts | [Source ZIP](https://github.com/the-guy-from-arma/thunder-buddies-teardown-mod-pack/archive/refs/heads/main.zip) | [Workshop source](https://steamcommunity.com/sharedfiles/filedetails/?id=2678285559) |
| **Sosnowo Village** | Forest settlement with houses, a sawmill, and a fire station | [Source ZIP](https://github.com/the-guy-from-arma/thunder-buddies-teardown-mod-pack/archive/refs/heads/main.zip) | [Workshop source](https://steamcommunity.com/sharedfiles/filedetails/?id=3430923231) |
| **Siberian Village** | Snowy 1970s settlement with a school, bathhouse, shop, and garage | [Source ZIP](https://github.com/the-guy-from-arma/thunder-buddies-teardown-mod-pack/archive/refs/heads/main.zip) | [Workshop source](https://steamcommunity.com/sharedfiles/filedetails/?id=3487437237) |
| **Crosswind Expressway** | Highway service roads, a cable-stayed crossing, and four roadside jobs | [Download ZIP](https://github.com/the-guy-from-arma/thunder-buddies-teardown-mod-pack/releases/download/living-world-v0.6.17-alpha/Thunder-Buddies-Crosswind-Expressway-0.6.17-alpha.zip) | [Subscribe](https://steamcommunity.com/sharedfiles/filedetails/?id=2450686704) |
| **Riverside Quarter** | Furnished apartment blocks and six walk-up work orders | [Download ZIP](https://github.com/the-guy-from-arma/thunder-buddies-teardown-mod-pack/releases/download/living-world-v0.6.17-alpha/Thunder-Buddies-Riverside-Quarter-0.6.17-alpha.zip) | [Subscribe](https://steamcommunity.com/sharedfiles/filedetails/?id=2883159175) |
| **Ironridge Correctional Center** | Maximum-security complex with intake, a vehicle bay, and four demolition work orders | [Download ZIP](https://github.com/the-guy-from-arma/thunder-buddies-teardown-mod-pack/releases/download/living-world-v0.6.17-alpha/Thunder-Buddies-Ironridge-Correctional-Center-0.6.17-alpha.zip) | [Subscribe](https://steamcommunity.com/sharedfiles/filedetails/?id=3047993521) |
| **Downtown** | City streets, freight depots, and service yards | [Download ZIP](https://github.com/the-guy-from-arma/thunder-buddies-teardown-mod-pack/releases/download/living-world-v0.6.17-alpha/Thunder-Buddies-Downtown-0.6.17-alpha.zip) | [Subscribe](https://steamcommunity.com/sharedfiles/filedetails/?id=3003605335) |
| **Voxel Plaza** | Towers, storefronts, and courtyard contracts | [Download ZIP](https://github.com/the-guy-from-arma/thunder-buddies-teardown-mod-pack/releases/download/living-world-v0.6.17-alpha/Thunder-Buddies-Voxel-Plaza-0.6.17-alpha.zip) | [Subscribe](https://steamcommunity.com/sharedfiles/filedetails/?id=2430961153) |
| **Fernway City** | Market shops and residential blocks | [Download ZIP](https://github.com/the-guy-from-arma/thunder-buddies-teardown-mod-pack/releases/download/living-world-v0.6.17-alpha/Thunder-Buddies-Fernway-City-0.6.17-alpha.zip) | [Subscribe](https://steamcommunity.com/sharedfiles/filedetails/?id=2414398387) |
| **Oak Street** | Eleven houses and a gas station | [Download ZIP](https://github.com/the-guy-from-arma/thunder-buddies-teardown-mod-pack/releases/download/living-world-v0.6.17-alpha/Thunder-Buddies-Oak-Street-0.6.17-alpha.zip) | [Subscribe](https://steamcommunity.com/sharedfiles/filedetails/?id=3309314451) |
| **Grandma’s House & Property One** | Two detailed houses with working utilities | [Download ZIP](https://github.com/the-guy-from-arma/thunder-buddies-teardown-mod-pack/releases/download/living-world-v0.6.17-alpha/Thunder-Buddies-Grandmas-House-and-Property-One-0.6.17-alpha.zip) | [Subscribe](https://steamcommunity.com/sharedfiles/filedetails/?id=3520589716) |
| **Acacia Apartments** | Three furnished towers with working elevators | [Download ZIP](https://github.com/the-guy-from-arma/thunder-buddies-teardown-mod-pack/releases/download/living-world-v0.6.17-alpha/Thunder-Buddies-Acacia-Apartments-0.6.17-alpha.zip) | [Subscribe](https://steamcommunity.com/sharedfiles/filedetails/?id=2498343049) |
| **The Soviet Yard** | Apartment blocks and a residential courtyard | [Download ZIP](https://github.com/the-guy-from-arma/thunder-buddies-teardown-mod-pack/releases/download/living-world-v0.6.17-alpha/Thunder-Buddies-The-Soviet-Yard-0.6.17-alpha.zip) | [Subscribe](https://steamcommunity.com/sharedfiles/filedetails/?id=3147816419) |

## Install and play

1. Extract the Windows release and copy `thunder_buddies_living_world` into the Teardown `mods` folder under Documents. Source checkouts use the contents of `mod/` in the same folder.
2. Subscribe to the Workshop dependencies for the editions you want to play using the table above.
3. With Teardown closed, run the installer below from the extracted release or source checkout. Use the Workshop path for your own Steam library. Existing local editions are backed up beside the `mods` folder.

```powershell
./tools/Install-LivingWorldCities.ps1 -WorkshopRoot 'D:/SteamLibrary/steamapps/workshop/content/1167630' -Map 'Crosswind Expressway','Riverside Quarter','Ironridge Correctional Center'
```

4. Open **Play → Mod Manager → Local files**. Enable **Thunder Buddies Living World**. Select a **Thunder Buddies: Living World** map edition, then choose **Play → No Game Mode → Start**. Pass the names of your chosen maps to `-Map`.
5. Press **F6** or click the right stick (**R3**) on an Xbox controller to open the Contractor Fieldbook, then choose or create a career. Open **Fleet** to dispatch excavators, bulldozers, and plows. Face a local and press **E** or your bound **Interact** action. The conversation adds them to **People** and records the work lead.

After entering the worksite, open **Pause → Spawn** for stock vehicles and compatible Workshop objects and aircraft. **Fieldbook → Fleet** is where you request career machinery.

For Moonrise, pass `-Map 'Moonrise District'` to the city installer. In **Mod Manager → Local files**, play **Thunder Buddies: Living World - Moonrise District**. Its silent launch screen has **Worksite** and **Sky & sound** tabs at the lower right. Both sandbox layouts use the same four property IDs, and Lite is selected by default.

To build the villages, use `-Map 'Sokol Village','Sosnowo Village','Siberian Village'` with the same installer. Each local edition includes its map assets after installation and can be played after removing the source download from Steam.

Use **D-pad Up and Down** to highlight a Fieldbook page. Press **A** to open it. Use **Left and Right** to move between the sidebar and the page controls, and press **B** to go back. Press **A** on a text field to open the on-screen keyboard. Choose **Done** to fill the field or press **B** to cancel the edit.

Open **Tools & weapons** to set each registered tool to **On**, **Off**, or **Default**. Living World starts with the sledgehammer. Choose **On** to add a tool to the hotbar during this run. **Default** locks the tool again and keeps the sledgehammer available. If Ironridge asks for an adapter update, run the current installer with `-Map 'Ironridge Correctional Center'` and reopen the map.

The GitHub ZIP includes the shared career mod and the city installer. Replace the career mod once to update the Fieldbook, controls, and contract screens on every supported map. Omit `-Map` to update all editions in one pass when Downtown, Voxel Plaza and Fernway City are installed. Add `-RefreshWorkshop` to rebuild from updated Workshop files. The installer backs up the local editions before replacement and preserves the original creator credits.

## Standalone map editions

Each map loads in its own session and uses the shared career saves. The merged Connected Region was retired after it stuttered in the driving comparison. If you previously installed it, remove `thunder_buddies_living_region` from the local Teardown mods folder.

| Local edition | Playable scenes | Walk-up properties |
| --- | --- | ---: |
| Downtown | `holovna.xml` and `holovnaLITE.xml` | 28 |
| Voxel Plaza | `level.xml`, furnished and exterior variants | 23 |
| Fernway City | `city.xml` | 35 |
| Oak Street | `2025.xml` | 12 |
| Grandma's House & Property One | `semistatic.xml` and `dynamic.xml` | 2 |
| Acacia Apartments | `map.xml` | 3 |
| The Soviet Yard | `main_MAP.xml` and `main_LITE.xml` | 2 |
| Crosswind Expressway | `crosswind_expressway.xml` | 4 |
| Riverside Quarter | `riverside_quarter.xml` | 6 |
| Ironridge Correctional Center | `level.xml` | 4 |
| Moonrise District | `BeforeLite.xml`, `Before.xml` | 4 |
| Sokol Village | `map/sandbox.xml`, `map/christmas.xml`, `map/halloween.xml` | 11 |
| Sosnowo Village | `sosnowo.xml` | 13 |
| Siberian Village | `siberian.xml` | 5 |

Find the new editions under `thunder_buddies_acacia_apartments` and `thunder_buddies_soviet_yard`. Grandma's House is under `thunder_buddies_living_houses`. On its setup screen, turn off **Property One** to play with Grandma's House alone.

The city editions open with a live aerial view and a compact site setup panel in the lower right. **Pause flyover** holds the camera while you configure the site. Ironridge uses a still image of the cell block so the full complex only loads when you enter. **Reset** restores the defaults, and **Enter worksite** loads your chosen setup at street level.

| Map | Startup settings |
| --- | --- |
| Downtown | Full or Lite scene, plus seven original weather, light, and seasonal presets. Full and Lite share the same contracts. |
| Voxel Plaza | Furnished or exterior layout, weather and light, street props, and underground cleanup. |
| Fernway City | Full city or apartments, plus map default, clear day, clear night, rainy day, and rainy night. Apartment mode can hide some properties. |
| Oak Street | Interior wiring, overhead utility wires, traffic lights, and season. The **Furnishings** tab sets each home and the gas station individually. Site setup opens over a live aerial preview. Use **Pause flyover** to hold the camera in place. The **Street life** tab sets whether traffic and pedestrians appear in the playable map. |
| Grandma's House & Property One | Lighter or fully dynamic physics, both individual houses, and the gas line. |
| Acacia Apartments | Set the wood, cladding, and brick towers to **Furnished**, **Empty**, or **Closed** independently. |
| The Soviet Yard | **Full**, **Full + extras**, or **Lite** layout. Toggle the furnished and empty apartment blocks independently. Parked vehicles are off by default. The original vehicle assets can be enabled in Site setup. |
| Crosswind Expressway | Original sunset or clear daylight. Two extra groups of drivable vehicles are off by default. Quote work at one roadside canopy or three bus shelters. |
| Riverside Quarter | Original lighting or clear daylight. Quote work at six apartment buildings with their original interiors. |
| Ironridge Correctional Center | Closed for work by default. The **Prison activity** setting can load NPCs in the yard, the wings, or both. Patrol and parked vehicles start off. Facility lights start on. |
| Moonrise District | Full or Lite layout, Lotus Hotel furnishings, six sky presets, and worksite music off by default. The quiet setup screen uses a city still so the gameplay scene loads once. |
| Sokol Village | Standard, Winter, Halloween, and the original Hunted sandbox. The three seasonal layouts share career work orders. Ragdolls are off by default. |
| Sosnowo Village | Original lighting or clear daylight. |
| Siberian Village | Winter night or winter daylight. |

Ironridge starts with the sledgehammer and dispatched machinery. Use **Fieldbook → Fleet** to bring equipment to the prison, or **Tools & weapons** to change the loadout for the current run. The sandbox Spawn and Creative menus are disabled in this edition.

## Work orders

| City | Existing property | Work |
| --- | --- | --- |
| Downtown | Freight depot, rail yard, service warehouse | Remove marked loading and workshop doors |
| Voxel Plaza | Apartment tower, west tower, courtyard tower | Strip out marked entrance and service doors |
| Fernway City | Market storefront, corner shops, east arcade | Remove marked awnings and canopies |

Each site has an owner and a crew member. The owner can offer work, negotiate a fee and sign the order. Opening offers vary with location, day and contractor reputation. After meeting someone, use **Work log → Track on foot** to mark the site. Remove at least 70% of the blue target to earn the signed fee once. Neighboring buildings can be demolished freely, with no collateral deductions. Existing saves keep their finances, reputation and ledger. Reloading a city resets physical damage.

## Walk-up demolition contracts

Registration follows separately modeled structures. Shared terrain meshes and background scenery have no walk-up contract.

1. Load a career. Walk within about 6 metres of a registered building. When **Open property contract** appears, use the key or controller icon shown on the prompt. Face the building you want if two are close together. Doors, switches, and other native interactions can take focus while you are aiming at them.
2. Pick **Partial demolition** (40%) or **Full demolition** (90%) and sign before demolishing. The panel shows what each scope pays.
3. Demolish the signed building. Return to the marked signing spot, or the ground below it, reopen the panel and select **Collect payment**. A lot pays once per career, and damage to neighboring buildings does not count toward the target.

Signed orders, signing locations, fees and payments persist in the career. Reloading the map restores the structures, so work on an unfinished order resumes from the restored building. A completed order remains payable. Reopen an existing 0.4.0-alpha contract at its building once to record its return location.

## Interiors and wiring

- **Voxel Plaza** shares the same career lots across furnished and exterior layouts. The original lighting controls remain in City settings.
- **Oak Street** starts with furniture and in-wall wiring enabled. All 11 houses and the gas station have address-based work orders.
- **Semi-Realistic Destructible Houses** uses the same two contracts in both physics modes. Its electrical scripts stay in the playable scenes.
- **Downtown** supplies exterior buildings. **F6 → City settings** can adjust the environment during play. [Downtown Workshop page](https://steamcommunity.com/sharedfiles/filedetails/?id=3003605335).

## In the field

- **F6** opens the Contractor Fieldbook with Work log, People, Fleet, Careers and City settings.
- **E** opens nearby conversations. Choose a dialogue line or type a question about work, payment or progress. Replies are scripted locally. Crew work 06:00–18:00 on the career clock. Discovered contacts remain in the save.
- The optional in-game robbery action pays $85 once per property and lowers contractor reputation by 15. It requires a second click. The alpha tracks the offence in the career save.
- **Keyboard and mouse** use **F8** to enter or exit Survey Camera on foot. Use **WASD** to move, the mouse to look, **Space / Ctrl** for altitude, **middle mouse** to orbit and **Shift** to boost.
- **Controller** users can hold **LT** and click the right stick or press **Y** to enter or exit Survey Camera on foot. The left stick moves, the right stick looks, **A / B** raise and lower, **LT** orbits and **RT** boosts. These are the default Xbox control labels.

## Equipment and winter weather

**F6 → Fleet** lists six excavators, three bulldozers and two plows. Request a machine from a clear road or lot. The fleet supports up to four deployed machines at once. Exit a machine before returning it. Fleet delivery uses the existing [Excavators MP](https://steamcommunity.com/sharedfiles/filedetails/?id=3847424022), [Bulldozers](https://steamcommunity.com/sharedfiles/filedetails/?id=3847671166) and [Plows](https://steamcommunity.com/sharedfiles/filedetails/?id=3847670477) Workshop items or their installed local equivalents. The ZIP ships the career and installer.

The **Komatsu D155A** appears under **Bulldozers**. Subscribe to [Trainman’s Bulldozer Pack](https://steamcommunity.com/sharedfiles/filedetails/?id=3691177619), let Steam finish downloading it, then start the map. **LMB / RMB** or the bound **Vehicle raise / lower** controller actions operate its blade.

The catalog shows real-world reference photos and keyboard controls for each machine. [Photo credits and media licenses](mod/PHOTO-CREDITS.txt).

**F6 → City settings → Winter storm** starts snowfall. Physical snow builds to 30 cm on nearby level roads and lots. This local area follows the player to keep the snow simulation bounded. Quit the storm by choosing another weather preset. **Clear snow** resets buildup. Lower a fleet plow’s blade and drive forward to clear accumulated snow. Weather, snow and dispatched machines reset when the map reloads.

## City and storm controls

- **F6 → City settings → City conditions** provides independent sky, time and fog in all three local cities. Choose **Extra clear** or set fog to **Off** for maximum visibility. Choose a time preset or type a time such as **21:30** and select **Set time**. **Reset to map** restores the loaded scene’s environment and color settings.
- **Voxel Plaza → F6 → City settings → Original map controls** opens lighting, Weather FX, the 24-preset Sky archive, Tornado & tools, Demolition, and Cleanup & UFOs. Some actions depend on the loaded map options and entities. Each action reports its result below the controls.
- **Voxel Plaza → F6 → City settings → Tornado controls** opens original tornado start and stop, size, structure damage, movement and player effects. **Legacy action keys** enables the map’s optional input bindings. F8 remains Survey Camera. Applying City conditions pauses the original effects.
- Use the **Fieldbook** pause shortcut or press **F6**. In **City settings**, use **Weather events** or **Fire Overhaul** when those separate mods are active. **F10** also opens Dynamic Weather. It handles EF0–EF5 tornadoes, windstorms, thunderstorms, wildfires, hurricanes, durations and alerts. **Open wildfire settings** is available in the Fieldbook when the weather mod’s dispatch shortcut is enabled. [Thunder Buddies Dynamic Weather](https://steamcommunity.com/sharedfiles/filedetails/?id=3847658254).

The Voxel Plaza installer creates the controls adapter from your installed original script. Its named cleanup controls use map entities. Two unlabeled deletion shortcuts from the old screen used fixed runtime handles and were omitted because those handles can point at unrelated entities after a reload.

See [development status](DEVELOPMENT_STATUS.md) for in-game verification, [the roadmap](ROADMAP.md) for remaining systems, and [the license](LICENSE) for attribution terms.
