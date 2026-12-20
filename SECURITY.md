# Security Policy

## Local-First & Zero-Telemetry Architecture

LoopGuard runs 100% locally on your workstation:
- **Zero Cloud Servers:** LoopGuard operates zero remote telemetry, analytics, or proxy servers. Prompts, source code, and API keys never transit any LoopGuard-owned server.
- **Loopback-Only Binding:** The local circuit breaker binds strictly to `127.0.0.1` (default port `4319`), rejects browser `Origin` / DNS-rebinding `Host` headers (`403`), refuses HTTP `Transfer-Encoding` / duplicate `Content-Length` smuggling (`400`), and forwards exclusively to allowlisted upstream endpoints (`api.anthropic.com` and `api.openai.com`) without following redirects.
- **Local File Permissions:** Runtime metadata (`~/.loopguard/ledger.db` and `license.json`) is created with `0700` directory / `0600` file permissions on POSIX systems and stores metadata/counts only — never raw prompts, code, or API keys.
- **Supply-Chain Verification:** Every release publishes `SHA256SUMS.txt` alongside native binaries, and both `install.sh` and `install.ps1` verify SHA-256 digests over HTTPS before extracting.

## Supported Versions

| Version | Supported |
| :--- | :--- |
| `1.0.x` | Yes |

## Reporting a Vulnerability

Please report suspected security vulnerabilities privately by emailing **imrevathiraj@gmail.com** with `[LoopGuard Security]` in the subject line (do not open a public GitHub issue for undisclosed vulnerabilities). We acknowledge reports within 48 hours and aim to ship verified fixes within 7 days.
