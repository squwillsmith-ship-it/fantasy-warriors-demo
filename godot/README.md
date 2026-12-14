# Fantasy Warriors — Godot v1.21 modernised native architecture

**Major design-reconciliation milestone; candidate, not final balance or release.** The previous tested audit implementation remains on `godot-migration` (0.10). The browser branches are unchanged. This branch uses its own native save, `user://native_design_v121.json`, to avoid silently interpreting old purchases as new effects.

Open `godot/project.godot` in Godot 4.3 or newer (GDScript, compatibility renderer). F5 runs the project. See [ARCHITECTURE.md](ARCHITECTURE.md) for the new gameplay modules, typed records, native scene shell, import guidance, replay measurements and remaining limitations.

## Source and reconciliation

Authority: [Master Gameplay Manifesto, consolidated design v1.21.0, audited 1 December 2026](https://docs.google.com/document/d/1Jg4X-tenlmFmtnbXrM7_f4z1uWIxIY-Ux9uEhomb3-M/edit). `data/approved-upgrades-v1.21.json` preserves the 360 approved hero effect descriptions and selected 32 Legacy entries. `data/catalog.json` preserves the older exact audit snapshot. `data/design-v1.21.json` is the candidate runtime profile. It uses fresh D-H and D-T identifiers for redesigned nodes, retains stable IDs for selected Legacy and tower/spell migration inventory, and retains internal hero ID hunter for Bounty Hunter. 

| Area | Candidate status |
|---|---|
| 15 heroes | Revised base stats and redesigned mechanics; 360 ordinary hero nodes (200 numeric entries, 160 event hooks). |
| Ordinary trunk | 20 ordered feature/economy purchases, cumulative scheduled kill quests 50/100/150/250/400, stage milestones 1/3/5/7/10, free pack gateways without prestige bypass. |
| Legacy | Exactly 32 selected permanent upgrades; 88 retired entries excluded. Revised Prepared Notes, scholarship, Legion Ledger and Frugal Victory. |
| Merchant | Tier-specific Expanded Wares, revised weights and box prices, reservation and finite rerolls, five ordinary and two Legacy slot expansions, no normal-shop Golden Pack. |
| Bounty Hunter and Black Market | Mark slow/amplification, shared cap 2/3/4, earned next-preparation coin bonus, P3 Black Market opportunity with three slots and one-way return to ordinary stock. Nine non-duo product concepts available in campaign with explicitly provisional prices/rarity odds. |
| Combat capstones | Heavenly Army spectral copies, Primal Instinct, Forbidden Ritual, Primal Avatar, Army of the Dead, Dragon Egg and other rank effects implemented as candidate logic. Exact interaction parity is unproven. |
| Progression and saves | Existing native prestige/skins/Endless retained, resolved-attempt top-up (no abandon top-up), persisted bounty and market preparation data. No old-save migration or compensation yet. |
| Tower/spell inventory | Existing 10 tower and 13 spell nodes retained as migration inputs. Arcane Ward and expanded per-tier branches not implemented. |

Total registered purchases: 403 ordinary (360 hero + 20 trunk + 23 tower/spell inventory), 32 permanent Legacy. Registration does not prove complete interaction correctness.

## Explicitly provisional or pending

- Knight costs follow manifesto's provisional schedule. Other hero and trunk costs are draft estimates, not balance-approved. Connected four-column hero grids and semantic prerequisites are provisional; do not mistake these for the user's final editor layout. Legacy uses the manifesto's provisional prerequisite repairs, not the final pyramid/Renown-spine layout. The earlier editor JSON discovered in Library predates the 360-node redesign and was not blindly imported.
- Duo pairings, combined abilities, odds, cost and user-placed links remain unfinalized. Duo Pack is excluded until these are defined; Black Market prices and enhanced skin odds are draft assumptions.
- New special geometry where unspecified (for example young-dragon breath) is provisional. No exhaustive combat effect audit, exact collision/steering/idle behavior parity, status-timing audit, complete save/reload/crash acceptance, or campaign/economy simulation has been done. No approved newer tower/spell grid imported. Final UI, graphics, animations and audio pending.
- Existing saves remain intact on the earlier branch. Define retired-node compensation and save migration before replacing production gameplay. The separate candidate profile avoids an irreversible conversion.

## Milestone verification

Godot 4.3 import, consolidated design smoke and native launch passed in [run 49316660741](https://github.com/squwillsmith-ship-it/fantasy-warriors-demo/actions/runs/49316660741), commit f89cd887340a40b4c9819d51e64a7272cb002ce4. Smoke covers catalogue registration, trunk, pack unlock, merchant gates, resolved vs abandoned floor, all-hero basic/special execution, Bounty Hunter, Heavenly Army, Dragon Egg and earned market snapshot restore. These are representative checks, not a fully validated balance or all-upgrade acceptance suite. The original audit smoke file remains historical on this branch; use `design_smoke.gd` for the new profile. Full tests run only at milestones or manual dispatch; ordinary pushes import.

```sh
godot --headless --path godot --editor --import
godot --headless --path godot --script res://tests/design_smoke.gd
```

## Next milestone

Build the actual native campaign interface, artwork, map, connected skill tree screens, shop/pack reveal, collection and battle portrait/HUD. Reconcile outstanding design items and run consolidated campaign/balance/interaction/performance and physical-device acceptance before replacing the earlier migration branch.

## Native UI and interim artwork milestone

Native presentation is now integrated on this branch. `scripts/native_ui.gd` retains controller-owned buttons and routes their transactions through the existing gameplay controller. `scripts/native_art.gd` decodes the original browser's 13 WebP assets from `data/interim_art.json` and renders terrain, tower, Recruit sprites/portraits, pack imagery and stage-one slime art. Other hero and enemy silhouettes are procedural placeholders, not approved final character art. The presentation includes a title menu, campaign map with current-stage route, finite merchant card stock and Black Market controls, connected upgrade graphs (trunk, class, tower/spells, Legacy), hero and skin collection details, isolated developer lab, paused deployment reveal with fade, battle wave/hero/tower/boss HUD, capture progress and spell controls. Graph connections reflect the provisional candidate catalogue, not the final editor layout.

Godot 4.3 import, expanded design/presentation smoke suite, and native scene launch **passed** in [run 49323147428](https://github.com/squwillsmith-ship-it/fantasy-warriors-demo/actions/runs/49323147428), code/test commit b953571593024ca83a0912ab72569b916b81f543. The checks cover asset decoding, screen construction/navigation, graph category selection, battle transition, and existing gameplay regressions. They do not prove visual layout correctness on every display, reveal animation timing, touchscreen interaction, or frame-rate performance. No final art, audio, animation sheets or UI visual parity certification is claimed.

Next: consolidated gameplay acceptance and balancing, remaining design decisions (duo links and final graph/tower/spell layouts), visual inspection and device testing. Continue using the separate candidate save profile until save conversion is approved.
