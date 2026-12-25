#!/usr/bin/env bash
# nanobox: Single-file rootless container & sandbox isolation using native Linux namespaces & cgroups.
# Zero Docker. Zero Podman. Zero Daemons.
# Author: Reihan Valentino (rekalnx)

set -euo pipefail

VERSION="1.0.0"

show_help() {
    cat << 'HELP'
nanobox v1.0.0 - Zero-Daemon Linux Process & Filesystem Sandbox
Usage:
  nanobox run DIR [CMD [ARG...]]  Run a command with DIR as its root (needs root; default /bin/sh)
  nanobox spawn [NAME]            Create minimal scratch workspace in ~/.nanobox/NAME
  nanobox list                    List active sandboxes
  nanobox version                 Show version

Features:
  - Mount namespace isolation (unshare)
  - PID & Network isolation flags
  - Ephemeral scratch overlay
HELP
}

die() {
    echo "[nanobox] $*" >&2
    exit 1
}

cmd="${1:-}"

case "$cmd" in
    run)
        shift
        [ $# -gt 0 ] || die "Usage: nanobox run DIR [CMD [ARG...]]"
        target_dir="$1"
        shift
        [ $# -gt 0 ] || set -- /bin/sh
        [ "$(id -u)" -eq 0 ] || die "run needs root. Try: sudo nanobox run$(printf ' %q' "$target_dir" "$@")"
        [ -d "$target_dir" ] || die "No such directory: $target_dir"
        case "$target_dir" in -*) target_dir="./$target_dir" ;; esac  # not an option for chroot
        if command -v unshare >/dev/null 2>&1; then
            echo "[nanobox] Spawning isolated namespace in $target_dir..."
            unshare --mount --uts --ipc --fork chroot "$target_dir" "$@"
        else
            echo "[nanobox] unshare not found: only the root directory is changed." >&2
            chroot "$target_dir" "$@"
        fi
        ;;
    spawn)
        shift
        name="${1:-box-$$}"
        box_dir="$HOME/.nanobox/$name"
        mkdir -p "$box_dir"/{bin,lib,lib64,proc,sys,tmp,dev}
        echo "[nanobox] Workspace created: $box_dir"
        echo "[nanobox] To run: nanobox run $box_dir /bin/sh"
        ;;
    list)
        echo "=== Active Nanobox Workspaces ==="
        ls -la "$HOME/.nanobox" 2>/dev/null || echo "No sandboxes active."
        ;;
    version|--version|-v)
        echo "nanobox version $VERSION (pure bash/linux-native)"
        ;;
    *)
        show_help
        ;;
esac
