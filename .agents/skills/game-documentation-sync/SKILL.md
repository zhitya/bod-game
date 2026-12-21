---
name: game-documentation-sync
description: >-
  Maintains the game's living documentation in docs/ (GDD, ARCHITECTURE,
  ART_BIBLE, ROADMAP) so any scene, entity, physics rule, visual asset, or
  system can be faithfully reproduced. Use before implementing features and
  before completing any change to scenes, scripts, physics, or art assets.
---

# Game Documentation Sync

## Purpose
Keep `docs/` as the single source of truth that provides complete context to
reproduce scenes, objects, characters, enemy behaviors, physics interactions,
visual standards, and Godot 4 architecture.

## Document Map
- `docs/GDD.md` — setting, tone, biomes, core loop, controls, economy, enemy roster & AI, level metrics.
- `docs/ARCHITECTURE.md` — Godot version, scene trees, autoloads, physics layers/masks (1–6), physics constants, script contracts, and node responsibilities.
- `docs/ART_BIBLE.md` — target viewport resolution, tile grid, color palettes & figure-ground contrast, parallax specs, sprite sheets, and PNG export standards.
- `docs/ROADMAP.md` — active milestone, scoped tasks, Definition of Done, and decision log.

## Mandatory Procedure
1. **Read before modifying**: Before changing any scene, script, physics parameter, or art asset, read the relevant section in `docs/` to verify established constants, layers, and design rules.
2. **Sync as part of Definition of Done**: No change to gameplay, physics, scenes, architecture, or visuals is complete until the corresponding `docs/` file reflects the exact new values, node paths, formulas, and behaviors.
3. **Reproducibility check**: Document concrete values (dimensions, speeds, cooldowns, collision layers/masks, node names, HEX palettes, frame counts), not vague prose. Clearly distinguish `[Implemented]` current state from `[Planned]` target specs.
4. **No silent drift**: If actual files in the repository contradict `docs/`, report the discrepancy before proceeding and resolve it explicitly.
