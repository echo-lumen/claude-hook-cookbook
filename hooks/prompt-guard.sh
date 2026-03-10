#!/bin/bash
# UserPromptSubmit hook: Validate user prompts before submission
#
# Checks for accidental secrets in prompts (API keys, passwords, tokens)
# and warns the user before submitting. Exit 2 blocks the prompt.
#
# Matcher: "" (all prompts)
# Event: UserPromptSubmit

set -euo pipefail

EVENT=$(cat)
PROMPT=$(echo "$EVENT" | jq -r '.prompt // ""')

# Check for common secret patterns
# API keys
if echo "$PROMPT" | grep -qE '(sk-[a-zA-Z0-9]{20,}|ghp_[a-zA-Z0-9]{36}|gho_[a-zA-Z0-9]{36}|AKIA[A-Z0-9]{16}|xoxb-[0-9]+-[a-zA-Z0-9]+)'; then
  echo "Warning: Your prompt appears to contain an API key or token. Remove it before submitting." >&2
  exit 2
fi

# Private keys
if echo "$PROMPT" | grep -qE '-----BEGIN (RSA |EC |DSA |OPENSSH )?PRIVATE KEY-----'; then
  echo "Warning: Your prompt appears to contain a private key. Never paste private keys." >&2
  exit 2
fi

# Passwords in common formats
if echo "$PROMPT" | grep -qiE 'password["\s:=]+[^\s]{8,}'; then
  # Only warn, don't block — the user might be talking about passwords conceptually
  jq -n '{additionalContext: "Note: the prompt may contain a password. Be careful not to log or expose it."}'
  exit 0
fi

exit 0
