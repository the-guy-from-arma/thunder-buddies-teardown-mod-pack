# Thunder Buddies Teardown Mod Pack

![Thunder Buddies Studios](mods/oak_crew_online/crew-preview.png)

Multiplayer demolition roleplay for Oak Street and Frustrum, with Equipment Dispatch, excavators, bulldozer and snowplow blades, and host moderation tools.

## Play on Steam

1. Subscribe to [Demolition Crew](https://steamcommunity.com/sharedfiles/filedetails/?id=3847418870), [Excavators MP](https://steamcommunity.com/sharedfiles/filedetails/?id=3847424022), and [Admin Tools](https://steamcommunity.com/sharedfiles/filedetails/?id=3847478543). For Oak Street, subscribe to [Oak Street [MP] by Salad Fries](https://steamcommunity.com/sharedfiles/filedetails/?id=3681291029).
2. Host via **Multiplayer → Create → Custom Game**. Choose **Oak Street [MP]** or the built-in **Frustrum** map. Enable the three Thunder Buddies Workshop mods.
3. Select **Thunder Buddies Demolition Crew** as the starting mode and hit **Play**. On Oak Street, click the map picture, choose your map options, then click **START**.
4. Accept the site rules. Press **K → Dozers & snowplows**, choose a machine, and click **Request**. Choose **Enter cab** to drive it. The fleet allows one assigned machine per connected player.
5. **LMB / RMB** raise and lower the blade. **Z / X** angle either plow. On controller, use the vehicle raise/lower bindings and Vehicle Extra 4/5. The cab HUD shows blade position.

For winter roleplay, turn **Winter** on in Oak Street's map options before pressing **START**. The pack supplies the equipment and controls. Oak Street supplies the weather and ground snow.

See [host setup and controls](mods/oak_crew_online/HOSTING.txt) and [Admin Tools controls](mods/oak_admin_tools/README.txt).

## Dynamic Weather

Subscribe to the separate Unlisted Workshop item and enable **Thunder Buddies - Dynamic Weather** in **Global mods**. Press **F10** as host. Choose a thunderstorm, windstorm, tornado, wildfire, or hurricane. The menu has intensity, duration, auto cycle and a **Clear weather** button. [Steam Workshop](https://steamcommunity.com/sharedfiles/filedetails/?id=3847658254) · [Installation and event details](mods/thunder_buddies_weather/README.md)

## Voice and text

Enable Proximity Comms as the only chat mod in the lobby. **Enter** opens in-game text chat. For proximity voice, each player who wants to speak or listen runs the Windows companion. **K → Proximity voice** shows the setup guide until the voice room and microphone are ready, then confirms that no further setup is needed. This connection status requires Comms 0.5.23 or later. [Proximity Comms Workshop](https://steamcommunity.com/sharedfiles/filedetails/?id=3812301496) · [Thunder Buddies Comms download and setup](https://github.com/the-guy-from-arma/thunder-buddies-comms)

## Included source and dependencies

| Project | Where to find it |
| --- | --- |
| Demolition Crew, Equipment Dispatch, blade controls, and vehicle XML | [mods/oak_crew_online](mods/oak_crew_online) |
| Admin Tools, Game Master camera, player roster, help pings and government orders | [mods/oak_admin_tools](mods/oak_admin_tools) |
| Dynamic Weather and host controls | [mods/thunder_buddies_weather](mods/thunder_buddies_weather) |
| Thunder Buddies Studios logo and Excavators MP covers | [branding](branding) |
| Excavators MP | [Workshop dependency and original author credits](DEPENDENCIES.md) |
| Garage and single-player construction prototypes | [Original contract scripts and integration notes](prototypes) |
| Proximity voice companion | [Separate GitHub repository](https://github.com/the-guy-from-arma/thunder-buddies-comms) |

For local source editing, copy the packaged folders from `mods/` to `Documents/Teardown/mods/`. Use the subscribed Workshop builds for multiplayer lobbies. The prototypes are source references for developers. They depend on their original scenario maps and prefabs.

Original Thunder Buddies material in this release uses the [Thunder Buddies Attribution License 1.0](LICENSE.txt). The required credit is **Includes work by Thunder Buddies Studios.** See [dependency credits and license scope](DEPENDENCIES.md).

See updates by version and the Oak Street verification results. [Changelog](CHANGELOG.md) · [Oak Street test record](docs/oak-street-verification.md)
