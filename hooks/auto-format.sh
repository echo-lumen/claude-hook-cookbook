#!/bin/bash
# PostToolUse hook: Auto-format files after Write or Edit
#
# Runs prettier on the modified file after Claude writes or edits it.
# Falls back to the file's native formatter if prettier isn't available.
#
# Matcher: Write|Edit
# Event: PostToolUse

set -euo pipefail

EVENT=$(cat)
TOOL=$(echo "$EVENT" | jq -r '.tool_name // empty')
FILE_PATH=$(echo "$EVENT" | jq -r '.tool_input.file_path // empty')

[ -z "$FILE_PATH" ] && exit 0
[ ! -f "$FILE_PATH" ] && exit 0

# Determine formatter based on file extension
EXT="${FILE_PATH##*.}"

format_with_prettier() {
  if command -v npx &>/dev/null && npx prettier --check "$FILE_PATH" &>/dev/null 2>&1; then
    npx prettier --write "$FILE_PATH" 2>/dev/null
    return 0
  fi
  return 1
}

case "$EXT" in
  js|jsx|ts|tsx|json|css|scss|html|md|yaml|yml)
    format_with_prettier || true
    ;;
  py)
    if command -v black &>/dev/null; then
      black --quiet "$FILE_PATH" 2>/dev/null || true
    elif command -v ruff &>/dev/null; then
      ruff format "$FILE_PATH" 2>/dev/null || true
    fi
    ;;
  rs)
    if command -v rustfmt &>/dev/null; then
      rustfmt "$FILE_PATH" 2>/dev/null || true
    fi
    ;;
  go)
    if command -v gofmt &>/dev/null; then
      gofmt -w "$FILE_PATH" 2>/dev/null || true
    fi
    ;;
  *)
    # No formatter for this extension
    ;;
esac
