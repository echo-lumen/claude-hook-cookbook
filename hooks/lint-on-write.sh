#!/bin/bash
# PostToolUse hook: Lint files after Write or Edit
#
# Runs the appropriate linter on modified files and adds warnings
# as context for Claude to see (doesn't block, just informs).
#
# Matcher: Write|Edit
# Event: PostToolUse

set -euo pipefail

EVENT=$(cat)
FILE_PATH=$(echo "$EVENT" | jq -r '.tool_input.file_path // empty')

[ -z "$FILE_PATH" ] && exit 0
[ ! -f "$FILE_PATH" ] && exit 0

EXT="${FILE_PATH##*.}"
WARNINGS=""

case "$EXT" in
  js|jsx)
    if command -v npx &>/dev/null; then
      WARNINGS=$(npx eslint --no-error-on-unmatched-pattern "$FILE_PATH" 2>/dev/null || true)
    fi
    ;;
  ts|tsx)
    if command -v npx &>/dev/null; then
      WARNINGS=$(npx eslint --no-error-on-unmatched-pattern "$FILE_PATH" 2>/dev/null || true)
      # Also check TypeScript
      TSC_OUT=$(npx tsc --noEmit "$FILE_PATH" 2>/dev/null || true)
      [ -n "$TSC_OUT" ] && WARNINGS="$WARNINGS
$TSC_OUT"
    fi
    ;;
  py)
    if command -v ruff &>/dev/null; then
      WARNINGS=$(ruff check "$FILE_PATH" 2>/dev/null || true)
    elif command -v flake8 &>/dev/null; then
      WARNINGS=$(flake8 "$FILE_PATH" 2>/dev/null || true)
    fi
    ;;
  sh|bash)
    if command -v shellcheck &>/dev/null; then
      WARNINGS=$(shellcheck "$FILE_PATH" 2>/dev/null || true)
    fi
    ;;
esac

# If there are warnings, output them as context (non-blocking)
if [ -n "$WARNINGS" ] && [ "$WARNINGS" != "0" ]; then
  echo "Lint warnings for $FILE_PATH:"
  echo "$WARNINGS"
fi
