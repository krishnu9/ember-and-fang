# Browser Stress Check (Long Night story 002)

Date: 2026-12-23. Commit `b76fa90`, Godot 4.7.2, release web export without threads
(`export_presets.cfg`). One Mac, the Claude desktop app's built-in Chromium browser,
canvas about 997x1102. Each row averages 5 s after a 2 s settle. Spiders were
crawlers, runners, spitters and carapaces, kept alive; no towers or projectiles.

| Spiders alive | Frames per second | Script and process time per frame |
|---:|---:|---:|
| 0 | 100 | 5.6 ms |
| 10 | 100 | 6.7 ms |
| 30 | 100 | 6.5 ms |
| 40 | 100 | 6.7 ms |
| 50 | 100 | 7.4 ms |
| 70 | 100 | 9.3 ms |

**Result:** the frame rate never dropped below the display's rate, and 50 spiders
use under half of a 60 fps frame (16.7 ms). Limits of 40 live spiders for gate
spawns and 50 for Widow summons are confirmed.

**Not covered:** slower computers, other browsers, and a full camp firing.
