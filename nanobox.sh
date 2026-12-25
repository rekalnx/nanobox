#!/usr/bin/env bash
# nanobox: run a command in another root directory, using Linux namespaces and chroot.
# Zero Docker. Zero Podman. Zero Daemons.
# Needs root. Not a security sandbox: see "What it isolates" in the README.
# Author: Reihan Valentino (rekalnx)

set -euo pipefail

VERSION="1.0.0"

show_help() {
    cat << 'HELP'
nanobox v1.0.0 - Run a command in its own root directory
Usage:
  nanobox run DIR [CMD [ARG...]]  Run a command with DIR as its root (needs root; default /bin/sh)
  nanobox spawn [NAME]            Create an empty workspace in ~/.nanobox/NAME
  nanobox list                    List workspaces
  nanobox version                 Show version

Isolates:
  - Filesystem root (chroot), mounts, hostname and IPC
Does not isolate:
  - Processes, network and users. Do not use it for code you do not trust.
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
        echo "[nanobox] A new workspace is empty. Put the programs you need in it, for example a static busybox."
        echo "[nanobox] To run: sudo nanobox run $box_dir /bin/sh"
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
