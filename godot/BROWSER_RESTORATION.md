# Browser-to-Godot play-feel correction
Reference: browser main v1.20.1, game-core.js, game-arcade.js, game-render.js, tower-fire.js, campaign-ui.js, interim-art.js and balance-config.js. Compared against Godot Test 001 (c5fa4f2f1f04135851583da564200025acab661a).

## Root cause
Prior validation mostly established native-to-native equivalence and individual mechanic availability, not browser-to-native behavioural equivalence. The native port omitted meaningful movement and presentation behaviour. Base stats and enemy slot counts mostly matched; the v1.21 Mage and Bounty Hunter values deliberately differ from the browser. The fix does not roll back those later approved values.

| Original browser contract | Godot correction |
| --- | --- |
| Uniform area random annulus, independent placements, 0.95 spacing | combat/arcade_movement.gd deploy_position |
| Fixed 3:2 world with height 19.5 units, diagonal detection | Shared field and scale; targeting_system |
| Local idle patrol, smooth steer, tower corner waypoint graph, stop at range | arcade_movement and battle_system |
| Solid footprint, nearby collision grid, weighted boss push resistance | arcade_movement |
| Living target commitment, decoy/bone pile lure and ethereal rules | targeting_system |
| Hero wind-up 20%, recovery 80%, first contact delay for minions | battle_system, hero_system and typed states |
| Face-specific tower approach, minion contact reset, Wraith fallback | battle_system |
| Pack reveal at each deployed position, discovery and auto-resume | native_ui, battle_view |
| 1/2/4 speed, pause, aimed reticle, inspection, rescue UI | main, native_ui and battle presentation |
| Original backdrop, slime, tower, Recruit assets | native_art uses included interim art with settings toggle |
| Persistent battle results and reward feedback | native_ui, death_system and battle_foreground_fx |

## Verification and caveats
Run `godot --headless --script res://tests/browser_playfeel.gd` from the project. It verifies the behaviours directly, including real paid reveal sequencing with an isolated profile. Existing native regression checks still run. Native-to-native replay digests are intentionally different; movement and hit timing have changed. No browser runtime was available locally: this restoration uses the browser implementation as the source reference rather than pretending a whole-campaign playback is identical.

A preliminary same-machine 20 simulated second synthetic stress test (24 starting heroes, invulnerable crowds) yielded mean step times in ms: 100 enemies 5.47 → 6.75, 250 14.06 → 14.90, 500 24.79 → 33.67. These are intermediate build results with different summoned counts and not a controlled microbenchmark of movement. Restoring collision and navigation costs CPU, particularly at unrealistic densities. No claim of 60 FPS at 500 enemies. No physical-device certification.

The next acceptance step is hands-on comparison of the actual opening attempts, then progressively later stages; refine only documented discrepancies without prematurely changing balance.
