# Contributing

Contributions to **eda-tools-opensource** are welcome — especially fixes for upstream build changes, new open-source EDA tools, and platform improvements.

## Repository Layout

- `bin/eda-tools` — Unified CLI entrypoint
- `lib/common.sh` — Shared logging, OS detection, workspace validation, and helper functions
- `scripts/` — Modular installers (`openlane.sh`, `analog.sh`, `digital.sh`) and `verify.sh`
- `Formula/` — Homebrew formula
- `tests/` — Automated test suite

## Local Development

This project runs verification **locally** rather than using GitHub Actions. Run the full test suite before opening a pull request and include the output in your PR description:

```bash
make test
```

If [ShellCheck](https://www.shellcheck.net/) is installed:

```bash
shellcheck bin/eda-tools lib/common.sh scripts/*.sh tests/test_suite.sh
```

To verify tarball packaging:

```bash
make dist
```

## Guidelines

- Follow `.editorconfig` formatting (LF line endings, 4-space indentation for shell scripts, 2-space for YAML/Ruby, tabs in `Makefile`).
- Reuse helpers in `lib/common.sh` instead of duplicating logic across scripts.
- Validate user-supplied directory paths with `validate_workspace()` before creating or modifying directories.
- Prefer non-destructive launcher helpers over overwriting system or Homebrew-managed binaries.
- Keep scripts idempotent so re-running them after a partial failure works cleanly.
