# Fantasy Warriors: native architecture v1.21

This branch modernises the existing Godot implementation without changing the approved catalogue, upgrade costs, wave values or ability coefficients. The scene and engine are now separate. Prior verified gameplay is preserved on `godot-design-v1.21` and the earlier performance candidate on `godot-performance-v1.21`.

## Import and edit

Open `project.godot` from this folder in Godot 4.3 or newer. Run `main.tscn` with F5. The same candidate save schema and filename are retained. The standalone world can run without loading the scene, artwork or UI.

| Location | Responsibility |
|---|---|
| `core/battle_world.gd` | Authoritative world state, commands, signals, tick transaction |
| `core/campaign_session.gd` | Preparation, deployment, attempts, prestige, rewards |
| `core/progression_service.gd` | Economy caps, upgrade and gateway commands |
| `core/entities/` | Typed HeroState, EnemyState, ProjectileState and TimedStatus; common actor identity |
| `combat/` | Spawn, targeting, damage, death, hero, status, enemy, projectile and battle systems |
| `combat/heroes/` | Separate class-specific basic and special behavior scripts; Necromancer beam |
| `combat/effect_helpers.gd` | Shared shield, charge, status, healing and actor helpers |
| `services/` | Merchant commands, save/load and preparation persistence |
| `scripts/progression_rules.gd` | Compiled prerequisite groups, ownership/rank masks, cached modifiers and immutable ability tuning |
| `presentation/battle_view.tscn` | Editable battlefield scene and read-only renderer |
| `presentation/native_shell.tscn` | Editable menu/header/rail/page shell; dynamic page contents built by native_ui |
| `presentation/world_bridge.gd` | Compatibility adapter; forwards old UI/test access to the world, no second state |
| `scripts/main.gd` | Root scene/controller, presentation setup and input |
| `data/design-v1.21.json` | Unchanged candidate gameplay data |

## Rules for future development

- New gameplay code should take the world as its context and never access Control or Node2D objects. Keep presentation changes on the scene side of world signals.
- Preserve the existing synchronous ordering of spawning, effects, attacks, death and rewards. Do not silently change RNG calls, tie breaking, damage timing or save durability.
- Modify the authoritative catalogue for stat changes; keep hero mechanics in the dedicated hero scripts or shared combat primitives. Retired audit-era class helpers are no longer loaded by the current world.
- Typed actor records have a compatibility extension dictionary for uncommon class-specific state. New shared, frequently accessed fields should be typed explicitly; migrate old extension keys only with replay evidence.
- The world bridge is transitional. New tools should address the world directly. Current UI controls remain compatible so the user can play the existing game while more screens are gradually converted to native scenes.

## Validation

Godot 4.3 automated tests include scene import, startup, native design and UI smoke, focused bug regressions, standalone engine lifecycle and deterministic replay comparisons. The bounded benchmark uses matching fixtures on the same runner, measuring CPU physics tick work only; it compares recorded state hashes every 15 ticks.

At verified checkpoint ec2db6aae86339f2a7c00e4391881d9c09a4ed48 ([run 49346183342](https://github.com/squwillsmith-ship-it/fantasy-warriors-demo/actions/runs/49346183342)), all three recorded traces matched the original bug-fixed design build 4b8ec50. Two repeats per workload:

| Fixture | Ticks | Before ms | After ms | Speedup |
|---|---:|---:|---:|---:|
| 3 heroes / 16 enemies | 120 | 17.18 | 32.59 | 0.53x |
| 15 heroes / 40 enemies, all upgrades | 60 | 1424.22 | 174.14 | 8.18x |
| 24 heroes / 96 enemies, all upgrades | 30 | 1186.29 | 355.96 | 3.33x |

The small case regressed by approximately 0.13 ms per tick; large upgraded workloads improved substantially. These are short stress fixtures, not a full campaign, rendered FPS, or Windows performance measurement.

## Remaining architecture work and limits

The scene-independent engine, module separation, typed combat records, class scripts, compiled prerequisite/loadout caches and native scene shell are implemented. The compatibility bridge and optional actor extensions remain, as do shared cross-class hooks and a phase-ordered synchronous battle loop. Spatial indexing still rebuilds at phase boundaries; persistent buckets, ordered event queues, pooled allocations, texture atlases, and asynchronous save I/O are not claimed. Save writes remain synchronous and batched at tick boundaries to retain current durability. The original WebP artwork is still bundled in JSON. Dynamic UI pages are not yet all standalone scenes. Final graphical/device QA and exhaustive upgrade interaction parity remain unverified. No balance simulations or design-completion work were undertaken in this refactor.

## Final per-hero extraction checkpoint

Commit b5f146cb8c3dd7b9abbe20015c01b101a5968a65 passed all Godot 4.3 import, startup, design/UI, bugfix, standalone architecture and replay checks in [run 49346744795](https://github.com/squwillsmith-ship-it/fantasy-warriors-demo/actions/runs/49346744795). The final main scene script is 358 lines. All 15 hero modules exist. The last same-runner replay comparison again matched all recorded state hashes: early 28.948 → 47.562 ms (0.61x), all classes 2087.725 → 256.317 ms (8.15x), crowd 1767.3845 → 529.789 ms (3.34x). Run-to-run runner timings vary; compare within a run. This checkpoint does not certify complete campaign or every possible effect interaction. No gameplay data or pricing changes were made.

## Cleanup checkpoint (godot-clean-v1.21)

The production Node2D controller now calls its BattleWorld directly; the former 851-line world_bridge.gd has been deleted. Current regressions access the explicit world API, and campaign exploration is scene-independent. HeroState and EnemyState declare 73 formerly dynamic fields with explicit types/defaults; the arbitrary ActorState extension bag is removed. Structured capture records, mark arrays, catalogue dictionaries and other domain collections remain intentionally data-driven.

Six persistent editable page scenes live in `presentation/pages/`, with a reusable offer card scene. The native shell no longer constructs and reparents a hidden legacy menu; the hidden legacy tree window is removed. Skill graph selection updates existing tile state, and stock cards are reused when slot count is unchanged. Generated content (graph nodes, class details and roster rows) remains dynamic because it reflects live game data.

Routine combat checkpoints now use a single ordered background writer with one active write and one coalesced latest pending snapshot. The serialized snapshot is immutable. Purchases, deployment, resolved outcomes, prestige, reads and normal shutdown drain prior writes and retain synchronous durability barriers. The save schema and backup/temporary-file format are unchanged. An abrupt process or power failure may lose the newest uncommitted combat checkpoint(s); earlier valid saves are retained. Background writer failures propagate to the UI and subsequent commits can recover. Do not remove the transaction barriers in pursuit of a higher benchmark score.

Checkpoint 9e381355a3794f843e2e9c50d56f489bac033f8f passed import, UI/design, startup, focused bugfix, standalone engine and all three deterministic combat replay comparisons against the preceding architecture checkpoint ([run 49351069562](https://github.com/squwillsmith-ship-it/fantasy-warriors-demo/actions/runs/49351069562)). CPU simulation timings were essentially unchanged. No balance changes were introduced. The later lifecycle suite explicitly scripts outcomes to verify stage/Prestige/Endless transitions, not to assert an organically completed campaign. Physical-device testing still requires the target machine.

Final cleanup verification: commit 4613a5884134e6592c77f3666dfb5463b3ea4ee5 passed [run 49351502587](https://github.com/squwillsmith-ship-it/fantasy-warriors-demo/actions/runs/49351502587): import, startup, design/UI, bug regressions, standalone engine, ordered save verification, all three combat traces, and scripted campaign equivalence (35 clears across six runs, five prestige resets, ten boss fixtures, 52 matching lifecycle checkpoints). CPU benchmark elapsed time was within 2% of the preceding architecture build in each case. Organic campaign simulation was skipped; rendered/device performance remains unverified. For installation, import this branch's `godot/project.godot` in Godot 4.3 or newer.
