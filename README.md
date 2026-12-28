# P2D3 · Raspberry Pi 2 DOOM 3 port

P2D3 renders an opaque view of Mars City Underground on VideoCore IV through the bare-metal REMOX OS. Core 1 projects the captured mesh. V3D bins and shades triangles. A second mode sweeps a cone of light across the vertices. The Mac computes visibility and bakes colors from a matching game frame. This prototype has a fixed camera and no playable Pi game loop yet.

The static view uses **4,765 triangles at 1920 × 1080**. REMOX reported 59.9–60.0 fps for that view and 48.2–48.9 fps in early moving-light samples. See the [Pi measurements](docs/doom3-bfg.md#first-pi-experiment) for timing limits and the NVIDIA FLIP comparison.

## Build from the current sources

Keep `p2d3`, [`remo`](https://github.com/aivastus/remo) and [`nexus7`](https://github.com/aivastus/nexus7) in the same parent directory. REMOX supplies the kernel, hardware drivers and deployment tools. The Pi 2 build uses the Zig engine source in `../nexus7`. The Nexus 7 assets stay on REMOXFS. The corridor works independently of that pack.

Run [`tools/build-pi.sh`](tools/build-pi.sh) from P2D3 after changes to either project. It builds both working trees directly, including uncommitted edits. It leaves branches and revisions alone. Update REMOX in its own checkout as you develop. Set `REMO_DIR` to select a different local checkout. A normal `zig build` in REMOX still works independently of P2D3.

Use Zig 0.17.1, Python with uv and OpenSSL with Ed25519 support. The build stores the private Matrix service key in the REMOX checkout under `.remox/`. Keep that directory private. The capture host uses Apple Silicon, Xcode, CMake, Ninja, SDL2, libpng, OpenAL Soft and rsync. See the [engineering plan](docs/doom3-bfg.md) for installing your own retail BFG data, the Mac reference setup and the limits of the measurements.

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

### Package local assets

```sh
python3 tools/bfg/package.py --verify
```

This packs the extracted base tree, excluding generated screenshots, and adds `zig-out/corridor.bin`. It writes `zig-out/doom3-assets.rpg` and a matching `zig-out/doom3.prg`. Each compressed chunk is an independent XZ stream. Pass `--reuse` to recreate the descriptor from an existing package and check that the contained mesh still matches. Keep the local sources for future captures.

### Build and run on a Pi 2

Set `PI` to the intended board's IP address on a trusted LAN. Build the Matrix and the signed disk renderer. The push replaces the Matrix in RAM. The SD boot image stays unchanged.

```sh
tools/build-pi.sh
tools="${REMO_DIR:-../remo}/tools"
cli="$tools/remo.py"
python3 "$cli" --ip "$PI" status
python3 "$cli" --ip "$PI" push zig-out/bfg/bin/kernel7.img
```

Wait for the desktop or the Matrix recovery prompt. Check `fs-ls` for REMOXFS v3. If this is a native v2 partition, follow the [migration guide](https://github.com/aivastus/remo/blob/main/docs/remoxfs3.md) before uploading. The package can take tens of minutes. Repeat the same command after an interruption to resume.

```sh
python3 "$cli" --ip "$PI" fs-ls
python3 "$tools/services.py" install --ip "$PI" --bin zig-out/bfg/bin --only desktop
python3 "$tools/services.py" install --ip "$PI" --bin zig-out/bfg/bin --only scenes
python3 "$cli" --ip "$PI" app desktop
python3 "$tools/fs3.py" --ip "$PI" put zig-out/doom3-assets.rpg usr/share/doom3/doom3-assets.rpg
python3 "$tools/fs3.py" --ip "$PI" put zig-out/doom3.prg bin/doom3.prg
python3 "$cli" --ip "$PI" fs-run bin/doom3.prg
python3 "$tools/fs3.py" --ip "$PI" hardware
```

On subsequent launches, just run `python3 "$cli" --ip "$PI" fs-run bin/doom3.prg` while the compatible kernel is running. The descriptor selects the registered P2D3 service. The renderer reads the mesh from the package on demand. The fixed camera reuses the VideoCore vertex buffer until the lighting mode or viewport changes. `app corridor` is a shortcut for the default descriptor.

The optional QuickJS and Nexus 7 services use separate signed files. To install them after the v3 migration, run `python3 "$tools/services.py" install --ip "$PI" --bin zig-out/bfg/bin`. Rebuild just the services with `tools/build-pi.sh services`. The native demo also needs its own asset pack. The corridor works independently.

Once the corridor appears, capture the full framebuffer before switching on the moving light. Use a fresh FLIP output directory on each run.

```sh
python3 "$cli" --ip "$PI" screen zig-out/hw.png --step 1
tools/bfg/inspect-flip.py "$ref" zig-out/hw.png zig-out/flip-check --ppd 58
python3 "$cli" --ip "$PI" app flashlight
```

Run `python3 "$cli" --ip "$PI" app desktop` to exit. The CLI reads the framebuffer in sections, so a moving scene can mix frames in a single PNG.

## Content and licensing

Keep game data, extracted meshes, captures and test kernels local. Retail data and the derived mesh stay in the local package. The [RBDOOM-3-BFG](https://github.com/RobertBeckebans/RBDOOM-3-BFG) patches are for that project's GPL-licensed code and subject to its upstream terms. See the upstream notices. No retail files are included.
