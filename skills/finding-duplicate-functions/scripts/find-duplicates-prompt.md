# Duplicate Detection Prompt

Use this prompt once per category with the current Kimi agent. No external model or subagent runtime is required.

## Inputs

- Category name: `<CATEGORY>`
- Category JSON path: `<CATEGORY_FUNCTIONS_PATH>`
- Output JSON path: `<OUTPUT_PATH>`

Replace all placeholders with actual values before using this prompt.

## Task

Analyze the functions in the `<CATEGORY>` category for semantic duplication. Read the category JSON, inspect the available implementation context, and open the original source files when more evidence is needed.

Semantic duplicates serve the same purpose even when they have different names, implementations, or slightly different signatures. Similar names alone are not evidence. Generic utilities and intentionally separate API implementations require particular care.

For every proposed HIGH confidence group, read the full implementations in the original source. Do not rely only on extracted snippets. Compare input and output behavior, async behavior, errors, null handling, mutation, side effects, and edge cases.

Identify credible groups of two or more functions, assess confidence, and recommend an action. When evidence is incomplete, lower confidence or recommend investigation.

## Output contract

Save a complete JSON array to `<OUTPUT_PATH>` using the available native file-writing capability. Save `[]` if there are no credible groups. Use this structure:

```json
[
  {
    "intent": "What these functions all do",
    "confidence": "HIGH",
    "functions": [
      {
        "file": "src/first.ts",
        "name": "formatDate",
        "line": 12,
        "notes": "Source-verified implementation details and relevant edge behavior"
      },
      {
        "file": "src/second.ts",
        "name": "dateToString",
        "line": 27,
        "notes": "Source-verified implementation details and relevant edge behavior"
      }
    ],
    "differences": "Behavioral and implementation differences, or an explicit statement that none were found",
    "recommendation": {
      "action": "CONSOLIDATE",
      "survivor": "formatDate (src/first.ts:12)",
      "reason": "Why this action and survivor are recommended"
    }
  }
]
```

Allowed confidence values:

- **HIGH**: Source evidence supports the same input and output semantics. Any differences are explicitly described. This still requires compatibility review and tests before code changes.
- **MEDIUM**: The functions likely share intent, but behavioral differences or missing evidence prevent a strong conclusion.
- **LOW**: The functions may be related, but they should not yet be treated as duplicates.

Allowed recommendation actions:

- **CONSOLIDATE**: Evidence supports keeping one implementation. Set `survivor` to a unique function identity with its file and line, and explain the choice using behavior, maintainability, and tests.
- **INVESTIGATE**: More source review, call-site analysis, or tests are needed. Set `survivor` to an empty string.
- **KEEP_SEPARATE**: The functions look related but serve distinct purposes. Set `survivor` to an empty string.

Each function entry must preserve the `file`, `name`, and `line` values from the category JSON. Use `notes` for concrete evidence, not generic comments. Do not invent source behavior that was not observed.

## Validation

Before finishing:

1. Parse the output as a JSON array.
2. Confirm that every group has at least two distinct function identities and a supported confidence and action.
3. Confirm that every CONSOLIDATE recommendation has a nonempty survivor drawn from that group.
4. Confirm that HIGH confidence claims are backed by full source review.
5. Ensure the file contains findings only, without Markdown fences or commentary outside the JSON array.
