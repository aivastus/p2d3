#!/bin/sh
# Compile both working trees directly, including local edits.
set -eu
root=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
cd "${REMO_DIR:-$root/../remo}"
exec zig build -Dpi2-only=true -Dcorridor=true -Dp2d3="$root" -p "$root/zig-out/bfg" "$@"
