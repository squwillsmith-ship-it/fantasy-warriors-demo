# Fantasy Warriors — Godot migration 0.9

**Status: first native vertical slice, NOT feature parity or a verified release.**

Open this directory's `project.godot` in Godot 4.3 or newer (standard GDScript edition). Compatibility renderer, landscape 1152×768. Press F6 for the main scene or F5 to run the project. Godot 4.3 is installed by the migration branch GitHub Actions workflow on each relevant push. The initial native 0.1 import, smoke suite and launch passed in run 49299065454. Run the tests on your machine as well.

## Source and data integrity

This branch is based on the existing browser audit branch `audit-v1.20.2`, not a freshly designed game. The existing browser files are retained unchanged. `data/catalog.json` contains the exact exported live numerical profile, merchant catalogue, full skill catalogue and source blob identifiers: 15 heroes, 5 packs, 10 stages, 228 ordinary nodes, 120 Legacy nodes. Data availability is not implementation. The later design/editor changes outside this audit snapshot must be reconciled separately before parity sign-off.

## Native slice

- Native Node2D battle view; Control-based merchant, HUD and read-only full catalogue.
- Native audit merchant service: all five tier pools, seven product types, weighted offer/draw selection, eighth-draw rarest guarantee, affordable opening anchors, commissions, reservations, finite rerolls and nonstacking discounts. Persistent pity and opening counts are saved when packs are resolved. Campaign pack pools now follow purchased stage-cleared gateways; advanced merchant flags follow purchased Legacy nodes. Isolated developer testing remains available. Ordinary Golden packs remain in the audit implementation pending reconciliation with the later Black Market-exclusive design. Preparation stock is not yet persisted across app restarts, skins are not rolled yet, and pack opening is currently a deployment reveal rather than an animation.
- Black Market design preview: approved ten-product catalogue, three distinct slots, Duo Pack excluded until its pairing unlock, one-way return to normal merchant. Preview is developer-only and does not charge coins. Bounty Hunter prestige-3 unlock, product prices, run modifiers and rewards need the later design and supporting progression/duo/skin systems; they are not implemented.
- Baseline movement/attack stats for all 15 heroes (all selectable in developer mode), accelerating wave intervals, all ten baseline boss encounters, prestige-scaled elite/mutation scheduling, first-attempt protection, auto-firing aimed tower projectiles, and basic defeat/clear transitions.
- Knight Shield Bash, Archer Arrow Volley, Mage Chain Bolt and Mage basic splash are implemented at their unupgraded baseline. Outlaw and Devotion now also have baseline attack/ability implementations: Hunter bleed and trap slow; Barbarian cleave and frenzy; Rogue alternating attack and invisibility; Paladin ground damage and Aegis; Nun third-hit push and nonstacking sanctuary; Priest delayed ray and blessing. Occult and Mythic baseline mechanics now include Shaman weakening/splash and decoy totem, Druid line attack and bear form, Warlock death marks and siphon, Beastmaster whip focus and hounds, Necromancer ramping beam and death-triggered undead, and Dragonkin lunge/cone attack. Summons have owner attribution, lifetime and caps. Upgrade effects, exact timing/order, AI separation and positioning parity remain outstanding. All 15 hero baselines are implemented but not yet proven identical to the browser.
- Enemy mechanics include Slime hopping, Mushroom death spores, ranged Bandit/Imp attacks, first-hit shields, dashing, Wraith vulnerability, cultist rituals and Voidling group resistance; most elite signatures are implemented. Goblin Thief coin theft, faction invasions, shard payouts and full AI/collision parity remain outstanding. Boss rules are separated into boss_rules.gd. Generated enemies do not grant progression; transformations pay one boss reward. Isolated developer mode supports stage, prestige and first-attempt protection selection.
- Capture/rescue is active from the first stage: 5-second timeout, 10/20 taps, progress decay, captor lock/release, 1 HP rescue, 1-second invulnerability and two-rescue cap. Four manual spells and all audit spell/tower upgrade effects are available in isolated developer testing; campaign unlock prerequisites now work; prestige acquisition remains to be integrated. Tower projectiles support nearest segment hit, piercing, splash, twin shot and fifth-cycle overload. New rules live in battle_actions.gd.
- Stage-scaled Renown and minimum resolved-attempt progression, direct hero kill attribution and class quest coin bonuses; a searchable interactive upgrade list with structural tier/class gates, ordinary Renown and Legacy Shard purchases, stage milestones and explicit pending-effect locks. The supported registry currently permits 206/228 ordinary and 97/120 Legacy nodes, including data-driven additive stats, timed specials, tower and spells, and merchant flags. Remaining 45 effects are deliberately locked until implemented. The current audit snapshot is not the newer approved tree-editor design..
- Separate local native JSON save; campaign stage, Renown, initial upgrades, class kills, campaign completion. Browser backup import is not implemented. Developer test mode does not write progression. Native save also stores pack gates, run-highest, prestige counter, Shards, Legacy IDs and knowledge kill remainder. Native save is not a live battle snapshot.
- Placeholder circles, not the existing final art or full campaign UI.

## Recruit and Outlaw upgrade migration (0.8)

- All ordinary, veteran and Legacy branches for Knight, Archer, Mage, Hunter, Barbarian and Rogue are now enabled in the audit registry. New combat hooks cover blocking and retaliation, critical attacks, burns and nonrecursive death bursts, owner-specific bleed stacks, trap interactions, cleave counters and healing, Frenzy extensions, poison stacks and overload, and veteran/Legacy effects.
- The 0.8 automated suite passed in run 49307786043. Tests exercise representative mechanics for all six heroes, not every possible upgrade interaction. Remaining work includes exact status tick timing, browser parity simulations, later hero branches and reconciliation with the newer Bounty Hunter design.

## Devotion and Occult upgrade migration (0.9)

- Devotion and Occult ordinary, veteran and Legacy branches are now enabled in the audit registry. New native hooks implement shield ownership and consumption, Sanctuary healing and excess shields, combo bonuses, Priest damage brands and Blessing, totem damage and reformation, Druid transformation and vines, and Warlock sigil and siphon effects.
- Representative upgrade tests and the existing regression suite passed in run 49309413049. An initial Bear Form test exposed an expired-shield replacement bug; both generic shield and Aegis replacement checks were corrected. The Priest delayed-ray regression now isolates other damage and verifies the audit rule that caster death cancels pending hits.
- These checks are not exhaustive browser-to-Godot equivalence testing. Mythic branches and remaining general/Legacy effects, later design reconciliation, full progression and final UI remain outstanding.

## Verification

From the repository root using the Godot console executable:

```sh
godot --headless --path godot --editor --import
godot --headless --path godot --script res://tests/smoke.gd
```

On Windows use the Godot console executable's full path or add it to PATH. Smoke tests disable persistence and cover data counts, initial stock, purchase, deployment, spawn, pause, failure payout, shop upgrade, duplicate purchase, and developer isolation. The original smoke suite and native launch passed on Godot 4.3. The extended suite adds deterministic fixtures for Outlaw, Devotion, Occult and Mythic effects including summon expiry, owner attribution and beam retargeting. The 0.3 suite passed in run 49300931401. The 0.4 encounter suite covers all ten boss encounters, generated reward isolation, phase transitions, selected enemy defenses, prestige wave quotas and target commitment; see run 49302081637. The 0.5 suite passed in run 49302976555; coverage includes rescue escalation, timeout, decay, invulnerability, spell loadout/cooldowns, nonstacking healing, frost/ember, echo and tower tuning. The 0.6 merchant tests cover rarity pricing, seven product quantities, anchor guarantees, pity, reservations, finite stock, paid/free rerolls and sandbox isolation (run 49304181191). Black Market preview has separate assertions. The 0.7 campaign progression suite passed in run 49306466649, including gateway costs, kill gate, blocked pending effects, additive stats, spell purchase, Legacy merchant entitlement, and searchable upgrade list. Prestige reset and earning Shards remain future work. Physical pointer behavior and exact browser parity still need visual testing. Source JSON was parsed and counts checked before commit.

## Remaining migration gates

1. Reconcile current manifesto and newer tree-editor JSON with the audit snapshot; preserve stable IDs and distinguish approved design from implemented browser mechanics.
2. Port exact battle rules: exact hero and enemy attack timing, steering/separation, remaining statuses, exact capture/spell timing parity, remaining elite effects and faction invasions. Validate against seeded browser scenarios, not only approximate play feel.
3. Integrate merchant transaction persistence, Black Market unlock and actual effects; finish remaining skill effects, prestige resets and Shard earning, Legacy/Shards, prestige, collection/skins/loot boxes, Endless, and browser backup migration.
4. Rebuild title/menu, map, skill-tree editor/graph, battle HUD, pack opening, collection and developer lab as native Godot scenes. Integrate actual art and audio.
5. Run native headless acceptance tests and browser/native parity simulations, then Windows/mobile playtesting. Keep the existing browser build as reference until all required gates pass.

Architecture decision: this initial slice uses a single native script to establish a testable vertical loop. Split simulation, persistence, economy, skill effects and presentation into separate services/scenes before expanding the port. No changes were made to the original browser branch or its balance values.
