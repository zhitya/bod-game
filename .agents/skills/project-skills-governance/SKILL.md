---
name: project-skills-governance
description: >-
  Governs how new permanent project instructions and workflow rules are added to
  or updated in workspace skills (.agents/skills/). Use whenever the user gives
  a new recurring instruction, process rule, art constraint, or engineering
  standard for the project.
---

# Project Skills Governance

## Mandatory Rules
1. **Capture recurring instructions as skills**: Any new standing instruction about how this game is designed, documented, reviewed, built, or validated must be persisted in `.agents/skills/<skill-name>/SKILL.md` (either updating an existing skill or proposing a new one).
2. **Draft and get explicit approval first**: Never write or modify files under `.agents/skills/` silently. Always formulate the complete, finished skill text (including frontmatter and concrete, testable rules) and present it to the user for explicit approval first.
3. **No duplication with `docs/`**: Skills define *how* work is executed and verified (workflows, gates, checklists). Game-specific data (numbers, lore, palettes, scene trees) lives in `docs/` and is referenced by skills, not duplicated inside them.
