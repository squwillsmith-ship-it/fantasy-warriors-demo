# Native acceptance — December 14, 2026

## Confirmed presentation checkpoint

- Commit b953571593024ca83a0912ab72569b916b81f543; workflow run 49323147428 passed import, UI/design smoke, and native scene launch.
- All 13 original interim art assets are bundled; visual and physical-device acceptance remain unverified.

## Structural catalogue audit

- 435 purchase nodes (403 ordinary, 32 Legacy).
- Zero missing prerequisite references and zero missing ability fields referenced by special or flatSpecial modifiers.
- All 435 are structurally reachable assuming the external tier, class-kill and prestige conditions are satisfied. This is not a claim that normal gameplay meets those conditions.

## Baseline campaign exploration

Run [49328040292](https://github.com/squwillsmith-ship-it/fantasy-warriors-demo/actions/runs/49328040292). Native physics at 30 Hz, fixed seeds 1729, 2718, 31415, ten attempts each, up to 150 simulated seconds per attempt. Deterministic heuristic buys up to three affordable upgrades per preparation and chooses affordable offers, aims tower at nearest enemies and taps captures. No injected combat kills or currency. Presentation refresh suppressed only during the test.

| Seed | Attempts | Wins | Final upgrades | Best scheduled kills in an attempt |
| --- | ---: | ---: | ---: | ---: |
| 1729 | 10 | 0 | 13 | 26 |
| 2718 | 10 | 0 | 18 | 38 |
| 31415 | 10 | 0 | 13 | 31 |

All 30 resolved defeats awarded at least five Renown. All three profiles remained on Stage 1 (48 scheduled enemies before boss). The run passed its economy and runtime assertions, but **did not establish acceptable campaign balance**. Pack draw randomness and the scripted purchase/aim/rescue policy limit interpretation; this is exploratory, not a human playtest.

The subsequent sixty-attempt policy includes organic prestige purchases and a 240-second battle ceiling. Its workflow [49328304080](https://github.com/squwillsmith-ship-it/fantasy-warriors-demo/actions/runs/49328304080) completed successfully. No balancing values were changed during these baseline runs.

| Seed | Attempts | First Stage 1 clear | Highest stage cleared | Prestiges | Wins | Timeouts |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 1729 | 60 | 12 | 3 | 2 | 9 | 0 |
| 2718 | 60 | 14 | 4 | 2 | 9 | 0 |
| 31415 | 60 | 16 | 4 | 2 | 10 | 0 |

All 180 attempts resolved and earned positive Renown; 28 victories. None completed Stage 10 within the budget. The heuristic prestiged after five consecutive failures or its stage threshold, up to five times, and purchased up to three affordable Legacy upgrades per attempt. It is not an optimized player strategy; results establish the need for further balance and policy comparison rather than proving the game is impossible. Stage 1 first clear required 12–16 attempts under this policy. Focus next on early pack/hero effectiveness, hero survival, tower scaling and progression cost calibration rather than increasing the minimum payout alone.

## Acceptance gaps

- Demonstrate a complete campaign using organic progression and approximately five prestiges; compare alternative purchase/aiming policies and class performance.
- Validate individual and combined upgrade effects, merchant reroll and save/reload transaction behavior, protected attempts, all bosses and Endless.
- Resolve provisional costs, Duo Pack and final skill-tree/tower/spell design; visual and device acceptance remain outstanding.
