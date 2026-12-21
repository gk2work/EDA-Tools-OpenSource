# Security Policy

## Reporting a Vulnerability

If you discover a security issue (such as unsafe path handling, privilege escalation, or supply-chain risk in an installer script), please report it privately rather than opening a public issue:

- Open a **Private Vulnerability Report** via the repository's **Security** tab on GitHub, or
- Contact the maintainer via GitHub: [@gk2work](https://github.com/gk2work)

Please include the affected script, OS/architecture, and steps to reproduce.

## Security Practices

- All installer scripts validate `LABROOT` via `validate_workspace()` to block empty paths, relative traversal segments, `$HOME`, and system directories before running `mkdir` or `chown`.
- Release tarballs include a SHA-256 checksum file (`.sha256`) pinned in `Formula/eda-tools-opensource.rb`.
- Scripts avoid overwriting system or Homebrew-managed binaries when adding SKY130 launcher helpers.
- Always review shell scripts before running them with elevated privileges (`sudo`).
