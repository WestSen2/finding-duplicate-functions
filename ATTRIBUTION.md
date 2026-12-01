# Attribution

## Upstream source

- **Original author:** Jesse Vincent
- **Source repository:** https://github.com/obra/superpowers-lab
- **Exact skill source:** https://github.com/obra/superpowers-lab/tree/51111f74f24058117752d9aa917cb19859f8ec86/skills/finding-duplicate-functions
- **Upstream commit:** `51111f74f24058117752d9aa917cb19859f8ec86`
- **Original skill:** `skills/finding-duplicate-functions`
- **License:** MIT License
- **Copyright:** Copyright (c) 2025 Jesse Vincent

The full upstream MIT license is preserved in this repository's `LICENSE` file.

## Kimi Work adaptation

The Kimi port is credited in the generated plugin metadata to WestSen2. The conversion retains the upstream extraction, categorization, category-splitting, duplicate-analysis, and reporting workflow, with these concrete changes:

1. Generated a skill-only Kimi plugin scaffold, manifest, and locale structure with the official plugin generator.
2. Rewrote the skill guide for native Kimi file analysis and removed named-model, external CLI, and mandatory subagent assumptions.
3. Reworked both prompt templates with explicit input paths, complete JSON output contracts, source-verification requirements, chunk handling, and validation steps.
4. Added command dependency checks and argument validation to the extraction script.
5. Added categorized-input validation and safe category-name checks before filenames are created.
6. Added strict findings validation, empty-directory handling, clearer recommendation formatting, and human-review wording to report generation. Malformed JSON findings now fail instead of being silently omitted.
7. Added workspace-oriented output guidance, prompt-injection boundaries, coverage checks, and explicit analysis-only behavior.
8. Added this attribution, installation and usage documentation, and a complete Simplified Chinese locale.

No upstream source snapshots are modified by this port.
