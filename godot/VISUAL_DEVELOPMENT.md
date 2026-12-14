# Fantasy Warriors — visual development checkpoint

Branch: godot-visual-v1.21. Baseline: godot-clean-v1.21 (c3a434a5469ca7a261a56eeb03e1337d5198b0a5).
Scope: second-pass visual candidate, not final commercial art. Prior verified Visual Build 1.0 remains at c2a58974bc872e5df9a609492c81b249fb33081f. Preserve the existing runtime, balance, save format and landscape composition. No new gameplay mechanics or unapproved duo pairings were introduced.

## Completion register
Statuses distinguish structural integration from visual approval. An imported nonempty frame does not establish animation quality.

| Area | Status | Evidence / outstanding work |
|---|---|---|
| Baseline source and design audit | Implemented | Inspected Godot source, runtime design catalog, existing WebP artwork and master manifesto visual requirements. |
| 15 heroes | Integrated first-pass | 45 appearance rows, 12 frames each; distinct equipment, hairstyles and palettes. Character identity and silhouettes still need art-direction review. |
| Hero portraits / cards | Integrated first-pass | 15 dedicated portraits; existing card layout, new rarity borders and skin previews. |
| Idle, movement, attack, special, hit, defeat | Integrated first-pass | Pose selection in read-only battle view; action sheets contain additional defeat poses. Limited frame counts, not full hand-animated sequences. |
| Capture and rescue | Integrated second-pass | Hero restraint/struggle/rescue poses, ten distinct animated restraint motifs (slime, mycelium, chain, rope, fire, holy seals, hooks, spirit ribbon, runes, void fragments), battle HUD and rescue action. Custom hand-drawn paired hero/captor sprite sequences still not present. |
| Epic / Legendary | Integrated first-pass | All 15 heroes have both skin variants. Shared construction with palette and equipment variations; not 30 completely independent designs. |
| Summons / transformations | Integrated second-pass | Hound, undead, young dragon, bear, werewolf, demon, totem and egg; dedicated Alpha Hound, Death Knight, enhanced wolf/demon/dragon forms activated by runtime states. Spectral copies reuse tinted hero art; primal-hound variant is available but not mapped to an unimplemented separate summon. Additional class-specific capstone effects remain. |
| Duo units | Blocked by design | Not implemented in baseline; combinations and rules are not finalized. Do not invent mechanics. |
| Basic enemies / elites | Integrated first-pass | Ten families, eight poses per row; tier-related visual similarities remain. |
| Mutated enemies | Integrated second-pass | Ten mutant variants have modified palettes, spikes/crystal accents and eight poses; tied to actual enemy.mutated state. |
| Stage / invasion bosses | Integrated first-pass | Ten stage bosses and three invasion bosses, eight 64x64 poses each; phase feedback and telegraphs. Detailed phase-specific sequences remain. |
| Ten stage environments | Integrated first-pass | Ten unique palettes and pixel terrain/edge layouts, stage-colored animated edge atmosphere, animated tower with four damage states. Endless uses existing stage routing; richer scenery still possible. |
| Combat feedback | Partial | Class-specific cast/attack cues, tower projectile, necromancer beam, zone and telegraph effects, defeat poses, capture/rescue, four implemented spells. Second pass added hit/heal/shield feedback from actual resolved damage, Archer basic critical cue, poison/burn/bleed/doom/stun/buff badges, and cone telegraphs. Exact per-upgrade feedback for all 160 runtime hooks and all critical paths not exhaustively audited. |
| Menus / map / HUD | Integrated second-pass | Original pixel-grid title/map/merchant/tower assets replace active WebPs, new portraits and status visuals. Existing layout and user-facing navigation preserved; original full-screen UI manifesto parity and physical-device readability remain unverified. |
| Shop / Black Market | Integrated first-pass | Pack, individual, mixed, box, golden, shiny and product icon library; current offers mapped to art. |
| Skill trees | Integrated second-pass | 435 ID-mapped icon compositions, generated from 20 semantic motifs with class/tier borders and rank marks. Not 435 independently illustrated scenes. Existing layout and prerequisite data preserved. |
| Collection / skin preview | Integrated first-pass | Portraits and selectable rarity art. |
| Reveal / outcome motion | Integrated second-pass | Staggered reveal, sparks, fade, outcome overlay, page transitions, successful skin-box reveal and prestige ritual. Reduced motion and effect settings; no full loading screen, as startup remains synchronous. |
| Font / style | Partial | Existing readable UI font and composition retained; dedicated pixel font and full device layout QA outstanding. Separate visual preference file controls reduced interface motion, extra particles and floating numbers. |
| Automated verification | Verified (automated) | Latest second-pass checkpoint passed asset smoke, startup, native checks, rendered fixtures, bugfix, architecture, replay, save and scripted campaign equivalence; see CI below. |
| Physical visual / device QA | Outstanding | Software-rendered Linux fixture screenshots cover all ten stages and menu states; physical desktop/mobile inspection, animation timing and performance/memory on representative hardware remain. |
| Audio | Outside this visual pass | No new audio. |

## Source asset specification
All new artwork is original pixel-grid SVG source, editable in a text/vector editor or rasterizable for Aseprite. SVG geometry consists of integer-aligned pixel runs, not smooth vector illustrations. Godot caches AtlasTexture cells. No new third-party art or font dependencies. Existing imported WebP sources are retained for rollback in JSON but are no longer decoded by the active NativeArt renderer. Their prior licensing status is unchanged and provenance has not been independently audited. New art was authored for this project.

| File (res://art/) | Cell size | Layout / count |
|---|---|---|
| hero_atlas.svg | 40x48 | 6 columns x 45 rows, 270 poses |
| hero_action_atlas.svg | 40x48 | 6 x 45, 270 additional poses |
| creature_atlas.svg | 40x48 | 4 x 41, 164 poses |
| creature_action_atlas.svg | 40x48 | 4 x 41, 164 additional poses |
| boss_atlas.svg | 64x64 | 8 x 13, 104 dedicated boss poses |
| portrait_atlas.svg | 64x80 | 5 x 3, 15 portraits |
| terrain_atlas.svg | 156x104 | 1 x 10, ten stage backgrounds |
| interface_atlas.svg | 32x32 | 8 x 5, 40 icons |
| variant_atlas.svg | 40x48 | 8 x 16, 128 variant poses |
| menu_atlas.svg | 390x260 | title and merchant, map cropped 390x190 |
| tower_atlas.svg | 48x64 | 3 x 4, 12 flag/damage poses |
| upgrade_atlas.svg | 32x32 | 20 x 22, 435 populated tiles |
| upgrade_index.json | n/a | stable ID-to-cell map for all 435 upgrades |

Hero rows are grouped in threes: common/default, Epic, Legendary. Hero order: knight, archer, mage, hunter (Bounty Hunter), barbarian, rogue, paladin, nun, priest, shaman, druid, warlock, beastmaster, necromancer, dragonkin. Creature stage rows grouped basic, elite, original fallback boss; rows 30–32 are original invasion fallback art, rows 33–40 correspond to hound, undead, young_dragon, bear, werewolf, demon, totem, egg. Dedicated boss atlas overrides original boss and invasion rows during combat. Portrait order matches hero order. Boss rows 0–9 match stage order; rows 10–12 represent invasion bosses. Terrain order matches runtime stage order. Interface row order is defined by NativeArt.UI_IDS. Sprite anchors use centered x and 88% of sprite height for feet. Do not alter combat geometry when editing art.

Stage order: Slime Pits, Fungal Forest, Goblin Camp, Bandit Hideout, Dragon's Lair, Sacred Citadel, Infernal Realm, Cursed Necropolis, Dark Cathedral, Final Rift. Runtime design names take precedence if changed later.

## Integration architecture
scripts/native_art.gd owns cached atlas references and selection; presentation/battle_view.gd maps world state to poses; presentation/pixel_fx.gd implements visual effects; scripts/native_ui.gd owns presentation widgets. Core-side additions are optional, opt-in presentation events for lightning, resolved damage/healing/shields, basic Archer critical hits, successful loot box and prestige. Events do not alter RNG, state resolution or statistics. Battle effect queue capped at 96 events; simulation-only worlds do not opt in. Simulation logic remains authoritative. No stat, economy or skill catalog edits.

## Persistent checkpoints
- 809da6b728: initial hero/creature/terrain import and native tests passed; run 49354351588.
- c761bed5ec: interface integration smoke passed; run 49355150905.
- 813aba89134e461dc8064d70695f9c1550d515a2: full combat visual checkpoint passed asset smoke, import, startup, native design and bugfix smoke, standalone architecture, save writer, deterministic replay and scripted campaign equivalence; run 49355984735. Organic campaign exploration was skipped.
- 76a28ee766ac83f74e0a5de12efabe4e77101fe7: dedicated boss and portrait asset coverage, full CI passed in run 49357644627. Asset smoke, import, startup, native checks, bugfix checks, standalone architecture, deterministic replay, bounded benchmark, ordered save and scripted campaign equivalence all succeeded. Seeded campaign exploration skipped. Physical render/device QA remains outstanding.

## Second-pass checkpoints
- 0a02cfd425292cca8f26f8a8589994467b69fd4e: new asset checks passed; native smoke caught Signal.has_connections() unsupported by Godot 4.3. Replaced with explicit presentation opt-in flag.
- b43a12573efd4c87ce2ee3b31c6489836467e287: regression run 49363537455 succeeded, including deterministic replay and scripted campaign equivalence; includes the active menus, tower, effects, skill icons, settings and ritual changes.
- 01f1dbfd53adadb7b168c687d4de642c4b66e10d: first Xvfb/llvmpipe actual-render fixture run 49363656362 captured 21 screenshots and reported Rendered visual review passed. Workflow still failed on ALSA unavailable audio device (no game script error). Screenshot upload was skipped.
- 2475594e095924a5c90cc13b39b47a23dcd7d3b5: rendered and regression checks with Godot Dummy audio, run 49363826004: all requested steps passed, including screenshot artifact upload, deterministic replay, scripted campaign equivalence, save writer and native tests. Organic campaign exploration was skipped. This is a software-render fixture check, not physical-device acceptance.

## Resume priorities
1. Inspect archived screenshot files for artistic/layout quality and fix any visual issues; final rendered workflow passed.
2. Refine class faces, skin silhouettes, elite individuality and detailed motion frames; physical desktop and landscape-mobile render/performance profiling.
3. Add bespoke visual effects for the remaining individually triggered upgrade hooks and all critical paths; detailed paired capture sequences and boss phases.
4. Dedicated pixel font, startup/loading screen polish, remaining original manifesto UI parity (including settings and full-screen layouts).
5. Keep duo art blocked until the runtime design is defined. Audio remains outside the visual pass.

Open godot/project.godot in Godot 4.3 or compatible newer editor. The original clean branch remains available as rollback. This branch is a reviewable visual candidate; do not mark it fully complete or merge without final visual/device acceptance.
