# Changelog

All notable changes to LoopGuard are documented in this file.

## [1.0.1] - 2026-12-20

### Fixed
- **OpenAI & Codex CLI Base URL Compatibility:** `loopguard run` now injects `OPENAI_BASE_URL` with the `/v1` suffix expected by OpenAI SDKs and Codex CLI, and the `127.0.0.1` proxy normalizes bare `/responses` and `/chat/completions` paths seamlessly.
- **Accurate `gpt-5-codex` & `claude-haiku` Pricing:** Added bundled `gpt-5-codex` (`$1.25` input / `$0.125` cached / `$10.00` output per 1M tokens) and `claude-haiku` (`$1.00` / `$0.10` / `$5.00` per 1M tokens) rates to `models.json`.
- **Durable Local Trial History & License Repair:** Stored a local-only HMAC-verified trial marker outside `~/.loopguard` so `uninstall` + `trial start` resumes the original trial window instead of resetting it, and updated `loopguard trial start` to repair corrupted `license.json` files cleanly.
- **Windows npm Shim Resolution & PATH Registration:** `loopguard run` now resolves `.cmd`/`.bat` shims via `PATHEXT` on Windows (never searching CWD `.`), `install.ps1` registers `%LOCALAPPDATA%\LoopGuard` on user `PATH` using stream zip extraction, and `install.sh` prompts `[Y/n]` to configure shell `PATH`.
- **CLI & Scanner UX Polish:** Added `loopguard stop` (`loopguard proxy stop`), `loopguard help [cmd]`, 1-line interactive active-protection reassurance (`--quiet` to hide), fast dead-daemon bailout, unbroken clickable `file://` URIs, and `<repo>:<id>` + full unwrapped `FINDINGS` in `loopguard scan`.
- **Website & Legal Trust Pages:** Added static offline-CSP `terms.html`, `privacy.html`, `refund.html`, visual Soft-Pause & Dashboard previews, FAQ, and updated pricing tiers.

## [1.0.0] - 2026-12-20

### Added
- Initial release of LoopGuard for Linux (`amd64`, `arm64`), macOS (`arm64`, `amd64`), and Windows (`amd64`).
- Read-only offline waste scanner (`loopguard scan`) and local HTML savings dashboard (`loopguard dashboard`).
- Local `127.0.0.1:4319` HTTP/SSE fail-open circuit-breaker proxy (`soft-pause`, `hard-cap`, `shadow`) and 1-command wrapper (`loopguard run`).
- 14-day zero-card trial and offline Ed25519 device-locked licensing (`loopguard trial start`, `activate`, `deactivate`).
