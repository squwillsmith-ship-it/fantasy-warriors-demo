# Fantasy Warriors — visual development checkpoint

Branch: godot-visual-v1.21. Baseline: godot-clean-v1.21 (c3a434a5469ca7a261a56eeb03e1337d5198b0a5).
Scope: first-pass visual candidate, not final commercial art. Preserve the existing runtime, balance, save format and landscape composition. No new gameplay mechanics or unapproved duo pairings were introduced.

## Completion register
Statuses distinguish structural integration from visual approval. An imported nonempty frame does not establish animation quality.

| Area | Status | Evidence / outstanding work |
|---|---|---|
| Baseline source and design audit | Implemented | Inspected Godot source, runtime design catalog, existing WebP artwork and master manifesto visual requirements. |
| 15 heroes | Integrated first-pass | 45 appearance rows, 12 frames each; distinct equipment, hairstyles and palettes. Character identity and silhouettes still need art-direction review. |
| Hero portraits / cards | Integrated first-pass | 15 dedicated portraits; existing card layout, new rarity borders and skin previews. |
| Idle, movement, attack, special, hit, defeat | Integrated first-pass | Pose selection in read-only battle view; action sheets contain additional defeat poses. Limited frame counts, not full hand-animated sequences. |
| Capture and rescue | Partial | Hero restraint/struggle/rescue poses, stage-colored strands, battle HUD and rescue action; ten bespoke capture-family animations remain outstanding. |
| Epic / Legendary | Integrated first-pass | All 15 heroes have both skin variants. Shared construction with palette and equipment variations; not 30 completely independent designs. |
| Summons / transformations | Partial | Hound, undead, young dragon, bear, werewolf, demon, totem and egg; spectral and other derived appearances reuse art; bespoke alpha/death-knight and all upgrade variants need review. |
| Duo units | Blocked by design | Not implemented in baseline; combinations and rules are not finalized. Do not invent mechanics. |
| Basic enemies / elites | Integrated first-pass | Ten families, eight poses per row; tier-related visual similarities remain. |
| Mutated enemies | Partial | Existing state receives aura/tint; dedicated mutated designs outstanding. |
| Stage / invasion bosses | Integrated first-pass | Ten stage bosses and three invasion bosses, eight 64x64 poses each; phase feedback and telegraphs. Detailed phase-specific sequences remain. |
| Ten stage environments | Integrated first-pass | Ten unique palettes and pixel terrain/edge layouts; atmospheric animation, decorations and final tower artwork outstanding. Endless uses existing stage routing. |
| Combat feedback | Partial | Class-specific cast/attack cues, tower projectile, necromancer beam, zone and telegraph effects, defeat poses, capture/rescue, four implemented spells. Exact per-upgrade visual feedback for all 160 runtime hooks, status icons, critical hits and all interactions not exhaustively audited. |
| Menus / map / HUD | Partial | New portraits, map pin art, battle portraits, low-HP feedback and status visuals. Original title/map/merchant/tower WebPs retained; no redesign of approved landscape layout. |
| Shop / Black Market | Integrated first-pass | Pack, individual, mixed, box, golden, shiny and product icon library; current offers mapped to art. |
| Skill trees | Partial | Shared category icons; not individual artwork for every upgrade. Existing layout and prerequisite data preserved. |
| Collection / skin preview | Integrated first-pass | Portraits and selectable rarity art. |
| Reveal / outcome motion | Partial | Staggered reveal, sparks, fade and outcome overlay; bespoke loot box opening, prestige ritual, complete page transitions, settings/loading polish outstanding. |
| Font / style | Partial | Existing UI font and composition retained; dedicated pixel font and full device layout QA outstanding. |
| Automated verification | Verified (automated) | Latest boss/portrait checkpoint passed asset smoke, startup, native checks, bugfix, architecture, replay, save and scripted campaign equivalence; see CI below. |
| Physical visual / device QA | Outstanding | Desktop and mobile rendered inspection, animation timing review, performance/memory measurement on representative hardware. |
| Audio | Outside this visual pass | No new audio. |

## Source asset specification
All new artwork is original pixel-grid SVG source, editable in a text/vector editor or rasterizable for Aseprite. SVG geometry consists of integer-aligned pixel runs, not smooth vector illustrations. Godot caches AtlasTexture cells. No new third-party art or font dependencies. Existing imported WebP sources and their prior licensing status are unchanged; their license provenance has not been independently audited. New art was authored for this project.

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

Hero rows are grouped in threes: common/default, Epic, Legendary. Hero order: knight, archer, mage, hunter (Bounty Hunter), barbarian, rogue, paladin, nun, priest, shaman, druid, warlock, beastmaster, necromancer, dragonkin. Creature stage rows grouped basic, elite, original fallback boss; rows 30–32 are original invasion fallback art, rows 33–40 correspond to hound, undead, young_dragon, bear, werewolf, demon, totem, egg. Dedicated boss atlas overrides original boss and invasion rows during combat. Portrait order matches hero order. Boss rows 0–9 match stage order; rows 10–12 represent invasion bosses. Terrain order matches runtime stage order. Interface row order is defined by NativeArt.UI_IDS. Sprite anchors use centered x and 88% of sprite height for feet. Do not alter combat geometry when editing art.

Stage order: Slime Pits, Fungal Forest, Goblin Camp, Bandit Hideout, Dragon's Lair, Sacred Citadel, Infernal Realm, Cursed Necropolis, Dark Cathedral, Final Rift. Runtime design names take precedence if changed later.

## Integration architecture
scripts/native_art.gd owns cached atlas references and selection; presentation/battle_view.gd maps world state to poses; presentation/pixel_fx.gd implements visual effects; scripts/native_ui.gd owns presentation widgets. Only core-side additions are an optional visual event signal and a presentation-only instant lightning emission. Simulation logic remains authoritative. No stat, economy or skill catalog edits.

## Persistent checkpoints
- 809da6b728: initial hero/creature/terrain import and native tests passed; run 49354351588.
- c761bed5ec: interface integration smoke passed; run 49355150905.
- 813aba89134e461dc8064d70695f9c1550d515a2: full combat visual checkpoint passed asset smoke, import, startup, native design and bugfix smoke, standalone architecture, save writer, deterministic replay and scripted campaign equivalence; run 49355984735. Organic campaign exploration was skipped.
- 76a28ee766ac83f74e0a5de12efabe4e77101fe7: dedicated boss and portrait asset coverage, full CI passed in run 49357644627. Asset smoke, import, startup, native checks, bugfix checks, standalone architecture, deterministic replay, bounded benchmark, ordered save and scripted campaign equivalence all succeeded. Seeded campaign exploration skipped. Physical render/device QA remains outstanding.

## Resume priorities
1. Preserve latest passing CI; fix any regressions revealed by rendered review before merging.
2. Run physical rendered review and representative device profiling; refine distinct faces, enemy silhouettes, motion and skin designs.
3. Produce remaining bespoke effect/capture/status/upgrade visual assets and replace retained illustration/tower/font assets.
4. Finish UI motion and loot/prestige/settings/loading polish, then repeat full tests and visual acceptance.
5. Keep duo art blocked until the runtime design is defined.

Open godot/project.godot in Godot 4.3 or compatible newer editor. The original clean branch remains available as rollback. This branch is a reviewable visual candidate; do not mark it fully complete or merge without final visual/device acceptance.
