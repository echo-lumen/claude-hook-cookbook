#!/bin/bash
# Stop hook: Run tests when Claude finishes
#
# After Claude completes a response, this hook checks if any source
# files were modified and runs the project's test suite if so.
# Returns exit 2 to block the stop if tests fail (Claude will fix them).
#
# Matcher: "" (all stop events)
# Event: Stop

set -euo pipefail

PROJECT_DIR="${CLAUDE_PROJECT_DIR:-$(pwd)}"
cd "$PROJECT_DIR"

# Check if there are any modified files in the working tree
MODIFIED=$(git diff --name-only HEAD 2>/dev/null || true)
[ -z "$MODIFIED" ] && exit 0

# Check if any source files (not just docs/config) were modified
HAS_SOURCE=false
while IFS= read -r file; do
  case "$file" in
    *.js|*.jsx|*.ts|*.tsx|*.py|*.rs|*.go|*.java|*.rb|*.php|*.c|*.cpp|*.h)
      HAS_SOURCE=true
      break
      ;;
  esac
done <<< "$MODIFIED"

[ "$HAS_SOURCE" = false ] && exit 0

# Detect test runner
if [ -f "package.json" ]; then
  # Check if test script exists
  TEST_SCRIPT=$(jq -r '.scripts.test // empty' package.json 2>/dev/null)
  if [ -n "$TEST_SCRIPT" ] && [ "$TEST_SCRIPT" != "echo \"Error: no test specified\" && exit 1" ]; then
    npm test 2>&1 || {
      echo "Tests failed. Please fix the failing tests before completing." >&2
      exit 2
    }
    exit 0
  fi
fi

if [ -f "pyproject.toml" ] || [ -f "setup.py" ]; then
  if command -v pytest &>/dev/null; then
    pytest --tb=short 2>&1 || {
      echo "Tests failed. Please fix the failing tests before completing." >&2
      exit 2
    }
    exit 0
  fi
fi

if [ -f "Cargo.toml" ]; then
  cargo test 2>&1 || {
    echo "Tests failed. Please fix the failing tests before completing." >&2
    exit 2
  }
  exit 0
fi

if [ -f "go.mod" ]; then
  go test ./... 2>&1 || {
    echo "Tests failed. Please fix the failing tests before completing." >&2
    exit 2
  }
  exit 0
fi

# No test runner found — allow
exit 0
