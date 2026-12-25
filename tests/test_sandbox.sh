#!/usr/bin/env bash
# Test suite for nanobox
set -euo pipefail

# chroot is in /usr/sbin, which is not in the PATH of a normal user on Debian.
PATH="$PATH:/usr/sbin:/sbin"
export PATH

echo "=== Running nanobox Integration Tests ==="
BASE_DIR="$(cd "$(dirname "$0")/.." && pwd)"
NANOBOX="$BASE_DIR/nanobox.sh"

# Workspaces go into a throwaway home, so the real ~/.nanobox is never touched.
HOME="$(mktemp -d)"
export HOME
trap 'rm -rf "$HOME"' EXIT

fail() {
    echo "[-] $*" >&2
    exit 1
}

# 1. Version test
"$NANOBOX" version | grep -q "nanobox version" || fail "Test 1: no version."
echo "[+] Test 1: Version check passed."

# 2. Spawn test
"$NANOBOX" spawn test-box
[ -d "$HOME/.nanobox/test-box/bin" ] || fail "Test 2: workspace was not created."
echo "[+] Test 2: Workspace creation passed."

# 3. Wrong use is refused
out="$("$NANOBOX" run 2>&1)" && fail "Test 3: run without DIR was accepted."
grep -q "Usage: nanobox run" <<< "$out" || fail "Test 3: unclear message without DIR: $out"
echo "[+] Test 3: Usage error passed."

# The remaining tests run commands, which needs root. A user namespace is enough.
if [ "$(id -u)" -eq 0 ]; then
    as_root=()
else
    out="$("$NANOBOX" run "/no such dir" /bin/echo "a b" 2>&1)" && fail "Test 4: run without root was accepted."
    grep -qF 'sudo nanobox run /no\ such\ dir /bin/echo a\ b' <<< "$out" || fail "Test 4: unclear message without root: $out"
    echo "[+] Test 4: Root check passed."
    as_root=(unshare --map-root-user)
fi
if ! ${as_root[@]+"${as_root[@]}"} unshare --mount --uts --ipc true 2>/dev/null; then
    echo "[!] Tests 5 to 7 skipped: creating namespaces is not allowed here."
    exit 0
fi

run_as_root() {
    ${as_root[@]+"${as_root[@]}"} "$NANOBOX" run "$@" 2>&1
}

# 5. A missing directory is reported
out="$(run_as_root "$HOME/missing")" && fail "Test 5: a missing DIR was accepted."
grep -q "No such directory" <<< "$out" || fail "Test 5: unclear message for a missing DIR: $out"
echo "[+] Test 5: Missing directory passed."

# A directory name that looks like an option (a link to / has everything needed to run something)
ln -s / "$HOME/-dir"
out="$(cd "$HOME" && run_as_root -dir /bin/echo ok)" || fail "Test 5: a DIR that starts with a dash failed: $out"

# 6. Arguments arrive one by one, with their spaces
out="$(run_as_root / /bin/sh -c 'printf "<%s>" "$@"' sh "a  b" "" c)" || fail "Test 6: run failed: $out"
[[ "$out" == *"<a  b><><c>" ]] || fail "Test 6: arguments were changed: $out"
echo "[+] Test 6: Command arguments passed."

# 7. The exit status of the command is kept
status=0
run_as_root / /bin/sh -c 'exit 7' >/dev/null || status=$?
[ "$status" -eq 7 ] || fail "Test 7: expected exit status 7, got $status."
echo "[+] Test 7: Exit status passed."

echo "All nanobox tests passed."
