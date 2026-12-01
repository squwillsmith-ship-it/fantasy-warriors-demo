# Fantasy Warriors — Technical Architecture

## Current baseline (v1.20.2 maintenance)
The playable game and lab share one browser engine. The approved v1.21 manifesto is a design target, not the current runtime.

| Module | Responsibility |
|---|---|
| balance-config.js | Active and historical numerical profiles, validation; live stage rates and stats |
| merchant.js | Product eligibility, stock, price, purchase, draw and pity |
| skill-tree-data.js | Live 228 ordinary and 120 Legacy records and registered effects |
| skill-tree.js | Progression, reward accounting, ownership, prerequisites, persistence, migration, sandbox |
| game-data.js | Validated runtime adapters and hero/pack joins |
| game-core.js | Simulation, actor state, lifecycle, combat event handling and orchestration |
| tower-fire.js, battle-actions.js, boss-abilities.js | Player shots, spells/capture and enemy signatures |
| prestige-enemies.js, endless.js, skins.js | Portable schedules, scaling, skin collection |
| game-ui.js, game-render.js, campaign-ui.js | Presentation and input |
| skill-tree-editor.html | Separate draft layout editor/export; not runtime graph |

Game-core acquires within half the battlefield diagonal and retains a living target; no tower guard for ordinary pursuit. Compatibility numeric keys are retained for historical profiles; do not treat them as live settings. The old technique module was unreachable and is archived in Git history. Do not remove active effects or change combat balance as part of maintenance.

## Persistence
Schema 2 with Renown revision 1 and catalogue revision 2. Preserve actual paid cost if available. Pre-Renown ambiguous O-1-G1/O-1-G2 purchases are refunded once at five Renown per old UP (fallback 2 UP each); current Renown purchases retain their current effects. Older already-converted saves cannot reliably reconstruct original ownership; preserve existing state and keep a pre-migration backup. All permanent nodes, discovered heroes, skins and records otherwise retained. Future v1.21 requires explicit graph migration/compensation and stable IDs, including Hunter identity. Never reuse IDs for unrelated effects. Local stock is separate from the progression save.

## Validation
Check active profile/catalogue cost parity, unique IDs, effect registrations, reward idempotence, save round-trips and merchant capacity. Run browser matrix and engine smoke before deployment. The standalone editor export requires graph validation and translation before runtime use. Larger structural extraction of game-core is deferred until baseline tests are green.
