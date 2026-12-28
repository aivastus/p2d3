#!/bin/sh
# Compile both working trees directly, including local edits.
set -eu
root=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
if [ ! -s "$root/zig-out/corridor.bin" ]; then
    echo "Pack zig-out/corridor.bin first (see README)." >&2
    exit 1
fi
cd "${REMO_DIR:-$root/../remo}"
exec zig build -Dcorridor=true -Dp2d3="$root" -p "$root/zig-out/bfg" "$@"
