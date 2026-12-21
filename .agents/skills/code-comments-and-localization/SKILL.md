---
name: code-comments-and-localization
description: >-
  Enforces English-only explanatory code comments across all project scripts and
  trilingual (English default, German, Ukrainian) localization for all UI,
  dialogue, and newly generated levels. Use whenever writing or editing scripts,
  UI scenes, dialogue, or new levels.
---

# Code Comments & Trilingual Localization Standard

## Mandatory Rules
1. **English Code Comments**: All explanatory comments, doc-comments (`##`), and inline notes in every GDScript (`scripts/*.gd`) and helper script MUST be written in clear, concise English explaining intent, state transitions, physics formulas, and side effects.
2. **Supported Game Languages**: Every player-facing string (menus, HUD, shop upgrades, level titles, objective hints, boss names/warnings, cutscenes, and secret prompts) MUST exist in all three languages in `scripts/loc.gd`:
   - `en` — English (**default** for new saves)
   - `de` — German (*Deutsch*)
   - `uk` — Ukrainian (*Українська*)
3. **No Hardcoded UI/Level Strings**: New levels, enemies, bosses, weapons, and UI panels must resolve text via `Loc.t(key)` / `Loc.tf(key, args)` rather than hardcoding single-language strings inside `.tscn` or `.gd` files.
4. **Compact Fit at `640×360`**: Verify German (`de`) and Ukrainian (`uk`) translations fit cleanly inside `640×360` buttons and HUD bands without horizontal overflow or truncation.
