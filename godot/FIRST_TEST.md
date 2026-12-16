# Fabled Company — First Godot playtest
Engine v1.23.8 | Test 001 | Godot 4.3 stable | 17 December 2026

This is a development playtest, not the finished game. The source includes the entire native game, artwork, game data, scenes, scripts and automated tests. The legacy browser prototype is not needed.

## Import into Godot
1. Extract the ZIP to a writable folder.
2. Open the Godot 4.3 Project Manager and select Import.
3. Select the project.godot file inside the extracted project folder.
4. Open the project and let Godot import the art assets.
5. Press F5 (Run Project). No plugins, external assets or language SDKs required.

The Windows standalone build (if available) can be extracted and launched directly. Keep its .pck next to the .exe. The project identifier deliberately stays unchanged to preserve existing local development saves. Godot may display the old internal Fantasy Warriors name.

## Playtest checklist
- Start a campaign, buy packs and deploy the company.
- Test the shop, combat, capture/rescue, tower, spells, stage progression and prestige.
- Open the developer lab for direct hero and stage testing.
- Inspect hero animations, effects, overlays, enemy visibility and interface scaling.
- Report a bug with stage, heroes, upgrade choices, steps to reproduce, screenshot and any Godot error.

## Verification
The exact engine source checkpoint eb3ce9bb56c3ff9acd2ef103c6a25af3d7ddf6d9 passed all focused regressions, five deterministic combat comparisons, scripted campaign equivalence, software-rendered review and 100/250/500-enemy synthetic stress tests: https://github.com/squwillsmith-ship-it/fantasy-warriors-demo/actions/runs/49934630742

The early replay remains ~1.2% slower than v1.22 on that runner; the other four replays are ~6–9% faster by speed ratio. The 500-enemy synthetic test exceeds a 60 FPS frame budget. Real hardware performance, full organic campaign playthroughs, final balance, final artwork/audio and certain planned skill tree and duo mechanics remain unverified or unfinished. See README.md, ENGINE_V123.md and VISUAL_DEVELOPMENT.md for context; older milestones are historical, not current artwork status.

Save path: user://native_design_v121.json. Back up prior native development saves if necessary. Do not use old browser saves.
