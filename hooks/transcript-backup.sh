#!/bin/bash
# SessionEnd hook: Back up the conversation transcript
#
# Copies the session transcript to a backup directory when the session
# ends, organized by date. Useful for reviewing past sessions.
#
# Matcher: "" (all end reasons)
# Event: SessionEnd

set -euo pipefail

EVENT=$(cat)
TRANSCRIPT=$(echo "$EVENT" | jq -r '.transcript_path // empty')

[ -z "$TRANSCRIPT" ] && exit 0
[ ! -f "$TRANSCRIPT" ] && exit 0

BACKUP_DIR="${HOME}/.claude/transcripts"
mkdir -p "$BACKUP_DIR"

DATE=$(date +%Y-%m-%d)
SESSION=$(echo "$EVENT" | jq -r '.session_id // "unknown"' | head -c 8)
DEST="$BACKUP_DIR/${DATE}-${SESSION}.jsonl"

cp "$TRANSCRIPT" "$DEST" 2>/dev/null || true
