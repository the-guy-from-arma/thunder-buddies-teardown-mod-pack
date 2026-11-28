# Thunder Buddies Dynamic Weather

Controls thunderstorms, windstorms, tornadoes, wildfires, and hurricanes in Teardown 2.2.0. The mod starts with the map's original weather.

1. For local sandbox, copy this folder to `Documents/Teardown/mods/` and enable **Thunder Buddies - Dynamic Weather** in Mod Manager.
2. Load Oak Street, Frustrum, or another sandbox map. In multiplayer, the host must enable a Workshop build in **Global mods** when creating the lobby.
3. Press **F10** as host to open **Weather Control**. It is also available in the pause menu. Choose a weather event, intensity, and duration, then select **Start selected event**.
4. Use **Auto cycle** to rotate storms. After an initial 12-second delay, events are separated by 35 seconds of the map's original weather. Select **Clear weather** to cancel the event and stop the cycle.

## Events

| Event | What players see |
| --- | --- |
| Thunderstorm | Rain, wet surfaces, lightning and delayed thunder. |
| Windstorm | Wind gusts that move nearby loose objects. |
| Tornado | A visible funnel follows a path near where the host started the event. Objects near its path get lifted and pulled around the funnel. |
| Wildfire | Aim at trees or wood before opening the menu. The mod searches around that point for burnable surfaces and starts native Teardown fires at intervals. |
| Hurricane | Heavy rain and rotating gusts that quiet briefly during the eye. |

The host starts wildfires manually. **Clear weather** ends new ignitions and restores the map environment. Existing fires keep burning under Teardown's fire simulation. Hurricanes simulate wind and rain without changing the map's water level.

Other weather mods may compete for the same environment settings. Use one weather controller per session. Fire spread follows Teardown's settings and any installed fire mod.

The mod uses the [Teardown 2.2.0 Lua API](https://teardowngame.com/modding/api.html) and references weather sounds included with the game.
