---
name: godot-pixel-asset-and-scene-gate
description: >-
  Validates pixel-art assets and Godot 4.8 scene/script changes against the
  project's technical and post-virus art standards. Use whenever importing or
  creating sprites, tiles, backgrounds, enemies, levels, or physics scripts.
---

# Godot Pixel Asset & Scene Gate

## Asset Validation Checklist (before placing into `assets/`)
1. **Format & Transparency**: Sprites and overlays MUST be `32bpp RGBA` with true alpha transparency — never baked-in checkerboard backgrounds or `24bpp RGB` sprites.
2. **Native Pixel Grid**: Match the target viewport resolution and tile grid defined in `docs/ART_BIBLE.md` (no mixels, no anti-aliased AI artifacts, consistent outline color per `docs/ART_BIBLE.md`).
3. **Directional Clarity**: Movable characters, enemies, and projectiles must face right by default (`facing = +1`) with a clear visual front so `flip_h` / rotation reads unambiguously.
4. **Post-Virus Environmental Storytelling & Readability**:
   - Tone follows stylized dark-arcade (~12+) as defined in `docs/GDD.md` and `docs/ART_BIBLE.md`.
   - Urban/man-made backgrounds must convey lack of cleaning and maintenance.
   - Natural backgrounds must convey viral impact on fauna (mutations or remains).
   - Backgrounds must maintain low saturation/contrast (figure-ground rule) and avoid using reserved active-threat accent colors defined in `docs/ART_BIBLE.md`.
5. **Mood-Tint Readability**: When applying per-level color shifts (`LevelMoodData` / `CanvasModulate`), verify that active enemies, enemy bullets, and player projectiles remain clearly readable against terrain and background.

## Godot 4.8 Scene & Script Checklist
1. **No level hardcoding in actors**: Level bounds, camera limits, spawn points, and kill zones belong to the level scene, never hardcoded inside `player.gd` or enemy scripts.
2. **Modern Godot 4.8 nodes**: Use `TileMapLayer` (not legacy `TileMap` or repeated `Sprite2D` stacks) for terrain, and `Parallax2D` for layered backgrounds.
3. **Collision contract**: Verify every `collision_layer` and `collision_mask` against the 6-layer matrix in `docs/ARCHITECTURE.md`; projectiles must handle hurtbox/body interaction consistently.
4. **Local Time Scale for Slow-Mo**: For bullet-time / slow-motion mechanics, scale enemy, projectile, and boss delta via a dedicated local `GameState.enemy_time_scale` rather than mutating global `Engine.time_scale`, keeping player controls responsive.
