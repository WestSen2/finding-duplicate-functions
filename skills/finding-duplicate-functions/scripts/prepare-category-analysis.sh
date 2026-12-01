#!/usr/bin/env bash
# ABOUTME: Prepares category-specific function lists for duplicate detection
# Takes categorized output and splits it into safe per-category JSON files

set -euo pipefail

usage() {
    cat <<EOF
Usage: $(basename "$0") <categorized.json> [output-dir]

Split categorized function catalog into per-category files for duplicate analysis.

ARGUMENTS:
    categorized.json    Output from categorization phase
    output-dir          Directory for category files (default: ./categories)

OUTPUT:
    Creates one JSON file per category (e.g., validation.json, string-utils.json)
    Only creates files for categories with 3+ functions (worth analyzing)
    Category names must contain only lowercase letters, digits, and hyphens

EXAMPLE:
    $(basename "$0") categorized.json ./analysis
    # Creates: ./analysis/validation.json, ./analysis/file-ops.json, etc.
EOF
    exit 0
}

if [[ "${1:-}" == "-h" || "${1:-}" == "--help" ]]; then
    usage
fi

if [[ -z "${1:-}" ]]; then
    echo "Error: categorized.json required; use --help for usage" >&2
    exit 1
fi

if [[ $# -gt 2 ]]; then
    echo "Error: unexpected extra argument: $3" >&2
    exit 1
fi

CATEGORIZED="$1"
OUTPUT_DIR="${2:-./categories}"

if [[ ! -f "$CATEGORIZED" ]]; then
    echo "Error: file not found: $CATEGORIZED" >&2
    exit 1
fi

if ! command -v jq >/dev/null 2>&1; then
    echo "Error: required command not found: jq" >&2
    exit 1
fi

# Validate identities and restrict category names before using them in paths.
if ! jq -e '
    type == "array" and all(.[];
        (.file | type) == "string" and
        (.name | type) == "string" and
        (.line | type) == "number" and
        (.category | type) == "string" and
        (.category | test("^[a-z0-9][a-z0-9-]{0,63}$")) and
        (.purpose | type) == "string"
    )
' "$CATEGORIZED" >/dev/null; then
    echo "Error: categorized input must be a JSON array with string file, name, category, and purpose fields, numeric line fields, and safe category names" >&2
    exit 1
fi

mkdir -p "$OUTPUT_DIR"

# Get category counts and filter to those with 3+ functions.
echo "Analyzing categories..." >&2

jq -r '
    group_by(.category) |
    map({
        category: .[0].category,
        count: length,
        functions: .
    }) |
    sort_by(-.count) |
    .[] |
    "\(.category)\t\(.count)"
' "$CATEGORIZED" | while IFS=$'\t' read -r category count; do
    if [[ "$count" -ge 3 ]]; then
        outfile="$OUTPUT_DIR/${category}.json"
        jq --arg cat "$category" '[.[] | select(.category == $cat)]' "$CATEGORIZED" > "$outfile"
        echo "  $category: $count functions -> $outfile" >&2
    else
        echo "  $category: $count functions (skipped, < 3)" >&2
    fi
done

echo "" >&2
echo "Category files created in $OUTPUT_DIR" >&2
echo "Run Kimi duplicate analysis on each file with 3+ functions" >&2
