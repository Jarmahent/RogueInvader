# Rogue Invader tests

Run GUT directly from the repository root after opening the project in Godot 4.7.
The installed GUT 9.7.1 runner reads the suite directories from `.gutconfig.json`.

```powershell
& "C:\Program Files\Godot\Godot_v4.7.2-stable_win64_console.exe" --headless --fixed-fps 60 -s addons/gut/gut_cmdln.gd -gexit
```

For one script, append `-gselect=test_combat.gd`. Keep the fixed rate for timing tests.

| Directory | Coverage |
| --- | --- |
| unit | Player, weapons, asteroids, item effects and difficulty |
| integration | Combat, pickups, enemy AI, XP, marketplace, inventory and settings |
| simulation | Survival, pause, projectile counts and offscreen cleanup |
| support | Shared GutTest fixtures and physics timing |

GUT marks the single-reward XP test pending when a reward of 1 credits 2 to both
counters. Correct credit passes automatically. Other mismatches fail.
The Web export excludes the suites and GUT.
