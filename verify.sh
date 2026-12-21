#!/usr/bin/env bash
#============================================================#
# Open-Source EDA Tools Verification Script                  #
# Author         : Gautam Kumar                              #
# GitHub         : https://github.com/gk2work                #
# Compatible With: macOS & Linux/WSL2                        #
#============================================================#

set -u

OS="$(uname -s)"
ARCH="$(uname -m)"

echo "#============================================================#"
echo "# EDA Tools Verification                                     #"
echo "# Author : Gautam Kumar (github.com/gk2work)                 #"
echo "# System : ${OS} (${ARCH})                                   #"
echo "#============================================================#"
echo ""

FOUND=0
MISSING=0

check_tool() {
    local label="$1"
    local cmd="$2"
    if command -v "$cmd" >/dev/null 2>&1; then
        local path version=""
        path="$(command -v "$cmd")"
        for flag in --version -version -V -v; do
            local out
            out="$("$cmd" "$flag" 2>/dev/null | head -n 1 || true)"
            if [ -n "$out" ]; then
                version="$out"
                break
            fi
        done
        printf "[OK]      %-18s %s\n" "$label" "$path"
        if [ -n "$version" ]; then
            printf "          %-18s %s\n" "" "$version"
        fi
        FOUND=$((FOUND + 1))
    else
        printf "[MISSING] %-18s (%s not found in PATH)\n" "$label" "$cmd"
        MISSING=$((MISSING + 1))
    fi
}

check_tool "Yosys" "yosys"
check_tool "Verilator" "verilator"
check_tool "Icarus Verilog" "iverilog"
check_tool "GTKWave" "gtkwave"
check_tool "OpenROAD" "openroad"
check_tool "OpenSTA" "sta"
check_tool "OpenTimer" "ot-shell"
check_tool "OpenLane" "openlane"
check_tool "Magic" "magic"
check_tool "Xschem" "xschem"
check_tool "Ngspice" "ngspice"
check_tool "Netgen" "netgen"
check_tool "Docker" "docker"

if [ "$OS" = "Darwin" ]; then
    check_tool "RISC-V GCC" "riscv64-elf-gcc"
    if command -v klayout >/dev/null 2>&1; then
        check_tool "KLayout" "klayout"
    elif [ -d "/Applications/klayout.app" ]; then
        printf "[OK]      %-18s %s\n" "KLayout" "/Applications/klayout.app"
        FOUND=$((FOUND + 1))
    else
        printf "[MISSING] %-18s (klayout not found)\n" "KLayout"
        MISSING=$((MISSING + 1))
    fi
else
    check_tool "RISC-V GCC" "riscv64-unknown-elf-gcc"
    check_tool "KLayout" "klayout"
fi

echo ""
echo "------------------------------------------------------------"
echo " PDK Directory Check"
echo "------------------------------------------------------------"
PDK_FOUND=0
for dir in \
    "${PDK_ROOT:-}" \
    "/usr/local/share/pdk/sky130A" \
    "/usr/local/share/pdk/sky130B" \
    "/opt/homebrew/share/pdk/sky130A" \
    "/opt/homebrew/share/pdk/sky130B" \
    "$HOME/.ciel"
do
    if [ -n "$dir" ] && [ -d "$dir" ]; then
        printf "[OK]      %s\n" "$dir"
        PDK_FOUND=1
    fi
done
if [ "$PDK_FOUND" -eq 0 ]; then
    echo "[MISSING] SKY130 PDK directory not detected."
fi

echo ""
echo "============================================================"
echo " Summary: ${FOUND} tools found, ${MISSING} tools missing"
echo "============================================================"
