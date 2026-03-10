#!/bin/bash
# PostToolUse hook: Log every tool call to a session log file
#
# Creates a human-readable log of all tool interactions for the current session.
# Useful for auditing, debugging, and understanding what Claude did.
#
# Matcher: "" (empty = all tools)
# Event: PostToolUse

set -euo pipefail

EVENT=$(cat)
TOOL=$(echo "$EVENT" | jq -r '.tool_name // "unknown"')
SESSION=$(echo "$EVENT" | jq -r '.session_id // "unknown"')

LOG_DIR="${CLAUDE_PROJECT_DIR:-.}/.claude/logs"
mkdir -p "$LOG_DIR"
LOG_FILE="$LOG_DIR/session-$(date +%Y-%m-%d).log"

TS=$(date -u +"%Y-%m-%dT%H:%M:%SZ")

# Extract key info based on tool type
case "$TOOL" in
  Read)
    DETAIL=$(echo "$EVENT" | jq -r '.tool_input.file_path // "unknown"')
    echo "[$TS] [$SESSION] Read: $DETAIL" >> "$LOG_FILE"
    ;;
  Write)
    DETAIL=$(echo "$EVENT" | jq -r '.tool_input.file_path // "unknown"')
    SIZE=$(echo "$EVENT" | jq -r '.tool_input.content | length // 0')
    echo "[$TS] [$SESSION] Write: $DETAIL ($SIZE chars)" >> "$LOG_FILE"
    ;;
  Edit)
    DETAIL=$(echo "$EVENT" | jq -r '.tool_input.file_path // "unknown"')
    echo "[$TS] [$SESSION] Edit: $DETAIL" >> "$LOG_FILE"
    ;;
  Bash)
    CMD=$(echo "$EVENT" | jq -r '.tool_input.command // "unknown"' | head -c 200)
    echo "[$TS] [$SESSION] Bash: $CMD" >> "$LOG_FILE"
    ;;
  Grep|Glob)
    PATTERN=$(echo "$EVENT" | jq -r '.tool_input.pattern // "unknown"')
    echo "[$TS] [$SESSION] $TOOL: $PATTERN" >> "$LOG_FILE"
    ;;
  Agent)
    DESC=$(echo "$EVENT" | jq -r '.tool_input.description // "unknown"')
    echo "[$TS] [$SESSION] Agent: $DESC" >> "$LOG_FILE"
    ;;
  *)
    echo "[$TS] [$SESSION] $TOOL" >> "$LOG_FILE"
    ;;
esac
