#!/bin/bash
# Notification hook: Desktop notification when Claude needs attention
#
# Sends a macOS/Linux desktop notification when Claude Code sends
# an alert (permission request, idle prompt, task completion, etc.)
#
# Matcher: "" (empty = all notification types)
# Event: Notification

set -euo pipefail

EVENT=$(cat)
# The notification message is in the event
MESSAGE=$(echo "$EVENT" | jq -r '.message // "Claude Code needs your attention"' 2>/dev/null || echo "Claude Code needs your attention")

# macOS
if command -v osascript &>/dev/null; then
  osascript -e "display notification \"$MESSAGE\" with title \"Claude Code\""
  exit 0
fi

# Linux (notify-send)
if command -v notify-send &>/dev/null; then
  notify-send "Claude Code" "$MESSAGE"
  exit 0
fi

# Fallback: terminal bell
printf '\a'
