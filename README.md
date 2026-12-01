# Finding Duplicate Functions

A skill-only Kimi Work plugin for finding JavaScript and TypeScript functions that serve the same intent despite different names or implementations. It combines portable candidate extraction with native Kimi semantic analysis and produces a prioritized Markdown report.

The plugin analyzes code and recommends candidates. It does not refactor, edit callers, or delete functions automatically.

## What it does

- Extracts likely function and method declarations from `.ts`, `.tsx`, `.js`, and `.jsx` files.
- Excludes common test paths by default, with an option to include them.
- Uses Kimi to assign each function to a domain category.
- Splits categories with at least three functions into focused JSON inputs.
- Guides source-verified semantic comparison and confidence assessment.
- Generates a Markdown report grouped by HIGH, MEDIUM, and LOW confidence.

This approach targets semantic duplication that copy-paste detectors can miss. It complements syntactic clone detectors rather than replacing them.

## Dependencies

The bundled scripts require:

- A Unix-like environment with Bash 3.2 or newer
- [ripgrep](https://github.com/BurntSushi/ripgrep), invoked as `rg`
- [jq](https://jqlang.github.io/jq/), for JSON processing

Categorization and duplicate analysis use the current Kimi agent's available native file reading, searching, and writing capabilities. No external model CLI, subagent service, Node.js runtime, Python package, or MCP server is required by the skill. Node.js and a project test runner are needed only if a later, separately requested consolidation runs the target project's tests.

Check the script dependencies before use:

```bash
command -v bash
command -v rg
command -v jq
```

If `rg` or `jq` is unavailable, install it with your preferred package manager. A native file-search fallback is possible for a smaller audit, but it does not provide the same extraction coverage.

## Manual Kimi Code skill installation

From this plugin repository's root directory, copy the skill into the Kimi Code agents skill directory:

```bash
mkdir -p ~/.kimi-code/skills
cp -R skills/finding-duplicate-functions ~/.kimi-code/skills/
cp LICENSE ~/.kimi-code/skills/finding-duplicate-functions/LICENSE
```

The installed skill entry point should be:

```text
~/.kimi-code/skills/finding-duplicate-functions/SKILL.md
```

Kimi Code also supports `~/.agents/skills/` for portable user skills and `.kimi-code/skills/` or `.agents/skills/` for project skills. Invoke the installed skill manually with `/skill:finding-duplicate-functions`.

Start a new Kimi Code session if the client does not discover newly copied skills in the current session. No plugin registration or setup script is required for this manual installation.

## Usage examples

After installation, ask Kimi Code in natural language:

- “Audit `src/` for same-intent TypeScript functions, exclude tests, and save a Markdown report in the current workspace.”
- “Find semantic duplicates in these JavaScript utility modules. Read the full source before marking any group HIGH confidence.”
- “Include test helpers in this duplication audit and explain which categories were too small for automated analysis.”
- “Review the duplicate report and identify candidates that need call-site analysis before consolidation.”

The report is the end of the default workflow. Ask separately if you want a specific, reviewed consolidation implemented.

## Scripted workflow

The skill guide contains the full procedure and evidence rules. The core commands are:

```bash
SKILL_DIR="$HOME/.config/agents/skills/finding-duplicate-functions"
SOURCE_DIR="/path/to/project/src"
WORK_DIR="/path/to/analysis-output"

mkdir -p "$WORK_DIR" "$WORK_DIR/duplicates"

bash "$SKILL_DIR/scripts/extract-functions.sh" \
  "$SOURCE_DIR" \
  --output "$WORK_DIR/catalog.json"

# Follow scripts/categorize-prompt.md with Kimi and write categorized.json.

bash "$SKILL_DIR/scripts/prepare-category-analysis.sh" \
  "$WORK_DIR/categorized.json" \
  "$WORK_DIR/categories"

# Follow scripts/find-duplicates-prompt.md once per category and write
# one JSON array per category into "$WORK_DIR/duplicates".

bash "$SKILL_DIR/scripts/generate-report.sh" \
  "$WORK_DIR/duplicates" \
  "$WORK_DIR/duplicates-report.md"
```

Use fresh output directories for separate runs. Existing category files are not cleaned automatically, so reusing a directory can mix stale analysis with current results.

Useful extraction options:

```text
--context 30                 Capture more implementation context
--types "*.ts,*.tsx"         Restrict scanned file types
--include-tests             Include common test files and directories
```

## Limitations

- Extraction uses regular expressions and ripgrep, not an AST parser. Indented declarations, some arrow functions, object methods, decorated code, minified files, and unconventional formatting can be missed.
- Ripgrep's normal ignore and hidden-file rules apply. Generated, vendored, or ignored source may need a separate, explicit review.
- Captured context is line-bounded and can truncate long implementations. HIGH confidence findings require reading the full original source.
- Semantic similarity does not prove behavioral interchangeability. Call-site behavior, errors, side effects, async behavior, and tests still need review.
- Categories with fewer than three functions are skipped by the splitting script. Review them manually for an exhaustive audit.
- Large repositories can exceed practical analysis context. Chunk the catalog, validate merged identities and counts, and track which categories were actually analyzed.
- The scripts target Unix-like Bash environments. Native Windows and other environments without the stated dependencies are not supported by the bundled workflow.
- The report generator validates JSON structure, but it cannot verify whether the semantic conclusions are correct.

## License and attribution

Copyright (c) 2025 Jesse Vincent. The upstream project and this port are distributed under the MIT License. See `LICENSE` and `ATTRIBUTION.md` for the exact source revision and porting changes.
