# Frame generation and Frame Warp on RTX 40: fork notes

These notes come from one test machine and one day of testing (17 December 2026). Treat them as a field report, not a specification.

Test setup: RTX 4070 SUPER (12 GB), i7-12700KF, 2560x1440 HDR10 at 240 Hz, DLSS Quality with Ray Reconstruction, title frame rate capped at 30, v0.6.3 universal package.

## What gave clean multi frame generation

DLSS frame generation at 4x was free of artifacts on camera turns with all of the following:

1. Frame generation on the Streamline path (`LARP_FG_BACKEND=streamline`, the launchers' default).
2. An external MFG Unlocker DLL in `bin\mfg\winmm.dll`. It is not part of this repository or of the package.
3. Reflex 2 Frame Warp off.
4. The title's frame rate capped at 30 (`frame_rate = 30` in `data\<title_id>\settings.ini`), so the real frames arrive evenly.

As `env.ini` lines in the install folder:

```ini
LARP_FRAME_WARP = off
LARP_FG_BACKEND = streamline
LARP_FRAME_GENERATION = 4x
```

Log lines that confirm it is active:

```text
mods: MFG Unlocker loaded (Backspace opens its menu) path=...\bin\mfg\winmm.dll
slfg: Streamline: our swap chain is Streamline's proxy; DLSS Frame Generation runs on its presents
slfg: Streamline: DLSS Frame Generation switched on=true times=4 ... result="ok"
```

## What did not

- **Streamline without the external DLL gives 2x only on RTX 40.** The log says `slDLSSGSetOptions stepped down generated frames requested_times=4 fallback_times=2`. The built-in RTX 40 unlock (`LARP_MFG_UNLOCKER=1`, "built-in native MFG unlocker active") applies to the native NGX path, not to Streamline. The desktop launcher's "MFG Unlocker needs an installed DLL" warning refers to this.
- **Frame Warp moves frame generation off Streamline.** `slfg::backend_streamline()` returns `false` whenever `framewarp::wanted()` is true, so generation runs on the native host-paced presenter in `dlssfg::present`. On the test machine that path showed swirl and ghost artifacts and uneven movement on camera turns at 4x and 5x, with either Frame Warp backend (`native` or `ngx`).
- **An uncapped title frame rate made it worse.** Around 28 to 36 real frames a second with uneven gaps showed as judder once multiplied.

## What this fork changes

One experimental change, in `crates/larp-gpu/src/framewarp.rs`, `framewarp/pose.rs` and `dlssfg.rs`: a "paired lead" for Frame Warp under native frame generation.

Upstream predicts a fresh pose for every presented picture, real and generated. At a 30 fps base the requested turn exceeds the 2 to 3 degree limit, so the warp sits at its clamp. With the paired lead, one small rotation is latched per title frame (predicted at `t = 1`, limited to `MAX_DEG x profile x frame budget`, about 0.65 degrees in third person at 30 fps) and each presented picture is rotated by the blend of the previous and current lead. The NGX backend, the first-person splat and the previous-frame edge fill are bypassed in this mode.

**It did not remove the artifacts on the test machine.** It is kept because it makes the warp smaller and steadier, and because the switch below makes the comparison easy. Clean Frame Warp together with multi frame generation most likely needs the warp applied to the real frame before generation inside the Streamline path, which this fork does not do.

| Variable | Values | Default | Effect |
|---|---|---|---|
| `LARP_FRAME_WARP_WITH_FG` | `paired`, `legacy`, `off` | `paired` | `paired` uses the latched lead described above when a title frame has generated pictures. `legacy` restores upstream's per-picture prediction. `off` keeps frame generation and applies no rotation. No effect without frame generation. |
| `LARP_FRAME_WARP_FG_NGX` | `1` | unset | Lets the NGX Frame Warp backend run in `paired` mode. |

In `paired` mode the base limit is `LARP_FRAME_WARP_MAX_DEG` when set, otherwise 1.9 degrees.

Log lines in `paired` mode:

```text
framewarp: frame warp: frame generation pairing (LARP_FRAME_WARP_WITH_FG) mode=Paired base_deg=1.9 ngx_under_fg=false
dlssfg: frame warp fg: batch generated=3 paired=true
framewarp: frame warp fg: paired lead interval_ms=34.2 limit_deg=0.63 yaw_deg=0.62 pitch_deg=0.06 source="mouse"
framewarp: frame warp fg: paired picture fraction=0.75 active=true ... backend="native-rotation" history=false
```

## Running a locally built engine

The desktop launcher verifies `bin\larp.exe` against a pinned SHA-256 (`V06_V3` in `launcher/crates/larp-settings/src/legacy.rs`) and will not start a modified engine. `tools/play-custom-engine.ps1` starts an engine saved as `bin\larp-fw.exe` with a fixed set of switches plus `options.ini`'s HDR values and `env.ini`, and leaves the stock engine and the launcher untouched.

Build used for testing:

```powershell
$env:RUSTFLAGS = "-C target-cpu=x86-64-v3"
cargo build --release -p larp
```
