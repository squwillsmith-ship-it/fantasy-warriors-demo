# Fabled Company — Godot playtest 002 (browser restoration)
18 December 2026 | Godot 4.3 Standard or newer

This is a substantial play-feel correction to Test 001, based on the actual final browser prototype (main, title v1.20.1). It retains the native project, typed architecture, approved v1.21 balancing data and existing local native save identifier.

## Import
1. Extract the ZIP to a writable directory.
2. Open Godot's Project Manager, select Import and choose project.godot.
3. Allow asset import, then press F5. No plugins or SDKs needed.
4. Windows standalone: extract all files together and run Fabled-Company.exe; keep the .pck in the same directory.

## What changed
- Restored random, area-uniform hero deployment with spacing; local idle patrol; smooth acceleration; tower avoidance around solid corners; grid-based unit separation; hero attack wind-up/recovery; minion first-contact wind-up; face-specific enemy approach lanes; target acquisition distance from the actual 3:2 arena.
- Restored field pack placement, automatic reveal and new discovery sequence; no additional Begin battle click. Inspect heroes directly by hovering/tapping or selecting the portrait row. Added the browser's 1x/2x/4x speed controls, pause overlay, fixed-step playback, reticle, spell target preview, persistent victory/defeat summary and a direct Upgrade action.
- Restored original terrain, tower, slime and Recruit artwork from the included browser assets, with the newer imported artwork still available in Settings. Aura rings, health/charge indicators, damage and Renown feedback restored; larger field and more focused combat sidebar.
- Retained intentional v1.21 hero/upgrade changes and existing native saves. No new balance values, progression designs, or audio added.

## Test notes
Local Godot 4.8 import/launch and seven suites passed, including a new browser behaviour acceptance suite, design smoke, architecture smoke, engine lifecycle, bugfix, visual assets and ordered saves. The build workflow also checks clean source and exports with Godot 4.3. The new test checks actual combat movement, range, attack timing and UI transactions; it is not a full equal-seed browser/native campaign comparison.
The restored separation and navigation introduce extra work in dense simulations. A preliminary synthetic 100/250/500-enemy benchmark (before final UI and arena adjustments) completed 20 simulated seconds in all three cases, but extreme crowds were slower than Test 001. Physical-device performance and final campaign feel still need hands-on testing.
Remaining differences include the provisional skill tree, design changes made after the browser build, some artwork/animations, and incomplete sound. See BROWSER_RESTORATION.md.

Save path remains user://native_design_v121.json. Back up prior native development saves if desired; old browser saves are not supported.
