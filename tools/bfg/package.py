#!/usr/bin/env python3
"""Build a local DOOM 3 BFG RPG and its P2D3 launch descriptor."""
import argparse
import os
from pathlib import Path
import struct
import sys
import zlib

root = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(Path(os.environ.get("REMO_DIR", root.parent / "remo")) / "tools"))
import rpg

MEMBER = "p2d3/corridor.bin"
PACKAGE = "usr/share/doom3/doom3-assets.rpg"


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    work = Path(os.environ.get("BFG_WORK", root.parent / "doom3-bfg-mac"))
    parser.add_argument("--base", type=Path, default=os.environ.get("BFG_BASE", work / "game/base"))
    parser.add_argument("--reuse", action="store_true", help="reuse a previously packed RPG")
    parser.add_argument("--verify", action="store_true", help="compare all decoded bytes with the sources")
    args = parser.parse_args()
    output = root / "zig-out"
    archive = output / "doom3-assets.rpg"
    mesh = output / "corridor.bin"
    items = rpg.sources(args.base, [f"{MEMBER}={mesh}"], ["screenshots"])
    if not args.reuse:
        rpg.pack(items, archive, min(8, os.cpu_count() or 1))
    with archive.open("rb") as f:
        entries = rpg.index(f)
        if args.verify:
            rpg.verify(f, entries, items)
        if b"".join(rpg.decode(f, rec) for rec in entries[MEMBER][1]) != mesh.read_bytes():
            raise ValueError("The package contains an older mesh. Rebuild without --reuse.")
        f.seek(0)
        _, _, _, _, index_crc, _, size, _ = rpg.HEADER.unpack(f.read(rpg.HEADER.size))
    prg = struct.pack("<8s16sQI120s112s", b"RMXPRG01", b"p2d3.corridor.v1", size,
                      index_crc, PACKAGE.encode(), MEMBER.encode())
    (output / "doom3.prg").write_bytes(prg + struct.pack("<I", zlib.crc32(prg)))
    print(f"{archive} ({len(entries)} entries, {size:,} bytes) and doom3.prg")


if __name__ == "__main__":
    main()
