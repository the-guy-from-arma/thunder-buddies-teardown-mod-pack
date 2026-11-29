# Thunder Buddies Dynamic Weather

Controls thunderstorms, windstorms, tornadoes, wildfires, and hurricanes in Teardown 2.2.0. The mod starts with the map's original weather.

1. For multiplayer, subscribe to the separate Unlisted **Thunder Buddies - Dynamic Weather** item. For local sandbox, copy this folder to `Documents/Teardown/mods/` and enable it in Mod Manager. [Steam Workshop download](https://steamcommunity.com/sharedfiles/filedetails/?id=3847658254)
2. Load Oak Street [MP], Frustrum, or another sandbox map. In multiplayer, enable the subscribed Weather item in **Global mods** when creating the lobby. The Crew game mode is optional.
3. Press **F10** as host to open **Weather Control**. It is also available in the pause menu. Choose a weather event, intensity, and duration, then select **Start selected event**.
4. Use **Auto cycle** to rotate storms. After an initial 12-second delay, events are separated by 35 seconds of the map's original weather. Select **Clear weather** to cancel the event and stop the cycle.

## Events

| Event | What players see |
| --- | --- |
| Thunderstorm | Rain, wet surfaces, lightning and delayed thunder. |
| Windstorm | Wind gusts that move nearby loose objects. |
| Tornado | A visible funnel follows a path near where the host started the event. Objects near its path get lifted and pulled around the funnel. |
| Wildfire | Aim at a tree or wooden wall before opening the menu. The mod tries the aimed surface first, then searches nearby. The HUD reports confirmed native ignitions, missing fuel, and the fire limit. |
| Hurricane | Heavy rain and rotating gusts that quiet briefly during the eye. |

The host starts wildfires manually. **Clear weather** ends new ignitions and restores the map environment. Existing fires keep burning under Teardown's fire simulation. Hurricanes simulate wind and rain without changing the map's water level.

## Fire Spread

As the host, open **F10 → Fire Settings**. With Demolition Crew 26 loaded, select **Show Dispatch shortcut** to reveal **K → Wildfire settings** for the host. The shortcut starts hidden and the chosen visibility is saved. Use **Hide Dispatch shortcut** to hide it again. From the shortcut, **Weather Control** returns to the event list with Wildfire selected.

**Set Default** restores the seven Fire Spread defaults from ThiccSmoke & ThiccFire v9. **Apply High preset** matches the saved High spread values. The host's choices persist between runs.

| Control | Default | High |
| --- | --- | --- |
| Teardown Max Fire | 200 | 200 |
| Teardown Fire Spread | 1 | 1 |
| Despawn Teardown Fire | Yes | Yes |
| Max Fires Detected | 100 | 200 |
| Max Fire Spread Distance | 3 m | 3 m |
| Trigger Fire Reaction Time | 25 s | 20 s |
| Spawn Fire | Yes | Yes |

**Spawn Fire** controls follow-on ignitions. Starting a Wildfire explicitly still attempts an initial ignition. Despawning only thins a dense source after a separate replacement ignition is confirmed. The multiplayer implementation uses Teardown's native fire simulator. It imports the Fire Spread controls and values, while the original smoke, soot, fire damage and particle menus remain part of the standalone original mod.

The host's native fire limits apply during Wildfire and revert when it ends. If ThiccSmoke & ThiccFire or another known fire controller is active, Weather leaves the native limits to that mod. For a standalone Weather test, leave other fire and weather mods disabled.

The mod uses the [Teardown 2.2.0 Lua API](https://teardowngame.com/modding/api.html) and references weather sounds included with the game.
