# LoopGuard

**The local fuse box & token profiler for AI coding agents.**
Audit wasted tokens from Claude Code, Cursor, and Codex CLI logs offline—and trip a local `127.0.0.1` circuit breaker on runaway retry loops before they burn $150 overnight or drain your 5-hour quota.

- **100% Local & Private:** Zero cloud servers, zero telemetry, zero code leaves your machine.
- **Fail-Open Guarantee:** Never breaks your terminal or IDE if stopped, crashed, or expired.
- **No Monthly Subscriptions:** Simple flat/annual licensing ($199/yr Solo, $249 v1 license, $499/yr Team Pack up to 10 seats).
- **Cross-Platform:** Linux, macOS, and Windows.

## Quick Install

### Linux / macOS
```bash
curl -fsSL https://raw.githubusercontent.com/Adarsh-R/loopguard-releases/main/install.sh | sh
```

### Windows (PowerShell)
```powershell
irm https://raw.githubusercontent.com/Adarsh-R/loopguard-releases/main/install.ps1 | iex
```

## 60-Second Quickstart

```bash
# 1. Scan your last 14 days of local agent logs (Free forever)
loopguard scan --days 14

# 2. Generate your local HTML savings dashboard (Daily / Weekly / Monthly / Overall)
loopguard dashboard --open

# 3. Start a 14-day no-card Pro trial for the live 127.0.0.1 circuit breaker
loopguard trial start

# 4. Wrap any coding agent safely (auto-bypasses if proxy is stopped)
loopguard run claude
```

## Clean Uninstall

```bash
loopguard uninstall
```
