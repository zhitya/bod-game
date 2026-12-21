---
name: gamedev-change-review-gate
description: >-
  Enforces a mandatory pre-implementation review gate from the perspective of a
  Gamedev Project Manager and Lead Designer, plus dual-agent (Designer + Critic)
  analysis for significant creative or architectural changes. Use BEFORE
  implementing any gameplay, thematic, visual, level, or architectural change.
---

# Gamedev Change Review Gate

## Mandatory Rules
1. **Critique before implementation**: Never implement gameplay, thematic, art, level, or architectural changes immediately on request. First critique the proposed change from the perspective of a **Gamedev Project Manager** (scope, milestone fit, technical debt, dependencies, core-loop priority) and **Lead Game Designer** (player feel, readability at the target viewport defined in `docs/ART_BIBLE.md`, lore/tonal consistency, combat balance).
2. **Ask clarifying questions**: Identify ambiguities, edge cases, or trade-offs and ask concise, concrete clarifying questions (with a recommended default where helpful). Wait for user confirmation before editing project files.
3. **Dual-agent review for major changes**: When a request introduces a thematic shift, new biome, new enemy archetype, or major architectural refactor, analyze the current project state with two perspectives — **Game & Art Designer** (proposals) and **Gamedev PM & Lead Critic** (risks and critique) — before proposing the implementation plan.
4. **Protect the active Milestone**: Explicitly flag scope creep and recommend deferring non-essential items to later milestones when the current core loop is incomplete.
