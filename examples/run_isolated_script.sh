#!/usr/bin/env bash
# Example: run a shell script in its own root directory with nanobox.
# Needs sudo and a static busybox (Debian, Ubuntu, Kali: sudo apt install busybox-static).
# This is not a safe way to run code you do not trust; see the README.
set -euo pipefail

BOX="$HOME/.nanobox/script-env"

nanobox spawn script-env
cp "$(command -v busybox)" "$BOX/bin/busybox"
cat << 'SH' > "$BOX/script.sh"
echo "[SANDBOX] Hello from $1. This is all I can see in /:"
busybox ls /
SH

sudo nanobox run "$BOX" /bin/busybox sh /script.sh nanobox
