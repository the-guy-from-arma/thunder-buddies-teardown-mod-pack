# Oak Street multiplayer verification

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

## Two-player retest

1. Host a private Oak Street lobby and invite one player. Both players open Thunder Buddies Comms 0.5.24 or later, turn on voice, and verify **K → Proximity voice** shows all three green checks.
2. With both players in **Open mic** and the in-game voice preset on **Speak**, talk without using B. Compare audibility at 5 m, 20 m, 30 m, and 40 m along a clear road. Record the in-game range setting and leave the game’s voice settings unchanged during the walk. The default Speak settings target 25 m for intelligible speech with a falloff beyond it. Treat that as a reference for the test.
3. With one speaker set to **Push to talk**, enable **Radio tone** and hold B twice with a release in between. Confirm the speaker hears one chirp per press, the guest hears speech only during each hold, and the guest hears only the speaker’s voice. Turn **Radio tone** off and repeat to check the setting.
4. Start a storm from the host menu. Verify both players see the same event and timer, then clear the weather and confirm both clients return to the map conditions. Ask the guest to try F10 to confirm weather controls stay with the host.

[Dynamic Weather Workshop item](https://steamcommunity.com/sharedfiles/filedetails/?id=3847658254) · [Thunder Buddies Comms releases](https://github.com/the-guy-from-arma/thunder-buddies-comms/releases)
