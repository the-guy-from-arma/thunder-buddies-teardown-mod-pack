# Oak Street multiplayer verification

## November 28, 2026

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

1. Host a private Oak Street lobby and invite one player. Both players open Thunder Buddies Comms 0.5.23, turn on voice and verify **K → Proximity voice** shows the green confirmation.
2. With both players in **Open mic** and the in-game voice preset on **Speak**, talk without using B. Compare audibility at 5 m, 20 m, 30 m, and 40 m along a clear road. Record the in-game range setting and leave the game’s voice settings unchanged during the walk. The default Speak settings target 25 m for intelligible speech with a falloff beyond it. Treat that as a reference for the test.
3. With one speaker set to **Push to talk**, enable **Radio tone** and hold B twice with a release in between. Confirm the speaker hears one chirp per press, the guest hears speech only during each hold, and the guest hears only the speaker’s voice. Turn **Radio tone** off and repeat to check the setting.
4. Start a storm from the host menu. Verify both players see the same event and timer, then clear the weather and confirm both clients return to the map conditions. Ask the guest to try F10 to confirm weather controls stay with the host.

[Dynamic Weather Workshop item](https://steamcommunity.com/sharedfiles/filedetails/?id=3847658254) · [Thunder Buddies Comms releases](https://github.com/the-guy-from-arma/thunder-buddies-comms/releases)
