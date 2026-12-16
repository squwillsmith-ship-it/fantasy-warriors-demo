# Fabled Company engine v1.23 candidate
Baseline: 06b4f1aa61779f8fbbef80134aeadd207beff279 (verified v1.22).
No changes to balance data, gameplay catalogue, save format or project identifier.

## Checkpoints
- 1.23.1: central identity allocation, registration, removal, movement and stable summon compaction; active status and bleed target sets.
- 1.23.2: profile/campaign/merchant/combat backing state objects, compatibility properties, capped allocation-free spatial count, direct capture and boss identity lookup.
- 1.23.3: separate animation state, persistent terrain, actor renderer, health/status overlay CanvasItem, foreground effects CanvasItem; cached per-frame enemy lookup.
- 1.23.4: reverse-insertion due-event draining, in-place queue compaction, production lifecycle regression fixture, automated verification and 100/250/500-enemy stress runs (1,200 ticks each).

- 1.23.5: reusable broad-phase candidate arrays and cached active-effect snapshots; invalidation tests.

- 1.23.6: direct typed combat-state references in hot systems and typed targeting scans.
- 1.23.7: remove idle zone scans, avoid death snapshots when no deaths occur, direct state references in shared rules and avoid redundant compaction writes.

- 1.23.8: streamline externally edited fixture reconciliation, avoid empty effect allocation and lazy-load sanctuary modifiers.

## Acceptance
Compare the same five deterministic combat traces against v1.22; scripted campaign equivalence; Godot import/start, gameplay/engine/save regressions, rendered visual review, crowd stress logs. Record results only after CI reports them.
The state facade is transitional: storage is separated, not all service APIs. Continuous damage retains original per-tick timing. Spatial indexes still synchronize at phase boundaries, but movement is routed centrally. Actor-attached effects remain in the actor renderer for ordering; foreground effects and overlays are separate. Moving overlays above sprites changes visual compositing intentionally, not gameplay. Real GPU/device FPS, exhaustive hero interactions and prolonged organic campaigns are not certified. Stress fixture is synthetic and uses invulnerable targets to sustain load.
