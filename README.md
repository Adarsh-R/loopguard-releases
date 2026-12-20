# LoopGuard

**The local fuse box & token profiler for AI coding agents.**
Audit wasted tokens from Claude Code and OpenAI Codex CLI logs offline—and trip a local `127.0.0.1` circuit breaker on runaway retry loops before they burn $150 overnight or drain your 5-hour quota.

- **100% Local & Private:** Zero cloud servers, zero telemetry, zero code leaves your machine.
- **Fail-Open Guarantee:** Warm `/health` probe runs in `<20ms` (auto-starts the background `127.0.0.1` proxy on first run) and never breaks your terminal if stopped, crashed, or expired.
- **Agent & Subscription Compatibility:** Live `127.0.0.1` protection works with agents honoring `ANTHROPIC_BASE_URL` or `OPENAI_BASE_URL` (Claude Code Pro/Max & API keys; Codex CLI in `OPENAI_API_KEY` mode — offline `loopguard scan` works for all Claude Code & Codex CLI logs).
- **Deterministic `3x` Loop Rules:** Pauses when an agent hits `>= 3` identical normalized tool failures with zero intervening file edits, or `>= 3` full reads of an unedited `>10k`-token file, without mutating historical messages or breaking 90% prompt caching.
- **No Monthly Subscriptions:** Read-Only Audit ($0 forever), 14-day no-card Pro trial, Solo Annual ($199/yr), Solo v1 Perpetual ($349 once), and Team Pack ($799/yr up to 10 devices; Team v1 Perpetual $2,399 once).
- **Cross-Platform Native Binaries:** Linux (`amd64`, `arm64`), macOS (`arm64`, `amd64`), and Windows (`amd64`).

## Quick Install

### Linux / macOS
```bash
curl -fsSL https://raw.githubusercontent.com/Adarsh-R/loopguard-releases/main/install.sh | sh
```

### Windows (PowerShell)
```powershell
irm https://raw.githubusercontent.com/Adarsh-R/loopguard-releases/main/install.ps1 | iex
```

The Windows installer registers `%LOCALAPPDATA%\LoopGuard` on your user `PATH` (set `LOOPGUARD_NO_MODIFY_PATH=1` to skip).
The Linux/macOS installer prompts `[Y/n]` before adding `~/.local/bin` to your shell profile (`LOOPGUARD_MODIFY_PATH=1` for unattended installs, `LOOPGUARD_NO_MODIFY_PATH=1` to skip).

## 60-Second Quickstart

```bash
# 1. Scan your last 14 days of local Claude Code & Codex logs ($0 Read-Only Audit)
loopguard scan --days 14

# 2. Generate your local HTML savings dashboard (Daily / Weekly / Monthly / Cumulative)
loopguard dashboard --open

# 3. Start a 14-day no-card trial for the live 127.0.0.1 circuit breaker
loopguard trial start

# 4. Wrap your coding agent safely (--quiet suppresses the 1-line active banner)
loopguard run claude

# 5. Inspect status or stop the background proxy anytime
loopguard status
loopguard stop
```

## Clean Uninstall

```bash
loopguard uninstall
```

`uninstall` stops the background proxy and removes `~/.loopguard`. A tiny local-only trial-history marker (trial UUID, timestamps, and hashed machine ID — never transmitted) is retained so reinstalling resumes your original trial window.
