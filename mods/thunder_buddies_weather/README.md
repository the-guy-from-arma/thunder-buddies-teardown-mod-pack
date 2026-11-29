# Thunder Buddies Dynamic Weather

Controls thunderstorms, windstorms, tornadoes, wildfires, and hurricanes in Teardown 2.2.0. The mod starts with the map's original weather.

1. For multiplayer, subscribe to the separate Unlisted **Thunder Buddies - Dynamic Weather** item. For local sandbox, copy this folder to `Documents/Teardown/mods/` and enable it in Mod Manager. [Steam Workshop download](https://steamcommunity.com/sharedfiles/filedetails/?id=3847658254)
2. Load Oak Street [MP], Frustrum, or another sandbox map. In multiplayer, enable the subscribed Weather item in **Global mods** when creating the lobby. The Crew game mode is optional.
3. Press **F10** as host to open **Weather Control**. It is also available in the pause menu. Choose an event, intensity or tornado category, and duration, then select **Start**.
4. Use **Auto cycle** to rotate storms. After an initial 12-second delay, events are separated by 35 seconds of the selected base conditions. To let it start Severe Wildfire automatically, turn on **Auto Wildfire** in **Fire Settings** for the session. Select **End event** to cancel the event and stop the cycle.

## Sky & Time

As host, press **F10 → Sky & Time**. Set the weather, time, and fog, then choose **Apply conditions**. The settings apply to everyone in the current session. A running event keeps its own weather until it ends, then the selected conditions return.

| Control | Choices |
| --- | --- |
| Sky & weather | Map default, Extra Clear, Clear, Partly Cloudy, Cloudy, Overcast, Rain, Foggy |
| Time | Map default, Dawn, Morning, Noon, Afternoon, Dusk, Night, or a custom 24-hour time such as `21:30` |
| Atmospheric fog | Auto, Off, Light, Medium, Heavy, or Map fog |

For a clear daytime view on Oak Street, choose **Extra Clear → Noon → Apply conditions**. With fog set to **Auto**, Extra Clear disables distance fog and sun haze. To keep the map's sky and lighting while removing its fog, leave both sky and time at **Map default** and choose **Off** under Atmospheric fog. Smoke from fires stays visible. The time sets the scene's lighting and sky and stays at that time until changed. **Reset to map** restores the map's original environment.

## Events

| Event | What players see |
| --- | --- |
| Thunderstorm | Rain, wet surfaces, lightning and delayed thunder. |
| Windstorm | Wind gusts that move nearby loose objects. |
| Tornado | Rotating cloud bands flare toward the top and kick up dust at ground level. The funnel tears through roofs and walls, lifts debris, and can snap overhead lines in its path. The HUD shows the EF category, structural breaks, and line snaps. |
| Wildfire | The event searches around the host and favors combustible roofs and exterior walls. Severe starts up to eight separated areas, lets fires spread, and adds smoke near active fires. The HUD counts confirmed native ignitions, starting areas, and structure ignitions. |
| Hurricane | Heavy rain and rotating gusts that quiet briefly during the eye. |

Each event starts with a fictional Thunder Buddies National Weather Broadcast. All players receive the caption and the same original two-tone radio cue, brief squelch, and radio-filtered voice bulletin. The five Ogg Vorbis clips in `audio/` are mastered at roughly −14 LUFS and play at full Teardown UI volume. The American English narration was generated with the `af_heart` voice from Kokoro 82M. Only the finished audio ships with the mod. [Kokoro model and license](https://huggingface.co/hexgrad/Kokoro-82M) · [Kokoro ONNX release](https://github.com/thewh1teagle/kokoro-onnx/releases/tag/model-files-v1.1)

To aim a tornado, stand on the ground and face the street or building you want the funnel to cross before opening **F10 → Tornado**. It starts about 16 m ahead and drifts sideways as it advances. Select **EF0–EF5** before starting, or choose a new category while it is running and select **Apply EF…**. The remaining time and path continue. Auto cycle uses the category selected when enabled. Map damage persists after clearing the weather.

EF0 leaves overhead lines intact and limits structural damage to a 6 m radius. EF3 reaches 18 m and EF5 reaches 28 m. Higher presets increase the size of the funnel, the number and size of cuts, and the weight of debris the wind can lift. Line snapping uses native Teardown rope joints. The mod recognizes lines spanning Oak Street's tagged utility crossarms and maps with `powerline`-tagged ropes. [Teardown rope API](https://teardowngame.com/modding/api.html#BreakRope) · [National Weather Service Enhanced Fujita scale](https://www.weather.gov/oun/efscale)

Wildfire starts at Severe by default when selected. The event favors roofs and exterior walls in its search area and uses vegetation or other fuel when suitable building surfaces are scarce. If an ignition fails, the event checks the same burnable surface again and retries just inside the voxel or beside the first point. It searches for fresh fuel if those retries fail. **Clear weather** ends new ignitions and restores the map environment. Existing fires keep burning under Teardown's fire simulation. Hurricanes simulate wind and rain without changing the map's water level.

## Fire Spread

As the host, open **F10 → Fire Settings**. With Demolition Crew 26 loaded, select **Show Dispatch shortcut** to reveal **K → Wildfire settings** for the host. The shortcut starts hidden and the chosen visibility is saved. Use **Hide Dispatch shortcut** to hide it again. From the shortcut, **Weather Control** returns to the event list with Wildfire selected.

Under **Wildfire duration**, enter a time such as `2:45` and select **Save duration**. The supported range is 30 seconds to one hour. The saved duration applies to future Wildfires, including Auto Wildfire. Choose a preset in Weather Control to use it for the next manual Wildfire or select **Use Weather Control presets** in Fire Settings to remove the saved time.

**Set Default** returns distance and reaction time to Auto. Auto uses 3 m and 10 seconds for Light, 8 m and 6 seconds for Moderate, and 15 m and 3 seconds for Severe. Move either slider to override that value. **Apply High preset** still applies the saved ThiccSmoke & ThiccFire v9 High spread values. Custom choices persist between runs. An existing v4 save with the old 3 m and 25-second default pair migrates to Auto.

| Control | Default | High |
| --- | --- | --- |
| Teardown Max Fire | 200 | 200 |
| Teardown Fire Spread | 1 | 1 |
| Despawn Teardown Fire | Yes | Yes |
| Max Fires Detected | 100 | 200 |
| Max Fire Spread Distance | Auto | 3 m |
| Trigger Fire Reaction Time | Auto | 20 s |
| Spawn Fire | Yes | Yes |

**Spawn Fire** enables multiple starting areas and follow-on ignitions. With it off, Wildfire still attempts one initial ignition and Teardown can spread that fire natively. Despawning only thins a dense source after a separate replacement ignition is confirmed. The multiplayer implementation uses Teardown's native fire simulator. The full smoke, soot, fire damage and particle controls are in the standalone Fire Overhaul mod.

The host's native fire limits apply during Wildfire and revert when it ends. If ThiccSmoke & ThiccFire or another known fire controller is active, Weather leaves the native limits to that mod. For a standalone Weather test, leave other fire and weather mods disabled.

The mod uses the [Teardown 2.2.0 Lua API](https://teardowngame.com/modding/api.html) and references weather sounds included with the game.
