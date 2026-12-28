# P2D3 · Raspberry Pi 2 DOOM 3 port

P2D3 renders an opaque view of Mars City Underground on VideoCore IV through the bare-metal REMOX OS. Core 1 projects the captured mesh. V3D bins and shades triangles. A second mode sweeps a cone of light across the vertices. The Mac computes visibility and bakes colors from a matching game frame. This prototype has a fixed camera and no playable Pi game loop yet.

The static view uses **4,765 triangles at 1920 × 1080**. REMOX reported 59.9–60.0 fps for that view and 48.2–48.9 fps in early moving-light samples. See the [Pi measurements](docs/doom3-bfg.md#first-pi-experiment) for timing limits and the NVIDIA FLIP comparison.

## Build from the current sources

Keep `p2d3`, [`remo`](https://github.com/aivastus/remo) and [`nexus7`](https://github.com/aivastus/nexus7) in the same parent directory. REMOX supplies the kernel, hardware drivers and deployment tools. It reads the Nexus 7 engine and assets from `../nexus7` relative to the OS checkout.

Run [`tools/build-pi.sh`](tools/build-pi.sh) from P2D3 after changes to either project. It builds both working trees directly, including uncommitted edits. It leaves branches and revisions alone. Update REMOX in its own checkout as you develop. Set `REMO_DIR` to select a different local checkout. A normal `zig build` in REMOX still works independently of P2D3.

Use Zig 0.17.1 and Python with uv. The capture host uses Apple Silicon, Xcode, CMake, Ninja, SDL2, libpng, OpenAL Soft and rsync. See the [engineering plan](docs/doom3-bfg.md) for installing your own retail BFG data, the Mac reference setup and the limits of the measurements.

### Capture and pack the scene

Put your BFG Edition data in `../doom3-bfg-mac/game/base` or export `BFG_BASE` with the absolute path to your writable `base` directory. From the P2D3 root, capture the geometry and screenshot together. Repeat this step when changing the reference view.

```sh
tools/bfg/build-mac.sh
mkdir -p zig-out
REMOX_TRACE="$PWD/zig-out/open.clip" tools/bfg/run-mac.sh +set in_nograb 1 +devmap game/mc_underground +wait 420 +screenshot screenshots/open +wait 5 +quit
base="${BFG_BASE:-${BFG_WORK:-../doom3-bfg-mac}/game/base}"
ref="$base/screenshots/open.png"
tools/bfg/pack-view.py zig-out/open.clip "$ref" zig-out/corridor.bin
```

### Build and run on a Pi 2

Build the optional kernel and check that the CLI finds the intended Pi on the REMOX desktop. On networks with multiple boards, pass `--ip <address>` before each CLI command.

```sh
tools/build-pi.sh
cli="${REMO_DIR:-../remo}/tools/remo.py"
python3 "$cli" status
```

Load the kernel into RAM. This leaves the SD boot image unchanged.

```sh
python3 "$cli" push zig-out/bfg/bin/kernel7.img
```

Wait for the desktop to return, then start the static view.

```sh
python3 "$cli" app corridor
```

Once the corridor appears, capture the full framebuffer before switching on the moving light. Use a fresh FLIP output directory on each run.

```sh
python3 "$cli" screen zig-out/hw.png --step 1
tools/bfg/inspect-flip.py "$ref" zig-out/hw.png zig-out/flip-check --ppd 58
python3 "$cli" app flashlight
```

Run `python3 "$cli" app desktop` to exit. The CLI reads the framebuffer in sections, so a moving scene can mix frames in a single PNG.

## Content and licensing

Keep game data, extracted meshes, captures and test kernels local. The optional kernel embeds derived level data. The [RBDOOM-3-BFG](https://github.com/RobertBeckebans/RBDOOM-3-BFG) patches are for that project's GPL-licensed code and subject to its upstream terms. See the upstream notices. No retail files are included.
