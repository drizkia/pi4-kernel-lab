#!/usr/bin/env bash
# Pre-flight checks before booting the Pi. Read-only: changes nothing.
# Usage: ./scripts/preflight.sh [serial-port]
set -uo pipefail

PORT="${1:-${PORT:-/dev/ttyUSB0}}"
fails=0

ok()   { printf '  ok    %s\n' "$*"; }
warn() { printf '  warn  %s\n' "$*"; }
bad()  { printf '  FAIL  %s\n' "$*"; fails=$((fails + 1)); }

echo "== host =="
for c in picocom gdb podman ssh; do
  command -v "$c" >/dev/null 2>&1 && ok "$c" || bad "$c missing"
done
if podman info >/dev/null 2>&1; then
  ok "rootless podman"
else
  warn "podman info failed (subuid? try: podman system migrate)"
fi

echo "== serial =="
if id -nG "$USER" | tr ' ' '\n' | grep -qx uucp; then
  ok "user in uucp"
else
  bad "user not in uucp: sudo usermod -aG uucp $USER (then re-login)"
fi
if [ -e "$PORT" ]; then
  ok "$PORT exists"
else
  bad "$PORT missing: check the cable, then: dmesg | tail  /  lsusb (expect 0403:6014)"
fi
if [ -r "$PORT" ] && [ -w "$PORT" ]; then
  ok "$PORT readable and writable"
else
  bad "$PORT not accessible"
fi

echo "== disk =="
avail=$(df -BG --output=avail . 2>/dev/null | tail -1 | tr -dc '0-9')
if [ -n "${avail:-}" ] && [ "$avail" -ge 40 ]; then
  ok "${avail}G free (kernel tree + builds want 40G+)"
else
  warn "only ${avail:-?}G free (kernel tree + builds want 40G+)"
fi

echo "== repo =="
mkdir -p logs docs/logs docs/baseline
ok "logs/, docs/logs/, docs/baseline/ ready"

echo
if [ "$fails" -eq 0 ]; then
  echo "ready to boot"
else
  echo "$fails check(s) failed"
  exit 1
fi
