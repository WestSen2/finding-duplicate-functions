#!/usr/bin/env bash
# ABOUTME: Generates a human-readable report from semantic duplicate analysis
# Combines per-category duplicate findings into a prioritized Markdown report

set -euo pipefail

usage() {
    cat <<EOF
Usage: $(basename "$0") <duplicates-dir> [output-file]

Generate Markdown report from duplicate detection results.

ARGUMENTS:
    duplicates-dir    Directory containing per-category duplicate JSON files
    output-file       Output Markdown file (default: duplicates-report.md)

INPUT FORMAT:
    Each JSON file must contain an array of duplicate groups from Kimi analysis.

EXAMPLE:
    $(basename "$0") ./duplicates ./duplicates-report.md
EOF
    exit 0
}

if [[ "${1:-}" == "-h" || "${1:-}" == "--help" ]]; then
    usage
fi

if [[ -z "${1:-}" ]]; then
    echo "Error: duplicates directory required; use --help for usage" >&2
    exit 1
fi

if [[ $# -gt 2 ]]; then
    echo "Error: unexpected extra argument: $3" >&2
    exit 1
fi

DUPLICATES_DIR="$1"
OUTPUT="${2:-duplicates-report.md}"

if [[ ! -d "$DUPLICATES_DIR" ]]; then
    echo "Error: directory not found: $DUPLICATES_DIR" >&2
    exit 1
fi

if [[ -z "$OUTPUT" ]]; then
    echo "Error: output file must not be empty" >&2
    exit 1
fi

if ! command -v jq >/dev/null 2>&1; then
    echo "Error: required command not found: jq" >&2
    exit 1
fi

shopt -s nullglob
json_files=("$DUPLICATES_DIR"/*.json)
shopt -u nullglob

# Reject malformed findings instead of silently omitting report sections.
for f in "${json_files[@]}"; do
    if ! jq -e '
        type == "array" and all(.[];
            (.intent | type) == "string" and
            (.confidence == "HIGH" or .confidence == "MEDIUM" or .confidence == "LOW") and
            (.functions | type) == "array" and
            (.functions | length) >= 2 and
            all(.functions[];
                (.file | type) == "string" and
                (.name | type) == "string" and
                (.line | type) == "number" and
                ((has("notes") | not) or (.notes | type) == "string")
            ) and
            (((.differences // "") | type) == "string") and
            (.recommendation | type) == "object" and
            (.recommendation.action == "CONSOLIDATE" or
             .recommendation.action == "INVESTIGATE" or
             .recommendation.action == "KEEP_SEPARATE") and
            (.recommendation.reason | type) == "string" and
            (((.recommendation.survivor // "") | type) == "string") and
            (.recommendation.action != "CONSOLIDATE" or
             ((.recommendation.survivor | type) == "string" and
              (.recommendation.survivor | length) > 0))
        )
    ' "$f" >/dev/null; then
        echo "Error: invalid duplicate findings in $f" >&2
        echo "Each group needs intent, confidence, at least two functions, differences, and a valid recommendation." >&2
        exit 1
    fi
done

# Generate the report.
{
    echo "# Duplicate Functions Report"
    echo ""
    echo "Generated: $(date '+%Y-%m-%d %H:%M')"
    echo ""
    echo "This report contains semantic analysis candidates. Verify behavior and tests before changing code."
    echo ""

    high_count=0
    medium_count=0
    low_count=0

    for f in "${json_files[@]}"; do
        h=$(jq '[.[] | select(.confidence == "HIGH")] | length' "$f")
        m=$(jq '[.[] | select(.confidence == "MEDIUM")] | length' "$f")
        l=$(jq '[.[] | select(.confidence == "LOW")] | length' "$f")
        high_count=$((high_count + h))
        medium_count=$((medium_count + m))
        low_count=$((low_count + l))
    done

    echo "## Summary"
    echo ""
    echo "| Confidence | Count | Action |"
    echo "|------------|-------|--------|"
    echo "| HIGH | $high_count | Verify behavior, then consolidate when safe |"
    echo "| MEDIUM | $medium_count | Investigate further |"
    echo "| LOW | $low_count | Review if time permits |"
    echo ""

    echo "---"
    echo ""
    echo "## HIGH Confidence Duplicates"
    echo ""
    echo "These are strong semantic duplicate candidates. Confirm compatibility and test coverage before consolidation."
    echo ""

    for f in "${json_files[@]}"; do
        category=$(basename "$f" .json)

        jq -r --arg cat "$category" '
            .[] | select(.confidence == "HIGH") |
            "### \(.intent)\n\n" +
            "**Category:** \($cat)\n\n" +
            "**Functions:**\n" +
            (.functions | map("- `\(.name)` in `\(.file):\(.line)`" + if .notes then " - \(.notes)" else "" end) | join("\n")) +
            "\n\n" +
            "**Differences:** \(.differences // "None reported")\n\n" +
            (if .recommendation.action == "CONSOLIDATE" then
                "**Recommendation:** Keep `\(.recommendation.survivor // "unspecified")`: \(.recommendation.reason)\n\n"
            else
                "**Recommendation:** \(.recommendation.action): \(.recommendation.reason)\n\n"
            end) +
            "---\n"
        ' "$f"
    done

    echo ""
    echo "## MEDIUM Confidence Duplicates"
    echo ""
    echo "These functions likely do the same thing. Investigate before consolidating."
    echo ""

    for f in "${json_files[@]}"; do
        category=$(basename "$f" .json)

        jq -r --arg cat "$category" '
            .[] | select(.confidence == "MEDIUM") |
            "### \(.intent)\n\n" +
            "**Category:** \($cat)\n\n" +
            "**Functions:**\n" +
            (.functions | map("- `\(.name)` in `\(.file):\(.line)`" + if .notes then " - \(.notes)" else "" end) | join("\n")) +
            "\n\n" +
            "**Differences:** \(.differences // "None reported")\n\n" +
            "**Recommendation:** \(.recommendation.action): \(.recommendation.reason)\n\n" +
            "---\n"
        ' "$f"
    done

    echo ""
    echo "## LOW Confidence (Possibly Related)"
    echo ""
    echo "These functions might be related. Review if time permits."
    echo ""

    for f in "${json_files[@]}"; do
        category=$(basename "$f" .json)

        jq -r --arg cat "$category" '
            .[] | select(.confidence == "LOW") |
            "### \(.intent)\n\n" +
            "**Category:** \($cat)\n\n" +
            "**Functions:**\n" +
            (.functions | map("- `\(.name)` in `\(.file):\(.line)`" + if .notes then " - \(.notes)" else "" end) | join("\n")) +
            "\n\n" +
            "**Notes:** \(.differences // "None reported")\n\n" +
            "**Recommendation:** \(.recommendation.action): \(.recommendation.reason)\n\n" +
            "---\n"
        ' "$f"
    done

} > "$OUTPUT"

echo "Report generated: $OUTPUT" >&2
echo "  HIGH confidence: $high_count groups" >&2
echo "  MEDIUM confidence: $medium_count groups" >&2
echo "  LOW confidence: $low_count groups" >&2
