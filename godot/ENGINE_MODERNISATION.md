# Fabled Company — engine 1.22 candidate
Baseline: c213beb27a62ac3378a085d5f1e9c15410c2c755 (hero-art-v3).
No catalogue, costs, coefficients, RNG rules, stage layout or save schema changes intended.
Keep the original project config name temporarily: Godot uses it for the user:// directory.

## Implementation checkpoints
- 1.22.1: typed identity registry; direct source/owner lookup; indexed acquisition and bounded Stage 10 neighbour counts.
- 1.22.2: persistent spatial buckets synchronized at original phase boundaries; deadline-gated typed delayed hits; skip empty bleed arrays; typed battle loop.
- 1.22.3: static terrain CanvasItem with stage-change invalidation, separate dynamic tower; typed renderer boundary.
- 1.22.4: typed damage functions; focused regression fixtures, expanded deterministic replay and percentile instrumentation; dedicated engine CI.

## Acceptance gates
- Godot 4.3 import and startup; focused engine, design, bug, architecture, save and visual tests.
- Five seeded before/after combat replays against the frozen artwork checkpoint; compare detailed trace hashes, not just totals.
- Scripted campaign equivalence; software-rendered visual review.
- Record same-runner tick timings and p50/p95/p99; no performance gain asserted before measurement.
- Actual target-device frame rate, GPU/memory profiling, full organic campaign and all-upgrade interactions remain separate requirements.

## Remaining scope
Continuous effects still advance each tick to preserve numerical timing. Delayed-hit scheduling is a deadline gate over the existing ordered queue, not a general event heap. Spatial grid synchronization still scans ordered arrays at phase boundaries; it reuses bucket storage and relocates changed memberships. Dynamic battlefield actors/effects still share a renderer; only static terrain is extracted. Keep dictionary compatibility for test fixtures and data catalogue. A larger state ownership split, active status registry, actor interpolation and GPU batching require separate measured acceptance. Do not merge this candidate before regression checks pass.
