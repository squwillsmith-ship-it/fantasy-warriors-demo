# Fantasy Warriors — Godot migration 0.10

**Gameplay integration milestone. Not full browser parity, not a release candidate.**

Open this directory's `project.godot` in Godot 4.3 or newer (standard GDScript edition). Compatibility renderer, landscape 1152×768. F5 runs the project. The Godot 4.3 GitHub Actions runner imports the project on ordinary migration pushes; the full regression suite and main-scene launch run for commits containing `[milestone]` or manual workflow dispatches.

## Source and native gameplay

The native branch uses the exact data export from browser audit branch `audit-v1.20.2`, including 15 heroes, five packs, ten stages, 228 ordinary and 120 Legacy nodes. Existing browser source files remain unchanged. The later approved designs are not yet reconciled with this audit snapshot.

- All 15 hero baseline attacks and specials, all ten boss encounters, enemy wave/elite/mutation scheduling, faction invasions, Goblin Thief coin theft, summons, capture and rescue, all four spells and tower upgrade mechanics have native implementations.
- All 348 audit upgrade IDs are enabled (228 ordinary, 120 Legacy). Representative effects and progression are covered by regression tests; not every interaction or exact timing has been proven equivalent. General, Mythic, and Legacy economy hooks are now included.
- Campaign gateways, class challenges, voluntary prestige payouts/resets, persistent Legacy purchases and mutation/faction Shards. Ordinary unlocks and class kills reset on prestige. Persistent skin discovery/collection and box duplicate protection use the audit rules.
- Merchant packs, contracts, boxes, golden/mixed products, pity, free/paid rerolls, reservations, commissions and preparation-stock persistence. Native save records campaign/Endless state and skin collection. A restored preparation validates stage, prestige, unlocked tiers, flags and finite stock; active battles are not resumable. Browser backup import is not implemented.
- Endless gameplay cycles enemy families, uses every-fifth-wave bosses, scales normalized enemies, awards Shards on qualifying kills and saves a best wave record. Full audit scorecard/session parity and reload behavior still need expanded acceptance tests.
- Black Market developer-only transactions implement nine of the ten product concepts (Duo Pack excluded), including Golden Pack, Mercenary Company, Phoenix Feather, Cursed Idol, Royal Guard, Blood Moon, Lucky Dice, Royal Loot Box and Shard Pouch. The one-coin developer transaction cost and improved skin weights are expressly temporary and do not establish campaign balance. Test rewards do not change persistent campaign currency or skins. Campaign activation remains blocked on the approved Bounty Hunter bounty-cap/final-perk trigger, combined-unit design, and final prices/odds. Ordinary Golden Packs still follow the older audit merchant until design reconciliation.
- Placeholder circles, searchable skill list and basic Control UI; final art, animation, menu flow and audio are not integrated.

## Verification

The full integrated gameplay regression and main scene launch passed on Godot 4.3 in GitHub Actions run **49312129312** (code and tests commit fb4d5568d6b9d5902f7378051f74aa17ec7a89c0). Earlier checks also passed. This is representative headless acceptance evidence, not proof of every upgrade, Windows/mobile visuals, full campaign balance, or crash-safe transaction behavior. Smoke fixtures disable real persistence and test preparation snapshot restoration in memory.

From the repository root:

```sh
godot --headless --path godot --editor --import
godot --headless --path godot --script res://tests/smoke.gd
```

On Windows use the Godot console executable's full path or add it to PATH.

## Remaining major phases

1. Reconcile current manifesto and newer ordinary/Legacy tree-editor JSON, Bounty Hunter, duo pairing/unlocks, Black Market and other later approved changes. Preserve audit data until differences are explicitly mapped. Complete remaining AI/steering/collision and exact gameplay parity gaps; do not treat registry counts as proof of effect correctness.
2. Build native campaign menus/map, graphical skill trees, merchant opening/collection scenes, battle HUD and developer lab, then integrate final graphics, animations and audio.
3. Consolidated seeded campaign simulations, browser/native comparison, exact timings, economy balance, persistent save and performance tests, then Windows/mobile playtesting. Full regression at significant milestones rather than individually testing every small edit.

Native simulation currently uses a central scene controller and separate rules services for merchant, progression, boss actions, hero upgrades, campaign and Black Market. Existing browser build remains the reference until acceptance gates pass.
