# Godot architectural audit — 14 December 2026

Scope: read-only audit of the performance candidate, benchmark commit 6ab282a01992974c2ad1614b5786a5ddd16fce4c. No gameplay, costs, or balance changes in this audit. Preserve the verified design branch and save schema until a replacement has passed equivalence testing.

## Inventory

14 audited scripts, 5,065 lines total (including trailing blank lines as counted). Main controller: 2,069 lines, 101 functions, 131 top-level var declarations. The redesigned catalogue contains 435 purchase nodes (403 ordinary, 32 Legacy); 160 are design hooks, not individually certified effects.

The three affected scripts contain 105 file-specific distinct retired ownership checks: main 15 of 26, Recruit/Outlaw helper 40 of 40, Devotion/Occult helper 50 of 50. Counts are not unique across the repository and do not imply 105 distinct bugs. Valid portions of mixed helpers must be preserved; do not remove a file merely because some methods are retired.

## Audit findings and proposed rewrites

| ID | Evidence | Proposed architecture | Acceptance |
|---|---|---|---|
| A01 | main.gd handles startup, node creation, saves, merchant, campaign, simulation, boss logic and drawing; _simulate_tick spans 140 lines | Node-independent BattleWorld, CampaignState, MerchantService, SaveService, presenter and input adapter. Explicit system phases and narrow APIs | Battle runs without constructing Control nodes or decoding art. Existing UI signals and save format retained |
| A02 | _new_actor and _make_enemy create dynamically shaped dictionaries with string-key fields; many optional keys and mutable nested base records | Typed HeroState, EnemyState, ProjectileState, status records; integer class/ability IDs, immutable definitions and mutable per-instance values | Field validation, no missing-field runtime errors, reproducible combat traces |
| A03 | main.gd and mixed upgrade helpers still check retired IDs; mid_upgrades is instantiated with no observed active method calls in main | Delete confirmed obsolete methods and old registry entries after call-graph/reachability audit. Extract shared status, healing, shield and actor helpers | Zero retired-ID references in runtime code except explicit migration mapping; all valid effects retained |
| A04 | progression_rules.gd caches queries across stable upgrade sets but constructs and compares active-ID arrays each tick; special() still builds modifier dictionaries on cache miss; design_hero_rules.gd formats rank IDs in hot paths | Versioned CompiledLoadout computed after purchase/prestige/test/load. Compile prerequisites, modifier sums, immutable class stats, bit masks for hooks and tower tuning | Compare all 435 node definitions and evaluated stats against baseline; invalidate on every supported state mutation |
| A05 | design_hero_rules.gd basic 147 lines, special 116, death 68; effects spread over main, boss, action and retired helper modules | Shared damage/status/targeting primitives plus separate hero behavior modules. Tick scheduler for discrete expiry, cast and delayed-hit events; continuous effects keep original time semantics | Per-hero and per-rank tests including summon, shield break, stacked burn, capture and boss transitions |
| A06 | _damage scans all enemies for Stage 10 protection and scans heroes for spectral ownership. _resolve_deaths copies enemy array twice, removes by value. _step_effects scans all enemies and allocates empty bleed/status containers | Stable entity-ID registry, dense ordered active lists, status-specific active lists, generation-safe handles. Damage context carries source and flags. Deferred ordered spawn/despawn and death events | No double rewards, same source attribution, original tie and within-tick ordering, no stale references |
| A07 | combat_index.gd rebuilds dictionaries/buckets, sorts candidate lists, and may fall back to full scans; several range checks bypass index | Incremental grid with direct ID lookup, reusable buffers and exact narrow-phase checks; preserve insertion-order tie breaks. Apply to support auras, damage, capture, summons, projectiles | Compare indexed query with brute force across boundary, movement, knockback, teleport and spawn fixtures |
| A08 | native_ui.gd constructs controls programmatically and reparents controls made by main.gd. build_tree checks each pair with string contains; refresh serializes state into a string and rebuilds body | Native .tscn screens, explicit signals and revision-based view models. Precompile graph edges, recycle visible cards, update only changed properties | No lost scroll/selection after purchase, keyboard/touch tests, correct edges, no duplicate invisible menus |
| A09 | _draw emits battlefield, static background, each sprite, health bar and effect each redraw; 13 WebP assets are wrapped in a 425 KB base64 JSON bundle | Use imported Godot textures, atlas regions and persistent static background. Separate visual state and interpolated positions. Batch high-count enemies/projectiles if measured beneficial | Correct layering, visual equivalence; profile graphical Windows build and target display |
| A10 | _flush_progress serializes the whole profile and save_io.write validates/backs up the previous file; currently per-tick batching still blocks on disk | Separate immutable save snapshots and single ordered writer. Keep immediate barriers for merchant, prestige and resolved outcome, recovery and shutdown. Choose whether combat reward checkpoints may be coalesced only with explicit durability contract | Disk fault, crash/reload, out-of-order write, save schema compatibility, sandbox isolation |
| A11 | Benchmark workflow 49340071753 passed smoke/startup/bug regression but timed out during baseline after 300 seconds (124); no timing report or candidate comparison | Separate case processes, output each case immediately, bound workload and process timeout, collect p50/p95/p99 tick time and memory, explicit failure status; compare replay traces, not just end-state digest | No speedup claim until same-runner comparisons actually finish; separate CPU, UI, disk and rendered-device results |

## Proposed structure

```
godot/
  data/                   # approved catalogue, stable IDs
  core/
    campaign_state.gd
    battle_world.gd
    compiled_loadout.gd
    entity_store.gd
    combat_event.gd
  combat/
    spawn_system.gd
    targeting_system.gd
    movement_system.gd
    damage_system.gd
    status_system.gd
    summon_system.gd
    projectile_system.gd
    reward_system.gd
    heroes/              # class-specific behavior; reusable primitives
    bosses/
  services/
    merchant_service.gd
    save_service.gd
  presentation/
    battle_view.tscn
    campaign_map.tscn
    merchant.tscn
    skill_tree.tscn
    collection.tscn
  tests/
    replay/
    unit/
    integration/
    benchmarks/
```

This is a proposal, not a claim these files exist. Avoid an all-at-once engine rewrite: preserve current synchronous order, RNG sequence, continuous damage timing, capture semantics, wave/boss rules, stable catalogue IDs, and existing save profile. Introduce the new engine behind the existing controller and compare it to the old one until accepted. No need for C++, a general-purpose ECS, multithreaded battle logic, or per-actor scene-node processing unless later profile evidence warrants it.

## Execution priorities

1. Repair and isolate the benchmark harness, profile measured hot paths, lock deterministic replay fixtures.
2. Extract pure gameplay state and remove retired runtime branches; compile catalogue and loadout.
3. Migrate typed entities, ordered event/damage pipeline, spatial and status systems.
4. Rebuild presentation and save boundaries with native scenes and explicit APIs.
5. Run one consolidated acceptance milestone: migration coverage, every upgrade effect, seeded replay comparison, save/reload faults and rendered profiling. Keep balance unchanged and previous importable branch available.

A CPU-only CI benchmark cannot certify GPU frame rate, input feel, or Windows performance. The user can import the previous verified branch now; no need to delay import for this audit.
