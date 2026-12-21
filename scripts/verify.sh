#!/usr/bin/env bash
# Check installed open-source EDA tools and SKY130 PDK paths
# Copyright (c) 2026 Gautam Kumar (https://github.com/gk2work)
# SPDX-License-Identifier: MIT

set -u

ROOT_DIR="$(cd -P "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source=../lib/common.sh
source "${ROOT_DIR}/lib/common.sh"

printf 'EDA Tools Environment Check — %s (%s)\n\n' "$OS" "$ARCH"

FOUND=0
MISSING=0

check() {
    if report_tool "$1" "$2"; then
        FOUND=$((FOUND + 1))
    else
        MISSING=$((MISSING + 1))
    fi
}

check "Yosys"          "yosys"
check "Verilator"      "verilator"
check "Icarus Verilog" "iverilog"
check "GTKWave"        "gtkwave"
check "OpenROAD"       "openroad"
check "OpenSTA"        "sta"
check "OpenTimer"      "ot-shell"
check "OpenLane"       "openlane"
check "Magic"          "magic"
check "Xschem"         "xschem"
check "Ngspice"        "ngspice"
check "Netgen"         "netgen"
check "Docker"         "docker"

if [ "$OS" = "Darwin" ]; then
    check "RISC-V GCC" "riscv64-elf-gcc"
    if command -v klayout >/dev/null 2>&1; then
        check "KLayout" "klayout"
    elif [ -d "/Applications/klayout.app" ]; then
        printf '[OK]      %-18s %s\n' "KLayout" "/Applications/klayout.app"
        FOUND=$((FOUND + 1))
    else
        printf '[MISSING] %-18s (klayout not found)\n' "KLayout"
        MISSING=$((MISSING + 1))
    fi
else
    check "RISC-V GCC" "riscv64-unknown-elf-gcc"
    check "KLayout"    "klayout"
fi

printf '\nSKY130 PDK locations:\n'
PDK_FOUND=0
for dir in \
    "${PDK_ROOT:-}" \
    "/usr/local/share/pdk/sky130A" \
    "/usr/local/share/pdk/sky130B" \
    "/opt/homebrew/share/pdk/sky130A" \
    "/opt/homebrew/share/pdk/sky130B" \
    "${HOME}/.ciel"
do
    if [ -n "$dir" ] && [ -d "$dir" ]; then
        printf '[OK]      %s\n' "$dir"
        PDK_FOUND=1
    fi
done
if [ "$PDK_FOUND" -eq 0 ]; then
    printf '[MISSING] No SKY130 PDK directory found\n'
fi

printf '\nSummary: %d found, %d missing\n' "$FOUND" "$MISSING"
