#!/usr/bin/env bash
# Cross-build Ubuntu linux-raspi .debs inside the ubuntu-kernel-2604 container.
# Usage: ./scripts/build.sh [kernel-tree] [debian-rules-target]
#   Env overrides:
#     IMAGE=ubuntu-kernel-2604
#     DO_TOOLS=false          (skip userspace usbip/cpupower on amd64 cross-builds)
#     DO_SKIP_CHECKS=true     (set false for final clean SRU verification)
#     SKIP_CLEAN=false        (set true to skip debian/rules clean)
set -euo pipefail

TREE="${1:-$PWD/work/resolute}"
TARGET="${2:-binary-raspi}"

TREE="$(realpath "$TREE")"
WORK_PARENT="$(dirname "$TREE")"
TREE_NAME="$(basename "$TREE")"

if [ ! -f "$TREE/debian/rules" ]; then
  echo "error: $TREE/debian/rules not found" >&2
  exit 1
fi

IMAGE="${IMAGE:-ubuntu-kernel-2604}"
CCACHE_HOST="${CCACHE_DIR:-$HOME/.cache/ccache-kernel}"
DO_TOOLS="${DO_TOOLS:-false}"
DO_SKIP_CHECKS="${DO_SKIP_CHECKS:-true}"
SKIP_CLEAN="${SKIP_CLEAN:-false}"

mkdir -p "$CCACHE_HOST"

TTY_FLAGS=(-i)
if [ -t 0 ] && [ -t 1 ]; then
  TTY_FLAGS+=(-t)
fi

exec podman run --rm "${TTY_FLAGS[@]}" \
  -v "$WORK_PARENT:/work" \
  -v "$CCACHE_HOST:/ccache" \
  -w "/work/$TREE_NAME" \
  -e "DO_TOOLS=$DO_TOOLS" \
  -e "DO_SKIP_CHECKS=$DO_SKIP_CHECKS" \
  -e "SKIP_CLEAN=$SKIP_CLEAN" \
  -e "TARGET=$TARGET" \
  "$IMAGE" \
  bash -lc '
    set -euo pipefail
    eval "$(dpkg-architecture -s -aarm64)"
    export CROSS_COMPILE=aarch64-linux-gnu-
    export PATH="/usr/lib/ccache:$PATH"
    export CCACHE_DIR=/ccache
    export MAKEFLAGS="-j$(nproc)"
    export LANG=C
    if [ "$SKIP_CLEAN" != "true" ]; then
      fakeroot debian/rules clean
    fi
    do_tools="$DO_TOOLS" do_skip_checks="$DO_SKIP_CHECKS" fakeroot debian/rules "$TARGET"
  '
