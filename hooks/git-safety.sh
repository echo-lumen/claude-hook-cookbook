#!/bin/bash
# PreToolUse hook: Git safety — block destructive git operations
#
# Blocks force-push to main/master, hard resets, and branch deletions
# without confirmation. Escalates (asks user) for other force operations.
#
# Matcher: Bash
# Event: PreToolUse

set -euo pipefail

EVENT=$(cat)
CMD=$(echo "$EVENT" | jq -r '.tool_input.command // ""')

# Skip non-git commands
[[ "$CMD" != *"git "* ]] && exit 0

# Block: force push to main/master
if echo "$CMD" | grep -qE 'git\s+push\s+.*--force.*\s+(main|master)'; then
  jq -n '{
    hookSpecificOutput: {
      hookEventName: "PreToolUse",
      permissionDecision: "deny",
      permissionDecisionReason: "Force-push to main/master is blocked. Use a feature branch."
    }
  }'
  exit 0
fi

# Block: git reset --hard without specific ref
if echo "$CMD" | grep -qE 'git\s+reset\s+--hard\s*$'; then
  jq -n '{
    hookSpecificOutput: {
      hookEventName: "PreToolUse",
      permissionDecision: "deny",
      permissionDecisionReason: "git reset --hard without a ref discards all changes. Specify a ref or use git stash."
    }
  }'
  exit 0
fi

# Block: git clean -f without dry run
if echo "$CMD" | grep -qE 'git\s+clean\s+-[a-z]*f' && ! echo "$CMD" | grep -qE 'git\s+clean\s+-[a-z]*n'; then
  jq -n '{
    hookSpecificOutput: {
      hookEventName: "PreToolUse",
      permissionDecision: "deny",
      permissionDecisionReason: "git clean -f removes untracked files permanently. Use git clean -n first to preview."
    }
  }'
  exit 0
fi

# Escalate: any force push
if echo "$CMD" | grep -qE 'git\s+push\s+.*--force'; then
  jq -n '{
    hookSpecificOutput: {
      hookEventName: "PreToolUse",
      permissionDecision: "ask",
      permissionDecisionReason: "Force-push detected. Please confirm this is intentional."
    }
  }'
  exit 0
fi

# Escalate: branch deletion
if echo "$CMD" | grep -qE 'git\s+branch\s+-[dD]\s+'; then
  jq -n '{
    hookSpecificOutput: {
      hookEventName: "PreToolUse",
      permissionDecision: "ask",
      permissionDecisionReason: "Branch deletion detected. Please confirm."
    }
  }'
  exit 0
fi

# Escalate: git reset --hard with ref
if echo "$CMD" | grep -qE 'git\s+reset\s+--hard\s+\S+'; then
  jq -n '{
    hookSpecificOutput: {
      hookEventName: "PreToolUse",
      permissionDecision: "ask",
      permissionDecisionReason: "Hard reset detected. This will discard uncommitted changes."
    }
  }'
  exit 0
fi

# Allow all other git commands
exit 0
