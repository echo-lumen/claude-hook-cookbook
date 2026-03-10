# Claude Hook Cookbook

A collection of ready-to-use hooks for Claude Code. Copy what you need, customize for your project.

Each hook is a standalone shell script — no dependencies, no build step. Drop them in, wire up your `settings.json`, and they work.

## Hooks

| Hook | Event | Matcher | What It Does |
|------|-------|---------|-------------|
| [auto-format.sh](#auto-format) | PostToolUse | `Write\|Edit` | Formats files after Claude writes them (prettier, black, gofmt, rustfmt) |
| [lint-on-write.sh](#lint-on-write) | PostToolUse | `Write\|Edit` | Lints modified files and surfaces warnings to Claude |
| [git-safety.sh](#git-safety) | PreToolUse | `Bash` | Blocks force-push to main, hard resets, git clean -f |
| [session-log.sh](#session-log) | PostToolUse | `""` (all) | Logs every tool call to daily log files |
| [context-reload.sh](#context-reload) | SessionStart | `compact` | Re-injects critical context after compaction |
| [test-on-stop.sh](#test-on-stop) | Stop | `""` (all) | Runs tests when Claude finishes — blocks if tests fail |
| [notify.sh](#notify) | Notification | `""` (all) | Desktop notifications when Claude needs attention |
| [transcript-backup.sh](#transcript-backup) | SessionEnd | `""` (all) | Backs up conversation transcripts by date |
| [prompt-guard.sh](#prompt-guard) | UserPromptSubmit | `""` (all) | Blocks prompts containing API keys or private keys |

## Quick Start

### Use individual hooks

```bash
# Copy the hooks you want
cp hooks/git-safety.sh .claude/hooks/
cp hooks/auto-format.sh .claude/hooks/
chmod +x .claude/hooks/*.sh
```

Add to your `.claude/settings.json`:

```json
{
  "hooks": {
    "PreToolUse": [
      {
        "matcher": "Bash",
        "hooks": [{ "type": "command", "command": "\"$CLAUDE_PROJECT_DIR\"/.claude/hooks/git-safety.sh", "timeout": 10 }]
      }
    ],
    "PostToolUse": [
      {
        "matcher": "Write|Edit",
        "hooks": [{ "type": "command", "command": "\"$CLAUDE_PROJECT_DIR\"/.claude/hooks/auto-format.sh", "timeout": 30 }]
      }
    ]
  }
}
```

### Use all hooks

Copy `settings.json` to `.claude/settings.json` and all hooks to your project root's `hooks/` directory. Adjust paths as needed.

---

## Hook Details

### auto-format

**Event:** PostToolUse | **Matcher:** `Write|Edit`

Automatically formats files after Claude writes or edits them. Detects the file type and runs the appropriate formatter:

| Extension | Formatter |
|-----------|-----------|
| js, jsx, ts, tsx, json, css, md, yaml | prettier (via npx) |
| py | black (or ruff) |
| rs | rustfmt |
| go | gofmt |

Non-blocking — if the formatter isn't installed, it silently skips.

### lint-on-write

**Event:** PostToolUse | **Matcher:** `Write|Edit`

Runs linters on modified files and surfaces warnings as context for Claude. Claude sees the warnings and can fix them in the same conversation.

| Extension | Linter |
|-----------|--------|
| js, jsx | eslint |
| ts, tsx | eslint + tsc |
| py | ruff (or flake8) |
| sh, bash | shellcheck |

### git-safety

**Event:** PreToolUse | **Matcher:** `Bash`

Prevents destructive git operations:

| Pattern | Action |
|---------|--------|
| `git push --force main/master` | **Block** |
| `git reset --hard` (no ref) | **Block** |
| `git clean -f` (without -n) | **Block** |
| `git push --force` (other branches) | **Escalate** (ask user) |
| `git branch -d/-D` | **Escalate** |
| `git reset --hard <ref>` | **Escalate** |

### session-log

**Event:** PostToolUse | **Matcher:** `""` (all tools)

Creates human-readable daily log files in `.claude/logs/`:

```
[2026-03-10T15:30:00Z] [abc123] Read: /src/auth.js
[2026-03-10T15:30:05Z] [abc123] Edit: /src/auth.js
[2026-03-10T15:30:10Z] [abc123] Bash: npm test
[2026-03-10T15:30:15Z] [abc123] Grep: authentication
```

### context-reload

**Event:** SessionStart | **Matcher:** `compact`

When Claude Code compacts its context window (to fit within limits), important information can be lost. This hook detects the compaction event and re-injects:

1. `project-knowledge.md` — from [claude-code-memory](https://github.com/echo-lumen/claude-code-memory) if installed
2. `session-summary.md` — recent session activity
3. `.claude/context.md` — any custom context you define

This pairs naturally with claude-code-memory: the memory hook records what happens, the context-reload hook ensures it survives compaction.

### test-on-stop

**Event:** Stop | **Matcher:** `""` (all)

When Claude finishes a response, this hook checks if source files were modified and runs the test suite. If tests fail, it exits with code 2 — which blocks the stop and feeds the error back to Claude so it can fix the issue.

Detects test runners automatically:

| File | Runner |
|------|--------|
| `package.json` (with test script) | `npm test` |
| `pyproject.toml` or `setup.py` | `pytest` |
| `Cargo.toml` | `cargo test` |
| `go.mod` | `go test ./...` |

### notify

**Event:** Notification | **Matcher:** `""` (all)

Desktop notification when Claude Code sends an alert. Supports:

- **macOS:** `osascript` (native notifications)
- **Linux:** `notify-send`
- **Fallback:** terminal bell (`\a`)

### transcript-backup

**Event:** SessionEnd | **Matcher:** `""` (all)

Copies the session transcript to `~/.claude/transcripts/` when a session ends, named by date and session ID. Useful for reviewing what happened in past sessions.

### prompt-guard

**Event:** UserPromptSubmit | **Matcher:** `""` (all)

Scans your prompts for accidentally pasted secrets before they reach Claude:

| Pattern | Action |
|---------|--------|
| `sk-...` (OpenAI keys) | **Block** |
| `ghp_...` / `gho_...` (GitHub tokens) | **Block** |
| `AKIA...` (AWS access keys) | **Block** |
| `xoxb-...` (Slack tokens) | **Block** |
| `-----BEGIN PRIVATE KEY-----` | **Block** |
| `password: ...` (potential passwords) | **Warn** (adds context) |

---

## Full Settings

See [settings.json](settings.json) for a complete configuration using all hooks. Copy and modify to taste.

## How Hooks Work

Claude Code hooks run shell commands at specific lifecycle points. Each hook receives event data as JSON on stdin and controls behavior through exit codes and stdout:

| Exit Code | Meaning |
|-----------|---------|
| **0** | Success — stdout JSON parsed for decisions, stdout text added as context |
| **2** | Block — the action is prevented, stderr text shown to Claude |
| **Other** | Non-blocking error — logged but execution continues |

For PreToolUse hooks, the JSON response controls what happens:

```json
{
  "hookSpecificOutput": {
    "hookEventName": "PreToolUse",
    "permissionDecision": "allow|deny|ask",
    "permissionDecisionReason": "explanation"
  }
}
```

## Testing

Use [claude-hooks-test](https://github.com/echo-lumen/claude-hooks-test) to verify your hooks work correctly:

```bash
# Test all hooks against built-in scenarios
npx claude-hooks-test run --project .

# Test a specific hook
npx claude-hooks-test verify --tool Bash --command "git push --force main" --expect deny
```

## Related

- [claude-code-security-hooks](https://github.com/echo-lumen/claude-code-security-hooks) — Security-focused PreToolUse hooks (destructive commands, secrets, exfiltration)
- [claude-code-memory](https://github.com/echo-lumen/claude-code-memory) — Observational memory PostToolUse hook
- [claude-hooks-test](https://github.com/echo-lumen/claude-hooks-test) — Test harness for Claude Code hooks
- [mcp-security-scan](https://github.com/echo-lumen/mcp-security-scan) — OWASP MCP Top 10 scanner
- [mcp-doctor](https://github.com/echo-lumen/mcp-doctor) — MCP server health checks

## License

MIT
