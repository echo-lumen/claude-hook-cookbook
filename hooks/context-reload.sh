#!/bin/bash
# SessionStart hook: Reload critical context after compaction
#
# When Claude Code compacts its context window, important information
# can be lost. This hook re-injects critical context on resume.
#
# Matcher: compact
# Event: SessionStart

set -euo pipefail

PROJECT_DIR="${CLAUDE_PROJECT_DIR:-$(pwd)}"

# Collect context to re-inject
CONTEXT=""

# Re-inject project knowledge if it exists (from claude-code-memory)
KNOWLEDGE="$PROJECT_DIR/.claude/memory/project-knowledge.md"
if [ -f "$KNOWLEDGE" ]; then
  CONTEXT+="## Project Knowledge (auto-generated)
$(cat "$KNOWLEDGE")

"
fi

# Re-inject session summary if it exists
SUMMARY="$PROJECT_DIR/.claude/memory/session-summary.md"
if [ -f "$SUMMARY" ]; then
  CONTEXT+="## Recent Session Activity
$(cat "$SUMMARY")

"
fi

# Re-inject any custom context file
CUSTOM="$PROJECT_DIR/.claude/context.md"
if [ -f "$CUSTOM" ]; then
  CONTEXT+="## Custom Context
$(cat "$CUSTOM")

"
fi

# Output context — stdout text from SessionStart hooks gets added to Claude's context
if [ -n "$CONTEXT" ]; then
  echo "$CONTEXT"
fi
