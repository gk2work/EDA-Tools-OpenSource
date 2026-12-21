#!/usr/bin/env bash
# Automated test suite for eda-tools-opensource
# Copyright (c) 2026 Gautam Kumar (https://github.com/gk2work)
# SPDX-License-Identifier: MIT

set -euo pipefail

REPO_ROOT="$(cd -P "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PASS=0
FAIL=0

ok()   { printf '  [PASS] %s\n' "$1"; PASS=$((PASS + 1)); }
fail() { printf '  [FAIL] %s\n' "$1" >&2; FAIL=$((FAIL + 1)); }

printf 'Running eda-tools-opensource test suite...\n\n'

# 1. Shell syntax checks
printf '1. Shell syntax checks\n'
for f in \
    bin/eda-tools \
    lib/common.sh \
    scripts/openlane.sh \
    scripts/analog.sh \
    scripts/digital.sh \
    scripts/verify.sh \
    tests/test_suite.sh
do
    if bash -n "${REPO_ROOT}/${f}"; then
        ok "bash -n ${f}"
    else
        fail "bash -n ${f}"
    fi
done

# 2. CLI contract checks
printf '\n2. CLI contract checks\n'
EXPECTED_VERSION="$(tr -d '[:space:]' < "${REPO_ROOT}/VERSION")"
ACTUAL_VERSION="$("${REPO_ROOT}/bin/eda-tools" --version)"
if [ "$ACTUAL_VERSION" = "eda-tools v${EXPECTED_VERSION}" ]; then
    ok "eda-tools --version -> ${ACTUAL_VERSION}"
else
    fail "expected 'eda-tools v${EXPECTED_VERSION}', got '${ACTUAL_VERSION}'"
fi

if "${REPO_ROOT}/bin/eda-tools" --help | grep -q "install digital"; then
    ok "eda-tools --help lists commands"
else
    fail "eda-tools --help output missing commands"
fi

if "${REPO_ROOT}/bin/eda-tools" path | grep -q "${REPO_ROOT}"; then
    ok "eda-tools path resolves repository root"
else
    fail "eda-tools path failed to resolve root"
fi

if "${REPO_ROOT}/bin/eda-tools" nonexistent >/dev/null 2>&1; then
    fail "unknown command should exit non-zero"
else
    ok "unknown command exits non-zero"
fi

if "${REPO_ROOT}/scripts/digital.sh" --help | grep -q "skip-openroad"; then
    ok "scripts/digital.sh --help works"
else
    fail "scripts/digital.sh --help failed"
fi

# 3. LABROOT workspace safety guard tests
printf '\n3. LABROOT safety validation\n'
# shellcheck source=../lib/common.sh
source "${REPO_ROOT}/lib/common.sh"

for bad in "" "rel/path" "/" "///" "/usr" "/usr/" "/etc" "/tmp" "$HOME" "$HOME/" "/opt/../etc" "/labroot/./foo" "/labroot/foo/.."; do
    if (validate_workspace "$bad") 2>/dev/null; then
        fail "validate_workspace accepted unsafe path: [$bad]"
    else
        ok "rejected unsafe path: [${bad}]"
    fi
done

if (validate_workspace "/labroot/" && [ "$LABROOT" = "/labroot" ]); then
    ok "normalized /labroot/ -> /labroot"
else
    fail "failed to normalize /labroot/"
fi

if (validate_workspace "${HOME}/eda-lab///" && [ "$LABROOT" = "${HOME}/eda-lab" ]); then
    ok "normalized \$HOME/eda-lab/// -> \$HOME/eda-lab"
else
    fail "failed to normalize \$HOME/eda-lab///"
fi

# 4. Staged install & symlink resolution test
printf '\n4. Staged install test\n'
TMP_STAGE="$(mktemp -d)"
trap 'rm -rf "$TMP_STAGE"' EXIT

make -s -C "$REPO_ROOT" install DESTDIR="$TMP_STAGE" PREFIX=/usr/local >/dev/null
STAGED_BIN="${TMP_STAGE}/usr/local/bin/eda-tools"

if [ -x "$STAGED_BIN" ] && [ "$("$STAGED_BIN" --version)" = "eda-tools v${EXPECTED_VERSION}" ]; then
    ok "staged binary executes with matching version"
else
    fail "staged binary failed"
fi

if "$STAGED_BIN" verify >/dev/null; then
    ok "staged eda-tools verify resolves lib/common.sh & scripts/verify.sh"
else
    fail "staged eda-tools verify failed"
fi

# 5. Homebrew formula syntax check (if ruby is available)
printf '\n5. Formula syntax check\n'
if command -v ruby >/dev/null 2>&1; then
    if ruby -c "${REPO_ROOT}/Formula/eda-tools-opensource.rb" >/dev/null; then
        ok "ruby -c Formula/eda-tools-opensource.rb"
    else
        fail "ruby -c Formula/eda-tools-opensource.rb"
    fi
fi

printf '\nResults: %d passed, %d failed\n' "$PASS" "$FAIL"
[ "$FAIL" -eq 0 ]
