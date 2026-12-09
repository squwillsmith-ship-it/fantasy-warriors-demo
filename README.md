# Fantasy Warriors — Playable Demo

**v1.20.2 maintenance candidate** — existing v1.20 gameplay; the v1.21.0 360-hero-node redesign is approved but not implemented.

- [Play main](https://squwillsmith-ship-it.github.io/fantasy-warriors-demo/)
- [Combat Balance Lab](https://squwillsmith-ship-it.github.io/fantasy-warriors-demo/balance-lab.html)
- [Skill Tree Editor](https://squwillsmith-ship-it.github.io/fantasy-warriors-demo/skill-tree-editor.html)
- [Master Gameplay Manifesto](https://docs.google.com/document/d/1Jg4X-tenlmFmtnbXrM7_f4z1uWIxIY-Ux9uEhomb3-M/edit)
- [Development Changelog](https://docs.google.com/document/d/1tvt0jo5JuApiYJygmR03QAItIahFNMXERtS2xk3Xxgg/edit)
- [Architecture](ARCHITECTURE.md) · [Build history](BUILD_HISTORY.md)

## Current runtime
Ten stages, 15 heroes (Hunter is still live), 228 ordinary purchases, 120 Legacy purchases, finite merchant, capture/rescue, spells, skins, prestige encounters and Endless. Starting coins 2, starting slots 1; stage Renown rates 1/2/3/4/5/6/8/10/12/15, elite 2×, boss 10×, completion floor 5×. Faction reward uses 2× stage rate plus Shard. Touch gameplay landscape-only. Skill editor local JSON is not the active game graph.

## Verification
From tools/balance: npm ci (or npm install if no lockfile), npx playwright install, npm run check, npm run smoke, node campaign-ui.test.mjs. Use FW_BROWSER=firefox or webkit for other engines. Historical manifesto snapshots are not live cost authority. Current profile and catalogue must agree. Back up browser progression before testing migrations. Full device/balance verification remains required before deploying v1.21.
