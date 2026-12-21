#!/usr/bin/env bash
# Shared utilities for eda-tools-opensource
# Copyright (c) 2026 Gautam Kumar (https://github.com/gk2work)
# SPDX-License-Identifier: MIT

OS="$(uname -s)"
ARCH="$(uname -m)"
export OS ARCH

log_info()  { printf '[INFO]  %s\n' "$*"; }
log_warn()  { printf '[WARN]  %s\n' "$*" >&2; }
log_error() { printf '[ERROR] %s\n' "$*" >&2; }
log_step()  { printf '\n==> %s\n' "$*"; }

detect_jobs() {
    local cores=1
    if [ "$OS" = "Darwin" ]; then
        cores="$(sysctl -n hw.ncpu 2>/dev/null || echo 1)"
    elif command -v nproc >/dev/null 2>&1; then
        cores="$(nproc)"
    fi

    if [ "$cores" -ge 8 ]; then
        JOBS=4
    elif [ "$cores" -ge 2 ]; then
        JOBS=2
    else
        JOBS=1
    fi
    export JOBS
    log_info "Detected ${cores} CPU core(s); using ${JOBS} parallel build job(s)."
}

ensure_homebrew() {
    if ! command -v brew >/dev/null 2>&1; then
        if [ -x /opt/homebrew/bin/brew ]; then
            eval "$(/opt/homebrew/bin/brew shellenv)"
        elif [ -x /usr/local/bin/brew ]; then
            eval "$(/usr/local/bin/brew shellenv)"
        else
            log_error "Homebrew is required on macOS. Install it from https://brew.sh and re-run."
            exit 1
        fi
    fi
    BREW_PREFIX="$(brew --prefix)"
    export BREW_PREFIX
}

validate_workspace() {
    local raw="${1:-}"
    if [ -z "$raw" ]; then
        log_error "Workspace path (LABROOT) cannot be empty."
        exit 1
    fi
    case "$raw" in
        /*) ;;
        *)
            log_error "LABROOT must be an absolute path: ${raw}"
            exit 1
            ;;
    esac

    local normalized="$raw"
    while [ "$normalized" != "/" ] && [ "${normalized%/}" != "$normalized" ]; do
        normalized="${normalized%/}"
    done

    case "$normalized" in
        /|/bin|/boot|/dev|/etc|/home|/lib|/lib64|/opt|/proc|/root|/run|/sbin|/srv|/sys|/tmp|/usr|/var|/Applications|/Library|/System|/Users|"$HOME")
            log_error "Refusing unsafe LABROOT directory: ${raw}"
            log_error "Choose a dedicated subdirectory such as /labroot or \$HOME/eda-lab."
            exit 1
            ;;
    esac

    case "$normalized" in
        */..|*/../*|*/./*|*/.)
            log_error "LABROOT must not contain '.' or '..' segments: ${raw}"
            exit 1
            ;;
    esac

    LABROOT="$normalized"
    export LABROOT
}

sync_repo() {
    local url="$1"
    local dest="$2"
    shift 2 || true
    if [ -d "${dest}/.git" ]; then
        log_info "Using existing checkout: ${dest}"
    else
        git clone "$@" "$url" "$dest"
    fi
}

query_version() {
    local cmd="$1"
    local flag out
    for flag in --version -version -V -v; do
        out="$("$cmd" "$flag" 2>/dev/null | head -n 1 || true)"
        if [ -n "$out" ]; then
            printf '%s' "$out"
            return 0
        fi
    done
    return 1
}

report_tool() {
    local label="$1"
    local cmd="$2"
    if command -v "$cmd" >/dev/null 2>&1; then
        local path version=""
        path="$(command -v "$cmd")"
        version="$(query_version "$cmd" || true)"
        if [ -n "$version" ]; then
            printf '[OK]      %-18s %s (%s)\n' "$label" "$path" "$version"
        else
            printf '[OK]      %-18s %s\n' "$label" "$path"
        fi
        return 0
    fi
    printf '[MISSING] %-18s (%s not found in PATH)\n' "$label" "$cmd"
    return 1
}
